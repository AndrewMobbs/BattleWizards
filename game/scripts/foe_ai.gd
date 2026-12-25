class_name FoeAi
extends RefCounted
## Chooses a bandit's turn by scoring a limited set of reachable positions.

const SAMPLES := 40
## How much worse a place is for being on fire.
const IN_FLAMES := 12.0
## Longest time to spend thinking before letting a frame be drawn.
const SLICE_USEC := 3000


class Plan:
	var path := PackedVector3Array()
	var target: Unit
	var ability := ""


static func plan(battle: Battle, unit: Unit) -> Plan:
	var best := Plan.new()
	var id: String = unit.abilities[0]
	var ability: Dictionary = unit.ability(id)
	var melee: bool = ability.get("melee", false)
	if unit.is_chief and not battle.scripted and not battle.morale.must_fight(unit):
		best.path = await _command(battle, unit)
		return best
	var wizards := battle.watch.targets()
	if wizards.is_empty():
		best.path = await _search(battle, unit)
		return best
	var reach: NavField.Reach = await battle.routes(unit, unit.mp)

	var candidates: Array[int] = []
	var ids := reach.cost.keys()
	for i in mini(SAMPLES, ids.size()):
		candidates.append(ids[battle.rng.randi_range(0, ids.size() - 1)])
	if melee:
		# Always consider the ground right next to each wizard.
		for node: int in ids:
			var p := battle.nav.position_of(node)
			for wizard in wizards:
				if p.distance_to(wizard.global_position) < ability["range"] - 0.3:
					candidates.append(node)

	var best_score := _score(battle, unit, unit.global_position, 0.0, wizards, best)
	var slice_began := Time.get_ticks_usec()
	for node in candidates:
		if Time.get_ticks_usec() - slice_began > SLICE_USEC:
			await battle.get_tree().process_frame
			slice_began = Time.get_ticks_usec()
		var trial := Plan.new()
		var p := battle.nav.position_of(node)
		var score := _score(battle, unit, p, reach.cost[node], wizards, trial)
		if score > best_score:
			var path := battle.nav.path_to(reach, p)
			if path.is_empty():
				continue
			trial.path = path
			best_score = score
			best = trial
	if best.target == null:
		best.path = await _search(battle, unit)
	return best


## The chief keeps close to as many of his men as he can, out of the wizards'
## sight and well away from them.
static func _command(battle: Battle, unit: Unit) -> PackedVector3Array:
	var reach: NavField.Reach = await battle.routes(unit, unit.mp)
	var men := battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return foe != unit and foe.alert)
	var wizards := battle.watch.targets()
	var ids := reach.cost.keys()
	var goal := -1
	var best := -INF
	var slice_began := Time.get_ticks_usec()
	for i in mini(SAMPLES, ids.size()) + 1:
		if Time.get_ticks_usec() - slice_began > SLICE_USEC:
			await battle.get_tree().process_frame
			slice_began = Time.get_ticks_usec()
		# Staying put is always a choice.
		var here := i == 0
		var id: int = -1 if here else ids[battle.rng.randi_range(0, ids.size() - 1)]
		var p := unit.global_position if here else battle.nav.position_of(id)
		var score: float = 0.0 if here else -0.03 * reach.cost[id]
		for man: Unit in men:
			score += clampf(2.0 - p.distance_to(man.global_position) / Rules.CHIEF_REACH, 0.0, 1.0)
		if not battle.lingering.flames_at(p).is_empty():
			score -= IN_FLAMES
		for wizard in wizards:
			score -= battle.exposure(wizard.eye(), p) * 1.5
			score -= maxf(0.0, Rules.CHIEF_KEEPS_AWAY - p.distance_to(wizard.global_position)) * 0.5
		if score > best:
			best = score
			goal = id
	if goal < 0:
		return PackedVector3Array()
	var path := battle.nav.path_to(reach, battle.nav.position_of(goal))
	return path if path.size() > 1 else PackedVector3Array()


## Where to go with nobody to attack: to the last place a wizard was seen or
## heard, or else anywhere, to look around.
static func _search(battle: Battle, unit: Unit) -> PackedVector3Array:
	var places := battle.watch.leads(unit)
	# Archers keep enough back for a shot at whoever they flush out.
	var budget := unit.mp
	var ability: Dictionary = unit.ability(unit.abilities[0])
	if not ability.get("melee", false) and not battle.scripted:
		budget -= ability["mp"]
	if not places.is_empty():
		return await _approach(battle, unit, places, budget)
	var reach: NavField.Reach = await battle.routes(unit, maxf(budget, 1.0))
	if reach.cost.is_empty():
		return PackedVector3Array()
	var ids := reach.cost.keys()
	return battle.nav.path_to(reach, battle.nav.position_of(ids[battle.rng.randi() % ids.size()]))


## Heads for the place with the shortest walking route, so stairs and doors are
## used even when they lead away at first.
static func _approach(battle: Battle, unit: Unit, places: Array[Vector3], budget: float) -> PackedVector3Array:
	var reach: NavField.Reach = await battle.routes(unit, 90.0)
	var goal := -1
	var slice_began := Time.get_ticks_usec()
	for node: int in reach.cost:
		if Time.get_ticks_usec() - slice_began > SLICE_USEC:
			await battle.get_tree().process_frame
			slice_began = Time.get_ticks_usec()
		if goal >= 0 and reach.cost[node] >= reach.cost[goal]:
			continue
		var p := battle.nav.position_of(node)
		for place in places:
			if p.distance_to(place) < 1.4:
				goal = node
				break
	if goal < 0:
		return PackedVector3Array()
	var path := battle.nav.path_to(reach, battle.nav.position_of(goal))
	path = shorten(battle.nav, path, budget)
	# Don't stop in the middle of a fire.
	while path.size() > 1 and not battle.lingering.flames_at(path[path.size() - 1]).is_empty():
		path = path.slice(0, path.size() - 1)
	return path if path.size() > 1 else PackedVector3Array()


## As much of a path as can be walked this turn.
static func shorten(nav: NavField, path: PackedVector3Array, budget: float) -> PackedVector3Array:
	var walked := 0.0
	for i in range(1, path.size()):
		walked += nav.effort(path[i - 1], path[i])
		if walked > budget:
			path = path.slice(0, i)
			break
	return path if path.size() > 1 else PackedVector3Array()


static func _score(battle: Battle, unit: Unit, at: Vector3, cost: float, wizards: Array[Unit], out: Plan) -> float:
	var melee: bool = unit.ability(unit.abilities[0]).get("melee", false)
	var ready := unit.abilities.filter(func(id: String) -> bool: return unit.cooldowns.get(id, 0) == 0 and unit.mp - cost >= unit.ability(id)["mp"])
	var nearest := INF
	var danger := 0.0
	var best_attack := 0.0
	var breaking_away := 0
	var burning := 0.0 if battle.lingering.flames_at(at).is_empty() else IN_FLAMES
	for wizard in wizards:
		var distance := at.distance_to(wizard.global_position)
		if distance > 1.7 and unit.global_position.distance_to(wizard.global_position) <= 1.7:
			breaking_away += 1
		nearest = minf(nearest, distance)
		var exposure := battle.exposure(at + Vector3.UP * unit.eye_height(), wizard.global_position)
		danger += exposure
		for id: String in ready:
			var ability: Dictionary = unit.ability(id)
			var data := Rules.faded(ability, distance)
			var harm: float = Rules.through_armour(data, data["damage"], wizard.armour)
			var full: float = ability["damage"]
			if ability["kind"] == "fright":
				harm = minf(data["fright"], wizard.nerve) * Rules.WORTH_OF_FRIGHT
				full = ability["fright"] * Rules.WORTH_OF_FRIGHT
			var value := Rules.hit_chance(ability, distance, exposure, wizard.parry) * harm
			if value < Rules.WORTH_A_SHOT * full:
				continue
			if unit.mobbed:
				value *= Rules.CROW_AIM
			if wizard == battle.morale.pointed_out:
				value *= Rules.POINTED_OUT
			if wizard.hp <= data["damage"]:
				value *= 1.6
			if value > best_attack:
				best_attack = value
				out.target = wizard
				out.ability = id
	return best_attack * 0.3 - danger * (0.1 if melee else 0.2) * (4.0 if unit.is_shaken() else 1.0) - nearest * (0.5 if melee else 0.3) - cost * 0.02 - breaking_away * 2.0 - burning

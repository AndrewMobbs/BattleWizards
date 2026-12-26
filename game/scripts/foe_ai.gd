class_name FoeAi
extends RefCounted
## Chooses a bandit's turn by scoring a limited set of reachable positions.

## How much a point of health given back is worth to them, next to one taken away.
const WORTH_OF_MENDING := 2.0
const SAMPLES := 40
## How much worse a place is for being on fire.
const IN_FLAMES := 12.0
## Longest time to spend thinking before letting a frame be drawn.
const SLICE_USEC := 3000


## How far the Foe's chosen like to stay from the squad, at the least and most.
const CHOSEN_GAP := Vector2(7.0, 13.0)


## A spell worth casting before anything else: at whom or where, and how much
## it is worth compared with a point of someone's health.
class Spell:
	var ability := ""
	var point := Vector3.INF
	var line_end := Vector3.INF
	var target: Unit
	var worth := 0.0


class Plan:
	var path := PackedVector3Array()
	var target: Unit
	var ability := ""


static func plan(battle: Battle, unit: Unit) -> Plan:
	var best := Plan.new()
	var ability: Dictionary = unit.ability(_usual(unit))
	var melee: bool = ability.get("melee", false)
	if unit.is_chief and unit.chosen == null and not battle.scripted and not battle.morale.must_fight(unit):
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


## The attack that decides how someone fights. The Foe's chosen only strike
## those who come to them.
static func _usual(unit: Unit) -> String:
	return unit.abilities[1 if unit.chosen else 0]


## Who a leader with a ranged attack could hit from where they stand, or null.
static func shot(battle: Battle, unit: Unit) -> Unit:
	var id := _usual(unit)
	if unit.ability(id).get("melee", false) or unit.why_not(id):
		return null
	var best: Unit
	var most := Rules.WORTH_A_SHOT
	for wizard in battle.watch.targets():
		var chance := battle.chance_to_hit(unit, id, wizard)
		if chance > most:
			most = chance
			best = wizard
	return best


## The best spell to cast now, if there is one. Plain attacks aren't counted.
static func spell(battle: Battle, unit: Unit) -> Spell:
	var best := Spell.new()
	best.worth = Rules.WORTH_A_SPELL
	var wizards := battle.watch.targets()
	for id: String in unit.abilities:
		if unit.why_not(id):
			continue
		var data := unit.ability(id)
		match data["kind"]:
			"blast":
				for wizard in wizards:
					var at := battle.impact_point(unit.eye(), wizard.global_position)
					var harm := 0.0
					for victim in battle.blast_victims(at, data):
						var hit: Unit = victim["unit"]
						harm += minf(victim["damage"], hit.hp) * (1.0 if hit.team != unit.team else -Rules.OWN_SIDE)
					_consider(battle, unit, best, id, harm, wizard.global_position)
			"flame":
				for wizard in wizards:
					_consider_flames(battle, unit, best, id, wizard, wizards)
			"fog":
				if unit.leaving:
					_consider(battle, unit, best, id, 90.0, unit.global_position)
				_consider_crowd(battle, unit, best, id, wizards, 24.0)
			"swamp":
				_consider_crowd(battle, unit, best, id, wizards.filter(func(w: Unit) -> bool: return not battle.nav.is_mired(w.global_position)), 26.0)
			"crows":
				for wizard in wizards:
					_consider(battle, unit, best, id, 56.0 + wizard.kills * 4.0 - wizard.global_position.distance_to(unit.global_position) * 0.3, wizard.global_position, wizard)
			"heal", "hearten":
				for friend in battle.living(unit.team):
					var need := WORTH_OF_MENDING * mini(data["damage"], friend.max_hp - friend.hp) + (15.0 if friend.chosen else 0.0)
					if data["kind"] == "hearten":
						need = 60.0 if friend.broken else 48.0 if friend.is_shaken() else 0.0
					if friend.alert and need > 0.0 and battle.exposure_of(unit.eye(), friend) > 0.0:
						_consider(battle, unit, best, id, need, friend.global_position, friend)
			"scry":
				if wizards.is_empty() and not battle.watch.leads(unit).is_empty():
					_consider(battle, unit, best, id, 70.0, battle.watch.leads(unit)[0])
			"push":
				for wizard in wizards:
					var close := wizard.global_position.distance_to(unit.global_position) < 2.5
					var high := battle.nav.ground_below(wizard.global_position + (wizard.global_position - unit.global_position).normalized() * 2.0).y < wizard.global_position.y - 1.5
					if close or high:
						_consider(battle, unit, best, id, (75.0 if high else 55.0) * battle.chance_to_hit(unit, id, wizard), wizard.global_position, wizard)
	return best if best.ability else null


## Keeps a spell if it's allowed and better than the best so far. Energy spent
## on it can't be spent on another.
static func _consider(battle: Battle, unit: Unit, best: Spell, id: String, worth: float, point: Vector3, target: Unit = null, line_end := Vector3.INF) -> void:
	var data := unit.ability(id)
	worth -= data["energy"] * 6.0
	if worth <= best.worth or Rules.strength(data, unit.global_position.distance_to(point)) < 0.6 or battle._target_problem(unit, id, point, target, line_end):
		return
	best.ability = id
	best.worth = worth
	best.point = point
	best.target = target
	best.line_end = line_end


## A wall of flame through someone, towards whoever stands nearest to them.
static func _consider_flames(battle: Battle, unit: Unit, best: Spell, id: String, wizard: Unit, wizards: Array[Unit]) -> void:
	var along := (wizard.global_position - unit.global_position).cross(Vector3.UP).normalized() * 3.0
	for other in wizards:
		if other != wizard and other.global_position.distance_to(wizard.global_position) < Rules.FLAME_LENGTH - 1.0:
			along = (other.global_position - wizard.global_position).normalized() * 3.0
			break
	var from := battle.nav.ground_below(wizard.global_position - along.normalized())
	var to := from + along.normalized() * Rules.FLAME_LENGTH
	var points := battle.lingering.flame_line(from, to)
	var harm := 0.0
	for each in battle.units:
		if each.alive and Lingering.near(points, each.global_position):
			harm += minf(unit.ability(id)["damage"], each.hp) * (1.0 if each.team != unit.team else -Rules.OWN_SIDE)
	if harm > 0.0:
		_consider(battle, unit, best, id, harm + 12.0, from, null, to)


## Something thrown over a group of wizards, worth so much for each of them. It
## isn't thrown over the caster's own side, or anywhere there is fog already.
static func _consider_crowd(battle: Battle, unit: Unit, best: Spell, id: String, wizards: Array[Unit], each: float) -> void:
	var radius: float = unit.ability(id)["radius"]
	for wizard in wizards:
		var at := wizard.global_position
		if battle.lingering.fogs.any(func(fog: Lingering.Fog) -> bool: return fog.covers(at)):
			continue
		var caught := wizards.filter(func(other: Unit) -> bool: return other.global_position.distance_to(at) < radius - 0.5).size()
		var own := battle.living(unit.team).filter(func(other: Unit) -> bool: return other.global_position.distance_to(at) < radius).size()
		_consider(battle, unit, best, id, caught * each - own * 20.0, at)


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
	var ability: Dictionary = unit.ability(_usual(unit))
	if not ability.get("melee", false) and not battle.scripted:
		budget -= ability["mp"]
	if not places.is_empty():
		var bank := _bank_to_watch(battle, unit)
		if bank:
			# Nobody walks into fog on a mere suspicion. They wait outside it, and
			# archers stay out of reach.
			var gap := Rules.FOG_WAIT + Vector2.ONE * bank.radius
			if not ability.get("melee", false):
				gap = Vector2(gap.y, maxf(gap.y + 1.0, ability["range"] - 1.0))
			return await _go_to(battle, unit, func(p: Vector3) -> bool:
				var far := Vector2(p.x - bank.at.x, p.z - bank.at.z).length()
				return far >= gap.x and far <= gap.y, budget)
		return await _approach(battle, unit, places, budget)
	var reach: NavField.Reach = await battle.routes(unit, maxf(budget, 1.0))
	if reach.cost.is_empty():
		return PackedVector3Array()
	var ids := reach.cost.keys()
	return battle.nav.path_to(reach, battle.nav.position_of(ids[battle.rng.randi() % ids.size()]))


## The fog that someone suspects, if they don't know of anybody to look for.
static func _bank_to_watch(battle: Battle, unit: Unit) -> Lingering.Fog:
	if battle.scripted or unit.suspicion == Vector3.INF or battle.watch.leads(unit) != ([unit.suspicion] as Array[Vector3]):
		return null
	for fog in battle.lingering.fogs:
		if fog.covers(unit.suspicion):
			return fog
	return null


## Where to loose a shot into fog, or INF. It's near where someone was last
## seen, or else anywhere in a suspicious bank. Nobody knows who is really there.
static func blind_aim(battle: Battle, unit: Unit) -> Vector3:
	var id := _usual(unit)
	var data := unit.ability(id)
	if battle.scripted or data["kind"] != "attack" or data.get("melee", false) or unit.why_not(id):
		return Vector3.INF
	for fog in battle.lingering.fogs:
		var about := fog.at
		var error: float = fog.radius * 0.9
		var known := battle.watch.known.values().filter(fog.covers)
		if not known.is_empty():
			about = known[battle.rng.randi() % known.size()]
			error = Rules.BLIND_ERROR
		elif not fog.suspect:
			continue
		var way := Vector3.FORWARD.rotated(Vector3.UP, battle.rng.randf() * TAU)
		var feet := battle.nav.ground_below(about + way * error * sqrt(battle.rng.randf()) + Vector3.UP)
		if feet == Vector3.INF or Rules.strength(data, unit.global_position.distance_to(feet)) <= 0.0 or battle.exposure(unit.eye(), feet, true) <= 0.0:
			continue
		var own := battle.living(unit.team).any(func(other: Unit) -> bool: return other != unit and battle.passes(unit.eye(), feet + Vector3.UP * 1.1, other, 1.2))
		if not own:
			return feet + Vector3.UP * 1.1
	return Vector3.INF


## Heads for the place with the shortest walking route, so stairs and doors are
## used even when they lead away at first.
static func _approach(battle: Battle, unit: Unit, places: Array[Vector3], budget: float) -> PackedVector3Array:
	return await _go_to(battle, unit, func(p: Vector3) -> bool: return places.any(func(place: Vector3) -> bool: return p.distance_to(place) < 1.4), budget)


## Heads for the nearest place on foot that will do.
static func _go_to(battle: Battle, unit: Unit, will_do: Callable, budget: float) -> PackedVector3Array:
	var reach: NavField.Reach = await battle.routes(unit, 90.0)
	var goal := -1
	var slice_began := Time.get_ticks_usec()
	for node: int in reach.cost:
		if Time.get_ticks_usec() - slice_began > SLICE_USEC:
			await battle.get_tree().process_frame
			slice_began = Time.get_ticks_usec()
		if goal >= 0 and reach.cost[node] >= reach.cost[goal]:
			continue
		if will_do.call(battle.nav.position_of(node)):
			goal = node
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
	var melee: bool = unit.ability(_usual(unit)).get("melee", false)
	var ready := unit.abilities.filter(func(id: String) -> bool:
		var data := unit.ability(id)
		return data["kind"] in ["attack", "drain", "fright"] and unit.cooldowns.get(id, 0) == 0 and unit.mp - cost >= data["mp"] and unit.energy >= data["energy"])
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
			if ability["kind"] == "drain":
				value += minf(ability.get("life", 0), unit.max_hp - unit.hp) * 0.7
			if unit.chosen and wizard.title == unit.chosen.grudge:
				value *= Rules.GRUDGE
			if wizard == battle.morale.pointed_out:
				value *= Rules.POINTED_OUT
			if wizard.hp <= data["damage"]:
				value *= 1.6
			if value > best_attack:
				best_attack = value
				out.target = wizard
				out.ability = id
	if unit.chosen:
		# Near enough to cast, and no nearer.
		nearest = maxf(0.0, nearest - CHOSEN_GAP.y) + 2.5 * maxf(0.0, CHOSEN_GAP.x - nearest)
	return best_attack * 0.3 - danger * (0.1 if melee else 0.2) * (4.0 if unit.is_shaken() else 1.0) - nearest * (0.5 if melee else 0.3) - cost * 0.02 - breaking_away * 2.0 - burning

class_name FoeAi
extends RefCounted
## Chooses a bandit's turn by scoring a limited set of reachable positions.

const SAMPLES := 40
## How much worse a place is for being on fire.
const IN_FLAMES := 12.0
## And for being in a storm. It is more than any blow is worth, so nobody goes
## into one to attack.
const IN_STORM := 40.0
## And for being in a house that is on fire.
const IN_BURNING_HOUSE := 40.0
## And for a creature that is creeping up, for each wizard who can see it there.
const IN_THE_OPEN := 5.0


## How far the Foe's chosen like to stay from the squad, at the least and most.
const CHOSEN_GAP := Vector2(7.0, 13.0)


class Plan:
	var path := PackedVector3Array()
	var target: Unit
	var ability := ""


static func plan(battle: Battle, unit: Unit) -> Plan:
	var best := await _choose(battle, unit)
	var end := unit.global_position if best.path.is_empty() else best.path[best.path.size() - 1]
	# Nobody stays in a burning house, even to shoot.
	var trapped := battle.lingering.dread_at(end) >= IN_BURNING_HOUSE and battle.lingering.storms_at(end).is_empty()
	if trapped or best.target == null and not battle.lingering.is_safe(end):
		var out := await _go_to(battle, unit, battle.lingering.is_safe, unit.mp)
		if not out.is_empty() or battle.lingering.is_safe(unit.global_position):
			best.path = out
			if trapped:
				best.target = null
	return best


static func _choose(battle: Battle, unit: Unit) -> Plan:
	var best := Plan.new()
	var ability: Dictionary = unit.ability(unit.usual_attack())
	var melee: bool = ability.get("melee", false)
	if unit.is_chief and unit.chosen == null and battle.setup.tactics and not battle.morale.must_fight(unit):
		best.path = await _command(battle, unit)
		return best
	if battle.warband.has_place_for(unit):
		return await Tactics.plan(battle, unit)
	var hunts := unit.is_creature and battle.setup.tactics
	var wizards := battle.pack.quarry() if hunts else battle.watch.targets()
	if wizards.is_empty():
		best.path = await _search(battle, unit)
		return best
	if hunts and battle.pack.stalking:
		best.path = await _stalk(battle, unit, wizards)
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
	var pacer := Pacer.new(battle.get_tree())
	for node in candidates:
		if pacer.is_due():
			await pacer.rest()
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
	if best.target == null and hunts and battle.pack.prey and not battle.pack.rushing and not Pack.is_slow(unit) and not Pack.can_reach(unit, battle.pack.prey):
		# It would only be shot at if it stopped halfway.
		best.path = await _stalk(battle, unit, wizards)
	elif best.target == null and hunts:
		best.path = await _approach(battle, unit, [(battle.pack.prey if battle.pack.prey and battle.pack.prey.alive else wizards[0]).global_position], unit.mp)
	elif best.target == null:
		best.path = await _search(battle, unit)
	return best


## Whoever someone with a ranged attack is most likely to hit from where they
## stand, or null if nobody is a better chance than `least`.
static func shot(battle: Battle, unit: Unit, least := Rules.WORTH_A_SHOT) -> Unit:
	var id := unit.usual_attack()
	if unit.ability(id).get("melee", false) or unit.why_not(id):
		return null
	var best: Unit
	var most := least
	for wizard in battle.watch.targets():
		var chance := battle.aim.chance(unit, id, wizard)
		if chance > most:
			most = chance
			best = wizard
	return best


## The best spell to cast before anything else, or null. Energy spent on one
## can't be spent on another.
static func spell(battle: Battle, unit: Unit) -> Cast:
	var best: Cast = null
	var most := Rules.WORTH_A_SPELL
	var wizards := battle.watch.targets()
	for id: String in unit.abilities:
		if unit.why_not(id):
			continue
		var any := Cast.new(battle, unit, id)
		for cast in any.spell.options(any, wizards):
			var worth: float = cast.worth - cast.data["energy"] * 6.0
			if worth > most and Rules.strength(cast.data, unit.global_position.distance_to(cast.point)) >= 0.6 and cast.problem() == "":
				best = cast
				most = worth
	return best


## Creeps closer to the pack's prey, by ways that no wizard can see, and stays
## near the rest of the pack.
static func _stalk(battle: Battle, unit: Unit, wizards: Array[Unit]) -> PackedVector3Array:
	var reach: NavField.Reach = await battle.routes(unit, unit.mp)
	var pack := battle.pack.hunters()
	var ids := reach.cost.keys()
	var goal := -1
	var best := -INF
	var pacer := Pacer.new(battle.get_tree())
	for i in mini(SAMPLES * 2, ids.size()) + 1:
		if pacer.is_due():
			await pacer.rest()
		# Staying put is always a choice.
		var id: int = -1 if i == 0 else ids[battle.rng.randi_range(0, ids.size() - 1)]
		var p := unit.global_position if i == 0 else battle.nav.position_of(id)
		var score := -maxf(0.0, p.distance_to(battle.pack.prey.global_position) - Pack.spring(unit) * 0.8)
		for other in pack:
			var gap := p.distance_to(other.global_position)
			score -= maxf(0.0, gap - Rules.PACK_SPREAD) * 0.5 / pack.size()
			# One fireball shouldn't catch them all.
			if other != unit and gap < Rules.PACK_ROOM:
				score -= 1.0
		for wizard in wizards:
			score -= battle.aim.exposure(wizard.eye(), p, false, unit.stature, unit.girth) * IN_THE_OPEN
		score -= battle.lingering.dread_at(p)
		if score > best:
			best = score
			goal = id
	if goal < 0:
		return PackedVector3Array()
	var path := battle.nav.path_to(reach, battle.nav.position_of(goal))
	return path if path.size() > 1 else PackedVector3Array()


## The chief keeps close to as many of his men as he can, out of the wizards'
## sight and well away from them.
static func _command(battle: Battle, unit: Unit) -> PackedVector3Array:
	var reach: NavField.Reach = await battle.routes(unit, unit.mp)
	var men := battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return foe != unit and foe.alert)
	var wizards := battle.watch.targets()
	var band: Warband.Company = await battle.warband.band_of(unit)
	var rally := band.rally
	var ids := reach.cost.keys()
	var goal := -1
	var best := -INF
	var pacer := Pacer.new(battle.get_tree())
	for i in mini(SAMPLES, ids.size()) + 1:
		if pacer.is_due():
			await pacer.rest()
		# Staying put is always a choice.
		var here := i == 0
		var id: int = -1 if here else ids[battle.rng.randi_range(0, ids.size() - 1)]
		var p := unit.global_position if here else battle.nav.position_of(id)
		var score: float = 0.0 if here else -0.03 * reach.cost[id]
		for man: Unit in men:
			score += clampf(2.0 - p.distance_to(man.global_position) / Rules.CHIEF_REACH, 0.0, 1.0)
		if rally != Vector3.INF:
			score -= p.distance_to(rally) * 0.15
		score -= battle.lingering.dread_at(p)
		for wizard in wizards:
			score -= battle.aim.exposure(wizard.eye(), p) * 1.5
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
	var ability: Dictionary = unit.ability(unit.usual_attack())
	if not ability.get("melee", false) and battle.setup.tactics:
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
static func _bank_to_watch(battle: Battle, unit: Unit) -> FogBank:
	if not battle.setup.tactics or unit.suspicion == Vector3.INF or battle.watch.leads(unit) != ([unit.suspicion] as Array[Vector3]):
		return null
	for fog: FogBank in battle.lingering.of(FogBank):
		if fog.covers(unit.suspicion):
			return fog
	return null


## Where to loose a shot into fog, or INF. It's near where someone was last
## seen, or else anywhere in a suspicious bank. Nobody knows who is really there.
static func blind_aim(battle: Battle, unit: Unit) -> Vector3:
	var id := unit.usual_attack()
	var data := unit.ability(id)
	if not battle.setup.tactics or not Rules.is_kind(data, "quick") or data.get("melee", false) or unit.why_not(id):
		return Vector3.INF
	for fog: FogBank in battle.lingering.of(FogBank):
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
		if feet == Vector3.INF or Rules.strength(data, unit.global_position.distance_to(feet)) <= 0.0 or battle.aim.exposure(unit.eye(), feet, true) <= 0.0:
			continue
		var own := battle.living(unit.team).any(func(other: Unit) -> bool: return other != unit and battle.aim.passes(unit.eye(), feet + Vector3.UP * 1.1, other, 1.2))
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
	var pacer := Pacer.new(battle.get_tree())
	for node: int in reach.cost:
		if pacer.is_due():
			await pacer.rest()
		if goal >= 0 and reach.cost[node] >= reach.cost[goal]:
			continue
		if will_do.call(battle.nav.position_of(node)):
			goal = node
	if goal < 0:
		return PackedVector3Array()
	var path := battle.nav.path_to(reach, battle.nav.position_of(goal))
	path = shorten(battle.nav, path, budget)
	# Don't stop in the middle of a fire or a storm, unless it is that or stay in one.
	var whole := path
	while path.size() > 1 and not battle.lingering.perils_at(path[path.size() - 1]).is_empty():
		path = path.slice(0, path.size() - 1)
	if path.size() <= 1 and not battle.lingering.is_safe(unit.global_position):
		path = whole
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


## The attacks that somebody could make after walking so far.
static func ready(unit: Unit, cost: float) -> Array:
	return unit.abilities.filter(func(id: String) -> bool:
		var data := unit.ability(id)
		var kind := Spells.of(data["kind"]) as StrikeSpell
		return kind and kind.goes_with_moving() and unit.cooldowns.get(id, 0) == 0 and unit.mp - cost >= data["mp"] and unit.energy >= data["energy"])


## What the best of these attacks on a wizard is worth, in health, if it's more
## than `most`, or else `most`. The best is put in `out`.
static func weigh(battle: Battle, unit: Unit, wizard: Unit, distance: float, exposure: float, usable: Array, most: float, out: Plan) -> float:
	for id: String in usable:
		var ability: Dictionary = unit.ability(id)
		var data := Rules.faded(ability, distance)
		var kind := Spells.of(ability["kind"]) as StrikeSpell
		var value := Rules.hit_chance(ability, distance, exposure, wizard.parry) * kind.harm(data, wizard)
		if value < Rules.WORTH_A_SHOT * kind.most_harm(ability):
			continue
		if unit.mobbed:
			value *= Rules.CROW_AIM
		value += kind.gain(ability, unit)
		if unit.chosen and wizard.title == unit.chosen.grudge:
			value *= Rules.GRUDGE
		if wizard == battle.morale.pointed_out:
			value *= Rules.POINTED_OUT
		if unit.is_creature and wizard == battle.pack.prey:
			value *= Rules.PACK_PREY
		if wizard.hp <= data["damage"]:
			value *= 1.6
		if value > most:
			most = value
			out.target = wizard
			out.ability = id
	return most


static func _score(battle: Battle, unit: Unit, at: Vector3, cost: float, wizards: Array[Unit], out: Plan) -> float:
	var melee: bool = unit.ability(unit.usual_attack()).get("melee", false)
	var usable := ready(unit, cost)
	var nearest := INF
	var danger := 0.0
	var best_attack := 0.0
	var breaking_away := 0
	var burning := battle.lingering.dread_at(at)
	for wizard in wizards:
		var distance := at.distance_to(wizard.global_position)
		if distance > 1.7 and unit.global_position.distance_to(wizard.global_position) <= 1.7:
			breaking_away += 1
		nearest = minf(nearest, distance)
		var exposure := battle.aim.exposure(at + Vector3.UP * unit.eye_height(), wizard.global_position)
		danger += exposure
		best_attack = weigh(battle, unit, wizard, distance, exposure, usable, best_attack, out)
	if unit.chosen:
		# Near enough to cast, and no nearer.
		nearest = maxf(0.0, nearest - CHOSEN_GAP.y) + 2.5 * maxf(0.0, CHOSEN_GAP.x - nearest)
	return best_attack * 0.3 - danger * (0.1 if melee else 0.2) * (4.0 if unit.is_shaken() else 1.0) - nearest * (0.5 if melee else 0.3) - cost * 0.02 - breaking_away * 2.0 - burning

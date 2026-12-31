class_name FoeAi
extends RefCounted
## Chooses a bandit's turn by scoring a limited set of reachable positions.

const SAMPLES := 40
## What a point of harm to a wizard is worth in a place, and what each wizard who has
## a clear view of it costs, to those who fight hand to hand and to the rest.
const HARM := 0.3
const IN_VIEW_CLOSE := 0.1
const IN_VIEW := 0.2
## The shaken mind being seen this many times as much.
const SHAKEN := 4.0
## What each metre from the nearest wizard costs both, and each point of movement.
const DISTANCE_CLOSE := 0.5
const DISTANCE := 0.3
const EFFORT := 0.02
## And turning their back on somebody within reach, in metres.
const BREAKING_AWAY := 2.0
const ARMS_REACH := 1.7
## Finishing somebody off is worth this many times the harm.
const FINISHING := 1.6
## What a point of energy is worth when choosing a spell, in health, and how much of
## its strength a spell must have left where it lands.
const ENERGY := 6.0
const STRONG_ENOUGH := 0.6
## How much worse a place is for being on fire.
const IN_FLAMES := 12.0
## And for being in a storm. It is more than any blow is worth, so nobody goes
## into one to attack.
const IN_STORM := 40.0
## And for being in a house that is on fire.
const IN_BURNING_HOUSE := 40.0
## And for a creature that is creeping up, for each wizard who can see it there.
const IN_THE_OPEN := 5.0
## It goes this share of the way that it could spring, to be sure. A metre away from
## the rest of the pack costs so much, and so does each that is too near.
const SURE_SPRING := 0.8
const APART := 0.5
const CROWDED := 1.0
## What moves a chief: effort, how far it is to where his men will rally, being in
## view, and each metre by which a wizard is too near.
const CHIEF_EFFORT := 0.03
const CHIEF_RALLIES := 0.15
const CHIEF_IN_VIEW := 1.5
const CHIEF_TOO_NEAR := 0.5
## How far the Foe's chosen like to stay from the squad, at the least and most.
const CHOSEN_GAP := Vector2(7.0, 13.0)
## Being too near is this many times as bad as being too far.
const CHOSEN_TOO_NEAR := 2.5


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
		var out := await go_to(battle, unit, battle.lingering.is_safe, unit.mp)
		if not out.is_empty() or battle.lingering.is_safe(unit.global_position):
			best.path = out
			if trapped:
				best.target = null
	var safe := RaisedSpirit.safe_part(battle, unit, best.path)
	if safe.size() < best.path.size():
		best.path = safe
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
		best.path = await look_for_someone(battle, unit)
		return best
	if hunts and battle.pack.stalking:
		best.path = await _stalk(battle, unit, wizards)
		return best
	var search := Search.new(battle, await battle.routes(unit, unit.mp), unit.global_position)
	var nodes := search.here_or_some(SAMPLES)
	if melee:
		nodes.append_array(_beside(battle, wizards, search, ability["range"] - 0.3))
	var worth := func(node: int, out := Plan.new()) -> float: return _score(battle, unit, search.place(node), search.cost(node), wizards, out)
	var goal := await search.best(nodes, worth)
	best.path = search.way(goal)
	worth.call(goal if not best.path.is_empty() else Search.HERE, best)
	if best.target == null and hunts and battle.pack.prey and not battle.pack.rushing and not Pack.is_slow(unit) and not Pack.can_reach(unit, battle.pack.prey):
		# It would only be shot at if it stopped halfway.
		best.path = await _stalk(battle, unit, wizards)
	elif best.target == null and hunts:
		best.path = await _approach(battle, unit, [(battle.pack.prey if battle.pack.prey and battle.pack.prey.alive else wizards[0]).global_position], unit.mp)
	elif best.target == null:
		best.path = await look_for_someone(battle, unit)
	return best


## The ground right next to each wizard.
static func _beside(battle: Battle, wizards: Array[Unit], search: Search, within: float) -> Array[int]:
	return search.all().filter(func(node: int) -> bool:
		var p := battle.nav.position_of(node)
		return wizards.any(func(wizard: Unit) -> bool: return p.distance_to(wizard.global_position) < within))


## Whoever someone with a ranged attack is most likely to hit from where they
## stand, or null if nobody is a better chance than `least`.
static func shot(battle: Battle, unit: Unit, least := Bands.WORTH_A_SHOT) -> Unit:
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
	var most := Bands.WORTH_A_SPELL
	var wizards := battle.watch.targets()
	for id: String in unit.abilities:
		if unit.why_not(id):
			continue
		var any := Cast.new(battle, unit, id)
		for cast in any.spell.options(any, wizards):
			var worth: float = cast.worth - cast.data["energy"] * ENERGY
			if worth > most and Abilities.strength(cast.data, unit.global_position.distance_to(cast.point)) >= STRONG_ENOUGH and cast.problem() == "":
				best = cast
				most = worth
	return best


## Creeps closer to the pack's prey, by ways that no wizard can see, and stays
## near the rest of the pack.
static func _stalk(battle: Battle, unit: Unit, wizards: Array[Unit]) -> PackedVector3Array:
	var search := Search.new(battle, await battle.routes(unit, unit.mp), unit.global_position)
	var pack := battle.pack.hunters()
	var worth := func(node: int) -> float:
		var p := search.place(node)
		var score := -maxf(0.0, p.distance_to(battle.pack.prey.global_position) - Pack.spring(unit) * SURE_SPRING)
		for other in pack:
			var gap := p.distance_to(other.global_position)
			score -= maxf(0.0, gap - Bands.PACK_SPREAD) * APART / pack.size()
			# One fireball shouldn't catch them all.
			if other != unit and gap < Bands.PACK_ROOM:
				score -= CROWDED
		for wizard in wizards:
			score -= battle.aim.exposure(wizard.eye(), p, false, unit.stature, unit.girth) * IN_THE_OPEN
		return score - battle.lingering.dread_at(p)
	return search.way(await search.best(search.here_or_some(SAMPLES * 2), worth))


## The chief keeps close to as many of his men as he can, out of the wizards'
## sight and well away from them.
static func _command(battle: Battle, unit: Unit) -> PackedVector3Array:
	var search := Search.new(battle, await battle.routes(unit, unit.mp), unit.global_position)
	var men := battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return foe != unit and foe.alert)
	var wizards := battle.watch.targets()
	var band: Warband.Company = await battle.warband.band_of(unit)
	var worth := func(node: int) -> float:
		var p := search.place(node)
		var score := -CHIEF_EFFORT * search.cost(node)
		for man: Unit in men:
			score += clampf(2.0 - p.distance_to(man.global_position) / Nerve.CHIEF_REACH, 0.0, 1.0)
		if band.rally != Vector3.INF:
			score -= p.distance_to(band.rally) * CHIEF_RALLIES
		for wizard in wizards:
			score -= battle.aim.exposure(wizard.eye(), p) * CHIEF_IN_VIEW
			score -= maxf(0.0, Bands.CHIEF_KEEPS_AWAY - p.distance_to(wizard.global_position)) * CHIEF_TOO_NEAR
		return score - battle.lingering.dread_at(p)
	return search.way(await search.best(search.here_or_some(SAMPLES), worth))


## Where to go with nobody to attack: to the last place a wizard was seen or
## heard, or else anywhere, to look around.
static func look_for_someone(battle: Battle, unit: Unit) -> PackedVector3Array:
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
			var gap := Bands.FOG_WAIT + Vector2.ONE * bank.radius
			if not ability.get("melee", false):
				gap = Vector2(gap.y, maxf(gap.y + 1.0, ability["range"] - 1.0))
			return await go_to(battle, unit, func(p: Vector3) -> bool:
				var far := Vector2(p.x - bank.at.x, p.z - bank.at.z).length()
				return far >= gap.x and far <= gap.y, budget)
		return await _approach(battle, unit, places, budget)
	var search := Search.new(battle, await battle.routes(unit, maxf(budget, 1.0)), unit.global_position)
	for node in search.some(1):
		return search.way(node)
	return PackedVector3Array()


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
	if not battle.setup.tactics or not Abilities.is_kind(data, "quick") or data.get("melee", false) or unit.why_not(id):
		return Vector3.INF
	for fog: FogBank in battle.lingering.of(FogBank):
		var about := fog.at
		var error: float = fog.radius * 0.9
		var known := battle.watch.known.values().filter(fog.covers)
		if not known.is_empty():
			about = known[battle.rng.randi() % known.size()]
			error = Bands.BLIND_ERROR
		elif not fog.suspect:
			continue
		var way := Vector3.FORWARD.rotated(Vector3.UP, battle.rng.randf() * TAU)
		var feet := battle.nav.ground_below(about + way * error * sqrt(battle.rng.randf()) + Vector3.UP)
		if feet == Vector3.INF or Abilities.strength(data, unit.global_position.distance_to(feet)) <= 0.0 or battle.aim.exposure(unit.eye(), feet, true) <= 0.0:
			continue
		var own := battle.living(unit.team).any(func(other: Unit) -> bool: return other != unit and battle.aim.passes(unit.eye(), feet + Vector3.UP * 1.1, other, 1.2))
		if not own:
			return feet + Vector3.UP * 1.1
	return Vector3.INF


## Heads for the place with the shortest walking route, so stairs and doors are
## used even when they lead away at first.
static func _approach(battle: Battle, unit: Unit, places: Array[Vector3], budget: float) -> PackedVector3Array:
	return await go_to(battle, unit, func(p: Vector3) -> bool: return places.any(func(place: Vector3) -> bool: return p.distance_to(place) < 1.4), budget)


## Heads for the nearest place on foot that will do.
static func go_to(battle: Battle, unit: Unit, will_do: Callable, budget: float) -> PackedVector3Array:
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
		var data := Abilities.faded(ability, distance)
		var kind := Spells.of(ability["kind"]) as StrikeSpell
		var value := Abilities.hit_chance(ability, distance, exposure, wizard.parry) * kind.harm(data, wizard)
		if value < Bands.WORTH_A_SHOT * kind.most_harm(ability):
			continue
		if unit.mobbed:
			value *= Rules.CROW_AIM
		value += kind.gain(ability, unit)
		if unit.chosen and wizard.taken_for() == unit.chosen.grudge:
			value *= Bands.GRUDGE
		if wizard == battle.morale.pointed_out:
			value *= Bands.POINTED_OUT
		if unit.is_creature and wizard == battle.pack.prey:
			value *= Bands.PACK_PREY
		if wizard.hp <= data["damage"]:
			value *= FINISHING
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
		if distance > ARMS_REACH and unit.global_position.distance_to(wizard.global_position) <= ARMS_REACH:
			breaking_away += 1
		nearest = minf(nearest, distance)
		var exposure := battle.aim.exposure(at + Vector3.UP * unit.eye_height(), wizard.global_position)
		danger += exposure
		best_attack = weigh(battle, unit, wizard, distance, exposure, usable, best_attack, out)
	if battle.lingering.chokes(unit, at):
		# What the smoke takes, and what they would have got back.
		burning += (Elements.SMOKE_CHOKES + unit.energy_per_turn) * ENERGY * HARM
	if unit.chosen:
		# Near enough to cast, and no nearer.
		nearest = maxf(0.0, nearest - CHOSEN_GAP.y) + CHOSEN_TOO_NEAR * maxf(0.0, CHOSEN_GAP.x - nearest)
	danger *= (IN_VIEW_CLOSE if melee else IN_VIEW) * (SHAKEN if unit.nerve.is_shaken() else 1.0)
	return best_attack * HARM - danger - nearest * (DISTANCE_CLOSE if melee else DISTANCE) - cost * EFFORT - breaking_away * BREAKING_AWAY - burning

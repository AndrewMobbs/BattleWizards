class_name Tactics
extends RefCounted
## Where one of a Warband goes, and whom they attack. They weigh how much of
## them would show against how much harm they could do, and what their band has
## settled on tips the balance.

## How many places to think of, besides those nearest to the wizards.
const SAMPLES := 45
const FORWARD := 6
## What a point of harm to a wizard is worth, and being in full view of one.
const HARM := 0.3
const IN_VIEW := 0.8
## What a metre is worth when closing in, coming up or going back.
const CLOSING := 0.6
const COMING_UP := 0.4
const GOING_BACK := 0.4
## And what it costs to run ahead of the rest on the march.
const RUNNING_AHEAD := 1.2
## Archers would rather not be nearer to a wizard than this, in metres.
const ARMS_LENGTH := 8.0
## How much of the danger counts for an archer who can step back out of sight.
const STEPS_BACK := 0.6
## What a point of movement costs, each friend who is so near that one fireball would
## catch both, and each metre by which an archer is too near a wizard.
const EFFORT := 0.02
const CROWDED := 0.7
const TOO_NEAR := 0.4
## Fear counts for this many times as much to the shaken, and for this share of it to
## those who are charging.
const SHAKEN := 2.0
const CHARGING := 0.35
## They come up to this share of their spring or of their range, to be sure.
const SURE_SPRING := 0.9
const SURE_RANGE := 0.8
## What it is worth to be where a door can be struck at, to those who are shut out.
const AT_THE_DOOR := 4.0
## Stepping back has to hide them from this much of a wizard's view, and what a point
## of movement counts against it.
const WORTH_HIDING := 0.6
const HIDING_EFFORT := 0.05


## Some places that somebody could get to: a few at random, and those that are
## nearest on foot to the wizard they are after.
static func places(battle: Battle, unit: Unit, band: Warband.Company, reach: NavField.Reach) -> Array[int]:
	var search := Search.new(battle, reach, unit.global_position)
	if battle.warband.keeps_to_wall(unit):
		return _up_there(battle, search)
	var ids := search.all()
	var found := search.some(SAMPLES)
	if ids.is_empty():
		return found
	if band.way and band.mood in [Warband.Mood.ATTACK, Warband.Mood.GATHER]:
		found.append_array(_foremost(band, ids))
	var blow := unit.ability(unit.usual_attack())
	if blow.get("melee", false):
		if battle.siege.target:
			for at in battle.siege.target.front():
				var id := battle.nav.node_at(at, 1.2)
				if id not in found and reach.cost.has(id):
					found.append(id)
		for wizard in battle.watch.targets():
			for i in 12:
				var id := battle.nav.node_at(wizard.global_position + Vector3(blow["range"] - 0.45, 0, 0).rotated(Vector3.UP, i * TAU / 12.0), 1.2)
				if id not in found and reach.cost.has(id) and battle.nav.position_of(id).distance_to(wizard.global_position) < blow["range"] - 0.1:
					found.append(id)
	return found


## Places on the battlements, with every gap that looks out over the way in.
static func _up_there(battle: Battle, search: Search) -> Array[int]:
	var found: Array[int] = []
	for at in battle.warband.gaps:
		var id := battle.nav.node_at(at)
		if id >= 0 and search.has(id):
			found.append(id)
	found.append_array(search.some(SAMPLES * 2).filter(func(id: int) -> bool: return battle.warband.is_on_wall(search.place(id))))
	return found


## Those nearest to the mark, spread out over the last few metres.
static func _foremost(band: Warband.Company, ids: Array[int]) -> Array[int]:
	var by_distance := {}
	for id in ids:
		var step := int(band.distance(id) / 1.5)
		if step not in by_distance:
			by_distance[step] = id
	var steps := by_distance.keys()
	steps.sort()
	var found: Array[int] = []
	for step: int in steps.slice(0, FORWARD):
		found.append(by_distance[step])
	return found


static func plan(battle: Battle, unit: Unit) -> FoeAi.Plan:
	var band: Warband.Company = await battle.warband.band_of(unit)
	var best := FoeAi.Plan.new()
	var up := battle.warband.keeps_to_wall(unit)
	if battle.watch.known.is_empty() and band.way == null:
		if band.mood != Warband.Mood.HOLD and not up:
			best.path = await FoeAi.look_for_someone(battle, unit)
		elif unit.suspicion != Vector3.INF:
			unit.face(unit.suspicion)
		return best
	battle.sightlines.check()
	var reach: NavField.Reach = await battle.routes(unit, unit.mp)
	# The others have moved since these were chosen, and may be in the way.
	var nodes: Array[int] = band.places.get(unit, [] as Array[int]).filter(func(id: int) -> bool: return reach.cost.has(id))
	if nodes.size() < (1 if up else SAMPLES / 2):
		nodes.append_array(places(battle, unit, band, reach))
	var search := Search.new(battle, reach, unit.global_position)
	nodes.push_front(Search.HERE)
	var worth := func(node: int, out := FoeAi.Plan.new()) -> float: return _score(battle, unit, band, node, search.cost(node), up, out)
	var goal := await search.best(nodes, worth)
	best.path = search.way(goal)
	worth.call(goal if not best.path.is_empty() else Search.HERE, best)
	return best


## How good it would be to stand somewhere. Whoever could best be attacked from
## there is put in `out`. Those who keep to the wall are `up` there, and only want
## to be in range, wherever the rest of the band is going.
static func _score(battle: Battle, unit: Unit, band: Warband.Company, node: int, cost: float, up: bool, out: FoeAi.Plan) -> float:
	var melee: bool = unit.ability(unit.usual_attack()).get("melee", false)
	var at := unit.global_position if node == Search.HERE else battle.nav.position_of(node)
	var ready := FoeAi.ready(unit, cost)
	var targets := battle.watch.targets()
	var most := 0.0
	var danger := 0.0
	var nearest := INF
	var score := -EFFORT * cost
	for wizard: Unit in battle.watch.known:
		var place: Vector3 = battle.watch.known[wizard]
		var gap := at.distance_to(place)
		nearest = minf(nearest, gap)
		danger += (battle.aim.exposure(place + Vector3.UP * wizard.eye_height(), at) if node == Search.HERE else battle.sightlines.shown(node, wizard)) * clampf(2.0 - gap / Bands.DANGER_REACH, 0.2, 1.0)
		if wizard not in targets:
			continue
		# Turning their back on somebody within reach.
		score -= FoeAi.BREAKING_AWAY * float(gap > FoeAi.ARMS_REACH and unit.global_position.distance_to(place) <= FoeAi.ARMS_REACH)
		if not ready.is_empty():
			most = FoeAi.weigh(battle, unit, wizard, gap, battle.aim.exposure_of(unit.eye(), wizard) if node == Search.HERE else battle.sightlines.seen(node, wizard), ready, most, out)
	var fearful: float = Bands.TEMPERS[unit.temper]["care"] * (SHAKEN if unit.nerve.is_shaken() else 1.0)
	var charging := melee and band.mood == Warband.Mood.ATTACK
	if charging:
		fearful *= CHARGING
	elif not melee and out.target and band.leader:
		fearful *= STEPS_BACK
	score += most * HARM - danger * IN_VIEW * fearful - battle.lingering.dread_at(at)
	# One fireball shouldn't catch them all.
	score -= CROWDED * band.men.filter(func(other: Unit) -> bool: return other != unit and other.alive and at.distance_to(other.global_position) < Bands.PACK_ROOM).size()
	if not melee and nearest < ARMS_LENGTH:
		score -= maxf(0.0, ARMS_LENGTH - nearest) * TOO_NEAR
	var reaches: float = unit.ability(unit.usual_attack())["range"] * SURE_RANGE
	if up:
		return score - COMING_UP * maxf(0.0, nearest - reaches)
	var to_go := band.distance(battle.nav.node_at(at, 1.2) if node == Search.HERE else node)
	if battle.siege.target and battle.warband.is_shut_out(band):
		return score + _at_the_walls(battle, unit, at, to_go, out)
	if battle.watch.known.is_empty():
		return score - CLOSING * to_go - RUNNING_AHEAD * maxf(0.0, band.front - to_go)
	match band.mood:
		Warband.Mood.ATTACK:
			score -= CLOSING * (to_go if melee else maxf(0.0, to_go - reaches))
		Warband.Mood.GATHER:
			score -= COMING_UP * maxf(0.0, to_go - (Pack.spring(unit) * SURE_SPRING if melee else reaches))
		Warband.Mood.HOLD:
			if unit.post != Vector3.INF:
				score -= COMING_UP * maxf(0.0, at.distance_to(unit.post) - Bands.GUARDS_LEASH)
		Warband.Mood.FALL_BACK:
			score -= GOING_BACK * maxf(0.0, at.distance_to(band.rally) - Bands.PACK_ROOM)
	return score


## The same for those outside a shut door. Archers leave it to whoever has a blade,
## and cover them from further off.
static func _at_the_walls(battle: Battle, unit: Unit, at: Vector3, to_go: float, out: FoeAi.Plan) -> float:
	var blow := unit.ability(unit.usual_attack())
	if blow.get("melee", false):
		return AT_THE_DOOR * float(out.target == null and battle.siege.is_at_target(at)) - CLOSING * to_go
	return -CLOSING * maxf(0.0, to_go - blow["range"] * SURE_RANGE) - TOO_NEAR * maxf(0.0, ARMS_LENGTH - to_go)


## An archer whose leader has them well in hand steps back into cover after a
## shot, with whatever movement is left.
static func step_back(battle: Battle, unit: Unit) -> void:
	if not battle.warband.has_place_for(unit) or unit.is_creature or unit.mp < 1.0 or not unit.spotted or unit.ability(unit.usual_attack()).get("melee", false):
		return
	var band: Warband.Company = await battle.warband.band_of(unit)
	if band.leader == null or not band.leader.alive or Bands.TEMPERS[unit.temper]["care"] < Bands.CARELESS:
		return
	battle.sightlines.check()
	var here := battle.nav.node_at(unit.global_position)
	if here < 0:
		return
	var search := Search.new(battle, await battle.routes(unit, unit.mp), unit.global_position)
	var worth := func(node: int) -> float: return -_in_view(battle, node) - search.cost(node) * HIDING_EFFORT if battle.lingering.is_safe(search.place(node)) else -INF
	var nodes := _up_there(battle, search) if battle.warband.keeps_to_wall(unit) else search.some(SAMPLES)
	var path := search.way(await search.best(nodes, worth, WORTH_HIDING - _in_view(battle, here)))
	if not path.is_empty():
		await battle.walking.along(unit, path)


## How many wizards could see somebody there, counting shares.
static func _in_view(battle: Battle, node: int) -> float:
	var sum := 0.0
	for wizard: Unit in battle.watch.known:
		sum += battle.sightlines.shown(node, wizard)
	return sum

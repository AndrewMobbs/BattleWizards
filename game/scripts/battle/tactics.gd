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
## Stands for just where somebody is, which may be between two places on the
## grid. A step back from the battlements, they might see nothing.
const HERE := -1


## Some places that somebody could get to: a few at random, and those that are
## nearest on foot to the wizard they are after.
static func places(battle: Battle, unit: Unit, band: Warband.Company, reach: NavField.Reach) -> Array[int]:
	var found: Array[int] = []
	var ids := reach.cost.keys()
	if ids.is_empty():
		return found
	for i in mini(SAMPLES, ids.size()):
		found.append(ids[battle.rng.randi() % ids.size()])
	if band.way and band.mood in [Warband.Mood.ATTACK, Warband.Mood.GATHER]:
		found.append_array(_foremost(band, ids))
	var blow := unit.ability(unit.usual_attack())
	if blow.get("melee", false):
		for wizard in battle.watch.targets():
			for i in 12:
				var id := battle.nav.node_at(wizard.global_position + Vector3(blow["range"] - 0.45, 0, 0).rotated(Vector3.UP, i * TAU / 12.0), 1.2)
				if id not in found and reach.cost.has(id) and battle.nav.position_of(id).distance_to(wizard.global_position) < blow["range"] - 0.1:
					found.append(id)
	return found


## Those nearest to the mark, spread out over the last few metres.
static func _foremost(band: Warband.Company, ids: Array) -> Array[int]:
	var by_distance := {}
	for id: int in ids:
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
	if battle.watch.known.is_empty() and band.way == null:
		if band.mood != Warband.Mood.HOLD:
			best.path = await FoeAi._search(battle, unit)
		elif unit.suspicion != Vector3.INF:
			unit.face(unit.suspicion)
		return best
	battle.sightlines.check()
	var reach: NavField.Reach = await battle.routes(unit, unit.mp)
	# The others have moved since these were chosen, and may be in the way.
	var nodes: Array[int] = band.places.get(unit, [] as Array[int]).filter(func(id: int) -> bool: return reach.cost.has(id))
	if nodes.size() < SAMPLES / 2:
		nodes.append_array(places(battle, unit, band, reach))
	var best_score := _score(battle, unit, band, HERE, 0.0, best)
	var pacer := Pacer.new(battle.get_tree())
	for node in nodes:
		if pacer.is_due():
			await pacer.rest()
		var trial := FoeAi.Plan.new()
		var score := _score(battle, unit, band, node, reach.cost[node], trial)
		if score > best_score:
			var path := battle.nav.path_to(reach, battle.nav.position_of(node))
			if path.size() < 2:
				continue
			trial.path = path
			best_score = score
			best = trial
	return best


## How good it would be to stand somewhere. Whoever could best be attacked from
## there is put in `out`.
static func _score(battle: Battle, unit: Unit, band: Warband.Company, node: int, cost: float, out: FoeAi.Plan) -> float:
	var melee: bool = unit.ability(unit.usual_attack()).get("melee", false)
	var at := unit.global_position if node == HERE else battle.nav.position_of(node)
	var temper: Dictionary = Rules.TEMPERS[unit.temper]
	var ready := FoeAi.ready(unit, cost)
	var targets := battle.watch.targets()
	var most := 0.0
	var danger := 0.0
	var nearest := INF
	var score := -0.02 * cost
	for wizard: Unit in battle.watch.known:
		var place: Vector3 = battle.watch.known[wizard]
		var gap := at.distance_to(place)
		nearest = minf(nearest, gap)
		danger += (battle.aim.exposure(place + Vector3.UP * wizard.eye_height(), at) if node == HERE else battle.sightlines.shown(node, wizard)) * clampf(2.0 - gap / Rules.DANGER_REACH, 0.2, 1.0)
		if wizard not in targets:
			continue
		if gap > 1.7 and unit.global_position.distance_to(place) <= 1.7:
			# Turning their back on somebody within reach.
			score -= 2.0
		if not ready.is_empty():
			most = FoeAi.weigh(battle, unit, wizard, gap, battle.aim.exposure_of(unit.eye(), wizard) if node == HERE else battle.sightlines.seen(node, wizard), ready, most, out)
	var fearful: float = temper["care"] * (2.0 if unit.is_shaken() else 1.0)
	var charging := melee and band.mood == Warband.Mood.ATTACK
	if charging:
		fearful *= 0.35
	elif not melee and out.target and band.leader:
		fearful *= STEPS_BACK
	score += most * HARM - danger * IN_VIEW * fearful
	if not battle.lingering.flames_at(at).is_empty():
		score -= FoeAi.IN_FLAMES
	for other in band.men:
		if other != unit and other.alive:
			# One fireball shouldn't catch them all.
			score -= 0.7 * float(at.distance_to(other.global_position) < Rules.PACK_ROOM)
	if not melee and nearest < ARMS_LENGTH:
		score -= maxf(0.0, ARMS_LENGTH - nearest) * 0.4
	var to_go := band.distance(battle.nav.node_at(at, 1.2) if node == HERE else node)
	if battle.watch.known.is_empty():
		return score - CLOSING * to_go - RUNNING_AHEAD * maxf(0.0, band.front - to_go)
	match band.mood:
		Warband.Mood.ATTACK:
			score -= CLOSING * (to_go if melee else maxf(0.0, to_go - unit.ability(unit.usual_attack())["range"] * 0.8))
		Warband.Mood.GATHER:
			score -= COMING_UP * maxf(0.0, to_go - (Pack.spring(unit) * 0.9 if melee else unit.ability(unit.usual_attack())["range"] * 0.8))
		Warband.Mood.HOLD:
			if unit.post != Vector3.INF:
				score -= COMING_UP * maxf(0.0, at.distance_to(unit.post) - Rules.GUARDS_LEASH)
		Warband.Mood.FALL_BACK:
			score -= GOING_BACK * maxf(0.0, at.distance_to(band.rally) - Rules.PACK_ROOM)
	return score


## An archer whose leader has them well in hand steps back into cover after a
## shot, with whatever movement is left.
static func step_back(battle: Battle, unit: Unit) -> void:
	if not Warband.has_place_for(unit) or unit.is_creature or unit.mp < 1.0 or not unit.spotted or unit.ability(unit.usual_attack()).get("melee", false):
		return
	var band: Warband.Company = await battle.warband.band_of(unit)
	if band.leader == null or not band.leader.alive or Rules.TEMPERS[unit.temper]["care"] < Rules.CARELESS:
		return
	battle.sightlines.check()
	var reach: NavField.Reach = await battle.routes(unit, unit.mp)
	var ids := reach.cost.keys()
	var here := battle.nav.node_at(unit.global_position)
	if ids.is_empty() or here < 0:
		return
	var least := _in_view(battle, here) - 0.6
	var goal := -1
	var pacer := Pacer.new(battle.get_tree())
	for i in mini(SAMPLES, ids.size()):
		if pacer.is_due():
			await pacer.rest()
		var id: int = ids[battle.rng.randi() % ids.size()]
		var danger: float = _in_view(battle, id) + reach.cost[id] * 0.05
		if danger < least and battle.lingering.flames_at(battle.nav.position_of(id)).is_empty():
			least = danger
			goal = id
	if goal >= 0:
		var path := battle.nav.path_to(reach, battle.nav.position_of(goal))
		if path.size() > 1:
			await battle.walking.along(unit, path)


## How many wizards could see somebody there, counting shares.
static func _in_view(battle: Battle, node: int) -> float:
	var sum := 0.0
	for wizard: Unit in battle.watch.known:
		sum += battle.sightlines.shown(node, wizard)
	return sum

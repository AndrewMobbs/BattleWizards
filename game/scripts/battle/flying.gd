class_name Flying
extends RefCounted
## A wizard's one flight, by an Augur's spell: where it can end, the way there,
## and going. It passes over everything, but nobody flies through a roof. Someone
## indoors goes out by the nearest way first, and lands in the open.

## Metres above anything on the way that they pass, and the least that they rise
## on open ground.
const CLEAR := 1.2
const RISE := 1.6
## How far to either side of the way they need room.
const ROOM := 0.45
## How far someone indoors looks for a way out, in metres of walking.
const SEARCH := 45.0
const SPEED := 9.0
## Metres flown between looks around.
const STRIDE := 0.9
## Metres between a landing place and the ground around it, at the most.
const NEAR_GROUND := 0.35

var battle: Battle


## Everywhere that a flight can end, at what distance.
class Landing:
	extends NavField.Reach
	## The way out into the open, which is a single point for someone who is there.
	var way_out := PackedVector3Array()


func _init(for_battle: Battle) -> void:
	battle = for_battle


## Whether someone's next move can be a flight.
static func is_ready(unit: Unit) -> bool:
	return unit.flying > 0 and unit.dragging == null


## Where someone could land with this much movement. Each place is as far as a
## straight line to it.
func landings(unit: Unit, movement: float) -> Landing:
	var nav := battle.nav
	var landing := Landing.new()
	var others := battle.positions_except(unit, true)
	landing.start = unit.global_position
	landing.limit = Rules.max_flight(movement)
	landing.blocked = nav.blocked_by(others)
	landing.way_out = _way_out(unit, others)
	if landing.way_out.is_empty():
		return landing
	var from := landing.way_out[-1]
	var before := NavField.length_of(landing.way_out)
	var firm := {}
	for id in nav.under_the_sky(from, landing.limit - before):
		var distance := before + from.distance_to(nav.position_of(id))
		if distance <= landing.limit and not landing.blocked.has(id) and not battle.lingering.hot.has(id) and _is_firm(id, firm):
			landing.cost[id] = distance
	return landing


## The way through the air to a place, or an empty array if nobody can land there.
func route(landing: Landing, destination: Vector3) -> PackedVector3Array:
	if not landing.cost.has(battle.nav.node_at(destination)):
		return PackedVector3Array()
	var way := landing.way_out.duplicate()
	way.append_array(_over(way[-1], destination).slice(1))
	return way


## The metres that a flight counts as.
static func distance_to(landing: Landing, destination: Vector3) -> float:
	return minf(landing.limit, NavField.length_of(landing.way_out) + landing.way_out[-1].distance_to(destination))


## Whether a way through the air passes through a storm, or low over a fire.
func is_perilous(way: PackedVector3Array) -> bool:
	var whole := NavField.length_of(way)
	var strides := maxi(1, ceili(whole / STRIDE))
	return range(1, strides + 1).any(func(i: int) -> bool: return not battle.lingering.perils_at(Flight.along(way, whole * i / strides)).is_empty())


## Flies somewhere, and pays for it. Enemies react as they do to somebody who
## walks, but nobody stops in the air to look at them.
func along(unit: Unit, landing: Landing, destination: Vector3) -> void:
	destination = _free_place(unit, landing, destination)
	var way := route(landing, destination)
	unit.mp = maxf(unit.reserve().x, unit.mp - Rules.flight_cost(distance_to(landing, destination)))
	unit.flying = 0
	unit.aloft = true
	unit.set_moving(true)
	var whole := NavField.length_of(way)
	battle.fx.bolts.slipstream(way, whole / SPEED)
	var reacted := {}
	var suffered := battle.lingering.perils_at(unit.global_position)
	var found: Array[Unit] = []
	var strides := maxi(1, ceili(whole / STRIDE))
	for i in strides:
		var point := Flight.along(way, whole * (i + 1) / strides) if i + 1 < strides else destination
		await battle.walking.break_away(unit, point, reacted)
		if unit.alive:
			await _glide(unit, point)
			battle.lingering.suffer(unit, suffered)
		if unit.alive:
			if not Battle.scripted:
				found.append_array(battle.watch.notice(unit))
				await battle.walking.draw_fire(unit, reacted)
		if not unit.alive:
			await _drop(unit, landing)
			return
	unit.aloft = false
	unit.set_moving(false)
	battle.fx.bolts.touch_down(unit.global_position)
	battle.map.disturb(unit.global_position)
	await battle.walking.point_out(unit, found)


func _glide(unit: Unit, point: Vector3) -> void:
	unit.face(point)
	var tween := unit.create_tween()
	tween.tween_property(unit, "global_position", point, unit.global_position.distance_to(point) / SPEED)
	await tween.finished


## Someone struck down in the air falls where the others can get to them.
func _drop(unit: Unit, landing: Landing) -> void:
	unit.aloft = false
	unit.moving = false
	var tween := unit.create_tween()
	tween.tween_property(unit, "global_position", _nearest(unit, landing, unit.global_position), 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await tween.finished
	unit.lie()


## There may be somebody there after all, whom the player couldn't see. Then they
## come down beside them.
func _free_place(unit: Unit, landing: Landing, destination: Vector3) -> Vector3:
	return _nearest(unit, landing, destination) if battle.walking.hidden_at(destination) else destination


## The nearest place to land with nobody in it, as the crow flies.
func _nearest(unit: Unit, landing: Landing, to: Vector3) -> Vector3:
	var taken := battle.nav.blocked_by(battle.positions_except(unit))
	var best := landing.start
	var gap := INF
	for id: int in landing.cost:
		var place := battle.nav.position_of(id)
		var away := Vector2(place.x - to.x, place.z - to.z).length()
		if away < gap and not taken.has(id):
			gap = away
			best = place
	return best


## The way on foot to the nearest place under the sky, or an empty array if there
## is none.
func _way_out(unit: Unit, others: Array[Vector3]) -> PackedVector3Array:
	var nav := battle.nav
	var from := unit.global_position
	if nav.is_under_the_sky(nav.node_at(from)):
		return PackedVector3Array([from])
	var walk := nav.flood(from, SEARCH, others)
	var best := -1
	for id: int in walk.cost:
		if (best < 0 or walk.cost[id] < walk.cost[best]) and nav.is_under_the_sky(id):
			best = id
	return PackedVector3Array() if best < 0 else nav.path_to(walk, nav.position_of(best))


## Whether somebody could walk on from there. Nobody should be left on the top of
## a roof or a rock, where they couldn't get down and nothing could reach them.
## `known` keeps what is found out about each node.
func _is_firm(id: int, known: Dictionary) -> bool:
	var seen := {id: true}
	var ahead := PackedInt32Array([id])
	var firm := false
	while not ahead.is_empty() and not firm:
		var next := ahead[-1]
		ahead.resize(ahead.size() - 1)
		if known.has(next):
			firm = known[next]
			break
		firm = _is_ground(battle.nav.position_of(next))
		for other in battle.nav.steps_from(next):
			if not seen.has(other):
				seen[other] = true
				ahead.append(other)
	for each: int in seen:
		known[each] = firm
	return firm and not battle.map.is_deep(battle.nav.position_of(id))


func _is_ground(p: Vector3) -> bool:
	return absf(p.y - battle.map.surface_height(p)) < NEAR_GROUND and not battle.map.is_deep(p)


## Up, over whatever is highest, and down again, as a string would lie if it were
## pulled tight.
func _over(from: Vector3, to: Vector3) -> PackedVector3Array:
	var steps := maxi(2, ceili(from.distance_to(to) / 0.4))
	var aside := (to - from).cross(Vector3.UP).normalized() * ROOM
	var rise := minf(RISE, from.distance_to(to) * 0.25)
	var way := PackedVector3Array()
	for i in steps + 1:
		var share := float(i) / steps
		var p := from.lerp(to, share)
		if i > 0 and i < steps:
			p.y += rise * 4.0 * share * (1.0 - share)
			for side: float in [-1.0, 0.0, 1.0]:
				# Not right beside where they stand, or a wall there would count.
				p.y = maxf(p.y, _highest(p + aside * side) + CLEAR * minf(1.0, 4.0 * minf(share, 1.0 - share)))
		while way.size() > 1 and _sags(way[-2], way[-1], p, from):
			way.resize(way.size() - 1)
		way.append(p)
	return way


## Whether the middle of three points lies below the line between the others.
static func _sags(a: Vector3, b: Vector3, c: Vector3, from: Vector3) -> bool:
	var out := func(p: Vector3) -> float: return Vector2(p.x - from.x, p.z - from.z).length()
	var whole: float = out.call(c) - out.call(a)
	return whole > 0.0 and b.y <= lerpf(a.y, c.y, (out.call(b) - out.call(a)) / whole)


func _highest(at: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, NavField.TOP, at.z), Vector3(at.x, NavField.BOTTOM, at.z), 1)
	var hit := battle.get_world_3d().direct_space_state.intersect_ray(ray)
	return NavField.BOTTOM if hit.is_empty() else hit.position.y

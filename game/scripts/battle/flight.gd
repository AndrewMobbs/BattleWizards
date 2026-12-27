class_name Flight
extends RefCounted
## The way that a falcon takes to somebody who can't be seen from where it was
## let go. It climbs over whatever is between, and stoops on those in the open.
## Under a roof, it goes in by the door like anyone else.

## How high above the ground it goes through doors, and above roofs and walls.
const LOW := 1.4
const CLEAR := 1.6
## How far round it looks for a way in, in metres of walking.
const SEARCH := 45.0
## How much of the way is averaged to round off a corner, in metres.
const TURN := 0.9

var battle: Battle


func _init(for_battle: Battle) -> void:
	battle = for_battle


## The points that it goes through, from one place in the air to another.
func find(from: Vector3, to: Vector3) -> PackedVector3Array:
	var way := PackedVector3Array([from])
	if _is_open(from) and _is_open(to):
		_go_over(way, to)
		return way
	var walk := battle.nav.path_to(battle.nav.flood(battle.nav.ground_below(from), SEARCH, [] as Array[Vector3]), battle.nav.ground_below(to))
	if walk.is_empty():
		# Shut in. All that is left is a gap in the roof.
		_go_over(way, to)
		return way
	walk = _closely(walk)
	var open := range(walk.size()).filter(func(i: int) -> bool: return _is_open(walk[i] + Vector3.UP * LOW))
	var out: int = open[0] if not open.is_empty() else walk.size()
	var back: int = open[-1] if not open.is_empty() else walk.size()
	for i in range(1, mini(out + 1, walk.size() - 1)):
		way.append(walk[i] + Vector3.UP * LOW)
	if back > out:
		_go_over(way, walk[back] + Vector3.UP * LOW)
	for i in range(back + 1, walk.size() - 1):
		way.append(walk[i] + Vector3.UP * LOW)
	way.append(to)
	return way


## Up, across above the highest thing on the way, and down.
func _go_over(way: PackedVector3Array, to: Vector3) -> void:
	var from := way[-1]
	var top := maxf(from.y, to.y) + CLEAR
	var steps := ceili(from.distance_to(to) / 0.5)
	for i in steps + 1:
		var at := from.lerp(to, i / float(maxi(steps, 1)))
		top = maxf(top, _highest(at) + CLEAR)
	way.append(Vector3(from.x, top, from.z))
	way.append(Vector3(to.x, top, to.z))
	way.append(to)


func _highest(at: Vector3) -> float:
	var hit := _look(at + Vector3.UP * 40.0, at)
	return at.y if hit.is_empty() else hit.position.y


func _is_open(at: Vector3) -> bool:
	return _look(at, at + Vector3.UP * 40.0).is_empty()


func _look(from: Vector3, to: Vector3) -> Dictionary:
	return battle.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


## The same path with a point at least every half a metre.
static func _closely(path: PackedVector3Array) -> PackedVector3Array:
	var points := PackedVector3Array([path[0]])
	for i in range(1, path.size()):
		var steps := ceili(path[i - 1].distance_to(path[i]) / 0.5)
		for step in steps:
			points.append(path[i - 1].lerp(path[i], (step + 1.0) / steps))
	return points


## Where it is that many metres along the way, with the corners rounded off.
static func along(way: PackedVector3Array, metres: float) -> Vector3:
	var whole := NavField.length_of(way)
	# Less near either end, so that it begins and ends where it should.
	var turn := minf(TURN, minf(metres, whole - metres))
	var sum := Vector3.ZERO
	for i in 5:
		sum += _at(way, metres + turn * (i - 2) / 2.0)
	return sum / 5.0


static func _at(way: PackedVector3Array, metres: float) -> Vector3:
	for i in range(1, way.size()):
		var leg := way[i - 1].distance_to(way[i])
		if metres <= leg and leg > 0.0:
			return way[i - 1].lerp(way[i], maxf(metres, 0.0) / leg)
		metres -= leg
	return way[-1]

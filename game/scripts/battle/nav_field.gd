class_name NavField
extends RefCounted
## Hidden fine grid used only for finding paths. Units themselves stand at any
## position. Each column stores every height a unit could stand at, so floors
## can sit above one another. Small areas can be rebuilt when the world changes.

const CELL := 0.5
const LAYERS := 8
const MAX_SLOPE := 0.8
## Slightly wider than a unit, so smoothed paths keep clear of walls.
const CLEARANCE := 0.45
const HEADROOM := 1.75
const UNIT_SPACING := 0.75
const TOP := 20.0
const BOTTOM := -10.0
const BUCKET := 0.25
## Straight, diagonal and then slanting steps, and how many cells long each is.
const STEPS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
	Vector2i(2, 1), Vector2i(2, -1), Vector2i(-2, 1), Vector2i(-2, -1), Vector2i(1, 2), Vector2i(1, -2), Vector2i(-1, 2), Vector2i(-1, -2)]
const STEP_LENGTHS: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.41421, 1.41421, 1.41421, 1.41421, 2.23607, 2.23607, 2.23607, 2.23607, 2.23607, 2.23607, 2.23607, 2.23607]
## Moves each probe off the grid, or it could fall through the seam between two floor tiles.
const OFF_SEAM := Vector3(0.013, 0, 0.017)

var half_size: float
## Nobody can stand lower than this, such as in the sea.
var lowest := BOTTOM
var count: int
var last_rebuild_ms := 0.0
## Searches at work on other threads, and whether they should give up.
var _tasks: Array[int] = []
var _closing := false
## Nodes that are swamp, and slow to cross. Replaced, never changed, because
## other threads read it.
var mire := {}
var _columns: Array[PackedFloat32Array] = []
var _space: PhysicsDirectSpaceState3D
var _capsule := CapsuleShape3D.new()


## Result of a flood fill: what can be reached, and at what distance.
class Reach:
	var start: Vector3
	var cost := {}
	var previous := {}
	var blocked := {}
	## Paths lead no further than this, though costs may be known a little beyond.
	var limit := INF
	## Nodes that are on fire. Paths only go through them if they have to.
	var hot := {}


func _init(space: PhysicsDirectSpaceState3D, map_half_size: float, deepest := BOTTOM) -> void:
	lowest = deepest
	_space = space
	half_size = map_half_size
	count = int(2.0 * half_size / CELL) - 1
	_columns.resize(count * count)
	_capsule.radius = CLEARANCE
	_capsule.height = 1.3
	rebuild(Vector3.ZERO, half_size * 2.0)


## Recalculates the square of the given half width around a point.
func rebuild(centre: Vector3, extent: float) -> void:
	var began := Time.get_ticks_usec()
	var from := _cell_of(centre - Vector3(extent, 0, extent))
	var to := _cell_of(centre + Vector3(extent, 0, extent))
	for z in range(maxi(from.y, 0), mini(to.y, count - 1) + 1):
		for x in range(maxi(from.x, 0), mini(to.x, count - 1) + 1):
			_columns[z * count + x] = _scan_column(x, z)
	last_rebuild_ms = (Time.get_ticks_usec() - began) / 1000.0


func _scan_column(x: int, z: int) -> PackedFloat32Array:
	var heights := PackedFloat32Array()
	var at := Vector3((x + 1) * CELL - half_size, TOP, (z + 1) * CELL - half_size)
	var ray := PhysicsRayQueryParameters3D.create(at + OFF_SEAM, Vector3(at.x, lowest, at.z) + OFF_SEAM, 1)
	var check := PhysicsShapeQueryParameters3D.new()
	check.shape = _capsule
	check.collision_mask = 1
	var above := INF
	for i in LAYERS * 2:
		var hit := _space.intersect_ray(ray)
		if hit.is_empty() or heights.size() == LAYERS:
			break
		var y: float = hit.position.y
		# Skips ground buried just beneath a floor.
		var has_headroom := above - y > HEADROOM
		above = y
		if has_headroom and hit.normal.y > 0.7:
			check.transform = Transform3D(Basis(), Vector3(at.x, y + 1.1, at.z))
			if _space.intersect_shape(check, 1).is_empty():
				heights.append(y)
		ray.from = Vector3(at.x, y - 0.02, at.z) + OFF_SEAM
	return heights


func _cell_of(p: Vector3) -> Vector2i:
	return Vector2i(roundi((p.x + half_size) / CELL) - 1, roundi((p.z + half_size) / CELL) - 1)


func position_of(id: int) -> Vector3:
	var column := id / LAYERS
	return Vector3((column % count + 1) * CELL - half_size, _columns[column][id % LAYERS], (column / count + 1) * CELL - half_size)


## The standable node nearest to a point, or -1.
func node_at(p: Vector3, tolerance := 0.6) -> int:
	var c := _cell_of(p)
	if c.x < 0 or c.y < 0 or c.x >= count or c.y >= count:
		return -1
	return _layer_near(c.y * count + c.x, p.y, tolerance)


func _layer_near(column: int, y: float, tolerance: float) -> int:
	var best := -1
	var best_gap := tolerance
	var heights := _columns[column]
	for i in heights.size():
		var gap := absf(heights[i] - y)
		if gap <= best_gap:
			best_gap = gap
			best = column * LAYERS + i
	return best


func _nearest_node(p: Vector3) -> int:
	var id := node_at(p)
	if id >= 0:
		return id
	var best_distance := INF
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			var other := node_at(p + Vector3(dx, 0, dz) * CELL, 1.0)
			if other >= 0:
				var d := position_of(other).distance_squared_to(p)
				if d < best_distance:
					best_distance = d
					id = other
	return id


func blocked_by(others: Array[Vector3]) -> Dictionary:
	var blocked := {}
	var r := ceili(UNIT_SPACING / CELL)
	for p in others:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var id := node_at(p + Vector3(dx, 0, dz) * CELL, 1.2)
				if id >= 0:
					var gap := position_of(id) - p
					gap.y = 0.0
					if gap.length() < UNIT_SPACING:
						blocked[id] = true
	return blocked


## Finds everything within a walking distance. Other units block the way.
## Stepping into any of the `hot` nodes counts as `dread` metres more. `exact`
## allows for more directions, which takes longer but measures more truly.
func flood(start: Vector3, max_distance: float, others: Array[Vector3], hot := {}, dread := INF, exact := false) -> Reach:
	var reach := Reach.new()
	reach.start = start
	reach.blocked = blocked_by(others)
	reach.hot = hot
	var first := _nearest_node(start)
	if first < 0:
		return reach
	reach.cost[first] = 0.0
	var buckets: Array[Array] = []
	buckets.resize(ceili(max_distance / BUCKET) + 2)
	buckets[0].append(first)
	var b := 0
	while b < buckets.size() and not _closing:
		if buckets[b].is_empty():
			b += 1
			continue
		var id: int = buckets[b].pop_back()
		var cost: float = reach.cost[id]
		if int(cost / BUCKET) < b:
			continue
		var column := id / LAYERS
		var y := _columns[column][id % LAYERS]
		var x := column % count
		var z := column / count
		for i in STEPS.size() if exact else 8:
			var step := STEPS[i]
			var nx := x + step.x
			var nz := z + step.y
			if nx < 0 or nz < 0 or nx >= count or nz >= count:
				continue
			var flat := CELL * STEP_LENGTHS[i]
			var next := _layer_near(nz * count + nx, y, flat * MAX_SLOPE)
			if next < 0 or reach.blocked.has(next):
				continue
			var climb := _columns[next / LAYERS][next % LAYERS] - y
			var length := sqrt(flat * flat + climb * climb)
			if not mire.is_empty():
				length *= (_drag(id) + _drag(next)) / 2.0
			var total := cost + length
			if hot.has(next) and not hot.has(id):
				total += dread
			if total > max_distance or total >= reach.cost.get(next, INF):
				continue
			if i >= 8 and not _can_cut_across(x, z, step, y, climb, reach):
				continue
			reach.cost[next] = total
			reach.previous[next] = id
			buckets[int(total / BUCKET)].append(next)
	return reach


## Whether both of the squares that a slanting step passes between are clear.
func _can_cut_across(x: int, z: int, step: Vector2i, y: float, climb: float, reach: Reach) -> bool:
	var longer := Vector2i(signi(step.x), 0) if absi(step.x) == 2 else Vector2i(0, signi(step.y))
	for between: Vector2i in [longer, step - longer]:
		var id := _layer_near((z + between.y) * count + x + between.x, y + climb / 2.0, 0.4)
		if id < 0 or reach.blocked.has(id) or reach.hot.has(id):
			return false
	return true


## As flood, but on another thread, so the picture keeps moving. The world must
## not be rebuilt until it returns.
func flood_in_background(tree: SceneTree, start: Vector3, max_distance: float, others: Array[Vector3], hot := {}, dread := INF, exact := false) -> Reach:
	var result: Array[Reach] = [null]
	var task := WorkerThreadPool.add_task(func() -> void: result[0] = flood(start, max_distance, others, hot, dread, exact))
	_tasks.append(task)
	while task in _tasks and not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	if task in _tasks:
		WorkerThreadPool.wait_for_task_completion(task)
		_tasks.erase(task)
	return result[0]


## Ends any searches still at work. The program can't close until they are over.
func close() -> void:
	_closing = true
	for task in _tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	_tasks.clear()


func can_stand(p: Vector3, reach: Reach) -> bool:
	var id := node_at(p)
	return id >= 0 and not reach.blocked.has(id)


## A smoothed path following the ground from the start of the flood to an exact
## point, or an empty array if it is out of reach.
func path_to(reach: Reach, destination: Vector3) -> PackedVector3Array:
	var id := node_at(destination)
	if id < 0 or reach.cost.get(id, INF) > reach.limit or not reach.cost.has(id) or reach.blocked.has(id):
		return PackedVector3Array()
	var corners := PackedVector3Array([destination])
	while reach.previous.has(id):
		id = reach.previous[id]
		corners.append(position_of(id))
	corners[corners.size() - 1] = reach.start
	if corners.size() == 1:
		corners = PackedVector3Array([destination, reach.start])
	corners.reverse()

	var path := PackedVector3Array([corners[0]])
	var i := 0
	while i < corners.size() - 1:
		var j := i + 1
		while j + 1 < corners.size() and _line_is_clear(corners[i], corners[j + 1], reach):
			j += 1
		_append_ground(path, corners[i], corners[j])
		i = j
	return path


func _line_is_clear(a: Vector3, b: Vector3, reach: Reach) -> bool:
	var steps := ceili(a.distance_to(b) / 0.2)
	var y := a.y
	var wading := is_mired(a)
	for i in range(1, steps + 1):
		var p := a.lerp(b, float(i) / steps)
		p.y = y
		var id := node_at(p, 0.45)
		# A route that goes round a swamp mustn't be straightened through it.
		if id < 0 or reach.blocked.has(id) or reach.hot.has(id) or mire.has(id) != wading:
			return false
		y = _columns[id / LAYERS][id % LAYERS]
	return absf(y - b.y) < 0.6


func _append_ground(path: PackedVector3Array, a: Vector3, b: Vector3) -> void:
	var steps := maxi(1, ceili(Vector2(a.x - b.x, a.z - b.z).length() / 0.25))
	var y := path[path.size() - 1].y
	for i in range(1, steps + 1):
		var p := a.lerp(b, float(i) / steps)
		p.y = y
		p = ground_below(p, 0.9, 2.0)
		y = p.y
		path.append(p)


## Drops a point onto the surface beneath it.
func ground_below(p: Vector3, lift := 0.9, depth := 30.0) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(p + OFF_SEAM + Vector3.UP * lift, p + OFF_SEAM + Vector3.DOWN * depth, 1)
	var hit := _space.intersect_ray(ray)
	return p if hit.is_empty() else Vector3(p.x, hit.position.y, p.z)


func is_mired(p: Vector3) -> bool:
	return not mire.is_empty() and mire.has(node_at(p))


func _drag(id: int) -> float:
	return Rules.MIRE_COST if mire.has(id) else 1.0


## What a short straight walk costs, as metres of firm ground.
func effort(from: Vector3, to: Vector3) -> float:
	var length := from.distance_to(to)
	return length if mire.is_empty() else length * (_drag(node_at(from)) + _drag(node_at(to))) / 2.0


func effort_of(path: PackedVector3Array) -> float:
	var total := 0.0
	for i in range(1, path.size()):
		total += effort(path[i - 1], path[i])
	return total


static func length_of(path: PackedVector3Array) -> float:
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i].distance_to(path[i - 1])
	return total

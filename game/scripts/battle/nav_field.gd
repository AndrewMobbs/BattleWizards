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
const BOTTOM := BattleMap.BOTTOM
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
## The same for single columns, by number, where a flood stands for now.
var sunk: Dictionary[int, float] = {}
var last_rebuild_ms := 0.0
## Goes up whenever the ground has changed.
var version := 0
## Which part of the grid changed each time.
var _changes: Array[Rect2i] = []
## Searches at work on other threads, and whether they should give up.
var _tasks: Array[int] = []
var _closing := false
## How many times the movement it takes to cross the nodes that are swamp or
## shallow water. Replaced, never changed, because other threads read it.
var slow := {}
var _columns: Array[PackedFloat32Array] = []
## The height of the first thing below the sky in each column.
var _tops := PackedFloat32Array()
## Where each node leads, by number, or null where there is no node. See Ways.
var _ways: Array[Ways] = []
## Those still being worked out on other threads, row by row, for which part of
## the grid, and the task, or -1.
var _new_ways: Array[Array] = []
var _new_cells := Rect2i()
var _ways_task := -1
var _space: PhysicsDirectSpaceState3D
## Shared by every column that is scanned, as there are thousands.
var _ray := PhysicsRayQueryParameters3D.new()
var _check := PhysicsShapeQueryParameters3D.new()


## The steps that can be taken from a node. They are worked out whenever the
## ground changes, because each search takes thousands of them.
class Ways:
	## Straight and diagonal steps: the nodes they lead to and their lengths.
	var near := PackedInt32Array()
	var lengths := PackedFloat64Array()
	## The same for slanting steps, and the two nodes that each passes between.
	var slanting := PackedInt32Array()
	var slanting_lengths := PackedFloat64Array()
	var between := PackedInt32Array()


## Result of a flood fill: what can be reached, and at what distance.
class Reach:
	var start: Vector3
	var cost := {}
	var previous := {}
	var blocked := {}
	## Paths lead no further than this, though costs may be known a little beyond.
	var limit := INF
	## Nodes that are on fire or in a storm. Paths only go through them if they have to.
	var hot := {}
	## Whether swamp and water are no slower than firm ground for whoever this is for.
	var swims := false


func _init(space: PhysicsDirectSpaceState3D, map_half_size: float, deepest := BOTTOM) -> void:
	lowest = deepest
	_space = space
	half_size = map_half_size
	count = int(2.0 * half_size / CELL) - 1
	_columns.resize(count * count)
	_tops.resize(count * count)
	_ways.resize(count * count * LAYERS)
	var capsule := CapsuleShape3D.new()
	capsule.radius = CLEARANCE
	capsule.height = 1.3
	_check.shape = capsule
	_check.collision_mask = 1
	_ray.collision_mask = 1
	rebuild(Vector3.ZERO, half_size * 2.0)


## Recalculates the square of the given half width around a point.
func rebuild(centre: Vector3, extent: float) -> void:
	var began := Time.get_ticks_usec()
	var cells := square(centre, extent)
	var found: Array[PackedFloat32Array] = []
	for i in cells.get_area():
		found.append(_scan_cell(cells, i))
	use_scan(cells, found)
	last_rebuild_ms = (Time.get_ticks_usec() - began) / 1000.0


## Looks at the ground in the same square a little in each frame, so that the
## picture doesn't stop, and returns what to give to use_scan(). Until then the
## ground is as it was.
func scan_slowly(tree: SceneTree, cells: Rect2i) -> Array[PackedFloat32Array]:
	var found: Array[PackedFloat32Array] = []
	var pacer := Pacer.new(tree)
	last_rebuild_ms = 0.0
	var began := Time.get_ticks_usec()
	for i in cells.get_area():
		found.append(_scan_cell(cells, i))
		if pacer.is_due():
			last_rebuild_ms += (Time.get_ticks_usec() - began) / 1000.0
			await pacer.rest()
			began = Time.get_ticks_usec()
	last_rebuild_ms += (Time.get_ticks_usec() - began) / 1000.0
	return found


## The part of the grid within a square of the given half width.
func square(centre: Vector3, extent: float) -> Rect2i:
	var from := _cell_of(centre - Vector3(extent, 0, extent))
	var to := _cell_of(centre + Vector3(extent, 0, extent))
	return Rect2i(from, to - from + Vector2i.ONE).intersection(Rect2i(0, 0, count, count))


## Whether anything in a part of the grid is not as it was at some `version`.
func has_changed(cells: Rect2i, since: int) -> bool:
	for i in range(since, version):
		if _changes[i].intersects(cells):
			return true
	return false


func _scan_cell(cells: Rect2i, i: int) -> PackedFloat32Array:
	return _scan_column(cells.position.x + i % cells.size.x, cells.position.y + i / cells.size.x)


func use_scan(cells: Rect2i, found: Array[PackedFloat32Array]) -> void:
	finish_ways()
	version += 1
	_changes.append(cells)
	for i in found.size():
		_columns[(cells.position.y + i / cells.size.x) * count + cells.position.x + i % cells.size.x] = found[i]
	# Steps into the square from outside it have changed too.
	_begin_ways(cells.grow(2).intersection(Rect2i(0, 0, count, count)))


func _scan_column(x: int, z: int) -> PackedFloat32Array:
	var heights := PackedFloat32Array()
	var at := Vector3((x + 1) * CELL - half_size, TOP, (z + 1) * CELL - half_size)
	_ray.from = at + OFF_SEAM
	_ray.to = Vector3(at.x, maxf(lowest, sunk.get(z * count + x, lowest)), at.z) + OFF_SEAM
	var above := INF
	for i in LAYERS * 2:
		var hit := _space.intersect_ray(_ray)
		if hit.is_empty() or heights.size() == LAYERS:
			break
		var y: float = hit.position.y
		if i == 0:
			_tops[z * count + x] = y
		# Skips ground buried just beneath a floor.
		var has_headroom := above - y > HEADROOM
		above = y
		if has_headroom and hit.normal.y > 0.7:
			_check.transform = Transform3D(Basis(), Vector3(at.x, y + 1.1, at.z))
			if _space.intersect_shape(_check, 1).is_empty():
				heights.append(y)
		_ray.from = Vector3(at.x, y - 0.02, at.z) + OFF_SEAM
	return heights


## Works out the ways from every node in a part of the grid, on other threads.
## The next search, or anything else that needs them, waits for that to end.
func _begin_ways(cells: Rect2i) -> void:
	finish_ways()
	var rows: Array[Array] = []
	rows.resize(cells.size.y)
	_new_ways = rows
	_new_cells = cells
	var work := func(row: int) -> void:
		var found: Array[Ways] = []
		for x in range(cells.position.x, cells.end.x):
			_add_ways(x, cells.position.y + row, found)
		rows[row] = found
	_ways_task = WorkerThreadPool.add_group_task(work, rows.size())


## Waits for that without stopping the picture.
func ways_found(tree: SceneTree) -> void:
	while _ways_task >= 0 and not WorkerThreadPool.is_group_task_completed(_ways_task):
		await tree.process_frame


func finish_ways() -> void:
	if _ways_task < 0:
		return
	WorkerThreadPool.wait_for_group_task_completion(_ways_task)
	_ways_task = -1
	for row in _new_ways.size():
		var first := ((_new_cells.position.y + row) * count + _new_cells.position.x) * LAYERS
		for i in _new_ways[row].size():
			_ways[first + i] = _new_ways[row][i]
	_new_ways.clear()


## Adds the ways from each layer of one column, or null for layers it lacks.
func _add_ways(x: int, z: int, found: Array[Ways]) -> void:
	var heights := _columns[z * count + x]
	for layer in LAYERS:
		if layer >= heights.size():
			found.append(null)
			continue
		var y := heights[layer]
		var ways := Ways.new()
		for i in STEPS.size():
			var step := STEPS[i]
			var nx := x + step.x
			var nz := z + step.y
			if nx < 0 or nz < 0 or nx >= count or nz >= count:
				continue
			var flat := CELL * STEP_LENGTHS[i]
			var next := layer_near(nz * count + nx, y, flat * MAX_SLOPE)
			if next < 0:
				continue
			var climb := _columns[next / LAYERS][next % LAYERS] - y
			var length := sqrt(flat * flat + climb * climb)
			if i < 8:
				ways.near.append(next)
				ways.lengths.append(length)
				continue
			# Both of the squares that a slanting step passes between must be there.
			var longer := Vector2i(signi(step.x), 0) if absi(step.x) == 2 else Vector2i(0, signi(step.y))
			var shorter := step - longer
			var one := layer_near((z + longer.y) * count + x + longer.x, y + climb / 2.0, 0.4)
			var other := layer_near((z + shorter.y) * count + x + shorter.x, y + climb / 2.0, 0.4)
			if one >= 0 and other >= 0:
				ways.slanting.append(next)
				ways.slanting_lengths.append(length)
				ways.between.append_array([one, other])
		found.append(ways)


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
	return layer_near(c.y * count + c.x, p.y, tolerance)


## Has nobody stand lower than that in the column at a point, once it is next scanned.
func sink(p: Vector3, height: float) -> void:
	var c := _cell_of(p)
	if c.x >= 0 and c.y >= 0 and c.x < count and c.y < count:
		var column := c.y * count + c.x
		sunk[column] = maxf(height, sunk.get(column, height))


## Every node above or below a point, on whatever floor.
func nodes_over(p: Vector3) -> PackedInt32Array:
	var found := PackedInt32Array()
	var c := _cell_of(p)
	if c.x >= 0 and c.y >= 0 and c.x < count and c.y < count:
		var column := c.y * count + c.x
		for i in _columns[column].size():
			found.append(column * LAYERS + i)
	return found


## Every node in a box, between two of its corners.
func nodes_within(from: Vector3, to: Vector3) -> PackedInt32Array:
	var found := PackedInt32Array()
	var cells := Rect2i(_cell_of(from), Vector2i.ZERO).expand(_cell_of(to)).grow_individual(0, 0, 1, 1).intersection(Rect2i(0, 0, count, count))
	for z in range(cells.position.y, cells.end.y):
		for column in range(z * count + cells.position.x, z * count + cells.end.x):
			var layer := 0
			for y in _columns[column]:
				if y >= from.y and y <= to.y:
					found.append(column * LAYERS + layer)
				layer += 1
	return found


func layer_near(column: int, y: float, tolerance: float) -> int:
	var best := -1
	var best_gap := tolerance
	var heights := _columns[column]
	for i in heights.size():
		var gap := absf(heights[i] - y)
		if gap <= best_gap:
			best_gap = gap
			best = column * LAYERS + i
	return best


## Whether nothing is above a node.
func is_under_the_sky(id: int) -> bool:
	return id >= 0 and id % LAYERS == 0 and _columns[id / LAYERS][0] == _tops[id / LAYERS]


## Every such node in the columns within a distance.
func under_the_sky(centre: Vector3, distance: float) -> PackedInt32Array:
	var found := PackedInt32Array()
	var cells := square(centre, maxf(distance, 0.0))
	for z in range(cells.position.y, cells.end.y):
		for x in range(cells.position.x, cells.end.x):
			var column := z * count + x
			if not _columns[column].is_empty() and _columns[column][0] == _tops[column]:
				found.append(column * LAYERS)
	return found


## The nodes a step away from one.
func steps_from(id: int) -> PackedInt32Array:
	finish_ways()
	return _ways[id].near


## Whichever node somebody standing here is on, or -1.
func nearest_node(p: Vector3) -> int:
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
## allows for more directions, which takes longer but measures more truly. Swamp
## and water don't slow anyone who `swims`. What it reads is kept at hand, because this is
## the game's busiest loop.
func flood(start: Vector3, max_distance: float, others: Array[Vector3], hot := {}, dread := INF, exact := false, swims := false) -> Reach:
	finish_ways()
	var reach := Reach.new()
	reach.start = start
	reach.blocked = blocked_by(others)
	reach.hot = hot
	reach.swims = swims
	var first := nearest_node(start)
	if first < 0:
		return reach
	reach.cost[first] = 0.0
	var cost := reach.cost
	var previous := reach.previous
	var blocked := reach.blocked
	var is_boggy := not (swims or slow.is_empty())
	var buckets: Array[PackedInt32Array] = []
	buckets.resize(ceili(max_distance / BUCKET) + 2)
	buckets[0].append(first)
	var b := 0
	while b < buckets.size() and not _closing:
		if buckets[b].is_empty():
			b += 1
			continue
		var last := buckets[b].size() - 1
		var id := buckets[b][last]
		buckets[b].resize(last)
		var so_far: float = cost[id]
		if int(so_far / BUCKET) < b:
			continue
		var ways := _ways[id]
		var is_hot := hot.has(id)
		var drag: float = slow.get(id, 1.0) if is_boggy else 1.0
		for i in ways.near.size():
			var next := ways.near[i]
			if blocked.has(next):
				continue
			var length := ways.lengths[i]
			if is_boggy:
				length *= (drag + slow.get(next, 1.0)) / 2.0
			var total := so_far + length
			if not is_hot and hot.has(next):
				total += dread
			if total > max_distance or total >= cost.get(next, INF):
				continue
			cost[next] = total
			previous[next] = id
			buckets[int(total / BUCKET)].append(next)
		if not exact:
			continue
		for i in ways.slanting.size():
			var next := ways.slanting[i]
			if blocked.has(next):
				continue
			var length := ways.slanting_lengths[i]
			if is_boggy:
				length *= (drag + slow.get(next, 1.0)) / 2.0
			var total := so_far + length
			if not is_hot and hot.has(next):
				total += dread
			if total > max_distance or total >= cost.get(next, INF):
				continue
			var one := ways.between[i * 2]
			var other := ways.between[i * 2 + 1]
			if blocked.has(one) or blocked.has(other) or hot.has(one) or hot.has(other):
				continue
			cost[next] = total
			previous[next] = id
			buckets[int(total / BUCKET)].append(next)
	return reach


## As flood, but on another thread, so the picture keeps moving. The world must
## not be rebuilt until it returns.
func flood_in_background(tree: SceneTree, start: Vector3, max_distance: float, others: Array[Vector3], hot := {}, dread := INF, exact := false, swims := false) -> Reach:
	await ways_found(tree)
	# Only the main thread may do this, before others search.
	finish_ways()
	var result: Array[Reach] = [null]
	var task := WorkerThreadPool.add_task(func() -> void: result[0] = flood(start, max_distance, others, hot, dread, exact, swims))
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
	finish_ways()
	for task in _tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	_tasks.clear()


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
	var drag := drag_at(a)
	var last := -1
	for i in range(1, steps + 1):
		var p := a.lerp(b, float(i) / steps)
		# Worked out here, and only once for each column, because a long walk asks
		# this thousands of times.
		var x := roundi((p.x + half_size) / CELL) - 1
		var z := roundi((p.z + half_size) / CELL) - 1
		if x < 0 or z < 0 or x >= count or z >= count:
			return false
		var column := z * count + x
		if column == last:
			continue
		last = column
		var id := layer_near(column, y, 0.45)
		# A route that goes round a swamp or a stream mustn't be straightened through it.
		if id < 0 or reach.blocked.has(id) or reach.hot.has(id) or (slow.get(id, 1.0) != drag and not reach.swims):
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


## Whether this is swamp, and not only water.
func is_mired(p: Vector3) -> bool:
	return drag_at(p) >= Elements.MIRE_COST


## How many times the usual movement it takes to walk here.
func drag_at(p: Vector3, swims := false) -> float:
	return 1.0 if swims or slow.is_empty() else slow.get(node_at(p), 1.0)


## What a short straight walk costs, as metres of firm ground.
func effort(from: Vector3, to: Vector3, swims := false) -> float:
	return from.distance_to(to) * (drag_at(from, swims) + drag_at(to, swims)) / 2.0


func effort_of(path: PackedVector3Array, swims := false) -> float:
	var total := 0.0
	for i in range(1, path.size()):
		total += effort(path[i - 1], path[i], swims)
	return total


## Whether a search is still going on beside the game.
func is_searching() -> bool:
	return not _tasks.is_empty()

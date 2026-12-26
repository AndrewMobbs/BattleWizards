class_name ReachView
extends RefCounted
## Turns the places a wizard can walk to into one smooth shape, so that the
## grid used for finding paths doesn't show.

## Where the edge falls between inside (1) and outside (-1). A little below the
## middle, so that a doorway one step wide still shows.
const LEVEL := -0.1
const LIFT := 0.07
const EDGE_WIDTH := 0.05
## The corners of a square of the grid, in order round it.
const CORNERS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]

var inside := PackedVector3Array()
## The outline, as a thin strip.
var edge := PackedVector3Array()

## Set when the drawing is out of date, to stop early.
var cancelled := false

var _map: BattleMap
var _nav: NavField
var _reach: NavField.Reach
var _view_level: int
var _viewed: Building
var _blocking: Array[Building]
var _smoothed := {}


## The last three say which floors are being shown.
func _init(map: BattleMap, nav: NavField, reach: NavField.Reach, view_level: int, viewed: Building, blocking: Array[Building]) -> void:
	_map = map
	_nav = nav
	_reach = reach
	_view_level = view_level
	_viewed = viewed
	_blocking = blocking


## Safe to run on another thread, as long as the map isn't changing.
func build() -> void:
	for id: int in _reach.cost:
		if cancelled:
			return
		if _map.in_view(_nav.position_of(id) + Vector3.UP * LIFT, _view_level, _viewed, _blocking):
			_add(id)


## Adds the squares of the grid that touch one place.
func _add(id: int) -> void:
	if _reach.cost[id] > _reach.limit:
		return
	var at := _nav.position_of(id)
	var column := id / NavField.LAYERS
	var cell := Vector2i(column % _nav.count, column / _nav.count)
	for corner in CORNERS.size():
		_add_square(cell - CORNERS[corner], at.y, corner)


## Each square is drawn once, by the first of its corners that can be reached.
func _add_square(cell: Vector2i, y: float, from_corner: int) -> void:
	var values: Array[float] = []
	var points: Array[Vector3] = []
	for i in CORNERS.size():
		var here := cell + CORNERS[i]
		var id := _node(here, y)
		if i < from_corner and id >= 0 and _reach.cost.get(id, INF) <= _reach.limit:
			return
		var height := _nav.position_of(id).y if id >= 0 else y
		values.append(_smooth(here, height, id) - LEVEL)
		points.append(Vector3((here.x + 1) * NavField.CELL - _nav.half_size, height, (here.y + 1) * NavField.CELL - _nav.half_size))
	var shape: Array[Vector3] = []
	var crossings: Array[Vector3] = []
	for i in CORNERS.size():
		var next := (i + 1) % CORNERS.size()
		if values[i] > 0.0:
			shape.append(_on_ground(points[i]))
		if (values[i] > 0.0) != (values[next] > 0.0):
			var crossing := _on_ground(points[i].lerp(points[next], values[i] / (values[i] - values[next])))
			shape.append(crossing)
			crossings.append(crossing)
	for i in range(1, shape.size() - 1):
		inside.append_array([shape[0], shape[i], shape[i + 1]])
	for i in range(0, crossings.size() - 1, 2):
		var side := (crossings[i + 1] - crossings[i]).cross(Vector3.UP).normalized() * EDGE_WIDTH
		var a := crossings[i]
		var b := crossings[i + 1]
		edge.append_array([a - side, a + side, b + side, a - side, b + side, b - side])


func _node(cell: Vector2i, y: float) -> int:
	if cell.x < 0 or cell.y < 0 or cell.x >= _nav.count or cell.y >= _nav.count:
		return -1
	return _nav._layer_near(cell.y * _nav.count + cell.x, y, 0.6)


## How far inside a place is, averaged with its neighbours.
func _smooth(cell: Vector2i, y: float, id: int) -> float:
	var key: Variant = id if id >= 0 else Vector3i(cell.x, cell.y, roundi(y * 2.0))
	if key not in _smoothed:
		var total := 0.0
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var other := id if dx == 0 and dz == 0 else _node(cell + Vector2i(dx, dz), y)
				total += _value(other) * (3.0 if dx == 0 else 1.0) * (3.0 if dz == 0 else 1.0)
		_smoothed[key] = total / 25.0
	return _smoothed[key]


func _value(id: int) -> float:
	if id < 0 or not _reach.cost.has(id):
		return -1.0
	return clampf((_reach.limit - _reach.cost[id]) / NavField.CELL - 0.5, -1.0, 1.0)


func _on_ground(p: Vector3) -> Vector3:
	if _map.level_at(p) == Piece.OUTSIDE:
		# On a bridge it stays up on the deck, and doesn't fall to the water.
		p.y = maxf(p.y, _map.surface_height(p))
	return p + Vector3.UP * LIFT

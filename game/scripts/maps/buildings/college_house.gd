class_name CollegeHouse
extends Building
## The two long houses of the college, side by side under roofs of their own,
## with a double wall as thick as a room between them. If an enemy takes one
## house, the other can be held: the double wall has only four ways through it.
## Each house has three storeys of three rooms, and stairs along the double wall.
##
## It runs along x, and its front is the side with the round towers. They take
## up its two front corners, so it has no walls or floors there.

## The row of floor sections that the double wall stands in.
const MIDDLE := 4
## The depth of each house, and where each begins.
const DEEP := 8.0
const HOUSES := [0.0, 10.0]
## Sections at each end of the front, and at the front of each end, that a tower
## stands in place of.
const IN_TOWER := 2
## Ways through the double wall: the section and the storey.
const THROUGH: Array[Vector2i] = [Vector2i(1, 0), Vector2i(8, 0), Vector2i(6, 1), Vector2i(8, 2)]
## Where the stairs of each house start, and how far they run, along x.
const FLIGHTS := [Vector2(22, 4), Vector2(4, 4)]
## The sections at whose start a wall crosses each house, and which row of each
## house has its door, away from the stairs.
const CROSSINGS := [5, 10]
const INNER_DOORS := [1, 7]
## How far the gables rise above the roof.
const COPING := 0.35
const WALL_HP := 70

## Every section of floor above the ground, by its place and storey.
var _floors: Dictionary[Vector3i, Piece] = {}


func _init() -> void:
	called = "college"
	bays = Vector2i(15, 9)
	storeys = 3
	ground = Walls.BRICK
	upper = Walls.BRICK
	doors = [Vector2i(Side.FRONT, 7), Vector2i(Side.BACK, 7)]


func encloses(p: Vector3) -> bool:
	return distance_to(p) < EAVES and p.y > place.origin.y and p.y < place.origin.y + storeys * STOREY + _roof_above((_inverse * p).z)


## How high the roof is over a place, above the walls.
static func _roof_above(z: float) -> float:
	return maxf(minf(z, DEEP - z), minf(z - HOUSES[1], HOUSES[1] + DEEP - z)) * PITCH


func build(map: BattleMap) -> void:
	_map = map
	var tops := {}
	for side in 4:
		for i in (bays.x if side < Side.LEFT else bays.y):
			if not _is_in_tower(side, i):
				tops[Vector2i(side, i)] = _outer_wall(side, i)
	for x in bays.x:
		tops[Vector2i(MIDDLE, x)] = _double_wall(x)
	for level in storeys:
		for x in bays.x:
			for z in bays.y:
				if z != MIDDLE and not _is_corner(x, z) and not (level + 1 < storeys and _over_flight(x, z)):
					_slab(x, z, level + 1)
					_floors[Vector3i(x, level + 1, z)] = map.pieces[-1]
		for house in 2:
			_flight(house, level)
			for crossing: int in CROSSINGS:
				for z in 4:
					_partition(crossing, house * 5 + z, level)
	for x in bays.x:
		for house in 2:
			var outer := Vector2i(Side.FRONT if house else Side.BACK, clampi(x, IN_TOWER, bays.x - 1 - IN_TOWER) if house else x)
			_slope(house, 1 - house, x).support = tops[Vector2i(MIDDLE, x)]
			_slope(house, house, x).support = tops[outer]
	for side: int in [Side.LEFT, Side.RIGHT]:
		for i in bays.y:
			_end(side, i).support = tops[Vector2i(side, mini(i, bays.y - 1 - IN_TOWER))]
	for each: Array in [[0, 3], [0, 9], [1, 5], [1, 11]]:
		_stack(each[0], each[1])
	_slab_ground()


func _is_in_tower(side: int, i: int) -> bool:
	return side == Side.FRONT and (i < IN_TOWER or i >= bays.x - IN_TOWER) or side >= Side.LEFT and i >= bays.y - IN_TOWER


## Something that stands on a floor of the house, and falls with it. `at` is measured
## from the back left corner, and `size` is that of what blocks the way.
func furnish(at: Vector2, level: int, turn: float, hp: int, blocks: Vector3) -> Piece:
	var piece := new_piece(level)
	piece.indoors = true
	piece.hp = hp
	piece.transform = place * Transform3D(Basis(Vector3.UP, turn), Vector3(at.x, level * STOREY, at.y))
	piece.support = _floors.get(Vector3i(int(at.x / 2.0), level, int(at.y / 2.0)))
	piece.add_block(blocks, Vector3.UP * blocks.y / 2)
	return piece


## Whether all of a floor section is inside a tower, which has its own floors.
func _is_corner(x: int, z: int) -> bool:
	return z == bays.y - 1 and (x == 0 or x == bays.x - 1)


## The stairs need a gap in the floor above wherever there is no headroom.
func _over_flight(x: int, z: int) -> bool:
	for house in 2:
		var flight: Vector2 = FLIGHTS[house]
		var low := flight.x + flight.y * (WALL - 2.0) / STOREY
		if z == (3 if house == 0 else 5) and x * 2.0 + 2.0 > low + 0.1 and x * 2.0 < flight.x + flight.y - 0.1:
			return true
	return false


## All the storeys of a section. Returns the highest.
func _outer_wall(side: int, i: int) -> Piece:
	var below: Piece = null
	for level in storeys:
		var kind := Brickwork.Kind.WINDOW if i % 2 == 1 else Brickwork.Kind.SOLID
		if level == 0 and Vector2i(side, i) in doors:
			kind = Brickwork.Kind.DOOR
		elif level == 0 and side == Side.BACK and kind == Brickwork.Kind.WINDOW:
			kind = Brickwork.Kind.LOOP
		elif side >= Side.LEFT and i == MIDDLE:
			kind = Brickwork.Kind.SOLID
		var wall := new_piece(level)
		wall.transform = section_at(side, i, level * STOREY)
		if side in [Side.BACK, Side.LEFT]:
			wall.transform = wall.transform.rotated_local(Vector3.UP, PI)
		wall.outwards = _outwards(side)
		wall.hp = WALL_HP
		wall.support = below
		if level == 0:
			wall.remains = "rubble"
		Brickwork.fill(wall, kind, 2.0)
		if kind == Brickwork.Kind.DOOR and side == Side.FRONT:
			# The one at the back opens into the bell tower, which has a door of its own.
			Door.hang(_map, wall.transform * Transform3D(Basis(), Vector3(0, 0, 0.1)), Vector2(Brickwork.HOLES[kind].x * 2, Brickwork.HOLES[kind].z), "front door")
		var hole: Vector3 = Brickwork.HOLES.get(kind, Vector3.ZERO)
		_edge_wall(wall, Vector2(-1, 0), Vector2(1, STOREY), 0.0, Vector2(-Brickwork.THICK / 2, Brickwork.THICK / 2), [] as Array[float], Rect2(-hole.x, hole.y, hole.x * 2, hole.z - hole.y))
		give_look(wall, "college wall %d %d" % [kind, level], Brickwork.draw.bind(kind, 2.0, level, true))
		below = wall
	return below


## A section of the double wall, from the ground to the gutter between the roofs.
func _double_wall(x: int) -> Piece:
	const THICK := 2.0
	const HALF := 0.8
	const HEAD := 2.3
	var below: Piece = null
	for level in storeys:
		var wall := new_piece(level)
		wall.transform = place * Transform3D(Basis(), Vector3(x * 2 + 1, level * STOREY, MIDDLE * 2 + 1))
		wall.hp = 140
		wall.support = below
		if level == 0:
			wall.remains = "rubble"
		var pierced := Vector2i(x, level) in THROUGH
		if pierced:
			wall.called = "double wall"
			for side: float in [-1.0, 1.0]:
				wall.add_block(Vector3(1.0 - HALF, STOREY, THICK), Vector3(side * (1.0 + HALF) / 2, STOREY / 2, 0))
			wall.add_block(Vector3(HALF * 2, STOREY - HEAD, THICK), Vector3(0, (STOREY + HEAD) / 2, 0))
		else:
			wall.add_block(Vector3(2, STOREY, THICK), Vector3(0, STOREY / 2, 0))
		var last := level == storeys - 1
		give_look(wall, "double wall %s %s" % [pierced, last], func(m: Masonry) -> void:
			if pierced:
				for side: float in [-1.0, 1.0]:
					m.box(Vector3(1.0 - HALF, STOREY, THICK), Vector3(side * (1.0 + HALF) / 2, STOREY / 2, 0), Masonry.PLASTER)
				m.box(Vector3(2, STOREY - HEAD - 0.15, THICK), Vector3(0, (STOREY + HEAD + 0.15) / 2, 0), Masonry.PLASTER)
				m.arch(HALF, HEAD - 0.6, HEAD + 0.15, THICK + 0.04, Masonry.ASHLAR)
				m.box(Vector3(HALF * 2, 0.04, THICK), Vector3(0, 0.0, 0), Masonry.FLAGS)
			else:
				m.box(Vector3(2, STOREY, THICK), Vector3(0, STOREY / 2, 0), Masonry.PLASTER)
				m.box(Vector3(2, 0.95, THICK + 0.06), Vector3(0, 0.475, 0), Masonry.BOARDS)
			if last:
				m.box(Vector3(2, 0.10, THICK), Vector3(0, STOREY + 0.05, 0), Masonry.CANVAS, LEAD.lightened(0.25)))
		below = wall
	return below


## Part of a wall between two rooms, of oak and plaster.
func _partition(x: int, z: int, level: int) -> void:
	var door := z in INNER_DOORS
	var wall := new_piece(level)
	wall.indoors = true
	wall.hp = 25
	wall.transform = place * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x * 2, level * STOREY, z * 2 + 1))
	if door:
		_opening(wall, 0.0, 2.2, 0.8)
	else:
		wall.add_block(Vector3(2, WALL, 0.2), Vector3(0, WALL / 2, 0))
	give_look(wall, "college partition %s" % door, func(m: Masonry) -> void:
		if door:
			m.box(Vector3(2, WALL - 2.2, FILL), Vector3(0, (WALL + 2.2) / 2, 0), Masonry.PLASTER)
			m.beam(Vector3(-1, 2.27, 0), Vector3(1, 2.27, 0), 0.16, 0.24)
		else:
			m.box(Vector3(2, WALL, FILL), Vector3(0, WALL / 2, 0), Masonry.PLASTER)
			m.beam(Vector3(-1, 1.0, 0), Vector3(1, 1.0, 0), 0.14, FRAME)
			m.beam(Vector3(0, 0, 0), Vector3(0, WALL, 0), 0.13, FRAME)
		for side: float in [-0.9, 0.9]:
			m.beam(Vector3(side, 0, 0), Vector3(side, WALL, 0), 0.18, FRAME))


func _flight(house: int, level: int) -> void:
	if level == storeys - 1:
		return
	stairs = FLIGHTS[house]
	_stairs(level)
	# Those are made to stand against the back of a house. These have the double
	# wall behind them, which is in front of one house and at the back of the other.
	_map.pieces[-1].transform.origin += place.basis * Vector3(0, 0, 5.9 if house == 0 else HOUSES[1])


## One section of a roof. `side` is 0 for the slope towards the back, and 1 for the front.
func _slope(house: int, side: int, x: int) -> Piece:
	var roof := new_piece(storeys)
	roof.hp = 45
	var half := DEEP / 2
	var out := half + (EAVES if side == house else 0.2)
	var extent := Vector3(2, 0.14, out * Vector2(1, PITCH).length())
	var ridge := storeys * STOREY + 0.12 + half * PITCH
	var facing := 1.0 if side == 1 else -1.0
	var turn := Basis() if side == 1 else Basis(Vector3.UP, PI)
	roof.transform = place * Transform3D(turn * Basis(Vector3.RIGHT, atan(PITCH)), Vector3(x * 2 + 1, ridge - out * PITCH / 2, HOUSES[house] + half + facing * out / 2))
	roof.add_block(extent, Vector3.ZERO)
	_edge_roof(roof, extent, false, false)
	give_look(roof, "college roof %.1f" % out, _draw_roof.bind(extent, false, false))
	return roof


## Above one section of an end wall: part of a plain gable, or the low wall
## between the two.
func _end(side: int, i: int) -> Piece:
	var gable := new_piece(storeys)
	gable.transform = section_at(side, i, storeys * STOREY)
	if side == Side.LEFT:
		gable.transform = gable.transform.rotated_local(Vector3.UP, PI)
	var across := 1.0 if side == Side.LEFT else -1.0
	var height := func(x: float) -> float: return maxf(_roof_above(clampf(i * 2.0 + 1.0 + across * x, 0.0, size().y)), 0.0) + COPING
	var middle: float = height.call(0.0)
	gable.add_block(Vector3(2, middle, 0.3), Vector3(0, middle / 2, 0))
	give_look(gable, "college gable %d %d" % [side, i], _draw_end.bind(height))
	return gable


## Blind arches climb the gable between flat strips of brick.
func _draw_end(m: Masonry, height: Callable) -> void:
	const DEPTH := 0.36
	var left: float = height.call(-1.0)
	var right: float = height.call(1.0)
	for z: float in [-DEPTH / 2, DEPTH / 2]:
		var corners: Array[Vector3] = [Vector3(-1, 0, z), Vector3(1, 0, z), Vector3(1, right, z), Vector3(-1, left, z)]
		m.flat_wall(corners, Masonry.BRICK, Brickwork.RED)
	m.beam(Vector3(-1, left, 0), Vector3(1, right, 0), DEPTH + 0.16, 0.14, Masonry.ASHLAR, Vector3.UP)
	m.box(Vector3(2, 0.14, 0.12), Vector3(0, 0.10, DEPTH / 2 + 0.05), Masonry.BRICK, Brickwork.RED)
	for x: float in [-0.95, 0.0, 0.95]:
		var top: float = height.call(x) - 0.25
		if top > 0.4:
			m.box(Vector3(0.16, top, 0.09), Vector3(x, top / 2, DEPTH / 2 + 0.04), Masonry.BRICK, Brickwork.RED)
	for x: float in [-0.5, 0.5]:
		var top := minf(height.call(x - 0.4), height.call(x + 0.4)) - 0.55
		if top > 0.9:
			m.box(Vector3(0.44, top - 0.55, 0.03), Vector3(x, (top + 0.25) / 2, DEPTH / 2 + 0.01), Masonry.PLASTER, Color(0.93, 0.89, 0.82))
			m.disc(0.22, Transform3D(Basis(), Vector3(x, top - 0.15, DEPTH / 2 + 0.024)), Masonry.PLASTER, Color(0.93, 0.89, 0.82))


## A chimney through the ridge of one of the houses.
func _stack(house: int, x: int) -> void:
	var stack := new_piece(storeys)
	stack.hp = 60
	var tall := DEEP / 2 * PITCH + 1.7
	stack.transform = place * Transform3D(Basis(), Vector3(x * 2 + 1, storeys * STOREY, HOUSES[house] + DEEP / 2))
	stack.add_block(Vector3(0.8, tall, 1.2), Vector3(0, tall / 2, 0))
	give_look(stack, "college chimney", func(m: Masonry) -> void:
		m.box(Vector3(0.8, tall, 1.2), Vector3(0, tall / 2, 0), Masonry.BRICK, Brickwork.RED)
		_draw_chimney_top(m, tall, Vector2(0.8, 1.2)))

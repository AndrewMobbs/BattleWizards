class_name Rampart
extends Building
## One side of a castle's curtain wall: solid stone two storeys high, with a
## walk along the top behind battlements. It runs along x, and the outside is
## towards +z.

const THICK := 2.4
## The level that people on the wall walk are on.
const WALK := 2
const PARAPET := 0.42
## Length of the steps up to the walk, and of the landing at their head.
const FLIGHT := 8.0
const LANDING := 1.2

## The section with a small back gate through it, or -1.
var postern := -1
## Where steps up from the courtyard begin, in metres along x, or -1. They
## climb towards the far end.
var steps := -1.0
## The sections that end inside a corner tower which people can enter, and the
## end of each that is outside it: -1 or 1. The battlements stop short there,
## to leave its doorway clear.
var into_towers := {}


func _init() -> void:
	called = "wall"
	# One more than are drawn, so that the walk counts as somewhere to look out from.
	storeys = 3


func is_stone(_level: int) -> bool:
	return true


func size() -> Vector2:
	return Vector2(bays.x * 2.0, THICK)


func top() -> int:
	return WALK


## Its ends run into the corner towers, whose roofs are higher than the walk.
func level_at(p: Vector3) -> int:
	return super(p) if p.y < place.origin.y + WALK * STOREY + 2.0 else Piece.OUTSIDE


func encloses(p: Vector3) -> bool:
	return distance_to(p) == 0.0 and p.y > place.origin.y and p.y < place.origin.y + WALK * STOREY + 1.8


func has_rooms() -> bool:
	return false


func is_wall_walk() -> bool:
	return true


func build(map: BattleMap) -> void:
	_map = map
	for i in bays.x:
		var below: Piece = null
		for level in WALK:
			var length := _length(i, level)
			length.support = below
			below = length
		_battlement(i).support = below
	if steps >= 0.0:
		_steps()


func _place_for(i: int, level: int) -> Transform3D:
	return place * Transform3D(Basis(), Vector3(i * 2.0 + 1.0, level * STOREY, THICK / 2))


func _length(i: int, level: int) -> Piece:
	var length := new_piece(level)
	length.transform = _place_for(i, level)
	length.hp = 80
	if level == 0:
		length.remains = "rubble"
	if level == 0 and i == postern:
		const HALF := 0.8
		const HEAD := 2.3
		length.called = "postern"
		for x: float in [-1.0, 1.0]:
			length.add_block(Vector3(1.0 - HALF, STOREY, THICK), Vector3(x * (1.0 + HALF) / 2, STOREY / 2, 0))
		length.add_block(Vector3(HALF * 2, STOREY - HEAD, THICK), Vector3(0, (STOREY + HEAD) / 2, 0))
		give_look(length, "rampart postern", _draw_postern.bind(HALF, HEAD))
	else:
		length.add_block(Vector3(2, STOREY, THICK), Vector3(0, STOREY / 2, 0))
		var loop := level == 1 and i % 3 == 1
		give_look(length, "rampart %d %s" % [level, loop], _draw_length.bind(level, loop))
	return length


func _draw_length(m: Masonry, level: int, loop: bool) -> void:
	var low := -0.5 if level == 0 else 0.0
	var tall := STOREY - low
	m.box(Vector3(2, tall, THICK - 0.5), Vector3(0, low + tall / 2, 0.25), Masonry.ASHLAR)
	m.box(Vector3(2, tall, 0.5), Vector3(0, low + tall / 2, 0.25 - THICK / 2), Masonry.RUBBLE)
	var face := THICK / 2
	if level == 0:
		# The foot of the wall spreads, to throw stones outwards.
		var corners: Array[Vector3] = [Vector3(-1, -0.5, face + 0.42), Vector3(1, -0.5, face + 0.42), Vector3(1, 1.1, face), Vector3(-1, 1.1, face)]
		var uvs: Array[Vector2] = [Vector2(-0.5, 0.25), Vector2(0.5, 0.25), Vector2(0.5, -0.55), Vector2(-0.5, -0.55)]
		m.face(corners, uvs, Vector3(0, 0.25, 0.97), Masonry.ASHLAR)
		m.box(Vector3(2, 0.10, 0.14), Vector3(0, 1.12, face), Masonry.ASHLAR)
	else:
		m.box(Vector3(2, 0.14, 0.20), Vector3(0, STOREY - 0.12, face), Masonry.ASHLAR)
		m.box(Vector3(2, 0.12, THICK - 0.1), Vector3(0, STOREY - 0.04, 0), Masonry.FLAGS)
	if loop:
		draw_loop(m, Transform3D(Basis(), Vector3(0, 1.4, face)))


## An arrow loop in the shape of a cross.
static func draw_loop(m: Masonry, at: Transform3D) -> void:
	var dark := Color(0.05, 0.05, 0.06)
	m.block(Vector3(0.38, 1.6, 0.05), at, Masonry.ASHLAR)
	m.block(Vector3(0.09, 1.30, 0.07), at, Masonry.CANVAS, dark)
	m.block(Vector3(0.32, 0.09, 0.07), at * Transform3D(Basis(), Vector3(0, 0.18, 0)), Masonry.CANVAS, dark)


func _draw_postern(m: Masonry, half: float, head: float) -> void:
	for x: float in [-1.0, 1.0]:
		m.box(Vector3(1.0 - half, STOREY + 0.5, THICK), Vector3(x * (1.0 + half) / 2, STOREY / 2 - 0.25, 0), Masonry.ASHLAR)
	m.box(Vector3(half * 2, STOREY - head - 0.1, THICK), Vector3(0, (STOREY + head + 0.1) / 2, 0), Masonry.ASHLAR)
	m.arch(half, 1.55, head + 0.15, THICK + 0.06, Masonry.ASHLAR)
	m.box(Vector3(half * 2 + 0.2, 0.3, THICK + 0.2), Vector3(0, -0.13, 0), Masonry.FLAGS)
	# Its door stands open against the wall inside.
	m.block(Vector3(0.09, 2.0, 0.76), Transform3D(Basis(Vector3.UP, 0.12), Vector3(-half - 0.02, 1.02, -THICK / 2 - 0.42)), Masonry.BOARDS)


func _battlement(i: int) -> Piece:
	var wall := new_piece(WALK)
	wall.transform = _place_for(i, WALK)
	wall.hp = 45
	var z := THICK / 2 - PARAPET / 2
	if i in into_towers:
		const SHOWS := 0.6
		var stub := [Vector3(SHOWS, 0.95, PARAPET), Vector3(into_towers[i] * (1.0 - SHOWS / 2), 0.475, z)]
		wall.add_block(stub[0], stub[1])
		give_look(wall, "battlement stub %d" % into_towers[i], func(m: Masonry) -> void: m.box(stub[0], stub[1], Masonry.ASHLAR))
		return wall
	wall.add_block(Vector3(2, 0.95, PARAPET), Vector3(0, 0.475, z))
	wall.add_block(Vector3(1.1, 0.9, PARAPET), Vector3(0, 1.4, z))
	give_look(wall, "battlement", func(m: Masonry) -> void:
		m.box(Vector3(2, 0.95, PARAPET), Vector3(0, 0.475, z), Masonry.ASHLAR)
		draw_merlon(m, Transform3D(Basis(), Vector3(0, 0.95, z)), Vector2(1.1, 0.9)))
	return wall


## One tooth of the battlements, with a sloping cap.
static func draw_merlon(m: Masonry, at: Transform3D, wide: Vector2, deep := PARAPET) -> void:
	m.block(Vector3(wide.x, wide.y - 0.1, deep), at * Transform3D(Basis(), Vector3(0, (wide.y - 0.1) / 2, 0)), Masonry.ASHLAR)
	m.block(Vector3(wide.x + 0.12, 0.13, deep + 0.16), at * Transform3D(Basis(), Vector3(0, wide.y - 0.05, 0)), Masonry.ASHLAR)


## Stone steps against the inside of the wall.
func _steps() -> void:
	const WIDE := 1.8
	var rise := WALK * STOREY
	var flight := new_piece(0)
	flight.hp = 150
	flight.transform = place * Transform3D(Basis(), Vector3(steps, 0, -WIDE / 2))
	var angle := atan2(rise, FLIGHT)
	var length := Vector2(FLIGHT, rise).length()
	flight.add_block(Vector3(length, 0.3, WIDE), Vector3(FLIGHT / 2, rise / 2, 0) - Vector3(-sin(angle), cos(angle), 0) * 0.15, angle)
	flight.add_block(Vector3(LANDING, rise, WIDE), Vector3(FLIGHT + LANDING / 2, rise / 2, 0))
	# It is solid underneath, so nobody can walk in there or fall into it.
	const FILLING := 8
	for i in range(1, FILLING):
		var tall := i * rise / FILLING - 0.05
		flight.add_block(Vector3(FLIGHT / FILLING, tall, WIDE), Vector3((i + 0.5) * FLIGHT / FILLING, tall / 2, 0))
	give_look(flight, "wall steps", func(m: Masonry) -> void:
		const COUNT := 24
		var tread := FLIGHT / COUNT
		for i in COUNT:
			var tall := (i + 0.6) * rise / COUNT
			m.box(Vector3(tread, tall + 0.4, WIDE - 0.06), Vector3((i + 0.5) * tread, tall / 2 - 0.2, 0), Masonry.RUBBLE)
			m.box(Vector3(tread + 0.05, 0.08, WIDE), Vector3((i + 0.5) * tread, tall, 0), Masonry.FLAGS)
		m.box(Vector3(LANDING, rise + 0.3, WIDE - 0.06), Vector3(FLIGHT + LANDING / 2, rise / 2 - 0.2, 0), Masonry.RUBBLE)
		m.box(Vector3(LANDING, 0.08, WIDE), Vector3(FLIGHT + LANDING / 2, rise - 0.03, 0), Masonry.FLAGS))

class_name BellTower
extends Building
## The slender square tower at the back of the college, with a clock, a bell and
## a copper needle for a roof. The back door is at its foot. Its front is the
## side away from the house, and there is nothing above the porch but the clockwork.

const DOOR_HALF := 0.85
const NEEDLE := 8.5


func _init() -> void:
	called = "bell tower"
	bays = Vector2i(2, 2)
	storeys = 5
	ground = Walls.BRICK
	upper = Walls.BRICK


func dress(walls: Color, _roofs: Color, banners: Array, light: Color) -> void:
	super(walls, RoomTower.COPPER, banners, light)


func build(map: BattleMap) -> void:
	_map = map
	_slab_ground()
	var wide := size().x
	var front: Piece
	for side: int in [Side.LEFT, Side.RIGHT, Side.FRONT]:
		var kind := Brickwork.Kind.DOOR if side == Side.FRONT else Brickwork.Kind.LOOP
		var out: Vector3 = [Vector3.BACK, Vector3.LEFT, Vector3.RIGHT][side - 1]
		var wall := new_piece(0)
		wall.transform = place * Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), Vector3(wide / 2, 0, wide / 2) + out * (wide / 2 - Brickwork.THICK / 2))
		wall.outwards = _outwards(side)
		wall.hp = CollegeHouse.WALL_HP + 20
		wall.remains = "rubble"
		Brickwork.fill(wall, kind, wide, DOOR_HALF)
		if side == Side.FRONT:
			Door.hang(map, wall.transform * Transform3D(Basis(), Vector3(0, 0, 0.1)), Vector2(DOOR_HALF * 2, Brickwork.HOLES[kind].z), "back door")
		give_look(wall, "bell tower porch %d" % kind, Brickwork.draw.bind(kind, wide, 0, true, DOOR_HALF))
		front = wall
	var below := front
	for level in range(1, storeys + 1):
		var part := new_piece(level)
		part.transform = place * Transform3D(Basis(), Vector3(wide / 2, level * STOREY, wide / 2))
		part.hp = 140
		part.support = below
		part.add_block(Vector3(wide, STOREY if level < storeys else 1.0, wide), Vector3.UP * (STOREY if level < storeys else 1.0) / 2)
		give_look(part, "bell tower %d" % level, _draw_storey.bind(level, wide) if level < storeys else _draw_needle.bind(wide))
		below = part


func _draw_storey(m: Masonry, level: int, wide: float) -> void:
	m.box(Vector3(wide, STOREY, wide), Vector3(0, STOREY / 2, 0), Masonry.BRICK, Brickwork.RED)
	m.box(Vector3(wide + 0.16, 0.14, wide + 0.16), Vector3(0, STOREY - 0.07, 0), Masonry.ASHLAR)
	for i in 4:
		var around := Transform3D(Basis(Vector3.UP, i * PI / 2), Vector3.ZERO)
		var face := wide / 2 + 0.02
		if level == storeys - 1:
			# The bell hangs behind a pair of tall openings.
			for x: float in [-0.65, 0.65]:
				m.block(Vector3(0.75, 1.5, 0.05), around * Transform3D(Basis(), Vector3(x, 1.35, face)), Masonry.CANVAS, Color(0.05, 0.04, 0.05))
				m.disc(0.375, around * Transform3D(Basis(), Vector3(x, 2.1, face + 0.026)), Masonry.CANVAS, Color(0.05, 0.04, 0.05))
		elif level == storeys - 2:
			m.disc(1.0, around * Transform3D(Basis(), Vector3(0, 1.5, face)), Masonry.ASHLAR)
			m.disc(0.85, around * Transform3D(Basis(), Vector3(0, 1.5, face + 0.02)), Masonry.CANVAS, Color(0.10, 0.15, 0.30))
			for hour in 12:
				var turn := Basis(Vector3.BACK, hour * TAU / 12)
				m.block(Vector3(0.05, 0.16, 0.02), around * Transform3D(turn, Vector3(0, 1.5, face + 0.035) + turn * Vector3(0, 0.70, 0)), Masonry.CANVAS, Color("e0b84a"))
			for hand: Vector2 in [Vector2(0.42, 1.1), Vector2(0.62, -0.5)]:
				var turn := Basis(Vector3.BACK, hand.y)
				m.block(Vector3(0.05, hand.x, 0.02), around * Transform3D(turn, Vector3(0, 1.5, face + 0.05) + turn * Vector3(0, hand.x / 2, 0)), Masonry.CANVAS, Color("e0b84a"))
		else:
			m.block(Vector3(0.5, 1.2, 0.05), around * Transform3D(Basis(), Vector3(0, 1.5, face)), Masonry.CANVAS, Color(0.06, 0.07, 0.09))


func _draw_needle(m: Masonry, wide: float) -> void:
	m.box(Vector3(wide + 0.3, 0.5, wide + 0.3), Vector3(0, 0.25, 0), Masonry.BRICK, Brickwork.RED)
	var turned := Basis(Vector3.UP, PI / 4)
	var half := (wide + 0.5) / sqrt(2.0)
	# Broad eaves, an open lantern, and the needle.
	var ring := func(low: float, high: float, from: float, to: float) -> void:
		for i in 4:
			var a := turned * Vector3(sin(i * PI / 2), 0, cos(i * PI / 2))
			var b := turned * Vector3(sin((i + 1) * PI / 2), 0, cos((i + 1) * PI / 2))
			var corners: Array[Vector3] = [a * low + Vector3.UP * from, b * low + Vector3.UP * from, b * high + Vector3.UP * to, a * high + Vector3.UP * to]
			var uvs: Array[Vector2] = [Vector2(-low, -from) / 2, Vector2(low, -from) / 2, Vector2(high, -to) / 2, Vector2(-high, -to) / 2]
			m.face(corners, uvs, ((a + b).normalized() + Vector3.UP * (low - high) / (to - from)).normalized(), Masonry.TILES)
	ring.call(half, 1.05, 0.5, 2.2)
	for i in 8:
		var out := Vector3(sin(i * TAU / 8), 0, cos(i * TAU / 8)) * 0.85
		m.beam(out + Vector3.UP * 2.1, out + Vector3.UP * 3.6, 0.14, 0.14)
	m.ball(Vector3(0, 2.9, 0), 0.42, Color(0.72, 0.52, 0.22), 1.2)
	ring.call(1.35, 0.55, 3.5, 4.5)
	ring.call(0.55, 0.04, 4.5, NEEDLE + 2.0)
	m.beam(Vector3(0, NEEDLE + 1.8, 0), Vector3(0, NEEDLE + 3.2, 0), 0.06, 0.06)
	m.ball(Vector3(0, NEEDLE + 2.2, 0), 0.15, Color(0.75, 0.55, 0.22))

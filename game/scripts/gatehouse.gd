class_name Gatehouse
extends Building
## Two square towers with a vaulted passage between them, after the one at
## Bodiam. It faces +z, and its place is the back left corner.

const WIDE := 10.0
const DEEP := 6.0
## Half the width of the passage, and its height.
const HALF := 1.6
const HEAD := 3.0
## How far back the wall over the gate stands from the towers.
const RECESS := 1.0

## The colours of whoever holds the castle.
var colours: Array[Color] = [Color("8a2f2a"), Color("d8b55a")]
var glow := Color.BLACK


func _init() -> void:
	called = "gatehouse"
	storeys = 3


func size() -> Vector2:
	return Vector2(WIDE, DEEP)


func encloses(p: Vector3) -> bool:
	return distance_to(p) < 0.4 and p.y > place.origin.y and p.y < place.origin.y + storeys * STOREY + 1.8


func build(map: BattleMap) -> void:
	_map = map
	var below := {}
	for level in storeys:
		for side: float in [-1.0, 1.0]:
			for front in 2:
				var block := _piece(level)
				block.transform = _at(side * (HALF + WIDE / 2) / 2, level * STOREY, front)
				block.hp = 140
				if level == 0:
					block.remains = "rubble"
				var wide := WIDE / 2 - HALF
				block.add_block(Vector3(wide, STOREY, DEEP / 2), Vector3(0, STOREY / 2, 0))
				block.support = below.get(Vector2(side, front))
				below[Vector2(side, front)] = block
				_show(block, "gate tower %d %d %d" % [level, front, side], _draw_tower.bind(level, front, side, wide))
		for front in 2:
			var over := _piece(maxi(level, 0))
			over.transform = _at(0, level * STOREY, front)
			over.hp = 110
			over.support = below[Vector2(-1, front)]
			if level == 0:
				over.add_block(Vector3(HALF * 2, STOREY - HEAD + 0.15, DEEP / 2), Vector3(0, (STOREY + HEAD - 0.15) / 2, 0))
				over.called = "gate"
				_show(over, "gate arch %d" % front, _draw_arch.bind(front))
			else:
				over.add_block(Vector3(HALF * 2, STOREY, DEEP / 2 - RECESS), Vector3(0, STOREY / 2, -RECESS / 2 if front else RECESS / 2))
				_show(over, "over gate %d %d %s %s" % [level, front, glow, colours], _draw_over.bind(level, front))
			below[Vector2(0, front)] = over
	for side: float in [-1.0, 0.0, 1.0]:
		for front in 2:
			var crown := _piece(storeys)
			crown.transform = _at(side * (HALF + WIDE / 2) / 2, storeys * STOREY, front)
			crown.hp = 60
			crown.support = below[Vector2(side, front)]
			var wide := HALF * 2 if side == 0.0 else WIDE / 2 - HALF
			crown.add_block(Vector3(wide, 0.9, DEEP / 2), Vector3(0, 0.45, 0))
			_show(crown, "gate crown %d %d" % [side, front], _draw_top.bind(side, front, wide))


func _at(x: float, y: float, front: int) -> Transform3D:
	return place * Transform3D(Basis(), Vector3(WIDE / 2 + x, y, DEEP * (0.25 + 0.5 * front)))


func _draw_tower(m: Masonry, level: int, front: int, side: float, wide: float) -> void:
	var low := -0.5 if level == 0 else 0.0
	var tall := STOREY - low
	m.box(Vector3(wide, tall, DEEP / 2), Vector3(0, low + tall / 2, 0), Masonry.ASHLAR)
	var out := 1.0 if front else -1.0
	var face := DEEP / 4
	if level == 0:
		m.block(Vector3(wide + 0.3, 0.9, 0.3), Transform3D(Basis(), Vector3(0, -0.05, out * face)), Masonry.ASHLAR)
		m.block(Vector3(wide + 0.16, 0.14, 0.16), Transform3D(Basis(), Vector3(0, 0.45, out * face)), Masonry.ASHLAR)
	if level == 1:
		m.box(Vector3(wide + 0.14, 0.14, DEEP / 2 + 0.07), Vector3(0, STOREY - 0.07, out * 0.035), Masonry.ASHLAR)
	var around := Basis() if front else Basis(Vector3.UP, PI)
	if front and level < 2:
		Rampart.draw_loop(m, Transform3D(around, Vector3(0, 1.6, face)))
	else:
		_draw_light(m, Transform3D(around, Vector3(0, 1.5, out * face)))
	var outside := Basis(Vector3.UP, side * PI / 2)
	if level > 1:
		_draw_light(m, Transform3D(outside, Vector3(side * wide / 2, 1.5, 0)))


## A pair of narrow pointed windows under one hood.
func _draw_light(m: Masonry, at: Transform3D) -> void:
	m.block(Vector3(1.10, 1.45, 0.10), at, Masonry.ASHLAR)
	for x: float in [-0.24, 0.24]:
		m.block(Vector3(0.34, 1.0, 0.13), at * Transform3D(Basis(), Vector3(x, -0.08, 0)), Masonry.CANVAS, glow if glow != Color.BLACK else Color(0.06, 0.07, 0.09))
		m.block(Vector3(0.24, 0.24, 0.13), at * Transform3D(Basis(Vector3.BACK, PI / 4), Vector3(x, 0.42, 0)), Masonry.CANVAS, glow if glow != Color.BLACK else Color(0.06, 0.07, 0.09))
	m.block(Vector3(1.26, 0.12, 0.26), at * Transform3D(Basis(), Vector3(0, 0.76, 0)), Masonry.ASHLAR)


## The passage, seen from either end. The portcullis is drawn up into the arch.
func _draw_arch(m: Masonry, front: int) -> void:
	m.arch(HALF, 1.75, STOREY + 0.02, DEEP / 2 - RECESS * 2, Masonry.ASHLAR)
	m.box(Vector3(HALF * 2, 0.2, DEEP / 2), Vector3(0, -0.12, 0), Masonry.COBBLES)
	if front == 0:
		return
	var iron := Color(0.20, 0.20, 0.22)
	for i in 7:
		var x := (i - 3) * 0.44
		m.beam(Vector3(x, 2.02, -0.45), Vector3(x, STOREY, -0.45), 0.10, 0.10)
		m.limb(Vector3(x, 2.06, -0.45), Vector3(x, 1.84, -0.45), 0.07, 0.0, 4, Masonry.CANVAS, iron)
	for y: float in [2.25, 2.65]:
		m.beam(Vector3(-HALF, y, -0.45), Vector3(HALF, y, -0.45), 0.10, 0.13)
	# The doors stand open against the sides.
	for x: float in [-1.0, 1.0]:
		m.block(Vector3(0.12, 2.3, 1.4), Transform3D(Basis(), Vector3(x * (HALF - 0.09), 1.2, -0.1)), Masonry.BOARDS)
		for y: float in [0.5, 1.9]:
			m.block(Vector3(0.15, 0.09, 1.3), Transform3D(Basis(), Vector3(x * (HALF - 0.10), y, -0.1)), Masonry.CANVAS, iron)


func _draw_over(m: Masonry, level: int, front: int) -> void:
	var out := 1.0 if front else -1.0
	var face := DEEP / 4 - RECESS
	m.box(Vector3(HALF * 2, STOREY, DEEP / 2 - RECESS), Vector3(0, STOREY / 2, -out * RECESS / 2), Masonry.ASHLAR)
	var around := Basis() if front else Basis(Vector3.UP, PI)
	if level == 2:
		_draw_light(m, Transform3D(around, Vector3(0, 1.6, out * face)))
	elif front:
		draw_shield(m, Transform3D(around, Vector3(0, 1.75, face + 0.05)), 1.0, colours)
		for x: float in [-1.05, 1.05]:
			draw_shield(m, Transform3D(around, Vector3(x, 1.75, face + 0.05)), 0.62, [colours[1], colours[0]])
	else:
		_draw_light(m, Transform3D(around, Vector3(0, 1.5, out * face)))


## A coat of arms in a stone frame: quartered in two colours.
static func draw_shield(m: Masonry, at: Transform3D, scale: float, dyes: Array) -> void:
	m.block(Vector3(0.95, 1.25, 0.08) * scale, at * Transform3D(Basis(), Vector3(0, -0.05 * scale, 0)), Masonry.ASHLAR)
	for i in 4:
		var x := (-0.17 if i % 2 == 0 else 0.17) * scale
		var y := (0.22 if i < 2 else -0.14) * scale
		var corners: Array[Vector3] = [Vector3(x - 0.17 * scale, y + 0.2 * scale, 0.09), Vector3(x + 0.17 * scale, y + 0.2 * scale, 0.09), Vector3(x + 0.17 * scale, y - 0.16 * scale, 0.09), Vector3(x - 0.17 * scale, y - 0.16 * scale, 0.09)]
		if i >= 2:
			# The foot of the shield comes to a point.
			corners[2 if i == 2 else 3].y -= 0.26 * scale
			corners[3 if i == 2 else 2].y += 0.06 * scale
		var uvs: Array[Vector2] = []
		for corner in corners:
			uvs.append(Vector2(corner.x, corner.y))
		var placed: Array[Vector3] = []
		for corner in corners:
			placed.append(at * corner)
		m.face(placed, uvs, at.basis.z, Masonry.CANVAS, dyes[0 if i in [0, 3] else 1])


func _draw_top(m: Masonry, side: float, front: int, wide: float) -> void:
	var out := 1.0 if front else -1.0
	var forward := 0.45 if side != 0.0 else 0.4 - RECESS
	var edge := DEEP / 4 + forward
	m.box(Vector3(wide - 0.04, 0.14, DEEP / 2 + forward - 0.12), Vector3(0, 0.0, out * (forward / 2 - 0.06)), Masonry.FLAGS)
	# Corbels carry the battlements forward, with gaps between to drop things through.
	var count := roundi(wide / 0.55)
	for i in count:
		var x := -wide / 2 + (i + 0.5) * wide / count
		for step in 3:
			m.block(Vector3(0.26, 0.24, 0.24 + step * 0.16), Transform3D(Basis(), Vector3(x, -0.72 + step * 0.23, out * (edge - 0.38 + step * 0.06))), Masonry.ASHLAR)
	m.box(Vector3(wide, 0.95, 0.40), Vector3(0, 0.42, out * (edge - 0.2)), Masonry.ASHLAR)
	var teeth := maxi(roundi(wide / 1.65), 1)
	for i in teeth:
		var x := -wide / 2 + (i + 0.5) * wide / teeth
		Rampart.draw_merlon(m, Transform3D(Basis(), Vector3(x, 0.88, out * (edge - 0.2))), Vector2(0.95, 0.95), 0.40)
	if side != 0.0:
		var edge_x := side * (wide / 2 - 0.02)
		m.box(Vector3(0.40, 0.95, DEEP / 2 + forward), Vector3(edge_x, 0.42, out * forward / 2), Masonry.ASHLAR)
		for z: float in [-0.75, 0.75]:
			Rampart.draw_merlon(m, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(edge_x, 0.88, z)), Vector2(0.95, 0.95), 0.40)

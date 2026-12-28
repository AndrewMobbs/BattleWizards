class_name DarkSchool
extends RefCounted
## Fits out the school of dark magic in the Foe's palace: benches before a
## master's desk, a circle on the floor where things are called up, shelves of
## chained books, and a table for studying the dead. Everything is placed from
## the back left corner of the building, as its walls are.

const IRON := Color(0.10, 0.10, 0.11)
const BONE := Color(0.66, 0.61, 0.49)
const CHALK := Color(0.62, 0.72, 0.55)
const WITCHLIGHT := Color(0.60, 0.88, 0.36)
const COVERS: Array[Color] = [Color("3a1f1a"), Color("23202e"), Color("2a3324"), Color("4a3a22"), Color("40141c"), Color("1d2b33")]
## The circle, and its radius.
const CIRCLE := Vector2(8.6, 3.7)
const REACH := 1.7

var _map: BattleMap
var _school: Building


func _init(map: BattleMap, school: Building) -> void:
	_map = map
	_school = school


func furnish() -> void:
	_board()
	var dais := _put(Vector2(1.15, 4.0), 0.0, 60, Vector3(2.0, 0.2, 4.6))
	_school.give_look(dais, "school dais", func(m: Masonry) -> void: m.box(Vector3(2.0, 0.2, 4.6), Vector3(0, 0.1, 0), Masonry.BOARDS, Color(0.6, 0.55, 0.55)))
	var desk := _put(Vector2(1.75, 4.0), PI / 2, 14, Vector3(1.5, 1.15, 0.6))
	desk.position.y += 0.2
	_school.give_look(desk, "master's desk", _draw_desk)
	for x: float in [4.3, 5.75]:
		for z: float in [2.3, 5.4]:
			var bench := _put(Vector2(x, z), PI / 2, 12, Vector3(2.1, 0.85, 0.55))
			_school.give_look(bench, "school bench %d" % int(z), _draw_bench)
	for i in 5:
		var shelves := _put(Vector2(4.2 + i * 2.05, 0.42), 0.0, 16, Vector3(1.9, 2.5, 0.45))
		_school.give_look(shelves, "bookshelves %d" % (i % 3), _draw_shelves)
	var table := _put(Vector2(12.2, 1.9), PI / 2, 20, Vector3(2.0, 0.95, 0.8))
	_school.give_look(table, "dissecting table", _draw_table)
	var jars := _put(Vector2(13.55, 1.6), -PI / 2, 12, Vector3(1.8, 1.6, 0.4))
	_school.give_look(jars, "specimens", _draw_specimens)
	_circle()
	for x: float in [4.8, 11.4]:
		_lamp(Vector2(x, 4.0))


func _at(x: float, y: float, z: float) -> Vector3:
	return _school.place * Vector3(x, y, z)


## `size` is that of what blocks the way.
func _put(at: Vector2, turn: float, hp: int, size: Vector3) -> Piece:
	var piece := _school.new_piece(0)
	piece.indoors = true
	piece.transform = _school.place * Transform3D(Basis(Vector3.UP, turn), Vector3(at.x, 0, at.y))
	piece.hp = hp
	piece.add_block(size, Vector3.UP * size.y / 2)
	return piece


## A great slate on the end wall, with the figure for a summoning worked out on it.
func _board() -> void:
	var board := _put(Vector2(0.30, 4.0), PI / 2, 12, Vector3(3.6, 2.7, 0.2))
	_school.give_look(board, "school slate", func(m: Masonry) -> void:
		m.block(Vector3(3.3, 1.7, 0.06), Transform3D(Basis(), Vector3(0, 1.95, 0)), Masonry.CANVAS, Color(0.045, 0.05, 0.055))
		for y: float in [1.07, 2.83]:
			m.beam(Vector3(-1.75, y, 0.02), Vector3(1.75, y, 0.02), 0.13, 0.14)
		for x: float in [-1.7, 1.7]:
			m.beam(Vector3(x, 0.0, 0.02), Vector3(x, 2.9, 0.02), 0.13, 0.14)
		var middle := Vector3(-0.55, 1.95, 0.045)
		for r: float in [0.68, 0.56]:
			_ring(m, middle, r, 0.010, Basis(Vector3.RIGHT, PI / 2), CHALK)
		_star(m, middle, 0.56, 0.010, Basis(Vector3.RIGHT, PI / 2), CHALK)
		# Notes beside it, in a hand nobody else can read.
		for row in 8:
			var x := 0.35
			while x < 1.4:
				var wide := m.random(0.05, 0.17)
				m.block(Vector3(wide, 0.025, 0.01), Transform3D(Basis(Vector3.BACK, m.random(-0.12, 0.12)), Vector3(x + wide / 2, 2.60 - row * 0.18, 0.04)), Masonry.CANVAS, CHALK)
				x += wide + 0.05)


func _draw_desk(m: Masonry) -> void:
	var dark := Color(0.5, 0.45, 0.42)
	m.box(Vector3(1.4, 0.98, 0.5), Vector3(0, 0.49, 0), Masonry.BOARDS, dark)
	m.block(Vector3(1.6, 0.07, 0.72), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 1.03, 0)), Masonry.BOARDS, dark)
	for x: float in [-0.68, 0.68]:
		m.beam(Vector3(x, 0, 0.22), Vector3(x, 1.0, 0.22), 0.11, 0.11)
	_draw_open_book(m, Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(-0.1, 1.09, 0)))
	_draw_skull(m, Vector3(0.58, 1.14, 0.05))
	_draw_candle(m, Vector3(-0.66, 1.08, 0.05), 0.22)


func _draw_open_book(m: Masonry, at: Transform3D) -> void:
	for x: float in [-1.0, 1.0]:
		m.block(Vector3(0.27, 0.04, 0.38), at * Transform3D(Basis(Vector3.BACK, x * 0.10), Vector3(x * 0.135, 0.02, 0)), Masonry.CANVAS, Color("c9bb95"))
		for row in 6:
			m.block(Vector3(0.19, 0.004, 0.012), at * Transform3D(Basis(Vector3.BACK, x * 0.10), Vector3(x * 0.135, 0.043, -0.13 + row * 0.05)), Masonry.CANVAS, Color("3a2420"))


func _draw_skull(m: Masonry, at: Vector3) -> void:
	m.ball(at, 0.105, BONE, 0.95)
	m.block(Vector3(0.11, 0.07, 0.09), Transform3D(Basis(), at + Vector3(0, -0.09, 0.05)), Masonry.CANVAS, BONE.darkened(0.15))
	for x: float in [-0.04, 0.04]:
		m.ball(at + Vector3(x, 0.0, 0.085), 0.028, Color(0.03, 0.02, 0.02))


func _draw_candle(m: Masonry, at: Vector3, tall: float) -> void:
	m.limb(at, at + Vector3.UP * tall, 0.035, 0.028, 7, Masonry.CANVAS, Color("cfc7a6"))
	m.limb(at + Vector3.UP * tall, at + Vector3.UP * (tall + 0.10), 0.022, 0.0, 6, Masonry.CANVAS, WITCHLIGHT)


## A long desk with a seat behind it, and what the pupils have left there.
func _draw_bench(m: Masonry) -> void:
	m.block(Vector3(2.1, 0.06, 0.48), Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3(0, 0.80, -0.05)), Masonry.BOARDS)
	m.box(Vector3(2.0, 0.55, 0.05), Vector3(0, 0.48, -0.20), Masonry.BOARDS)
	m.box(Vector3(2.1, 0.06, 0.28), Vector3(0, 0.44, 0.48), Masonry.BOARDS)
	for x: float in [-0.92, 0.92]:
		m.box(Vector3(0.08, 0.80, 0.42), Vector3(x, 0.40, -0.05), Masonry.OAK)
		m.box(Vector3(0.08, 0.44, 0.24), Vector3(x, 0.22, 0.48), Masonry.OAK)
	_draw_open_book(m, Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3(m.random(-0.7, -0.3), 0.84, -0.03)))
	_draw_candle(m, Vector3(m.random(-0.1, 0.1), 0.83, -0.1), 0.14)
	for i in 3:
		var dye := COVERS[int(m.random(0, 5.9))]
		m.block(Vector3(0.24, 0.05, 0.32), Transform3D(Basis(Vector3.UP, m.random(-0.4, 0.4)), Vector3(0.62, 0.86 + i * 0.05, -0.04)), Masonry.CANVAS, dye)


func _draw_shelves(m: Masonry) -> void:
	var dark := Color(0.45, 0.40, 0.40)
	m.box(Vector3(1.9, 2.5, 0.05), Vector3(0, 1.25, -0.19), Masonry.BOARDS, dark)
	for x: float in [-0.93, 0.93]:
		m.box(Vector3(0.07, 2.5, 0.42), Vector3(x, 1.25, 0), Masonry.BOARDS, dark)
	for row in 6:
		var y := 0.10 + row * 0.47
		m.box(Vector3(1.86, 0.05, 0.42), Vector3(0, y, 0), Masonry.BOARDS, dark)
		if row == 5:
			break
		var x := -0.88
		while x < 0.80:
			if m.random(0, 1) < 0.10:
				# A gap, with something kept in it.
				if m.random(0, 1) < 0.5:
					_draw_skull(m, Vector3(x + 0.14, y + 0.16, 0.05))
				x += 0.30
				continue
			var thick := m.random(0.05, 0.11)
			var tall := m.random(0.26, 0.38)
			var lean := m.random(-0.05, 0.05)
			m.block(Vector3(thick, tall, 0.27), Transform3D(Basis(Vector3.BACK, lean), Vector3(x + thick / 2, y + 0.03 + tall / 2, 0.0)), Masonry.CANVAS, COVERS[int(m.random(0, 5.9))].lightened(m.random(0.0, 0.12)))
			x += thick + 0.012
		# The rod that the books are chained to.
		m.block(Vector3(1.8, 0.02, 0.02), Transform3D(Basis(), Vector3(0, y + 0.05, 0.21)), Masonry.CANVAS, IRON)


## Bare bones laid out in order on a slab.
func _draw_table(m: Masonry) -> void:
	m.box(Vector3(2.1, 0.14, 0.85), Vector3(0, 0.86, 0), Masonry.ASHLAR)
	for x: float in [-0.7, 0.7]:
		m.box(Vector3(0.35, 0.80, 0.55), Vector3(x, 0.40, 0), Masonry.ASHLAR)
	var y := 0.96
	m.ball(Vector3(-0.84, y + 0.05, 0), 0.10, BONE, 0.9)
	m.limb(Vector3(-0.74, y, 0), Vector3(0.05, y, 0), 0.022, 0.026, 5, Masonry.CANVAS, BONE)
	for i in 7:
		var x := -0.62 + i * 0.065
		var wide := 0.17 - absf(i - 3) * 0.012
		for z: float in [-1.0, 1.0]:
			m.limb(Vector3(x, y + 0.02, 0), Vector3(x + 0.02, y + 0.09, z * wide * 0.7), 0.010, 0.010, 4, Masonry.CANVAS, BONE)
			m.limb(Vector3(x + 0.02, y + 0.09, z * wide * 0.7), Vector3(x + 0.03, y, z * wide), 0.010, 0.008, 4, Masonry.CANVAS, BONE)
	m.block(Vector3(0.12, 0.05, 0.24), Transform3D(Basis(), Vector3(0.08, y + 0.01, 0)), Masonry.CANVAS, BONE)
	for z: float in [-1.0, 1.0]:
		m.limb(Vector3(-0.66, y, z * 0.18), Vector3(-0.36, y, z * 0.26), 0.018, 0.016, 5, Masonry.CANVAS, BONE)
		m.limb(Vector3(-0.35, y, z * 0.26), Vector3(-0.08, y, z * 0.30), 0.014, 0.012, 5, Masonry.CANVAS, BONE)
		m.limb(Vector3(0.12, y, z * 0.10), Vector3(0.50, y, z * 0.13), 0.024, 0.020, 5, Masonry.CANVAS, BONE)
		m.limb(Vector3(0.52, y, z * 0.13), Vector3(0.88, y, z * 0.12), 0.018, 0.014, 5, Masonry.CANVAS, BONE)


## Things in jars, some of which have eyes.
func _draw_specimens(m: Masonry) -> void:
	for y: float in [0.5, 1.05, 1.6]:
		m.box(Vector3(1.8, 0.05, 0.38), Vector3(0, y, 0), Masonry.BOARDS, Color(0.5, 0.45, 0.45))
		var x := -0.75
		while x < 0.8:
			var wide := m.random(0.07, 0.11)
			var tall := m.random(0.20, 0.32)
			var brew := Color("5d6b2c") if m.random(0, 1) < 0.6 else Color("5a3a20")
			m.limb(Vector3(x, y + 0.03, 0), Vector3(x, y + 0.03 + tall, 0), wide, wide, 9, Masonry.CANVAS, brew)
			m.limb(Vector3(x, y + 0.03 + tall, 0), Vector3(x, y + 0.08 + tall, 0), wide * 0.9, 0.0, 9, Masonry.CANVAS, Color("8d7a55"))
			if m.random(0, 1) < 0.5:
				m.ball(Vector3(x, y + 0.03 + tall * 0.5, wide * 0.92), 0.032, Color("d8d4b8"))
				m.ball(Vector3(x, y + 0.03 + tall * 0.5, wide * 0.92 + 0.024), 0.014, Color(0.03, 0.03, 0.03))
			x += wide * 2 + m.random(0.06, 0.18)
	for x: float in [-0.88, 0.88]:
		m.box(Vector3(0.05, 1.65, 0.38), Vector3(x, 0.82, 0), Masonry.OAK)


## Nothing in the way of anyone's feet, though they may not care to cross it.
func _circle() -> void:
	var marks := MeshInstance3D.new()
	marks.mesh = Masonry.shape("summoning circle", func(m: Masonry) -> void:
		for r: float in [REACH, REACH - 0.28]:
			_ring(m, Vector3.ZERO, r, 0.022, Basis(), Color.WHITE)
		_star(m, Vector3.ZERO, REACH - 0.28, 0.018, Basis(), Color.WHITE)
		_ring(m, Vector3.ZERO, 0.42, 0.016, Basis(), Color.WHITE)
		# Runes between the two rings.
		for i in 18:
			var turn := Basis(Vector3.UP, i * TAU / 18)
			var at := turn * Vector3(0, 0, REACH - 0.14)
			m.block(Vector3(0.022, 0.012, 0.17), Transform3D(turn, at), Masonry.CANVAS, Color.WHITE)
			m.block(Vector3(0.10, 0.012, 0.020), Transform3D(turn * Basis(Vector3.UP, m.random(-0.9, 0.9)), at + turn * Vector3(0.03, 0, m.random(-0.06, 0.06))), Masonry.CANVAS, Color.WHITE))
	marks.material_override = Effects.glow(WITCHLIGHT.darkened(0.25), 1.6)
	marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_map.add_child(marks)
	marks.transform = _school.place * Transform3D(Basis(), Vector3(CIRCLE.x, 0.012, CIRCLE.y))
	var candles := MeshInstance3D.new()
	candles.mesh = Masonry.shape("circle candles", func(m: Masonry) -> void:
		for i in 5:
			var out := Vector3(sin(i * TAU / 5), 0, cos(i * TAU / 5)) * (REACH + 0.16)
			for k in 3:
				_draw_candle(m, out + Vector3(m.random(-0.12, 0.12), 0, m.random(-0.12, 0.12)), m.random(0.08, 0.26)))
	candles.material_override = Masonry.material("scenery")
	_map.add_child(candles)
	candles.transform = marks.transform
	_light(_at(CIRCLE.x, 1.1, CIRCLE.y), 1.6, 7.0)


func _light(at: Vector3, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = WITCHLIGHT.lerp(Color.WHITE, 0.25)
	light.light_energy = energy
	light.omni_range = reach
	_map.add_child(light)
	light.position = at


static func _ring(m: Masonry, middle: Vector3, radius: float, thick: float, turn: Basis, tint: Color) -> void:
	for i in 40:
		var a := middle + turn * Vector3(cos(i * TAU / 40), 0, sin(i * TAU / 40)) * radius
		var b := middle + turn * Vector3(cos((i + 1) * TAU / 40), 0, sin((i + 1) * TAU / 40)) * radius
		m.limb(a, b, thick, thick, 4, Masonry.CANVAS, tint)


## A seven-pointed star, drawn in one line.
static func _star(m: Masonry, middle: Vector3, radius: float, thick: float, turn: Basis, tint: Color) -> void:
	for i in 7:
		var a := middle + turn * Vector3(sin(i * TAU / 7), 0, cos(i * TAU / 7)) * radius
		var b := middle + turn * Vector3(sin((i + 3) * TAU / 7), 0, cos((i + 3) * TAU / 7)) * radius
		m.limb(a, b, thick, thick, 4, Masonry.CANVAS, tint)


## An iron ring of candles, hung from the roof on a chain.
func _lamp(at: Vector2) -> void:
	const HEIGHT := 3.6
	var lamp := _school.new_piece(1)
	lamp.indoors = true
	lamp.transform = _school.place * Transform3D(Basis(), Vector3(at.x, HEIGHT, at.y))
	_school.give_look(lamp, "school lamp", func(m: Masonry) -> void:
		m.limb(Vector3(0, 0.7, 0), Vector3(0, _school.storeys * Building.STOREY - HEIGHT + 3.0, 0), 0.025, 0.025, 4, Masonry.CANVAS, IRON)
		_ring(m, Vector3.ZERO, 0.75, 0.035, Basis(), IRON)
		for i in 8:
			var out := Vector3(cos(i * TAU / 8), 0, sin(i * TAU / 8)) * 0.75
			if i % 2 == 0:
				m.limb(out, Vector3(0, 0.75, 0), 0.016, 0.016, 4, Masonry.CANVAS, IRON)
			_draw_candle(m, out, 0.17))
	_light(lamp.position + Vector3.UP * 0.3, 1.1, 8.0)

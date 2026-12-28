class_name CollegeRooms
extends RefCounted
## Fits out the college: the lamp that keeps the Foe away in the hall behind the
## front door, a kitchen, a lecture room, a library all along the first floor, and
## beds under the roof. Everything is placed from the back left corner of the house.

const COVERS: Array[Color] = [Color("7a2f26"), Color("2c4a6e"), Color("3f6140"), Color("8a6a34"), Color("5a3458"), Color("a08a5c")]
const GOLD := Color("d9aa45")
const LAMPLIGHT := Color(1.0, 0.78, 0.42)
## Where the lamp stands: opposite the front door, against the double wall.
const LAMP := Vector2(15.0, 11.0)

var _house: CollegeHouse


func _init(house: CollegeHouse) -> void:
	_house = house


func furnish() -> void:
	_lamp()
	# The ground floor: the hall, the lecture room, the kitchen and the stores.
	for x: float in [11.4, 18.6]:
		_put("college bench", _draw_bench, Vector2(x, 17.3), 0, 0.0, 12, Vector3(1.9, 0.5, 0.45))
	for x: float in [22.4, 24.4]:
		for z: float in ([11.4, 16.4] if x < 24.0 else [11.4]):
			_put("college desk", _draw_desk, Vector2(x, z), 0, PI / 2, 14, Vector3(1.9, 0.85, 0.7))
	_put("college lectern", _draw_lectern, Vector2(27.0, 11.4), 0, -PI / 2, 12, Vector3(0.7, 1.25, 0.6))
	for at: Vector2 in [Vector2(4.6, 3.2), Vector2(7.2, 3.2), Vector2(12.0, 4.6)]:
		_put("college table", _draw_table, at, 0, PI / 2, 20, Vector3(2.2, 0.85, 0.95))
	for x: float in [22.0, 24.2, 28.4]:
		_put("college chest", _draw_chest, Vector2(x, 1.0), 0, 0.0, 18, Vector3(1.3, 0.75, 0.7))
	# The library. Shelves stand out from the walls, with alcoves between them.
	for x: float in [11.5, 14.6, 18.4, 21.6, 24.4, 27.2]:
		_shelves(Vector2(x, 11.0), PI / 2)
	for x: float in [12.4, 17.6]:
		_shelves(Vector2(x, 16.7), PI / 2)
	for x: float in [1.4, 3.6, 5.8]:
		_shelves(Vector2(x, 1.4), PI / 2)
	for at: Vector2 in [Vector2(15.0, 14.6), Vector2(22.6, 15.4), Vector2(4.0, 5.2)]:
		_put("college table", _draw_table, at, 1, 0.0, 20, Vector3(2.2, 0.85, 0.95))
	for x: float in [11.4, 17.4]:
		_put("college desk", _draw_desk, Vector2(x, 4.4), 1, PI / 2, 14, Vector3(1.9, 0.85, 0.7))
	_put("orrery", _draw_orrery, Vector2(14.6, 4.0), 1, 0.0, 14, Vector3(0.9, 1.4, 0.9))
	# Beds under the roof.
	for x: float in [1.4, 4.0, 6.6, 11.6, 14.2, 18.4]:
		_put("college bed", _draw_bed, Vector2(x, 1.5), 2, 0.0, 12, Vector3(1.0, 0.6, 2.0))
	for x: float in [11.6, 14.2, 18.4, 21.6, 24.2]:
		_put("college bed", _draw_bed, Vector2(x, 16.5), 2, PI, 12, Vector3(1.0, 0.6, 2.0))
	for x: float in [13.0, 26.6]:
		_put("college chest", _draw_chest, Vector2(x, 10.8), 2, 0.0, 18, Vector3(1.3, 0.75, 0.7))


func _put(named: String, draw: Callable, at: Vector2, level: int, turn: float, hp: int, size: Vector3) -> Piece:
	var piece := _house.furnish(at, level, turn, hp, size)
	_house.give_look(piece, named, draw)
	return piece


func _shelves(at: Vector2, turn: float) -> void:
	_put("college shelves %d" % (int(at.x) % 3), _draw_shelves, at, 1, turn, 18, Vector3(1.9, 2.3, 0.5))


## Every group that leaves carries a candle lit from this. See Realm.light_at.
func _lamp() -> void:
	var lamp := _put("the lamp", _draw_lamp, LAMP, 0, 0.0, 60, Vector3(1.0, 1.1, 1.0))
	lamp.called = "lamp"
	var flame := MeshInstance3D.new()
	flame.mesh = Masonry.shape("lamp flame", func(m: Masonry) -> void:
		m.ball(Vector3(0, 1.78, 0), 0.13, Color.WHITE, 1.3)
		m.limb(Vector3(0, 1.80, 0), Vector3(0, 2.20, 0), 0.12, 0.0, 10, Masonry.CANVAS))
	flame.material_override = Matter.glow(LAMPLIGHT, 2.2)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp.add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = LAMPLIGHT
	light.light_energy = 2.2
	light.omni_range = 11.0
	light.position.y = 2.2
	lamp.add_child(light)


func _draw_lamp(m: Masonry) -> void:
	m.drum(0.62, 0.56, 0.0, 0.22, Masonry.ASHLAR, Color.WHITE, 16)
	m.disc(0.56, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.UP * 0.22), Masonry.ASHLAR)
	m.drum(0.34, 0.28, 0.22, 0.95, Masonry.ASHLAR, Color.WHITE, 16)
	m.drum(0.30, 0.50, 0.95, 1.10, Masonry.ASHLAR, Color.WHITE, 16)
	m.disc(0.50, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.UP * 1.10), Masonry.ASHLAR)
	# A golden bowl in a cage of eight ribs, with a crown.
	m.drum(0.12, 0.36, 1.12, 1.45, Masonry.CANVAS, GOLD, 16)
	m.drum(0.36, 0.30, 1.45, 1.55, Masonry.CANVAS, GOLD, 16)
	for i in 8:
		var out := Vector3(sin(i * TAU / 8), 0, cos(i * TAU / 8))
		m.limb(out * 0.34 + Vector3.UP * 1.5, out * 0.42 + Vector3.UP * 2.0, 0.022, 0.022, 5, Masonry.CANVAS, GOLD)
		m.limb(out * 0.42 + Vector3.UP * 2.0, out * 0.10 + Vector3.UP * 2.42, 0.022, 0.022, 5, Masonry.CANVAS, GOLD)
	m.ball(Vector3(0, 2.5, 0), 0.11, GOLD)


func _draw_book(m: Masonry, at: Vector3) -> void:
	for x: float in [-1.0, 1.0]:
		m.block(Vector3(0.22, 0.04, 0.32), Transform3D(Basis(Vector3.BACK, x * 0.10), at + Vector3(x * 0.11, 0.02, 0)), Masonry.CANVAS, Color("e2d6b4"))


func _draw_bench(m: Masonry) -> void:
	m.box(Vector3(1.9, 0.07, 0.42), Vector3(0, 0.46, 0), Masonry.BOARDS)
	for x: float in [-0.8, 0.8]:
		m.box(Vector3(0.08, 0.44, 0.36), Vector3(x, 0.22, 0), Masonry.OAK)


func _draw_desk(m: Masonry) -> void:
	m.box(Vector3(1.9, 0.07, 0.55), Vector3(0, 0.80, -0.08), Masonry.BOARDS)
	m.box(Vector3(1.8, 0.45, 0.05), Vector3(0, 0.54, -0.26), Masonry.BOARDS)
	m.box(Vector3(1.8, 0.06, 0.26), Vector3(0, 0.44, 0.42), Masonry.BOARDS)
	for x: float in [-0.85, 0.85]:
		m.box(Vector3(0.08, 0.80, 0.48), Vector3(x, 0.40, -0.08), Masonry.OAK)
		m.box(Vector3(0.08, 0.44, 0.22), Vector3(x, 0.22, 0.42), Masonry.OAK)
	_draw_book(m, Vector3(-0.45, 0.84, -0.06))
	for i in 3:
		m.block(Vector3(0.24, 0.05, 0.32), Transform3D(Basis(Vector3.UP, m.random(-0.4, 0.4)), Vector3(0.5, 0.87 + i * 0.05, -0.06)), Masonry.CANVAS, COVERS[i])


func _draw_lectern(m: Masonry) -> void:
	m.box(Vector3(0.6, 0.12, 0.5), Vector3(0, 0.06, 0), Masonry.OAK)
	m.beam(Vector3(0, 0.1, 0), Vector3(0, 1.05, 0), 0.16, 0.16)
	m.block(Vector3(0.66, 0.06, 0.52), Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, 1.12, 0)), Masonry.BOARDS)
	_draw_book(m, Vector3(0, 1.18, 0))


func _draw_table(m: Masonry) -> void:
	m.box(Vector3(2.2, 0.08, 0.95), Vector3(0, 0.80, 0), Masonry.BOARDS)
	for x: float in [-0.9, 0.9]:
		for z: float in [-0.34, 0.34]:
			m.beam(Vector3(x, 0, z), Vector3(x, 0.78, z), 0.11, 0.11)
		m.beam(Vector3(x, 0.16, -0.34), Vector3(x, 0.16, 0.34), 0.08, 0.08, Masonry.OAK, Vector3.UP)
	m.beam(Vector3(-0.9, 0.16, 0), Vector3(0.9, 0.16, 0), 0.08, 0.08)
	_draw_book(m, Vector3(-0.5, 0.84, 0.1))
	m.limb(Vector3(0.3, 0.84, -0.2), Vector3(0.3, 1.04, -0.2), 0.03, 0.025, 7, Masonry.CANVAS, Color("e6ddbf"))
	m.limb(Vector3(0.62, 0.84, 0.12), Vector3(0.62, 1.02, 0.12), 0.09, 0.06, 9, Masonry.CANVAS, Color("7d8a86"))


func _draw_chest(m: Masonry) -> void:
	m.box(Vector3(1.3, 0.5, 0.66), Vector3(0, 0.27, 0), Masonry.BOARDS)
	m.box(Vector3(1.36, 0.16, 0.72), Vector3(0, 0.62, 0), Masonry.OAK)
	for x: float in [-0.45, 0.45]:
		m.box(Vector3(0.07, 0.72, 0.75), Vector3(x, 0.36, 0), Masonry.CANVAS, Color(0.13, 0.12, 0.12))


## Books on both sides.
func _draw_shelves(m: Masonry) -> void:
	m.box(Vector3(1.86, 2.2, 0.04), Vector3(0, 1.1, 0), Masonry.BOARDS)
	for x: float in [-0.92, 0.92]:
		m.box(Vector3(0.07, 2.3, 0.50), Vector3(x, 1.15, 0), Masonry.OAK)
	for row in 6:
		var y := 0.10 + row * 0.43
		m.box(Vector3(1.8, 0.05, 0.48), Vector3(0, y, 0), Masonry.BOARDS)
		if row == 5:
			break
		for side: float in [-1.0, 1.0]:
			var x := -0.86
			while x < 0.78:
				var thick := m.random(0.05, 0.11)
				var tall := m.random(0.24, 0.35)
				m.block(Vector3(thick - 0.008, tall, 0.19), Transform3D(Basis(Vector3.BACK, m.random(-0.04, 0.04)), Vector3(x + thick / 2, y + 0.03 + tall / 2, side * 0.12)), Masonry.CANVAS, COVERS[int(m.random(0, 5.9))].darkened(m.random(0.0, 0.3)))
				x += thick


## The planets on their arms, going round a sun of brass.
func _draw_orrery(m: Masonry) -> void:
	for i in 3:
		var out := Vector3(sin(i * TAU / 3), 0, cos(i * TAU / 3))
		m.limb(out * 0.42, Vector3.UP * 0.5, 0.035, 0.035, 6, Masonry.OAK)
	m.limb(Vector3.UP * 0.4, Vector3.UP * 1.25, 0.04, 0.03, 8, Masonry.CANVAS, GOLD)
	m.ball(Vector3(0, 1.32, 0), 0.13, GOLD)
	for i in 5:
		var out := Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * (0.24 + i * 0.09)
		var y := 1.05 + i * 0.04
		m.limb(Vector3.UP * y, out + Vector3.UP * y, 0.012, 0.012, 5, Masonry.CANVAS, GOLD)
		m.limb(out + Vector3.UP * y, out + Vector3.UP * 1.30, 0.012, 0.012, 5, Masonry.CANVAS, GOLD)
		m.ball(out + Vector3.UP * 1.33, 0.045 + (i % 3) * 0.018, COVERS[i])


## Its head is towards -z.
func _draw_bed(m: Masonry) -> void:
	for z: float in [-0.97, 0.97]:
		m.box(Vector3(1.0, 1.0 if z < 0.0 else 0.6, 0.07), Vector3(0, 0.5 if z < 0.0 else 0.3, z), Masonry.BOARDS)
	m.box(Vector3(0.96, 0.26, 1.9), Vector3(0, 0.28, 0), Masonry.OAK)
	m.box(Vector3(0.90, 0.14, 1.84), Vector3(0, 0.47, 0), Masonry.CANVAS, Color("d8cfb8"))
	m.box(Vector3(0.95, 0.12, 1.20), Vector3(0, 0.51, 0.32), Masonry.CANVAS, Color("7a3a30"))
	m.boulder(Vector3(0.66, 0.2, 0.36), Vector3(0, 0.58, -0.70), Masonry.CANVAS, Color("ece6d6"))

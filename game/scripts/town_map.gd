class_name TownMap
extends BattleMap
## A prosperous small market town: a cobbled square with a market hall, shops
## and an inn round it, and a church to the east. The high street runs from
## west to east through the square.

const SOUTH := Vector2(0, 1)
const NORTH := Vector2(0, -1)
const EAST := Vector2(1, 0)
const WEST := Vector2(-1, 0)

const CREAM := Color("ffffff")
const OCHRE := Color("f0dab0")
const PINK := Color("eed2c2")
const WHITE := Color("f4f4ee")
const GREY_BLUE := Color("c9d2cf")
const BLACK_OAK := Color("5c544e")
const BROWN_OAK := Color("ffffff")
const SILVER_OAK := Color("c8c4ba")
const SLATE := Color(0.50, 1.05, 1.75)
const OLD_TILE := Color(0.70, 0.78, 0.82)


func _init() -> void:
	chunks = 4
	# The inn, which is as big as the house in the fields.
	main_building = 4


# --- Layout ---

func _natural_height(p: Vector3) -> float:
	# Flat in the town, and rolling where the fields begin.
	var out := smoothstep(22.0, 32.0, maxf(absf(p.x), absf(p.z)))
	return out * (sin(p.x * 0.13) * 0.8 + cos(p.z * 0.16 + p.x * 0.05) * 0.7 + 0.5)


## `gable` turns the end of the roof to the street, on side RIGHT. Otherwise the
## long side FRONT faces it.
func _building(centre: Vector2, facing: Vector2, bays: Vector2i, gable: bool) -> Building:
	var building := Building.new()
	building.bays = bays
	var turn := atan2(-facing.y, facing.x) if gable else atan2(facing.x, facing.y)
	var basis := Basis(Vector3.UP, turn)
	var middle := Vector3(bays.x, 0, bays.y)
	building.settle_at(Transform3D(basis, Vector3(centre.x, 0, centre.y) - basis * middle))
	buildings.append(building)
	return building


func _shop(centre: Vector2, facing: Vector2, bays: Vector2i, storeys: int, wash: Color, timber: Color, roof: Color) -> Building:
	var shop := _building(centre, facing, bays, true)
	shop.called = "shop"
	shop.storeys = storeys
	shop.wash = wash
	shop.timber = timber
	shop.roof_tint = roof
	for i in bays.y:
		if i == 1:
			shop.doors.append(Vector2i(Building.Side.RIGHT, i))
		else:
			shop.shops.append(Vector2i(Building.Side.RIGHT, i))
	shop.doors.append(Vector2i(Building.Side.FRONT, 0))
	return shop


func _plan_buildings() -> void:
	var hall := _building(Vector2(0, -2), SOUTH, Vector2i(5, 3), false)
	hall.called = "market hall"
	hall.open_ground = true
	hall.ground = Building.Walls.ASHLAR
	hall.timber = BLACK_OAK
	hall.wash = WHITE
	hall.roof_tint = OLD_TILE

	# North side.
	_shop(Vector2(-9, -13), SOUTH, Vector2i(4, 3), 3, OCHRE, BROWN_OAK, Color.WHITE).ridge_chimney = 1
	_shop(Vector2(-2, -13), SOUTH, Vector2i(4, 3), 2, WHITE, BLACK_OAK, OLD_TILE).chimney = Building.Side.LEFT
	var merchant := _building(Vector2(8, -12), SOUTH, Vector2i(4, 3), false)
	merchant.storeys = 3
	merchant.ground = Building.Walls.BRICK
	merchant.doors = [Vector2i(Building.Side.FRONT, 1), Vector2i(Building.Side.BACK, 3)]
	merchant.shops = [Vector2i(Building.Side.FRONT, 2), Vector2i(Building.Side.FRONT, 3)]
	merchant.timber = BLACK_OAK
	merchant.wash = CREAM
	merchant.ridge_chimney = 0

	# South side: the inn, with its yard behind, and two shops.
	var inn := _building(Vector2(-7, 17), NORTH, Vector2i(6, 4), false)
	inn.doors = [Vector2i(Building.Side.FRONT, 2), Vector2i(Building.Side.BACK, 5), Vector2i(Building.Side.LEFT, 2)]
	inn.called = "inn"
	inn.stairs = Vector2(2, 6)
	inn.wash = PINK
	inn.timber = BROWN_OAK
	inn.chimney = Building.Side.RIGHT
	_shop(Vector2(4.5, 17), NORTH, Vector2i(4, 3), 3, CREAM, SILVER_OAK, OLD_TILE).ridge_chimney = 1
	_shop(Vector2(11.5, 17), NORTH, Vector2i(4, 3), 2, GREY_BLUE, BROWN_OAK, Color.WHITE).ridge_chimney = 2

	# West side, either side of the high street.
	_shop(Vector2(-19, -8), EAST, Vector2i(4, 3), 2, PINK, BLACK_OAK, Color.WHITE).chimney = Building.Side.LEFT
	_shop(Vector2(-19, 9), EAST, Vector2i(4, 3), 3, WHITE, BROWN_OAK, OLD_TILE).ridge_chimney = 0

	# East side: a town house, and the church beyond.
	var house_east := _building(Vector2(20, 9), WEST, Vector2i(4, 3), false)
	house_east.ground = Building.Walls.BRICK
	house_east.upper = Building.Walls.BRICK
	house_east.doors = [Vector2i(Building.Side.FRONT, 2)]
	house_east.chimney = Building.Side.LEFT
	house_east.roof_tint = OLD_TILE
	var church := _building(Vector2(24, -10), SOUTH, Vector2i(6, 4), false)
	church.called = "church"
	church.church = true
	church.floors = false
	church.ground = Building.Walls.ASHLAR
	church.upper = Building.Walls.ASHLAR
	church.doors = [Vector2i(Building.Side.FRONT, 0)]
	church.roof_tint = SLATE

	# Cottages at the edge of town, and the inn's stable.
	var cottage := _building(Vector2(-20, -21), SOUTH, Vector2i(4, 3), false)
	cottage.doors = [Vector2i(Building.Side.FRONT, 2)]
	cottage.called = "cottage"
	cottage.wash = OCHRE
	cottage.chimney = Building.Side.LEFT
	var stable := _building(Vector2(-7, 28.4), NORTH, Vector2i(5, 2), false)
	stable.called = "stable"
	stable.storeys = 1
	stable.floors = false
	stable.open_ground = false
	stable.doors = [Vector2i(Building.Side.FRONT, 0), Vector2i(Building.Side.FRONT, 2), Vector2i(Building.Side.FRONT, 4)]
	stable.wash = OCHRE
	stable.timber = SILVER_OAK
	stable.roof_tint = OLD_TILE


func squad_start() -> Array[Vector3]:
	var places: Array[Vector3] = []
	for i in 8:
		places.append(Vector3(-29.0 + (i % 2) * 1.6, 0, -2.6 + (i / 2) * 1.7))
	return places


func foes() -> Array[Dictionary]:
	var posts: Array[Dictionary] = []
	for at: Vector3 in [Vector3(-9, 0, -5), Vector3(9, 0, 5), Vector3(14, 0, -1), Vector3(1, 0, 6)]:
		posts.append({"class": "archer", "at": at})
	for at: Vector3 in [Vector3(-7, 0, 3), Vector3(-3, 0, 8), Vector3(12, 0, 2)]:
		posts.append({"class": "brute", "at": at})
	posts.append({"class": "chief", "at": Vector3(5, 0, -2)})
	# One above the market hall, and one at a window over the street.
	posts.append({"class": "archer", "at": buildings[0].place * Vector3(8.5, 3.1, 4.5), "upstairs": true})
	posts.append({"class": "archer", "at": buildings[8].place * Vector3(7, 3.1, 3), "upstairs": true})
	return posts


func _ground_cover(p: Vector3, _normal: Vector3) -> Color:
	var wobble := sin(p.x * 0.9) * 0.3 + cos(p.z * 1.1 + p.x * 0.4) * 0.3
	var square := maxf(absf(p.x) - 14.5, absf(p.z - 2.0) - 11.0)
	var street := absf(p.z + sin(p.x * 0.14) * 0.5) - 3.4
	var lane := maxf(absf(p.x - 2.0) - 1.3, p.z + 8.0)
	var paved := 1.0 - smoothstep(-0.4, 0.9, minf(square, street) + wobble)
	var yard := maxf(absf(p.x + 7.0) - 7.0, absf(p.z - 24.0) - 3.5)
	var near := minf(_distance_to_house(p) - 1.2, minf(minf(square, street) - 1.2, minf(lane, yard)))
	var trodden := 1.0 - smoothstep(-0.3, 1.6, near + wobble)
	var patches := sin(p.x * 0.31 + 1.3) * cos(p.z * 0.27) + sin(p.x * 0.13 - p.z * 0.19) * 0.7
	return Color(trodden, smoothstep(0.1, 1.4, patches), paved)


# --- Scenery ---

func _scatter_props() -> void:
	_tower(Vector3(15.8, 0, -10))
	_market_cross(Vector3(10.2, 0, -4.4))
	_well(Vector3(-11.2, 0, 7.6))
	var stalls := [
		[Vector3(-4.6, 0, 5.4), 0.0, Color("a5483a"), "fruit"], [Vector3(-0.6, 0, 5.6), 0.05, Color("4f6b52"), "bread"],
		[Vector3(3.6, 0, 5.3), -0.06, Color("a98434"), "cloth"], [Vector3(-9.6, 0, -4.6), 1.5, Color("50627c"), "pots"],
		[Vector3(9.6, 0, 6.6), -0.9, Color("8a4a3a"), "fruit"], [Vector3(2.0, 0, 9.6), PI, Color("6b4a63"), "pots"],
	]
	for stall: Array in stalls:
		_stall(stall[0], stall[1], stall[2], stall[3])
	# A carter's horse stands between its shafts, and two more are tied up at the inn.
	_cart(Vector3(-13.8, 0, 1.6), -0.25)
	_horse("draught", Vector3(-13.8, 0, 1.6) + Basis(Vector3.UP, -0.25) * Vector3(2.4, 0, 0), -0.25 - PI / 2, "idle")
	_horse("riding", Vector3(-11.4, 0, 10.0), PI, "idle")
	_horse("mare", Vector3(-9.8, 0, 10.05), PI + 0.12, "idle")
	_horse("mare", Vector3(-24.0, 0, 14.6), 0.9, "graze")
	_horse("riding", Vector3(-9.3, 0, 23.4), PI, "graze")
	_cart(Vector3(-2.6, 0, 23.6), 1.9)
	for at: Vector3 in [Vector3(-0.4, 0, 11.6), Vector3(0.4, 0, 11.8), Vector3(-13.4, 0, 12.0), Vector3(12.6, 0, -8.4), Vector3(13.2, 0, -7.8), Vector3(-5.4, 0, -8.5), Vector3(7.8, 0, 11.6)]:
		_barrel(at)
	for at: Vector3 in [Vector3(-8.0, 0, -6.2), Vector3(11.6, 0, 4.4), Vector3(-6.6, 0, 4.2), Vector3(5.8, 0, 6.2), Vector3(-12.6, 0, 22.6)]:
		_crates(at, at.x * 1.7)
	_hay(Vector3(-13.0, 0, 25.0))
	_hay(Vector3(-1.0, 0, 28.0))
	_trough(Vector3(-9.6, 0, 24.9), 0.0)
	_rail(Vector3(-10.6, 0, 11.6))
	# Walls round the churchyard, the inn yard and the cottage garden.
	for x: float in [21.2, 23.6, 26.0, 28.4, 30.8]:
		_low_wall(Vector3(x, 0, -4.2), 0.0)
	for z: float in [22.4, 24.8, 27.2]:
		_low_wall(Vector3(-14.6, 0, z), PI / 2)
		_low_wall(Vector3(0.6, 0, z), PI / 2)
	for x: float in [-25.0, -22.6, -17.0, -14.6]:
		_low_wall(Vector3(x, 0, -15.6), 0.0)
	for at: Array in [[Vector3(20, 0, -18), 1.2], [Vector3(27.5, 0, -19.5), 1.1], [Vector3(-26, 0, -14), 1.1], [Vector3(-11, 0, -22), 1.0], [Vector3(2, 0, -24), 1.2],
			[Vector3(11, 0, -22), 1.0], [Vector3(12, 0, 26), 1.15], [Vector3(21, 0, 19), 1.2], [Vector3(27, 0, 25), 1.0], [Vector3(-23, 0, 17), 1.1],
			[Vector3(-27, 0, 25), 1.2], [Vector3(28, 0, 8), 1.0], [Vector3(-28, 0, 10), 0.95], [Vector3(5.0, 0, 28), 1.05], [Vector3(-28, 0, -26), 1.2]]:
		var p: Vector3 = at[0]
		p.y = ground_height(p)
		_tree(p, at[1])


func _show(piece: Piece, named: String, draw: Callable) -> void:
	piece.add_look(Masonry.shape(named, draw), Masonry.material("scenery"))


## The church tower, 15 m to its battlements, in five lengths.
func _tower(at: Vector3) -> void:
	const WIDE := 4.4
	var below: Piece = null
	for level in 5:
		var stage := _prop(at + Vector3.UP * level * 3.0, 0.0, 90)
		stage.level = mini(level, highest_level) if level > 0 else 0
		stage.support = below
		stage.called = "church tower"
		stage.add_block(Vector3(WIDE, 3, WIDE), Vector3(0, 1.5, 0))
		_show(stage, "tower %d" % level, _draw_tower.bind(level, WIDE))
		below = stage


func _draw_tower(m: Masonry, level: int, wide: float) -> void:
	var low := -0.5 if level == 0 else 0.0
	m.box(Vector3(wide, 3 - low, wide), Vector3(0, (3 + low) / 2, 0), Masonry.RUBBLE)
	m.box(Vector3(wide + 0.2, 0.16, wide + 0.2), Vector3(0, 2.94, 0), Masonry.ASHLAR)
	if level == 0:
		m.box(Vector3(wide + 0.5, 0.9, wide + 0.5), Vector3(0, 0.0, 0), Masonry.ASHLAR)
	for x: float in [-1, 1]:
		for z: float in [-1, 1]:
			for step in 6:
				var long := step % 2 == 0
				m.box(Vector3(0.62 if long else 0.40, 0.5, 0.40 if long else 0.62), Vector3(x * (wide / 2 - 0.1), 0.25 + step * 0.5, z * (wide / 2 - 0.1)), Masonry.ASHLAR)
	var dark := Color(0.10, 0.10, 0.11)
	for turn in 4:
		var side := Transform3D(Basis(Vector3.UP, turn * PI / 2), Vector3.ZERO)
		var face := wide / 2
		if level in [1, 2]:
			m.block(Vector3(0.24, 1.3, 0.06), side * Transform3D(Basis(), Vector3(0, 1.5, face)), Masonry.CANVAS, dark)
			m.block(Vector3(0.50, 0.14, 0.12), side * Transform3D(Basis(), Vector3(0, 2.2, face)), Masonry.ASHLAR)
		elif level == 3:
			# The clock is still a novelty: one hand, no glass.
			var gilt := Color(0.86, 0.62, 0.22)
			var middle := Vector3(0, 1.5, face)
			m.block(Vector3(2.0, 2.0, 0.10), side * Transform3D(Basis(), middle), Masonry.OAK)
			m.disc(0.94, side * Transform3D(Basis(), middle + Vector3(0, 0, 0.06)), Masonry.CANVAS, gilt)
			m.disc(0.88, side * Transform3D(Basis(), middle + Vector3(0, 0, 0.07)), Masonry.CANVAS, Color(0.10, 0.17, 0.33))
			m.disc(0.50, side * Transform3D(Basis(), middle + Vector3(0, 0, 0.08)), Masonry.CANVAS, Color(0.80, 0.74, 0.60))
			for hour in 12:
				var round_dial := Basis(Vector3.BACK, hour * TAU / 12)
				m.block(Vector3(0.09 if hour % 3 == 0 else 0.05, 0.24, 0.03), side * Transform3D(round_dial, middle + round_dial * Vector3(0, 0.69, 0) + Vector3(0, 0, 0.08)), Masonry.CANVAS, gilt)
			var hand := Basis(Vector3.BACK, -0.6)
			m.block(Vector3(0.09, 0.80, 0.03), side * Transform3D(hand, middle + hand * Vector3(0, 0.28, 0) + Vector3(0, 0, 0.12)), Masonry.CANVAS, Color(0.12, 0.09, 0.07))
			m.disc(0.10, side * Transform3D(Basis(), middle + Vector3(0, 0, 0.14)), Masonry.CANVAS, gilt)
		elif level == 4:
			for x: float in [-0.62, 0.62]:
				m.block(Vector3(0.72, 1.7, 0.06), side * Transform3D(Basis(), Vector3(x, 1.3, face)), Masonry.CANVAS, dark)
				for slat in 6:
					m.block(Vector3(0.74, 0.05, 0.22), side * Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(x, 0.60 + slat * 0.28, face + 0.02)), Masonry.OAK)
				m.block(Vector3(0.95, 0.16, 0.16), side * Transform3D(Basis(), Vector3(x, 2.22, face + 0.02)), Masonry.ASHLAR)
			m.block(Vector3(wide + 0.2, 0.55, 0.26), side * Transform3D(Basis(), Vector3(0, 3.25, face)), Masonry.ASHLAR)
			for i in 5:
				m.block(Vector3(0.50, 0.5, 0.26), side * Transform3D(Basis(), Vector3((i - 2) * 0.98, 3.75, face)), Masonry.ASHLAR)
	if level == 4:
		# A low lead cap with a weathervane.
		for turn in 4:
			var out := Basis(Vector3.UP, turn * PI / 2)
			var corners: Array[Vector3] = [out * Vector3(-2.1, 3.1, 2.1), out * Vector3(2.1, 3.1, 2.1), Vector3(0, 5.6, 0)]
			var uvs: Array[Vector2] = [Vector2(0, 1), Vector2(2, 1), Vector2(1, 0)]
			m.face(corners, uvs, out * Vector3(0, 0.64, 0.77), Masonry.FLAGS, Color(0.55, 0.62, 0.70))
		m.beam(Vector3(0, 5.4, 0), Vector3(0, 7.0, 0), 0.05, 0.05)
		m.block(Vector3(0.9, 0.28, 0.03), Transform3D(Basis(Vector3.UP, 0.7), Vector3(0, 6.8, 0)), Masonry.CANVAS, Color(1.0, 0.78, 0.36))


func _market_cross(at: Vector3) -> void:
	var cross := _prop(at, 0.3, 60)
	cross.called = "market cross"
	for i in 3:
		cross.add_block(Vector3(2.4 - i * 0.7, 0.3, 2.4 - i * 0.7), Vector3(0, 0.15 + i * 0.3, 0))
	cross.add_block(Vector3(0.4, 3.6, 0.4), Vector3(0, 2.6, 0))
	var draw := func(m: Masonry) -> void:
		for i in 3:
			m.box(Vector3(2.4 - i * 0.7, 0.3, 2.4 - i * 0.7), Vector3(0, 0.15 + i * 0.3, 0), Masonry.ASHLAR)
		m.box(Vector3(0.62, 0.5, 0.62), Vector3(0, 1.1, 0), Masonry.ASHLAR)
		m.limb(Vector3(0, 1.3, 0), Vector3(0, 3.7, 0), 0.19, 0.13, 8, Masonry.ASHLAR)
		m.box(Vector3(0.44, 0.16, 0.44), Vector3(0, 3.72, 0), Masonry.ASHLAR)
		m.box(Vector3(0.17, 0.95, 0.15), Vector3(0, 4.2, 0), Masonry.ASHLAR)
		m.box(Vector3(0.62, 0.17, 0.15), Vector3(0, 4.3, 0), Masonry.ASHLAR)
	_show(cross, "market cross", draw)


func _well(at: Vector3) -> void:
	var well := _prop(at, 0.4, 40)
	well.called = "well"
	well.add_block(Vector3(1.5, 0.95, 1.5), Vector3(0, 0.45, 0))
	var draw := func(m: Masonry) -> void:
		for i in 10:
			var turn := Basis(Vector3.UP, i * TAU / 10)
			m.block(Vector3(0.54, 1.1, 0.26), Transform3D(turn, turn * Vector3(0, 0.38, 0.74)), Masonry.RUBBLE)
			m.block(Vector3(0.58, 0.10, 0.36), Transform3D(turn, turn * Vector3(0, 0.96, 0.74)), Masonry.FLAGS)
		m.box(Vector3(1.3, 0.05, 1.3), Vector3(0, 0.55, 0), Masonry.CANVAS, Color(0.03, 0.05, 0.06))
		for x: float in [-0.95, 0.95]:
			m.beam(Vector3(x, -0.1, 0), Vector3(x, 2.3, 0), 0.15, 0.15)
		m.limb(Vector3(-0.95, 1.65, 0), Vector3(0.95, 1.65, 0), 0.10, 0.10, 8, Masonry.OAK)
		m.beam(Vector3(0.1, 1.6, 0.1), Vector3(0.1, 1.1, 0.1), 0.02, 0.02)
		m.limb(Vector3(0.1, 0.84, 0.1), Vector3(0.1, 1.12, 0.1), 0.12, 0.15, 8, Masonry.OAK)
		for z: float in [-1.0, 1.0]:
			m.block(Vector3(2.5, 0.07, 1.05), Transform3D(Basis(Vector3.RIGHT, z * 0.75), Vector3(0, 2.36, z * 0.36)), Masonry.TILES)
	_show(well, "well", draw)


## A trestle under a striped awning. The counter faces +z.
func _stall(at: Vector3, angle: float, dye: Color, goods: String) -> void:
	var stall := _prop(at, angle, 10)
	stall.called = "stall"
	stall.add_block(Vector3(2.6, 0.95, 1.0), Vector3(0, 0.47, 0.3))
	_show(stall, "stall %s %s" % [goods, dye.to_html()], _draw_stall.bind(dye, goods))


func _draw_stall(m: Masonry, dye: Color, goods: String) -> void:
	m.block(Vector3(2.7, 0.06, 1.05), Transform3D(Basis(), Vector3(0, 0.92, 0.3)), Masonry.BOARDS)
	for x: float in [-1.1, 1.1]:
		m.beam(Vector3(x, 0, 0.0), Vector3(x, 0.9, 0.5), 0.07, 0.07, Masonry.OAK, Vector3.RIGHT)
		m.beam(Vector3(x, 0, 0.6), Vector3(x, 0.9, 0.1), 0.07, 0.07, Masonry.OAK, Vector3.RIGHT)
	for x: float in [-1.4, 1.4]:
		m.beam(Vector3(x, 0, -0.75), Vector3(x, 2.65, -0.75), 0.08, 0.08)
		m.beam(Vector3(x, 0, 0.95), Vector3(x, 2.10, 0.95), 0.08, 0.08)
	m.beam(Vector3(-1.4, 2.62, -0.75), Vector3(1.4, 2.62, -0.75), 0.07, 0.07)
	m.beam(Vector3(-1.4, 2.08, 0.95), Vector3(1.4, 2.08, 0.95), 0.07, 0.07)
	# The awning sags a little between its poles, in dyed and plain strips.
	for i in 10:
		var tint := dye if i % 2 == 0 else Color.WHITE
		var x0 := -1.55 + i * 0.31
		var last := Vector3.ZERO
		for k in 5:
			var t := k / 4.0
			var next := Vector3(x0, lerpf(2.72, 2.14, t) - sin(t * PI) * 0.10, lerpf(-0.95, 1.2, t))
			if k > 0:
				_cloth(m, last, next, 0.31, tint)
			last = next
		_cloth(m, last, last + Vector3(0, -0.22, 0.03), 0.31, tint)
	match goods:
		"fruit":
			for i in 4:
				var x := -0.95 + i * 0.63
				m.box(Vector3(0.54, 0.16, 0.42), Vector3(x, 1.02, 0.45), Masonry.BOARDS, Color(0.8, 0.7, 0.55))
				var colour: Color = [Color(0.75, 0.20, 0.13), Color(0.52, 0.62, 0.20), Color(0.80, 0.52, 0.16), Color(0.55, 0.16, 0.24)][i]
				for k in 14:
					m.ball(Vector3(x + m.random(-0.21, 0.21), 1.12 + m.random(-0.02, 0.05), 0.45 + m.random(-0.15, 0.15)), 0.055, colour)
		"bread":
			for i in 9:
				m.ball(Vector3(-1.05 + (i % 5) * 0.5 + m.random(-0.05, 0.05), 1.02, 0.15 + (i / 5) * 0.36), m.random(0.12, 0.16), Color(0.70, 0.44, 0.20), 0.62)
		"cloth":
			for i in 8:
				var colour: Color = [Color("8a3a34"), Color("3f5570"), Color("a98434"), Color("4c6148")][i % 4]
				m.limb(Vector3(-1.0 + (i % 4) * 0.62, 1.06 + (i / 4) * 0.19, 0.0), Vector3(-1.0 + (i % 4) * 0.62, 1.06 + (i / 4) * 0.19, 0.7), 0.10, 0.10, 8, Masonry.CANVAS, colour)
			_cloth(m, Vector3(-0.9, 0.96, 0.84), Vector3(-0.9, 0.35, 0.88), 0.7, Color("8a3a34"))
		"pots":
			for i in 9:
				var at := Vector3(-1.05 + (i % 5) * 0.52, 0.95, 0.10 + (i / 5) * 0.42)
				var tint: Color = [Color(0.72, 0.42, 0.26), Color(0.55, 0.50, 0.34), Color(0.42, 0.50, 0.38)][i % 3]
				m.limb(at, at + Vector3(0, 0.14, 0), 0.07, 0.125, 9, Masonry.CANVAS, tint)
				m.limb(at + Vector3(0, 0.14, 0), at + Vector3(0, 0.27, 0), 0.125, 0.06, 9, Masonry.CANVAS, tint)


## A strip of cloth `wide` across x, seen from both sides.
func _cloth(m: Masonry, from: Vector3, to: Vector3, wide: float, tint: Color) -> void:
	var x := Vector3(wide / 2, 0, 0)
	var corners: Array[Vector3] = [from - x, from + x, to + x, to - x]
	var uvs: Array[Vector2] = []
	for corner in corners:
		uvs.append(Vector2(corner.x, corner.z - corner.y) / Masonry.METRES)
	var normal := (to - from).cross(x).normalized()
	if normal.y + normal.z < 0.0:
		normal = -normal
	m.face(corners, uvs, normal, Masonry.CANVAS, tint)
	var under: Array[Vector3] = []
	for corner in corners:
		under.append(corner - normal * 0.012)
	m.face(under, uvs, -normal, Masonry.CANVAS, tint.darkened(0.25))


## A two-wheeled cart, loaded with sacks. Its shafts point along +x.
func _cart(at: Vector3, angle: float) -> void:
	var cart := _prop(at, angle, 18)
	cart.called = "cart"
	cart.add_block(Vector3(2.4, 0.9, 1.4), Vector3(-0.1, 0.95, 0))
	_show(cart, "cart", _draw_cart)


func _draw_cart(m: Masonry) -> void:
	m.block(Vector3(2.5, 0.07, 1.2), Transform3D(Basis(), Vector3(-0.1, 0.92, 0)), Masonry.BOARDS)
	for z: float in [-0.5, 0.5]:
		m.beam(Vector3(-1.35, 0.85, z), Vector3(1.2, 0.85, z * 0.95), 0.10, 0.09)
		m.beam(Vector3(1.15, 0.85, z * 0.95), Vector3(3.5, 1.06, z * 0.88), 0.09, 0.075)
	for z: float in [-0.62, 0.62]:
		for x: float in [-1.25, -0.5, 0.3, 1.05]:
			m.beam(Vector3(x, 0.85, z), Vector3(x, 1.52, z * 1.12), 0.06, 0.06)
		for y: float in [1.12, 1.36]:
			m.beam(Vector3(-1.35, y, z * 1.06), Vector3(1.15, y, z * 1.06), 0.15, 0.03)
		_draw_wheel(m, Vector3(-0.1, 0.66, z * 1.28), 0.66)
	m.beam(Vector3(-1.32, 1.24, -0.6), Vector3(-1.32, 1.24, 0.6), 0.34, 0.04)
	m.beam(Vector3(-0.1, 0.66, -0.85), Vector3(-0.1, 0.66, 0.85), 0.10, 0.10, Masonry.OAK, Vector3.UP)
	for i in 6:
		m.boulder(Vector3(0.75, 0.46, 0.55), Vector3(-0.95 + (i % 3) * 0.72, 1.16 + (i / 3) * 0.30, -0.27 + (i % 2) * 0.54), Masonry.CANVAS, Color(0.80, 0.70, 0.52))


## A spoked wheel that turns about z.
func _draw_wheel(m: Masonry, at: Vector3, radius: float) -> void:
	for i in 14:
		var turn := Basis(Vector3.BACK, i * TAU / 14)
		m.block(Vector3(radius * 0.46, 0.09, 0.07), Transform3D(turn, at + turn * Vector3(0, radius - 0.045, 0)), Masonry.OAK, Color(0.85, 0.82, 0.78))
	for i in 10:
		var out := Vector3(cos(i * TAU / 10), sin(i * TAU / 10), 0)
		m.beam(at + out * 0.08, at + out * (radius - 0.06), 0.045, 0.045)
	m.limb(at - Vector3(0, 0, 0.13), at + Vector3(0, 0, 0.13), 0.11, 0.11, 8, Masonry.OAK)


func _barrel(at: Vector3) -> void:
	var barrel := _prop(at, at.x, 10)
	barrel.called = "barrel"
	barrel.add_block(Vector3(0.62, 0.92, 0.62), Vector3(0, 0.46, 0))
	var draw := func(m: Masonry) -> void:
		m.limb(Vector3(0, 0, 0), Vector3(0, 0.46, 0), 0.27, 0.34, 12, Masonry.OAK)
		m.limb(Vector3(0, 0.46, 0), Vector3(0, 0.92, 0), 0.34, 0.27, 12, Masonry.OAK)
		m.limb(Vector3(0, 0.86, 0), Vector3(0, 0.88, 0), 0.26, 0.0, 12, Masonry.BOARDS)
		for y: float in [0.10, 0.30, 0.62, 0.82]:
			var wide := 0.283 + 0.07 * (1.0 - absf(y + 0.02 - 0.46) / 0.46)
			m.limb(Vector3(0, y, 0), Vector3(0, y + 0.04, 0), wide, wide, 12, Masonry.OAK, Color(0.35, 0.36, 0.38))
	_show(barrel, "barrel", draw)


func _crates(at: Vector3, angle: float) -> void:
	var crates := _prop(at, angle, 10)
	crates.called = "crates"
	crates.add_block(Vector3(1.3, 0.75, 0.8), Vector3(0, 0.37, 0))
	var draw := func(m: Masonry) -> void:
		for box: Array in [[Vector3(-0.32, 0.30, 0), 0.60, 0.1], [Vector3(0.36, 0.27, 0.04), 0.54, -0.2], [Vector3(-0.15, 0.82, 0), 0.44, 0.35]]:
			var turn := Transform3D(Basis(Vector3.UP, box[2]), box[0])
			var side: float = box[1]
			m.block(Vector3.ONE * side * 0.96, turn, Masonry.BOARDS)
			for x: float in [-1, 1]:
				for z: float in [-1, 1]:
					m.block(Vector3(0.07, side, 0.07), turn * Transform3D(Basis(), Vector3(x, 0, z) * side * 0.47), Masonry.OAK)
	_show(crates, "crates", draw)


func _hay(at: Vector3) -> void:
	var hay := _prop(at, at.z, 6)
	hay.called = "hay"
	hay.add_block(Vector3(1.9, 1.2, 1.7), Vector3(0, 0.55, 0))
	var draw := func(m: Masonry) -> void:
		m.boulder(Vector3(2.4, 2.3, 2.2), Vector3(0, 0.35, 0), Masonry.DRY_GRASS, Color(1.35, 1.2, 0.85))
	_show(hay, "hay", draw)


func _trough(at: Vector3, angle: float) -> void:
	var trough := _prop(at, angle, 25)
	trough.called = "trough"
	trough.add_block(Vector3(1.8, 0.6, 0.6), Vector3(0, 0.3, 0))
	var draw := func(m: Masonry) -> void:
		for z: float in [-0.26, 0.26]:
			m.box(Vector3(1.8, 0.6, 0.1), Vector3(0, 0.3, z), Masonry.ASHLAR)
		for x: float in [-0.85, 0.85]:
			m.box(Vector3(0.1, 0.6, 0.6), Vector3(x, 0.3, 0), Masonry.ASHLAR)
		m.box(Vector3(1.65, 0.05, 0.5), Vector3(0, 0.46, 0), Masonry.CANVAS, Color(0.12, 0.17, 0.18))
	_show(trough, "trough", draw)


## A rail to tie horses to.
func _rail(at: Vector3) -> void:
	var rail := _prop(at, 0.0, 8)
	rail.add_block(Vector3(3.0, 1.1, 0.14), Vector3(0, 0.55, 0))
	var draw := func(m: Masonry) -> void:
		for x: float in [-1.4, 0.0, 1.4]:
			m.beam(Vector3(x, -0.2, 0), Vector3(x, 1.12, 0), 0.13, 0.13)
		m.beam(Vector3(-1.6, 1.06, 0), Vector3(1.6, 1.06, 0), 0.10, 0.10)
	_show(rail, "rail", draw)

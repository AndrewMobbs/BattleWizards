class_name CollegeMap
extends CastleMap
## The college at Caer Luan, after Egeskov Castle in Denmark: two long brick
## houses side by side that rise straight out of a lake, with a round tower at
## each end of the front and a slender one in the middle of the back.
##
## There is no courtyard and no wall round it. The lake keeps people out: a stone
## causeway leads to the front door, and a footbridge to the porch of the bell
## tower. The fight for it goes from room to room.

## The back left corner of the houses.
const HOUSE_AT := Vector3(-15, 0, -19)
## The middle of the lake, and from there to its shore.
const LAKE := Vector2(0, -7.5)
const SHORE := Vector2(26.0, 19.5)
## Where the front of the house and the southern shore are, and half the width of
## the causeway between them.
const FRONT := -1.0
const BANK := 12.0
const HALF_WAY := 2.2
## The footbridge runs from the porch to the northern shore.
const PORCH := -23.0
const BRIDGE_END := -28.0

var _house: CollegeHouse


func _init(held_by := Faction.PLAYER) -> void:
	super("college", held_by)
	bed = -2.6
	water = -0.8


func _plan_buildings() -> void:
	# A point in more than one belongs to the first, so the towers come before the house.
	for side: float in [-1.0, 1.0]:
		var tower := RoomTower.new()
		tower.door = 6 if side < 0.0 else 10
		tower.settle_at(Transform3D(Basis(), Vector3(side * 15.5, 0, FRONT + 0.5)))
		buildings.append(tower)
	_house = CollegeHouse.new()
	_house.settle_at(Transform3D(Basis(), HOUSE_AT))
	main_building = buildings.size()
	buildings.append(_house)
	var porch := BellTower.new()
	porch.settle_at(Transform3D(Basis(Vector3.UP, PI), Vector3(2, 0, HOUSE_AT.z)))
	buildings.append(porch)
	_dress(Color.BLACK)


## See BattleMap.layout. This one is for the college. It began at 2, because the
## same hundred was once an ordinary castle.
static func layout() -> int:
	return 2


func squad_start() -> Array[Vector3]:
	var places: Array[Vector3] = []
	for i in 8:
		if defended:
			places.append(HOUSE_AT + Vector3(12.2 + (i % 4) * 1.9, 0, 13.6 + (i / 4) * 2.0))
		else:
			places.append(Vector3(-5.6 + i * 1.6, 0, 27.0 + (i % 2) * 1.5))
	return places


func foes() -> Array[Dictionary]:
	var posts: Array[Dictionary] = [{"class": "chief", "at": HOUSE_AT + Vector3(15, 0, 14)}]
	for at: Vector2 in [Vector2(13, 13), Vector2(17, 13), Vector2(14, 3)]:
		posts.append({"class": "brute", "at": HOUSE_AT + Vector3(at.x, 0, at.y)})
	for at: Vector3 in [Vector3(-15.5, 3.0, 1.5), Vector3(15.5, 3.0, 1.5), Vector3(-15.5, 6.0, 1.5)]:
		posts.append({"class": "archer", "at": at, "exact": true})
	return posts


func is_post(p: Vector3) -> bool:
	return _past_bank(p) > 0.5 if defended else p.z < BANK


# --- Ground ---

## Metres outwards from the shore of the lake. It is less than 0 over the water,
## and under the houses that stand in it.
func _past_bank(p: Vector3) -> float:
	const ROUND := 9.0
	var out := Vector2(absf(p.x - LAKE.x), absf(p.z - LAKE.y)) - SHORE + Vector2.ONE * ROUND
	var past := Vector2(maxf(out.x, 0.0), maxf(out.y, 0.0)).length() + minf(maxf(out.x, out.y), 0.0) - ROUND
	return past + sin(p.x * 0.35 + 1.0) * 0.35 + cos(p.z * 0.41) * 0.35


func _in_moat(p: Vector3) -> float:
	var deep := smoothstep(0.3, 2.2, -_past_bank(p))
	if p.z > FRONT - 1.0 and p.z < BANK + 3.0:
		deep = minf(deep, smoothstep(HALF_WAY + 0.2, HALF_WAY + 0.7, absf(p.x)))
	if deep > 0.0:
		for building: Building in buildings_near(p):
			if building.distance_to(p) == 0.0:
				deep = minf(deep, 1.0 - smoothstep(0.3, 0.9, building.depth_inside(p)))
	return deep


func _ground_cover(p: Vector3, _normal: Vector3) -> Color:
	var wobble := sin(p.x * 0.9) * 0.3 + cos(p.z * 1.1 + p.x * 0.4) * 0.3
	# The drive to the causeway, and gravel walks through the garden.
	var way := absf(p.x) - 1.9 if p.z > FRONT - 1.0 else INF
	var walks := absf(absf(p.z - 21.0) - 2.6) - 0.7 if absf(p.x) < 21.0 else INF
	var paved := 1.0 - smoothstep(-0.4, 0.8, way + wobble * 0.7)
	var worn := 1.0 - smoothstep(-0.3, 0.8, minf(minf(way - 0.6, walks), absf(p.x + 0.4) - 1.0 if p.z < BRIDGE_END + 1.0 else INF) + wobble * 0.5)
	worn = maxf(worn, smoothstep(0.1, 0.5, _in_moat(p)))
	return Color(clampf(worn, 0.0, 1.0), smoothstep(0.4, 1.6, _patches(p)), paved)


# --- Scenery ---

func _scatter_props() -> void:
	_water()
	CollegeRooms.new(_house).furnish()
	_causeway()
	_footbridge()
	_garden()
	_hang_banners()
	for at: Array in [[Vector3(-29, 0, 27.5), 1.2], [Vector3(28.6, 0, 28.2), 1.15], [Vector3(-29.6, 0, 6), 1.0], [Vector3(29.8, 0, -9), 1.1], [Vector3(29.4, 0, 9.5), 0.95], [Vector3(-29.7, 0, -20), 1.05], [Vector3(24.5, 0, -29.6), 1.0], [Vector3(-19, 0, -30), 1.1], [Vector3(-13, 0, 30), 0.95], [Vector3(14.5, 0, 30.2), 1.05]]:
		var p: Vector3 = at[0]
		p.y = ground_height(p)
		props.tree(p, at[1])


func _water() -> void:
	deepest = water - WADING
	var surface := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = (SHORE + Vector2.ONE * 1.5) * 2.0
	surface.mesh = plane
	surface.material_override = Masonry.material("water")
	surface.position = Vector3(LAKE.x, water, LAKE.y)
	add_child(surface)


## The parapets of the causeway, over arches that let the water through. The way
## between them is solid ground, so whatever falls there is always a way in.
func _causeway() -> void:
	const COUNT := 6
	var length := (BANK - FRONT - 0.6) / COUNT
	for i in COUNT:
		for side: float in [-1.0, 1.0]:
			var wall := props.add(Vector3(side * (HALF_WAY + 0.45), 0, FRONT + 0.5 + (i + 0.5) * length), side * PI / 2, 60)
			wall.called = "causeway"
			wall.stone = true
			wall.add_block(Vector3(length, 0.95 - bed, 0.45), Vector3(0, (0.95 + bed) / 2, 0))
			give_look(wall, "causeway parapet", _draw_parapet.bind(length))
	for side: float in [-1.0, 1.0]:
		var pier := props.add(Vector3(side * (HALF_WAY + 0.5), 0, BANK + 0.6), 0.0, 90)
		pier.called = "gate pier"
		pier.stone = true
		pier.add_block(Vector3(0.9, 2.6, 0.9), Vector3(0, 1.3, 0))
		give_look(pier, "gate pier", func(m: Masonry) -> void:
			m.box(Vector3(0.8, 3.0, 0.8), Vector3(0, 0.9, 0), Masonry.BRICK, Brickwork.RED)
			m.box(Vector3(1.0, 0.18, 1.0), Vector3(0, 2.42, 0), Masonry.ASHLAR)
			m.boulder(Vector3.ONE * 0.66, Vector3(0, 2.82, 0), Masonry.ASHLAR))


func _draw_parapet(m: Masonry, length: float) -> void:
	m.box(Vector3(length, 0.75, 0.42), Vector3(0, 0.42, 0), Masonry.BRICK, Brickwork.RED)
	m.box(Vector3(length + 0.04, 0.14, 0.56), Vector3(0, 0.86, 0), Masonry.ASHLAR)
	m.box(Vector3(length, 0.05 - bed + 0.4, 0.44), Vector3(0, (0.05 + bed - 0.4) / 2, 0), Masonry.RUBBLE)
	m.box(Vector3(length + 0.04, 0.12, 0.52), Vector3(0, 0.0, 0), Masonry.ASHLAR)
	var dark := Color(0.05, 0.06, 0.06)
	m.box(Vector3(length * 0.62, 0.7, 0.04), Vector3(0, water + 0.05, 0.22), Masonry.CANVAS, dark)
	for i in 7:
		var turn := Basis(Vector3.BACK, (i - 3) * 0.42)
		m.block(Vector3(0.36, 0.20, 0.12), Transform3D(turn, Vector3(0, water + 0.12, 0.22) + turn * Vector3(0, length * 0.32, 0)), Masonry.ASHLAR)


## Planks on piles, from the porch to the northern shore. It is always back by
## the next visit.
func _footbridge() -> void:
	const COUNT := 3
	var length := (PORCH - BRIDGE_END) / COUNT
	for i in COUNT:
		var span := props.add(Vector3(0, 0, PORCH - (i + 0.5) * length), PI / 2, 40)
		span.called = "footbridge"
		span.kept_up = true
		span.add_block(Vector3(length, 0.16, 2.0), Vector3(0, -0.05, 0))
		give_look(span, "college footbridge", func(m: Masonry) -> void:
			for k in 8:
				var x := (k - 3.5) * length / 8
				m.beam(Vector3(x, 0.0, -1.0 - m.random(0, 0.08)), Vector3(x, 0.0, 1.0 + m.random(0, 0.08)), length / 8 - 0.02, 0.07, Masonry.OAK, Vector3.UP)
			for z: float in [-0.98, 0.98]:
				m.beam(Vector3(-length / 2, -0.13, z * 0.8), Vector3(length / 2, -0.13, z * 0.8), 0.16, 0.16)
				m.limb(Vector3(0, bed - 0.3, z * 0.8), Vector3(0, 0.0, z * 0.8), 0.11, 0.10)
				m.beam(Vector3(-length / 2, 0.85, z), Vector3(length / 2, 0.85, z), 0.07, 0.07)
				m.beam(Vector3(-length / 2 + 0.1, 0.0, z), Vector3(-length / 2 + 0.1, 0.9, z), 0.08, 0.08))


## Beds of herbs inside clipped hedges, which are cover for whoever comes along
## the shore.
func _garden() -> void:
	for side: float in [-1.0, 1.0]:
		for x: float in [6.0, 11.5, 17.0]:
			for z: float in [16.6, 21.0]:
				_hedge(Vector3(side * x, 0, z), 0.0)
			_hedge(Vector3(side * (x + 2.4), 0, 18.8), PI / 2)
		_herbs(Vector3(side * 8.6, 0, 26.0))
		_herbs(Vector3(side * 14.0, 0, 26.0))
	_well(Vector3(-20.5, ground_height(Vector3(-20.5, 0, 24.5)), 24.5))


func _hedge(at: Vector3, angle: float) -> void:
	at.y = ground_height(at)
	var hedge := props.add(at, angle, 14)
	hedge.called = "hedge"
	hedge.add_block(Vector3(3.0, 1.2, 0.7), Vector3(0, 0.6, 0))
	give_look(hedge, "clipped hedge %d" % (pieces.size() % 2), func(m: Masonry) -> void:
		var green := Color(0.42, 0.62, 0.34)
		m.box(Vector3(2.9, 1.1, 0.62), Vector3(0, 0.50, 0), Masonry.GRASS, green.darkened(0.3))
		for i in 10:
			m.boulder(Vector3(0.52, m.random(1.0, 1.15), 0.82), Vector3(-1.32 + i * 0.293, 0.62, 0), Masonry.GRASS, green.lightened(m.random(0.0, 0.15)))
		for x: float in [-1.4, 1.4]:
			m.boulder(Vector3.ONE * 0.62, Vector3(x, 1.35, 0), Masonry.GRASS, green))


## A raised bed that people can step over, so it stops nobody.
func _herbs(at: Vector3) -> void:
	at.y = ground_height(at)
	var plot := MeshInstance3D.new()
	plot.mesh = Masonry.shape("herb bed %d" % (int(at.x) % 2), func(m: Masonry) -> void:
		m.box(Vector3(3.4, 0.22, 1.8), Vector3(0, 0.02, 0), Masonry.EARTH)
		for z: float in [-0.9, 0.9]:
			m.beam(Vector3(-1.75, 0.08, z), Vector3(1.75, 0.08, z), 0.2, 0.08)
		for row in 4:
			for i in 9:
				var tint := [Color(0.55, 0.75, 0.45), Color(0.62, 0.60, 0.78), Color(0.80, 0.78, 0.45), Color(0.50, 0.66, 0.55)][row] as Color
				m.tuft(Vector3(-1.5 + i * 0.37, 0.1, -0.62 + row * 0.42), m.random(0.25, 0.42), 0.22, Masonry.GRASS, tint))
	plot.material_override = Masonry.material("scenery")
	plot.position = at
	add_child(plot)


## On each side of the front door, below the arches.
func _hang_banners() -> void:
	for piece in pieces:
		if piece.building == _house and piece.level == 1 and piece.outwards.z > 0.5:
			if absf(absf(piece.position.x) - 4.0) < 0.1:
				_banner(piece, Vector3(0, 2.2, 0.42))

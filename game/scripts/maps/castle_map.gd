class_name CastleMap
extends TownMap
## A castle within a moat, after Bodiam: a square of walls with a round tower
## at each corner, a great gatehouse at the head of a causeway, and a hall,
## lodgings and stable round the courtyard. A postern in the west wall opens
## on a footbridge. The walls can be walked, and brought down. Unless they have
## pointed roofs, the towers have a winding stair from the wall walk to the top.

## The middle of the courtyard, half its width, and half the outer width of the walls.
const MIDDLE := Vector3(0, 0, -4.5)
const COURT := 13.0
const WALLS := COURT + Rampart.THICK
const TOWER_AT := 16.4
const CAUSEWAY := 2.3
## How far from the middle of the map those who attack it wait, at most.
const FIELDS := 30.0
const POSTERN_Z := -16.5

## Stone, roofs and whether the towers have pointed caps, by the kind of land.
const STYLES := {
	"lowland": {"stone": Color(1.04, 0.99, 0.87), "roof": Color.WHITE, "capped": false},
	"coast": {"stone": Color(0.80, 0.84, 0.86), "roof": SLATE, "capped": false},
	"moor": {"stone": Color(0.72, 0.68, 0.64), "roof": SLATE, "capped": true},
	"waste": {"stone": Color(0.62, 0.68, 0.76), "roof": SLATE, "capped": true},
	"mountain": {"stone": Color(0.92, 0.95, 1.0), "roof": SLATE, "capped": true},
	"forest": {"stone": Color(1.05, 0.72, 0.56), "roof": OLD_TILE, "capped": false},
	"college": {"stone": Color(0.90, 0.88, 0.86), "roof": Color(1.05, 0.92, 0.86), "capped": true},
	"palace": {"stone": Color(0.185, 0.17, 0.185), "roof": Color(0.27, 0.075, 0.085), "capped": true},
}

## From the middle to the near and far bank of the moat, the depth of its bed and
## of its water, and whether an earth causeway crosses it.
var moat := Vector2(21.0, 26.3)
var bed := -1.9
var water := -0.75
var causeway := true
## How much of the water people can stand in.
const WADING := 0.4

var style := "lowland"
var holder := Faction.NOBODY
## Whether the squad starts inside, with the enemy at the gates.
var defended := false


func _init(of_style := "lowland", held_by := Faction.NOBODY) -> void:
	main_building = 0
	style = of_style
	holder = held_by
	defended = held_by == Faction.PLAYER
	# Those who attack it need room for a bombard, out of reach of the walls. The other
	# two have enough already.
	chunks = 5 if defended and style not in ["college", "palace"] else 4


func _plan_buildings() -> void:
	var hall := _building(Vector2(-2, -14.2), SOUTH, Vector2i(7, 3), false)
	hall.called = "great hall"
	hall.church = true
	hall.floors = false
	hall.ground = Building.Walls.ASHLAR
	hall.upper = Building.Walls.ASHLAR
	hall.doors = [Vector2i(Building.Side.FRONT, 1), Vector2i(Building.Side.RIGHT, 1)]
	hall.chimney = Building.Side.LEFT
	var lodging := _building(Vector2(9.6, -11.5), WEST, Vector2i(5, 3), false)
	lodging.called = "lodgings"
	lodging.ground = Building.Walls.ASHLAR
	lodging.doors = [Vector2i(Building.Side.FRONT, 1), Vector2i(Building.Side.FRONT, 4)]
	lodging.timber = BLACK_OAK
	lodging.wash = CREAM
	lodging.ridge_chimney = 3
	var stable := _building(Vector2(-9.1, -5.5), EAST, Vector2i(4, 2), false)
	stable.called = "stable"
	stable.storeys = 1
	stable.floors = false
	stable.doors = [Vector2i(Building.Side.FRONT, 0), Vector2i(Building.Side.FRONT, 2), Vector2i(Building.Side.FRONT, 3)]
	stable.wash = OCHRE
	stable.timber = SILVER_OAK

	# The walls, clockwise from the north. Those at the north and south reach into the corner towers.
	var north := _rampart(Vector3(-15, 0, -COURT), PI, 15, 15.0 * 2)
	var east := _rampart(Vector3(COURT, 0, COURT), PI / 2, 13)
	var west := _rampart(Vector3(-COURT, 0, -COURT), -PI / 2, 13)
	var south_west := _rampart(Vector3(-15, 0, COURT), 0.0, 5)
	var south_east := _rampart(Vector3(5, 0, COURT), 0.0, 5)
	if not STYLES[style]["capped"]:
		north.into_towers = {0: 1, 14: -1}
		south_west.into_towers = {0: 1}
		south_east.into_towers = {4: -1}
	west.steps = 16.6
	west.postern = int((POSTERN_Z - MIDDLE.z + COURT) / 2.0)
	east.steps = 2.0

	var gate := Gatehouse.new()
	gate.settle_at(Transform3D(Basis(), MIDDLE + Vector3(-Gatehouse.WIDE / 2, 0, COURT - 0.8)))
	buildings.append(gate)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var tower: RoundTower
		var turn := 0.0
		if STYLES[style]["capped"]:
			tower = RoundTower.new()
		else:
			tower = _stair_tower()
			# The door looks at the corner of the courtyard, where two walks meet.
			turn = atan2(-corner.x, -corner.y) - WatchTower.DOOR
		tower.settle_at(Transform3D(Basis(Vector3.UP, turn), MIDDLE + Vector3(corner.x, 0, corner.y) * TOWER_AT))
		buildings.append(tower)
	_dress(Color.BLACK)


func _stair_tower() -> WatchTower:
	var tower := WatchTower.new()
	tower.called = "tower"
	tower.radius = 3.4
	tower.storeys = 3
	tower.foot = Rampart.WALK
	return tower


## Gives every building the stone and roofs of this kind of land, the holder's
## colours, and lights of one colour in the windows, or none if it's black.
func _dress(glow: Color) -> void:
	for building in buildings:
		building.dress(STYLES[style]["stone"], STYLES[style]["roof"], Faction.SIDES[holder]["banners"], glow)


## `from` is the start of its inner edge, seen from the courtyard's middle.
func _rampart(from: Vector3, turn: float, length: int, shift := 0.0) -> Rampart:
	var wall := Rampart.new()
	wall.bays = Vector2i(length, 1)
	var basis := Basis(Vector3.UP, turn)
	wall.settle_at(Transform3D(basis, MIDDLE + from - basis * Vector3(shift, 0, 0)))
	buildings.append(wall)
	return wall


## See BattleMap.layout. This one is for castles.
static func layout() -> int:
	return 2


func squad_start() -> Array[Vector3]:
	var places: Array[Vector3] = []
	if defended:
		for i in 8:
			places.append(Vector3(-3.4 + (i % 4) * 1.6, 0, 1.4 + (i / 4) * 1.7))
		return places
	for i in 8:
		places.append(Vector3(-5.6 + i * 1.6, 0, 27.0 + (i % 2) * 1.5))
	return places


func foes() -> Array[Dictionary]:
	var posts: Array[Dictionary] = []
	for at: Vector3 in [Vector3(-3, 0, 2), Vector3(4, 0, -1)]:
		posts.append({"class": "archer", "at": at})
	for at: Vector3 in [Vector3(-1, 0, 5), Vector3(3, 0, 5), Vector3(0, 0, -3)]:
		posts.append({"class": "brute", "at": at})
	posts.append({"class": "chief", "at": Vector3(-2, 0, -9)})
	for at: Vector3 in [Vector3(-8, 6.0, 9.5), Vector3(8, 6.0, 9.5), Vector3(-14, 6.0, -8)]:
		posts.append({"class": "archer", "at": at, "exact": true})
	return posts


## Places along the causeway to the gate, for archers on the battlements to cover.
## The palace has lookouts of its own instead, and the college has no battlements.
func approach() -> Array[Vector3]:
	var places: Array[Vector3] = []
	if not defended and lookouts().is_empty() and buildings.any(func(building: Building) -> bool: return building is Rampart):
		for z: float in [27.0, 24.0, 21.0, 18.0, 15.0]:
			places.append(Vector3(0, 0, z))
	return places


func enemy_nerve() -> float:
	return 1.0 if defended else Nerve.CASTLE_NERVE


## The enemy hold the castle or lay siege to it, but don't do both at once.
func is_post(p: Vector3) -> bool:
	if defended:
		# They come up to the moat before the battle, and leave the outer fields to the gun.
		return _past_bank(p) > moat.y - moat.x and maxf(absf(p.x), absf(p.z)) < FIELDS
	return maxf(absf(p.x - MIDDLE.x), absf(p.z - MIDDLE.z)) < WALLS


# --- Ground ---

## Metres outwards from the near bank of the moat, which has rounded corners.
func _past_bank(p: Vector3) -> float:
	const ROUND := 5.0
	var out := Vector2(absf(p.x - MIDDLE.x), absf(p.z - MIDDLE.z)) - Vector2.ONE * (moat.x - ROUND)
	return Vector2(maxf(out.x, 0.0), maxf(out.y, 0.0)).length() + minf(maxf(out.x, out.y), 0.0) - ROUND


## How far into the moat a point is: 0 on dry land and 1 over its bed.
func _in_moat(p: Vector3) -> float:
	var across := _past_bank(p)
	var ditch := minf(smoothstep(-0.3, 0.9, across), smoothstep(-0.3, 0.9, moat.y - moat.x - across))
	if causeway and p.z > MIDDLE.z:
		ditch = minf(ditch, smoothstep(CAUSEWAY, CAUSEWAY + 1.1, absf(p.x)))
	return ditch


func _shape_ground() -> void:
	heights.resize(points * points)
	for z in points:
		for x in points:
			var p := _point(x, z)
			var beyond := smoothstep(6.5, 11.0, _past_bank(p))
			heights[z * points + x] = -0.05 + beyond * (sin(p.x * 0.21) * 0.25 + 0.35) + bed * _in_moat(p)


func is_soft(p: Vector3) -> bool:
	return _in_moat(p) < 0.1 and super(p)


func _ground_cover(p: Vector3, _normal: Vector3) -> Color:
	var wobble := sin(p.x * 0.9) * 0.3 + cos(p.z * 1.1 + p.x * 0.4) * 0.3
	var way := maxf(absf(p.x) - 1.9, -6.0 - p.z)
	var apron := Vector2(p.x, p.z + 3.0).length() - 5.0
	var paved := 1.0 - smoothstep(-0.4, 0.8, minf(way, apron) + wobble * 0.7)
	var yard := maxf(absf(p.x), absf(p.z - MIDDLE.z)) - COURT
	var worn := 1.0 - smoothstep(-0.5, 1.8, minf(way - 0.6, distance_to_house(p) - 1.0) + wobble)
	if yard < 0.0:
		worn = maxf(worn, 0.75 + wobble * 0.5)
	worn = maxf(worn, smoothstep(0.25, 0.7, _in_moat(p)))
	return Color(clampf(worn, 0.0, 1.0), smoothstep(0.1, 1.4, _patches(p)), paved)


# --- Scenery ---

func give_look(piece: Piece, named: String, draw: Callable) -> void:
	super(piece, named, draw)
	var stone: Color = STYLES[style]["stone"]
	for child in piece.get_children():
		if child is MeshInstance3D:
			child.set_instance_shader_parameter("stonework", Vector3(stone.r, stone.g, stone.b))


func _scatter_props() -> void:
	_water()
	_well(Vector3(1.5, 0, -3.5))
	_footbridge()
	props.cart(Vector3(-3.6, 0, -5.0), 0.5)
	props.horse("draught", Vector3(-4.7, 0, -6.0), -PI / 2, "graze")
	props.horse("riding", Vector3(4.6, 0, 3.6), 0.4, "idle")
	_rail(Vector3(4.9, 0, 5.0))
	_hay(Vector3(-6.2, 0, 2.2))
	_trough(Vector3(3.6, 0, -3.4), PI / 2)
	for at: Vector3 in [Vector3(6.3, 0, -5.6), Vector3(5.8, 0, -10.4), Vector3(5.5, 0, -5.3), Vector3(-4.4, 0, 0.6), Vector3(9.8, 0, 7.0), Vector3(-9.6, 0, 7.2)]:
		props.barrel(at)
	for at: Vector3 in [Vector3(3.9, 0, -9.8), Vector3(-6.0, 0, 6.4), Vector3(8.4, 0, -4.4), Vector3(6.6, 0, 6.9), Vector3(-3.4, 0, -9.6)]:
		_crates(at, at.x * 1.7)
	# Cover for whoever comes along the causeway.
	for at: Array in [[Vector3(-4.6, 0, 23.6), 0.1], [Vector3(4.4, 0, 23.9), -0.12], [Vector3(-9.6, 0, 24.4), 0.3], [Vector3(10.0, 0, 24.6), -0.2]]:
		props.low_wall(at[0], at[1])
	props.barrel(Vector3(-2.9, 0, 14.6))
	_crates(Vector3(3.2, 0, 15.2), 0.5)
	_hang_banners()
	for at: Array in [[Vector3(-29.5, 0, 28.5), 1.2], [Vector3(29, 0, 27.5), 1.15], [Vector3(-29.6, 0, 9), 1.0], [Vector3(29.8, 0, -12), 1.1], [Vector3(29.6, 0, 6), 0.95], [Vector3(20.5, 0, 29.5), 1.0], [Vector3(-19, 0, 29.8), 1.05]]:
		var p: Vector3 = at[0]
		p.y = ground_height(p)
		props.tree(p, at[1])


## One down the front of each of the gatehouse's towers.
func _hang_banners() -> void:
	for piece in pieces:
		if piece.building is Gatehouse and piece.level == 2:
			var at := piece.building.place.affine_inverse() * piece.position
			if at.z > Gatehouse.DEEP / 2 and absf(at.x - Gatehouse.WIDE / 2) > 1.0:
				_banner(piece)


func _water() -> void:
	deepest = water - WADING
	var surface := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.0 * minf(moat.y + 0.8, half_size), minf(moat.y + 0.8, half_size + MIDDLE.z) + moat.y + 0.8)
	surface.mesh = plane
	surface.material_override = Masonry.material("water")
	surface.position = Vector3(MIDDLE.x, water, MIDDLE.z + (moat.y + 0.8 - minf(moat.y + 0.8, half_size + MIDDLE.z)) / 2)
	add_child(surface)


## Three lengths of planks on piles, from the postern to the fields.
func _footbridge() -> void:
	var length := (moat.y - moat.x + 1.4) / 3.0
	for i in 3:
		var span := props.add(Vector3(MIDDLE.x - moat.x + 0.7 - (i + 0.5) * length, 0, POSTERN_Z), 0.0, 30)
		span.position.y = 0.0
		span.called = "footbridge"
		span.add_block(Vector3(length, 0.16, 2.0), Vector3(0, -0.02, 0))
		give_look(span, "footbridge", func(m: Masonry) -> void:
			for k in 8:
				m.beam(Vector3((k - 3.5) * length / 8, 0.03, -1.0 - m.random(0, 0.08)), Vector3((k - 3.5) * length / 8, 0.03, 1.0 + m.random(0, 0.08)), length / 8 - 0.02, 0.07, Masonry.OAK, Vector3.UP)
			for z: float in [-0.75, 0.75]:
				m.beam(Vector3(-length / 2, -0.10, z), Vector3(length / 2, -0.10, z), 0.16, 0.16)
				m.limb(Vector3(0, -2.2, z), Vector3(0, 0.0, z), 0.11, 0.10)
			m.beam(Vector3(-length / 2, 0.85, 0.98), Vector3(length / 2, 0.85, 0.98), 0.07, 0.07)
			m.beam(Vector3(-length / 2 + 0.1, 0.0, 0.98), Vector3(-length / 2 + 0.1, 0.9, 0.98), 0.08, 0.08))


## A long cloth down the front of a wall, in the holder's colours.
func _banner(wall: Piece, at := Vector3(0, 2.0, Gatehouse.DEEP / 4 + 0.16)) -> void:
	var dyes: Array = Faction.SIDES[holder]["banners"]
	var cloth := Masonry.shape("banner %s" % holder, func(m: Masonry) -> void:
		const TALL := 3.6
		const HALF := 0.62
		m.beam(Vector3(-0.8, 0.0, 0), Vector3(0.8, 0.0, 0), 0.07, 0.07)
		for i in 9:
			var y := -i * TALL / 9
			var next := -(i + 1) * TALL / 9
			var z := sin(i * 0.8) * 0.06
			var on_z := sin((i + 1) * 0.8) * 0.06
			for side in 2:
				var a := -HALF if side == 0 else 0.0
				var b := 0.0 if side == 0 else HALF
				# It ends in two tails.
				var tail_a := next - (0.45 if i == 8 and side == 0 else 0.0)
				var tail_b := next - (0.45 if i == 8 and side == 1 else 0.0)
				var corners: Array[Vector3] = [Vector3(a, y, z), Vector3(b, y, z), Vector3(b, tail_b, on_z), Vector3(a, tail_a, on_z)]
				var uvs: Array[Vector2] = []
				for corner in corners:
					uvs.append(Vector2(corner.x, corner.y))
				m.face(corners, uvs, Vector3(0, 0, 1), Masonry.CANVAS, dyes[side])
		_draw_badge(m, Vector3(0, -1.25, 0.10)))
	wall.add_look(cloth, Masonry.material("scenery")).position = at


## A sun for the college, a hammer for the Witchfinders, an eye for the Foe and
## a plain lozenge for anyone else.
func _draw_badge(m: Masonry, at: Vector3) -> void:
	var gold := Color("e0b84a")
	match holder:
		Faction.PLAYER:
			m.disc(0.24, Transform3D(Basis(), at), Masonry.CANVAS, gold)
			for i in 12:
				var turn := Basis(Vector3.BACK, i * TAU / 12)
				m.block(Vector3(0.05, 0.20, 0.02), Transform3D(turn, at + turn * Vector3(0, 0.38, 0)), Masonry.CANVAS, gold)
		Faction.WITCHFINDERS:
			m.block(Vector3(0.09, 0.95, 0.03), Transform3D(Basis(), at), Masonry.CANVAS, Color("1c1a1a"))
			m.block(Vector3(0.52, 0.24, 0.04), Transform3D(Basis(), at + Vector3(0, 0.36, 0)), Masonry.CANVAS, Color("1c1a1a"))
		Faction.FOE:
			m.block(Vector3(0.46, 0.46, 0.02), Transform3D(Basis(Vector3.BACK, PI / 4), at), Masonry.CANVAS, Color("9be04a"))
			m.disc(0.17, Transform3D(Basis(), at + Vector3(0, 0, 0.03)), Masonry.CANVAS, Color("0c0a10"))
		_:
			m.block(Vector3(0.40, 0.40, 0.02), Transform3D(Basis(Vector3.BACK, PI / 4), at), Masonry.CANVAS, gold)

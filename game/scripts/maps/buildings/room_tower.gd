class_name RoomTower
extends RoundTower
## A round tower with a room on every storey, under a tall cone of green copper.
## It stands at the corner of a house and flanks two of its sides. Each room
## opens into the house by one door, and it has no stairs of its own.

## Flat sections that make up the ring of its wall.
const SIDES := 16
const DOOR_HALF := 0.75
## Of the wall above the top room, before the roof begins.
const BROW := 1.3
const COPPER := Color(0.42, 1.45, 1.75)

## The section with the door, and those to each side of it that are inside the house.
var door := 0
const INSIDE := 1


func _init() -> void:
	super()
	radius = 4.5
	spire = 6.4


func has_rooms() -> bool:
	return true


## The copper has nothing to do with the tiles of the land it stands in.
func dress(walls: Color, _roofs: Color, banners: Array, light: Color) -> void:
	super(walls, COPPER, banners, light)


func tinder() -> Elements.Tinder:
	return Elements.Tinder.NONE


func build(map: BattleMap) -> void:
	_map = map
	var below: Array[Piece] = []
	below.resize(SIDES)
	for level in storeys:
		for i in SIDES:
			below[i] = _section(i, level, below[i])
		if level > 0:
			_floor(level)
	var cap := new_piece(storeys)
	cap.transform = place * Transform3D(Basis(), Vector3.UP * storeys * STOREY)
	cap.hp = 120
	# Its far side holds the roof up.
	cap.support = below[(door + SIDES / 2) % SIDES]
	cap.add_drum(radius + 0.1, BROW, Vector3.UP * BROW / 2)
	give_look(cap, "copper roof", _draw_copper)
	var base := new_piece(0)
	base.transform = place
	base.make_unbreakable()
	base.add_drum(radius, SLAB, Vector3.DOWN * SLAB / 2)
	give_look(base, "tower ground", func(m: Masonry) -> void: m.disc(radius, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.DOWN * 0.015), Masonry.FLAGS))


func _section(i: int, level: int, below: Piece) -> Piece:
	var angle := i * TAU / SIDES
	var out := Vector3(sin(angle), 0, cos(angle))
	var from_door := absi(wrapi(i - door, -SIDES / 2, SIDES / 2))
	var kind := Brickwork.Kind.DOOR if from_door == 0 else Brickwork.Kind.SOLID
	if from_door > INSIDE + 1 and from_door % 2 == 0:
		kind = Brickwork.Kind.WINDOW
	var middle := radius - Brickwork.THICK / 2
	var wide := 2.0 * middle * tan(PI / SIDES)
	var wall := new_piece(level)
	wall.transform = place * Transform3D(Basis(Vector3.UP, angle), out * middle + Vector3.UP * level * STOREY)
	wall.outwards = place.basis * out
	wall.hp = CollegeHouse.WALL_HP
	wall.support = below
	if level == 0:
		wall.remains = "rubble"
	Brickwork.fill(wall, kind, wide, DOOR_HALF)
	var hole: Vector3 = Brickwork.HOLES.get(kind, Vector3.ZERO)
	_edge_wall(wall, Vector2(-wide / 2, 0), Vector2(wide / 2, STOREY), 0.0, Vector2(-Brickwork.THICK / 2, Brickwork.THICK / 2), [] as Array[float], Rect2(-hole.x, hole.y, hole.x * 2, hole.z - hole.y))
	# Wide enough on the outside to meet its neighbours.
	var outer := 2.0 * radius * tan(PI / SIDES)
	give_look(wall, "tower wall %d %d %s" % [kind, level, from_door > INSIDE], Brickwork.draw.bind(kind, outer, level, from_door > INSIDE, DOOR_HALF))
	return wall


func _floor(level: int) -> void:
	var slab := new_piece(level)
	slab.indoors = true
	slab.hp = 90
	slab.transform = place * Transform3D(Basis(), Vector3.UP * level * STOREY)
	slab.add_drum(radius - 0.3, SLAB, Vector3.DOWN * SLAB / 2)
	# A hair lower than the boards of the house, which it overlaps.
	give_look(slab, "tower floor", func(m: Masonry) -> void:
		m.disc(radius - 0.3, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.DOWN * 0.015), Masonry.BOARDS)
		m.disc(radius - 0.3, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.DOWN * SLAB), Masonry.BOARDS))


func _draw_copper(m: Masonry) -> void:
	const ROUND := 32
	m.drum(radius + 0.06, radius + 0.06, 0.0, BROW, Masonry.BRICK, Brickwork.RED, ROUND)
	for i in 12:
		var around := Basis(Vector3.UP, i * TAU / 12)
		m.block(Vector3(0.34, 0.5, 0.08), Transform3D(around, around * Vector3(0, BROW * 0.5, radius + 0.05)), Masonry.CANVAS, Color(0.08, 0.06, 0.06))
	var eaves := radius + 0.4
	# The cone sweeps out at its foot.
	var steps: Array[Vector2] = [Vector2(eaves, 0), Vector2(eaves * 0.80, 0.13), Vector2(eaves * 0.40, 0.55), Vector2(0.10, 1.0)]
	for i in 3:
		m.drum(steps[i].x, steps[i + 1].x, BROW + steps[i].y * spire, BROW + steps[i + 1].y * spire, Masonry.TILES, Color.WHITE, ROUND)
	m.drum(eaves, radius - 0.1, BROW - 0.01, BROW + 0.01, Masonry.BOARDS, Color(0.5, 0.5, 0.5), ROUND)
	for i in 4:
		var around := Basis(Vector3.UP, i * TAU / 4 + PI / 4)
		var out := eaves * 0.70
		m.block(Vector3(0.62, 0.95, 1.0), Transform3D(around, around * Vector3(0, BROW + spire * 0.23 + 0.3, out - 0.5)), Masonry.TILES)
		m.block(Vector3(0.36, 0.55, 0.04), Transform3D(around, around * Vector3(0, BROW + spire * 0.23 + 0.35, out + 0.01)), Masonry.CANVAS, Color(0.06, 0.07, 0.09))
		m.block(Vector3(0.66, 0.66, 1.1), Transform3D(around * Basis(Vector3.BACK, PI / 4), around * Vector3(0, BROW + spire * 0.23 + 0.75, out - 0.5)), Masonry.TILES)
	m.beam(Vector3(0, BROW + spire - 0.2, 0), Vector3(0, BROW + spire + 1.6, 0), 0.07, 0.07)
	m.ball(Vector3(0, BROW + spire + 0.35, 0), 0.20, Color(0.75, 0.55, 0.22))
	m.block(Vector3(0.6, 0.28, 0.03), Transform3D(Basis(), Vector3(0.32, BROW + spire + 1.35, 0)), Masonry.CANVAS, Color(0.75, 0.55, 0.22))

class_name Brickwork
extends RefCounted
## The walls of the college at Caer Luan, after Egeskov Castle in Denmark: red
## brick on a granite foot that stands in the water, with round-headed windows,
## and a row of little arches that carries the top storey out over the wall.
## A section runs along x, stands on y = 0 and has its outside towards +z.

enum Kind { SOLID, WINDOW, LOOP, DOOR }

const THICK := 0.5
const TALL := Building.STOREY
## How far the foot goes down, to the bed of the lake.
const FOOT := -3.0
## Of each kind of opening: half its width, its sill and its head.
const HOLES := {Kind.WINDOW: Vector3(0.52, 0.9, 2.25), Kind.LOOP: Vector3(0.22, 1.0, 1.9), Kind.DOOR: Vector3(0.8, 0.0, 2.3)}
## The curve at the head of an opening takes up this much of its height.
const CURVE := 0.45
const RED := Color(1.0, 0.93, 0.87)


## Gives a section its substance. `doorway` is half the width of a door.
static func fill(wall: Piece, kind: Kind, wide: float, doorway := HOLES[Kind.DOOR].x) -> void:
	if kind == Kind.SOLID:
		wall.add_block(Vector3(wide, TALL, THICK), Vector3(0, TALL / 2, 0))
		return
	var hole: Vector3 = HOLES[kind]
	var half := doorway if kind == Kind.DOOR else hole.x
	if hole.y > 0.0:
		wall.add_block(Vector3(wide, hole.y, THICK), Vector3(0, hole.y / 2, 0))
	wall.add_block(Vector3(wide, TALL - hole.z, THICK), Vector3(0, (TALL + hole.z) / 2, 0))
	for x: float in [-1.0, 1.0]:
		wall.add_block(Vector3(wide / 2 - half, hole.z - hole.y, THICK), Vector3(x * (wide / 2 + half) / 2, (hole.y + hole.z) / 2, 0))


## `outside` is whether it has weather on one side, and so all the ornament.
static func draw(m: Masonry, kind: Kind, wide: float, level: int, outside: bool, doorway := HOLES[Kind.DOOR].x) -> void:
	if kind == Kind.SOLID:
		m.box(Vector3(wide, TALL, THICK), Vector3(0, TALL / 2, 0), Masonry.BRICK, RED)
	else:
		_draw_pierced(m, kind, wide, doorway)
	if not outside:
		return
	var face := THICK / 2
	if level == 0:
		m.box(Vector3(wide + 0.06, -0.1 - FOOT, THICK + 0.24), Vector3(0, (FOOT - 0.1) / 2, 0), Masonry.RUBBLE)
		# Two string courses where the brick begins.
		for y: float in [-0.06, 0.34]:
			if kind != Kind.DOOR or y < 0.0:
				m.box(Vector3(wide + 0.04, 0.12, THICK + 0.14), Vector3(0, y, 0), Masonry.ASHLAR)
	elif level == 1:
		_draw_arcade(m, wide, TALL - 0.34, face)
	else:
		m.box(Vector3(wide + 0.04, 0.16, 0.14), Vector3(0, TALL - 0.08, face + 0.07), Masonry.BRICK, RED)
		var teeth := roundi(wide / 0.25)
		for i in teeth:
			m.box(Vector3(0.12, 0.14, 0.12), Vector3((i + 0.5) * wide / teeth - wide / 2, TALL - 0.23, face + 0.06), Masonry.BRICK, RED)


static func _draw_pierced(m: Masonry, kind: Kind, wide: float, doorway: float) -> void:
	var hole: Vector3 = HOLES[kind]
	var half := doorway if kind == Kind.DOOR else hole.x
	var spring := hole.z - CURVE
	if hole.y > 0.0:
		m.box(Vector3(wide, hole.y, THICK), Vector3(0, hole.y / 2, 0), Masonry.BRICK, RED)
		m.box(Vector3(half * 2 + 0.24, 0.10, THICK + 0.16), Vector3(0, hole.y - 0.03, 0), Masonry.ASHLAR)
	var top := hole.z + 0.15
	m.box(Vector3(wide, TALL - top, THICK), Vector3(0, (TALL + top) / 2, 0), Masonry.BRICK, RED)
	for x: float in [-1.0, 1.0]:
		m.box(Vector3(wide / 2 - half, top - hole.y, THICK), Vector3(x * (wide / 2 + half) / 2, (hole.y + top) / 2, 0), Masonry.BRICK, RED)
	m.arch(half, spring, top, THICK, Masonry.ASHLAR if kind == Kind.DOOR else Masonry.BRICK)
	if kind == Kind.WINDOW:
		m.beam(Vector3(0, hole.y, 0), Vector3(0, hole.z, 0), 0.08, 0.10)
		m.beam(Vector3(-half, spring - 0.1, 0), Vector3(half, spring - 0.1, 0), 0.07, 0.09)
		for x: float in [-0.34, -0.17, 0.17, 0.34]:
			m.box(Vector3(0.014, spring - 0.1 - hole.y, 0.016), Vector3(x, (spring - 0.1 + hole.y) / 2, 0), Masonry.CANVAS, Building.LEAD)
		for y: float in [1.12, 1.34, 1.56]:
			m.box(Vector3(half * 2, 0.014, 0.016), Vector3(0, y, 0), Masonry.CANVAS, Building.LEAD)
	elif kind == Kind.DOOR:
		m.box(Vector3(half * 2 + 0.1, 0.3, THICK + 0.3), Vector3(0, -0.14, 0), Masonry.FLAGS)


## Little arches on corbels, with holes between them to drop things through.
static func _draw_arcade(m: Masonry, wide: float, y: float, face: float) -> void:
	var count := roundi(wide / 0.5)
	var step := wide / count
	m.box(Vector3(wide + 0.05, 0.22, 0.20), Vector3(0, y + 0.23, face + 0.10), Masonry.BRICK, RED)
	for i in count:
		var x := (i + 0.5) * step - wide / 2
		m.box(Vector3(step * 0.62, 0.17, 0.03), Vector3(x, y + 0.04, face + 0.012), Masonry.CANVAS, Color(0.10, 0.06, 0.05))
		for side: float in [-1.0, 1.0]:
			m.box(Vector3(step * 0.20, 0.30, 0.16), Vector3(x + side * step * 0.41, y - 0.03, face + 0.08), Masonry.BRICK, RED)
			m.block(Vector3(step * 0.26, 0.08, 0.17), Transform3D(Basis(Vector3.BACK, -side * 0.7), Vector3(x + side * step * 0.25, y + 0.10, face + 0.085)), Masonry.BRICK, RED)

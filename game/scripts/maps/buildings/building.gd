class_name Building
extends RefCounted
## A building assembled from 2 m pieces that can each be destroyed: wall
## sections, floors, roof and gables. Set the fields, then call build().
##
## Buildings are described from the front left corner of the back wall. The
## ridge runs along x, so a house that shows its gable to the street is one
## turned to face it with side 2 or 3.

const STOREY := 3.0
const SLAB := 0.2
## Height of a wall section, up to the underside of the floor above.
const WALL := STOREY - SLAB
## How far the roof rises for each metre inwards. Too steep to walk on.
const PITCH := 1.05
const EAVES := 0.5
const VERGE := 0.35
## Depth of an oak frame, and of the plaster between its timbers.
const FRAME := 0.24
const FILL := 0.15
## How far a hearth stands out from the wall, and its width.
const HEARTH := Vector2(0.44, 1.66)
## How wide a view of someone inside has to be cleared, to either side.
const SIGHT_LINE := 0.45

enum Side { BACK, FRONT, LEFT, RIGHT }
## What the walls are made of. FRAMED is an oak frame filled with plaster, on a
## stone foot at ground level.
enum Walls { FRAMED, BRICK, RUBBLE, ASHLAR }

## What people call it when they say where someone is.
var called := "house"
var place := Transform3D()
## Length and depth in sections of 2 m. The length must be 4 or more for stairs.
var bays := Vector2i(6, 4)
var storeys := 2
var ground := Walls.FRAMED
var upper := Walls.FRAMED
## Which ground floor sections hold a door, a shop front or an open arch.
var doors: Array[Vector2i] = []
var shops: Array[Vector2i] = []
var open_ground := false
## Tall pointed windows and buttresses along the back and front.
var church := false
## The colour of their glass.
var glass := Color(0.15, 0.21, 0.30)
## Floors between the storeys, reached by stairs along the back wall.
var floors := true
## Where the stairs start and how far they run, in metres along x.
var stairs := Vector2(2, 4)
## A side with a chimney against it, or -1.
var chimney := -1
## The section of the ridge that a chimney stands on, or -1.
var ridge_chimney := -1
## Colours of the limewash and the timber. The roof's multiplies its clay
## colour, and can be above 1 to turn it to slate.
var wash := Color.WHITE
var timber := Color.WHITE
var roof_tint := Color.WHITE
var stone := Color.WHITE
## Whether it is open to view now. See opens().
var opened := false

var _map: BattleMap
var _inverse := Transform3D()


func size() -> Vector2:
	return Vector2(bays) * 2.0


## Whether the walls of a storey are stone or brick. The roof counts as the
## storey above the last.
func is_stone(level: int) -> bool:
	return level < storeys and (ground if level == 0 else upper) != Walls.FRAMED


## How well its roof, floors and any timber walls burn. A house that is all of
## stone or brick doesn't, whatever is inside it.
func tinder() -> Elements.Tinder:
	return Elements.Tinder.NONE if range(storeys).all(is_stone) else Elements.Tinder.SLOW


## The level that shows the whole building.
func top() -> int:
	return storeys


## Metres outside the walls, or 0 within them.
func distance_to(p: Vector3) -> float:
	var local := _inverse * p
	var dx := maxf(maxf(-local.x, local.x - size().x), 0.0)
	var dz := maxf(maxf(-local.z, local.z - size().y), 0.0)
	return Vector2(dx, dz).length()


## Metres from a point within the building to its nearest outside wall.
func depth_inside(p: Vector3) -> float:
	var local := _inverse * p
	return minf(minf(local.x, size().x - local.x), minf(local.z, size().y - local.z))


## Which storey a point is on, or Piece.OUTSIDE.
func level_at(p: Vector3) -> int:
	if distance_to(p) > 0.0 or p.y < place.origin.y - 0.5:
		return Piece.OUTSIDE
	return clampi(int((p.y - place.origin.y + 0.4) / STOREY), 0, storeys)


## Whether a point is inside the building, counting the space under its roof.
func encloses(p: Vector3) -> bool:
	var local := _inverse * p
	if local.x < -EAVES or local.z < -EAVES or local.x > size().x + EAVES or local.z > size().y + EAVES:
		return false
	return local.y > 0.0 and local.y < storeys * STOREY + minf(local.z, size().y - local.z) * PITCH


func settle_at(at: Transform3D) -> void:
	place = at
	_inverse = at.affine_inverse()


func build(map: BattleMap) -> void:
	_map = map
	var w := bays.x
	var d := bays.y
	var below := {}
	for level in storeys:
		for side in 4:
			var along := w if side < 2 else d
			for i in along:
				var kind := "window" if i % 2 == 1 else "solid"
				if church:
					kind = "church" if side < Side.LEFT else "solid"
				if level == 0:
					if open_ground:
						kind = "arch"
					elif Vector2i(side, i) in doors:
						kind = "door"
					elif Vector2i(side, i) in shops:
						kind = "shop"
				if kind == "window" and _behind_chimney(side, i):
					kind = "solid"
				var wall := _wall(side, i, level, kind)
				var key := Vector2i(side, i)
				wall.support = below.get(key)
				below[key] = wall
	for x in w:
		for z in d:
			for level in range(1, storeys + 1):
				if floors and not (z == 0 and level < storeys and _over_stairs(x)):
					_slab(x, z, level)
	for i in w:
		_roof(0, i).support = below[Vector2i(0, i)]
		_roof(1, i).support = below[Vector2i(1, i)]
	for i in d:
		_gable(2, i).support = below[Vector2i(2, i)]
		_gable(3, i).support = below[Vector2i(3, i)]
	if chimney >= 0:
		_chimney()
	if ridge_chimney >= 0:
		_ridge_chimney()
	_slab_ground()
	if floors:
		for level in storeys - 1:
			_stairs(level)


## The stairs need a gap in the floor above wherever there is no headroom.
func _over_stairs(x: int) -> bool:
	var edge := stairs.x + stairs.y
	var low := stairs.x + stairs.y * (WALL - 2.0) / STOREY
	return x * 2.0 + 2.0 > low + 0.1 and x * 2.0 < edge - 0.1


func new_piece(level: int) -> Piece:
	var piece := Piece.new()
	piece.level = level
	piece.building = self
	piece.transform = place
	_map.add_piece(piece)
	return piece


func _material() -> ShaderMaterial:
	return Masonry.material("scenery")


## Gives it the stone and roofs of the land it stands in. A castle's buildings
## also have the colours of whoever holds it, and lights in the windows, or none
## if they are black.
func dress(walls: Color, roofs: Color, _banners: Array, _light: Color) -> void:
	stone = walls
	roof_tint = roofs


## Places on it to keep watch from over whoever comes this way.
func lookouts(_towards: Vector3) -> Array[Vector3]:
	return []


## Whether it is a wall that archers walk along the top of.
func is_wall_walk() -> bool:
	return false


## Whether it opens to view in a way of its own while someone is in it, instead
## of being cut down floor by floor. If so, it has the three methods below.
func opens() -> bool:
	return false


## Whether someone here can only be seen while it is open.
func has_within(_p: Vector3) -> bool:
	return false


func open(_eye: Vector3, _people: Array[Vector3]) -> void:
	pass


func close() -> void:
	pass


## Whether people can be inside it, under a floor or a roof.
## For one that opens: whether someone is near enough to look into it.
func is_by(_p: Vector3) -> bool:
	return false


## For one that opens: keeps what is left of its walls off these people.
func clear_over(_feet: PackedVector3Array) -> void:
	pass


func has_rooms() -> bool:
	return true


## What to cut away to look in at `people` from `eye`, like a doll's house:
## walls that face the eye on any storey in `storeys_shown`, and whatever else
## is in the way. Floors that someone is standing on stay.
func in_the_way(eye: Vector3, people: Array[Vector3], storeys_shown: Array[int]) -> Array[Piece]:
	var found: Array[Piece] = []
	for piece in _map.pieces:
		if piece.building != self:
			continue
		var to_eye := eye - piece.global_position
		if piece.outwards != Vector3.ZERO and piece.level in storeys_shown:
			if piece.outwards.dot(Vector3(to_eye.x, 0, to_eye.z).normalized()) > 0.1:
				found.append(piece)
				continue
		if people.any(func(feet: Vector3) -> bool: return _map.gap_to(piece, feet) < 0.3):
			continue
		if people.any(func(feet: Vector3) -> bool: return _hides(piece, feet + Vector3.UP * 0.9, eye)):
			found.append(piece)
	return found


## Whether a piece comes between someone's middle and the eye.
func _hides(piece: Piece, body: Vector3, eye: Vector3) -> bool:
	if Geometry3D.get_closest_point_to_segment(piece.global_position, body, eye).distance_to(piece.global_position) > piece.reach + SIGHT_LINE:
		return false
	var way := body.direction_to(eye)
	for i in range(1, ceili(size().length() / 0.4) + 1):
		if _map.gap_to(piece, body + way * i * 0.4) < SIGHT_LINE:
			return true
	return false


## Whether a point that is drawn for others has been left out, to look inside.
func is_cut(_p: Vector3) -> bool:
	return false


## Where someone means when they point at a part of the building.
func meant_by(p: Vector3) -> Vector3:
	return p


func give_look(piece: Piece, named: String, draw: Callable) -> void:
	var look := piece.add_look(Masonry.shape(named, draw), _material())
	look.set_instance_shader_parameter("wash", wash)
	look.set_instance_shader_parameter("timber", timber)
	look.set_instance_shader_parameter("roofing", Vector3(roof_tint.r, roof_tint.g, roof_tint.b))
	look.set_instance_shader_parameter("stonework", Vector3(stone.r, stone.g, stone.b))


## Notes the edges of a wall section for its outline: along the top, up the ends
## that are corners of the building, and round an opening. `thick` is where its
## two faces are at the height of its stump.
func _edge_wall(wall: Piece, from: Vector2, to: Vector2, z: float, thick: Vector2, corners: Array[float], opening := Rect2()) -> void:
	var solid := Rect2(from.x, minf(thick.x, thick.y), to.x - from.x, absf(thick.y - thick.x))
	wall.section = [solid]
	if opening.has_area() and opening.position.y < Piece.STUMP:
		wall.section = [solid.grow_side(SIDE_RIGHT, opening.position.x - to.x), solid.grow_side(SIDE_LEFT, from.x - opening.end.x)]
	var lines := PackedVector3Array([Vector3(from.x, to.y, z), Vector3(to.x, to.y, z)])
	for x in corners:
		lines.append_array([Vector3(x, from.y, z), Vector3(x, to.y, z)])
	wall.edges = lines
	if opening.has_area():
		var low := opening.position
		var high := opening.end
		for side: float in [low.x, high.x]:
			wall.opening.append_array([Vector3(side, low.y, z), Vector3(side, high.y, z)])
		wall.opening.append_array([Vector3(low.x, high.y, z), Vector3(high.x, high.y, z)])
		if low.y > 0.0:
			wall.opening.append_array([Vector3(low.x, low.y, z), Vector3(high.x, low.y, z)])


## The same for a length of roof: its ridge and eaves, and any end that is open.
func _edge_roof(roof: Piece, extent: Vector3, low: bool, high: bool) -> void:
	var x := extent.x / 2
	var z := extent.z / 2
	var lines := PackedVector3Array([Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(-x, 0, z), Vector3(x, 0, z)])
	if low:
		lines.append_array([Vector3(-x, 0, -z), Vector3(-x, 0, z)])
	if high:
		lines.append_array([Vector3(x, 0, -z), Vector3(x, 0, z)])
	roof.edges = lines


func _outwards(side: int) -> Vector3:
	return place.basis * [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT][side]


## Sides: 0 back, 1 front, 2 left, 3 right. Each section is 2 m wide.
func _section(side: int, i: int, y: float) -> Transform3D:
	var along := i * 2.0 + 1.0
	match side:
		0: return place * Transform3D(Basis(), Vector3(along, y, 0))
		1: return place * Transform3D(Basis(), Vector3(along, y, size().y))
		2: return place * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, y, along))
	return place * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(size().x, y, along))


func _wall(side: int, i: int, level: int, kind: String) -> Piece:
	var wall := new_piece(level)
	wall.transform = _section(side, i, level * STOREY)
	wall.outwards = _outwards(side)
	if level == 0:
		wall.remains = "rubble"
	var made := ground if level == 0 else upper
	if made != Walls.FRAMED:
		wall.hp = 45
	else:
		wall.tinder = tinder()
	match kind:
		"solid", "church":
			wall.add_block(Vector3(2, WALL, 0.2), Vector3(0, WALL / 2, 0))
		"window":
			_opening(wall, 1.0, 2.1, 0.6)
		"shop":
			_opening(wall, 0.9, 2.2, 0.8)
		"door":
			_opening(wall, 0.0, 2.2, 0.86)
		"arch":
			_opening(wall, 0.0, 2.35, 0.86)
	# The outer face is towards +z at the front and right, and -z elsewhere.
	var out := 1.0 if side % 2 == 1 else -1.0
	# The side walls carry the corner posts. Their sections run from front to back.
	var corner := 0
	if side >= Side.LEFT and i == 0:
		corner = 1
	elif side >= Side.LEFT and i == bays.y - 1:
		corner = -1
	var openings := {"window": Rect2(-0.6, 1.0, 1.2, 1.1), "shop": Rect2(-0.8, 0.9, 1.6, 1.3), "door": Rect2(-0.86, 0, 1.72, 2.2), "arch": Rect2(-0.86, 0, 1.72, 2.35)}
	var ends: Array[float] = []
	if corner:
		ends.append(float(corner))
	var half := FILL / 2 if made == Walls.FRAMED and level > 0 else 0.14
	_edge_wall(wall, Vector2(-1, 0), Vector2(1, WALL), 0.0, Vector2(-half, half), ends, openings.get(kind, Rect2()))
	var last := level == storeys - 1
	var named := "wall %s %d %d %d %d %s" % [kind, made, mini(level, 1), out, corner, last]
	if made == Walls.FRAMED:
		var braced := (i / 2) % 2 == 1
		give_look(wall, "%s %s" % [named, braced], _draw_framed.bind(kind, level, out, corner, braced, last))
	else:
		if kind == "church":
			named += " %s" % glass
		give_look(wall, named, _draw_masonry.bind(kind, made, level, out, corner, last))
	return wall


## Leaves a gap between two heights, `half` metres to each side of the middle.
func _opening(wall: Piece, sill: float, head: float, half: float) -> void:
	if sill > 0.0:
		wall.add_block(Vector3(2, sill, 0.2), Vector3(0, sill / 2, 0))
	wall.add_block(Vector3(2, WALL - head, 0.2), Vector3(0, (WALL + head) / 2, 0))
	for x: float in [-1.0, 1.0]:
		wall.add_block(Vector3(1.0 - half, head - sill, 0.2), Vector3(x * (1.0 + half) / 2, (head + sill) / 2, 0))


## An oak frame filled with plaster, on a stone foot at ground level.
func _draw_framed(m: Masonry, kind: String, level: int, out: float, corner: int, braced: bool, last: bool) -> void:
	var foot := 0.0
	if level == 0 and kind in ["solid", "window", "shop"]:
		foot = 0.9 if kind == "shop" else 1.0
		m.box(Vector3(2, foot + 0.4, 0.28), Vector3(0, (foot - 0.4) / 2, 0), Masonry.RUBBLE)
	var across := func(y: float, from := -1.0, to := 1.0, width := 0.16, depth := FRAME) -> void:
		m.beam(Vector3(from, y, 0), Vector3(to, y, 0), width, depth)
	var upright := func(x: float, from: float, to: float, width := 0.13, depth := FRAME) -> void:
		m.beam(Vector3(x, from, 0), Vector3(x, to, 0), width, depth)
	across.call(WALL - 0.08)
	match kind:
		"solid":
			m.box(Vector3(2, WALL - foot, FILL), Vector3(0, (WALL + foot) / 2, 0), Masonry.PLASTER)
			across.call(foot + 0.07, -1.0, 1.0, 0.16, 0.30 if level == 0 else FRAME)
			upright.call(-0.94, foot, WALL)
			upright.call(0.94, foot, WALL)
			if level > 0 and braced:
				# Curved braces make a cross, built from short straight lengths.
				for turn: float in [-1.0, 1.0]:
					var from := Vector3(-0.90 * turn, 0.12, 0)
					for step in range(1, 7):
						var t := step / 6.0
						var next := Vector3((-0.90 + 1.80 * t) * turn, 0.12 + 2.52 * t + sin(t * TAU) * 0.16, 0)
						m.beam(from, next + (next - from) * 0.06, 0.13, FRAME - 0.02 + 0.01 * turn)
						from = next
			else:
				for x: float in [-0.47, 0.0, 0.47]:
					upright.call(x, foot, WALL, 0.11)
				if level > 0:
					across.call(1.35, -1.0, 1.0, 0.13, FRAME - 0.02)
		"window":
			for x: float in [-0.8, 0.8]:
				m.box(Vector3(0.4, 1.1, FILL), Vector3(x, 1.55, 0), Masonry.PLASTER)
				upright.call(x * 1.175, foot, WALL)
				upright.call(x * 0.81, foot, WALL, 0.10)
			m.box(Vector3(2, WALL - 2.1, FILL), Vector3(0, (WALL + 2.1) / 2, 0), Masonry.PLASTER)
			across.call(2.16, -1.0, 1.0, 0.12)
			across.call(0.98, -1.0, 1.0, 0.14, 0.32)
			_draw_glazing(m)
			if level > 0:
				m.box(Vector3(2, 1.0, FILL), Vector3(0, 0.5, 0), Masonry.PLASTER)
				across.call(0.07)
				m.beam(Vector3(-0.60, 0.12, 0), Vector3(0, 0.92, 0), 0.11, FRAME - 0.02)
				m.beam(Vector3(0.60, 0.12, 0), Vector3(0, 0.92, 0), 0.11, FRAME - 0.03)
			for x: float in [-0.9, 0.9]:
				_draw_shutter(m, Vector3(x, 1.55, out * 0.155), Vector2(0.54, 1.06))
		"shop":
			_draw_shop_front(m, out)
			m.box(Vector3(2, WALL - 2.2, FILL), Vector3(0, (WALL + 2.2) / 2, 0), Masonry.PLASTER)
			for x: float in [-0.9, 0.9]:
				upright.call(x, foot, WALL, 0.2)
		"door", "arch":
			var head := 2.2 if kind == "door" else 2.35
			m.box(Vector3(2, WALL - head, FILL), Vector3(0, (WALL + head) / 2, 0), Masonry.PLASTER)
			for x: float in [-0.93, 0.93]:
				upright.call(x, -0.2, WALL, 0.15 if kind == "door" else 0.26, 0.30)
			across.call(head + 0.08, -1.0, 1.0, 0.18, 0.32)
			if kind == "door":
				upright.call(-0.35, 2.3, WALL, 0.10)
				upright.call(0.35, 2.3, WALL, 0.10)
				m.box(Vector3(1.8, 0.24, 0.5), Vector3(0, -0.105, out * 0.12), Masonry.FLAGS)
			else:
				# Curved braces turn the posts into a row of arches.
				for x: float in [-1.0, 1.0]:
					for step in 6:
						var from := Vector2.from_angle(step * PI / 12) * Vector2(0.80, 0.78)
						var to := Vector2.from_angle((step + 1.15) * PI / 12) * Vector2(0.80, 0.78)
						m.beam(Vector3(x * from.x, 1.52 + from.y, 0), Vector3(x * to.x, 1.52 + to.y, 0), 0.15, 0.2)
	if last:
		m.beam(Vector3(-1, WALL + 0.1, out * 0.06), Vector3(1, WALL + 0.1, out * 0.06), 0.2, 0.14)
	else:
		_draw_jetty(m, out)
	if corner:
		m.beam(Vector3(corner, -0.4 if level == 0 else -0.15, 0), Vector3(corner, STOREY, 0), 0.32, 0.32)


## The storey above stands forward a little, on the ends of its joists.
func _draw_jetty(m: Masonry, out: float) -> void:
	m.beam(Vector3(-1, WALL + 0.1, out * 0.11), Vector3(1, WALL + 0.1, out * 0.11), 0.2, 0.24)
	for x: float in [-0.75, -0.25, 0.25, 0.75]:
		m.beam(Vector3(x, WALL - 0.08, out * 0.05), Vector3(x, WALL - 0.08, out * 0.26), 0.13, 0.13, Masonry.OAK, Vector3.UP)


func _draw_glazing(m: Masonry) -> void:
	m.beam(Vector3(0, 1.0, 0), Vector3(0, 2.1, 0), 0.045, 0.06)
	m.beam(Vector3(-0.6, 1.62, 0), Vector3(0.6, 1.62, 0), 0.035, 0.05)


## A wide opening. Its shutter lets down as a counter, under a small roof.
func _draw_shop_front(m: Masonry, out: float) -> void:
	m.beam(Vector3(-1, 0.92, 0), Vector3(1, 0.92, 0), 0.14, 0.32)
	m.beam(Vector3(-1, 2.26, 0), Vector3(1, 2.26, 0), 0.14, 0.28)
	m.block(Vector3(1.6, 0.05, 0.55), Transform3D(Basis(), Vector3(0, 0.98, out * 0.42)), Masonry.BOARDS)
	for x: float in [-0.65, 0.65]:
		m.beam(Vector3(x, 0.50, out * 0.14), Vector3(x, 0.94, out * 0.60), 0.05, 0.05, Masonry.OAK, Vector3.RIGHT)
	var tilt := Basis(Vector3.RIGHT, out * 0.55)
	m.block(Vector3(1.96, 0.06, 0.72), Transform3D(tilt, Vector3(0, 2.36, out * 0.42)), Masonry.TILES)
	for x: float in [-0.8, 0.8]:
		m.beam(Vector3(x, 1.95, out * 0.12), Vector3(x, 2.18, out * 0.62), 0.06, 0.06, Masonry.OAK, Vector3.RIGHT)


static func _layer(made: Walls) -> int:
	return {Walls.BRICK: Masonry.BRICK, Walls.RUBBLE: Masonry.RUBBLE, Walls.ASHLAR: Masonry.ASHLAR}[made]


## Brick or stone walls, with dressed stone round the openings and corners.
func _draw_masonry(m: Masonry, kind: String, made: Walls, level: int, out: float, corner: int, last: bool) -> void:
	const THICK := 0.28
	var layer := _layer(made)
	var low := -0.4 if level == 0 else 0.0
	var gap := func(sill: float, head: float, half: float) -> void:
		if sill > 0.0:
			m.box(Vector3(2, sill - low, THICK), Vector3(0, (sill + low) / 2, 0), layer)
		m.box(Vector3(2, STOREY - head, THICK), Vector3(0, (STOREY + head) / 2, 0), layer)
		for x: float in [-1.0, 1.0]:
			var bottom := sill if sill > 0.0 else low
			m.box(Vector3(1.0 - half, head - bottom, THICK), Vector3(x * (1.0 + half) / 2, (head + bottom) / 2, 0), layer)
			m.box(Vector3(0.14, head - bottom, THICK + 0.05), Vector3(x * (half + 0.07), (head + bottom) / 2, 0), Masonry.ASHLAR)
		m.box(Vector3(half * 2 + 0.36, 0.20, THICK + 0.07), Vector3(0, head + 0.10, 0), Masonry.ASHLAR)
	match kind:
		"solid":
			m.box(Vector3(2, STOREY - low, THICK), Vector3(0, (STOREY + low) / 2, 0), layer)
		"church":
			m.box(Vector3(2, STOREY - low, THICK), Vector3(0, (STOREY + low) / 2, 0), layer)
			_draw_church_window(m, level, last)
			# Buttresses stand between the windows.
			var deep := 0.55 if level == 0 else 0.38
			m.box(Vector3(0.44, STOREY - low - (0.5 if last else 0.0), deep), Vector3(-1, (STOREY + low - (0.5 if last else 0.0)) / 2, out * (0.14 + deep / 2)), Masonry.ASHLAR)
			m.block(Vector3(0.48, 0.10, deep + 0.22), Transform3D(Basis(Vector3.RIGHT, out * 0.7), Vector3(-1, STOREY - (0.5 if last else 0.02), out * (0.10 + deep / 2))), Masonry.ASHLAR)
		"window":
			gap.call(1.0, 2.1, 0.6)
			m.box(Vector3(1.5, 0.12, THICK + 0.14), Vector3(0, 0.96, 0), Masonry.ASHLAR)
			_draw_glazing(m)
		"shop":
			gap.call(0.9, 2.2, 0.8)
			_draw_shop_front(m, out)
		"door":
			gap.call(0.0, 2.2, 0.86)
			m.box(Vector3(1.8, 0.24, 0.5), Vector3(0, -0.105, out * 0.12), Masonry.FLAGS)
		"arch":
			gap.call(0.0, 2.35, 0.80)
			m.arch(0.80, 1.62, 2.40, THICK, Masonry.ASHLAR)
	if not last:
		m.box(Vector3(2, 0.14, THICK + 0.12), Vector3(0, STOREY - 0.07, 0), Masonry.ASHLAR)
	if corner:
		for step in 5:
			var long := step % 2 == 0
			m.box(Vector3(0.50 if long else 0.38, 0.6, 0.38 if long else 0.50), Vector3(corner, 0.3 + step * 0.6, 0), Masonry.ASHLAR)
		if level == 0:
			m.box(Vector3(0.50, 0.5, 0.50), Vector3(corner, -0.25, 0), Masonry.ASHLAR)


## A tall pointed window that runs through two storeys, with dark glass.
func _draw_church_window(m: Masonry, level: int, last: bool) -> void:
	var from := 1.5 if level == 0 else 0.0
	# A hair short of the storey above, or the two would flicker when it is hidden.
	var to := 1.3 if last else STOREY - 0.01
	const HALF := 0.42
	m.box(Vector3(HALF * 2, to - from, 0.30), Vector3(0, (from + to) / 2, 0), Masonry.CANVAS, glass)
	for i in range(1, floori((to - from) / 0.5) + 1):
		m.box(Vector3(HALF * 2, 0.03, 0.32), Vector3(0, from + i * 0.5 - 0.02, 0), Masonry.CANVAS, glass.darkened(0.75))
	if level == 0:
		m.box(Vector3(1.3, 0.14, 0.44), Vector3(0, from - 0.05, 0), Masonry.ASHLAR)
	for x: float in [-1.0, 1.0]:
		m.box(Vector3(0.14, to - from, 0.40), Vector3(x * (HALF + 0.05), (from + to) / 2, 0), Masonry.ASHLAR)
	m.box(Vector3(0.07, to - from, 0.36), Vector3(0, (from + to) / 2, 0), Masonry.ASHLAR)
	if last:
		# The head of the window: two curves that meet in a point.
		for z: float in [-0.15, 0.15]:
			var corners: Array[Vector3] = [Vector3(-HALF, to, z), Vector3(HALF, to, z), Vector3(HALF * 0.72, to + 0.40, z), Vector3(0, to + 0.78, z), Vector3(-HALF * 0.72, to + 0.40, z)]
			var uvs: Array[Vector2] = []
			for at in corners:
				uvs.append(Vector2(at.x, at.y))
			m.face(corners, uvs, Vector3(0, 0, signf(z)), Masonry.CANVAS, glass)
		for x: float in [-1.0, 1.0]:
			m.beam(Vector3(x * (HALF + 0.05), to - 0.03, 0), Vector3(x * (HALF * 0.72 + 0.05), to + 0.42, 0), 0.14, 0.40, Masonry.ASHLAR)
			m.beam(Vector3(x * (HALF * 0.72 + 0.05), to + 0.40, 0), Vector3(-x * 0.02, to + 0.86, 0), 0.14, 0.40, Masonry.ASHLAR)


func _draw_shutter(m: Masonry, at: Vector3, extent: Vector2) -> void:
	for i in 3:
		var x := at.x + (i - 1) * extent.x / 3.0
		m.beam(Vector3(x, at.y - extent.y / 2, at.z), Vector3(x, at.y + extent.y / 2, at.z), extent.x / 3.0 - 0.008, 0.035)
	for y: float in [-0.33, 0.33]:
		m.beam(Vector3(at.x - extent.x * 0.46, at.y + y, at.z), Vector3(at.x + extent.x * 0.46, at.y + y, at.z), 0.08, 0.075)


func _slab(x: int, z: int, level: int) -> void:
	var slab := new_piece(level)
	slab.indoors = true
	slab.hp = 45
	slab.tinder = tinder()
	slab.transform = place * Transform3D(Basis(), Vector3(x * 2 + 1, level * STOREY, z * 2 + 1))
	slab.add_block(Vector3(2, SLAB, 2), Vector3(0, -SLAB / 2, 0))
	give_look(slab, "floor", _draw_floor)


func _draw_floor(m: Masonry) -> void:
	m.box(Vector3(2, 0.06, 2), Vector3(0, -0.03, 0), Masonry.BOARDS)
	for x: float in [-0.75, -0.25, 0.25, 0.75]:
		m.beam(Vector3(x, -0.13, -1), Vector3(x, -0.13, 1), 0.13, 0.14, Masonry.OAK, Vector3.UP)


## Half of the roof over one section of the back (0) or front (1) wall.
func _roof(side: int, i: int) -> Piece:
	var roof := new_piece(storeys)
	roof.hp = 45
	roof.tinder = tinder()
	var half := size().y / 2.0
	var last := bays.x - 1
	# The roof runs on past the end walls.
	var left := VERGE if i == 0 else 0.0
	var right := VERGE if i == last else 0.0
	var out := half + EAVES
	var slope := Vector3(2 + left + right, 0.14, out * Vector2(1, PITCH).length())
	var ridge := storeys * STOREY + 0.12 + half * PITCH
	var x := i * 2 + 1 + (right - left) / 2
	var turn := Basis() if side == 1 else Basis(Vector3.UP, PI)
	var facing := 1.0 if side == 1 else -1.0
	roof.transform = place * Transform3D(turn * Basis(Vector3.RIGHT, atan(PITCH)),
			Vector3(x, ridge - out * PITCH / 2, half + facing * out / 2))
	roof.add_block(slope, Vector3.ZERO)
	# Turned round, the left end of the back slope is on its right.
	var low := (left if side == 1 else right) > 0.0
	var high := (right if side == 1 else left) > 0.0
	_edge_roof(roof, slope, low, high)
	give_look(roof, "roof %d %s %s" % [bays.y, low, high], _draw_roof.bind(slope, low, high))
	return roof


func _draw_roof(m: Masonry, extent: Vector3, low: bool, high: bool) -> void:
	m.box(Vector3(extent.x, 0.07, extent.z), Vector3(0, 0.055, 0), Masonry.TILES)
	m.box(Vector3(extent.x, 0.03, extent.z - 0.05), Vector3(0, 0.0, 0), Masonry.BOARDS)
	var count := roundi(extent.x / 0.5)
	for i in count:
		var x := -extent.x / 2 + (i + 0.5) * extent.x / count
		m.beam(Vector3(x, -0.07, -extent.z / 2 + 0.1), Vector3(x, -0.07, extent.z / 2 - 0.04), 0.10, 0.12, Masonry.OAK, Vector3.UP)
	for end: float in [-1.0, 1.0]:
		if low if end < 0.0 else high:
			var x := end * (extent.x / 2 - 0.02)
			m.beam(Vector3(x, 0.0, -extent.z / 2), Vector3(x, 0.0, extent.z / 2), 0.06, 0.24, Masonry.OAK, Vector3.UP)
	# Ridge tiles, bedded across the join.
	var tiles := roundi(extent.x / 0.34)
	for i in tiles:
		var x := -extent.x / 2 + (i + 0.5) * extent.x / tiles
		var at := Transform3D(Basis(Vector3.BACK, 0.03), Vector3(x, 0.10, -extent.z / 2 + 0.09))
		m.block(Vector3(extent.x / tiles + 0.02, 0.06, 0.24), at, Masonry.TILES, Color("c8b8b0"))


## Closes the end of the roof above one section of a side wall.
func _gable(side: int, i: int) -> Piece:
	var gable := new_piece(storeys)
	gable.transform = _section(side, i, storeys * STOREY)
	var depth := size().y
	# Sections run from front to back, so local x falls as z rises.
	var height := func(x: float) -> float:
		var z := i * 2.0 + 1.0 - x
		return minf(z, depth - z) * PITCH
	gable.add_block(Vector3(2, height.call(0.0), 0.2), Vector3(0, height.call(0.0) / 2, 0))
	var framed := upper == Walls.FRAMED
	if framed:
		gable.tinder = tinder()
	var fill: int = Masonry.PLASTER if framed else _layer(upper)
	var draw := func(m: Masonry) -> void:
		var left: float = height.call(-1.0)
		var right: float = height.call(1.0)
		for z: float in [-0.075, 0.075]:
			var corners: Array[Vector3] = [Vector3(-1, 0, z), Vector3(1, 0, z), Vector3(1, right, z), Vector3(0, height.call(0.0), z), Vector3(-1, left, z)]
			var uvs: Array[Vector2] = []
			for corner in corners:
				uvs.append(Vector2(corner.x, -corner.y) / Masonry.METRES)
			m.face(corners, uvs, Vector3(0, 0, signf(z)), fill)
		if not framed:
			return
		m.beam(Vector3(-1, 0.08, 0), Vector3(1, 0.08, 0), 0.18, 0.26)
		for x: float in [-0.94, -0.33, 0.33, 0.94]:
			if height.call(x) > 0.25:
				m.beam(Vector3(x, 0.1, 0), Vector3(x, height.call(x), 0), 0.13, 0.24)
		if minf(left, right) > 1.5:
			m.beam(Vector3(-1, 1.95, 0), Vector3(1, 1.95, 0), 0.15, 0.22)
	give_look(gable, "gable %d %d %d" % [bays.y, i, upper], draw)
	return gable


## Whether a chimney would block a window in a section of wall.
func _behind_chimney(side: int, i: int) -> bool:
	return side == chimney and absf(i * 2.0 + 1.0 - size().y / 2) < 1.4


## Whether there is a wall for a hearth to stand against, under the chimney.
func _has_hearth() -> bool:
	if open_ground:
		return false
	for i in bays.y:
		if _behind_chimney(chimney, i) and (Vector2i(chimney, i) in doors or Vector2i(chimney, i) in shops):
			return false
	return true


## A stack against one end, in lengths that rest on each other. The lowest has
## the hearth, on the other side of the wall.
func _chimney() -> void:
	var below: Piece = null
	var brick := ground == Walls.BRICK
	for level in storeys + 1:
		var tall := STOREY if level < storeys else size().y / 2 * PITCH + 1.2
		var width := maxf(1.7 - level * 0.35, 0.9)
		var stack := new_piece(level)
		stack.hp = 60
		stack.support = below
		stack.transform = place * Transform3D(Basis(), Vector3(-0.5 if chimney == Side.LEFT else size().x + 0.5, level * STOREY, size().y / 2))
		stack.add_block(Vector3(0.76, tall, width), Vector3(0, tall / 2, 0))
		var last := level == storeys
		var inwards := 0.0
		if level == 0 and _has_hearth():
			inwards = 1.0 if chimney == Side.LEFT else -1.0
			stack.add_block(Vector3(HEARTH.x, WALL, HEARTH.y), Vector3(inwards * (0.64 + HEARTH.x / 2), WALL / 2, 0))
		var draw := func(m: Masonry) -> void:
			if inwards:
				_draw_hearth(m, inwards, Masonry.BRICK if brick else Masonry.RUBBLE)
			var sunk := 0.5 if level == 0 else 0.0
			m.box(Vector3(0.76, tall + sunk, width), Vector3(0, (tall - sunk) / 2, 0), Masonry.BRICK if brick else Masonry.RUBBLE)
			if level > 0:
				# A course of flat stones where the stack narrows.
				m.box(Vector3(0.84, 0.10, width + 0.43), Vector3.ZERO, Masonry.FLAGS)
			if last:
				_draw_chimney_top(m, tall, Vector2(0.76, width))
		give_look(stack, "chimney %d %s %s %.1f %d" % [level, last, brick, tall, inwards], draw)
		below = stack


## An open fireplace with an oak beam across it, and the breast above. The wall
## it stands against is half a metre from the middle of the stack.
func _draw_hearth(m: Masonry, inwards: float, layer: int) -> void:
	const OPENING := Vector2(1.10, 1.20)
	var soot := Color(0.13, 0.11, 0.10)
	var part := func(from: float, to: float, low: float, high: float, wide: float, z: float, made: int, tint := Color.WHITE) -> void:
		m.box(Vector3(to - from, high - low, wide), Vector3(inwards * (from + to) / 2, (low + high) / 2, z), made, tint)
	var front := 0.64 + HEARTH.x
	var jamb := (HEARTH.y - OPENING.x) / 2
	for side: float in [-1.0, 1.0]:
		var z := side * (OPENING.x + jamb) / 2
		part.call(0.60, front, 0.0, OPENING.y, jamb, z, layer)
		part.call(0.66, front - 0.03, 0.0, OPENING.y, 0.02, side * (OPENING.x / 2 - 0.01), layer, soot)
	part.call(0.60, 0.68, 0.0, OPENING.y, OPENING.x, 0.0, layer, soot)
	part.call(0.66, front - 0.03, OPENING.y - 0.02, OPENING.y, OPENING.x, 0.0, layer, soot)
	m.beam(Vector3(inwards * (front - 0.09), OPENING.y + 0.12, -HEARTH.y / 2 - 0.04), Vector3(inwards * (front - 0.09), OPENING.y + 0.12, HEARTH.y / 2 + 0.04), 0.24, 0.26, Masonry.OAK, Vector3.UP)
	part.call(0.60, front - 0.06, OPENING.y, WALL, HEARTH.y - 0.16, 0.0, layer)
	# A stone to keep the embers off the floor, ash, and logs on a pair of irons.
	part.call(0.62, front + 0.42, 0.0, 0.05, HEARTH.y, 0.0, Masonry.FLAGS)
	part.call(0.70, front - 0.06, 0.05, 0.08, 0.80, 0.0, Masonry.EARTH, Color(0.42, 0.40, 0.38))
	var middle := inwards * (0.66 + front) / 2
	for z: float in [-0.25, 0.25]:
		m.beam(Vector3(inwards * 0.72, 0.15, z), Vector3(inwards * (front + 0.02), 0.15, z), 0.035, 0.035, Masonry.OAK, Vector3.UP)
		m.beam(Vector3(inwards * front, 0.05, z), Vector3(inwards * front, 0.42, z), 0.035, 0.035, Masonry.OAK)
	for log: Vector3 in [Vector3(-0.08, 0.22, 0.02), Vector3(0.08, 0.22, -0.03), Vector3(0.0, 0.33, 0.01)]:
		m.limb(Vector3(middle + log.x, log.y, -0.40 + log.z), Vector3(middle + log.x + 0.03, log.y, 0.40 + log.z), 0.065, 0.055, 7, Masonry.BARK, Color(0.55, 0.5, 0.46))


func _draw_chimney_top(m: Masonry, tall: float, wide: Vector2) -> void:
	m.box(Vector3(wide.x + 0.16, 0.12, wide.y + 0.16), Vector3(0, tall - 0.30, 0), Masonry.FLAGS)
	m.box(Vector3(wide.x + 0.08, 0.10, wide.y + 0.08), Vector3(0, tall, 0), Masonry.FLAGS)
	for end: float in [-0.25, 0.25]:
		m.limb(Vector3(0, tall, end), Vector3(0, tall + 0.42, end), 0.14, 0.11, 8, Masonry.TILES)


## A brick stack that comes up through the ridge.
func _ridge_chimney() -> void:
	var stack := new_piece(storeys)
	stack.hp = 60
	var tall := size().y / 2 * PITCH + 1.3
	stack.transform = place * Transform3D(Basis(), Vector3(ridge_chimney * 2 + 1, storeys * STOREY, size().y / 2))
	stack.add_block(Vector3(0.7, tall, 1.0), Vector3(0, tall / 2, 0))
	var draw := func(m: Masonry) -> void:
		m.box(Vector3(0.7, tall, 1.0), Vector3(0, tall / 2, 0), Masonry.BRICK)
		_draw_chimney_top(m, tall, Vector2(0.7, 1.0))
	give_look(stack, "ridge chimney %d" % bays.y, draw)


func _slab_ground() -> void:
	var slab := new_piece(0)
	slab.make_unbreakable()
	var wide := Vector3(size().x, SLAB, size().y)
	var at := Vector3(size().x / 2, -SLAB / 2, size().y / 2)
	slab.add_block(wide, at)
	give_look(slab, "ground floor %s" % bays, func(m: Masonry) -> void: m.box(wide, at, Masonry.FLAGS))


func _stairs(level: int) -> void:
	var flight := new_piece(level)
	flight.indoors = true
	flight.hp = 60
	flight.tinder = tinder()
	flight.transform = place * Transform3D(Basis(), Vector3(0, level * STOREY, 0))
	var angle := atan2(STOREY, stairs.y)
	var length := Vector2(stairs.y, STOREY).length()
	# The box is shifted so its top face is the slope.
	var centre := Vector3(stairs.x + stairs.y / 2, STOREY / 2, 1.05) - Vector3(-sin(angle), cos(angle), 0) * 0.1
	flight.add_block(Vector3(length, 0.2, 1.8), centre, angle)
	give_look(flight, "stairs %s" % stairs, _draw_stairs)


func _draw_stairs(m: Masonry) -> void:
	for z: float in [0.2, 1.05, 1.9]:
		m.beam(Vector3(stairs.x + 0.1, -0.12, z), Vector3(stairs.x + stairs.y, 2.83, z), 0.24, 0.09)
	var tread := stairs.y / 12.0
	for i in 12:
		var at := Vector3(stairs.x + (i + 0.5) * tread, 0.13 + i * 0.25, 0)
		m.beam(at + Vector3(0, 0, 0.15), at + Vector3(0, 0, 1.95), tread, 0.06, Masonry.OAK, Vector3.UP)

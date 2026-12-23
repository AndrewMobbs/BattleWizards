class_name BattleMap
extends Node3D
## The battlefield: sloped ground in chunks, a two-storey half-timbered house
## set at an angle, and some trees, boulders and field walls for cover.

const HALF_SIZE := 24.0
const CELL := 0.5
const CHUNKS := 3
const CHUNK_CELLS := 32
const POINTS := CHUNKS * CHUNK_CELLS + 1
const STOREY := 3.0
const HOUSE_SIZE := Vector2(12, 8)
const SLAB := 0.2
## Height of a wall section, up to the underside of the floor above.
const WALL := STOREY - SLAB
## How far the roof rises for each metre inwards. Too steep to walk on.
const PITCH := 1.05
const EAVES := 0.5
const VERGE := 0.35

var heights := PackedFloat32Array()
var pieces: Array[Piece] = []
var house := Transform3D()
var _house_inverse := Transform3D()
var _chunk_meshes: Array[MeshInstance3D] = []
var _chunk_shapes: Array[CollisionShape3D] = []


func build() -> void:
	house = Transform3D(Basis(Vector3.UP, deg_to_rad(20.0)), Vector3(-3, 0, -5))
	_shape_ground()
	house.origin.y = _natural_height(house * Vector3(6, 0, 4))
	_house_inverse = house.affine_inverse()
	_level_house_site()
	for i in CHUNKS * CHUNKS:
		var body := StaticBody3D.new()
		body.collision_mask = 0
		var mesh := MeshInstance3D.new()
		mesh.material_override = Masonry.material("ground")
		var shape := CollisionShape3D.new()
		body.add_child(mesh)
		body.add_child(shape)
		add_child(body)
		_chunk_meshes.append(mesh)
		_chunk_shapes.append(shape)
		_build_chunk(i)
	_build_house()
	_scatter_props()


# --- Ground ---

func _natural_height(p: Vector3) -> float:
	return p.x * 0.05 - p.z * 0.06 + sin(p.x * 0.17) * 0.9 + cos(p.z * 0.21 + p.x * 0.05) * 0.8


func _point(x: int, z: int) -> Vector3:
	return Vector3(x * CELL - HALF_SIZE, heights[z * POINTS + x], z * CELL - HALF_SIZE)


func _shape_ground() -> void:
	heights.resize(POINTS * POINTS)
	for z in POINTS:
		for x in POINTS:
			heights[z * POINTS + x] = _natural_height(_point(x, z))


## Metres outside the house footprint, or 0 within it.
func _distance_to_house(p: Vector3) -> float:
	var local := _house_inverse * p
	var dx := maxf(maxf(-local.x, local.x - HOUSE_SIZE.x), 0.0)
	var dz := maxf(maxf(-local.z, local.z - HOUSE_SIZE.y), 0.0)
	return Vector2(dx, dz).length()


func _level_house_site() -> void:
	for z in POINTS:
		for x in POINTS:
			var i := z * POINTS + x
			var blend := smoothstep(1.5, 6.0, _distance_to_house(_point(x, z)))
			heights[i] = lerpf(house.origin.y - 0.05, heights[i], blend)


func ground_height(p: Vector3) -> float:
	var x := clampi(roundi((p.x + HALF_SIZE) / CELL), 0, POINTS - 1)
	var z := clampi(roundi((p.z + HALF_SIZE) / CELL), 0, POINTS - 1)
	return heights[z * POINTS + x]


## Exact height of the drawn surface, including between grid points.
func surface_height(p: Vector3) -> float:
	var gx := clampf((p.x + HALF_SIZE) / CELL, 0.0, POINTS - 1.001)
	var gz := clampf((p.z + HALF_SIZE) / CELL, 0.0, POINTS - 1.001)
	var i := int(gz) * POINTS + int(gx)
	var fx := fmod(gx, 1.0)
	var fz := fmod(gz, 1.0)
	if fx + fz <= 1.0:
		return heights[i] + (heights[i + 1] - heights[i]) * fx + (heights[i + POINTS] - heights[i]) * fz
	var far := heights[i + POINTS + 1]
	return far + (heights[i + POINTS] - far) * (1.0 - fx) + (heights[i + 1] - far) * (1.0 - fz)


func can_raise(centre: Vector3, radius: float) -> bool:
	return _distance_to_house(centre) > radius + 1.0 and maxf(absf(centre.x), absf(centre.z)) < HALF_SIZE - radius - 1.0


## Pushes up a steep mound. Returns the half width of the area that changed.
func raise_ground(centre: Vector3, radius: float, height: float) -> float:
	var outer := radius + 0.7
	for z in POINTS:
		for x in POINTS:
			var p := _point(x, z)
			var d := Vector2(p.x - centre.x, p.z - centre.z).length()
			if d < outer:
				heights[z * POINTS + x] += height * (1.0 - smoothstep(radius - 0.3, outer, d))
	for i in CHUNKS * CHUNKS:
		var size := CHUNK_CELLS * CELL
		var corner := Vector2(i % CHUNKS, i / CHUNKS) * size - Vector2.ONE * HALF_SIZE
		if Rect2(corner, Vector2.ONE * size).grow(outer).has_point(Vector2(centre.x, centre.z)):
			_build_chunk(i)
	return outer


func _build_chunk(index: int) -> void:
	var x0 := index % CHUNKS * CHUNK_CELLS
	var z0 := index / CHUNKS * CHUNK_CELLS
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	var faces := PackedVector3Array()
	var row := CHUNK_CELLS + 1
	for z in range(z0, z0 + row):
		for x in range(x0, x0 + row):
			var p := _point(x, z)
			var slope_x := _point(mini(x + 1, POINTS - 1), z) - _point(maxi(x - 1, 0), z)
			var slope_z := _point(x, mini(z + 1, POINTS - 1)) - _point(x, maxi(z - 1, 0))
			var normal := slope_z.cross(slope_x).normalized()
			vertices.append(p)
			normals.append(normal)
			colours.append(_ground_cover(p, normal))
	for z in CHUNK_CELLS:
		for x in CHUNK_CELLS:
			var a := z * row + x
			for i: int in [a, a + 1, a + row, a + 1, a + row + 1, a + row]:
				indices.append(i)
				faces.append(vertices[i])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_chunk_meshes[index].mesh = mesh
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	_chunk_shapes[index].shape = shape


## Red is bare earth: on steep banks, round the house and along the path to its
## door. Green is bleached grass, on the higher and drier parts.
func _ground_cover(p: Vector3, normal: Vector3) -> Color:
	var bank := smoothstep(0.12, 0.35, 1.0 - normal.y)
	var yard := 1.0 - smoothstep(0.3, 2.6, _distance_to_house(p))
	var local := _house_inverse * p
	var path := 0.0
	if local.z > HOUSE_SIZE.y:
		var bend := 3.0 + sin((local.z - HOUSE_SIZE.y) * 0.32) * 1.4
		path = 1.0 - smoothstep(0.5, 1.7, absf(local.x - bend))
	var patches := sin(p.x * 0.31 + 1.3) * cos(p.z * 0.27) + sin(p.x * 0.13 - p.z * 0.19) * 0.7
	return Color(maxf(bank, maxf(yard, path)), smoothstep(-0.2, 1.3, patches), 0.0)


# --- House ---

func _build_house() -> void:
	var w := int(HOUSE_SIZE.x / 2.0)
	var d := int(HOUSE_SIZE.y / 2.0)
	var below := {}
	for level in 2:
		for side in 4:
			var along := w if side < 2 else d
			for i in along:
				var kind := "window" if i % 2 == 1 else "solid"
				if level == 0 and ((side == 1 and i == 1) or (side == 3 and i == 2)):
					kind = "door"
				var wall := _wall(side, i, level, kind)
				var key := Vector2i(side, i)
				wall.support = below.get(key)
				below[key] = wall
	for x in w:
		for z in d:
			# The stairs rise along the back wall and need a gap above them.
			if not (z == 0 and (x == 2 or x == 3)):
				_slab(x, z, 1)
			_slab(x, z, 2)
	for i in w:
		_roof(0, i).support = below[Vector2i(0, i)]
		_roof(1, i).support = below[Vector2i(1, i)]
	for i in d:
		_gable(2, i).support = below[Vector2i(2, i)]
		_gable(3, i).support = below[Vector2i(3, i)]
	_chimney()
	_slab_ground()
	_stairs()


func _house_piece(level: int) -> Piece:
	var piece := Piece.new()
	piece.level = level
	piece.transform = house
	add_child(piece)
	pieces.append(piece)
	return piece


## Sides: 0 back, 1 front, 2 left, 3 right. Each section is 2 m wide.
func _section(side: int, i: int, y: float) -> Transform3D:
	var along := i * 2.0 + 1.0
	match side:
		0: return house * Transform3D(Basis(), Vector3(along, y, 0))
		1: return house * Transform3D(Basis(), Vector3(along, y, HOUSE_SIZE.y))
		2: return house * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, y, along))
	return house * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(HOUSE_SIZE.x, y, along))


func _wall(side: int, i: int, level: int, kind: String) -> Piece:
	var wall := _house_piece(level)
	wall.transform = _section(side, i, level * STOREY)
	match kind:
		"solid":
			wall.add_block(Vector3(2, WALL, 0.2), Vector3(0, WALL / 2, 0))
		"window":
			wall.add_block(Vector3(2, 1.0, 0.2), Vector3(0, 0.5, 0))
			wall.add_block(Vector3(2, WALL - 2.1, 0.2), Vector3(0, (WALL + 2.1) / 2, 0))
			for x: float in [-0.8, 0.8]:
				wall.add_block(Vector3(0.4, 1.1, 0.2), Vector3(x, 1.55, 0))
		"door":
			wall.add_block(Vector3(2, WALL - 2.2, 0.2), Vector3(0, (WALL + 2.2) / 2, 0))
			for x: float in [-0.93, 0.93]:
				wall.add_block(Vector3(0.14, 2.2, 0.2), Vector3(x, 1.1, 0))
	# The outer face is towards +z at the front and right, and -z elsewhere.
	var out := 1.0 if side % 2 == 1 else -1.0
	# The side walls carry the corner posts. Their sections run from front to back.
	var corner := 0
	if side >= 2 and i == 0:
		corner = 1
	elif side >= 2 and i == int(HOUSE_SIZE.y / 2.0) - 1:
		corner = -1
	var braced := (i / 2) % 2
	var shape_name := "wall %s %d %d %d %d" % [kind, level, out, corner, braced]
	wall.add_look(Masonry.shape(shape_name, _draw_wall.bind(kind, level, out, corner, braced)), Masonry.material("scenery"))
	return wall


## Rubble stone below on the ground floor, and an oak frame filled with plaster above.
func _draw_wall(m: Masonry, kind: String, level: int, out: float, corner: int, braced: int) -> void:
	const FRAME := 0.24
	const FILL := 0.15
	var foot := 0.0
	if level == 0 and kind != "door":
		foot = 1.0
		m.box(Vector3(2, 1.4, 0.28), Vector3(0, 0.3, 0), Masonry.RUBBLE)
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
			if level == 1 and braced:
				# Curved braces make a cross, built from short straight lengths.
				for turn: float in [-1.0, 1.0]:
					var last := Vector3(-0.90 * turn, 0.12, 0)
					for step in range(1, 7):
						var t := step / 6.0
						var next := Vector3((-0.90 + 1.80 * t) * turn, 0.12 + 2.52 * t + sin(t * TAU) * 0.16, 0)
						m.beam(last, next + (next - last) * 0.06, 0.13, FRAME - 0.02 + 0.01 * turn)
						last = next
			else:
				for x: float in [-0.47, 0.0, 0.47]:
					upright.call(x, foot, WALL, 0.11)
				if level == 1:
					across.call(1.35, -1.0, 1.0, 0.13, FRAME - 0.02)
		"window":
			for x: float in [-0.8, 0.8]:
				m.box(Vector3(0.4, 1.1, FILL), Vector3(x, 1.55, 0), Masonry.PLASTER)
				upright.call(x * 1.175, foot, WALL)
				upright.call(x * 0.81, foot, WALL, 0.10)
			m.box(Vector3(2, WALL - 2.1, FILL), Vector3(0, (WALL + 2.1) / 2, 0), Masonry.PLASTER)
			across.call(2.16, -1.0, 1.0, 0.12)
			across.call(0.98, -1.0, 1.0, 0.14, 0.32)
			upright.call(0.0, 1.0, 2.1, 0.045, 0.06)
			across.call(1.62, -0.6, 0.6, 0.035, 0.05)
			if level == 1:
				m.box(Vector3(2, 1.0, FILL), Vector3(0, 0.5, 0), Masonry.PLASTER)
				across.call(0.07)
				m.beam(Vector3(-0.60, 0.12, 0), Vector3(0, 0.92, 0), 0.11, FRAME - 0.02)
				m.beam(Vector3(0.60, 0.12, 0), Vector3(0, 0.92, 0), 0.11, FRAME - 0.03)
			for x: float in [-0.9, 0.9]:
				_draw_shutter(m, Vector3(x, 1.55, out * 0.155), Vector2(0.54, 1.06))
		"door":
			m.box(Vector3(2, WALL - 2.2, FILL), Vector3(0, (WALL + 2.2) / 2, 0), Masonry.PLASTER)
			for x: float in [-0.93, 0.93]:
				upright.call(x, -0.2, WALL, 0.15, 0.30)
			across.call(2.28, -1.0, 1.0, 0.18, 0.32)
			upright.call(-0.35, 2.3, WALL, 0.10)
			upright.call(0.35, 2.3, WALL, 0.10)
			m.box(Vector3(1.8, 0.24, 0.5), Vector3(0, -0.105, out * 0.12), Masonry.FLAGS)
	if level == 0:
		# The upper storey stands forward a little, on the ends of its joists.
		m.beam(Vector3(-1, WALL + 0.1, out * 0.11), Vector3(1, WALL + 0.1, out * 0.11), 0.2, 0.24)
		for x: float in [-0.75, -0.25, 0.25, 0.75]:
			m.beam(Vector3(x, WALL - 0.08, out * 0.05), Vector3(x, WALL - 0.08, out * 0.26), 0.13, 0.13, Masonry.OAK, Vector3.UP)
	else:
		m.beam(Vector3(-1, WALL + 0.1, out * 0.06), Vector3(1, WALL + 0.1, out * 0.06), 0.2, 0.14)
	if corner:
		m.beam(Vector3(corner, -0.4 if level == 0 else -0.15, 0), Vector3(corner, STOREY, 0), 0.32, 0.32)


func _draw_shutter(m: Masonry, at: Vector3, size: Vector2) -> void:
	for i in 3:
		var x := at.x + (i - 1) * size.x / 3.0
		m.beam(Vector3(x, at.y - size.y / 2, at.z), Vector3(x, at.y + size.y / 2, at.z), size.x / 3.0 - 0.008, 0.035)
	for y: float in [-0.33, 0.33]:
		m.beam(Vector3(at.x - size.x * 0.46, at.y + y, at.z), Vector3(at.x + size.x * 0.46, at.y + y, at.z), 0.08, 0.075)


func _slab(x: int, z: int, level: int) -> void:
	var slab := _house_piece(level)
	slab.hp = 45
	slab.transform = house * Transform3D(Basis(), Vector3(x * 2 + 1, level * STOREY, z * 2 + 1))
	slab.add_block(Vector3(2, SLAB, 2), Vector3(0, -SLAB / 2, 0))
	slab.add_look(Masonry.shape("floor", _draw_floor), Masonry.material("scenery"))


func _draw_floor(m: Masonry) -> void:
	m.box(Vector3(2, 0.06, 2), Vector3(0, -0.03, 0), Masonry.BOARDS)
	for x: float in [-0.75, -0.25, 0.25, 0.75]:
		m.beam(Vector3(x, -0.13, -1), Vector3(x, -0.13, 1), 0.13, 0.14, Masonry.OAK, Vector3.UP)


## Half of the roof over one section of the back (0) or front (1) wall.
func _roof(side: int, i: int) -> Piece:
	var roof := _house_piece(2)
	roof.hp = 45
	var half := HOUSE_SIZE.y / 2.0
	var last := int(HOUSE_SIZE.x / 2.0) - 1
	# The roof runs on past the end walls.
	var left := VERGE if i == 0 else 0.0
	var right := VERGE if i == last else 0.0
	var out := half + EAVES
	var size := Vector3(2 + left + right, 0.14, out * Vector2(1, PITCH).length())
	var ridge := 2 * STOREY + 0.12 + half * PITCH
	var x := i * 2 + 1 + (right - left) / 2
	var turn := Basis() if side == 1 else Basis(Vector3.UP, PI)
	var facing := 1.0 if side == 1 else -1.0
	roof.transform = house * Transform3D(turn * Basis(Vector3.RIGHT, atan(PITCH)),
			Vector3(x, ridge - out * PITCH / 2, half + facing * out / 2))
	roof.add_block(size, Vector3.ZERO)
	# Turned round, the left end of the back slope is on its right.
	var low := (left if side == 1 else right) > 0.0
	var high := (right if side == 1 else left) > 0.0
	roof.add_look(Masonry.shape("roof %s %s" % [low, high], _draw_roof.bind(size, low, high)), Masonry.material("scenery"))
	return roof


func _draw_roof(m: Masonry, size: Vector3, low: bool, high: bool) -> void:
	m.box(Vector3(size.x, 0.07, size.z), Vector3(0, 0.055, 0), Masonry.TILES)
	m.box(Vector3(size.x, 0.03, size.z - 0.05), Vector3(0, 0.0, 0), Masonry.BOARDS)
	var count := roundi(size.x / 0.5)
	for i in count:
		var x := -size.x / 2 + (i + 0.5) * size.x / count
		m.beam(Vector3(x, -0.07, -size.z / 2 + 0.1), Vector3(x, -0.07, size.z / 2 - 0.04), 0.10, 0.12, Masonry.OAK, Vector3.UP)
	for end: float in [-1.0, 1.0]:
		if low if end < 0.0 else high:
			var x := end * (size.x / 2 - 0.02)
			m.beam(Vector3(x, 0.0, -size.z / 2), Vector3(x, 0.0, size.z / 2), 0.06, 0.24, Masonry.OAK, Vector3.UP)
	# Ridge tiles, bedded across the join.
	var tiles := roundi(size.x / 0.34)
	for i in tiles:
		var x := -size.x / 2 + (i + 0.5) * size.x / tiles
		var at := Transform3D(Basis(Vector3.BACK, 0.03), Vector3(x, 0.10, -size.z / 2 + 0.09))
		m.block(Vector3(size.x / tiles + 0.02, 0.06, 0.24), at, Masonry.TILES, Color("c8b8b0"))


## Closes the end of the roof above one section of a side wall.
func _gable(side: int, i: int) -> Piece:
	var gable := _house_piece(2)
	gable.transform = _section(side, i, 2 * STOREY)
	var depth := HOUSE_SIZE.y
	# Sections run from front to back, so local x falls as z rises.
	var height := func(x: float) -> float:
		var z := i * 2.0 + 1.0 - x
		return minf(z, depth - z) * PITCH
	gable.add_block(Vector3(2, height.call(0.0), 0.2), Vector3(0, height.call(0.0) / 2, 0))
	var draw := func(m: Masonry) -> void:
		var left: float = height.call(-1.0)
		var right: float = height.call(1.0)
		for z: float in [-0.075, 0.075]:
			var corners: Array[Vector3] = [Vector3(-1, 0, z), Vector3(1, 0, z), Vector3(1, right, z), Vector3(-1, left, z)]
			var uvs: Array[Vector2] = []
			for corner in corners:
				uvs.append(Vector2(corner.x, -corner.y) / Masonry.METRES)
			m.face(corners, uvs, Vector3(0, 0, signf(z)), Masonry.PLASTER)
		m.beam(Vector3(-1, 0.08, 0), Vector3(1, 0.08, 0), 0.18, 0.26)
		for x: float in [-0.94, -0.33, 0.33, 0.94]:
			if height.call(x) > 0.25:
				m.beam(Vector3(x, 0.1, 0), Vector3(x, height.call(x), 0), 0.13, 0.24)
		if minf(left, right) > 1.5:
			m.beam(Vector3(-1, 1.95, 0), Vector3(1, 1.95, 0), 0.15, 0.22)
	gable.add_look(Masonry.shape("gable %d" % i, draw), Masonry.material("scenery"))
	return gable


## A stone stack against the left wall, in three lengths that rest on each other.
func _chimney() -> void:
	var below: Piece = null
	for level in 3:
		var tall := STOREY if level < 2 else 5.4
		var width := 1.7 - level * 0.35
		var stack := _house_piece(level)
		stack.hp = 60
		stack.support = below
		stack.transform = house * Transform3D(Basis(), Vector3(-0.5, level * STOREY, HOUSE_SIZE.y / 2))
		stack.add_block(Vector3(0.76, tall, width), Vector3(0, tall / 2, 0))
		var draw := func(m: Masonry) -> void:
			var sunk := 0.5 if level == 0 else 0.0
			m.box(Vector3(0.76, tall + sunk, width), Vector3(0, (tall - sunk) / 2, 0), Masonry.RUBBLE)
			if level > 0:
				# A course of flat stones where the stack narrows.
				m.box(Vector3(0.84, 0.10, width + 0.43), Vector3(0, 0.0, 0), Masonry.FLAGS)
			if level == 2:
				m.box(Vector3(0.92, 0.12, width + 0.16), Vector3(0, tall - 0.30, 0), Masonry.FLAGS)
				m.box(Vector3(0.84, 0.10, width + 0.08), Vector3(0, tall, 0), Masonry.FLAGS)
				for end: float in [-0.27, 0.27]:
					m.limb(Vector3(0, tall, end), Vector3(0, tall + 0.42, end), 0.15, 0.12, 8, Masonry.TILES)
		stack.add_look(Masonry.shape("chimney %d" % level, draw), Masonry.material("scenery"))
		below = stack


func _slab_ground() -> void:
	var slab := _house_piece(0)
	slab.hp = 100000
	var size := Vector3(HOUSE_SIZE.x, SLAB, HOUSE_SIZE.y)
	var at := Vector3(HOUSE_SIZE.x / 2, -SLAB / 2, HOUSE_SIZE.y / 2)
	slab.add_block(size, at)
	slab.add_look(Masonry.shape("ground floor", func(m: Masonry) -> void: m.box(size, at, Masonry.FLAGS)), Masonry.material("scenery"))


func _stairs() -> void:
	var stairs := _house_piece(0)
	stairs.hp = 60
	var run := 6.0
	var angle := atan2(STOREY, run)
	var length := Vector2(run, STOREY).length()
	# Rises from x = 2 to x = 8. The box is shifted so its top face is the slope.
	var centre := Vector3(2 + run / 2, STOREY / 2, 1.05) - Vector3(-sin(angle), cos(angle), 0) * 0.1
	stairs.add_block(Vector3(length, 0.2, 1.8), centre, angle)
	stairs.add_look(Masonry.shape("stairs", _draw_stairs), Masonry.material("scenery"))


func _draw_stairs(m: Masonry) -> void:
	for z: float in [0.2, 1.05, 1.9]:
		m.beam(Vector3(2.1, -0.12, z), Vector3(8.0, 2.83, z), 0.24, 0.09)
	for i in 12:
		m.beam(Vector3(2.25 + i * 0.5, 0.13 + i * 0.25, 0.15), Vector3(2.25 + i * 0.5, 0.13 + i * 0.25, 1.95), 0.5, 0.06, Masonry.OAK, Vector3.UP)


## Which storey a point is on, or Piece.OUTSIDE.
func level_at(p: Vector3) -> int:
	if _distance_to_house(p) > 0.0 or p.y < house.origin.y - 0.5:
		return Piece.OUTSIDE
	return clampi(int((p.y - house.origin.y + 0.4) / STOREY), 0, 2)


func set_view_level(level: int) -> void:
	for piece in pieces:
		piece.set_cutaway(piece.level > level)


# --- Props ---

func _scatter_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var placed: Array[Vector3] = []
	var tries := 0
	while placed.size() < 34 and tries < 2000:
		tries += 1
		var p := Vector3(rng.randf_range(-21, 21), 0, rng.randf_range(-20, 20))
		if _distance_to_house(p) < 3.0 or p.z > 17.0:
			continue
		if placed.any(func(other: Vector3) -> bool: return other.distance_to(p) < 3.2):
			continue
		placed.append(p)
		p.y = ground_height(p)
		if placed.size() % 5 < 2:
			_tree(p, rng.randf_range(0.85, 1.25))
		elif placed.size() % 5 == 2:
			_boulder(p, rng.randf_range(0.0, TAU))
		else:
			_low_wall(p, rng.randf_range(0.0, TAU))


func _prop(at: Vector3, angle: float, hp: int) -> Piece:
	var piece := Piece.new()
	piece.hp = hp
	piece.position = at
	piece.rotation.y = angle
	add_child(piece)
	pieces.append(piece)
	return piece


func _tree(at: Vector3, tree_scale: float) -> void:
	var tree := _prop(at, 0.0, 12)
	tree.add_block(Vector3(0.45, 3.0, 0.45), Vector3(0, 1.3, 0))
	var kind := pieces.size() % 3
	# The trunk is turned with the crown, and both vary in size with the tree.
	var turn := Basis(Vector3.UP, at.x * 2.4).scaled(Vector3(tree_scale, 1.0, tree_scale))
	tree.add_look(Masonry.shape("trunk %d" % kind, _draw_trunk), Masonry.material("scenery")).basis = turn
	tree.add_look(Masonry.shape("crown %d" % kind, _draw_crown), Masonry.material("foliage")).basis = turn


func _draw_trunk(m: Masonry) -> void:
	m.limb(Vector3(0, -0.4, 0), Vector3(0.02, 0.35, 0), 0.40, 0.24)
	m.limb(Vector3(0.02, 0.35, 0), Vector3(0.08, 2.2, 0.04), 0.24, 0.19)
	m.limb(Vector3(0.08, 2.2, 0.04), Vector3(0.0, 4.4, 0.0), 0.19, 0.07)
	for i in 6:
		var a := i * 2.4 + m.random(-0.4, 0.4)
		var from := Vector3(0.06, 1.9 + i * 0.28, 0.03)
		m.limb(from, from + Vector3(cos(a), m.random(0.7, 1.1), sin(a)) * m.random(0.9, 1.25), 0.095, 0.03, 6)


## Leaves in clumps, open enough below to see who is standing there.
func _draw_crown(m: Masonry) -> void:
	var middle := Vector3(0, 3.5, 0)
	for i in 9:
		var a := i * 2.4
		var clump := Vector3(cos(a) * 1.05, 3.1 + m.random(-0.15, 0.7), sin(a) * 1.05)
		if i >= 6:
			clump = Vector3(cos(a) * 0.45, 4.3 + m.random(0.0, 0.5), sin(a) * 0.45)
		for k in 24:
			var out := Vector3(m.random(-1, 1), m.random(-0.6, 1), m.random(-1, 1)).normalized()
			var at := clump + out * m.random(0.15, 0.68)
			# Darker inside and underneath.
			var light := clampf(0.55 + (at - middle).length() * 0.22 + (at.y - 3.4) * 0.12, 0.45, 1.05)
			var facing := (out + Vector3(m.random(-0.7, 0.7), m.random(-0.7, 0.7), m.random(-0.7, 0.7))).normalized()
			m.card(at, facing, m.random(0.85, 1.2), middle - Vector3(0, 0.6, 0), Color(light, light, light))


func _boulder(at: Vector3, angle: float) -> void:
	var boulder := _prop(at, angle, 60)
	boulder.add_block(Vector3(1.6, 1.5, 1.2), Vector3(0, 0.5, 0))
	var draw := func(m: Masonry) -> void:
		m.boulder(Vector3(1.75, 1.75, 1.35), Vector3(0, 0.42, 0), Masonry.ROCK)
	boulder.add_look(Masonry.shape("boulder %d" % (pieces.size() % 3), draw), Masonry.material("scenery"))


func _low_wall(at: Vector3, angle: float) -> void:
	var wall := _prop(at, angle, 20)
	wall.add_block(Vector3(2.4, 1.5, 0.35), Vector3(0, 0.4, 0))
	wall.add_look(Masonry.shape("field wall %d" % (pieces.size() % 3), _draw_low_wall), Masonry.material("scenery"))


## Dry stone, with a row of stones set on edge along the top.
func _draw_low_wall(m: Masonry) -> void:
	m.box(Vector3(2.4, 1.3, 0.40), Vector3(0, 0.30, 0), Masonry.RUBBLE)
	for end: float in [-1.0, 1.0]:
		for y: float in [0.0, 0.32, 0.64]:
			m.boulder(Vector3(m.random(0.35, 0.5), 0.36, m.random(0.44, 0.52)), Vector3(end * 1.13, y + 0.1, 0), Masonry.ROCK)
	var x := -1.15
	while x < 1.15:
		var wide := m.random(0.16, 0.27)
		m.boulder(Vector3(wide * 1.15, m.random(0.30, 0.40), m.random(0.40, 0.48)), Vector3(x + wide / 2, 1.0, 0), Masonry.ROCK)
		x += wide


# --- Damage ---

## Damages scenery near a blast and returns the pieces that were destroyed,
## including anything left standing on nothing.
func blast(centre: Vector3, radius: float, damage: int) -> Array[Piece]:
	var destroyed: Array[Piece] = []
	for piece in pieces:
		if _gap_to(piece, centre) < radius * 0.75:
			piece.hp -= damage
			if piece.hp <= 0:
				destroyed.append(piece)
	var changed := true
	while changed:
		changed = false
		for piece in pieces:
			if piece.support in destroyed and piece not in destroyed:
				destroyed.append(piece)
				changed = true
	for piece in destroyed:
		pieces.erase(piece)
	return destroyed


func _gap_to(piece: Piece, p: Vector3) -> float:
	var local := piece.global_transform.affine_inverse() * p
	var nearest := INF
	for child in piece.get_children():
		var shape := child as CollisionShape3D
		if shape:
			var half: Vector3 = (shape.shape as BoxShape3D).size / 2.0
			var q := shape.transform.affine_inverse() * local
			nearest = minf(nearest, q.distance_to(q.clamp(-half, half)))
	return nearest

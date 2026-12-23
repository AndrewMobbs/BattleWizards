class_name BattleMap
extends Node3D
## Grey-box battlefield: sloped ground in chunks, one two-storey house set at an
## angle, and some trees and cover.

const HALF_SIZE := 24.0
const CELL := 0.5
const CHUNKS := 3
const CHUNK_CELLS := 32
const POINTS := CHUNKS * CHUNK_CELLS + 1
const STOREY := 3.0
const HOUSE_SIZE := Vector2(12, 8)
const SLAB := 0.2

var heights := PackedFloat32Array()
var pieces: Array[Piece] = []
var house := Transform3D()
var _house_inverse := Transform3D()
var _chunk_meshes: Array[MeshInstance3D] = []
var _chunk_shapes: Array[CollisionShape3D] = []

var _ground := _material(Color.WHITE, true)
var _stone := _material(Color("8d8779"))
var _timber := _material(Color("7a5c40"))
var _floor := _material(Color("97795a"))
var _roof := _material(Color("5d3f37"))
var _leaf := _material(Color("4f6b3c"))
var _rock := _material(Color("77766f"))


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
		mesh.material_override = _ground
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
	for z in range(z0, z0 + CHUNK_CELLS):
		for x in range(x0, x0 + CHUNK_CELLS):
			var a := _point(x, z)
			var b := _point(x + 1, z)
			var c := _point(x, z + 1)
			var d := _point(x + 1, z + 1)
			for triangle: Array in [[a, b, c], [b, d, c]]:
				var normal: Vector3 = (triangle[2] - triangle[0]).cross(triangle[1] - triangle[0]).normalized()
				var tint := Color("6d7f4a").lerp(Color("7a6449"), smoothstep(0.1, 0.4, 1.0 - normal.y))
				tint = tint.darkened(0.05 * ((x * 7 + z * 13) % 3))
				for v: Vector3 in triangle:
					vertices.append(v)
					normals.append(normal)
					colours.append(tint)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_chunk_meshes[index].mesh = mesh
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(vertices)
	_chunk_shapes[index].shape = shape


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
				_slab(x, z, 1, _floor)
			_slab(x, z, 2, _roof)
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
func _wall(side: int, i: int, level: int, kind: String) -> Piece:
	var wall := _house_piece(level)
	var along := i * 2.0 + 1.0
	var y := level * STOREY
	match side:
		0: wall.transform = house * Transform3D(Basis(), Vector3(along, y, 0))
		1: wall.transform = house * Transform3D(Basis(), Vector3(along, y, HOUSE_SIZE.y))
		2: wall.transform = house * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, y, along))
		3: wall.transform = house * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(HOUSE_SIZE.x, y, along))
	var height := STOREY - SLAB
	match kind:
		"solid":
			wall.add_box(Vector3(2, height, 0.2), Vector3(0, height / 2, 0), _stone)
		"window":
			wall.add_box(Vector3(2, 1.0, 0.2), Vector3(0, 0.5, 0), _stone)
			wall.add_box(Vector3(2, height - 2.1, 0.2), Vector3(0, (height + 2.1) / 2, 0), _stone)
			for x: float in [-0.8, 0.8]:
				wall.add_box(Vector3(0.4, 1.1, 0.2), Vector3(x, 1.55, 0), _stone)
		"door":
			wall.add_box(Vector3(2, height - 2.2, 0.2), Vector3(0, (height + 2.2) / 2, 0), _timber)
			for x: float in [-0.93, 0.93]:
				wall.add_box(Vector3(0.14, 2.2, 0.2), Vector3(x, 1.1, 0), _timber)
	return wall


func _slab(x: int, z: int, level: int, material: Material) -> void:
	var slab := _house_piece(level)
	slab.hp = 45
	slab.transform = house * Transform3D(Basis(), Vector3(x * 2 + 1, level * STOREY, z * 2 + 1))
	slab.add_box(Vector3(2, SLAB, 2), Vector3(0, -SLAB / 2, 0), material)


func _slab_ground() -> void:
	var slab := _house_piece(0)
	slab.hp = 100000
	slab.add_box(Vector3(HOUSE_SIZE.x, SLAB, HOUSE_SIZE.y), Vector3(HOUSE_SIZE.x / 2, -SLAB / 2, HOUSE_SIZE.y / 2), _floor)


func _stairs() -> void:
	var stairs := _house_piece(0)
	stairs.hp = 60
	var run := 6.0
	var angle := atan2(STOREY, run)
	var length := Vector2(run, STOREY).length()
	# Rises from x = 2 to x = 8. The box is shifted so its top face is the slope.
	var centre := Vector3(2 + run / 2, STOREY / 2, 1.05) - Vector3(-sin(angle), cos(angle), 0) * 0.1
	stairs.add_box(Vector3(length, 0.2, 1.8), centre, _timber, angle)
	for i in 12:
		var step := BoxMesh.new()
		step.size = Vector3(0.5, 0.06, 1.8)
		stairs.add_mesh(step, Vector3(2.25 + i * 0.5, 0.13 + i * 0.25, 1.05), _floor)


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
	tree.add_box(Vector3(0.45, 3.0, 0.45), Vector3(0, 1.3, 0), _timber)
	for i in 3:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = (1.5 - i * 0.35) * tree_scale
		cone.height = 1.7
		cone.radial_segments = 7
		cone.rings = 0
		tree.add_mesh(cone, Vector3(0, 2.7 + i * 0.95, 0), _leaf)


func _boulder(at: Vector3, angle: float) -> void:
	var boulder := _prop(at, angle, 60)
	boulder.add_box(Vector3(1.6, 1.5, 1.2), Vector3(0, 0.5, 0), _rock)


func _low_wall(at: Vector3, angle: float) -> void:
	var wall := _prop(at, angle, 20)
	wall.add_box(Vector3(2.4, 1.5, 0.35), Vector3(0, 0.4, 0), _stone)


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


static func _material(colour: Color, vertex_colours := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.95
	material.vertex_color_use_as_albedo = vertex_colours
	material.vertex_color_is_srgb = vertex_colours
	return material

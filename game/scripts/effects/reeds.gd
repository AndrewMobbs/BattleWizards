class_name Reeds
extends RefCounted
## The clumps of reeds that come up in a swamp.

static var _mesh: ArrayMesh
static var _material: ShaderMaterial


## Clumps of reeds at these places. The caller removes it.
static func at(places: PackedVector3Array) -> Node3D:
	var root := Node3D.new()
	if places.is_empty():
		return root
	# Placed from the ground up, so that the whole clump can grow or shrink.
	root.position.y = places[0].y
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _clump()
	many.instance_count = places.size()
	for i in places.size():
		var size := randf_range(0.6, 1.15)
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(size, size * randf_range(0.7, 1.3), size)), places[i] - Vector3(0, root.position.y + 0.03, 0)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _material
	root.add_child(node)
	return root


## A dozen thin blades and two bulrushes, made once.
static func _clump() -> ArrayMesh:
	if _mesh:
		return _mesh
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		var rush := i < 2
		var turn := random.randf() * TAU
		var foot := Vector3(random.randf_range(0.0, 0.13), 0, 0).rotated(Vector3.UP, random.randf() * TAU)
		var lean := Vector3(random.randf_range(0.02, 0.10 if rush else 0.24), 0, 0).rotated(Vector3.UP, random.randf() * TAU)
		var tall := random.randf_range(0.62, 0.75) if rush else random.randf_range(0.28, 0.62)
		var across := Vector3(cos(turn), 0, sin(turn)) * (0.006 if rush else 0.013)
		var pale := random.randf()
		var colour := Color(0.17, 0.20, 0.055).lerp(Color(0.36, 0.31, 0.12), pale)
		_blade(tool, foot, lean, 0.0, tall, across, colour, not rush)
		if rush:
			for turned: Vector3 in [Vector3(0.017, 0, 0), Vector3(0, 0, 0.017)]:
				_blade(tool, foot, lean, tall * 0.80, tall * 0.98, turned, Color(0.13, 0.065, 0.03), false, tall)
	_mesh = tool.commit()
	_material = ShaderMaterial.new()
	_material.shader = preload("res://shaders/reed.gdshader")
	return _mesh


## A strip from one height to another along a stem that leans over as it rises.
static func _blade(tool: SurfaceTool, foot: Vector3, lean: Vector3, from: float, to: float, across: Vector3, colour: Color, pointed: bool, stem := 0.0) -> void:
	const PARTS := 3
	stem = stem if stem > 0.0 else to
	for i in PARTS:
		var ends: Array[Vector3] = []
		var shares: Array[float] = []
		for k: int in [i, i + 1]:
			var height := lerpf(from, to, float(k) / PARTS)
			var share := height / stem
			var middle := foot + lean * share * share + Vector3.UP * height
			var half := across * (1.0 - float(k) / PARTS if pointed else 1.0)
			ends.append_array([middle - half, middle + half])
			shares.append_array([share, share])
		for c: int in [0, 1, 3, 0, 3, 2]:
			tool.set_color(colour * (0.55 + 0.45 * shares[c]))
			tool.set_uv(Vector2(0, shares[c]))
			tool.set_normal(across.cross(Vector3.UP).normalized())
			tool.add_vertex(ends[c])

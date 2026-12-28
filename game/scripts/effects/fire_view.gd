class_name FireView
extends RefCounted
## Walls of flame, and what fire throws up. Burning buildings have a BurningView.

var fx: Effects


func _init(effects: Effects) -> void:
	fx = effects


## A wall of flame along a straight line of points, with embers, thin smoke and
## flickering light. Where points are missing it doesn't burn. The caller
## removes it. If it is `blown`, it is a tongue of a larger fire that runs out
## from its first point, and is thinner.
func flames(points: PackedVector3Array, blown := false) -> Node3D:
	var root := Node3D.new()
	var fire := _fire(points)
	root.add_child(fire)
	var embers := fx.rising(points, 12 if blown else 40, 1.5, 0.04, 1.7, Matter.glow(Color(1.0, 0.22, 0.03), 2.5), false)
	var fumes := fx.rising(points, 8 if blown else 34, 3.2, 1.7, 1.2, Matter.smoke(), true)
	root.add_child(embers)
	root.add_child(fumes)
	if blown:
		embers.preprocess = 0.0
		fumes.preprocess = 0.0
		var material: ShaderMaterial = fire.material_override
		material.set_shader_parameter("reach", 0.0)
		fire.ready.connect(func() -> void:
			var length := Paths.across(points[0], points[points.size() - 1])
			fire.create_tween().tween_method(func(reach: float) -> void:
				material.set_shader_parameter("reach", reach), 0.0, length + 1.0, 0.5))
	for share: float in [0.8] if blown else [0.2, 0.8]:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.58, 0.26)
		light.light_energy = 2.0
		light.omni_range = 6.5
		light.position = points[int((points.size() - 1) * share)] + Vector3.UP * 1.1
		root.add_child(light)
		light.ready.connect(func() -> void:
			var flicker := light.create_tween().set_loops()
			for i in 7:
				flicker.tween_property(light, "light_energy", randf_range(1.4, 2.6), randf_range(0.07, 0.2)))
	return root


## The box that the fire is drawn in. The shader needs evenly spaced points.
func _fire(points: PackedVector3Array) -> MeshInstance3D:
	const SPACING := Elements.FLAME_STEP
	const MOST := 40
	var from := points[0]
	var along := points[points.size() - 1] - from
	along.y = 0.0
	var length := along.length()
	var turn := Basis(Vector3.UP, -atan2(along.z, along.x)) if length > 0.01 else Basis()
	var count := clampi(roundi(length / SPACING) + 1, 2, MOST)
	var ground := PackedFloat32Array()
	var strength := PackedFloat32Array()
	ground.resize(MOST)
	strength.resize(MOST)
	for i in count:
		var p := from + turn.x * i * SPACING
		var gap := INF
		for point in points:
			var away := Vector2(point.x - p.x, point.z - p.z).length()
			if away < gap:
				gap = away
				ground[i] = point.y - from.y
		strength[i] = 1.0 if gap < SPACING else 0.0
	var heights := Array(ground.slice(0, count))
	var low := Vector3(-0.7, heights.min() - 0.1, -1.0)
	var high := Vector3((count - 1) * SPACING + 0.7, heights.max() + 3.4, 1.0)
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = high - low
	# The box mesh is centred, so shift it to match the shader's idea of space.
	var mesh := ArrayMesh.new()
	var arrays := box.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in vertices.size():
		vertices[i] += (low + high) / 2.0
	arrays[Mesh.ARRAY_VERTEX] = vertices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	node.mesh = mesh
	node.transform = Transform3D(turn, from)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/flame.gdshader")
	material.set_shader_parameter("turbulence", Matter.eddies())
	material.set_shader_parameter("low", low)
	material.set_shader_parameter("high", high)
	material.set_shader_parameter("ground", ground)
	material.set_shader_parameter("strength", strength)
	material.set_shader_parameter("count", count)
	material.set_shader_parameter("spacing", SPACING)
	node.material_override = material
	return node


## White steam where water has put out a fire.
func steam(at: Vector3, radius: float) -> void:
	var white := Matter.smoke()
	white.albedo_color = Color(0.85, 0.88, 0.9, 0.42)
	var side := Vector3.RIGHT * radius * 0.6
	var cloud := fx.rising(PackedVector3Array([at - side, at + side]), 26, 1.7, 1.7, 1.9, white, true)
	cloud.one_shot = true
	cloud.preprocess = 0.0
	cloud.explosiveness = 0.7
	cloud.position = at
	fx.add_child(cloud)
	cloud.emitting = true
	fx.remove_later(cloud, 3.5)


## What flies up when something burning falls in.
func sparks(at: Vector3, reach: float) -> void:
	fx.burst(at + Vector3.UP * 0.6, Color(1.0, 0.42, 0.08), 110, reach * 2.6, 0.16, 1.5)
	fx.burst(at + Vector3.UP * 0.6, Color(1.0, 0.75, 0.25), 40, reach * 1.8, 0.10, 1.1)
	var dust := fx.rising(PackedVector3Array([at - Vector3.RIGHT * reach * 0.7, at + Vector3.RIGHT * reach * 0.7]), 40, 2.4, 2.6, 1.6, Matter.smoke(), true)
	dust.one_shot = true
	dust.preprocess = 0.0
	dust.explosiveness = 0.85
	dust.position = at + Vector3.UP * 0.5
	fx.add_child(dust)
	dust.emitting = true
	fx.remove_later(dust, 4.5)

class_name Effects
extends Node3D
## Spell visuals. None of this affects the rules.

## Materials held so the engine doesn't discard what it prepared for them.
var kept_ready: Array[Material] = []

var _spark_mesh := SphereMesh.new()


func _init() -> void:
	_spark_mesh.radius = 0.5
	_spark_mesh.height = 1.0
	_spark_mesh.radial_segments = 8
	_spark_mesh.rings = 4


static func _glow(colour: Color, energy := 3.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.emission_enabled = true
	material.emission = colour
	material.emission_energy_multiplier = energy
	return material


## `streak` draws it out into a line this many metres long, so it can be followed.
func projectile(from: Vector3, to: Vector3, colour: Color, size: float, speed: float, streak := 0.0) -> void:
	var ball := MeshInstance3D.new()
	ball.mesh = _spark_mesh
	ball.scale = Vector3.ONE * size
	ball.material_override = _glow(colour)
	add_child(ball)
	ball.global_position = from
	if streak > 0.0 and absf((to - from).normalized().y) < 0.99:
		ball.look_at_from_position(from, to)
		ball.scale = Vector3(size, size, streak)
	var light := OmniLight3D.new()
	light.light_color = colour
	light.light_energy = 3.0 * size + 0.5
	light.omni_range = 7.0
	ball.add_child(light)
	var tween := create_tween()
	tween.tween_property(ball, "global_position", to, maxf(from.distance_to(to) / speed, 0.05))
	await tween.finished
	ball.queue_free()


func burst(at: Vector3, colour: Color, amount: int, speed: float, size: float, life: float) -> void:
	var particles := GPUParticles3D.new()
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3.UP
	process.spread = 100.0
	process.initial_velocity_min = speed * 0.3
	process.initial_velocity_max = speed
	process.gravity = Vector3(0, -2.0, 0)
	process.damping_min = speed * 0.8
	process.damping_max = speed * 1.4
	process.scale_min = size * 0.4
	process.scale_max = size
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	var shrink_texture := CurveTexture.new()
	shrink_texture.curve = shrink
	process.scale_curve = shrink_texture
	particles.process_material = process
	particles.draw_pass_1 = _spark_mesh
	particles.material_override = _glow(colour, 2.0)
	particles.amount = amount
	particles.lifetime = life
	particles.one_shot = true
	particles.explosiveness = 0.95
	add_child(particles)
	particles.global_position = at
	particles.emitting = true
	_remove_later(particles, life + 0.5)


func explosion(at: Vector3, radius: float) -> void:
	burst(at, Color(1.0, 0.45, 0.1), 90, radius * 4.0, 0.9, 0.9)
	burst(at, Color(1.0, 0.8, 0.3), 40, radius * 2.5, 0.6, 0.5)
	burst(at + Vector3.UP * 0.5, Color(0.12, 0.1, 0.1), 30, radius * 1.6, 1.1, 1.8)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 14.0
	light.omni_range = radius * 4.5
	light.shadow_enabled = true
	add_child(light)
	light.global_position = at + Vector3.UP * 0.8
	var tween := create_tween()
	tween.tween_property(light, "light_energy", 0.0, 1.1).set_ease(Tween.EASE_IN)
	tween.tween_callback(light.queue_free)
	_scorch(at, radius)


func _scorch(at: Vector3, radius: float) -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.03, 0.02, 0.02, 0.9))
	gradient.set_color(1, Color(0.03, 0.02, 0.02, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var decal := Decal.new()
	decal.texture_albedo = texture
	decal.size = Vector3(radius * 1.8, 2.0, radius * 1.8)
	add_child(decal)
	decal.global_position = at


## Breaks a piece of scenery into bits of whatever it was made of. They don't
## come to rest on anything in `gone`, and rubble already lying on it falls.
func debris(piece: Piece, gone: Array[RID]) -> void:
	for chunk in piece.rubble:
		chunk.reparent(self)
		_drop(chunk, chunk.global_position + Vector3.UP * 0.3, gone)
	piece.rubble.clear()
	var at := piece.global_position + Vector3.UP * 0.8
	var look: MeshInstance3D
	for child in piece.get_children():
		if child is MeshInstance3D and look == null and not child.mesh.get_meta("broken", []).is_empty():
			look = child
	if look == null:
		return
	var broken: PackedInt32Array = look.mesh.get_meta("broken")
	for i in 7:
		var chunk := MeshInstance3D.new()
		chunk.mesh = Masonry.chip(broken[randi() % broken.size()])
		chunk.material_override = Masonry.material("scenery")
		for named: String in ["wash", "timber", "roofing"]:
			var shade: Variant = look.get_instance_shader_parameter(named)
			if shade != null:
				chunk.set_instance_shader_parameter(named, shade)
		chunk.scale = Vector3(randf_range(0.6, 1.3), randf_range(0.7, 1.3), randf_range(0.6, 1.3))
		add_child(chunk)
		chunk.global_position = at + Vector3(randf_range(-0.8, 0.8), randf_range(0.2, 1.8), randf_range(-0.8, 0.8))
		_drop(chunk, chunk.global_position + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6)), gone)


## Lets a bit of rubble fall to whatever is below `from`. It then belongs to the
## piece it lands on, to be hidden with it or fall again when it's destroyed.
func _drop(chunk: MeshInstance3D, from: Vector3, gone: Array[RID]) -> void:
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 30.0, 1, gone)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		chunk.queue_free()
		return
	var landing: Vector3 = hit.position + hit.normal * 0.05
	if hit.collider is Piece:
		hit.collider.hold(chunk)
	else:
		chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var lying := Basis(Quaternion(Vector3.UP, hit.normal)) \
			* Basis.from_euler(Vector3(randf_range(-0.2, 0.2), randf() * TAU, randf_range(-0.2, 0.2)))
	var time := randf_range(0.35, 0.7)
	var tween := chunk.create_tween().set_parallel()
	tween.tween_property(chunk, "global_position", landing, time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(chunk, "global_rotation", lying.get_euler(), time)


func floating_text(at: Vector3, text: String, colour: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.modulate = colour
	label.font_size = 72
	label.outline_size = 18
	# The same size on screen at any distance.
	label.fixed_size = true
	label.pixel_size = 0.00045
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	add_child(label)
	label.global_position = at
	var tween := create_tween()
	tween.tween_property(label, "global_position", at + Vector3.UP * 1.2, 1.3)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 1.3).set_ease(Tween.EASE_IN)
	tween.tween_callback(label.queue_free)


## Tongues of flame along a line of points, with light. The caller removes it.
func flames(points: PackedVector3Array) -> Node3D:
	var root := Node3D.new()
	var many := _sprites(preload("res://shaders/flame.gdshader"), points.size() * 2, Vector2(1.0, 1.5), Vector3(0, 0.7, 0))
	root.add_child(many)
	for i in many.multimesh.instance_count:
		var stray := Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
		many.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * randf_range(0.7, 1.25)), points[i / 2] + stray))
		many.multimesh.set_instance_custom_data(i, Color(randf(), 0, 0))
	many.custom_aabb = _around(points)
	for share: float in [0.25, 0.75]:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.5, 0.18)
		light.light_energy = 3.0
		light.omni_range = 6.0
		light.position = points[int((points.size() - 1) * share)] + Vector3.UP
		root.add_child(light)
	return root


## Soft puffs filling a low dome. The caller removes it.
func fog(at: Vector3, radius: float) -> Node3D:
	var many := _sprites(preload("res://shaders/fog_bank.gdshader"), 44, Vector2.ONE, Vector3.ZERO)
	for i in many.multimesh.instance_count:
		# Evenly spread over the circle, lower towards the edge.
		var out := sqrt((i + 0.5) / many.multimesh.instance_count) * 0.85
		var place := Vector3(out * radius, 0, 0).rotated(Vector3.UP, i * 2.39996)
		place.y = Rules.FOG_HEIGHT * randf_range(0.15, 0.75) * sqrt(1.0 - out * out)
		many.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * radius * randf_range(0.55, 0.8)), at + place))
		many.multimesh.set_instance_custom_data(i, Color(randf(), 0, 0))
	many.custom_aabb = AABB(at, Vector3.ZERO).grow(radius * 1.5)
	return many


## Opens lanes through a bank of fog, given as pairs of ends.
func part_fog(view: Node3D, gaps: PackedVector3Array, width: float) -> void:
	var lanes := PackedVector4Array()
	# The shader has room for the latest eight.
	for i in range(maxi(0, gaps.size() - 16), gaps.size(), 2):
		lanes.append(Vector4(gaps[i].x, gaps[i].z, gaps[i + 1].x, gaps[i + 1].z))
	var material: ShaderMaterial = view.material_override
	material.set_shader_parameter("lane_count", lanes.size())
	lanes.resize(8)
	material.set_shader_parameter("lanes", lanes)
	material.set_shader_parameter("lane_width", width)


## Birds circling over a place, and a ring on the ground around what they see.
func birds(at: Vector3, radius: float) -> Node3D:
	var root := Node3D.new()
	root.position = at
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.08
	torus.outer_radius = radius
	ring.mesh = torus
	ring.scale.y = 0.2
	ring.position.y = 0.1
	ring.material_override = _plain(Color(0.7, 0.85, 1.0, 0.7))
	ring.material_override.no_depth_test = true
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	for i in 5:
		var pivot := Node3D.new()
		pivot.position.y = 8.5 + i * 0.5
		pivot.rotation.y = i * 1.9
		root.add_child(pivot)
		var bird := Node3D.new()
		bird.position.x = radius * (0.35 + 0.12 * i)
		pivot.add_child(bird)
		# Not on this node, which outlives the birds.
		pivot.ready.connect(func() -> void:
			var turning := pivot.create_tween().set_loops()
			turning.tween_property(pivot, "rotation:y", TAU, 9.0 + i * 1.3).as_relative())
		for side: float in [-1.0, 1.0]:
			var wing := MeshInstance3D.new()
			wing.mesh = _wing(side)
			wing.material_override = _plain(Color("2a2723"))
			bird.add_child(wing)
			wing.ready.connect(func() -> void:
				var flap := wing.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
				flap.tween_property(wing, "rotation:z", side * 0.6, 0.22 + i * 0.02)
				flap.tween_property(wing, "rotation:z", side * -0.35, 0.22 + i * 0.02))
	return root


## Half a bird, seen from above, flying towards -z.
func _wing(side: float) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(0, 0, -0.28), Vector3(side * 0.35, 0, -0.16), Vector3(0, 0, 0.12),
		Vector3(side * 0.35, 0, -0.16), Vector3(side * 0.8, 0, 0.1), Vector3(0, 0, 0.12),
		Vector3(0, 0, 0.1), Vector3(side * 0.12, 0, 0.42), Vector3(0, 0, 0.42)])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _plain(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if colour.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func _sprites(shader: Shader, count: int, size: Vector2, middle: Vector3) -> MultiMeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	quad.center_offset = middle
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	var material := ShaderMaterial.new()
	material.shader = shader
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func _around(points: PackedVector3Array) -> AABB:
	var box := AABB(points[0], Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	return box.grow(2.0)


## Shows one of everything, and returns the materials to keep.
func rehearse(at: Vector3) -> Array[Material]:
	projectile(at, at + Vector3.UP, Color.WHITE, 0.3, 10.0)
	explosion(at, 3.0)
	floating_text(at, "-0123456789", Color.WHITE)
	add_child(flames(PackedVector3Array([at, at + Vector3.RIGHT])))
	add_child(fog(at, 2.0))
	add_child(birds(at, 2.0))
	var materials: Array[Material] = []
	for child in get_children():
		if child is GeometryInstance3D and child.material_override:
			materials.append(child.material_override)
		if child is GPUParticles3D:
			materials.append(child.process_material)
	return materials


func _remove_later(node: Node, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(node.queue_free)

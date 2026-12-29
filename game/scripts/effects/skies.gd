class_name Skies
extends RefCounted
## What hangs over a place for a while: fog, smoke, storms and watching birds. Whoever
## asks for one takes it away.

## Smoke is this much thicker to look at than fog, which is lighter.
const SMOKE_DENSITY := 2.6
## Puffs in a bank of fog, and in one of smoke. There may be a dozen fires at once,
## and every puff is drawn over those behind it, which is hard on the graphics card.
const FOG_PUFFS := 44
const SMOKE_PUFFS := 26


var fx: Effects


func _init(effects: Effects) -> void:
	fx = effects


## Soft puffs filling a low dome. The caller removes it.
func fog(at: Vector3, radius: float, puffs := FOG_PUFFS) -> Node3D:
	var many := _sprites(preload("res://shaders/fog_bank.gdshader"), puffs, Vector2.ONE, Vector3.ZERO)
	for i in many.multimesh.instance_count:
		# Evenly spread over the circle, lower towards the edge.
		var out := sqrt((i + 0.5) / many.multimesh.instance_count) * 0.85
		var place := Vector3(out * radius, 0, 0).rotated(Vector3.UP, i * 2.39996)
		place.y = Elements.FOG_HEIGHT * randf_range(0.15, 0.75) * sqrt(1.0 - out * out)
		many.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * radius * randf_range(0.55, 0.8)), at + place))
		many.multimesh.set_instance_custom_data(i, Color(randf(), 0, 0))
	many.custom_aabb = AABB(at, Vector3.ZERO).grow(radius * 1.5)
	return many


## The same in the colours of smoke.
func smoke_bank(at: Vector3, radius: float) -> Node3D:
	var bank := fog(at, radius, SMOKE_PUFFS)
	var material: ShaderMaterial = bank.material_override
	material.set_shader_parameter("low_colour", Vector3(0.055, 0.050, 0.047))
	material.set_shader_parameter("high_colour", Vector3(0.15, 0.14, 0.13))
	material.set_shader_parameter("density", 0.0)
	bank.ready.connect(func() -> void: _thicken(bank, 0.0, SMOKE_DENSITY, 1.2))
	return bank


func _thicken(bank: Node3D, from: float, to: float, seconds: float) -> Tween:
	var tween := bank.create_tween()
	tween.tween_method(func(share: float) -> void: bank.material_override.set_shader_parameter("density", share), from, to, seconds)
	return tween


## Thins out a bank of fog or smoke, and takes it away.
func disperse(bank: Node3D) -> void:
	if bank.is_inside_tree():
		# Fog never sets this, and is as thick as the shader makes it.
		var density: Variant = bank.material_override.get_shader_parameter("density")
		_thicken(bank, 1.0 if density == null else density, 0.0, 1.6).tween_callback(bank.queue_free)
	else:
		bank.queue_free()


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


## A small dark cloud that turns over a place, with rain slanting out of it,
## lightning now and then and wet ground under it. The caller removes it.
func storm(at: Vector3, radius: float) -> Node3D:
	const CLOUD_HEIGHT := 5.2
	var root := Node3D.new()
	var many := _sprites(preload("res://shaders/storm_cloud.gdshader"), 52, Vector2.ONE, Vector3.ZERO)
	for i in many.multimesh.instance_count:
		# Mostly round the edge, and only a few across the middle.
		var out := randf_range(0.72, 1.02) if i % 5 else randf_range(0.1, 0.6)
		var place := Vector3(out * radius, CLOUD_HEIGHT + randf_range(-0.7, 0.7), 0).rotated(Vector3.UP, i * 2.39996)
		many.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * radius * randf_range(0.42, 0.62)), at + place))
		many.multimesh.set_instance_custom_data(i, Color(randf(), 0, 0))
	many.custom_aabb = AABB(at, Vector3.ZERO).grow(radius * 2.0 + CLOUD_HEIGHT)
	var cloud: ShaderMaterial = many.material_override
	cloud.set_shader_parameter("middle", at)
	root.add_child(many)
	root.add_child(_rain(at, radius, CLOUD_HEIGHT))
	var wet := Decal.new()
	wet.texture_albedo = Matter.soft_spot(Color(0.03, 0.05, 0.08, 0.75))
	wet.size = Vector3(radius * 2.3, 3.0, radius * 2.3)
	wet.position = at
	root.add_child(wet)
	var ring := _ring(radius, Color(0.62, 0.78, 1.0, 0.6))
	ring.position += at
	root.add_child(ring)
	root.ready.connect(func() -> void:
		root.create_tween().tween_method(func(share: float) -> void: cloud.set_shader_parameter("gathered", share), 0.0, 1.0, 0.7)
		# Seldom, and never two in quick succession.
		var strikes := root.create_tween().set_loops()
		strikes.tween_interval(2.6)
		strikes.tween_callback(func() -> void:
			var spot := at + Vector3(radius * sqrt(randf_range(0.1, 0.9)), 0, 0).rotated(Vector3.UP, randf() * TAU)
			lightning(spot, 0.6)
			root.create_tween().tween_method(func(light: float) -> void: cloud.set_shader_parameter("flash", light), 0.6, 0.0, 0.5)))
	return root


## Streaks of rain that fill a storm from its cloud to the ground.
func _rain(at: Vector3, radius: float, high: float) -> GPUParticles3D:
	const SPEED := 13.0
	var falling := Vector3(0.22, -1.0, 0.08).normalized()
	var streak := QuadMesh.new()
	streak.size = Vector2(0.022, 0.75)
	var moves := {
		"emission_shape": ParticleProcessMaterial.EMISSION_SHAPE_RING, "emission_ring_axis": Vector3.UP, "emission_ring_height": 0.8,
		"emission_ring_radius": radius, "emission_ring_inner_radius": 0.0, "direction": falling, "spread": 1.5, "gravity": Vector3.ZERO,
	}
	var particles := Particles.of(streak, Matter.plain(Color(0.74, 0.84, 0.95, 0.42)), 650, high * 1.15 / SPEED, moves.merged(Particles.speeds(SPEED * 0.9, SPEED * 1.1)))
	Particles.already_going(particles)
	particles.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	particles.visibility_aabb = AABB(Vector3.ZERO, Vector3.ZERO).grow(radius + high)
	# It drifts a little on the way down, so it starts to one side.
	particles.position = at + Vector3(-falling.x, 0, -falling.z) * high * 0.5 + Vector3.UP * high
	return particles


## A forked bolt from above, that lights up what is round it.
func lightning(to: Vector3, strength := 1.0) -> void:
	const LASTS := 0.35
	var from := to + Vector3(randf_range(-0.8, 0.8), 5.0, randf_range(-0.8, 0.8))
	var bolt := MeshInstance3D.new()
	var vertices := PackedVector3Array()
	_fork(vertices, from, to, 0.07 * strength)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	bolt.mesh = mesh
	bolt.material_override = Matter.plain(Color(0.86, 0.93, 1.0, 0.95))
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(bolt)
	var light := OmniLight3D.new()
	light.light_color = Color(0.72, 0.84, 1.0)
	light.omni_range = 8.0
	fx.add_child(light)
	light.global_position = to + Vector3.UP * 1.2
	var tween := fx.create_tween().set_parallel()
	tween.tween_property(light, "light_energy", 0.0, LASTS).from(6.0 * strength)
	tween.tween_property(bolt.material_override, "albedo_color:a", 0.0, LASTS).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(light.queue_free)
	tween.tween_callback(bolt.queue_free)


## A jagged line, as two crossed strips so that it shows from any side, with a
## branch or two.
static func _fork(vertices: PackedVector3Array, from: Vector3, to: Vector3, width: float, branches := 2) -> void:
	const PARTS := 9
	var last := from
	for i in PARTS:
		var share := (i + 1.0) / PARTS
		var next := from.lerp(to, share)
		if i < PARTS - 1:
			next += Vector3(randf_range(-1, 1), randf_range(-0.3, 0.3), randf_range(-1, 1)) * from.distance_to(to) * 0.07
		for across: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
			var side := across * width * (1.0 - share * 0.6)
			vertices.append_array([last - side, last + side, next + side, last - side, next + side, next - side])
		if branches > 0 and i in [3, 5]:
			_fork(vertices, next, next + Vector3(randf_range(-1.3, 1.3), -1.3, randf_range(-1.3, 1.3)), width * 0.5, 0)
		last = next


## Crows circling over a place, and a ring on the ground around what they see.
func birds(at: Vector3, radius: float) -> Node3D:
	var root := Node3D.new()
	root.position = at
	var ring := _ring(radius, Color(0.7, 0.85, 1.0, 0.7))
	root.add_child(ring)
	for i in 6:
		var pivot := Node3D.new()
		pivot.position.y = 7.5 + i * 0.6
		pivot.rotation.y = i * 1.9
		root.add_child(pivot)
		var crow := Crow.create()
		crow.position.x = radius * (0.3 + 0.1 * i)
		# Leaning into the turn.
		crow.rotation.z = 0.32
		crow.scale = Vector3.ONE * randf_range(1.25, 1.5)
		pivot.add_child(crow)
		pivot.ready.connect(func() -> void:
			var turning := pivot.create_tween().set_loops()
			turning.tween_property(pivot, "rotation:y", TAU, 7.0 + i * 1.6).as_relative()
			var drifting := crow.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			drifting.tween_property(crow, "position:y", 0.6, 2.1 + i * 0.3)
			drifting.tween_property(crow, "position:y", -0.6, 2.4 + i * 0.2))
	return root


## A thin ring on the ground, round everything within a distance.
static func _ring(radius: float, colour: Color) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.08
	torus.outer_radius = radius
	ring.mesh = torus
	ring.scale.y = 0.2
	ring.position.y = 0.1
	ring.material_override = Matter.plain(colour)
	ring.material_override.no_depth_test = true
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ring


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

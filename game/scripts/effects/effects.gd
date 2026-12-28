class_name Effects
extends Node3D
## Spell visuals. None of this affects the rules.

## Smoke is this much thicker to look at than fog, which is lighter.
const SMOKE_DENSITY := 1.8

## Every burn mark so far, for places that remember them.
var scorches: Array[Dictionary] = []
## Materials held so the engine doesn't discard what it prepared for them.
var kept_ready: Array[Material] = []

static var _turbulence: ImageTexture3D
static var _reed_mesh: ArrayMesh
static var _reed_material: ShaderMaterial

var bolts := Bolts.new(self)

var spark_mesh := SphereMesh.new()


func _init() -> void:
	spark_mesh.radius = 0.5
	spark_mesh.height = 1.0
	spark_mesh.radial_segments = 8
	spark_mesh.rings = 4
	add_child(bolts)


static func glow(colour: Color, energy := 3.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.emission_enabled = true
	material.emission = colour
	material.emission_energy_multiplier = energy
	return material


## How much higher the middle of a flight has to be than a straight line, for it
## to pass well clear of any rise or wall that the line only just clears. What
## flies has some width, and the grass on a rise some height. `start` is where
## it sets off, if that is lower than where the line was sighted from.
func lift(from: Vector3, to: Vector3, start := from) -> float:
	const ROOM := 0.5
	const MOST := 1.5
	var space := get_world_3d().direct_space_state
	var distance := from.distance_to(to)
	var needed := 0.0
	# Close to either end it has to come near things.
	var along := 1.5
	while along < distance - 1.5:
		var t := along / distance
		var at := from.lerp(to, t)
		var room := ROOM + maxf(0.0, from.y - start.y) * (1.0 - t)
		var below := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * room, 1))
		if not below.is_empty():
			needed = maxf(needed, (room - at.distance_to(below["position"])) / (4.0 * t * (1.0 - t)))
		along += 0.3
	needed = minf(needed, MOST)
	# There may be a lintel or a branch above.
	while needed > 0.05:
		if _is_open(start, to, needed):
			return needed
		needed *= 0.5
	return 0.0


## A point on a flight between two others, lifted in the middle.
static func in_flight(from: Vector3, to: Vector3, lifted: float, t: float) -> Vector3:
	return from.lerp(to, t) + Vector3.UP * lifted * 4.0 * t * (1.0 - t)


## Whether a lifted flight meets nothing, except where it ends.
func _is_open(from: Vector3, to: Vector3, lifted: float) -> bool:
	const PARTS := 12
	for i in PARTS - 1:
		var ray := PhysicsRayQueryParameters3D.create(in_flight(from, to, lifted, float(i) / PARTS), in_flight(from, to, lifted, float(i + 1) / PARTS), 1)
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			return false
	return true


## A ball of fire.
func projectile(from: Vector3, to: Vector3, colour: Color, size: float, speed: float) -> void:
	var ball := MeshInstance3D.new()
	ball.mesh = spark_mesh
	ball.scale = Vector3.ONE * size
	ball.material_override = glow(colour)
	add_child(ball)
	ball.global_position = from
	var light := OmniLight3D.new()
	light.light_color = colour
	light.light_energy = 3.0 * size + 0.5
	light.omni_range = 7.0
	ball.add_child(light)
	var tween := create_tween()
	var lifted := lift(from, to)
	tween.tween_method(func(t: float) -> void: ball.global_position = in_flight(from, to, lifted, t), 0.0, 1.0, maxf(from.distance_to(to) / speed, 0.05))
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
	particles.draw_pass_1 = spark_mesh
	particles.material_override = glow(colour, 2.0)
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
	scorch(at, radius)


## A green ring that rushes out over the ground, with bits of leaf in it.
func panic(at: Vector3, radius: float) -> void:
	const LASTS := 0.7
	burst(at + Vector3.UP * 0.4, Color(0.45, 0.8, 0.25), 70, radius * 3.0, 0.3, 1.0)
	burst(at + Vector3.UP * 0.4, Color(0.85, 0.95, 0.5), 25, radius * 1.8, 0.2, 0.6)
	var light := OmniLight3D.new()
	light.light_color = Color(0.6, 1.0, 0.4)
	light.light_energy = 5.0
	light.omni_range = radius * 2.0
	add_child(light)
	light.global_position = at + Vector3.UP
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.0
	ring.mesh = torus
	ring.material_override = _plain(Color(0.65, 0.95, 0.4, 0.8))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	ring.global_position = at + Vector3.UP * 0.3
	ring.scale = Vector3.ONE * 0.2
	var tween := create_tween().set_parallel()
	tween.tween_property(light, "light_energy", 0.0, LASTS)
	tween.tween_property(ring, "scale", Vector3(radius, 1.0, radius), LASTS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(ring.material_override, "albedo_color:a", 0.0, LASTS)
	tween.chain().tween_callback(light.queue_free)
	tween.tween_callback(ring.queue_free)


func scorch(at: Vector3, radius: float, strength := 1.0) -> void:
	scorches.append({"at": at, "radius": radius, "days": 0.0})
	var decal := Decal.new()
	decal.texture_albedo = soft_spot(Color(0.03, 0.02, 0.02, 0.9))
	decal.albedo_mix = strength
	decal.size = Vector3(radius * 1.8, 2.0, radius * 1.8)
	add_child(decal)
	decal.global_position = at


static func soft_spot(colour: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, colour)
	gradient.set_color(1, Color(colour, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


## Breaks a piece of scenery into bits of whatever it was made of. They don't
## come to rest on anything in `gone`, and rubble already lying on it falls.
func debris(piece: Piece, gone: Array[RID]) -> void:
	for chunk in piece.rubble:
		chunk.reparent(self)
		_drop(chunk, chunk.global_position + Vector3.UP * 0.3, gone)
	piece.rubble.clear()
	var at := piece.global_position + Vector3.UP * 0.8
	var look := _breakable(piece)
	if look == null:
		return
	# A length of a castle tower makes a bigger heap than a bit of wall.
	var spread := maxf(0.8, piece.reach * 0.4)
	for i in clampi(roundi(piece.reach * 5.0), 7, 24):
		var chunk := _chunk(look)
		chunk.global_position = at + Vector3(randf_range(-spread, spread), randf_range(0.2, 1.8), randf_range(-spread, spread))
		_drop(chunk, chunk.global_position + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6)), gone)


## Knocks a few splinters off a piece that still stands, on the side of `caster`.
func chips(piece: Piece, struck: Vector3, caster: Vector3) -> void:
	var look := _breakable(piece)
	if look == null:
		return
	var out := caster - struck
	out.y = 0.0
	out = out.normalized()
	for i in randi_range(9, 14):
		var chunk := _chunk(look, randf_range(0.25, 0.6))
		chunk.global_position = struck + out * 0.2 + Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.6), randf_range(-0.4, 0.4))
		_drop(chunk, struck + out * randf_range(0.5, 1.8) + Vector3(randf_range(-0.7, 0.7), 0.3, randf_range(-0.7, 0.7)), [])


## What a piece looks like, if there is anything in it to make rubble of.
func _breakable(piece: Piece) -> MeshInstance3D:
	for child in piece.get_children():
		if child is MeshInstance3D and not child.mesh.get_meta("broken", []).is_empty():
			return child
	return null


## A bit of whatever something is made of, in the same colours.
func _chunk(look: MeshInstance3D, size := 1.0) -> MeshInstance3D:
	var broken: PackedInt32Array = look.mesh.get_meta("broken")
	var chunk := MeshInstance3D.new()
	chunk.mesh = Masonry.chip(broken[randi() % broken.size()])
	chunk.material_override = Masonry.material("scenery")
	for named: String in ["wash", "timber", "roofing", "stonework", "burnt"]:
		var shade: Variant = look.get_instance_shader_parameter(named)
		if shade != null:
			chunk.set_instance_shader_parameter(named, shade)
	chunk.scale = Vector3(randf_range(0.6, 1.3), randf_range(0.7, 1.3), randf_range(0.6, 1.3)) * size
	add_child(chunk)
	return chunk


## Lets a bit of rubble fall to whatever is below `from`. It then belongs to the
## piece it lands on, to be hidden with it or fall again when it's destroyed.
func _drop(chunk: MeshInstance3D, from: Vector3, gone: Array[RID]) -> void:
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 30.0, 1, gone)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		chunk.queue_free()
		return
	# Straight up, because out from a roof could be past its edge.
	var landing: Vector3 = hit.position + Vector3.UP * 0.05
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


## A wall of flame along a straight line of points, with embers, thin smoke and
## flickering light. Where points are missing it doesn't burn. The caller
## removes it. If it is `blown`, it is a tongue of a larger fire that runs out
## from its first point, and is thinner.
func flames(points: PackedVector3Array, blown := false) -> Node3D:
	var root := Node3D.new()
	var fire := _fire(points)
	root.add_child(fire)
	var embers := rising(points, 12 if blown else 40, 1.5, 0.04, 1.7, glow(Color(1.0, 0.22, 0.03), 2.5), false)
	var fumes := rising(points, 8 if blown else 34, 3.2, 1.7, 1.2, smoke(), true)
	root.add_child(embers)
	root.add_child(fumes)
	if blown:
		embers.preprocess = 0.0
		fumes.preprocess = 0.0
		var material: ShaderMaterial = fire.material_override
		material.set_shader_parameter("reach", 0.0)
		fire.ready.connect(func() -> void:
			var length := LastingSpell.across(points[0], points[points.size() - 1])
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
	const SPACING := Rules.FLAME_STEP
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
	material.set_shader_parameter("turbulence", eddies())
	material.set_shader_parameter("low", low)
	material.set_shader_parameter("high", high)
	material.set_shader_parameter("ground", ground)
	material.set_shader_parameter("strength", strength)
	material.set_shader_parameter("count", count)
	material.set_shader_parameter("spacing", SPACING)
	node.material_override = material
	return node


## Smooth noise in three dimensions that repeats without a seam. Made once.
static func eddies() -> ImageTexture3D:
	if _turbulence == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 0.07
		noise.fractal_octaves = 3
		var layers := noise.get_seamless_image_3d(48, 48, 48)
		_turbulence = ImageTexture3D.new()
		_turbulence.create(layers[0].get_format(), 48, 48, 48, false, layers)
	return _turbulence


## Things carried up by a fire: small bright embers, or soft smoke that grows.
func rising(points: PackedVector3Array, amount: int, life: float, size: float, speed: float, material: Material, swells: bool) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	var middle := (points[0] + points[points.size() - 1]) / 2.0
	var along := points[points.size() - 1] - points[0]
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(maxf(along.length() / 2.0, 0.1), 0.2, 0.15)
	process.direction = Vector3.UP
	process.spread = 16.0
	process.initial_velocity_min = speed * 0.6
	process.initial_velocity_max = speed * 1.3
	process.gravity = Vector3(0.25, 0.3, 0.1)
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 0.8
	process.turbulence_influence_min = 0.05
	process.turbulence_influence_max = 0.15
	process.scale_min = size * 0.6
	process.scale_max = size * 1.3
	var over_life := CurveTexture.new()
	over_life.curve = Curve.new()
	over_life.curve.add_point(Vector2(0, 0.35 if swells else 1.0))
	over_life.curve.add_point(Vector2(1, 1.0 if swells else 0.0))
	process.scale_curve = over_life
	if swells:
		var fade := GradientTexture1D.new()
		fade.gradient = Gradient.new()
		fade.gradient.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
		fade.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		process.color_ramp = fade
	particles.process_material = process
	var mesh: PrimitiveMesh = spark_mesh
	if swells:
		mesh = QuadMesh.new()
	particles.draw_pass_1 = mesh
	particles.material_override = material
	particles.amount = amount
	particles.lifetime = life
	particles.preprocess = life
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_aabb = AABB(Vector3.ZERO, Vector3.ZERO).grow(7.0)
	particles.position = middle + Vector3.UP * (1.7 if swells else 0.5)
	if Vector2(along.x, along.z).length() > 0.01:
		particles.rotation.y = -atan2(along.z, along.x)
	return particles


static func smoke() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.40, 0.36, 0.32, 0.5)
	material.albedo_texture = soft_spot(Color.WHITE)
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.render_priority = 1
	return material


## Burnt ground along a line, which stays after the fire is out.
func char_line(points: PackedVector3Array) -> void:
	for i in range(0, points.size(), 4):
		scorch(points[i], 0.85)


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


## The same in the colours of smoke.
func smoke_bank(at: Vector3, radius: float) -> Node3D:
	var bank := fog(at, radius)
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


## Thins out a bank of smoke, and takes it away.
func disperse(bank: Node3D) -> void:
	if bank.is_inside_tree():
		_thicken(bank, SMOKE_DENSITY, 0.0, 1.6).tween_callback(bank.queue_free)
	else:
		bank.queue_free()


## White steam where water has put out a fire.
func steam(at: Vector3, radius: float) -> void:
	var white := smoke()
	white.albedo_color = Color(0.85, 0.88, 0.9, 0.42)
	var side := Vector3.RIGHT * radius * 0.6
	var cloud := rising(PackedVector3Array([at - side, at + side]), 26, 1.7, 1.7, 1.9, white, true)
	cloud.one_shot = true
	cloud.preprocess = 0.0
	cloud.explosiveness = 0.7
	cloud.position = at
	add_child(cloud)
	cloud.emitting = true
	_remove_later(cloud, 3.5)


## What flies up when something burning falls in.
func sparks(at: Vector3, reach: float) -> void:
	burst(at + Vector3.UP * 0.6, Color(1.0, 0.42, 0.08), 110, reach * 2.6, 0.16, 1.5)
	burst(at + Vector3.UP * 0.6, Color(1.0, 0.75, 0.25), 40, reach * 1.8, 0.10, 1.1)
	var dust := rising(PackedVector3Array([at - Vector3.RIGHT * reach * 0.7, at + Vector3.RIGHT * reach * 0.7]), 40, 2.4, 2.6, 1.6, smoke(), true)
	dust.one_shot = true
	dust.preprocess = 0.0
	dust.explosiveness = 0.85
	dust.position = at + Vector3.UP * 0.5
	add_child(dust)
	dust.emitting = true
	_remove_later(dust, 4.5)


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
	wet.texture_albedo = soft_spot(Color(0.03, 0.05, 0.08, 0.75))
	wet.size = Vector3(radius * 2.3, 3.0, radius * 2.3)
	wet.position = at
	root.add_child(wet)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.07
	torus.outer_radius = radius
	ring.mesh = torus
	ring.scale.y = 0.2
	ring.position = at + Vector3.UP * 0.1
	ring.material_override = _plain(Color(0.62, 0.78, 1.0, 0.6))
	ring.material_override.no_depth_test = true
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	var particles := GPUParticles3D.new()
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	process.emission_ring_axis = Vector3.UP
	process.emission_ring_height = 0.8
	process.emission_ring_radius = radius
	process.emission_ring_inner_radius = 0.0
	process.direction = falling
	process.spread = 1.5
	process.initial_velocity_min = SPEED * 0.9
	process.initial_velocity_max = SPEED * 1.1
	process.gravity = Vector3.ZERO
	particles.process_material = process
	var streak := QuadMesh.new()
	streak.size = Vector2(0.022, 0.75)
	particles.draw_pass_1 = streak
	particles.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	particles.material_override = _plain(Color(0.74, 0.84, 0.95, 0.42))
	particles.amount = 650
	particles.lifetime = high * 1.15 / SPEED
	particles.preprocess = particles.lifetime
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	bolt.material_override = _plain(Color(0.86, 0.93, 1.0, 0.95))
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bolt)
	var light := OmniLight3D.new()
	light.light_color = Color(0.72, 0.84, 1.0)
	light.omni_range = 8.0
	add_child(light)
	light.global_position = to + Vector3.UP * 1.2
	var tween := create_tween().set_parallel()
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


## Clumps of reeds at these places. The caller removes it.
func reeds(places: PackedVector3Array) -> Node3D:
	var root := Node3D.new()
	if places.is_empty():
		return root
	# Placed from the ground up, so that the whole clump can grow or shrink.
	root.position.y = places[0].y
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _reed_clump()
	many.instance_count = places.size()
	for i in places.size():
		var size := randf_range(0.6, 1.15)
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(size, size * randf_range(0.7, 1.3), size)), places[i] - Vector3(0, root.position.y + 0.03, 0)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _reed_material
	root.add_child(node)
	return root


## A dozen thin blades and two bulrushes, made once.
static func _reed_clump() -> ArrayMesh:
	if _reed_mesh:
		return _reed_mesh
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
	_reed_mesh = tool.commit()
	_reed_material = ShaderMaterial.new()
	_reed_material.shader = preload("res://shaders/reed.gdshader")
	return _reed_mesh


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


## Crows circling over a place, and a ring on the ground around what they see.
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
	panic(at, 3.0)
	floating_text(at, "-0123456789", Color.WHITE)
	add_child(flames(PackedVector3Array([at, at + Vector3.RIGHT])))
	add_child(fog(at, 2.0))
	add_child(storm(at, 2.0))
	add_child(smoke_bank(at, 2.0))
	steam(at, 1.0)
	add_child(BurningView.example(at))
	lightning(at)
	add_child(birds(at, 2.0))
	add_child(reeds(PackedVector3Array([at])))
	for kind: String in ["scenery_cut", "cut_outline", "dousing"]:
		var cut := MeshInstance3D.new()
		cut.mesh = Masonry.shape("rehearsal", func(m: Masonry) -> void: m.box(Vector3.ONE * 0.2, Vector3.ZERO, Masonry.OAK))
		cut.material_override = Masonry.material(kind)
		add_child(cut)
		cut.global_position = at
	var materials: Array[Material] = []
	materials.append_array(bolts.rehearse(at))
	for child in find_children("*", "GeometryInstance3D", true, false):
		if child.material_override:
			materials.append(child.material_override)
		if child is GPUParticles3D:
			materials.append(child.process_material)
	return materials


func _remove_later(node: Node, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(node.queue_free)

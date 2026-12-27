class_name Bolts
extends Node3D
## What each kind of wizard throws at somebody, and what bows and guns shoot. They
## look nothing alike, but by the rules each is a plain attack: see "bolt" in Rules.

## The kinds, by the name that Rules gives them.
const KINDS := ["fire", "flint", "water", "falcon", "shadow", "witch", "arrow", "bullet"]
## How many spent arrows are left standing about. Then the oldest go.
const SPENT := 40

static var _materials := {}
static var _flint: ArrayMesh
static var _feather: ArrayMesh
static var _shaft: ArrayMesh

var fx: Effects
var _spent: Array[Node3D] = []


func _init(effects: Effects) -> void:
	fx = effects


## Sends one off, and returns as it arrives. What is left of it fades by itself.
## `lifted` is how far it rises on the way: see Effects.lift.
func loose(kind: String, from: Vector3, to: Vector3, feet: Vector3, hit: bool, lifted := 0.0) -> void:
	match kind:
		"fire": await _fire(from, to, hit, lifted)
		"witch": await _fire(from, to, hit, lifted, true)
		"flint": await _flints(feet, to, hit, lifted)
		"water": await _water(from, to, hit, lifted)
		"falcon": await _falcon(from, to, hit)
		"shadow": await _shadow(feet, to, hit)
		"arrow": await _arrow(from, to, hit, lifted)
		"bullet": await _bullet(from, to, hit)


## A shader's material. Those that move by a uniform need one each.
static func _material(named: String, own := false) -> ShaderMaterial:
	if named not in _materials:
		var made := ShaderMaterial.new()
		made.shader = load("res://shaders/%s.gdshader" % named)
		made.set_shader_parameter("turbulence", Effects.eddies())
		_materials[named] = made
	return _materials[named].duplicate() if own else _materials[named]


func _time(from: Vector3, to: Vector3, speed: float) -> float:
	return maxf(from.distance_to(to) / speed, 0.12)


## Which way something faces at a moment of its flight.
static func _heading(from: Vector3, to: Vector3, lifted: float, t: float) -> Basis:
	var way := (to - from + Vector3.UP * lifted * 4.0 * (1.0 - 2.0 * t)).normalized()
	return Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.99 else Vector3.BACK)


func _light(on: Node3D, colour: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = colour
	light.light_energy = energy
	light.omni_range = reach
	on.add_child(light)
	return light


## The height of the ground or floor below a point, or its own if there is none.
func _ground(p: Vector3) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 14.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.position if not hit.is_empty() else p + Vector3.DOWN


## Small things thrown off in all directions, which fall.
func _scatter(at: Vector3, mesh: Mesh, material: Material, amount: int, speed: float, size: float, life: float, fall := 7.0) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.14
	process.direction = Vector3.UP
	process.spread = 85.0
	process.initial_velocity_min = speed * 0.35
	process.initial_velocity_max = speed
	process.gravity = Vector3.DOWN * fall
	process.particle_flag_rotate_y = true
	process.angle_max = 360.0
	process.angular_velocity_min = -300.0
	process.angular_velocity_max = 300.0
	process.scale_min = size * 0.5
	process.scale_max = size
	var shrink := CurveTexture.new()
	shrink.curve = Curve.new()
	shrink.curve.add_point(Vector2(0, 1))
	shrink.curve.add_point(Vector2(0.6, 0.9))
	shrink.curve.add_point(Vector2(1, 0))
	process.scale_curve = shrink
	particles.process_material = process
	particles.draw_pass_1 = mesh
	particles.material_override = material
	particles.amount = amount
	particles.lifetime = life
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	fx._remove_later(particles, life + 0.3)
	return particles


## Soft puffs that spread and fade.
func _puff(at: Vector3, colour: Color, amount: int, size: float, speed: float, life: float, lift := 0.4) -> void:
	var material := Effects.smoke()
	material.albedo_color = colour
	var quad := QuadMesh.new()
	var puff := _scatter(at, quad, material, amount, speed, size, life, -lift)
	var process: ParticleProcessMaterial = puff.process_material
	process.particle_flag_rotate_y = false
	process.damping_min = speed
	process.damping_max = speed * 2.0
	process.scale_curve.curve.set_point_value(0, 0.4)
	process.scale_curve.curve.set_point_value(2, 1.0)
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	process.color_ramp = fade


# --- Magus: a ragged tongue of flame, which clings to whoever it hits. The Foe's
# pupils throw a cold green one ---

func _tongue(length: float, witch := false) -> MeshInstance3D:
	var flame := MeshInstance3D.new()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const PARTS := 12
	for i in PARTS:
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			tool.set_uv(Vector2((i + c.x) / PARTS, c.y))
			tool.add_vertex(Vector3(c.y - 0.5, 0, (i + c.x) / PARTS))
	flame.mesh = tool.commit()
	flame.material_override = _material("bolt_fire")
	flame.custom_aabb = AABB(Vector3.ZERO, Vector3.ZERO).grow(length + 1.0)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.set_instance_shader_parameter("seed", randf())
	flame.set_instance_shader_parameter("witch", float(witch))
	return flame


func _fire(from: Vector3, to: Vector3, hit: bool, lifted: float, witch := false) -> void:
	const LENGTH := 2.1
	var spark := Color(0.10, 0.62, 0.16) if witch else Color(1.0, 0.33, 0.045)
	var flame := _tongue(LENGTH, witch)
	add_child(flame)
	var light := _light(flame, DarkSchool.WITCHLIGHT if witch else Color(1.0, 0.55, 0.22), 1.6 if witch else 2.2, 6.0)
	var embers := fx.rising(PackedVector3Array([Vector3.ZERO, Vector3.ZERO]), 26, 0.7, 0.045, 0.7, Effects.glow(spark, 1.5 if witch else 3.0), false)
	embers.position = Vector3.ZERO
	embers.preprocess = 0.0
	flame.add_child(embers)
	var distance := from.distance_to(to)
	var fly := func(share: float) -> void:
		flame.global_transform = Transform3D(_heading(from, to, lifted, share), Effects.in_flight(from, to, lifted, share))
		flame.set_instance_shader_parameter("reach", clampf(distance * share, 0.25, LENGTH))
	fly.call(0.0)
	var flight := create_tween()
	flight.tween_method(fly, 0.0, 1.0, _time(from, to, 21.0))
	await flight.finished
	embers.emitting = false
	# The tail catches up with the tip.
	var end := flame.create_tween()
	end.tween_method(func(left: float) -> void:
		flame.set_instance_shader_parameter("reach", maxf(left * LENGTH, 0.1))
		flame.set_instance_shader_parameter("fade", left), 1.0, 0.0, 0.16)
	end.parallel().tween_property(light, "light_energy", 0.0, 0.5)
	end.tween_interval(0.6)
	end.tween_callback(flame.queue_free)
	_scatter(to, fx.spark_mesh, Effects.glow(spark, 1.5 if witch else 3.0), 22, 3.6, 0.05, 0.6)
	_puff(to + Vector3.UP * 0.3, Color(0.20, 0.17, 0.15, 0.35), 5, 0.8, 0.5, 1.1, 1.2)
	if hit:
		_cling(to, witch)


## A few licks that run up somebody's clothes and go out.
func _cling(at: Vector3, witch := false) -> void:
	for i in 5:
		var lick := _tongue(1.0, witch)
		add_child(lick)
		var turn := i * TAU / 5
		var place := at + Vector3(cos(turn) * 0.17, -0.45 + 0.13 * i, sin(turn) * 0.17)
		# The tip of the strip is the foot of the lick, so it trails upwards.
		lick.look_at_from_position(place, place + Vector3(randf_range(-0.12, 0.12), -1.0, randf_range(-0.12, 0.12)), Vector3.BACK)
		lick.scale = Vector3.ONE * randf_range(0.65, 0.95)
		lick.set_instance_shader_parameter("reach", 0.3)
		var burn := lick.create_tween()
		burn.tween_method(func(share: float) -> void:
			lick.set_instance_shader_parameter("reach", 0.3 + 0.65 * sin(share * PI))
			lick.set_instance_shader_parameter("fade", minf(1.0, (1.0 - share) * 2.5)), 0.0, 1.0, 0.65 + i * 0.09)
		burn.tween_callback(lick.queue_free)


# --- Druid: elf-shot, old flints that get up off the ground and fly ---

## A leaf-shaped arrowhead of chipped stone, pointing along -z.
static func _flint_mesh() -> ArrayMesh:
	if _flint:
		return _flint
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := [[-0.5, 0.0, 0.0], [-0.28, 0.14, 0.035], [0.0, 0.22, 0.055], [0.25, 0.17, 0.05], [0.42, 0.06, 0.03], [0.5, 0.0, 0.0]]
	var points := []
	for ring: Array in RINGS:
		var row := []
		for s in 6:
			var turn := s * TAU / 6
			var chipped := random.randf_range(0.78, 1.12)
			row.append(Vector3(cos(turn) * ring[1] * chipped, sin(turn) * ring[2] * chipped, ring[0]))
		points.append(row)
	for r in RINGS.size() - 1:
		for s in 6:
			var next := (s + 1) % 6
			for three: Array in [[points[r][s], points[r + 1][next], points[r + 1][s]], [points[r][s], points[r][next], points[r + 1][next]]]:
				# Each chip is a flat face of its own.
				var normal: Vector3 = (three[2] - three[0]).cross(three[1] - three[0])
				if normal.length() < 0.00001:
					continue
				var shade := random.randf_range(0.75, 1.2)
				for p: Vector3 in three:
					tool.set_color(Color(0.68, 0.64, 0.55) * shade)
					tool.set_normal(normal.normalized() * signf(normal.dot(three[0] + three[1] + three[2])))
					tool.add_vertex(p)
	_flint = tool.commit()
	return _flint


static func _stone() -> StandardMaterial3D:
	if "stone" not in _materials:
		var stone := StandardMaterial3D.new()
		stone.vertex_color_use_as_albedo = true
		stone.vertex_color_is_srgb = true
		stone.roughness = 0.35
		stone.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials["stone"] = stone
	return _materials["stone"]


func _flints(feet: Vector3, to: Vector3, hit: bool, lifted: float) -> void:
	const COUNT := 6
	var way := (to - feet) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.01 else Vector3.FORWARD
	var beside := way.cross(Vector3.UP)
	_puff(feet + way * 0.6 + Vector3.UP * 0.1, Color(0.42, 0.36, 0.27, 0.45), 6, 0.7, 0.7, 0.8)
	var first: Tween
	for i in COUNT:
		var stone := MeshInstance3D.new()
		stone.mesh = _flint_mesh()
		stone.material_override = _stone()
		stone.scale = Vector3.ONE * randf_range(0.28, 0.40)
		add_child(stone)
		var trail := _streak(Color(0.84, 0.86, 0.74, 0.32), 1.7, 0.06)
		add_child(trail)
		trail.visible = false
		var share := i / float(COUNT - 1) - 0.5
		var low := feet + way * randf_range(0.3, 0.9) + beside * share * 1.5 + Vector3.UP * 0.05
		var high := low + Vector3.UP * randf_range(1.0, 1.7) - way * 0.35
		# Most strike home, close together, and one or two always go wide.
		var goal := to + Vector3(randf_range(-0.14, 0.14), randf_range(-0.28, 0.22), randf_range(-0.14, 0.14))
		if i >= COUNT - 2 or not hit:
			goal += way * 1.6 + beside * share * 1.6 + Vector3.UP * randf_range(-0.2, 0.3)
		var spin := randf_range(18.0, 30.0)
		stone.global_position = low
		var tween := stone.create_tween()
		tween.tween_method(func(t: float) -> void:
			stone.global_position = low.lerp(high, ease(t, 0.4))
			stone.rotation = Vector3(t * 5.0, t * 9.0 + i, t * 3.0), 0.0, 1.0, 0.24 + i * 0.018)
		tween.tween_method(func(t: float) -> void:
			var at := Effects.in_flight(high, goal, lifted, t)
			var aimed := _heading(high, goal, lifted, t)
			stone.global_transform = Transform3D(aimed * Basis(Vector3.BACK, t * spin) * Basis.from_scale(stone.scale), at)
			trail.visible = t > 0.03
			trail.global_transform = Transform3D(aimed, at)
			trail.set_instance_shader_parameter("reach", minf(1.5, high.distance_to(at))), 0.0, 1.0, _time(high, goal, 27.0))
		tween.tween_callback(func() -> void:
			trail.queue_free()
			_scatter(goal, _flint_mesh(), _stone(), 5, 2.6, 0.10, 0.55, 10.0))
		tween.tween_callback(stone.queue_free)
		if i == 0:
			first = tween
	await first.finished
	_puff(to, Color(0.50, 0.46, 0.38, 0.35), 4, 0.5, 0.6, 0.6)


## A thin line drawn out behind something fast, along +z.
func _streak(colour: Color, length: float, width: float) -> MeshInstance3D:
	var line := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(1, 1)
	quad.center_offset = Vector3(0, 0, 0.5)
	line.mesh = quad
	line.material_override = _material("bolt_streak")
	line.set_instance_shader_parameter("tint", colour)
	line.set_instance_shader_parameter("width", width)
	line.set_instance_shader_parameter("reach", length)
	line.custom_aabb = AABB(Vector3.ZERO, Vector3.ZERO).grow(length + 0.5)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return line


## A ribbon along some points, for shaders that turn it to the camera. UV.x is
## the distance along it, UV.y which side, and the normal the way it runs.
static func _rope(points: PackedVector3Array, material: ShaderMaterial) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := points.size() - 1
	var marks := PackedFloat32Array([0.0])
	for i in last:
		marks.append(marks[i] + points[i].distance_to(points[i + 1]))
	for i in last:
		for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var k := i + c.x
			tool.set_uv(Vector2(marks[k], c.y))
			tool.set_normal((points[mini(k + 1, last)] - points[maxi(k - 1, 0)]).normalized())
			tool.add_vertex(points[k])
	var rope := MeshInstance3D.new()
	rope.mesh = tool.commit()
	rope.material_override = material
	rope.extra_cull_margin = 1.0
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return rope


# --- Sea witch: a lash of brine, which soaks the ground where it falls ---

func _water(from: Vector3, to: Vector3, hit: bool, lifted: float) -> void:
	var arc := maxf(0.10 * from.distance_to(to) + 0.15, lifted)
	var points := PackedVector3Array()
	const PARTS := 40
	for i in PARTS + 1:
		var t := float(i) / PARTS
		points.append(Effects.in_flight(from, to, arc, t))
	var material := _material("bolt_water", true)
	var rope := _rope(points, material)
	add_child(rope)
	var length := 0.0
	for i in PARTS:
		length += points[i].distance_to(points[i + 1])
	var trailing := minf(length, 5.0)
	var tween := rope.create_tween()
	tween.tween_method(func(head: float) -> void:
		material.set_shader_parameter("head", head)
		material.set_shader_parameter("tail", head - trailing), 0.0, length, _time(from, to, 20.0))
	await tween.finished
	var after := rope.create_tween()
	after.tween_method(func(tail: float) -> void: material.set_shader_parameter("tail", tail), length - trailing, length + 0.3, 0.24)
	after.tween_callback(rope.queue_free)
	_scatter(to, fx.spark_mesh, _drop(), 90, 4.6 if hit else 3.2, 0.038, 0.75, 9.8)
	_puff(to, Color(0.78, 0.84, 0.85, 0.40), 7, 0.75, 1.3, 0.55, -0.6)
	var wet := Decal.new()
	wet.texture_albedo = Effects.soft_spot(Color(0.03, 0.045, 0.05, 0.75))
	wet.size = Vector3(1.9, 1.2, 1.9)
	fx.add_child(wet)
	wet.global_position = _ground(to)
	wet.albedo_mix = 0.0
	var drying := wet.create_tween()
	drying.tween_property(wet, "albedo_mix", 0.8, 0.35)
	drying.tween_property(wet, "albedo_mix", 0.0, 9.0).set_delay(4.0)
	drying.tween_callback(wet.queue_free)


static func _drop() -> StandardMaterial3D:
	if "drop" not in _materials:
		var drop := StandardMaterial3D.new()
		drop.albedo_color = Color(0.70, 0.82, 0.83, 0.75)
		drop.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		drop.roughness = 0.05
		_materials["drop"] = drop
	return _materials["drop"]


# --- Augur: a pale falcon that climbs, folds its wings and stoops ---

func _falcon(from: Vector3, to: Vector3, hit: bool) -> void:
	var bird := MeshInstance3D.new()
	bird.mesh = Crow.create().mesh
	bird.material_override = _material("bolt_falcon")
	bird.custom_aabb = AABB(Vector3.ZERO, Vector3.ZERO).grow(3.0)
	bird.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bird)
	var distance := from.distance_to(to)
	var way := (to - from).normalized()
	# As high as there is room for: indoors it has to stay low.
	var middle := from.lerp(to, 0.42)
	var climb := clampf(distance * 0.24, 0.5, 3.4)
	var above := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(middle, middle + Vector3.UP * (climb + 0.5), 1))
	if not above.is_empty():
		climb = maxf(0.0, above.position.y - middle.y - 0.5)
	var peak := middle + Vector3.UP * climb
	var where := func(t: float) -> Vector3:
		# Through the peak, and then nearly straight down the last of it.
		var a := from.lerp(from + Vector3.UP * climb * 0.9 + way * distance * 0.12, t)
		var b: Vector3 = (peak + Vector3.UP * climb * 0.35).lerp(to, t)
		return a.lerp(b, t)
	var trails: Array[MeshInstance3D] = []
	for i in 3:
		var trail := _streak(Color(0.86, 0.93, 1.0, 0.40 if i == 1 else 0.22), 2.6, 0.05 if i == 1 else 0.03)
		add_child(trail)
		trails.append(trail)
	var fly := func(t: float) -> void:
		var at: Vector3 = where.call(t)
		var ahead: Vector3 = where.call(minf(t + 0.02, 1.02)) - where.call(t - 0.02)
		var facing := Basis.looking_at(ahead, Vector3.UP if absf(ahead.normalized().y) < 0.98 else Vector3.BACK)
		bird.global_transform = Transform3D(facing * Basis.from_scale(Vector3.ONE * 1.35), at)
		bird.set_instance_shader_parameter("fold", smoothstep(0.38, 0.66, t))
		bird.set_instance_shader_parameter("show", smoothstep(0.0, 0.12, t))
		for i in 3:
			trails[i].global_transform = Transform3D(facing, at + facing.x * (i - 1) * 0.30 * (1.0 - 0.7 * t))
			trails[i].set_instance_shader_parameter("reach", 0.2 + 2.6 * smoothstep(0.35, 0.9, t))
	fly.call(0.0)
	var tween := bird.create_tween()
	tween.tween_method(fly, 0.0, 1.0, _time(from, to, 17.0) + 0.15).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	await tween.finished
	for trail in trails:
		trail.queue_free()
	bird.queue_free()
	_scatter(to, _feather_mesh(), _down(), 16 if hit else 9, 2.4, 1.0, 1.7, 1.3)
	_puff(to, Color(0.85, 0.92, 1.0, 0.28), 5, 0.7, 1.6, 0.45)


## A single feather, slightly curved.
static func _feather_mesh() -> ArrayMesh:
	if _feather == null:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		const HALVES := [0.004, 0.020, 0.026, 0.018, 0.0]
		for i in 4:
			for c: Vector2i in [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(0, 1)]:
				var k := i + c.x
				tool.set_normal(Vector3.BACK)
				tool.add_vertex(Vector3(HALVES[k] * c.y, k * 0.045 - 0.09, 0.012 * (k - 2) * (k - 2)))
		_feather = tool.commit()
	return _feather


static func _down() -> StandardMaterial3D:
	if "down" not in _materials:
		var down := StandardMaterial3D.new()
		down.albedo_color = Color(0.86, 0.88, 0.90)
		down.cull_mode = BaseMaterial3D.CULL_DISABLED
		down.emission_enabled = true
		down.emission = Color(0.5, 0.6, 0.7)
		down.emission_energy_multiplier = 0.35
		_materials["down"] = down
	return _materials["down"]


# --- Warlock: the shadow that they don't cast, reaching out over the ground ---

func _shadow(feet: Vector3, to: Vector3, hit: bool) -> void:
	const WIDE := 0.8
	const BEYOND := 1.0
	var flat := (to - feet) * Vector3(1, 0, 1)
	var distance := maxf(flat.length(), 0.5)
	var way := flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
	var beside := way.cross(Vector3.UP)
	var parts := clampi(ceili((distance + BEYOND) / 0.3), 6, 90)
	var rows := []
	for i in parts + 1:
		var along := (distance + BEYOND) * i / parts
		# From the height of the straight line between them, so that it keeps to
		# their floor and goes over whatever lies in between.
		var from := feet + way * along
		from.y = lerpf(feet.y + 1.0, to.y, minf(along / distance, 1.0))
		var row := []
		for k in 5:
			var side := (k / 4.0 - 0.5) * 2.0 * WIDE
			row.append([_ground(from + beside * side) + Vector3.UP * 0.04, Vector2(along, side)])
		rows.append(row)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in parts:
		for k in 4:
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var corner: Array = rows[i + c.x][k + c.y]
				tool.set_uv(corner[1])
				tool.add_vertex(corner[0])
	var strip := MeshInstance3D.new()
	strip.mesh = tool.commit()
	var material := _material("bolt_shadow", true)
	strip.material_override = material
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strip)
	material.set_shader_parameter("tail", -2.0)
	var tween := strip.create_tween()
	tween.tween_method(func(head: float) -> void: material.set_shader_parameter("head", head), 0.0, distance - 0.12, _time(feet, to, 17.0) + 0.12) \
			.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	await tween.finished
	# It closes on them, then draws back in along its own length.
	var after := strip.create_tween()
	after.tween_method(func(grip: float) -> void: material.set_shader_parameter("grip", grip), 0.0, 1.0 if hit else 0.35, 0.16)
	after.tween_interval(0.12)
	after.tween_method(func(tail: float) -> void: material.set_shader_parameter("tail", tail), 0.0, distance + BEYOND, 0.5)
	after.parallel().tween_method(func(fade: float) -> void: material.set_shader_parameter("fade", fade), 1.0, 0.0, 0.5).set_ease(Tween.EASE_IN)
	after.tween_callback(strip.queue_free)
	if hit:
		var floor_there := _ground(to)
		for i in 3:
			_puff(floor_there + Vector3.UP * (0.25 + i * 0.4), Color(0.012, 0.006, 0.02, 0.55), 6, 0.55 - i * 0.08, 0.35, 0.85 + i * 0.1, 1.6)


# --- Bows ---

## An arrow pointing along -z, with its tip at the middle. It is a little thicker
## than a real one, or nobody could see it from above.
static func _arrow_mesh() -> ArrayMesh:
	if _shaft:
		return _shaft
	const LENGTH := 0.95
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var face := func(corners: Array[Vector3], colour: Color) -> void:
		var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
		for corner in corners:
			tool.set_color(colour)
			tool.set_normal(normal)
			tool.add_vertex(corner)
	var tube := func(front: float, back: float, thin: float, thick: float, colour: Color) -> void:
		for s in 6:
			var a := Vector3(cos(s * TAU / 6), sin(s * TAU / 6), 0)
			var b := Vector3(cos((s + 1) * TAU / 6), sin((s + 1) * TAU / 6), 0)
			var here := Vector3(0, 0, front)
			var there := Vector3(0, 0, back)
			face.call([here + a * thin, there + a * thick, there + b * thick] as Array[Vector3], colour)
			face.call([here + a * thin, there + b * thick, here + b * thin] as Array[Vector3], colour)
	tube.call(0.0, 0.10, 0.0, 0.024, Color("6f7276"))
	tube.call(0.10, LENGTH, 0.013, 0.013, Color("a98a5c"))
	# Three goose feathers.
	for s in 3:
		var out := Vector3(cos(s * TAU / 3 + 0.5), sin(s * TAU / 3 + 0.5), 0)
		var white := Color("e9e4d6") if s else Color("8f8878")
		var front := Vector3(0, 0, LENGTH - 0.27)
		var top := out * 0.062 + Vector3(0, 0, LENGTH - 0.10)
		var tail := out * 0.062 + Vector3(0, 0, LENGTH + 0.02)
		var end := Vector3(0, 0, LENGTH - 0.02)
		face.call([front, top, end] as Array[Vector3], white)
		face.call([top, tail, end] as Array[Vector3], white)
	_shaft = tool.commit()
	return _shaft


static func _wood() -> StandardMaterial3D:
	if "wood" not in _materials:
		var wood := StandardMaterial3D.new()
		wood.vertex_color_use_as_albedo = true
		wood.vertex_color_is_srgb = true
		wood.roughness = 0.8
		wood.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials["wood"] = wood
	return _materials["wood"]


## It drops a little on the way, and if it misses it goes on until it sticks in
## something.
func _arrow(from: Vector3, to: Vector3, hit: bool, lifted: float) -> void:
	const SPEED := 24.0
	var arc := maxf(from.distance_to(to) * 0.02, lifted)
	var arrow := MeshInstance3D.new()
	arrow.mesh = _arrow_mesh()
	arrow.material_override = _wood()
	add_child(arrow)
	var wake := _streak(Color(0.88, 0.88, 0.84, 0.5), 3.0, 0.065)
	add_child(wake)
	var spin := func(way: Basis, t: float) -> Basis: return way * Basis(Vector3.BACK, t * 9.0)
	var fly := func(t: float) -> void:
		var at := Effects.in_flight(from, to, arc, t)
		var way := _heading(from, to, arc, t)
		arrow.global_transform = Transform3D(spin.call(way, t), at)
		wake.global_transform = Transform3D(way, at + way.z * 0.7)
		wake.set_instance_shader_parameter("reach", clampf(from.distance_to(at) - 0.7, 0.05, 3.0))
	fly.call(0.0)
	var flight := create_tween()
	flight.tween_method(fly, 0.0, 1.0, _time(from, to, SPEED))
	await flight.finished
	if hit:
		arrow.queue_free()
		wake.queue_free()
		return
	var way := _heading(from, to, arc, 1.0)
	var strikes := _beyond(to, -way.z)
	var end: Vector3 = strikes["position"]
	var facing := Basis.looking_at(end - to) if end.distance_to(to) > 0.3 and absf((end - to).normalized().y) < 0.99 else way
	var on := create_tween()
	on.tween_method(func(t: float) -> void:
		arrow.global_transform = Transform3D(spin.call(facing, t), to.lerp(end, t))
		wake.global_transform = Transform3D(facing, arrow.global_position + facing.z * 0.7), 0.0, 1.0, end.distance_to(to) / SPEED)
	on.tween_callback(func() -> void:
		wake.queue_free()
		_come_to_rest(arrow, strikes.get("collider"), end))


## Wood and earth hold an arrow. Stone breaks it.
func _come_to_rest(arrow: MeshInstance3D, struck: Object, at: Vector3) -> void:
	var piece := struck as Piece
	if struck == null or (piece and piece.is_stone()):
		if piece:
			_puff(at, Color(0.55, 0.52, 0.46, 0.35), 3, 0.3, 0.5, 0.5)
		arrow.queue_free()
		return
	_puff(at, Color(0.42, 0.36, 0.27, 0.35), 3, 0.3, 0.4, 0.5)
	arrow.global_position = at - arrow.global_basis.z * 0.12
	# It goes with whatever it stands in, if that is destroyed.
	arrow.reparent(piece if piece else fx as Node3D)
	_spent.append(arrow)
	arrow.tree_exiting.connect(_spent.erase.bind(arrow))
	if _spent.size() > SPENT:
		_spent.pop_front().queue_free()


## Where a shot that has missed ends up, and what it strikes there, if anything.
func _beyond(from: Vector3, way: Vector3) -> Dictionary:
	var end := from + way * 10.0 + Vector3.DOWN * 5.0
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from - way * 0.2, end, 1))
	return hit if hit else {"position": end}


# --- Guns ---

## A flash, a great bank of powder smoke, and a line of it that hangs in the air
## for a moment. A bullet is too fast to see, so the line shows who shot at whom.
func _bullet(from: Vector3, to: Vector3, hit: bool) -> void:
	var way := from.direction_to(to)
	var end := to
	if not hit:
		end = _beyond(to, way)["position"]
	var flash := _tongue(0.8)
	add_child(flash)
	# The tip of the strip is in front, so it is drawn out from there.
	flash.global_transform = Transform3D(_heading(from, to, 0.0, 0.0), from + way * 0.7)
	flash.set_instance_shader_parameter("reach", 0.8)
	var light := _light(flash, Color(1.0, 0.72, 0.38), 3.5, 5.0)
	var out := flash.create_tween()
	out.tween_method(func(left: float) -> void: flash.set_instance_shader_parameter("fade", left), 1.0, 0.0, 0.14)
	out.parallel().tween_property(light, "light_energy", 0.0, 0.14)
	out.tween_callback(flash.queue_free)
	for i in 3:
		_puff(from + way * (0.25 + i * 0.45), Color(0.66, 0.64, 0.60, 0.42), 9 - i * 2, 1.0 + i * 0.15, 0.9, 2.2 + i * 0.3, 0.25)
	var points := PackedVector3Array()
	const PARTS := 24
	for i in PARTS + 1:
		points.append(from.lerp(end, float(i) / PARTS))
	var material := _material("bolt_smoke", true)
	var line := _rope(points, material)
	add_child(line)
	var length := from.distance_to(end)
	var tween := line.create_tween()
	var reach := func(head: float) -> void: material.set_shader_parameter("head", head)
	tween.tween_method(reach, 0.0, length, maxf(length / 110.0, 0.06))
	tween.tween_method(func(age: float) -> void: material.set_shader_parameter("age", age), 0.0, 1.0, 1.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(line.queue_free)
	await get_tree().create_timer(maxf(from.distance_to(to) / 110.0, 0.06)).timeout
	if not hit:
		_puff(end, Color(0.45, 0.39, 0.30, 0.5), 6, 0.55, 1.1, 0.8)


## Shows one of each, so that nothing has to be prepared in the middle of a
## battle. Returns the materials to keep.
func rehearse(at: Vector3) -> Array[Material]:
	for kind: String in KINDS:
		loose(kind, at, at + Vector3(0.8, 0.2, 0.4), at + Vector3.DOWN, true)
	# What they throw off as they arrive would come too late to be made ready.
	_scatter(at, _feather_mesh(), _down(), 2, 1.0, 1.0, 0.5)
	_scatter(at, _flint_mesh(), _stone(), 2, 1.0, 0.1, 0.5)
	_scatter(at, fx.spark_mesh, _drop(), 2, 1.0, 0.04, 0.5)
	_puff(at, Color(0.5, 0.5, 0.5, 0.3), 2, 0.5, 0.5, 0.5)
	var kept: Array[Material] = []
	kept.assign(_materials.values())
	return kept

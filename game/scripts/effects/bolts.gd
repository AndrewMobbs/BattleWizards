class_name Bolts
extends Node3D
## Whatever flies from one person to another: what each kind of wizard throws, what
## bows and guns shoot, and what creatures spit. See "bolt" in Rules. None of it
## glows, unless it burns.

## The kinds, by the name that Rules gives them. Those that can `find_a_way` go round
## what is between. Those `with_a_gun` are another kind when shot from one.
const KINDS := {
	"fire": {}, "flint": {}, "water": {}, "falcon": {"find_a_way": true}, "shadow": {}, "witch": {}, "arrow": {"with_a_gun": "bullet"}, "bullet": {},
	"rock": {}, "breath": {}, "venom": {}, "wind": {}, "dread": {}, "drain": {}}
const SHAPE := {"find_a_way?": TYPE_BOOL, "with_a_gun?": TYPE_STRING}
## How many spent arrows are left standing about. Then the oldest go.
const SPENT := 40
## What spirit magic looks like. It is thicker than smoke.
const SPIRIT := Color(0.010, 0.004, 0.016, 1.9)

static var _materials := {}
static var _flint: ArrayMesh
static var _feather: ArrayMesh
static var _shaft: ArrayMesh

var fx: Effects
var _spent: Array[Node3D] = []


func _init(effects: Effects) -> void:
	fx = effects


## Sends one off, and returns as it arrives. `lifted` is how far it rises on the way:
## see Effects.lift. `way` is for those that can find a way round.
func loose(kind: String, from: Vector3, to: Vector3, feet: Vector3, hit: bool, lifted := 0.0, way := PackedVector3Array()) -> void:
	match kind:
		"fire": await _fire(from, to, hit, lifted)
		"witch": await _fire(from, to, hit, lifted, true)
		"flint": await _flints(feet, to, hit, lifted)
		"water": await _water(from, to, hit, lifted)
		"venom": await _water(from, to, hit, lifted, true)
		"falcon": await _falcon(from, to, hit, way)
		"shadow": await _shadow(feet, to, hit)
		"arrow": await _arrow(from, to, hit, lifted)
		"bullet": await _bullet(from, to, hit, lifted)
		"rock": await _rock(from, to, hit, lifted)
		"breath": await _breath(from, to, lifted)
		"wind": await _wind(from, to, lifted)
		"dread": await _thread(from, to, lifted, hit, SPIRIT)
		"drain": await _drain(from, to, lifted, hit)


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


## The ground or floor below a point, or a metre below if there is none. A point
## on a line that a rise comes up through can be underground itself, so for those
## it looks from `above` metres higher.
func _ground(p: Vector3, above := 0.0) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * above, p + Vector3.DOWN * 14.0, 1)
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


# --- Sea witch: a lash of brine, which soaks the ground where it falls. The
# lindworm spits its venom in the same way ---

func _water(from: Vector3, to: Vector3, hit: bool, lifted: float, venom := false) -> void:
	var arc := maxf(0.10 * from.distance_to(to) + 0.15, lifted)
	var points := PackedVector3Array()
	const PARTS := 40
	for i in PARTS + 1:
		var t := float(i) / PARTS
		points.append(Effects.in_flight(from, to, arc, t))
	var material := _material("bolt_water", true)
	if venom:
		material.set_shader_parameter("deep", Vector3(0.10, 0.13, 0.015))
		material.set_shader_parameter("foam_colour", Vector3(0.46, 0.50, 0.17))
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
	_scatter(to, fx.spark_mesh, _drop(venom), 90, 4.6 if hit else 3.2, 0.038, 0.75, 9.8)
	if venom:
		# It smokes where it lands.
		_puff(to, Color(0.36, 0.38, 0.16, 0.40), 9, 0.8, 0.5, 1.5, 0.8)
	else:
		_puff(to, Color(0.78, 0.84, 0.85, 0.40), 7, 0.75, 1.3, 0.55, -0.6)
	var wet := Decal.new()
	wet.texture_albedo = Effects.soft_spot(Color(0.07, 0.08, 0.01, 0.85) if venom else Color(0.03, 0.045, 0.05, 0.75))
	wet.size = Vector3(1.9, 1.2, 1.9)
	fx.add_child(wet)
	wet.global_position = _ground(to)
	wet.albedo_mix = 0.0
	var drying := wet.create_tween()
	drying.tween_property(wet, "albedo_mix", 0.8, 0.35)
	drying.tween_property(wet, "albedo_mix", 0.0, 9.0).set_delay(4.0)
	drying.tween_callback(wet.queue_free)


static func _drop(venom := false) -> StandardMaterial3D:
	var named := "venom drop" if venom else "drop"
	if named not in _materials:
		var drop := StandardMaterial3D.new()
		drop.albedo_color = Color(0.38, 0.42, 0.10, 0.85) if venom else Color(0.70, 0.82, 0.83, 0.75)
		drop.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		drop.roughness = 0.05
		_materials[named] = drop
	return _materials[named]


# --- Augur: a pale falcon that climbs, folds its wings and stoops ---

## The same, by a way round to someone out of sight: see Flight.
func _falcon(from: Vector3, to: Vector3, hit: bool, round_by := PackedVector3Array()) -> void:
	var bird := MeshInstance3D.new()
	bird.mesh = Crow.shape()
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
	var whole := Paths.length_of(round_by)
	if not round_by.is_empty():
		where = func(t: float) -> Vector3: return Paths.along(round_by, t * whole)
	var trails: Array[MeshInstance3D] = []
	for i in 3:
		var trail := _streak(Color(0.86, 0.93, 1.0, 0.40 if i == 1 else 0.22), 2.6, 0.05 if i == 1 else 0.03)
		add_child(trail)
		trails.append(trail)
	var fly := func(t: float) -> void:
		var at: Vector3 = where.call(t)
		var ahead: Vector3 = where.call(minf(t + 0.02, 1.02)) - where.call(t - 0.02)
		if ahead.is_zero_approx():
			ahead = to - from
		var facing := Basis.looking_at(ahead, Vector3.UP if absf(ahead.normalized().y) < 0.98 else Vector3.BACK)
		bird.global_transform = Transform3D(facing * Basis.from_scale(Vector3.ONE * 1.35), at)
		bird.set_instance_shader_parameter("fold", smoothstep(0.38, 0.66, t) if round_by.is_empty() else smoothstep(0.70, 0.85, t))
		bird.set_instance_shader_parameter("show", smoothstep(0.0, 0.12, t))
		for i in 3:
			trails[i].global_transform = Transform3D(facing, at + facing.x * (i - 1) * 0.30 * (1.0 - 0.7 * t))
			trails[i].set_instance_shader_parameter("reach", 0.2 + 2.6 * smoothstep(0.35, 0.9, t))
	fly.call(0.0)
	var tween := bird.create_tween()
	var time := _time(from, to, 17.0) + 0.15 if round_by.is_empty() else clampf(whole / 17.0, 0.6, 2.4)
	tween.tween_method(fly, 0.0, 1.0, time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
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
		from.y = lerpf(feet.y + Senses.EYE, to.y, minf(along / distance, 1.0))
		var row := []
		for k in 5:
			var side := (k / 4.0 - 0.5) * 2.0 * WIDE
			row.append([_ground(from + beside * side, 1.0) + Vector3.UP * 0.04, Vector2(along, side)])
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
func _bullet(from: Vector3, to: Vector3, hit: bool, lifted: float) -> void:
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
		points.append(Effects.in_flight(from, end, lifted, float(i) / PARTS))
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


# --- What creatures throw, spit and breathe ---

## A lump of the hillside, turning over as it comes.
func _rock(from: Vector3, to: Vector3, hit: bool, lifted: float) -> void:
	const SPEED := 15.0
	var end := to
	if not hit:
		end = _beyond(to, from.direction_to(to))["position"]
	var rock := MeshInstance3D.new()
	rock.mesh = Masonry.shape("hurled rock", func(m: Masonry) -> void: m.boulder(Vector3(0.62, 0.52, 0.56), Vector3.ZERO, Masonry.ROCK))
	rock.material_override = Masonry.material("scenery")
	add_child(rock)
	var arc := maxf(from.distance_to(end) * 0.09, lifted)
	var axis := (from.direction_to(end).cross(Vector3.UP) + Vector3(0.1, 0.2, 0.1)).normalized()
	var fly := func(t: float) -> void:
		rock.global_transform = Transform3D(Basis(axis, -t * 7.0), Effects.in_flight(from, end, arc, t))
	fly.call(0.0)
	var flight := create_tween()
	flight.tween_method(fly, 0.0, 1.0, _time(from, end, SPEED))
	await flight.finished
	rock.queue_free()
	_scatter(end, _flint_mesh(), _stone(), 16, 3.4, 0.24, 0.9, 9.8)
	_puff(end, Color(0.50, 0.46, 0.39, 0.5), 9, 1.0, 1.3, 1.0)


## A foul cloud that rolls out along the way and widens as it goes.
func _breath(from: Vector3, to: Vector3, lifted: float) -> void:
	const WISPS := 9
	const PUFFS := 14
	var time := _time(from, to, 13.0)
	for i in WISPS:
		var shade := randf_range(0.7, 1.1)
		_wisp(_drift(from, to, lifted, 0.75), Color(0.17 * shade, 0.17 * shade, 0.05 * shade, 0.60), randf_range(3.5, 5.5), 0.95, time * randf_range(0.8, 1.1), 1.3, 0.8)
	for i in PUFFS:
		var t := (i + 1.0) / PUFFS
		var beside := Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * 0.55 * t
		_puff(Effects.in_flight(from, to, lifted, t) + beside, Color(0.33, 0.33, 0.15, 0.14), 4, randf_range(0.8, 1.2) * (0.6 + t), 0.8, 1.3, -0.1)
		await get_tree().create_timer(time / PUFFS).timeout


## A way through the air for a wisp: it wanders off to one side, further as it
## goes, up to `spread` metres.
func _drift(from: Vector3, to: Vector3, lifted: float, spread: float) -> PackedVector3Array:
	const PARTS := 24
	var side := randf() * TAU
	var far := sqrt(randf()) * spread
	var bend := randf_range(-0.9, 0.9)
	var points := PackedVector3Array()
	for i in PARTS + 1:
		var t := float(i) / PARTS
		var way := _heading(from, to, lifted, t)
		var turn := side + bend * t
		var at := Effects.in_flight(from, to, lifted, t) + (way.x * cos(turn) + way.y * sin(turn)) * far * smoothstep(0.0, 0.8, t)
		at.y = maxf(at.y, _ground(at, 1.0).y + 0.15)
		points.append(at)
	return points


# --- Augur: a gust of wind, seen by what it carries ---

func _wind(from: Vector3, to: Vector3, lifted: float) -> void:
	const WISPS := 7
	const GUSTS := 6
	var time := _time(from, to, 22.0)
	for i in WISPS:
		_wisp(_drift(from, to, lifted, 1.1), Color(0.50, 0.51, 0.48, 0.30), randf_range(0.8, 1.8), 1.0, time * randf_range(0.75, 1.1), 0.5)
	# Dust, torn up off the ground all along its way.
	for i in 5:
		var low := _drift(from, to, lifted, 1.0)
		for k in low.size():
			low[k] = _ground(low[k], 1.0) + Vector3.UP * (0.15 + 0.10 * i)
		_wisp(low, Color(0.30, 0.25, 0.16, 0.50), randf_range(2.5, 4.5), 0.9, time * randf_range(0.8, 1.1), 0.8, 0.6)
	for i in GUSTS:
		var at := _ground(Effects.in_flight(from, to, lifted, (i + 0.5) / GUSTS), 1.0) + Vector3.UP * 0.3
		_scatter(at, _feather_mesh(), _leaf(), 12, 4.0, 1.3, 1.2, 2.5)
		await get_tree().create_timer(time / GUSTS).timeout


## The wind gathers round somebody and lifts what lies about them.
func whirl(feet: Vector3) -> void:
	const PARTS := 24
	for i in 5:
		var points := PackedVector3Array()
		var turn := TAU * i / 5.0
		for k in PARTS + 1:
			var t := float(k) / PARTS
			points.append(feet + Vector3(cos(turn + t * 7.0), 0, sin(turn + t * 7.0)) * lerpf(1.1, 0.55, t) + Vector3.UP * (0.15 + 2.0 * t))
		_wisp(points, Color(0.86, 0.91, 0.95, 0.55), randf_range(0.8, 1.6), 0.8, randf_range(0.45, 0.7), 0.6)
	_scatter(feet + Vector3.UP * 0.3, _feather_mesh(), _leaf(), 14, 3.0, 1.2, 1.3, 1.5)
	_scatter(feet + Vector3.UP * 1.2, _feather_mesh(), _down(), 14, 2.0, 1.0, 1.7, 0.6)
	await get_tree().create_timer(0.6).timeout


## The wind that carries somebody along a way through the air, and is seen behind
## them. `time` is how long they take.
func slipstream(way: PackedVector3Array, time: float) -> void:
	var whole := Paths.length_of(way)
	var parts := maxi(8, ceili(whole / 0.6))
	for i in 4:
		var turn := TAU * i / 4.0
		var points := PackedVector3Array()
		for k in parts + 1:
			var bend := turn + 2.5 * k / parts
			points.append(Paths.along(way, whole * k / parts) + Vector3(cos(bend) * 0.5, 0.9 + sin(bend) * 0.5, sin(bend) * 0.3))
		_wisp(points, Color(0.86, 0.91, 0.95, 0.5), randf_range(0.8, 1.6), 0.9, time * randf_range(1.02, 1.15), 0.8)
	_scatter(way[0] + Vector3.UP * 0.2, _feather_mesh(), _leaf(), 12, 3.5, 1.2, 1.2, 2.5)


func touch_down(feet: Vector3) -> void:
	_puff(feet + Vector3.UP * 0.15, Color(0.42, 0.37, 0.28, 0.35), 8, 0.7, 2.0, 0.6)
	_scatter(feet + Vector3.UP * 0.2, _feather_mesh(), _leaf(), 8, 2.5, 1.0, 0.9, 2.5)


## Dead leaves and grass.
static func _leaf() -> StandardMaterial3D:
	if "leaf" not in _materials:
		var leaf := StandardMaterial3D.new()
		leaf.albedo_color = Color(0.40, 0.33, 0.15)
		leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials["leaf"] = leaf
	return _materials["leaf"]


# --- Spirit magic: threads of something darker than smoke ---

## One that reaches out from somebody, closes round whoever it was meant for,
## and comes apart.
func _thread(from: Vector3, to: Vector3, lifted: float, hit: bool, colour: Color) -> void:
	const PARTS := 24
	var points := PackedVector3Array()
	for i in PARTS + 1:
		points.append(Effects.in_flight(from, to, lifted, float(i) / PARTS))
	await _wisp(points, colour, 2.3, 0.5, _time(from, to, 20.0), 0.9)
	if hit:
		dark_cloud(to, colour)


## Draws a line of smoke along some points and returns when it reaches the end.
## Then it comes apart. `torn` is how broken it is, from 0 to 1, and the colour's
## alpha how thick the smoke is. It can spread `room` metres to either side.
func _wisp(points: PackedVector3Array, colour: Color, wide: float, torn: float, time: float, fading: float, room := 0.34) -> void:
	var length := 0.0
	for i in points.size() - 1:
		length += points[i].distance_to(points[i + 1])
	var material := _material("bolt_smoke", true)
	material.set_shader_parameter("tint", Vector3(colour.r, colour.g, colour.b))
	material.set_shader_parameter("strength", colour.a)
	material.set_shader_parameter("thick", wide)
	material.set_shader_parameter("gaps", torn)
	const TIP := 0.9
	material.set_shader_parameter("room", room)
	material.set_shader_parameter("tip", TIP)
	material.set_shader_parameter("full", length + 0.2)
	material.set_shader_parameter("narrow", 1.0 if room > 0.7 else 0.0)
	material.set_shader_parameter("age", 0.1)
	var line := _rope(points, material)
	add_child(line)
	var tween := line.create_tween()
	tween.tween_method(func(head: float) -> void: material.set_shader_parameter("head", head), 0.0, length + TIP, time)
	await tween.finished
	var after := line.create_tween()
	after.tween_method(func(age: float) -> void: material.set_shader_parameter("age", age), 0.1, 1.0, fading)
	after.tween_callback(line.queue_free)


## Something unnatural gathers about somebody.
func dark_cloud(at: Vector3, colour: Color) -> void:
	for i in 3:
		_puff(at + Vector3.UP * (i - 0.6) * 0.4, Color(colour, 0.55), 6, 0.6, 0.4, 0.9 + i * 0.12, 0.9)


## The thread takes hold, and life runs back along it.
func _drain(from: Vector3, to: Vector3, lifted: float, hit: bool) -> void:
	await _thread(from, to, lifted, false, SPIRIT)
	if hit:
		blood(to)
		_thread(to, from, lifted, false, Color(0.20, 0.008, 0.012, 0.9))


## What a wound looks like.
func blood(at: Vector3) -> void:
	_scatter(at, fx.spark_mesh, _gore(), 22, 2.9, 0.075, 0.6, 9.0)


## Where a blow is turned aside: sparks if it was steel on steel, and splinters
## off anything of wood.
func clash(at: Vector3, sparks: bool) -> void:
	if not sparks:
		_scatter(at, _flint_mesh(), _splinter(), 16, 2.8, 0.20, 0.7, 9.0)
		return
	_scatter(at, fx.spark_mesh, _spark(), 26, 4.2, 0.045, 0.4, 9.0)
	var light := _light(fx, Color("ffb45a"), 2.0, 3.0)
	light.global_position = at
	light.create_tween().tween_property(light, "light_energy", 0.0, 0.2)
	fx._remove_later(light, 0.25)


static func _spark() -> StandardMaterial3D:
	if "spark" not in _materials:
		_materials["spark"] = Effects.glow(Color("ffc56b"), 5.0)
	return _materials["spark"]


static func _splinter() -> StandardMaterial3D:
	if "splinter" not in _materials:
		var splinter := StandardMaterial3D.new()
		splinter.albedo_color = Color("d8b27c")
		splinter.roughness = 0.8
		_materials["splinter"] = splinter
	return _materials["splinter"]


static func _gore() -> StandardMaterial3D:
	if "gore" not in _materials:
		var gore := StandardMaterial3D.new()
		gore.albedo_color = Color(0.30, 0.012, 0.012)
		gore.roughness = 0.25
		_materials["gore"] = gore
	return _materials["gore"]


## Shows one of each, so that nothing has to be prepared in the middle of a
## battle. Returns the materials to keep.
func rehearse(at: Vector3) -> Array[Material]:
	for kind: String in KINDS:
		loose(kind, at, at + Vector3(0.8, 0.2, 0.4), at + Vector3.DOWN, true)
	# What they throw off as they arrive would come too late to be made ready.
	_scatter(at, _feather_mesh(), _down(), 2, 1.0, 1.0, 0.5)
	_scatter(at, _flint_mesh(), _stone(), 2, 1.0, 0.1, 0.5)
	_scatter(at, fx.spark_mesh, _drop(), 2, 1.0, 0.04, 0.5)
	_scatter(at, fx.spark_mesh, _drop(true), 2, 1.0, 0.04, 0.5)
	_scatter(at, fx.spark_mesh, _gore(), 2, 1.0, 0.04, 0.5)
	_scatter(at, fx.spark_mesh, _spark(), 2, 1.0, 0.04, 0.5)
	_scatter(at, _flint_mesh(), _splinter(), 2, 1.0, 0.04, 0.5)
	_puff(at, Color(0.5, 0.5, 0.5, 0.3), 2, 0.5, 0.5, 0.5)
	var kept: Array[Material] = []
	kept.assign(_materials.values())
	return kept

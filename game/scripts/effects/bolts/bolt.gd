class_name Bolt
extends RefCounted
## What one kind of bolt looks like as it flies, and what the kinds have in common to
## draw it with. There is one of each, which remembers nothing between shots. To add a
## kind, extend this and name it in Bolts, in KINDS and in what draws each.

static var _flint: ArrayMesh
static var _feather: ArrayMesh

var bolts: Bolts
## Its name in Bolts.KINDS. Some classes draw more than one.
var kind := ""


func _init(all: Bolts, of_kind: String) -> void:
	bolts = all
	kind = of_kind


## Shows one in the air, and returns as it arrives. What is left of it fades by itself.
## `lifted` is how far it rises on the way: see Effects.lift. `way` is a way round
## whatever is between, or empty.
func loose(_from: Vector3, _to: Vector3, _feet: Vector3, _hit: bool, _lifted: float, _way: PackedVector3Array) -> void:
	pass


func flight_time(from: Vector3, to: Vector3, speed: float) -> float:
	return maxf(from.distance_to(to) / speed, 0.12)


## Which way something faces at a moment of its flight.
static func heading(from: Vector3, to: Vector3, lifted: float, t: float) -> Basis:
	var way := (to - from + Vector3.UP * lifted * 4.0 * (1.0 - 2.0 * t)).normalized()
	return Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.99 else Vector3.BACK)


func lamp(on: Node3D, colour: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = colour
	light.light_energy = energy
	light.omni_range = reach
	on.add_child(light)
	return light


## The ground or floor below a point, or a metre below if there is none. A point
## on a line that a rise comes up through can be underground itself, so for those
## it looks from `above` metres higher.
func ground(p: Vector3, above := 0.0) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * above, p + Vector3.DOWN * 14.0, 1)
	var hit := bolts.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.position if not hit.is_empty() else p + Vector3.DOWN


## Small things thrown off in all directions, which fall.
func scatter(at: Vector3, mesh: Mesh, material: Material, amount: int, speed: float, size: float, life: float, fall := 7.0) -> GPUParticles3D:
	const DWINDLING: Array[Vector2] = [Vector2(0, 1), Vector2(0.6, 0.9), Vector2(1, 0)]
	var moves := {"particle_flag_rotate_y": true, "angle_max": 360.0, "angular_velocity_min": -300.0, "angular_velocity_max": 300.0}
	return _throw(at, Particles.of(mesh, material, amount, life, moves.merged(_outwards(speed, size, fall)), DWINDLING))


## Soft puffs that spread and fade.
func puff(at: Vector3, colour: Color, amount: int, size: float, speed: float, life: float, lift := 0.4) -> void:
	const SWELLING: Array[Vector2] = [Vector2(0, 0.4), Vector2(0.6, 0.9), Vector2(1, 1)]
	const FADING: Array[Vector2] = [Vector2(0, 0), Vector2(0.2, 1), Vector2(1, 0)]
	var material := Matter.smoke()
	material.albedo_color = colour
	var moves := {"damping_min": speed, "damping_max": speed * 2.0, "angle_max": 360.0, "angular_velocity_min": -300.0, "angular_velocity_max": 300.0}
	_throw(at, Particles.of(QuadMesh.new(), material, amount, life, moves.merged(_outwards(speed, size, -lift)), SWELLING, FADING))


static func _outwards(speed: float, size: float, fall: float) -> Dictionary:
	var moves := {"emission_shape": ParticleProcessMaterial.EMISSION_SHAPE_SPHERE, "emission_sphere_radius": 0.14, "spread": 85.0, "gravity": Vector3.DOWN * fall}
	return moves.merged(Particles.speeds(speed * 0.35, speed)).merged(Particles.sizes_between(size * 0.5, size))


func _throw(at: Vector3, particles: GPUParticles3D) -> GPUParticles3D:
	Particles.at_once(particles, 0.95)
	bolts.fx.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	bolts.fx.remove_later(particles, particles.lifetime + 0.3)
	return particles


func tongue(length: float, witch := false) -> MeshInstance3D:
	var flame := MeshInstance3D.new()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const PARTS := 12
	for i in PARTS:
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			tool.set_uv(Vector2((i + c.x) / PARTS, c.y))
			tool.add_vertex(Vector3(c.y - 0.5, 0, (i + c.x) / PARTS))
	flame.mesh = tool.commit()
	flame.material_override = Matter.shaded("bolt_fire")
	flame.custom_aabb = AABB(Vector3.ZERO, Vector3.ZERO).grow(length + 1.0)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.set_instance_shader_parameter("seed", randf())
	flame.set_instance_shader_parameter("witch", float(witch))
	return flame


## A thin line drawn out behind something fast, along +z.
func streak(colour: Color, length: float, width: float) -> MeshInstance3D:
	var line := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(1, 1)
	quad.center_offset = Vector3(0, 0, 0.5)
	line.mesh = quad
	line.material_override = Matter.shaded("bolt_streak")
	line.set_instance_shader_parameter("tint", colour)
	line.set_instance_shader_parameter("width", width)
	line.set_instance_shader_parameter("reach", length)
	line.custom_aabb = AABB(Vector3.ZERO, Vector3.ZERO).grow(length + 0.5)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return line


## A ribbon along some points, for shaders that turn it to the camera. UV.x is
## the distance along it, UV.y which side, and the normal the way it runs.
static func ribbon(points: PackedVector3Array, material: ShaderMaterial) -> MeshInstance3D:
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


## Draws a line of smoke along some points and returns when it reaches the end.
## Then it comes apart. `torn` is how broken it is, from 0 to 1, and the colour's
## alpha how thick the smoke is. It can spread `room` metres to either side.
func wisp(points: PackedVector3Array, colour: Color, wide: float, torn: float, time: float, fading: float, room := 0.34) -> void:
	var length := 0.0
	for i in points.size() - 1:
		length += points[i].distance_to(points[i + 1])
	var material := Matter.shaded("bolt_smoke", true)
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
	var line := ribbon(points, material)
	bolts.add_child(line)
	var tween := line.create_tween()
	tween.tween_method(func(head: float) -> void: material.set_shader_parameter("head", head), 0.0, length + TIP, time)
	await tween.finished
	var after := line.create_tween()
	after.tween_method(func(age: float) -> void: material.set_shader_parameter("age", age), 0.1, 1.0, fading)
	after.tween_callback(line.queue_free)


## A way through the air for a wisp: it wanders off to one side, further as it
## goes, up to `spread` metres.
func drift(from: Vector3, to: Vector3, lifted: float, spread: float) -> PackedVector3Array:
	const PARTS := 24
	var side := randf() * TAU
	var far := sqrt(randf()) * spread
	var bend := randf_range(-0.9, 0.9)
	var points := PackedVector3Array()
	for i in PARTS + 1:
		var t := float(i) / PARTS
		var way := heading(from, to, lifted, t)
		var turn := side + bend * t
		var at := Effects.in_flight(from, to, lifted, t) + (way.x * cos(turn) + way.y * sin(turn)) * far * smoothstep(0.0, 0.8, t)
		at.y = maxf(at.y, ground(at, 1.0).y + 0.15)
		points.append(at)
	return points


## Where a shot that has missed ends up, and what it strikes there, if anything.
func beyond(from: Vector3, way: Vector3) -> Dictionary:
	var end := from + way * 10.0 + Vector3.DOWN * 5.0
	var hit := bolts.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from - way * 0.2, end, 1))
	return hit if hit else {"position": end}


## A leaf-shaped arrowhead of chipped stone, pointing along -z.
static func flint_mesh() -> ArrayMesh:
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


## A single feather, slightly curved.
static func feather_mesh() -> ArrayMesh:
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

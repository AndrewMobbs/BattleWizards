class_name Effects
extends Node3D
## Spell visuals. None of this affects the rules.

## Materials held so the engine doesn't discard what it prepared for them.
var kept_ready: Array[Material] = []

var bolts := Bolts.new(self)
var fire := FireView.new(self)
var rubble := Rubble.new(self)
var skies := Skies.new(self)

var spark_mesh := SphereMesh.new()


func _init() -> void:
	spark_mesh.radius = 0.5
	spark_mesh.height = 1.0
	spark_mesh.radial_segments = 8
	spark_mesh.rings = 4
	add_child(bolts)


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
	ball.material_override = Matter.glow(colour)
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
	const DWINDLING: Array[Vector2] = [Vector2(0, 1), Vector2(1, 0)]
	var moves := {"spread": 100.0, "gravity": Vector3(0, -2.0, 0), "damping_min": speed * 0.8, "damping_max": speed * 1.4}
	moves.merge(Particles.speeds(speed * 0.3, speed))
	moves.merge(Particles.sizes_between(size * 0.4, size))
	var particles := Particles.of(spark_mesh, Matter.glow(colour, 2.0), amount, life, moves, DWINDLING)
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	Particles.at_once(particles, 0.95)
	add_child(particles)
	particles.global_position = at
	particles.emitting = true
	remove_later(particles, life + 0.5)


## Things carried up by a fire: small bright embers, or soft smoke that grows.
func rising(points: PackedVector3Array, amount: int, life: float, size: float, speed: float, material: Material, swells: bool) -> GPUParticles3D:
	const DWINDLING: Array[Vector2] = [Vector2(0, 1), Vector2(1, 0)]
	const SWELLING: Array[Vector2] = [Vector2(0, 0.35), Vector2(1, 1)]
	const FADING: Array[Vector2] = [Vector2(0, 0), Vector2(0.3, 1), Vector2(1, 0)]
	const SOLID: Array[Vector2] = []
	var middle := (points[0] + points[points.size() - 1]) / 2.0
	var along := points[points.size() - 1] - points[0]
	var moves := Particles.in_box(Vector3(maxf(along.length() / 2.0, 0.1), 0.2, 0.15))
	moves.merge({"spread": 16.0, "gravity": Vector3(0.25, 0.3, 0.1), "turbulence_enabled": true, "turbulence_noise_strength": 0.8, "turbulence_influence_min": 0.05, "turbulence_influence_max": 0.15})
	moves.merge(Particles.speeds(speed * 0.6, speed * 1.3))
	moves.merge(Particles.sizes_between(size * 0.6, size * 1.3))
	var mesh: Mesh = QuadMesh.new() if swells else spark_mesh
	var particles := Particles.of(mesh, material, amount, life, moves, SWELLING if swells else DWINDLING, FADING if swells else SOLID)
	Particles.already_going(particles)
	particles.visibility_aabb = AABB(Vector3.ZERO, Vector3.ZERO).grow(7.0)
	particles.position = middle + Vector3.UP * (1.7 if swells else 0.5)
	if Vector2(along.x, along.z).length() > 0.01:
		particles.rotation.y = -atan2(along.z, along.x)
	return particles


## Burnt ground. The map remembers where it is: see Fires.scorch.
func scorch(at: Vector3, radius: float, strength := 1.0) -> void:
	var decal := Decal.new()
	decal.texture_albedo = Matter.soft_spot(Color(0.03, 0.02, 0.02, 0.9))
	decal.albedo_mix = strength
	decal.size = Vector3(radius * 1.8, 2.0, radius * 1.8)
	add_child(decal)
	decal.global_position = at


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
	ring.material_override = Matter.plain(Color(0.65, 0.95, 0.4, 0.8))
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


## Shows one of everything, and returns the materials to keep.
func rehearse(at: Vector3) -> Array[Material]:
	projectile(at, at + Vector3.UP, Color.WHITE, 0.3, 10.0)
	explosion(at, 3.0)
	panic(at, 3.0)
	floating_text(at, "-0123456789", Color.WHITE)
	add_child(fire.flames(PackedVector3Array([at, at + Vector3.RIGHT])))
	add_child(skies.fog(at, 2.0))
	add_child(skies.storm(at, 2.0))
	add_child(skies.smoke_bank(at, 2.0))
	fire.steam(at, 1.0)
	add_child(BurningView.example(at))
	skies.lightning(at)
	add_child(skies.birds(at, 2.0))
	add_child(Reeds.at(PackedVector3Array([at])))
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


func remove_later(node: Node, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(node.queue_free)

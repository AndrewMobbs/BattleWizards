class_name Particles
extends RefCounted
## Makes every cloud of particles in the game, so that how one is put together is
## said once. Whoever wants some says only how they differ.


## `moves` sets variables of a ParticleProcessMaterial. `sizes` are the points of a
## curve of how large each is, from the start of its life at 0 to the end at 1, and
## `shows` the same for how solid it is. Nobody sees them until they are given a place.
static func of(mesh: Mesh, material: Material, amount: int, life: float, moves: Dictionary, sizes: Array[Vector2] = [], shows: Array[Vector2] = []) -> GPUParticles3D:
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3.UP
	for what: String in moves:
		process.set(what, moves[what])
	if not sizes.is_empty():
		var over_life := CurveTexture.new()
		over_life.curve = Curve.new()
		for point in sizes:
			over_life.curve.add_point(point)
		process.scale_curve = over_life
	if not shows.is_empty():
		var fade := GradientTexture1D.new()
		fade.gradient = Gradient.new()
		fade.gradient.offsets = PackedFloat32Array(shows.map(func(point: Vector2) -> float: return point.x))
		fade.gradient.colors = PackedColorArray(shows.map(func(point: Vector2) -> Color: return Color(1, 1, 1, point.y)))
		process.color_ramp = fade
	var particles := GPUParticles3D.new()
	particles.process_material = process
	particles.draw_pass_1 = mesh
	particles.material_override = material
	particles.amount = amount
	particles.lifetime = life
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return particles


## Lets them all go at one moment, or nearly, and only once.
static func at_once(particles: GPUParticles3D, suddenness: float) -> void:
	particles.one_shot = true
	particles.preprocess = 0.0
	particles.explosiveness = suddenness


## Has it look as if it had been going for a while.
static func already_going(particles: GPUParticles3D) -> void:
	particles.preprocess = particles.lifetime


## How fast they set out, in metres a second.
static func speeds(least: float, most: float) -> Dictionary:
	return {"initial_velocity_min": least, "initial_velocity_max": most}


static func sizes_between(least: float, most: float) -> Dictionary:
	return {"scale_min": least, "scale_max": most}


## Where they start, in a box of this size either way.
static func in_box(extents: Vector3) -> Dictionary:
	return {"emission_shape": ParticleProcessMaterial.EMISSION_SHAPE_BOX, "emission_box_extents": extents}

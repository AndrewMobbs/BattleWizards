class_name BurningView
extends Node3D
## How a building or a piece of scenery looks while it burns: tongues of flame
## all over the parts that are alight, embers, a column of dark smoke, and light
## that flickers. Each of the first three is drawn in one go, however large
## the fire is.

## Flames on each part, for every square metre of its face.
const FLAMES := 1.5
const MOST_FLAMES := 420
const MOST_SMOKE := 44
const MOST_LIGHTS := 3
## Lights for all the fires together. More would run into each other, and each one
## makes every wall and stone near it slower to draw.
const MOST_LIGHTS_OF_ALL := 6
## How high the smoke rises, in metres.
const COLUMN := 9.0

var _flames := MultiMeshInstance3D.new()
var _smoke := MultiMeshInstance3D.new()
var _embers: GPUParticles3D
var _lights: Array[OmniLight3D] = []
## The parts that are drawn now, so that nothing is done again for the same ones.
var _shown: Array[Vector3] = []
## How many lights there are in every fire.
static var _lit := 0
var _is_out := false
var _began := 0.0


func _init() -> void:
	_set_up(_flames, preload("res://shaders/fire_tongue.gdshader"), Vector2(0, 0.5))
	(_flames.material_override as ShaderMaterial).set_shader_parameter("turbulence", Matter.eddies())
	_set_up(_smoke, preload("res://shaders/smoke_column.gdshader"), Vector2.ZERO)
	(_smoke.material_override as ShaderMaterial).set_shader_parameter("tall", COLUMN)


func _set_up(node: MultiMeshInstance3D, shader: Shader, middle: Vector2) -> void:
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(middle.x, middle.y, 0)
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.use_custom_data = true
	node.multimesh.mesh = quad
	node.material_override = ShaderMaterial.new()
	node.material_override.shader = shader
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Has these parts burn, and no others. Flames on a part that was already alight
## stay where they were.
func show_parts(parts: Array[Kindling.Part]) -> void:
	var places: Array[Vector3] = []
	for part in parts:
		places.append(part.middle)
	if _is_out or places == _shown:
		return
	_shown = places
	visible = not parts.is_empty()
	if parts.is_empty():
		return
	var flames: Array[Transform3D] = []
	var bounds := AABB(places[0], Vector3.ZERO)
	var random := RandomNumberGenerator.new()
	for part in parts:
		random.seed = part.piece.index * 7919
		_cover(part, random, flames)
		bounds = bounds.expand(part.middle)
	bounds = bounds.grow(2.0)
	# A great fire has fewer flames for its size, but still some on every part.
	var step := maxf(1.0, float(flames.size()) / MOST_FLAMES)
	var count := int(flames.size() / step)
	_flames.multimesh.instance_count = count
	for i in count:
		var at := flames[int(i * step)]
		_flames.multimesh.set_instance_transform(i, at)
		_flames.multimesh.set_instance_custom_data(i, Color(fposmod(at.origin.x * 3.7 + at.origin.z * 5.3 + at.origin.y, 1.0), 0, 0))
	_flames.custom_aabb = bounds.grow(1.5)
	random.seed = 11
	var puffs := clampi(parts.size() * 3, 10, MOST_SMOKE)
	_smoke.multimesh.instance_count = puffs
	for i in puffs:
		var from: Vector3 = places[(i * 7) % places.size()] + Vector3(random.randf_range(-0.7, 0.7), 0.6, random.randf_range(-0.7, 0.7))
		_smoke.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * random.randf_range(1.5, 2.3) * (1.0 + minf(parts.size(), 40.0) / 45.0)), from))
		_smoke.multimesh.set_instance_custom_data(i, Color((i + random.randf()) / puffs, 0, 0))
	_smoke.custom_aabb = bounds.expand(bounds.end + Vector3(COLUMN * 0.6, COLUMN, COLUMN * 0.3)).grow(3.0)
	_light(places)
	_scatter_embers(bounds)


## Flames over both faces of a wall, on top of a roof or a floor, and all round
## anything else.
func _cover(part: Kindling.Part, random: RandomNumberGenerator, flames: Array[Transform3D]) -> void:
	var extent := part.box.size
	var flat := extent.y < minf(extent.x, extent.z)
	var area := extent.x * extent.z if flat else maxf(extent.x, extent.z) * extent.y
	var there := part.piece.global_transform
	for i in clampi(roundi(area * FLAMES), 4, 12):
		var share := Vector3(random.randf(), random.randf(), random.randf())
		if flat:
			share.y = 1.0
		elif extent.z < extent.x * 0.4:
			share.z = float(i % 2)
		elif extent.x < extent.z * 0.4:
			share.x = float(i % 2)
		else:
			# Something as deep as it is wide burns on top and round the sides.
			var turn := random.randf() * TAU
			share.x = 0.5 + cos(turn) * 0.5
			share.z = 0.5 + sin(turn) * 0.5
		var size := random.randf_range(0.75, 1.65)
		flames.append(Transform3D(Basis.from_scale(Vector3(size * 0.72, size, size)), there * (part.box.position + extent * share) + Vector3.DOWN * 0.12))


func _light(places: Array[Vector3]) -> void:
	var wanted := clampi(ceili(places.size() / 8.0), 1, MOST_LIGHTS)
	while _lights.size() < wanted and _lit < MOST_LIGHTS_OF_ALL:
		_lit += 1
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.55, 0.22)
		light.omni_range = 9.0
		add_child(light)
		_lights.append(light)
	for i in _lights.size():
		# In front of whatever burns there, or it would only light the inside of it.
		_lights[i].position = places[(i * places.size()) / _lights.size()] + Vector3(0, 0.9, 0)


func _scatter_embers(bounds: AABB) -> void:
	if _embers:
		_embers.queue_free()
	var spark := SphereMesh.new()
	spark.radius = 0.5
	spark.height = 1.0
	spark.radial_segments = 6
	spark.rings = 3
	var moves := Particles.in_box((bounds.size / 2.0 - Vector3.ONE * 1.5).max(Vector3.ONE * 0.3))
	moves.merge({"spread": 25.0, "gravity": Vector3(0.5, 0.7, 0.2), "turbulence_enabled": true, "turbulence_noise_strength": 1.2})
	moves.merge(Particles.speeds(0.8, 2.6))
	moves.merge(Particles.sizes_between(0.02, 0.055))
	_embers = Particles.of(spark, Matter.glow(Color(1.0, 0.28, 0.04), 3.0), clampi(_shown.size() * 6, 20, 140), 2.6, moves)
	_embers.position = bounds.get_center()
	_embers.visibility_aabb = AABB(-bounds.size / 2.0, bounds.size).grow(6.0)
	add_child(_embers)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_lit -= _lights.size()


func _process(delta: float) -> void:
	_began += delta
	for i in _lights.size():
		var flicker := 0.75 + 0.25 * sin(_began * 11.0 + i * 2.1) * sin(_began * 7.3 + i) + 0.12 * sin(_began * 23.0 + i * 4.0)
		_lights[i].light_energy = 3.2 * flicker * (0.0 if _is_out else 1.0)


## The flames go at once, and the smoke soon after.
func die_down() -> void:
	_is_out = true
	if not is_inside_tree():
		queue_free()
		return
	if _embers:
		_embers.emitting = false
	var tween := create_tween().set_parallel()
	tween.tween_method(func(share: float) -> void: _flames.material_override.set_shader_parameter("strength", share), 1.0, 0.0, 0.6)
	tween.tween_method(func(share: float) -> void: _smoke.material_override.set_shader_parameter("density", share), 1.0, 0.0, 3.5)
	tween.chain().tween_callback(queue_free)


## A small one, for getting the graphics driver ready.
static func example(at: Vector3) -> BurningView:
	var made := BurningView.new()
	var part := Kindling.Part.new()
	part.piece = Piece.new()
	part.box = AABB(Vector3.ZERO, Vector3.ONE)
	part.middle = at
	made.add_child(part.piece)
	part.piece.transform.origin = at
	made.ready.connect(func() -> void: made.show_parts([part] as Array[Kindling.Part]))
	return made

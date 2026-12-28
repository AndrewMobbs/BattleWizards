class_name FalconBolt
extends Bolt
## The Augur's: a pale falcon that climbs, folds its wings and stoops, or finds a way
## round to someone out of sight. See Flight.


func loose(from: Vector3, to: Vector3, _feet: Vector3, hit: bool, _lifted: float, way: PackedVector3Array) -> void:
	var bird := MeshInstance3D.new()
	bird.mesh = Crow.shape()
	bird.material_override = Matter.shaded("bolt_falcon")
	bird.custom_aabb = AABB(Vector3.ZERO, Vector3.ZERO).grow(3.0)
	bird.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolts.add_child(bird)
	var distance := from.distance_to(to)
	var straight := (to - from).normalized()
	# As high as there is room for: indoors it has to stay low.
	var middle := from.lerp(to, 0.42)
	var climb := clampf(distance * 0.24, 0.5, 3.4)
	var above := bolts.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(middle, middle + Vector3.UP * (climb + 0.5), 1))
	if not above.is_empty():
		climb = maxf(0.0, above.position.y - middle.y - 0.5)
	var peak := middle + Vector3.UP * climb
	var where := func(t: float) -> Vector3:
		# Through the peak, and then nearly straight down the last of it.
		var a := from.lerp(from + Vector3.UP * climb * 0.9 + straight * distance * 0.12, t)
		var b: Vector3 = (peak + Vector3.UP * climb * 0.35).lerp(to, t)
		return a.lerp(b, t)
	var whole := Paths.length_of(way)
	if not way.is_empty():
		where = func(t: float) -> Vector3: return Paths.along(way, t * whole)
	var trails := _trails()
	var fly := func(t: float) -> void:
		var at: Vector3 = where.call(t)
		var ahead: Vector3 = where.call(minf(t + 0.02, 1.02)) - where.call(t - 0.02)
		if ahead.is_zero_approx():
			ahead = to - from
		var facing := Basis.looking_at(ahead, Vector3.UP if absf(ahead.normalized().y) < 0.98 else Vector3.BACK)
		bird.global_transform = Transform3D(facing * Basis.from_scale(Vector3.ONE * 1.35), at)
		bird.set_instance_shader_parameter("fold", smoothstep(0.38, 0.66, t) if way.is_empty() else smoothstep(0.70, 0.85, t))
		bird.set_instance_shader_parameter("show", smoothstep(0.0, 0.12, t))
		for i in 3:
			trails[i].global_transform = Transform3D(facing, at + facing.x * (i - 1) * 0.30 * (1.0 - 0.7 * t))
			trails[i].set_instance_shader_parameter("reach", 0.2 + 2.6 * smoothstep(0.35, 0.9, t))
	fly.call(0.0)
	var tween := bird.create_tween()
	var time := flight_time(from, to, 17.0) + 0.15 if way.is_empty() else clampf(whole / 17.0, 0.6, 2.4)
	tween.tween_method(fly, 0.0, 1.0, time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	await tween.finished
	for trail in trails:
		trail.queue_free()
	bird.queue_free()
	scatter(to, feather_mesh(), Matter.of("down"), 16 if hit else 9, 2.4, 1.0, 1.7, 1.3)
	puff(to, Color(0.85, 0.92, 1.0, 0.28), 5, 0.7, 1.6, 0.45)


## One behind the body, and a fainter one from each wing.
func _trails() -> Array[MeshInstance3D]:
	var trails: Array[MeshInstance3D] = []
	for i in 3:
		var trail := streak(Color(0.86, 0.93, 1.0, 0.40 if i == 1 else 0.22), 2.6, 0.05 if i == 1 else 0.03)
		bolts.add_child(trail)
		trails.append(trail)
	return trails

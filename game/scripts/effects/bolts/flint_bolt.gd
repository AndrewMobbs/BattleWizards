class_name FlintBolt
extends Bolt
## The Druid's: elf-shot, old flints that get up off the ground and fly.


func loose(_from: Vector3, to: Vector3, feet: Vector3, hit: bool, lifted: float, _way: PackedVector3Array) -> void:
	const COUNT := 6
	var way := (to - feet) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.01 else Vector3.FORWARD
	var beside := way.cross(Vector3.UP)
	puff(feet + way * 0.6 + Vector3.UP * 0.1, Color(0.42, 0.36, 0.27, 0.45), 6, 0.7, 0.7, 0.8)
	var first: Tween
	for i in COUNT:
		var stone := MeshInstance3D.new()
		stone.mesh = flint_mesh()
		stone.material_override = Matter.of("stone")
		stone.scale = Vector3.ONE * randf_range(0.28, 0.40)
		bolts.add_child(stone)
		var trail := streak(Color(0.84, 0.86, 0.74, 0.32), 1.7, 0.06)
		bolts.add_child(trail)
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
			var aimed := heading(high, goal, lifted, t)
			stone.global_transform = Transform3D(aimed * Basis(Vector3.BACK, t * spin) * Basis.from_scale(stone.scale), at)
			trail.visible = t > 0.03
			trail.global_transform = Transform3D(aimed, at)
			trail.set_instance_shader_parameter("reach", minf(1.5, high.distance_to(at))), 0.0, 1.0, flight_time(high, goal, 27.0))
		tween.tween_callback(func() -> void:
			trail.queue_free()
			scatter(goal, flint_mesh(), Matter.of("stone"), 5, 2.6, 0.10, 0.55, 10.0))
		tween.tween_callback(stone.queue_free)
		if i == 0:
			first = tween
	await first.finished
	puff(to, Color(0.50, 0.46, 0.38, 0.35), 4, 0.5, 0.6, 0.6)

class_name BulletBolt
extends Bolt
## What guns shoot: a flash, a great bank of powder smoke, and a line of it that hangs
## in the air for a moment. A bullet is too fast to see, so the line shows who shot at
## whom.


func loose(from: Vector3, to: Vector3, _feet: Vector3, hit: bool, lifted: float, _way: PackedVector3Array) -> void:
	var way := from.direction_to(to)
	var end := to
	if not hit:
		end = beyond(to, way)["position"]
	var flash := tongue(0.8)
	bolts.add_child(flash)
	# The tip of the strip is in front, so it is drawn out from there.
	flash.global_transform = Transform3D(heading(from, to, 0.0, 0.0), from + way * 0.7)
	flash.set_instance_shader_parameter("reach", 0.8)
	var light := lamp(flash, Color(1.0, 0.72, 0.38), 3.5, 5.0)
	var out := flash.create_tween()
	out.tween_method(func(left: float) -> void: flash.set_instance_shader_parameter("fade", left), 1.0, 0.0, 0.14)
	out.parallel().tween_property(light, "light_energy", 0.0, 0.14)
	out.tween_callback(flash.queue_free)
	for i in 3:
		puff(from + way * (0.25 + i * 0.45), Color(0.66, 0.64, 0.60, 0.42), 9 - i * 2, 1.0 + i * 0.15, 0.9, 2.2 + i * 0.3, 0.25)
	var points := PackedVector3Array()
	const PARTS := 24
	for i in PARTS + 1:
		points.append(Effects.in_flight(from, end, lifted, float(i) / PARTS))
	var material := Matter.shaded("bolt_smoke", true)
	var line := ribbon(points, material)
	bolts.add_child(line)
	var length := from.distance_to(end)
	var tween := line.create_tween()
	var reach := func(head: float) -> void: material.set_shader_parameter("head", head)
	tween.tween_method(reach, 0.0, length, maxf(length / 110.0, 0.06))
	tween.tween_method(func(age: float) -> void: material.set_shader_parameter("age", age), 0.0, 1.0, 1.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(line.queue_free)
	await bolts.get_tree().create_timer(maxf(from.distance_to(to) / 110.0, 0.06)).timeout
	if not hit:
		puff(end, Color(0.45, 0.39, 0.30, 0.5), 6, 0.55, 1.1, 0.8)

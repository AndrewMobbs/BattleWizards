class_name FireBolt
extends Bolt
## The Magus's: a ragged tongue of flame, which clings to whoever it hits. The Foe's
## pupils throw a cold green one.


func loose(from: Vector3, to: Vector3, _feet: Vector3, hit: bool, lifted: float, _way: PackedVector3Array) -> void:
	var witch := kind == "witch"
	const LENGTH := 2.1
	var spark := Color(0.10, 0.62, 0.16) if witch else Color(1.0, 0.33, 0.045)
	var flame := tongue(LENGTH, witch)
	bolts.add_child(flame)
	var light := lamp(flame, DarkSchool.WITCHLIGHT if witch else Color(1.0, 0.55, 0.22), 1.6 if witch else 2.2, 6.0)
	var embers := bolts.fx.rising(PackedVector3Array([Vector3.ZERO, Vector3.ZERO]), 26, 0.7, 0.045, 0.7, Matter.glow(spark, 1.5 if witch else 3.0), false)
	embers.position = Vector3.ZERO
	embers.preprocess = 0.0
	flame.add_child(embers)
	var distance := from.distance_to(to)
	var fly := func(share: float) -> void:
		flame.global_transform = Transform3D(heading(from, to, lifted, share), Effects.in_flight(from, to, lifted, share))
		flame.set_instance_shader_parameter("reach", clampf(distance * share, 0.25, LENGTH))
	fly.call(0.0)
	var flight := bolts.create_tween()
	flight.tween_method(fly, 0.0, 1.0, flight_time(from, to, 21.0))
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
	scatter(to, bolts.fx.spark_mesh, Matter.glow(spark, 1.5 if witch else 3.0), 22, 3.6, 0.05, 0.6)
	puff(to + Vector3.UP * 0.3, Color(0.20, 0.17, 0.15, 0.35), 5, 0.8, 0.5, 1.1, 1.2)
	if hit:
		_cling(to, witch)


## A few licks that run up somebody's clothes and go out.
func _cling(at: Vector3, witch := false) -> void:
	for i in 5:
		var lick := tongue(1.0, witch)
		bolts.add_child(lick)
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

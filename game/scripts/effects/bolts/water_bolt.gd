class_name WaterBolt
extends Bolt
## The Sea Witch's: a lash of brine, which soaks the ground where it falls. The
## lindworm spits its venom in the same way.


func loose(from: Vector3, to: Vector3, _feet: Vector3, hit: bool, lifted: float, _way: PackedVector3Array) -> void:
	var venom := kind == "venom"
	var arc := maxf(0.10 * from.distance_to(to) + 0.15, lifted)
	var points := PackedVector3Array()
	const PARTS := 40
	for i in PARTS + 1:
		var t := float(i) / PARTS
		points.append(Effects.in_flight(from, to, arc, t))
	var material := Matter.shaded("bolt_water", true)
	if venom:
		material.set_shader_parameter("deep", Vector3(0.10, 0.13, 0.015))
		material.set_shader_parameter("foam_colour", Vector3(0.46, 0.50, 0.17))
	var rope := ribbon(points, material)
	bolts.add_child(rope)
	var length := 0.0
	for i in PARTS:
		length += points[i].distance_to(points[i + 1])
	var trailing := minf(length, 5.0)
	var tween := rope.create_tween()
	tween.tween_method(func(head: float) -> void:
		material.set_shader_parameter("head", head)
		material.set_shader_parameter("tail", head - trailing), 0.0, length, flight_time(from, to, 20.0))
	await tween.finished
	var after := rope.create_tween()
	after.tween_method(func(tail: float) -> void: material.set_shader_parameter("tail", tail), length - trailing, length + 0.3, 0.24)
	after.tween_callback(rope.queue_free)
	scatter(to, bolts.fx.spark_mesh, Matter.of("venom" if venom else "brine"), 90, 4.6 if hit else 3.2, 0.038, 0.75, 9.8)
	if venom:
		# It smokes where it lands.
		puff(to, Color(0.36, 0.38, 0.16, 0.40), 9, 0.8, 0.5, 1.5, 0.8)
	else:
		puff(to, Color(0.78, 0.84, 0.85, 0.40), 7, 0.75, 1.3, 0.55, -0.6)
	var wet := Decal.new()
	wet.texture_albedo = Matter.soft_spot(Color(0.07, 0.08, 0.01, 0.85) if venom else Color(0.03, 0.045, 0.05, 0.75))
	wet.size = Vector3(1.9, 1.2, 1.9)
	bolts.fx.add_child(wet)
	wet.global_position = ground(to)
	wet.albedo_mix = 0.0
	var drying := wet.create_tween()
	drying.tween_property(wet, "albedo_mix", 0.8, 0.35)
	drying.tween_property(wet, "albedo_mix", 0.0, 9.0).set_delay(4.0)
	drying.tween_callback(wet.queue_free)

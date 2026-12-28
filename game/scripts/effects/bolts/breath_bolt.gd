class_name BreathBolt
extends Bolt
## A foul cloud that rolls out along the way and widens as it goes.


func loose(from: Vector3, to: Vector3, _feet: Vector3, _hit: bool, lifted: float, _way: PackedVector3Array) -> void:
	const WISPS := 9
	const PUFFS := 14
	var time := flight_time(from, to, 13.0)
	for i in WISPS:
		var shade := randf_range(0.7, 1.1)
		wisp(drift(from, to, lifted, 0.75), Color(0.17 * shade, 0.17 * shade, 0.05 * shade, 0.60), randf_range(3.5, 5.5), 0.95, time * randf_range(0.8, 1.1), 1.3, 0.8)
	for i in PUFFS:
		var t := (i + 1.0) / PUFFS
		var beside := Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * 0.55 * t
		puff(Effects.in_flight(from, to, lifted, t) + beside, Color(0.33, 0.33, 0.15, 0.14), 4, randf_range(0.8, 1.2) * (0.6 + t), 0.8, 1.3, -0.1)
		await bolts.get_tree().create_timer(time / PUFFS).timeout

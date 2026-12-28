class_name WindBolt
extends Bolt
## A gust of wind, seen by what it carries, and the winds that carry people.


func loose(from: Vector3, to: Vector3, _feet: Vector3, _hit: bool, lifted: float, _way: PackedVector3Array) -> void:
	const WISPS := 7
	const GUSTS := 6
	var time := flight_time(from, to, 22.0)
	for i in WISPS:
		wisp(drift(from, to, lifted, 1.1), Color(0.50, 0.51, 0.48, 0.30), randf_range(0.8, 1.8), 1.0, time * randf_range(0.75, 1.1), 0.5)
	# Dust, torn up off the ground all along its way.
	for i in 5:
		var low := drift(from, to, lifted, 1.0)
		for k in low.size():
			low[k] = ground(low[k], 1.0) + Vector3.UP * (0.15 + 0.10 * i)
		wisp(low, Color(0.30, 0.25, 0.16, 0.50), randf_range(2.5, 4.5), 0.9, time * randf_range(0.8, 1.1), 0.8, 0.6)
	for i in GUSTS:
		var at := ground(Effects.in_flight(from, to, lifted, (i + 0.5) / GUSTS), 1.0) + Vector3.UP * 0.3
		scatter(at, feather_mesh(), Matter.of("leaf"), 12, 4.0, 1.3, 1.2, 2.5)
		await bolts.get_tree().create_timer(time / GUSTS).timeout


## The wind gathers round somebody and lifts what lies about them.
func whirl(feet: Vector3) -> void:
	const PARTS := 24
	for i in 5:
		var points := PackedVector3Array()
		var turn := TAU * i / 5.0
		for k in PARTS + 1:
			var t := float(k) / PARTS
			points.append(feet + Vector3(cos(turn + t * 7.0), 0, sin(turn + t * 7.0)) * lerpf(1.1, 0.55, t) + Vector3.UP * (0.15 + 2.0 * t))
		wisp(points, Color(0.86, 0.91, 0.95, 0.55), randf_range(0.8, 1.6), 0.8, randf_range(0.45, 0.7), 0.6)
	scatter(feet + Vector3.UP * 0.3, feather_mesh(), Matter.of("leaf"), 14, 3.0, 1.2, 1.3, 1.5)
	scatter(feet + Vector3.UP * 1.2, feather_mesh(), Matter.of("down"), 14, 2.0, 1.0, 1.7, 0.6)
	await bolts.get_tree().create_timer(0.6).timeout


## The wind that carries somebody along a way through the air, and is seen behind
## them. `time` is how long they take.
func slipstream(way: PackedVector3Array, time: float) -> void:
	var whole := Paths.length_of(way)
	var parts := maxi(8, ceili(whole / 0.6))
	for i in 4:
		var turn := TAU * i / 4.0
		var points := PackedVector3Array()
		for k in parts + 1:
			var bend := turn + 2.5 * k / parts
			points.append(Paths.along(way, whole * k / parts) + Vector3(cos(bend) * 0.5, 0.9 + sin(bend) * 0.5, sin(bend) * 0.3))
		wisp(points, Color(0.86, 0.91, 0.95, 0.5), randf_range(0.8, 1.6), 0.9, time * randf_range(1.02, 1.15), 0.8)
	scatter(way[0] + Vector3.UP * 0.2, feather_mesh(), Matter.of("leaf"), 12, 3.5, 1.2, 1.2, 2.5)


func touch_down(feet: Vector3) -> void:
	puff(feet + Vector3.UP * 0.15, Color(0.42, 0.37, 0.28, 0.35), 8, 0.7, 2.0, 0.6)
	scatter(feet + Vector3.UP * 0.2, feather_mesh(), Matter.of("leaf"), 8, 2.5, 1.0, 0.9, 2.5)

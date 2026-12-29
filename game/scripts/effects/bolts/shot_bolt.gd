class_name ShotBolt
extends BulletBolt
## A stone ball from a bombard: the flash and smoke of a gun, but far more of it, and a
## ball that is slow enough to see.


func loose(from: Vector3, to: Vector3, feet: Vector3, _hit: bool, lifted: float, way: PackedVector3Array) -> void:
	const SPEED := 55.0
	var out := from.direction_to(to)
	for i in 4:
		puff(from + out * (0.4 + i * 0.8), Color(0.62, 0.60, 0.56, 0.5), 14, 2.4 + i * 0.4, 1.6, 3.4, 0.35)
	var ball := MeshInstance3D.new()
	ball.mesh = Masonry.shape("bombard shot", func(m: Masonry) -> void: m.ball(Vector3.ZERO, 0.24, Color(0.55, 0.53, 0.5)))
	ball.material_override = Masonry.material("scenery")
	bolts.add_child(ball)
	var fly := func(t: float) -> void: ball.global_position = Effects.in_flight(from, to, lifted, t)
	fly.call(0.0)
	var flight := bolts.create_tween()
	flight.tween_method(fly, 0.0, 1.0, flight_time(from, to, SPEED))
	super(from, to, feet, true, lifted, way)
	await flight.finished
	ball.queue_free()

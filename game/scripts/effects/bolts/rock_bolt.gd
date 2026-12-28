class_name RockBolt
extends Bolt
## A lump of the hillside, turning over as it comes. Trolls throw them.


func loose(from: Vector3, to: Vector3, _feet: Vector3, hit: bool, lifted: float, _way: PackedVector3Array) -> void:
	const SPEED := 15.0
	var end := to
	if not hit:
		end = beyond(to, from.direction_to(to))["position"]
	var rock := MeshInstance3D.new()
	rock.mesh = Masonry.shape("hurled rock", func(m: Masonry) -> void: m.boulder(Vector3(0.62, 0.52, 0.56), Vector3.ZERO, Masonry.ROCK))
	rock.material_override = Masonry.material("scenery")
	bolts.add_child(rock)
	var arc := maxf(from.distance_to(end) * 0.09, lifted)
	var axis := (from.direction_to(end).cross(Vector3.UP) + Vector3(0.1, 0.2, 0.1)).normalized()
	var fly := func(t: float) -> void:
		rock.global_transform = Transform3D(Basis(axis, -t * 7.0), Effects.in_flight(from, end, arc, t))
	fly.call(0.0)
	var flight := bolts.create_tween()
	flight.tween_method(fly, 0.0, 1.0, flight_time(from, end, SPEED))
	await flight.finished
	rock.queue_free()
	scatter(end, flint_mesh(), Matter.of("stone"), 16, 3.4, 0.24, 0.9, 9.8)
	puff(end, Color(0.50, 0.46, 0.39, 0.5), 9, 1.0, 1.3, 1.0)

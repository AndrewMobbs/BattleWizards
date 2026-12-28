class_name ArrowBolt
extends Bolt
## What bows shoot. The arrows that miss are left standing about.

static var _shaft: ArrayMesh


## It drops a little on the way, and if it misses it goes on until it sticks in
## something.
func loose(from: Vector3, to: Vector3, _feet: Vector3, hit: bool, lifted: float, _way: PackedVector3Array) -> void:
	const SPEED := 24.0
	var arc := maxf(from.distance_to(to) * 0.02, lifted)
	var arrow := MeshInstance3D.new()
	arrow.mesh = _arrow_mesh()
	arrow.material_override = Matter.of("wood")
	bolts.add_child(arrow)
	var wake := streak(Color(0.88, 0.88, 0.84, 0.5), 3.0, 0.065)
	bolts.add_child(wake)
	var spin := func(way: Basis, t: float) -> Basis: return way * Basis(Vector3.BACK, t * 9.0)
	var fly := func(t: float) -> void:
		var at := Effects.in_flight(from, to, arc, t)
		var way := heading(from, to, arc, t)
		arrow.global_transform = Transform3D(spin.call(way, t), at)
		wake.global_transform = Transform3D(way, at + way.z * 0.7)
		wake.set_instance_shader_parameter("reach", clampf(from.distance_to(at) - 0.7, 0.05, 3.0))
	fly.call(0.0)
	var flight := bolts.create_tween()
	flight.tween_method(fly, 0.0, 1.0, flight_time(from, to, SPEED))
	await flight.finished
	if hit:
		arrow.queue_free()
		wake.queue_free()
		return
	var way := heading(from, to, arc, 1.0)
	var strikes := beyond(to, -way.z)
	var end: Vector3 = strikes["position"]
	var facing := Basis.looking_at(end - to) if end.distance_to(to) > 0.3 and absf((end - to).normalized().y) < 0.99 else way
	var on := bolts.create_tween()
	on.tween_method(func(t: float) -> void:
		arrow.global_transform = Transform3D(spin.call(facing, t), to.lerp(end, t))
		wake.global_transform = Transform3D(facing, arrow.global_position + facing.z * 0.7), 0.0, 1.0, end.distance_to(to) / SPEED)
	on.tween_callback(func() -> void:
		wake.queue_free()
		_come_to_rest(arrow, strikes.get("collider"), end))


## Wood and earth hold an arrow. Stone breaks it.
func _come_to_rest(arrow: MeshInstance3D, struck: Object, at: Vector3) -> void:
	var piece := struck as Piece
	if struck == null or (piece and piece.is_stone()):
		if piece:
			puff(at, Color(0.55, 0.52, 0.46, 0.35), 3, 0.3, 0.5, 0.5)
		arrow.queue_free()
		return
	puff(at, Color(0.42, 0.36, 0.27, 0.35), 3, 0.3, 0.4, 0.5)
	arrow.global_position = at - arrow.global_basis.z * 0.12
	# It goes with whatever it stands in, if that is destroyed.
	bolts.leave(arrow, piece if piece else bolts.fx as Node3D)


## An arrow pointing along -z, with its tip at the middle. It is a little thicker
## than a real one, or nobody could see it from above.
static func _arrow_mesh() -> ArrayMesh:
	if _shaft:
		return _shaft
	const LENGTH := 0.95
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var face := func(corners: Array[Vector3], colour: Color) -> void:
		var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
		for corner in corners:
			tool.set_color(colour)
			tool.set_normal(normal)
			tool.add_vertex(corner)
	var tube := func(front: float, back: float, thin: float, thick: float, colour: Color) -> void:
		for s in 6:
			var a := Vector3(cos(s * TAU / 6), sin(s * TAU / 6), 0)
			var b := Vector3(cos((s + 1) * TAU / 6), sin((s + 1) * TAU / 6), 0)
			var here := Vector3(0, 0, front)
			var there := Vector3(0, 0, back)
			face.call([here + a * thin, there + a * thick, there + b * thick] as Array[Vector3], colour)
			face.call([here + a * thin, there + b * thick, here + b * thin] as Array[Vector3], colour)
	tube.call(0.0, 0.10, 0.0, 0.024, Color("6f7276"))
	tube.call(0.10, LENGTH, 0.013, 0.013, Color("a98a5c"))
	# Three goose feathers.
	for s in 3:
		var out := Vector3(cos(s * TAU / 3 + 0.5), sin(s * TAU / 3 + 0.5), 0)
		var white := Color("e9e4d6") if s else Color("8f8878")
		var front := Vector3(0, 0, LENGTH - 0.27)
		var top := out * 0.062 + Vector3(0, 0, LENGTH - 0.10)
		var tail := out * 0.062 + Vector3(0, 0, LENGTH + 0.02)
		var end := Vector3(0, 0, LENGTH - 0.02)
		face.call([front, top, end] as Array[Vector3], white)
		face.call([top, tail, end] as Array[Vector3], white)
	_shaft = tool.commit()
	return _shaft

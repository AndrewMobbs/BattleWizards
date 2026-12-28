class_name SpiritBolt
extends Bolt
## Spirit magic: a thread of something darker than smoke. It reaches out from somebody
## and closes round whoever it was meant for. When it drains them, life runs back along
## it.


func loose(from: Vector3, to: Vector3, _feet: Vector3, hit: bool, lifted: float, _way: PackedVector3Array) -> void:
	await _thread(from, to, lifted, Bolts.SPIRIT)
	if not hit:
		return
	if kind == "drain":
		bolts.blood(to)
		_thread(to, from, lifted, Color(0.20, 0.008, 0.012, 0.9))
	else:
		bolts.dark_cloud(to, Bolts.SPIRIT)


func _thread(from: Vector3, to: Vector3, lifted: float, colour: Color) -> void:
	const PARTS := 24
	var points := PackedVector3Array()
	for i in PARTS + 1:
		points.append(Effects.in_flight(from, to, lifted, float(i) / PARTS))
	await wisp(points, colour, 2.3, 0.5, flight_time(from, to, 20.0), 0.9)

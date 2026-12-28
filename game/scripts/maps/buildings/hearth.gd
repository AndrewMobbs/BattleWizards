class_name Hearth
extends RefCounted
## The open fireplace at the foot of a house's chimney.

## How far it stands out from the wall, and its width.
const SIZE := Vector2(0.44, 1.66)


## An open fireplace with an oak beam across it, and the breast above. The wall
## it stands against is half a metre from the middle of the stack.
static func draw(m: Masonry, inwards: float, layer: int) -> void:
	const OPENING := Vector2(1.10, 1.20)
	var soot := Color(0.13, 0.11, 0.10)
	var part := func(from: float, to: float, low: float, high: float, wide: float, z: float, made: int, tint := Color.WHITE) -> void:
		m.box(Vector3(to - from, high - low, wide), Vector3(inwards * (from + to) / 2, (low + high) / 2, z), made, tint)
	var front := 0.64 + SIZE.x
	var jamb := (SIZE.y - OPENING.x) / 2
	for side: float in [-1.0, 1.0]:
		var z := side * (OPENING.x + jamb) / 2
		part.call(0.60, front, 0.0, OPENING.y, jamb, z, layer)
		part.call(0.66, front - 0.03, 0.0, OPENING.y, 0.02, side * (OPENING.x / 2 - 0.01), layer, soot)
	part.call(0.60, 0.68, 0.0, OPENING.y, OPENING.x, 0.0, layer, soot)
	part.call(0.66, front - 0.03, OPENING.y - 0.02, OPENING.y, OPENING.x, 0.0, layer, soot)
	m.beam(Vector3(inwards * (front - 0.09), OPENING.y + 0.12, -SIZE.y / 2 - 0.04), Vector3(inwards * (front - 0.09), OPENING.y + 0.12, SIZE.y / 2 + 0.04), 0.24, 0.26, Masonry.OAK, Vector3.UP)
	part.call(0.60, front - 0.06, OPENING.y, Building.WALL, SIZE.y - 0.16, 0.0, layer)
	# A stone to keep the embers off the floor, ash, and logs on a pair of irons.
	part.call(0.62, front + 0.42, 0.0, 0.05, SIZE.y, 0.0, Masonry.FLAGS)
	part.call(0.70, front - 0.06, 0.05, 0.08, 0.80, 0.0, Masonry.EARTH, Color(0.42, 0.40, 0.38))
	var middle := inwards * (0.66 + front) / 2
	for z: float in [-0.25, 0.25]:
		m.beam(Vector3(inwards * 0.72, 0.15, z), Vector3(inwards * (front + 0.02), 0.15, z), 0.035, 0.035, Masonry.OAK, Vector3.UP)
		m.beam(Vector3(inwards * front, 0.05, z), Vector3(inwards * front, 0.42, z), 0.035, 0.035, Masonry.OAK)
	for log: Vector3 in [Vector3(-0.08, 0.22, 0.02), Vector3(0.08, 0.22, -0.03), Vector3(0.0, 0.33, 0.01)]:
		m.limb(Vector3(middle + log.x, log.y, -0.40 + log.z), Vector3(middle + log.x + 0.03, log.y, 0.40 + log.z), 0.065, 0.055, 7, Masonry.BARK, Color(0.55, 0.5, 0.46))

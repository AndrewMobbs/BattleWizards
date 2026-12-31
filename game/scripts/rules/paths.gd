class_name Paths
extends RefCounted
## Sums about points and the ways between them, which anything may use.

## How much of a way is averaged to round off a corner, in metres.
const TURN := 0.9


## Metres from one point to another on the map, however far one is above the other.
static func across(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Metres from a point to the nearest part of a way, as seen from above.
static func metres_from(at: Vector2, way: PackedVector2Array) -> float:
	var nearest := INF
	for i in range(1, way.size()):
		nearest = minf(nearest, Geometry2D.get_closest_point_to_segment(at, way[i - 1], way[i]).distance_to(at))
	return nearest


## The same to a straight stretch that reaches `reach` to either side of its middle.
static func from_stretch(p: Vector3, middle: Vector3, reach: Vector3) -> float:
	var at := Vector2(p.x - middle.x, p.z - middle.z)
	var half := Vector2(reach.x, reach.z)
	return at.distance_to(Geometry2D.get_closest_point_to_segment(at, -half, half))


static func length_of(way: PackedVector3Array) -> float:
	var total := 0.0
	for i in range(1, way.size()):
		total += way[i].distance_to(way[i - 1])
	return total


## The point that many metres along the way, with the corners rounded off.
static func along(way: PackedVector3Array, metres: float) -> Vector3:
	var whole := length_of(way)
	# Less near either end, so that it begins and ends where it should.
	var turn := minf(TURN, minf(metres, whole - metres))
	var sum := Vector3.ZERO
	for i in 5:
		sum += _at(way, metres + turn * (i - 2) / 2.0)
	return sum / 5.0


static func _at(way: PackedVector3Array, metres: float) -> Vector3:
	for i in range(1, way.size()):
		var leg := way[i - 1].distance_to(way[i])
		if metres <= leg and leg > 0.0:
			return way[i - 1].lerp(way[i], maxf(metres, 0.0) / leg)
		metres -= leg
	return way[-1]

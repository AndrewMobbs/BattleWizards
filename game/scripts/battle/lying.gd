class_name Lying
extends RefCounted
## Works out how a body comes to rest on stairs, slopes and ledges. The fall in
## every model is made for level ground, so the body is then leaned to match
## what is under it, and turned if there is a wall or a drop in the way.

## Steeper than anyone can stand on, so whatever rises or falls faster than
## this from the middle of the body is a wall or a drop, and not a slope.
const STEEPEST := 1.0
const LEEWAY := 0.2
## The turns that a body may take to find room, the least first.
const TURNS: Array[float] = [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, PI / 2, -PI / 2]

## How far the body turns about its middle, in radians.
var turn := 0.0
## How it leans after that, and how far it is lifted.
var lean := Transform3D()

## Parts of the body that have nothing to lie on, or a wall in the way.
var _astray := 0


## `at` is where the body lies and which way it faced, without any lean. `shape`
## is the ground that it covers, as x and z from there.
static func find(space: PhysicsDirectSpaceState3D, at: Transform3D, shape: Rect2) -> Lying:
	var best: Lying
	for angle in TURNS:
		var way := Lying.new()
		way.turn = angle
		way._fit(space, at.rotated_local(Vector3.UP, angle), shape)
		if best == null or way._astray < best._astray:
			best = way
		if best._astray == 0:
			break
	return best


## Finds the plane that lies nearest to the ground under every part.
func _fit(space: PhysicsDirectSpaceState3D, at: Transform3D, shape: Rect2) -> void:
	# The sums for a least squares fit of height = a * x + b * z + c. The first
	# ones keep it level when there is too little to go by.
	var sums := Basis.from_scale(Vector3(0.05, 0.05, 0.05))
	var totals := Vector3.ZERO
	for i in 3:
		for j in 5:
			var spot := shape.position + shape.size * Vector2(i / 2.0, j / 4.0)
			var height := _height(space, at, spot)
			if is_nan(height):
				_astray += 1
				continue
			var row := Vector3(spot.x, spot.y, 1.0)
			sums.x += row * row.x
			sums.y += row * row.y
			sums.z += row * row.z
			totals += row * height
	var plane := sums.inverse() * totals
	lean = Transform3D(Basis(Quaternion(Vector3.UP, Vector3(-plane.x, 1.0, -plane.y).normalized())), Vector3.UP * plane.z)


## How far the ground at a spot is above the middle of the body, or NAN if the
## body can't lie there.
func _height(space: PhysicsDirectSpaceState3D, at: Transform3D, spot: Vector2) -> float:
	var over := at * Vector3(spot.x, 0, spot.y)
	var most := Vector3.UP * (spot.length() * STEEPEST + LEEWAY)
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(over + most, over - most, 1))
	if ground.is_empty():
		return NAN
	var above := Vector3.UP * LEEWAY
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(at.origin + above, ground.position + above, 1)).is_empty():
		return NAN
	return ground.position.y - at.origin.y

class_name Ribbon
extends RefCounted
## Makes the flat shapes that are drawn on the ground.


## A strip from one point to another, as two triangles.
static func strip(a: Vector3, b: Vector3, half_width: float) -> PackedVector3Array:
	var side := (b - a).cross(Vector3.UP).normalized() * half_width
	return PackedVector3Array([a - side, a + side, b + side, a - side, b + side, b - side])


## A mesh of triangles, with a colour for each corner if there are any.
static func mesh(vertices: PackedVector3Array, colours := PackedColorArray()) -> ArrayMesh:
	var made := ArrayMesh.new()
	if vertices.is_empty():
		return made
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	if not colours.is_empty():
		arrays[Mesh.ARRAY_COLOR] = colours
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made

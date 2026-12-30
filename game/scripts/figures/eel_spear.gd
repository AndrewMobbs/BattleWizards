class_name EelSpear
extends RefCounted
## A spear for catching eels alive, after one of the 15th century in the London
## Museum (84.143). Seven flat blades fan out from a socket, with a band riveted
## across them. The eel is held between the blades and not run through.

const IRON := Color("63605c")
const WORN := Color("7d7b77")
const POLE := Color("7a6a52")
## Where the mouth of the socket is. Any higher, and her portrait would cut the head off.
const FOOT := 0.56
## Half the width of a blade, and how thick the iron is.
const WIDE := 0.0165
const THICK := 0.006
## For the middle blade and then those on each side: how far out its point is, how
## high that is, and how far out it is where it meets the band. All above the foot.
const BLADES := [[0.0, 0.387, 0.0], [0.041, 0.404, 0.035], [0.083, 0.402, 0.070], [0.125, 0.391, 0.102]]
## Where the band crosses, and the lowest point of each pair's arms.
const BAND := 0.240
const ARMS := [0.198, 0.170, 0.140]


static func build() -> Node3D:
	var spear := Node3D.new()
	_round(spear, -0.95, FOOT + 0.02, 0.016, 0.016, POLE)
	_round(spear, FOOT, FOOT + 0.13, 0.021, 0.013, IRON)
	_plate(spear, [Vector2(-0.012, 0.12), Vector2(0.012, 0.12), Vector2(0.012, 0.25), Vector2(-0.012, 0.25)], THICK * 1.8, IRON)
	_plate(spear, [Vector2(-0.119, BAND - 0.014), Vector2(0.119, BAND - 0.014), Vector2(0.123, BAND + 0.014), Vector2(-0.123, BAND + 0.014)], THICK * 2.2, IRON)
	for side: float in [-1.0, 1.0]:
		for i in range(0 if side > 0.0 else 1, BLADES.size()):
			var blade: Array = BLADES[i]
			var point := Vector2(blade[0] * side, blade[1])
			var root := Vector2(blade[2] * side, BAND)
			var across := (point - root).normalized().orthogonal() * WIDE
			var shoulder := point.lerp(root, 0.17)
			_plate(spear, [root + across * 0.85, shoulder + across, point, shoulder - across, root - across * 0.85], THICK, WORN)
			_rivet(spear, root)
		for i in ARMS.size():
			_arm(spear, side * BLADES[i + 1][2], ARMS[i])
	for height: float in ARMS:
		_rivet(spear, Vector2(0, height))
	return spear


## From the band down and round into the socket.
static func _arm(spear: Node3D, out: float, low: float) -> void:
	var outer: Array[Vector2] = []
	var inner: Array[Vector2] = []
	for i in 7:
		var turn := i / 6.0 * PI / 2.0
		var away := Vector2(cos(turn) * signf(out), -sin(turn))
		var middle := Vector2(out * cos(turn), BAND - (BAND - low) * sin(turn))
		outer.append(middle + away * 0.012)
		inner.push_front(middle - away * 0.012)
	_plate(spear, outer + inner, THICK, IRON)


static func _rivet(spear: Node3D, at: Vector2) -> void:
	var head := SphereMesh.new()
	head.radius = 0.0055
	head.height = 0.009
	head.radial_segments = 8
	head.rings = 3
	for face: float in [-1.0, 1.0]:
		_add(spear, head, WORN).position = Vector3(at.x, FOOT + at.y, face * THICK * 1.1)


static func _round(spear: Node3D, from: float, to: float, thick: float, thin: float, colour: Color) -> void:
	var rod := CylinderMesh.new()
	rod.bottom_radius = thick
	rod.top_radius = thin
	rod.height = to - from
	rod.radial_segments = 10
	rod.rings = 1
	_add(spear, rod, colour, colour == IRON).position.y = (from + to) / 2.0


## A flat piece of iron cut to an outline.
static func _plate(spear: Node3D, outline: Array[Vector2], thick: float, colour: Color) -> void:
	# Seen from the front, Godot's faces go round clockwise.
	if not Geometry2D.is_polygon_clockwise(PackedVector2Array(outline)):
		outline = outline.duplicate()
		outline.reverse()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corner := func(at: Vector2, face: float, normal: Vector3) -> void:
		tool.set_normal(normal)
		tool.add_vertex(Vector3(at.x, at.y, face * thick / 2.0))
	var cut := Geometry2D.triangulate_polygon(PackedVector2Array(outline))
	for i in range(0, cut.size(), 3):
		var three: Array[Vector2] = [outline[cut[i]], outline[cut[i + 1]], outline[cut[i + 2]]]
		if (three[1] - three[0]).cross(three[2] - three[0]) > 0.0:
			three.reverse()
		for k in 3:
			corner.call(three[k], 1.0, Vector3.BACK)
		for k in 3:
			corner.call(three[2 - k], -1.0, Vector3.FORWARD)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var out := Vector3(a.y - b.y, b.x - a.x, 0).normalized()
		for step: Array in [[a, 1.0], [a, -1.0], [b, -1.0], [a, 1.0], [b, -1.0], [b, 1.0]]:
			corner.call(step[0], step[1], out)
	tool.index()
	_add(spear, tool.commit(), colour).position.y = FOOT


static func _add(spear: Node3D, mesh: Mesh, colour: Color, metal := true) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	# Read when Armoury joins the parts into one mesh.
	part.set_meta("paint", Color(colour, 1.0 if metal else 0.0))
	spear.add_child(part)
	return part

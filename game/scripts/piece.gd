class_name Piece
extends StaticBody3D
## One part of the scenery: a wall section, floor tile, roof tile, tree or
## crate. Building pieces have a level, so upper floors can be hidden.

const OUTSIDE := -1

var hp := 30
var level := OUTSIDE
## The piece this one stands on. It falls if that piece is destroyed.
var support: Piece
var hidden_by_cutaway := false


func _init() -> void:
	collision_layer = 1
	collision_mask = 0


func add_box(size: Vector3, at: Vector3, material: Material, tilt := 0.0) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = _box(size)
	mesh.material_override = material
	mesh.position = at
	mesh.rotation.z = tilt
	add_child(mesh)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	shape.rotation.z = tilt
	add_child(shape)


## Decoration with no collision.
func add_mesh(mesh: Mesh, at: Vector3, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	add_child(node)


func set_cutaway(hide_piece: bool) -> void:
	hidden_by_cutaway = hide_piece
	visible = not hide_piece


## Boxes of the same size share a mesh, which lets the renderer batch them.
static var _boxes := {}


static func _box(size: Vector3) -> BoxMesh:
	if not _boxes.has(size):
		var mesh := BoxMesh.new()
		mesh.size = size
		_boxes[size] = mesh
	return _boxes[size]

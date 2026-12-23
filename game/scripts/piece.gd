class_name Piece
extends StaticBody3D
## One part of the scenery: a wall section, floor tile, part of the roof, tree
## or stone. Building pieces have a level, so upper floors can be hidden.

const OUTSIDE := -1

var hp := 30
var level := OUTSIDE
## The piece this one stands on. It falls if that piece is destroyed.
var support: Piece
var hidden_by_cutaway := false


func _init() -> void:
	collision_layer = 1
	collision_mask = 0


## Part of what stops people, arrows and spells. Not visible by itself.
func add_block(size: Vector3, at: Vector3, tilt := 0.0) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	shape.rotation.z = tilt
	add_child(shape)


## What the piece looks like. Meshes come from Masonry and are shared.
func add_look(mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	add_child(node)
	return node


func set_cutaway(hide_piece: bool) -> void:
	hidden_by_cutaway = hide_piece
	visible = not hide_piece


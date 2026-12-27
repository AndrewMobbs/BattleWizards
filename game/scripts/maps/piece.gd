class_name Piece
extends StaticBody3D
## One part of the scenery: a wall section, floor tile, part of the roof, tree
## or stone. Building pieces have a level, so upper floors can be hidden.

const OUTSIDE := -1
## Blows nearer to each other than this, in metres, leave one mark.
const SAME_MARK := 1.2
## How many marks the masonry shader can draw.
const MOST_MARKS := 2

var hp := 30
## Its health when undamaged.
var whole := 30
## Where it has been struck, if it still stands.
var blows: Array[Vector3] = []
## Whether it is of stone, for those that aren't part of a building.
var stone := false
var unbreakable := false
## Whether it is always back by the next visit, because there is no other way in.
var kept_up := false
## Its number on the map, which is the same whenever the map is built.
var index := -1
## What is left where it stood: rubble, stones, a stump, or nothing.
var remains := ""
## What people call it when they say where someone is, if it's worth a mention.
var called := ""
var level := OUTSIDE
var building: Building
## The piece this one stands on. It falls if that piece is destroyed.
var support: Piece
var hidden_by_cutaway := false
## The way that an outside wall faces, or nothing for anything else.
var outwards := Vector3.ZERO
## Bits of other pieces lying on this one.
var rubble: Array[MeshInstance3D] = []
## Everything solid in the piece is within this distance of its origin.
var reach := 0.0

var _only_shadow := false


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
	reach = maxf(reach, at.length() + size.length() / 2.0)


## The same for an upright drum, such as a length of a round tower.
func add_drum(radius: float, tall: float, at: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var drum := CylinderShape3D.new()
	drum.radius = radius
	drum.height = tall
	shape.shape = drum
	shape.position = at
	add_child(shape)
	reach = maxf(reach, at.length() + Vector2(radius, tall / 2.0).length())


## Whether it is made of stone or brick, for the most part, and can be broken.
func is_stone() -> bool:
	if unbreakable:
		return false
	return building.is_stone(level) if building else stone or remains == "stones"


## Whether Break stone can bring it down: anything of stone, and the walls of a
## house whatever they are made of.
func can_crack() -> bool:
	return is_stone() or not unbreakable and outwards != Vector3.ZERO


## For what no spell can harm, such as the ground floor of a house.
func make_unbreakable() -> void:
	unbreakable = true
	hp = 100000


## What the piece looks like. Meshes come from Masonry and are shared.
func add_look(mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	add_child(node)
	return node


## Marks where it has been struck. Blows close together deepen the same mark.
func strike(at: Vector3) -> void:
	if blows.all(func(blow: Vector3) -> bool: return blow.distance_to(at) > SAME_MARK):
		blows.append(at)
		if blows.size() > MOST_MARKS:
			blows.pop_front()
	show_damage()


## Cracks spread over stone as it weakens, from wherever it was struck.
func show_damage() -> void:
	if not is_stone():
		return
	var weak := clampf(1.0 - float(hp) / whole, 0.0, 1.0)
	for child in get_children():
		if child is MeshInstance3D and child not in rubble:
			for i in blows.size():
				var at := blows[i]
				child.set_instance_shader_parameter("struck" if i == 0 else "struck_too", Vector4(at.x, at.y, at.z, weak))


## Takes in a bit of rubble that lands here, so it's hidden whenever this is.
func hold(chunk: MeshInstance3D) -> void:
	chunk.reparent(self)
	chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if _only_shadow \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	rubble.append(chunk)


## A piece hidden only because it blocks the camera still casts its shadow, so
## that the light does not change as the camera turns.
func set_cutaway(hide_piece: bool, keep_shadow := false) -> void:
	var only_shadow := hide_piece and keep_shadow
	if hide_piece == hidden_by_cutaway and only_shadow == _only_shadow:
		return
	hidden_by_cutaway = hide_piece
	_only_shadow = only_shadow
	visible = keep_shadow or not hide_piece
	var shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if only_shadow \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for child in get_children():
		if child is GeometryInstance3D and child.cast_shadow != shadow:
			child.cast_shadow = shadow


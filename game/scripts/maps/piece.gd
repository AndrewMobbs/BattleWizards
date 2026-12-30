class_name Piece
extends StaticBody3D
## One part of the scenery: a wall section, floor tile, part of the roof, tree
## or stone. Building pieces have a level, so upper floors can be hidden.

const OUTSIDE := -1
## Blows nearer to each other than this, in metres, leave one mark.
const SAME_MARK := 1.2
## How many marks the masonry shader can draw.
const MOST_MARKS := 2
## How much of a wall that is cut away still stands, from its floor.
const STUMP := 0.45
## In place of that height for what leaves no stump.
const ALL_CUT := -1000.0
## How thick the lines of its outline are, in metres.
const LINE := 0.04

var hp := 30
## Its health when undamaged.
var whole := 30
## Where it has been struck, if it still stands.
var blows: Array[Vector3] = []
## Whether it is of stone, for those that aren't part of a building.
var stone := false
var unbreakable := false
## How well it burns, for a part of a building. See Kindling for the rest.
var tinder := Elements.Tinder.NONE
## What a firebolt meets there, if it burns at all.
var surface := Elements.Surface.PLANKS
## How much of it is burnt black, from 0 to 1.
var charred := 0.0
## Whether it is always back by the next visit, because there is no other way in.
var kept_up := false
## Its number on the map, in the order that they are made.
var index := -1
## What it is called in saved games. See PieceNames.
var id := ""
## What is left where it stood: rubble, stones, a stump, or nothing.
var remains := ""
## Called when it is destroyed, and again on later visits while it is missing.
var when_lost := Callable()
## What people call it when they say where someone is, if it's worth a mention.
var called := ""
var level := OUTSIDE
var building: Building
## The piece this one stands on. It falls if that piece is destroyed.
var support: Piece
var hidden_by_cutaway := false
## How many times any piece has been cut away or put back, so that others can tell
## whether they must look again.
static var cutaways := 0
## The way that an outside wall faces, or nothing for anything else.
var outwards := Vector3.ZERO
## Whether it is a floor, stair or furnishing, which leaves no trace when hidden.
var indoors := false
## Pairs of points: the edges drawn in outline while it is cut away.
var edges := PackedVector3Array()
## The same for a door or window, which only shows if it leaves a stump.
var opening := PackedVector3Array()
## Where it is solid at the height of its stump, seen from above.
var section: Array[Rect2] = []
## Bits of other pieces lying on this one. A floor under a fallen house can have a
## thousand, so they are kept in a way that is quick to look through.
var rubble: Dictionary[MeshInstance3D, bool] = {}
## Everything solid in the piece is within this distance of its origin.
var reach := 0.0

var _keeps_shadow := false
var _stump := false
var _outline: MeshInstance3D


func _init() -> void:
	collision_layer = 1
	collision_mask = 0


func burns_as(how_well: Elements.Tinder, made_of: Elements.Surface) -> void:
	tinder = how_well
	surface = made_of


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


## Blackens it, and has it glow if it is still on fire.
func burn(black: float, alight: bool) -> void:
	charred = maxf(charred, black)
	for child in get_children():
		if child is MeshInstance3D and child not in rubble:
			child.set_instance_shader_parameter("burnt", Vector2(charred, float(alight)))


## Takes in a bit of rubble that lands here, so it's hidden whenever this is.
func hold(chunk: MeshInstance3D) -> void:
	chunk.reparent(self)
	rubble[chunk] = true
	if hidden_by_cutaway:
		_cut(chunk)


## Hides it, so that whoever is behind can be seen. Walls and roofs are still
## hinted at, and a wall can leave a stump to show where it stands. A piece hidden
## only because it blocks the camera still casts its shadow, so that the light
## does not change as the camera turns.
func set_cutaway(hide_piece: bool, keep_shadow := false, stump := false) -> void:
	keep_shadow = keep_shadow and hide_piece
	stump = stump and hide_piece
	if hide_piece == hidden_by_cutaway and keep_shadow == _keeps_shadow and stump == _stump:
		return
	hidden_by_cutaway = hide_piece
	cutaways += 1
	_keeps_shadow = keep_shadow
	_stump = stump
	visible = not hide_piece or keep_shadow or not indoors
	for child in get_children():
		if child is GeometryInstance3D and child != _outline:
			_cut(child)
	_draw_outline()


func _cut(look: GeometryInstance3D) -> void:
	var whole_look := Masonry.material("scenery")
	var cut_look := Masonry.material("scenery_cut")
	if look.material_override == cut_look:
		look.material_override = whole_look
	look.visible = true
	look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if not hidden_by_cutaway:
		return
	if indoors or look in rubble or look.material_override != whole_look:
		look.visible = _keeps_shadow
		look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		return
	look.material_override = cut_look
	look.set_instance_shader_parameter("cut_at", global_position.y + STUMP if _stump else ALL_CUT)
	if not _keeps_shadow:
		look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _draw_outline() -> void:
	if _outline:
		_outline.free()
		_outline = null
	if not hidden_by_cutaway or edges.is_empty():
		return
	var lines := edges + opening if _stump else edges
	var tops: Array[Rect2] = []
	if _stump:
		tops = section
	var mesh := Masonry.shape("outline %s %s" % [lines, tops], func(m: Masonry) -> void:
		for i in range(0, lines.size(), 2):
			var facing := Vector3.UP if absf(lines[i].z - lines[i + 1].z) > 0.1 else Vector3.BACK
			m.beam(lines[i], lines[i + 1], LINE, LINE, Masonry.OAK, facing)
		for top in tops:
			var uvs: Array[Vector2] = [top.position, Vector2(top.end.x, top.position.y), top.end, Vector2(top.position.x, top.end.y)]
			var corners: Array[Vector3] = []
			for at in uvs:
				corners.append(Vector3(at.x, STUMP, at.y))
			m.face(corners, uvs, Vector3.UP, Masonry.ASHLAR))
	_outline = add_look(mesh, Masonry.material("cut_outline"))
	_outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## How far a point is from the nearest solid part of it.
func gap_to(p: Vector3) -> float:
	var local := global_transform.affine_inverse() * p
	var nearest := INF
	for child in get_children():
		var shape := child as CollisionShape3D
		if shape:
			var q := shape.transform.affine_inverse() * local
			var drum := shape.shape as CylinderShape3D
			if drum:
				var beyond := Vector2(Vector2(q.x, q.z).length() - drum.radius, absf(q.y) - drum.height / 2.0)
				nearest = minf(nearest, beyond.max(Vector2.ZERO).length())
				continue
			var half: Vector3 = (shape.shape as BoxShape3D).size / 2.0
			nearest = minf(nearest, q.distance_to(q.clamp(-half, half)))
	return nearest

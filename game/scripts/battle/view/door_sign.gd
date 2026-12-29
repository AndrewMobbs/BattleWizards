class_name DoorSign
extends Label3D
## What hangs over each door of a place that the player holds: whether it is shut,
## and how much of it is left. It can be clicked in place of the door, which is
## nearly always out of sight behind the gatehouse that it belongs to.

## Room round the words that still counts as clicking on them, in pixels.
const ROOM := 10.0

var door: Door


func _init(over: Door) -> void:
	door = over
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	position.y = door.tall + 0.4
	font = Fonts.roman
	font_size = 46
	outline_size = 14
	fixed_size = true
	pixel_size = 0.0004
	no_depth_test = true
	modulate = Color("f0d9a0")


func _process(_delta: float) -> void:
	text = "%s: %s" % [door.called.capitalize(), "open" if door.is_open else "shut"] + ("\n%d/%d" % [door.hp, door.whole] if door.hp < door.whole else "")


func is_at(screen: Vector2) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera.is_position_behind(global_position):
		return false
	# As it always looks the same size, it is as if it were a metre from the camera.
	var pixels := pixel_size * camera.get_viewport().get_visible_rect().size.y / (2.0 * tan(deg_to_rad(camera.fov) / 2.0))
	var half := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size) * pixels / 2.0 + Vector2.ONE * ROOM
	return Rect2(camera.unproject_position(global_position) - half, half * 2.0).has_point(screen)

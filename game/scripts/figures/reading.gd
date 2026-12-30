class_name Reading
extends RefCounted
## Casting out of a book: the usual movement with the right hand, while the left
## holds the book up to be read from.

const NAME := "read"
## When the book is up, and when it begins to be lowered.
const RAISED := 0.20
const LOWERED := 0.68
const STEP := 0.04


## Adds it to the movements of a figure, unless one like it already has.
static func teach(player: AnimationPlayer, skeleton: Skeleton3D) -> void:
	if player.has_animation(NAME):
		return
	var made: Animation = player.get_animation("cast").duplicate(true)
	_move(made, skeleton, "forearm_l", func(_time: float) -> Quaternion: return Movement.about(Vector3(-0.707, -0.707, 0.0), 78.0))
	# The body twists as the spell is thrown. The arm doesn't go with it, or the book
	# would swing away from the eyes that are reading it.
	_move(made, skeleton, "upper_arm_l", func(time: float) -> Quaternion:
		var twist := _turn_of(made, skeleton, "hips", time) * _turn_of(made, skeleton, "chest", time)
		return twist.inverse() * Movement.forward(34.0) * Movement.about(Vector3.BACK, -14.0))
	player.get_animation_library("").add_animation(NAME, made)


## Turns a part as `pose` says for as long as the book is up. It leaves from, and
## comes back to, where it was.
static func _move(made: Animation, skeleton: Skeleton3D, part: String, pose: Callable) -> void:
	var track := _track_of(made, part)
	var bone := skeleton.find_bone(part)
	var rest := skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion()
	var local := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	var first := made.rotation_track_interpolate(track, 0.0)
	var last := made.rotation_track_interpolate(track, made.length)
	while made.track_get_key_count(track) > 0:
		made.track_remove_key(track, 0)
	made.rotation_track_insert_key(track, 0.0, first)
	for i in roundi((LOWERED - RAISED) / STEP) + 1:
		var time := RAISED + i * STEP
		made.rotation_track_insert_key(track, time, local * rest.inverse() * pose.call(time) * rest)
	made.rotation_track_insert_key(track, made.length, last)


## How far a part is turned from where it rests, as Movement counts it.
static func _turn_of(made: Animation, skeleton: Skeleton3D, part: String, time: float) -> Quaternion:
	var track := _track_of(made, part)
	if track < 0:
		return Quaternion.IDENTITY
	var bone := skeleton.find_bone(part)
	var rest := skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion()
	var local := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	return rest * local.inverse() * made.rotation_track_interpolate(track, time) * rest.inverse()


static func _track_of(made: Animation, part: String) -> int:
	for track in made.get_track_count():
		if made.track_get_type(track) == Animation.TYPE_ROTATION_3D and made.track_get_path(track).get_concatenated_subnames() == part:
			return track
	return -1

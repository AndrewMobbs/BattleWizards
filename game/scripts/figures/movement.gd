class_name Movement
extends RefCounted
## Makes new movements for people out of those that their models came with.


## Adds one to a figure. It starts as a copy of `from`, and at each of `times`
## the parts named by `pose` are turned as it says. Both `pose` and `hips` are
## given the time. `hips` returns how far the hips are from where they rest.
static func teach(player: AnimationPlayer, skeleton: Skeleton3D, name: String, from: String, length: float, times: PackedFloat32Array, pose: Callable, hips: Callable) -> void:
	var made: Animation = player.get_animation(from).duplicate(true)
	made.length = length
	for track in made.get_track_count():
		while made.track_get_key_count(track) > 1:
			made.track_remove_key(track, 1)
		made.track_set_key_time(track, 0, 0.0)
		var bone := skeleton.find_bone(made.track_get_path(track).get_concatenated_subnames())
		var part := skeleton.get_bone_name(bone)
		if made.track_get_type(track) == Animation.TYPE_POSITION_3D:
			for time in times:
				made.position_track_insert_key(track, time, skeleton.get_bone_rest(bone).origin + hips.call(time))
		elif part in pose.call(0.0):
			var rest := skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion()
			var local := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
			for time in times:
				var turned: Quaternion = pose.call(time)[part]
				made.rotation_track_insert_key(track, time, local * rest.inverse() * turned * rest)
	player.get_animation_library("").add_animation(name, made)


static func about(axis: Vector3, degrees: float) -> Quaternion:
	return Quaternion(axis.normalized(), deg_to_rad(degrees))


## Swings something that hangs down towards the front.
static func forward(degrees: float) -> Quaternion:
	return about(Vector3.RIGHT, -degrees)

class_name Parrying
extends RefCounted
## Turning a blow aside, with a weapon in the right hand or a buckler in the left.
## The guard is there from the first moment, because the blow has already come:
## the figure gets to it as fast as one movement can blend into another.

const WITH_WEAPON := "parry"
const WITH_BUCKLER := "parry_buckler"
const LENGTH := 0.6
## Seconds to get into the guard from whatever they were doing.
const RAISING := 0.07
## When the blow has driven the guard back, when it has recovered, and when it
## begins to be lowered.
const TIMES: PackedFloat32Array = [0.0, 0.09, 0.22, 0.32, LENGTH]
## How much of the guard is left at each of those, and how far it is driven back.
const RAISED: PackedFloat32Array = [1.0, 1.0, 1.0, 1.0, 0.0]
const DRIVEN: PackedFloat32Array = [0.0, 1.0, 0.25, 0.0, 0.0]


## Adds both to the movements of a figure, unless one like it already has them.
static func teach(player: AnimationPlayer, skeleton: Skeleton3D) -> void:
	for name: String in [WITH_WEAPON, WITH_BUCKLER]:
		if not player.has_animation(name):
			Movement.teach(player, skeleton, name, "idle", LENGTH, TIMES, _pose.bind(name == WITH_BUCKLER), _hips_at)
			# Standing still goes on for ever, and what is made from it would too.
			player.get_animation(name).loop_mode = Animation.LOOP_NONE


static func _hips_at(time: float) -> Vector3:
	var at := TIMES.find(time)
	return Vector3(0.0, -0.012, 0.0).lerp(Vector3(0.0, -0.07, -0.02 - 0.05 * DRIVEN[at]), RAISED[at])


## How far each part is turned from hanging straight, as in Wading.
static func _pose(time: float, buckler: bool) -> Dictionary:
	var at := maxi(0, TIMES.find(time))
	var guard := _guard(buckler, DRIVEN[at])
	var ready := _ready()
	var pose := {}
	for part: String in ready:
		pose[part] = ready[part].slerp(guard[part], RAISED[at])
	return pose


static func _guard(buckler: bool, driven: float) -> Dictionary:
	var pose := {
		"head": Movement.about(Vector3.RIGHT, 4.0),
		"thigh_l": Movement.forward(26.0), "shin_l": Movement.forward(-34.0), "foot_l": Movement.forward(8.0),
		"thigh_r": Movement.forward(-6.0), "shin_r": Movement.forward(-26.0), "foot_r": Movement.forward(14.0),
	}
	if buckler:
		pose["chest"] = Movement.about(Vector3.UP, -20.0 + 8.0 * driven) * Movement.about(Vector3.RIGHT, 6.0 - 12.0 * driven)
		pose["upper_arm_l"] = Movement.forward(44.0 - 8.0 * driven) * Movement.about(Vector3.BACK, -2.0)
		pose["forearm_l"] = _elbow_l(22.0 + 30.0 * driven)
		pose["upper_arm_r"] = Movement.forward(-12.0) * Movement.about(Vector3.BACK, 34.0)
		pose["forearm_r"] = _elbow_r(70.0)
	else:
		pose["chest"] = Movement.about(Vector3.UP, 16.0 - 8.0 * driven) * Movement.about(Vector3.RIGHT, 4.0 - 12.0 * driven)
		pose["upper_arm_r"] = Movement.forward(32.0 - 4.0 * driven) * Movement.about(Vector3.BACK, 4.0)
		pose["forearm_r"] = _elbow_r(14.0 + 34.0 * driven)
		pose["upper_arm_l"] = Movement.forward(20.0) * Movement.about(Vector3.BACK, -36.0)
		pose["forearm_l"] = _elbow_l(60.0)
	return pose


## Standing still, as `idle` in art/human/build_human.py begins.
static func _ready() -> Dictionary:
	return {
		"chest": Movement.forward(-1.0), "head": Quaternion.IDENTITY,
		"thigh_l": Movement.forward(6.0) * Movement.about(Vector3.BACK, 3.0), "shin_l": Movement.forward(-11.0), "foot_l": Movement.forward(5.0) * Movement.about(Vector3.BACK, -3.0),
		"thigh_r": Movement.forward(6.0) * Movement.about(Vector3.BACK, -3.0), "shin_r": Movement.forward(-11.0), "foot_r": Movement.forward(5.0) * Movement.about(Vector3.BACK, 3.0),
		"upper_arm_l": Movement.forward(4.0) * Movement.about(Vector3.BACK, -33.0), "forearm_l": _elbow_l(14.0),
		"upper_arm_r": Movement.forward(4.0) * Movement.about(Vector3.BACK, 33.0), "forearm_r": _elbow_r(55.0),
	}


static func _elbow_l(degrees: float) -> Quaternion:
	return Movement.about(Vector3(-0.707, -0.707, 0.0), degrees)


static func _elbow_r(degrees: float) -> Quaternion:
	return Movement.about(Vector3(-0.707, 0.707, 0.0), degrees)

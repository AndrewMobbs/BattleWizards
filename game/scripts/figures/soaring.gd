class_name Soaring
extends RefCounted
## Being carried through the air by the wind: leaning far forward, with the arms
## spread and the legs trailing. It is worked out as Wading is.

const NAME := "soar"
const CYCLE := 1.6
const KEYS := 16
## How far the body tips forward, in degrees.
const LEAN := 58.0


## Adds it to the movements of a figure, unless one like it already has.
static func teach(player: AnimationPlayer, skeleton: Skeleton3D) -> void:
	if player.has_animation(NAME):
		return
	var times := PackedFloat32Array()
	for i in KEYS + 1:
		times.append(CYCLE * i / KEYS)
	Movement.teach(player, skeleton, NAME, "idle", CYCLE, times, func(time: float) -> Dictionary: return _pose(time / CYCLE), func(time: float) -> Vector3: return Vector3(0.0, 0.03 * sin(time / CYCLE * TAU), 0.0))


## How far each part is turned from hanging straight, `t` of the way through. Each
## goes with the part that it hangs from, so the legs trail as far as the hips lean.
static func _pose(t: float) -> Dictionary:
	var sway := sin(t * TAU)
	var pose := {
		"hips": Movement.about(Vector3.RIGHT, LEAN) * Movement.about(Vector3.BACK, 4.0 * sway),
		"chest": Movement.about(Vector3.RIGHT, 6.0) * Movement.about(Vector3.BACK, 4.0 * sway),
		"head": Movement.about(Vector3.RIGHT, -34.0),
	}
	for side: String in ["_l", "_r"]:
		var out := -1.0 if side == "_l" else 1.0
		var flutter := 4.0 * sin(t * TAU * 2.0 + out)
		pose["upper_arm" + side] = Movement.forward(-14.0) * Movement.about(Vector3.BACK, -out * (64.0 + flutter))
		pose["forearm" + side] = Movement.about(Vector3.BACK, -out * (8.0 + flutter))
		pose["thigh" + side] = Movement.forward(4.0 + 9.0 * out + flutter)
		pose["shin" + side] = Movement.forward(-14.0 + 8.0 * out - flutter)
		pose["foot" + side] = Movement.forward(-38.0)
	return pose

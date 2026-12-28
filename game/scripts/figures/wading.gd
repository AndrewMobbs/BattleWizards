class_name Wading
extends RefCounted
## A slow, heavy walk through mud over the knees, made from the ordinary walk.
## Each leg is dragged out, swung and set down again while the body leans into it.
## It is worked out as the other movements are in art/human/build_human.py.

const NAME := "wade"
## Seconds for a step with each foot, and the ground they cover.
const CYCLE := 1.5
const GROUND := 1.35
const KEYS := 24
## The part of the cycle that a foot spends on the ground.
const PLANTED := 0.62
## How far the hips tip forward, in degrees. The back bends further.
const LEAN := 9.0


## Adds the wade to the movements of a figure, unless one like it already has.
static func teach(player: AnimationPlayer, skeleton: Skeleton3D) -> void:
	if player.has_animation(NAME):
		return
	var times := PackedFloat32Array()
	for i in KEYS + 1:
		times.append(CYCLE * i / KEYS)
	Movement.teach(player, skeleton, NAME, "walk", CYCLE, times, func(time: float) -> Dictionary: return _pose(time / CYCLE), func(time: float) -> Vector3: return _hips_at(time / CYCLE))


## The body sinks on to each foot, and rises a little as the other comes free.
static func _hips_at(t: float) -> Vector3:
	return Vector3(0.028 * sin(t * TAU + 0.5), -0.045 - 0.016 * cos(2.0 * t * TAU + 0.6), 0.0)


## How far each part is turned from hanging straight, as it would be seen from
## outside, `t` of the way through.
static func _pose(t: float) -> Dictionary:
	var sway := sin(t * TAU + 0.5)
	var heave := cos(2.0 * t * TAU + 0.6)
	var pose := {
		"hips": Movement.about(Vector3.RIGHT, LEAN) * Movement.about(Vector3.UP, 5.0 * sin(t * TAU)) * Movement.about(Vector3.BACK, -2.5 * sway),
		"chest": Movement.about(Vector3.RIGHT, 21.0 + 3.0 * heave) * Movement.about(Vector3.UP, -6.0 * sin(t * TAU)) * Movement.about(Vector3.BACK, 3.5 * sway),
		"head": Movement.about(Vector3.RIGHT, -12.0 - 2.0 * heave),
		"upper_arm_l": Movement.forward(32.0 - 7.0 * sin(t * TAU)) * Movement.about(Vector3.BACK, -26.0),
		"forearm_l": Movement.about(Vector3(-0.707, -0.707, 0.0), 42.0),
		"upper_arm_r": Movement.forward(32.0 + 4.0 * sin(t * TAU)) * Movement.about(Vector3.BACK, 31.0),
		"forearm_r": Movement.about(Vector3(-0.707, 0.707, 0.0), 58.0),
	}
	for side: String in ["_l", "_r"]:
		var at := fposmod(t + (0.0 if side == "_l" else 0.5), 1.0)
		var swing := 0.0
		var knee := 0.0
		if at < PLANTED:
			swing = lerpf(27.0, -15.0, at / PLANTED)
			knee = 14.0 + 6.0 * sin(PI * at / PLANTED)
		else:
			var free := (at - PLANTED) / (1.0 - PLANTED)
			swing = lerpf(-15.0, 27.0, smoothstep(0.0, 1.0, free)) + 9.0 * sin(PI * free)
			knee = 14.0 + 38.0 * sin(PI * pow(free, 0.8))
		# The hips lean forward and take the legs with them.
		pose["thigh" + side] = Movement.forward(swing + LEAN)
		pose["shin" + side] = Movement.forward(-knee)
		pose["foot" + side] = Movement.forward((knee - swing) * 0.5)
	return pose

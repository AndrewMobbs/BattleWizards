class_name CameraRig
extends Node3D
## Orbiting camera: pan, rotate, tilt up to straight down, and zoom.

const MIN_TILT := 0.3
const MAX_TILT := 1.55

var camera := Camera3D.new()
var yaw := 0.0
var tilt := 0.85
var distance := 24.0
## How far from the middle of the map the camera may go.
var limit := 26.0
var focus := Vector3.ZERO
var _follow: Node3D


func _ready() -> void:
	camera.fov = 45.0
	camera.far = 200.0
	add_child(camera)
	_apply()


func look_at_point(p: Vector3) -> void:
	_follow = null
	focus = p


func follow(node: Node3D) -> void:
	_follow = node


func _process(delta: float) -> void:
	var pan := Vector3.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): pan.z -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): pan.z += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): pan.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): pan.x += 1
	if Input.is_key_pressed(KEY_Q): yaw += 1.8 * delta
	if Input.is_key_pressed(KEY_E): yaw -= 1.8 * delta
	if pan != Vector3.ZERO:
		_follow = null
		focus += pan.normalized().rotated(Vector3.UP, yaw) * distance * 0.8 * delta
		focus.x = clampf(focus.x, -limit, limit)
		focus.z = clampf(focus.z, -limit, limit)
	if is_instance_valid(_follow):
		focus = focus.lerp(_follow.global_position, 1.0 - exp(-5.0 * delta))
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(5.0, distance * 0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(50.0, distance * 1.1)
	elif event is InputEventMouseMotion and event.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
		yaw -= event.relative.x * 0.006
		tilt = clampf(tilt + event.relative.y * 0.005, MIN_TILT, MAX_TILT)


func _apply() -> void:
	position = focus
	camera.transform = Transform3D(Basis.from_euler(Vector3(-tilt, yaw, 0)), Vector3.ZERO).translated_local(Vector3(0, 0, distance))

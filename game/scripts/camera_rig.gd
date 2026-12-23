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
## Two people being shown together, such as an archer and their target.
var framed: Array[Vector3] = []
## How much further out than the player's own zoom, while framing.
var _further := 0.0
## Where to go back to afterwards, or INF.
var _back_to := Vector3.INF


func _ready() -> void:
	camera.fov = 45.0
	camera.far = 200.0
	add_child(camera)
	_apply()


func look_at_point(p: Vector3) -> void:
	_follow = null
	_back_to = Vector3.INF
	focus = p


func follow(node: Node3D) -> void:
	_follow = node


## Moves so that both people can be seen, zooming out if it has to, and returns
## once it is there. Call unframe afterwards.
func frame(a: Vector3, b: Vector3) -> void:
	if framed.is_empty() and not is_instance_valid(_follow):
		_back_to = focus
	framed = [a, b]
	var waited := 0.0
	while not framed.is_empty() and waited < 1.2 \
			and (focus.distance_to(_middle()) > 0.4 or absf(_further - _extra()) > 0.6):
		await get_tree().process_frame
		waited += get_process_delta_time()


## Goes back to whatever it was showing before, at the player's own zoom.
func unframe() -> void:
	framed.clear()


## Whether a person standing there is on screen, clear of the edges.
func shows(feet: Vector3) -> bool:
	var middle := feet + Vector3.UP
	if camera.is_position_behind(middle):
		return false
	var view := camera.get_viewport().get_visible_rect().size
	return Rect2(view * 0.1, view * 0.75).has_point(camera.unproject_position(middle))


func _middle() -> Vector3:
	return (framed[0] + framed[1]) / 2.0


## The extra distance needed to fit both people into the middle of the screen.
func _extra() -> float:
	if framed.is_empty():
		return 0.0
	var view := camera.get_viewport().get_visible_rect().size
	var up := tan(deg_to_rad(camera.fov) / 2.0) * 0.6
	var across := up * view.x / maxf(view.y, 1.0)
	var needed := 0.0
	for feet in framed:
		for height: float in [0.0, 2.2]:
			var p := camera.basis.inverse() * (feet + Vector3.UP * height - _middle())
			needed = maxf(needed, p.z + maxf(absf(p.x) / across, absf(p.y) / up))
	return maxf(0.0, needed - distance)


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
		_back_to = Vector3.INF
		framed.clear()
		focus += pan.normalized().rotated(Vector3.UP, yaw) * distance * 0.8 * delta
		focus.x = clampf(focus.x, -limit, limit)
		focus.z = clampf(focus.z, -limit, limit)
	if not framed.is_empty():
		focus = focus.lerp(_middle(), 1.0 - exp(-7.0 * delta))
	elif is_instance_valid(_follow):
		_back_to = Vector3.INF
		focus = focus.lerp(_follow.global_position, 1.0 - exp(-5.0 * delta))
	elif _back_to != Vector3.INF:
		focus = focus.lerp(_back_to, 1.0 - exp(-5.0 * delta))
		if focus.distance_to(_back_to) < 0.05:
			_back_to = Vector3.INF
	_further = lerpf(_further, _extra(), 1.0 - exp(-7.0 * delta))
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
	camera.transform = Transform3D(Basis.from_euler(Vector3(-tilt, yaw, 0)), Vector3.ZERO).translated_local(Vector3(0, 0, distance + _further))

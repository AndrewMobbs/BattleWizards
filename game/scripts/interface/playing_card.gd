class_name PlayingCard
extends Node3D
## A card of stiff paper on a table. Whoever moves it says where it goes, and it bends by
## itself: it is held at one place, and the free end is a weight on a spring that is left
## behind, swings past and settles. The shader rolls the card to fit.
##
## It lies flat with its front up when nothing has turned it, and the top of the picture
## is away from the viewer.

signal landed

const SIZE := Vector2(2.0, 3.0)
const THICK := 0.032
## How round the corners are, and how finely the card is divided so that it can bend.
const CORNER := 0.13
const ROWS := 26
const COLUMNS := 16
const ROUND := 6
## How fast the free end swings, in turns a second times TAU, how soon it stops, and how
## much the air holds it back.
const SPRING := 14.0
const DAMPING := 0.16
const AIR := 0.05
## The most it can be bent by moving, or it would look like cloth.
const MOST_BEND := 0.5
## How much it hangs from the hand that carries it.
const DROOP := 0.2
## The longest step in seconds for the spring.
const STEP := 0.004
## How far a card is lifted when it is pointed at, how it leans, and how its corner curls.
const LIFTED := 0.42
const LEANS := 0.16
const CURLS := 0.24

static var _shape: ArrayMesh

## Whose it is.
var title := ""
var front: Texture2D:
	set(value):
		front = value
		_paper.set_shader_parameter("front", value)
var back: Texture2D:
	set(value):
		back = value
		_paper.set_shader_parameter("back", value)
## Whether the player is pointing at it.
var is_raised := false:
	set(value):
		if value != is_raised:
			is_raised = value
			if value:
				_hold(Vector2(0.45, 0.89), 0.1)
			set_process(true)
## How it is bent on purpose, up being positive: past where it is held, and on both sides.
var curl := 0.0:
	set(value):
		curl = value
		set_process(true)
var arch := 0.0:
	set(value):
		arch = value
		set_process(true)

var _paper := ShaderMaterial.new()
var _body := MeshInstance3D.new()
## Where it lies, or is on its way: the place, how it is turned on the table and over its
## long side, and how it leans.
var _at := Vector3.ZERO
var _yaw := 0.0
var _over := 0.0
var _lean := Vector3.ZERO
## The height of what is under it.
var _ground := 0.0
var _along := Vector2(0, 1)
var _held := 0.0
var _reach := 1.0
var _raised := 0.0
## How far it is on the way from one hand to the table, from 0 to 1 and back.
var _carried := 0.0
## How much its free end is out of place, how fast that end moves, and where it would be
## if the card were made of iron.
var _swing := 0.0
var _speed := Vector3.ZERO
var _tip := Vector3.ZERO
var _warp := 0.0
var _flight: Tween


func _init() -> void:
	if _shape == null:
		_shape = _cut()
	_paper.shader = preload("res://shaders/card.gdshader")
	# Bare until it has been printed.
	front = Trim.paper()
	back = Trim.paper()
	_paper.set_shader_parameter("card", Vector3(SIZE.x, SIZE.y, THICK))
	_body.mesh = _shape
	_body.material_override = _paper
	# It bends out of the box that it is drawn in.
	_body.extra_cull_margin = 2.0
	add_child(_body)
	# No two are quite flat.
	_warp = randf_range(-0.004, 0.014)


# --- Moving ---

## Puts it down somewhere at once. `over` is PI if it is face down.
func lay(at: Vector3, yaw := 0.0, over := 0.0) -> void:
	if _flight:
		_flight.kill()
	_at = at
	_yaw = yaw
	_over = over
	_lean = Vector3.ZERO
	_ground = at.y - THICK / 2.0
	_place()
	_tip = _rigid_tip()
	_speed = Vector3.ZERO
	_swing = 0.0
	set_process(true)


## Takes it somewhere else in so many seconds, by the edge that goes first. `high` is how
## far it rises on the way and `lean` how much it tilts. If it doesn't rise, it slides
## along flat, and doesn't hang from any hand.
func fly(to: Vector3, yaw: float, over: float, seconds: float, high := 1.5, lean := 0.5, wait := 0.0) -> void:
	if _flight:
		_flight.kill()
	var from := _at
	var from_yaw := _yaw
	var from_over := _over
	var from_ground := _ground
	var way := Vector2(to.x - from.x, to.z - from.z)
	var across := Vector3(way.y, 0, -way.x).normalized()
	_flight = create_tween()
	_flight.tween_interval(maxf(wait, 0.001))
	if way.length() > 0.5:
		_flight.tween_callback(func() -> void:
			var forward := _on_card(Vector3(way.x, 0, way.y))
			_hold(-forward, -_half(forward) * 0.8))
	_flight.tween_method(func(part: float) -> void:
		# It sets off and slows down along the table, but falls the last of the way.
		var gone := smoothstep(0.0, 1.0, pow(part, 0.85))
		_at = from.lerp(to, gone) + Vector3.UP * high * 4.0 * part * (1.0 - part)
		_yaw = lerp_angle(from_yaw, yaw, gone)
		_over = lerpf(from_over, over, smoothstep(0.12, 0.88, part))
		_lean = -across * lean * sin(PI * part) * (1.0 - part * 0.45)
		# Lifted so that the lower edge clears what it lay on.
		_at.y += sin(_lean.length()) * SIZE.y / 2.0
		_carried = sin(PI * part) * minf(high, 1.0)
		_ground = from_ground if part < 0.45 else minf(from_ground, to.y - THICK / 2.0) if part < 0.75 else to.y - THICK / 2.0
		_ground = minf(_ground, _at.y - THICK / 2.0)
		set_process(true), 0.0, 1.0, seconds)
	_flight.tween_callback(landed.emit)


func is_moving() -> bool:
	return _flight != null and _flight.is_running()


## Whether a point on the table is on it.
func covers(point: Vector3) -> bool:
	var p := Vector2(point.x - _at.x, point.z - _at.z).rotated(_yaw)
	return absf(p.x) <= SIZE.x / 2.0 and absf(p.y) <= SIZE.y / 2.0


## A direction on the table, as it is on the card.
func _on_card(way: Vector3) -> Vector2:
	var local := (Basis(Vector3.UP, _yaw) * Basis(Vector3.BACK, _over)).inverse() * way
	return Vector2(local.x, local.z).normalized()


## Holds it at one place, from where it bends towards `along`.
func _hold(along: Vector2, at: float) -> void:
	_along = along.normalized()
	_held = at
	_reach = maxf(_half(_along) - at, 0.5)
	_swing = 0.0
	_tip = _rigid_tip()


## Holds it so that the edge towards somewhere on the table can be bent up.
func hold_towards(way: Vector3, at: float) -> void:
	_hold(_on_card(way), at)


## How far its edge is from the middle in some direction.
func _half(along: Vector2) -> float:
	return minf(SIZE.x / 2.0 / maxf(absf(along.x), 0.001), SIZE.y / 2.0 / maxf(absf(along.y), 0.001))


# --- Bending ---

func _process(delta: float) -> void:
	_raised = lerpf(_raised, float(is_raised), 1.0 - exp(-delta * 13.0))
	var last := _tip
	_place()
	var now := _rigid_tip()
	_swing_on(last, now, minf(delta, 0.1))
	_tip = now
	_bend()
	if not is_moving() and absf(_swing) < 0.0008 and _speed.length() < 0.01 and absf(_raised - float(is_raised)) < 0.002:
		_raised = float(is_raised)
		_swing = 0.0
		_place()
		_bend()
		set_process(false)


func _place() -> void:
	var turned := Basis(Vector3.UP, _yaw) * Basis(Vector3.BACK, _over)
	var lean := _lean + Vector3(LEANS * _raised, 0, 0)
	if lean.length() > 0.0001:
		turned = Basis(lean.normalized(), lean.length()) * turned
	# When both sides are bent down, it stands on them.
	var stands := maxf(-arch, 0.0) * _reach * _reach / 2.0
	transform = Transform3D(turned, _at + Vector3.UP * (LIFTED * _raised + stands))


## Where the free end would be if the card didn't bend.
func _rigid_tip() -> Vector3:
	return transform * (Vector3(_along.x, 0, _along.y) * (_held + _reach))


## Lets the free end follow the card for a while, on its spring.
func _swing_on(from: Vector3, to: Vector3, delta: float) -> void:
	if delta <= 0.0:
		return
	var normal := transform.basis.y
	var pull := (to - from) / delta
	var steps := ceili(delta / STEP)
	var dt := delta / steps
	var end := from + normal * _swing
	# Lying on the table, it is soon still.
	var damping := DAMPING if is_moving() or _raised > 0.01 else DAMPING * 1.7
	for i in steps:
		var iron := from.lerp(to, float(i + 1) / steps)
		var out := (iron - end).dot(normal)
		var push := SPRING * SPRING * out + 2.0 * damping * SPRING * (pull - _speed).dot(normal)
		push -= AIR * SPRING * _speed.dot(normal) * absf(_speed.dot(normal))
		_speed += normal * push * dt
		# Along the card it can't be stretched, so there it goes where the card goes.
		_speed = normal * _speed.dot(normal) + (pull - normal * pull.dot(normal))
		end += _speed * dt
		end = iron + normal * (end - iron).dot(normal)
	var most := MOST_BEND * _reach * _reach / 2.0
	_swing = clampf((end - to).dot(normal), -most, most)


func _bend() -> void:
	# Face down, up is the other way for the paper.
	var up := signf(transform.basis.y.y) if absf(transform.basis.y.y) > 0.001 else 1.0
	_paper.set_shader_parameter("along", _along)
	_paper.set_shader_parameter("held", _held)
	var bow := 2.0 * _swing / (_reach * _reach) + _warp + (arch - DROOP * _carried) * up
	var curled := (curl + CURLS * _raised) * up
	_paper.set_shader_parameter("bow", bow)
	_paper.set_shader_parameter("curl", curled)
	_paper.set_shader_parameter("twist", _swing * 0.09 * signf(_along.x + 0.01))
	_paper.set_shader_parameter("ground", _ground)
	# A shadow is only drawn again when something moves, and bending doesn't count. So
	# it moves too, by less than anyone could see.
	_body.position.y = (bow + curled) * 0.001


# --- The paper ---

## Two faces and the cut edge between them. UV says where each point is on the card, and
## UV2 how high in its thickness, and whether it is of the front, the back or the edge.
static func _cut() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := _rows()
	for side in 2:
		var first := side * rows.size() * (COLUMNS + 1)
		for z in rows:
			for column in COLUMNS + 1:
				_point(tool, Vector2(lerpf(-1.0, 1.0, float(column) / COLUMNS) * _wide_at(z), z), 0.5 - side, side, Vector3.UP if side == 0 else Vector3.DOWN)
		for row in rows.size() - 1:
			for column in COLUMNS:
				var a := first + row * (COLUMNS + 1) + column
				var b := a + COLUMNS + 1
				for index: int in ([a, a + 1, b, a + 1, b + 1, b] if side == 0 else [a, b, a + 1, a + 1, b, b + 1]):
					tool.add_index(index)
	var rim: Array[Vector2] = []
	for z in rows:
		rim.append(Vector2(_wide_at(z), z))
	for column in range(COLUMNS - 1, 0, -1):
		rim.append(Vector2(lerpf(-1.0, 1.0, float(column) / COLUMNS) * _wide_at(rows[-1]), rows[-1]))
	for i in range(rows.size() - 1, -1, -1):
		rim.append(Vector2(-_wide_at(rows[i]), rows[i]))
	for column in range(1, COLUMNS):
		rim.append(Vector2(lerpf(-1.0, 1.0, float(column) / COLUMNS) * _wide_at(rows[0]), rows[0]))
	var start := 2 * rows.size() * (COLUMNS + 1)
	for i in rim.size():
		var way := (rim[(i + 1) % rim.size()] - rim[i - 1]).orthogonal().normalized()
		for high: float in [0.5, -0.5]:
			_point(tool, rim[i], high, 2, Vector3(way.x, 0, way.y))
		var a := start + i * 2
		var b := start + (i + 1) % rim.size() * 2
		for index: int in [a, a + 1, b, b, a + 1, b + 1]:
			tool.add_index(index)
	return tool.commit()


static func _point(tool: SurfaceTool, at: Vector2, high: float, part: int, normal: Vector3) -> void:
	tool.set_normal(normal)
	tool.set_uv(at / SIZE + Vector2(0.5, 0.5))
	tool.set_uv2(Vector2(high, part))
	tool.add_vertex(Vector3(at.x, high * THICK, at.y))


## Where it is divided from the top to the bottom, more finely round the corners.
static func _rows() -> PackedFloat32Array:
	var rows := PackedFloat32Array()
	var end := SIZE.y / 2.0
	for i in ROUND:
		rows.append(-end + CORNER * (1.0 - cos(i * PI / 2.0 / ROUND)))
	for i in ROWS + 1:
		rows.append(lerpf(-end + CORNER, end - CORNER, float(i) / ROWS))
	for i in range(ROUND - 1, -1, -1):
		rows.append(end - CORNER * (1.0 - cos(i * PI / 2.0 / ROUND)))
	return rows


## Half of how wide it is there.
static func _wide_at(z: float) -> float:
	var into := maxf(absf(z) - (SIZE.y / 2.0 - CORNER), 0.0)
	return SIZE.x / 2.0 - CORNER + sqrt(maxf(CORNER * CORNER - into * into, 0.0))

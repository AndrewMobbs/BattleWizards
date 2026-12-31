class_name Eagle
extends Node3D
## An eagle that hangs in the air on slow wingbeats, for a Druid's fylgja. It faces -z.
## It is only ever a shape in mist, so it has no colours. Each wing is in two parts,
## which bend at the wrist.

## How high it hovers, in metres.
const HEIGHT := 1.35
## Cross sections from the brow to the rump: how far back, how wide, how deep and how high.
const BODY: Array[Vector4] = [
	Vector4(-0.470, 0.004, 0.006, 0.040), Vector4(-0.462, 0.012, 0.026, 0.058), Vector4(-0.430, 0.020, 0.030, 0.078), Vector4(-0.405, 0.036, 0.040, 0.088),
	Vector4(-0.360, 0.050, 0.052, 0.092), Vector4(-0.310, 0.052, 0.056, 0.080), Vector4(-0.250, 0.072, 0.076, 0.048), Vector4(-0.160, 0.104, 0.104, 0.012),
	Vector4(-0.040, 0.112, 0.110, 0.000), Vector4(0.080, 0.092, 0.088, 0.000), Vector4(0.180, 0.056, 0.050, 0.006), Vector4(0.240, 0.026, 0.018, 0.010)]
const SIDES := 14
## Where a wing joins the body, and how far out it bends.
const SHOULDER := Vector3(0.070, 0.050, -0.100)
const WRIST := 0.46
## How thick a feather is.
const THICK := 0.012

var trunk: MeshInstance3D
var player := AnimationPlayer.new()

static var _shapes := {}


func _init() -> void:
	var bird := Node3D.new()
	bird.name = "Bird"
	bird.position.y = HEIGHT
	add_child(bird)
	trunk = _part("body", _body)
	bird.add_child(trunk)
	var legs := _part("legs", _legs)
	legs.name = "Legs"
	legs.position = Vector3(0, -0.07, 0.05)
	bird.add_child(legs)
	for side: float in [-1.0, 1.0]:
		var arm := _part("arm %d" % side, _arm.bind(side))
		arm.name = "Left" if side < 0.0 else "Right"
		arm.position = SHOULDER * Vector3(side, 1, 1)
		var hand := _part("hand %d" % side, _hand.bind(side))
		hand.name = "Hand"
		hand.position = Vector3(WRIST * side, 0, -0.05)
		arm.add_child(hand)
		bird.add_child(arm)
	add_child(player)
	var moves := AnimationLibrary.new()
	moves.add_animation("idle", _flight(1.5, 26.0, 32.0, 0.045))
	moves.add_animation("run", _flight(0.8, 4.0, 30.0, 0.030))
	moves.add_animation("strike", _stoop())
	player.add_animation_library("", moves)


static func _part(which: String, build: Callable) -> MeshInstance3D:
	if which not in _shapes:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		build.call(tool)
		_shapes[which] = tool.commit()
	var part := MeshInstance3D.new()
	part.mesh = _shapes[which]
	return part


# --- Its shape ---

static func _body(tool: SurfaceTool) -> void:
	for i in BODY.size() - 1:
		for s in SIDES:
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var ring := BODY[i + c.x]
				var turn := TAU * (s + c.y) / SIDES
				tool.set_normal(Vector3(cos(turn) / maxf(ring.y, 0.02), sin(turn) / maxf(ring.z, 0.02), 0).normalized())
				tool.add_vertex(Vector3(cos(turn) * ring.y, sin(turn) * ring.z + ring.w, ring.x))
	for i in 7:
		var turn := (i - 3) * 0.15
		_feather(tool, Vector3((i - 3) * 0.012, 0.012 - absf(i - 3) * 0.004, 0.17), Vector3(sin(turn), 0, cos(turn)), 0.40 - absf(i - 3) * 0.02, 0.042)


## From the shoulder to the wrist: long feathers trailing behind, and short ones over them.
static func _arm(tool: SurfaceTool, side: float) -> void:
	for i in 9:
		var share := i / 8.0
		var root := Vector3(side * WRIST * share, 0.0, -0.055 - 0.03 * sin(share * PI))
		var lean := lerpf(0.02, 0.20, share)
		_feather(tool, root, Vector3(side * sin(lean), 0, cos(lean)), 0.37, 0.040)
		_feather(tool, root + Vector3(0, 0.014, 0), Vector3(side * sin(lean), 0, cos(lean)), 0.20, 0.038)
	_bone(tool, Vector3(-0.02 * side, 0.004, -0.02), Vector3(WRIST * side, 0.004, -0.05), 0.038, 0.024)


## From the wrist outwards: the flight feathers, spread like fingers.
static func _hand(tool: SurfaceTool, side: float) -> void:
	for i in 8:
		var share := i / 7.0
		var lean := lerpf(0.22, 1.50, share)
		_feather(tool, Vector3(side * 0.13 * share, 0.004 * i, 0.0), Vector3(side * sin(lean), 0, cos(lean)), 0.37 + 0.15 * sin(share * 2.5), 0.032)
	_bone(tool, Vector3.ZERO, Vector3(0.17 * side, 0.008, 0.005), 0.024, 0.010)


static func _legs(tool: SurfaceTool) -> void:
	for side: float in [-1.0, 1.0]:
		var heel := Vector3(0.062 * side, -0.13, 0.02)
		var foot := heel + Vector3(0, -0.10, -0.03)
		_bone(tool, Vector3(0.055 * side, 0.02, 0.0), heel, 0.052, 0.024)
		_bone(tool, heel, foot, 0.018, 0.016)
		for toe: Vector3 in [Vector3(0, 0, -0.07), Vector3(0.045, 0, -0.05), Vector3(-0.045, 0, -0.05), Vector3(0, 0, 0.05)]:
			_bone(tool, foot, foot + toe + Vector3.DOWN * 0.012, 0.014, 0.011)
			_bone(tool, foot + toe + Vector3.DOWN * 0.012, foot + toe * 1.25 + Vector3.DOWN * 0.055, 0.011, 0.002)


## A flat feather with a rounded tip. It has two faces, as mist is only drawn from in front.
static func _feather(tool: SurfaceTool, root: Vector3, along: Vector3, length: float, half: float) -> void:
	var across := along.cross(Vector3.UP)
	var outline: Array[Vector3] = []
	for p: Vector2 in [Vector2(0, -0.6), Vector2(0.55, -1.0), Vector2(0.86, -0.78), Vector2(1.0, 0.0), Vector2(0.86, 0.78), Vector2(0.55, 1.0), Vector2(0, 0.6)]:
		outline.append(root + along * length * p.x + across * half * p.y)
	for i in range(1, outline.size() - 1):
		_face(tool, [outline[0], outline[i], outline[i + 1]], Vector3.UP)
		_face(tool, [outline[0], outline[i], outline[i + 1]], Vector3.DOWN)


## A triangle that looks the way it is told to, whichever way round its corners are.
static func _face(tool: SurfaceTool, corners: Array[Vector3], way: Vector3) -> void:
	# Godot draws those whose corners go round clockwise.
	if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(way) > 0.0:
		corners = [corners[0], corners[2], corners[1]]
	for corner in corners:
		tool.set_normal(way)
		tool.add_vertex(corner + way * THICK / 2.0)


## A round limb that tapers from one end to the other.
static func _bone(tool: SurfaceTool, from: Vector3, to: Vector3, thick: float, thin: float) -> void:
	var along := from.direction_to(to)
	var aside := along.cross(Vector3.FORWARD if absf(along.y) > 0.7 else Vector3.UP).normalized()
	var up := aside.cross(along)
	for s in 8:
		var ring: Array[Vector3] = []
		for turn: float in [TAU * s / 8, TAU * (s + 1) / 8]:
			ring.append(aside * cos(turn) + up * sin(turn))
		for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			tool.set_normal(ring[c.y])
			tool.add_vertex((to if c.x else from) + ring[c.y] * (thin if c.x else thick))


# --- How it moves ---

## Beats its wings over and over. `rears` is how far its body is raised, and `reach` how
## far the wings go up and down, in degrees. It rises by `bob` with each beat.
static func _flight(seconds: float, rears: float, reach: float, bob: float) -> Animation:
	var steps: Array[Dictionary] = []
	for i in 13:
		var a := TAU * i / 12.0
		steps.append({"at": seconds * i / 12.0, "body": rears, "legs": 40.0 - rears, "up": 8.0 + reach * cos(a), "bend": -8.0 + 22.0 * sin(a), "rise": -bob * cos(a - 0.5)})
	var flight := _animation(seconds, steps)
	flight.loop_mode = Animation.LOOP_LINEAR
	return flight


## Rears back with its wings high, then drives its talons in.
static func _stoop() -> Animation:
	return _animation(SpiritBeast.OVER, [
		{"at": 0.0, "body": 26.0, "legs": 14.0, "up": 40.0, "bend": -8.0, "rise": 0.0},
		{"at": 0.20, "body": 44.0, "legs": -10.0, "up": 66.0, "bend": 12.0, "rise": 0.20},
		{"at": SpiritBeast.LANDS, "body": 58.0, "legs": -52.0, "up": 34.0, "bend": 24.0, "rise": 0.0},
		{"at": 0.62, "body": 50.0, "legs": -40.0, "up": -14.0, "bend": -16.0, "rise": 0.02},
		{"at": SpiritBeast.OVER, "body": 26.0, "legs": 14.0, "up": 40.0, "bend": -8.0, "rise": 0.0},
	])


## `steps` say how each part is turned at a time, in degrees.
static func _animation(seconds: float, steps: Array[Dictionary]) -> Animation:
	var made := Animation.new()
	made.length = seconds
	var bird := made.add_track(Animation.TYPE_POSITION_3D)
	made.track_set_path(bird, "Bird")
	var tracks := {}
	for part: String in ["Bird", "Bird/Legs", "Bird/Left", "Bird/Right", "Bird/Left/Hand", "Bird/Right/Hand"]:
		tracks[part] = made.add_track(Animation.TYPE_ROTATION_3D)
		made.track_set_path(tracks[part], part)
	for step in steps:
		var at: float = step["at"]
		made.position_track_insert_key(bird, at, Vector3(0, HEIGHT + step["rise"], 0))
		made.rotation_track_insert_key(tracks["Bird"], at, Quaternion(Vector3.RIGHT, deg_to_rad(step["body"])))
		made.rotation_track_insert_key(tracks["Bird/Legs"], at, Quaternion(Vector3.RIGHT, deg_to_rad(step["legs"])))
		for side: float in [-1.0, 1.0]:
			var arm := "Bird/Left" if side < 0.0 else "Bird/Right"
			made.rotation_track_insert_key(tracks[arm], at, Quaternion(Vector3.BACK, deg_to_rad(step["up"] * side)))
			made.rotation_track_insert_key(tracks[arm + "/Hand"], at, Quaternion(Vector3.BACK, deg_to_rad(step["bend"] * side)))
	return made

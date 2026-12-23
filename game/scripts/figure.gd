class_name Figure
extends Node3D
## An animated person. All figures share one skeleton and set of animations, and
## one material tinted for each figure. The models come from art/human.

const DETAILS := ["1k", "3k", "8k", "20k", "50k"]
const BLEND := 0.12
## Seconds from the start of each action to the moment it takes effect.
const IMPACT := {"cast": 0.47, "strike": 0.40, "shoot": 0.66}

## Triangle count used for new figures. Godot thins them with distance, so on
## the reference machine 20k costs almost the same as 8k at normal zoom.
static var detail := "20k"
static var _material: ShaderMaterial

var body: MeshInstance3D
var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _resting := "idle"


func setup(outfit: String, colour: Color, weapon: String) -> void:
	var model: Node3D = load("res://models/human/%s_%s.glb" % [outfit, detail]).instantiate()
	# The model faces +Z, and the game treats -Z as forward.
	model.rotation.y = PI
	add_child(model)
	_player = model.find_children("*", "AnimationPlayer", true, false)[0]
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	body = model.find_children("*", "MeshInstance3D", true, false)[0]
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://shaders/figure.gdshader")
	body.material_override = _material
	body.set_instance_shader_parameter("cloth", colour)
	_player.animation_finished.connect(func(action: String) -> void:
		if action != "fall":
			rest(_resting))
	match weapon:
		"staff": _hold("hand_r", _rod(0.018, 1.75, Color("5b4330")), "idle", 0.0, Vector3(0.05, 1, 0.08), 0.12)
		"sword": _hold("hand_r", _blade(), "idle", 0.0, Vector3(0, 0.45, 1), 0.38)
		"bow": _hold("hand_l", _bow(), "shoot", 0.5, Vector3.UP, 0.0)
	_player.play("idle")
	_player.seek(randf() * _player.current_animation_length, true)


## Loops an animation until told otherwise: idle, walk or run.
func rest(action: String) -> void:
	_resting = action
	if _player.current_animation != action:
		_player.play(action, BLEND)


## Plays an action once, then goes back to the resting animation.
func act(action: String) -> void:
	_player.play(action, BLEND)


## Fixes a weapon in a hand so that it points the given way in a given pose.
func _hold(bone: String, item: Node3D, pose: String, time: float, direction: Vector3, along: float) -> void:
	_player.play(pose)
	_player.seek(time, true)
	var index := _skeleton.find_bone(bone)
	var hand := _skeleton.get_bone_global_pose(index).basis.orthonormalized()
	var up := direction.normalized()
	var side := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.UP).normalized()
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone
	_skeleton.add_child(attachment)
	attachment.add_child(item)
	item.basis = hand.inverse() * Basis(side, up, side.cross(up))
	item.position = Vector3(0, 0.085, 0) + item.basis.y * along
	var palm := hand.inverse() * Vector3(-signf(_skeleton.get_bone_global_pose(index).origin.x), 0, 0)
	item.position += palm * 0.03


static func _part(mesh: PrimitiveMesh, colour: Color, metal := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.35 if metal else 0.85
	material.metallic = 0.6 if metal else 0.0
	node.material_override = material
	return node


static func _rod(radius: float, length: float, colour: Color) -> Node3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 1.25
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 8
	mesh.rings = 1
	return _part(mesh, colour)


static func _blade() -> Node3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.045, 0.8, 0.012)
	var sword := _part(mesh, Color("aeb4ba"), true)
	var guard := BoxMesh.new()
	guard.size = Vector3(0.2, 0.03, 0.035)
	var cross := _part(guard, Color("4a3a28"))
	cross.position.y = -0.36
	sword.add_child(cross)
	return sword


## The string is on the archer's side, and the tips curve back to meet it.
static func _bow() -> Node3D:
	var bow := Node3D.new()
	var points := PackedVector3Array()
	for i in 9:
		var t := i / 4.0 - 1.0
		points.append(Vector3(0, t * 0.68, -0.24 * t * t))
	for i in 8:
		_span(bow, points[i], points[i + 1], 0.013, Color("5b4330"))
	_span(bow, points[0], points[8], 0.004, Color("d8d2c0"))
	return bow


static func _span(parent: Node3D, from: Vector3, to: Vector3, radius: float, colour: Color) -> void:
	var rod := _rod(radius, from.distance_to(to), colour)
	rod.position = (from + to) / 2.0
	rod.basis = Basis(Quaternion(Vector3.UP, (to - from).normalized()))
	parent.add_child(rod)

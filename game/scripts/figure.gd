class_name Figure
extends Node3D
## An animated person. All figures share one skeleton and set of animations, and
## one material tinted for each figure. The models come from art/human.

const DETAILS := ["1k", "3k", "8k", "20k", "50k"]
const BLEND := 0.12
## Seconds from the start of each action to the moment it takes effect.
const IMPACT := {"cast": 0.47, "strike": 0.40, "shoot": 0.66}

## The squad are individuals, each with their own model, height and weapon.
## Their models are built only at SQUAD_DETAIL.
const SQUAD_DETAIL := "20k"
## Those a stranger would take for a man or a woman say so.
const LOOKS := {
	"mercenary": {"weapon": "longsword", "height": 1.03, "seems": "male"},
	"lady": {"weapon": "", "height": 0.98, "seems": "female"},
	"herdsman": {"weapon": "shillelagh", "height": 1.06, "seems": "male"},
	"fishwife": {"weapon": "boathook", "height": 0.95, "seems": "female"},
	"falconer": {"weapon": "rapier", "height": 0.94},
	# The price of what the scholar learned: nothing they stand in front of goes dark.
	"scholar": {"weapon": "dagger", "height": 1.02, "shadow": false},
}

## Bandits share one model, told apart by dye, weapon and gear.
const BANDIT_DYES: Array[Color] = [
	Color("5a4636"), Color("5b5a48"), Color("6b4038"), Color("454c55"), Color("6e6248"), Color("4c4238"), Color("5d5142"),
]
const BANDIT_WEAPONS := ["sword", "axe", "bill"]
const BANDIT_GEAR := [["buckler"], ["kettle_hat"], [], ["kettle_hat", "pack"], ["pack"]]

## Triangle count used for new figures. Godot thins them with distance, so on
## the reference machine 20k costs almost the same as 8k at normal zoom.
static var detail := "20k"
static var _material: ShaderMaterial
static var _painted := {}
static var _gear_material: ShaderMaterial
static var _gear := {}

var body: MeshInstance3D

static var _ghost: StandardMaterial3D
var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _resting := "idle"


## A bandit with a variety from 0 up gets its own mix of dye, weapon and gear.
func setup(outfit: String, colour: Color, weapon: String, variety := -1) -> void:
	var look: Dictionary = LOOKS.get(outfit, {})
	var count := SQUAD_DETAIL if look else detail
	var model: Node3D = load("res://models/human/%s_%s.glb" % [outfit, count]).instantiate()
	model.scale = Vector3.ONE * look.get("height", 1.0)
	# The model faces +Z, and the game treats -Z as forward.
	model.rotation.y = PI
	add_child(model)
	_player = model.find_children("*", "AnimationPlayer", true, false)[0]
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	body = model.find_children("*", "MeshInstance3D", true, false)[0]
	if look:
		body.material_override = _paint(outfit)
	else:
		if _material == null:
			_material = ShaderMaterial.new()
			_material.shader = load("res://shaders/figure.gdshader")
		body.material_override = _material
		body.set_instance_shader_parameter("cloth", colour)
	_player.animation_finished.connect(func(action: String) -> void:
		if action != "fall":
			rest(_resting))
	if outfit == "bandit" and variety >= 0:
		body.set_instance_shader_parameter("cloth", BANDIT_DYES[variety % BANDIT_DYES.size()])
		var gear: Array = BANDIT_GEAR[variety % BANDIT_GEAR.size()].duplicate()
		if weapon == "bow":
			# Archers need both hands, and carry arrows where others carry a pack.
			gear.erase("buckler")
			gear.erase("pack")
			gear.append("quiver")
		else:
			weapon = BANDIT_WEAPONS[variety % BANDIT_WEAPONS.size()]
			if weapon == "bill":
				gear.erase("buckler")
		for item: String in gear:
			_wear(item)
	match look.get("weapon", weapon):
		"staff": _hold("hand_r", _joined("staff", _rod.bind(0.018, 1.75, Color("5b4330"))), "idle", 0.0, Vector3(0.05, 1, 0.08), 0.12)
		"sword": _hold("hand_r", _joined("sword", _blade), "idle", 0.0, Vector3(0, 0.45, 1), 0.38)
		"longsword": _hold("hand_r", _joined("longsword", _sword.bind(1.02, 0.046, 0.27, 0.24)), "idle", 0.0, Vector3(0, 0.40, 1), 0.10)
		"rapier": _hold("hand_r", _joined("rapier", _sword.bind(1.05, 0.020, 0.15, 0.13, true)), "idle", 0.0, Vector3(0, 0.25, 1), 0.05)
		"dagger": _hold("hand_r", _joined("dagger", _sword.bind(0.34, 0.030, 0.12, 0.11)), "idle", 0.0, Vector3(0, 0.45, 1), 0.04)
		"axe": _hold("hand_r", _joined("axe", _axe), "idle", 0.0, Vector3(0, 0.6, 1), 0.18)
		"bill": _hold("hand_r", _joined("bill", _bill), "idle", 0.0, Vector3(-0.08, 1, 0.10), 0.12)
		"headsman": _hold("hand_r", _joined("headsman", _headsman), "idle", 0.0, Vector3(-0.1, -0.55, 1), 0.06)
		"shillelagh": _hold("hand_r", _joined("shillelagh", _shillelagh), "idle", 0.0, Vector3(-0.12, 0.75, 1), 0.10)
		"boathook": _hold("hand_r", _joined("boathook", _boathook), "idle", 0.0, Vector3(-0.06, 1, 0.10), 0.12)
		"bow": _hold("hand_l", _joined("bow", _bow), "shoot", 0.5, Vector3.UP, 0.0)
	if look.get("weapon") == "":
		_open_hand()
	if not look.get("shadow", true):
		for part: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_player.play("idle")
	_player.seek(randf() * _player.current_animation_length, true)


## Taller than his men, and the only one in both helmet and shield.
func wear_as_chief() -> void:
	scale = Vector3.ONE * 1.1
	_wear("kettle_hat")
	_wear("buckler")


## One material for each of the squad, made the first time it is needed.
static func _paint(outfit: String) -> ShaderMaterial:
	if outfit not in _painted:
		var material := ShaderMaterial.new()
		material.shader = load("res://shaders/figure_painted.gdshader")
		material.set_shader_parameter("colour_map", load("res://models/human/%s_colour.webp" % outfit))
		material.set_shader_parameter("surface_map", load("res://models/human/%s_surface.webp" % outfit))
		_painted[outfit] = material
	return _painted[outfit]


## Loops an animation until told otherwise: idle, walk or run.
func rest(action: String) -> void:
	_resting = action
	if _player.current_animation != action:
		_player.play(action, BLEND)


## Plays an action once, then goes back to the resting animation.
func act(action: String) -> void:
	_player.play(action, BLEND)


## The animations curl the right hand round a weapon. Without one, it relaxes.
func _open_hand() -> void:
	var bone := _skeleton.find_bone("fingers_r")
	for action in _player.get_animation_list():
		var animation := _player.get_animation(action)
		for track in range(animation.get_track_count() - 1, -1, -1):
			if animation.track_get_path(track).get_concatenated_subnames() == "fingers_r":
				animation.remove_track(track)
	var rest := _skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	_skeleton.set_bone_pose_rotation(bone, rest)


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


## Fixes gear to the body. Positions are for the model at rest, facing +Z.
func _wear(item: String) -> void:
	match item:
		"kettle_hat": _strap("head", _joined(item, _kettle_hat), Vector3(0, 1.715, -0.022), Vector3(0.05, 0, 0))
		"pack": _strap("chest", _joined(item, _pack), Vector3(0, 1.30, -0.20), Vector3(0, 0, 0.12))
		"quiver": _strap("chest", _joined(item, _quiver), Vector3(-0.05, 1.27, -0.175), Vector3(0, 0, 0.5))
		"buckler": _hold("hand_l", _joined(item, _buckler), "idle", 0.0, Vector3(0.75, 0.1, 0.65), 0.05)


func _strap(bone: String, item: Node3D, at: Vector3, tilt: Vector3) -> void:
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone
	_skeleton.add_child(attachment)
	attachment.add_child(item)
	var rest := _skeleton.get_bone_global_rest(_skeleton.find_bone(bone))
	item.transform = rest.affine_inverse() * Transform3D(Basis.from_euler(tilt), at)


static func _part(mesh: PrimitiveMesh, colour: Color, metal := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.set_meta("paint", Color(colour, 1.0 if metal else 0.0))
	return node


## Joins the parts of an item into one mesh, so that it is drawn in one go.
## Everyone carrying the same item shares the mesh.
static func _joined(item: String, build: Callable) -> MeshInstance3D:
	if item not in _gear:
		var parts: Node3D = build.call()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		var colours := PackedColorArray()
		var indices := PackedInt32Array()
		_collect(parts, Transform3D.IDENTITY, vertices, normals, colours, indices)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colours
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_gear[item] = mesh
		parts.free()
	if _gear_material == null:
		_gear_material = ShaderMaterial.new()
		_gear_material.shader = load("res://shaders/gear.gdshader")
	var node := MeshInstance3D.new()
	node.mesh = _gear[item]
	node.material_override = _gear_material
	return node


static func _collect(node: Node3D, at: Transform3D, vertices: PackedVector3Array, normals: PackedVector3Array,
		colours: PackedColorArray, indices: PackedInt32Array) -> void:
	if node is MeshInstance3D:
		var arrays: Array = node.mesh.surface_get_arrays(0)
		var first := vertices.size()
		var turn := at.basis.inverse().transposed()
		for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			vertices.append(at * vertex)
			colours.append(node.get_meta("paint"))
		for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
			normals.append((turn * normal).normalized())
		for index: int in arrays[Mesh.ARRAY_INDEX]:
			indices.append(first + index)
	for child: Node3D in node.get_children():
		_collect(child, at * child.transform, vertices, normals, colours, indices)


static func _kettle_hat() -> Node3D:
	var hat := Node3D.new()
	var iron := Color("5f6265")
	var dome := SphereMesh.new()
	dome.radius = 0.134
	dome.height = 0.15
	dome.is_hemisphere = true
	dome.radial_segments = 20
	dome.rings = 6
	hat.add_child(_part(dome, iron, true))
	var brim := CylinderMesh.new()
	brim.top_radius = 0.134
	brim.bottom_radius = 0.215
	brim.height = 0.045
	brim.radial_segments = 20
	brim.rings = 1
	var edge := _part(brim, iron, true)
	edge.position.y = -0.018
	hat.add_child(edge)
	return hat


static func _pack() -> Node3D:
	var pack := Node3D.new()
	var roll := CapsuleMesh.new()
	roll.radius = 0.085
	roll.height = 0.46
	roll.radial_segments = 12
	roll.rings = 4
	var blanket := _part(roll, Color("6a5a48"))
	blanket.rotation.z = PI / 2
	pack.add_child(blanket)
	return pack


static func _quiver() -> Node3D:
	var quiver := Node3D.new()
	_span(quiver, Vector3(0, -0.26, 0), Vector3(0, 0.22, 0), 0.046, Color("4a2f1c"))
	for i in 5:
		var at := Vector3(cos(i * 1.257), 0, sin(i * 1.257)) * 0.026
		_span(quiver, at, at + Vector3(0, 0.33 + 0.02 * (i % 2), 0), 0.009, Color("c9bfa6"))
	return quiver


static func _buckler() -> Node3D:
	var shield := Node3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.15
	disc.bottom_radius = 0.165
	disc.height = 0.02
	disc.radial_segments = 20
	disc.rings = 1
	shield.add_child(_part(disc, Color("5f6265"), true))
	var boss := _ball(0.055, Color("5f6265"))
	boss.position.y = 0.01
	shield.add_child(boss)
	return shield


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


## The origin is where the hand grips, just below the crossguard.
static func _sword(length: float, width: float, guard: float, grip: float, basket := false) -> Node3D:
	var steel := Color("aeb4ba")
	var sword := Node3D.new()
	var mesh := PrismMesh.new()
	mesh.size = Vector3(width, length * 0.12, 0.010)
	var tip := _part(mesh, steel, true)
	tip.position.y = length * 0.94
	sword.add_child(tip)
	var flat := BoxMesh.new()
	flat.size = Vector3(width, length * 0.88, 0.010)
	var blade := _part(flat, steel, true)
	blade.position.y = length * 0.44
	sword.add_child(blade)
	_span(sword, Vector3(-guard / 2, 0, 0), Vector3(guard / 2, 0, 0), 0.010, Color("6d6a64"))
	_span(sword, Vector3(0, -grip, 0), Vector3.ZERO, 0.014, Color("3a2517"))
	var pommel := _ball(0.024, Color("6d6a64"))
	pommel.position.y = -grip - 0.01
	sword.add_child(pommel)
	if basket:
		for side: float in [-1.0, 1.0]:
			_span(sword, Vector3(0, 0.02, 0.045 * side), Vector3(guard * 0.42, -grip * 0.5, 0.03 * side), 0.005, steel)
			_span(sword, Vector3(guard * 0.42, -grip * 0.5, 0.03 * side), Vector3(0, -grip, 0), 0.005, steel)
	return sword


## An executioner's sword: broad, with a square end, because it was never meant to stab.
static func _headsman() -> Node3D:
	var steel := Color("8f9498")
	var sword := Node3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.066, 0.84, 0.010)
	var blade := _part(mesh, steel, true)
	blade.position.y = 0.42
	sword.add_child(blade)
	var groove := BoxMesh.new()
	groove.size = Vector3(0.016, 0.50, 0.013)
	var fuller := _part(groove, Color("5a5e62"), true)
	fuller.position.y = 0.27
	sword.add_child(fuller)
	_span(sword, Vector3(-0.10, 0, 0), Vector3(0.10, 0, 0), 0.012, Color("4c4a46"))
	_span(sword, Vector3(0, -0.23, 0), Vector3.ZERO, 0.015, Color("2a1a12"))
	var pommel := _ball(0.028, Color("4c4a46"))
	pommel.position.y = -0.24
	sword.add_child(pommel)
	return sword


static func _axe() -> Node3D:
	var axe := Node3D.new()
	_span(axe, Vector3(0, -0.28, 0), Vector3(0, 0.40, 0), 0.015, Color("6b4a2c"))
	var mesh := PrismMesh.new()
	mesh.size = Vector3(0.20, 0.17, 0.018)
	var head := _part(mesh, Color("8d9296"), true)
	head.position = Vector3(0, 0.36, 0.075)
	# The point of the wedge meets the handle, and the wide edge faces out.
	head.basis = Basis(Vector3.UP, Vector3.FORWARD, Vector3.LEFT)
	axe.add_child(head)
	return axe


static func _bill() -> Node3D:
	var bill := Node3D.new()
	var steel := Color("8d9296")
	_span(bill, Vector3(0, -0.95, 0), Vector3(0, 0.90, 0), 0.016, Color("6b4a2c"))
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.012, 0.30, 0.075)
	var blade := _part(mesh, steel, true)
	blade.position = Vector3(0, 1.02, 0.02)
	bill.add_child(blade)
	_span(bill, Vector3(0, 1.15, 0.05), Vector3(0, 1.17, 0.13), 0.013, steel)
	_span(bill, Vector3(0, 1.17, 0.13), Vector3(0, 1.09, 0.16), 0.010, steel)
	_span(bill, Vector3(0, 1.15, 0), Vector3(0, 1.34, 0), 0.010, steel)
	_span(bill, Vector3(0, 1.0, -0.01), Vector3(0, 1.0, -0.12), 0.009, steel)
	return bill


## A blackthorn stick, a little crooked, with a root knob and the stubs of thorns.
static func _shillelagh() -> Node3D:
	var stick := Node3D.new()
	var bark := Color("2b1a12")
	var points := [Vector3(0, -0.34, 0), Vector3(0.010, -0.05, 0.004), Vector3(-0.008, 0.25, -0.006), Vector3(0.006, 0.55, 0)]
	for i in 3:
		_span(stick, points[i], points[i + 1], 0.0125 + 0.002 * i, bark)
	for stub: Array in [[-0.20, 0.4], [-0.02, 2.6], [0.12, 4.4], [0.27, 1.3], [0.38, 3.5], [0.46, 5.6]]:
		var out := Vector3(cos(stub[1]), 0.5, sin(stub[1])) * 0.024
		var at := Vector3(0, stub[0], 0)
		_span(stick, at, at + out, 0.007, bark)
	for lump: Array in [[0.585, 0.044, 0.0], [0.600, 0.034, 0.026], [0.562, 0.030, -0.022]]:
		var knob := _ball(lump[1], bark)
		knob.position = Vector3(0.006 + lump[2], lump[0], lump[2] * 0.4)
		stick.add_child(knob)
	return stick


static func _boathook() -> Node3D:
	var pole := Node3D.new()
	var iron := Color("56524c")
	_span(pole, Vector3(0, -0.95, 0), Vector3(0, 0.95, 0), 0.017, Color("7a6a52"))
	_span(pole, Vector3(0, 0.92, 0), Vector3(0, 1.16, 0), 0.012, iron)
	var hook := [Vector3(0, 0.98, 0), Vector3(0, 1.02, 0.09), Vector3(0, 0.96, 0.15), Vector3(0, 0.87, 0.14)]
	for i in 3:
		_span(pole, hook[i], hook[i + 1], 0.011, iron)
	return pole


static func _ball(radius: float, colour: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	return _part(mesh, colour)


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


## Draws a pale shape over the figure that shows through walls and roofs.
func show_through(on: bool) -> void:
	if _ghost == null:
		_ghost = StandardMaterial3D.new()
		_ghost.albedo_color = Color(0.7, 0.85, 1.0, 0.45)
		_ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ghost.no_depth_test = true
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		part.material_overlay = _ghost if on else null

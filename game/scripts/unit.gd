class_name Unit
extends StaticBody3D
## A wizard or bandit. Holds its own state and placeholder model.

const RADIUS := 0.35
const HEIGHT := 1.75
const EYE := 1.55
const WALK_SPEED := 5.0

enum Team { WIZARDS, FOE }

var team: Team
var class_id: String
var title: String
var hp: int
var max_hp: int
var mp := Rules.MOVE_POINTS
var energy := Rules.MAX_ENERGY
var cooldowns := {}
var abilities: Array
var alive := true
var moving := false

var _model := Node3D.new()
var _arm := Node3D.new()
var _label := Label3D.new()
var _phase := randf() * TAU
var _time := 0.0


func setup(id: String, unit_team: Team, unit_title := "") -> void:
	var data: Dictionary = Rules.CLASSES[id]
	class_id = id
	team = unit_team
	title = unit_title if unit_title else data["title"]
	max_hp = data["hp"]
	hp = max_hp
	abilities = data["abilities"]
	collision_layer = 2
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = RADIUS
	capsule.height = HEIGHT
	shape.shape = capsule
	shape.position.y = HEIGHT / 2
	add_child(shape)
	_build_model(data["colour"])
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position.y = 2.75 if team == Team.WIZARDS else 2.15
	_label.font_size = 44
	_label.outline_size = 14
	_label.pixel_size = 0.006
	_label.no_depth_test = true
	add_child(_label)
	refresh_label()


func _part(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, colour: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.9
	node.material_override = material
	parent.add_child(node)
	return node


func _cone(bottom: float, top: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 9
	mesh.rings = 0
	return mesh


func _build_model(colour: Color) -> void:
	add_child(_model)
	var head := SphereMesh.new()
	head.radius = 0.17
	head.height = 0.36
	head.radial_segments = 10
	head.rings = 5
	_arm.position = Vector3(0.36, 1.1, 0)
	_model.add_child(_arm)
	_part(_model, head, Vector3(0, 1.52, 0), Color("c99f7c"))
	if team == Team.WIZARDS:
		_part(_model, _cone(0.38, 0.17, 1.35), Vector3(0, 0.68, 0), colour)
		_part(_model, _cone(0.36, 0.36, 0.04), Vector3(0, 1.65, 0), colour.darkened(0.25))
		_part(_model, _cone(0.2, 0.0, 0.6), Vector3(0, 1.95, 0), colour.darkened(0.25))
		_part(_arm, _cone(0.03, 0.03, 1.8), Vector3(0, -0.15, -0.1), Color("5b4330"))
	else:
		_part(_model, _cone(0.24, 0.28, 0.75), Vector3(0, 1.0, 0), colour)
		for x: float in [-0.13, 0.13]:
			_part(_model, _cone(0.09, 0.11, 0.65), Vector3(x, 0.32, 0), colour.darkened(0.35))
		_part(_model, _cone(0.21, 0.08, 0.25), Vector3(0, 1.68, 0), colour.darkened(0.2))
		var blade := BoxMesh.new()
		blade.size = Vector3(0.05, 0.05, 0.8) if class_id == "brute" else Vector3(0.04, 1.2, 0.08)
		_part(_arm, blade, Vector3(0, -0.1, -0.3), Color("b9bcc0") if class_id == "brute" else Color("5b4330"))


func _process(delta: float) -> void:
	if not alive:
		return
	_time += delta
	if moving:
		_model.position.y = absf(sin(_time * 11.0)) * 0.09
		_model.rotation.z = sin(_time * 11.0) * 0.07
		_arm.rotation.x = sin(_time * 11.0) * 0.4
	else:
		_model.position.y = 0.0
		_model.rotation.z = sin(_time * 1.6 + _phase) * 0.02
		_model.scale.y = 1.0 + sin(_time * 2.0 + _phase) * 0.012
		_arm.rotation.x = sin(_time * 1.3 + _phase) * 0.06


func eye() -> Vector3:
	return global_position + Vector3.UP * EYE


func face(point: Vector3) -> void:
	var flat := Vector3(point.x, global_position.y, point.z)
	if flat.distance_to(global_position) > 0.05:
		_model.look_at(flat, Vector3.UP)


func walk(path: PackedVector3Array) -> void:
	moving = true
	for i in range(1, path.size()):
		face(path[i])
		var tween := create_tween()
		tween.tween_property(self, "global_position", path[i], path[i].distance_to(path[i - 1]) / WALK_SPEED)
		await tween.finished
	moving = false


func swing() -> void:
	var tween := create_tween()
	tween.tween_property(_model, "rotation:x", -0.35, 0.12)
	tween.tween_property(_model, "rotation:x", 0.0, 0.18)
	await tween.finished


func start_turn() -> void:
	mp = Rules.MOVE_POINTS
	energy = minf(energy + Rules.ENERGY_PER_TURN, Rules.MAX_ENERGY)
	for id: String in cooldowns.keys():
		cooldowns[id] = maxi(0, cooldowns[id] - 1)


## Empty if the unit can use the ability now, otherwise the reason it can't.
func why_not(id: String) -> String:
	var ability: Dictionary = Rules.ABILITIES[id]
	if cooldowns.get(id, 0) > 0:
		return "ready in %d turns" % cooldowns[id] if cooldowns[id] > 1 else "ready next turn"
	if mp < ability["mp"]:
		return "not enough movement points"
	if energy < ability["energy"]:
		return "not enough energy"
	return ""


func pay(id: String) -> void:
	var ability: Dictionary = Rules.ABILITIES[id]
	mp -= ability["mp"]
	energy -= ability["energy"]
	if ability["cooldown"] > 0:
		cooldowns[id] = ability["cooldown"]


func change_hp(amount: int) -> void:
	hp = clampi(hp + amount, 0, max_hp)
	refresh_label()
	if hp == 0 and alive:
		alive = false
		collision_layer = 0
		_label.visible = false
		var tween := create_tween()
		tween.tween_property(_model, "rotation:x", PI / 2, 0.35)


func refresh_label() -> void:
	_label.text = "%s  %d/%d" % [title, hp, max_hp]
	_label.modulate = Color("bfe3ff") if team == Team.WIZARDS else Color("ffb3a1")

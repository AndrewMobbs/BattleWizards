class_name Horse
extends Node3D
## A rigged horse, made by art/horse. Kinds: riding (saddled), draught (in cart
## harness) and mare (in a halter). It faces -z and is about 2.4 m long.

static var _painted := {}

var _player: AnimationPlayer
var _resting := "idle"


## `offset` from 0 to 1 starts each horse at a different point of its rest.
func setup(kind: String, resting := "idle", offset := 0.0) -> void:
	var model: Node3D = load("res://models/horse/%s.glb" % kind).instantiate()
	# The model faces +z, and the game treats -z as forward.
	model.rotation.y = PI
	add_child(model)
	var body: MeshInstance3D = model.find_children("*", "MeshInstance3D")[0]
	body.material_override = _paint(kind)
	_player = model.find_children("*", "AnimationPlayer")[0]
	rest(resting)
	_player.seek(offset * _player.current_animation_length, true)


## Loops an animation: idle, graze, walk or trot.
func rest(action: String) -> void:
	_resting = action
	_player.play(action, 0.4)


## Rears once in fright, then goes back to what it was doing.
func take_fright() -> void:
	_player.play("rear", 0.15)
	_player.queue(_resting)


static func _paint(kind: String) -> ShaderMaterial:
	if kind not in _painted:
		var material := ShaderMaterial.new()
		material.shader = load("res://shaders/figure_painted.gdshader")
		material.set_shader_parameter("colour_map", load("res://models/horse/%s_colour.webp" % kind))
		material.set_shader_parameter("surface_map", load("res://models/horse/%s_surface.webp" % kind))
		_painted[kind] = material
	return _painted[kind]

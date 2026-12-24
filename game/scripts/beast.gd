class_name Beast
extends Node3D
## A creature of the old stories, made by art/beasts. It faces -z.
##
## Everything here moves in the same ways as a person: idle, walk, run, strike,
## hit and fall. Most also have a call: a howl, a rearing up or a breath.

## `scale` makes them as big as the stories say, because the models are made
## near the size of a person or a horse.
const KINDS := {
	"cu_sith": {"name": "Cù-sìth", "scale": 1.20},
	"varg": {"name": "Varg", "scale": 1.12},
	"boar": {"name": "Twrch Trwyth", "scale": 1.55},
	"kelpie": {"name": "Kelpie", "scale": 1.06},
	"nuckelavee": {"name": "Nuckelavee", "scale": 1.15},
	"lindworm": {"name": "Lindworm", "scale": 1.0},
	"troll": {"name": "Troll", "scale": 1.75},
	"redcap": {"name": "Redcap", "scale": 1.0},
}
const BLEND := 0.15

static var _painted := {}

var _player: AnimationPlayer
var _resting := "idle"


## `offset` from 0 to 1 starts each beast at a different point of its rest.
func setup(kind: String, offset := 0.0) -> void:
	var model: Node3D = load("res://models/beasts/%s.glb" % kind).instantiate()
	# The model faces +z, and the game treats -z as forward.
	model.rotation.y = PI
	model.scale = Vector3.ONE * KINDS[kind]["scale"]
	add_child(model)
	var body: MeshInstance3D = model.find_children("*", "MeshInstance3D")[0]
	body.material_override = _paint(kind)
	_player = model.find_children("*", "AnimationPlayer")[0]
	_player.animation_finished.connect(func(action: String) -> void:
		if action != "fall":
			rest(_resting))
	rest("idle")
	_player.seek(offset * _player.current_animation_length, true)


## Loops an animation until told otherwise: idle, walk or run.
func rest(action: String) -> void:
	_resting = action
	_player.play(action, BLEND)


## Plays an action once, then goes back to resting.
func act(action: String) -> void:
	_player.play(action, BLEND)


func can(action: String) -> bool:
	return _player.has_animation(action)


static func _paint(kind: String) -> ShaderMaterial:
	if kind not in _painted:
		var material := ShaderMaterial.new()
		material.shader = load("res://shaders/figure_painted.gdshader")
		material.set_shader_parameter("colour_map", load("res://models/beasts/%s_colour.webp" % kind))
		material.set_shader_parameter("surface_map", load("res://models/beasts/%s_surface.webp" % kind))
		_painted[kind] = material
	return _painted[kind]

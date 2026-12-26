class_name Beast
extends AnimatedModel
## A creature of the old stories, made by art/beasts. It faces -z.
##
## Everything here moves in the same ways as a person: idle, walk, run, strike,
## hit and fall. Most also have a call: a howl, a rearing up or a breath.

## `scale` makes them as big as the stories say, because the models are made
## near the size of a person or a horse.
const KINDS := {
	"cu_sith": {"scale": 1.20},
	"varg": {"scale": 1.12},
	"boar": {"scale": 1.55},
	"kelpie": {"scale": 1.06},
	"nuckelavee": {"scale": 1.15},
	"lindworm": {"scale": 1.0},
	"troll": {"scale": 1.75},
	"redcap": {"scale": 1.0},
}
## Seconds from the start of an action to the moment it takes effect.
const IMPACT := {"strike": 0.45, "call": 0.6}


## `offset` from 0 to 1 starts each beast at a different point of its rest.
func setup(kind: String, offset := 0.0) -> void:
	_load_model("res://models/beasts/%s.glb" % kind, KINDS[kind]["scale"])
	body.material_override = _paint("beasts/" + kind)
	_rest_after_actions()
	rest("idle")
	_player.seek(offset * _player.current_animation_length, true)


## Whatever it does at a distance comes out of its mouth.
func attack(action: String) -> float:
	action = "call" if action != "strike" and can("call") else "strike"
	act(action)
	return IMPACT[action]

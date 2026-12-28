class_name Beast
extends AnimatedModel
## A creature of the old stories, made by art/beasts. It faces -z.
##
## Everything here moves in the same ways as a person: idle, walk, run, strike,
## hit and fall. Most also have a call: a howl, a rearing up or a breath.

## The ground that they cover once they have fallen, before they are scaled.
const ON_ITS_SIDE := Rect2(-0.3, -0.8, 0.95, 1.7)
const ON_ITS_BACK := Rect2(-0.6, -0.3, 1.2, 1.4)
## `scale` makes them as big as the stories say, because the models are made
## near the size of a person or a horse. `lies` is for those that don't
## fall on their side.
const KINDS := {
	"cu_sith": {"scale": 1.20},
	"varg": {"scale": 1.12},
	"boar": {"scale": 1.55},
	"kelpie": {"scale": 1.06},
	"ceffyl_dwr": {"scale": 1.06},
	"aughisky": {"scale": 1.06},
	"nuckelavee": {"scale": 1.15},
	"lindworm": {"scale": 1.0, "lies": Rect2(-0.7, -3.0, 2.2, 6.4)},
	"troll": {"scale": 1.75, "lies": ON_ITS_BACK},
	"redcap": {"scale": 1.0, "lies": ON_ITS_BACK},
}
## Seconds from the start of an action to the moment it takes effect.
const IMPACT := {"strike": 0.45, "call": 0.6}


## `offset` from 0 to 1 starts each beast at a different point of its rest.
func setup(kind: String, offset := 0.0) -> void:
	var bigger: float = KINDS[kind]["scale"]
	_load_model("res://models/beasts/%s.glb" % kind, bigger)
	var covers: Rect2 = KINDS[kind].get("lies", ON_ITS_SIDE)
	lying = Rect2(covers.position * bigger, covers.size * bigger)
	body.material_override = _paint("beasts/" + kind)
	_rest_after_actions()
	rest("idle")
	_player.seek(offset * _player.current_animation_length, true)


## Whatever it does at a distance comes out of its mouth.
func attack(action: String) -> float:
	action = "call" if action != "strike" and can("call") else "strike"
	act(action)
	return IMPACT[action]

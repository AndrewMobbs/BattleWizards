class_name Horse
extends AnimatedModel
## A rigged horse, made by art/horse. Kinds: riding (saddled), draught (in cart
## harness) and mare (in a halter). It is about 2.4 m long, and can idle, graze,
## walk or trot.


## `offset` from 0 to 1 starts each horse at a different point of its rest.
func setup(kind: String, resting := "idle", offset := 0.0) -> void:
	blend = 0.4
	_load_model("res://models/horse/%s.glb" % kind)
	body.material_override = _paint("horse/" + kind)
	rest(resting)
	_player.seek(offset * _player.current_animation_length, true)


## Rears once in fright, then goes back to what it was doing.
func take_fright() -> void:
	_player.play("rear", 0.15)
	_player.queue(_resting)

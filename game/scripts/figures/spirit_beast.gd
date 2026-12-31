class_name SpiritBeast
extends AnimatedModel
## A Druid's fylgja: one of the animals of the land, or an eagle, as a shape of pale
## blue mist. It borrows the models of art/animals and art/beasts. Ordinary animals have
## no way to attack, so it springs at people as well.

## `scale` is as in Animal.KINDS, but the small ones are larger than life, so that the
## player can find them. `springs` is how far it goes for somebody and how high, in
## metres. `act` is what it does meanwhile, and how fast.
const KINDS := {
	"stag": {"model": "animals/stag", "scale": 1.28, "springs": Vector2(0.7, 0.25), "act": "run", "fast": 1.0},
	"wolf": {"model": "animals/wolf", "scale": 0.92, "springs": Vector2(0.8, 0.30), "act": "run", "fast": 1.0},
	"bear": {"model": "animals/bear", "scale": 1.15, "springs": Vector2(0.5, 0.0), "act": "start", "fast": 2.6},
	"fox": {"model": "animals/fox", "scale": 0.60, "springs": Vector2(0.8, 0.35), "act": "run", "fast": 1.0},
	"boar": {"model": "beasts/boar", "scale": 1.0, "springs": Vector2(0.5, 0.05), "act": "strike", "fast": 1.0},
	"eagle": {"springs": Vector2(0.6, -0.35), "act": "strike", "fast": 1.0},
}
## Seconds from the start of an attack until it lands, and until it is back.
const LANDS := 0.4
const OVER := 1.0

var _kind := ""


func setup(kind: String) -> void:
	_kind = kind
	blend = 0.25
	if "model" in KINDS[kind]:
		_load_model("res://models/%s.glb" % KINDS[kind]["model"], KINDS[kind]["scale"])
	else:
		var eagle := Eagle.new()
		add_child(eagle)
		_model = eagle
		body = eagle.trunk
		_player = eagle.player
	_rest_after_actions()
	rest("idle")
	turn_to_mist()


func attack(_action: String) -> float:
	var about: Dictionary = KINDS[_kind]
	var springs: Vector2 = about["springs"]
	_player.play(about["act"], blend, about["fast"])
	_freeze_if_hidden()
	if _aside:
		_aside.kill()
	_model.position = Vector3.ZERO
	_aside = create_tween()
	_aside.tween_property(_model, "position", Vector3(0, 0, springs.x * -0.2), LANDS * 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_aside.tween_property(_model, "position", Vector3(0, springs.y, -springs.x), LANDS * 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_aside.tween_property(_model, "position", Vector3.ZERO, OVER - LANDS).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
	_aside.tween_callback(func() -> void: rest(_resting))
	return LANDS

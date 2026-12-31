class_name SmokeBank
extends FogBank
## Smoke round something that is on fire. Nobody can see through it, as with
## fog, but it chokes people and doesn't put anything out. It grows with the fire, drifts a little
## with the wind, and clears once the fire has died down.

## Which way the wind blows it, and by how much of its width.
const DRIFT := Vector3(0.35, 0, 0.14)

var source: Blaze


func _init(in_battle: Battle, from: Blaze) -> void:
	super(in_battle, _place(in_battle, from), {"radius": _size(from), "turns": FOREVER}, false)
	source = from


func _draw() -> Node3D:
	return battle.fx.skies.smoke_bank(at, radius)


static func _size(blaze: Blaze) -> float:
	return clampf(1.2 + 0.55 * sqrt(blaze.alight.size()), Elements.SMOKE.x, Elements.SMOKE.y)


static func _place(battle_here: Battle, blaze: Blaze) -> Vector3:
	var p := blaze.middle() + DRIFT * _size(blaze)
	p.y = battle_here.map.surface_height(p)
	return p


## Keeps up with the fire.
func follow(blaze: Blaze) -> void:
	if blaze.alight.is_empty():
		return
	_become(_place(battle, blaze), _size(blaze))


func _become(middle: Vector3, wide: float) -> void:
	if middle.distance_to(at) < 0.3 and absf(wide - radius) < 0.1:
		return
	at = middle
	radius = wide
	battle.fx.skies.disperse(view)
	view = _draw()
	battle.lingering.add_child(view)
	show_on_floor()


## With nothing to feed it, it thins out over the next turn.
func burned_out() -> void:
	turns = 2
	_become(at + DRIFT * radius, maxf(1.0, radius * 0.6))


func smothers_fire() -> bool:
	return false


func describe(p: Vector3) -> String:
	return "Smoke: nobody can see through it\nStarting a turn here costs %s energy, and gives none back" % String.num(Elements.SMOKE_CHOKES, 1).trim_suffix(".0") if covers(p) else ""


## The fire would only make more of it.
func is_scattered_by(_blast: Vector3) -> bool:
	return false


## Nobody can see through it, so it is looked for wherever fog is.
func kind() -> Script:
	return FogBank


func keeps_off_crows() -> String:
	return "smoke"

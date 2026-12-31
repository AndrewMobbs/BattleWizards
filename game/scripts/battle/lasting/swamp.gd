class_name Swamp
extends LastingSpell

var at := Vector3.ZERO
var radius := 0.0
## A strip reaches this far to either side of its middle. Most are round.
var along := Vector3.ZERO
## How far it has spread so far, for the picture.
var spread := 0.0
## Whether the land made it, and no spell.
var natural := false


func _init(in_battle: Battle, middle: Vector3, wide: float, by_nature: bool, reaching := Vector3.ZERO) -> void:
	super(in_battle)
	at = middle
	radius = wide
	natural = by_nature
	along = reaching
	view = Reeds.at(_firm_footing())


func covers(p: Vector3) -> bool:
	return gap_to(p) < 0.0


## Metres from its edge, or less than 0 inside it.
func gap_to(p: Vector3) -> float:
	return Paths.from_stretch(p, at, along) - radius


func describe(p: Vector3) -> String:
	if not battle.nav.is_mired(p):
		return ""
	return battle.lingering.slowness("Swamp", Elements.MIRE_COST)


func smothers_fire() -> bool:
	return true


## A wet floor doesn't save the walls.
func soaks(_p: Vector3) -> bool:
	return false


## Dries out, and goes up in steam, which hides people for a turn as fog does.
func heat(points: PackedVector3Array, reach: float) -> bool:
	if not Array(points).any(func(p: Vector3) -> bool: return gap_to(p) < reach):
		return false
	battle.lingering.remove(self)
	battle.lingering.spread_fog(at, {"radius": radius + along.length() / 2.0 + 0.5, "turns": 1})
	return true


func change_ground() -> void:
	battle.lingering.find_slow_ground()
	battle.lingering.paint_swamps()
	for light: BogLight in battle.lingering.of(BogLight).duplicate():
		light.keep_to_bog()


## Grows from nothing to its full size.
func well_up() -> void:
	var tween := view.create_tween().set_parallel()
	tween.tween_method(func(size: float) -> void:
		spread = size
		battle.lingering.paint_swamps(), spread, radius, 0.8)
	tween.tween_property(view, "scale:y", 1.0, 0.8).from(0.01)


## Places for reeds to grow: anywhere in the swamp, thicker towards the edge.
func _firm_footing() -> PackedVector3Array:
	var places := PackedVector3Array()
	for i in 80:
		var p := at + Vector3(radius * sqrt(randf_range(0.03, 0.8)), 0, 0).rotated(Vector3.UP, randf() * TAU)
		if along:
			p += along * randf_range(-1.0, 1.0)
		if battle.map.is_soft(p):
			p.y = battle.map.surface_height(p)
			places.append(p)
	return places

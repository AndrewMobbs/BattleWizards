class_name Swamp
extends LastingSpell

var at := Vector3.ZERO
var radius := 0.0
## How far it has spread so far, for the picture.
var spread := 0.0
## Whether the land made it, and no spell.
var natural := false


func _init(in_battle: Battle, middle: Vector3, wide: float, by_nature: bool) -> void:
	super(in_battle)
	at = middle
	radius = wide
	natural = by_nature
	view = Reeds.at(_firm_footing())


func covers(p: Vector3) -> bool:
	return Paths.across(p, at) < radius


func describe(p: Vector3) -> String:
	if not battle.nav.is_mired(p):
		return ""
	if battle.selected and battle.selected.is_at_home_in_water():
		return "Swamp: doesn't slow %s" % battle.selected.title
	return "Swamp: %d times the movement to cross" % roundi(Elements.MIRE_COST)


func smothers_fire() -> bool:
	return true


## A wet floor doesn't save the walls.
func soaks(_p: Vector3) -> bool:
	return false


## Dries out, and goes up in steam, which hides people for a turn as fog does.
func heat(points: PackedVector3Array, reach: float) -> bool:
	if not Array(points).any(func(p: Vector3) -> bool: return Paths.across(p, at) < radius + reach):
		return false
	battle.lingering.remove(self)
	battle.lingering.spread_fog(at, {"radius": radius + 0.5, "turns": 1})
	return true


func change_ground() -> void:
	battle.lingering.find_mire()
	battle.lingering.paint_swamps()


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
		if battle.map.is_soft(p):
			p.y = battle.map.surface_height(p)
			places.append(p)
	return places

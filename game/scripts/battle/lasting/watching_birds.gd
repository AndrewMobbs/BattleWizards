class_name WatchingBirds
extends LastingSpell

var caster: Unit
var at := Vector3.ZERO
var radius := 0.0


func _init(in_battle: Battle, by: Unit, middle: Vector3, data: Dictionary) -> void:
	super(in_battle)
	caster = by
	at = middle
	radius = data["radius"]
	turns = data["turns"]
	view = battle.fx.skies.birds(at, radius)


## They look down from above, so height makes no difference.
func covers(p: Vector3) -> bool:
	return Paths.across(p, at) < radius


func describe(p: Vector3) -> String:
	return "Watched by %s: %s" % ["birds" if caster.team == Unit.Team.WIZARDS else "the enemy's birds", left()] if covers(p) else ""

class_name SwampSpell
extends GroundSpell
## Turns the ground to swamp.


func colour() -> Color:
	return Overlays.CALM_COLOUR


func height(_radius: float) -> float:
	return 0.6


func unfit(cast: Cast) -> String:
	return "" if cast.battle.map.is_soft(cast.point) else "Only grass and soil turn to swamp"


func happen(cast: Cast) -> void:
	cast.battle.lingering.make_swamp(cast.point, cast.data["radius"])
	cast.battle.hud.say("The ground turns to swamp")
	await cast.battle.get_tree().create_timer(0.8).timeout


func describe(_cast: Cast) -> String:
	return "Turn the ground to swamp, which takes %d times the movement to cross" % roundi(Elements.MIRE_COST)


func options(cast: Cast, wizards: Array[Unit]) -> Array[Cast]:
	var dry: Array[Unit] = wizards.filter(func(wizard: Unit) -> bool: return not cast.battle.nav.is_mired(wizard.global_position))
	return over_crowds(cast, dry, 26.0)

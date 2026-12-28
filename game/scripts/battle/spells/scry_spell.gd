class_name ScrySpell
extends GroundSpell
## Birds that watch a place from above, and tell the caster what they see.


func colour() -> Color:
	return Overlays.CALM_COLOUR


func height(_radius: float) -> float:
	return Elements.FOG_HEIGHT


func happen(cast: Cast) -> void:
	var battle := cast.battle
	var before := battle.watch.spotted.duplicate()
	battle.lingering.scry(cast.unit, cast.point, cast.data)
	battle.watch.look()
	if cast.unit.team == Unit.Team.FOE:
		battle.hud.say("Birds gather overhead, and watch the squad")
	else:
		# Others may have dropped out of sight, so the totals can't be compared.
		var found := battle.watch.spotted.keys().filter(func(foe: Unit) -> bool: return foe not in before).size()
		battle.hud.say("The birds find no new enemies" if found == 0 else "The birds find %s" % Words.count(found, "enemy", "enemies"))
	await battle.get_tree().create_timer(0.6).timeout


func describe(_cast: Cast) -> String:
	return "See everyone in this area, even indoors, until the end of your next turn"


## For when they can see nobody, but have an idea of where to look.
func options(cast: Cast, wizards: Array[Unit]) -> Array[Cast]:
	var found: Array[Cast] = []
	var leads := cast.battle.watch.leads(cast.unit)
	if wizards.is_empty() and not leads.is_empty():
		found.append(cast.at(leads[0]).valued(70.0))
	return found

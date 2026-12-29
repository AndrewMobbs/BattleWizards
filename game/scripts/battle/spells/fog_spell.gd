class_name FogSpell
extends GroundSpell
## A bank of fog that nobody can see through.


func colour() -> Color:
	return Overlays.CALM_COLOUR


func height(_radius: float) -> float:
	return Elements.FOG_HEIGHT


func happen(cast: Cast) -> void:
	cast.battle.lingering.spread_fog(cast.point, cast.data, cast.unit.team == Unit.Team.WIZARDS)
	cast.battle.hud.say("Fog rolls in")
	await cast.battle.get_tree().create_timer(0.6).timeout


func show(cast: Cast, refused: bool) -> void:
	super(cast, refused)
	if not refused and cast.battle.fires.is_burning_near(cast.point, cast.data["radius"]):
		cast.battle.overlays.show_dousing(cast.point, cast.data["radius"])


func describe(cast: Cast) -> String:
	return "Fog that nobody can see through, for %d turns\nEnemies who see it will be wary of it" % cast.data["turns"]


## Someone who is leaving hides behind it.
func options(cast: Cast, wizards: Array[Unit]) -> Array[Cast]:
	var found: Array[Cast] = []
	if cast.unit.leaving:
		found.append(cast.at(cast.unit.global_position).valued(90.0))
	found.append_array(over_crowds(cast, wizards, 24.0))
	return found

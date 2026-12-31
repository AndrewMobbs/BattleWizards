class_name FloodSpell
extends GroundSpell
## Raises a river, pond or moat over its banks for a while. It takes hold of the
## nearest water to wherever it is aimed.

## What it is worth to an enemy to have a wizard carried off, or up to their knees.
const CARRIED_OFF := 26.0
const WADING := 10.0


func colour() -> Color:
	return Overlays.CALM_COLOUR


func height(_radius: float) -> float:
	return 0.6


func landing(cast: Cast) -> Vector3:
	var water := Inundation.water_near(cast.battle.map, cast.point)
	return cast.point if water == Vector3.INF else water


func unfit(cast: Cast) -> String:
	var map := cast.battle.map
	if Inundation.water_near(map, cast.point) == Vector3.INF:
		return "The water is frozen" if map is CountryMap and (map as CountryMap).is_frozen() else "Needs a river, pond or moat within %d m" % Inundation.NEAR
	return "" if _waters(cast).is_worth_it() else "The banks are too high here"


func happen(cast: Cast) -> void:
	var battle := cast.battle
	var flood := Flood.new(battle, _waters(cast), cast.data["turns"])
	battle.lingering.add(flood)
	battle.watch.noise(cast.point, Senses.BLAST_NOISE, cast.point)
	battle.map.startle(flood.waters.at, flood.waters.radius * 1.5)
	battle.hud.say("The water rises over its banks")
	await battle.get_tree().create_timer(FloodView.RISES).timeout
	await flood.settle()


func show(cast: Cast, refused: bool) -> void:
	if refused:
		super(cast, refused)
	else:
		cast.battle.overlays.show_waters(cast.battle.map, _waters(cast.faded()))


func describe(cast: Cast) -> String:
	var lines := PackedStringArray()
	lines.append("Raises the water for %d turns, and leaves marsh on the land" % cast.data["turns"])
	lines.append("Dark: too deep to cross. Pale: %d times the movement" % roundi(Elements.WADE_COST))
	for unit in _carried_off(cast):
		if unit.spotted:
			var cost := "" if unit.is_at_home_in_water() else ", who loses half of their next move"
			lines.append("%sCarries off %s%s" % ["ALLY: " if unit.team == Unit.Team.WIZARDS else "", unit.title, cost])
	return "\n".join(lines)


func options(cast: Cast, wizards: Array[Unit]) -> Array[Cast]:
	var found: Array[Cast] = []
	for wizard in wizards:
		var aimed := cast.at(wizard.global_position)
		if aimed.problem():
			continue
		var worth := 0.0
		for unit in cast.battle.units:
			if not unit.alive or unit.team == Unit.Team.COMMONS or unit.is_at_home_in_water():
				continue
			var harm := CARRIED_OFF if _waters(aimed).drowns(unit.global_position) else WADING if _waters(aimed).wets(unit.global_position) else 0.0
			worth += harm if unit in wizards else -harm if unit.team == cast.unit.team else 0.0
		found.append(aimed.valued(worth))
	return found


func _waters(cast: Cast) -> Inundation:
	return cast.battle.lingering.waters_from(landing(cast), cast.data["radius"])


## Everyone who stands where it will be too deep.
func _carried_off(cast: Cast) -> Array[Unit]:
	var waters := _waters(cast)
	return cast.battle.units.filter(func(unit: Unit) -> bool: return unit.alive and waters.drowns(unit.global_position))

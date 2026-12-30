class_name PersonSpell
extends Spell
## A spell or a blow aimed at somebody.


func problem(cast: Cast) -> String:
	var friendly := Abilities.is_at(cast.data, Abilities.At.FRIEND)
	if cast.target == null or not cast.target.alive:
		return "Choose a target"
	if cast.target.team == Unit.Team.COMMONS:
		return "%s has no part in this" % cast.target.title
	if friendly and cast.target.double_of:
		return "There is nobody there, only a likeness"
	if friendly and cast.target.bound_to:
		return "That does nothing for a spirit"
	if (cast.target.team == cast.unit.team) != friendly:
		return "Choose an ally" if friendly else "Choose an enemy"
	if cast.strength() <= 0.0:
		return OUT_OF_RANGE
	var refused := unfit(cast)
	return refused if refused or friendly else _blocked(cast)


## Why it would do nothing to them, or empty if it would do something.
func unfit(_cast: Cast) -> String:
	return ""


## What stops it from reaching an enemy.
func _blocked(cast: Cast) -> String:
	var aim := cast.battle.aim
	if cast.data.get("guided", false) and cast.target.scried and aim.clear_shot(cast.unit, cast.data, cast.target) <= 0.0:
		return "No line of sight. An Augur within %d m could guide it" % Rules.GUIDE_REACH
	if aim.chance(cast.unit, cast.id, cast.target) <= 0.0 or not cast.target.spotted:
		return "No line of sight"
	return ""


## Says so if an Augur is guiding it.
func guide(cast: Cast) -> String:
	return "\nGuided by the Augur" if cast.battle.aim.is_guided(cast.unit, cast.data, cast.target) else ""


func chance(cast: Cast) -> int:
	return roundi(cast.battle.aim.chance(cast.unit, cast.id, cast.target) * 100)


## Ways to help their own side, for those who need it this much and can be seen.
func on_friends(cast: Cast, need: Callable) -> Array[Cast]:
	var found: Array[Cast] = []
	for friend in cast.battle.living(cast.unit.team):
		var much: float = need.call(friend)
		if friend.alert and much > 0.0 and cast.battle.aim.exposure_of(cast.unit.eye(), friend) > 0.0:
			found.append(cast.at(friend.global_position, friend).valued(much))
	return found

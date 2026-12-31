class_name FrightSpell
extends StrikeSpell
## Takes somebody's nerve, and not their health.


func harm(data: Dictionary, target: Unit) -> float:
	return minf(data["fright"], target.nerve.left) * Bands.WORTH_OF_FRIGHT


func most_harm(data: Dictionary) -> float:
	return data["fright"] * Bands.WORTH_OF_FRIGHT


func unfit(cast: Cast) -> String:
	return "It knows no fear" if cast.target.nerve.fearless and not (_daunts(cast) and cast.target.animal) else ""


func landed(cast: Cast) -> void:
	var battle := cast.battle
	var target := cast.target
	battle.hud.say("%s unsettles %s" % [cast.unit.title, target.title])
	battle.fx.floating_text(chest(target), "-%d nerve" % roundi(_taken(cast)), Color("c9a2ff"))
	var was_broken := target.nerve.broken
	battle.morale.frighten(target, cast.data["fright"], _daunts(cast), true)
	if target.nerve.broken and not was_broken:
		cast.unit.master().deeds += Growth.DEED_ROUT


func describe(cast: Cast) -> String:
	var target := cast.target
	var breaks := target.nerve.left - cast.battle.morale.felt(target, cast.data["fright"], true) <= Nerve.BREAKING_POINT
	return "%s: %d%% to take %d of their %d nerve%s" % [target.title, chance(cast), roundi(_taken(cast)), roundi(target.nerve.left), ", enough to break them" if breaks else ""] + guide(cast)


## Whether it reaches the animals that fear nothing else, as a fylgja does.
static func _daunts(cast: Cast) -> bool:
	return cast.data.get("daunts", false)


func _taken(cast: Cast) -> float:
	return minf(cast.target.nerve.left, cast.battle.morale.felt(cast.target, cast.data["fright"], true))

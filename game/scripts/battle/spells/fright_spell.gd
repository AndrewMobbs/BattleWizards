class_name FrightSpell
extends StrikeSpell
## Takes somebody's nerve, and not their health.


func colour(_data: Dictionary) -> Color:
	return Color(0.45, 0.2, 0.7)


func harm(data: Dictionary, target: Unit) -> float:
	return minf(data["fright"], target.nerve) * Rules.WORTH_OF_FRIGHT


func most_harm(data: Dictionary) -> float:
	return data["fright"] * Rules.WORTH_OF_FRIGHT


func unfit(cast: Cast) -> String:
	return "It knows no fear" if cast.target.fearless else ""


func landed(cast: Cast) -> void:
	var battle := cast.battle
	var target := cast.target
	battle.hud.say("%s unsettles %s" % [cast.unit.title, target.title])
	battle.fx.burst(chest(target), colour(cast.data), 16, 2.0, 0.15, 0.8)
	battle.fx.floating_text(chest(target), "-%d nerve" % roundi(_taken(cast)), Color("c9a2ff"))
	var was_broken := target.broken
	battle.morale.frighten(target, cast.data["fright"])
	if target.broken and not was_broken:
		cast.unit.deeds += Rules.DEED_ROUT


func describe(cast: Cast) -> String:
	var target := cast.target
	var breaks := target.nerve - cast.battle.morale.felt(target, cast.data["fright"]) <= Rules.BREAKING_POINT
	return "%s: %d%% to take %d of their %d nerve%s" % [target.title, chance(cast), roundi(_taken(cast)), roundi(target.nerve), ", enough to break them" if breaks else ""] + guide(cast)


func _taken(cast: Cast) -> float:
	return minf(cast.target.nerve, cast.battle.morale.felt(cast.target, cast.data["fright"]))

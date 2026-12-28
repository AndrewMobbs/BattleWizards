class_name FlySpell
extends PersonSpell
## Lets a friend within arm's reach, or the caster, fly instead of walking the
## next time they move. See Flying.


func unfit(cast: Cast) -> String:
	if cast.target.flying > 0:
		return "Can already fly"
	return "Hands full" if cast.target.dragging else ""


func happen(cast: Cast) -> void:
	cast.target.flying = cast.data["turns"]
	cast.battle.hud.say("%s can fly, once" % cast.target.title)
	await cast.battle.fx.bolts.wind.whirl(cast.target.global_position)


func describe(cast: Cast) -> String:
	var mp: float = cast.target.mp - (cast.data["mp"] if cast.target == cast.unit else 0.0)
	return "%s can fly up to %d m this turn, over anything\nIt lasts for one flight, until the end of the next turn" % [cast.target.title, floori(Rules.max_flight(mp))]

class_name HeartenSpell
extends PersonSpell
## Gives a friend back their nerve.


func unfit(cast: Cast) -> String:
	return "Already steady" if cast.target.nerve.left >= cast.target.nerve.most else ""


func happen(cast: Cast) -> void:
	cast.battle.fx.burst(cast.target.global_position + Vector3.UP, Color(0.75, 0.55, 1.0), 25, 2.5, 0.2, 0.8)
	cast.battle.morale.steady(cast.target, cast.data["heart"])
	cast.battle.hud.say("%s is steadied" % cast.target.title)


func describe(cast: Cast) -> String:
	return "Steady %s" % cast.target.title


func options(cast: Cast, _wizards: Array[Unit]) -> Array[Cast]:
	return on_friends(cast, func(friend: Unit) -> float: return 60.0 if friend.nerve.broken else 48.0 if friend.nerve.is_shaken() else 0.0)

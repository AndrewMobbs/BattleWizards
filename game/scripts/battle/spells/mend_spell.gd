class_name MendSpell
extends PersonSpell
## Gives a friend back some of their health.

## How much a point of health given back is worth to an enemy, next to one taken
## away.
const WORTH := 2.0


func unfit(cast: Cast) -> String:
	return "Already at full health" if cast.target.hp == cast.target.max_hp else ""


func happen(cast: Cast) -> void:
	var fx := cast.battle.fx
	var given := _given(cast, cast.target)
	fx.burst(cast.target.global_position + Vector3.UP, Color(0.4, 0.8, 0.9), 25, 2.5, 0.2, 0.8)
	fx.floating_text(cast.target.eye(), "+%d" % given, Color("9ff0c0"))
	cast.unit.deeds += given * Growth.DEED_PER_HEALTH_MENDED
	cast.target.change_hp(given)


func describe(cast: Cast) -> String:
	return "Heal %s for %d" % [cast.target.title, _given(cast, cast.target)]


func options(cast: Cast, _wizards: Array[Unit]) -> Array[Cast]:
	return on_friends(cast, func(friend: Unit) -> float: return WORTH * _given(cast, friend) + (15.0 if friend.chosen else 0.0))


func _given(cast: Cast, to: Unit) -> int:
	return mini(cast.data["damage"], to.max_hp - to.hp)

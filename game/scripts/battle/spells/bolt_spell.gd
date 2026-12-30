class_name BoltSpell
extends StrikeSpell
## A bolt that does something to the place where it lands as well as to people. It
## can be aimed at things with nobody there.


## Why it would do nothing to the place that it is aimed at, or empty if it would.
func useless(_cast: Cast) -> String:
	return ""


func problem(cast: Cast) -> String:
	if cast.target:
		return super(cast)
	return OUT_OF_RANGE if cast.strength() <= 0.0 else useless(cast)


## On whoever it is aimed at, or else the first thing that it meets on the way.
func landing(cast: Cast) -> Vector3:
	if cast.target:
		return cast.battle.aim.mark(cast.unit.eye(), cast.target)
	return cast.battle.aim.first_met(cast.unit.eye(), cast.point)


func happen(cast: Cast) -> void:
	if cast.target:
		await super(cast)
		return
	await loose(cast, landing(cast), true)
	await cast.battle.attack_shown()

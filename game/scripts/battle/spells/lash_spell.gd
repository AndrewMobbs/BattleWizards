class_name LashSpell
extends StrikeSpell
## A lash of seawater. It also puts out any fire near where it lands, and can be
## aimed at one with nobody there.


func problem(cast: Cast) -> String:
	if cast.target:
		return super(cast)
	if cast.strength() <= 0.0:
		return OUT_OF_RANGE
	return "" if cast.battle.fires.is_burning_near(_landing(cast), cast.faded().data["douses"]) else "Choose an enemy, or a fire to put out"


## On whoever it is aimed at, or else the first thing that it meets on the way.
func _landing(cast: Cast) -> Vector3:
	if cast.target:
		return cast.battle.aim.mark(cast.unit.eye(), cast.target)
	return cast.battle.aim.first_met(cast.unit.eye(), cast.point)


func happen(cast: Cast) -> void:
	if cast.target:
		await super(cast)
		return
	await loose(cast, _landing(cast), true)
	await cast.battle.attack_shown()


## Water puts out fire wherever it ends up, whether or not it hit anyone.
func loose(cast: Cast, to: Vector3, hit: bool) -> void:
	await super(cast, to, hit)
	if cast.battle.fires.douse(to, cast.data["douses"]):
		cast.battle.fx.fire.steam(to, cast.data["douses"])


## Where there is no fire to put out, it is aimed like any other bolt.
func show(cast: Cast, refused: bool) -> void:
	var at := _landing(cast)
	if not refused and cast.battle.fires.is_burning_near(at, cast.data["douses"]):
		cast.battle.overlays.show_dousing(at, cast.data["douses"])


func describe(cast: Cast) -> String:
	if cast.target:
		return super(cast)
	return "\n".join(PackedStringArray(["Puts out the fire within %.1f m" % cast.data["douses"]]) + cast.battle.fires.outlook())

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


## The first thing that it meets on the way.
func _landing(cast: Cast) -> Vector3:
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


func show(cast: Cast, refused: bool) -> void:
	if not refused:
		cast.battle.overlays.show_dousing(_landing(cast), cast.data["douses"])


func describe(cast: Cast) -> String:
	if cast.target:
		return super(cast)
	return "\n".join(PackedStringArray(["Puts out the fire within %.1f m" % cast.data["douses"]]) + cast.battle.fires.outlook())

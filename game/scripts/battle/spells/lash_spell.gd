class_name LashSpell
extends BoltSpell
## A lash of seawater. It also puts out any fire near where it lands, and can be
## aimed at one with nobody there.


func useless(cast: Cast) -> String:
	return "" if cast.battle.fires.is_burning_near(landing(cast), cast.faded().data["douses"]) else "Choose an enemy, or a fire to put out"


## Water puts out fire wherever it ends up, whether or not it hit anyone.
func loose(cast: Cast, to: Vector3, hit: bool) -> void:
	await super(cast, to, hit)
	if cast.battle.fires.douse(to, cast.data["douses"]):
		cast.battle.fx.fire.steam(to, cast.data["douses"])


## Where there is no fire to put out, it is aimed like any other bolt.
func show(cast: Cast, refused: bool) -> void:
	var at := landing(cast)
	if not refused and cast.battle.fires.is_burning_near(at, cast.data["douses"]):
		cast.battle.overlays.show_dousing(at, cast.data["douses"])


func describe(cast: Cast) -> String:
	if cast.target:
		return super(cast)
	return "\n".join(PackedStringArray(["Puts out the fire within %.1f m" % cast.data["douses"]]) + cast.battle.fires.outlook())

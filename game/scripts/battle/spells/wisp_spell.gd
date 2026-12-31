class_name WispSpell
extends GroundSpell
## Calls up a will-o'-the-wisp over a bog. See BogLight.

## What it is worth to lead one enemy astray, in health, when a simulated player is
## choosing. Those who are as near as this would only be there sooner.
const WORTH := 14.0
const TOO_NEAR := 4.0


func colour() -> Color:
	return Overlays.CALM_COLOUR


func height(_radius: float) -> float:
	return Unit.HEIGHT * BogLight.STATURE


func unfit(cast: Cast) -> String:
	if not cast.battle.nav.is_mired(cast.point):
		return "Only in a bog or a swamp"
	var in_the_way := func(unit: Unit) -> bool: return unit.is_known() and unit.global_position.distance_to(cast.point) < BogLight.REACH
	return "Somebody is standing there" if cast.battle.living(Unit.Team.FOE).any(in_the_way) else ""


func happen(cast: Cast) -> void:
	var battle := cast.battle
	battle.lingering.add(BogLight.new(battle, battle.nav.ground_below(cast.point), cast.data))
	battle.hud.say("A light beckons over the bog")
	await battle.get_tree().create_timer(Wisp.KINDLES).timeout


func show(cast: Cast, refused: bool) -> void:
	super(cast, refused)
	if refused:
		return
	for pull: BogLight.Pull in [BogLight.Pull.SURE, BogLight.Pull.PERHAPS]:
		cast.battle.overlays.warn(_known(cast, pull), Overlays.CALM_COLOUR, "Drawn" if pull == BogLight.Pull.SURE else "Perhaps")


func describe(cast: Cast) -> String:
	var sure := _known(cast, BogLight.Pull.SURE).size()
	var perhaps := _known(cast, BogLight.Pull.PERHAPS).size()
	var lines := PackedStringArray(["Draws %s who can see it, through fog too" % (Words.count(sure, "known enemy", "known enemies") if sure else "nobody you know of")])
	if perhaps:
		lines.append("%d more may know the old tales, and pay it no heed" % perhaps)
	lines.append("Goes out when one of them reaches it, or after %s" % Words.count(cast.data["turns"], "turn"))
	return "\n".join(lines)


## The enemy have no use for it. This is for the simulated player.
func options(cast: Cast, foes: Array[Unit]) -> Array[Cast]:
	var found: Array[Cast] = []
	if cast.unit.team == Unit.Team.FOE:
		return found
	for swamp: Swamp in cast.battle.lingering.of(Swamp):
		if not cast.battle.nav.is_mired(swamp.at):
			continue
		var is_led_astray := func(foe: Unit) -> bool:
			return foe.global_position.distance_to(swamp.at) > TOO_NEAR and BogLight.pull_from(cast.battle, swamp.at, foe) == BogLight.Pull.SURE
		found.append(cast.at(cast.battle.nav.ground_below(swamp.at)).valued(foes.filter(is_led_astray).size() * WORTH))
	return found


## The enemies that the player knows of who would feel it.
static func _known(cast: Cast, pull: BogLight.Pull) -> Array[Unit]:
	return cast.battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return foe.is_known() and BogLight.pull_from(cast.battle, cast.point, foe) == pull)

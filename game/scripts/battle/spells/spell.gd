class_name Spell
extends RefCounted
## What one kind of ability does: when it is allowed, what happens, what the
## player is told and shown beforehand, and when an enemy would choose it.
##
## There is one of each kind, which remembers nothing. All that it needs is in
## the Cast. To add a kind, extend this or a class nearer to it, and name it in
## Abilities.KINDS and in Spells.

const OUT_OF_RANGE := "Out of range"


## Why this can't be aimed as it is, or empty if it can.
func problem(_cast: Cast) -> String:
	return ""


## How far it has to reach.
func gap(cast: Cast) -> float:
	return cast.unit.global_position.distance_to(cast.where())


## Does it. The cast has already been weakened by the distance and paid for.
func happen(_cast: Cast) -> void:
	pass


## What it would do, at the strength it has left.
func describe(_cast: Cast) -> String:
	return ""


## What the player should think twice about, or empty. They have to click again.
func doubt(_cast: Cast) -> String:
	return ""


## Draws where it would take effect.
func show(_cast: Cast, _refused: bool) -> void:
	pass


## Every villager that it might hit by mistake, whether or not the caster knows
## that they are there.
func bystanders(_cast: Cast) -> Array[Unit]:
	return []


## What it would bring down.
func falling(_cast: Cast) -> Array[Piece]:
	return []


## The parts of buildings and scenery that it would set alight, by their numbers
## in Kindling.
func kindling(_cast: Cast) -> PackedInt32Array:
	return PackedInt32Array()


## Says what would catch fire.
static func on_fire(battle: Battle, caught: PackedInt32Array) -> PackedStringArray:
	var lines := PackedStringArray()
	for index in caught:
		var line := "Sets fire to the %s" % battle.fires.thing_of(index).called
		if line not in lines:
			lines.append(line)
	return lines


## Everyone that it is sure to hurt, for those that are meant to hurt people.
func meant_for(_cast: Cast) -> Array[Unit]:
	return []


## A wizard won't turn a spell on villagers when there is no enemy among them.
func _only_bystanders(cast: Cast) -> String:
	var known := cast.battle.commons.known_among(meant_for(cast))
	if known.is_empty() or meant_for(cast).any(func(unit: Unit) -> bool: return unit.team == Unit.Team.FOE and unit.spotted):
		return ""
	return "There is no enemy there, only bystanders: " + Commons.names(known)


## What harm to somebody is worth to whoever casts this, in health.
static func gain_from(cast: Cast, unit: Unit, harm: float) -> float:
	if unit.team == cast.unit.team:
		return -harm * Bands.OWN_SIDE
	if unit.team == Unit.Team.COMMONS:
		return -harm * Faction.SIDES[cast.battle.setup.mission.enemy if cast.battle.setup.mission else Faction.FOE]["care"]
	return harm


static func villagers_among(units: Array) -> Array[Unit]:
	var found: Array[Unit] = []
	found.assign(units.filter(func(unit: Unit) -> bool: return unit.team == Unit.Team.COMMONS))
	return found


## The ways in which an enemy might use this now, each with its worth in health.
## `cast` isn't aimed at anything yet. Plain attacks aren't among them.
func options(_cast: Cast, _wizards: Array[Unit]) -> Array[Cast]:
	return []


## Shows what would happen, and returns the words for it.
func preview(cast: Cast) -> String:
	var refused := cast.problem()
	show(cast, refused != "")
	if refused == OUT_OF_RANGE:
		return "%s: %.0f m away, dies out at %.0f m" % [refused, gap(cast), Abilities.furthest(cast.data)]
	if refused:
		return refused
	var text := describe(cast.faded()) + cast.battle.commons.warn(cast.faded())
	var left := cast.strength()
	return text if left >= 1.0 else text + "\nBeyond its range: %d%% strength" % roundi(left * 100)


## A line about someone who would be hurt, with a warning if they are a friend.
static func toll(unit: Unit, damage: int, when := "") -> String:
	return "%s%s: %d damage%s" % ["ALLY " if unit.team == Unit.Team.WIZARDS else "", unit.title, damage, when]

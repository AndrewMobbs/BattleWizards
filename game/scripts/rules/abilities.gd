class_name Abilities
extends RefCounted
## Every kind of blow, shot and spell: what they cost, how far they reach, how likely
## they are to hit and what they do. What happens when one is used is in battle/spells.

## Chance of a blow landing between two people who are equally skilled.
const MELEE_CHANCE := 0.75
## However good the armour, this share of a blow gets through.
const LEAST_THROUGH_ARMOUR := 0.35
## Spells and arrows are at full strength up to their range, then die away over
## this share of it again. Melee doesn't: an arm's reach is a real limit.
const FADE := 0.5
## Weaker than this counts as nothing.
const FAINTEST := 0.03
## Furthest a fireball can land from its mark when it is almost spent, in metres.
const SCATTER := 3.0

## What an ability is aimed at.
enum At { ENEMY, FRIEND, GROUND, SELF }

## What the rules need to know about each kind of ability. What they do is in
## battle/spells, a class for each. Those that are `loud` can be heard. Someone
## can use those that are `quick` in the other side's turn, or loose them into
## fog. Past their range some `shrink`, and some have fixed values, `far`.
const KINDS := {
	"attack": {"at": At.ENEMY, "loud": true, "quick": true},
	"fire": {"at": At.ENEMY, "loud": true, "quick": true},
	"lash": {"at": At.ENEMY, "loud": true, "quick": true},
	"drain": {"at": At.ENEMY, "loud": true},
	"push": {"at": At.ENEMY, "loud": true},
	"fright": {"at": At.ENEMY},
	"crows": {"at": At.ENEMY, "far": {"turns": 1}},
	"heal": {"at": At.FRIEND, "heals": true},
	"hearten": {"at": At.FRIEND},
	"fly": {"at": At.FRIEND},
	"blast": {"at": At.GROUND, "loud": true},
	"break": {"at": At.GROUND, "loud": true},
	"blight": {"at": At.GROUND, "loud": true},
	"flame": {"at": At.GROUND, "loud": true, "line": true},
	"storm": {"at": At.GROUND, "loud": true},
	"fog": {"at": At.GROUND, "shrinks": true},
	"flood": {"at": At.GROUND, "loud": true, "shrinks": true},
	"scry": {"at": At.GROUND, "shrinks": true},
	"swamp": {"at": At.GROUND, "shrinks": true},
	"double": {"at": At.SELF},
	"fylgja": {"at": At.SELF},
	"raise": {"at": At.GROUND, "loud": true},
	"wisp": {"at": At.GROUND},
}
const KIND_SHAPE := {"at": TYPE_INT, "loud?": TYPE_BOOL, "quick?": TYPE_BOOL, "heals?": TYPE_BOOL, "line?": TYPE_BOOL, "shrinks?": TYPE_BOOL, "far?": TYPE_DICTIONARY}

## `kind` is one of KINDS. Those with `turns` stay that many turns of the bandits.
## Those that are `guided` can reach past any wall with an Augur's help. Cover is
## no help against those that reach `past_cover`, if any of the target shows.
## Those that need a `touch` reach no further than an arm, as blows do. Those that
## are `whole` don't weaken past their range either: they work, or they don't.
## Those that are `coastal` only work in a hundred by the sea.
## `douses` is how far from where it lands it puts out fire, in metres.
## `level` is the one a wizard must reach before they can learn it. What can only be
## done `once` can't be done again in the same battle. `upkeep` is the energy that a
## spirit costs whoever raised it in each of their turns. A blow or a shot does
## `to_spirits` times its usual harm to a spirit, which is all of it unless it says so.
## What `daunts` frightens even the animals that fear nothing else.
## `action` is the movement that goes with it, if not a blow or a spell.
const ALL := {
	"strike": {"name": "Strike", "kind": "attack", "melee": true, "mp": 4.0, "energy": 0.5, "cooldown": 0, "range": 1.7, "damage": 40},
	"firebolt": {"name": "Firebolt", "kind": "fire", "mp": 4.0, "energy": 1.0, "cooldown": 0, "range": 18.0, "damage": 40, "bolt": "fire"},
	"staff_bolt": {"name": "Ranged attack", "kind": "attack", "mp": 4.0, "energy": 0.5, "cooldown": 0, "range": 14.0, "damage": 20},
	"fireball": {"name": "Fireball", "kind": "blast", "mp": 6.0, "energy": 5.0, "cooldown": 3, "range": 20.0, "damage": 90, "radius": 3.0, "structure_damage": 40},
	"wall_of_flame": {"name": "Wall of flame", "kind": "flame", "mp": 5.0, "energy": 4.0, "cooldown": 3, "range": 16.0, "damage": 40, "turns": 3},
	"fog": {"name": "Fog", "kind": "fog", "mp": 5.0, "energy": 4.0, "cooldown": 5, "range": 18.0, "radius": 5.0, "turns": 3},
	"raise_storm": {"name": "Raise storm", "kind": "storm", "mp": 6.0, "energy": 6.0, "cooldown": 5, "range": 18.0, "damage": 35, "radius": 4.5, "turns": 3, "coastal": true},
	"flood": {"name": "Flood", "kind": "flood", "mp": 5.0, "energy": 5.0, "cooldown": 5, "range": 18.0, "radius": 8.0, "turns": 2},
	"scry": {"name": "Scry", "kind": "scry", "mp": 4.0, "energy": 3.0, "cooldown": 2, "range": 30.0, "radius": 9.0, "turns": 2},
	"break_stone": {"name": "Break stone", "kind": "break", "mp": 5.0, "energy": 3.0, "cooldown": 2, "range": 16.0, "radius": 1.6, "damage": 25, "structure_damage": 60},
	"swamp": {"name": "Swamp", "kind": "swamp", "mp": 5.0, "energy": 4.0, "cooldown": 2, "range": 18.0, "radius": 4.0},
	"crows": {"name": "Crows", "kind": "crows", "mp": 4.0, "energy": 3.0, "cooldown": 3, "range": 18.0, "damage": 5, "fright": 2.0, "turns": 2, "guided": true},
	"fylgja": {"name": "Fylgja", "kind": "fylgja", "touch": true, "mp": 4.0, "energy": 4.0, "cooldown": 3, "range": 1.7, "damage": 0, "fright": 4.0, "turns": 2},
	"daunt": {"name": "Daunt", "kind": "fright", "melee": true, "mp": 4.0, "energy": 0.0, "cooldown": 0, "range": 1.8, "damage": 0, "fright": 4.0, "daunts": true},
	"mend": {"name": "Mend", "kind": "heal", "mp": 4.0, "energy": 3.0, "cooldown": 0, "range": 8.0, "damage": 25},
	"gust": {"name": "Gust", "kind": "push", "mp": 4.0, "energy": 2.0, "cooldown": 1, "range": 12.0, "damage": 10, "distance": 5.0, "dash": 8.0, "bolt": "wind"},
	"drain": {"name": "Drain", "kind": "drain", "mp": 4.0, "energy": 0.0, "cooldown": 1, "range": 12.0, "damage": 36, "gain": 3.0, "life": 24, "guided": true, "bolt": "drain"},
	"unsettle": {"name": "Unsettle", "kind": "fright", "mp": 4.0, "energy": 2.0, "cooldown": 0, "range": 16.0, "damage": 0, "fright": 5.0, "guided": true, "past_cover": true, "bolt": "dread"},
	"hearten": {"name": "Steady", "kind": "hearten", "mp": 4.0, "energy": 2.0, "cooldown": 0, "range": 12.0, "damage": 0, "heart": 6.0},
	"fly": {"name": "Fly", "kind": "fly", "touch": true, "mp": 4.0, "energy": 4.0, "cooldown": 5, "range": 1.7, "damage": 0, "turns": 2},
	"doppelganger": {"name": "Doppelgänger", "kind": "double", "touch": true, "mp": 4.0, "energy": 4.0, "cooldown": 3, "range": 1.7, "damage": 0, "turns": 2},
	"will_o_the_wisp": {"name": "Will-o'-the-wisp", "kind": "wisp", "whole": true, "mp": 4.0, "energy": 4.0, "cooldown": 4, "range": 18.0, "radius": 0.6, "damage": 0, "turns": 2},
	"raise_spirit": {"name": "Raise spirit", "kind": "raise", "whole": true, "level": 6, "once": true, "mp": 5.0, "energy": 5.0, "cooldown": 0, "range": 8.0, "radius": 0.6, "damage": 0, "upkeep": 2.0},
	"spirit_blow": {"name": "Strike", "kind": "attack", "melee": true, "mp": 5.0, "energy": 0.0, "cooldown": 0, "range": 1.8, "damage": 48},
	"sword": {"name": "Strike", "kind": "attack", "melee": true, "mp": 4.0, "energy": 0.0, "cooldown": 0, "range": 1.7, "damage": 40},
	"great_axe": {"name": "Great axe", "kind": "attack", "melee": true, "mp": 5.0, "energy": 0.0, "cooldown": 0, "range": 1.9, "damage": 55},
	"bite": {"name": "Bite", "kind": "attack", "melee": true, "mp": 4.0, "energy": 0.0, "cooldown": 0, "range": 1.8, "damage": 34},
	"worry": {"name": "Bite", "kind": "attack", "melee": true, "mp": 5.0, "energy": 0.0, "cooldown": 0, "range": 2.0, "damage": 45},
	"dread_howl": {"name": "Third bark", "kind": "fright", "mp": 5.0, "energy": 0.0, "cooldown": 2, "range": 16.0, "damage": 0, "fright": 6.0, "bolt": "dread"},
	"kick": {"name": "Kick", "kind": "attack", "melee": true, "mp": 4.0, "energy": 0.0, "cooldown": 0, "range": 2.0, "damage": 38},
	"toss": {"name": "Toss", "kind": "attack", "melee": true, "mp": 4.0, "energy": 0.0, "cooldown": 0, "range": 2.0, "damage": 35, "throws": 3.0, "dash": 5.0},
	"devour": {"name": "Devour", "kind": "drain", "melee": true, "mp": 4.0, "energy": 0.0, "cooldown": 0, "range": 2.0, "damage": 34, "gain": 0.0, "life": 15},
	"gore": {"name": "Gore", "kind": "attack", "melee": true, "mp": 5.0, "energy": 0.0, "cooldown": 0, "range": 2.4, "damage": 48, "throws": 2.5, "dash": 6.0},
	"bristles": {"name": "Venomous bristles", "kind": "attack", "mp": 6.0, "energy": 0.0, "cooldown": 1, "range": 9.0, "damage": 32, "bolt": "venom"},
	"long_arm": {"name": "Long arm", "kind": "attack", "melee": true, "mp": 5.0, "energy": 0.0, "cooldown": 0, "range": 2.8, "damage": 56},
	"foul_breath": {"name": "Foul breath", "kind": "attack", "mp": 6.0, "energy": 0.0, "cooldown": 1, "range": 9.0, "damage": 32, "bolt": "breath"},
	"venom": {"name": "Venom", "kind": "attack", "mp": 6.0, "energy": 0.0, "cooldown": 1, "range": 12.0, "damage": 38, "bolt": "venom"},
	"fangs": {"name": "Fangs", "kind": "attack", "melee": true, "mp": 5.0, "energy": 0.0, "cooldown": 0, "range": 2.4, "damage": 54},
	"club": {"name": "Club", "kind": "attack", "melee": true, "mp": 5.0, "energy": 0.0, "cooldown": 0, "range": 2.6, "damage": 65},
	"hurl": {"name": "Hurled rock", "kind": "attack", "mp": 7.0, "energy": 0.0, "cooldown": 1, "range": 14.0, "damage": 38, "thrown": true, "bolt": "rock"},
	"pike": {"name": "Pike", "kind": "attack", "melee": true, "mp": 4.0, "energy": 0.0, "cooldown": 0, "range": 2.3, "damage": 36},
	"barrow_blade": {"name": "Barrow sword", "kind": "attack", "melee": true, "mp": 5.0, "energy": 0.0, "cooldown": 0, "range": 1.9, "damage": 46},
	"dead_stare": {"name": "Dead stare", "kind": "fright", "mp": 4.0, "energy": 0.0, "cooldown": 2, "range": 11.0, "damage": 0, "fright": 3.5, "bolt": "dread"},
	"black_blade": {"name": "Black blade", "kind": "attack", "melee": true, "mp": 4.0, "energy": 0.0, "cooldown": 0, "range": 1.8, "damage": 42},
	"wither": {"name": "Wither", "kind": "drain", "mp": 4.0, "energy": 2.0, "cooldown": 2, "range": 7.0, "damage": 18, "gain": 0.0, "life": 18, "bolt": "drain"},
	"grave_light": {"name": "Grave light", "kind": "attack", "mp": 5.0, "energy": 0.5, "cooldown": 0, "range": 18.0, "damage": 27, "bolt": "witch"},
	"whisper": {"name": "Whisper", "kind": "fright", "mp": 5.0, "energy": 2.0, "cooldown": 2, "range": 14.0, "damage": 0, "fright": 3.5, "past_cover": true, "bolt": "dread"},
	"blight": {"name": "Blight", "kind": "blight", "mp": 5.0, "energy": 3.0, "cooldown": 2, "range": 16.0, "radius": 1.0, "structure_damage": 40},
	"bombard": {"name": "Bombard", "kind": "break", "mp": 0.0, "energy": 0.0, "cooldown": 2, "range": 60.0, "radius": 1.6, "damage": 35, "structure_damage": 60, "thrown": true, "bolt": "shot"},
	"bow": {"name": "Bow", "kind": "attack", "mp": 6.0, "energy": 0.0, "cooldown": 0, "range": 20.0, "damage": 30, "thrown": true, "bolt": "arrow", "action": "shoot"},
}

const SHAPE := {
	"name": TYPE_STRING, "kind": TYPE_STRING, "mp": TYPE_FLOAT, "energy": TYPE_FLOAT, "cooldown": TYPE_INT, "range": TYPE_FLOAT,
	"damage?": TYPE_INT, "structure_damage?": TYPE_INT, "radius?": TYPE_FLOAT, "turns?": TYPE_INT, "fright?": TYPE_FLOAT, "heart?": TYPE_FLOAT, "gain?": TYPE_FLOAT, "life?": TYPE_INT,
	"distance?": TYPE_FLOAT, "throws?": TYPE_FLOAT, "dash?": TYPE_FLOAT, "douses?": TYPE_FLOAT, "bolt?": TYPE_STRING, "action?": TYPE_STRING,
	"melee?": TYPE_BOOL, "thrown?": TYPE_BOOL, "touch?": TYPE_BOOL, "guided?": TYPE_BOOL, "past_cover?": TYPE_BOOL, "coastal?": TYPE_BOOL,
	"whole?": TYPE_BOOL, "level?": TYPE_INT, "once?": TYPE_BOOL, "upkeep?": TYPE_FLOAT, "to_spirits?": TYPE_FLOAT, "daunts?": TYPE_BOOL,
}


## Whether an ability is aimed at that.
static func is_at(ability: Dictionary, what: At) -> bool:
	return KINDS[ability["kind"]]["at"] == what


## Whether something in KINDS is true of an ability, such as "loud".
static func is_kind(ability: Dictionary, what: String) -> bool:
	return KINDS[ability["kind"]].get(what, false)


## Whether an ability stops at its range, as an arm or a weapon does.
static func is_close(ability: Dictionary) -> bool:
	return ability.get("melee", false) or ability.get("touch", false) or ability.get("whole", false)


## How strong an ability is at a distance: 1 up to its range, then falling to 0,
## fastest at first. Both the chance to hit and the effect are multiplied by it.
static func strength(ability: Dictionary, distance: float) -> float:
	var past: float = (distance - ability["range"]) / (ability["range"] * FADE)
	if past <= 0.0:
		return 1.0
	if past >= 1.0 or is_close(ability):
		return 0.0
	var left := (1.0 - past) * (1.0 - past)
	return left if left >= FAINTEST else 0.0


## The furthest an ability has any effect.
static func furthest(ability: Dictionary) -> float:
	return ability["range"] if is_close(ability) else ability["range"] * (1.0 + FADE * (1.0 - sqrt(FAINTEST)))


## The ability as it is at that distance: weaker in whatever it does.
static func faded(ability: Dictionary, distance: float) -> Dictionary:
	var left := strength(ability, distance)
	if left >= 1.0:
		return ability
	var weaker := ability.duplicate()
	for what: String in ["damage", "structure_damage"]:
		if ability.get(what, 0) > 0:
			weaker[what] = maxi(1, roundi(ability[what] * left))
	for what: String in ["distance", "gain", "fright", "heart", "douses"]:
		if what in ability:
			weaker[what] = ability[what] * left
	if is_kind(ability, "shrinks"):
		weaker["radius"] = ability["radius"] * lerpf(0.3, 1.0, left)
	weaker.merge(KINDS[ability["kind"]].get("far", {}), true)
	weaker["scatter"] = SCATTER * (1.0 - left)
	return weaker


## What gets past armour. Spells don't care about it.
static func through_armour(ability: Dictionary, damage: int, armour: int) -> int:
	if damage <= 0 or not (ability.get("melee", false) or ability.get("thrown", false)):
		return damage
	return maxi(ceili(damage * LEAST_THROUGH_ARMOUR), damage - armour)


## What is left of a blow or a shot against a spirit. Iron, silver, rowan and magic hurt
## them, and other wood goes through them like smoke.
static func against_spirit(ability: Dictionary, damage: int) -> int:
	return roundi(damage * ability.get("to_spirits", 1.0))


## exposure is the share of the target's body the attacker can see, 0 to 1, and
## parry how much harder than usual they are to hit hand to hand. `sees_past` in the
## ability is the share of any cover that a keen eye makes nothing of.
static func hit_chance(ability: Dictionary, distance: float, exposure: float, parry := 0.0) -> float:
	var left := strength(ability, distance)
	if exposure <= 0.0 or left <= 0.0:
		return 0.0
	if ability.get("melee", false):
		return clampf(MELEE_CHANCE + ability.get("aim", 0.0) - parry, 0.25, 0.97)
	return clampf((lerpf(0.95, 0.6, minf(1.0, distance / ability["range"])) + ability.get("aim", 0.0)) * lerpf(exposure, 1.0, ability.get("sees_past", 0.0)), 0.05, 0.95) * left


static func blast_damage(base: float, distance: float, radius: float, exposure: float) -> int:
	if distance >= radius or exposure <= 0.0:
		return 0
	return maxi(1, roundi(base * lerpf(1.0, 0.4, distance / radius) * lerpf(0.4, 1.0, exposure)))

class_name Rules
extends RefCounted
## Game numbers and pure calculations. Nothing here touches the scene, so
## balance changes stay in one place.

const MOVE_POINTS := 12.0
const MAX_ENERGY := 10.0
const ENERGY_PER_TURN := 1.5
## Sprinting halves the movement cost of each metre but spends energy.
const SPRINT_MOVE_FACTOR := 0.5
const SPRINT_ENERGY_PER_METRE := 0.3
const FALL_DAMAGE_PER_METRE := 1.5
const SAFE_FALL := 1.0
const MELEE_CHANCE := 0.85

## How far anyone on the alert can see, in metres, and an unaware bandit.
const SIGHT := 26.0
const UNAWARE_SIGHT := 16.0
## An unaware bandit only sees this far to either side of straight ahead.
const UNAWARE_ARC := deg_to_rad(65)
## Nobody gets closer than this unnoticed, unless there is something between.
const ALWAYS_NOTICED := 2.5
## How far away others hear a shout, a fight and an explosion.
const SHOUT := 10.0
const FIGHT_NOISE := 8.0
const BLAST_NOISE := 30.0
## Attacks in the other side's turn are hurried, and not tried if hopeless.
const REACTION_AIM := 0.75
const REACTION_MIN_CHANCE := 0.3

## Nerve lost for each point of damage, on seeing a comrade fall, and near an
## enemy's explosion. Seeing an enemy fall gives a little back.
const FRIGHT_PER_DAMAGE := 1.0
const FRIGHT_FALLEN := 3.0
## Nerve everyone left loses when half their side is gone.
const FRIGHT_HALF_LOST := 3.0
const FRIGHT_BLAST := 2.0
## When only this share of the bandits is left, those who are unaware wake up.
const LAST_FEW := 0.3
const HEART_FALLEN := 0.5
const NERVE_PER_TURN := 0.5
const WIZARD_NERVE := 14.0
## Bandits differ in how brave they are.
const FOE_NERVE := Vector2(6.0, 12.0)
const BREAKING_POINT := 1.0
## Below this share of their nerve people are shaken: they aim worse and don't react.
const SHAKEN := 0.5
const SHAKEN_AIM := 0.8

## kind: attack, blast, raise, heal, push, drain, fright or hearten.
const ABILITIES := {
	"strike": {"name": "Strike", "kind": "attack", "melee": true, "mp": 4.0, "energy": 0.5, "cooldown": 0, "range": 1.7, "damage": 4},
	"firebolt": {"name": "Firebolt", "kind": "attack", "mp": 4.0, "energy": 1.0, "cooldown": 0, "range": 18.0, "damage": 4},
	"staff_bolt": {"name": "Bolt", "kind": "attack", "mp": 4.0, "energy": 0.5, "cooldown": 0, "range": 14.0, "damage": 2},
	"fireball": {"name": "Fireball", "kind": "blast", "mp": 6.0, "energy": 5.0, "cooldown": 3, "range": 20.0, "damage": 9, "radius": 3.0, "structure_damage": 40},
	"raise_earth": {"name": "Raise earth", "kind": "raise", "mp": 5.0, "energy": 4.0, "cooldown": 2, "range": 14.0, "radius": 1.5, "height": 2.0},
	"mend": {"name": "Mend", "kind": "heal", "mp": 4.0, "energy": 3.0, "cooldown": 0, "range": 8.0, "damage": 5},
	"gust": {"name": "Gust", "kind": "push", "mp": 4.0, "energy": 2.0, "cooldown": 1, "range": 12.0, "damage": 1, "distance": 4.0},
	"drain": {"name": "Drain", "kind": "drain", "mp": 5.0, "energy": 0.0, "cooldown": 2, "range": 10.0, "damage": 3, "gain": 3.0},
	"unsettle": {"name": "Unsettle", "kind": "fright", "mp": 4.0, "energy": 2.0, "cooldown": 0, "range": 16.0, "damage": 0, "fright": 5.0},
	"hearten": {"name": "Steady", "kind": "hearten", "mp": 4.0, "energy": 2.0, "cooldown": 0, "range": 12.0, "damage": 0, "heart": 6.0},
	"sword": {"name": "Strike", "kind": "attack", "melee": true, "mp": 4.0, "energy": 0.0, "cooldown": 0, "range": 1.7, "damage": 4},
	"bow": {"name": "Bow", "kind": "attack", "mp": 6.0, "energy": 0.0, "cooldown": 0, "range": 20.0, "damage": 3},
}

const CLASSES := {
	"magus": {"title": "Magus", "look": "mercenary", "weapon": "staff", "hp": 12, "colour": Color("b5402e"), "abilities": ["strike", "firebolt", "fireball"]},
	"druid": {"title": "Druid", "look": "herdsman", "weapon": "staff", "hp": 14, "colour": Color("5c7a3a"), "abilities": ["strike", "staff_bolt", "raise_earth"]},
	"sea_witch": {"title": "Sea Witch", "look": "fishwife", "weapon": "staff", "hp": 12, "colour": Color("2f6f82"), "abilities": ["strike", "staff_bolt", "mend"]},
	"augur": {"title": "Augur", "look": "falconer", "weapon": "staff", "hp": 10, "colour": Color("b9b48f"), "abilities": ["strike", "staff_bolt", "gust"]},
	"warlock": {"title": "Warlock", "look": "scholar", "weapon": "staff", "hp": 12, "colour": Color("5b3a73"), "abilities": ["strike", "staff_bolt", "drain", "unsettle", "hearten"]},
	"brute": {"title": "Bandit", "weapon": "sword", "hp": 9, "colour": Color("5a4636"), "abilities": ["sword"]},
	"archer": {"title": "Archer", "weapon": "bow", "hp": 7, "colour": Color("6e6248"), "abilities": ["bow"]},
}

## The starting squad. Two wizards of one class still look nothing alike.
const SQUAD := [
	{"class": "magus", "look": "mercenary"},
	{"class": "druid", "look": "herdsman"},
	{"class": "sea_witch", "look": "fishwife"},
	{"class": "augur", "look": "falconer"},
	{"class": "warlock", "look": "scholar"},
	{"class": "magus", "look": "lady"},
]


## exposure is the share of the target's body the attacker can see, 0 to 1.
static func hit_chance(ability: Dictionary, distance: float, exposure: float) -> float:
	if exposure <= 0.0 or distance > ability["range"]:
		return 0.0
	if ability.get("melee", false):
		return MELEE_CHANCE
	return clampf(lerpf(0.95, 0.6, distance / ability["range"]) * exposure, 0.05, 0.95)


static func blast_damage(base: float, distance: float, radius: float, exposure: float) -> int:
	if distance >= radius or exposure <= 0.0:
		return 0
	return maxi(1, roundi(base * lerpf(1.0, 0.4, distance / radius) * lerpf(0.4, 1.0, exposure)))


static func fall_damage(drop: float) -> int:
	return maxi(0, ceili((drop - SAFE_FALL) * FALL_DAMAGE_PER_METRE))


static func move_cost(metres: float, sprint: bool) -> Vector2:
	if sprint:
		return Vector2(metres * SPRINT_MOVE_FACTOR, metres * SPRINT_ENERGY_PER_METRE)
	return Vector2(metres, 0.0)


static func max_distance(mp: float, energy: float, sprint: bool) -> float:
	if sprint:
		return minf(mp / SPRINT_MOVE_FACTOR, energy / SPRINT_ENERGY_PER_METRE)
	return mp

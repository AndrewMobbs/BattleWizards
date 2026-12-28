class_name Rules
extends RefCounted
## Game numbers and pure calculations. Nothing here touches the scene, so
## balance changes stay in one place.

const MOVE_POINTS := 12.0
## How high the eyes of someone of ordinary height are, in metres.
const EYE := 1.55
const MAX_ENERGY := 10.0
const ENERGY_PER_TURN := 1.5
## Sprinting halves the movement cost of each metre but spends energy.
const SPRINT_MOVE_FACTOR := 0.5
const SPRINT_ENERGY_PER_METRE := 0.3
## Time between battles, until there is a strategic game to say.
const DAYS_AWAY := 28.0
## Turns the player has to save a dying wizard, how close another must come to
## use the sleep-thorn on them, and what it costs in movement.
const DYING_TURNS := 3
const THORN_REACH := 1.8
const THORN_COST := 6.0
## Movement to take hold of someone, and how many times more it takes to walk.
const GRAB_COST := 1.0
const DRAGGING := 2.0
const FALL_DAMAGE_PER_METRE := 15.0
const SAFE_FALL := 1.0
## Someone with less than this share of their movement has finished their turn.
const SPENT := 0.2
## Chance of a blow landing between two people who are equally skilled.
const MELEE_CHANCE := 0.75

## What makes one wizard different from another, from 1 to 10. Someone who is
## average in everything has the plain numbers in this file.
const ATTRIBUTES := {
	"might": "Harder blows",
	"skill": "Hits and parries better",
	"speed": "More movement",
	"vigour": "More health",
	"craft": "Stronger, surer spells",
	"will": "More energy and nerve",
}
const AVERAGE := 5
const HIGHEST_ATTRIBUTE := 10
## What each point above or below the average is worth. Shares, unless they are
## of something that is counted.
const BLOW_PER_MIGHT := 0.07
const AIM_PER_SKILL := 0.04
const MOVE_PER_SPEED := 0.6
const HEALTH_PER_VIGOUR := 8
const SPELL_PER_CRAFT := 0.05
const AIM_PER_CRAFT := 0.015
const ENERGY_PER_WILL := 0.5
const NERVE_PER_WILL := 1.0
## However good the armour, this share of a blow gets through.
const LEAST_THROUGH_ARMOUR := 0.35

## Experience it takes to rise from each level to the next. The first is a
## battle or so, and each after that takes longer.
const EXPERIENCE := [60, 180, 300, 420, 560, 700, 850, 1000, 1200]
const HIGHEST_LEVEL := 10
## The most kinds of spell anyone can have ready for a battle, counting their
## ranged attack. Below this level it's one for each level.
const MOST_SPELLS := 5
## Weeks at the college that it takes to learn a spell.
const STUDY_WEEKS := 3
## Experience for beating one of the Foe's chosen, and for winning. What other
## enemies are worth is beside each of them.
const WORTH_OF_CHOSEN := 24.0
const WORTH_OF_WINNING := 10
## Experience for a wizard's own deeds, and the most there can be in a battle.
const DEED_KILL := 3.0
const DEED_SAVE := 6.0
const DEED_ROUT := 3.0
const DEED_PER_HEALTH_MENDED := 0.06
const MOST_FOR_DEEDS := 20.0
## Movement it takes to drink a draught.
const DRINK_COST := 3.0

## What items and talents can change besides attributes, and how to say it.
const BOONS := {
	"health": "%+d health", "move": "%+.1f movement", "energy": "%+.1f energy", "breath": "%+.1f energy a turn", "nerve": "%+d nerve",
	"armour": "%+d armour", "aim": "%+d%% aim with spells", "blow_aim": "%+d%% to hit hand to hand", "parry": "%+d%% to parry",
	"calm": "Feels %d%% less fright", "healing": "Recovers %d%% faster", "light_feet": "No parting blows", "steady_hand": "Full aim in reactions",
	"reaping": "%+d energy for each kill", "riches": "%+d riches a week",
}
const SHARES := ["aim", "blow_aim", "parry", "calm", "healing"]
## Spells and arrows are at full strength up to their range, then die away over
## this share of it again. Melee doesn't: an arm's reach is a real limit.
const FADE := 0.5
## Weaker than this counts as nothing.
const FAINTEST := 0.03
## Furthest a fireball can land from its mark when it is almost spent, in metres.
const SCATTER := 3.0
## Bandits don't bother with a shot whose average result is a smaller share of
## its full damage than this.
const WORTH_A_SHOT := 0.08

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
const FRIGHT_PER_DAMAGE := 0.1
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
## How much more nerve the enemy have when they hold a castle, or the Foe's
## palace. If it still fails them they don't run away, but fall back to somewhere
## out of sight, and get this share of it back in each turn there.
const CASTLE_NERVE := 1.75
const PALACE_NERVE := 2.5
const REGROUPING := 0.25
## How many enemies there are in a single battle, with their chief.
const USUAL_ENEMIES := 10
## And at the Foe's palace.
const PALACE_ENEMIES := 15
const BREAKING_POINT := 1.0
## Losing no more health than this in a battle needs no rest afterwards.
const SCRATCHES := 30
## Bandits this close to their chief feel only a share of any fright, and are
## calmed a little every turn. His shouts carry further, and so does his fall.
const CHIEF_REACH := 12.0
const CHIEF_COVER := 0.5
const CHIEF_STEADIES := 2.0
const CHIEF_NERVE := 20.0
const CHIEF_SHOUT := 20.0
const FRIGHT_CHIEF_LOST := 5.0
const SHOUT_COST := 4.0
## How much more bandits want to attack whoever the chief has pointed out.
const POINTED_OUT := 1.35
## He joins the fight if a wizard is this close, or he has fewer men than this.
const CHIEF_CORNERED := 5.0
const CHIEF_FEWEST_MEN := 3
## Otherwise he tries to keep this far from every wizard.
const CHIEF_KEEPS_AWAY := 11.0
## Below this share of their nerve people are shaken: they aim worse and don't react.
const SHAKEN := 0.5
const SHAKEN_AIM := 0.8

## Metres from the middle of a wall of flame that burn, and its greatest length.
const FLAME_WIDTH := 0.5
const FLAME_LENGTH := 8.0
## Metres between the points that make up a wall of flame.
const FLAME_STEP := 0.25
## A gust carries a wall of flame this far downwind, in tongues this far apart.
const FLAME_SPREAD := 3.0
const TONGUE_GAP := 0.7
## How well things burn: not at all, as timber and tiles do, or as straw does.
enum Tinder { NONE, SLOW, QUICK }
## How far fire spreads in a turn through each, in metres between the middles of
## two parts, and how many turns a part burns before it falls.
const FIRE_SPREADS := {Tinder.SLOW: 2.9, Tinder.QUICK: 4.5}
const FIRE_LASTS := {Tinder.SLOW: 4, Tinder.QUICK: 2}
## A building comes down once this share of what burns in it has gone.
const FIRE_COLLAPSE := 0.3
## Harm to anyone this near to something on fire, in metres, in each turn.
const FIRE_DAMAGE := 20
const FIRE_HEAT := 1.2
## Turns before something that has been put out can catch fire again.
const SOAKED := 2
## How far smoke hides people round a fire, at the least and most, in metres.
const SMOKE := Vector2(1.8, 5.0)
## How many metres out of their way people go rather than walk through a fire or
## a storm.
const FLAME_DREAD := 10.0
## Fog is a dome this high. Nobody can see through more than this much of it.
const FOG_HEIGHT := 3.5
const FOG_SIGHT := 2.0
## Enemies who are wary of a bank of fog wait this far outside it, at the least
## and most. Someone last seen in it is shot at with this much error.
const FOG_WAIT := Vector2(1.5, 3.0)
const BLIND_ERROR := 2.0
## A shot loosed into fog hits whoever it passes this close to.
const BLIND_WIDTH := 0.5
## How many times more movement it takes to wade through swamp, and the share
## of a turn's movement left to someone who was thrown into it.
const MIRE_COST := 4.0
const STUCK := 0.5
## A gust clears fog this far to either side of its path.
const GUST_WIDTH := 1.6
## What is left of the aim of someone who is being mobbed by crows.
const CROW_AIM := 0.35
## How close an Augur must be to guide another wizard's spell to someone the
## birds can see.
const GUIDE_REACH := 5.0

## What an ability is aimed at.
enum At { ENEMY, FRIEND, GROUND }

## What the rules need to know about each kind of ability. What they do is in
## battle/spells, a class for each. Those that are `loud` can be heard. Someone
## can use those that are `quick` in the other side's turn, or loose them into
## fog. Past their range some `shrink`, and some have fixed values, `far`.
const KINDS := {
	"attack": {"at": At.ENEMY, "loud": true, "quick": true},
	"lash": {"at": At.ENEMY, "loud": true, "quick": true},
	"drain": {"at": At.ENEMY, "loud": true},
	"push": {"at": At.ENEMY, "loud": true},
	"fright": {"at": At.ENEMY},
	"crows": {"at": At.ENEMY, "far": {"turns": 1}},
	"heal": {"at": At.FRIEND, "heals": true},
	"hearten": {"at": At.FRIEND},
	"fly": {"at": At.FRIEND},
	"blast": {"at": At.GROUND, "loud": true},
	"panic": {"at": At.GROUND, "loud": true},
	"break": {"at": At.GROUND, "loud": true},
	"flame": {"at": At.GROUND, "loud": true, "line": true},
	"storm": {"at": At.GROUND, "loud": true},
	"fog": {"at": At.GROUND, "shrinks": true},
	"scry": {"at": At.GROUND, "shrinks": true},
	"swamp": {"at": At.GROUND, "shrinks": true},
}
const KIND_SHAPE := {"at": TYPE_INT, "loud?": TYPE_BOOL, "quick?": TYPE_BOOL, "heals?": TYPE_BOOL, "line?": TYPE_BOOL, "shrinks?": TYPE_BOOL, "far?": TYPE_DICTIONARY}

## `kind` is one of KINDS. Those with `turns` stay that many turns of the bandits.
## Those that are `guided` can reach past any wall with an Augur's help. Cover is
## no help against those that reach `past_cover`, if any of the target shows.
## Those that need a `touch` reach no further than an arm, as blows do.
## Those that are `coastal` only work in a hundred by the sea.
## `douses` is how far from where it lands it puts out fire, in metres.
## `action` is the movement that goes with it, if not a blow or a spell.
const ABILITIES := {
	"strike": {"name": "Strike", "kind": "attack", "melee": true, "mp": 4.0, "energy": 0.5, "cooldown": 0, "range": 1.7, "damage": 40},
	"firebolt": {"name": "Firebolt", "kind": "attack", "mp": 4.0, "energy": 1.0, "cooldown": 0, "range": 18.0, "damage": 40, "bolt": "fire"},
	"staff_bolt": {"name": "Ranged attack", "kind": "attack", "mp": 4.0, "energy": 0.5, "cooldown": 0, "range": 14.0, "damage": 20},
	"fireball": {"name": "Fireball", "kind": "blast", "mp": 6.0, "energy": 5.0, "cooldown": 3, "range": 20.0, "damage": 90, "radius": 3.0, "structure_damage": 40},
	"wall_of_flame": {"name": "Wall of flame", "kind": "flame", "mp": 5.0, "energy": 4.0, "cooldown": 3, "range": 16.0, "damage": 40, "turns": 3},
	"fog": {"name": "Fog", "kind": "fog", "mp": 5.0, "energy": 4.0, "cooldown": 5, "range": 18.0, "radius": 5.0, "turns": 3},
	"raise_storm": {"name": "Raise storm", "kind": "storm", "mp": 6.0, "energy": 6.0, "cooldown": 5, "range": 18.0, "damage": 35, "radius": 4.5, "turns": 3, "coastal": true},
	"scry": {"name": "Scry", "kind": "scry", "mp": 4.0, "energy": 3.0, "cooldown": 2, "range": 30.0, "radius": 9.0, "turns": 2},
	"break_stone": {"name": "Break stone", "kind": "break", "mp": 5.0, "energy": 3.0, "cooldown": 0, "range": 16.0, "radius": 1.6, "damage": 25, "structure_damage": 60},
	"swamp": {"name": "Swamp", "kind": "swamp", "mp": 5.0, "energy": 4.0, "cooldown": 2, "range": 18.0, "radius": 4.0},
	"crows": {"name": "Crows", "kind": "crows", "mp": 4.0, "energy": 3.0, "cooldown": 3, "range": 18.0, "damage": 5, "fright": 2.0, "turns": 2, "guided": true},
	"panic_beasts": {"name": "Panic beasts", "kind": "panic", "mp": 5.0, "energy": 4.0, "cooldown": 3, "range": 18.0, "radius": 4.0, "damage": 0, "fright": 8.0},
	"mend": {"name": "Mend", "kind": "heal", "mp": 4.0, "energy": 3.0, "cooldown": 0, "range": 8.0, "damage": 25},
	"gust": {"name": "Gust", "kind": "push", "mp": 4.0, "energy": 2.0, "cooldown": 1, "range": 12.0, "damage": 10, "distance": 5.0, "dash": 8.0, "bolt": "wind"},
	"drain": {"name": "Drain", "kind": "drain", "mp": 4.0, "energy": 0.0, "cooldown": 1, "range": 12.0, "damage": 36, "gain": 3.0, "life": 24, "guided": true, "bolt": "drain"},
	"unsettle": {"name": "Unsettle", "kind": "fright", "mp": 4.0, "energy": 2.0, "cooldown": 0, "range": 16.0, "damage": 0, "fright": 5.0, "guided": true, "past_cover": true, "bolt": "dread"},
	"hearten": {"name": "Steady", "kind": "hearten", "mp": 4.0, "energy": 2.0, "cooldown": 0, "range": 12.0, "damage": 0, "heart": 6.0},
	"fly": {"name": "Fly", "kind": "fly", "touch": true, "mp": 4.0, "energy": 4.0, "cooldown": 5, "range": 1.7, "damage": 0, "turns": 2},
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
	"bow": {"name": "Bow", "kind": "attack", "mp": 6.0, "energy": 0.0, "cooldown": 0, "range": 20.0, "damage": 30, "thrown": true, "bolt": "arrow", "action": "shoot"},
}

const ABILITY_SHAPE := {
	"name": TYPE_STRING, "kind": TYPE_STRING, "mp": TYPE_FLOAT, "energy": TYPE_FLOAT, "cooldown": TYPE_INT, "range": TYPE_FLOAT,
	"damage?": TYPE_INT, "structure_damage?": TYPE_INT, "radius?": TYPE_FLOAT, "turns?": TYPE_INT, "fright?": TYPE_FLOAT, "heart?": TYPE_FLOAT, "gain?": TYPE_FLOAT, "life?": TYPE_INT,
	"distance?": TYPE_FLOAT, "throws?": TYPE_FLOAT, "dash?": TYPE_FLOAT, "douses?": TYPE_FLOAT, "bolt?": TYPE_STRING, "action?": TYPE_STRING,
	"melee?": TYPE_BOOL, "thrown?": TYPE_BOOL, "touch?": TYPE_BOOL, "guided?": TYPE_BOOL, "past_cover?": TYPE_BOOL, "coastal?": TYPE_BOOL,
}

## The classes of wizard. `melee` and `ranged` are the abilities that everyone in
## a class knows, and the rest are spells to be learned. `ranged_as` is what is
## different about theirs, with one of Bolts.KINDS. Keys 1 to 9 follow the order
## of `abilities`.
const CLASSES := {
	"magus": {"title": "Magus", "look": "mercenary", "weapon": "staff", "hp": 120, "colour": Color("b5402e"), "melee": "strike", "ranged": "firebolt", "abilities": ["strike", "firebolt", "fireball", "wall_of_flame"]},
	"druid": {"title": "Druid", "look": "herdsman", "weapon": "staff", "hp": 140, "colour": Color("5c7a3a"), "melee": "strike", "ranged": "staff_bolt", "ranged_as": {"name": "Elf-shot", "bolt": "flint"}, "abilities": ["strike", "staff_bolt", "break_stone", "swamp", "crows", "panic_beasts"]},
	"sea_witch": {"title": "Sea Witch", "look": "fishwife", "weapon": "staff", "hp": 120, "colour": Color("2f6f82"), "melee": "strike", "ranged": "staff_bolt", "ranged_as": {"name": "Brine lash", "kind": "lash", "bolt": "water", "douses": 2.2}, "abilities": ["strike", "staff_bolt", "mend", "fog", "raise_storm"]},
	"augur": {"title": "Augur", "look": "falconer", "weapon": "staff", "hp": 100, "colour": Color("b9b48f"), "melee": "strike", "ranged": "staff_bolt", "ranged_as": {"name": "Stoop", "bolt": "falcon", "guided": true}, "abilities": ["strike", "staff_bolt", "gust", "scry", "fly"]},
	"warlock": {"title": "Warlock", "look": "scholar", "weapon": "staff", "hp": 120, "colour": Color("5b3a73"), "melee": "strike", "ranged": "staff_bolt", "ranged_as": {"name": "Long shadow", "bolt": "shadow"}, "abilities": ["strike", "staff_bolt", "drain", "unsettle", "hearten"]},
}

const CLASS_SHAPE := {
	"title": TYPE_STRING, "look": TYPE_STRING, "weapon": TYPE_STRING, "hp": TYPE_INT, "colour": TYPE_COLOR,
	"melee": TYPE_STRING, "ranged": TYPE_STRING, "ranged_as?": TYPE_DICTIONARY, "abilities": TYPE_ARRAY,
}

## Everyone else who fights on foot. `worth` is the experience shared out for
## beating one, for a squad of the usual size, and `initiate` who takes the place
## of each kind of bandit once the Foe sends wizards.
const FOLK := {
	"brute": {"title": "Bandit", "weapon": "sword", "hp": 90, "colour": Color("5a4636"), "abilities": ["sword"], "worth": 4.0, "initiate": "sworn"},
	"chief": {"title": "Bandit chief", "weapon": "headsman", "hp": 140, "skill": 7, "armour": 4, "colour": Color("6d1f1c"), "abilities": ["great_axe"], "chief": true, "worth": 10.0, "initiate": "adept"},
	"archer": {"title": "Archer", "weapon": "bow", "hp": 70, "skill": 3, "colour": Color("6e6248"), "abilities": ["bow"], "worth": 4.0, "initiate": "acolyte"},
	"sworn": {"title": "Sworn blade", "look": "sworn", "weapon": "longsword", "hp": 95, "skill": 6, "armour": 5, "colour": Color("2a2830"), "abilities": ["black_blade", "wither"], "worth": 5.0},
	"acolyte": {"title": "Acolyte", "look": "acolyte", "weapon": "", "hp": 75, "skill": 3, "colour": Color("3a3640"), "abilities": ["grave_light", "whisper"], "worth": 5.0},
	"adept": {"title": "Adept", "look": "adept", "weapon": "staff", "hp": 130, "colour": Color("46324f"), "abilities": ["grave_light", "crows", "mend"], "chief": true, "worth": 12.0},
}

## For everybody who isn't a wizard of the college, and for creatures.
const BEING_SHAPE := {
	"title": TYPE_STRING, "weapon": TYPE_STRING, "hp": TYPE_INT, "colour": TYPE_COLOR, "abilities": TYPE_ARRAY,
	"look?": TYPE_STRING, "model?": TYPE_STRING, "skill?": TYPE_INT, "armour?": TYPE_INT, "mp?": TYPE_FLOAT, "turns?": TYPE_INT, "courage?": TYPE_FLOAT,
	"girth?": TYPE_FLOAT, "stature?": TYPE_FLOAT, "pack?": TYPE_FLOAT, "worth?": TYPE_FLOAT, "initiate?": TYPE_STRING, "kind?": TYPE_INT,
	"chief?": TYPE_BOOL, "fearless?": TYPE_BOOL, "animal?": TYPE_BOOL, "heavy?": TYPE_BOOL,
}

## The kinds of people who live where a battle is fought.
enum Villager { MAN, WOMAN, CHILD }

## What each of them is like. They want no part in it.
const COMMONERS := {
	"man": {"title": "Villager", "weapon": "", "hp": 60, "colour": Color("6b5a45"), "abilities": [], "kind": Villager.MAN},
	"woman": {"title": "Villager", "weapon": "", "hp": 55, "colour": Color("6b5a45"), "abilities": [], "kind": Villager.WOMAN},
	"child": {"title": "Child", "weapon": "", "hp": 35, "colour": Color("6b5a45"), "abilities": [], "kind": Villager.CHILD, "mp": 10.0},
}
const COMMON_KINDS := {Villager.MAN: "man", Villager.WOMAN: "woman", Villager.CHILD: "child"}
## Harm from each piece of a building that falls on someone, and the most in all.
const RUBBLE := 14
const MOST_RUBBLE := 45
## A shot that misses can hit a bystander this near to where it goes, in metres,
## for as far again beyond the target.
const STRAY := 0.45
const STRAY_BEYOND := 4.0
## How far to the side a miss can go, at the distance of the target.
const WILD_MISS := 1.45
## What harm to a bystander counts for with each enemy, against as much harm to
## a wizard. Those who answer to the people take care, and the rest don't.
const CARE := {Faction.NOBODY: 1.0, Faction.WITCHFINDERS: 0.5, Faction.FOE: 0.0, Faction.OUTLAWS: 0.2}

## How much an enemy wizard prefers someone it has a grudge against.
const GRUDGE := 1.3
## The least a spell must be worth, in health, for an enemy to cast it rather
## than attack, and how many times worse it is to hit their own side.
const WORTH_A_SPELL := 34.0
const OWN_SIDE := 1.5

## How creatures hunt together. A cry wakes everything within PACK_CRY metres,
## and they know where people are within SCENT. They creep up for no more than
## PACK_PATIENCE turns, or until this share of them are near enough to strike,
## and keep between PACK_ROOM and PACK_SPREAD from each other. They allow for ways round
## that leave this share of a straight line, PACK_DETOUR. A wizard is alone if no
## friend is within PACK_ALONE. PACK_PREY is how much more they want whoever they chose.
const PACK_CRY := 80.0
const SCENT := 40.0
const PACK_PATIENCE := 2
const PACK_ENOUGH := 0.6
const PACK_DETOUR := 0.8
const PACK_ROOM := 3.0
const PACK_SPREAD := 12.0
const PACK_ALONE := 5.0
const PACK_PREY := 1.4

## How people fight together. Those within BAND_LINK metres of each other act as
## one, or within CHIEF_SHOUT of a leader. They attack once this share of them
## could strike at once, BAND_ENOUGH, and are then set on it for BAND_COMMITTED
## turns. They fall back no more than BAND_RETREAT metres at a time, and won't go
## further round than BAND_FURTHEST.
const BAND_LINK := 9.0
const BAND_ENOUGH := 0.5
const BAND_COMMITTED := 3
const BAND_RETREAT := 20.0
const BAND_FURTHEST := 90.0
## What a wizard, a chief and one of the Foe's chosen count for in a fight,
## against one ordinary enemy.
const MIGHT_OF_WIZARD := 1.3
const MIGHT_OF_CHIEF := 1.6
const MIGHT_OF_CHOSEN := 4.0
## Without a leader their patience is this share of what it would be.
const LEADERLESS := 0.4
## Beyond this distance, in metres, a wizard who can see them matters less, up to
## twice as far.
const DANGER_REACH := 15.0
## Those who hold a town or a castle wait this many turns longer, stand against
## worse odds by this factor, and stay this near to their posts.
const GUARDS_PATIENCE := 2
const GUARDS_DARING := 0.6
const GUARDS_LEASH := 7.0
## This close, people notice somebody being hurt whichever way they face.
const WITNESS := 8.0

## What sorts of people fight like. `care` is how much they mind being in view,
## and `magic` how much more or less it frightens them than it does a bandit.
## `daring` is the least strength they attack with, for each unit of the
## wizards', `patience` how many turns they would rather wait or fall back than
## attack, and `courage` how much more nerve they have. `together` is how near to
## each other they must be to act as one, against the usual distances, if it isn't 1.
const TEMPERS := {
	"bandit": {"care": 1.0, "magic": 1.0, "daring": 0.65, "patience": 3.0, "courage": 1.0},
	"outlaw": {"care": 1.0, "magic": 1.2, "daring": 0.65, "patience": 2.0, "courage": 0.85, "together": 0.5},
	"folk": {"care": 1.1, "magic": 1.4, "daring": 0.7, "patience": 3.0, "courage": 1.1},
	"zealot": {"care": 0.6, "magic": 0.6, "daring": 0.25, "patience": 1.0, "courage": 1.4},
	"dark": {"care": 0.9, "magic": 0.4, "daring": 0.6, "patience": 3.0, "courage": 1.1},
}
const TEMPER_SHAPE := {"care": TYPE_FLOAT, "magic": TYPE_FLOAT, "daring": TYPE_FLOAT, "patience": TYPE_FLOAT, "courage": TYPE_FLOAT, "together?": TYPE_FLOAT}
## Whose people have which. The Foe's own wizards are "dark".
const TEMPER_OF := {Faction.NOBODY: "folk", Faction.FOE: "bandit", Faction.WITCHFINDERS: "zealot", Faction.OUTLAWS: "outlaw"}
## Those with less care than this don't step back into cover after a shot.
const CARELESS := 0.7

## Creatures of the old stories. `model` is one of Beast.KINDS or Figure.LOOKS.
## `mp` is how far they go in a turn, and `turns` how many times they act in one.
## `girth` is half their width, and `stature` their height as a share of a
## person's, and `pack` how many there are for each man who would have held the
## place. Those that are `fearless` lose no nerve, whatever happens, unless they
## are an `animal` and a Druid sets out to panic them. `courage` is how much more
## nerve they have than a bandit. Those that are `heavy` can't be blown about.
## `skill` is as in ATTRIBUTES, and `armour` is
## taken off every blow and arrow. People can have those too.
const CREATURES := {
	"varg": {"title": "Varg", "model": "varg", "weapon": "", "hp": 75, "skill": 6, "mp": 24.0, "colour": Color("7b7f86"), "abilities": ["bite"], "girth": 0.45, "stature": 0.65, "courage": 1.8, "animal": true, "pack": 0.9},
	"cu_sith": {"title": "Cù-sìth", "model": "cu_sith", "weapon": "", "hp": 210, "skill": 7, "mp": 18.0, "turns": 2, "colour": Color("3f5a3c"), "abilities": ["worry", "dread_howl"], "girth": 0.6, "stature": 0.85, "fearless": true, "animal": true, "courage": 1.6, "pack": 0.32},
	"kelpie": {"title": "Kelpie", "model": "kelpie", "weapon": "", "hp": 240, "mp": 20.0, "turns": 2, "colour": Color("2f3a38"), "abilities": ["kick"], "girth": 0.65, "stature": 1.05, "fearless": true, "heavy": true, "animal": true, "courage": 1.6, "pack": 0.32},
	"ceffyl_dwr": {"title": "Ceffyl dŵr", "model": "ceffyl_dwr", "weapon": "", "hp": 230, "mp": 24.0, "turns": 2, "colour": Color("9aa0a6"), "abilities": ["toss"], "girth": 0.65, "stature": 1.05, "fearless": true, "heavy": true, "animal": true, "courage": 1.6, "pack": 0.32},
	"aughisky": {"title": "Aughisky", "model": "aughisky", "weapon": "", "hp": 200, "mp": 20.0, "turns": 2, "colour": Color("7a5638"), "abilities": ["devour"], "girth": 0.65, "stature": 1.05, "fearless": true, "heavy": true, "animal": true, "courage": 1.6, "pack": 0.32},
	"cu_sidhe": {"title": "Cú sídhe", "model": "cu_sith", "weapon": "", "hp": 160, "skill": 7, "mp": 18.0, "turns": 2, "colour": Color("3f5a3c"), "abilities": ["worry", "dread_howl"], "girth": 0.6, "stature": 0.85, "fearless": true, "animal": true, "courage": 1.6, "pack": 0.32},
	"nuckelavee": {"title": "Nuckelavee", "model": "nuckelavee", "weapon": "", "hp": 850, "mp": 15.0, "turns": 3, "colour": Color("7a2f28"), "abilities": ["long_arm", "foul_breath"], "girth": 0.8, "stature": 1.4, "fearless": true, "heavy": true, "pack": 0.12},
	"lindworm": {"title": "Lindworm", "model": "lindworm", "weapon": "", "hp": 740, "armour": 10, "mp": 15.0, "turns": 3, "colour": Color("5c6a45"), "abilities": ["fangs", "venom"], "girth": 0.8, "stature": 1.0, "fearless": true, "heavy": true, "animal": true, "courage": 2.2, "pack": 0.12},
	"twrch_trwyth": {"title": "Twrch Trwyth", "model": "boar", "weapon": "", "hp": 640, "armour": 8, "mp": 18.0, "turns": 3, "colour": Color("4a3b32"), "abilities": ["gore", "bristles"], "girth": 0.8, "stature": 1.1, "fearless": true, "heavy": true, "pack": 0.12},
	"troll": {"title": "Troll", "model": "troll", "weapon": "", "hp": 520, "skill": 3, "armour": 8, "mp": 11.0, "turns": 2, "colour": Color("6d6a5f"), "abilities": ["club", "hurl"], "girth": 0.8, "stature": 1.7, "fearless": true, "heavy": true, "pack": 0.22},
	"redcap": {"title": "Redcap", "model": "redcap", "weapon": "", "hp": 100, "skill": 7, "mp": 15.0, "colour": Color("7d1f1a"), "abilities": ["pike"], "girth": 0.3, "stature": 0.7, "fearless": true, "pack": 1.1},
	"draugr": {"title": "Draugr", "model": "draugr", "weapon": "", "hp": 130, "skill": 4, "armour": 8, "mp": 11.0, "colour": Color("4c5a66"), "abilities": ["barrow_blade", "dead_stare"], "stature": 1.1, "fearless": true, "heavy": true, "pack": 1.25},
}
## How much a bandit or a creature would give to take a point of someone's nerve,
## compared with a point of their health.
const WORTH_OF_FRIGHT := 5.0

## What bandits of each class are called when they serve someone, by faction.
const FOLLOWERS := {
	Faction.NOBODY: {"brute": "Militiaman", "archer": "Archer", "chief": "Reeve"},
	Faction.FOE: {"brute": "Bandit", "archer": "Archer", "chief": "Bandit chief"},
	Faction.WITCHFINDERS: {"brute": "Zealot", "archer": "Gunner", "chief": "Witchfinder"},
	Faction.OUTLAWS: {"brute": "Bandit", "archer": "Poacher", "chief": "Bandit chief"},
}

## Bandits do the Foe's work abroad, because it pays them. On its own land it has
## the people who live there, whether they like it or not.
const PRESSED := {"brute": "Pressed man", "archer": "Pressed archer", "chief": "Overseer"}

## The same for those who serve nobody in the north and west.
const FREE_FOLK := {
	"waste": {"brute": "Housecarl", "archer": "Bowman", "chief": "Jarl"},
	"mountain": {"brute": "Housecarl", "archer": "Bowman", "chief": "Jarl"},
	"coast": {"brute": "Clansman", "archer": "Bowman", "chief": "Chieftain"},
	"moor": {"brute": "Clansman", "archer": "Bowman", "chief": "Chieftain"},
}

## The models of those who dress for the part. For now they fight as bandits do.
const LIVERY := {
	Faction.WITCHFINDERS: {"brute": "zealot", "archer": "gunner", "chief": "witchfinder"},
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


## Whether an ability is aimed at that.
static func is_at(ability: Dictionary, what: At) -> bool:
	return KINDS[ability["kind"]]["at"] == what


## Whether something in KINDS is true of an ability, such as "loud".
static func is_kind(ability: Dictionary, what: String) -> bool:
	return KINDS[ability["kind"]].get(what, false)


## Whether an ability reaches only as far as an arm or a weapon does.
static func is_close(ability: Dictionary) -> bool:
	return ability.get("melee", false) or ability.get("touch", false)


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


## Experience for beating one of these.
static func worth(id: String) -> float:
	return FOLK["brute"]["worth"] / CREATURES[id]["pack"] if id in CREATURES else FOLK[id]["worth"]


## What a set of boons does, a line for each.
static func describe_boons(boons: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	for what: String in boons:
		if what == "spells":
			for id: String in boons[what]:
				for part: String in boons[what][id]:
					var more: float = boons[what][id][part]
					var name: String = {"damage": "healing" if is_kind(ABILITIES[id], "heals") else "damage", "cooldown": "turns to wait", "gain": "energy gained", "radius": "m wider", "distance": "m further"}.get(part, part)
					lines.append("%s: %s%s %s" % [ABILITIES[id]["name"], "+" if more > 0.0 else "", String.num(more, 1).trim_suffix(".0"), name])
		elif what in ATTRIBUTES:
			lines.append("%+d %s" % [boons[what], what])
		else:
			var amount: float = boons[what] * (100.0 if what in SHARES else 1.0)
			lines.append(BOONS[what] % amount if "%" in BOONS[what] else BOONS[what])
	return lines


## exposure is the share of the target's body the attacker can see, 0 to 1, and
## parry how much harder than usual they are to hit hand to hand.
static func hit_chance(ability: Dictionary, distance: float, exposure: float, parry := 0.0) -> float:
	var left := strength(ability, distance)
	if exposure <= 0.0 or left <= 0.0:
		return 0.0
	if ability.get("melee", false):
		return clampf(MELEE_CHANCE + ability.get("aim", 0.0) - parry, 0.25, 0.97)
	return clampf((lerpf(0.95, 0.6, minf(1.0, distance / ability["range"])) + ability.get("aim", 0.0)) * exposure, 0.05, 0.95) * left


static func blast_damage(base: float, distance: float, radius: float, exposure: float) -> int:
	if distance >= radius or exposure <= 0.0:
		return 0
	return maxi(1, roundi(base * lerpf(1.0, 0.4, distance / radius) * lerpf(0.4, 1.0, exposure)))


## Nerve taken by a fright that spreads from a point. Cover doesn't lessen it, but
## it doesn't pass through walls.
static func blast_fright(base: float, distance: float, radius: float, exposure: float) -> float:
	if distance >= radius or exposure <= 0.0:
		return 0.0
	return base * lerpf(1.0, 0.5, distance / radius)


static func fall_damage(drop: float) -> int:
	return maxi(0, ceili((drop - SAFE_FALL) * FALL_DAMAGE_PER_METRE))


## Movement and energy are counted in tenths, as they are shown. Otherwise 4.96
## would look like 5.0, and not be enough for something that costs 5.
static func tenths(amount: float) -> float:
	return roundf(amount * 10.0) / 10.0


static func move_cost(metres: float, sprint: bool) -> Vector2:
	if sprint:
		return Vector2(metres * SPRINT_MOVE_FACTOR, metres * SPRINT_ENERGY_PER_METRE)
	return Vector2(metres, 0.0)


static func max_distance(mp: float, energy: float, sprint: bool) -> float:
	if sprint:
		return minf(mp / SPRINT_MOVE_FACTOR, energy / SPRINT_ENERGY_PER_METRE)
	return mp


## Someone in the air covers ground as fast as if they sprinted, but it is the
## wind that does the work.
static func max_flight(mp: float) -> float:
	return mp / SPRINT_MOVE_FACTOR


static func flight_cost(metres: float) -> float:
	return tenths(metres * SPRINT_MOVE_FACTOR)


## An ability as someone of this class has it, to be changed freely.
static func ability_of(id: String, class_id: String) -> Dictionary:
	var data: Dictionary = ABILITIES[id].duplicate()
	if id == being(class_id).get("ranged", ""):
		data.merge(being(class_id).get("ranged_as", {}), true)
	return data


## The spells that a class can learn, in order.
static func spells_of(class_id: String) -> Array:
	var about: Dictionary = CLASSES[class_id]
	return about["abilities"].filter(func(id: String) -> bool: return id not in [about["melee"], about["ranged"]])


## A class of person or a kind of creature.
static func being(id: String) -> Dictionary:
	return CREATURES[id] if id in CREATURES else FOLK[id] if id in FOLK else COMMONERS[id] if id in COMMONERS else CLASSES[id]


static func followers(side: Faction.Side, land: String) -> Dictionary:
	return FREE_FOLK[land] if side == Faction.NOBODY and land else FOLLOWERS[side]


static func pack_size(creature: String, men: int) -> int:
	return maxi(1, roundi(men * CREATURES[creature]["pack"]))

class_name Beings
extends RefCounted
## Everyone and everything that can be in a battle: the classes of wizard, the people
## who fight them, those who only live there, and the creatures of the old stories.

## How many enemies there are in a single battle, with their chief.
const USUAL_ENEMIES := 10
## And at the Foe's palace.
const PALACE_ENEMIES := 15

## The classes of wizard. `melee` and `ranged` are the abilities that everyone in
## a class knows, and the rest are spells to be learned. `ranged_as` is what is
## different about theirs, with one of Bolts.KINDS. Keys 1 to 9 follow the order
## of `abilities`. `spirit` is the one of SPIRITS that they can raise.
const CLASSES := {
	"magus": {"title": "Magus", "look": "mercenary", "weapon": "staff", "hp": 120, "colour": Color("b5402e"), "melee": "strike", "ranged": "firebolt", "abilities": ["strike", "firebolt", "fireball", "wall_of_flame", "will_o_the_wisp", "raise_spirit"], "spirit": "logi"},
	"druid": {"title": "Druid", "look": "herdsman", "weapon": "staff", "hp": 140, "colour": Color("5c7a3a"), "melee": "strike", "ranged": "staff_bolt", "ranged_as": {"name": "Elf-shot", "bolt": "flint"}, "abilities": ["strike", "staff_bolt", "break_stone", "swamp", "crows", "fylgja", "raise_spirit"], "spirit": "woodwose"},
	"sea_witch": {"title": "Sea Witch", "look": "fishwife", "weapon": "staff", "hp": 120, "colour": Color("2f6f82"), "melee": "strike", "ranged": "staff_bolt", "ranged_as": {"name": "Brine lash", "kind": "lash", "bolt": "water", "douses": 2.2}, "abilities": ["strike", "staff_bolt", "mend", "fog", "raise_storm", "flood", "raise_spirit"], "spirit": "morgen"},
	"augur": {"title": "Augur", "look": "falconer", "weapon": "staff", "hp": 100, "colour": Color("b9b48f"), "melee": "strike", "ranged": "staff_bolt", "ranged_as": {"name": "Stoop", "bolt": "falcon", "guided": true}, "abilities": ["strike", "staff_bolt", "gust", "scry", "fly", "raise_spirit"], "spirit": "kari"},
	"warlock": {"title": "Warlock", "look": "scholar", "weapon": "staff", "hp": 120, "colour": Color("5b3a73"), "melee": "strike", "ranged": "staff_bolt", "ranged_as": {"name": "Long shadow", "bolt": "shadow"}, "abilities": ["strike", "staff_bolt", "drain", "unsettle", "hearten", "doppelganger", "raise_spirit"], "spirit": "sending"},
}

const CLASS_SHAPE := {
	"title": TYPE_STRING, "look": TYPE_STRING, "weapon": TYPE_STRING, "hp": TYPE_INT, "colour": TYPE_COLOR,
	"melee": TYPE_STRING, "ranged": TYPE_STRING, "ranged_as?": TYPE_DICTIONARY, "abilities": TYPE_ARRAY, "spirit": TYPE_STRING,
}

## Everyone else who fights on foot. `worth` is the experience shared out for
## beating one, for a squad of the usual size, and `initiate` who takes the place
## of each kind of bandit once the Foe sends wizards.
const FOLK := {
	"brute": {"title": "Bandit", "weapon": "sword", "hp": 90, "colour": Color("5a4636"), "abilities": ["sword"], "worth": 4.0, "initiate": "sworn"},
	"chief": {"title": "Bandit chief", "weapon": "headsman", "hp": 140, "skill": 7, "armour": 4, "colour": Color("6d1f1c"), "abilities": ["great_axe"], "chief": true, "worth": 10.0, "initiate": "adept"},
	"archer": {"title": "Archer", "weapon": "bow", "hp": 70, "skill": 3, "colour": Color("6e6248"), "abilities": ["bow"], "worth": 4.0, "initiate": "acolyte"},
	"sworn": {"title": "Sworn blade", "look": "sworn", "weapon": "longsword", "hp": 95, "skill": 6, "armour": 5, "colour": Color("2a2830"), "abilities": ["black_blade", "wither"], "worth": 5.0},
	"acolyte": {"title": "Acolyte", "look": "acolyte", "weapon": "", "hp": 75, "skill": 3, "colour": Color("3a3640"), "abilities": ["grave_light", "whisper", "blight"], "worth": 5.0},
	"adept": {"title": "Adept", "look": "adept", "weapon": "staff", "hp": 130, "colour": Color("46324f"), "abilities": ["grave_light", "crows", "mend", "blight"], "chief": true, "worth": 12.0},
}

## For everybody who isn't a wizard of the college, and for creatures.
const BEING_SHAPE := {
	"title": TYPE_STRING, "weapon": TYPE_STRING, "hp": TYPE_INT, "colour": TYPE_COLOR, "abilities": TYPE_ARRAY,
	"many?": TYPE_STRING, "look?": TYPE_STRING, "model?": TYPE_STRING, "skill?": TYPE_INT, "armour?": TYPE_INT, "mp?": TYPE_FLOAT, "turns?": TYPE_INT, "courage?": TYPE_FLOAT,
	"girth?": TYPE_FLOAT, "stature?": TYPE_FLOAT, "pack?": TYPE_FLOAT, "worth?": TYPE_FLOAT, "initiate?": TYPE_STRING, "kind?": TYPE_INT,
	"chief?": TYPE_BOOL, "fearless?": TYPE_BOOL, "animal?": TYPE_BOOL, "heavy?": TYPE_BOOL,
	"source?": TYPE_STRING, "alarm?": TYPE_FLOAT, "fireproof?": TYPE_BOOL, "needs_sky?": TYPE_BOOL,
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

## Creatures of the old stories. `model` is one of Beast.KINDS or Figure.LOOKS.
## `mp` is how far they go in a turn, and `turns` how many times they act in one.
## `girth` is half their width, and `stature` their height as a share of a
## person's, and `pack` how many there are for each man who would have held the
## place. Those that are `fearless` lose no nerve, whatever happens, unless they
## are an `animal` and a fylgja goes for them. `courage` is how much more
## nerve they have than a bandit. Those that are `heavy` can't be blown about.
## `skill` is as in Growth.ATTRIBUTES, and `armour` is taken off every blow and arrow.
## People can have those too. `many` is what several are called, if it isn't the title with an "s".
const CREATURES := {
	"varg": {"title": "Varg", "model": "varg", "weapon": "", "hp": 75, "skill": 6, "mp": 24.0, "colour": Color("7b7f86"), "abilities": ["bite"], "girth": 0.45, "stature": 0.65, "courage": 1.8, "animal": true, "pack": 0.9},
	"cu_sith": {"title": "Cù-sìth", "many": "cù-sìth", "model": "cu_sith", "weapon": "", "hp": 210, "skill": 7, "mp": 18.0, "turns": 2, "colour": Color("3f5a3c"), "abilities": ["worry", "dread_howl"], "girth": 0.6, "stature": 0.85, "fearless": true, "animal": true, "courage": 1.6, "pack": 0.32},
	"kelpie": {"title": "Kelpie", "model": "kelpie", "weapon": "", "hp": 240, "mp": 20.0, "turns": 2, "colour": Color("2f3a38"), "abilities": ["kick"], "girth": 0.65, "stature": 1.05, "fearless": true, "heavy": true, "animal": true, "courage": 1.6, "pack": 0.32},
	"ceffyl_dwr": {"title": "Ceffyl dŵr", "many": "ceffylau dŵr", "model": "ceffyl_dwr", "weapon": "", "hp": 230, "mp": 24.0, "turns": 2, "colour": Color("9aa0a6"), "abilities": ["toss"], "girth": 0.65, "stature": 1.05, "fearless": true, "heavy": true, "animal": true, "courage": 1.6, "pack": 0.32},
	"aughisky": {"title": "Aughisky", "many": "aughiskies", "model": "aughisky", "weapon": "", "hp": 200, "mp": 20.0, "turns": 2, "colour": Color("7a5638"), "abilities": ["devour"], "girth": 0.65, "stature": 1.05, "fearless": true, "heavy": true, "animal": true, "courage": 1.6, "pack": 0.32},
	"cu_sidhe": {"title": "Cú sídhe", "many": "cú sídhe", "model": "cu_sith", "weapon": "", "hp": 160, "skill": 7, "mp": 18.0, "turns": 2, "colour": Color("3f5a3c"), "abilities": ["worry", "dread_howl"], "girth": 0.6, "stature": 0.85, "fearless": true, "animal": true, "courage": 1.6, "pack": 0.32},
	"nuckelavee": {"title": "Nuckelavee", "model": "nuckelavee", "weapon": "", "hp": 850, "mp": 15.0, "turns": 3, "colour": Color("7a2f28"), "abilities": ["long_arm", "foul_breath"], "girth": 0.8, "stature": 1.4, "fearless": true, "heavy": true, "pack": 0.12},
	"lindworm": {"title": "Lindworm", "model": "lindworm", "weapon": "", "hp": 740, "armour": 10, "mp": 15.0, "turns": 3, "colour": Color("5c6a45"), "abilities": ["fangs", "venom"], "girth": 0.8, "stature": 1.0, "fearless": true, "heavy": true, "animal": true, "courage": 2.2, "pack": 0.12},
	"twrch_trwyth": {"title": "Twrch Trwyth", "many": "twrch trwyth", "model": "boar", "weapon": "", "hp": 640, "armour": 8, "mp": 18.0, "turns": 3, "colour": Color("4a3b32"), "abilities": ["gore", "bristles"], "girth": 0.8, "stature": 1.1, "fearless": true, "heavy": true, "pack": 0.12},
	"troll": {"title": "Troll", "model": "troll", "weapon": "", "hp": 520, "skill": 3, "armour": 8, "mp": 11.0, "turns": 2, "colour": Color("6d6a5f"), "abilities": ["club", "hurl"], "girth": 0.8, "stature": 1.7, "fearless": true, "heavy": true, "pack": 0.22},
	"redcap": {"title": "Redcap", "model": "redcap", "weapon": "", "hp": 100, "skill": 7, "mp": 15.0, "colour": Color("7d1f1a"), "abilities": ["pike"], "girth": 0.3, "stature": 0.7, "fearless": true, "pack": 1.1},
	"draugr": {"title": "Draugr", "many": "draugar", "model": "draugr", "weapon": "", "hp": 130, "skill": 4, "armour": 8, "mp": 11.0, "colour": Color("4c5a66"), "abilities": ["barrow_blade", "dead_stare"], "stature": 1.1, "fearless": true, "heavy": true, "pack": 1.25},
}

## What wizards can raise. `source` is what each comes out of: see Wellspring. `alarm`
## is the support that the witchfinders gain in a hundred whose people have seen one,
## and lived. People mind the dead walking far more than the rest. One that
## `needs_sky` blows apart under a roof.
const SPIRITS := {
	"logi": {"title": "Logi", "look": "spirit", "weapon": "", "hp": 130, "skill": 7, "mp": 13.0, "turns": 2, "colour": Color("ff7a24"), "abilities": ["spirit_blow"], "fearless": true, "source": "fire", "alarm": 5.0, "fireproof": true},
	"woodwose": {"title": "Woodwose", "look": "spirit", "weapon": "", "hp": 160, "skill": 6, "mp": 12.0, "turns": 2, "colour": Color("86c25a"), "abilities": ["spirit_blow"], "fearless": true, "source": "tree", "alarm": 5.0},
	"morgen": {"title": "Morgen", "look": "spirit", "weapon": "", "hp": 140, "skill": 7, "mp": 13.0, "turns": 2, "colour": Color("2f8fa8"), "abilities": ["spirit_blow"], "fearless": true, "source": "water", "alarm": 5.0},
	"kari": {"title": "Kári", "look": "spirit", "weapon": "", "hp": 90, "skill": 7, "mp": 19.0, "turns": 2, "colour": Color("d5e4f2"), "abilities": ["spirit_blow"], "fearless": true, "source": "sky", "alarm": 5.0, "needs_sky": true},
	"sending": {"title": "Sending", "look": "spirit", "weapon": "", "hp": 140, "skill": 7, "mp": 13.0, "turns": 2, "colour": Color("7d6aa0"), "abilities": ["spirit_blow"], "fearless": true, "source": "corpse", "alarm": 15.0},
}

## The beasts that go before the druids, one for each. See Fylgja. They differ in shape
## alone: nothing can hurt them, and they go as far in a turn as their druid does.
const FYLGJUR := {
	"stag": {"title": "Stag", "look": "stag", "weapon": "", "hp": 100, "colour": Color("b3d9ff"), "abilities": ["daunt"], "fearless": true, "stature": 1.0},
	"wolf": {"title": "Wolf", "look": "wolf", "weapon": "", "hp": 100, "colour": Color("b3d9ff"), "abilities": ["daunt"], "fearless": true, "stature": 0.65},
	"bear": {"title": "Bear", "look": "bear", "weapon": "", "hp": 100, "colour": Color("b3d9ff"), "abilities": ["daunt"], "fearless": true, "stature": 0.7},
	"fox": {"title": "Fox", "look": "fox", "weapon": "", "hp": 100, "colour": Color("b3d9ff"), "abilities": ["daunt"], "fearless": true, "stature": 0.55},
	"boar": {"title": "Boar", "look": "boar", "weapon": "", "hp": 100, "colour": Color("b3d9ff"), "abilities": ["daunt"], "fearless": true, "stature": 0.6},
	"eagle": {"title": "Eagle", "look": "eagle", "weapon": "", "hp": 100, "colour": Color("b3d9ff"), "abilities": ["daunt"], "fearless": true, "stature": 1.0},
}

## Bandits do the Foe's work abroad, because it pays them. On its own land it has
## the people who live there, whether they like it or not.
const PRESSED := {"brute": "Pressed man", "archer": "Pressed archer", "chief": "Overseer"}

## And in the north and west, those who serve nobody. A clan has nobody above its
## chieftain. See Faction.SIDES for the `lord`.
const FREE_FOLK := {
	"waste": {"brute": "Housecarl", "archer": "Bowman", "chief": "Hersir", "lord": "Jarl"},
	"mountain": {"brute": "Housecarl", "archer": "Bowman", "chief": "Hersir", "lord": "Jarl"},
	"coast": {"brute": "Clansman", "archer": "Bowman", "chief": "Chieftain"},
	"moor": {"brute": "Clansman", "archer": "Bowman", "chief": "Chieftain"},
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


## Experience for beating one of these.
static func worth(id: String) -> float:
	return FOLK["brute"]["worth"] / CREATURES[id]["pack"] if id in CREATURES else FOLK[id]["worth"]


## An ability as someone of this class has it, to be changed freely.
static func ability_of(id: String, class_id: String) -> Dictionary:
	var data: Dictionary = Abilities.ALL[id].duplicate()
	if id == of(class_id).get("ranged", ""):
		data.merge(of(class_id).get("ranged_as", {}), true)
	return data


## The spells that a class can learn, in order, some of them only from a higher level.
static func spells_of(class_id: String) -> Array:
	var about: Dictionary = CLASSES[class_id]
	return about["abilities"].filter(func(id: String) -> bool: return id not in [about["melee"], about["ranged"]])


## A class of person or a kind of creature.
static func of(id: String) -> Dictionary:
	return CREATURES[id] if id in CREATURES else SPIRITS[id] if id in SPIRITS else FYLGJUR[id] if id in FYLGJUR else FOLK[id] if id in FOLK else COMMONERS[id] if id in COMMONERS else CLASSES[id]


## Whether somebody is one of the Foe's lesser wizards.
static func is_initiate(id: String) -> bool:
	return FOLK.values().any(func(about: Dictionary) -> bool: return about.get("initiate", "") == id)


## What those who fight for a side are called. The head of a county sends others to
## do the fighting, and only leads it `at_their_castle`.
static func followers(side: Faction.Side, land: String, at_their_castle := false) -> Dictionary:
	var names: Dictionary = FREE_FOLK[land] if side == Faction.NOBODY and land else Faction.SIDES[side]["followers"]
	return names.merged({"chief": names["lord"]}, true) if at_their_castle and "lord" in names else names


## What a side's people are called when there are several: "bandits", or "of the
## Jarl's men" for those of a free hundred, who answer to the head of their county.
static func force(side: Faction.Side, land: String) -> String:
	return Faction.SIDES[side]["force"].format(followers(side, land, true))


static func pack_size(creature: String, men: int) -> int:
	return maxi(1, roundi(men * CREATURES[creature]["pack"]))

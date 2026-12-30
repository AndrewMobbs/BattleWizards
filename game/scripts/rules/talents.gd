class_name Talents
extends RefCounted
## What wizards can learn as they gain experience, beyond a higher attribute.
## `school` keeps a talent for one class, and `level` keeps it for those who have
## risen that far. One that improves spells also has to wait until the wizard has
## gone up a level since learning one of them.

const ALL := {
	"hardy": {"name": "Hardy", "about": "Heals faster, and takes more killing", "boons": {"health": 15, "healing": 0.25}},
	"unshaken": {"name": "Unshaken", "about": "Keeps a cool head, and wastes no strength on fear", "boons": {"energy": 2.0, "calm": 0.34}},
	"light_feet": {"name": "Light feet", "about": "Covers more ground, and walks away from a fight without a parting blow", "boons": {"move": 2.0, "light_feet": 1}},
	"keen_eye": {"name": "Keen eye", "about": "Finds the gap in any cover", "boons": {"aim": 0.05, "past_cover": 0.34}},
	"steady_hand": {"name": "Steady hand", "level": 4, "about": "Aims as well in the enemy's turn as in their own", "boons": {"steady_hand": 1}},
	"duellist": {"name": "Duellist", "about": "Trained by a fencing master", "boons": {"blow_aim": 0.08, "parry": 0.08}},
	"deep_well": {"name": "Deep well", "level": 6, "about": "Has more power to draw on", "boons": {"energy": 1.0, "breath": 0.25}},
	"good_terms": {"name": "Good terms", "level": 8, "about": "Keeps every promise, and is asked for less", "boons": {"spells": {"raise_spirit": {"upkeep": -1.0}}}},
	"white_heat": {"name": "White heat", "school": "magus", "about": "Fire that melts lead", "boons": {"spells": {"fireball": {"damage": 18}, "wall_of_flame": {"damage": 12}}}},
	"quick_match": {"name": "Quick match", "school": "magus", "level": 6, "about": "Fire comes when it's called", "boons": {"spells": {"fireball": {"cooldown": -1}, "wall_of_flame": {"cooldown": -1}}}},
	"murder": {"name": "A murder of crows", "school": "druid", "about": "The crows bring friends", "boons": {"spells": {"crows": {"turns": 1, "damage": 3}}}},
	"deep_bog": {"name": "Deep bog", "school": "druid", "about": "The land opens wider", "boons": {"spells": {"swamp": {"radius": 1.5}, "break_stone": {"radius": 0.4}}}},
	"healing_hands": {"name": "Healing hands", "school": "sea_witch", "about": "The tide brings back what it took", "boons": {"spells": {"mend": {"damage": 20}}}},
	"haar": {"name": "The haar", "school": "sea_witch", "about": "Cold fog off the northern sea", "boons": {"spells": {"fog": {"radius": 1.5, "turns": 1}}}},
	"far_sight": {"name": "Far sight", "school": "augur", "about": "The birds go further", "boons": {"spells": {"scry": {"radius": 3.0, "energy": -1.0}}}},
	"strong_wind": {"name": "Strong wind", "school": "augur", "about": "A gale in a clenched fist", "boons": {"spells": {"gust": {"distance": 2.0, "damage": 10}}}},
	"dread": {"name": "Dread", "school": "warlock", "about": "Knows what everyone is afraid of", "boons": {"spells": {"unsettle": {"fright": 1.5}}}},
	"deep_draught": {"name": "Deep draught", "school": "warlock", "about": "Takes more, and keeps more", "boons": {"spells": {"drain": {"damage": 10, "gain": 1.5}}}},
}
const SHAPE := {"name": TYPE_STRING, "about": TYPE_STRING, "boons": TYPE_DICTIONARY, "school?": TYPE_STRING, "level?": TYPE_INT}


## What a wizard could choose now.
static func open_to(wizard: Wizard) -> Array[String]:
	return ahead_of(wizard).filter(func(id: String) -> bool: return why_not(wizard, id) == "")


## Everything their school allows that they don't have, now or later.
static func ahead_of(wizard: Wizard) -> Array[String]:
	var list: Array[String] = []
	for id: String in ALL:
		if id not in wizard.talents and ALL[id].get("school", wizard.class_id) == wizard.class_id:
			list.append(id)
	return list


## What a wizard has to do before they can choose a talent of their school, or
## nothing if they can.
static func why_not(wizard: Wizard, id: String) -> String:
	var spells: Array = ALL[id]["boons"].get("spells", {}).keys()
	var known := spells.filter(func(spell: String) -> bool: return spell in wizard.spells)
	if not spells.is_empty() and known.is_empty():
		return "learn %s first" % " or ".join(spells.map(func(spell: String) -> String: return Abilities.ALL[spell]["name"]))
	var from: int = ALL[id].get("level", 1)
	if not known.is_empty():
		from = maxi(from, known.map(wizard.level_to_improve).min())
	return "from level %d" % from if wizard.level < from else ""

class_name Talents
extends RefCounted
## What wizards can learn as they gain experience, beyond a higher attribute.
## `school` keeps a talent for one class.

const ALL := {
	"hardy": {"name": "Hardy", "about": "Heals faster, and takes more killing", "boons": {"health": 15, "healing": 0.25}},
	"unshaken": {"name": "Unshaken", "about": "Feels only two thirds of any fright", "boons": {"calm": 0.34}},
	"light_feet": {"name": "Light feet", "about": "Can walk away from a fight without taking a parting blow", "boons": {"light_feet": 1}},
	"steady_hand": {"name": "Steady hand", "about": "Aims as well in the enemy's turn as in their own", "boons": {"steady_hand": 1}},
	"duellist": {"name": "Duellist", "about": "Trained by a fencing master", "boons": {"blow_aim": 0.08, "parry": 0.08}},
	"deep_well": {"name": "Deep well", "about": "Has more power to draw on", "boons": {"energy": 1.0, "breath": 0.25}},
	"white_heat": {"name": "White heat", "school": "magus", "about": "Fire that melts lead", "boons": {"spells": {"fireball": {"damage": 18}, "wall_of_flame": {"damage": 12}}}},
	"quick_match": {"name": "Quick match", "school": "magus", "about": "Fire comes when it's called", "boons": {"spells": {"fireball": {"cooldown": -1}, "wall_of_flame": {"cooldown": -1}}}},
	"murder": {"name": "A murder of crows", "school": "druid", "about": "The crows bring friends", "boons": {"spells": {"crows": {"turns": 1, "damage": 3}}}},
	"deep_bog": {"name": "Deep bog", "school": "druid", "about": "The land opens wider", "boons": {"spells": {"swamp": {"radius": 1.5}, "raise_earth": {"cooldown": -1}}}},
	"healing_hands": {"name": "Healing hands", "school": "sea_witch", "about": "The tide brings back what it took", "boons": {"spells": {"mend": {"damage": 20}}}},
	"haar": {"name": "The haar", "school": "sea_witch", "about": "Cold fog off the northern sea", "boons": {"spells": {"fog": {"radius": 1.5, "turns": 1}}}},
	"far_sight": {"name": "Far sight", "school": "augur", "about": "The birds go further", "boons": {"spells": {"scry": {"radius": 3.0, "energy": -1.0}}}},
	"strong_wind": {"name": "Strong wind", "school": "augur", "about": "A gale in a clenched fist", "boons": {"spells": {"gust": {"distance": 2.0, "damage": 10}}}},
	"dread": {"name": "Dread", "school": "warlock", "about": "Knows what everyone is afraid of", "boons": {"spells": {"unsettle": {"fright": 1.5}}}},
	"deep_draught": {"name": "Deep draught", "school": "warlock", "about": "Takes more, and keeps more", "boons": {"spells": {"drain": {"damage": 10, "gain": 1.5}}}},
}


static func open_to(wizard: Wizard) -> Array[String]:
	var list: Array[String] = []
	for id: String in ALL:
		if id not in wizard.talents and ALL[id].get("school", wizard.class_id) == wizard.class_id:
			list.append(id)
	return list

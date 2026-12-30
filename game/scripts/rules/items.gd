class_name Items
extends RefCounted
## Everything a wizard can wear or carry. Each item changes the same things that
## attributes and talents do. See Growth.BOONS.

## Where each kind of thing goes, in the order the character sheet shows them.
const SLOTS := {
	"weapon": "Weapon", "offhand": "Off hand", "body": "Body", "boots": "Boots",
	"neck": "Neck", "ring": "Ring", "belt_1": "Belt", "belt_2": "Belt",
}

## Striking with nothing in hand.
const BARE_HANDS := {"name": "Bare hands", "damage": 20, "mp": 3.0, "range": 1.5, "to_spirits": 0.0}

## kind: where it goes, or "draught" for what is drunk in battle and used up.
## `melee` replaces the wizard's basic strike. `model` is a weapon that Figure
## can put in a hand. Ordinary goods have a `price` and can be bought. Whatever
## has some magic in it has a `maker` too: the craftsman who makes it at the
## college with a wizard of at least that `level`, in so many `weeks`. Its price is
## for the materials. An `artefact` is the only one of its kind, and always has a
## price of another sort.
const KINDS := {
	# Weapons.
	"longsword": {"name": "Longsword", "kind": "weapon", "model": "longsword", "price": 60, "about": "A hand and a half of good steel.",
			"melee": {"damage": 44, "mp": 4.0, "range": 1.8}, "boons": {"parry": 0.03}},
	"rapier": {"name": "Rapier", "kind": "weapon", "model": "rapier", "price": 60, "about": "Quick and exact, and little use against mail.",
			"melee": {"damage": 34, "mp": 3.0, "range": 1.9}, "boons": {"blow_aim": 0.08, "parry": 0.04}},
	"poniard": {"name": "Poniard", "kind": "weapon", "model": "dagger", "price": 20, "about": "Easily hidden in a sleeve.",
			"melee": {"damage": 28, "mp": 3.0, "range": 1.5}, "boons": {"blow_aim": 0.05}},
	"stiletto": {"name": "Stiletto", "kind": "weapon", "model": "stiletto", "price": 30, "about": "All point and no edge. It goes in where the armour doesn't meet.",
			"melee": {"damage": 26, "mp": 3.0, "range": 1.5}, "boons": {"blow_aim": 0.10}},
	"penknife": {"name": "Penknife", "kind": "weapon", "model": "penknife", "price": 10, "about": "For trimming quills. It can be used on people, if they stand still.",
			"melee": {"damage": 22, "mp": 3.0, "range": 1.4}, "boons": {"blow_aim": 0.05}},
	"billhook": {"name": "Billhook", "kind": "weapon", "model": "billhook", "price": 30, "about": "Lays hedges, cuts hazel, and settles arguments.",
			"melee": {"damage": 38, "mp": 4.0, "range": 1.6}, "boons": {"blow_aim": 0.03}},
	"shillelagh": {"name": "Shillelagh", "kind": "weapon", "model": "shillelagh", "price": 30, "about": "Blackthorn, cured in the chimney for two winters.",
			"melee": {"damage": 42, "mp": 4.0, "range": 1.7, "to_spirits": 0.0}},
	"boathook": {"name": "Boathook", "kind": "weapon", "model": "boathook", "price": 25, "about": "Keeps trouble at a distance.",
			"melee": {"damage": 34, "mp": 4.0, "range": 2.3}},
	"charcoal_rake": {"name": "Charcoal rake", "kind": "weapon", "model": "charcoal_rake", "price": 15, "about": "Long enough to reach into a burning heap, and seven teeth to do it with.",
			"melee": {"damage": 32, "mp": 4.0, "range": 2.2}},
	"eel_spear": {"name": "Eel spear", "kind": "weapon", "model": "eel_spear", "price": 25, "about": "Seven blades, and none of them sharp. It is for keeping hold of things that don't want to be held.",
			"melee": {"damage": 30, "mp": 4.0, "range": 2.3}, "boons": {"blow_aim": 0.06}},
	"rowan_staff": {"name": "Rowan staff", "kind": "weapon", "model": "rowan", "price": 50, "maker": "carpenter", "weeks": 2, "level": 2, "about": "Cut living, and still in leaf. It gives a little strength back.",
			"melee": {"damage": 28, "mp": 4.0, "range": 1.9}, "boons": {"breath": 0.3}},
	"seeing_staff": {"name": "Seeress's staff", "kind": "weapon", "model": "seeing_staff", "price": 50, "maker": "brass-founder", "weeks": 2, "level": 2, "about": "Brass-knobbed and set with stones, as the sagas say.",
			"melee": {"damage": 28, "mp": 4.0, "range": 1.9, "to_spirits": 0.0}, "boons": {"aim": 0.04}},
	"black_mirror": {"name": "Black mirror", "kind": "weapon", "model": "mirror", "price": 50, "maker": "gem-cutter", "weeks": 2, "level": 2, "about": "Polished obsidian from across the ocean. Something looks back.",
			"melee": {"damage": 22, "mp": 3.0, "range": 1.5}, "boons": {"spells": {"unsettle": {"fright": 1.0}}}},
	"silver_knife": {"name": "Silver knife", "kind": "weapon", "model": "dagger", "price": 80, "maker": "silversmith", "weeks": 3, "level": 3, "about": "Too soft to hold an edge, and yet it does.",
			"melee": {"damage": 34, "mp": 3.0, "range": 1.5, "to_spirits": 1.5}, "boons": {"blow_aim": 0.08, "energy": 0.5}},
	"moonlit_rapier": {"name": "Moonlit rapier", "kind": "weapon", "model": "rapier", "price": 140, "maker": "swordsmith", "weeks": 4, "level": 4, "about": "Quenched at midnight in a bucket with the moon in it.",
			"melee": {"damage": 42, "mp": 3.0, "range": 1.9}, "boons": {"blow_aim": 0.12, "parry": 0.07}},
	"runed_sword": {"name": "Runed sword", "kind": "weapon", "model": "longsword", "price": 200, "maker": "swordsmith", "weeks": 5, "level": 5, "about": "Nobody will say what the runes mean.",
			"melee": {"damage": 52, "mp": 4.0, "range": 1.8}, "boons": {"blow_aim": 0.05, "parry": 0.04, "reaping": 1.0}},
	# Worn.
	"buckler": {"name": "Buckler", "kind": "offhand", "wear": "buckler", "price": 40, "about": "A fist-sized argument.", "boons": {"parry": 0.10}},
	"chained_book": {"name": "Chained book", "kind": "offhand", "price": 70, "maker": "bookbinder", "weeks": 3, "level": 3, "about": "It objects to being read aloud.", "boons": {"craft": 1}},
	"unchained_book": {"name": "Unchained book", "kind": "offhand", "wear": "book", "about": "It was chained up for a reason. It falls open at the page you didn't want.", "boons": {"craft": 1, "spells": {"drain": {"damage": 6}}, "nerve": -2.0}},
	"buff_coat": {"name": "Buff coat", "kind": "body", "price": 50, "about": "Oxhide as thick as a coin.", "boons": {"armour": 4}},
	"mail_shirt": {"name": "Mail shirt", "kind": "body", "price": 110, "about": "Old-fashioned, heavy, and still the best answer to a sword.", "boons": {"armour": 9, "move": -1.0}},
	"warded_coat": {"name": "Warded coat", "kind": "body", "price": 90, "maker": "tailor", "weeks": 3, "level": 3, "about": "Names are stitched inside the lining.", "boons": {"armour": 2, "nerve": 2.0}},
	"warded_mail": {"name": "Warded mail", "kind": "body", "price": 160, "maker": "armourer", "weeks": 4, "level": 4, "about": "One ring in every hundred has a word inside it.", "boons": {"armour": 9, "nerve": 2.0, "move": -0.5}},
	"riding_boots": {"name": "Riding boots", "kind": "boots", "price": 45, "about": "Broken in by someone else.", "boons": {"move": 0.8}},
	"silver_ring": {"name": "Silver ring", "kind": "ring", "price": 60, "maker": "silversmith", "weeks": 2, "level": 2, "about": "Holds a little power for later.", "boons": {"energy": 1.0}},
	"hagstone": {"name": "Hagstone", "kind": "neck", "price": 60, "maker": "gem-cutter", "weeks": 2, "level": 2, "about": "A pebble with a hole worn by the sea. Look through it and see true.", "boons": {"aim": 0.05}},
	"ember_pomander": {"name": "Ember pomander", "kind": "neck", "about": "A gold cage of live coals that has never gone out.", "boons": {"spells": {"firebolt": {"damage": 5}}}},
	# Drunk in battle.
	"healing_draught": {"name": "Healing draught", "kind": "draught", "price": 25, "maker": "apothecary", "weeks": 1, "level": 1, "about": "Drink it in battle to mend 40 health.", "drink": {"health": 40}},
	"cordial": {"name": "Cordial", "kind": "draught", "price": 30, "maker": "apothecary", "weeks": 1, "level": 1, "about": "Drink it in battle for 4 energy.", "drink": {"energy": 4.0}},
	"aqua_vitae": {"name": "Aqua vitae", "kind": "draught", "price": 15, "about": "Drink it in battle to steady the nerves by 6.", "drink": {"nerve": 6.0}},
	# Artefacts.
	"tyrfing": {"name": "Tyrfing", "kind": "weapon", "model": "tyrfing", "artefact": true,
			"about": "Dwarves were forced to make it, and cursed it. It gives back 3 energy for every life, and feeds on its owner between times.",
			"melee": {"damage": 62, "mp": 4.0, "range": 1.8}, "boons": {"blow_aim": 0.08, "reaping": 3.0, "health": -30}},
	"dyrnwyn": {"name": "Dyrnwyn", "kind": "weapon", "model": "dyrnwyn", "artefact": true,
			"about": "Rhydderch's white-hilted sword, which burns in a worthy hand. Its owner is never hidden, and never at rest.",
			"melee": {"damage": 54, "mp": 4.0, "range": 1.8}, "boons": {"will": 2, "spells": {"firebolt": {"damage": 8}, "fireball": {"damage": 12}}, "breath": -0.4}},
	"andvaranaut": {"name": "Andvaranaut", "kind": "ring", "artefact": true,
			"about": "Andvari's ring draws gold to itself: 12 riches a week. It also draws ruin.", "boons": {"riches": 12, "will": -2, "health": -10}},
	"cauldron_shard": {"name": "Shard of the Cauldron", "kind": "neck", "artefact": true,
			"about": "From the Cauldron of Rebirth, which gave the dead back without their voices.", "boons": {"healing": 0.4, "spells": {"mend": {"damage": 20}}, "nerve": -3.0}},
	"hound_collar": {"name": "Hound's collar", "kind": "neck", "artefact": true,
			"about": "Taken from a cù-sìth. People hear a third bark, and nobody quite trusts whoever wears it.", "boons": {"calm": 0.3, "spells": {"unsettle": {"fright": 2.0}}, "parry": -0.05}},
	"kelpie_bridle": {"name": "Kelpie's bridle", "kind": "offhand", "artefact": true,
			"about": "Whoever holds it has a kelpie's speed, and a kelpie's thirst for deep water.", "boons": {"move": 2.5, "vigour": -2}},
	"nuckelavee_gall": {"name": "Nuckelavee's gall", "kind": "neck", "artefact": true,
			"about": "A black bead that sickens everyone it touches, its owner a little more slowly.", "boons": {"spells": {"drain": {"damage": 14, "gain": 1.0}, "staff_bolt": {"damage": 8}}, "health": -20}},
	"lindworm_coat": {"name": "Lindworm coat", "kind": "body", "artefact": true,
			"about": "Shed skin, boiled in pitch as Ragnar did it. It turns blades, and it never quite dries.", "boons": {"armour": 14, "move": -1.5}},
	"twrch_comb": {"name": "Comb of Twrch Trwyth", "kind": "offhand", "artefact": true,
			"about": "Gold, from between the ears of a king who was turned into a boar. Its owner is obeyed like a king, and has a boar's patience.", "boons": {"will": 3, "nerve": 4.0, "parry": -0.06}},
	"troll_heart": {"name": "Troll's heart", "kind": "neck", "artefact": true,
			"about": "Trolls hide their hearts far away. This one is a stone, warm, and beats twice a day.", "boons": {"vigour": 4, "might": 2, "speed": -3}},
	"redcap_boots": {"name": "Redcap's boots", "kind": "boots", "artefact": true,
			"about": "Shod with iron, and always a little damp. They want to be where the blood is.", "boons": {"move": 2.0, "armour": 3, "will": -2}},
	"barrow_torc": {"name": "Barrow torc", "kind": "ring", "artefact": true,
			"about": "Gold from a dead king's neck, worn on the arm. The dead don't scare easily, or hurry.", "boons": {"calm": 0.5, "health": 20, "move": -1.5}},
	"wolf_fetter": {"name": "Broken fetter", "kind": "ring", "artefact": true,
			"about": "A ribbon made from the sound of a cat's footfall. It held the wolf once. Now nothing holds its owner.", "boons": {"light_feet": 1, "speed": 2, "armour": -4}},
}

## `boons` can hold anything in Growth.ATTRIBUTES and Growth.BOONS, and `spells`.
const SHAPE := {
	"name": TYPE_STRING, "kind": TYPE_STRING, "about": TYPE_STRING, "model?": TYPE_STRING, "wear?": TYPE_STRING,
	"price?": TYPE_INT, "maker?": TYPE_STRING, "weeks?": TYPE_INT, "level?": TYPE_INT, "artefact?": TYPE_BOOL, "boons?": TYPE_DICTIONARY,
	"melee?": {"damage": TYPE_INT, "mp": TYPE_FLOAT, "range": TYPE_FLOAT, "to_spirits?": TYPE_FLOAT},
	"drink?": {"health?": TYPE_FLOAT, "energy?": TYPE_FLOAT, "nerve?": TYPE_FLOAT},
}

## What each creature's lair hides, the first time one is cleared. Creatures of
## a kind share one.
const HOARDS := {
	"varg": "wolf_fetter", "cu_sith": "hound_collar", "kelpie": "kelpie_bridle", "ceffyl_dwr": "kelpie_bridle", "aughisky": "kelpie_bridle", "cu_sidhe": "hound_collar", "twrch_trwyth": "twrch_comb", "nuckelavee": "nuckelavee_gall",
	"lindworm": "lindworm_coat", "troll": "troll_heart", "redcap": "redcap_boots", "draugr": "barrow_torc",
}
## What the college has in its stores when the game begins.
const STORES: Array[String] = ["healing_draught", "healing_draught", "cordial", "aqua_vitae", "buff_coat", "buckler", "riding_boots"]


static func of(id: String) -> Dictionary:
	return KINDS[id]


## Whether an item goes in a slot.
static func fits(id: String, slot: String) -> bool:
	var kind: String = KINDS[id]["kind"]
	return slot.begins_with("belt") if kind == "draught" else slot == kind


## Ordinary things the college can buy, cheapest first.
static func goods() -> Array[String]:
	return _by_price(func(id: String) -> bool: return "price" in KINDS[id] and not is_crafted(id))


## Magical things that wizards make at the college, the cheapest first.
static func crafts() -> Array[String]:
	return _by_price(is_crafted)


static func _by_price(wanted: Callable) -> Array[String]:
	var list: Array[String] = []
	list.assign(KINDS.keys().filter(wanted))
	list.sort_custom(func(a: String, b: String) -> bool: return KINDS[a]["price"] < KINDS[b]["price"])
	return list


## Whether it has to be made at the college, and can't be bought.
static func is_crafted(id: String) -> bool:
	return "maker" in KINDS[id]


static func artefacts() -> Array:
	return KINDS.keys().filter(func(id: String) -> bool: return KINDS[id].get("artefact", false))


## What it does, a line for each thing.
static func describe(id: String) -> PackedStringArray:
	var item := of(id)
	var lines := PackedStringArray()
	if "melee" in item:
		lines.append("%d damage, %d movement, reaches %.1f m" % [item["melee"]["damage"], item["melee"]["mp"], item["melee"]["range"]])
		if "to_spirits" in item["melee"]:
			lines.append("Does spirits half as much harm again" if item["melee"]["to_spirits"] > 1.0 else "Does spirits no harm")
	lines.append_array(Growth.describe_boons(item.get("boons", {})))
	return lines

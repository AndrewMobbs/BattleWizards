extends CampaignTest
## Whether the tables of the game agree with each other. A new spell, creature,
## class or item that is missing from one of them fails here, and not in play.


func test_abilities_are_whole() -> void:
	for id: String in Rules.ABILITIES:
		for what: String in ["name", "kind", "mp", "energy", "cooldown", "range"]:
			check(what in Rules.ABILITIES[id], "%s has its %s" % [id, what])
		if "bolt" in Rules.ABILITIES[id]:
			check(Rules.ABILITIES[id]["bolt"] in Bolts.KINDS, "%s has a bolt that can be drawn" % id)


func test_everyone_has_abilities() -> void:
	for beings: Dictionary in [Rules.CLASSES, Rules.CREATURES]:
		for id: String in beings:
			check(beings[id]["abilities"].size() > 0 and beings[id]["abilities"].all(func(ability: String) -> bool: return ability in Rules.ABILITIES), "%s can use what it has" % id)
			check("title" in beings[id] and "hp" in beings[id] and "colour" in beings[id], "%s has a name, health and a colour" % id)


func test_classes_are_everywhere() -> void:
	for id: String in Wizard.LOOKS:
		check(id in Rules.CLASSES, "%s is a class" % id)
		check(id in Reports.RISEN, "%s has words for reaching a level" % id)
		check(id in Wizard.NAMES and Wizard.NAMES[id].size() > 0, "%s has names" % id)
		for name: String in Wizard.NAMES.get(id, []):
			check(name in Wizard.PEOPLE, "%s is somebody" % name)
		for look: String in Wizard.LOOKS[id]:
			check(look in Figure.LOOKS, "%s can be drawn as %s" % [id, look])
		check(id == "magus" or id in Rules.BOLTS, "%s has a ranged attack of its own" % id)
	for title: String in Chosen.FIVE:
		check(Chosen.FIVE[title]["class"] in Reports.SIGNS and Chosen.FIVE[title]["look"] in Figure.LOOKS, "%s leaves signs, and can be drawn" % title)
	for id: String in Rules.CLASSES:
		check(id in Wizard.LOOKS or Rules.worth(id) > 0.0, "%s is worth something to beat" % id)


func test_creatures_are_everywhere() -> void:
	for id: String in Rules.CREATURES:
		check(Rules.CREATURES[id]["model"] in Beast.KINDS or Rules.CREATURES[id]["model"] in Figure.LOOKS, "%s can be drawn" % id)
		check(Rules.pack_size(id, 10) > 0 and Rules.worth(id) > 0.0, "%s comes in some number, and is worth something" % id)
		check(id in OutlandMap.LAIRS, "%s has a lair" % id)
		check(id in Items.HOARDS and Items.HOARDS[id] in Items.KINDS, "%s hides something" % id)
		check(id in Reports.SIGHTINGS and Reports.SIGHTINGS[id].size() > 0, "%s is talked about" % id)
	for place: String in Atlas.LAIRS:
		check(Atlas.LAIRS[place] in Rules.CREATURES, "%s has a creature that exists" % place)


func test_items_and_talents_change_real_things() -> void:
	for tables: Dictionary in [Items.KINDS, Talents.ALL]:
		for id: String in tables:
			for spell: String in tables[id].get("boons", {}).get("spells", {}):
				check(spell in Rules.ABILITIES or spell == "ranged", "%s changes %s, which exists" % [id, spell])
				for what: String in tables[id]["boons"]["spells"][spell]:
					check(spell == "ranged" or what in Rules.ABILITIES[spell], "%s changes the %s of %s, which it has" % [id, what, spell])

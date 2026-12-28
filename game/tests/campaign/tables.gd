extends CampaignTest
## Whether the tables of the game agree with each other. A new spell, creature,
## class or item that is missing from one of them fails here, and not in play.


## See Shape. Without this, a misspelt entry would be left out without a word.
func test_no_table_has_a_stray_entry() -> void:
	var faults := Shape.faults("Rules.KINDS", Rules.KINDS, Rules.KIND_SHAPE)
	faults.append_array(Shape.faults("Rules.ABILITIES", Rules.ABILITIES, Rules.ABILITY_SHAPE))
	faults.append_array(Shape.faults("Rules.CLASSES", Rules.CLASSES, Rules.CLASS_SHAPE))
	faults.append_array(Shape.faults("Rules.FOLK", Rules.FOLK, Rules.BEING_SHAPE))
	faults.append_array(Shape.faults("Rules.COMMONERS", Rules.COMMONERS, Rules.BEING_SHAPE))
	faults.append_array(Shape.faults("Rules.CREATURES", Rules.CREATURES, Rules.BEING_SHAPE))
	faults.append_array(Shape.faults("Rules.TEMPERS", Rules.TEMPERS, Rules.TEMPER_SHAPE))
	faults.append_array(Shape.faults("Bolts.KINDS", Bolts.KINDS, Bolts.SHAPE))
	faults.append_array(Shape.faults("Items.KINDS", Items.KINDS, Items.SHAPE))
	faults.append_array(Shape.faults("Talents.ALL", Talents.ALL, Talents.SHAPE))
	faults.append_array(Shape.faults("Figure.LOOKS", Figure.LOOKS, Figure.LOOK_SHAPE))
	for county: Dictionary in Atlas.COUNTIES:
		faults.append_array(Shape.row_faults("Atlas.COUNTIES, %s" % county["name"], county, Atlas.COUNTY_SHAPE))
	faults.append_array(_faults_of_sides())
	var changes := {}
	for ability: String in Rules.ABILITY_SHAPE:
		changes[ability.trim_suffix("?") + "?"] = Rules.ABILITY_SHAPE[ability]
	for id: String in Rules.CLASSES:
		faults.append_array(Shape.row_faults("Rules.CLASSES, %s, ranged_as" % id, Rules.CLASSES[id].get("ranged_as", {}), changes))
	for kind: String in Rules.KINDS:
		faults.append_array(Shape.row_faults("Rules.KINDS, %s, far" % kind, Rules.KINDS[kind].get("far", {}), changes))
	var boons := {"spells?": TYPE_DICTIONARY}
	for boon: String in Rules.ATTRIBUTES.keys() + Rules.BOONS.keys():
		boons[boon + "?"] = TYPE_FLOAT
	for tables: Dictionary in [Items.KINDS, Talents.ALL]:
		for id: String in tables:
			faults.append_array(Shape.row_faults("%s, boons" % id, tables[id].get("boons", {}), boons))
	check(faults.is_empty(), "every entry in a table is one that something reads:\n    %s" % "\n    ".join(faults))


func _faults_of_sides() -> PackedStringArray:
	var faults := PackedStringArray()
	for side: Faction.Side in Faction.Side.values():
		var shape := Faction.SHAPE.duplicate()
		if side != Faction.PLAYER:
			shape.merge(Faction.ENEMY_SHAPE)
		faults.append_array(Shape.row_faults("Faction.SIDES, %d" % side, Faction.SIDES.get(side, {}), shape))
	return faults


func test_sides_are_whole() -> void:
	for side: Faction.Side in Faction.SIDES:
		var row: Dictionary = Faction.SIDES[side]
		check(row["banners"].size() == 2, "%s has a banner and what is on it" % row["name"])
		check(row.get("temper", "folk") in Rules.TEMPERS, "%s fights in some way" % row["name"])
		for look: String in row.get("livery", {}).values():
			check(look in Figure.LOOKS, "%s can wear %s" % [row["name"], look])
	for side: Faction.Side in [Faction.FOE, Faction.WITCHFINDERS]:
		check(Faction.SIDES[side].get("plots", []).size() > 0, "%s has plots that people hear of" % Faction.name_of(side))
	for cause in Allegiance.CAUSES:
		check(realm.hundreds.all(func(hundred: Hundred) -> bool: return cause in hundred.support), "everywhere has some feeling about %s" % Faction.cause_of(cause))


func test_a_misspelling_is_a_fault() -> void:
	var varg: Dictionary = Rules.CREATURES["varg"].duplicate()
	check(Shape.row_faults("varg", varg, Rules.BEING_SHAPE).is_empty(), "a varg is as it should be")
	varg["fearles"] = true
	check(Shape.row_faults("varg", varg, Rules.BEING_SHAPE).size() == 1, "but not with a misspelt entry")
	varg.erase("fearles")
	varg["hp"] = "75"
	check(Shape.row_faults("varg", varg, Rules.BEING_SHAPE).size() == 1, "or one of the wrong type")
	varg.erase("hp")
	check(Shape.row_faults("varg", varg, Rules.BEING_SHAPE).size() == 1, "or without one that it needs")


func test_abilities_are_whole() -> void:
	for id: String in Rules.ABILITIES:
		for what: String in ["name", "kind", "mp", "energy", "cooldown", "range"]:
			check(what in Rules.ABILITIES[id], "%s has its %s" % [id, what])
		if "bolt" in Rules.ABILITIES[id]:
			check(Rules.ABILITIES[id]["bolt"] in Bolts.KINDS, "%s has a bolt that can be drawn" % id)


func test_everyone_has_abilities() -> void:
	for beings: Dictionary in [Rules.CLASSES, Rules.FOLK, Rules.CREATURES]:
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
		check(Rules.CLASSES[id]["melee"] in Rules.CLASSES[id]["abilities"] and Rules.ability_of(Rules.CLASSES[id]["ranged"], id)["bolt"] in Bolts.KINDS, "%s has a ranged attack of its own" % id)
	for title: String in Chosen.FIVE:
		check(Chosen.FIVE[title]["class"] in Reports.SIGNS and Chosen.FIVE[title]["look"] in Figure.LOOKS, "%s leaves signs, and can be drawn" % title)


func test_folk_are_whole() -> void:
	for id: String in Rules.FOLK:
		check(Rules.worth(id) > 0.0, "%s is worth something to beat" % id)
	for role: String in ["brute", "archer", "chief"]:
		check(Rules.FOLK[role]["initiate"] in Rules.FOLK, "a wizard can take the place of a %s" % role)
		for names: Dictionary in Rules.FREE_FOLK.values():
			check(role in names, "everyone has a name for a %s" % role)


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
	for id: String in Talents.ALL:
		for spell: String in Talents.ALL[id]["boons"].get("spells", {}):
			check(spell in Rules.spells_of(Talents.ALL[id]["school"]), "%s improves %s, which its school can learn" % [id, spell])


func test_every_item_has_a_picture() -> void:
	for id: String in Items.KINDS:
		check(ResourceLoader.exists(ItemSlot.PICTURE % id), "%s has a picture" % id)


func test_weapons_can_be_held() -> void:
	for id: String in Items.KINDS:
		var model: String = Items.KINDS[id].get("model", "")
		check(model == "" or model in Figure.WEAPONS, "%s can be held" % id)
	for beings: Dictionary in [Figure.LOOKS, Rules.CLASSES, Rules.FOLK, Rules.CREATURES]:
		for id: String in beings:
			check(beings[id]["weapon"] in ["", "arquebus"] or beings[id]["weapon"] in Figure.WEAPONS, "%s can hold their weapon" % id)


func test_every_kind_of_spell() -> void:
	check(Spells.names() == Array(Rules.KINDS.keys(), TYPE_STRING, "", null), "every kind of ability has a class that does it")
	for id: String in Rules.ABILITIES:
		check(Rules.ABILITIES[id]["kind"] in Rules.KINDS, "%s is of a known kind" % id)
		check(not Rules.is_at(Rules.ABILITIES[id], Rules.At.GROUND) or "radius" in Rules.ABILITIES[id] or Rules.is_kind(Rules.ABILITIES[id], "line"), "and if it is aimed at the ground, there is a size to it")


func test_only_the_coast_has_a_shore() -> void:
	for i in realm.hundreds.size():
		var hundred: Hundred = realm.hundreds[i]
		check(hundred.coastal == Atlas.is_coastal(i), "%s knows whether it is by the sea" % hundred.title)
		check(not Atlas.is_castle(i) or not hundred.coastal, "%s is a castle, and inland" % hundred.title)
		if hundred.land == "":
			continue
		var map: OutlandMap = hundred.make_map()
		map.lay_ground()
		check(map.water != "sea" or hundred.coastal, "%s has no shore unless it is on one" % hundred.title)
		check(map.water == "sea" or hundred.lair or not hundred.coastal or not OutlandMap.LANDS[hundred.land]["sea"], "%s is a village by the sea" % hundred.title)
		map.free()
	var names := range(72).map(Atlas.name_of)
	for place: String in ["Sealstrand", "Morfa Ddu", "Annagh", "Isfjord", "Fairhaven", "Gunfleet"]:
		check(Atlas.is_coastal(names.find(place)) == (place != "Annagh"), "%s is where it should be" % place)
	for place: String in ["Kaldvik", "Langeskar", "Grimsby Fell", "Averel Castle", "Dolorous Edge", "Wychmere"]:
		check(not Atlas.is_coastal(names.find(place)), "%s is nowhere near the sea" % place)

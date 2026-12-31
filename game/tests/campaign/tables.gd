extends CampaignTest
## Whether the tables of the game agree with each other. A new spell, creature,
## class or item that is missing from one of them fails here, and not in play.


## See Shape. Without this, a misspelt entry would be left out without a word.
func test_no_table_has_a_stray_entry() -> void:
	var faults := Shape.faults("Abilities.KINDS", Abilities.KINDS, Abilities.KIND_SHAPE)
	faults.append_array(Shape.faults("Abilities.ALL", Abilities.ALL, Abilities.SHAPE))
	faults.append_array(Shape.faults("Beings.CLASSES", Beings.CLASSES, Beings.CLASS_SHAPE))
	faults.append_array(Shape.faults("Beings.FOLK", Beings.FOLK, Beings.BEING_SHAPE))
	faults.append_array(Shape.faults("Beings.COMMONERS", Beings.COMMONERS, Beings.BEING_SHAPE))
	faults.append_array(Shape.faults("Beings.CREATURES", Beings.CREATURES, Beings.BEING_SHAPE))
	faults.append_array(Shape.faults("Beings.SPIRITS", Beings.SPIRITS, Beings.BEING_SHAPE))
	faults.append_array(Shape.faults("Beings.FYLGJUR", Beings.FYLGJUR, Beings.BEING_SHAPE))
	faults.append_array(Shape.faults("Bands.TEMPERS", Bands.TEMPERS, Bands.TEMPER_SHAPE))
	faults.append_array(Shape.faults("Bolts.KINDS", Bolts.KINDS, Bolts.SHAPE))
	faults.append_array(Shape.faults("Items.KINDS", Items.KINDS, Items.SHAPE))
	faults.append_array(Shape.faults("Talents.ALL", Talents.ALL, Talents.SHAPE))
	faults.append_array(Shape.faults("War.CAUSES", War.CAUSES, War.SHAPE))
	faults.append_array(Shape.faults("Figure.LOOKS", Figure.LOOKS, Figure.LOOK_SHAPE))
	for screen: String in Keys.SCREENS:
		faults.append_array(Shape.faults("Keys, %s" % screen, Keys.SCREENS[screen], Keys.SHAPE))
	for county: Dictionary in Atlas.COUNTIES:
		faults.append_array(Shape.row_faults("Atlas.COUNTIES, %s" % county["name"], county, Atlas.COUNTY_SHAPE))
	faults.append_array(_faults_of_sides())
	var changes := {}
	for ability: String in Abilities.SHAPE:
		changes[ability.trim_suffix("?") + "?"] = Abilities.SHAPE[ability]
	for id: String in Beings.CLASSES:
		faults.append_array(Shape.row_faults("Beings.CLASSES, %s, ranged_as" % id, Beings.CLASSES[id].get("ranged_as", {}), changes))
	for kind: String in Abilities.KINDS:
		faults.append_array(Shape.row_faults("Abilities.KINDS, %s, far" % kind, Abilities.KINDS[kind].get("far", {}), changes))
	var boons := {"spells?": TYPE_DICTIONARY}
	for boon: String in Growth.ATTRIBUTES.keys() + Growth.BOONS.keys():
		boons[boon + "?"] = TYPE_FLOAT
	for tables: Dictionary in [Items.KINDS, Talents.ALL]:
		for id: String in tables:
			faults.append_array(Shape.row_faults("%s, boons" % id, tables[id].get("boons", {}), boons))
	check(faults.is_empty(), "every entry in a table is one that something reads:\n    %s" % "\n    ".join(faults))


func test_no_key_does_two_things() -> void:
	for screen: String in Keys.SCREENS:
		var taken := {}
		for id: String in Keys.SCREENS[screen]:
			var row: Dictionary = Keys.SCREENS[screen][id]
			check("keys" in row or "shown" in row, "%s, %s, says what to press" % [screen, id])
			for key: Key in row.get("keys", []):
				var press := [key, row.get("shift", false)]
				check(press not in taken, "%s, %s, has a key of its own, and not that of %s" % [screen, id, taken.get(press, "")])
				taken[press] = id


func test_debug_keys_do_nothing_for_players() -> void:
	var was := DebugMode.on
	for on: bool in [false, true]:
		DebugMode.on = on
		for id: String in ["crowd", "travel", "restart"]:
			var row: Dictionary = Keys.BATTLE[id]
			var event := InputEventKey.new()
			event.keycode = row["keys"][0]
			event.pressed = true
			check(Keys.pressed(event, Keys.BATTLE) == (id if on else ""), "the key for %s works only in debug mode" % id)
			check((row["does"] in Keys.help(Keys.BATTLE)) == on, "and only there does the help mention it")
	DebugMode.on = was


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
		check(row.get("temper", "folk") in Bands.TEMPERS, "%s fights in some way" % row["name"])
		for look: String in row.get("livery", {}).values():
			check(look in Figure.LOOKS, "%s can wear %s" % [row["name"], look])
	for side: Faction.Side in [Faction.FOE, Faction.WITCHFINDERS]:
		check(Faction.SIDES[side].get("plots", []).size() > 0, "%s has plots that people hear of" % Faction.name_of(side))
	for cause in Allegiance.CAUSES:
		check(realm.hundreds.all(func(hundred: Hundred) -> bool: return cause in hundred.support), "everywhere has some feeling about %s" % Faction.cause_of(cause))


func test_a_misspelling_is_a_fault() -> void:
	var varg: Dictionary = Beings.CREATURES["varg"].duplicate()
	check(Shape.row_faults("varg", varg, Beings.BEING_SHAPE).is_empty(), "a varg is as it should be")
	varg["fearles"] = true
	check(Shape.row_faults("varg", varg, Beings.BEING_SHAPE).size() == 1, "but not with a misspelt entry")
	varg.erase("fearles")
	varg["hp"] = "75"
	check(Shape.row_faults("varg", varg, Beings.BEING_SHAPE).size() == 1, "or one of the wrong type")
	varg.erase("hp")
	check(Shape.row_faults("varg", varg, Beings.BEING_SHAPE).size() == 1, "or without one that it needs")


func test_abilities_are_whole() -> void:
	for id: String in Abilities.ALL:
		for what: String in ["name", "kind", "mp", "energy", "cooldown", "range"]:
			check(what in Abilities.ALL[id], "%s has its %s" % [id, what])
		if "bolt" in Abilities.ALL[id]:
			check(Abilities.ALL[id]["bolt"] in Bolts.KINDS, "%s has a bolt that can be drawn" % id)


func test_everyone_has_abilities() -> void:
	for beings: Dictionary in [Beings.CLASSES, Beings.FOLK, Beings.CREATURES, Beings.SPIRITS]:
		for id: String in beings:
			check(beings[id]["abilities"].size() > 0 and beings[id]["abilities"].all(func(ability: String) -> bool: return ability in Abilities.ALL), "%s can use what it has" % id)
			check("title" in beings[id] and "hp" in beings[id] and "colour" in beings[id], "%s has a name, health and a colour" % id)


func test_classes_are_everywhere() -> void:
	for id: String in Wizard.NAMES:
		check(id in Beings.CLASSES, "%s is a class" % id)
		check(id in Reports.RISEN, "%s has words for reaching a level" % id)
		check(Wizard.NAMES[id].size() > 0, "%s has names" % id)
		var looks: Array = Wizard.NAMES[id].map(func(name: String) -> String: return Wizard.PEOPLE.get(name, {}).get("look", ""))
		check(looks.all(func(look: String) -> bool: return looks.count(look) == 2), "there are two %s of each look" % id)
		for name: String in Wizard.NAMES[id]:
			check(name in Wizard.PEOPLE and Wizard.PEOPLE[name]["look"] in Figure.LOOKS, "%s is somebody, and can be drawn" % name)
		check(Beings.CLASSES[id]["melee"] in Beings.CLASSES[id]["abilities"] and Beings.ability_of(Beings.CLASSES[id]["ranged"], id)["bolt"] in Bolts.KINDS, "%s has a ranged attack of its own" % id)
	for title: String in Chosen.FIVE:
		check(Chosen.FIVE[title]["class"] in Reports.SIGNS and Chosen.FIVE[title]["look"] in Figure.LOOKS, "%s leaves signs, and can be drawn" % title)


func test_folk_are_whole() -> void:
	for id: String in Beings.FOLK:
		check(Beings.worth(id) > 0.0, "%s is worth something to beat" % id)
	for role: String in ["brute", "archer", "chief"]:
		check(Beings.FOLK[role]["initiate"] in Beings.FOLK, "a wizard can take the place of a %s" % role)
		for names: Dictionary in Beings.FREE_FOLK.values():
			check(role in names, "everyone has a name for a %s" % role)


func test_creatures_are_everywhere() -> void:
	for id: String in Beings.CREATURES:
		check(Beings.CREATURES[id]["model"] in Beast.KINDS or Beings.CREATURES[id]["model"] in Figure.LOOKS, "%s can be drawn" % id)
		check(Beings.pack_size(id, 10) > 0 and Beings.worth(id) > 0.0, "%s comes in some number, and is worth something" % id)
		check(id in OutlandMap.LAIRS, "%s has a lair" % id)
		check(id in Items.HOARDS and Items.HOARDS[id] in Items.KINDS, "%s hides something" % id)
		check(id in Reports.SIGHTINGS and Reports.SIGHTINGS[id].size() > 0, "%s is talked about" % id)
	for place: String in Atlas.LAIRS:
		check(Atlas.LAIRS[place] in Beings.CREATURES, "%s has a creature that exists" % place)


func test_items_and_talents_change_real_things() -> void:
	for tables: Dictionary in [Items.KINDS, Talents.ALL]:
		for id: String in tables:
			for spell: String in tables[id].get("boons", {}).get("spells", {}):
				check(spell in Abilities.ALL or spell == "ranged", "%s changes %s, which exists" % [id, spell])
				for what: String in tables[id]["boons"]["spells"][spell]:
					check(spell == "ranged" or what in Abilities.ALL[spell], "%s changes the %s of %s, which it has" % [id, what, spell])
	for id: String in Talents.ALL:
		for spell: String in Talents.ALL[id]["boons"].get("spells", {}):
			for school: String in [Talents.ALL[id]["school"]] if "school" in Talents.ALL[id] else Beings.CLASSES.keys():
				check(spell in Beings.spells_of(school), "%s improves %s, which its school can learn" % [id, spell])


func test_every_item_has_a_picture() -> void:
	for id: String in Items.KINDS:
		check(ResourceLoader.exists(ItemSlot.PICTURE % id), "%s has a picture" % id)


func test_weapons_can_be_held() -> void:
	for id: String in Items.KINDS:
		var model: String = Items.KINDS[id].get("model", "")
		check(model == "" or model in Armoury.WEAPONS, "%s can be held" % id)
	for beings: Dictionary in [Figure.LOOKS, Beings.CLASSES, Beings.FOLK, Beings.CREATURES]:
		for id: String in beings:
			check(beings[id]["weapon"] in ["", "arquebus"] or beings[id]["weapon"] in Armoury.WEAPONS, "%s can hold their weapon" % id)


## Two things are fitted to the hand for a moment in the middle of a movement: a gun
## that is levelled, and a book that is read from.
func test_held_as_they_are_used() -> void:
	var gunner := Figure.new()
	gunner.setup("gunner", Color.WHITE, "")
	check(_way_up(gunner, _held_by(gunner)[-1], "fire").z > 0.95, "a gun is levelled straight ahead")
	gunner.free()
	var novice := Figure.new()
	novice.setup("novice", Color.WHITE, "")
	novice.wear("book")
	var opened: Node3D = _held_by(novice)[-2]
	var shut: Node3D = _held_by(novice)[-1]
	check(shut.visible and not opened.visible, "the book is carried shut")
	novice.attack("cast")
	check(opened.visible and not shut.visible, "and opened for a spell")
	check(_way_up(novice, opened, Reading.NAME).y > 0.8, "with its pages upwards")
	novice.free()


func _held_by(figure: Figure) -> Array:
	return figure.find_children("*", "BoneAttachment3D", true, false).map(func(hand: Node) -> Node: return hand.get_child(0))


## Which way a thing in the left hand points, in the middle of a movement.
func _way_up(figure: Figure, item: Node3D, action: String) -> Vector3:
	return (figure.place_of("hand_l", action, 0.5).basis.orthonormalized() * item.basis).y


func test_every_kind_of_spell() -> void:
	check(Spells.names() == Array(Abilities.KINDS.keys(), TYPE_STRING, "", null), "every kind of ability has a class that does it")
	for id: String in Abilities.ALL:
		check(Abilities.ALL[id]["kind"] in Abilities.KINDS, "%s is of a known kind" % id)
		check(not Abilities.is_at(Abilities.ALL[id], Abilities.At.GROUND) or "radius" in Abilities.ALL[id] or Abilities.is_kind(Abilities.ALL[id], "line"), "and if it is aimed at the ground, there is a size to it")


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

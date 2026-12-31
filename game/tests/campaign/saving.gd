extends CampaignTest
## Saved games, old and new.


func test_old_games() -> void:
	const PATH := "user://test_old.realm"
	realm.wizards[2].worn = {"ring": "andvaranaut"}
	realm.wizards[2].talents.assign(["hardy"])
	realm.wizards[2].learn(70)
	realm.save(PATH)
	var again := Realm.load_from(PATH)
	check(again.wizards[2].worn == {"ring": "andvaranaut"} and again.wizards[2].talents == realm.wizards[2].talents and again.wizards[2].level == 2 and again.college.store == realm.college.store, "belongings and learning are saved")
	# As they were before wizards had any of this.
	var file := FileAccess.open(PATH, FileAccess.READ)
	var data: Dictionary = file.get_var()
	data.erase("store")
	data.erase("found")
	data.erase("chosen")
	for packed: Dictionary in data["wizards"]:
		for what: String in ["made", "story", "level", "experience", "points", "picks", "talents", "worn", "battles", "kills"]:
			packed.erase(what)
	file = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_var(data)
	file.close()
	again = Realm.load_from(PATH)
	DirAccess.remove_absolute(PATH)
	check(again.wizards.all(func(wizard: Wizard) -> bool: return wizard.made.size() == Growth.ATTRIBUTES.size()) and not again.college.store.is_empty(), "and wizards in older games come into their own")
	check(ChosenPlans.living(again).size() == 5, "as do the Foe's")


func test_saving() -> void:
	for week in 9:
		realm.threats = realm.threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != realm.groups.squad_at)
		realm.end_week()
	realm.hundreds[9].ruined = {4: 7.0}
	realm.hundreds[9].mounds.append({"at": Vector3(1, 2, 3), "radius": 1.5, "height": 2.0, "days": 0.0})
	realm.wizards[3].recovery = 12.0
	realm.chosen[2].bound = 40
	realm.chosen[4].refuge = 7
	var palace: Hundred = realm.hundreds.filter(func(hundred: Hundred) -> bool: return hundred.style == "palace")[0]
	palace.ruined = {5: 1.0}
	const PATH := "user://test.realm"
	check(realm.save(PATH), "a game can be saved")
	var again := Realm.load_from(PATH)
	DirAccess.remove_absolute(PATH)
	check(again != null and again.week == realm.week and again.wizards[3].recovery == 12.0, "and read back")
	check(again.hundreds[9].ruined == {4: 7.0} and again.hundreds[9].mounds == realm.hundreds[9].mounds, "with the state of the land")
	check(again.hundreds[realm.hundreds.find(palace)].ruined == {5: 1.0}, "and of the palace")
	var old := SavedGame.pack(palace)
	check(SavedGame.unpack_hundred(old).ruined.is_empty(), "but damage to its old plan is forgotten")
	for land: String in ["", "moor"]:
		var farm := Hundred.create("Farm", Hundred.Kind.FARM, 3)
		farm.land = land
		farm.ruined = {5: 1.0}
		check(SavedGame.unpack_hundred(SavedGame.pack_hundred(farm)).ruined == {5: 1.0}, "a farm keeps its damage")
		old = SavedGame.pack(farm)
		old["layout"] = 1
		check(SavedGame.unpack_hundred(old).ruined.is_empty() == (land == ""), "unless it has been laid out anew since")
	for by_the_sea: bool in [true, false]:
		var village := Hundred.outland("Village", "waste", 3)
		village.ruined = {5: 1.0}
		old = SavedGame.pack(village)
		old["layout"] = 3
		old.erase("coastal")
		var now := SavedGame.unpack_hundred(old, by_the_sea)
		check(now.coastal == by_the_sea and now.ruined.is_empty() != by_the_sea, "a village that had a shore keeps its damage only if it still has one")
	for creature: String in ["kelpie", "varg"]:
		var lair := Hundred.outland("Lair", "moor", 3, creature)
		lair.ruined = {5: 1.0}
		old = SavedGame.pack(lair)
		old["layout"] = 5
		check(SavedGame.unpack_hundred(old).ruined.is_empty() == (creature == "kelpie"), "a kelpie's lair forgets its damage, because its lake may have gone, and a %s's doesn't" % creature)
	check(again.chosen.size() == 5 and again.chosen[3].title == realm.chosen[3].title and again.chosen[3].at == realm.chosen[3].at and again.chosen.map(func(who: Chosen) -> Array: return [who.bound, who.refuge]) == realm.chosen.map(func(who: Chosen) -> Array: return [who.bound, who.refuge]) and again.chosen[3].errand == realm.chosen[3].errand and again.chosen[3].made == realm.chosen[3].made, "and of the Foe's chosen")
	check(again.groups.party.size() == realm.groups.party.size() and again.groups.party[0] in again.wizards, "and the squad")
	# From there both must go the same way.
	for each: Realm in [realm, again]:
		for week in 12:
			each.threats = each.threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != each.groups.squad_at)
			each.questions.clear()
			each.end_week()
	check(realm.hundreds.map(func(h: Hundred) -> int: return h.holder) == again.hundreds.map(func(h: Hundred) -> int: return h.holder), "and it plays on just the same")
	check(Realm.load_from("user://no_such_file") == null, "a missing file is no game")


## Games saved by older versions, as people have them on their machines. Never
## make these files again: they are here to stay as they were written.
func test_games_from_older_versions() -> void:
	var now := {}
	for name: String in ["pr10", "pr12", "pr14", "pr16", "pr20_start", "pr20", "pr28_won", "pr55", "pr64", "pr66", "pr71", "pr88", "pr98", "pr118", "pr123", "pr126"]:
		var game := Realm.load_from("res://tests/saves/%s.realm" % name)
		check(game != null, "a game from %s can be loaded" % name)
		now[name] = _digest(game)
		Realm.current = game
		check(game.wizards.all(func(wizard: Wizard) -> bool: return wizard.max_hp() > 0 and wizard.ability("strike")["damage"] > 0), "and its wizards can fight")
		game.threats.clear()
		game.questions.clear()
		check(game.end_week() or game.ending != "", "and it can be played on")
	Realm.current = null
	check_record("old_saves", now, "People would lose this from their saved games.")


## Before the college was the castle of Caer Luan, it hid in Nant Gwyllt.
func test_college_moves_to_its_castle() -> void:
	const NANT_GWYLLT := 9
	const PATH := "user://test_move.realm"
	const OLD := "res://tests/saves/pr66.realm"
	var game := Realm.load_from(OLD)
	var castle := game.hundreds[Atlas.COLLEGE]
	check(game.home == Atlas.COLLEGE and castle.style == "college" and castle.kind == Hundred.Kind.CASTLE, "it moves when an older game is loaded")
	check(castle.ruined.is_empty() and castle.scorches.is_empty() and not game.hundreds[NANT_GWYLLT].ruined.is_empty(), "and the damage to the old castle is forgotten, but no other")
	check(game.groups.all.size() == 1 and game.groups.all[0].at == Atlas.COLLEGE, "a group that was at home still is")
	check(game.threats.map(func(threat: Dictionary) -> int: return threat["at"]) == [Atlas.COLLEGE, 2], "and an attack on the college comes after it")
	check(game.plots.map(func(plot: Dictionary) -> int: return plot["at"]) == [Atlas.COLLEGE], "but not twice")
	game.home = NANT_GWYLLT
	check(game.save(PATH) and Realm.load_from(PATH).home == NANT_GWYLLT, "from then on a game remembers where its college is")
	# The same game, had it lost that castle.
	var data: Dictionary = FileAccess.open(OLD, FileAccess.READ).get_var()
	data["hundreds"][Atlas.COLLEGE]["holder"] = Faction.FOE
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_var(data)
	file.close()
	game = Realm.load_from(PATH)
	check(game.home == NANT_GWYLLT and game.hundreds[Atlas.COLLEGE].style == "coast", "without that castle the college stays where it was")
	check(game.groups.all[0].at == NANT_GWYLLT and game.threats[0]["at"] == NANT_GWYLLT, "with whoever is there")
	game.threats.clear()
	game.check_ending()
	check(game.ending == "", "and the game isn't lost")
	DirAccess.remove_absolute(PATH)


## One of the augurs used to have another name. This game was saved with it.
func test_the_augur_with_a_new_name() -> void:
	var game := Realm.load_from("res://tests/saves/pr10.realm")
	var found := game.wizards.filter(func(wizard: Wizard) -> bool: return wizard.title == "Rafe")
	check(found.size() == 1 and "Rafe" in game.college.known and "Corbin" not in game.college.known, "the college knows the augur by the new name, so nobody can be found twice")
	check(found[0].story == Wizard.PEOPLE["Rafe"]["story"], "and has the new story")
	check(ResourceLoader.exists(Vignette.PICTURES % found[0].namesake().to_snake_case()), "and the picture behind the portrait")


## Gudrun used to be a woman, and Senara looked like a fishwife. This game was saved
## with both of them in a group.
func test_the_sea_witches_with_new_looks() -> void:
	var game := Realm.load_from("res://tests/saves/pr88.realm")
	check("Gunnar" in game.college.known and "Gudrun" not in game.college.known, "the college knows the fisherman by the new name, so nobody can be found twice")
	for name: String in ["Gunnar", "Senara"]:
		var found := game.groups.party.filter(func(wizard: Wizard) -> bool: return wizard.title == name)
		check(found.size() == 1 and found[0].look == Wizard.PEOPLE[name]["look"] and found[0].story == Wizard.PEOPLE[name]["story"], "%s is still in the group, with the new look and story" % name)
		check(ResourceLoader.exists(Vignette.PICTURES % name.to_snake_case()), "and has a picture behind the portrait")


## Some stories used to say that wizards had been at the college before they came to it.
func test_everyone_is_new_to_the_college() -> void:
	check(not Wizard.PEOPLE.values().any(func(about: Dictionary) -> bool: return "college" in about["story"]), "nobody's story says so now")
	var game := Realm.load_from("res://tests/saves/pr10.realm")
	var found := game.wizards.filter(func(wizard: Wizard) -> bool: return wizard.title == "Doctor Vane")
	check(found.size() == 1 and found[0].story == Wizard.PEOPLE["Doctor Vane"]["story"], "and nobody's does in an older game")


## This game was saved a week after someone new came to the college.
func test_a_newcomer_and_the_deck() -> void:
	var game := Realm.load_from("res://tests/saves/pr98.realm")
	var who := game.wizards[-1]
	check(who.title == "Leonor" and who.level == 0 and not who.has_attack and who.weeks_to_learn(who.attack()) == 2, "the newcomer has two weeks left to study")
	check(game.college.deck.size() == College.everyone() - 7 and "Leonor" not in game.college.deck, "and the others are still in the deck")


## This game is from when there was room for another spell at every level up to 5.
func test_nobody_loses_a_spell() -> void:
	var game := Realm.load_from("res://tests/saves/pr118.realm")
	var called := func(name: String) -> Wizard: return game.wizards.filter(func(wizard: Wizard) -> bool: return wizard.title == name)[0]
	var bran: Wizard = called.call("Bran")
	check(bran.level == 5 and bran.memorised.size() == 4 and bran.room() == 4, "whoever had four spells ready at level 5 still does")
	bran.memorise("crows")
	bran.memorise("crows")
	check(bran.memorised.size() == 4, "and can change their mind about one")
	var muirne: Wizard = called.call("Muirne")
	check(muirne.level == 3 and muirne.memorised == ["mend"] and muirne.studying == "fog", "one was in the middle of learning a second")
	for i in 2:
		game.threats.clear()
		game.end_week()
	check(muirne.memorised == ["mend", "fog"], "and has room for it when it is done")
	check(muirne.next_spell_level() == 6 and called.call("Faolan").room() == 0, "but no more than that")
	check(bran.picks == 3 and muirne.picks == 2 and called.call("Faolan").picks == 0, "and they have the talent that their level brings now")


## What someone would miss if it didn't come back.
func _digest(game: Realm) -> Dictionary:
	return {
		"war": game.war, "week": game.week, "riches": game.riches, "ending": game.ending, "recruited": game.college.recruited,
		"threats": str(game.threats), "plots": str(game.plots), "news": str(game.news), "store": str(game.college.store), "found": str(game.college.found),
		"events": game.events.size(), "unread": game.unread, "known": str(game.college.known), "keys_hidden": game.keys_hidden, "luck": str(game.rng.state),
		"holders": str(game.hundreds.map(func(hundred: Hundred) -> int: return hundred.holder)),
		"places": str(game.hundreds.map(func(hundred: Hundred) -> Array: return [hundred.title, hundred.kind, hundred.seed, hundred.style, hundred.land, hundred.lair, hundred.last_plan])).sha256_text(),
		"damage": str(game.hundreds.map(func(hundred: Hundred) -> Array: return [hundred.ruined, hundred.worn, hundred.blows, hundred.mounds, hundred.swamps, hundred.scorches, hundred.labour]).filter(func(marks: Array) -> bool: return marks.slice(0, 6).any(func(kind: Variant) -> bool: return not kind.is_empty()))),
		"counties": game.counties.map(func(county: County) -> String: return "%d %.2f %.2f %d %d" % [county.ruler, game.consent(game.counties.find(county)), county.corruption, county.guard, county.gifts]),
		"groups": game.groups.all.map(func(band: Band) -> String: return "%d %d %s" % [band.at, band.steps, band.wizards.map(func(wizard: Wizard) -> String: return wizard.title)]),
		"wizards": game.wizards.map(func(wizard: Wizard) -> String: return "%s, %s, %s: level %d, %s experience, %d and %d to spend, knows %s, ready %s, studying %s %s, talents %s, %s, wearing %s, %.1f days %s, %d battles, %d kills" % [
				wizard.title, wizard.class_id, wizard.look, wizard.level, wizard.experience, wizard.points, wizard.picks, wizard.spells, wizard.memorised, wizard.studying, wizard.studied, wizard.talents, wizard.made, wizard.worn, wizard.recovery, wizard.note, wizard.battles, wizard.kills]),
		"chosen": game.chosen.map(func(one: Chosen) -> String: return "%s, level %d, at %d, doing %d, dead %s, met %s, seen %d, hates %s, %.1f days" % [one.title, one.level, one.at, one.errand, one.dead, one.met, one.sighted, one.grudge, one.recovery]),
	}


func test_saving_safely() -> void:
	const PATH := "user://test_safe.realm"
	check(realm.save(PATH) and realm.save(PATH) and not FileAccess.file_exists(PATH + ".new"), "a game can be saved over another, and leaves nothing behind")
	var data: Dictionary = FileAccess.open(PATH, FileAccess.READ).get_var()
	data["version"] = SavedGame.VERSION + 1
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_var(data)
	file.close()
	check(Realm.load_from(PATH) == null and "newer version" in SavedGame.trouble, "a game from a newer version is refused, and says why")
	DirAccess.remove_absolute(PATH)
	for what: String in SavedGame.FIELDS + SavedGame.LISTS:
		check(realm.get(what) != null, "a realm has the %s that is saved" % what)
	# Nothing about the realm may be forgotten without a reason.
	const LEFT_OUT := {"groups": "saved by hand", "college": "saved by hand", "rng": "saved by hand", "prowess": "never changes", "_realm": "whose they are", "realm": "whose they are"}
	for name in SavedGame.variables_of(realm):
		check(name in SavedGame.FIELDS or name in SavedGame.LISTS or name in LEFT_OUT, "%s is saved" % name)
	for name in SavedGame.variables_of(realm.college):
		check(name in SavedGame.COLLEGE_FIELDS or name in LEFT_OUT, "the college's %s is saved" % name)
	var examples := {"hundreds": realm.hundreds[0], "counties": realm.counties[0], "wizards": realm.wizards[0], "chosen": realm.chosen[0]}
	for list: String in SavedGame.RENAMED:
		for old: String in SavedGame.RENAMED[list]:
			var now: String = SavedGame.RENAMED[list][old]
			check(now == "" or now in SavedGame.variables_of(examples[list]), "%s of %s was renamed to something" % [old, list])


## Writes a realm with something changed about its data, as damage would.
func _write_changed(path: String, change: Callable) -> void:
	realm.save(path)
	var data: Dictionary = FileAccess.open(path, FileAccess.READ).get_var()
	change.call(data)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_var(data)
	file.close()


func test_damaged_games_are_refused() -> void:
	const PATH := "user://test_damaged.realm"
	for what: String in SavedGame.ALWAYS:
		_write_changed(PATH, func(data: Dictionary) -> void: data.erase(what))
		check(Realm.load_from(PATH) == null and what in SavedGame.trouble, "a game without its %s is refused, and says so" % what)
		_write_changed(PATH, func(data: Dictionary) -> void: data[what] = "nonsense")
		check(Realm.load_from(PATH) == null and what in SavedGame.trouble, "as is one where it is something else")
	_write_changed(PATH, func(data: Dictionary) -> void: data["hundreds"].pop_back())
	check(Realm.load_from(PATH) == null, "and one with a hundred too few")
	_write_changed(PATH, func(data: Dictionary) -> void: data["bands"][0]["wizards"] = ["nobody"])
	check(Realm.load_from(PATH) == null, "and one with a wizard in a group who doesn't exist")
	_write_changed(PATH, func(_data: Dictionary) -> void: pass)
	check(Realm.load_from(PATH) != null and SavedGame.trouble == "", "but a whole one is read, and there is no trouble")
	DirAccess.remove_absolute(PATH)
	check(not realm.save("user://no/such/folder/game.realm"), "a game that can't be written says so")


func test_each_kind_of_place_has_its_own_plan() -> void:
	for place: Hundred in Hundred.examples():
		place.ruined = {5: 1.0}
		var packed := SavedGame.pack_hundred(place)
		var map := place.make_map()
		check(place.layout() == map.layout(), "%s has the plan of the map that is made for it" % place.title)
		map.free()
		check(not SavedGame.unpack_hundred(packed, place.coastal, place.lie).ruined.is_empty(), "%s keeps its damage" % place.title)
		packed[SavedGame.PLAN] -= 1
		packed["ruined"] = {5: 1.0, "barn: 20 0 45": 2.0}
		check(SavedGame.unpack_hundred(packed, place.coastal, place.lie).ruined == {"barn: 20 0 45": 2.0}, "but if its kind of map has a new plan, only what is known by name")


## Druids used to panic animals.
func test_panic_beasts_became_the_fylgja() -> void:
	const PATH := "user://test_fylgja.realm"
	var druid: Wizard = realm.wizards.filter(func(wizard: Wizard) -> bool: return wizard.class_id == "druid")[0]
	druid.level = 8
	druid.spells.assign(["crows", "fylgja"])
	druid.memorised.assign(["fylgja"])
	realm.save(PATH)
	var file := FileAccess.open(PATH, FileAccess.READ)
	var data: Dictionary = file.get_var()
	data["written"] = 6
	var packed: Dictionary = data["wizards"][realm.wizards.find(druid)]
	packed["spells"] = ["crows", "panic_beasts"]
	packed["memorised"] = ["panic_beasts"]
	packed["learned_at"] = {"panic_beasts": 4}
	packed["studied"] = {"panic_beasts": 2}
	file = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_var(data)
	file.close()
	var again: Wizard = Realm.load_from(PATH).wizards[realm.wizards.find(druid)]
	DirAccess.remove_absolute(PATH)
	check(again.spells == (["crows", "fylgja"] as Array[String]) and "fylgja" in again.abilities(), "whoever knew the one knows the other")
	check(again.learned_at == {"fylgja": 4} and again.studied == {"fylgja": 2}, "since when they did, and with the weeks they had spent")


## In this game two wizards had changed to making something else, when materials
## stayed paid for. One had spent a week on the first item, and one no time at all.
func test_materials_put_aside_are_paid_back() -> void:
	const OLD := "res://tests/saves/pr123.realm"
	const PATH := "user://test_materials.realm"
	var before: int = FileAccess.open(OLD, FileAccess.READ).get_var()["riches"]
	var game := Realm.load_from(OLD)
	var owed: int = Items.of("silver_ring")["price"] + Items.of("cordial")["price"]
	check(game.riches == before + owed, "the college gets back what it paid for both")
	var called := func(name: String) -> Wizard: return game.wizards.filter(func(wizard: Wizard) -> bool: return wizard.title == name)[0]
	check(called.call("Isolde").crafting == "silver_knife" and called.call("Isolde").weeks_to_craft("silver_ring") == 1, "the week spent still counts")
	check(called.call("Doctor Vane").crafting == "healing_draught" and called.call("Doctor Vane").crafted.get("cordial") == null, "and they go on with what they changed to")
	check(game.save(PATH) and Realm.load_from(PATH).riches == before + owed, "but it is only paid back once")
	DirAccess.remove_absolute(PATH)

extends SceneTree
## Checks the rules of the strategic game, without a window. Run with:
##   godot --headless --path game --script res://tests/run_realm_tests.gd

const TESTS := ["the_land", "marching", "taking_a_county", "willing_hundreds", "losing_the_castle", "rebels", "wounds", "attacks", "endings", "saving", "weeks_go_by"]
const YOU := Realm.Faction.PLAYER
const FOE := Realm.Faction.FOE
const HUNTERS := Realm.Faction.WITCHFINDERS
const NOBODY := Realm.Faction.NOBODY

var realm: Realm
var failures := 0
var checks := 0


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	for test: String in TESTS:
		if not only.is_empty() and test not in only:
			continue
		var before := failures
		realm = Realm.create(1)
		call("test_" + test)
		print("%s  %s" % ["ok  " if failures == before else "FAIL", test])
	print("%d checks, %d failed" % [checks, failures])
	quit(1 if failures else 0)


func check(condition: bool, what: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("  failed: " + what)


## Everything that can be walked to from one hundred, within one county or all.
func _joined(from: int, county := -1) -> Array[int]:
	var found: Array[int] = [from]
	for at in found:
		for near in Atlas.borders[at]:
			if near not in found and (county < 0 or Atlas.county_of(near) == county):
				found.append(near)
	return found


func test_the_land() -> void:
	check(Atlas.cells.size() == 72 and realm.counties.size() == 12, "there are twelve counties of six hundreds")
	check(_joined(0).size() == 72, "every hundred can be reached")
	for county in 12:
		check(_joined(Atlas.castle_of(county), county).size() == 6, "%s is in one piece" % Atlas.COUNTIES[county]["name"])
	for i in 72:
		check(Atlas.hundred_at(Atlas.middles[i]) == i, "%s holds its own middle" % Atlas.name_of(i))
		for j in Atlas.borders[i]:
			check(i in Atlas.borders[j], "borders have two sides")
	var names := range(72).map(Atlas.name_of)
	for title: String in names:
		check(names.count(title) == 1, "only one place is called %s" % title)


func test_marching() -> void:
	var reach := realm.in_range()
	check(reach.values().max() == Realm.STEPS, "the squad has three steps")
	var far: int = reach.keys().filter(func(i: int) -> bool: return reach[i] == 3)[0]
	check(realm.march(far) and realm.squad_at == far and realm.steps == 0, "which take it there")
	check(realm.in_range().size() == 1, "and then it can go no further")
	realm.end_week()
	# A wall of enemies stops it.
	for near in Atlas.borders[realm.squad_at]:
		realm.hundreds[near].holder = FOE
	check(realm.in_range().values().max() == 1, "enemies can be entered but not passed")


func test_taking_a_county() -> void:
	var castle := Atlas.castle_of(6)
	realm.take(castle, YOU)
	realm.take(castle + 1, YOU)
	check(realm.questions.is_empty(), "a castle and one hundred are not enough")
	realm.take(castle + 2, YOU)
	check(realm.questions.size() == 1 and realm.questions[0]["what"] == "rule", "the castle and half are")
	check(not realm.end_week(), "the week waits for an answer")
	var before := realm.income()
	realm.settle_county(6, true)
	check(realm.held_by(YOU, 6) == 6 and realm.counties[6].ruler == YOU, "the rest follow")
	check(realm.income() == before + 40, "and it pays")
	realm.set_free(6)
	check(realm.held_by(NOBODY, 6) == 6 and realm.income() == before, "freeing it gives that up")
	check(realm.counties[6].consent == 50.0, "for its people's trust")
	# Hundreds without the castle never make a ruler.
	for i in range(1, 6):
		realm.take(Atlas.castle_of(9) + i, YOU)
	check(realm.questions.is_empty(), "five hundreds without the castle are not enough")


func test_willing_hundreds() -> void:
	realm.squad_at = 14
	check(realm.is_willing(14), "Drummoor would have you")
	check(realm.ask_allegiance() and realm.holder(14) == YOU and realm.steps == 0, "so a hundred joins without a fight")
	realm.steps = 1
	realm.squad_at = 38
	check(not realm.ask_allegiance(), "but the lowlands would not")


func test_losing_the_castle() -> void:
	realm.take(Atlas.castle_of(0), NOBODY)
	check(realm.counties[0].ruler == NOBODY and realm.held_by(YOU, 0) == 0, "when a county is freed, all of it is")
	for i in 3:
		realm.take(i, FOE)
	check(realm.counties[0].ruler == FOE and realm.held_by(FOE, 0) == 6, "the Foe takes a county the same way")


func test_rebels() -> void:
	var rule := func(county: int) -> void:
		realm._give(county, YOU)
		realm.counties[county].consent = 1.0
	rule.call(10)
	realm.threats.clear()
	realm.end_week()
	check(realm.questions.any(func(question: Dictionary) -> bool: return question["what"] == "rebels" and question["county"] == 10), "an unwilling county rises")
	check(realm.answer_rebels(10, "crush") and realm.counties[10].ruler == YOU, "force keeps it")
	check(realm.counties[10].corruption == 30.0, "but corrupts it")
	realm.answer_rebels(10, "crush")
	check(realm.counties[10].ruler == YOU, "twice")
	realm.answer_rebels(10, "crush")
	check(realm.counties[10].ruler == FOE, "and the third time gives it to the Foe")
	rule.call(9)
	realm.riches = 0
	check(not realm.answer_rebels(9, "pay"), "nobody can pay without riches")
	realm.riches = 500
	check(realm.answer_rebels(9, "pay") and realm.riches == 500 - 120 and realm.counties[9].ruler == YOU, "gifts buy time")
	check(realm.gift_cost(9) == 240, "and cost more the next time")
	realm.answer_rebels(9, "free")
	check(realm.counties[9].ruler == NOBODY, "or it can be let go")


func test_wounds() -> void:
	realm.squad_at = 14
	var party := realm.party.duplicate()
	realm.finish_battle(true, {party[0]: Fallen.WOUNDED, party[1]: Fallen.COMA, party[2]: Fallen.DEAD, party[3]: Fallen.UNHURT}, {party[0]: 0.5, party[1]: 0.0, party[2]: 0.0, party[3]: 1.0})
	check(realm.holder(14) == YOU, "a won battle takes the hundred")
	check(party[2] not in realm.wizards and realm.wizards.size() == 11, "the dead are gone")
	check(party[0] in realm.party and not party[0].is_fit() and party[3].is_fit(), "the wounded stay with the squad")
	for i in 4:
		realm.threats.clear()
		realm.end_week()
	check(party[0].is_fit() and not party[1].is_fit(), "and are well long before those in a coma")
	realm.squad_at = 15
	realm.steps = 1
	realm.finish_battle(false, {}, {})
	check(realm.holder(15) == NOBODY and realm.squad_at != 15, "a lost battle drives the squad out")


func test_attacks() -> void:
	realm.threats = [{"by": FOE, "at": realm.squad_at}] as Array[Dictionary]
	check(realm.must_defend() and not realm.end_week(), "the squad must meet an attack on its hundred")
	check(realm.mission()["defending"] and realm.mission()["enemy"] == FOE, "in a battle against the attackers")
	var fates := {}
	realm.finish_battle(true, fates, {})
	check(realm.threats.is_empty() and realm.holder(realm.squad_at) == YOU, "and winning holds it")
	for week in 30:
		for threat in realm.threats:
			check(realm.holder(threat["at"]) != threat["by"], "nobody attacks their own")
			check(realm._wants(threat["by"], threat["at"]), "and only from next door")
		realm.threats = realm.threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != realm.squad_at)
		realm.end_week()


func test_endings() -> void:
	realm.take(realm.home, FOE)
	check(realm.ending != "" and not realm.won and not realm.end_week(), "the game is lost with the college")
	realm = Realm.create(1)
	realm._give(8, NOBODY)
	realm._check_ending()
	check(realm.won, "and won when the Foe has nothing left")


func test_saving() -> void:
	for week in 9:
		realm.threats = realm.threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != realm.squad_at)
		realm.end_week()
	realm.hundreds[9].ruined = {4: 7.0}
	realm.hundreds[9].mounds.append({"at": Vector3(1, 2, 3), "radius": 1.5, "height": 2.0, "days": 0.0})
	realm.wizards[3].recovery = 12.0
	const PATH := "user://test.realm"
	check(realm.save(PATH), "a game can be saved")
	var again := Realm.load_from(PATH)
	DirAccess.remove_absolute(PATH)
	check(again != null and again.week == realm.week and again.wizards[3].recovery == 12.0, "and read back")
	check(again.hundreds[9].ruined == {4: 7.0} and again.hundreds[9].mounds == realm.hundreds[9].mounds, "with the state of the land")
	check(again.party.size() == realm.party.size() and again.party[0] in again.wizards, "and the squad")
	# From there both must go the same way.
	for each: Realm in [realm, again]:
		for week in 12:
			each.threats = each.threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != each.squad_at)
			each.questions.clear()
			each.end_week()
	check(realm.hundreds.map(func(h: Hundred) -> int: return h.holder) == again.hundreds.map(func(h: Hundred) -> int: return h.holder), "and it plays on just the same")
	check(Realm.load_from("user://no_such_file") == null, "a missing file is no game")


## Whole games, with every battle settled and every question answered at random.
func test_weeks_go_by() -> void:
	for game in 6:
		realm = Realm.create(game)
		var dice := RandomNumberGenerator.new()
		dice.seed = game
		while realm.ending == "" and realm.week < 150:
			var near := realm.in_range().keys()
			realm.march(near[dice.randi() % near.size()])
			if realm.can_change_party():
				realm.muster()
			if realm.can_attack() and dice.randf() < 0.6:
				realm.settle_battle()
			# A squad that is driven back may land in another attack.
			while realm.must_defend() and realm.ending == "":
				realm.settle_battle()
			while not realm.questions.is_empty():
				var question := realm.questions[0]
				if question["what"] == "rule":
					realm.settle_county(question["county"], dice.randf() < 0.5)
				elif not realm.answer_rebels(question["county"], ["free", "pay", "crush"][dice.randi() % 3]):
					realm.answer_rebels(question["county"], "free")
			var before := realm.week
			realm.end_week()
			if realm.week == before and realm.ending == "":
				check(false, "game %d is stuck in week %d" % [game, before])
				break
			for i in 12:
				var ruler := realm.counties[i].ruler
				if ruler != NOBODY and not realm._is_enough(ruler, i):
					check(false, "%d rules %d without holding it" % [ruler, i])
		check(realm.riches >= 0, "nobody runs into debt")

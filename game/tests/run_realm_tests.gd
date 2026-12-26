extends SceneTree
## Checks the rules of the strategic game, without a window. Run with:
##   godot --headless --path game --script res://tests/run_realm_tests.gd

const TESTS := ["the_land", "marching", "groups", "the_college_attacked", "groups_saved", "recruits", "taking_a_county", "willing_hundreds", "losing_the_castle", "rebels", "wounds", "carried_home", "nobody_to_carry", "wizards_are_individuals", "belongings", "learning", "news_of_learning", "studying", "studying_in_bed", "old_games", "attacks", "retreating", "castle_doors", "week_lights_up", "endings", "the_lamp", "hostile_country", "hostile_numbers", "the_chosen", "hunting", "reports", "last_stand", "saving", "weeks_go_by"]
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
		await call("test_" + test)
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
	check(realm.in_range().size() > 1 and realm.in_range().keys().all(func(i: int) -> bool: return i == realm.squad_at or i in Atlas.borders[realm.squad_at]), "enemies can be entered but not passed")


func test_groups() -> void:
	check(realm.wizards.size() == 6 and realm.bands.size() == 1 and realm.party.size() == 6, "six wizards start, in one group")
	check(not realm.form_band(), "which leaves nobody for another")
	realm = Realm.create(1, true)
	check(realm.wizards.size() == Realm.everyone() and realm.at_college().size() == Realm.everyone() - 6, "a test game has everyone")
	var first := realm.band
	for wizard in realm.at_college():
		realm.swap(wizard)
	check(realm.party.size() == Realm.MOST_IN_PARTY, "no more than eight go together")
	var near := Atlas.borders[realm.home][0]
	var other: int = Atlas.borders[realm.home][1]
	check(realm.march(near) and not realm.can_change_party(), "a group on the road stays as it is")
	check(realm.form_band() and realm.band != first and realm.squad_at == realm.home, "while another is made")
	check(not realm.party.any(func(wizard: Wizard) -> bool: return wizard in first.wizards), "of other people")
	check(near not in realm.in_range() and not realm.march(near), "two groups never share a hundred")
	check(other in realm.in_range() and realm.march(other), "but each goes its own way")
	check(first.steps == Realm.STEPS - 1 and realm.steps == Realm.STEPS - 1, "with its own steps")
	check(realm.band_at(near) == first and realm.band_at(other) == realm.band, "and can be found")
	var count := realm.mission()["party"].size() as int
	check(count == realm.party.size(), "everyone in a group fights")
	realm.band = first
	realm.march(realm.home)
	realm.disband()
	check(realm.bands.size() == 1 and first not in realm.bands, "a group ends where it began")
	# A ruled castle has a door to the college.
	realm.squad_at = Atlas.castle_of(0)
	realm.steps = 1
	check(realm.home in realm.in_range(), "a castle's door leads home")
	realm.steps = 3
	realm._give(6, YOU)
	check(Atlas.castle_of(6) in realm.in_range(), "or to another castle")


func test_the_college_attacked() -> void:
	realm = Realm.create(1, true)
	realm.threats.clear()
	realm.march(Atlas.borders[realm.home][0])
	realm.threats.append({"by": FOE, "at": realm.home})
	check(realm.must_form_band() and not realm.end_week(), "those at home must defend it")
	check(realm.form_band() and realm.must_defend() and realm.attacked_band() == realm.band, "in a group")
	realm.finish_battle(true, {}, {})
	check(not realm.must_form_band() and realm.end_week(), "and then the week can end")
	# Losing everyone leaves no group, and the game goes on.
	realm = Realm.create(1)
	realm.squad_at = 14
	var fates := {}
	for wizard in realm.party:
		fates[wizard] = Fallen.DEAD
	realm.finish_battle(false, fates, {})
	check(realm.bands.is_empty() and realm.band == null and realm.party.is_empty() and realm.in_range().is_empty(), "a group can be lost")
	check(not realm.can_attack() and not realm.must_defend() and realm.end_week(), "and time goes on")


func test_groups_saved() -> void:
	const PATH := "user://test_groups.realm"
	realm = Realm.create(1, true)
	realm.march(Atlas.borders[realm.home][0])
	realm.form_band()
	realm.save(PATH)
	var again := Realm.load_from(PATH)
	check(again.bands.size() == 2 and again.band == again.bands[1] and again.bands[0].at == realm.bands[0].at and again.bands[0].steps == realm.bands[0].steps, "groups are saved")
	check(again.bands[0].wizards[0] in again.wizards and again.bands[0].wizards[0].title == realm.bands[0].wizards[0].title, "with their wizards")
	# As it was when there was only one.
	var file := FileAccess.open(PATH, FileAccess.READ)
	var data: Dictionary = file.get_var()
	for what: String in ["bands", "band", "known"]:
		data.erase(what)
	data.merge({"party": [2, 3], "squad_at": 14, "steps": 1})
	file = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_var(data)
	file.close()
	again = Realm.load_from(PATH)
	DirAccess.remove_absolute(PATH)
	check(again.bands.size() == 1 and again.squad_at == 14 and again.steps == 1 and again.party == [again.wizards[2], again.wizards[3]], "and older games have one")


func test_recruits() -> void:
	realm.riches = 100000
	for i in 30:
		realm.recruit()
	var titles := realm.wizards.map(func(wizard: Wizard) -> String: return wizard.title)
	check(realm.wizards.size() == 36 and "Oonagh" in titles and "Gudrun" in titles, "those who didn't start can be found")
	for name: String in Wizard.PEOPLE:
		check(titles.count(name) <= 1, "%s only once" % name)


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
	check(party[2] not in realm.wizards and realm.wizards.size() == Realm.FIRST_WIZARDS.size() - 1, "the dead are gone")
	check(party[0] in realm.party and not party[0].is_fit() and party[3].is_fit(), "the wounded stay with the squad")
	for i in 4:
		realm.threats.clear()
		realm.end_week()
	check(party[0].is_fit() and not party[1].is_fit(), "and are well long before those in a coma")
	realm.squad_at = 15
	realm.steps = 1
	realm.finish_battle(false, {}, {})
	check(realm.holder(15) == NOBODY and realm.squad_at != 15, "a lost battle drives the squad out")


func test_carried_home() -> void:
	var near: int = Atlas.borders[realm.home][0]
	realm.squad_at = near
	var party := realm.party.duplicate()
	realm.finish_battle(true, {party[0]: Fallen.COMA, party[1]: Fallen.UNHURT}, {party[0]: 0.0, party[1]: 1.0})
	check(party[0] in realm.party and realm.band.carried() == [party[0]] and party[0] not in realm.fit(realm.party), "whoever is in a coma stays with the group, and can't fight")
	check(realm.band.title() == "%s's group" % party[1].title, "which someone else leads")
	realm.threats.clear()
	realm.end_week()
	check(party[0].recovery == Realm.COMA_DAYS, "nobody gets better on the road")
	realm.save("user://carried.save")
	var again := Realm.load_from("user://carried.save")
	DirAccess.remove_absolute("user://carried.save")
	check(again.band.carried().size() == 1, "saved games remember who is being carried")
	check(realm.march(realm.home) and party[0] not in realm.party and party[0] in realm.at_college() and party[1] in realm.party, "at the college they are put to bed")
	realm.threats.clear()
	realm.end_week()
	check(party[0].recovery < Realm.COMA_DAYS, "and begin to recover")


func test_nobody_to_carry() -> void:
	realm.squad_at = 14
	var party := realm.party.duplicate()
	var fates := {}
	var health := {}
	for wizard: Wizard in party:
		fates[wizard] = Fallen.COMA
		health[wizard] = 0.0
	realm.finish_battle(true, fates.duplicate(), health.duplicate())
	check(realm.band.awake().size() == 1 and realm.band.carried().size() == party.size() - 1, "after a victory someone comes round to carry the rest")
	realm = Realm.create(1)
	realm.squad_at = 14
	party = realm.party.duplicate()
	fates.clear()
	for wizard: Wizard in party:
		fates[wizard] = Fallen.COMA
		health[wizard] = 0.0
	realm.finish_battle(false, fates, health)
	check(realm.band == null and not party.any(func(wizard: Wizard) -> bool: return wizard in realm.wizards), "after a defeat the enemy has them all")


func test_wizards_are_individuals() -> void:
	for name: String in Wizard.PEOPLE:
		var sum := 0
		for points: int in Wizard.PEOPLE[name]["made"]:
			sum += points
		check(sum == 32, "%s starts as able as anyone else, with %d" % [name, sum])
		for slot: String in Wizard.PEOPLE[name]["gear"]:
			check(Items.fits(Wizard.PEOPLE[name]["gear"][slot], slot), "%s wears things where they go" % name)
	var isolde := Wizard.create("magus", 0)
	var ruy := Wizard.create("magus", 1)
	check(ruy.ability("strike")["damage"] > 2 * isolde.ability("strike")["damage"], "a captain hits harder than a lady with bare hands")
	check(ruy.ability("strike")["aim"] > isolde.ability("strike")["aim"], "and more surely")
	check(isolde.ability("firebolt")["damage"] > ruy.ability("firebolt")["damage"], "but her fire is hotter")
	check(ruy.max_nerve() < isolde.max_nerve(), "and she has more nerve")
	check(Rules.ABILITIES["firebolt"]["damage"] == 40, "and nobody else's fire has changed")
	var younger := Wizard.create("magus", 5)
	check(younger.title == "Ruy the Younger" and younger.made != ruy.made, "a namesake is someone else")


func test_belongings() -> void:
	var who := realm.wizards[0]
	who.worn.clear()
	var before := who.movement()
	realm.store.assign(["riding_boots", "mail_shirt", "cordial", "cordial"])
	check(not realm.give(who, "riding_boots", "body"), "boots don't go on the body")
	check(realm.give(who, "riding_boots", "boots") and who.movement() > before, "boots make their wearer faster")
	check(realm.give(who, "mail_shirt", "body") and who.armour() == 9, "and mail protects")
	check(realm.give(who, "cordial", "belt_1") and realm.give(who, "cordial", "belt_2") and realm.store.is_empty(), "there is room for two draughts")
	check(not realm.give(who, "riding_boots", "boots"), "nothing can be worn twice")
	realm.take_back(who, "body")
	check(who.armour() == 0 and Array(realm.store) == ["mail_shirt"], "and what is taken off goes back")
	realm.riches = 60
	check(realm.buy("buff_coat") and realm.riches == 10 and "buff_coat" in realm.store, "goods cost riches")
	check(not realm.buy("mail_shirt") and not realm.buy("tyrfing"), "which run out, and artefacts aren't for sale")
	for id: String in Items.KINDS:
		check(not Items.describe(id).is_empty() or "drink" in Items.of(id), "%s says what it does" % id)
		for what: String in Items.of(id).get("boons", {}):
			check(what in Rules.ATTRIBUTES or what in Rules.BOONS or what == "spells", "%s does something the rules know" % id)
	for id: String in Items.artefacts():
		var costs: bool = Array(Items.of(id)["boons"].values()).any(func(much: Variant) -> bool: return not much is Dictionary and much < 0)
		check(costs, "%s has its price" % Items.of(id)["name"])


func test_learning() -> void:
	var who := Wizard.create("magus", 1)
	check(who.learn(59) == 0 and who.learn(1) == 1 and who.level == 2, "sixty points make a second level")
	check(who.learn(179) == 0 and who.learn(1) == 1, "and three times as many more a third")
	check(range(1, Rules.EXPERIENCE.size()).all(func(i: int) -> bool: return Rules.EXPERIENCE[i] > Rules.EXPERIENCE[i - 1]) and Rules.EXPERIENCE.size() == Rules.HIGHEST_LEVEL - 1, "each level takes longer than the last")
	who = Wizard.create("magus", 1)
	who.learn(60)
	check(who.points == 1 and who.picks == 1, "with an attribute to raise and a talent to choose")
	var before := who.max_hp()
	who.raise("vigour")
	check(who.max_hp() == before + Rules.HEALTH_PER_VIGOUR and who.points == 0, "vigour is health")
	who.raise("vigour")
	check(who.max_hp() == before + Rules.HEALTH_PER_VIGOUR, "but only as many points as there are")
	check("dread" not in Talents.open_to(who) and "white_heat" in Talents.open_to(who), "schools keep their talents")
	who.take_talent("quick_match")
	check(who.ability("fireball")["cooldown"] == Rules.ABILITIES["fireball"]["cooldown"] - 1 and who.picks == 0, "a talent changes a spell")
	check(who.learn(100000) == Rules.HIGHEST_LEVEL - 2 and who.level == Rules.HIGHEST_LEVEL, "there is a last level")
	# A lair teaches everyone who comes home, and has something to find.
	for i in realm.hundreds.size():
		if realm.creature_at(i) == "troll":
			realm.squad_at = i
	var party := realm.party.duplicate()
	var fates := {party[0]: Fallen.UNHURT, party[1]: Fallen.DEAD, party[2]: Fallen.UNHURT}
	var lost: String = party[1].worn.values()[0]
	realm.finish_battle(true, fates, {}, 30.0, {party[0]: 9.0})
	check(party[0].experience > party[2].experience and party[2].experience > 0 or party[0].level > party[2].level, "deeds count")
	check(party[1].battles == 0, "the dead learn nothing")
	check("troll_heart" in realm.store and Array(realm.found) == ["troll_heart"], "a troll's lair hides its heart")
	check(lost in realm.store, "and the belongings of the dead come home")


func test_news_of_learning() -> void:
	for id: String in Wizard.NAMES:
		var one := Wizard.create(id, 1)
		for amount: int in [60, 180]:
			one.learn(amount)
			Reports.praise(realm, one)
			check(one.title in realm.events[-1]["text"] and "%" not in realm.events[-1]["text"], "every school has its own way to say it")
		check(realm.events[-1]["text"] != realm.events[-2]["text"], "and doesn't repeat itself at once")
	realm.events.clear()
	realm.unread = 0
	var party := realm.party.duplicate()
	for wizard: Wizard in party.slice(0, 3):
		wizard.experience = 59
	realm.finish_battle(true, {party[0]: Fallen.UNHURT, party[1]: Fallen.DEAD, party[2]: Fallen.UNHURT}, {}, 1.0)
	var told := realm.events.filter(func(event: Dictionary) -> bool: return event["about"] == "risen")
	check(told.map(func(event: Dictionary) -> String: return event["subject"]) == [party[0].title, party[2].title], "whoever comes home with another level is in the reports, and the dead aren't")
	check(realm.unread == told.size() and "attribute" in told[0]["text"] and "talent" in told[0]["text"] and "spell" in told[0]["text"], "with what they can do about it")
	var view: Node = load("res://scenes/realm.tscn").instantiate()
	Realm.current = realm
	root.add_child(view)
	await process_frame
	view.show_events()
	var links: Array = view._events._list.get_children().filter(func(child: Node) -> bool: return child is Button)
	check(links.size() == 2, "each has a way to their page")
	links[0].pressed.emit()
	check(view._sheet.visible and not view._events.visible and view._sheet.who == party[2], "which opens at them")
	view.queue_free()
	await process_frame
	Realm.current = null


func test_studying() -> void:
	var who := realm.party[0]
	check(who.class_id == "magus" and who.abilities() == ["strike", "firebolt"], "a beginner knows only the standard attacks")
	check(not realm.should_study(who) and realm.why_not_study(who) != "", "and has no room for a spell")
	who.learn(60)
	check(who.room() == 1 and realm.should_study(who), "there is room for one at level 2")
	realm.squad_at = Atlas.borders[realm.home][0]
	realm.study(who, "fireball")
	check(who.studying == "", "nobody studies on the road")
	realm.squad_at = realm.home
	realm.study(who, "mend")
	check(who.studying == "", "or learns another school's spells")
	realm.study(who, "fireball")
	check(realm.is_studying(who) and who not in realm.party, "at the college they leave their group for their books")
	realm.muster()
	check(who not in realm.party, "and aren't disturbed")
	var week := func() -> void:
		realm.threats.clear()
		realm.end_week()
	week.call()
	realm.swap(who)
	check(who in realm.party and not realm.is_studying(who), "unless they are called away")
	week.call()
	check(who.weeks_to_learn("fireball") == 2, "which costs them time but not what they've learned")
	realm.swap(who)
	week.call()
	check(who.spells.is_empty(), "two weeks aren't enough")
	week.call()
	check(who.spells == ["fireball"] and who.abilities() == ["strike", "firebolt", "fireball"] and who.studying == "", "three are")
	who.learn_spell("wall_of_flame")
	check(who.memorised == ["fireball"], "a second spell doesn't fit yet")
	who.memorise("wall_of_flame")
	check(who.memorised == ["fireball"], "until the first makes way")
	who.memorise("fireball")
	who.memorise("wall_of_flame")
	check(who.abilities() == ["strike", "firebolt", "wall_of_flame"], "which it can")
	who.learn(180)
	check(who.memorised.size() == 2, "or they reach the next level")
	who.learn(100000)
	check(who.room() == Rules.MOST_SPELLS - 1, "nobody holds more than five, with their standard attack")
	check(realm.chosen.all(func(foe: Chosen) -> bool: return foe.abilities().size() > Rules.STANDARD_ATTACKS), "the Foe's chosen know all of theirs")
	const PATH := "user://test_study.realm"
	realm.wizards[1].learn(60)
	realm.study(realm.wizards[1], "swamp")
	week.call()
	realm.save(PATH)
	var again := Realm.load_from(PATH)
	check(again.wizards[0].memorised == who.memorised and again.wizards[1].studying == "swamp" and again.wizards[1].weeks_to_learn("swamp") == 2, "spells and studies are saved")
	var data: Dictionary = FileAccess.open(PATH, FileAccess.READ).get_var()
	for packed: Dictionary in data["wizards"]:
		for what: String in ["spells", "memorised", "studying", "studied"]:
			packed.erase(what)
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_var(data)
	file.close()
	again = Realm.load_from(PATH)
	DirAccess.remove_absolute(PATH)
	check(again.wizards[1].spells.size() == 3 and again.wizards[1].memorised.size() == 1 and again.wizards[2].spells.is_empty(), "in older games all but beginners keep what they knew")


func test_studying_in_bed() -> void:
	var who := realm.party[0]
	who.learn(60)
	who.recovery = 20.0
	check(realm.should_study(who), "the wounded can study")
	realm.study(who, "fireball")
	var week := func() -> void:
		realm.threats.clear()
		realm.end_week()
	week.call()
	check(who.weeks_to_learn("fireball") == 2 and who.recovery > 0.0 and who.recovery < 20.0, "and heal while they do")
	who.recovery = 13.0
	who.note = Wizard.COMA
	check(not realm.is_studying(who) and not realm.should_study(who) and realm.why_not_study(who) != "", "but not after a coma")
	week.call()
	check(who.weeks_to_learn("fireball") == 2, "when they only rest")
	week.call()
	check(who.is_fit() and realm.is_studying(who), "until they are well, and go back to their books")
	week.call()
	check(who.weeks_to_learn("fireball") == 1, "where they left off")


func test_old_games() -> void:
	const PATH := "user://test_old.realm"
	realm.wizards[2].worn = {"ring": "andvaranaut"}
	realm.wizards[2].talents.assign(["hardy"])
	realm.wizards[2].learn(70)
	realm.save(PATH)
	var again := Realm.load_from(PATH)
	check(again.wizards[2].worn == {"ring": "andvaranaut"} and again.wizards[2].talents == realm.wizards[2].talents and again.wizards[2].level == 2 and again.store == realm.store, "belongings and learning are saved")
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
	check(again.wizards.all(func(wizard: Wizard) -> bool: return wizard.made.size() == Rules.ATTRIBUTES.size()) and not again.store.is_empty(), "and wizards in older games come into their own")
	check(again.living_chosen().size() == 5, "as do the Foe's")


func test_retreating() -> void:
	realm.threats = [{"by": FOE, "at": realm.home}] as Array[Dictionary]
	check(realm.must_defend() and realm.refuge() == -1 and not realm.retreat(), "nobody abandons the college")
	var at: int = Array(Atlas.borders[realm.home]).filter(func(near: int) -> bool: return realm.holder(near) == YOU)[0]
	realm.squad_at = at
	realm.steps = 0
	realm.party[1].recovery = 30.0
	realm.party[1].note = Wizard.COMA
	var hurt := realm.party[1]
	realm.threats = [{"by": FOE, "at": at}] as Array[Dictionary]
	check(realm.must_defend() and not realm.end_week(), "a group that is caught has to choose")
	var to := realm.refuge()
	check(to in Atlas.borders[at] and realm.holder(to) == YOU, "there is friendly land beside it")
	check(realm.retreat() and realm.squad_at == to and realm.steps == 0, "it can get away, even at the end of its week")
	check(realm.is_threatened(at) and not realm.must_defend(), "and the attack goes on without it")
	check(hurt in realm.wizards and (to == realm.home or hurt in realm.party), "nobody is left behind")
	check(not realm.retreat() and realm.end_week(), "and then the week can end")
	realm.squad_at = at
	realm.threats = [{"by": FOE, "at": at}] as Array[Dictionary]
	for near in Atlas.borders[at]:
		if near != realm.home:
			realm.threats.append({"by": FOE, "at": near})
	check(realm.refuge() == (realm.home if realm.home in Atlas.borders[at] else -1), "nobody runs from one attack into another, except to the college")
	var far: int = range(72).filter(func(i: int) -> bool: return i != realm.home and realm.home not in Atlas.borders[i] and not realm.is_door(i))[0]
	realm.squad_at = far
	for near in Atlas.borders[far]:
		realm.hundreds[near].holder = FOE
	check(realm.refuge() == -1, "a group that is surrounded has to fight")


func test_castle_doors() -> void:
	var castle: int = range(12).map(Atlas.castle_of).filter(func(at: int) -> bool: return realm.holder(at) != YOU and realm.light_at(at) < Realm.PARTY + 2)[0]
	var light := realm.light_at(castle)
	realm.threats.clear()
	realm.squad_at = castle
	check(realm.home not in realm.in_range(), "someone else's castle has no way home")
	realm.hundreds[castle].holder = YOU
	check(realm.is_door(castle) and realm.in_range().get(realm.home) == 1, "one that the college holds is a step from it")
	check(realm.light_at(castle) == light and not realm.has_lamp(castle), "but the lamp doesn't shine through")
	var hurt := realm.party[1]
	hurt.recovery = 80.0
	hurt.note = Wizard.COMA
	check(realm.march(realm.home) and realm.band_of(hurt) == null and castle in realm.in_range(), "so the comatose can be brought home, and the others go back")
	realm.counties[Atlas.county_of(castle)].ruler = YOU
	check(realm.light_at(castle) == 8 and realm.has_lamp(castle), "until the whole county is ruled")


func test_week_lights_up() -> void:
	realm.threats.clear()
	check(not realm.is_week_done(), "a group that hasn't moved may have been forgotten")
	var near: int = Array(Atlas.borders[realm.home]).filter(func(at: int) -> bool: return realm.holder(at) == YOU)[0]
	check(realm.march(near) and realm.steps > 0 and realm.is_week_done(), "one that has marched is where it was sent")
	var first := realm.band
	var second := Realm.Band.new()
	second.at = realm.home
	second.steps = Realm.STEPS
	second.wizards = [Wizard.create("magus", 2)] as Array[Wizard]
	realm.bands.append(second)
	check(not realm.is_week_done() and realm.band == first, "each group has to move")
	second.wizards[0].recovery = 9.0
	check(realm.is_week_done(), "but not one that is resting at the college")
	second.wizards[0].recovery = 0.0
	second.steps = 0
	check(realm.is_week_done(), "or that has no steps left")
	realm.hundreds[near].holder = NOBODY
	check(not realm.is_week_done(), "a group that could still attack hasn't finished")
	first.steps = 0
	check(realm.is_week_done(), "until it has")
	realm.threats = [{"by": FOE, "at": realm.home}] as Array[Dictionary]
	check(not realm.is_week_done(), "nor is the week over while a group is under attack")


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
			check(realm._wants(threat["by"], threat["at"]) or realm.leader_against(threat["at"]) != null, "and only from next door, unless one of the chosen has raised the place")
		realm.threats = realm.threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != realm.squad_at)
		realm.end_week()


func test_endings() -> void:
	realm.take(realm.home, FOE)
	check(realm.ending != "" and not realm.won and not realm.end_week(), "the game is lost with the college")
	realm = Realm.create(1)
	realm._give(8, NOBODY)
	realm._check_ending()
	check(not realm.ending, "losing Blackwold doesn't finish the Foe")
	for who in realm.chosen:
		who.dead = true
	realm.hundreds[60].holder = FOE
	realm._check_ending()
	check(realm.won and realm.holder(60) == NOBODY, "but losing its five wizards does, and what it still holds falls away")


func test_the_lamp() -> void:
	check([0, 3, 4, 5, 6, 8, 10, 40].map(Realm.light_after) == [8, 8, 7, 7, 6, 5, 4, 4], "the light is weaker further from the lamp")
	var palace := Atlas.castle_of(8)
	check(realm.light_at(realm.home) == 8 and realm.light_at(palace) == 5, "eight near home, and five at the Black Palace")
	realm._give(5, YOU)
	check(realm.light_at(palace) > 4, "but more with a door close by")
	realm = Realm.create(1)
	for county in realm.counties:
		county.consent = 100.0
	for i in 72:
		realm.hundreds[i].holder = NOBODY
	realm.squad_at = range(72).filter(func(i: int) -> bool: return realm.light_at(i) == 6)[0]
	var next: Array = Array(Atlas.borders[realm.squad_at]).filter(func(i: int) -> bool: return realm.light_at(i) == 5)
	while next.is_empty():
		realm.squad_at += 1
		next = Array(Atlas.borders[realm.squad_at]).filter(func(i: int) -> bool: return realm.light_at(i) == 5 and realm.light_at(realm.squad_at) == 6)
	check(realm.party.size() == 6 and not realm.mission()["strained"], "six can go as far as it shelters six")
	check(realm.is_too_dark(next[0]) and not realm.march(next[0]), "and no further")
	realm.party.pop_back()
	check(next[0] in realm.in_range(), "where five can")
	# If a door is lost behind them they can still turn back.
	realm.band.wizards.assign(realm.wizards)
	realm.squad_at = next[0]
	check(realm.mission()["strained"] and not realm.in_range().keys().filter(func(i: int) -> bool: return realm.light_at(i) == 6).is_empty(), "too many for the light can still go back to where it is stronger")


func test_hostile_country() -> void:
	var near := Array(Atlas.borders[realm.home]).filter(func(i: int) -> bool: return realm.holder(i) == YOU)[0] as int
	check(realm.toll(near) == 1, "friends let you through")
	realm.hundreds[near].holder = NOBODY
	realm.counties[Atlas.county_of(near)].consent = 60.0
	check(realm.toll(near) == 1, "so do those who don't mind magic")
	realm.counties[Atlas.county_of(near)].consent = 20.0
	check(realm.toll(near) == 2 and realm.in_range()[near] == 2, "but others slow you down")
	realm.hundreds[near].holder = FOE
	check(realm.toll(near) == 2 and realm.march(near) and realm.steps == 1 and realm.can_attack(), "as the Foe does, though not too much to attack at once")


func test_hostile_numbers() -> void:
	var at: int = range(72).filter(func(i: int) -> bool: return realm.holder(i) == NOBODY and not realm.hundreds[i].lair and not Atlas.is_castle(i))[0]
	var county := realm.counties[Atlas.county_of(at)]
	county.consent = 60.0
	county.corruption = 0.0
	var few := realm.garrison(at)
	county.consent = 20.0
	check(realm.garrison(at) == roundi(few * Realm.HOSTILE_NUMBERS), "more take up arms where you are hated, as after a rebellion")
	realm.hundreds[at].holder = Realm.Faction.WITCHFINDERS
	check(realm.garrison(at) == roundi(few * Realm.HOSTILE_NUMBERS), "or where the witchfinders rule")
	check(range(72).all(func(i: int) -> bool: return realm.garrison(i) <= Realm.LARGEST_FORCE), "but never too many for the ground")
	check(realm.garrison(Atlas.castle_of(8)) >= 13, "and the palace is full of them")
	var lair: int = range(72).filter(func(i: int) -> bool: return realm.creature_at(i) != "")[0]
	realm.counties[Atlas.county_of(lair)].consent = 60.0
	var pack := realm.garrison(lair)
	realm.counties[Atlas.county_of(lair)].consent = 10.0
	check(realm.garrison(lair) == pack, "creatures don't care who is welcome")


func test_the_chosen() -> void:
	check(realm.chosen.size() == 5 and realm.living_chosen().size() == 5, "the Foe has five of them")
	check(realm.chosen.map(func(who: Chosen) -> String: return who.class_id).all(func(id: String) -> bool: return id in Wizard.NAMES), "one for each school")
	check(realm.threats.any(func(threat: Dictionary) -> bool: return realm.leader_against(threat["at"]) != null), "one leads its first attack")
	var led: Dictionary = realm.threats.filter(func(threat: Dictionary) -> bool: return realm.leader_against(threat["at"]) != null)[0]
	var chance := realm.chance_to_fall(led["at"], FOE)
	var leader := realm.leader_against(led["at"])
	check(realm.is_seen(leader), "which everyone hears of")
	leader.errand = Chosen.Errand.HIDE
	check(chance > realm.chance_to_fall(led["at"], FOE), "and is worth something")
	# A group near Blackwold brings them home.
	realm.squad_at = Atlas.castle_of(8) + 2
	for i in 72:
		realm.hundreds[i].holder = FOE if Atlas.county_of(i) == 8 and i != realm.squad_at else NOBODY
	realm.hundreds[realm.home].holder = YOU
	realm._send_chosen()
	check(realm.chosen_at(Atlas.castle_of(8)).size() == Realm.TOGETHER, "three hurry home to guard the palace")
	realm.squad_at = Atlas.castle_of(8)
	var about := realm.mission()
	check(about["chosen"].size() == 3 and about["count"] == realm.garrison(realm.squad_at) + 3 and about["initiates"] == 1.0, "and are there to meet you")
	var with := realm.odds()
	for who in realm.chosen:
		realm._hide(who)
	check(realm.odds() > with, "which makes it harder")
	# Left alone, some of them go to work elsewhere.
	realm = Realm.create(3)
	var worked := false
	var raised := false
	for week in 30:
		realm.threats = realm.threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != realm.squad_at)
		realm.questions.clear()
		var working := realm.chosen.filter(func(who: Chosen) -> bool: return who.errand == Chosen.Errand.WORK)
		worked = worked or not working.is_empty()
		check(working.size() <= Realm.WORKERS, "never too many at once")
		raised = raised or realm.threats.any(func(threat: Dictionary) -> bool:
			return threat["by"] == FOE and not Array(Atlas.borders[threat["at"]]).any(func(near: int) -> bool: return realm.holder(near) == FOE))
		realm.end_week()
	check(worked and raised, "and raise hundreds far from the Foe's land")
	# Only a report gives them away far from home.
	realm = Realm.create(1, true)
	var hidden := realm.chosen[2]
	realm._send(hidden, Chosen.Errand.WORK, 60)
	check(not realm.is_seen(hidden), "nobody sees them at work far away")
	hidden.sighted = 60
	check(realm.is_seen(hidden), "until a report places them")
	realm._send(hidden, Chosen.Errand.WORK, 66)
	check(not realm.is_seen(hidden), "and that's no use once they move")


func test_hunting() -> void:
	var who := realm.chosen[1]
	realm.squad_at = 13
	realm.counties[2].corruption = 30.0
	realm._send(who, Chosen.Errand.WORK, 13)
	check(realm.can_hunt() and realm.quarry() == who, "one who is found can be hunted")
	realm.hunting = true
	var about := realm.mission()
	check(about["chosen"] == [who] and about["count"] == Realm.ESCORT + 1 and about["enemy"] == FOE and about["creature"] == "", "with a few of the Foe's people round them")
	var before := realm.holder(13)
	realm.finish_battle(true, {}, {}, 0.0, {}, {who: {"dead": false, "health": 0.2}})
	check(realm.holder(13) == before and not realm.hunting, "the hundred doesn't change hands")
	check(realm.counties[2].corruption < 30.0 and who.at == -1 and not who.is_fit(), "but it is cleaner, and they are gone to lick their wounds")
	realm._send(who, Chosen.Errand.WORK, 13)
	realm.squad_at = 13
	realm.hunting = true
	var level := who.level
	realm.finish_battle(false, {}, {}, 0.0, {}, {who: {"dead": false, "health": 1.0}})
	check(who.level == level + 1 and who.errand == Chosen.Errand.WORK, "if they win they learn from it, and go on")


func test_reports() -> void:
	const PATH := "user://test_reports.realm"
	var kinds := {}
	var kept := 0
	var broken := 0
	for game in 3:
		realm = Realm.create(20 + game)
		for i in 25:
			realm.threats = realm.threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != realm.squad_at and threat["at"] != realm.home)
			realm.questions.clear()
			var plots := realm.plots.duplicate()
			var holders := range(72).map(realm.holder)
			realm.end_week()
			for plot in plots:
				if holders[plot["at"]] == realm.holder(plot["at"]):
					if realm.is_threatened(plot["at"]):
						kept += 1
					else:
						broken += 1
			var new := realm.events.filter(func(event: Dictionary) -> bool: return event["week"] == realm.week)
			check(new.size() <= Reports.MOST, "never too many in a week")
			for event: Dictionary in new:
				kinds[event["about"]] = true
				check("%" not in event["text"].replace("%%", ""), "each says where")
			for who in realm.living_chosen():
				if who.sighted >= 0:
					check(who.sighted == who.at, "sightings are true")
	check(["monster", "chosen", "corruption", "goodwill", "plot %d" % FOE, "plot %d" % HUNTERS].all(func(kind: String) -> bool: return kind in kinds), "there is news of all sorts: %s" % [kinds.keys()])
	check(kept > broken, "most plots are carried out, %d of %d" % [kept, kept + broken])
	realm.save(PATH)
	var again := Realm.load_from(PATH)
	DirAccess.remove_absolute(PATH)
	check(again.events == realm.events and again.plots == realm.plots and again.unread == realm.unread, "and all of it is saved")
	var who := realm.chosen[0]
	who.met = false
	check(who.title not in who.known_as(), "nobody knows the names of the Foe's wizards")
	realm._judge_chosen([who], false, {})
	check(who.title == who.known_as() and who.story in realm.events[-1]["text"], "until they have met one")


func test_last_stand() -> void:
	realm._give(8, NOBODY)
	realm.chosen[0].recovery = 10.0
	realm._send_chosen()
	check(realm.living_chosen().all(func(who: Chosen) -> bool: return who.at == -1), "without land they hide")
	realm.chosen[0].recovery = 0.0
	realm._send_chosen()
	var held := range(72).filter(func(i: int) -> bool: return realm.holder(i) == FOE)
	check(held.size() == 2 and realm.chosen_at(held[0]).size() + realm.chosen_at(held[1]).size() == 5, "until all are well, and make a stand")
	realm.squad_at = held[0]
	check(not realm.mission()["cornered"], "while they have another place they can run to it")
	realm.hundreds[held[1]].holder = NOBODY
	check(realm.mission()["cornered"], "and then they can't")
	for hundred in realm.hundreds:
		hundred.holder = YOU
	realm._send_chosen()
	check(realm.hundreds[realm.home].holder == YOU and realm.hundreds.any(func(hundred: RefCounted) -> bool: return hundred.holder == FOE), "they rise against the college if it rules everywhere, so the game can still be won")


func test_saving() -> void:
	for week in 9:
		realm.threats = realm.threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != realm.squad_at)
		realm.end_week()
	realm.hundreds[9].ruined = {4: 7.0}
	realm.hundreds[9].mounds.append({"at": Vector3(1, 2, 3), "radius": 1.5, "height": 2.0, "days": 0.0})
	realm.wizards[3].recovery = 12.0
	var palace: Hundred = realm.hundreds.filter(func(hundred: Hundred) -> bool: return hundred.style == "palace")[0]
	palace.ruined = {5: 1.0}
	const PATH := "user://test.realm"
	check(realm.save(PATH), "a game can be saved")
	var again := Realm.load_from(PATH)
	DirAccess.remove_absolute(PATH)
	check(again != null and again.week == realm.week and again.wizards[3].recovery == 12.0, "and read back")
	check(again.hundreds[9].ruined == {4: 7.0} and again.hundreds[9].mounds == realm.hundreds[9].mounds, "with the state of the land")
	check(again.hundreds[realm.hundreds.find(palace)].ruined == {5: 1.0}, "and of the palace")
	var old := Realm._pack(palace)
	old.erase("layout")
	check(Realm._unpack_hundred(old).ruined.is_empty(), "but damage to its old plan is forgotten")
	check(again.chosen.size() == 5 and again.chosen[3].title == realm.chosen[3].title and again.chosen[3].at == realm.chosen[3].at and again.chosen[3].errand == realm.chosen[3].errand and again.chosen[3].made == realm.chosen[3].made, "and of the Foe's chosen")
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
			realm.recruit()
			realm.form_band()
			for band in realm.bands.duplicate():
				realm.band = band
				if realm.can_change_party():
					realm.muster()
				var near := realm.in_range().keys()
				realm.march(near[dice.randi() % near.size()])
				if realm.can_attack() and dice.randf() < 0.6:
					realm.settle_battle()
			# A group that is driven back may land in another attack.
			while (realm.attacked_band() or realm.must_form_band()) and realm.ending == "":
				if realm.attacked_band():
					realm.band = realm.attacked_band()
					realm.settle_battle()
				else:
					realm.form_band()
			for one in realm.bands:
				check(one.wizards.size() <= Realm.MOST_IN_PARTY and (one.at == realm.home or realm.bands.all(func(two: Realm.Band) -> bool: return one == two or one.at != two.at)), "groups keep their distance")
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

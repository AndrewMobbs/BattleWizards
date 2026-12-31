extends CampaignTest
## Who the wizards are, what they learn, and their wounds.


func test_wounds() -> void:
	realm.groups.squad_at = 14
	var party := realm.groups.party.duplicate()
	realm.finish_battle(realm.mission(), Outcome.of(true, {party[0]: Fate.WOUNDED, party[1]: Fate.COMA, party[2]: Fate.DEAD, party[3]: Fate.UNHURT}, {party[0]: 0.5, party[1]: 0.0, party[2]: 0.0, party[3]: 1.0}))
	check(realm.holder(14) == YOU, "a won battle takes the hundred")
	check(party[2] not in realm.wizards and realm.wizards.size() == Realm.FIRST_WIZARDS.size() - 1, "the dead are gone")
	check(party[0] in realm.groups.party and not party[0].is_fit() and party[3].is_fit(), "the wounded stay with the squad")
	# Half their health is four weeks of rest, after the week of the battle.
	for i in 5:
		realm.threats.clear()
		realm.end_week()
	check(party[0].is_fit() and not party[1].is_fit(), "and are well long before those in a coma")
	realm.groups.squad_at = 15
	realm.groups.steps = 1
	realm.finish_battle(realm.mission(), Outcome.of(false))
	check(realm.holder(15) == NOBODY and realm.groups.squad_at != 15, "a lost battle drives the squad out")


func test_weeks_of_rest() -> void:
	var party := realm.groups.party.duplicate()
	party[1].talents.append("hardy")
	var health := {}
	# A little more than a scratch, and enough for two weeks.
	for wizard: Wizard in party:
		health[wizard] = 0.95
	health[party[1]] = 1.0 - 14.0 / Aftermath.WOUND_DAYS
	health[party[2]] = 1.0 - 14.0 / Aftermath.WOUND_DAYS
	var fates := {}
	for wizard: Wizard in party:
		fates[wizard] = Fate.WOUNDED
	realm.groups.squad_at = 14
	realm.finish_battle(realm.mission(), Outcome.of(true, fates, health))
	var stated := party.map(func(wizard: Wizard) -> int: return wizard.weeks_to_heal(wizard.recovery))
	check(stated.slice(0, 3) == [1, 2, 2], "they are told how long they need")
	var missed := party.map(func(_wizard: Wizard) -> int: return 0)
	for i in 4:
		realm.threats.clear()
		realm.end_week()
		for who in party.size():
			missed[who] += 0 if party[who].is_fit() else 1
	check(missed == stated, "and miss that many weeks after the one they were hurt in")
	party[1].recovery = 35.0
	check(party[1].weeks_to_heal(35.0) == 4 and "4 weeks" in party[1].describe(), "those who heal faster are told so")


func test_carried_home() -> void:
	var near: int = Atlas.borders[realm.home][0]
	realm.groups.squad_at = near
	var party := realm.groups.party.duplicate()
	realm.finish_battle(realm.mission(), Outcome.of(true, {party[0]: Fate.COMA, party[1]: Fate.UNHURT}, {party[0]: 0.0, party[1]: 1.0}))
	check(party[0] in realm.groups.party and realm.groups.band.carried() == [party[0]] and party[0] not in realm.fit(realm.groups.party), "whoever is in a coma stays with the group, and can't fight")
	check(realm.groups.band.title() == "%s's group" % party[1].title, "which someone else leads")
	realm.threats.clear()
	realm.end_week()
	check(party[0].recovery == Aftermath.COMA_DAYS, "nobody gets better on the road")
	realm.save("user://carried.save")
	var again := Realm.load_from("user://carried.save")
	DirAccess.remove_absolute("user://carried.save")
	check(again.groups.band.carried().size() == 1, "saved games remember who is being carried")
	check(realm.groups.march(realm.home) and party[0] not in realm.groups.party and party[0] in realm.groups.at_college() and party[1] in realm.groups.party, "at the college they are put to bed")
	realm.threats.clear()
	realm.end_week()
	check(party[0].recovery < Aftermath.COMA_DAYS, "and begin to recover")


func test_nobody_to_carry() -> void:
	realm.groups.squad_at = 14
	var party := realm.groups.party.duplicate()
	var fates := {}
	var health := {}
	for wizard: Wizard in party:
		fates[wizard] = Fate.COMA
		health[wizard] = 0.0
	realm.finish_battle(realm.mission(), Outcome.of(true, fates.duplicate(), health.duplicate()))
	check(realm.groups.band.awake().size() == 1 and realm.groups.band.carried().size() == party.size() - 1, "after a victory someone comes round to carry the rest")
	realm = Realm.create(1)
	realm.groups.squad_at = 14
	party = realm.groups.party.duplicate()
	fates.clear()
	for wizard: Wizard in party:
		fates[wizard] = Fate.COMA
		health[wizard] = 0.0
	realm.finish_battle(realm.mission(), Outcome.of(false, fates, health))
	check(realm.groups.band == null and not party.any(func(wizard: Wizard) -> bool: return wizard in realm.wizards), "after a defeat the enemy has them all")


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
	check(Abilities.ALL["firebolt"]["damage"] == 40, "and nobody else's fire has changed")
	var younger := Wizard.create("magus", Wizard.NAMES["magus"].size() + 1)
	check(younger.title == "Ruy the Younger" and younger.made != ruy.made, "a namesake is someone else")


func test_belongings() -> void:
	var who := realm.wizards[0]
	who.worn.clear()
	var before := who.movement()
	realm.college.store.assign(["riding_boots", "mail_shirt", "cordial", "cordial"])
	check(not realm.college.give(who, "riding_boots", "body"), "boots don't go on the body")
	check(realm.college.give(who, "riding_boots", "boots") and who.movement() > before, "boots make their wearer faster")
	check(realm.college.give(who, "mail_shirt", "body") and who.armour() == 9, "and mail protects")
	check(realm.college.give(who, "cordial", "belt_1") and realm.college.give(who, "cordial", "belt_2") and realm.college.store.is_empty(), "there is room for two draughts")
	check(not realm.college.give(who, "riding_boots", "boots"), "nothing can be worn twice")
	realm.college.take_back(who, "body")
	check(who.armour() == 0 and Array(realm.college.store) == ["mail_shirt"], "and what is taken off goes back")
	realm.groups.squad_at = Atlas.borders[realm.home][0]
	check(not realm.college.give(who, "mail_shirt", "body") and "mail_shirt" in realm.college.store, "nothing in the stores reaches those who are away")
	realm.college.take_back(who, "boots")
	check("boots" in who.worn, "and they can't hand anything in")
	realm.groups.squad_at = realm.home
	realm.riches = 60
	check(realm.college.buy("buff_coat") and realm.riches == 10 and "buff_coat" in realm.college.store, "goods cost riches")
	check(not realm.college.buy("mail_shirt") and not realm.college.buy("tyrfing"), "which run out, and artefacts aren't for sale")
	realm.riches = 1000
	check(not Items.crafts().any(realm.college.buy) and realm.riches == 1000, "nor is anything magical")
	check(Items.goods().all(realm.college.buy), "but every ordinary thing is")
	for id: String in Items.KINDS:
		check(not Items.describe(id).is_empty() or "drink" in Items.of(id), "%s says what it does" % id)
		for what: String in Items.of(id).get("boons", {}):
			check(what in Growth.ATTRIBUTES or what in Growth.BOONS or what == "spells", "%s does something the rules know" % id)
	for id: String in Items.artefacts():
		var costs: bool = Array(Items.of(id)["boons"].values()).any(func(much: Variant) -> bool: return not much is Dictionary and much < 0)
		check(costs, "%s has its price" % Items.of(id)["name"])


func test_learning() -> void:
	var who := Wizard.create("magus", 1)
	check(who.learn(59) == 0 and who.learn(1) == 1 and who.level == 2, "sixty points make a second level")
	check(who.learn(179) == 0 and who.learn(1) == 1, "and three times as many more a third")
	check(range(1, Growth.EXPERIENCE.size()).all(func(i: int) -> bool: return Growth.EXPERIENCE[i] > Growth.EXPERIENCE[i - 1]) and Growth.EXPERIENCE.size() == Growth.HIGHEST_LEVEL - 1, "each level takes longer than the last")
	who = Wizard.create("magus", 1)
	who.learn(60)
	check(who.points == 1 and who.picks == 1, "with an attribute to raise and a talent to choose")
	var before := who.max_hp()
	who.raise("vigour")
	check(who.max_hp() == before + Growth.HEALTH_PER_VIGOUR and who.points == 0, "vigour is health")
	who.raise("vigour")
	check(who.max_hp() == before + Growth.HEALTH_PER_VIGOUR, "but only as many points as there are")
	who.take_talent("light_feet")
	check(who.talents == ["light_feet"] and who.picks == 0, "a talent can be chosen")
	check(who.learn(100000) == Growth.HIGHEST_LEVEL - 2 and who.level == Growth.HIGHEST_LEVEL, "there is a last level")
	# A lair teaches everyone who comes home, and has something to find.
	for i in realm.hundreds.size():
		if realm.creature_at(i) == "troll":
			realm.groups.squad_at = i
	var party := realm.groups.party.duplicate()
	var fates := {party[0]: Fate.UNHURT, party[1]: Fate.DEAD, party[2]: Fate.UNHURT}
	var lost: String = party[1].worn.values()[0]
	realm.finish_battle(realm.mission(), Outcome.of(true, fates, {}, 30.0, {party[0]: 9.0}))
	check(party[0].experience > party[2].experience and party[2].experience > 0 or party[0].level > party[2].level, "deeds count")
	check(party[1].battles == 0, "the dead learn nothing")
	check("troll_heart" in realm.college.store and Array(realm.college.found) == ["troll_heart"], "a troll's lair hides its heart")
	check(lost in realm.college.store, "and the belongings of the dead come home")


func test_some_spells_need_a_level() -> void:
	var wizard := Wizard.create("magus", 0)
	wizard.know_everything()
	check("raise_spirit" not in wizard.spells and wizard.later_spells() == ["raise_spirit"], "raising a spirit is beyond a beginner")
	wizard.level = 1
	wizard.spells.clear()
	Reports.praise(realm, wizard)
	check("raise a spirit" not in realm.events[-1]["text"], "so nobody mentions it")
	wizard.know_everything()
	wizard.level = 5
	check(wizard.unknown_spells().is_empty(), "and at level 5")
	wizard.level = 6
	check(wizard.unknown_spells() == ["raise_spirit"] and wizard.later_spells().is_empty(), "but not at level 6")
	Reports.praise(realm, wizard)
	check("raise a spirit" in realm.events[-1]["text"], "and the register says so")


func test_talents_wait() -> void:
	var who := Wizard.create("magus", 1)
	who.learn(60)
	check("dread" not in Talents.ahead_of(who) and "white_heat" in Talents.ahead_of(who), "schools keep their talents")
	check(Talents.open_to(who) == ["hardy", "unshaken", "light_feet", "keen_eye", "duellist"], "the first talent is a plain one")
	who.take_talent("white_heat")
	check(who.talents.is_empty() and who.picks == 1 and "Fireball" in Talents.why_not(who, "white_heat"), "nobody improves a spell they don't know")
	who.learn_spell("fireball")
	check(Talents.why_not(who, "white_heat") == "from level 3", "or one they have only just learned")
	const PATH := "user://test_talents.realm"
	realm.wizards[0] = who
	realm.save(PATH)
	check(Talents.why_not(Realm.load_from(PATH).wizards[0], "white_heat") == "from level 3", "even after the game is saved")
	DirAccess.remove_absolute(PATH)
	who.learn(180)
	check("white_heat" in Talents.open_to(who), "but they can at the next level")
	who.learn_spell("wall_of_flame")
	check("white_heat" in Talents.open_to(who), "and learning another spell doesn't take that away")
	check("steady_hand" not in Talents.open_to(who) and "deep_well" not in Talents.open_to(who), "the best wait longer")
	who.learn(300)
	check("steady_hand" in Talents.open_to(who) and Talents.why_not(who, "quick_match") == "from level 6", "some until level 4")
	who.learn(420 + 560)
	check("deep_well" in Talents.open_to(who) and "quick_match" in Talents.open_to(who), "and some until level 6")
	who.take_talent("quick_match")
	check(who.ability("fireball")["cooldown"] == Abilities.ALL["fireball"]["cooldown"] - 1, "a talent changes a spell")
	who.learned_at.clear()
	check("white_heat" in Talents.open_to(who), "spells from older games count as learned long ago")


func test_first_talents_help_in_every_battle() -> void:
	var plain := Wizard.create("druid", 1)
	var with := func(id: String) -> Wizard:
		var who := Wizard.create("druid", 1)
		who.learn(60)
		who.take_talent(id)
		return who
	check(with.call("light_feet").movement() == plain.movement() + 2.0, "light feet go further, even with nobody to walk away from")
	check(with.call("unshaken").max_energy() == plain.max_energy() + 2.0, "the unshaken have more energy, even with nothing to fear")
	var keen: Dictionary = with.call("keen_eye").ability("staff_bolt")
	var usual := plain.ability("staff_bolt")
	var gain := func(showing: float) -> float: return Abilities.hit_chance(keen, 10.0, showing) - Abilities.hit_chance(usual, 10.0, showing)
	check(gain.call(1.0) > 0.0 and gain.call(0.5) > gain.call(1.0), "a keen eye aims better, most of all at someone in cover")
	check(Abilities.hit_chance(keen, 10.0, 0.0) == 0.0, "but not through a wall")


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
	var party := realm.groups.party.duplicate()
	for wizard: Wizard in party.slice(0, 3):
		wizard.experience = 59
	party[2].level = 3
	party[2].experience = 299
	realm.finish_battle(realm.mission(), Outcome.of(true, {party[0]: Fate.UNHURT, party[1]: Fate.DEAD, party[2]: Fate.UNHURT}, {}, 1.0))
	var told := realm.events.filter(func(event: Dictionary) -> bool: return event["about"] == "risen")
	check(told.map(func(event: Dictionary) -> String: return event["subject"]) == [party[0].title, party[2].title], "whoever comes home with another level is in the reports, and the dead aren't")
	check(realm.unread == told.size() and "attribute" in told[0]["text"] and "talent" in told[0]["text"] and "spell" in told[0]["text"], "with what they can do about it")
	check("attribute" in told[1]["text"] and "spell" in told[1]["text"] and "talent" not in told[1]["text"], "and after that a spell comes when a talent doesn't")
	var view: Node = load("res://scenes/realm.tscn").instantiate()
	Realm.current = realm
	tree.root.add_child(view)
	await tree.process_frame
	view.show_events()
	var links: Array = view.events_page._list.get_children().filter(func(child: Node) -> bool: return child is Button)
	check(links.size() == 2, "each has a way to their page")
	links[0].pressed.emit()
	check(view.sheet.visible and not view.events_page.visible and view.sheet.who == party[2], "which opens at them")
	view.queue_free()
	await tree.process_frame
	Realm.current = null


func test_studying() -> void:
	var who := realm.groups.party[0]
	check(who.class_id == "magus" and who.abilities() == ["strike", "firebolt"], "a beginner knows only the standard attacks")
	check(not realm.college.should_study(who) and "level 2" in realm.college.why_not_study(who), "and has no room for a spell")
	who.learn(60)
	check(who.room() == 1 and realm.college.should_study(who), "there is room for one at level 2")
	realm.groups.squad_at = Atlas.borders[realm.home][0]
	realm.college.study(who, "fireball")
	check(who.studying == "", "nobody studies on the road")
	realm.groups.squad_at = realm.home
	realm.college.study(who, "mend")
	check(who.studying == "", "or learns another school's spells")
	realm.college.study(who, "fireball")
	check(realm.college.is_studying(who) and who not in realm.groups.party, "at the college they leave their group for their books")
	realm.groups.muster()
	check(who not in realm.groups.party, "and aren't disturbed")
	var week := func() -> void:
		realm.threats.clear()
		realm.end_week()
	week.call()
	realm.groups.swap(who)
	check(who in realm.groups.party and not realm.college.is_studying(who), "unless they are called away")
	week.call()
	check(who.weeks_to_learn("fireball") == 2, "which costs them time but not what they've learned")
	realm.groups.swap(who)
	week.call()
	check(who.spells.is_empty(), "two weeks aren't enough")
	week.call()
	check(who.spells == ["fireball"] and who.abilities() == ["strike", "firebolt", "fireball"] and who.studying == "", "three are")
	check("level 4" in realm.college.why_not_study(who), "the next has to wait for level 4")
	who.learn_spell("wall_of_flame")
	check(who.memorised == ["fireball"], "a second spell doesn't fit yet")
	who.memorise("wall_of_flame")
	check(who.memorised == ["fireball"], "until the first makes way")
	who.memorise("fireball")
	who.memorise("wall_of_flame")
	check(who.abilities() == ["strike", "firebolt", "wall_of_flame"], "which it can")
	who.learn(180)
	check(who.memorised.size() == 1, "level 3 makes no more room")
	who.learn(300)
	check(who.level == 4 and who.memorised.size() == 2, "but level 4 does")
	who.learn(100000)
	check(who.room() == 4, "nobody holds more than five, with their standard attack")
	check(realm.chosen.all(func(foe: Chosen) -> bool: return foe.abilities().size() > 2), "the Foe's chosen know all of theirs")
	const PATH := "user://test_study.realm"
	realm.wizards[1].learn(60)
	realm.college.study(realm.wizards[1], "swamp")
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


## A Druid has more to learn than anyone can have ready, and so has to choose in the end.
func test_spells_are_spread_out() -> void:
	for id: String in Beings.CLASSES:
		var who := Wizard.create(id, 1)
		var came := {}
		for level in range(1, Growth.HIGHEST_LEVEL + 1):
			who.level = level
			while who.has_room_to_learn() and not who.unknown_spells().is_empty():
				who.learn_spell(who.unknown_spells()[0])
				came[level] = came.get(level, 0) + 1
		check(came.keys().all(func(level: int) -> bool: return level in Growth.SPELL_LEVELS and came[level] == 1), "a %s learns one at a time" % id)
		check(came.keys().slice(0, 3) == [2, 4, 6], "with no gap on the way to raising a spirit")
	var risen := Wizard.create("druid", 1)
	var talents := {}
	while risen.level < Growth.HIGHEST_LEVEL:
		var before := risen.picks
		risen.learn(risen.next_level())
		if risen.picks > before:
			talents[risen.level] = risen.picks - before
	check(talents == {2: 1, 3: 1, 5: 1, 7: 1, 9: 1}, "a talent comes with the first, and then at each level between")
	var druid := realm.wizards.filter(func(wizard: Wizard) -> bool: return wizard.class_id == "druid")[0] as Wizard
	druid.level = 8
	for id: String in druid.unknown_spells().slice(0, 4):
		druid.learn_spell(id)
	check(druid.unknown_spells().size() == 1 and realm.college.why_not_study(druid) == "" and not realm.college.should_study(druid), "at level 8 they can learn the last as well")
	druid.learn_spell(druid.unknown_spells()[0])
	check(druid.spells.size() == 5 and druid.memorised.size() == 4, "but can't have them all ready")


func test_studying_in_bed() -> void:
	var who := realm.groups.party[0]
	who.learn(60)
	who.recovery = 20.0
	check(realm.college.should_study(who), "the wounded can study")
	realm.college.study(who, "fireball")
	var week := func() -> void:
		realm.threats.clear()
		realm.end_week()
	week.call()
	check(who.weeks_to_learn("fireball") == 2 and who.recovery > 0.0 and who.recovery < 20.0, "and heal while they do")
	who.recovery = 13.0
	who.note = Wizard.COMA
	check(not realm.college.is_studying(who) and not realm.college.should_study(who) and realm.college.why_not_study(who) != "", "but not after a coma")
	week.call()
	check(who.weeks_to_learn("fireball") == 2, "when they only rest")
	week.call()
	check(who.is_fit() and realm.college.is_studying(who), "until they are well, and go back to their books")
	week.call()
	check(who.weeks_to_learn("fireball") == 1, "where they left off")


func test_crafting() -> void:
	var who := realm.groups.party[0]
	var week := func() -> void:
		realm.threats.clear()
		realm.end_week()
	for id in Items.crafts():
		var item := Items.of(id)
		check(item["weeks"] >= 1 and item["level"] >= 1 and item["price"] > 0 and "artefact" not in item, "%s takes time, skill and materials" % item["name"])
	check(Items.of("healing_draught")["weeks"] == 1 and Items.of("healing_draught")["level"] == 1, "a beginner can make a simple potion in a week")
	realm.riches = 1000
	check(not realm.college.craft(who, "runed_sword") and "level 5" in realm.college.why_not_make(who, "runed_sword") and realm.riches == 1000, "but not a powerful sword")
	check(not realm.college.craft(who, "longsword") and not realm.college.craft(who, "tyrfing"), "and nobody makes ordinary things or artefacts")
	realm.groups.squad_at = Atlas.borders[realm.home][0]
	check(not realm.college.craft(who, "cordial"), "nothing is made on the road")
	realm.groups.squad_at = realm.home
	who.recovery = 5.0
	check(not realm.college.craft(who, "cordial"), "or in bed")
	who.recovery = 0.0
	realm.riches = 29
	check(not realm.college.craft(who, "cordial"), "or without materials")
	realm.riches = 30
	realm.college.store.clear()
	check(realm.college.craft(who, "cordial") and realm.riches == 0 and realm.college.is_crafting(who) and who not in realm.groups.party, "they pay for the materials and leave their group")
	check(not realm.college.craft(who, "cordial"), "once")
	realm.groups.muster()
	check(who not in realm.groups.party, "and aren't disturbed")
	week.call()
	check(Array(realm.college.store) == ["cordial"] and not who.has_work() and who.crafted.is_empty(), "a week later it is in the stores")
	check(realm.news.has("%s and the apothecary have made a cordial" % who.title), "and the college hears of it")
	who.learn(60 + 180 + 300 + 420)
	realm.riches = 1000
	check(who.level == 5 and realm.college.craft(who, "runed_sword") and realm.riches == 800, "at level 5 they can make the sword")
	week.call()
	realm.groups.swap(who)
	check(who in realm.groups.party and not realm.college.is_crafting(who), "and can be called away from it")
	week.call()
	check(who.weeks_to_craft("runed_sword") == 4, "when nothing gets done")
	realm.groups.swap(who)
	realm.college.study(who, "fireball")
	check(who.studying == "" and realm.college.is_crafting(who) and "runed sword" in realm.college.why_not_study(who), "nobody studies while they are making something")
	realm.groups.swap(who)
	var riches := realm.riches
	realm.college.study(who, "fireball")
	check(realm.college.is_studying(who) and not realm.college.is_crafting(who), "but once called away from it they can study instead")
	check(realm.riches == riches + 200, "and the college gets back what the materials cost")
	week.call()
	check(who.weeks_to_learn("fireball") == 2 and who.weeks_to_craft("runed_sword") == 4, "but do one thing at a time")
	var before := realm.riches
	check(not realm.college.craft(who, "runed_sword") and not realm.college.craft(who, "cordial") and realm.riches == before and realm.college.is_studying(who), "nor makes anything while they study")
	check("Fireball" in realm.college.why_not_craft(who), "and the player is told why")
	realm.groups.swap(who)
	check(realm.college.craft(who, "runed_sword") and realm.riches == before - 200 and who.studying == "", "once called away from their books they can buy the materials again and go back to it")
	const PATH := "user://test_craft.realm"
	realm.save(PATH)
	var again := Realm.load_from(PATH)
	DirAccess.remove_absolute(PATH)
	check(again.wizards[0].crafting == "runed_sword" and again.wizards[0].weeks_to_craft("runed_sword") == 4, "which is saved")
	for i in 3:
		week.call()
	check("runed_sword" not in realm.college.store, "it takes five weeks in all")
	who.recovery = 6.0
	week.call()
	check("runed_sword" not in realm.college.store and who.is_fit(), "not counting any in bed")
	week.call()
	check("runed_sword" in realm.college.store, "and then it is done")


func test_changing_what_they_make() -> void:
	var who := realm.groups.party[0]
	who.learn(60 + 180)
	realm.riches = 100
	check(realm.college.craft(who, "silver_ring") and realm.riches == 40, "a ring is paid for")
	check(realm.college.craft(who, "cordial") and realm.riches == 70, "and paid back when they change to a cordial")
	check(realm.college.craft(who, "silver_knife") and realm.riches == 20, "which helps to pay for something dearer")
	realm.riches = 0
	who.crafting = "silver_ring"
	check(not realm.college.craft(who, "silver_knife") and who.crafting == "silver_ring" and realm.riches == 0, "but if it isn't enough they stay at what they were making")
	realm.college.work(who)
	check(realm.college.craft(who, "cordial") and realm.riches == 30 and who.weeks_to_craft("silver_ring") == 1, "the weeks they have spent aren't lost")
	realm.riches = 30
	check(realm.college.craft(who, "silver_ring") and realm.riches == 0, "when they go back to it, they pay for the materials again")
	realm.groups.swap(who)
	realm.groups.swap(who)
	check(realm.college.is_crafting(who) and realm.riches == 0 and who.weeks_to_craft("silver_ring") == 1, "but not if they were only called away")
	realm.college.work(who)
	check("silver_ring" in realm.college.store and who.crafting == "", "and it is finished in the week that was left")


func test_the_workshop_page() -> void:
	var who := realm.groups.party[0]
	var sheet := CharacterSheet.new()
	tree.root.add_child(sheet)
	# Before the first frame of all, nothing in the tree is ready.
	await tree.process_frame
	sheet.open(realm.wizards, who, realm)
	sheet._workshop.pressed.emit()
	var squares: Array = sheet._store.get_children()
	check(squares.map(func(square: ItemSlot) -> String: return square.id) == Items.crafts(), "the workshop offers what is magical")
	squares[Items.crafts().find("cordial")].pressed.emit()
	var words: String = sheet._item.text
	check(who.crafting == "cordial" and "apothecary" in words, "a click sets them to work")
	check("30 riches" in words, "and the page says what comes back if they change")
	who.learn(60)
	sheet.refresh()
	var learn := sheet._spells.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.text == "Learn")
	check(not learn.is_empty() and learn.all(func(button: Button) -> bool: return button.disabled), "and until it's done they can't learn a spell")
	sheet._shop.pressed.emit()
	check(sheet._store.get_children().map(func(square: ItemSlot) -> String: return square.id) == Items.goods(), "and the shop still has ordinary goods")
	sheet._shop.pressed.emit()
	check(sheet._store.get_child_count() == realm.college.store.size(), "and the same button goes back to the stores")
	sheet.queue_free()
	await tree.process_frame


func _mouse(screen: Viewport, event: InputEventMouse, at: Vector2) -> void:
	event.position = at
	event.global_position = at
	screen.push_input(event, true)


func _button(screen: Viewport, at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	event.pressed = down
	_mouse(screen, event, at)


## Presses the button at `from` and lets go of it at `to`, as a player would.
func _drag(screen: Viewport, from: Vector2, to: Vector2) -> void:
	_mouse(screen, InputEventMouseMotion.new(), from)
	_button(screen, from, true)
	for i in 5:
		var event := InputEventMouseMotion.new()
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
		event.relative = (to - from) / 4.0
		_mouse(screen, event, from.lerp(to, i / 4.0))
	_button(screen, to, false)
	await tree.process_frame


## Where the squares of a sheet are on the screen, by what is in those from the
## stores and by the names of the others.
func _squares(sheet: CharacterSheet) -> Dictionary:
	var at := {}
	for square: ItemSlot in sheet.find_children("*", "ItemSlot", true, false):
		at[square.slot if square.slot else square.id] = square.get_global_rect().get_center()
	return at


func test_dressing_with_the_mouse() -> void:
	var who := realm.groups.party[0]
	var screen := SubViewport.new()
	screen.size = Vector2i(1600, 900)
	tree.root.add_child(screen)
	var sheet := CharacterSheet.new()
	screen.add_child(sheet)
	await tree.process_frame
	sheet.open(realm.wizards, who, realm)
	await tree.process_frame
	var at := _squares(sheet)
	var spots := {
		"its own square": at["offhand"],
		"another square": at["boots"],
		"the portrait": (at["weapon"] + at["offhand"]) / 2.0,
		"a gap between squares": at["offhand"] + Vector2(0, 46),
	}
	for spot: String in spots:
		who.worn.clear()
		realm.college.store.assign(["cordial", "buckler"])
		sheet.open(realm.wizards, who, realm)
		await tree.process_frame
		await _drag(screen, _squares(sheet)["buckler"], spots[spot])
		check(who.worn == {"offhand": "buckler"} and realm.college.store == ["cordial"], "a buckler dropped on %s goes in the off hand" % spot)
	await _drag(screen, spots["its own square"], spots["another square"])
	check(who.worn == {"offhand": "buckler"}, "what is worn stays put if it's dropped where it doesn't fit")
	await tree.process_frame
	var cordial: Vector2 = _squares(sheet)["cordial"]
	_button(screen, cordial, true)
	_button(screen, cordial, false)
	check(who.worn.get("belt_1") == "cordial", "and a click still puts something on")
	screen.queue_free()
	await tree.process_frame


func test_everyone_has_a_picture_behind_them() -> void:
	for id: String in Wizard.NAMES:
		for i in Wizard.NAMES[id].size() + 1:
			var who := Wizard.create(id, i)
			check(ResourceLoader.exists(Vignette.picture_of(who)), "%s has a picture" % who.title)


func test_the_register_lists_everyone_by_group() -> void:
	var sheet := CharacterSheet.new()
	tree.root.add_child(sheet)
	await tree.process_frame
	var mixed := realm.wizards.duplicate()
	mixed.reverse()
	sheet.open(mixed, realm.wizards[0], realm)
	var groups := sheet._groups_among(realm.wizards)
	check(groups[0]["title"] == realm.groups.band.title() and groups[0]["wizards"] == realm.groups.band.wizards, "the chosen group comes first")
	check(sheet.wizards.size() == realm.wizards.size() and sheet.wizards.slice(0, realm.groups.party.size()) == realm.groups.party, "the arrow keys go through them in the order they are listed")
	check(sheet._names.get_child_count() == realm.wizards.size() + groups.size() and sheet._roster.visible, "each has a button under the name of their group")
	sheet.open([realm.wizards[0]] as Array[Wizard], realm.wizards[0])
	check(not sheet._roster.visible, "there is no list for one wizard")
	sheet.queue_free()
	await tree.process_frame

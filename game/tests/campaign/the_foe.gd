extends CampaignTest
## The Foe's five chosen, and what is heard of them.


func test_the_chosen() -> void:
	check(realm.chosen.size() == 5 and ChosenPlans.living(realm).size() == 5, "the Foe has five of them")
	check(realm.chosen.map(func(who: Chosen) -> String: return who.class_id).all(func(id: String) -> bool: return id in Wizard.NAMES), "one for each school")
	check(realm.threats.any(func(threat: Dictionary) -> bool: return ChosenPlans.leader_against(realm, threat["at"]) != null), "one leads its first attack")
	var led: Dictionary = realm.threats.filter(func(threat: Dictionary) -> bool: return ChosenPlans.leader_against(realm, threat["at"]) != null)[0]
	var chance := Attacks.chance_to_fall(realm, led["at"], FOE)
	var leader := ChosenPlans.leader_against(realm, led["at"])
	check(ChosenPlans.is_seen(realm, leader), "which everyone hears of")
	leader.errand = Chosen.Errand.HIDE
	check(chance > Attacks.chance_to_fall(realm, led["at"], FOE), "and is worth something")
	# A group near Blackwold brings them home.
	realm.groups.squad_at = Atlas.castle_of(8) + 2
	for i in 72:
		realm.hundreds[i].holder = FOE if Atlas.county_of(i) == 8 and i != realm.groups.squad_at else NOBODY
	realm.hundreds[realm.home].holder = YOU
	ChosenPlans.plan(realm)
	check(ChosenPlans.guarding(realm, Atlas.castle_of(8)).size() == ChosenPlans.TOGETHER, "three hurry home to guard the palace")
	realm.groups.squad_at = Atlas.castle_of(8)
	var about := realm.mission()
	check(about.chosen.size() == 3 and about.count == realm.garrison(realm.groups.squad_at) + 3 and about.initiates == 1.0, "and are there to meet you")
	var with := realm.odds(realm.mission())
	for who in realm.chosen:
		who.hide()
	check(realm.odds(realm.mission()) > with, "which makes it harder")
	# Left alone, some of them go to work elsewhere.
	realm = Realm.create(3)
	var worked := false
	var raised := false
	for week in 30:
		realm.threats = realm.threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != realm.groups.squad_at)
		realm.questions.clear()
		var working := realm.chosen.filter(func(who: Chosen) -> bool: return who.errand == Chosen.Errand.WORK)
		worked = worked or not working.is_empty()
		check(working.size() <= ChosenPlans.WORKERS, "never too many at once")
		raised = raised or realm.threats.any(func(threat: Dictionary) -> bool:
			return threat["by"] == FOE and not Array(Atlas.borders[threat["at"]]).any(func(near: int) -> bool: return realm.holder(near) == FOE))
		realm.end_week()
	check(worked and raised, "and raise hundreds far from the Foe's land")
	# Only a report gives them away far from home.
	realm = Realm.create(1, true)
	var hidden := realm.chosen[2]
	hidden.go(Chosen.Errand.WORK, 60)
	check(not ChosenPlans.is_seen(realm, hidden), "nobody sees them at work far away")
	hidden.sighted = 60
	check(ChosenPlans.is_seen(realm, hidden), "until a report places them")
	hidden.go(Chosen.Errand.WORK, 66)
	check(not ChosenPlans.is_seen(realm, hidden), "and that's no use once they move")


func test_hunting() -> void:
	var who := realm.chosen[1]
	realm.groups.squad_at = 13
	realm.counties[2].corruption = 30.0
	who.go(Chosen.Errand.WORK, 13)
	check(realm.groups.can_hunt() and ChosenPlans.quarry(realm, realm.groups.squad_at) == who, "one who is found can be hunted")
	var about := realm.mission(true)
	check(about.chosen == [who] and about.count == ChosenPlans.ESCORT + 1 and about.enemy == FOE and about.creature == "", "with a few of the Foe's people round them")
	var before := realm.holder(13)
	realm.finish_battle(about, Outcome.of(true, {}, {}, 0.0, {}, {who: Outcome.Parting.of(false, 0.2)}))
	check(realm.holder(13) == before, "the hundred doesn't change hands")
	check(realm.counties[2].corruption < 30.0 and who.at == -1 and not who.is_fit(), "but it is cleaner, and they are gone to lick their wounds")
	who.go(Chosen.Errand.WORK, 13)
	realm.groups.squad_at = 13
	var level := who.level
	realm.finish_battle(realm.mission(true), Outcome.of(false, {}, {}, 0.0, {}, {who: Outcome.Parting.of(false, 1.0)}))
	check(who.level == level + 1 and who.errand == Chosen.Errand.WORK, "if they win they learn from it, and go on")


func test_the_road() -> void:
	# Week by week, nobody gets further than they could walk.
	for game in 3:
		realm = Realm.create(40 + game)
		var walked := 0
		for week in 40:
			realm.threats = realm.threats.filter(func(threat: Dictionary) -> bool: return threat["at"] not in [realm.groups.squad_at, realm.home])
			realm.questions.clear()
			var were := realm.chosen.map(func(who: Chosen) -> int: return who.at)
			realm.end_week()
			for i in 5:
				var who := realm.chosen[i]
				if were[i] < 0 or who.at < 0:
					continue
				var gone: int = realm.far_from([were[i]])[who.at]
				walked += gone
				if gone > ChosenPlans.STEPS:
					check(false, "%s went %d hundreds in a week" % [who.title, gone])
				if who.errand == Chosen.Errand.LEAD:
					check(who.at == who.goal() and realm.is_threatened(who.at), "whoever leads an attack is there for it")
		check(walked > 20, "but they do get about, %d hundreds" % walked)
	# On the road they do no harm, and can be caught.
	realm = Realm.create(1)
	var who := realm.chosen[1]
	who.go(Chosen.Errand.WORK, 13, 40)
	var before := realm.counties[2].corruption
	ChosenPlans.work(realm)
	check(who.is_travelling() and realm.counties[2].corruption == before, "nobody corrupts a county by passing through")
	realm.groups.squad_at = 13
	check(realm.groups.can_hunt() and ChosenPlans.quarry(realm, realm.groups.squad_at) == who, "a group that meets them can stop them")
	realm.counties[2].corruption = 30.0
	realm.finish_battle(realm.mission(true), Outcome.of(true, {}, {}, 0.0, {}, {who: Outcome.Parting.of(false, 0.2)}))
	check(realm.counties[2].corruption == 30.0 and who.at == -1 and who.refuge == 13, "who beaten, go to ground there")
	# When they are well they set out again from there, round any group.
	who.recovery = 0.0
	realm.groups.squad_at = 13
	ChosenPlans.plan(realm)
	check(who.at >= 0 and who.at != 13 and realm.far_from([13])[who.at] <= ChosenPlans.STEPS + 1, "and come out near it once they are well")


func test_coming_back() -> void:
	for hundred in realm.hundreds:
		if hundred.holder == FOE:
			hundred.holder = NOBODY
	realm.threats.clear()
	for i in 5:
		realm.chosen[i].go(Chosen.Errand.GUARD, [0, 14, 30, 66, 70][i])
		realm.chosen[i].hide()
	var weeks := 0
	while realm.hundreds.all(func(hundred: Hundred) -> bool: return hundred.holder != FOE) and weeks < 20:
		ChosenPlans.plan(realm)
		weeks += 1
	var held := range(72).filter(func(i: int) -> bool: return realm.holder(i) == FOE)
	check(weeks > 1 and held.size() == 1, "with no land left they take time to gather, %d weeks" % weeks)
	check(held.size() == 1 and ChosenPlans.guarding(realm, held[0]).size() == ChosenPlans.TOGETHER, "and then three of them hold one place")


func test_reports() -> void:
	const PATH := "user://test_reports.realm"
	var kinds := {}
	var kept := 0
	var broken := 0
	for game in 3:
		realm = Realm.create(20 + game)
		for i in 25:
			realm.threats = realm.threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != realm.groups.squad_at and threat["at"] != realm.home)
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
			for who in ChosenPlans.living(realm):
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
	ChosenPlans.judge(realm, realm.groups.squad_at, [who], false, {})
	check(who.title == who.known_as() and who.story in realm.events[-1]["text"], "until they have met one")

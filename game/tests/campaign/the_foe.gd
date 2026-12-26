extends CampaignTest
## The Foe's five chosen, and what is heard of them.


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
	realm.send_chosen()
	check(realm.chosen_at(Atlas.castle_of(8)).size() == Realm.TOGETHER, "three hurry home to guard the palace")
	realm.squad_at = Atlas.castle_of(8)
	var about := realm.mission()
	check(about.chosen.size() == 3 and about.count == realm.garrison(realm.squad_at) + 3 and about.initiates == 1.0, "and are there to meet you")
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
	check(about.chosen == [who] and about.count == Realm.ESCORT + 1 and about.enemy == FOE and about.creature == "", "with a few of the Foe's people round them")
	var before := realm.holder(13)
	realm.finish_battle(realm.mission(), Outcome.of(true, {}, {}, 0.0, {}, {who: Outcome.Parting.of(false, 0.2)}))
	check(realm.holder(13) == before and not realm.hunting, "the hundred doesn't change hands")
	check(realm.counties[2].corruption < 30.0 and who.at == -1 and not who.is_fit(), "but it is cleaner, and they are gone to lick their wounds")
	realm._send(who, Chosen.Errand.WORK, 13)
	realm.squad_at = 13
	realm.hunting = true
	var level := who.level
	realm.finish_battle(realm.mission(), Outcome.of(false, {}, {}, 0.0, {}, {who: Outcome.Parting.of(false, 1.0)}))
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

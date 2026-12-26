extends CampaignTest
## Whole campaigns, played at random.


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

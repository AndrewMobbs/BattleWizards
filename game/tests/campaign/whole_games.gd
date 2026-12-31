extends CampaignTest
## Whole campaigns, played at random.

## The games that are on record, how long they are followed, and how often what
## has become of them is written down.
const RECORDED := [1, 7, 23]
const WEEKS := 80
const EVERY := 8


## Whole games, with every battle settled and every question answered at random.
func test_weeks_go_by() -> void:
	for game in 6:
		realm = Realm.create(game)
		var dice := RandomNumberGenerator.new()
		dice.seed = game
		while realm.ending == "" and realm.week < 150:
			var before := realm.week
			_play_a_week(dice)
			if realm.week == before and realm.ending == "":
				check(false, "game %d is stuck in week %d" % [game, before])
				break
			for i in 12:
				var ruler := realm.counties[i].ruler
				if ruler != NOBODY and not Monsters.keeps_county(realm, ruler, i):
					check(false, "%d rules %d without holding it" % [ruler, i])
		check(realm.riches >= 0, "nobody runs into debt")


## The same games must go the same way, however the code is arranged. If a change
## to the rules is meant to alter them, run this again with --record.
func test_campaigns_on_record() -> void:
	var now := {}
	for game: int in RECORDED:
		realm = Realm.create(game)
		var dice := RandomNumberGenerator.new()
		dice.seed = game
		var story := PackedStringArray()
		while realm.ending == "" and realm.week < WEEKS:
			_play_a_week(dice)
			if realm.week % EVERY == 0 or realm.ending:
				story.append(_state())
		now["game %d" % game] = story
	check_record("campaigns", now, "The campaign is played by other rules now. If only the code was meant to change, something went wrong.")


## Everything that a campaign turns on, in a line. The hash covers the rest.
func _state() -> String:
	var holders := range(5).map(func(side: int) -> int: return realm.hundreds.filter(func(hundred: Hundred) -> bool: return hundred.holder == side).size())
	var more := [realm.hundreds.map(func(hundred: Hundred) -> Array: return [hundred.holder, hundred.lawless, snappedf(hundred.order, 0.01), hundred.support.values().map(func(share: float) -> float: return snappedf(share, 0.01))]),
			realm.counties.map(func(county: County) -> Array: return [county.ruler, snappedf(county.corruption, 0.01), snappedf(county.grip, 0.01), county.guard, county.gifts]),
			realm.wizards.map(func(wizard: Wizard) -> Array: return [wizard.title, wizard.level, wizard.experience, wizard.spells, wizard.worn, snappedf(wizard.recovery, 0.01)]),
			realm.chosen.map(func(who: Chosen) -> Array: return [who.at, who.errand, who.dead, who.level]),
			realm.groups.all.map(func(band: Band) -> Array: return [band.at, band.steps]), realm.threats, realm.plots, realm.news, realm.events, realm.chronicle, realm.annals, realm.college.store]
	return "week %d, riches %d, %d wizards, holders %s, %d events, %d deeds, %d in the annals, %s%s" % [realm.week, realm.riches, realm.wizards.size(), holders, realm.events.size(), realm.chronicle.size(), realm.annals.size(), str(more).sha256_text().left(12), ", ended" if realm.ending else ""]


func _play_a_week(dice: RandomNumberGenerator) -> void:
	realm.college.recruit()
	realm.groups.form_band()
	for band in realm.groups.all.duplicate():
		realm.groups.band = band
		if realm.groups.can_change_party():
			realm.groups.muster()
		var near := realm.groups.in_range().keys()
		realm.groups.march(near[dice.randi() % near.size()])
		if realm.groups.can_attack() and dice.randf() < 0.6:
			realm.settle_battle(realm.mission())
	# A group that is driven back may land in another attack.
	while (realm.groups.attacked_band() or realm.groups.must_form_band()) and realm.ending == "":
		if realm.groups.attacked_band():
			realm.groups.band = realm.groups.attacked_band()
			realm.settle_battle(realm.mission())
		else:
			realm.groups.form_band()
	for one in realm.groups.all:
		check(one.wizards.size() <= Groups.MOST_IN_PARTY and (one.at == realm.home or realm.groups.all.all(func(two: Band) -> bool: return one == two or one.at != two.at)), "groups keep their distance")
	while not realm.questions.is_empty():
		check(Questions.text(realm, realm.questions[0]) != "", "the question can be put")
		var answers := Questions.answers(realm, realm.questions[0]).filter(func(answer: Questions.Answer) -> bool: return answer.allowed)
		answers[dice.randi() % answers.size()].act.call()
	realm.end_week()

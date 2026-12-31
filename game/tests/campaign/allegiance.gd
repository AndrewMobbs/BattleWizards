extends CampaignTest
## What people think of each side, and what they do about it.

const AVERELSHIRE := 6
const BLACKWOLD := 8
const OLDMINSTER := 10
const SALTMARCH := 11


func _support(county: int) -> Dictionary:
	return Allegiance.of_county(realm, county)


func _is_whole() -> bool:
	return realm.hundreds.all(func(hundred: Hundred) -> bool:
		return is_equal_approx(hundred.support.values().reduce(func(sum: float, share: float) -> float: return sum + share, 0.0), 100.0) and hundred.support.values().all(func(share: float) -> bool: return share > -0.001))


func test_how_the_land_lies() -> void:
	check(_is_whole(), "everyone has an opinion, and only one")
	check(Allegiance.describe(_support(1)) == "Solidly for the college", "Caer Luan is the college's")
	check("For the college" in Allegiance.describe(_support(0)) and "independence" in Allegiance.describe(_support(0)), "Inishgarve has a movement for independence")
	check("Independent-minded" in Allegiance.describe(_support(2)) and "the college" in Allegiance.describe(_support(2)), "Drummoor leans to the college")
	check(Allegiance.describe(_support(OLDMINSTER)) == "Solidly for the witchfinders" and Allegiance.describe(_support(BLACKWOLD)) == "Solidly for the Foe", "two counties have what they want")
	check("many are for independence" in Allegiance.describe(_support(SALTMARCH)), "and Saltmarch doesn't")
	for county: int in [3, 4, 5, 6, 7, 9]:
		check(Allegiance.strongest(_support(county)) == NOBODY, "the others would rule themselves")


func test_support_is_shared_out() -> void:
	var support := {NOBODY: 50.0, YOU: 20.0, HUNTERS: 30.0, FOE: 0.0}
	Allegiance.sway(support, YOU, 40.0)
	check(support == {NOBODY: 25.0, YOU: 60.0, HUNTERS: 15.0, FOE: 0.0}, "what one gains the others lose: %s" % support)
	Allegiance.sway(support, YOU, -100.0)
	check(support[YOU] == 0.0 and support[NOBODY] + support[HUNTERS] == 100.0 and support[FOE] == 0.0, "and nobody can lose more than they have")
	Allegiance.sway(support, FOE, 500.0)
	check(support[FOE] == 100.0, "or have more than everyone")


func test_oppression_takes_time() -> void:
	realm.rng.seed = 3
	realm.hand_over(AVERELSHIRE, FOE)
	var free: float = _support(AVERELSHIRE)[NOBODY]
	var weeks := func(count: int) -> void:
		for week in count:
			realm.counties[AVERELSHIRE].grip += Allegiance.TIGHTENING
			for i: int in Atlas.hundreds_of(AVERELSHIRE):
				Allegiance.change_minds(realm, i)
	weeks.call(6)
	check(_support(AVERELSHIRE)[NOBODY] > free and "growing" in Allegiance.mood(realm, AVERELSHIRE), "an independent county resists at first")
	weeks.call(70)
	check(_support(AVERELSHIRE)[NOBODY] < 15.0 and _support(AVERELSHIRE)[FOE] > 75.0, "but not for ever")
	check(_is_whole(), "and it all adds up")
	check(Allegiance.unrest(realm, AVERELSHIRE) == 0.0, "nobody is left to rise")


func test_a_failed_rising_makes_it_worse() -> void:
	var free: float = _support(SALTMARCH)[NOBODY]
	var grip := realm.counties[SALTMARCH].grip
	Allegiance.put_down(realm, SALTMARCH)
	check(_support(SALTMARCH)[NOBODY] < free and realm.counties[SALTMARCH].grip > grip, "the movement is weaker, and the grip on it tighter")


func test_raids_give_people_heart() -> void:
	check(Allegiance.unrest(realm, SALTMARCH) == 0.0 and "growing" in Allegiance.mood(realm, SALTMARCH), "Saltmarch isn't ready to rise by itself")
	for i in 3:
		Order.overrun(realm, SALTMARCH * 6 + 1)
	check(Allegiance.unrest(realm, SALTMARCH) > 0.0, "but it is once its rulers have been beaten a few times")


func test_only_the_unhappy_rise() -> void:
	check(Allegiance.unrest(realm, 0) == 0.0 and Allegiance.unrest(realm, OLDMINSTER) == 0.0 and Allegiance.unrest(realm, BLACKWOLD) == 0.0, "nobody rises against whom they want")
	realm.hand_over(AVERELSHIRE, YOU)
	var calm := Allegiance.unrest(realm, AVERELSHIRE)
	check(calm > 0.0, "an unwilling county may")
	for i in 3:
		Order.overrun(realm, Atlas.castle_of(AVERELSHIRE) + 1)
	check(Allegiance.unrest(realm, AVERELSHIRE) > calm, "sooner after fighting there")


func _pass(weeks: int, county: int) -> void:
	for week in weeks:
		if realm.counties[county].settling == 0:
			return
		Allegiance.pass_week(realm)


func test_disorder_and_then_a_choice() -> void:
	for each: Array in [[AVERELSHIRE, NOBODY], [OLDMINSTER, HUNTERS]]:
		realm.hand_over(each[0], YOU)
		realm.answer_rebels(each[0], "free")
		check(range(each[0] * 6 + 1, each[0] * 6 + 6).all(func(i: int) -> bool: return Order.is_lawless(realm, i)), "a rising leaves no law behind it")
		_pass(10, each[0])
		check(realm.counties[each[0]].ruler == each[1], "%s goes to whoever it wants" % Atlas.COUNTIES[each[0]]["name"])
		check(not Order.is_lawless(realm, each[0] * 6 + 1), "and there is order again")
	realm.hand_over(2, FOE)
	set_consent(2, 70.0)
	Allegiance.overthrow(realm, 2)
	_pass(10, 2)
	check(realm.questions.size() == 1 and realm.questions[0]["what"] == "joins", "it may ask for the college")
	Questions.answers(realm, realm.questions[0])[0].act.call()
	check(realm.counties[2].ruler == YOU, "which can accept")


func test_blackwold_needs_somebody_to_rise_for() -> void:
	realm.hand_over(BLACKWOLD, YOU)
	for who in realm.chosen:
		who.hide()
		who.at = -1
	Allegiance.overthrow(realm, BLACKWOLD)
	_pass(10, BLACKWOLD)
	check(realm.counties[BLACKWOLD].ruler != FOE, "without one of the chosen there, nobody rises for the Foe")
	for who in realm.chosen:
		who.dead = true
	check(Allegiance.roots(realm, BLACKWOLD * 6)[FOE] == 0.0, "and once they are dead it is forgotten")


func test_no_thanks_for_mending_what_you_broke() -> void:
	realm.hand_over(AVERELSHIRE, YOU)
	realm.answer_rebels(AVERELSHIRE, "free")
	var before := realm.consent(AVERELSHIRE)
	realm.groups.squad_at = AVERELSHIRE * 6 + 2
	realm.finish_battle(realm.mission(), Outcome.of(true))
	Questions.answers(realm, realm.questions[0])[1].act.call()
	check(is_equal_approx(realm.consent(AVERELSHIRE), before), "nobody thanks the college for ending what it began")


func test_magic_frightens_people() -> void:
	var before: float = _support(AVERELSHIRE)[HUNTERS]
	realm.groups.squad_at = AVERELSHIRE * 6 + 2
	realm.finish_battle(realm.mission(), Outcome.of(true))
	check(_support(AVERELSHIRE)[HUNTERS] > before, "an invasion by the college drives them to the witchfinders")
	before = _support(7)[HUNTERS]
	Attacks.falls_to(realm, 43, FOE)
	check(_support(7)[HUNTERS] > before, "and so does one by the Foe")


func test_spirits_frighten_people() -> void:
	for alarm: float in [0.0, 5.0, 15.0]:
		var at := AVERELSHIRE * 6 + 3
		realm.groups.squad_at = at
		var outcome := Outcome.of(false)
		outcome.alarm = alarm
		var support: Dictionary = realm.hundreds[at].support
		var before: float = support[HUNTERS]
		var next_door: float = realm.hundreds[at + 1].support[HUNTERS]
		realm.finish_battle(realm.mission(), outcome)
		check(is_equal_approx(realm.hundreds[at].support[HUNTERS] - before, alarm), "%d more of those who saw it look to the witchfinders" % alarm)
		check(realm.hundreds[at + 1].support[HUNTERS] == next_door, "and nobody next door does")


func test_witchfinders_stay_where_they_are_wanted() -> void:
	check(Attacks.falls_to(realm, OLDMINSTER * 6, HUNTERS) == HUNTERS and Attacks.falls_to(realm, 0, HUNTERS) == NOBODY, "and free everywhere else")
	realm.hand_over(AVERELSHIRE, FOE)
	var at := AVERELSHIRE * 6 + 2
	check(Attacks.falls_to(realm, at, HUNTERS) == HUNTERS, "a solid following is enough, though more would rule themselves")
	check(Allegiance.strongest(realm.hundreds[at].support) == NOBODY, "as they still would")


func test_people_thank_whoever_rids_them_of_unwanted_magic() -> void:
	for ruler: Faction.Side in [YOU, FOE]:
		realm.hand_over(AVERELSHIRE, ruler)
		var at := AVERELSHIRE * 6 + 2
		var before := realm.hundreds[at].support[HUNTERS] as float
		var next_door := realm.hundreds[at + 1].support[HUNTERS] as float
		Allegiance.deliver(realm, at)
		check(is_equal_approx(realm.hundreds[at].support[HUNTERS] - before, Allegiance.DELIVERANCE), "people are grateful to be free of magic they never wanted")
		check(is_equal_approx(realm.hundreds[at + 1].support[HUNTERS] - next_door, Allegiance.EXAMPLE), "and their neighbours hear of it")
	for county: int in [0, 1, 2, BLACKWOLD]:
		realm.hand_over(county, FOE if county == BLACKWOLD else YOU)
		var before: float = _support(county)[HUNTERS]
		Allegiance.deliver(realm, county * 6 + 1)
		check(is_equal_approx(_support(county)[HUNTERS], before), "nobody in %s is, as they liked it" % Atlas.COUNTIES[county]["name"])
	check(_is_whole(), "and it all adds up")


func test_preaching_wins_no_county() -> void:
	var before: float = _support(AVERELSHIRE)[HUNTERS]
	for sermon in 200:
		for at in realm.hundreds.size():
			if realm.holder(at) == NOBODY:
				Allegiance.preach_at(realm, at)
	check(_support(AVERELSHIRE)[HUNTERS] > before, "people listen, where some always did")
	check(_support(2)[HUNTERS] < _support(AVERELSHIRE)[HUNTERS] / 2.0, "but hardly in Drummoor")
	for county: int in realm.ruled_by(NOBODY):
		check(Allegiance.strongest(_support(county)) == NOBODY, "%s would still rule itself, however long they preach" % Atlas.COUNTIES[county]["name"])
	check(realm.annals.any(func(entry: Dictionary) -> bool: return entry["what"] == "preached"), "and it goes into the annals")
	check(_is_whole(), "and it all adds up")


func test_words_not_numbers() -> void:
	for first in range(25, 101, 5):
		for cause in Allegiance.CAUSES:
			var support := {NOBODY: 0.0, YOU: 0.0, HUNTERS: 0.0, FOE: 0.0}
			support[Allegiance.CAUSES[(Allegiance.CAUSES.find(cause) + 1) % 4]] = 100.0 - first
			support[cause] = float(first)
			var words := Allegiance.describe(support)
			check(words != "" and "%" not in words, "there are words for %s" % support)
	for county in 12:
		for side: Faction.Side in [NOBODY, YOU, FOE, HUNTERS]:
			realm.hand_over(county, side)
			check((Allegiance.mood(realm, county) != "") == (side != NOBODY) and "%" not in Allegiance.mood(realm, county), "and for how they take to a ruler")

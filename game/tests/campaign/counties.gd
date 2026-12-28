extends CampaignTest
## Taking counties, ruling them and losing them.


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
	var trust := realm.consent(6)
	realm.set_free(6)
	check(realm.held_by(NOBODY, 6) == 6 and realm.income() == before, "freeing it gives that up")
	check(realm.consent(6) > trust + 20.0, "for its people's trust")
	# Hundreds without the castle never make a ruler.
	for i in range(1, 6):
		realm.take(Atlas.castle_of(9) + i, YOU)
	check(realm.questions.is_empty(), "five hundreds without the castle are not enough")


func test_willing_hundreds() -> void:
	realm.groups.squad_at = 14
	check(realm.is_willing(14), "Drummoor would have you")
	check(realm.ask_allegiance() and realm.holder(14) == YOU and realm.groups.steps == 0, "so a hundred joins without a fight")
	realm.groups.steps = 1
	realm.groups.squad_at = 38
	check(not realm.ask_allegiance(), "but the lowlands would not")


func test_losing_the_castle() -> void:
	realm.take(Atlas.castle_of(0), NOBODY)
	check(realm.counties[0].ruler == NOBODY and realm.held_by(YOU, 0) == 0, "when a county is freed, all of it is")
	for i in 3:
		realm.take(i, FOE)
	check(realm.counties[0].ruler == FOE and realm.held_by(FOE, 0) == 6, "the Foe takes a county the same way")


func test_rebels() -> void:
	var rule := func(county: int) -> void:
		realm.hand_over(county, YOU)
		set_consent(county, 1.0)
		Allegiance.rise_up(realm, county)
	rule.call(10)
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


func test_endings() -> void:
	realm.take(realm.home, FOE)
	check(realm.ending != "" and not realm.won and not realm.end_week(), "the game is lost with the college")
	realm = Realm.create(1)
	realm.hand_over(8, NOBODY)
	realm.check_ending()
	check(not realm.ending, "losing Blackwold doesn't finish the Foe")
	for who in realm.chosen:
		who.dead = true
	realm.hundreds[60].holder = FOE
	realm.check_ending()
	check(realm.won and realm.holder(60) == NOBODY, "but losing its five wizards does, and what it still holds falls away")


func test_people_turn_against_whoever_kills_them() -> void:
	realm.threats = [{"by": HUNTERS, "at": realm.groups.squad_at}] as Array[Dictionary]
	var county := Atlas.county_of(realm.groups.squad_at)
	var here := realm.counties[county]
	var before := [realm.consent(county), realm.consent(county + 1)]
	var outcome := Outcome.of(true)
	outcome.wronged = {YOU: 2, HUNTERS: 0}
	realm.finish_battle(realm.mission(), outcome)
	check(realm.consent(county) < before[0] and is_equal_approx(realm.consent(county + 1), before[1] - Aftermath.ILL_REPUTE * 2), "the college loses goodwill where it killed them, and some elsewhere")
	check(here.hatred.is_empty(), "nobody else is blamed for it")
	realm.threats = [{"by": HUNTERS, "at": realm.groups.squad_at}] as Array[Dictionary]
	set_consent(county, 50.0)
	var odds := Attacks.chance_to_fall(realm, realm.groups.squad_at, HUNTERS)
	outcome = Outcome.of(true)
	outcome.wronged = {YOU: 0, HUNTERS: 2}
	realm.finish_battle(realm.mission(), outcome)
	check(here.hatred == {HUNTERS: Aftermath.HATED * 2} and realm.consent(county) > 50.0, "and an enemy who did it is hated")
	set_consent(county, 50.0)
	check(Attacks.chance_to_fall(realm, realm.groups.squad_at, HUNTERS) < odds, "so the people resist them")
	for week in 60:
		realm.change_county(Atlas.county_of(realm.groups.squad_at))
	check(here.hatred.is_empty(), "until they forget")

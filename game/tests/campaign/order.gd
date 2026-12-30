extends CampaignTest
## Order in the hundreds, and the bandits who come where it fails.

const THORNWICK := 55
const HARROWDENE := 9


func test_harrowdene_starts_in_disorder() -> void:
	var lawless := range(72).filter(func(i: int) -> bool: return Order.is_lawless(realm, i))
	check(lawless.map(Atlas.name_of) == Atlas.LAWLESS and lawless.all(func(i: int) -> bool: return Atlas.county_of(i) == HARROWDENE), "three hundreds of Harrowdene are lawless, and nowhere else")
	for i: int in Atlas.hundreds_of(HARROWDENE):
		check(realm.hundreds[i].order < 40.0, "the rest are close to it")
	check(realm.garrison(THORNWICK) == 8 and realm.garrison(THORNWICK + 2) == 11, "bandits are fewer than the Reeve's men")
	realm.groups.squad_at = THORNWICK
	check(realm.mission().enemy == Faction.OUTLAWS, "and they are who the squad meets")
	realm.groups.squad_at = THORNWICK + 2
	check(realm.mission().enemy == NOBODY, "but not where there is a Reeve")


func _beat_the_bandits() -> void:
	realm.groups.squad_at = THORNWICK
	realm.finish_battle(realm.mission(), Outcome.of(true))


func test_a_cleared_hundred_can_be_kept() -> void:
	var before := realm.consent(HARROWDENE)
	var next_door := realm.hundreds[THORNWICK + 2].order
	_beat_the_bandits()
	check(realm.holder(THORNWICK) == NOBODY and realm.questions.size() == 1 and not realm.end_week(), "the player has to say who holds it")
	check(not Order.is_lawless(realm, THORNWICK) and realm.hundreds[THORNWICK + 2].order > next_door, "there is order again, and more of it next door")
	check(realm.consent(HARROWDENE) > before, "and people are glad")
	Questions.answers(realm, realm.questions[0])[0].act.call()
	check(realm.holder(THORNWICK) == YOU and realm.questions.is_empty(), "it can be kept")


func test_a_cleared_hundred_can_be_given_back() -> void:
	_beat_the_bandits()
	var before := realm.consent(HARROWDENE)
	Questions.answers(realm, realm.questions[0])[1].act.call()
	check(realm.holder(THORNWICK) == NOBODY and realm.questions.is_empty(), "or given back")
	check(is_equal_approx(realm.consent(HARROWDENE), before + Realm.HANDED_BACK), "for more thanks")


func test_the_last_hundred_brings_the_county() -> void:
	realm.take(Atlas.castle_of(HARROWDENE), YOU)
	realm.take(THORNWICK + 2, YOU)
	_beat_the_bandits()
	Questions.answers(realm, realm.questions[0])[0].act.call()
	check(realm.questions.size() == 1 and realm.questions[0]["what"] == "rule", "keeping a third hundred raises the question of the county")


func test_fighting_for_order_costs_order() -> void:
	var here := 13
	var before := realm.hundreds.map(func(hundred: Hundred) -> float: return hundred.order)
	realm.groups.squad_at = here
	realm.finish_battle(realm.mission(), Outcome.of(true))
	check(realm.hundreds[here].order == before[here] - Order.OVERRUN and realm.hundreds[here + 2].order == before[here + 2] - Order.SHAKEN, "most where the fight was, and some in the rest of the county")
	check(realm.hundreds[0].order == before[0], "and none elsewhere")
	for i in 20:
		Order.overrun(realm, 38)
	check(realm.hundreds[39].order == Order.LAWLESS and not Order.is_lawless(realm, 39), "fighting next door never makes a place lawless")
	check(Order.is_lawless(realm, 38), "but fighting there does")
	check("getting worse" in Order.describe(realm.hundreds[38]), "and it is talked about")
	realm.take(38, HUNTERS)
	check(realm.hundreds[38].order == Order.LAWLESS, "whoever takes it brings some order")


func _take_a_castle(county: int, lord_killed: bool) -> void:
	realm = Realm.create(1)
	realm.groups.squad_at = Atlas.castle_of(county)
	var outcome := Outcome.of(true)
	outcome.lord_killed = lord_killed
	realm.finish_battle(realm.mission(), outcome)


func test_a_dead_lord_is_missed() -> void:
	for each: Array in [[3, YOU, "Jarl"], [6, HUNTERS, "Reeve"]]:
		var county: int = each[0]
		_take_a_castle(county, false)
		check(not realm.annals.any(func(entry: Dictionary) -> bool: return entry["what"] == "lord_killed"), "nobody has died if he got away")
		var order := realm.hundreds[county * 6 + 2].order
		var support := Allegiance.of_county(realm, county)
		_take_a_castle(county, true)
		check(is_equal_approx(realm.hundreds[county * 6 + 2].order, maxf(Order.LAWLESS, order - Aftermath.LEADERLESS)), "there is less order in the county of a dead %s" % each[2])
		check(Allegiance.of_county(realm, county)[each[1]] > support[each[1]] + 5.0, "and more support for %s" % Faction.cause_of(each[1]))
		check("The college's wizards killed the %s of %s at %s" % [each[2], Atlas.COUNTIES[county]["name"], Atlas.name_of(county * 6)] in Annals.of_county(realm, county)[0]["told"], "and it is written down")


func test_lords_keep_to_their_castles() -> void:
	for each: Array in [[18, "Jarl"], [36, "Reeve"], [38, ""], [12, ""], [60, ""]]:
		realm.groups.squad_at = each[0]
		check(realm.mission().lord() == each[1], "'%s' is at %s" % [each[1], Atlas.name_of(each[0])])


func test_order_comes_back() -> void:
	realm.hundreds[1].order = 30.0
	realm.hundreds[38].order = 50.0
	var unruly := realm.hundreds[THORNWICK + 2].order
	Order.pass_week(realm)
	check(realm.hundreds[1].order == 30.0 + Order.HOLDING, "where somebody holds the land")
	check(realm.hundreds[38].order == 50.0 + Order.CASTLE, "more slowly where only the castle keeps the law")
	check(realm.hundreds[THORNWICK + 2].order >= unruly, "and hardly where there are bandits next door")
	for week in 300:
		Order.pass_week(realm)
	check(not range(72).any(func(i: int) -> bool: return Order.is_lawless(realm, i)), "a castle rids its county of them in the end")


func test_the_foe_buys_bandits() -> void:
	var before := Attacks.chance_to_fall(realm, THORNWICK, FOE)
	realm.hundreds[THORNWICK].order = 50.0
	check(Attacks.chance_to_fall(realm, THORNWICK, FOE) < before, "so a lawless hundred falls to it more easily")


func test_order_is_saved() -> void:
	const PATH := "user://test_order.realm"
	_beat_the_bandits()
	realm.hundreds[3].order = 33.0
	realm.save(PATH)
	var again := Realm.load_from(PATH)
	DirAccess.remove_absolute(PATH)
	check(again.hundreds[3].order == 33.0 and again.questions == realm.questions, "with any question about it")


func test_every_level_has_words() -> void:
	for order in 101:
		realm.hundreds[0].order = order
		check(Order.describe(realm.hundreds[0]) != "", "%d has words" % order)
		check("%" not in Order.describe(realm.hundreds[0]), "and no numbers")


func test_good_order_is_not_always_fear() -> void:
	check(Order.describe(realm.hundreds[realm.home]).begins_with("At peace"), "Caer Luan is content with the college")
	check(Order.describe(realm.hundreds[Atlas.castle_of(8)]).begins_with("Firmly held") and Order.describe(realm.hundreds[Atlas.castle_of(10)]).begins_with("Firmly held"), "the Foe and the witchfinders rule by fear")
	realm.hundreds[Atlas.castle_of(10)].holder = YOU
	check(Order.describe(realm.hundreds[Atlas.castle_of(10)]).begins_with("Well kept"), "nobody in Oldminster would love the college for it")

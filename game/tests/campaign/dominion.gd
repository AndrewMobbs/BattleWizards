extends CampaignTest
## What it costs the college to rule too much.

const AVERELSHIRE := 6
const INISHGARVE := 0


## Gives the college so many counties in all, Averelshire among them, with all the
## soldiers that riches can buy.
func _rule(count: int) -> void:
	for county: int in [AVERELSHIRE, 2, 3, 4, 7, 9, 5, 11, 10]:
		if realm.ruled_by(YOU).size() < count:
			realm.hand_over(county, YOU)
	for county: int in realm.ruled_by(YOU):
		realm.counties[county].guard = 3


func test_a_few_counties_trouble_nobody() -> void:
	_rule(Dominion.WELCOME)
	check(Dominion.excess(realm) == 0 and Dominion.share(realm) == 1.0 and Dominion.provoked(realm) == 0, "nothing changes yet")
	check(Dominion.describe(realm) == "" and Dominion.shadow(realm, AVERELSHIRE) == 0.0, "and nobody talks of it")
	check("harder to keep" in Dominion.warning(realm), "but the next one comes with a warning")


func test_each_county_makes_all_harder_to_keep() -> void:
	_rule(Dominion.WELCOME)
	var drift := realm.drift(AVERELSHIRE)
	var at_risk := Attacks.chance_to_fall(realm, AVERELSHIRE * 6 + 2, FOE)
	var said := {}
	for count in range(Dominion.WELCOME + 1, 12):
		_rule(count)
		check(realm.drift(AVERELSHIRE) < drift, "support is lost faster")
		check(Attacks.chance_to_fall(realm, AVERELSHIRE * 6 + 2, FOE) > at_risk, "the same garrison is worth less")
		drift = realm.drift(AVERELSHIRE)
		at_risk = Attacks.chance_to_fall(realm, AVERELSHIRE * 6 + 2, FOE)
		said[Dominion.describe(realm)] = true
	check(said.size() == Dominion.WORDS.size() and "" not in said, "and people say so in stronger and stronger words")
	check(realm.drift(INISHGARVE) < 0.0, "even those who like magic tire of it at last")


func test_the_dark_gets_in_where_the_college_is_not_wanted() -> void:
	_rule(9)
	set_consent(INISHGARVE, 90.0)
	set_consent(AVERELSHIRE, 5.0)
	for week in 10:
		realm.change_county(INISHGARVE)
		realm.change_county(AVERELSHIRE)
	check(realm.counties[INISHGARVE].corruption == 0.0, "nothing takes root among friends")
	check(realm.counties[AVERELSHIRE].corruption > 10.0, "but it does among the unwilling")


func test_people_thank_an_overlord_less() -> void:
	set_consent(AVERELSHIRE, 20.0)
	realm.please(AVERELSHIRE, 10.0)
	var won := realm.consent(AVERELSHIRE) - 20.0
	_rule(9)
	set_consent(AVERELSHIRE, 20.0)
	realm.please(AVERELSHIRE, 10.0)
	check(realm.consent(AVERELSHIRE) - 20.0 < won * 0.6, "a gift goes less far")
	set_consent(AVERELSHIRE, 20.0)
	realm.please(AVERELSHIRE, -10.0)
	check(is_equal_approx(realm.consent(AVERELSHIRE), 10.0), "but a wrong is felt as much as ever")


func test_more_of_them_come() -> void:
	realm.week = Attacks.GRACE
	var attacks := func() -> int:
		realm.threats.clear()
		realm.plots.clear()
		Attacks.plan(realm)
		return realm.threats.size()
	_rule(Dominion.WELCOME)
	var before: int = attacks.call()
	_rule(8)
	check(attacks.call() > before, "the more the college rules, the more attacks there are")

extends CampaignTest
## Attacks on what the college holds, and on it.


func test_the_college_attacked() -> void:
	realm = Realm.create(1, true)
	realm.threats.clear()
	realm.march(Atlas.borders[realm.home][0])
	realm.threats.append({"by": FOE, "at": realm.home})
	check(realm.must_form_band() and not realm.end_week(), "those at home must defend it")
	check(realm.form_band() and realm.must_defend() and realm.attacked_band() == realm.band, "in a group")
	realm.finish_battle(realm.mission(), Outcome.of(true))
	check(not realm.must_form_band() and realm.end_week(), "and then the week can end")
	# Losing everyone leaves no group, and the game goes on.
	realm = Realm.create(1)
	realm.squad_at = 14
	var fates := {}
	for wizard in realm.party:
		fates[wizard] = Fate.DEAD
	realm.finish_battle(realm.mission(), Outcome.of(false, fates, {}))
	check(realm.bands.is_empty() and realm.band == null and realm.party.is_empty() and realm.in_range().is_empty(), "a group can be lost")
	check(not realm.can_attack() and not realm.must_defend() and realm.end_week(), "and time goes on")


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


func test_attacks() -> void:
	realm.threats = [{"by": FOE, "at": realm.squad_at}] as Array[Dictionary]
	check(realm.must_defend() and not realm.end_week(), "the squad must meet an attack on its hundred")
	check(realm.mission().defending and realm.mission().enemy == FOE, "in a battle against the attackers")
	var fates := {}
	realm.finish_battle(realm.mission(), Outcome.of(true, fates, {}))
	check(realm.threats.is_empty() and realm.holder(realm.squad_at) == YOU, "and winning holds it")
	for week in 30:
		for threat in realm.threats:
			check(realm.holder(threat["at"]) != threat["by"], "nobody attacks their own")
			check(Attacks.wants(realm, threat["by"], threat["at"]) or ChosenPlans.leader_against(realm, threat["at"]) != null, "and only from next door, unless one of the chosen has raised the place")
		realm.threats = realm.threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != realm.squad_at)
		realm.end_week()


func test_hostile_numbers() -> void:
	var at: int = range(72).filter(func(i: int) -> bool: return realm.holder(i) == NOBODY and not realm.hundreds[i].lair and not Atlas.is_castle(i))[0]
	var county := realm.counties[Atlas.county_of(at)]
	set_consent(Atlas.county_of(at), 60.0)
	county.corruption = 0.0
	var few := realm.garrison(at)
	set_consent(Atlas.county_of(at), 5.0)
	check(realm.garrison(at) == roundi(few * Realm.HOSTILE_NUMBERS), "more take up arms where you are hated, as after a rebellion")
	realm.hundreds[at].holder = Faction.WITCHFINDERS
	check(realm.garrison(at) == roundi(few * Realm.HOSTILE_NUMBERS), "or where the witchfinders rule")
	check(range(72).all(func(i: int) -> bool: return realm.garrison(i) <= Realm.LARGEST_FORCE), "but never too many for the ground")
	check(realm.garrison(Atlas.castle_of(8)) >= 13, "and the palace is full of them")
	var lair: int = range(72).filter(func(i: int) -> bool: return realm.creature_at(i) != "")[0]
	set_consent(Atlas.county_of(lair), 60.0)
	var pack := realm.garrison(lair)
	set_consent(Atlas.county_of(lair), 5.0)
	check(realm.garrison(lair) == pack, "creatures don't care who is welcome")
	var lairs := range(72).filter(func(i: int) -> bool: return realm.creature_at(i) != "")
	check(lairs.all(func(i: int) -> bool: return realm.garrison(i) >= Realm.LEAST_IN_LAIR), "or how few people live nearby")
	realm.week = 100
	check(lairs.all(func(i: int) -> bool: return realm.garrison(i) == Realm.MOST_IN_LAIR), "and they breed, up to a point")


func test_last_stand() -> void:
	realm._give(8, NOBODY)
	realm.chosen[0].recovery = 10.0
	ChosenPlans.plan(realm)
	check(ChosenPlans.living(realm).all(func(who: Chosen) -> bool: return who.at == -1), "without land they hide")
	realm.chosen[0].recovery = 0.0
	for week in 12:
		if range(12).all(func(county: int) -> bool: return realm.held_by(FOE, county) == 0):
			ChosenPlans.plan(realm)
	var held := range(72).filter(func(i: int) -> bool: return realm.holder(i) == FOE)
	check(held.size() == 1 and ChosenPlans.guarding(realm, held[0]).size() == ChosenPlans.TOGETHER, "until all are well, and three make a stand")
	realm.squad_at = held[0]
	check(realm.mission().cornered, "with nowhere else to run")
	realm.hundreds[held[0] - 1].holder = FOE
	check(not realm.mission().cornered, "unless the Foe has another place")
	for hundred in realm.hundreds:
		hundred.holder = YOU
	ChosenPlans.scatter(realm)
	for week in 12:
		ChosenPlans.plan(realm)
		if realm.hundreds.any(func(hundred: Hundred) -> bool: return hundred.holder == FOE):
			break
	check(realm.hundreds[realm.home].holder == YOU and realm.hundreds.any(func(hundred: Hundred) -> bool: return hundred.holder == FOE), "they rise against the college if it rules everywhere, so the game can still be won")

extends CampaignTest
## Attacks on what the college holds, and on it.


func test_the_college_attacked() -> void:
	realm = Realm.create(1, true)
	realm.threats.clear()
	realm.groups.march(Atlas.borders[realm.home][0])
	realm.threats.append({"by": FOE, "at": realm.home})
	check(realm.groups.must_form_band() and not realm.end_week(), "those at home must defend it")
	check(realm.groups.form_band() and realm.groups.must_defend() and realm.groups.attacked_band() == realm.groups.band, "in a group")
	realm.finish_battle(realm.mission(), Outcome.of(true))
	check(not realm.groups.must_form_band() and realm.end_week(), "and then the week can end")
	# Losing everyone leaves no group, and the game goes on.
	realm = Realm.create(1)
	realm.groups.squad_at = 14
	var fates := {}
	for wizard in realm.groups.party:
		fates[wizard] = Fate.DEAD
	realm.finish_battle(realm.mission(), Outcome.of(false, fates, {}))
	check(realm.groups.all.is_empty() and realm.groups.band == null and realm.groups.party.is_empty() and realm.groups.in_range().is_empty(), "a group can be lost")
	check(not realm.groups.can_attack() and not realm.groups.must_defend() and realm.end_week(), "and time goes on")


func test_retreating() -> void:
	realm.threats = [{"by": FOE, "at": realm.home}] as Array[Dictionary]
	check(realm.groups.must_defend() and realm.groups.refuge() == -1 and not realm.groups.retreat(), "nobody abandons the college")
	var at: int = Array(Atlas.borders[realm.home]).filter(func(near: int) -> bool: return realm.holder(near) == YOU)[0]
	realm.groups.squad_at = at
	realm.groups.steps = 0
	realm.groups.party[1].recovery = 30.0
	realm.groups.party[1].note = Wizard.COMA
	var hurt := realm.groups.party[1]
	realm.threats = [{"by": FOE, "at": at}] as Array[Dictionary]
	check(realm.groups.must_defend() and not realm.end_week(), "a group that is caught has to choose")
	var to := realm.groups.refuge()
	check(to in Atlas.borders[at] and realm.holder(to) == YOU, "there is friendly land beside it")
	check(realm.groups.retreat() and realm.groups.squad_at == to and realm.groups.steps == 0, "it can get away, even at the end of its week")
	check(realm.is_threatened(at) and not realm.groups.must_defend(), "and the attack goes on without it")
	check(hurt in realm.wizards and (to == realm.home or hurt in realm.groups.party), "nobody is left behind")
	check(not realm.groups.retreat() and realm.end_week(), "and then the week can end")
	realm.groups.squad_at = at
	realm.threats = [{"by": FOE, "at": at}] as Array[Dictionary]
	for near in Atlas.borders[at]:
		if near != realm.home:
			realm.threats.append({"by": FOE, "at": near})
	check(realm.groups.refuge() == (realm.home if realm.home in Atlas.borders[at] else -1), "nobody runs from one attack into another, except to the college")
	var far: int = range(72).filter(func(i: int) -> bool: return i != realm.home and realm.home not in Atlas.borders[i] and not realm.is_door(i))[0]
	realm.groups.squad_at = far
	for near in Atlas.borders[far]:
		realm.hundreds[near].holder = FOE
	check(realm.groups.refuge() == -1, "a group that is surrounded has to fight")


## It takes more people to storm a stronghold, but a battle that isn't fought is no harder.
func test_more_come_against_walls() -> void:
	var counts := {}
	var chances := {}
	var kinds := {"castle": Hundred.Kind.CASTLE, "farm": Hundred.Kind.FARM}
	var here := realm.hundreds[realm.groups.squad_at]
	here.holder = YOU
	realm.threats = [{"by": Faction.WITCHFINDERS, "at": realm.groups.squad_at}] as Array[Dictionary]
	for named: String in kinds:
		here.kind = kinds[named]
		var about := realm.mission()
		counts[named] = about.count
		chances[named] = realm.odds(about)
	check(counts["castle"] == counts["farm"] * Mission.TO_STORM, "%d come against a castle, and %d against a farm" % [counts["castle"], counts["farm"]])
	check(is_equal_approx(chances["castle"], chances["farm"]), "with the same chance if it isn't fought")


func test_attacks() -> void:
	realm.threats = [{"by": FOE, "at": realm.groups.squad_at}] as Array[Dictionary]
	check(realm.groups.must_defend() and not realm.end_week(), "the squad must meet an attack on its hundred")
	check(realm.mission().defending and realm.mission().enemy == FOE, "in a battle against the attackers")
	var fates := {}
	realm.finish_battle(realm.mission(), Outcome.of(true, fates, {}))
	check(realm.threats.is_empty() and realm.holder(realm.groups.squad_at) == YOU, "and winning holds it")
	for week in 30:
		for threat in realm.threats:
			check(realm.holder(threat["at"]) != threat["by"], "nobody attacks their own")
			check(Attacks.wants(realm, threat["by"], threat["at"]) or ChosenPlans.leader_against(realm, threat["at"]) != null, "and only from next door, unless one of the chosen has raised the place")
		realm.threats = realm.threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != realm.groups.squad_at)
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
	check(lairs.all(func(i: int) -> bool: return realm.garrison(i) >= Monsters.LEAST_IN_LAIR), "or how few people live nearby")
	realm.week = 100
	check(lairs.all(func(i: int) -> bool: return realm.garrison(i) == Monsters.MOST_IN_LAIR), "and they breed, up to a point")


func test_last_stand() -> void:
	realm.hand_over(8, NOBODY)
	realm.chosen[0].recovery = 10.0
	ChosenPlans.plan(realm)
	check(ChosenPlans.living(realm).all(func(who: Chosen) -> bool: return who.at == -1), "without land they hide")
	realm.chosen[0].recovery = 0.0
	for week in 12:
		if range(12).all(func(county: int) -> bool: return realm.held_by(FOE, county) == 0):
			ChosenPlans.plan(realm)
	var held := range(72).filter(func(i: int) -> bool: return realm.holder(i) == FOE)
	check(held.size() == 1 and ChosenPlans.guarding(realm, held[0]).size() == ChosenPlans.TOGETHER, "until all are well, and three make a stand")
	realm.groups.squad_at = held[0]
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

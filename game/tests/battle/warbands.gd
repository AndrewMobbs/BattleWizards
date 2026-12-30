extends BattleTest
## How people fight together, and what sort of people they are.


## Bandits of these kinds in a row in the open, awake, with the squad `gap`
## metres away. Everyone else is taken out of it.
func _band(kinds: Array[String], wizards: int, gap: float) -> Array[Unit]:
	var at := await bare_ground()
	var men: Array[Unit] = []
	var foes := battle.living(Unit.Team.FOE)
	for kind in kinds:
		for foe in foes:
			if foe.class_id == kind and foe not in men:
				men.append(foe)
				break
	check(men.size() == kinds.size(), "there are enough bandits")
	for foe in foes:
		if foe not in men:
			foe.alive = false
			foe.collision_layer = 0
	for i in 6:
		battle.units[i].alive = i < wizards
		battle.units[i].collision_layer = 2 if i < wizards else 0
		if i < wizards:
			battle.units[i].global_position = battle.nav.ground_below(at + Vector3((i - wizards / 2.0) * 1.5, 1, gap / 2))
	for i in men.size():
		men[i].alert = true
		men[i].nerve.most = 12.0
		men[i].nerve.left = 12.0
		men[i].global_position = battle.nav.ground_below(at + Vector3((i - men.size() / 2.0) * 1.5, 1, -gap / 2))
		men[i].start_turn()
	await battle.physics_settled()
	battle.watch.look()
	return men


func test_bad_odds() -> void:
	var men := await _band(["brute", "brute"], 6, 10.0)
	await battle.warband.confer()
	check(battle.warband.bands.size() == 1, "two side by side are one band")
	var band := battle.warband.bands[0]
	check(battle.warband.odds(band) < 0.4, "with little chance against six")
	check(band.mood == Warband.Mood.FALL_BACK and band.rally != Vector3.INF, "so they fall back")
	var before := men[0].global_position.distance_to(battle.units[2].global_position)
	var plan := await FoeAi.plan(battle, men[0])
	check(not plan.path.is_empty() and plan.path[-1].distance_to(battle.units[2].global_position) > before, "away from the wizards")
	check(men.all(func(man: Unit) -> bool: return not man.nerve.broken), "though nobody has lost their nerve")
	for man in men:
		man.temper = "zealot"
	battle.warband._waited.clear()
	battle.units[3].alive = false
	battle.units[4].alive = false
	battle.units[5].alive = false
	battle.watch.look()
	await battle.warband.confer()
	check(battle.warband.bands[0].mood == Warband.Mood.ATTACK, "zealots come on where bandits would think twice")


func test_nobody_falls_back_for_ever() -> void:
	await _band(["brute", "brute"], 6, 12.0)
	var turns := 0
	await battle.warband.confer()
	while battle.warband.bands[0].mood != Warband.Mood.ATTACK and turns < 10:
		turns += 1
		await battle.warband.confer()
	check(turns >= 1 and turns <= 4, "they turn on the squad after %d turns" % turns)
	await battle.warband.confer()
	check(battle.warband.bands[0].mood == Warband.Mood.ATTACK, "and mean it")


func test_a_band_attacks_together() -> void:
	var men := await _band(["chief", "brute", "brute"], 1, 24.0)
	for i in range(1, 3):
		men[i].global_position += Vector3(0, 0, -6)
	battle.watch.known[battle.units[0]] = battle.units[0].global_position
	await battle.warband.confer()
	var band := battle.warband.bands[0]
	check(band.leader == men[0] and band.men.size() == 3, "they are one band under their chief")
	check(band.mood == Warband.Mood.GATHER, "who has them come up together first")
	check(battle.warband.orders(men[0]) != "", "and says so")
	for man in men:
		man.global_position = battle.nav.ground_below(battle.units[0].global_position + Vector3(men.find(man) * 1.5 - 1.5, 1, -7))
	battle.watch.look()
	await battle.warband.confer()
	check(battle.warband.bands[0].mood == Warband.Mood.ATTACK, "and attack once they are near enough")
	check(battle.warband.mark_of(men[0]) == battle.units[0], "all going for the same wizard")


func test_leaders_hold_a_band_together() -> void:
	var men := await _band(["chief", "brute", "brute"], 1, 14.0)
	men[1].global_position += Vector3(15, 0, 0)
	men[2].global_position -= Vector3(15, 0, 0)
	await battle.warband.confer()
	check(battle.warband.bands.size() == 1, "a chief's voice carries across 30 m")
	men[0].alive = false
	await battle.warband.confer()
	check(battle.warband.bands.size() == 2 and battle.warband.bands.all(func(band: Warband.Company) -> bool: return band.leader == null), "without him they fight apart")


func test_harm_is_noticed() -> void:
	var men := await _band(["brute", "brute", "brute"], 1, 20.0)
	for man in men:
		man.alert = false
		man.suspicion = Vector3.INF
		man.face(man.global_position + Vector3.FORWARD * 10)
	men[1].global_position = men[0].global_position + Vector3(0, 0, 6)
	men[2].global_position = men[0].global_position + Vector3(0, 0, 14)
	await battle.physics_settled()
	battle.watch.witness(men[1])
	check(men[0].alert, "someone struck down 6 m behind him is noticed")
	check(not men[2].alert or men[2].facing().z < 0.0, "whoever is further off has to be looking that way")
	for man in men:
		man.alert = false
	men[2].global_position = in_house(9, 0, 3)
	await battle.physics_settled()
	battle.harm.hurt(men[0], 10)
	check(men[1].alert, "one who is hurt cries out to those near him")
	check(not men[2].alert, "but not to those far away indoors")


func test_magic_troubles_some_more() -> void:
	var men := await _band(["brute"], 1, 8.0)
	var lost := {}
	for temper: String in Bands.TEMPERS:
		men[0].temper = temper
		lost[temper] = battle.morale.felt(men[0], 4.0, true)
		check(battle.morale.felt(men[0], 4.0) == 4.0, "a plain blow is the same to everyone")
	check(lost["folk"] > lost["bandit"] and lost["bandit"] > lost["zealot"] and lost["zealot"] > lost["dark"], "but not magic: %s" % lost)


func test_tempers_go_with_sides() -> void:
	var mission := Mission.new()
	mission.hundred = Hundred.create("T", Hundred.Kind.FARM, 5)
	mission.party = [Wizard.create("magus", 0)]
	mission.count = 5
	for each: Array in [[Faction.WITCHFINDERS, "zealot"], [Faction.NOBODY, "folk"], [Faction.FOE, "bandit"], [Faction.OUTLAWS, "outlaw"]]:
		mission.enemy = each[0]
		await go_to_mission(mission)
		check(battle.living(Unit.Team.FOE).all(func(foe: Unit) -> bool: return foe.temper == each[1]), "%s fight as %s" % [Faction.name_of(each[0]), each[1]])
		check(not battle.warband.is_guarding(), "a farm is no stronghold")
		if each[0] in [Faction.FOE, Faction.OUTLAWS]:
			var names: Dictionary = Beings.PRESSED if each[0] == Faction.FOE else Faction.SIDES[each[0]]["followers"]
			check(battle.living(Unit.Team.FOE).all(func(foe: Unit) -> bool: return foe.title == names[foe.class_id]), "and are called what they are")
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
	check(battle.warband.is_guarding(), "a castle is")


func test_the_head_of_a_county_keeps_to_the_castle() -> void:
	var mission := Mission.new()
	mission.party = [Wizard.create("magus", 0)]
	mission.count = 5
	# Whether the enemy hold a castle or a farm, and whether they came to take it.
	for each: Array in [["", Hundred.Kind.FARM, false, "Serjeant"], ["", Hundred.Kind.CASTLE, false, "Reeve"], ["", Hundred.Kind.CASTLE, true, "Serjeant"],
			["waste", Hundred.Kind.FARM, false, "Hersir"], ["waste", Hundred.Kind.CASTLE, false, "Jarl"], ["coast", Hundred.Kind.CASTLE, false, "Chieftain"]]:
		mission.hundred = Hundred.create("T", each[1], 5)
		if each[1] == Hundred.Kind.CASTLE:
			mission.hundred.style = each[0] if each[0] else "lowland"
		else:
			mission.hundred.land = each[0]
		mission.defending = each[2]
		await go_to_mission(mission)
		var leaders := battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return foe.is_chief).map(func(foe: Unit) -> String: return foe.title)
		check(leaders == [each[3]], "%s leads them, not %s" % [each[3], leaders])
		check(mission.lord() == (each[3] if each[3] in ["Reeve", "Jarl"] else ""), "and the campaign knows it")


func test_a_lord_can_be_killed_or_get_away() -> void:
	var mission := Mission.new()
	mission.party = [Wizard.create("magus", 0)]
	mission.count = 5
	mission.hundred = Hundred.create("T", Hundred.Kind.CASTLE, 5)
	await go_to_mission(mission)
	var reeve: Unit = battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return foe.is_chief)[0]
	check(not battle.ending.outcome().lord_killed, "he is alive")
	reeve.alive = false
	check(battle.ending.outcome().lord_killed, "he is dead")
	reeve.fled = true
	check(not battle.ending.outcome().lord_killed, "he got away")


func test_outlaws_keep_apart() -> void:
	var men := await _band(["brute", "brute"], 1, 14.0)
	men[1].global_position = men[0].global_position + Vector3(Bands.BAND_LINK * 0.8, 0, 0)
	for each: Array in [["bandit", 1], ["outlaw", 2]]:
		for man in men:
			man.temper = each[0]
		check(battle.warband.in_companies().size() == each[1], "%d bands of %s" % [each[1], each[0]])


func test_archers_step_back() -> void:
	var men := await _band(["chief", "archer", "brute", "brute"], 1, 14.0)
	var archer: Unit = men.filter(func(man: Unit) -> bool: return man.class_id == "archer")[0]
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3, 5, 0.4)
	shape.shape = box
	wall.add_child(shape)
	battle.add_child(wall)
	wall.global_position = archer.global_position + Vector3(2.8, 0, 1.0)
	await battle.physics_settled()
	archer.mp = 6.0
	archer.spotted = true
	battle.units[0].mp = 0.0
	var magus := battle.units[0]
	var before := battle.aim.exposure_of(magus.eye(), archer)
	await battle.warband.confer()
	await Tactics.step_back(battle, archer)
	check(before > 0.5 and battle.aim.exposure_of(magus.eye(), archer) < before, "an archer with a leader gets behind something after a shot")
	men[0].alive = false
	await battle.warband.confer()
	var from := archer.global_position
	archer.mp = 6.0
	await Tactics.step_back(battle, archer)
	check(archer.global_position == from, "one without doesn't think of it")


func test_guards_hold_and_then_look() -> void:
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
	var men := battle.living(Unit.Team.FOE)
	for man in men:
		man.alert = true
		man.suspicion = man.global_position + Vector3(6, 0, 0)
	await battle.warband.confer()
	check(battle.warband.bands.all(func(band: Warband.Company) -> bool: return band.mood == Warband.Mood.HOLD), "at a mere noise, guards stay where they are")
	for i in 8:
		await battle.warband.confer()
	check(battle.warband.bands.any(func(band: Warband.Company) -> bool: return band.mood == Warband.Mood.ATTACK), "but in the end they go and look")
	battle.warband._waited.clear()
	battle.warband._set_on_it.clear()
	for i in range(2, men.size()):
		men[i].alive = false
	await battle.warband.confer()
	check(battle.warband.bands.all(func(band: Warband.Company) -> bool: return band.mood == Warband.Mood.ATTACK), "and the last few don't wait at all")


## What is remembered must be what would be found by looking.
func test_sightlines_stay_true() -> void:
	await _band(["brute", "brute"], 2, 12.0)
	battle.sightlines.forget()
	battle.sightlines.check()
	var magus := battle.units[0]
	var node := battle.nav.node_at(battle.living(Unit.Team.FOE)[0].global_position)
	var p := battle.nav.position_of(node)
	check(battle.sightlines.shown(node, magus) == battle.aim.exposure(magus.eye(), p) and battle.sightlines.shown(node, magus) > 0.0, "it is worked out as usual")
	battle.lingering.spread_fog(p, Abilities.ALL["fog"])
	battle.sightlines.check()
	check(battle.sightlines.shown(node, magus) == 0.0, "and again when there is fog")

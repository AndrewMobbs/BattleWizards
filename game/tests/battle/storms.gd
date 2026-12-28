extends BattleTest
## The Sea Witch's storm: where it can be raised, whom it strikes, and how the
## enemy keep out of it.


## Any place to fight will do, so long as it counts as being by the sea.
func by_the_sea() -> void:
	_as_if_in(true)


func _as_if_in(coastal: bool) -> void:
	battle.setup.hundred = Hundred.create("Trial", Hundred.Kind.HOUSE)
	battle.setup.hundred.coastal = coastal
	for unit in battle.units:
		unit.place = battle.setup.hundred


func storm_at(at: Vector3) -> StormCloud:
	return battle.lingering.raise_storm(at, Rules.ABILITIES["raise_storm"])


func hardy(unit: Unit) -> void:
	unit.max_hp = 1000
	unit.hp = 1000
	unit.nerve.most = 1000.0
	unit.nerve.left = 1000.0


func test_only_by_the_sea() -> void:
	var witch := wizard("sea_witch")
	check("raise_storm" in witch.abilities, "a sea witch can know it")
	check(witch.why_not("raise_storm") == "only by the sea", "it can't be cast on the plain map")
	_as_if_in(false)
	check(witch.why_not("raise_storm") != "", "or inland")
	by_the_sea()
	check(witch.why_not("raise_storm") == "", "but it can on the coast")


func test_strikes_for_three_turns() -> void:
	by_the_sea()
	var foe := lone_foe("brute")
	var witch := wizard("sea_witch")
	alone(witch)
	var druid := wizard("druid")
	druid.alive = true
	var at := await bare_ground()
	await place(witch, at + Vector3(0, 3, 9))
	await place(druid, at + Vector3.RIGHT * 3)
	await place(foe, at)
	hardy(foe)
	hardy(druid)
	battle.watch.look()
	var harm: int = witch.ability("raise_storm")["damage"]
	check(await battle.use_ability(witch, "raise_storm", at, null), "the storm is raised")
	check(foe.hp == 1000 - harm, "it strikes an enemy at once")
	check(druid.hp == 1000 - harm, "and a friend")
	check(witch.hp == witch.max_hp, "but nobody outside it")
	check(witch.why_not("raise_storm") != "", "and it takes a while to come back")
	foe.abilities = []
	druid.abilities = []
	# Held where they are, they are struck in every turn that it lasts.
	for turn in 4:
		foe.mp = 0.0
		battle.lingering.suffer(foe)
		battle.lingering.pass_turn()
	check(foe.hp == 1000 - harm * 4, "it strikes in each of three turns, and then it is gone, leaving %d" % foe.hp)
	check(battle.lingering.of(StormCloud).is_empty() and battle.lingering.hot.is_empty(), "with nothing left of it")


func test_strikes_whoever_walks_in() -> void:
	var foe := lone_foe("brute")
	var at := await bare_ground()
	hardy(foe)
	for unit in battle.living(Unit.Team.WIZARDS):
		unit.mp = 0.0
	storm_at(at)
	await place(foe, at + Vector3(0, 3, -6))
	await battle.walking.along(foe, PackedVector3Array([foe.global_position, at, battle.nav.ground_below(at + Vector3(0, 3, 6))]))
	check(foe.hp == 1000 - 35, "crossing it strikes once, leaving %d" % foe.hp)


func test_enemies_go_round() -> void:
	var foe := lone_foe("brute")
	var at := await bare_ground()
	storm_at(at)
	await place(foe, at + Vector3(0, 3, -6))
	var goal := battle.nav.position_of(battle.nav.node_at(battle.nav.ground_below(at + Vector3(0, 3, 6))))
	var path := battle.nav.path_to(await battle.routes(foe, 60.0), goal)
	check(path.size() > 1 and Array(path).all(func(p: Vector3) -> bool: return battle.lingering.storms_at(p).is_empty()), "a bandit goes round the storm")


func test_enemies_get_out_and_stay_out() -> void:
	for kind: String in ["brute", "archer"]:
		await after()
		await before()
		var foe := lone_foe(kind)
		var magus := wizard("magus")
		alone(magus)
		var at := await bare_ground()
		hardy(foe)
		hardy(magus)
		magus.abilities = []
		foe.alert = true
		await place(magus, at + Vector3(0, 3, 2))
		await place(foe, at + Vector3(0, 3, -2))
		storm_at(at)
		battle.watch.look()
		foe.start_turn()
		await battle.foe_turn.act(foe)
		check(battle.lingering.storms_at(foe.global_position).is_empty(), "%s: gets out of the storm, though a wizard stands in it" % kind)
		var before_it := foe.hp
		for turn in 2:
			foe.start_turn()
			await battle.foe_turn.act(foe)
			check(battle.lingering.storms_at(foe.global_position).is_empty(), "%s: and doesn't go back in after them" % kind)
		check(foe.hp == before_it, "%s: or through it" % kind)


## With nobody to attack, they still don't stand about in it.
func test_searchers_get_out() -> void:
	var foe := lone_foe("brute")
	alone(wizard("magus"))
	var at := await bare_ground()
	hardy(foe)
	await place(wizard("magus"), in_house(1, 0, 6))
	await place(foe, at)
	foe.alert = true
	foe.suspicion = at
	storm_at(at)
	battle.watch.look()
	foe.start_turn()
	await battle.foe_turn.act(foe)
	check(battle.lingering.storms_at(foe.global_position).is_empty(), "someone who is only searching leaves the storm")


func test_creatures_keep_out() -> void:
	await go_to(Hundred.outland("Trial", "coast", 8, "nuckelavee"))
	var beast := battle.living(Unit.Team.FOE)[0]
	var magus := wizard("magus")
	alone(magus)
	hardy(beast)
	hardy(magus)
	magus.abilities = []
	beast.alert = true
	var at := magus.global_position
	await place(beast, at + Vector3(0, 3, -8))
	storm_at(at)
	battle.watch.look()
	for turn in 2:
		beast.start_turn()
		await battle.foe_turn.act(beast)
		check(battle.lingering.storms_at(beast.global_position).is_empty(), "even the largest won't go in")


func test_with_other_spells() -> void:
	var at := await bare_ground()
	var foe := lone_foe()
	await place(foe, at)
	hardy(foe)
	var druid := wizard("druid")
	battle.lingering.light_flames(battle.lingering.flame_line(at + Vector3.LEFT * 3, at + Vector3.RIGHT * 3), Rules.ABILITIES["wall_of_flame"])
	battle.lingering.mob(druid, foe, Rules.ABILITIES["crows"])
	storm_at(at)
	check(battle.lingering.of(WallOfFlame).is_empty(), "a storm puts out fire")
	check(not foe.mobbed, "and drives off crows")
	check(battle.lingering.flame_line(at + Vector3.LEFT, at + Vector3.RIGHT).is_empty(), "and nothing can be lit in it")


func test_enemy_witch_casts_it() -> void:
	by_the_sea()
	var at := await huddle(3)
	await place(lone_foe(), at + Vector3(9, 0, -9))
	var who: Chosen = Chosen.every().filter(func(each: Chosen) -> bool: return each.title == "The Widow Carrow")[0]
	var widow := battle.spawner.spawn(who.class_id, Unit.Team.FOE, at + Vector3(0, 3, -6), true, who.look, who)
	widow.alert = true
	widow.spotted = true
	await place(widow, at + Vector3(0, 3, -6))
	widow.start_turn()
	battle.watch.look()
	var spell := FoeAi.spell(battle, widow)
	check(spell != null and spell.id == "raise_storm", "the Widow raises a storm over the squad, by the sea")
	if spell:
		check(Paths.across(spell.point, widow.global_position) > 4.5, "and not over herself")
	battle.setup.hundred.coastal = false
	spell = FoeAi.spell(battle, widow)
	check(spell == null or spell.id != "raise_storm", "but not inland")

extends BattleTest
## Fright, panic and the chief who steadies the rest.


func test_fright_and_shaking() -> void:
	var pair := await duel(7.0)
	var steady_aim := battle.aim.chance(pair[0], "firebolt", pair[1])
	battle.morale.frighten(pair[0], 8.0)
	check(pair[0].nerve.is_shaken() and not pair[0].nerve.broken, "a fright shakes a wizard")
	check(battle.aim.chance(pair[0], "firebolt", pair[1]) < steady_aim, "who then aims worse")
	check(battle.watch.reaction(pair[0], pair[1]) == "", "and doesn't react")
	var before := pair[0].nerve.left
	battle.watch.look()
	battle.harm.hurt(pair[1], 999)
	check(pair[0].nerve.left > before, "seeing an enemy fall helps")
	battle.units[1].alive = true
	await place(battle.units[1], pair[0].global_position + Vector3(1.5, 0, 0))
	before = pair[0].nerve.left
	battle.harm.hurt(battle.units[1], 999)
	check(pair[0].nerve.left < before, "seeing a friend fall hurts")


func test_broken_foe_flees() -> void:
	var pair := await duel(7.0)
	pair[1].alert = true
	battle.watch.look()
	battle.morale.frighten(pair[1], 99.0)
	check(pair[1].nerve.broken, "a terrified bandit breaks")
	pair[0].mp = 0.0
	for i in 8:
		if battle.over:
			break
		pair[1].nerve.left = 0.0
		await battle.end_turn()
		pair[0].mp = 0.0
	check(pair[1].fled and battle.over, "it runs off the map, which wins the battle")


func test_wizard_panics() -> void:
	var pair := await duel(7.0)
	pair[1].alert = true
	battle.watch.look()
	battle.morale.frighten(pair[0], 99.0)
	var from := pair[0].global_position
	pair[1].mp = 0.0
	await battle.end_turn()
	check(pair[0].global_position.distance_to(from) > 0.5, "a panicking wizard runs")
	check(not pair[0].alive or (pair[0].mp == 0.0 and not pair[0].nerve.broken), "loses the turn, then recovers")


func test_warlock_works_on_nerve() -> void:
	var pair := await duel(5.0)
	var warlock := wizard("warlock")
	warlock.alive = true
	await place(warlock, pair[0].global_position + Vector3(1.5, 0, 0))
	battle.watch.look()
	var before := pair[1].nerve.left
	for i in 8:
		warlock.start_turn()
		if pair[1].nerve.left == before:
			await battle.use_ability(warlock, "unsettle", pair[1].global_position, pair[1])
	check(pair[1].nerve.left == maxf(0.0, before - 5.0) and pair[1].hp == pair[1].max_hp, "Unsettle takes nerve, not health")
	battle.morale.frighten(pair[0], 8.0)
	warlock.start_turn()
	await battle.use_ability(warlock, "hearten", pair[0].global_position, pair[0])
	check(not pair[0].nerve.is_shaken(), "Steady calms an ally")


func test_cover_is_no_help_against_unsettle() -> void:
	var pair := await duel(6.0)
	var warlock := wizard("warlock")
	warlock.alive = true
	await place(warlock, pair[0].global_position + Vector3(1.5, 0, 0))
	var open := battle.aim.chance(warlock, "unsettle", pair[1])
	var bolt := battle.aim.chance(warlock, "staff_bolt", pair[1])
	var fence := func(height: float) -> StaticBody3D:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(6, height * 2, 0.2)
		shape.shape = box
		body.add_child(shape)
		battle.add_child(body)
		body.look_at_from_position(pair[1].global_position + (warlock.global_position - pair[1].global_position).normalized(), pair[1].global_position)
		return body
	var low: StaticBody3D = fence.call(1.2)
	await battle.physics_settled()
	check(battle.aim.chance(warlock, "staff_bolt", pair[1]) < bolt * 0.8, "a wall shelters him from a bolt")
	check(is_equal_approx(battle.aim.chance(warlock, "unsettle", pair[1]), open), "but not from Unsettle")
	low.free()
	fence.call(4.0)
	await battle.physics_settled()
	check(battle.aim.chance(warlock, "unsettle", pair[1]) == 0.0, "and it still can't reach someone wholly hidden")


func test_last_few_wake() -> void:
	var foes := battle.living(Unit.Team.FOE)
	for i in 6:
		battle.harm.hurt(foes[i], 999)
	check(not foes[9].alert or foes[9].suspicion != Vector3.INF, "nobody wakes for no reason")
	battle.harm.hurt(foes[6], 999)
	check(battle.living(Unit.Team.FOE).all(func(f: Unit) -> bool: return f.alert), "the last three come looking")


## The chief with two bandits beside him, all alert, and one wizard to watch.
func warband() -> Array[Unit]:
	var chief: Unit
	var men: Array[Unit] = []
	for foe in battle.living(Unit.Team.FOE):
		if foe.is_chief:
			chief = foe
		elif men.size() < 2:
			men.append(foe)
	var centre := clearing(4.0)
	await place(chief, centre)
	await place(men[0], centre + Vector3(2, 0, 0))
	await place(men[1], centre + Vector3(-2, 0, 0))
	for foe: Unit in [chief, men[0], men[1]]:
		foe.alert = true
		foe.nerve.most = 10.0
		foe.nerve.left = 10.0
	return [chief, men[0], men[1]]


func test_chief_steadies() -> void:
	var band := await warband()
	battle.morale.frighten(band[1], 4.0)
	check(band[1].nerve.left == 8.0, "a fright counts for half near the chief")
	battle.morale.frighten(band[1], 99.0)
	check(band[1].nerve.broken, "but enough of it still breaks a bandit")
	band[0].nerve.broken = true
	check(battle.morale.felt(band[1], 4.0) == 4.0, "a chief who has broken helps nobody")


func test_chief_shouts() -> void:
	var band := await warband()
	await place(band[1], band[0].global_position + Vector3(0, 0, -15))
	battle.morale.frighten(band[1], 99.0)
	band[2].nerve.left = 6.0
	band[0].start_turn()
	await battle.morale.lead(band[0])
	check(not band[1].nerve.broken and not band[1].nerve.is_shaken(), "he turns back a man running 15 m away")
	check(band[2].nerve.left == 8.0, "and calms the one beside him")
	check(band[0].mp == Rules.MOVE_POINTS - Nerve.SHOUT_COST, "at a cost")
	for foe in battle.living(Unit.Team.FOE):
		foe.alert = true
	battle.watch.exposed[battle.units[0]] = true
	await battle.morale.lead(band[0])
	check(battle.morale.pointed_out == battle.units[0], "with nobody running, he points out a wizard")


## The enemy don't know the wizards' names, so they go by what they can see.
func test_chief_describes() -> void:
	var magi := battle.living(Unit.Team.WIZARDS).filter(func(u: Unit) -> bool: return u.class_id == "magus")
	var druid: Unit = battle.living(Unit.Team.WIZARDS).filter(func(u: Unit) -> bool: return u.class_id == "druid")[0]
	druid.title = "Bran"
	battle.watch.exposed.clear()
	battle.watch.exposed[druid] = true
	var trees := battle.map.pieces.filter(func(p: Piece) -> bool: return p.called == "tree")
	var places := {}
	for tree: Piece in trees:
		places[battle.map.whereabouts(tree.position + Vector3(1, 0, 0))] = tree
	check("near the tree" in places, "a tree is worth a mention, got %s" % [places.keys()])
	check(battle.map.whereabouts(battle.map.house * Vector3(5, 0.2, 3)) == "in the house", "and so is the house")
	druid.global_position = places["near the tree"].position + Vector3(1, 0, 0)
	check(battle.morale._by_sight(druid) == "druid near the tree", "craft and place, not name: %s" % battle.morale._by_sight(druid))
	for magus: Unit in magi:
		battle.watch.exposed[magus] = true
	var said := magi.map(func(u: Unit) -> String: return battle.morale._by_sight(u))
	check("male magus" in said and "female magus" in said, "two of a kind are told apart: %s" % [said])


func test_chief_keeps_back() -> void:
	var band := await warband()
	var centre := band[0].global_position
	for i in range(1, 6):
		battle.units[i].alive = false
	await place(battle.units[0], centre + Vector3(0, 0, 7))
	band[0].start_turn()
	battle.watch.exposed[battle.units[0]] = true
	battle.watch.known[battle.units[0]] = battle.units[0].global_position
	check(not battle.morale.must_fight(band[0]), "with men about him he doesn't need to fight")
	var plan := await FoeAi.plan(battle, band[0])
	check(plan.target == null and not plan.path.is_empty(), "so he moves instead of attacking")
	if not plan.path.is_empty():
		check(plan.path[-1].distance_to(battle.units[0].global_position) > 7.0, "and moves away")
	await place(battle.units[0], centre + Vector3(0, 0, 3))
	battle.watch.known[battle.units[0]] = battle.units[0].global_position
	check(battle.morale.must_fight(band[0]), "a wizard at close quarters is another matter")
	plan = await FoeAi.plan(battle, band[0])
	check(plan.target == battle.units[0], "and he attacks")


func test_chief_falls() -> void:
	var band := await warband()
	battle.harm.hurt(band[0], 999)
	check(band[1].nerve.left <= 5.0 and band[2].nerve.left <= 5.0, "his fall shakes the men near him")


func test_somebody_can_be_weighed_up_without_a_model() -> void:
	var brute := Unit.new()
	brute.setup("chief", Unit.Team.FOE)
	check(brute.figure == null and brute.is_chief and brute.ability(brute.usual_attack())["damage"] > 0, "the tables are enough to say what they can do")
	brute.nerve.left = 0.0
	check(brute.nerve.is_shaken(), "and how they feel")
	brute.free()

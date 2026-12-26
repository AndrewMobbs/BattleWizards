extends BattleTest
## The dying, the sleep-thorn and leaving the battle.


## Puts two wizards side by side in the open, with nobody else in their way.
func pair() -> Array[Unit]:
	var foe := lone_foe()
	foe.alert = false
	var druid := wizard("druid")
	var witch := wizard("sea_witch")
	alone(druid)
	witch.alive = true
	var at := await bare_ground()
	await place(druid, at)
	await place(witch, at + Vector3.RIGHT * 1.2)
	await place(foe, in_house(8, 0.1, 6))
	foe.mp = 0.0
	druid.start_turn()
	battle.select(druid)
	return [druid, witch]


func test_dying_wizard_saved() -> void:
	var two: Array[Unit] = await pair()
	battle.harm.hurt(two[1], 500)
	check(two[1].is_down() and two[1].dying == 3 and not battle.over, "a wizard with no health is dying")
	battle.refresh()
	var tasks := battle.fallen.tasks(two[0])
	check(tasks.size() == 1 and "thorn" in tasks[0]["name"], "a wizard beside them can use the sleep-thorn")
	battle._tend(two[1])
	while battle.busy:
		await tree.process_frame
	check(two[1].asleep and two[1].dying == 0, "which puts them in a coma")
	check(two[0].mp == Rules.MOVE_POINTS - Rules.THORN_COST, "for half a turn's movement")
	for i in 4:
		battle.fallen.pass_turn()
	check(two[1].asleep, "where they stay")


func test_dying_wizard_dies() -> void:
	var two: Array[Unit] = await pair()
	battle.harm.hurt(two[1], 500)
	await place(two[0], two[0].global_position + Vector3.LEFT * 4)
	check(battle.fallen.tasks(two[0]).is_empty(), "nobody can help from a distance")
	battle.fallen.pass_turn()
	battle.fallen.pass_turn()
	check(two[1].is_down(), "two turns later they can still be saved")
	battle.fallen.pass_turn()
	check(not two[1].is_down(), "but not after three")
	battle.fallen.settle(true)
	check(battle.fallen.fates[two[1]] == Fate.DEAD, "and they are dead for good")


func test_dragged_off_the_map() -> void:
	var two: Array[Unit] = await pair()
	battle.harm.hurt(two[1], 500)
	two[1].dying = 0
	two[1].asleep = true
	battle.do_task(0)
	check(two[0].dragging == two[1], "the sleeper is taken hold of")
	check(two[0].why_not("strike") != "", "which leaves no hand for spells")
	var before := two[0].mp
	var from := two[0].global_position
	await battle.order_move(battle.nav.ground_below(from + Vector3.LEFT * 3))
	var gone := flat_gap(two[0].global_position, from)
	check(gone > 2.5 and absf(before - two[0].mp - gone * 2) < 1.0, "walking costs twice as much: %.1f for %.1f m" % [before - two[0].mp, gone])
	await tree.create_timer(0.5).timeout
	check(flat_gap(two[0].global_position, two[1].global_position) < 1.8, "and the sleeper comes along")
	var edge := Vector3.INF
	for z in range(-20, 21):
		var p := battle.nav.ground_below(Vector3(battle.map.half_size - 1.5, 6, z))
		if battle.nav.node_at(p) >= 0:
			edge = p
			break
	two[0].global_position = edge
	battle.refresh()
	var tasks := battle.fallen.tasks(two[0])
	check(tasks.size() == 2, "at the edge they can let go or leave")
	await battle.do_task(1)
	check(two[0].alive, "leaving has to be confirmed")
	await battle.do_task(1)
	check(two[0].fled and two[1].fled and battle.over, "then both are gone, and the battle ends")
	check(battle.fallen.fates[two[1]] == Fate.COMA and battle.fallen.fates[two[0]] == Fate.UNHURT, "one in a coma and one unhurt")


func test_withdrawing() -> void:
	var two: Array[Unit] = await pair()
	var third := wizard("augur")
	third.alive = true
	battle.harm.hurt(two[1], 500)
	battle.harm.hurt(third, 500)
	two[1].dying = 0
	two[1].asleep = true
	two[0].change_hp(-60)
	two[0].leave()
	battle._check_over()
	check(battle.over, "the battle ends when nobody is left standing")
	check(battle.fallen.fates[two[0]] == Fate.WOUNDED, "whoever left is safe")
	check(battle.fallen.fates[two[1]] == Fate.TAKEN, "a sleeper left behind is taken")
	check(battle.fallen.fates[third] == Fate.DEAD, "and the dying are lost")


func test_winning_saves_the_fallen() -> void:
	var two: Array[Unit] = await pair()
	battle.harm.hurt(two[1], 500)
	battle.harm.hurt(battle.living(Unit.Team.FOE)[0], 500)
	battle._check_over()
	check(battle.over and battle.fallen.fates[two[1]] == Fate.COMA, "winning saves the dying")

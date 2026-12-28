extends BattleTest
## Leaving a battle while something is still going on.


## Leaves after so many frames of the enemy's turn. Any script error fails the test.
func _leave_after(frames: int) -> void:
	battle.end_turn()
	for i in frames:
		await tree.process_frame
	var was_going_on := battle.busy
	await battle.ending.wind_down()
	check(was_going_on and not battle.busy and battle.over, "the enemy's turn is cut short after %d frames" % frames)


func test_leaving_in_the_enemys_turn() -> void:
	for frames: int in [1, 20, 60]:
		for foe in battle.living(Unit.Team.FOE):
			foe.alert = true
		await _leave_after(frames)
		var turn := battle.turn
		check(turn <= 2 and is_equal_approx(Engine.time_scale, 10.0), "and time goes on as it did")
		await after()
		await _open_battle()


func test_leaving_in_a_wizards_move() -> void:
	battle.order_move(battle.selected.global_position + Vector3(0, 0, -3))
	await tree.process_frame
	await battle.ending.wind_down()
	check(not battle.busy, "a wizard on the way somewhere gets there first")


func test_each_battle_has_its_own_setup() -> void:
	var first := battle.setup
	setup = Setup.new().rehearse(5).simplify()
	await go_to(Hundred.create("Farm", Hundred.Kind.FARM, 3))
	check(battle.setup != first and first.hundred == null and first.hiding, "one battle's rules don't leak into the next")
	check(not battle.setup.hiding and battle.living(Unit.Team.FOE).all(func(foe: Unit) -> bool: return foe.alert), "and each keeps to its own")


func test_the_tour() -> void:
	var tour := Setup.new()
	tour.go_on(0)
	var first := tour.hundred
	for i in tour.tour.size():
		tour.go_on(1)
	check(first != null and tour.hundred == first and tour.tour.size() > 5, "M goes round every kind of place, and comes back to the first")

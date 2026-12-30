extends BattleTest
## Movement, stairs and what stands in the way.


func is_scripted() -> bool:
	return true


func test_rules() -> void:
	var bow: Dictionary = Abilities.ALL["bow"]
	check(Abilities.hit_chance(bow, 5, 1.0) > Abilities.hit_chance(bow, 18, 1.0), "closer shots are more accurate")
	check(Abilities.hit_chance(bow, 5, 0.3) < Abilities.hit_chance(bow, 5, 1.0), "cover lowers the chance to hit")
	var at := func(d: float) -> float: return Abilities.hit_chance(bow, d, 1.0)
	check(at.call(20.0) - at.call(20.1) < 0.02, "no cliff at the edge of the range")
	check(at.call(21.0) < at.call(20.0) and at.call(25.0) < 0.2 and at.call(25.0) > 0.1, "accuracy dies away beyond it")
	check(at.call(20.0) - at.call(22.0) > at.call(22.0) - at.call(24.0), "fastest at first")
	check(at.call(30.0) == 0.0, "and ends at nothing")
	check(Abilities.faded(bow, 20.0)["damage"] == bow["damage"] and Abilities.faded(bow, 25.0)["damage"] == 8, "so does damage")
	check(Abilities.strength(Abilities.ALL["sword"], 1.8) == 0.0, "melee has no such fade")
	check(Abilities.faded(Abilities.ALL["break_stone"], 20.0)["structure_damage"] < 60, "and other effects weaken too")
	check(Abilities.blast_damage(9, 0, 3, 1) == 9, "full damage at the centre")
	check(Abilities.blast_damage(9, 3, 3, 1) == 0, "no damage at the edge")
	check(Rules.fall_damage(0.9) == 0 and Rules.fall_damage(3.0) == 30, "falls hurt beyond a safe drop")


func test_walks_exactly_where_told() -> void:
	var unit := battle.selected
	var target := unit.global_position + Vector3(1.13, 0, -3.37)
	target = battle.nav.ground_below(target, 2.0)
	check(await battle.order_move(target), "the move is allowed")
	check(flat_gap(unit.global_position, target) < 0.01, "stops at the exact point, not a grid cell")
	check(absf(unit.mp - (Rules.MOVE_POINTS - 3.6)) < 0.8, "pays for the distance walked, has %.2f" % unit.mp)


func test_costs_are_as_shown() -> void:
	var unit := battle.selected
	for foe in battle.living(Unit.Team.FOE):
		foe.alive = false
		foe.collision_layer = 0
	var walks := 0
	var wrong := []
	for sprinting: bool in [false, true]:
		battle.sprint = sprinting
		for i in 12:
			unit.mp = 10.8
			unit.energy = 8.0
			battle.refresh()
			var to := unit.global_position + Vector3(cos(i * 0.9), 0, sin(i * 0.9)) * (2.0 + i % 5)
			to.y = battle.map.ground_height(to)
			if battle.walks.route(to).is_empty():
				continue
			var said := battle.previews.at(to, null)
			var before := Vector2(unit.mp, unit.energy)
			await battle.order_move(to)
			walks += 1
			if said.get_slice(" ", 0) != "%.1f" % (before.x - unit.mp) or (sprinting and said.get_slice(" ", 2) != "%.1f" % (before.y - unit.energy)):
				wrong.append("%s: %s to %s" % [said.get_slice("\n", 0), before, Vector2(unit.mp, unit.energy)])
			if unit.mp != float("%.1f" % unit.mp) or unit.energy != float("%.1f" % unit.energy):
				wrong.append("%s left, %s energy" % [unit.mp, unit.energy])
	battle.sprint = false
	check(walks > 10 and wrong.is_empty(), "walks cost what was shown, and leave what is shown: %d walks, wrong %s" % [walks, wrong])
	for id in unit.abilities:
		unit.cooldowns.erase(id)
		unit.energy = 10.0
		unit.mp = 10.8
		unit.mp -= 10.8 - unit.ability(id)["mp"]
		check(unit.why_not(id) == "", "exactly enough movement is enough for %s" % id)


func test_reserving_for_a_spell() -> void:
	var unit := battle.selected
	lone_foe()
	var at := await bare_ground()
	await place(unit, at + Vector3(0, 0, 4))
	var far := battle.nav.ground_below(at + Vector3(0, 0, -5.5))
	var near := battle.nav.ground_below(at + Vector3(0, 0, -0.5))
	battle.toggle_reserve("fireball")
	check(unit.reserved == "fireball" and battle.walks.route(far).is_empty(), "somewhere too far to cast from afterwards is out of reach")
	check("Fireball reserved" in battle.previews.at(far, null), "and it says why")
	check(not await battle.order_move(far) and unit.mp == unit.max_mp, "so nobody can walk there")
	check(await battle.order_move(near), "somewhere nearer is in reach")
	check(unit.mp < unit.max_mp and unit.why_not("fireball") == "", "and leaves enough for the spell")
	battle.toggle_reserve("fireball")
	check(unit.reserved == "", "the same button lets go of it")
	battle.sprint = true
	unit.mp = 12.0
	unit.energy = 6.0
	battle.toggle_reserve("fireball")
	check(battle.walks.route(battle.nav.ground_below(unit.global_position + Vector3(0, 0, 4.5))).is_empty(), "sprinting leaves the energy too")
	var goal := battle.nav.ground_below(unit.global_position + Vector3(0, 0, 3.2))
	check(await battle.order_move(goal) and unit.why_not("fireball") == "", "right to the edge, has %s energy" % unit.energy)
	battle.sprint = false
	unit.mp = 5.0
	battle.refresh()
	check(unit.reserved == "", "it ends once something else has used up the movement")
	battle.toggle_reserve("fireball")
	check(unit.reserved == "", "and can't begin without enough")
	unit.mp = 12.0
	unit.energy = 10.0
	battle.toggle_reserve("fireball")
	unit.pay("fireball")
	check(unit.reserved == "", "it ends when the spell is cast")
	unit.cooldowns.clear()
	unit.mp = 12.0
	unit.energy = 10.0
	battle.toggle_reserve("fireball")
	unit.start_turn()
	check(unit.reserved == "", "and with the turn")


## Or else the program hangs as it closes.
func test_leaving_ends_searches() -> void:
	var nav := battle.nav
	battle.refresh()
	check(nav.is_searching(), "a search is at work")
	tree.root.remove_child(battle)
	check(not nav.is_searching(), "and is over once the battle is left")
	tree.root.add_child(battle)


func test_cannot_exceed_movement() -> void:
	var unit := battle.selected
	check(not await battle.order_move(Vector3(0, battle.map.ground_height(Vector3(0, 0, -18)), -18)), "a distant point is refused")
	check(unit.mp == Rules.MOVE_POINTS, "a refused move costs nothing")


func test_reach_is_round() -> void:
	var druid := wizard("druid")
	alone(druid)
	for foe in battle.living(Unit.Team.FOE):
		foe.alive = false
	var at := await bare_ground()
	await place(druid, at)
	druid.mp = 6.0
	battle.select(druid)
	await tree.create_timer(1.0).timeout
	while battle.walks.at_work > 0:
		await tree.process_frame
	var shape := battle.walks.shape
	check(battle.overlays.reach.mesh != null, "the area is drawn")
	var nearest := INF
	var furthest := 0.0
	for p in shape.edge:
		nearest = minf(nearest, flat_gap(p, at))
		furthest = maxf(furthest, flat_gap(p, at))
	check(nearest > 5.2 and furthest < 6.3, "on open ground the area is a circle, from %.1f to %.1f m" % [nearest, furthest])
	var refused := 0
	for i in range(0, shape.inside.size(), 3):
		var middle := (shape.inside[i] + shape.inside[i + 1] + shape.inside[i + 2]) / 3.0
		if battle.walks.route(middle).is_empty():
			refused += 1
	check(refused < shape.inside.size() / 3 * 0.02, "nearly everywhere inside it can be walked to, but %d of %d can't" % [refused, shape.inside.size() / 3])


## Some banks are too steep to stand on. The squares on both sides have to agree
## where the edge of the area is there, or loose bits of it are drawn on the bank.
func test_reach_is_whole_on_steep_banks() -> void:
	await go_to(Hundred.create("Bank", Hundred.Kind.WILD, 29))
	var reach := battle.nav.flood(battle.units[0].global_position, 60.0, [] as Array[Vector3])
	reach.limit = 60.0
	var view := ReachView.new(battle.map, battle.nav, reach, 99, null, [] as Array[Building])
	view.build()
	var ends := PackedVector2Array()
	for i in range(0, view.edge.size(), 6):
		var start := (view.edge[i] + view.edge[i + 1]) / 2.0
		var end := (view.edge[i + 2] + view.edge[i + 5]) / 2.0
		ends.append_array([Vector2(start.x, start.z), Vector2(end.x, end.z)])
	var loose := 0
	for i in ends.size():
		var joined := false
		for j in ends.size():
			joined = joined or (j / 2 != i / 2 and ends[i].distance_squared_to(ends[j]) < 0.0001)
		if not joined:
			loose += 1
	check(ends.size() > 100, "the area has an edge")
	check(loose == 0, "which goes all the way round, but for %d loose ends" % loose)


func test_sprint_spends_energy() -> void:
	var unit := battle.selected
	var normal := battle.walks.reach.cost.size()
	battle.toggle_sprint()
	check(battle.walks.reach.cost.size() > normal * 1.5, "sprinting reaches further")
	await battle.order_move(battle.nav.ground_below(unit.global_position + Vector3(0, 0, -4), 2.0))
	check(unit.energy < Rules.MAX_ENERGY, "sprinting uses energy")


func test_climbs_the_stairs() -> void:
	var unit := battle.selected
	lone_foe().alive = false
	await place(unit, in_house(3, 0, 6))
	unit.mp = 30.0
	battle.refresh()
	check(battle.map.level_at(unit.global_position) == 0, "starts on the ground floor")
	check(battle.cutaway.level == 0, "the upper floor is hidden")
	check(await battle.order_move(in_house(6, 3, 5)), "can walk upstairs")
	check(battle.map.level_at(unit.global_position) == 1, "ends on the upper floor")
	check(battle.cutaway.level == 1, "the upper floor is shown")


func test_units_block_doorways() -> void:
	var unit := battle.selected
	var other := battle.units[1]
	lone_foe().alive = false
	await place(unit, in_house(3, 0, 10.5))
	unit.mp = 6.0
	battle.refresh()
	var inside := in_house(3, 0, 6)
	check(not battle.nav.path_to(battle.walks.reach, inside).is_empty(), "the front door is open")
	await place(other, in_house(3, 0, 8))
	check(battle.nav.path_to(battle.walks.reach, inside).is_empty(), "someone in the doorway blocks it")


func test_walls_give_cover() -> void:
	var from := in_house(1, 1.5, 13)
	check(battle.aim.exposure(from, in_house(1, 0, 6)) == 0.0, "a solid wall blocks sight")
	check(battle.aim.exposure(from, in_house(1, 0, 10)) == 1.0, "nothing hides a unit in the open")
	var through_window := battle.aim.exposure(in_house(7, 1.5, 11), in_house(7, 0, 7))
	check(through_window > 0.0 and through_window < 1.0, "a window shows part of a unit, got %.2f" % through_window)

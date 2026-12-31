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
	battle.fallen.tend_to(two[1])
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
	await battle.do_task(1)
	await battle.do_task(1)
	check(two[0].alive and "edge of the map" in battle.hud.said(), "they are told that they can only leave at the edge")
	var edge := near_edge(3.5)
	await place(two[0], edge)
	await place(two[1], edge + Vector3.LEFT * 1.1)
	two[0].start_turn()
	# Nobody comes into view and stops them.
	battle.setup.reactions = false
	battle.refresh()
	var out := battle.nav.ground_below(edge + Vector3.RIGHT * 2.0)
	check(two[1].title in battle.previews.at(out, null), "the player is told that both can leave from there")
	await battle.order_move(out)
	check(battle.map.at_edge(two[0].global_position) and battle.fallen.tasks(two[0])[1]["reason"] == "", "at the edge they can leave")
	battle.fallen.tend_to(two[1])
	check(two[0].alive and "%s can't come back" % two[1].title in battle.hud.said(), "leaving has to be confirmed, and says who goes too")
	battle.fallen.tend_to(two[1])
	check(two[0].fled and two[1].fled and battle.over, "then both are gone, and the battle ends")
	check(battle.fallen.fates[two[1]] == Fate.COMA and battle.fallen.fates[two[0]] == Fate.UNHURT, "one in a coma and one unhurt")


## Somewhere to stand this far from the east side of the map.
func near_edge(gap: float) -> Vector3:
	for z in range(-20, 21):
		var p := battle.nav.ground_below(Vector3(battle.map.half_size - gap, 6, z))
		if battle.nav.node_at(p) >= 0:
			return p
	return Vector3.INF


func test_carried_out_while_others_fight_on() -> void:
	var two: Array[Unit] = await pair()
	var third := wizard("augur")
	third.alive = true
	battle.harm.hurt(two[1], 500)
	two[1].dying = 0
	two[1].asleep = true
	await place(two[1], near_edge(1.9))
	await place(two[0], near_edge(0.8))
	await battle.do_task(1)
	check(two[0].alive and "leaves %s behind" % two[1].title in battle.hud.said(), "nobody forgets a sleeper beside them")
	await place(two[0], near_edge(3.0))
	await battle.do_task(0)
	check(two[0].dragging == two[1], "whoever lies at the edge can be taken hold of")
	await battle.do_task(1)
	check(two[0].alive, "which means being asked again")
	await battle.do_task(1)
	await tree.process_frame
	check(two[0].fled and two[1].fled and not battle.over and not two[1].visible, "and it's near enough for both to leave")
	third.alive = false
	battle.check_over()
	check(battle.over and battle.fallen.fates[two[1]] == Fate.COMA, "so they are safe, though the others lose")


## The last button must not be under the one that ends the turn.
func test_leaving_stays_in_view() -> void:
	var two: Array[Unit] = await pair()
	two[1].alive = false
	two[1].asleep = true
	two[0].dragging = two[1]
	two[0].abilities = Beings.CLASSES["druid"]["abilities"]
	battle.refresh()
	await tree.process_frame
	var way_out: Button
	var end: Button
	for button: Button in battle.hud.find_children("*", "Button", true, false):
		if button.text == "End turn":
			end = button
		elif not button.find_children("*", "Label", true, false).filter(func(label: Label) -> bool: return "Leave with" in label.text).is_empty():
			way_out = button
	check(way_out != null and end != null and not way_out.get_global_rect().intersects(end.get_global_rect()), "whoever has many spells can still press the button to leave")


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
	battle.check_over()
	check(battle.over, "the battle ends when nobody is left standing")
	check(battle.fallen.fates[two[0]] == Fate.WOUNDED, "whoever left is safe")
	check(battle.fallen.fates[two[1]] == Fate.TAKEN, "a sleeper left behind is taken")
	check(battle.fallen.fates[third] == Fate.DEAD, "and the dying are lost")


func test_winning_saves_the_fallen() -> void:
	var two: Array[Unit] = await pair()
	battle.harm.hurt(two[1], 500)
	battle.harm.hurt(battle.living(Unit.Team.FOE)[0], 500)
	battle.check_over()
	check(battle.over and battle.fallen.fates[two[1]] == Fate.COMA, "winning saves the dying")


## How far every part of a body is from the ground straight below or above it,
## as the lowest and the highest.
func clearance(body: Unit) -> Vector2:
	var skeleton: Skeleton3D = body.figure.find_children("*", "Skeleton3D", true, false)[0]
	var found := Vector2(INF, -INF)
	for bone in skeleton.get_bone_count():
		var at := skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
		var gap := at.y - battle.nav.ground_below(at + Vector3.UP * 1.2).y
		found = Vector2(minf(found.x, gap), maxf(found.y, gap))
	return found


## Kills someone at a spot, and checks that none of them ends up under the
## ground or in the air.
func check_body(at: Vector3, facing: float, where: String) -> void:
	var body := battle.units[0]
	body.alive = true
	body.hp = body.max_hp
	body.figure.rotation = Vector3(0, facing, 0)
	await place(body, at)
	battle.harm.hurt(body, 500)
	await tree.create_timer(1.3).timeout
	var gap := clearance(body)
	check(gap.x > -0.05 and gap.y < 0.55, "%s: parts of the body are %.2f to %.2f m above the ground" % [where, gap.x, gap.y])


func test_bodies_lie_on_the_ground() -> void:
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
	lone_foe()
	var wall: Rampart
	for building in battle.map.buildings:
		if building is Rampart and (building as Rampart).steps >= 0.0:
			wall = building
	var up := wall.place.basis.get_euler().y
	for i in 4:
		await check_body(wall.place * Vector3(wall.steps + Rampart.FLIGHT / 2, 3.2, -0.9), up + i * PI / 2, "on the steps, facing %d degrees round" % (i * 90))
	for facing: float in [0.0, PI]:
		await check_body(wall.place * Vector3(wall.steps + Rampart.FLIGHT - 1.0, 0.7, -2.7), up + facing, "beside the steps, facing %d degrees round" % rad_to_deg(facing))
	await check_body(battle.map.squad_start()[0] + Vector3.UP, 0.0, "outside")
	check(battle.nav.node_at(wall.place * Vector3(wall.steps + Rampart.FLIGHT - 1.0, 0, -0.9)) < 0, "nobody can stand inside the stonework of the steps")

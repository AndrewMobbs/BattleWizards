extends BattleTest
## The heavy doors of castles, the palace and the college: opening and shutting
## them, breaking them, and what those outside do about them.


func go_to_castle(held_by := Faction.PLAYER, style := "lowland") -> void:
	var hundred := Hundred.create("Castle", Hundred.Kind.CASTLE)
	hundred.style = style
	hundred.holder = held_by
	await go_to(hundred)


func door(named: String) -> Door:
	for each in battle.siege.doors():
		if each.called == named:
			return each
	return null


func reaches(from: Vector3, to: Vector3) -> bool:
	return battle.nav.path_to(battle.nav.flood(from, 300.0, [] as Array[Vector3]), to).size() > 0


func leave_only(foes: Array[Unit]) -> void:
	for foe in battle.living(Unit.Team.FOE):
		if foe not in foes:
			foe.alive = false
			foe.collision_layer = 0


func foes_with(ability: String) -> Array[Unit]:
	return battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return foe.usual_attack() == ability)


func test_doors_begin_shut() -> void:
	for style: String in ["lowland", "palace", "college"]:
		await go_to_castle(Faction.PLAYER, style)
		var doors := battle.siege.doors()
		check(doors.size() == (1 if style == "palace" else 2), "%s has its doors, not %d" % [style, doors.size()])
		check(doors.all(func(each: Door) -> bool: return not each.is_open), "which are shut")
		check(battle.living(Unit.Team.FOE).all(func(foe: Unit) -> bool: return not reaches(battle.units[0].global_position, foe.global_position)), "and keep out everyone")
		check(battle.units.all(func(unit: Unit) -> bool: return battle.nav.node_at(unit.global_position) >= 0), "who all have somewhere to stand")


func test_player_moves_the_doors() -> void:
	await go_to_castle()
	var gate := door("gate")
	var outside := gate.front()[0] + Vector3(0, 0, 4)
	check(battle.siege.describe(gate).contains("Click to open"), "a defender is told what a click does")
	battle.click({"door": gate, "point": gate.global_position})
	while battle.busy:
		await tree.process_frame
	check(gate.is_open and reaches(battle.units[0].global_position, outside), "a click opens the gate")
	await battle.siege.move(gate)
	check(gate.is_open, "but only once a turn")
	battle.turn += 1
	await place(battle.units[0], gate.global_position)
	await battle.siege.move(gate)
	check(gate.is_open, "and not onto somebody")
	await place(battle.units[0], Vector3(0, 0, 2))
	await battle.siege.move(gate)
	check(not gate.is_open and not reaches(battle.units[0].global_position, outside), "otherwise it can be shut again")


## The gatehouse hides its own gate from nearly everywhere.
func test_signs_can_be_clicked() -> void:
	await go_to_castle()
	for gate in battle.siege.doors():
		for open: bool in [false, true]:
			await battle.siege.stand_all(open)
			for turn: float in [0.0, 1.6, 3.1, 4.7]:
				battle.rig.look_at_point(gate.global_position)
				battle.rig.rotation.y = turn
				await tree.process_frame
				await tree.process_frame
				var sign_at := battle.rig.camera.unproject_position(gate.to_global(Vector3.UP * (gate.tall + 0.4)))
				check(battle.pointer.pick(sign_at).get("door") == gate, "the sign of the %s can be clicked, turned %.1f, open %s" % [gate.called, turn, open])
				check(battle.pointer.pick(sign_at + Vector2(0, 160)).get("door") == null or not open, "and doesn't get in the way of anything else")
	await go_to_castle(Faction.WITCHFINDERS)
	check(battle.siege.doors().all(func(each: Door) -> bool: return each.get_children().all(func(child: Node) -> bool: return not child is DoorSign)), "an enemy's doors have none")


func test_doors_are_barred_to_attackers() -> void:
	await go_to_castle(Faction.WITCHFINDERS)
	var gate := door("gate")
	await battle.siege.move(gate)
	check(not gate.is_open, "nobody opens an enemy's gate")
	var unit := battle.units[0]
	check(battle.siege.tasks(unit).is_empty(), "or hacks at it from a distance")
	await place(unit, gate.front()[0])
	battle.select(unit)
	var before := unit.mp
	var tasks := battle.tasks_for(unit)
	check(tasks.size() == 1 and tasks[0]["name"] == "Hack at the gate", "but anyone beside it can hack at it")
	await battle.do_task(0)
	check(gate.hp == Door.HP - battle.siege.damage_of(unit) and unit.mp == before - Rules.HACK_COST, "which wears it down")
	gate.hp = 1
	unit.mp = Rules.HACK_COST
	await battle.do_task(0)
	check(door("gate") == null and reaches(unit.global_position, Vector3(0, 0, 0)), "until it is open for good")


func test_what_breaks_a_door() -> void:
	for each: Array in [["break_stone", 2], ["fireball", 3]]:
		await go_to_castle(Faction.WITCHFINDERS)
		var above := battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.building is Gatehouse).size()
		var at := door("gate").global_transform * Vector3(0, 1.0, 0.3)
		var casts := 0
		while door("gate") and casts < 9:
			await cast_at(each[0], at)
			casts += 1
		check(casts == each[1], "%s breaks the gate in %d, not %d" % [each[0], each[1], casts])
		check(battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.building is Gatehouse).size() == above, "and leaves the gatehouse standing")
	check(Abilities.ALL["break_stone"]["cooldown"] == 2, "a druid has to miss a turn in between")


func test_a_door_burns() -> void:
	await go_to_castle(Faction.WITCHFINDERS)
	var gate := door("gate")
	battle.fires.ignite(PackedVector3Array([gate.global_position + Vector3.UP]), 0.5, Unit.Team.WIZARDS)
	check(battle.fires.on(gate) != null and battle.fires.blazes().size() == 1, "a door catches, and nothing else")
	for i in 4:
		check(door("gate") != null, "it still stands after %d turns" % i)
		await battle.fires.burn()
	check(door("gate") == null, "and burns through in four")


func test_defenders_reach_those_at_the_door() -> void:
	for each: Array in [["lowland", "gate"], ["lowland", "postern"], ["moor", "gate"], ["moor", "postern"], ["palace", "gate"], ["college", "front door"]]:
		await go_to_castle(Faction.PLAYER, each[0])
		var target := door(each[1])
		var foe := foes_with(battle.living(Unit.Team.FOE)[-1].usual_attack())[0]
		leave_only([foe] as Array[Unit])
		await place(foe, target.front()[0])
		var magus := wizard("magus")
		var good: Array[Vector3] = []
		for id: int in battle.nav.flood(magus.global_position, 300.0, [] as Array[Vector3]).cost:
			var p := battle.nav.position_of(id)
			if p.y > 2.5 and p.distance_to(foe.global_position) < 14.0 and battle.aim.exposure_of(p + Vector3.UP * magus.eye_height(), foe) >= 0.3:
				good.append(p)
		check(good.size() >= 2, "from above the %s of %s there are %d places to strike from" % [each[1], each[0], good.size()])
		if good.is_empty():
			continue
		await place(magus, good[0])
		check(battle.aim.chance(magus, "firebolt", foe) > 0.2, "with a fair chance to hit")
		var landing := battle.aim.impact_point(magus.eye(), foe.global_position)
		check(landing.distance_to(foe.global_position) < 1.0, "and a fireball gets there too")
	check(battle.aim.exposure(Vector3(0, 1.6, 20), Vector3(0, 0, 10)) >= 0.0, "nobody leans from the ground")


func test_soldiers_hack_their_way_in() -> void:
	await go_to_castle()
	var turns := 0
	for unit in battle.living(Unit.Team.WIZARDS):
		unit.max_hp = 9999
		unit.hp = 9999
	while turns < 14 and battle.siege.shut_doors().size() == 2 and not battle.over:
		for unit in battle.living(Unit.Team.WIZARDS):
			unit.mp = 0.0
		await battle.end_turn()
		turns += 1
	check(battle.siege.shut_doors().size() == 1, "one door is down after %d turns" % turns)
	check(turns >= 4, "which takes long enough to do something about it")


func test_those_who_cannot_get_in_go_home() -> void:
	await go_to_castle()
	leave_only(foes_with("bow"))
	check(not battle.living(Unit.Team.FOE).is_empty(), "archers are left")
	var turns := 0
	while turns < 12 and not battle.over:
		for unit in battle.living(Unit.Team.WIZARDS):
			unit.mp = 0.0
		await battle.end_turn()
		turns += 1
	check(battle.over and battle.won, "and give up, as they have no blade between them: %d turns" % turns)


func test_the_garrison_stays_in() -> void:
	await go_to_castle(Faction.WITCHFINDERS)
	for foe in battle.living(Unit.Team.FOE):
		foe.alert = true
	for i in 6:
		await battle.end_turn()
	check(battle.siege.doors().size() == 2 and battle.siege.shut_doors().size() == 2, "nobody opens up to look for the squad")


func test_a_door_is_back_by_the_next_visit() -> void:
	await go_to_castle(Faction.WITCHFINDERS)
	battle.map.remove([door("gate")] as Array[Piece])
	battle.leave_marks()
	await go_to(battle.setup.hundred)
	check(door("gate") != null and door("gate").hp == Door.HP, "there is a new gate")

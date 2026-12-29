extends BattleTest
## The college at Caer Luan: ways in and between its houses, what falls, and
## fighting for it.


func go_to_college(held_by := Faction.PLAYER) -> CollegeMap:
	var hundred := Hundred.create("Caer Luan", Hundred.Kind.CASTLE)
	hundred.style = "college"
	hundred.holder = held_by
	await go_to(hundred)
	return battle.map as CollegeMap


func reaches(from: Vector3, to: Vector3, within := 500.0) -> bool:
	return battle.nav.path_to(battle.nav.flood(from, within, [] as Array[Vector3]), to).size() > 0


## A place in the houses, from their back left corner.
func indoors(x: float, z: float, storey := 0) -> Vector3:
	return CollegeMap.HOUSE_AT + Vector3(x, storey * Building.STOREY, z)


func test_college_ways_in() -> void:
	var college := await go_to_college()
	await open_doors()
	var bank := Vector3(0, 0, 14)
	var shore := Vector3(0, 0, -30)
	check(reaches(bank, indoors(15, 15), 20.0), "over the causeway and in at the front door")
	check(reaches(shore, indoors(15, 3), 16.0), "over the footbridge and in through the bell tower")
	for each in CollegeHouse.THROUGH:
		var x := each.x * 2 + 1.0
		check(reaches(indoors(x, 7.4, each.y), indoors(x, 10.6, each.y), 6.0), "through the double wall at %s" % each)
	for house in 2:
		var flight: Vector2 = CollegeHouse.FLIGHTS[house]
		var z := 7.0 if house == 0 else 11.0
		for storey in 2:
			check(reaches(indoors(flight.x - 0.8, z, storey), indoors(flight.x + flight.y + 0.8, z, storey + 1), 9.0), "straight up the stairs of house %d from storey %d" % [house, storey])
	for side: float in [-1.0, 1.0]:
		for storey in 3:
			var room := Vector3(side * 15.5, storey * 3.0, -0.5)
			check(reaches(indoors(15 + side * 9, 13, storey), room, 14.0), "into the tower on side %d, storey %d" % [side, storey])
			check(college.whereabouts(room) == ("in the tower" if storey == 0 else "upstairs in the tower"), "which has a name")
	check(college.whereabouts(indoors(15, 15)) == "in the college", "as the houses have")


## Nowhere on any floor may be cut off by the furniture or the walls.
func test_college_rooms_are_open() -> void:
	var college := await go_to_college()
	var all := battle.nav.flood(battle.units[0].global_position, 500.0, [] as Array[Vector3])
	var cut_off := PackedStringArray()
	for storey in 3:
		var found := 0
		for x in range(1, 60):
			for z in range(1, 36):
				var p := indoors(x / 2.0, z / 2.0, storey)
				var id := battle.nav.node_at(p, 0.15)
				if id >= 0 and all.cost.has(id):
					found += 1
				elif id >= 0:
					cut_off.append(str(Vector3(x / 2.0, storey, z / 2.0)))
		check(found > 700, "there is room to move on storey %d: %d places" % [storey, found])
	check(cut_off.is_empty(), "nowhere is cut off, but %s" % " ".join(cut_off))
	for x in range(-30, 31, 3):
		for z in range(-30, 31, 3):
			var p := Vector3(x, 0, z)
			p.y = college.surface_height(p)
			check(not college.is_deep(p) or battle.nav.node_at(p) < 0, "nobody walks in the lake")
	check(college.is_deep(Vector3(8, 0, 6)) and college.is_deep(Vector3(-18, 0, -12)), "which is deep on every side")


func test_college_holds_when_the_bridge_falls() -> void:
	var college := await go_to_college()
	await open_doors()
	var shore := Vector3(0, 0, -30)
	var spans := college.pieces.filter(func(piece: Piece) -> bool: return piece.called == "footbridge")
	college.remove(Array(spans, TYPE_OBJECT, "StaticBody3D", Piece))
	await battle.harm.ground_changed(Vector3(0, 0, -25), 6.0)
	check(not reaches(shore, indoors(15, 3), 16.0), "without the footbridge nobody gets to the back door")
	for i in 3:
		await cast_at("fireball", Vector3(0, 0.2, 6))
	check(reaches(Vector3(0, 0, 14), indoors(15, 15)), "but the causeway can't be broken")
	battle.leave_marks()
	await go_to(battle.setup.hundred)
	check(battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.called == "footbridge").size() == spans.size(), "and the footbridge is back by the next visit")


func test_college_can_be_broken() -> void:
	var college := await go_to_college()
	var wall = college.pieces.filter(func(piece: Piece) -> bool: return piece.building is CollegeHouse and piece.level == 0 and piece.outwards.z > 0.5 and piece.position.x > 5.0)[0]
	var above = college.pieces.filter(func(piece: Piece) -> bool: return piece.support == wall)[0]
	await place(battle.units[0], Vector3(0, 0, 20))
	var gone := func(piece: Variant) -> bool: return not is_instance_valid(piece) or piece.is_queued_for_deletion()
	var spot := (wall as Piece).global_position + Vector3(0, 1.4, 0.5)
	var needed := 0
	while needed < 8 and not gone.call(wall):
		await cast_at("fireball", spot)
		needed += 1
	check(needed >= 2 and needed < 8, "it takes several fireballs to breach, not %d" % needed)
	check(gone.call(above), "and what stood on it comes down")
	check(not college.pieces.any(func(piece: Piece) -> bool: return piece.support != null and not is_instance_valid(piece.support)), "nothing is left in mid air")


func test_college_defended() -> void:
	var college := await go_to_college()
	await open_doors()
	check(battle.living(Unit.Team.WIZARDS).all(func(u: Unit) -> bool: return college.building_at(u.global_position) is CollegeHouse), "the squad waits inside")
	check(battle.living(Unit.Team.FOE).all(func(u: Unit) -> bool: return not college.building_at(u.global_position) and not college.is_deep(u.global_position)), "and the enemy on the shore")
	for unit in battle.living(Unit.Team.FOE):
		check(reaches(unit.global_position, battle.units[0].global_position), "from where everyone can get in")
	for unit in battle.living(Unit.Team.WIZARDS):
		unit.max_hp = 9999
		unit.hp = 9999
	var within := func(u: Unit) -> bool: return college.building_at(u.global_position) != null
	var turns := 0
	while turns < 12 and not battle.over and battle.living(Unit.Team.FOE).filter(within).size() < 2:
		for unit in battle.living(Unit.Team.WIZARDS):
			unit.mp = 0.0
		await battle.end_turn()
		turns += 1
	check(battle.living(Unit.Team.FOE).filter(within).size() >= 2, "they storm it, though nobody comes out: %d turns" % turns)


func test_college_opens_to_view() -> void:
	var college := await go_to_college()
	var house := college.buildings[college.main_building]
	var foe := lone_foe()
	foe.global_position = indoors(15, 4, 1)
	foe.spotted = true
	battle.refresh()
	check(house in college.opened and foe.visible, "the house opens for an enemy on the first floor")
	check(not college.opened[house]["cut"].is_empty(), "with whatever is in the way left out")
	battle.selected = null
	foe.global_position = Vector3(15.5, 6.0, -0.5)
	battle.refresh()
	check(college.building_at(foe.global_position) in college.opened and foe.visible, "and a tower for one at the top of it")

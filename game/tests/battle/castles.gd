extends BattleTest
## Castles, the palace and the watchtower: ways in, views and defenders.


func reaches(from: Vector3, to: Vector3, within: float) -> bool:
	return battle.nav.path_to(battle.nav.flood(from, within, [] as Array[Vector3]), to).size() > 0


func test_castle_ways_in() -> void:
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
	await open_doors()
	var outside := Vector3(0, 0, 26)
	check(reaches(outside, Vector3(0, 0, 2), 26.0), "in through the gate")
	for x: float in [-1.0, 1.0]:
		check(reaches(outside, Vector3(14.2 * x, 6.0, -8), 75.0), "up the steps to the walls on side %d" % x)
		check(reaches(Vector3(14.2 * x, 6.0, -1), Vector3(8 * x, 6.0, 9.6), 24.0), "round the corner tower on side %d" % x)
	check(reaches(outside, Vector3(-2, 0, -14), 60.0), "into the great hall")
	check(reaches(Vector3(-28.5, 0, -16.5), Vector3(-11.5, 0, -16.5), 19.0), "over the footbridge and in at the postern")
	check(battle.nav.node_at(Vector3(23.5, battle.map.bed, -4)) < 0 or not reaches(outside, Vector3(23.5, battle.map.bed, -4), 90.0), "nobody walks through the moat")
	check(not battle.map.is_soft(Vector3(23.5, 0, -4)), "and nothing grows in it")


func go_to_palace() -> PalaceMap:
	var castle := Hundred.create("Castle", Hundred.Kind.CASTLE)
	castle.style = "palace"
	castle.holder = Faction.FOE
	await go_to(castle)
	return battle.map as PalaceMap


func test_palace_ways_in() -> void:
	var palace: PalaceMap = await go_to_palace()
	await open_doors()
	var bank := palace.squad_start()[3]
	var on_wall := func(side: int, metres: float, height: float) -> Vector3:
		return palace._along(PalaceMap.OUTLINE[side], PalaceMap.OUTLINE[(side + 1) % 7], metres, 1.2, height).origin
	var yard := Vector3(4, 0, 0.5)
	var plaza := Vector3(-4.2, 3, -9)
	check(reaches(bank, Vector3(24.5, 0, 9.5), 32.0), "over the first bridge to the outwork")
	check(not reaches(bank, yard, 32.0) and reaches(bank, yard, 60.0), "round the bend and in at the gate")
	check(reaches(yard, plaza, 22.0), "up the ramp to the upper ward")
	check(reaches(plaza, palace._school.place * Vector3(8.6, 0, 3.7), 16.0), "into the school, and across the circle")
	check(reaches(yard, on_wall.call(1, 10.0, 6.0), 32.0) and reaches(yard, on_wall.call(0, 5.0, 6.0), 45.0), "up to the south walls and round the corner")
	check(reaches(yard, on_wall.call(4, 8.0, 6.0), 55.0) and reaches(yard, on_wall.call(3, 6.0, 6.0), 85.0), "up to the east walls and round the corner")
	check(reaches(plaza, on_wall.call(6, 12.0, 9.0), 45.0) and reaches(plaza, on_wall.call(5, 10.0, 9.0), 60.0), "up to the high walls and round the corner")
	check(reaches(plaza, Vector3(-6.5, 3, -19.9), 24.0) and reaches(yard, Vector3(11.7, 0, -12.8), 30.0), "into the other two houses")
	check(palace.whereabouts(palace._school.place * Vector3(8.6, 0, 3.7)) == "in the school of dark magic", "which has a name")
	for foe in battle.living(Unit.Team.FOE):
		check(reaches(bank, foe.global_position, 200.0), "everyone can be got at")


## Goes through each door and up each flight of steps, and looks for floors that
## nobody could get to.
func check_ways(where: String) -> void:
	var map := battle.map
	var nav := battle.nav
	var all := nav.flood(battle.living(Unit.Team.WIZARDS)[0].global_position, 500.0, [] as Array[Vector3])
	for building in map.buildings:
		for door in building.doors:
			var way := building.section_at(door.x, door.y, 0.0)
			var out := 1.0 if door.x % 2 == 1 else -1.0
			check(reaches(way * Vector3(0, 0, out * 1.2), way * Vector3(0, 0, -out * 1.2), 3.2), "%s: a way through door %s of the %s" % [where, door, building.called])
		var wall := building as Rampart
		if wall and wall.postern >= 0:
			var way := wall._place_for(wall.postern, 0)
			check(reaches(way * Vector3(0, 0, 2.2), way * Vector3(0, 0, -2.2), 5.5), "%s: through the postern" % where)
		if wall and wall.steps >= 0.0:
			var foot := wall.place * Vector3(wall.steps - 0.9, 0, -0.9)
			var head := wall.place * Vector3(wall.steps + Rampart.FLIGHT + 0.6, wall.top() * Building.STOREY, 0.4)
			check(reaches(foot, head, 14.5), "%s: straight up the steps to the wall from %s" % [where, foot.snappedf(0.1)])
		if building.floors and building.get_script() == Building:
			for above in range(1, building.storeys):
				var foot := building.place * Vector3(building.stairs.x - 0.8, (above - 1) * Building.STOREY, 1.05)
				var head := building.place * Vector3(building.stairs.x + building.stairs.y + 0.8, above * Building.STOREY, 1.05)
				check(reaches(foot, head, 9.0), "%s: straight up the stairs of the %s" % [where, building.called])
		# Nowhere on a floor or a wall walk is cut off.
		var cut_off := 0
		var wide := building.size()
		var storeys := [wall.top()] if wall else range(building.storeys if building.get_script() == Building else 0)
		for storey: int in storeys:
			for x in range(1, int(wide.x)):
				for z in range(1, int(wide.y)):
					var p := building.place * Vector3(x, storey * Building.STOREY, z)
					var id := nav.node_at(p, 0.15)
					cut_off += int(id >= 0 and not all.cost.has(id) and (building.floors or storey == 0 or wall != null))
		check(cut_off == 0, "%s: %d places in the %s are cut off" % [where, cut_off, building.called])


func test_ways_are_clear() -> void:
	var palace: PalaceMap = await go_to_palace()
	await open_doors()
	check_ways("palace")
	# Nor is any of the ground within its walls.
	var all := battle.nav.flood(palace.squad_start()[0], 500.0, [] as Array[Vector3])
	var cut_off := PackedStringArray()
	for x in range(-24, 21):
		for z in range(-28, 13):
			var p := Vector3(x, 0, z)
			p.y = palace.surface_height(p)
			var id := battle.nav.node_at(p, 0.3)
			if PalaceMap.metres_outside(PalaceMap.OUTLINE, Vector2(x, z)) < -0.5 and id >= 0 and not all.cost.has(id):
				cut_off.append("%d,%d" % [x, z])
	check(cut_off.is_empty(), "palace: the ground is cut off at %s" % " ".join(cut_off))
	for hundred in Hundred.examples():
		# The floors of the redcap's tower have fallen in, and are meant to have.
		if hundred.style != "palace" and hundred.lair != "redcap":
			await go_to(hundred)
			await open_doors()
			check_ways(hundred.title)


func test_palace_ravine() -> void:
	var palace: PalaceMap = await go_to_palace()
	var bank := palace.squad_start()[3]
	var ledge := Vector3(-11.6, 0, 11.6)
	check(battle.nav.node_at(ledge) >= 0 and not reaches(bank, ledge, 500.0), "nobody gets across the ravine to the ledge below the walls")
	check(not reaches(ledge, Vector3(-9.4, 0, 6.6), 500.0), "nor in from there")
	check(absf(palace.surface_height(Vector3(5, 0, 16)) - palace.bed) < 1.5, "the ravine is deep")
	for piece: Piece in palace.pieces.duplicate():
		if piece.called == "bridge":
			await cast_at("fireball", piece.global_position)
			break
	check(palace.pieces.any(func(piece: Piece) -> bool: return piece.called == "bridge"), "one fireball doesn't bring down the bridge")
	var spans := palace.pieces.filter(func(piece: Piece) -> bool: return piece.called == "bridge")
	var first := spans.filter(func(piece: Piece) -> bool: return piece.global_position.z > PalaceMap.BRIDGES[1].y)
	palace.remove(Array(first, TYPE_OBJECT, "StaticBody3D", Piece))
	await battle.harm.ground_changed(Vector3(25.4, 0, 17), 8.0)
	for within: Vector3 in [Vector3(24.5, 0, 9.5), Vector3(4, 0, 0.5)]:
		check(not reaches(bank, within, 500.0), "without the first bridge there is no way to %s" % within)
	battle.leave_marks()
	check(not battle.setup.hundred.ruined.is_empty(), "the bridge is down when they leave")
	await go_to(battle.setup.hundred)
	check(battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.called == "bridge").size() == spans.size(), "and rebuilt by the next visit")


func test_bridges_hold() -> void:
	await go_to_palace()
	for i in range(0, PalaceMap.BRIDGES.size(), 2):
		var from := PalaceMap.BRIDGES[i]
		var to := PalaceMap.BRIDGES[i + 1]
		var along := (to - from).normalized()
		var lowest := INF
		for step in range(-8, int(from.distance_to(to) * 10) + 9):
			for side: float in [-1.3, -0.7, 0.0, 0.7, 1.3]:
				var p := from + along * step * 0.1 + along.orthogonal() * side
				lowest = minf(lowest, battle.nav.ground_below(Vector3(p.x, 0.1, p.y)).y)
		check(lowest > -0.35, "there is no gap to fall through on bridge %d, but it is %.2f m deep" % [i / 2 + 1, -lowest])


func test_out_of_the_water() -> void:
	var palace: PalaceMap = await go_to_palace()
	var fallen := battle.units[0]
	alone(fallen)
	var over := Vector3(25.4, 0.1, 17.0)
	check(palace.is_deep(Vector3(25.4, 0, 17)) and not palace.is_deep(palace.squad_start()[0]), "the ravine is full of water")
	for x in range(-30, 31, 3):
		for z in range(-30, 31, 3):
			var p := Vector3(x, 0, z)
			p.y = palace.surface_height(p)
			check(not palace.is_deep(p) or battle.nav.node_at(p) < 0, "nobody stands in it")
	for piece: Piece in palace.pieces.duplicate():
		if piece.called == "bridge" and piece.global_position.distance_to(over) < 5.0:
			palace.pieces.erase(piece)
			piece.queue_free()
	fallen.global_position = over
	await battle.harm.ground_changed(over, 6.0)
	check(fallen.hp < fallen.max_hp and fallen.alive, "falling in hurts, but not to death")
	check(not palace.is_deep(fallen.global_position) and reaches(palace.squad_start()[3], fallen.global_position, 90.0), "and they climb out where they can walk on")
	fallen.start_turn()
	check(fallen.mp < fallen.max_mp, "but slowly")


func test_watchtower() -> void:
	var palace: PalaceMap = await go_to_palace()
	var tower := palace._watch
	var outwork := Vector3(24.5, 0, 9.5)
	var top := palace.lookouts()
	top = top.slice(0, 2)
	for at in top:
		check(battle.nav.node_at(at) >= 0, "there is room to stand on top")
		check(reaches(outwork, at, 40.0), "and a stair to it")
	check(battle.map.level_at(top[0]) == 2 and battle.map.whereabouts(top[1]) == "upstairs in the watchtower", "people can say where that is")
	var up := battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return tower.level_at(foe.global_position) == 2)
	check(up.size() == 2, "two of the enemy keep watch there, not %d" % up.size())
	var bank := battle.nav.ground_below(Vector3(25.4, 3, 23))
	check(up.any(func(foe: Unit) -> bool: return battle.aim.exposure(foe.eye(), bank) > 0.3), "over the head of the bridge")
	var foot: Piece = palace.pieces.filter(func(piece: Piece) -> bool: return piece.building == tower and piece.level == 0)[0]
	check(await casts_to_break(foot, tower.place * Vector3(0, 1.2, -tower.radius)) == 3, "three casts bring it down")
	check(up.all(func(foe: Unit) -> bool: return foe.hp < foe.max_hp and foe.global_position.y < 3.0), "and them with it")


func test_gate_balcony() -> void:
	var palace: PalaceMap = await go_to_palace()
	var gate: Gatehouse = palace.buildings.filter(func(building: Building) -> bool: return building is Gatehouse)[0]
	var guards := battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return gate.lookouts(Vector3.ZERO).any(func(at: Vector3) -> bool: return at.distance_to(foe.global_position) < 0.6))
	check(guards.size() == 2, "two of the enemy stand over the gate, not %d" % guards.size())
	var bank := palace.squad_start()[4]
	for foe: Unit in guards:
		check(not foe.ability(foe.abilities[0]).get("melee", false), "who fight from a distance")
		check(foe.facing().dot(foe.global_position.direction_to(bank)) > 0.7, "and look towards the bridge")
		check(reaches(Vector3(4, 0, 0.5), foe.global_position, 60.0), "and can be reached from the yard")
		for at: Vector3 in [Vector3(25.4, 0, 17), Vector3(25, 0, 9.5)]:
			check(battle.aim.exposure(foe.eye(), battle.nav.ground_below(at + Vector3.UP)) > 0.3, "and can see the first bridge and the outwork")
	await battle.end_turn()
	check(guards.all(func(foe: Unit) -> bool: return foe.alert or foe.facing().dot(foe.global_position.direction_to(bank)) > 0.6), "and go on looking")


## From the walk on one side, through both rooms and over the balcony, to the walk
## on the other. The distances are too short for any other way round.
func test_through_the_gatehouse() -> void:
	for style: String in ["lowland", "moor", "palace"]:
		var hundred := Hundred.create("Castle", Hundred.Kind.CASTLE)
		hundred.style = style
		await go_to(hundred)
		var gate: Gatehouse = battle.map.buildings.filter(func(building: Building) -> bool: return building is Gatehouse)[0]
		var up := Gatehouse.BALCONY * Building.STOREY
		var middle := Gatehouse.WIDE / 2
		var balcony := gate.place * Vector3(middle, up, Gatehouse.DEEP - 0.8)
		for side: float in [-1.0, 1.0]:
			var room := gate.place * Vector3(middle + side * 3.3, up, Gatehouse.DEEP / 2)
			var walk := gate.place * Vector3(middle + side * (middle + 1.2), up, 1.8)
			check(reaches(walk, room, 6.0), "%s: from the wall into the room on side %d" % [style, side])
			check(reaches(room, balcony, 7.0), "%s: and from there to the balcony" % style)
		check(reaches(gate.place * Vector3(-1.2, up, 1.8), gate.place * Vector3(Gatehouse.WIDE + 1.2, up, 1.8), 20.0), "%s: and right through, from wall to wall" % style)


## A place on the stair, so many times round from its foot.
func on_stair(tower: WatchTower, turns: float) -> Vector3:
	return tower.place * (Vector3(sin(turns * TAU), 0, cos(turns * TAU)) + Vector3.UP * turns * Building.STOREY)


func test_tower_opens() -> void:
	var palace: PalaceMap = await go_to_palace()
	var tower := palace._watch
	var druid := wizard("druid")
	battle.select(druid)
	await tree.process_frame
	check(not tower.opened, "it is whole while nobody is near")
	druid.global_position = on_stair(tower, 0.4)
	var foes := battle.living(Unit.Team.FOE)
	foes[0].global_position = on_stair(tower, 1.4)
	foes[0].spotted = true
	battle.refresh()
	await tree.process_frame
	check(tower.opened, "it opens for someone on the stair")
	check(foes[0].visible and druid.visible, "who can see the storey above without changing the floors shown")
	var towards := tower.place.origin.direction_to(battle.rig.camera.global_position)
	towards = Vector3(towards.x, 0, towards.z).normalized()
	check(tower.is_cut(tower.place.origin + towards * 2.5 + Vector3.UP), "the wall towards the camera is gone")
	check(not tower.is_cut(tower.place.origin - towards * 2.5 + Vector3.UP), "and the one behind isn't")
	battle.select(wizard("magus"))
	await tree.process_frame
	check(tower.opened, "it stays open for an enemy who can be seen on the stair")
	foes[0].spotted = false
	druid.global_position = wizard("magus").global_position + Vector3(1, 0, 1)
	await tree.process_frame
	check(not tower.opened, "and closes after them")


func castle_towers() -> Array:
	return battle.map.buildings.filter(func(building: Building) -> bool: return building is WatchTower)


## A place behind the battlements of a tower, a turn from the head of its stair.
func on_roof(tower: WatchTower, turn: float) -> Vector3:
	return tower.place * (Vector3(sin(turn), 0, cos(turn)) * 2.5 + Vector3.UP * tower.storeys * Building.STOREY)


func test_castle_tower_stairs() -> void:
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
	await open_doors()
	var towers := castle_towers()
	check(towers.size() == 4, "every corner tower has a stair")
	var flood: NavField.Reach = battle.nav.flood(battle.map.squad_start()[3], 200.0, [] as Array[Vector3])
	for tower: WatchTower in towers:
		for turn: float in [0.8, 2.5, 4.0, 5.5]:
			check(battle.nav.path_to(flood, on_roof(tower, turn)).size() > 0, "people can walk up to its roof, and all round it")
			check(battle.map.building_at(on_roof(tower, turn)) == tower, "which isn't taken for the wall it stands over")
	var tower: WatchTower = towers[3]
	check(battle.map.level_at(on_roof(tower, 2.5)) == 3 and battle.map.whereabouts(on_roof(tower, 2.5)) == "upstairs in the tower", "and say where they are")
	var foe := lone_foe()
	await place(foe, Vector3(-14, 0, 30))
	var magus := wizard("magus")
	await place(magus, tower.lookouts(foe.global_position)[0])
	check(battle.aim.exposure(magus.eye(), foe.global_position) > 0.3, "and see out over the moat")
	check(battle.aim.exposure(foe.eye(), magus.global_position) < 0.9, "from behind battlements")
	var stair: Piece = battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.building == tower and piece.level == 2)[0]
	await place(wizard("druid"), Vector3(-9, 0, 5))
	check(await casts_to_break(stair, tower.place * Vector3(0, 7.2, tower.radius)) == 3, "three casts bring down the stair")
	check(magus.hp < magus.max_hp and magus.global_position.y < 7.0, "and whoever is on the roof")


## Those of the enemy who are up on the walls or towers.
func on_the_walls() -> Array[Unit]:
	return battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return foe.on_wall)


func test_archers_man_the_walls() -> void:
	for style: String in ["lowland", "moor"]:
		var hundred := Hundred.create("Castle", Hundred.Kind.CASTLE)
		hundred.style = style
		await go_to(hundred)
		var guards := on_the_walls().filter(func(foe: Unit) -> bool: return foe.watching != Vector3.INF)
		check(guards.size() >= 3, "%s: archers hold the battlements, %d of them" % [style, guards.size()])
		var ways := (battle.map as CastleMap).approach()
		for foe: Unit in guards:
			check(foe.class_id == "archer", "%s: nobody goes up there without a bow" % style)
			var seen := ways.filter(func(at: Vector3) -> bool: return battle.aim.exposure(foe.eye(), at) > 0.5).size()
			check(seen >= 2, "%s: each covers the causeway, and not %d places on it" % [style, seen])
			check(guards.all(func(other: Unit) -> bool: return other == foe or other.global_position.distance_to(foe.global_position) > 1.0), "%s: each has a gap of their own" % style)
			check(battle.aim.exposure(ways[0] + Vector3.UP * Senses.EYE, foe.global_position) < 0.5, "%s: and stands behind the battlements" % style)
	check((battle.map as CastleMap).approach().size() > 0, "the way in is known")
	await go_to_palace()
	check((battle.map as CastleMap).approach().is_empty(), "the palace has lookouts of its own instead")


func test_fog_in_the_gate_is_no_way_past_the_walls() -> void:
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
	var archer: Unit = on_the_walls()[0]
	for foe in battle.living(Unit.Team.FOE):
		if foe != archer and foe not in on_the_walls().slice(0, 4):
			foe.alive = false
			foe.collision_layer = 0
	var magus := wizard("magus")
	alone(magus)
	await cast_at("fog", Vector3(0, 0, 11.5))
	await place(magus, Vector3(0, 0, 22.5))
	magus.hp = magus.max_hp * 20
	for foe in on_the_walls():
		foe.nerve.fill(1000.0)
	for i in 4:
		await battle.end_turn()
		for foe in on_the_walls():
			check(battle.warband.is_on_wall(foe.global_position), "they stay up there on turn %d" % battle.turn)
	check(magus.hp < magus.max_hp * 20, "and shoot at whoever crosses the causeway")
	for foe in on_the_walls():
		check(battle.warband.keeps_to_wall(foe), "as they mean to")
	for foe in on_the_walls().slice(1):
		foe.alive = false
	check(not battle.warband.keeps_to_wall(archer), "until most of the enemy are gone")


func test_castle_towers_open_alone() -> void:
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
	var towers := castle_towers()
	var tower: WatchTower = towers[3]
	var druid := wizard("druid")
	lone_foe()
	battle.select(druid)
	druid.global_position = tower.place * (Vector3(sin(2.5), 0, cos(2.5)) + Vector3.UP * (2.0 + 2.5 / TAU) * Building.STOREY)
	battle.refresh()
	check(towers.filter(func(other: WatchTower) -> bool: return other.opened) == [tower], "only the tower that someone is in opens")
	var towards := tower.place.origin.direction_to(battle.rig.camera.global_position)
	towards = Vector3(towards.x, 0, towards.z).normalized()
	check(tower.is_cut(tower.place.origin + towards * 3.0 + Vector3.UP * 7.0), "round the stair")
	check(not tower.is_cut(tower.place.origin + towards * 3.0 + Vector3.UP * 4.0), "but not below, where it is solid")
	druid.global_position = tower.place * Vector3(4.2, 0, 0)
	battle.refresh()
	check(not tower.opened, "nor for someone at its foot")


func test_pointed_towers_are_solid() -> void:
	var hundred := Hundred.create("Castle", Hundred.Kind.CASTLE)
	hundred.style = "moor"
	await go_to(hundred)
	check(castle_towers().is_empty() and battle.map.buildings.filter(func(building: Building) -> bool: return building is RoundTower).size() == 4, "towers with pointed roofs have no stair")


func test_house_opens() -> void:
	var map := battle.map
	var house := map.building_at(in_house(3, 0.3, 3))
	var above := lone_foe()
	battle.refresh()
	check(house not in map.opened, "a house is whole while nobody is seen in it")
	above.global_position = in_house(9, 3, 3)
	above.spotted = true
	battle.refresh()
	check(house in map.opened and map.opened[house]["level"] == 1, "it opens as far as the storey of an enemy who is spotted")
	check(above.visible, "who can be seen at once")
	var eye := battle.rig.camera.global_position
	var walls := map.pieces.filter(func(piece: Piece) -> bool: return piece.building == house and piece.level == 1 and piece.outwards != Vector3.ZERO)
	var facing := func(piece: Piece) -> bool:
		return piece.outwards.dot(Vector3(eye.x - piece.global_position.x, 0, eye.z - piece.global_position.z).normalized()) > 0.1
	check(walls.any(facing) and walls.all(func(piece: Piece) -> bool: return not facing.call(piece) or piece.hidden_by_cutaway), "walls towards the camera are left out")
	check(walls.any(func(piece: Piece) -> bool: return not piece.hidden_by_cutaway), "and those behind stay")
	check(map.pieces.all(func(piece: Piece) -> bool: return piece.building != house or piece.level < 2 or piece.hidden_by_cutaway), "the roof is off")
	var hinted := func(piece: Piece) -> bool: return piece.is_visible_in_tree() and piece.get_children().any(func(look: Node) -> bool: return look is MeshInstance3D and look.visible and look.material_override == Masonry.material("cut_outline"))
	check(walls.all(func(piece: Piece) -> bool: return hinted.call(piece) == piece.hidden_by_cutaway), "an outline shows where the missing walls stand")
	var top := map.pieces.filter(func(piece: Piece) -> bool: return piece.building == house and piece.level == 2)
	check(top.any(hinted) and top.all(func(piece: Piece) -> bool: return piece.visible != piece.indoors), "and the roof, but not the floor of the loft")
	await battle.physics_settled()
	check(battle.pointer.pick(battle.rig.camera.unproject_position(above.global_position + Vector3.UP)).get("unit") == above, "and they can be clicked on")
	battle.cutaway.step(-1)
	check(house not in map.opened, "choosing a floor by hand closes it")
	battle.cutaway.step(5)
	check(house in map.opened, "until the choice is given up")
	above.spotted = false
	battle.refresh()
	check(house not in map.opened and not walls[0].hidden_by_cutaway, "it closes when they are lost from sight")
	check(not walls.any(hinted) and walls[0].get_children().all(func(look: Node) -> bool: return not look is MeshInstance3D or look.material_override == Masonry.material("scenery")), "and is drawn whole again")


func test_wall_walks_stay() -> void:
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
	for foe in battle.living(Unit.Team.FOE):
		foe.spotted = true
	battle.refresh()
	check(battle.map.opened.keys().all(func(building: Building) -> bool: return building.has_rooms()), "walls and towers aren't taken apart for people standing on them")


## The wizard stands on the steps up to a castle wall, and the camera looks over
## it at the ground outside.
func test_reach_up_the_wall_steps() -> void:
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
	var druid := wizard("druid")
	alone(druid)
	var wall: Rampart = battle.map.buildings.filter(func(building: Building) -> bool: return building is Rampart and building.steps >= 0.0)[0]
	var look_over := func() -> void:
		battle.rig.look_at_point(wall.place * Vector3(wall.steps + 5.0, 0, 5.0))
		battle.rig.yaw = atan2(-wall.place.basis.z.x, -wall.place.basis.z.z)
		battle.rig.tilt = 0.85
		battle.rig.distance = 22.0
		await drawn()
	# Not its very edge, which the drawing of the steps overlaps.
	var is_walk := func(p: Vector3) -> bool: return wall.distance_to(p) == 0.0 and wall.depth_inside(p) > 0.6 and p.y > 6.0
	druid.global_position = battle.nav.ground_below(wall.place * Vector3(wall.steps + 5.0, 6.5, -0.9))
	await battle.physics_settled()
	battle.select(druid)
	await look_over.call()
	check(wall not in battle.cutaway.blocking, "a wall whose top is in reach is shown whole")
	check(Array(battle.walks.shape.inside).any(is_walk), "with the movement area along it")
	var cut := 0
	var seen := 0
	var points := battle.walks.shape.inside
	for i in range(0, points.size(), 3):
		for share: Vector3 in [Vector3(1, 0, 0), Vector3(0.6, 0.2, 0.2), Vector3(0.2, 0.6, 0.2), Vector3(0.2, 0.2, 0.6)]:
			var p := wall.place.affine_inverse() * (points[i] * share.x + points[i + 1] * share.y + points[i + 2] * share.z)
			var along := p.x - wall.steps
			if p.z < -0.1 and p.z > -1.7 and along > 0.2 and along < Rampart.FLIGHT - 0.1 and p.y > along * 0.75 - 0.3:
				seen += 1
				# The top of the step there. See Rampart._steps.
				if p.y < (int(along * 3.0) + 0.6) * 0.25 + 0.04:
					cut += 1
	check(seen > 50 and cut == 0, "no step cuts through it: %d of %d places" % [cut, seen])

	battle.cutaway.step(-10)
	await drawn()
	check(not Array(battle.walks.shape.inside).any(is_walk), "it isn't drawn in mid air when the wall is hidden by hand")
	battle.cutaway.step(10)
	druid.mp = 1.0
	druid.global_position = battle.nav.ground_below(wall.place * Vector3(wall.steps - 3.0, 0.5, -3.0))
	await battle.physics_settled()
	battle.refresh()
	await look_over.call()
	check(wall in battle.cutaway.blocking, "a wall that is out of reach is still cut down to look past it")


## Waits for the view to settle and the movement area to be drawn.
func drawn() -> void:
	var until := Time.get_ticks_msec() + 500
	while Time.get_ticks_msec() < until or battle.walks.at_work > 0:
		await tree.process_frame


func test_range_on_a_wall() -> void:
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
	await open_doors()
	var magus := wizard("magus")
	var walk := Array(battle.nav.flood(battle.map.squad_start()[3], 500.0, [] as Array[Vector3]).cost.keys()).map(battle.nav.position_of).filter(func(p: Vector3) -> bool:
		var building := battle.map.building_at(p + Vector3.UP * 0.1)
		return building is Rampart and p.y > 5.5 and p.y < 6.5)
	check(not walk.is_empty(), "the wall can be walked on")
	await place(magus, walk[walk.size() / 2])
	battle.select(magus)
	for id: String in ["strike", "firebolt"]:
		battle.choose_ability(id)
		var points: PackedVector3Array = battle.overlays.spell_range.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		check(not points.is_empty(), "the reach of %s shows on a wall" % id)
		var torn := 0
		for i in range(0, points.size(), 3):
			for k in 3:
				var side := points[i + k] - points[i + (k + 1) % 3]
				if absf(side.y) > 1.5 + 1.5 * Vector2(side.x, side.z).length():
					torn += 1
		check(torn == 0, "and doesn't hang down over the edge")
		if id == "strike":
			check(Array(points).all(func(p: Vector3) -> bool: return absf(p.y - magus.global_position.y) < 1.0), "a sword's is only drawn along the top")


func test_tower_clicks() -> void:
	var palace: PalaceMap = await go_to_palace()
	var tower := palace._watch
	var druid := wizard("druid")
	var foe := battle.living(Unit.Team.FOE)[0]
	foe.spotted = true
	battle.select(druid)
	druid.global_position = on_stair(tower, 0.35)
	foe.global_position = on_stair(tower, 1.5)
	battle.rig.distance = 15.0
	battle.rig.look_at_point(tower.place * Vector3(0, 3, 0))
	await tree.physics_frame
	var right := 0
	var wrong := 0
	for side in 8:
		battle.rig.yaw = side * TAU / 8
		battle.rig.settle()
		battle.cutaway.open_towers()
		await tree.physics_frame
		for person: Unit in [druid, foe]:
			var found := battle.pointer.pick(battle.rig.camera.unproject_position(person.global_position + Vector3.UP * 1.1))
			check(found.get("unit") == person, "%s can be clicked from side %d" % [person.title, side])
		for i in range(2, 32):
			var step := on_stair(tower, i / 16.0)
			var found := battle.pointer.pick(battle.rig.camera.unproject_position(step))
			if found.has("unit"):
				continue
			if found.has("point") and found["point"].distance_to(step) < 0.6 and battle.nav.node_at(found["point"]) >= 0:
				right += 1
			else:
				wrong += 1
	print("    %d steps clicked, %d hidden behind others" % [right, wrong])
	check(right > 3 * wrong, "most of the stair can be clicked from any side, on every storey")


func test_reach_on_bridges() -> void:
	await go_to_palace()
	var reach := battle.nav.flood(Vector3(25.4, 0, 22.5), 14.0, [] as Array[Vector3])
	reach.limit = 14.0
	var view := ReachView.new(battle.map, battle.nav, reach, 99, null, [] as Array[Building])
	view.build()
	var on_deck := 0
	for p in view.inside:
		if Vector2(p.x - 25.4, p.z - 17.0).abs() < Vector2(1.8, 3.0) and absf(p.x - 25.4) < 1.8 and absf(p.z - 17.0) < 3.0:
			on_deck += 1
			check(p.y > 0.0, "the bridge is marked, and not the ground under it")
	check(on_deck > 20, "all along it")


func test_castle_wall_breached() -> void:
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
	var out := Vector3(17.5, 0, -10)
	var court := Vector3(12.8, 0, -5)
	check(not reaches(out, court, 14.0), "the wall keeps people out")
	await place(battle.units[0], Vector3(20, 0, -10))
	var needed := 0
	while needed < 8 and not reaches(out, Vector3(14.2, 0, -10), 14.0):
		await cast_at("fireball", Vector3(15.6, 1.2, -10))
		needed += 1
	check(needed >= 2 and needed < 8, "it takes several fireballs to breach, not %d" % needed)
	for i in 5:
		await cast_at("fireball", Vector3(16.4, 1.5, -17.0))
	check(not battle.map.pieces.any(func(piece: Piece) -> bool: return piece.building is RoundTower and piece.position.x > 0.0 and piece.position.z < 0.0), "a corner tower comes down whole")
	check(not battle.map.pieces.any(func(piece: Piece) -> bool: return piece.support != null and not is_instance_valid(piece.support)), "nothing is left in mid air")


func test_hidden_enemies_leave_no_gap() -> void:
	var foe := lone_foe()
	var witch := wizard("sea_witch")
	alone(witch)
	foe.alert = false
	var at := clearing(4.0)
	await place(witch, at + Vector3(0, 0, 3.8))
	await place(foe, at + Vector3(0, 0, -1.0))
	battle.lingering.spread_fog(at + Vector3(0, 0, -1.0), {"radius": 3.5, "turns": 3})
	battle.watch.look()
	battle.select(witch)
	witch.mp = 12.0
	battle.refresh()
	check(not foe.spotted, "fog hides a bandit")
	var spot := battle.nav.node_at(foe.global_position)
	check(battle.walks.reach.cost.has(spot) and not battle.walks.reach.blocked.has(spot), "and nothing in the movement area shows where he is")
	while battle.walks.at_work > 0:
		await tree.process_frame
	check(battle.walks.reach.cost.has(spot) and not battle.walks.reach.blocked.has(spot), "even once it is drawn exactly")
	await battle.order_move(foe.global_position)
	check(flat_gap(witch.global_position, foe.global_position) > 0.7, "she stops short of him, at %.2f m" % flat_gap(witch.global_position, foe.global_position))
	check(foe.spotted, "having found him")
	battle.refresh()
	check(battle.walks.reach.blocked.has(spot), "and then he is in the way")


## Whether nothing that is drawn lies between the camera and a point.
func in_plain_sight(at: Vector3) -> bool:
	var from: Vector3 = battle.rig.camera.global_position
	for piece: Piece in battle.map.pieces:
		if piece.hidden_by_cutaway:
			continue
		for look in piece.get_children():
			if look is MeshInstance3D and look.mesh:
				var there: Transform3D = look.global_transform.affine_inverse()
				if look.mesh.get_aabb().intersects_segment(there * from, there * at) and not look.mesh.generate_triangle_mesh().intersect_segment(there * from, there * at).is_empty():
					return false
	return true


## The arch is one block to an arrow, but the player sees people beneath it.
func test_pick_in_gateway() -> void:
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
	var gate: Building = battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.building is Gatehouse)[0].building
	var foe := battle.living(Unit.Team.FOE)[0]
	await place(foe, Vector3(0, 0, -14))
	battle.rig.tilt = 0.75
	battle.rig.yaw = 0.0
	var ground: Vector3 = gate.place * Vector3(Gatehouse.WIDE / 2, 0, Gatehouse.DEEP - 1.0)
	battle.rig.look_at_point(ground)
	battle.rig.settle()
	var found := battle.pointer.pick(battle.rig.camera.unproject_position(ground))
	check(found["point"].distance_to(ground) < 0.4, "the ground under the arch can be pointed at, not %s" % found["point"])
	for along: float in [-2.0, 0.0, 2.0]:
		await place(foe, gate.place * Vector3(Gatehouse.WIDE / 2, 0, Gatehouse.DEEP / 2 + along))
		foe.spotted = true
		var seen := 0
		var missed := 0
		for i in 12:
			battle.rig.yaw = i * TAU / 12
			battle.rig.look_at_point(foe.global_position)
			battle.rig.settle()
			battle.cutaway.update()
			if not foe.visible:
				continue
			for high: float in [0.5, 1.0, 1.5]:
				var at := foe.global_position + Vector3.UP * high
				if in_plain_sight(at):
					seen += 1
					if battle.pointer.pick(battle.rig.camera.unproject_position(at)).get("unit") != foe:
						missed += 1
		check(seen > 0 and missed == 0, "someone %.1f m along the gateway can be pointed at, missed %d of %d" % [along, missed, seen])


func test_castle_defended() -> void:
	var castle := Hundred.create("Castle", Hundred.Kind.CASTLE)
	castle.holder = Faction.PLAYER
	await go_to(castle)
	check(battle.living(Unit.Team.WIZARDS).all(func(u: Unit) -> bool: return absf(u.global_position.x) < CastleMap.COURT and u.global_position.z < 8.5), "the squad waits inside its own castle")
	check(battle.living(Unit.Team.FOE).all(func(u: Unit) -> bool: return not battle.map.building_at(u.global_position) and maxf(absf(u.global_position.x), absf(u.global_position.z + 4.5)) > 21.0), "and the enemy outside it")
	var within := func(u: Unit) -> bool: return maxf(absf(u.global_position.x), absf(u.global_position.z + 4.5)) < CastleMap.WALLS
	check(battle.living(Unit.Team.FOE).all(func(u: Unit) -> bool: return u.alert), "who know why they came")
	for unit in battle.living(Unit.Team.WIZARDS):
		unit.max_hp = 9999
		unit.hp = 9999
	var turns := 0
	while turns < 10 and not battle.over and battle.living(Unit.Team.FOE).filter(within).size() < 2:
		for unit in battle.living(Unit.Team.WIZARDS):
			unit.mp = 0.0
		await battle.end_turn()
		turns += 1
	check(battle.living(Unit.Team.FOE).filter(within).size() >= 2, "they storm it, though nobody comes out: %d turns" % turns)


func test_strongholds_hold() -> void:
	var bandits := func() -> Array: return battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return not foe.is_chief)
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
	check(bandits.call().all(func(foe: Unit) -> bool: return foe.nerve.most >= Nerve.FOE_NERVE.x * Nerve.CASTLE_NERVE), "those who hold a castle are braver")
	var palace: PalaceMap = await go_to_palace()
	check(bandits.call().all(func(foe: Unit) -> bool: return foe.nerve.most >= Nerve.FOE_NERVE.x * Nerve.PALACE_NERVE), "and in the palace braver still")
	for unit in battle.units:
		if unit != battle.units[0] and unit != bandits.call()[0]:
			unit.alive = false
			unit.collision_layer = 0
	var foe: Unit = bandits.call()[0]
	foe.alert = true
	foe.spotted = true
	await place(battle.units[0], Vector3(9.5, 0, -1.5))
	await place(foe, Vector3(3, 0, 1))
	battle.watch.look()
	foe.nerve.left = 0.0
	foe.nerve.broken = true
	check(not battle.morale.is_cornered(foe), "someone whose nerve has gone")
	var turns := 0
	while foe.nerve.broken and turns < 8:
		foe.start_turn()
		await battle.morale.fall_back(foe)
		turns += 1
	check(not foe.fled and foe.alive and palace.is_post(foe.global_position), "stays within the walls")
	check(not foe.nerve.broken and turns >= 2, "and is ready to fight again after %d turns" % turns)
	foe.nerve.broken = true
	await place(battle.units[0], foe.global_position + Vector3(1.5, 0, 0))
	battle.watch.look()
	check(battle.morale.is_cornered(foe) or battle.watch.targets().is_empty(), "or at once if cornered")

extends BattleTest
## The market town.


func is_scripted() -> bool:
	return true


func is_in_town() -> bool:
	return true


func test_town_swamp() -> void:
	var refused := 0
	var allowed := 0
	for x in range(-12, 13, 3):
		var p := Vector3(x, 0, 0)
		p.y = battle.map.ground_height(p)
		if battle.map.is_soft(p):
			allowed += 1
		else:
			refused += 1
	check(refused > allowed, "cobbles don't turn to swamp")


func test_town_stairs() -> void:
	for i in battle.map.buildings.size():
		var building := battle.map.buildings[i]
		if not building.floors:
			continue
		var from := building.place * Vector3(1, 0.1, building.size().y - 1)
		for level in range(1, building.storeys):
			var to := building.place * Vector3(building.size().x - 1, level * Building.STOREY + 0.1, 1)
			var reach := battle.nav.flood(battle.nav.ground_below(from), 60.0, [] as Array[Vector3])
			check(reach.cost.has(battle.nav.node_at(battle.nav.ground_below(to))), "building %d: floor %d can be reached" % [i, level])


func test_town_doors() -> void:
	var street := battle.nav.ground_below(Vector3(-24, 1, 0))
	var reach := battle.nav.flood(street, 150.0, [] as Array[Vector3])
	for i in battle.map.buildings.size():
		var building := battle.map.buildings[i]
		var inside := battle.nav.ground_below(building.place * Vector3(building.size().x - 1, 0.3, building.size().y - 1))
		check(reach.cost.has(battle.nav.node_at(inside)), "building %d can be entered from the street" % i)
	for unit in battle.units:
		check(reach.cost.has(battle.nav._nearest_node(unit.global_position)), "%s stands somewhere that can be reached" % unit.class_id)


func test_town_view() -> void:
	var inn := battle.map.buildings[4]
	var behind := inn.place * Vector3(6, 0, 10)
	battle.rig.look_at_point(behind)
	battle.rig.yaw = PI + atan2(inn.place.basis.z.x, inn.place.basis.z.z)
	battle.rig.tilt = 0.5
	battle.rig.distance = 24.0
	for i in 20:
		await tree.process_frame
	check(inn in battle.cutaway.blocking, "the inn is in the way")
	var roof_hidden := true
	for piece in battle.map.pieces:
		if piece.building == inn and piece.level == 2:
			roof_hidden = roof_hidden and piece.hidden_by_cutaway
	check(roof_hidden, "so its roof is hidden")
	battle.rig.look_at_point(Vector3(-28, 0, 0))
	battle.rig.yaw = 0.0
	battle.rig.tilt = 1.5
	for i in 20:
		await tree.process_frame
	check(battle.cutaway.blocking.is_empty(), "nothing is hidden when nothing is in the way")


func test_town_horses() -> void:
	var horse := battle.map.horses[0]
	var pieces := battle.map.pieces.size()
	check(horse._player.current_animation == "idle", "the horse rests")
	battle.map.startle(horse.global_position + Vector3(5, 0, 0), 12.0)
	check(horse._player.current_animation == "rear", "and rears when something explodes nearby")
	battle.map.blast(horse.global_position + Vector3.UP, 0.5, 60)
	check(is_instance_valid(horse) and battle.map.horses[0].get_parent() in battle.map.pieces, "but is not destroyed")
	check(battle.map.pieces.size() <= pieces, "nothing new appears")

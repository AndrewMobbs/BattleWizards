extends BattleTest
## Fireballs, broken stone, rubble and falls.


func is_scripted() -> bool:
	return true


func test_fireball_opens_a_wall() -> void:
	var magus := battle.selected
	lone_foe().alive = false
	await place(magus, in_house(1, 0, 15))
	magus.mp = 30.0
	var inside := in_house(1, 0, 6.5)
	battle.refresh()
	var before := Paths.length_of(battle.nav.path_to(battle.walks.reach, inside))
	check(await battle.use_ability(magus, "fireball", in_house(1, 0.8, 8.1), null), "the fireball is cast")
	var after := Paths.length_of(battle.nav.path_to(battle.walks.reach, inside))
	check(before > 0.0 and after > 0.0 and after < before, "there is a shorter way in: %.1f then %.1f" % [before, after])
	check(battle.nav.last_rebuild_ms > 0.0, "the rebuild was timed")
	print("      rebuild after the wall fell: %.1f ms" % battle.nav.last_rebuild_ms)


func test_rubble_never_floats() -> void:
	var magus := wizard("magus")
	place(magus, in_house(5, 0.1, 15))
	for shot in [in_house(5, 0.8, 8.1), in_house(5, 3.8, 8.1)]:
		magus.start_turn()
		magus.cooldowns.clear()
		magus.energy = 10
		await battle.use_ability(magus, "fireball", shot, null)
	await tree.create_timer(1.0).timeout
	var bits: Array[MeshInstance3D] = []
	for child in battle.fx.get_children():
		if child is MeshInstance3D and not child.mesh.get_meta("broken", []).is_empty():
			bits.append(child)
	var indoors := 0
	for piece in battle.map.pieces:
		bits.append_array(piece.rubble.keys())
		indoors += piece.rubble.size()
	check(indoors > 0, "some rubble lies on what is left of the house")
	var floating := 0
	for bit in bits:
		var from := bit.global_position + Vector3.UP * 0.2
		var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.5, 1)
		if battle.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			floating += 1
	check(floating == 0, "%d of %d bits of rubble hang in the air" % [floating, bits.size()])
	while battle.cutaway.level > 0:
		battle.cutaway.step(-1)
	var left_showing := 0
	for piece in battle.map.pieces:
		for bit in piece.rubble:
			if piece.level > 0 and bit.is_visible_in_tree():
				left_showing += 1
	check(left_showing == 0, "rubble is hidden along with the floor it lies on")


func test_rubble_is_irregular() -> void:
	for layer: int in [Masonry.RUBBLE, Masonry.THATCH, Masonry.OAK, Masonry.BRICK]:
		var shapes := {}
		for which in Masonry.CHIPS:
			var corners: PackedVector3Array = Masonry.chip(layer, which).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			shapes[corners] = true
			var different := {}
			for corner in corners:
				different[corner] = true
			check(different.size() > 8, "a bit of material %d has more corners than a box" % layer)
		check(shapes.size() == Masonry.CHIPS, "every shape of material %d is its own" % layer)


func test_upper_wall_falls() -> void:
	var before := battle.map.pieces.size()
	var ground_wall: Piece
	var above: Piece
	for piece in battle.map.pieces:
		if piece.support:
			ground_wall = piece.support
			above = piece
			break
	ground_wall.hp = 1
	var gone := battle.map.blast(ground_wall.global_position + Vector3.UP * 0.5, 0.3, 5)
	check(ground_wall in gone and above in gone, "the wall above comes down too")
	check(battle.map.pieces.size() == before - gone.size(), "destroyed pieces are forgotten")


func test_fireball_hits_allies() -> void:
	var magus := battle.selected
	var ally := battle.units[1]
	var foe := lone_foe()
	var centre := clearing(4.0)
	await place(ally, centre + Vector3(1.0, 0, 0))
	await place(foe, centre + Vector3(-1.0, 0, 0))
	await place(magus, centre + Vector3(0, 0, 3.8))
	await battle.use_ability(magus, "fireball", centre, null)
	check(ally.hp < ally.max_hp, "an ally is hurt")
	check(foe.hp < foe.max_hp, "the bandit is hurt")
	check(magus.hp == magus.max_hp, "the caster is outside the blast")


func test_stone_breaks() -> void:
	var druid := wizard("druid")
	alone(druid)
	var foe := lone_foe()
	var at := await bare_ground()
	battle.map.props.low_wall(at, 0.0)
	battle.map.pieces.back().index = -1
	await battle.harm.ground_changed(at, 3.0)
	await place(druid, at + Vector3(0, 0, 7))
	await place(foe, at + Vector3(0, 0, -0.9))
	var before := battle.aim.exposure(druid.eye(), foe.global_position)
	check(before < 0.8, "a wall is cover")
	check(await battle.use_ability(druid, "break_stone", at + Vector3.UP * 0.4, null), "which a druid can break")
	check(battle.aim.exposure(druid.eye(), foe.global_position) > before, "and then it isn't")
	check(foe.hp < foe.max_hp, "and the splinters hurt whoever was behind it")


func test_stone_breaks_castles() -> void:
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
	var map := battle.map
	var wall: Piece = map.pieces.filter(func(piece: Piece) -> bool: return piece.building is Rampart and piece.level == 0 and piece.called == "")[4]
	var above: Piece = map.pieces.filter(func(piece: Piece) -> bool: return piece.support == wall)[0]
	check(await casts_to_break(wall, wall.global_transform * Vector3(0, 1.2, Rampart.THICK / 2)) == 2, "two casts breach a castle wall")
	check(not is_instance_valid(above) or above.is_queued_for_deletion(), "and what stood on it comes down")
	var tower: Piece = map.pieces.filter(func(piece: Piece) -> bool: return piece.building is RoundTower and piece.level == 0)[0]
	var top: Piece = map.pieces.filter(func(piece: Piece) -> bool: return piece.building == tower.building and piece.level == tower.building.storeys)[0]
	check(await casts_to_break(tower, tower.global_position + Vector3(tower.building.size().x / 2, 1.2, 0)) == 3, "and three a tower")
	check(not is_instance_valid(top) or top.is_queued_for_deletion(), "from top to bottom")


func strikes_shown(piece: Piece) -> Array:
	var look: MeshInstance3D = piece.get_children().filter(func(child: Node) -> bool: return child is MeshInstance3D)[0]
	return ["struck", "struck_too"].map(func(mark: String) -> Vector4:
		var at: Variant = look.get_instance_shader_parameter(mark)
		return at if at != null else Vector4.ZERO)


func test_struck_stone_cracks() -> void:
	var hundred := Hundred.create("Castle", Hundred.Kind.CASTLE)
	await go_to(hundred)
	var tower: Piece = battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.building is RoundTower and piece.level == 0)[0]
	var index := tower.index
	var numbered := func(number: int) -> Piece:
		return battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.index == number)[0]
	check(strikes_shown(tower)[0].w == 0.0, "whole stone has no cracks")
	var side := Vector3(tower.building.size().x / 2, 1.2, 0)
	var at := tower.global_position + side
	await cast_at("break_stone", at, wizard("druid"))
	var once: Vector4 = strikes_shown(tower)[0]
	check(once.w > 0.3 and Vector3(once.x, once.y, once.z).is_equal_approx(at), "a blow cracks it, where it fell")
	await cast_at("break_stone", at + Vector3(0, 0.3, 0), wizard("druid"))
	check(strikes_shown(tower)[0].w > once.w and strikes_shown(tower)[1].w == 0.0, "another at the same place makes that worse")
	tower.strike(tower.global_position + side * Vector3(-1, 1, 1))
	check(strikes_shown(tower)[0].w > 0.0 and strikes_shown(tower)[1].w > 0.0, "and one on the far side leaves its own mark")
	var shown := strikes_shown(tower)
	battle.leave_marks()
	hundred = SavedGame.unpack_hundred(SavedGame.pack_hundred(hundred))
	await go_to(hundred)
	check(strikes_shown(numbered.call(index)) == shown, "it's still cracked when you come back")
	# What has fallen is put back before cracks are filled.
	hundred.labour = 100.0
	await go_to(hundred)
	check(strikes_shown(numbered.call(index))[0].w == 0.0, "until it's mended")


func test_stone_breaks_houses() -> void:
	var walls := battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.outwards != Vector3.ZERO)
	var strength: int = Abilities.ALL["break_stone"]["structure_damage"]
	check(not walls.is_empty() and walls.all(func(wall: Piece) -> bool: return wall.hp <= strength), "one cast is enough for any house wall")
	for make: String in Croft.MAKES:
		check(Croft.MAKES[make]["hp"] <= strength, "and for a croft of %s" % make)
	var framed: Piece = walls.filter(func(wall: Piece) -> bool: return not wall.is_stone())[0]
	check(await casts_to_break(framed, framed.global_transform * Vector3(0, 1.2, 0)) == 1, "timber walls break too")


func test_only_stone_breaks() -> void:
	var druid := wizard("druid")
	alone(druid)
	var at := await bare_ground()
	battle.map.props.barrel(at)
	await place(druid, at + Vector3(0, 0, 6))
	check(Cast.new(battle, druid, "break_stone", at).problem() != "", "a barrel isn't stone")


func test_units_fall_when_floor_goes() -> void:
	var foe := lone_foe()
	await place(foe, in_house(9, 3, 3))
	check(battle.map.level_at(foe.global_position) == 1, "starts upstairs")
	for piece in battle.map.pieces.duplicate():
		if piece.level == 1 and piece.gap_to(foe.global_position) < 0.3:
			battle.map.pieces.erase(piece)
			piece.queue_free()
	await battle.harm.ground_changed(foe.global_position, 4.0)
	check(battle.map.level_at(foe.global_position) == 0, "lands on the ground floor")
	check(foe.hp < foe.max_hp, "the fall hurts")


func test_gust_pushes() -> void:
	var augur := wizard("augur")
	var foe := lone_foe()
	var centre := clearing(4.0)
	await place(augur, centre + Vector3(0, 0, 3.0))
	await place(foe, centre)
	var before := foe.global_position
	for i in 6:
		augur.mp = 12.0
		augur.energy = 10.0
		augur.cooldowns.clear()
		if foe.global_position.distance_to(before) < 0.1:
			await battle.use_ability(augur, "gust", foe.global_position, foe)
	check(before.z - foe.global_position.z > 2.0, "the bandit is pushed away")

extends SceneTree
## Plays through the main rules in a real battle, without a window. Run with:
##   godot --headless --path game --script res://tests/run_tests.gd

const TESTS := [
	"rules", "walks_exactly_where_told", "costs_are_as_shown", "cannot_exceed_movement", "leaving_ends_searches", "reach_is_round", "sprint_spends_energy",
	"climbs_the_stairs", "units_block_doorways", "walls_give_cover", "fireball_opens_a_wall", "rubble_never_floats",
	"upper_wall_falls", "fireball_hits_allies", "stone_breaks", "stone_breaks_castles", "struck_stone_cracks", "only_stone_breaks",
	"units_fall_when_floor_goes", "cooldown_and_energy", "gust_pushes", "foe_turn_finishes", "foes_come_downstairs", "battle_can_be_won", "mouse_and_keys", "freshest_wizard", "end_turn_lights_up", "hud_panels", "keys_stay_hidden",
	"hidden_until_seen", "guard_notices", "guard_can_be_passed", "shout_carries", "stops_when_spotting",
	"shows_range", "shows_long_shots", "foe_reacts", "surprised_foe_cannot_react", "wizard_reacts", "parting_blow", "bandits_search",
	"fright_and_shaking", "broken_foe_flees", "wizard_panics", "warlock_works_on_nerve", "cover_is_no_help_against_unsettle", "last_few_wake", "chief_steadies", "chief_shouts", "chief_describes", "chief_keeps_back", "chief_falls", "flames_burn", "flames_are_avoided", "gust_into_fire", "fog_blocks_sight", "fog_puts_out_fire", "fog_is_suspicious", "blind_shots", "scrying_finds", "scried_then_seen", "augur_guides_warlock", "gust_parts_fog", "swamp_slows", "swamp_and_paths", "fire_boils_swamp", "gust_into_swamp", "swamp_needs_soil", "crows_mob", "crows_driven_off", "augur_guides_crows", "spells_fade_away", "flame_takes_two_clicks", "dying_wizard_saved", "dying_wizard_dies", "dragged_off_the_map", "withdrawing", "winning_saves_the_fallen", "land_is_the_same", "damage_lasts", "repairs_go_upwards", "land_recovers", "mission", "wizards_differ", "enemies_vary", "creatures_move", "outland_villages", "lairs", "creatures_fight", "bogs_belong", "turf_wall_breached", "castle_ways_in", "palace_ways_in", "ways_are_clear", "palace_ravine", "bridges_hold", "out_of_the_water", "watchtower", "gate_balcony", "tower_opens", "tower_clicks", "house_opens", "wall_walks_stay", "range_on_a_wall", "glance", "reach_on_bridges", "gust_takes_several", "gust_dashes", "drain_gives", "castle_wall_breached", "castle_defended", "strongholds_hold", "pick_in_gateway", "boats_stay_dry", "hidden_enemies_leave_no_gap", "own_attacks", "chosen_cast", "chosen_help_their_side", "chosen_leave", "crows_on_a_wizard", "enemy_birds", "wither_heals", "school_of_the_foe", "real_battle_runs",
	"town_stairs", "town_doors", "town_view", "town_swamp", "town_horses",
]

var battle: Battle
var failures := 0
var checks := 0


func _initialize() -> void:
	Engine.time_scale = 10.0
	Battle.rehearsed = true
	_run()


func _run() -> void:
	var only := OS.get_cmdline_user_args()
	for test: String in TESTS:
		if not only.is_empty() and test not in only:
			continue
		var before := failures
		Battle.scripted = TESTS.find(test) < TESTS.find("hidden_until_seen") or test.begins_with("town")
		Battle.in_town = test.begins_with("town")
		Battle.hundred = null
		Battle.mission = {}
		battle = load("res://scenes/main.tscn").instantiate()
		root.add_child(battle)
		while battle.busy:
			await process_frame
		await call("test_" + test)
		battle.queue_free()
		await process_frame
		print("%s  %s" % ["ok  " if failures == before else "FAIL", test])
	print("%d checks, %d failed" % [checks, failures])
	quit(1 if failures else 0)


func check(condition: bool, what: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("  failed: " + what)


# --- Helpers ---

func place(unit: Unit, at: Vector3) -> void:
	unit.global_position = battle.nav.ground_below(at)
	await battle._physics_settled()
	battle.refresh()


func in_house(x: float, y: float, z: float) -> Vector3:
	return battle.map.house * Vector3(x, y + 0.1, z)


func wizard(id: String) -> Unit:
	for unit in battle.units:
		if unit.class_id == id:
			return unit
	return null


## Moves every bandit out of the way, leaving one to use.
func lone_foe(kind := "") -> Unit:
	var foes := battle.living(Unit.Team.FOE)
	if kind:
		foes.sort_custom(func(a: Unit, b: Unit) -> bool: return a.class_id == kind and b.class_id != kind)
	for i in range(1, foes.size()):
		foes[i].alive = false
		foes[i].collision_layer = 0
	return foes[0]


## Takes every other wizard out of the battle.
func alone(who: Unit) -> void:
	for unit in battle.living(Unit.Team.WIZARDS):
		if unit != who:
			unit.alive = false
			unit.collision_layer = 0


func flat_gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## A wide open stretch of ground: no scenery within the radius.
func clearing(radius: float) -> Vector3:
	for z in range(14, -18, -1):
		for x in range(-16, 17):
			var p := Vector3(x, 0, z)
			var clear := battle.map._distance_to_house(p) > radius + 2.0
			for piece in battle.map.pieces:
				if piece.level == Piece.OUTSIDE and flat_gap(piece.position, p) < radius + 1.3:
					clear = false
			if clear:
				p.y = battle.map.ground_height(p)
				return p
	check(false, "the map has a clearing")
	return Vector3.ZERO


# --- Tests ---

func test_rules() -> void:
	var bow: Dictionary = Rules.ABILITIES["bow"]
	check(Rules.hit_chance(bow, 5, 1.0) > Rules.hit_chance(bow, 18, 1.0), "closer shots are more accurate")
	check(Rules.hit_chance(bow, 5, 0.3) < Rules.hit_chance(bow, 5, 1.0), "cover lowers the chance to hit")
	var at := func(d: float) -> float: return Rules.hit_chance(bow, d, 1.0)
	check(at.call(20.0) - at.call(20.1) < 0.02, "no cliff at the edge of the range")
	check(at.call(21.0) < at.call(20.0) and at.call(25.0) < 0.2 and at.call(25.0) > 0.1, "accuracy dies away beyond it")
	check(at.call(20.0) - at.call(22.0) > at.call(22.0) - at.call(24.0), "fastest at first")
	check(at.call(30.0) == 0.0, "and ends at nothing")
	check(Rules.faded(bow, 20.0)["damage"] == bow["damage"] and Rules.faded(bow, 25.0)["damage"] == 8, "so does damage")
	check(Rules.strength(Rules.ABILITIES["sword"], 1.8) == 0.0, "melee has no such fade")
	check(Rules.faded(Rules.ABILITIES["break_stone"], 20.0)["structure_damage"] < 60, "and other effects weaken too")
	check(Rules.blast_damage(9, 0, 3, 1) == 9, "full damage at the centre")
	check(Rules.blast_damage(9, 3, 3, 1) == 0, "no damage at the edge")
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
			if battle._route(to).is_empty():
				continue
			var said := battle._preview(to, null)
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


## Or else the program hangs as it closes.
func test_leaving_ends_searches() -> void:
	var nav := battle.nav
	battle.refresh()
	check(not nav._tasks.is_empty(), "a search is at work")
	root.remove_child(battle)
	check(nav._tasks.is_empty(), "and is over once the battle is left")
	root.add_child(battle)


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
	await create_timer(1.0).timeout
	while battle._drawings_at_work > 0:
		await process_frame
	var shape := battle._reach_shape
	check(battle._reach_view.mesh != null, "the area is drawn")
	var nearest := INF
	var furthest := 0.0
	for p in shape.edge:
		nearest = minf(nearest, flat_gap(p, at))
		furthest = maxf(furthest, flat_gap(p, at))
	check(nearest > 5.2 and furthest < 6.3, "on open ground the area is a circle, from %.1f to %.1f m" % [nearest, furthest])
	var refused := 0
	for i in range(0, shape.inside.size(), 3):
		var middle := (shape.inside[i] + shape.inside[i + 1] + shape.inside[i + 2]) / 3.0
		if battle._route(middle).is_empty():
			refused += 1
	check(refused < shape.inside.size() / 3 * 0.02, "nearly everywhere inside it can be walked to, but %d of %d can't" % [refused, shape.inside.size() / 3])


func test_sprint_spends_energy() -> void:
	var unit := battle.selected
	var normal := battle._reach.cost.size()
	battle.toggle_sprint()
	check(battle._reach.cost.size() > normal * 1.5, "sprinting reaches further")
	await battle.order_move(battle.nav.ground_below(unit.global_position + Vector3(0, 0, -4), 2.0))
	check(unit.energy < Rules.MAX_ENERGY, "sprinting uses energy")


func test_climbs_the_stairs() -> void:
	var unit := battle.selected
	lone_foe().alive = false
	await place(unit, in_house(3, 0, 6))
	unit.mp = 30.0
	battle.refresh()
	check(battle.map.level_at(unit.global_position) == 0, "starts on the ground floor")
	check(battle.view_level == 0, "the upper floor is hidden")
	check(await battle.order_move(in_house(6, 3, 5)), "can walk upstairs")
	check(battle.map.level_at(unit.global_position) == 1, "ends on the upper floor")
	check(battle.view_level == 1, "the upper floor is shown")


func test_units_block_doorways() -> void:
	var unit := battle.selected
	var other := battle.units[1]
	lone_foe().alive = false
	await place(unit, in_house(3, 0, 10.5))
	unit.mp = 6.0
	battle.refresh()
	var inside := in_house(3, 0, 6)
	check(not battle.nav.path_to(battle._reach, inside).is_empty(), "the front door is open")
	await place(other, in_house(3, 0, 8))
	check(battle.nav.path_to(battle._reach, inside).is_empty(), "someone in the doorway blocks it")


func test_walls_give_cover() -> void:
	var from := in_house(1, 1.5, 13)
	check(battle.exposure(from, in_house(1, 0, 6)) == 0.0, "a solid wall blocks sight")
	check(battle.exposure(from, in_house(1, 0, 10)) == 1.0, "nothing hides a unit in the open")
	var through_window := battle.exposure(in_house(7, 1.5, 11), in_house(7, 0, 7))
	check(through_window > 0.0 and through_window < 1.0, "a window shows part of a unit, got %.2f" % through_window)


func test_fireball_opens_a_wall() -> void:
	var magus := battle.selected
	lone_foe().alive = false
	await place(magus, in_house(1, 0, 15))
	magus.mp = 30.0
	var inside := in_house(1, 0, 6.5)
	battle.refresh()
	var before := NavField.length_of(battle.nav.path_to(battle._reach, inside))
	check(await battle.use_ability(magus, "fireball", in_house(1, 0.8, 8.1), null), "the fireball is cast")
	var after := NavField.length_of(battle.nav.path_to(battle._reach, inside))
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
	await create_timer(1.0).timeout
	var bits: Array[MeshInstance3D] = []
	for child in battle.fx.get_children():
		if child is MeshInstance3D and not child.mesh.get_meta("broken", []).is_empty():
			bits.append(child)
	var indoors := 0
	for piece in battle.map.pieces:
		bits.append_array(piece.rubble)
		indoors += piece.rubble.size()
	check(indoors > 0, "some rubble lies on what is left of the house")
	var floating := 0
	for bit in bits:
		var from := bit.global_position + Vector3.UP * 0.2
		var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.5, 1)
		if battle.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			floating += 1
	check(floating == 0, "%d of %d bits of rubble hang in the air" % [floating, bits.size()])
	while battle.view_level > 0:
		battle._step_view(-1)
	var left_showing := 0
	for piece in battle.map.pieces:
		for bit in piece.rubble:
			if piece.level > 0 and bit.is_visible_in_tree():
				left_showing += 1
	check(left_showing == 0, "rubble is hidden along with the floor it lies on")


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
	battle.map._low_wall(at, 0.0)
	battle.map.pieces.back().index = -1
	await battle._world_changed(at, 3.0)
	await place(druid, at + Vector3(0, 0, 7))
	await place(foe, at + Vector3(0, 0, -0.9))
	var before := battle.exposure(druid.eye(), foe.global_position)
	check(before < 0.8, "a wall is cover")
	check(await battle.use_ability(druid, "break_stone", at + Vector3.UP * 0.4, null), "which a druid can break")
	check(battle.exposure(druid.eye(), foe.global_position) > before, "and then it isn't")
	check(foe.hp < foe.max_hp, "and the splinters hurt whoever was behind it")


## How many casts it takes until a piece is gone.
func casts_to_break(piece: Piece, at: Vector3) -> int:
	var druid := wizard("druid")
	for i in 6:
		await battle._break_stone(druid, Rules.ABILITIES["break_stone"], at)
		if not is_instance_valid(piece) or piece.is_queued_for_deletion():
			return i + 1
	return 99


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
	await battle._break_stone(wizard("druid"), Rules.ABILITIES["break_stone"], at)
	var once: Vector4 = strikes_shown(tower)[0]
	check(once.w > 0.3 and Vector3(once.x, once.y, once.z).is_equal_approx(at), "a blow cracks it, where it fell")
	await battle._break_stone(wizard("druid"), Rules.ABILITIES["break_stone"], at + Vector3(0, 0.3, 0))
	check(strikes_shown(tower)[0].w > once.w and strikes_shown(tower)[1].w == 0.0, "another at the same place makes that worse")
	tower.strike(tower.global_position + side * Vector3(-1, 1, 1))
	check(strikes_shown(tower)[0].w > 0.0 and strikes_shown(tower)[1].w > 0.0, "and one on the far side leaves its own mark")
	var shown := strikes_shown(tower)
	hundred.remember(battle)
	hundred = Realm._unpack_hundred(Realm._pack(hundred))
	await go_to(hundred)
	check(strikes_shown(numbered.call(index)) == shown, "it's still cracked when you come back")
	# What has fallen is put back before cracks are filled.
	hundred.labour = 100.0
	await go_to(hundred)
	check(strikes_shown(numbered.call(index))[0].w == 0.0, "until it's mended")


func test_only_stone_breaks() -> void:
	var druid := wizard("druid")
	alone(druid)
	var at := await bare_ground()
	battle.map._barrel(at)
	await place(druid, at + Vector3(0, 0, 6))
	check(battle._target_problem(druid, "break_stone", at, null) != "", "a barrel isn't stone")


func test_units_fall_when_floor_goes() -> void:
	var foe := lone_foe()
	await place(foe, in_house(9, 3, 3))
	check(battle.map.level_at(foe.global_position) == 1, "starts upstairs")
	for piece in battle.map.pieces.duplicate():
		if piece.level == 1 and battle.map.gap_to(piece, foe.global_position) < 0.3:
			battle.map.pieces.erase(piece)
			piece.queue_free()
	await battle._world_changed(foe.global_position, 4.0)
	check(battle.map.level_at(foe.global_position) == 0, "lands on the ground floor")
	check(foe.hp < foe.max_hp, "the fall hurts")


func test_cooldown_and_energy() -> void:
	var magus := battle.selected
	lone_foe()
	magus.pay("fireball")
	check(magus.energy == 5.0 and magus.mp == 6.0, "the cost is paid")
	check(magus.why_not("fireball") != "", "can't cast again at once")
	magus.start_turn()
	magus.start_turn()
	check(magus.why_not("fireball") != "", "still cooling off two turns later")
	magus.start_turn()
	check(magus.why_not("fireball") == "", "ready on the third turn")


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


func test_foe_turn_finishes() -> void:
	var before := battle.living(Unit.Team.FOE).map(func(u: Unit) -> Vector3: return u.global_position)
	var began := Time.get_ticks_msec()
	await battle.end_turn()
	check(battle.player_turn and battle.turn == 2, "control returns to the player")
	var moved := 0
	var foes := battle.living(Unit.Team.FOE)
	for i in foes.size():
		if foes[i].global_position.distance_to(before[i]) > 0.5:
			moved += 1
	check(moved >= 3, "bandits advance, %d moved" % moved)
	for a in battle.units:
		for b in battle.units:
			if a != b and a.alive and b.alive:
				check(a.global_position.distance_to(b.global_position) > 0.6, "units don't overlap")
	print("      bandit turn at 10x speed: %d ms" % (Time.get_ticks_msec() - began))


func test_foes_come_downstairs() -> void:
	var archer := lone_foe()
	await place(archer, in_house(2.6, 3, 7.0))
	# One wizard, below the archer and out of its sight.
	for i in range(1, 6):
		battle.units[i].alive = false
		battle.units[i].collision_layer = 0
	await place(battle.units[0], in_house(9, 0, 3))
	check(battle.exposure(archer.eye(), battle.units[0].global_position) == 0.0, "the archer can't see anyone")
	for i in 3:
		if not battle.over and battle.map.level_at(archer.global_position) == 1:
			await battle.end_turn()
	check(battle.map.level_at(archer.global_position) != 1, "an archer with no target leaves the upper floor")


func test_battle_can_be_won() -> void:
	for foe in battle.living(Unit.Team.FOE):
		battle.hurt(foe, 999)
	battle._check_over()
	check(battle.over, "the battle ends when the bandits are gone")


func test_mouse_and_keys() -> void:
	var unit := battle.selected
	var start := unit.global_position
	battle.rig.look_at_point(start)
	battle.rig._process(0.0)
	var target := battle.nav.ground_below(start + Vector3(0.5, 0, -3.0), 2.0)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = battle.rig.camera.unproject_position(target)
	battle._unhandled_input(click)
	while battle.busy:
		await process_frame
	check(flat_gap(unit.global_position, target) < 0.15, "clicking the ground walks there")
	press(KEY_3)
	check(battle.ability == "fireball", "3 readies the third ability")
	press(KEY_ESCAPE)
	check(battle.ability == "", "Escape cancels it")
	press(KEY_TAB)
	check(battle.selected == battle.units[1], "Tab picks the next wizard")
	press(KEY_P)
	check(battle.units.size() + battle.crowd.size() == 30, "P fills the map to 30 figures")


func press(key: Key, shift := false, down := true) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = down
	event.shift_pressed = shift
	battle._unhandled_input(event)


func test_freshest_wizard() -> void:
	var squad := battle.living(Unit.Team.WIZARDS)
	for unit in squad:
		unit.mp = 2.0
	squad[4].mp = 9.0
	battle.select(squad[1])
	press(KEY_SHIFT, true)
	press(KEY_TAB, true)
	press(KEY_SHIFT, false, false)
	check(battle.selected == squad[4], "Shift+Tab picks whoever has the most movement left")
	check(not battle.sprint, "and leaves sprinting alone")
	press(KEY_TAB, true)
	check(battle.selected == squad[4], "and stays there")
	squad[2].mp = 9.0
	press(KEY_TAB, true)
	check(battle.selected == squad[2], "unless someone has as much")
	press(KEY_SHIFT, true)
	press(KEY_SHIFT, false, false)
	check(battle.sprint, "Shift by itself still turns sprinting on")


func test_hud_panels() -> void:
	var hud := battle.hud
	battle.select(battle.living(Unit.Team.WIZARDS)[0])
	check(hud._bar.visible and hud._buttons.get_child_count() > battle.selected.abilities.size(), "there is a button for sprinting and for each ability")
	check(hud._top.mouse_filter == Control.MOUSE_FILTER_IGNORE, "you can click on the ground behind the help")
	hud.say("")
	check(not hud._message.visible, "there is no empty scrap of parchment")
	hud.say("A wall of flame springs up")
	check(hud._message.visible and absf(hud._message.get_rect().get_center().x - hud._message.get_viewport_rect().size.x / 2) < 2.0, "and news is in the middle")
	var tall := hud._top.size.y
	hud.toggle_help()
	check(hud._top.size.y < tall, "the panel shrinks when the help is hidden")
	hud.toggle_help()


func test_keys_stay_hidden() -> void:
	const PATH := "user://test_keys.realm"
	var shown := func() -> bool:
		var hud := Hud.new()
		root.add_child(hud)
		var visible: bool = hud._help.visible
		hud.queue_free()
		return visible
	Realm.current = Realm.create(5)
	check(shown.call(), "a new game starts with the keys shown")
	battle.hud.toggle_help()
	check(not shown.call(), "once they are put away, the next battle starts without them")
	Realm.current.save(PATH)
	Realm.current = Realm.create(6)
	check(shown.call(), "another game has its own choice")
	Realm.current = Realm.load_from(PATH)
	DirAccess.remove_absolute(PATH)
	check(not shown.call(), "which is saved")
	battle.hud.toggle_help()
	check(shown.call(), "and bringing them back is remembered too")
	Realm.current = null


func test_end_turn_lights_up() -> void:
	var lit := func() -> bool:
		battle.refresh()
		var gold: bool = battle.hud._end.has_theme_stylebox_override("normal")
		check(battle.hud._rim.visible == gold, "the rim comes and goes with the gold")
		return gold
	var squad := battle.living(Unit.Team.WIZARDS)
	check(not lit.call(), "nobody has done anything yet")
	for unit in squad:
		unit.mp = unit.max_mp * 0.19
	squad[3].mp = squad[3].max_mp
	check(not lit.call(), "one wizard has been forgotten")
	squad[3].energy = 0.2
	check(lit.call(), "someone without energy has finished")
	squad[3].energy = 5.0
	squad[3].mp = 0.0
	check(lit.call(), "as has someone who can't move")
	battle.player_turn = false
	check(not lit.call(), "but not in the enemy's turn")
	battle.player_turn = true


# --- Seeing and reacting ---

## Two units facing each other across open ground.
func duel(gap: float, foe_class := "brute") -> Array[Unit]:
	var foe: Unit
	for unit in battle.living(Unit.Team.FOE):
		if unit.class_id == foe_class and foe == null:
			foe = unit
		else:
			unit.alive = false
			unit.collision_layer = 0
	var centre := clearing(4.0)
	for i in range(1, 6):
		battle.units[i].alive = false
	await place(battle.selected, centre + Vector3(0, 0, gap / 2))
	await place(foe, centre + Vector3(0, 0, -gap / 2))
	foe.face(battle.selected.global_position)
	foe.start_turn()
	return [battle.selected, foe]


func test_hidden_until_seen() -> void:
	var pair := await duel(6.0)
	battle.watch.look()
	check(pair[1].spotted, "a bandit in the open is seen")
	await place(pair[1], in_house(1, 0, 6))
	await place(pair[0], in_house(1, 0, 13))
	battle.watch.look()
	battle._show_units_by_level()
	check(not pair[1].spotted and not pair[1].visible, "a wall hides it")
	check(pair[1] in battle.watch._markers, "a mark shows where it was")
	check(battle._target_problem(pair[0], "firebolt", Vector3.ZERO, pair[1]) != "", "it can't be aimed at")


func test_guard_notices() -> void:
	var pair := await duel(7.0)
	check(not pair[1].alert, "starts unaware")
	battle.watch.notice(pair[0])
	check(pair[1].alert and pair[0] in battle.watch.exposed, "notices a wizard in front of it")


func test_guard_can_be_passed() -> void:
	var pair := await duel(7.0)
	pair[1].face(pair[1].global_position + Vector3(0, 0, -5))
	battle.watch.notice(pair[0])
	check(not pair[1].alert, "does not see behind it")
	battle.watch.noise(pair[0].global_position, 8.0, pair[0].global_position)
	check(pair[1].alert, "but hears a fight")


func test_shout_carries() -> void:
	var foes := battle.living(Unit.Team.FOE)
	var centre := clearing(4.0)
	await place(foes[0], centre)
	await place(foes[1], centre + Vector3(3, 0, 0))
	for i in range(2, foes.size()):
		foes[i].global_position = Vector3(500, 0, 0)
	battle.watch.alarm(foes[0], centre, true)
	check(foes[1].alert, "a comrade nearby is roused")
	check(not foes[2].alert, "one far away is not")


func test_stops_when_spotting() -> void:
	var pair := await duel(6.0)
	await place(pair[1], in_house(1, 0, 6.5))
	pair[1].alert = false
	pair[1].face(in_house(1, 0, 0))
	await place(pair[0], in_house(1, 0, 13))
	battle.watch.look()
	check(not pair[1].spotted, "hidden at first")
	pair[0].mp = 30.0
	battle.refresh()
	await battle.order_move(in_house(3, 0, 6.5))
	check(pair[1].spotted, "comes into view")
	check(pair[0].global_position.distance_to(in_house(3, 0, 6.5)) > 0.5 and pair[0].mp > 0.0, "the wizard stops and keeps the rest of its movement")


func test_shows_range() -> void:
	var pair := await duel(7.0)
	battle.watch.look()
	battle.choose_ability("firebolt")
	check(battle._range_view.mesh != null, "choosing a spell shows its range")
	check(battle._target_marks.size() == 1, "and marks the bandit it can hit")
	var reach := Rules.furthest(Rules.ABILITIES["firebolt"])
	var furthest := 0.0
	for p in battle._range_view.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		furthest = maxf(furthest, p.distance_to(pair[0].global_position))
	check(absf(furthest - reach) < 0.3, "the glow ends where the spell does, %.2f of %.0f m" % [furthest, reach])
	battle.choose_ability("strike")
	check(battle._target_marks.is_empty(), "nobody is marked beyond a sword's reach")
	battle.choose_ability("strike")
	check(battle._range_view.mesh == null and battle._reach != null, "putting it away shows where to walk again")


func test_shows_long_shots() -> void:
	var pair := await duel(7.0, "archer")
	pair[1].global_position = battle.nav.ground_below(pair[0].global_position + Vector3(0, 6, -19), 8.0)
	battle.rig.distance = 9.0
	battle.rig.follow(pair[1])
	await battle._show_attack(pair[1], pair[0])
	check(battle.rig.shows(pair[0].global_position) and battle.rig.shows(pair[1].global_position), "the archer and the target are both on screen")
	check(battle._target_marks.size() == 1, "the target is marked")
	await battle._attack_shown()
	check(battle._target_marks.is_empty() and battle.rig.distance == 9.0, "the mark goes, and the player's zoom is kept")
	for i in 40:
		await process_frame
	check(battle.rig._further < 0.5, "the camera comes back in")


func test_foe_reacts() -> void:
	var pair := await duel(7.0, "archer")
	pair[1].alert = true
	battle.watch.look()
	battle.refresh()
	await battle.order_move(battle.nav.ground_below(pair[0].global_position + Vector3(2, 0, 0)))
	check(pair[1].mp == Rules.MOVE_POINTS - 6.0, "an archer spends points on one shot, has %.1f" % pair[1].mp)


func test_surprised_foe_cannot_react() -> void:
	var pair := await duel(7.0, "archer")
	battle.watch.look()
	battle.refresh()
	await battle.order_move(battle.nav.ground_below(pair[0].global_position + Vector3(2, 0, 0)))
	check(pair[1].alert and pair[1].mp == 0.0, "it notices but is caught off guard")
	check(pair[0].hp == pair[0].max_hp, "nobody was shot")


func test_wizard_reacts() -> void:
	var pair := await duel(8.0)
	pair[1].alert = true
	battle.watch.look()
	pair[0].energy = 5.0
	await battle.end_turn()
	check(pair[0].energy < 5.0 + Rules.ENERGY_PER_TURN, "a wizard with points left answers an advance")


func test_parting_blow() -> void:
	var pair := await duel(1.4)
	pair[1].alert = true
	pair[1].mp = 0.0
	battle.watch.look()
	var state := {"hits": 0}
	for i in 8:
		await place(pair[0], pair[1].global_position + Vector3(0, 0, 1.4))
		pair[0].hp = pair[0].max_hp
		pair[0].mp = 12.0
		battle.refresh()
		await battle.order_move(battle.nav.ground_below(pair[0].global_position + Vector3(0, 0, 2)))
		if pair[0].hp < pair[0].max_hp:
			state["hits"] += 1
	check(state["hits"] > 1 and state["hits"] < 8, "breaking away is risky, hit %d times in 8" % state["hits"])


func test_bandits_search() -> void:
	var pair := await duel(7.0)
	var lead := pair[0].global_position
	pair[1].alert = true
	battle.watch.known[pair[0]] = lead
	await place(pair[0], in_house(9, 0, 3))
	battle.watch.look()
	var before := pair[1].global_position.distance_to(lead)
	await battle.end_turn()
	check(pair[1].global_position.distance_to(lead) < before, "goes to where the wizard was last seen")
	check(battle.watch.known.is_empty() or pair[0] in battle.watch.exposed, "and forgets the place when it is empty")


func test_fright_and_shaking() -> void:
	var pair := await duel(7.0)
	var steady_aim := battle.chance_to_hit(pair[0], "firebolt", pair[1])
	battle.morale.frighten(pair[0], 8.0)
	check(pair[0].is_shaken() and not pair[0].broken, "a fright shakes a wizard")
	check(battle.chance_to_hit(pair[0], "firebolt", pair[1]) < steady_aim, "who then aims worse")
	check(battle.watch.reaction(pair[0], pair[1]) == "", "and doesn't react")
	var before := pair[0].nerve
	battle.watch.look()
	battle.hurt(pair[1], 999)
	check(pair[0].nerve > before, "seeing an enemy fall helps")
	battle.units[1].alive = true
	await place(battle.units[1], pair[0].global_position + Vector3(1.5, 0, 0))
	before = pair[0].nerve
	battle.hurt(battle.units[1], 999)
	check(pair[0].nerve < before, "seeing a friend fall hurts")


func test_broken_foe_flees() -> void:
	var pair := await duel(7.0)
	pair[1].alert = true
	battle.watch.look()
	battle.morale.frighten(pair[1], 99.0)
	check(pair[1].broken, "a terrified bandit breaks")
	pair[0].mp = 0.0
	for i in 8:
		if battle.over:
			break
		pair[1].nerve = 0.0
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
	check(not pair[0].alive or (pair[0].mp == 0.0 and not pair[0].broken), "loses the turn, then recovers")


func test_warlock_works_on_nerve() -> void:
	var pair := await duel(5.0)
	var warlock := wizard("warlock")
	warlock.alive = true
	await place(warlock, pair[0].global_position + Vector3(1.5, 0, 0))
	battle.watch.look()
	var before := pair[1].nerve
	for i in 8:
		warlock.start_turn()
		if pair[1].nerve == before:
			await battle.use_ability(warlock, "unsettle", pair[1].global_position, pair[1])
	check(pair[1].nerve == maxf(0.0, before - 5.0) and pair[1].hp == pair[1].max_hp, "Unsettle takes nerve, not health")
	battle.morale.frighten(pair[0], 8.0)
	warlock.start_turn()
	await battle.use_ability(warlock, "hearten", pair[0].global_position, pair[0])
	check(not pair[0].is_shaken(), "Steady calms an ally")


func test_cover_is_no_help_against_unsettle() -> void:
	var pair := await duel(6.0)
	var warlock := wizard("warlock")
	warlock.alive = true
	await place(warlock, pair[0].global_position + Vector3(1.5, 0, 0))
	var open := battle.chance_to_hit(warlock, "unsettle", pair[1])
	var bolt := battle.chance_to_hit(warlock, "staff_bolt", pair[1])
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
	await battle._physics_settled()
	check(battle.chance_to_hit(warlock, "staff_bolt", pair[1]) < bolt * 0.8, "a wall shelters him from a bolt")
	check(is_equal_approx(battle.chance_to_hit(warlock, "unsettle", pair[1]), open), "but not from Unsettle")
	low.free()
	fence.call(4.0)
	await battle._physics_settled()
	check(battle.chance_to_hit(warlock, "unsettle", pair[1]) == 0.0, "and it still can't reach someone wholly hidden")


func test_last_few_wake() -> void:
	var foes := battle.living(Unit.Team.FOE)
	for i in 6:
		battle.hurt(foes[i], 999)
	check(not foes[9].alert or foes[9].suspicion != Vector3.INF, "nobody wakes for no reason")
	battle.hurt(foes[6], 999)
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
		foe.max_nerve = 10.0
		foe.nerve = 10.0
	return [chief, men[0], men[1]]


func test_chief_steadies() -> void:
	var band := await warband()
	battle.morale.frighten(band[1], 4.0)
	check(band[1].nerve == 8.0, "a fright counts for half near the chief")
	battle.morale.frighten(band[1], 99.0)
	check(band[1].broken, "but enough of it still breaks a bandit")
	band[0].broken = true
	check(battle.morale.felt(band[1], 4.0) == 4.0, "a chief who has broken helps nobody")


func test_chief_shouts() -> void:
	var band := await warband()
	await place(band[1], band[0].global_position + Vector3(0, 0, -15))
	battle.morale.frighten(band[1], 99.0)
	band[2].nerve = 6.0
	band[0].start_turn()
	await battle.morale.lead(band[0])
	check(not band[1].broken and not band[1].is_shaken(), "he turns back a man running 15 m away")
	check(band[2].nerve == 8.0, "and calms the one beside him")
	check(band[0].mp == Rules.MOVE_POINTS - Rules.SHOUT_COST, "at a cost")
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
	check(not battle.morale.must_fight(band[0]), "with men about him he doesn't need to fight")
	var plan := await FoeAi.plan(battle, band[0])
	check(plan.target == null and not plan.path.is_empty(), "so he moves instead of attacking")
	if not plan.path.is_empty():
		check(plan.path[-1].distance_to(battle.units[0].global_position) > 7.0, "and moves away")
	await place(battle.units[0], centre + Vector3(0, 0, 3))
	check(battle.morale.must_fight(band[0]), "a wizard at close quarters is another matter")
	plan = await FoeAi.plan(battle, band[0])
	check(plan.target == battle.units[0], "and he attacks")


func test_chief_falls() -> void:
	var band := await warband()
	battle.hurt(band[0], 999)
	check(band[1].nerve <= 5.0 and band[2].nerve <= 5.0, "his fall shakes the men near him")


## Open ground well away from the house, with every tree and stone removed.
func bare_ground() -> Vector3:
	var at := Vector3.INF
	for z in range(10, -11, -1):
		for x in range(-10, 11):
			if at == Vector3.INF and battle.map._distance_to_house(Vector3(x, 0, z)) > 8.0:
				at = Vector3(x, 0, z)
	check(at != Vector3.INF, "there is open ground")
	for piece: Piece in battle.map.pieces.duplicate():
		if piece.level == Piece.OUTSIDE and flat_gap(piece.position, at) < 10.0:
			battle.map.pieces.erase(piece)
			piece.queue_free()
	await battle._world_changed(at, 11.0)
	return battle.nav.ground_below(at + Vector3.UP * 5)


## Lights a fire across the way between two points four metres to either side.
func fire_at(centre: Vector3, along := Vector3.RIGHT) -> Lingering.Flame:
	var start := battle.nav.ground_below(centre - along * 4 + Vector3.UP * 5)
	return battle.lingering.light_flames(battle.lingering.flame_line(start, centre + along * 4), Rules.ABILITIES["wall_of_flame"])


func test_flames_burn() -> void:
	var foe := lone_foe()
	var magus := wizard("magus")
	var at := await bare_ground()
	await place(magus, at + Vector3.BACK * 5)
	await place(foe, at)
	foe.max_hp = 500
	foe.hp = 500
	check(await battle.use_ability(magus, "wall_of_flame", at + Vector3.LEFT * 4, null, at + Vector3.RIGHT * 4), "the wall is lit")
	check(foe.hp == 460, "it burns whoever stands there at once")
	check(foe.alert, "who then knows there is a fight")
	# So that nobody shoots as well.
	for unit in battle.living(Unit.Team.WIZARDS):
		unit.mp = 0.0
	var flame := battle.lingering.flames[0]
	check(absf(flat_gap(flame.points[0], flame.points[-1]) - 8.0) < 0.3, "it is as long as it was drawn")
	await place(foe, at + Vector3.FORWARD * 2)
	await battle._walk(foe, PackedVector3Array([foe.global_position, battle.nav.ground_below(at + Vector3.BACK * 2)]))
	check(foe.hp == 420, "crossing it burns once, not %d" % foe.hp)
	await place(foe, at)
	battle.lingering.burn(foe)
	check(foe.hp == 380, "and so does staying in it")
	var house := battle.lingering.flame_line(in_house(5, 0, 6), in_house(5, 0, 12))
	check(house.size() > 2 and flat_gap(house[0], house[-1]) < 3.0, "it stops at a wall")


func test_flames_are_avoided() -> void:
	var foe := lone_foe()
	var at := await bare_ground()
	fire_at(at)
	await place(foe, at + Vector3.FORWARD * 2.5)
	var goal := battle.nav.position_of(battle.nav.node_at(battle.nav.ground_below(at + Vector3.BACK * 2.5)))
	var path := battle.nav.path_to(await battle.routes(foe, 40.0), goal)
	var hot := 0
	for p in path:
		hot += battle.lingering.flames_at(p).size()
	check(path.size() > 1 and hot == 0, "a bandit goes round the fire")
	var druid := wizard("druid")
	await place(druid, at + Vector3.FORWARD * 2.5 + Vector3.RIGHT)
	druid.mp = 40.0
	battle.select(druid)
	hot = 0
	for p in battle._route(goal):
		hot += battle.lingering.flames_at(p).size()
	check(hot == 0, "and so does a wizard with movement to spare")
	druid.mp = 6.5
	battle.refresh()
	hot = 0
	for p in battle._route(goal):
		hot += battle.lingering.flames_at(p).size()
	check(hot > 0, "but the player can go through it when there is no other way")
	# Boxed in by fire on every side, a bandit runs through.
	for side: Vector3 in [Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT]:
		fire_at(at + Vector3.FORWARD * 3.5 + side * 3.5, side.cross(Vector3.UP))
	await place(foe, at + Vector3.FORWARD * 3.5)
	check(battle.nav.path_to(await battle.routes(foe, 40.0), goal).size() > 1, "a bandit ringed by fire runs through it")


func test_gust_into_fire() -> void:
	var foe := lone_foe()
	var at := await bare_ground()
	fire_at(at)
	await place(foe, at + Vector3.BACK * 2)
	foe.max_hp = 500
	foe.hp = 500
	await battle._push(foe, at + Vector3.BACK * 5, 2.0)
	check(foe.hp == 460, "someone blown into a fire is burned")


func test_fog_blocks_sight() -> void:
	var foe := lone_foe()
	var witch := wizard("sea_witch")
	alone(witch)
	var at := await bare_ground()
	await place(witch, at + Vector3.BACK * 7)
	await place(foe, at + Vector3.FORWARD * 6.5)
	foe.alert = true
	battle.watch.look()
	check(foe in battle.watch.spotted, "they see each other at first")
	check(await battle.use_ability(witch, "fog", at, null), "the fog is cast")
	check(battle.exposure(witch.eye(), foe.global_position) == 0.0, "nobody can see through it")
	check(foe not in battle.watch.spotted, "so the bandit is lost from sight")
	check(battle.exposure(witch.eye(), foe.global_position, true) > 0.0, "though an explosion still would reach")
	await place(witch, at)
	await place(foe, at + Vector3.FORWARD * 1.3)
	check(battle.exposure(witch.eye(), foe.global_position) == 1.0, "people side by side in fog see each other")
	await place(foe, at + Vector3.FORWARD * 4)
	check(battle.exposure(witch.eye(), foe.global_position) == 0.0, "but not four metres apart")


func test_fog_is_suspicious() -> void:
	check(Rules.ABILITIES["fog"]["cooldown"] == 5, "fog takes five turns to come back")
	var foe := lone_foe("brute")
	var witch := wizard("sea_witch")
	alone(witch)
	var at := await bare_ground()
	await place(witch, at + Vector3.FORWARD * 7)
	await place(foe, at + Vector3.BACK * 9)
	foe.alert = false
	foe.suspicion = Vector3.INF
	foe.face(at + Vector3.BACK * 20)
	battle.lingering.spread_fog(at, {"radius": 5.0, "turns": 3}, false)
	foe.face(at)
	check(not foe.alert, "nobody minds fog from their own side")
	battle.lingering.fogs[0].suspect = true
	foe.face(at + Vector3.BACK * 20)
	battle.watch.beware_of_fog()
	check(not foe.alert, "or fog behind their back")
	foe.face(at)
	battle.watch.beware_of_fog()
	check(foe.alert and foe.suspicion.distance_to(at) < 0.1, "but fog that they see rouses them")
	check(battle.watch.targets().is_empty(), "though they can't see anyone")
	foe.mp = foe.max_mp
	for i in 2:
		var path := await FoeAi._search(battle, foe)
		if path.size() > 1:
			await place(foe, path[path.size() - 1])
	var far := foe.global_position.distance_to(at)
	check(far > 6.0 and far < 8.6, "a bandit waits outside it, not %.1f m from the middle" % far)


func test_blind_shots() -> void:
	var foe := lone_foe("archer")
	var witch := wizard("sea_witch")
	alone(witch)
	var at := await bare_ground()
	await place(witch, at)
	await place(foe, at + Vector3.FORWARD * 9)
	foe.alert = true
	battle.lingering.spread_fog(at, {"radius": 5.0, "turns": 3})
	battle.watch.look()
	battle.watch.known.clear()
	check(battle.watch.targets().is_empty(), "the archer can't see the witch")
	var id: String = foe.abilities[0]
	var loosed := 0
	var hits := 0
	for i in 300:
		foe.mp = foe.max_mp
		foe.cooldowns.clear()
		var aim := FoeAi.blind_aim(battle, foe)
		if aim != Vector3.INF:
			loosed += 1
			hits += int(battle.passes(foe.eye(), aim, witch, Rules.BLIND_WIDTH))
	print("    %d shots into fog, %d on target" % [loosed, hits])
	check(loosed > 200 and hits > loosed * 0.05 and hits < loosed * 0.35, "shots into fog sometimes find someone")
	battle.watch.known[witch] = at
	var better := 0
	for i in 300:
		var aim := FoeAi.blind_aim(battle, foe)
		better += int(aim != Vector3.INF and battle.passes(foe.eye(), aim, witch, Rules.BLIND_WIDTH))
	check(better > hits, "and more often where someone was last seen")
	battle.watch.known.clear()
	foe.mp = foe.max_mp
	witch.hp = witch.max_hp
	await battle._shoot_blind(foe, id, witch.global_position + Vector3.UP * 1.1)
	check(witch.hp < witch.max_hp and witch in battle.watch.known, "a hit hurts, and gives them away")


func test_fog_puts_out_fire() -> void:
	var at := await bare_ground()
	fire_at(at)
	battle.lingering.spread_fog(at + Vector3.RIGHT * 4, {"radius": 3.0, "turns": 3})
	check(battle.lingering.flames_at(at + Vector3.RIGHT * 3).is_empty(), "fog puts out the fire it covers")
	check(not battle.lingering.flames_at(at + Vector3.LEFT * 3).is_empty(), "and leaves the rest burning")
	battle.lingering.spread_fog(at, {"radius": 5.0, "turns": 3})
	check(battle.lingering.flames.is_empty() and battle.lingering.hot.is_empty(), "all of it can be put out")


func test_scrying_finds() -> void:
	var foe := lone_foe()
	var augur := wizard("augur")
	alone(augur)
	foe.alert = false
	await place(foe, in_house(8, 0.1, 6))
	for x in range(0, 11):
		await place(augur, in_house(x, 0.1, 18))
		if battle.exposure(augur.eye(), foe.global_position) == 0.0:
			break
	battle.watch.look()
	check(foe not in battle.watch.spotted, "a bandit indoors is hidden")
	check(await battle.use_ability(augur, "scry", in_house(5, 0.1, 9), null), "the birds are sent")
	check(foe in battle.watch.spotted and foe.scried and foe.ghostly, "they find him, as a pale shape")
	check(not foe.alert, "and he doesn't notice")
	check(battle._target_problem(augur, "staff_bolt", foe.global_position, foe) != "", "he still can't be shot through the wall")
	battle._show_units_by_level()
	check(foe.visible, "he is drawn")
	battle.lingering.pass_turn()
	battle.watch.look()
	check(foe in battle.watch.spotted, "the birds stay for another turn")
	battle.lingering.pass_turn()
	battle.watch.look()
	check(foe not in battle.watch.spotted and foe in battle.watch.last_seen, "then leave, and he is only remembered")
	check(not foe.scried and not foe.ghostly, "without the glow")


func test_scried_then_seen() -> void:
	var foe := lone_foe()
	var augur := wizard("augur")
	alone(augur)
	foe.alert = false
	var behind := Vector3.INF
	await place(foe, in_house(8, 0.1, 6))
	for x in range(0, 11):
		await place(augur, in_house(x, 0.1, 18))
		if battle.exposure(augur.eye(), foe.global_position) == 0.0:
			behind = augur.global_position
			break
	await battle.use_ability(augur, "scry", in_house(5, 0.1, 9), null)
	var overlaid := func() -> bool: return foe.figure.find_children("*", "MeshInstance3D", true, false).any(func(part: MeshInstance3D) -> bool: return part.material_overlay != null)
	check(foe.ghostly and overlaid.call(), "only the birds see him, so he is a pale shape")
	await place(augur, in_house(6, 0.1, 6))
	battle.watch.notice(augur)
	check(foe.scried and not foe.ghostly and not overlaid.call(), "he turns solid as a wizard walks in on him")
	await place(augur, behind)
	battle.watch.look()
	check(foe.ghostly and overlaid.call(), "and is a pale shape again when only the birds can see him")


func test_augur_guides_warlock() -> void:
	var foe := lone_foe()
	var augur := wizard("augur")
	var warlock := wizard("warlock")
	for other in battle.living(Unit.Team.WIZARDS):
		if other != augur and other != warlock:
			other.alive = false
			other.collision_layer = 0
	foe.alert = false
	await place(foe, in_house(8, 0.1, 6))
	for x in range(0, 11):
		await place(warlock, in_house(x, 0.1, 11))
		if battle.exposure(warlock.eye(), foe.global_position) == 0.0:
			break
	await place(augur, warlock.global_position + battle.map.house.basis.z * 2)
	check(battle._target_problem(warlock, "unsettle", foe.global_position, foe) != "", "the warlock can't reach a bandit behind a wall")
	await battle.use_ability(augur, "scry", foe.global_position, null)
	check(battle._target_problem(warlock, "unsettle", foe.global_position, foe) == "", "until an augur beside them scries him")
	check(battle._target_problem(warlock, "drain", foe.global_position, foe) == "", "and can drain him too")
	check(battle._target_problem(warlock, "staff_bolt", foe.global_position, foe) != "", "but a bolt is still stopped by the wall")
	battle.select(warlock)
	battle.choose_ability("unsettle")
	battle.rig.look_at_point(foe.global_position)
	await create_timer(0.5).timeout
	await battle._physics_settled()
	var pointed := battle.rig.camera.unproject_position(foe.global_position + Vector3.UP)
	check(battle.pick(pointed).get("unit") == foe, "the player can point at him through the house")
	var near := augur.global_position
	await place(augur, warlock.global_position + battle.map.house.basis.z * 7)
	check("Augur" in battle._target_problem(warlock, "unsettle", foe.global_position, foe), "the augur has to stay close")
	await place(augur, near)
	battle.rng.seed = 3
	var nerve := foe.nerve
	for i in 4:
		warlock.start_turn()
		await battle.use_ability(warlock, "unsettle", foe.global_position, foe)
	check(foe.nerve < nerve, "the spell takes effect")
	check(foe.suspicion.distance_to(foe.global_position) < 1.0 or foe.broken, "and he can't tell where it came from")


func test_gust_parts_fog() -> void:
	lone_foe()
	var augur := wizard("augur")
	alone(augur)
	var at := await bare_ground()
	await place(augur, at + Vector3.BACK * 6)
	var beyond := battle.nav.ground_below(at + Vector3.FORWARD * 6 + Vector3.UP * 5)
	check(battle._target_problem(augur, "gust", at, null) != "", "a gust needs a target when there is no fog")
	battle.lingering.spread_fog(at, Rules.ABILITIES["fog"])
	check(battle.exposure(augur.eye(), beyond) == 0.0, "fog is in the way")
	check(await battle.use_ability(augur, "gust", at, null), "a gust can be aimed at the fog")
	check(battle.exposure(augur.eye(), beyond) > 0.5, "and lets them see through the gap")
	var across := at + Vector3.LEFT * 6 + Vector3.UP * Unit.EYE
	check(battle.lingering.hides(across, across + Vector3.RIGHT * 12), "but not through the rest of it")


func test_swamp_slows() -> void:
	lone_foe().alive = false
	var druid := wizard("druid")
	var at := await bare_ground()
	await place(druid, at + Vector3.BACK * 6)
	var beyond := battle.nav.ground_below(at + Vector3.FORWARD * 6 + Vector3.UP * 3)
	var before := battle.exposure(druid.eye(), beyond)
	check(await battle.use_ability(druid, "swamp", at, null), "the swamp is cast")
	check(battle.nav.is_mired(at) and not battle.nav.is_mired(at + Vector3.LEFT * 5), "it covers the right ground")
	check(battle.exposure(druid.eye(), beyond) == before and before > 0.0, "and doesn't block sight")
	await place(druid, at)
	druid.start_turn()
	battle.select(druid)
	var furthest := 0.0
	for id: int in battle._reach.cost:
		furthest = maxf(furthest, flat_gap(battle.nav.position_of(id), at))
	check(furthest < 5.0, "from the middle of it nobody gets far: %.1f m" % furthest)
	await battle.order_move(battle.nav.ground_below(at + Vector3.RIGHT * 2))
	check(absf(druid.mp - (Rules.MOVE_POINTS - 8.0)) < 0.7, "two metres of swamp cost eight, leaving %.1f" % druid.mp)
	await create_timer(1.5).timeout
	check(druid.figure.position.y < -0.2, "and they stand knee deep")
	druid.face(druid.global_position + Vector3(0.3, 0, 0))
	check(druid.figure.global_basis.y.is_equal_approx(Vector3.UP), "but upright")
	var there := druid.global_position + Vector3(0.3, 0, 0)
	check(druid.time_to(there, 1.0, true) > druid.time_to(there) * 3.0, "and wade slowly")
	druid.set_moving(true)
	druid.step_to(there, 1.0, true)
	check(druid.figure._player.current_animation == Wading.NAME, "with heavy steps")
	druid.set_moving(false)


func test_swamp_and_paths() -> void:
	var foe := lone_foe()
	var at := await bare_ground()
	battle.lingering.make_swamp(at, Rules.ABILITIES["swamp"])
	await place(foe, at + Vector3.FORWARD * 5.5)
	var goal := battle.nav.position_of(battle.nav.node_at(battle.nav.ground_below(at + Vector3.BACK * 5.5)))
	var path := battle.nav.path_to(await battle.routes(foe, 60.0), goal)
	check(path.size() > 1 and not Array(path).any(battle.nav.is_mired), "a bandit goes round a swamp when that is quicker")
	await place(foe, at)
	path = battle.nav.path_to(await battle.routes(foe, 60.0), goal)
	var walked := FoeAi.shorten(battle.nav, path, 12.0)
	check(battle.nav.effort_of(walked) <= 12.01 and NavField.length_of(walked) < 5.0, "and one in the middle wades out slowly")


func test_fire_boils_swamp() -> void:
	lone_foe()
	var at := await bare_ground()
	battle.lingering.make_swamp(at, Rules.ABILITIES["swamp"])
	var magus := wizard("magus")
	await place(magus, at + Vector3.BACK * 7)
	await battle.use_ability(magus, "wall_of_flame", at + Vector3.LEFT * 4, null, at + Vector3.RIGHT * 4)
	check(battle.lingering.swamps.is_empty() and battle.nav.mire.is_empty(), "fire dries a swamp")
	check(battle.lingering.fogs.size() == 1 and battle.lingering.flames.is_empty(), "leaving steam, and no fire")
	battle.lingering.pass_turn()
	check(battle.lingering.fogs.is_empty(), "which clears after a turn")
	fire_at(at)
	battle.lingering.make_swamp(at, Rules.ABILITIES["swamp"])
	check(battle.lingering.flames_at(at).is_empty(), "a swamp puts out fire already there")
	magus.start_turn()
	magus.cooldowns.clear()
	magus.energy = 10
	await battle.use_ability(magus, "fireball", at, null)
	check(battle.lingering.swamps.is_empty(), "a fireball dries it too")


func test_gust_into_swamp() -> void:
	var foe := lone_foe()
	var at := await bare_ground()
	battle.lingering.make_swamp(at, Rules.ABILITIES["swamp"])
	await place(foe, at + Vector3.BACK * 4.6)
	await battle._push(foe, at + Vector3.BACK * 9, 3.0)
	check(foe.stuck and battle.nav.is_mired(foe.global_position), "someone blown into a swamp is stuck")
	foe.start_turn()
	check(foe.mp == Rules.MOVE_POINTS * Rules.STUCK, "and loses half of their next turn's movement")
	foe.start_turn()
	check(foe.mp == Rules.MOVE_POINTS, "but not the one after")


func test_swamp_needs_soil() -> void:
	var druid := wizard("druid")
	await place(druid, in_house(5, 0.1, 5))
	check(battle._target_problem(druid, "swamp", in_house(5, 0, 4), null) != "", "a floor can't become swamp")


func test_crows_mob() -> void:
	var foe := lone_foe()
	var druid := wizard("druid")
	alone(druid)
	var at := await bare_ground()
	await place(druid, at + Vector3.BACK * 5)
	await place(foe, at + Vector3.FORWARD * 5)
	foe.alert = true
	foe.abilities = Rules.CLASSES["archer"]["abilities"]
	battle.watch.look()
	var aim := battle.chance_to_hit(foe, "bow", druid)
	check(battle.watch.reaction(foe, druid) == "bow", "an archer would react")
	check(await battle.use_ability(druid, "crows", foe.global_position, foe), "the crows are sent")
	check(foe.mobbed and absf(battle.chance_to_hit(foe, "bow", druid) - aim * Rules.CROW_AIM) < 0.01, "they spoil his aim")
	check(battle.watch.reaction(foe, druid) == "", "and he can't react")
	check(battle._target_problem(druid, "crows", foe.global_position, foe) != "", "he can't be mobbed twice")
	var nerve := foe.nerve
	battle.lingering.peck(foe)
	check(foe.hp == foe.max_hp - 5 and foe.nerve < nerve, "they hurt him a little and wear down his nerve")
	battle.lingering.pass_turn()
	check(foe.mobbed, "they stay for a second turn")
	battle.lingering.pass_turn()
	check(not foe.mobbed and battle.lingering.mobs.is_empty(), "and then leave")


func test_crows_driven_off() -> void:
	var foe := lone_foe()
	var druid := wizard("druid")
	alone(druid)
	var at := await bare_ground()
	await place(druid, at + Vector3.BACK * 6)
	await place(foe, at)
	battle.lingering.mob(druid, foe, Rules.ABILITIES["crows"])
	battle.lingering.spread_fog(at, Rules.ABILITIES["fog"])
	check(not foe.mobbed, "fog drives them off")
	check(battle.lingering.keeps_crows_off(at) != "", "and they won't fly into it")
	await place(foe, at + Vector3.FORWARD * 7)
	battle.lingering.mob(druid, foe, Rules.ABILITIES["crows"])
	await battle._walk(foe, PackedVector3Array([foe.global_position, battle.nav.ground_below(at + Vector3.FORWARD * 3)]))
	check(not foe.mobbed, "he can shake them off by running into it")
	battle.lingering.pass_turn()
	battle.lingering.pass_turn()
	battle.lingering.pass_turn()
	await place(foe, at)
	foe.hp = foe.max_hp
	battle.lingering.mob(druid, foe, Rules.ABILITIES["crows"])
	fire_at(at)
	battle.lingering.burn(foe)
	check(not foe.mobbed, "fire drives them off")
	battle.lingering.flames.clear()
	battle.lingering.mob(druid, foe, Rules.ABILITIES["crows"])
	battle.hurt(foe, 500)
	await process_frame
	await process_frame
	check(battle.lingering.mobs.is_empty(), "and they leave the dead")


func test_augur_guides_crows() -> void:
	var foe := lone_foe()
	var augur := wizard("augur")
	var druid := wizard("druid")
	alone(druid)
	augur.alive = true
	await place(foe, in_house(8, 0.1, 6))
	for x in range(0, 11):
		await place(druid, in_house(x, 0.1, 11))
		if battle.exposure(druid.eye(), foe.global_position) == 0.0:
			break
	await place(augur, druid.global_position + battle.map.house.basis.z * 2)
	check(battle._target_problem(druid, "crows", foe.global_position, foe) != "", "crows can't find a bandit behind a wall")
	await battle.use_ability(augur, "scry", foe.global_position, null)
	check(await battle.use_ability(druid, "crows", foe.global_position, foe), "until an augur beside the druid scries him")
	check(foe.mobbed, "and then they mob him indoors")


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
	battle.hurt(two[1], 500)
	check(two[1].is_down() and two[1].dying == 3 and not battle.over, "a wizard with no health is dying")
	battle.refresh()
	var tasks := battle.fallen.tasks(two[0])
	check(tasks.size() == 1 and "thorn" in tasks[0]["name"], "a wizard beside them can use the sleep-thorn")
	battle._tend(two[1])
	while battle.busy:
		await process_frame
	check(two[1].asleep and two[1].dying == 0, "which puts them in a coma")
	check(two[0].mp == Rules.MOVE_POINTS - Rules.THORN_COST, "for half a turn's movement")
	for i in 4:
		battle.fallen.pass_turn()
	check(two[1].asleep, "where they stay")


func test_dying_wizard_dies() -> void:
	var two: Array[Unit] = await pair()
	battle.hurt(two[1], 500)
	await place(two[0], two[0].global_position + Vector3.LEFT * 4)
	check(battle.fallen.tasks(two[0]).is_empty(), "nobody can help from a distance")
	battle.fallen.pass_turn()
	battle.fallen.pass_turn()
	check(two[1].is_down(), "two turns later they can still be saved")
	battle.fallen.pass_turn()
	check(not two[1].is_down(), "but not after three")
	battle.fallen.settle(true)
	check(battle.fallen.fates[two[1]] == Fallen.DEAD, "and they are dead for good")


func test_dragged_off_the_map() -> void:
	var two: Array[Unit] = await pair()
	battle.hurt(two[1], 500)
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
	await create_timer(0.5).timeout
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
	check(battle.fallen.fates[two[1]] == Fallen.COMA and battle.fallen.fates[two[0]] == Fallen.UNHURT, "one in a coma and one unhurt")


func test_withdrawing() -> void:
	var two: Array[Unit] = await pair()
	var third := wizard("augur")
	third.alive = true
	battle.hurt(two[1], 500)
	battle.hurt(third, 500)
	two[1].dying = 0
	two[1].asleep = true
	two[0].change_hp(-60)
	two[0].leave()
	battle._check_over()
	check(battle.over, "the battle ends when nobody is left standing")
	check(battle.fallen.fates[two[0]] == Fallen.WOUNDED, "whoever left is safe")
	check(battle.fallen.fates[two[1]] == Fallen.TAKEN, "a sleeper left behind is taken")
	check(battle.fallen.fates[third] == Fallen.DEAD, "and the dying are lost")


func test_winning_saves_the_fallen() -> void:
	var two: Array[Unit] = await pair()
	battle.hurt(two[1], 500)
	battle.hurt(battle.living(Unit.Team.FOE)[0], 500)
	battle._check_over()
	check(battle.over and battle.fallen.fates[two[1]] == Fallen.COMA, "winning saves the dying")


## Starts a new battle in a hundred, in place of the present one.
func go_to(hundred: Hundred) -> void:
	battle.queue_free()
	await process_frame
	Battle.hundred = hundred
	battle = load("res://scenes/main.tscn").instantiate()
	root.add_child(battle)
	while battle.busy:
		await process_frame


## Where every piece stands, and what kind each is.
func layout() -> Array:
	return battle.map.pieces.map(func(piece: Piece) -> Array: return [piece.index, piece.global_transform, piece.whole])


func test_land_is_the_same() -> void:
	for kind: Hundred.Kind in [Hundred.Kind.FARM, Hundred.Kind.WILD]:
		await go_to(Hundred.create("A", kind, 3))
		var first := layout()
		var ground := battle.map.heights.duplicate()
		await go_to(Hundred.create("A", kind, 3))
		check(layout() == first and battle.map.heights == ground, "one seed gives one landscape")
		await go_to(Hundred.create("B", kind, 4))
		check(layout() != first, "another seed gives another")
		# Everyone must be able to walk to everyone else.
		for seed in range(20, 26):
			await go_to(Hundred.create("C", kind, seed))
			var start := battle.units[0]
			var reach := battle.nav.flood(start.global_position, 400.0, [] as Array[Vector3])
			var stranded := battle.units.filter(func(unit: Unit) -> bool: return battle.nav.path_to(reach, unit.global_position).is_empty() and unit != start)
			check(stranded.is_empty(), "seed %d leaves %d people cut off" % [seed, stranded.size()])
			check(battle.living(Unit.Team.FOE).size() == 10, "and has all its bandits")


func test_damage_lasts() -> void:
	var hundred := Hundred.create("Farm", Hundred.Kind.FARM, 3)
	await go_to(hundred)
	var whole := battle.map.pieces.size()
	var walls := battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.remains == "rubble")
	var at: Vector3 = walls[0].global_position
	await battle._blast(battle.units[0], Rules.ABILITIES["fireball"], at)
	var gone := battle.map.lost.duplicate()
	check(not gone.is_empty(), "the fireball breaks something: %d" % gone.size())
	var mound := Vector3(12, 0, 14)
	mound.y = battle.map.ground_height(mound)
	battle.map.raise_ground(mound, 1.5, 2.0)
	battle.lingering.make_swamp(Vector3(-12, 0, 14), Rules.ABILITIES["swamp"])
	hundred.remember(battle)
	await go_to(hundred)
	check(battle.map.pieces.size() == whole - gone.size(), "it is still broken on the next visit")
	check(not battle.map.pieces.any(func(piece: Piece) -> bool: return piece.index in gone), "and the same pieces are missing")
	check(absf(battle.map.ground_height(mound) - mound.y - 2.0) < 0.1, "the mound is still there")
	check(battle.nav.is_mired(battle.nav.ground_below(Vector3(-12, 8, 14))), "and so is the swamp")
	# A visit that changes nothing should leave the same record.
	var before := [hundred.ruined.size(), hundred.mounds.size(), hundred.swamps.size(), hundred.scorches.size()]
	hundred.remember(battle)
	check(before == [hundred.ruined.size(), hundred.mounds.size(), hundred.swamps.size(), hundred.scorches.size()], "coming back does not double anything")


func test_repairs_go_upwards() -> void:
	var hundred := Hundred.create("Farm", Hundred.Kind.FARM, 3)
	await go_to(hundred)
	var home := battle.map.buildings[battle.map.main_building]
	for piece in battle.map.pieces:
		if piece.building == home:
			hundred.ruined[piece.index] = 0.0
	var all := hundred.ruined.size()
	var last := all
	for visit in 3:
		hundred.pass_days(80)
		await go_to(hundred)
		check(hundred.mended == 20 and hundred.ruined.size() == last - 20, "eighty days mend twenty pieces")
		last = hundred.ruined.size()
		var floating := battle.map.pieces.filter(func(piece: Piece) -> bool: return is_instance_valid(piece.support) and piece.support.index in hundred.ruined)
		check(floating.is_empty(), "and nothing is put back before what holds it up")
	hundred.pass_days(4000)
	await go_to(hundred)
	check(hundred.ruined.is_empty(), "in the end it is whole again")


func test_land_recovers() -> void:
	var wild := Hundred.create("Wild", Hundred.Kind.WILD, 5)
	await go_to(wild)
	var tree := -1
	var rock := -1
	for piece in battle.map.pieces:
		if piece.remains == "stump":
			tree = piece.index
		elif piece.remains == "stones":
			rock = piece.index
	wild.ruined = {tree: 0.0, rock: 0.0}
	wild.mounds = [{"at": Vector3(12, 0, 14), "radius": 1.5, "height": 2.0, "days": 0.0}]
	wild.swamps = [{"at": Vector3(-12, 0, 14), "radius": 4.0, "days": 0.0}]
	wild.pass_days(80)
	check(wild.mounds.size() == 1 and wild.swamps.is_empty(), "a swamp dries before a mound wears away")
	await go_to(wild)
	check(wild.ruined.size() == 2, "nobody mends anything in the wild")
	wild.pass_days(700)
	await go_to(wild)
	check(wild.ruined.keys() == [rock], "but trees grow back in two years")


func test_mission() -> void:
	Realm.current = Realm.create(5)
	var realm := Realm.current
	realm.squad_at = 12
	realm.party[0].recovery = 9.0
	var about := realm.mission()
	battle.queue_free()
	await process_frame
	Battle.mission = about
	Battle.hundred = about["hundred"]
	battle = load("res://scenes/main.tscn").instantiate()
	root.add_child(battle)
	while battle.busy:
		await process_frame
	var squad := battle.living(Unit.Team.WIZARDS)
	check(squad.size() == 5, "only the fit go into battle")
	check(squad[0].wizard == realm.party[1] and squad[0].title == realm.party[1].title, "each as themselves")
	var foes := battle.living(Unit.Team.FOE)
	check(foes.size() == realm.garrison(12) and foes[0].is_chief, "against the garrison and its leader")
	battle.hurt(squad[0], Rules.SCRATCHES)
	battle.hurt(squad[1], 60)
	var weeks := Fallen.weeks_of_rest(squad[1])
	squad[1].change_hp(60)
	check(weeks > 0 and Fallen.weeks_of_rest(squad[1]) == weeks, "mending a wound doesn't shorten the rest it needs")
	battle.hurt(squad[2], 500)
	for foe in foes:
		battle.hurt(foe, 500)
	battle._check_over()
	check(battle.over, "the battle ends")
	var scratched := squad[0].wizard
	var hurt := squad[1].wizard
	var fallen := squad[2].wizard
	battle._go_home()
	check(realm.holder(12) == Realm.Faction.PLAYER, "and the hundred is taken")
	check(scratched.is_fit(), "scratches need no rest")
	check(not hurt.is_fit() and hurt in realm.party, "the wounded need rest")
	check(fallen.recovery == Realm.COMA_DAYS and fallen in realm.party, "and those in a coma have to be carried")
	check(Battle.mission.is_empty(), "the battle leaves nothing behind")
	await process_frame
	await process_frame
	if current_scene:
		current_scene.queue_free()
	Realm.current = null


func test_wizards_differ() -> void:
	Realm.current = Realm.create(5)
	var realm := Realm.current
	realm.squad_at = 12
	var ruy := Wizard.create("magus", 1)
	var isolde := Wizard.create("magus", 0)
	isolde.worn["belt_1"] = "healing_draught"
	ruy.worn["weapon"] = "tyrfing"
	ruy.worn["offhand"] = "buckler"
	ruy.worn["body"] = "mail_shirt"
	ruy.talents.assign(["light_feet"])
	realm.party.assign([ruy, isolde])
	battle.queue_free()
	await process_frame
	Battle.mission = realm.mission()
	Battle.hundred = Battle.mission["hundred"]
	battle = load("res://scenes/main.tscn").instantiate()
	root.add_child(battle)
	while battle.busy:
		await process_frame
	var squad := battle.living(Unit.Team.WIZARDS)
	check(squad[0].hp == ruy.max_hp() and squad[0].max_mp == ruy.movement() and squad[1].energy == isolde.max_energy(), "they start the battle as they are")
	check(squad[0].ability("strike")["damage"] > 60 and squad[0].ability("strike")["name"] == "Tyrfing", "with the weapon they carry")
	var foe := lone_foe()
	foe.alert = true
	foe.spotted = true
	var strike := {"name": "Test", "kind": "attack", "melee": true, "range": 3.0, "damage": 40, "aim": 5.0}
	var at := clearing(1.5)
	place(foe, at)
	place(squad[0], at + Vector3(1.2, 0, 0))
	place(squad[1], at + Vector3(-1.2, 0, 0))
	await battle._physics_settled()
	check(battle.chance_to_hit(foe, "great_axe", squad[1]) > battle.chance_to_hit(foe, "great_axe", squad[0]) + 0.2, "a swordsman with a buckler is hard to hit")
	check(battle.chance_to_hit(squad[0], "strike", foe) > battle.chance_to_hit(squad[1], "strike", foe) + 0.2, "and hits more often")
	# Far too well aimed to miss for long.
	var before := squad[0].hp
	while squad[0].hp == before:
		await battle._attack(foe, strike, squad[0])
	check(before - squad[0].hp == 31, "mail turns part of a blow, which took %d" % (before - squad[0].hp))
	squad[1].change_hp(-60)
	var tasks := battle._tasks(squad[1])
	check(tasks.any(func(task: Dictionary) -> bool: return task["name"] == "Healing draught"), "a draught can be drunk")
	before = squad[1].hp
	await battle._drink(squad[1], "belt_1")
	check(squad[1].hp == before + 40 and isolde.worn.get("belt_1") == null, "once, and it mends")
	squad[0].energy = 2.0
	foe.hp = 5
	while foe.alive:
		await battle._attack(squad[0], squad[0].ability("strike"), foe)
	check(squad[0].energy == 5.0 and squad[0].kills == 1 and squad[0].deeds > 0.0, "Tyrfing feeds on a kill, which counts as a deed")
	battle.select(squad[1])
	battle.busy = false
	battle.show_sheet()
	check(battle.hud._sheet.visible and battle.hud._sheet.who == isolde and battle.hud._sheet._slots["weapon"].locked, "the sheet can be read in a battle, not changed")
	Battle.mission = {}
	Realm.current = null


func test_creatures_move() -> void:
	var everyone := Beast.KINDS.keys() + ["draugr", "cailleach", "washer", "huldra"]
	for kind: String in everyone:
		var creature: Node3D
		if kind in Beast.KINDS:
			creature = Beast.new()
			battle.add_child(creature)
			creature.setup(kind)
			check(creature.can("call"), kind + " has a call")
		else:
			creature = Figure.new()
			battle.add_child(creature)
			creature.setup(kind, Color.WHITE, "")
		var missing := ["idle", "walk", "run", "strike", "hit", "fall"].filter(func(action: String) -> bool: return not creature._player.has_animation(action))
		check(missing.is_empty(), "%s can do everything (missing %s)" % [kind, missing])
		var painted: ShaderMaterial = creature.find_children("*", "MeshInstance3D", true, false)[0].material_override
		check(painted.get_shader_parameter("colour_map") != null, kind + " is painted")
		creature.free()


## Everyone can reach everyone, and every house can be entered.
func test_outland_villages() -> void:
	var lands := OutlandMap.LANDS.keys()
	for i in 8:
		var land: String = lands[i % lands.size()]
		await go_to(Hundred.outland("V", land, 40 + i))
		var name := "%s %d" % [land, 40 + i]
		var map: OutlandMap = battle.map
		check(battle.living(Unit.Team.FOE).size() == 10 and battle.living(Unit.Team.FOE)[0].is_chief, name + " is held by people")
		var reach := battle.nav.flood(battle.units[0].global_position, 400.0, [] as Array[Vector3])
		for unit in battle.units:
			if unit != battle.units[0] and battle.nav.path_to(reach, unit.global_position).is_empty():
				check(false, "%s cuts off %s" % [name, unit.title])
		check(map.buildings.size() >= 4, "%s has %d houses" % [name, map.buildings.size()])
		for building in map.buildings:
			var hearth: Vector3 = building.place * Vector3(building.size().x - 1.5, 0.05, building.size().y / 2)
			var found := battle.nav.node_at(hearth)
			check(found >= 0 and reach.cost.has(found), "%s: the %s can be entered" % [name, building.called])
		if map.water == "sea":
			check(reach.cost.keys().all(func(id: int) -> bool: return battle.nav.position_of(id).y > map.deepest - 0.01), name + ": nobody walks on the sea bed")
			var boards := battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.called == "jetty")
			var end := battle.nav.node_at(boards[-1].global_position)
			check(end >= 0 and reach.cost.has(end), name + ": the jetty can be walked to its end")


func test_lairs() -> void:
	Atlas.survey()
	var names := []
	for i in Atlas.cells.size():
		names.append(Atlas.name_of(i))
	check(Atlas.LAIRS.keys().all(func(place: String) -> bool: return place in names), "every lair is on the map")
	check(Rules.CREATURES.keys().all(func(kind: String) -> bool: return kind in OutlandMap.LAIRS and kind in Rules.PACK), "every creature has a lair")
	for kind: String in Rules.CREATURES:
		var where: String = Atlas.LAIRS.find_key(kind)
		for seed in 2:
			await go_to(Hundred.outland(where, Atlas.outland_of(names.find(where)), 60 + seed, kind))
			var foes := battle.living(Unit.Team.FOE)
			check(foes.size() == Rules.pack_size(kind, 10) and foes.all(func(foe: Unit) -> bool: return foe.class_id == kind and foe.is_creature), "%d of the %s in %s" % [foes.size(), kind, where])
			var reach := battle.nav.flood(battle.units[0].global_position, 400.0, [] as Array[Vector3])
			for foe in foes:
				check(not battle.nav.path_to(reach, foe.global_position).is_empty(), "%s %d: it can get to the squad" % [kind, 60 + seed])


## Each can catch a wizard and hurt them, and keeps to its own rules.
func test_creatures_fight() -> void:
	for kind: String in Rules.CREATURES:
		await go_to(Hundred.outland("L", "moor", 5, kind))
		var foe := lone_foe()
		var magus := wizard("magus")
		await alone(magus)
		var at := clearing(4.0)
		await place(magus, at)
		await place(foe, at + Vector3(6, 0, 0))
		battle.watch.alarm(foe, magus.global_position)
		foe.start_turn()
		check(foe.mp == Rules.CREATURES[kind]["mp"], kind + " has its own pace")
		var hurt := false
		for i in 12:
			magus.hp = magus.max_hp
			magus.nerve = magus.max_nerve
			foe.start_turn()
			battle.player_turn = false
			battle.watch.look()
			for turn in foe.turns:
				await battle._act(foe)
			battle.player_turn = true
			battle.busy = false
			if magus.hp < magus.max_hp:
				hurt = true
				break
		check(hurt, kind + " hurts someone")
		if foe.fearless:
			var before := foe.nerve
			battle.morale.frighten(foe, 50.0)
			check(foe.nerve == before and not foe.broken, kind + " knows no fear")
		check(battle.nav.blocked_by(battle.positions_except(magus)).size() > 0, kind + " takes up room")


func test_bogs_belong() -> void:
	var hundred := Hundred.outland("M", "moor", 6)
	await go_to(hundred)
	check(not battle.map.bogs.is_empty() and battle.lingering.swamps.size() == battle.map.bogs.size(), "a moor has bogs")
	check(battle.nav.is_mired(battle.nav.ground_below(battle.map.bogs[0]["at"] + Vector3.UP * 2)), "that slow people down")
	hundred.remember(battle)
	check(hundred.swamps.is_empty(), "and are not mistaken for a spell's work")


func test_turf_wall_breached() -> void:
	var hundred := Hundred.outland("T", "waste", 3)
	await go_to(hundred)
	var walls := battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.remains == "sods")
	var wall: Piece = walls[1]
	var roofs := battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.support == wall).size()
	var at := wall.global_position + Vector3.UP
	var index := wall.index
	await battle._blast(battle.units[0], Rules.ABILITIES["fireball"], at)
	check(index not in battle.map.lost, "turf stands up to one fireball")
	for i in 2:
		if index not in battle.map.lost:
			await battle._blast(battle.units[0], Rules.ABILITIES["fireball"], at)
	check(index in battle.map.lost and roofs > 0, "but not to more, and the roof comes down with it")
	hundred.remember(battle)
	await go_to(hundred)
	check(not battle.map.pieces.any(func(piece: Piece) -> bool: return piece.index == index), "and it is still down on the next visit")


## Every plan on every kind of ground puts the enemy somewhere they could be.
func test_enemies_vary() -> void:
	for hundred: Hundred in [Hundred.examples()[1], Hundred.examples()[2], Hundred.examples()[4], Hundred.examples()[5], Hundred.examples()[6]]:
		battle.queue_free()
		await process_frame
		Battle.hundred = hundred
		battle = load("res://scenes/main.tscn").instantiate()
		root.add_child(battle)
		while battle.busy:
			await process_frame
		var squad: Array[Vector3] = []
		squad.assign(battle.living(Unit.Team.WIZARDS).map(func(u: Unit) -> Vector3: return u.global_position))
		var muster := Muster.new(battle.map, battle.nav, squad, battle.rng)
		var plans := {}
		var before := []
		var repeats := 0
		var last := -1
		for i in 12:
			var count := 4 + i % 7
			var posts := muster.arrange(count, last)
			repeats += int(muster.plan == last or posts.map(func(p: Dictionary) -> Vector3: return p["at"]) == before)
			last = muster.plan
			plans[last] = true
			before = posts.map(func(p: Dictionary) -> Vector3: return p["at"])
			var chiefs := posts.filter(func(p: Dictionary) -> bool: return p["class"] == "chief")
			var clear := before.all(func(p: Vector3) -> bool: return battle.nav.node_at(p) >= 0 and squad.all(func(w: Vector3) -> bool: return w.distance_to(p) >= Muster.CLEAR_OF_SQUAD))
			if posts.size() != count or chiefs.size() != 1 or posts[0]["class"] != "chief" or not clear:
				check(false, "%s, plan %d: %s" % [hundred.title, last, posts])
			for a in before.size():
				for b in a:
					if before[a].distance_to(before[b]) < 1.0:
						check(false, "%s, plan %d: two in one place" % [hundred.title, last])
		check(repeats == 0, "never the same twice running in %s" % hundred.title)
		check(plans.size() >= 3, "several plans are used in %s, got %d" % [hundred.title, plans.size()])


func reaches(from: Vector3, to: Vector3, within: float) -> bool:
	return battle.nav.path_to(battle.nav.flood(from, within, [] as Array[Vector3]), to).size() > 0


func test_castle_ways_in() -> void:
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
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
	castle.holder = Realm.Faction.FOE
	await go_to(castle)
	return battle.map as PalaceMap


func test_palace_ways_in() -> void:
	var palace: PalaceMap = await go_to_palace()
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
		var level := building.place.origin.y
		for door in building.doors:
			var way := building._section(door.x, door.y, 0.0)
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
	check_ways("palace")
	# Nor is any of the ground within its walls.
	var all := battle.nav.flood(palace.squad_start()[0], 500.0, [] as Array[Vector3])
	var cut_off := PackedStringArray()
	for x in range(-24, 21):
		for z in range(-28, 13):
			var p := Vector3(x, 0, z)
			p.y = palace.surface_height(p)
			var id := battle.nav.node_at(p, 0.3)
			if PalaceMap._outside(PalaceMap.OUTLINE, Vector2(x, z)) < -0.5 and id >= 0 and not all.cost.has(id):
				cut_off.append("%d,%d" % [x, z])
	check(cut_off.is_empty(), "palace: the ground is cut off at %s" % " ".join(cut_off))
	check(reaches(Vector3(-10, 0, 12), palace._along(PalaceMap.OUTLINE[2], PalaceMap.OUTLINE[3], 7.5, 6.0, 0.0).origin, 60.0), "palace: the ledge leads round to the gate")
	for hundred in Hundred.examples():
		# The floors of the redcap's tower have fallen in, and are meant to have.
		if hundred.style != "palace" and hundred.lair != "redcap":
			await go_to(hundred)
			check_ways(hundred.title)


func test_palace_ravine() -> void:
	var palace: PalaceMap = await go_to_palace()
	var ledge := Vector3(-11.6, 0, 11.6)
	check(reaches(Vector3(-1, 0, 25), ledge, 50.0), "down the goat path and up to the ledge")
	check(reaches(ledge, Vector3(-9.4, 0, 6.6), 9.0), "and in at the postern")
	check(absf(palace.surface_height(Vector3(5, 0, 16)) - palace.bed) < 1.5, "the ravine is deep")
	for piece: Piece in palace.pieces.duplicate():
		if piece.called == "bridge":
			await battle._blast(battle.units[0], Rules.ABILITIES["fireball"], piece.global_position)
			break
	check(palace.pieces.any(func(piece: Piece) -> bool: return piece.called == "bridge"), "one fireball doesn't bring down the bridge")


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
	await battle._world_changed(over, 6.0)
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
	check(up.any(func(foe: Unit) -> bool: return battle.exposure(foe.eye(), bank) > 0.3), "over the head of the bridge")
	var foot: Piece = palace.pieces.filter(func(piece: Piece) -> bool: return piece.building == tower and piece.level == 0)[0]
	check(await casts_to_break(foot, tower.place * Vector3(0, 1.2, -tower.radius)) == 3, "three casts bring it down")
	check(up.all(func(foe: Unit) -> bool: return foe.hp < foe.max_hp and foe.global_position.y < 3.0), "and them with it")


func test_gate_balcony() -> void:
	var palace: PalaceMap = await go_to_palace()
	var gate: Gatehouse = palace.buildings.filter(func(building: Building) -> bool: return building is Gatehouse)[0]
	var guards := battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return gate.lookouts().any(func(at: Vector3) -> bool: return at.distance_to(foe.global_position) < 0.6))
	check(guards.size() == 2, "two of the enemy stand over the gate, not %d" % guards.size())
	var bank := palace.squad_start()[4]
	for foe: Unit in guards:
		check(not foe.ability(foe.abilities[0]).get("melee", false), "who fight from a distance")
		check(foe.facing().dot(foe.global_position.direction_to(bank)) > 0.7, "and look towards the bridge")
		check(reaches(Vector3(4, 0, 0.5), foe.global_position, 60.0), "and can be reached from the yard")
		for at: Vector3 in [Vector3(25.4, 0, 17), Vector3(25, 0, 9.5)]:
			check(battle.exposure(foe.eye(), battle.nav.ground_below(at + Vector3.UP)) > 0.3, "and can see the first bridge and the outwork")
	await battle.end_turn()
	check(guards.all(func(foe: Unit) -> bool: return foe.alert or foe.facing().dot(foe.global_position.direction_to(bank)) > 0.6), "and go on looking")


## A place on the stair, so many times round from its foot.
func on_stair(tower: WatchTower, turns: float) -> Vector3:
	return tower.place * (Vector3(sin(turns * TAU), 0, cos(turns * TAU)) + Vector3.UP * turns * Building.STOREY)


func test_tower_opens() -> void:
	var palace: PalaceMap = await go_to_palace()
	var tower := palace._watch
	var druid := wizard("druid")
	battle.select(druid)
	await process_frame
	check(not tower.opened, "it is whole while nobody is near")
	druid.global_position = on_stair(tower, 0.4)
	var foes := battle.living(Unit.Team.FOE)
	foes[0].global_position = on_stair(tower, 1.4)
	foes[0].spotted = true
	battle.refresh()
	await process_frame
	check(tower.opened, "it opens for someone on the stair")
	check(foes[0].visible and druid.visible, "who can see the storey above without changing the floors shown")
	var towards := tower.place.origin.direction_to(battle.rig.camera.global_position)
	towards = Vector3(towards.x, 0, towards.z).normalized()
	check(tower.is_cut(tower.place.origin + towards * 2.5 + Vector3.UP), "the wall towards the camera is gone")
	check(not tower.is_cut(tower.place.origin - towards * 2.5 + Vector3.UP), "and the one behind isn't")
	battle.select(wizard("magus"))
	await process_frame
	check(tower.opened, "it stays open for an enemy who can be seen on the stair")
	foes[0].spotted = false
	druid.global_position = wizard("magus").global_position + Vector3(1, 0, 1)
	await process_frame
	check(not tower.opened, "and closes after them")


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
	await battle._physics_settled()
	check(battle.pick(battle.rig.camera.unproject_position(above.global_position + Vector3.UP)).get("unit") == above, "and they can be clicked on")
	battle._step_view(-1)
	check(house not in map.opened, "choosing a floor by hand closes it")
	battle._step_view(5)
	check(house in map.opened, "until the choice is given up")
	above.spotted = false
	battle.refresh()
	check(house not in map.opened and not walls[0].hidden_by_cutaway, "it closes when they are lost from sight")


func test_wall_walks_stay() -> void:
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
	for foe in battle.living(Unit.Team.FOE):
		foe.spotted = true
	battle.refresh()
	check(battle.map.opened.keys().all(func(building: Building) -> bool: return building.has_rooms()), "walls and towers aren't taken apart for people standing on them")


func test_range_on_a_wall() -> void:
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
	var magus := wizard("magus")
	var walk := Array(battle.nav.flood(battle.map.squad_start()[3], 500.0, [] as Array[Vector3]).cost.keys()).map(battle.nav.position_of).filter(func(p: Vector3) -> bool:
		var building := battle.map.building_at(p + Vector3.UP * 0.1)
		return building is Rampart and p.y > 5.5 and p.y < 6.5)
	check(not walk.is_empty(), "the wall can be walked on")
	await place(magus, walk[walk.size() / 2])
	battle.select(magus)
	for id: String in ["strike", "firebolt"]:
		battle.choose_ability(id)
		var points: PackedVector3Array = battle._range_view.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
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


func test_glance() -> void:
	var druid := wizard("druid")
	var foe := lone_foe()
	await place(foe, druid.global_position + Vector3(3, 0, 0))
	battle.rig.look_at_point(druid.global_position)
	await process_frame
	await process_frame
	var before := battle.rig.focus
	await battle._glance(druid, foe)
	check(battle.rig.focus.is_equal_approx(before), "the camera stays put for someone who is on the screen")
	battle.rig.look_at_point(druid.global_position + Vector3(25, 0, 0))
	await process_frame
	await process_frame
	check(not battle.rig.shows(foe.global_position), "someone off the screen")
	battle._glance(druid, foe)
	for i in 200:
		if battle.rig.shows(foe.global_position):
			break
		await process_frame
	check(battle.rig.shows(foe.global_position), "is brought into view")
	while not battle.rig.framed.is_empty():
		await process_frame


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
	await physics_frame
	var right := 0
	var wrong := 0
	for side in 8:
		battle.rig.yaw = side * TAU / 8
		battle.rig._apply()
		battle._open_towers()
		await physics_frame
		for person: Unit in [druid, foe]:
			var found := battle.pick(battle.rig.camera.unproject_position(person.global_position + Vector3.UP * 1.1))
			check(found.get("unit") == person, "%s can be clicked from side %d" % [person.title, side])
		for i in range(2, 32):
			var step := on_stair(tower, i / 16.0)
			var found := battle.pick(battle.rig.camera.unproject_position(step))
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


func test_gust_takes_several() -> void:
	var at := await huddle(1)
	var augur := wizard("augur")
	for unit in battle.units:
		unit.alive = false
	augur.alive = true
	augur.collision_layer = 2
	await place(augur, at + Vector3(0, 0, 6))
	var foes: Array[Unit] = battle.units.filter(func(unit: Unit) -> bool: return unit.class_id in ["brute", "archer"]).slice(0, 3)
	for i in 3:
		foes[i].alive = true
		foes[i].spotted = true
		await place(foes[i], at + Vector3([0.0, 0.8, 7.0][i], 0, [2.0, 0.0, 1.0][i]))
	check(battle.in_the_wind(augur, foes[0]) == [foes[1]], "a gust takes everyone in its way, and nobody else")
	battle.watch.look()
	for i in 8:
		augur.start_turn()
		augur.cooldowns.clear()
		augur.energy = augur.max_energy
		if foes[0].hp == foes[0].max_hp or foes[1].hp == foes[1].max_hp:
			check(await battle.use_ability(augur, "gust", foes[0].global_position, foes[0]), "it can be cast")
	check(foes[0].hp < foes[0].max_hp and foes[1].hp < foes[1].max_hp and foes[2].hp == foes[2].max_hp, "and it strikes them all")


func test_gust_dashes() -> void:
	var foe := lone_foe()
	var at := await bare_ground()
	battle.map._boulder(at + Vector3(0, 0, -2.2), 0.0)
	battle.map.pieces.back().index = -1
	await battle._world_changed(at, 4.0)
	await place(foe, at)
	await battle._push(foe, at + Vector3(0, 0, 4), 5.0, 8.0)
	check(foe.max_hp - foe.hp >= 16, "being thrown against a rock hurts")


func test_drain_gives() -> void:
	var at := await huddle(1)
	var warlock := wizard("warlock")
	warlock.alive = true
	await place(warlock, at + Vector3(0, 0, 3))
	var foe := lone_foe()
	await place(foe, at + Vector3(0, 0, -3))
	battle.watch.look()
	warlock.change_hp(-60)
	warlock.energy = 2.0
	var before := warlock.hp
	for i in 12:
		await battle._attack(warlock, warlock.ability("drain"), foe)
		if foe.hp < foe.max_hp:
			break
	check(warlock.hp == before + 24 and warlock.energy == 5.0, "a warlock takes health and energy")


func test_castle_wall_breached() -> void:
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
	var out := Vector3(17.5, 0, -10)
	var court := Vector3(12.8, 0, -5)
	check(not reaches(out, court, 14.0), "the wall keeps people out")
	await place(battle.units[0], Vector3(20, 0, -10))
	var needed := 0
	while needed < 8 and not reaches(out, Vector3(14.2, 0, -10), 14.0):
		await battle._blast(battle.units[0], Rules.ABILITIES["fireball"], Vector3(15.6, 1.2, -10))
		needed += 1
	check(needed >= 2 and needed < 8, "it takes several fireballs to breach, not %d" % needed)
	for i in 5:
		await battle._blast(battle.units[0], Rules.ABILITIES["fireball"], Vector3(16.4, 1.5, -17.0))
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
	check(battle._reach.cost.has(spot) and not battle._reach.blocked.has(spot), "and nothing in the movement area shows where he is")
	while battle._drawings_at_work > 0:
		await process_frame
	check(battle._reach.cost.has(spot) and not battle._reach.blocked.has(spot), "even once it is drawn exactly")
	await battle.order_move(foe.global_position)
	check(flat_gap(witch.global_position, foe.global_position) > 0.7, "she stops short of him, at %.2f m" % flat_gap(witch.global_position, foe.global_position))
	check(foe.spotted, "having found him")
	battle.refresh()
	check(battle._reach.blocked.has(spot), "and then he is in the way")


func test_own_attacks() -> void:
	var names := {}
	for id: String in ["magus", "druid", "sea_witch", "augur", "warlock"]:
		var who := wizard(id)
		var attack := who.ability("firebolt" if id == "magus" else "staff_bolt")
		check(attack["bolt"] in Bolts.KINDS and attack["name"] not in names, "%s has an attack of their own" % id)
		names[attack["name"]] = true
		if id != "magus":
			for what: String in ["mp", "energy", "range", "damage", "cooldown"]:
				check(attack[what] == Rules.ABILITIES["staff_bolt"][what], "which works as before")
	var before := battle.fx.bolts.get_child_count()
	for kind: String in Bolts.KINDS:
		for hit: bool in [true, false]:
			var from := battle.selected.global_position
			await battle.fx.bolts.loose(kind, from + Vector3.UP * 1.4, from + Vector3(5, 1, 3), from, hit)
	await create_timer(1.6).timeout
	check(battle.fx.bolts.get_child_count() == before, "and nothing is left of any in the air")


## One of the Foe's chosen, awake, in the battle.
func bring(name: String, at: Vector3) -> Unit:
	var who: Chosen = Chosen.every().filter(func(each: Chosen) -> bool: return each.title == name)[0]
	var unit := battle._spawn(who.class_id, Unit.Team.FOE, at, true, who.look, who)
	unit.alert = true
	unit.spotted = true
	await place(unit, Vector3(at.x, battle.map.ground_height(at) + 0.1, at.z))
	unit.start_turn()
	return unit


## Puts some of the squad close together, and takes the rest and all but one
## bandit out of it. Returns the middle of the ground they are on.
func huddle(count: int) -> Vector3:
	lone_foe()
	for i in range(count, 6):
		battle.units[i].alive = false
		battle.units[i].collision_layer = 0
	var at := await bare_ground()
	for i in count:
		await place(battle.units[i], at + Vector3((i - 1) * 1.1, 0, 3))
	return at


func test_chosen_cast() -> void:
	var at := await huddle(3)
	await place(lone_foe(), at + Vector3(9, 0, -9))
	for each: Array in [["Lady Rohese", ["fireball", "wall_of_flame"]], ["Brother Fenn", ["swamp", "crows"]], ["The Widow Carrow", ["fog"]]]:
		var who := await bring(each[0], at + Vector3(0, 0, -6))
		battle.watch.look()
		check(who.turns == 2 and who.max_hp > Rules.CLASSES[who.class_id]["hp"], "%s is a hard one to beat" % who.title)
		var spell := FoeAi.spell(battle, who)
		check(spell != null and spell.ability in each[1], "%s casts what they are known for" % who.title)
		if spell:
			battle.player_turn = false
			check(await battle.use_ability(who, spell.ability, spell.point, spell.target, spell.line_end), "and it can be cast")
			battle.player_turn = true
			check(who.energy < who.max_energy, "at a cost")
		who.alive = false
		who.collision_layer = 0
		for spells: Array in [battle.lingering.fogs, battle.lingering.swamps, battle.lingering.flames]:
			spells.clear()
		for i in 3:
			battle.units[i].alive = true
			battle.units[i].hp = battle.units[i].max_hp
	# They don't burn their own people to get at the squad.
	var lady := await bring("Lady Rohese", at + Vector3(0, 0, -6))
	var men: Array[Unit] = battle.units.filter(func(unit: Unit) -> bool: return unit.class_id in ["brute", "archer"]).slice(0, 4)
	for i in 4:
		men[i].alive = true
		men[i].hp = men[i].max_hp
		await place(men[i], at + Vector3((i - 1.5) * 1.1, 0, 2.0))
	battle.watch.look()
	var spell := FoeAi.spell(battle, lady)
	check(spell == null or spell.ability != "fireball", "nobody throws fire among their own")


func test_chosen_help_their_side() -> void:
	var at := await huddle(1)
	var man := lone_foe()
	man.alert = true
	await place(man, at + Vector3(2, 0, -8))
	man.hp = 10
	var widow := await bring("The Widow Carrow", at + Vector3(0, 0, -8))
	battle.watch.look()
	var spell := FoeAi.spell(battle, widow)
	check(spell != null and spell.ability == "mend" and spell.target == man, "the hurt are mended")
	widow.alive = false
	man.hp = man.max_hp
	man.nerve = 0.0
	man.broken = true
	var master := await bring("Master Crake", at + Vector3(0, 0, -8))
	battle.watch.look()
	spell = FoeAi.spell(battle, master)
	check(spell != null and spell.ability == "hearten" and spell.target == man, "and the frightened steadied")
	check(not FoeAi._score(battle, master, master.global_position, 0.0, battle.watch.targets(), FoeAi.Plan.new()) == INF, "and they can weigh a place to stand")


func test_chosen_leave() -> void:
	var at := await huddle(2)
	lone_foe().alive = true
	var who := await bring("Piers Gaunt", at + Vector3(0, 0, -7))
	battle.watch.look()
	check(not battle._has_had_enough(who), "one who is unhurt fights on")
	who.hp = 20
	check(battle._has_had_enough(who), "but not once badly hurt")
	Battle.mission = {"cornered": true}
	check(not battle._has_had_enough(who), "unless there is nowhere to go")
	Battle.mission = {}
	for i in 2:
		battle.units[i].abilities = []
	for turn in 8:
		if who.alive:
			await battle.end_turn()
	check(who.fled and who.leaving, "and so they get away")


func test_crows_on_a_wizard() -> void:
	var at := await huddle(1)
	var who := await bring("Brother Fenn", at + Vector3(0, 0, -8))
	battle.watch.look()
	var target := battle.units[0]
	battle.player_turn = false
	check(await battle.use_ability(who, "crows", target.global_position, target), "the enemy can send crows")
	battle.player_turn = true
	check(target.mobbed and battle.watch.reaction(target, who) == "", "whoever they mob can't react")
	var before := target.hp
	battle.lingering.peck(target)
	check(target.hp < before, "and is pecked")


func test_enemy_birds() -> void:
	await huddle(1)
	var target := battle.units[0]
	await place(target, in_house(1, 0, 6))
	var who := await bring("Piers Gaunt", in_house(1, 0, 16))
	battle.watch.look()
	check(battle.watch.targets().is_empty(), "a wizard indoors can't be seen from outside")
	battle.lingering.scry(who, target.global_position, who.ability("scry"))
	battle.watch.look()
	check(target in battle.watch.targets(), "until the enemy's birds are over the roof")
	check(not battle.lingering.scried(target.global_position), "which show the squad nothing")


func test_wither_heals() -> void:
	var at := await huddle(1)
	var blade := battle._spawn("sworn", Unit.Team.FOE, at, true)
	blade.alert = true
	await place(blade, at + Vector3(0, 0, -1))
	blade.start_turn()
	blade.change_hp(-50)
	var before := blade.hp
	var target := battle.units[0]
	battle.watch.look()
	for i in 12:
		await battle._attack(blade, blade.ability("wither"), target)
		if target.hp < target.max_hp:
			break
	check(target.hp < target.max_hp and blade.hp == before + Rules.ABILITIES["wither"]["life"], "what it takes from one it gives to the other")


func test_school_of_the_foe() -> void:
	Realm.current = Realm.create(5)
	var realm := Realm.current
	var palace := Atlas.castle_of(8)
	realm.squad_at = palace
	for i in 5:
		realm._send(realm.chosen[i], Chosen.Errand.GUARD if i < 2 else Chosen.Errand.HIDE, palace)
	var about := realm.mission()
	battle.queue_free()
	await process_frame
	Battle.mission = about
	Battle.hundred = about["hundred"]
	battle = load("res://scenes/main.tscn").instantiate()
	root.add_child(battle)
	while battle.busy:
		await process_frame
	var foes := battle.living(Unit.Team.FOE)
	check(foes.size() == about["count"], "everyone has a place")
	check(foes.filter(func(foe: Unit) -> bool: return foe.chosen != null).size() == 2, "with the chosen who are there")
	check(foes.all(func(foe: Unit) -> bool: return foe.chosen or foe.class_id in ["sworn", "acolyte", "adept"]), "and nobody at the palace is a mere bandit")
	check(foes.any(func(foe: Unit) -> bool: return foe.class_id == "adept"), "someone teaches them")
	check(battle.units[0].is_shaken() == (Realm.IN_THE_DARK < Rules.SHAKEN) and battle.units[0].nerve < battle.units[0].max_nerve, "six are too many for the light this far away")
	var first := foes[0].chosen
	var second := foes[1].chosen
	battle.hurt(foes[0], 999)
	battle.hurt(foes[1], 30)
	battle._credit(battle.units[0], foes[1])
	foes[1].leave()
	for foe in foes.slice(2):
		battle.hurt(foe, 999)
	battle._check_over()
	battle._go_home()
	check(first.dead and realm.living_chosen().size() == 4, "one who falls is dead for good")
	check(not second.dead and second.at == -1 and not second.is_fit(), "one who gets away is hurt, and hides")
	check(second.grudge == realm.wizards[0].title and second.met and second.greeting([second.grudge]).contains(second.grudge), "and remembers who did it")
	await process_frame
	await process_frame
	if current_scene:
		current_scene.queue_free()
	Realm.current = null


func test_boats_stay_dry() -> void:
	for land: Array in [["waste", 3], ["coast", 4]]:
		await go_to(Hundred.outland("X", land[0], land[1]))
		var boats := battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.called in ["boat", "longship"])
		check(boats.size() >= 2, "there are boats on the %s" % land[0])
		for boat: Piece in boats:
			var long := boat.called == "longship"
			for x: float in [-0.5, 0.0, 0.5]:
				# The bottom boards lie halfway up the sides.
				var boards: Vector3 = boat.global_transform * Vector3(x * (4.2 if long else 2.4), 0.47 if long else 0.36, 0)
				check(boards.y > maxf(battle.map.ground_height(boards), 0.0), "the %s on the %s is dry inside" % [boat.called, land[0]])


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
	battle.rig._apply()
	var found := battle.pick(battle.rig.camera.unproject_position(ground))
	check(found["point"].distance_to(ground) < 0.4, "the ground under the arch can be pointed at, not %s" % found["point"])
	for along: float in [-2.0, 0.0, 2.0]:
		await place(foe, gate.place * Vector3(Gatehouse.WIDE / 2, 0, Gatehouse.DEEP / 2 + along))
		foe.spotted = true
		var seen := 0
		var missed := 0
		for i in 12:
			battle.rig.yaw = i * TAU / 12
			battle.rig.look_at_point(foe.global_position)
			battle.rig._apply()
			battle._update_view_level()
			if not foe.visible:
				continue
			for high: float in [0.5, 1.0, 1.5]:
				var at := foe.global_position + Vector3.UP * high
				if in_plain_sight(at):
					seen += 1
					if battle.pick(battle.rig.camera.unproject_position(at)).get("unit") != foe:
						missed += 1
		check(seen > 0 and missed == 0, "someone %.1f m along the gateway can be pointed at, missed %d of %d" % [along, missed, seen])


func test_castle_defended() -> void:
	var castle := Hundred.create("Castle", Hundred.Kind.CASTLE)
	castle.holder = Realm.Faction.PLAYER
	await go_to(castle)
	check(battle.living(Unit.Team.WIZARDS).all(func(u: Unit) -> bool: return absf(u.global_position.x) < CastleMap.COURT and u.global_position.z < 8.5), "the squad waits inside its own castle")
	check(battle.living(Unit.Team.FOE).all(func(u: Unit) -> bool: return not battle.map.building_at(u.global_position) and maxf(absf(u.global_position.x), absf(u.global_position.z + 4.5)) > 21.0), "and the enemy outside it")


func test_strongholds_hold() -> void:
	var bandits := func() -> Array: return battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return not foe.is_chief)
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
	check(bandits.call().all(func(foe: Unit) -> bool: return foe.max_nerve >= Rules.FOE_NERVE.x * Rules.CASTLE_NERVE), "those who hold a castle are braver")
	var palace: PalaceMap = await go_to_palace()
	check(bandits.call().all(func(foe: Unit) -> bool: return foe.max_nerve >= Rules.FOE_NERVE.x * Rules.PALACE_NERVE), "and in the palace braver still")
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
	foe.nerve = 0.0
	foe.broken = true
	check(not battle.morale.is_cornered(foe), "someone whose nerve has gone")
	var turns := 0
	while foe.broken and turns < 8:
		foe.start_turn()
		await battle.morale.fall_back(foe)
		turns += 1
	check(not foe.fled and foe.alive and palace.is_post(foe.global_position), "stays within the walls")
	check(not foe.broken and turns >= 2, "and is ready to fight again after %d turns" % turns)
	foe.broken = true
	await place(battle.units[0], foe.global_position + Vector3(1.5, 0, 0))
	battle.watch.look()
	check(battle.morale.is_cornered(foe) or battle.watch.targets().is_empty(), "or at once if cornered")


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


func test_spells_fade_away() -> void:
	lone_foe()
	fire_at(await bare_ground())
	for i in 3:
		check(battle.lingering.flames.size() == 1, "still burning after %d turns" % i)
		battle.lingering.pass_turn()
	check(battle.lingering.flames.is_empty() and battle.lingering.hot.is_empty(), "burned out after three")
	var far := Rules.faded(Rules.ABILITIES["fog"], 25.0)
	check(far["radius"] < 5.0, "fog cast from too far away is smaller")


func test_flame_takes_two_clicks() -> void:
	lone_foe()
	var magus := wizard("magus")
	var at := await bare_ground()
	await place(magus, at + Vector3.BACK * 5)
	battle.select(magus)
	battle.choose_ability("wall_of_flame")
	battle._preview(at, null)
	battle._click({"point": at + Vector3.LEFT * 3})
	check(battle._line_from != Vector3.INF and battle.lingering.flames.is_empty(), "the first click sets one end")
	check("Burns" in battle._preview(at + Vector3.RIGHT * 3, null), "the preview says what it will do")
	battle._click({"point": at + Vector3.RIGHT * 3})
	while battle.busy:
		await process_frame
	check(battle.lingering.flames.size() == 1 and battle._line_from == Vector3.INF, "the second lights it")
	check("Wall of flame" in battle.lingering.describe(at), "and it is described on pointing at it")


func test_real_battle_runs() -> void:
	# Both sides, by the real rules, with wizards that walk forward and attack.
	for i in 6:
		for unit in battle.living(Unit.Team.WIZARDS):
			if battle.over or not unit.alive:
				break
			battle.select(unit)
			for foe: Unit in battle.watch.spotted.keys():
				if foe.alive and battle._target_problem(unit, unit.abilities[1], foe.global_position, foe) == "":
					await battle.use_ability(unit, unit.abilities[1], foe.global_position, foe)
			if battle._reach and unit.alive and not battle.over:
				var best := unit.global_position
				for id: int in battle._reach.cost:
					var p := battle.nav.position_of(id)
					if p.z < best.z and battle._reach.cost[id] < 7.0:
						best = p
				await battle.order_move(best)
		if battle.over:
			break
		await battle.end_turn()
		check(battle.over or battle.player_turn, "turn %d comes round" % battle.turn)
	print("      health left: %s" % [battle.units.slice(0, 6).map(func(u: Unit) -> int: return u.hp)])
	print("      after %d turns: %d wizards, %d bandits, %d alert" % [battle.turn, battle.living(Unit.Team.WIZARDS).size(), battle.living(Unit.Team.FOE).size(), battle.living(Unit.Team.FOE).filter(func(f: Unit) -> bool: return f.alert).size()])


# --- The town ---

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
		await process_frame
	check(inn in battle._blocking, "the inn is in the way")
	var roof_hidden := true
	for piece in battle.map.pieces:
		if piece.building == inn and piece.level == 2:
			roof_hidden = roof_hidden and piece.hidden_by_cutaway
	check(roof_hidden, "so its roof is hidden")
	battle.rig.look_at_point(Vector3(-28, 0, 0))
	battle.rig.yaw = 0.0
	battle.rig.tilt = 1.5
	for i in 20:
		await process_frame
	check(battle._blocking.is_empty(), "nothing is hidden when nothing is in the way")


func test_town_horses() -> void:
	var horse := battle.map.horses[0]
	var pieces := battle.map.pieces.size()
	check(horse._player.current_animation == "idle", "the horse rests")
	battle.map.startle(horse.global_position + Vector3(5, 0, 0), 12.0)
	check(horse._player.current_animation == "rear", "and rears when something explodes nearby")
	battle.map.blast(horse.global_position + Vector3.UP, 0.5, 60)
	check(is_instance_valid(horse) and battle.map.horses[0].get_parent() in battle.map.pieces, "but is not destroyed")
	check(battle.map.pieces.size() <= pieces, "nothing new appears")

extends BattleTest
## Whose turn it is, what the keys do, and what the screen shows.


func is_scripted() -> bool:
	return true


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
	check(battle.aim.exposure(archer.eye(), battle.units[0].global_position) == 0.0, "the archer can't see anyone")
	for i in 3:
		if not battle.over and battle.map.level_at(archer.global_position) == 1:
			await battle.end_turn()
	check(battle.map.level_at(archer.global_position) != 1, "an archer with no target leaves the upper floor")


func test_battle_can_be_won() -> void:
	for foe in battle.living(Unit.Team.FOE):
		battle.harm.hurt(foe, 999)
	battle.check_over()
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
		await tree.process_frame
	check(flat_gap(unit.global_position, target) < 0.15, "clicking the ground walks there")
	press(KEY_3)
	check(battle.ability == "fireball", "3 readies the third ability")
	press(KEY_ESCAPE)
	check(battle.ability == "", "Escape cancels it")
	press(KEY_TAB)
	check(battle.selected == battle.units[1], "Tab picks the next wizard")
	press(KEY_P)
	check(battle.crowd.is_empty(), "P does nothing for players")
	var was := DebugMode.on
	DebugMode.on = true
	press(KEY_P)
	DebugMode.on = was
	check(battle.units.size() + battle.crowd.size() == 30, "but in debug mode it fills the map to 30 figures")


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


func test_reserve_buttons() -> void:
	var unit := battle.selected
	var id: String = unit.abilities[1]
	var small := func(i: int) -> Button: return battle.hud._buttons.get_child(i + 1).get_node("Reserve")
	small.call(1).pressed.emit()
	check(unit.reserved == id and battle.ability == "", "the small button reserves an ability, and doesn't choose it")
	check(small.call(1).get_meta("on") and not small.call(0).get_meta("on"), "and is lit up")
	press(KEY_1, true)
	check(unit.reserved == unit.abilities[0], "Shift and a number reserves another in its place")
	battle.select(battle.living(Unit.Team.WIZARDS)[1])
	check(battle.selected.reserved == "" and unit.reserved != "", "each wizard has their own")
	battle.select(unit)
	press(KEY_1, true)
	check(unit.reserved == "" and not small.call(0).get_meta("on"), "and the same keys let go of it")
	press(KEY_1, false)
	check(battle.ability == unit.abilities[0], "a number alone still chooses it")
	unit.cooldowns[id] = 2
	battle.refresh()
	check(not small.call(1).visible, "what can't be used can't be reserved")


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
		tree.root.add_child(hud)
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


func test_fineness() -> void:
	Fineness.step = 0
	var fineness := Fineness.new()
	battle.add_child(fineness)
	var tell := func(took: float, times: int, to := fineness) -> void:
		for i in times:
			to.consider(took)
	tell.call(12.0, 20)
	check(Fineness.step == 0, "a card that keeps up draws at full size")
	tell.call(30.0, 1)
	tell.call(12.0, 1)
	check(Fineness.step == 0, "one slow moment changes nothing")
	tell.call(18.0, Fineness.BEFORE_COARSER)
	check(Fineness.step == 1 and tree.root.scaling_3d_scale < 1.0, "a slow card draws a little smaller")
	tell.call(2.0, 40)
	check(Fineness.step == 1, "and doesn't go to and fro in one battle")
	tell.call(30.0, 40)
	check(Fineness.step == Fineness.STEPS.size() - 1, "it stops at the smallest size")
	fineness.free()
	check(tree.root.scaling_3d_scale == 1.0, "the county map is at full size")
	fineness = Fineness.new()
	battle.add_child(fineness)
	tell.call(2.0, Fineness.BEFORE_FINER * Fineness.STEPS.size(), fineness)
	check(Fineness.step == 0, "the next battle tries finer again")
	fineness.free()


## Walks somebody a little way sideways and back, as several moves.
func _dither(who: Unit, moves: int) -> void:
	for i in moves:
		var here := who.global_position
		await battle.walking.along(who, PackedVector3Array([here, here + Vector3(0.5 if i % 2 == 0 else -0.5, 0, 0)]))


func test_one_reaction_for_each_pair() -> void:
	battle.setup.reactions = true
	var foe := lone_foe()
	var magus := wizard("magus")
	var druid := wizard("druid")
	for unit in battle.living(Unit.Team.WIZARDS):
		if unit != magus and unit != druid:
			unit.alive = false
	var at := await bare_ground()
	await place(magus, at + Vector3(-1.5, 0, 3))
	await place(druid, at + Vector3(1.5, 0, 3))
	await place(foe, at + Vector3.FORWARD * 3)
	foe.alert = true
	foe.abilities = Beings.FOLK["archer"]["abilities"]
	for unit: Unit in [magus, druid, foe]:
		unit.max_hp = 1000
		unit.hp = 1000
		unit.nerve.left = 1000.0
		unit.start_turn()
	battle.watch.look()
	battle.selected = magus
	check("1 could react" in battle.previews.cover(magus.global_position), "the archer is ready for the magus")
	foe.mp = 100.0
	await _dither(magus, 4)
	check(foe.mp == 94.0, "one shot for four short moves, and it is paid for: %.1f left" % foe.mp)
	check("0 could react" in battle.previews.cover(magus.global_position), "the preview knows that it is spent")
	await _dither(druid, 3)
	check(foe.mp == 88.0, "another wizard is shot at as well, once: %.1f left" % foe.mp)
	magus.start_turn()
	await _dither(magus, 2)
	check(foe.mp == 82.0, "and the first again in the next turn: %.1f left" % foe.mp)
	magus.mp = 100.0
	druid.mp = 100.0
	await _dither(foe, 4)
	check(magus.mp == 96.0 and druid.mp == 96.0, "each wizard shoots once as well: %.1f and %.1f left" % [magus.mp, druid.mp])


func test_parting_blow_is_the_reaction() -> void:
	battle.setup.reactions = true
	var pair := await duel(1.4)
	var who := pair[0]
	var foe := pair[1]
	who.max_hp = 1000
	who.hp = 1000
	who.start_turn()
	foe.mp = 100.0
	var here := who.global_position
	await battle.walking.along(who, PackedVector3Array([here, here + Vector3(0, 0, 3)]))
	check(foe in who.answered and foe.mp == 100.0, "a blow at someone who leaves is free")
	await place(who, here)
	who.hp = 1000
	await battle.walking.along(who, PackedVector3Array([here, here + Vector3(0, 0, 3)]))
	check(who.hp == 1000 and foe.mp == 100.0, "and is all that they get that turn")

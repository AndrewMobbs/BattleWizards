extends BattleTest
## Monsters and their lairs.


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

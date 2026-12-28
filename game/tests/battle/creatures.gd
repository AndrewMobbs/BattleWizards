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
	check(Beings.CREATURES.keys().all(func(kind: String) -> bool: return kind in OutlandMap.LAIRS), "every creature has a lair")
	for kind: String in Beings.CREATURES:
		var where: String = Atlas.LAIRS.find_key(kind)
		for seed in 2:
			await go_to(Hundred.outland(where, Atlas.outland_of(names.find(where)), 60 + seed, kind))
			var foes := battle.living(Unit.Team.FOE)
			check(foes.size() == Beings.pack_size(kind, 10) and foes.all(func(foe: Unit) -> bool: return foe.class_id == kind and foe.is_creature), "%d of the %s in %s" % [foes.size(), kind, where])
			var reach := battle.nav.flood(battle.units[0].global_position, 400.0, [] as Array[Vector3])
			for foe in foes:
				check(not battle.nav.path_to(reach, foe.global_position).is_empty(), "%s %d: it can get to the squad" % [kind, 60 + seed])


## Each can catch a wizard and hurt them, and keeps to its own rules.
func test_creatures_fight() -> void:
	for kind: String in Beings.CREATURES:
		await go_to(Hundred.outland("L", "moor", 5, kind))
		var foe := lone_foe()
		var magus := wizard("magus")
		await alone(magus)
		var at := clearing(4.0)
		await place(magus, at)
		await place(foe, at + Vector3(6, 0, 0))
		battle.watch.alarm(foe, magus.global_position)
		foe.start_turn()
		check(foe.mp == Beings.CREATURES[kind]["mp"], kind + " has its own pace")
		var hurt := false
		for i in 12:
			magus.hp = magus.max_hp
			magus.nerve.left = magus.nerve.most
			foe.start_turn()
			battle.player_turn = false
			battle.watch.look()
			for turn in foe.turns:
				await battle.foe_turn.act(foe)
			battle.player_turn = true
			battle.busy = false
			if magus.hp < magus.max_hp:
				hurt = true
				break
		check(hurt, kind + " hurts someone")
		if foe.nerve.fearless:
			var before := foe.nerve.left
			battle.morale.frighten(foe, 50.0)
			check(foe.nerve.left == before and not foe.nerve.broken, kind + " knows no fear")
		check(battle.nav.blocked_by(battle.positions_except(magus)).size() > 0, kind + " takes up room")


## Puts a druid in a creature's lair, with that many of the creatures a metre
## apart in the open, starting at the place returned.
func _druid_among(kind: String, count: int) -> Vector3:
	await go_to(Hundred.outland("L", "moor", 5, kind))
	var druid := wizard("druid")
	alone(druid)
	var at := clearing(5.0)
	await place(druid, at + Vector3(0, 0, 9))
	var foes := battle.living(Unit.Team.FOE)
	for i in foes.size():
		if i < count:
			await place(foes[i], at + Vector3(i, 0, 0))
			foes[i].nerve.most = 12.0
			foes[i].nerve.left = 12.0
		else:
			foes[i].alive = false
			foes[i].collision_layer = 0
	battle.watch.look()
	return at


func test_animals_can_be_panicked() -> void:
	var at := await _druid_among("varg", 3)
	var druid := wizard("druid")
	var pack := battle.living(Unit.Team.FOE)
	await place(pack[2], at + Vector3(6, 0, 0))
	pack[0].nerve.left = 5.0
	var cast := Cast.new(battle, druid, "panic_beasts", at)
	check("enough to break" in cast.spell.preview(cast), "the player is told what it would do")
	var before := druid.nerve.left
	check(await battle.use_ability(druid, "panic_beasts", at, null), "it is cast")
	check(pack[0].nerve.broken, "a nervous varg breaks")
	check(pack[1].nerve.left < 7.0 and pack[1].nerve.left > 3.0 and pack[1].nerve.is_shaken() and not pack[1].nerve.broken, "a bold one is shaken: %.1f" % pack[1].nerve.left)
	check(pack[2].nerve.left == 12.0, "and one outside it feels nothing")
	check(pack.all(func(foe: Unit) -> bool: return foe.hp == foe.max_hp), "nobody is hurt")
	check(pack[0].alert and pack[1].alert, "they know there is a fight")
	check(druid.deeds >= Growth.DEED_ROUT, "the druid gets the credit")
	await cast_at("panic_beasts", druid.global_position, druid)
	check(druid.nerve.left == before and druid.hp == druid.max_hp, "it does nothing to people")


func test_walls_keep_panic_out() -> void:
	check(Abilities.blast_fright(8.0, 0.0, 4.0, 1.0) == 8.0 and Abilities.blast_fright(8.0, 0.0, 4.0, 0.2) == 8.0, "cover is no help")
	check(Abilities.blast_fright(8.0, 1.0, 4.0, 0.0) == 0.0 and Abilities.blast_fright(8.0, 4.0, 4.0, 1.0) == 0.0, "but a wall is, and distance")
	check(Abilities.blast_fright(8.0, 3.0, 4.0, 1.0) < Abilities.blast_fright(8.0, 1.0, 4.0, 1.0), "it is worst in the middle")


## The big ones fear nothing else, but this can drive them off.
func test_great_beasts_can_be_panicked() -> void:
	for kind: String in Beings.CREATURES:
		var at := await _druid_among(kind, 1)
		var druid := wizard("druid")
		var foe := battle.living(Unit.Team.FOE)[0]
		await cast_at("panic_beasts", at, druid)
		check((foe.nerve.left < 12.0) == Beings.CREATURES[kind].get("animal", false), "%s: %.1f nerve left" % [kind, foe.nerve.left])
		if not foe.animal or not foe.nerve.fearless:
			continue
		check(foe.nerve.is_shaken() and not foe.nerve.broken, kind + " is shaken by the first")
		await cast_at("panic_beasts", at, druid)
		check(foe.nerve.broken, kind + " is broken by the second")
		druid.mp = 0.0
		for i in 8:
			if battle.over:
				break
			foe.nerve.left = 0.0
			await battle.end_turn()
			druid.mp = 0.0
		check(foe.fled and battle.over, kind + " runs off the map, which wins the battle")


func test_bogs_belong() -> void:
	var hundred := Hundred.outland("M", "moor", 6)
	await go_to(hundred)
	check(not battle.map.bogs.is_empty() and battle.lingering.of(Swamp).size() == battle.map.bogs.size(), "a moor has bogs")
	check(battle.nav.is_mired(battle.nav.ground_below(battle.map.bogs[0]["at"] + Vector3.UP * 2)), "that slow people down")
	battle.leave_marks()
	check(hundred.swamps.is_empty(), "and are not mistaken for a spell's work")


## Puts some of a pack in the open and the magus and druid somewhere else, with
## everyone awake. Returns the pack.
func _pack(kind: String, count: int, gap: float) -> Array[Unit]:
	await go_to(Hundred.outland("L", "moor", 5, kind))
	var foes := battle.living(Unit.Team.FOE)
	for unit in battle.living(Unit.Team.WIZARDS):
		if unit.class_id not in ["magus", "druid"] or unit != wizard(unit.class_id):
			unit.alive = false
			unit.collision_layer = 0
	var at := clearing(3.0)
	await place(wizard("magus"), at)
	await place(wizard("druid"), at + Vector3(1.5, 0, 0))
	for i in foes.size():
		foes[i].alive = i < count
		foes[i].collision_layer = 2 if i < count else 0
		if i < count:
			foes[i].alert = true
			foes[i].global_position = at + Vector3(i * 1.5, 0, -gap)
	battle.watch.look()
	return foes.slice(0, count)


func test_one_cry_wakes_the_lair() -> void:
	for kind: String in ["varg", "draugr"]:
		await go_to(Hundred.outland("L", "waste", 5, kind))
		var foes := battle.living(Unit.Team.FOE)
		check(foes.size() > 1 and foes.all(func(foe: Unit) -> bool: return not foe.alert), "a lair of %s is asleep at first" % kind)
		battle.watch.alarm(foes[0], battle.units[0].global_position)
		check(foes.all(func(foe: Unit) -> bool: return foe.alert), "but not once one of them has noticed something")
		check(foes.all(func(foe: Unit) -> bool: return foe.mp == 0.0), "though none of them can react yet")


func test_a_pack_waits_for_the_rest() -> void:
	var foes := await _pack("varg", 4, 35.0)
	battle.pack.confer()
	check(battle.pack.stalking and battle.pack.prey != null, "far away, they creep up")
	for i in Bands.PACK_PATIENCE:
		battle.pack.confer()
	check(battle.pack.rushing and not battle.pack.stalking, "but not for ever")
	for i in 2:
		foes[i].global_position = battle.units[0].global_position + Vector3(i * 1.5, 0, -10)
	battle.pack.confer()
	check(battle.pack.prey != null and not battle.pack._are_near(foes, battle.pack.quarry()), "two of four aren't enough")
	foes[2].global_position = battle.units[0].global_position + Vector3(3, 0, -10)
	battle.pack.confer()
	check(not battle.pack.stalking and not battle.pack.rushing, "three are, and they attack")


func test_a_pack_picks_one_victim() -> void:
	await _pack("varg", 4, 12.0)
	var druid := wizard("druid")
	druid.hp = druid.max_hp / 4
	battle.pack.confer()
	check(battle.pack.prey == druid, "they go for whoever is hurt")
	druid.hp = druid.max_hp
	wizard("magus").hp = 20
	battle.pack.confer()
	check(battle.pack.prey == wizard("magus"), "whoever that is")
	battle.lingering.spread_fog(wizard("magus").global_position, Abilities.ALL["fog"])
	battle.watch.look()
	battle.pack.confer()
	check(battle.pack.prey == null or battle.pack.prey in battle.watch.exposed, "but fog hides people from their noses too")


func test_dead_stare() -> void:
	var foes := await _pack("draugr", 1, 8.0)
	var magus := wizard("magus")
	var hit := false
	for i in 12:
		var before := magus.nerve.left
		foes[0].start_turn()
		foes[0].cooldowns.clear()
		await battle.strike(foes[0], "dead_stare", magus)
		hit = hit or magus.nerve.left < before
	check(hit and magus.hp == magus.max_hp, "a draugr's eyes take nerve, and nothing else")


## Puts one creature within reach of the magus, with nobody else near.
func _face_to_face(kind: String) -> Array[Unit]:
	var foe := (await _pack(kind, 1, 1.8))[0]
	var magus := wizard("magus")
	magus.parry = 0.0
	magus.hp = magus.max_hp
	return [foe, magus]


func test_ceffyl_dwr_throws_people() -> void:
	var pair := await _face_to_face("ceffyl_dwr")
	var farthest := 0.0
	var hit := false
	for i in 12:
		var before := pair[1].global_position
		pair[1].hp = pair[1].max_hp
		pair[0].global_position = before + Vector3(0, 0, -1.8)
		pair[0].start_turn()
		await battle.strike(pair[0], "toss", pair[1])
		hit = hit or pair[1].hp < pair[1].max_hp
		farthest = maxf(farthest, before.distance_to(pair[1].global_position))
	check(hit and farthest > 1.0 and farthest < 4.0, "whoever it hits is thrown: %.1f m" % farthest)


func test_aughisky_feeds() -> void:
	var pair := await _face_to_face("aughisky")
	var fed := false
	for i in 12:
		pair[1].hp = pair[1].max_hp
		pair[0].hp = 50
		pair[0].start_turn()
		await battle.strike(pair[0], "devour", pair[1])
		check((pair[0].hp == 65) == (pair[1].hp < pair[1].max_hp), "it gains health when it bites, and only then")
		fed = fed or pair[0].hp == 65
	check(fed, "it bites someone")

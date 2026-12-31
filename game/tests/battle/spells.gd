extends BattleTest
## What each spell does, and what they do to each other.


## Lights a fire across the way between two points four metres to either side.
func fire_at(centre: Vector3, along := Vector3.RIGHT) -> WallOfFlame:
	var start := battle.nav.ground_below(centre - along * 4 + Vector3.UP * 5)
	return battle.lingering.light_flames(battle.lingering.flame_line(start, centre + along * 4), Abilities.ALL["wall_of_flame"])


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
	var flame: WallOfFlame = battle.lingering.of(WallOfFlame)[0]
	check(absf(flat_gap(flame.points[0], flame.points[-1]) - 8.0) < 0.3, "it is as long as it was drawn")
	await place(foe, at + Vector3.FORWARD * 2)
	await battle.walking.along(foe, PackedVector3Array([foe.global_position, battle.nav.ground_below(at + Vector3.BACK * 2)]))
	check(foe.hp == 420, "crossing it burns once, not %d" % foe.hp)
	await place(foe, at)
	battle.lingering.suffer(foe)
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
	for p in battle.walks.route(goal):
		hot += battle.lingering.flames_at(p).size()
	check(hot == 0, "and so does a wizard with movement to spare")
	druid.mp = 6.5
	battle.refresh()
	hot = 0
	for p in battle.walks.route(goal):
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
	await battle.harm.push(foe, at + Vector3.BACK * 5, 2.0)
	check(foe.hp == 460, "someone blown into a fire is burned")


func test_gust_fans_fire() -> void:
	var foe := lone_foe()
	var augur := wizard("augur")
	alone(augur)
	var at := await bare_ground()
	await place(augur, at + Vector3.BACK * 5)
	await place(foe, at + Vector3.FORWARD * 2)
	foe.max_hp = 500
	foe.hp = 500
	check(Cast.new(battle, augur, "gust", at).problem() != "", "a gust needs a target when there is no fire")
	var flame := fire_at(at)
	flame.turns = 1
	foe.spotted = true
	var gust := Cast.new(battle, augur, "gust", at)
	check("from the fire" in gust.spell.preview(gust), "the player is told who would be burned")
	check(await battle.use_ability(augur, "gust", at, null), "a gust can be aimed at a fire")
	check(flame.turns == 3 and battle.lingering.of(WallOfFlame).size() == 1, "the same fire burns for three turns again")
	check(flame.covers(battle.nav.ground_below(at + Vector3.FORWARD * 2.8)), "it spreads downwind")
	check(not flame.covers(battle.nav.ground_below(at + Vector3.FORWARD * 4)), "for a few metres")
	check(not flame.covers(battle.nav.ground_below(at + Vector3.BACK * 1.5)), "not upwind")
	check(not flame.covers(battle.nav.ground_below(at + Vector3.FORWARD * 2 + Vector3.RIGHT * 3)), "and only where the wind blew")
	check(foe.hp == 460, "it burns whoever it reaches once, leaving %d" % foe.hp)
	check(battle.lingering.hot.has(battle.nav.node_at(battle.nav.ground_below(at + Vector3.FORWARD * 2))), "and people keep out of it")
	battle.lingering.raise_storm(at + Vector3.FORWARD * 3, {"radius": 2.0, "damage": 35, "turns": 3})
	check(flame.covers(at) and not flame.covers(battle.nav.ground_below(at + Vector3.FORWARD * 2)), "a small storm puts out the part under it")
	battle.lingering.raise_storm(at, Abilities.ALL["raise_storm"])
	check(battle.lingering.of(WallOfFlame).is_empty(), "and a full one all of it")


func test_gust_fans_fire_along() -> void:
	var foe := lone_foe()
	var augur := wizard("augur")
	alone(augur)
	var at := await bare_ground()
	await place(augur, at + Vector3.BACK * 6)
	await place(foe, at + Vector3.LEFT * 8)
	var flame := fire_at(at, Vector3.FORWARD)
	await battle.use_ability(augur, "gust", at, null)
	check(absf(flat_gap(flame.lines[0][0], flame.lines[0][-1]) - 8.0) < 0.3, "the wall itself is as it was")
	check(flame.lines.size() == 2, "a wall that lies along the wind grows by one tongue, not %d" % (flame.lines.size() - 1))
	check(flame.covers(battle.nav.ground_below(at + Vector3.FORWARD * 6.5 + Vector3.UP * 5)), "from its far end")


func test_gust_throws_clear_of_fire() -> void:
	var foe := lone_foe()
	var augur := wizard("augur")
	alone(augur)
	var at := await bare_ground()
	await place(augur, at + Vector3.BACK * 3)
	foe.max_hp = 500
	var flame := fire_at(at)
	for i in 12:
		await place(foe, at + Vector3.FORWARD * 1.5)
		foe.hp = 500
		flame.turns = 1
		battle.watch.look()
		augur.start_turn()
		augur.cooldowns.clear()
		augur.energy = augur.max_energy
		await battle.use_ability(augur, "gust", foe.global_position, foe)
		check(flame.turns == 3, "a gust at somebody fans the fire too, hit or miss")
		if flat_gap(foe.global_position, at) > 5.0:
			break
	check(flat_gap(foe.global_position, at) > 5.0 and foe.hp == 490, "who is thrown clear before the fire comes, with %d" % foe.hp)


func test_gust_needs_way_to_fire() -> void:
	lone_foe()
	var augur := wizard("augur")
	alone(augur)
	var inside := in_house(5, 0, 6)
	await place(augur, inside)
	var out := battle.nav.ground_below(inside + Vector3.LEFT * 14 + Vector3.UP * 5)
	for turn: float in [0.0, 0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75]:
		var way := Vector3.RIGHT.rotated(Vector3.UP, turn * PI)
		out = battle.nav.ground_below(inside + way * 11 + Vector3.UP * 5)
		if battle.nav.node_at(out) >= 0 and battle.aim.exposure(augur.eye(), out, true) == 0.0 and absf(out.y - augur.global_position.y) < 1.5:
			break
	check(battle.aim.exposure(augur.eye(), out, true) == 0.0, "a wall is in the way")
	battle.lingering.light_flames(PackedVector3Array([out, out + Vector3.RIGHT * 0.25]), Abilities.ALL["wall_of_flame"])
	check(Cast.new(battle, augur, "gust", out).problem() != "", "a gust can't fan a fire through a wall")


func test_enemy_fans_fire() -> void:
	var at := await huddle(1)
	var foe := lone_foe()
	var target := battle.living(Unit.Team.WIZARDS)[0]
	alone(target)
	await place(target, at + Vector3.FORWARD * 2)
	await place(foe, at + Vector3.BACK * 5)
	var who: Chosen = Chosen.every().filter(func(each: Chosen) -> bool: return each.class_id == "augur")[0]
	var enemy := battle.spawner.spawn(who.class_id, Unit.Team.FOE, at + Vector3(0, 3, 5), true, who.look, who)
	await place(foe, at + Vector3.BACK * 9)
	await place(enemy, at + Vector3.BACK * 5)
	fire_at(at)
	var wizards: Array[Unit] = [target]
	var any := Cast.new(battle, enemy, "gust")
	var fanning := any.spell.options(any, wizards).filter(func(cast: Cast) -> bool: return cast.target == null)
	check(fanning.size() == 1 and fanning[0].worth >= 40.0 and fanning[0].problem() == "", "an enemy augur thinks of blowing the fire over a wizard")
	await place(foe, at + Vector3.FORWARD * 2 + Vector3.RIGHT)
	check(any.spell.options(any, wizards).filter(func(cast: Cast) -> bool: return cast.target == null).is_empty(), "but not over their own side too")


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
	check(battle.aim.exposure(witch.eye(), foe.global_position) == 0.0, "nobody can see through it")
	check(foe not in battle.watch.spotted, "so the bandit is lost from sight")
	check(battle.aim.exposure(witch.eye(), foe.global_position, true) > 0.0, "though an explosion still would reach")
	await place(witch, at)
	await place(foe, at + Vector3.FORWARD * 1.3)
	check(battle.aim.exposure(witch.eye(), foe.global_position) == 1.0, "people side by side in fog see each other")
	await place(foe, at + Vector3.FORWARD * 4)
	check(battle.aim.exposure(witch.eye(), foe.global_position) == 0.0, "but not four metres apart")


func test_fog_is_suspicious() -> void:
	check(Abilities.ALL["fog"]["cooldown"] == 5, "fog takes five turns to come back")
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
	battle.lingering.of(FogBank)[0].suspect = true
	foe.face(at + Vector3.BACK * 20)
	battle.watch.beware_of_fog()
	check(not foe.alert, "or fog behind their back")
	foe.face(at)
	battle.watch.beware_of_fog()
	check(foe.alert and foe.suspicion.distance_to(at) < 0.1, "but fog that they see rouses them")
	check(battle.watch.targets().is_empty(), "though they can't see anyone")
	foe.mp = foe.max_mp
	for i in 2:
		var path := await FoeAi.look_for_someone(battle, foe)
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
			hits += int(battle.aim.passes(foe.eye(), aim, witch, Bands.BLIND_WIDTH))
	print("    %d shots into fog, %d on target" % [loosed, hits])
	check(loosed > 200 and hits > loosed * 0.05 and hits < loosed * 0.35, "shots into fog sometimes find someone")
	battle.watch.known[witch] = at
	var better := 0
	for i in 300:
		var aim := FoeAi.blind_aim(battle, foe)
		better += int(aim != Vector3.INF and battle.aim.passes(foe.eye(), aim, witch, Bands.BLIND_WIDTH))
	check(better > hits, "and more often where someone was last seen")
	battle.watch.known.clear()
	foe.mp = foe.max_mp
	witch.hp = witch.max_hp
	await battle.foe_turn.shoot_blind(foe, id, witch.global_position + Vector3.UP * 1.1)
	check(witch.hp < witch.max_hp and witch in battle.watch.known, "a hit hurts, and gives them away")


func test_plain_view_before_fog() -> void:
	var witch := wizard("sea_witch")
	var druid := wizard("druid")
	var foe := lone_foe("archer")
	for other in battle.living(Unit.Team.WIZARDS):
		if other not in [witch, druid]:
			battle.units.erase(other)
			other.queue_free()
	var at := await bare_ground()
	await place(foe, at)
	await place(druid, at + Vector3.FORWARD * 8)
	await place(witch, at + Vector3.RIGHT * 9)
	foe.alert = true
	battle.lingering.spread_fog(witch.global_position, {"radius": 3.0, "turns": 3})
	battle.watch.look()
	battle.watch.known[witch] = witch.global_position
	check(battle.watch.targets() == ([druid] as Array[Unit]), "only one of them is in plain view")
	check(FoeAi.shot(battle, foe, 0.0) == druid, "and is the one to shoot at")
	# As if they had only just come into view, with no plan to shoot at anyone.
	foe.mp = foe.max_mp
	var health := witch.hp
	var before := foe.mp
	for i in 6:
		foe.mp = foe.max_mp
		foe.cooldowns.clear()
		await battle.foe_turn.shoot_at_large(foe)
	check(foe.mp < before and witch.hp == health, "so nobody shoots into the fog instead")


func test_fog_puts_out_fire() -> void:
	var at := await bare_ground()
	fire_at(at)
	battle.lingering.spread_fog(at + Vector3.RIGHT * 4, {"radius": 3.0, "turns": 3})
	check(battle.lingering.flames_at(at + Vector3.RIGHT * 3).is_empty(), "fog puts out the fire it covers")
	check(not battle.lingering.flames_at(at + Vector3.LEFT * 3).is_empty(), "and leaves the rest burning")
	battle.lingering.spread_fog(at, {"radius": 5.0, "turns": 3})
	check(battle.lingering.of(WallOfFlame).is_empty() and battle.lingering.hot.is_empty(), "all of it can be put out")


func test_scrying_finds() -> void:
	var foe := lone_foe()
	var augur := wizard("augur")
	alone(augur)
	foe.alert = false
	await place(foe, in_house(8, 0.1, 6))
	for x in range(0, 11):
		await place(augur, in_house(x, 0.1, 18))
		if battle.aim.exposure(augur.eye(), foe.global_position) == 0.0:
			break
	battle.watch.look()
	check(foe not in battle.watch.spotted, "a bandit indoors is hidden")
	check(await battle.use_ability(augur, "scry", in_house(5, 0.1, 9), null), "the birds are sent")
	check(foe in battle.watch.spotted and foe.scried and foe.ghostly, "they find him, as a pale shape")
	check(not foe.alert, "and he doesn't notice")
	check(Cast.new(battle, augur, "gust", foe.global_position, foe).problem() != "", "the wall still stops a gust")
	check(Cast.new(battle, augur, "staff_bolt", foe.global_position, foe).problem() == "", "but not the augur's falcon")
	battle.cutaway.show_units()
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
		if battle.aim.exposure(augur.eye(), foe.global_position) == 0.0:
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
		if battle.aim.exposure(warlock.eye(), foe.global_position) == 0.0:
			break
	await place(augur, warlock.global_position + battle.map.house.basis.z * 2)
	check(Cast.new(battle, warlock, "unsettle", foe.global_position, foe).problem() != "", "the warlock can't reach a bandit behind a wall")
	await battle.use_ability(augur, "scry", foe.global_position, null)
	check(Cast.new(battle, warlock, "unsettle", foe.global_position, foe).problem() == "", "until an augur beside them scries him")
	check(Cast.new(battle, warlock, "drain", foe.global_position, foe).problem() == "", "and can drain him too")
	check(Cast.new(battle, warlock, "staff_bolt", foe.global_position, foe).problem() != "", "but a bolt is still stopped by the wall")
	battle.select(warlock)
	battle.choose_ability("unsettle")
	battle.rig.look_at_point(foe.global_position)
	await tree.create_timer(0.5).timeout
	await battle.physics_settled()
	var pointed := battle.rig.camera.unproject_position(foe.global_position + Vector3.UP)
	check(battle.pointer.pick(pointed).get("unit") == foe, "the player can point at him through the house")
	var near := augur.global_position
	await place(augur, warlock.global_position + battle.map.house.basis.z * 7)
	check("Augur" in Cast.new(battle, warlock, "unsettle", foe.global_position, foe).problem(), "the augur has to stay close")
	await place(augur, near)
	battle.rng.seed = 3
	var nerve := foe.nerve.left
	for i in 4:
		warlock.start_turn()
		await battle.use_ability(warlock, "unsettle", foe.global_position, foe)
	check(foe.nerve.left < nerve, "the spell takes effect")
	check(foe.suspicion.distance_to(foe.global_position) < 1.0 or foe.nerve.broken, "and he can't tell where it came from")


func test_augur_strikes_whom_the_birds_see() -> void:
	var foe := lone_foe()
	var augur := wizard("augur")
	alone(augur)
	foe.alert = false
	await place(foe, in_house(8, 0.1, 6))
	for x in range(0, 11):
		await place(augur, in_house(x, 0.1, 11))
		if battle.aim.exposure(augur.eye(), foe.global_position) == 0.0:
			break
	check(Cast.new(battle, augur, "staff_bolt", foe.global_position, foe).problem() != "", "an augur can't reach a bandit behind a wall")
	await battle.use_ability(augur, "scry", foe.global_position, null)
	check(Cast.new(battle, augur, "staff_bolt", foe.global_position, foe).problem() == "", "until their own birds have found him")
	check(Cast.new(battle, augur, "gust", foe.global_position, foe).problem() != "", "though the wind is still stopped by the wall")
	var way := Flight.new(battle).find(augur.eye(), StrikeSpell.chest(foe))
	check(clear_way(way), "the falcon finds a way in without going through anything")
	battle.rng.seed = 3
	for i in 5:
		augur.start_turn()
		await battle.use_ability(augur, "staff_bolt", foe.global_position, foe)
	check(foe.hp < foe.max_hp, "and strikes him")
	check(foe.suspicion.distance_to(foe.global_position) < 1.0 or foe.nerve.broken, "and he can't tell where it came from")
	# Out in the open, with a house between them.
	foe.alive = true
	foe.hp = foe.max_hp
	await place(foe, in_house(6, 0.1, -3))
	await place(augur, in_house(6, 0.1, 9))
	check(battle.aim.exposure_of(augur.eye(), foe) == 0.0, "the house is in the way")
	way = Flight.new(battle).find(augur.eye(), StrikeSpell.chest(foe))
	check(clear_way(way), "the falcon goes over the roof")


## Whether nothing solid is on the way that a falcon takes.
func clear_way(way: PackedVector3Array) -> bool:
	var whole := Paths.length_of(way)
	var before := way[0]
	for i in 100:
		var next := Paths.along(way, whole * (i + 1) / 100.0)
		if not battle.aim.is_clear(before, next):
			print("    stopped at ", next, " on ", way)
			return false
		before = next
	return true


func test_gust_parts_fog() -> void:
	lone_foe()
	var augur := wizard("augur")
	alone(augur)
	var at := await bare_ground()
	await place(augur, at + Vector3.BACK * 6)
	var beyond := battle.nav.ground_below(at + Vector3.FORWARD * 6 + Vector3.UP * 5)
	check(Cast.new(battle, augur, "gust", at).problem() != "", "a gust needs a target when there is no fog")
	battle.lingering.spread_fog(at, Abilities.ALL["fog"])
	check(battle.aim.exposure(augur.eye(), beyond) == 0.0, "fog is in the way")
	check(await battle.use_ability(augur, "gust", at, null), "a gust can be aimed at the fog")
	check(battle.aim.exposure(augur.eye(), beyond) > 0.5, "and lets them see through the gap")
	var across := at + Vector3.LEFT * 6 + Vector3.UP * Senses.EYE
	check(battle.lingering.hides(across, across + Vector3.RIGHT * 12), "but not through the rest of it")


func test_fireball_clears_fog() -> void:
	lone_foe()
	var magus := wizard("magus")
	alone(magus)
	var at := await bare_ground()
	await place(magus, at + Vector3.BACK * 9)
	var beyond := battle.nav.ground_below(at + Vector3.FORWARD * 6 + Vector3.UP * 5)
	battle.lingering.spread_fog(at, Abilities.ALL["fog"])
	var outside := Cast.new(battle, magus, "fireball", at + Vector3.BACK * 6)
	check("fog" not in outside.spell.describe(outside), "a fireball that bursts outside fog leaves it alone")
	await outside.spell.happen(outside)
	check(battle.lingering.of(FogBank).size() == 1 and battle.aim.exposure(magus.eye(), beyond) == 0.0, "so it still hides what is behind it")
	var inside := Cast.new(battle, magus, "fireball", at + Vector3.BACK * 3)
	check("Clears the fog" in inside.spell.describe(inside), "the player is told that one inside it clears it")
	check(await battle.use_ability(magus, "fireball", at + Vector3.BACK * 3, null), "a fireball can be thrown into fog")
	check(battle.lingering.of(FogBank).is_empty(), "and all of the fog goes")
	check(battle.aim.exposure(magus.eye(), beyond) > 0.5, "so they can see across")
	battle.lingering.make_swamp(at, Abilities.ALL["swamp"]["radius"])
	battle.lingering.spread_fog(at, Abilities.ALL["fog"])
	await cast_at("fireball", at, magus)
	check(battle.lingering.of(FogBank).size() == 1 and battle.lingering.of(FogBank)[0].turns == 1, "steam from a swamp that it dries stays")


func test_swamp_slows() -> void:
	lone_foe().alive = false
	var druid := wizard("druid")
	var at := await bare_ground()
	await place(druid, at + Vector3.BACK * 6)
	var beyond := battle.nav.ground_below(at + Vector3.FORWARD * 6 + Vector3.UP * 3)
	var before := battle.aim.exposure(druid.eye(), beyond)
	check(await battle.use_ability(druid, "swamp", at, null), "the swamp is cast")
	check(battle.nav.is_mired(at) and not battle.nav.is_mired(at + Vector3.LEFT * 5), "it covers the right ground")
	check(battle.aim.exposure(druid.eye(), beyond) == before and before > 0.0, "and doesn't block sight")
	await place(druid, at)
	druid.start_turn()
	battle.select(druid)
	var furthest := 0.0
	for id: int in battle.walks.reach.cost:
		furthest = maxf(furthest, flat_gap(battle.nav.position_of(id), at))
	check(furthest < 5.0, "from the middle of it nobody gets far: %.1f m" % furthest)
	await battle.order_move(battle.nav.ground_below(at + Vector3.RIGHT * 2))
	check(absf(druid.mp - (Rules.MOVE_POINTS - 8.0)) < 0.7, "two metres of swamp cost eight, leaving %.1f" % druid.mp)
	await tree.create_timer(1.5).timeout
	check(druid.figure.position.y < -0.2, "and they stand knee deep")
	druid.face(druid.global_position + Vector3(0.3, 0, 0))
	check(druid.figure.global_basis.y.is_equal_approx(Vector3.UP), "but upright")
	var there := druid.global_position + Vector3(0.3, 0, 0)
	check(druid.time_to(there, 1.0, Elements.MIRE_COST) > druid.time_to(there) * 3.0, "and wade slowly")
	druid.set_moving(true)
	druid.step_to(there, 1.0, Elements.MIRE_COST)
	check(druid.figure._player.current_animation == Wading.NAME, "with heavy steps")
	druid.set_moving(false)


func test_swamp_and_paths() -> void:
	var foe := lone_foe()
	var at := await bare_ground()
	battle.lingering.make_swamp(at, Abilities.ALL["swamp"]["radius"])
	await place(foe, at + Vector3.FORWARD * 5.5)
	var goal := battle.nav.position_of(battle.nav.node_at(battle.nav.ground_below(at + Vector3.BACK * 5.5)))
	var path := battle.nav.path_to(await battle.routes(foe, 60.0), goal)
	check(path.size() > 1 and not Array(path).any(battle.nav.is_mired), "a bandit goes round a swamp when that is quicker")
	await place(foe, at)
	path = battle.nav.path_to(await battle.routes(foe, 60.0), goal)
	var walked := FoeAi.shorten(battle.nav, path, 12.0)
	check(battle.nav.effort_of(walked) <= 12.01 and Paths.length_of(walked) < 5.0, "and one in the middle wades out slowly")


func test_swamp_never_slows_a_selkie() -> void:
	lone_foe().alive = false
	var selkie := wizard("sea_witch")
	selkie.look = "selkie"
	var at := await bare_ground()
	battle.lingering.make_swamp(at, Abilities.ALL["swamp"]["radius"])
	await place(selkie, at)
	selkie.start_turn()
	battle.select(selkie)
	await battle.walks.finished()
	var furthest := 0.0
	for id: int in battle.walks.reach.cost:
		furthest = maxf(furthest, flat_gap(battle.nav.position_of(id), at))
	check(furthest > 8.0, "from the middle of it she gets far: %.1f m" % furthest)
	var goal := battle.nav.ground_below(at + Vector3.RIGHT * 2)
	check("doesn't slow" in battle.lingering.describe(goal), "the player is told so")
	await battle.order_move(goal)
	check(absf(selkie.mp - (selkie.max_mp - 2.0)) < 0.4, "two metres of swamp cost two, leaving %.1f" % selkie.mp)
	await battle.harm.push(selkie, selkie.global_position + Vector3.RIGHT, 1.0)
	check(battle.nav.is_mired(selkie.global_position) and not selkie.stuck, "and she isn't stuck if she is thrown into it")


func test_fire_boils_swamp() -> void:
	lone_foe()
	var at := await bare_ground()
	battle.lingering.make_swamp(at, Abilities.ALL["swamp"]["radius"])
	var magus := wizard("magus")
	await place(magus, at + Vector3.BACK * 7)
	await battle.use_ability(magus, "wall_of_flame", at + Vector3.LEFT * 4, null, at + Vector3.RIGHT * 4)
	check(battle.lingering.of(Swamp).is_empty() and battle.nav.slow.is_empty(), "fire dries a swamp")
	check(battle.lingering.of(FogBank).size() == 1 and battle.lingering.of(WallOfFlame).is_empty(), "leaving steam, and no fire")
	battle.lingering.pass_turn()
	check(battle.lingering.of(FogBank).is_empty(), "which clears after a turn")
	fire_at(at)
	battle.lingering.make_swamp(at, Abilities.ALL["swamp"]["radius"])
	check(battle.lingering.flames_at(at).is_empty(), "a swamp puts out fire already there")
	magus.start_turn()
	magus.cooldowns.clear()
	magus.energy = 10
	await battle.use_ability(magus, "fireball", at, null)
	check(battle.lingering.of(Swamp).is_empty(), "a fireball dries it too")


func test_gust_into_swamp() -> void:
	var foe := lone_foe()
	var at := await bare_ground()
	battle.lingering.make_swamp(at, Abilities.ALL["swamp"]["radius"])
	await place(foe, at + Vector3.BACK * 4.6)
	await battle.harm.push(foe, at + Vector3.BACK * 9, 3.0)
	check(foe.stuck and battle.nav.is_mired(foe.global_position), "someone blown into a swamp is stuck")
	foe.start_turn()
	check(foe.mp == Rules.MOVE_POINTS * Elements.STUCK, "and loses half of their next turn's movement")
	foe.start_turn()
	check(foe.mp == Rules.MOVE_POINTS, "but not the one after")


func test_swamp_needs_soil() -> void:
	var druid := wizard("druid")
	await place(druid, in_house(5, 0.1, 5))
	check(Cast.new(battle, druid, "swamp", in_house(5, 0, 4)).problem() != "", "a floor can't become swamp")


func test_crows_mob() -> void:
	var foe := lone_foe()
	var druid := wizard("druid")
	alone(druid)
	var at := await bare_ground()
	await place(druid, at + Vector3.BACK * 5)
	await place(foe, at + Vector3.FORWARD * 5)
	foe.alert = true
	foe.abilities = Beings.FOLK["archer"]["abilities"]
	battle.watch.look()
	var aim := battle.aim.chance(foe, "bow", druid)
	check(battle.watch.reaction(foe, druid) == "bow", "an archer would react")
	check(await battle.use_ability(druid, "crows", foe.global_position, foe), "the crows are sent")
	check(foe.mobbed and absf(battle.aim.chance(foe, "bow", druid) - aim * Rules.CROW_AIM) < 0.01, "they spoil his aim")
	check(battle.watch.reaction(foe, druid) == "", "and he can't react")
	check(Cast.new(battle, druid, "crows", foe.global_position, foe).problem() != "", "he can't be mobbed twice")
	var nerve := foe.nerve.left
	battle.lingering.peck(foe)
	check(foe.hp == foe.max_hp - 5 and foe.nerve.left < nerve, "they hurt him a little and wear down his nerve")
	battle.lingering.pass_turn()
	check(foe.mobbed, "they stay for a second turn")
	battle.lingering.pass_turn()
	check(not foe.mobbed and battle.lingering.of(CrowMob).is_empty(), "and then leave")


func test_crows_driven_off() -> void:
	var foe := lone_foe()
	var druid := wizard("druid")
	alone(druid)
	var at := await bare_ground()
	await place(druid, at + Vector3.BACK * 6)
	await place(foe, at)
	battle.lingering.mob(druid, foe, Abilities.ALL["crows"])
	battle.lingering.spread_fog(at, Abilities.ALL["fog"])
	check(not foe.mobbed, "fog drives them off")
	check(battle.lingering.keeps_crows_off(at) != "", "and they won't fly into it")
	await place(foe, at + Vector3.FORWARD * 7)
	battle.lingering.mob(druid, foe, Abilities.ALL["crows"])
	await battle.walking.along(foe, PackedVector3Array([foe.global_position, battle.nav.ground_below(at + Vector3.FORWARD * 3)]))
	check(not foe.mobbed, "he can shake them off by running into it")
	battle.lingering.pass_turn()
	battle.lingering.pass_turn()
	battle.lingering.pass_turn()
	await place(foe, at)
	foe.hp = foe.max_hp
	battle.lingering.mob(druid, foe, Abilities.ALL["crows"])
	fire_at(at)
	battle.lingering.suffer(foe)
	check(not foe.mobbed, "fire drives them off")
	for flame: WallOfFlame in battle.lingering.of(WallOfFlame).duplicate():
		battle.lingering.remove(flame)
	battle.lingering.mob(druid, foe, Abilities.ALL["crows"])
	battle.harm.hurt(foe, 500)
	await tree.process_frame
	await tree.process_frame
	check(battle.lingering.of(CrowMob).is_empty(), "and they leave the dead")


func test_augur_guides_crows() -> void:
	var foe := lone_foe()
	var augur := wizard("augur")
	var druid := wizard("druid")
	alone(druid)
	augur.alive = true
	await place(foe, in_house(8, 0.1, 6))
	for x in range(0, 11):
		await place(druid, in_house(x, 0.1, 11))
		if battle.aim.exposure(druid.eye(), foe.global_position) == 0.0:
			break
	await place(augur, druid.global_position + battle.map.house.basis.z * 2)
	check(Cast.new(battle, druid, "crows", foe.global_position, foe).problem() != "", "crows can't find a bandit behind a wall")
	await battle.use_ability(augur, "scry", foe.global_position, null)
	check(await battle.use_ability(druid, "crows", foe.global_position, foe), "until an augur beside the druid scries him")
	check(foe.mobbed, "and then they mob him indoors")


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
	check(Spells.of("push").in_the_way(Cast.new(battle, augur, "gust", Vector3.INF, foes[0])) == [foes[1]], "a gust takes everyone in its way, and nobody else")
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
	battle.map.props.boulder(at + Vector3(0, 0, -2.2), 0.0)
	battle.map.pieces.back().index = -1
	await battle.harm.ground_changed(at, 4.0)
	await place(foe, at)
	await battle.harm.push(foe, at + Vector3(0, 0, 4), 5.0, 8.0)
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
		await battle.strike(warlock, "drain", foe)
		if foe.hp < foe.max_hp:
			break
	check(warlock.hp == before + 24 and warlock.energy == 5.0, "a warlock takes health and energy")


func test_own_attacks() -> void:
	var names := {}
	for id: String in ["magus", "druid", "sea_witch", "augur", "warlock"]:
		var who := wizard(id)
		var attack := who.ability("firebolt" if id == "magus" else "staff_bolt")
		check(attack["bolt"] in Bolts.KINDS and attack["name"] not in names, "%s has an attack of their own" % id)
		names[attack["name"]] = true
		if id != "magus":
			for what: String in ["mp", "energy", "range", "damage", "cooldown"]:
				check(attack[what] == Abilities.ALL["staff_bolt"][what], "which works as before")
	var before := battle.fx.bolts.get_child_count()
	for kind: String in Bolts.KINDS:
		for hit: bool in [true, false]:
			var from := battle.selected.global_position
			await battle.fx.bolts.loose(kind, from + Vector3.UP * 1.4, from + Vector3(5, 1, 3), from, hit)
	await tree.create_timer(1.6).timeout
	check(battle.fx.bolts.get_child_count() == before, "and nothing is left of any in the air")


## Someone whose head shows over a rise can be hit, but not through the rise.
func test_nothing_flies_through_a_rise() -> void:
	var pair := await duel(9.0)
	var from := pair[0].eye()
	var chest := StrikeSpell.chest(pair[1])
	var middle := (pair[0].global_position + pair[1].global_position) / 2.0
	for i in 60:
		if battle.aim.first_met(from, chest) != chest:
			break
		battle.map.raise_ground(middle, 1.2, 0.05)
		await battle.physics_settled()
	var showing := battle.aim.exposure_of(from, pair[1])
	check(showing > 0.0 and showing < 1.0, "a rise hides part of him")
	var mark := battle.aim.mark(from, pair[1])
	check(battle.aim.first_met(from, mark) == mark, "a shot goes for a part that shows")
	var low := from + Vector3.DOWN * 0.3
	var lifted := battle.fx.lift(from, mark, low)
	var nearest := INF
	for i in range(1, 20):
		var at := Effects.in_flight(low, mark, lifted, i / 20.0)
		if flat_gap(at, middle) < 1.2:
			nearest = minf(nearest, at.y - battle.map.surface_height(at))
	check(nearest > 0.3, "and well over the rise, even from the hand")
	check(flat_gap(battle.aim.first_met(from, chest), middle) < 2.2, "a miss that is too low strikes the rise")
	Engine.time_scale = 2.0
	for kind: String in Bolts.KINDS:
		var under := await _depth_under_ground(kind, pair[0], mark, middle)
		check(under < 0.05, "%s goes over the rise, and not %.2f m under it" % [kind, under])
	Engine.time_scale = 10.0


## How far below the ground near a rise anything goes that is loosed over it.
func _depth_under_ground(kind: String, by: Unit, to: Vector3, middle: Vector3) -> float:
	var bolts := battle.fx.bolts
	var palm := by.palm(to)
	var arrived := [false]
	var loosed := func() -> void:
		await bolts.loose(kind, palm, to, by.global_position, true, battle.fx.lift(by.eye(), to, palm))
		arrived[0] = true
	loosed.call()
	var deepest := 0.0
	var seen: Array[Node] = []
	while not arrived[0]:
		for each: MeshInstance3D in bolts.find_children("*", "MeshInstance3D", false, false):
			var points := PackedVector3Array([each.global_position])
			if each.position == Vector3.ZERO and each not in seen:
				# Drawn all at once along its way.
				seen.append(each)
				points = each.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for at in points:
				if at != Vector3.ZERO and flat_gap(at, middle) < 1.9:
					deepest = maxf(deepest, battle.map.surface_height(at) - at.y)
		await tree.process_frame
	await tree.create_timer(2.2).timeout
	return deepest


## What misses is left standing in the ground, but not without end.
func test_spent_arrows() -> void:
	var from := battle.selected.eye()
	var ground := await bare_ground()
	var spent := func() -> int: return battle.fx.bolts._spent.size()
	await battle.fx.bolts.loose("arrow", ground + Vector3.UP * 1.5, ground + Vector3(4, 1, 0), from, true)
	check(spent.call() == 0, "an arrow that hits is not left behind")
	for i in Bolts.SPENT + 3:
		battle.fx.bolts.loose("arrow", ground + Vector3.UP * 1.5, ground + Vector3(4, 1, 0), from, false)
	await tree.create_timer(2.5).timeout
	check(spent.call() == Bolts.SPENT, "some that miss are")
	var arrow: Node3D = battle.fx.bolts._spent[0]
	check(absf(arrow.global_position.y - battle.map.surface_height(arrow.global_position)) < 0.4, "in the ground")


func test_spells_fade_away() -> void:
	lone_foe()
	fire_at(await bare_ground())
	for i in 3:
		check(battle.lingering.of(WallOfFlame).size() == 1, "still burning after %d turns" % i)
		battle.lingering.pass_turn()
	check(battle.lingering.of(WallOfFlame).is_empty() and battle.lingering.hot.is_empty(), "burned out after three")
	var far := Abilities.faded(Abilities.ALL["fog"], 25.0)
	check(far["radius"] < 5.0, "fog cast from too far away is smaller")


func test_flame_takes_two_clicks() -> void:
	lone_foe()
	var magus := wizard("magus")
	var at := await bare_ground()
	await place(magus, at + Vector3.BACK * 5)
	battle.select(magus)
	battle.choose_ability("wall_of_flame")
	battle.previews.at(at, null)
	battle.click({"point": at + Vector3.LEFT * 3})
	check(battle.line_from != Vector3.INF and battle.lingering.of(WallOfFlame).is_empty(), "the first click sets one end")
	check("Burns" in battle.previews.at(at + Vector3.RIGHT * 3, null), "the preview says what it will do")
	battle.click({"point": at + Vector3.RIGHT * 3})
	while battle.busy:
		await tree.process_frame
	check(battle.lingering.of(WallOfFlame).size() == 1 and battle.line_from == Vector3.INF, "the second lights it")
	check("Wall of flame" in battle.lingering.describe(at), "and it is described on pointing at it")

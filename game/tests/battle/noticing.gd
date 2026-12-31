extends BattleTest
## Seeing, hearing and reacting.


func test_hidden_until_seen() -> void:
	var pair := await duel(6.0)
	battle.watch.look()
	check(pair[1].spotted, "a bandit in the open is seen")
	await place(pair[1], in_house(1, 0, 6))
	await place(pair[0], in_house(1, 0, 13))
	battle.watch.look()
	battle.watch.forget_glimpses()
	battle.cutaway.show_units()
	check(not pair[1].spotted and not pair[1].visible, "a wall hides it")
	check(battle.watch.is_marked(pair[1]), "a mark shows where it was")
	check(Cast.new(battle, pair[0], "firebolt", Vector3.ZERO, pair[1]).problem() != "", "it can't be aimed at")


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
	battle.watch.forget_glimpses()
	check(not pair[1].spotted, "hidden at first")
	pair[0].mp = 30.0
	battle.refresh()
	await battle.order_move(in_house(3, 0, 6.5))
	check(pair[1].spotted, "comes into view")
	check(pair[0].global_position.distance_to(in_house(3, 0, 6.5)) > 0.5 and pair[0].mp > 0.0, "the wizard stops and keeps the rest of its movement")


func test_stays_on_screen_when_lost() -> void:
	var pair := await _lose_sight()
	check(not pair[1].spotted and pair[1].remembered and pair[1].visible, "a bandit seen this turn stays on the screen")
	check(not battle.watch.is_marked(pair[1]), "and needs no mark")
	await tree.create_timer(AnimatedModel.FADE_TIME * 2.0).timeout
	check(pair[1].figure.body.get_instance_shader_parameter("faded") == 1.0, "but fades")
	check(Cast.new(battle, pair[0], "firebolt", Vector3.ZERO, pair[1]).problem() != "", "it can't be aimed at")
	battle.watch.forget_glimpses()
	battle.cutaway.show_units()
	check(not pair[1].visible and battle.watch.is_marked(pair[1]), "only a mark is left once the turn ends")


func test_no_stop_for_someone_seen_this_turn() -> void:
	var pair := await _lose_sight()
	pair[0].mp = 30.0
	battle.refresh()
	await battle.order_move(in_house(3, 0, 6.5))
	check(pair[1].spotted and not pair[1].remembered, "comes back into view")
	check(pair[0].global_position.distance_to(in_house(3, 0, 6.5)) < 0.5, "and the wizard doesn't stop for it")


func test_fades_as_a_wizard_walks_on() -> void:
	var pair := await _lose_sight()
	battle.watch.give_away(pair[1])
	battle.watch.notice(pair[0])
	check(pair[1].remembered and not pair[1].spotted, "lost from sight before the move is over")


func test_lost_once_it_goes_elsewhere() -> void:
	var pair := await _lose_sight()
	pair[1].global_position += Vector3(0.6, 0, 0)
	battle.watch.look()
	check(not pair[1].remembered and battle.watch.is_marked(pair[1]), "nobody is shown moving out of sight")


func test_turn_starts_without_glimpses() -> void:
	var pair := await _lose_sight()
	battle.watch.give_away(pair[1])
	battle.turn += 1
	battle.watch.look()
	check(not pair[1].spotted and not pair[1].remembered, "being seen last turn isn't enough")


## A wizard who has just gone out of sight of a bandit indoors.
func _lose_sight() -> Array[Unit]:
	var pair := await duel(6.0)
	alone(pair[0])
	battle.watch.look()
	await place(pair[1], in_house(1, 0, 6.5))
	pair[1].alert = false
	pair[1].face(in_house(1, 0, 0))
	battle.watch.give_away(pair[1])
	await place(pair[0], in_house(1, 0, 13))
	battle.watch.look()
	battle.cutaway.show_units()
	return pair


func test_shows_range() -> void:
	var pair := await duel(7.0)
	battle.watch.look()
	battle.choose_ability("firebolt")
	check(battle.overlays.spell_range.mesh != null, "choosing a spell shows its range")
	check(battle.overlays.marks.size() == 1, "and marks the bandit it can hit")
	var reach := Abilities.furthest(Abilities.ALL["firebolt"])
	var furthest := 0.0
	for p in battle.overlays.spell_range.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		furthest = maxf(furthest, p.distance_to(pair[0].global_position))
	check(absf(furthest - reach) < 0.3, "the glow ends where the spell does, %.2f of %.0f m" % [furthest, reach])
	battle.choose_ability("strike")
	check(battle.overlays.marks.is_empty(), "nobody is marked beyond a sword's reach")
	battle.choose_ability("strike")
	check(battle.overlays.spell_range.mesh == null and battle.walks.reach != null, "putting it away shows where to walk again")


func test_shows_long_shots() -> void:
	var pair := await duel(7.0, "archer")
	pair[1].global_position = battle.nav.ground_below(pair[0].global_position + Vector3(0, 6, -19), 8.0)
	battle.rig.distance = 9.0
	battle.rig.follow(pair[1])
	await battle.show_attack(pair[1], pair[0])
	check(battle.rig.shows(pair[0].global_position) and battle.rig.shows(pair[1].global_position), "the archer and the target are both on screen")
	check(battle.overlays.marks.size() == 1, "the target is marked")
	await battle.attack_shown()
	check(battle.overlays.marks.is_empty() and battle.rig.distance == 9.0, "the mark goes, and the player's zoom is kept")
	for i in 40:
		await tree.process_frame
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
		# Each try is in a turn of its own, as nobody strikes twice in one.
		pair[0].start_turn()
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


func test_glance() -> void:
	var druid := wizard("druid")
	var foe := lone_foe()
	await place(foe, druid.global_position + Vector3(3, 0, 0))
	battle.rig.look_at_point(druid.global_position)
	await tree.process_frame
	await tree.process_frame
	var before := battle.rig.focus
	await battle.walking.glance(druid, foe)
	check(battle.rig.focus.is_equal_approx(before), "the camera stays put for someone who is on the screen")
	battle.rig.look_at_point(druid.global_position + Vector3(25, 0, 0))
	await tree.process_frame
	await tree.process_frame
	check(not battle.rig.shows(foe.global_position), "someone off the screen")
	battle.walking.glance(druid, foe)
	for i in 200:
		if battle.rig.shows(foe.global_position):
			break
		await tree.process_frame
	check(battle.rig.shows(foe.global_position), "is brought into view")
	while not battle.rig.framed.is_empty():
		await tree.process_frame


func test_stands_to_look() -> void:
	var pair := await duel(12.0)
	var druid := pair[0]
	battle.watch.spotted.clear()
	pair[1].spotted = false
	battle.rig.look_at_point(druid.global_position + Vector3(40, 0, 0))
	await tree.process_frame
	await tree.process_frame
	var here := druid.global_position
	var path := PackedVector3Array([here, here.lerp(pair[1].global_position, 0.3)])
	battle.walking.along(druid, path)
	check(druid.moving, "sets off")
	for i in 600:
		if not battle.rig.framed.is_empty():
			break
		await tree.process_frame
	check(not battle.rig.framed.is_empty() and not druid.moving, "stands still while the enemy is shown")
	while not battle.rig.framed.is_empty():
		await tree.process_frame


func test_real_battle_runs() -> void:
	# Both sides, by the real rules, with wizards that walk forward and attack.
	for i in 6:
		for unit in battle.living(Unit.Team.WIZARDS):
			if battle.over or not unit.alive:
				break
			battle.select(unit)
			for foe: Unit in battle.watch.spotted.keys():
				if foe.alive and Cast.new(battle, unit, unit.abilities[1], foe.global_position, foe).problem() == "":
					await battle.use_ability(unit, unit.abilities[1], foe.global_position, foe)
			if battle.walks.reach and unit.alive and not battle.over:
				var best := unit.global_position
				for id: int in battle.walks.reach.cost:
					var p := battle.nav.position_of(id)
					if p.z < best.z and battle.walks.reach.cost[id] < 7.0:
						best = p
				await battle.order_move(best)
		if battle.over:
			break
		await battle.end_turn()
		check(battle.over or battle.player_turn, "turn %d comes round" % battle.turn)
	print("      health left: %s" % [battle.units.slice(0, 6).map(func(u: Unit) -> int: return u.hp)])
	print("      after %d turns: %d wizards, %d bandits, %d alert" % [battle.turn, battle.living(Unit.Team.WIZARDS).size(), battle.living(Unit.Team.FOE).size(), battle.living(Unit.Team.FOE).filter(func(f: Unit) -> bool: return f.alert).size()])

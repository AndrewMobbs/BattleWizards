extends BattleTest
## The Foe's chosen and their followers.


## One of the Foe's chosen, awake, in the battle.
func bring(name: String, at: Vector3) -> Unit:
	var who: Chosen = Chosen.every().filter(func(each: Chosen) -> bool: return each.title == name)[0]
	var unit := battle.spawner.spawn(who.class_id, Unit.Team.FOE, at, true, who.look, who)
	unit.alert = true
	unit.spotted = true
	await place(unit, Vector3(at.x, battle.map.ground_height(at) + 0.1, at.z))
	unit.start_turn()
	return unit


func test_chosen_cast() -> void:
	var at := await huddle(3)
	await place(lone_foe(), at + Vector3(9, 0, -9))
	for each: Array in [["Lady Rohese", ["fireball", "wall_of_flame"]], ["Brother Fenn", ["swamp", "crows"]], ["The Widow Carrow", ["fog"]]]:
		var who := await bring(each[0], at + Vector3(0, 0, -6))
		battle.watch.look()
		check(who.turns == 2 and who.max_hp > Beings.CLASSES[who.class_id]["hp"], "%s is a hard one to beat" % who.title)
		var spell := FoeAi.spell(battle, who)
		check(spell != null and spell.id in each[1], "%s casts what they are known for" % who.title)
		if spell:
			battle.player_turn = false
			check(await battle.perform(spell), "and it can be cast")
			battle.player_turn = true
			check(who.energy < who.max_energy, "at a cost")
		who.alive = false
		who.collision_layer = 0
		for left in battle.lingering.every():
			battle.lingering.remove(left)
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
	check(spell == null or spell.id != "fireball", "nobody throws fire among their own")


func test_wizards_rally_as_wizards() -> void:
	var at := await huddle(1)
	var adept := battle.spawner.spawn("adept", Unit.Team.FOE, at + Vector3(0, 0, -8))
	var gaunt := await bring("Piers Gaunt", at + Vector3(4, 0, -8))
	var bandit := battle.spawner.spawn("chief", Unit.Team.FOE, at + Vector3(-4, 0, -8))
	for i in 8:
		check(battle.morale.rallying(adept) in Morale.RALLYING_DARKLY, "an adept doesn't talk of wizards as a bandit would")
		check(battle.morale.rallying(gaunt) in Morale.RALLYING_DARKLY, "nor do the Foe's chosen")
		check(battle.morale.rallying(bandit) in Morale.RALLYING, "but a bandit chief does")


func test_chosen_help_their_side() -> void:
	var at := await huddle(1)
	var man := lone_foe()
	man.alert = true
	await place(man, at + Vector3(2, 0, -8))
	man.hp = 10
	var widow := await bring("The Widow Carrow", at + Vector3(0, 0, -8))
	battle.watch.look()
	var spell := FoeAi.spell(battle, widow)
	check(spell != null and spell.id == "mend" and spell.target == man, "the hurt are mended")
	widow.alive = false
	man.hp = man.max_hp
	man.nerve.left = 0.0
	man.nerve.broken = true
	var master := await bring("Master Crake", at + Vector3(0, 0, -8))
	battle.watch.look()
	spell = FoeAi.spell(battle, master)
	check(spell != null and spell.id == "hearten" and spell.target == man, "and the frightened steadied")
	check(not FoeAi._score(battle, master, master.global_position, 0.0, battle.watch.targets(), FoeAi.Plan.new()) == INF, "and they can weigh a place to stand")


func test_chosen_leave() -> void:
	var at := await huddle(2)
	lone_foe().alive = true
	var who := await bring("Piers Gaunt", at + Vector3(0, 0, -7))
	battle.watch.look()
	check(not battle.foe_turn.has_had_enough(who), "one who is unhurt fights on")
	who.hp = 20
	check(battle.foe_turn.has_had_enough(who), "but not once badly hurt")
	battle.setup.mission = Mission.new()
	battle.setup.mission.cornered = true
	check(not battle.foe_turn.has_had_enough(who), "unless there is nowhere to go")
	battle.setup.mission = null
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
	var blade := battle.spawner.spawn("sworn", Unit.Team.FOE, at, true)
	blade.alert = true
	await place(blade, at + Vector3(0, 0, -1))
	blade.start_turn()
	blade.change_hp(-50)
	var before := blade.hp
	var target := battle.units[0]
	battle.watch.look()
	for i in 12:
		await battle.strike(blade, "wither", target)
		if target.hp < target.max_hp:
			break
	check(target.hp < target.max_hp and blade.hp == before + Abilities.ALL["wither"]["life"], "what it takes from one it gives to the other")


func test_school_of_the_foe() -> void:
	Realm.current = Realm.create(5)
	var realm := Realm.current
	var palace := Atlas.castle_of(8)
	realm.groups.squad_at = palace
	for i in 5:
		realm.chosen[i].go(Chosen.Errand.GUARD if i < 2 else Chosen.Errand.HIDE, palace)
	var about := realm.mission()
	await go_to_mission(about)
	var foes := battle.living(Unit.Team.FOE)
	check(foes.size() == about.count, "everyone has a place")
	check(foes.filter(func(foe: Unit) -> bool: return foe.chosen != null).size() == 2, "with the chosen who are there")
	check(foes.all(func(foe: Unit) -> bool: return foe.chosen or foe.class_id in ["sworn", "acolyte", "adept"]), "and nobody at the palace is a mere bandit")
	check(foes.any(func(foe: Unit) -> bool: return foe.class_id == "adept"), "someone teaches them")
	check(battle.units[0].nerve.is_shaken() == (Realm.IN_THE_DARK < Nerve.SHAKEN) and battle.units[0].nerve.left < battle.units[0].nerve.most, "six are too many for the light this far away")
	var first := foes[0].chosen
	var second := foes[1].chosen
	battle.harm.hurt(foes[0], 999)
	battle.harm.hurt(foes[1], 30)
	battle.harm.strike(battle.units[0], foes[1], 0)
	foes[1].leave()
	for foe in foes.slice(2):
		battle.harm.hurt(foe, 999)
	battle.check_over()
	battle.ending.fight_again()
	check(first.dead and ChosenPlans.living(realm).size() == 4, "one who falls is dead for good")
	check(not second.dead and second.at == -1 and not second.is_fit(), "one who gets away is hurt, and hides")
	check(second.grudge == realm.wizards[0].title and second.met and second.greeting([second.grudge]).contains(second.grudge), "and remembers who did it")
	await tree.process_frame
	await tree.process_frame
	if tree.current_scene:
		tree.current_scene.queue_free()
	Realm.current = null


## They react with their ranged attack, and the player is told so.
func test_chosen_could_react() -> void:
	var at := await huddle(1)
	await place(lone_foe(), at + Vector3(30, 0, -30))
	var lady := await bring("Lady Rohese", at + Vector3(0, 0, -8))
	battle.watch.look()
	check(battle.watch.reaction(lady, battle.units[0]) != "", "she would strike from here at anyone who moves")
	check("1 could react" in battle.previews.cover(at), "and the preview counts her: %s" % battle.previews.cover(at))

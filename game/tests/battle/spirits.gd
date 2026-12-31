extends BattleTest
## Raising spirits: what each is raised from, what they can do, what hurts them, and
## what ends them.

var summoner: Unit
var foe: Unit


## Someone of a class who has learned to do it.
func adept(class_id: String) -> Unit:
	var who := wizard(class_id)
	who.wizard = Wizard.create(class_id, 0)
	who.wizard.level = 6
	who.wizard.has_attack = true
	who.wizard.learn_spell("raise_spirit")
	who.setup(who.class_id, who.team, who.look, who.wizard)
	return who


## Puts one wizard of a class on open ground, and one enemy that far away.
func stand(class_id: String, gap := 9.0, kind := "brute") -> Vector3:
	foe = lone_foe(kind)
	var at := await huddle(6)
	summoner = adept(class_id)
	alone(summoner)
	await place(summoner, at)
	await place(foe, at + Vector3(0, 0, gap))
	battle.select(summoner)
	return at


func why_not(at: Vector3) -> String:
	return Cast.new(battle, summoner, "raise_spirit", at).problem()


func raise(at: Vector3) -> Unit:
	check(await battle.use_ability(summoner, "raise_spirit", at, null), "it can be raised: %s" % why_not(at))
	var spirit := RaisedSpirit.of(battle, summoner)
	return spirit.unit if spirit else null


## Has somebody fall dead there, as if the squad had killed them.
func body_at(who: Unit, at: Vector3) -> void:
	who.alive = true
	await place(who, at)
	battle.harm.hurt(who, 5000)


## A Kári, which needs nothing but room.
func wind(gap := 9.0, kind := "brute") -> Unit:
	var at := await stand("augur", gap, kind)
	return await raise(at + Vector3(2, 0, 0))


func test_what_it_is() -> void:
	var spirit := await wind()
	check(spirit.title == "Kári" and spirit in battle.living(Unit.Team.WIZARDS), "the wind fights for the squad")
	check(spirit not in battle.real(Unit.Team.WIZARDS), "though it isn't one of them")
	check(spirit.abilities == ["spirit_blow"] and battle.tasks_for(spirit).is_empty(), "it can strike, and nothing else")
	check(is_equal_approx(summoner.energy, summoner.max_energy - 5.0), "it takes 5 energy to raise")
	check(summoner.why_not("raise_spirit") == "only once a battle", "and can't be done again")
	check(spirit.mp == spirit.max_mp and spirit.max_mp > summoner.max_mp, "it can act at once, and is fast")
	battle.select(spirit)
	check("Raised by %s" % summoner.title in battle.previews.at(spirit.global_position, spirit), "the player is told what keeps it")
	await place(spirit, foe.global_position + Vector3(0, 0, -1.3))
	foe.parry = -5.0
	for i in 12:
		if foe.alive:
			await battle.strike(spirit, "spirit_blow", foe)
	check(not foe.alive and summoner.kills == 1 and spirit.kills == 0, "whatever it kills is its summoner's deed")


func test_it_costs_energy() -> void:
	var spirit := await wind(20.0)
	summoner.energy = 4.0
	RaisedSpirit.start_turn(battle, summoner)
	check(is_equal_approx(summoner.energy, 4.0 + summoner.energy_per_turn - 2.0), "it costs 2 energy a turn: %.1f are left" % summoner.energy)
	check(spirit.alive, "and stays")
	summoner.energy = 0.0
	check("GONE NEXT TURN" in RaisedSpirit.of(battle, spirit).terms(), "the player is warned")
	battle.select(spirit)
	RaisedSpirit.start_turn(battle, summoner)
	check(not spirit.alive and spirit not in battle.units, "without that it is gone")
	check(battle.selected == summoner and summoner.alive, "and does its summoner no harm")


func test_a_talent_makes_it_cheaper() -> void:
	summoner = adept("augur")
	summoner.wizard.level = 7
	check(Talents.why_not(summoner.wizard, "good_terms") == "", "those who can raise one can learn to")
	summoner.wizard.talents.append("good_terms")
	check(summoner.wizard.ability("raise_spirit")["upkeep"] == 1.0, "it costs 1 a turn")
	var novice := Wizard.looking("magus", "mercenary")
	novice.level = 7
	check(Talents.why_not(novice, "good_terms") != "", "nobody can before they know the spell")


func test_it_falls_with_its_summoner() -> void:
	var spirit := await wind()
	battle.units[0].alive = true
	battle.harm.hurt(summoner, 500)
	check(summoner.dying > 0 and not spirit.alive, "it goes when they are dying")
	check(spirit not in battle.units and battle.fallen.down() == [summoner], "and isn't dying itself")


func test_it_falls_in_battle() -> void:
	var spirit := await wind()
	var nerve := summoner.nerve.left
	battle.harm.hurt(spirit, 500)
	check(not spirit.alive and spirit not in battle.units, "it can be destroyed")
	check(summoner.nerve.left == nerve and summoner.alive, "and nobody mourns it")
	battle.fallen.settle(true)
	check(battle.fallen.fates.size() == 6, "it has no fate of its own")


func test_what_hurts_it() -> void:
	var spirit := await wind()
	for id: String in ["bow", "sword", "firebolt", "staff_bolt", "bite", "club"]:
		check(spirit.harm_from(Abilities.ALL[id]) == Abilities.ALL[id]["damage"], "%s hurts it" % id)
	var strike: Dictionary = Abilities.ALL["strike"]
	var with := func(item: String) -> int: return spirit.harm_from(strike.merged(Items.of(item)["melee"], true))
	check(with.call("longsword") == 44 and with.call("rowan_staff") == 28, "steel and rowan hurt it")
	check(with.call("shillelagh") == 0 and with.call("seeing_staff") == 0, "other wood doesn't")
	check(with.call("silver_knife") == 51, "silver does it half as much harm again")
	check(spirit.harm_from(strike.merged(Items.BARE_HANDS, true)) == 0, "fists do nothing")
	await battle.harm.push(spirit, spirit.global_position + Vector3(1, 0, 0), 30.0, 50.0)
	check(spirit.hp == spirit.max_hp, "and nor does being thrown about")


func test_wood_is_no_use() -> void:
	foe = lone_foe()
	var at := await huddle(6)
	# As the Foe's own spirit, against somebody with a stick.
	summoner = adept("augur")
	summoner.team = Unit.Team.FOE
	var druid := wizard("druid")
	druid.wizard = Wizard.create("druid", 0)
	druid.wizard.know_everything()
	druid.wizard.worn["weapon"] = "shillelagh"
	druid.setup("druid", druid.team, druid.look, druid.wizard)
	await place(summoner, at)
	battle.lingering.add(RaisedSpirit.new(battle, summoner, "kari", at + Vector3(3, 0, 0), summoner.ability("raise_spirit")))
	var spirit := RaisedSpirit.of(battle, summoner).unit
	await place(druid, spirit.global_position + Vector3(1.2, 0, 0))
	battle.watch.look()
	check(Cast.new(battle, druid, "strike", spirit.global_position, spirit).problem() == "Shillelagh goes straight through a spirit", "the player is told so")
	check(not battle.watch.holds(druid, spirit, spirit.global_position), "it can walk away from them")
	check(Cast.new(battle, druid, "staff_bolt", spirit.global_position, spirit).problem() == "", "magic works")
	check(Cast.new(battle, druid, "crows", spirit.global_position, spirit).problem() != "", "but crows won't go near it")


func test_the_wind_needs_the_sky() -> void:
	var at := await stand("augur")
	var tree: Piece = battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.called == "tree")[0]
	check("open sky" in why_not(tree.global_position) or why_not(tree.global_position) == Spell.OUT_OF_RANGE, "not under a tree")
	await place(summoner, in_house(3, 0, 3))
	check("open sky" in why_not(summoner.global_position), "nor in a house")
	await place(summoner, at)
	var spirit := await raise(at + Vector3(2, 0, 0))
	var into := PackedVector3Array([spirit.global_position, spirit.global_position + Vector3(1, 0, 0), battle.nav.ground_below(in_house(3, 0, 3))])
	check(RaisedSpirit.safe_part(battle, spirit, into).size() == 2, "the enemy's would stop outside")
	check(RaisedSpirit.safe_part(battle, summoner, into).size() == 3, "though anyone else can go in")
	await place(spirit, in_house(3, 0, 3))
	RaisedSpirit.look_up(battle, spirit)
	check(not spirit.alive, "it blows apart under a roof")


func test_wood_from_a_tree() -> void:
	await stand("druid")
	var tree: Piece = battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.called == "tree")[0]
	check("living tree" in why_not(summoner.global_position), "there is no tree here")
	await place(summoner, tree.global_position + Vector3(2.5, 0, 0))
	var spirit := await raise(tree.global_position + Vector3(1.2, 0, 0))
	check(spirit.class_id == "woodwose" and is_instance_valid(tree), "a woodwose comes out of a tree, which still stands")


func test_water_from_a_swamp() -> void:
	var at := await stand("sea_witch")
	check("open water" in why_not(at), "there is no water here")
	battle.lingering.make_swamp(at + Vector3(4, 0, 0), 3.0)
	var spirit := await raise(at + Vector3(2, 0, 0))
	check(spirit.class_id == "morgen", "a swamp is wet enough")


func test_fire_has_to_spread() -> void:
	await go_to(Hundred.create("Trial", Hundred.Kind.FARM))
	summoner = adept("magus")
	alone(summoner)
	lone_foe()
	var well := Wellspring.new(battle, "logi")
	var parts := battle.fires.kindling.parts
	var first: Kindling.Part = parts.values().filter(func(part: Kindling.Part) -> bool: return part.piece.building != null)[0]
	battle.fires.light(PackedInt32Array([first.piece.index]), Unit.Team.WIZARDS)
	check(well.lacks(first.middle) != "", "one thing alight isn't enough")
	for i in 3:
		await battle.fires.burn()
	var burning := battle.fires.within(first.middle, Wellspring.FIRE_REACH).size()
	check(burning >= Wellspring.FIRES and well.lacks(first.middle) == "", "it is once the fire has spread, to %d" % burning)
	check(not well.places_near(first.middle, 8.0).is_empty(), "and the enemy could find it")
	well.draw_from(first.middle)
	check(battle.fires.within(first.middle, Wellspring.FIRE_REACH).is_empty(), "that fire goes into it")


func test_a_spirit_of_fire_doesnt_burn() -> void:
	var at := await stand("magus")
	battle.lingering.add(RaisedSpirit.new(battle, summoner, "logi", at + Vector3(2, 0, 0), summoner.ability("raise_spirit")))
	var spirit := RaisedSpirit.of(battle, summoner).unit
	battle.lingering.light_flames(battle.lingering.flame_line(spirit.global_position + Vector3(-1, 0, 0), spirit.global_position + Vector3(1, 0, 0)), Abilities.ALL["wall_of_flame"])
	battle.lingering.suffer(spirit)
	check(spirit.hp == spirit.max_hp and spirit not in BlastSpell.victims(battle, spirit.global_position + Vector3.UP, Abilities.ALL["fireball"]), "fire does it no harm")


func test_the_dead() -> void:
	var at := await stand("warlock")
	check("died" in why_not(at + Vector3(2, 0, 0)), "nobody has died here")
	await body_at(foe, at + Vector3(2, 0, 0))
	battle.over = false
	check(why_not(foe.global_position) == "", "an enemy will do")
	battle.turn += Wellspring.FRESH
	check(why_not(foe.global_position) == "", "for three turns")
	battle.turn += 1
	check(why_not(foe.global_position) != "", "and no longer")
	foe.died_in = battle.turn
	var spirit := await raise(foe.global_position)
	check(spirit.class_id == "sending" and not foe.visible, "the body is used up")
	check(Wellspring.new(battle, "sending").body_near(foe.global_position) == null, "and can't be used twice")


func test_the_dying() -> void:
	var at := await stand("warlock")
	var druid := wizard("druid")
	await body_at(druid, at + Vector3(2, 0, 0))
	check(druid.dying > 0, "a wizard is dying")
	check(Wellspring.new(battle, "sending").places_near(at, 8.0).is_empty(), "the enemy would leave them to it")
	battle.choose_ability("raise_spirit")
	check("CAN'T BE SAVED" in battle.previews.at(druid.global_position, druid), "the player is warned beforehand")
	battle.click({"point": druid.global_position, "unit": druid})
	check(RaisedSpirit.of(battle, summoner) == null and druid.dying > 0, "and has to click twice")
	battle.click({"point": druid.global_position, "unit": druid})
	while battle.busy:
		await tree.process_frame
	check(RaisedSpirit.of(battle, summoner) != null, "it can be done")
	battle.fallen.settle(true)
	check(battle.fallen.fates[druid] == Fate.DEAD, "and that is the end of them, even in a victory")


func test_who_is_no_use() -> void:
	var at := await stand("warlock")
	var well := Wellspring.new(battle, "sending")
	await body_at(foe, at + Vector3(2, 0, 0))
	for change: Array in [["is_creature", true, "a creature"], ["class_id", "child", "a child"], ["asleep", true, "one who sleeps"], ["fled", true, "one who got away"]]:
		var was: Variant = foe.get(change[0])
		foe.set(change[0], change[1])
		check(not well.is_fresh(foe), "%s can't be raised" % change[2])
		foe.set(change[0], was)
	check(well.is_fresh(foe), "anyone else can")


func test_the_foes_wizards_do_it_too() -> void:
	foe = lone_foe()
	var at := await huddle(2)
	var who: Chosen = Chosen.every().filter(func(each: Chosen) -> bool: return each.title == "Piers Gaunt")[0]
	check("raise_spirit" not in who.abilities(), "not before they are strong enough")
	who.level = 6
	var unit := battle.spawner.spawn(who.class_id, Unit.Team.FOE, at, true, who.look, who)
	unit.alert = true
	await place(unit, at + Vector3(0, 0, -5))
	unit.start_turn()
	battle.watch.look()
	var any := Cast.new(battle, unit, "raise_spirit")
	var ways := any.spell.options(any, battle.watch.targets())
	check(not ways.is_empty() and ways[0].problem() == "", "one of them finds a place for it")
	battle.player_turn = false
	check(await battle.perform(ways[0]), "and does it")
	var spirit := RaisedSpirit.of(battle, unit).unit
	check(spirit.team == Unit.Team.FOE and spirit in battle.living(Unit.Team.FOE), "it fights for the Foe")
	check(battle.warband.in_companies().all(func(men: Array) -> bool: return spirit not in men), "but in nobody's band")
	spirit.start_turn()
	await place(spirit, battle.units[0].global_position + Vector3(0, 0, -4))
	battle.watch.look()
	var plan := await FoeAi.plan(battle, spirit)
	check(plan.target != null and plan.ability == "spirit_blow", "and goes for the squad")
	foe.alive = false
	check(battle.foe_turn.has_had_enough(unit), "they don't take it for company")
	unit.leave()
	check(not spirit.alive, "it goes when they do")


func test_villagers_remember() -> void:
	setup.villagers = true
	await go_to(Hundred.create("Farm", Hundred.Kind.FARM, 11))
	summoner = adept("augur")
	alone(summoner)
	lone_foe()
	var villager := battle.living(Unit.Team.COMMONS)[0]
	for other in battle.living(Unit.Team.COMMONS).slice(1):
		other.alive = false
	var at := await bare_ground()
	await place(villager, at)
	check(battle.commons.alarm() == 0.0, "nobody has seen anything yet")
	for which: Array in [["kari", 5.0], ["sending", 15.0]]:
		battle.lingering.add(RaisedSpirit.new(battle, summoner, which[0], at + Vector3(3, 0, 0), summoner.ability("raise_spirit")))
		check(battle.commons.alarm() == which[1], "%s is worth %d to the witchfinders" % [which[0], which[1]])
		RaisedSpirit.of(battle, summoner).end()
	check("witchfinders" in battle.commons.report(), "the player is told")
	battle.harm.hurt(villager, 500)
	check(battle.commons.alarm() == 0.0, "the dead tell nobody")

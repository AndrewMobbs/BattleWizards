extends BattleTest
## The Druid's fylgja: whose is which, how it spies, whom it scares, and when the enemy
## turn on it.

var druid: Unit
var foe: Unit


## Leaves the druid and one enemy on open ground, with the fylgja called.
func call_it(gap := 9.0, kind := "brute") -> Unit:
	foe = lone_foe(kind)
	var at := await huddle(6)
	druid = wizard("druid")
	alone(druid)
	await place(druid, at)
	await place(foe, at + Vector3(0, 0, gap))
	battle.select(druid)
	check(await battle.use_ability(druid, "fylgja", Vector3.ZERO, null), "it can be cast wherever the player clicks")
	return Fylgja.of(battle, druid).unit


func test_what_it_is() -> void:
	var beast := await call_it()
	check(beast.look == "bear" and beast.title.ends_with("'s bear"), "a herdsman's is a bear, as Bran's is")
	check(beast.global_position.distance_to(druid.global_position) <= Abilities.ALL["fylgja"]["range"], "it stands right beside him")
	check(beast.max_mp == druid.max_mp and beast.mp == beast.max_mp, "it goes as far as he does")
	check(beast.abilities == ["daunt"] and battle.tasks_for(beast).is_empty(), "it has one attack, and no belongings")
	check(druid.cooldowns["fylgja"] == 3, "it takes three turns to come back")
	check(FylgjaSpell.new().problem(Cast.new(battle, druid, "fylgja")) == "There is one already", "and there is never more than one")
	check("fylgja" in battle.previews.at(beast.global_position, beast), "the player is told what it is")
	for part: MeshInstance3D in beast.figure.find_children("*", "MeshInstance3D", true, false):
		check(part.material_override == AnimatedModel.mist(), "all of it is mist")


func test_each_druid_has_their_own() -> void:
	await call_it()
	var shapes := {}
	for name: String in Wizard.NAMES["druid"]:
		druid.wizard = Wizard.called(name)
		var id := Fylgja.beast_of(druid)
		shapes[id] = true
		var beast := Unit.new()
		beast.setup(id, Unit.Team.WIZARDS)
		battle.add_child(beast)
		beast.embody()
		check(beast.figure is SpiritBeast and beast.figure.can("idle") and beast.figure.can("run"), "%s's %s can be drawn, and moves" % [name, id])
		check(beast.figure.attack("strike") > 0.0, "and springs at people")
		beast.queue_free()
	check(shapes.size() == Beings.FYLGJUR.size() and shapes.size() == Wizard.NAMES["druid"].size(), "no two druids share one")


func test_it_spies_unheeded() -> void:
	var beast := await call_it(12.0)
	battle.setup.hiding = true
	foe.alert = false
	druid.global_position += Vector3.DOWN * 40.0
	foe.face(beast.global_position)
	battle.select(beast)
	await battle.walks.finished()
	check(await battle.order_move(battle.nav.ground_below(foe.global_position + Vector3(0, 0, -4))), "the player can send it up to an enemy")
	check(foe.spotted and not foe.alert, "the squad sees what it sees, and nobody raises the alarm")
	foe.alert = true
	foe.start_turn()
	battle.watch.look()
	check(beast not in battle.watch.targets() and beast not in battle.watch.exposed, "nor does anyone who is on guard take it for an enemy")
	check(battle.watch.reaction(foe, beast) == "" and not battle.watch.holds(foe, beast, beast.global_position), "or strike at it as it passes")
	var plan := await FoeAi.plan(battle, foe)
	check(plan.target == null, "or go for it")


func test_it_scares_and_is_then_fair_game() -> void:
	var beast := await call_it(12.0)
	druid.global_position += Vector3.DOWN * 40.0
	await place(beast, foe.global_position + Vector3(0, 0, -1.3))
	foe.nerve.fill(40.0)
	var tries := 0
	while foe.nerve.left == 40.0 and tries < 20:
		beast.mp = beast.max_mp
		check(await battle.use_ability(beast, "daunt", foe.global_position, foe), "it goes for him")
		tries += 1
	check(foe.nerve.left < 40.0 and foe.hp == foe.max_hp, "which takes nerve, and no health")
	check(not beast.unheeded, "and that is noticed")
	foe.alert = true
	foe.start_turn()
	battle.watch.look()
	check(beast in battle.watch.targets(), "so they may strike back")
	var plan := await FoeAi.plan(battle, foe)
	check(plan.target == beast, "and do")
	battle.harm.hurt(beast, 500)
	for i in 8:
		await battle.strike(foe, "bow", beast)
	check(beast.alive, "arrows go through it")
	for i in 30:
		if beast.alive:
			await battle.strike(foe, foe.melee(), beast)
	check(not beast.alive and beast not in battle.units and druid.hp == druid.max_hp, "a blow that lands ends it, and does the druid no harm")


func test_it_lasts_two_turns() -> void:
	var beast := await call_it()
	foe.alive = false
	battle.select(beast)
	battle.lingering.pass_turn()
	check(beast.alive, "it is there for the player's next turn")
	battle.lingering.pass_turn()
	check(not beast.alive and battle.selected == druid, "and gone after that")


func test_it_goes_with_the_druid() -> void:
	var beast := await call_it()
	battle.harm.hurt(druid, 500)
	check(not beast.alive, "it goes when the druid falls")
	battle.check_over()
	check(battle.over and not battle.won, "and doesn't keep a lost battle going")

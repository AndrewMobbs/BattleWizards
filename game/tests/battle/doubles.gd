extends BattleTest
## The Warlock's double: where it appears, what it can do, who is taken in by it and
## what ends it.

var warlock: Unit
var foe: Unit


## Leaves the warlock and one enemy on open ground, with the double made.
func conjure(gap := 9.0, kind := "brute") -> Unit:
	foe = lone_foe(kind)
	var at := await huddle(6)
	warlock = wizard("warlock")
	alone(warlock)
	await place(warlock, at)
	await place(foe, at + Vector3(0, 0, gap))
	battle.select(warlock)
	check(await battle.use_ability(warlock, "doppelganger", Vector3(0, 0, 0), null), "it can be cast wherever the player clicks")
	return Doppelganger.of(battle, warlock).unit


func test_what_it_is() -> void:
	var double := await conjure()
	var gap := double.global_position.distance_to(warlock.global_position)
	check(gap >= NavField.UNIT_SPACING - 0.01 and gap <= Abilities.ALL["doppelganger"]["range"], "it stands right beside them, %.2f m away" % gap)
	check(double.look == warlock.look, "it looks like them")
	check(double.abilities.is_empty() and battle.tasks_for(double).is_empty(), "with no attacks, spells or belongings")
	check(double.max_mp == warlock.max_mp and double.mp == double.max_mp, "it moves as they do")
	check(warlock.cooldowns["doppelganger"] == 3, "it takes three turns to come back")
	check("There is one already" == DoubleSpell.new().problem(Cast.new(battle, warlock, "doppelganger")), "and there is never more than one")
	check(Cast.new(battle, warlock, "hearten", double.global_position, double).problem() != "", "spells for friends are wasted on it")
	check("likeness" in battle.previews.at(double.global_position, double), "the player is told what it is")


func test_it_walks_and_sees() -> void:
	var double := await conjure()
	battle.select(double)
	await battle.walks.finished()
	var from := double.global_position
	check(await battle.order_move(battle.nav.ground_below(from + Vector3(0, 0, -3))), "the player can send it somewhere")
	check(double.global_position.distance_to(from) > 2.0 and double.mp < double.max_mp, "and it walks there")
	battle.setup.hiding = true
	await place(warlock, battle.map.squad_start()[0])
	warlock.global_position += Vector3.DOWN * 40.0
	battle.watch.look()
	check(not battle.watch.sees(warlock, foe) and foe.spotted, "the squad sees what it sees")


func test_only_a_blow_ends_it() -> void:
	var double := await conjure(1.6)
	await place(foe, double.global_position + Vector3(0, 0, 1.2))
	battle.harm.hurt(double, 500)
	check(double.alive and double.hp == warlock.hp, "nothing hurts it")
	for i in 12:
		await battle.strike(foe, "bow", double)
	check(double.alive, "arrows go through it")
	for i in 30:
		if double.alive:
			await battle.strike(foe, foe.melee(), double)
	check(not double.alive and double not in battle.units, "a blow that lands shatters it")
	check(Doppelganger.of(battle, warlock) == null and warlock.hp == warlock.max_hp, "and does the warlock no harm")


func test_the_enemy_believe_in_it() -> void:
	var double := await conjure(12.0)
	await place(warlock, warlock.global_position + Vector3(0, 0, -8))
	await place(double, foe.global_position + Vector3(0, 0, -3))
	foe.alert = true
	foe.start_turn()
	battle.watch.look()
	check(double in battle.watch.targets(), "they take it for a wizard")
	var plan := await FoeAi.plan(battle, foe)
	check(plan.target == double, "and go for it when it is nearer")


func test_it_lasts_two_turns() -> void:
	var double := await conjure()
	foe.alive = false
	battle.select(double)
	battle.lingering.pass_turn()
	check(double.alive, "it is there for the player's next turn")
	battle.lingering.pass_turn()
	check(not double.alive and battle.selected == warlock, "and gone after that")
	check(double not in battle.living(Unit.Team.WIZARDS), "nobody counts it any more")


func test_it_falls_with_the_warlock() -> void:
	var double := await conjure()
	battle.harm.hurt(warlock, 500)
	check(not double.alive, "it goes when the warlock falls")
	battle.check_over()
	check(battle.over and not battle.won, "and doesn't keep a lost battle going")
	check(double not in battle.fallen.fates, "it has no fate of its own")


func test_it_is_ready_to_be_drawn() -> void:
	var double := await conjure()
	var other := AnimatedModel.mist()
	for part: MeshInstance3D in double.figure.find_children("*", "MeshInstance3D", true, false):
		check(part.material_override == other, "every part has the one look that was prepared while the battle loaded")
	check(battle.find_children("*", "Effects", true, false).size() <= 1, "and nothing is left over from that")

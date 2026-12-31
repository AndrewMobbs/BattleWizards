extends BattleTest
## Blows that miss because of who they were aimed at.


## A strike at the first of the two by the second, with the dice loaded so that
## the roll falls between `above` and `below`.
func _struck(target: Unit, by: Unit, above: float, below: float, id := by.melee()) -> String:
	for i in 10000:
		battle.rng.seed = i
		var roll := battle.rng.randf()
		if roll > above and roll < below:
			battle.rng.seed = i
			break
	var before := target.hp
	var cast := Cast.new(battle, by, id, target.global_position, target)
	await (cast.spell as StrikeSpell).strike(cast)
	return "hit" if target.hp < before else battle.hud.said().get_slice(": ", 1)


func test_a_parry_is_told_from_a_miss() -> void:
	var pair := await duel(1.4)
	var us := pair[0]
	var foe := pair[1]
	us.parry = 0.0
	var usual := battle.aim.chance(foe, foe.melee(), us)
	check(await _struck(us, foe, usual, 1.0) == "missed", "a wild blow misses an ordinary person")
	check(await _struck(us, foe, usual - 0.05, usual) == "hit", "a better one hits them")
	us.parry = 0.1
	check(await _struck(us, foe, usual, 1.0) == "missed", "a wild blow misses someone who parries too")
	check(await _struck(us, foe, usual - 0.05, usual) in ["parried", "dodged"], "one that would have hit is parried")
	check(await _struck(us, foe, 0.0, usual - 0.11) == "hit", "a good one still hits")
	us.parry = -0.1
	check(await _struck(us, foe, usual + 0.01, usual + 0.09) == "hit", "a clumsy person is hit by more")


func test_only_the_armed_parry() -> void:
	var pair := await duel(1.4)
	var foe := pair[1]
	foe.parry = 0.1
	var usual := battle.aim.chance(pair[0], "strike", foe) + foe.parry
	check(foe.figure.can_parry(), "a brute has something to parry with")
	check(await _struck(foe, pair[0], usual - 0.05, usual) == "parried", "and does")
	var varg := Beast.new()
	battle.add_child(varg)
	varg.setup("varg")
	check(not varg.can_parry(), "a varg can only dodge")
	varg.dodge()
	await tree.create_timer(0.1).timeout
	check(varg._model.position.length() > 0.1, "it jerks aside")
	await tree.create_timer(0.6).timeout
	check(varg._model.position.is_zero_approx(), "and comes back")
	varg.queue_free()


func test_a_guard_is_lowered_again() -> void:
	var figure := (await duel(1.4))[1].figure
	var player: AnimationPlayer = figure.find_children("*", "AnimationPlayer", true, false)[0]
	figure.rest("idle")
	for guard: String in [Parrying.WITH_WEAPON, Parrying.WITH_BUCKLER]:
		player.play(guard, Parrying.RAISING)
		await tree.create_timer(Parrying.LENGTH + 0.3).timeout
		check(player.current_animation == "idle", "%s is done once, and then they stand as before" % guard)


func test_magic_and_arrows_are_not_parried() -> void:
	var pair := await duel(5.0, "archer")
	pair[0].parry = 0.4
	var usual := battle.aim.chance(pair[1], "bow", pair[0])
	check(await _struck(pair[0], pair[1], usual, 1.0, "bow") == "missed", "an arrow only misses")

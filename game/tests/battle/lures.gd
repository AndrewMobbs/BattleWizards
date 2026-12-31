extends BattleTest
## The Magus's will-o'-the-wisp: where it can be called up, who goes after it, who knows
## better and what ends it.

const ID := "will_o_the_wisp"

var magus: Unit
var foe: Unit
var bog := Vector3.ZERO


## Leaves the magus and one enemy on open ground, some way to either side of a bog.
func set_out(kind := "brute", gap := 8.0) -> void:
	foe = lone_foe(kind)
	bog = await huddle(1)
	magus = battle.units[0]
	if ID not in magus.abilities:
		magus.abilities = magus.abilities + [ID]
	battle.lingering.make_swamp(bog, 2.0)
	await stand(magus, bog + Vector3(0, 0, 9))
	await stand(foe, bog + Vector3(0, 0, -gap))
	foe.face(bog)
	foe.alert = true
	foe.start_turn()
	battle.select(magus)
	battle.watch.look()


## Puts somebody on the ground there, which isn't level.
func stand(unit: Unit, at: Vector3) -> void:
	at.y = battle.map.ground_height(at)
	await place(unit, at)


func light() -> BogLight:
	var all := battle.lingering.of(BogLight)
	return null if all.is_empty() else all[0]


func why_not(at: Vector3) -> String:
	return Cast.new(battle, magus, ID, at).problem()


func pull() -> BogLight.Pull:
	return BogLight.pull_from(battle, bog, foe)


func gap_to_bog() -> float:
	return flat_gap(foe.global_position, bog)


func test_only_over_a_bog() -> void:
	await set_out()
	check("bog" in why_not(bog + Vector3(0, 0, 5)), "it needs a bog")
	check(why_not(bog) == "", "a druid's swamp will do: %s" % why_not(bog))
	battle.choose_ability(ID)
	check("Draws 1 known enemy" in battle.previews.at(bog, null), "the player is told whom it would draw: %s" % battle.previews.at(bog, null))
	check(await battle.use_ability(magus, ID, bog, null), "it can be cast")
	check(light() != null and foe.lured, "it is there, and the enemy has seen it")
	check(magus.cooldowns[ID] == 4 and magus.mp == magus.max_mp - 4.0, "it costs 4 movement, and takes four turns to come back")
	check("Will-o'-the-wisp" in battle.lingering.describe(light().at), "the player can read what it is")


func test_they_go_after_it() -> void:
	await set_out("archer", 9.0)
	await stand(magus, foe.global_position + Vector3(6, 0, 0))
	battle.watch.look()
	await cast_at(ID, bog, magus)
	# Or the magus would strike at them as they go by.
	battle.setup.reactions = false
	var health := magus.hp
	var from := gap_to_bog()
	foe.start_turn()
	check(battle.watch.reaction(foe, magus) == "", "they don't shoot at anybody passing by")
	await battle.foe_turn.act(foe)
	check(magus.hp == health and foe.cooldowns.is_empty(), "nor at anybody they can see")
	check(gap_to_bog() < from - 3.0, "they go towards it, from %.1f m to %.1f" % [from, gap_to_bog()])
	for i in 3:
		if light():
			foe.start_turn()
			await battle.foe_turn.act(foe)
	check(light() == null and gap_to_bog() < BogLight.REACH + 0.5, "it goes out when they reach it")
	check(not foe.lured and foe.hp == foe.max_hp, "and has done them no harm")


func test_they_strike_whoever_is_in_reach() -> void:
	await set_out()
	await stand(magus, foe.global_position + Vector3(1.2, 0, 0))
	battle.watch.look()
	await cast_at(ID, bog, magus)
	foe.start_turn()
	await battle.foe_turn.act(foe)
	check(foe.max_mp - foe.mp >= foe.ability("sword")["mp"], "they strike")
	check(gap_to_bog() < 7.5, "and then go on")


func test_the_unaware_go_too() -> void:
	battle.setup.hiding = true
	await set_out()
	await place(magus, bog + Vector3(0, -40, 9))
	foe.alert = false
	foe.face(bog + Vector3(0, 0, -30))
	check(pull() == BogLight.Pull.NONE, "not with their back to it")
	foe.face(bog)
	await cast_at(ID, bog, magus)
	check(foe.lured and not foe.alert, "it raises no alarm")
	foe.start_turn()
	await battle.foe_turn.play()
	check(gap_to_bog() < 5.0 and not foe.alert, "somebody on guard goes to look")


func test_who_knows_better() -> void:
	await set_out("chief")
	check(pull() == BogLight.Pull.SURE, "a commander is drawn like anybody else")
	foe.class_id = "acolyte"
	check(pull() == BogLight.Pull.NONE, "the Foe's wizards aren't")
	foe.class_id = "brute"
	foe.is_creature = true
	check(pull() == BogLight.Pull.NONE, "nor are the old monsters")
	foe.is_creature = false
	foe.nerve.broken = true
	check(pull() == BogLight.Pull.NONE, "nor is anybody running for their life")


func test_saltmarch_has_been_told() -> void:
	await set_out()
	var mission := Mission.new()
	battle.setup.mission = mission
	foe.place = Hundred.create("Saltry", Hundred.Kind.WILD)
	for each: Array in [[Faction.NOBODY, BogLight.Pull.PERHAPS], [Faction.OUTLAWS, BogLight.Pull.PERHAPS], [Faction.WITCHFINDERS, BogLight.Pull.SURE], [Faction.FOE, BogLight.Pull.PERHAPS]]:
		mission.enemy = each[0]
		check(pull() == each[1], "%s in Saltmarch" % Faction.name_of(each[0]))
	mission.defending = true
	check(pull() == BogLight.Pull.SURE, "those whom the Foe brings from elsewhere haven't")
	mission.defending = false
	var drawn := 0
	for i in 60:
		var one := BogLight.new(battle, bog, Abilities.ALL[ID])
		drawn += int(one.draws(foe))
		check(one.draws(foe) == one.draws(foe), "nobody changes their mind")
		one.view.free()
	check(drawn > 15 and drawn < 45, "about half of them remember, %d of 60 went" % drawn)
	foe.place = Hundred.create("Thornwick", Hundred.Kind.WILD)
	check(pull() == BogLight.Pull.SURE, "elsewhere nobody has")


func test_neither_wind_nor_fog() -> void:
	await set_out()
	await cast_at(ID, bog, magus)
	battle.lingering.raise_storm(bog, Abilities.ALL["raise_storm"])
	battle.lingering.blow(PackedVector3Array([bog + Vector3.LEFT * 3, bog + Vector3.RIGHT * 3]))
	check(light() != null, "storm and gust do nothing to it")
	battle.lingering.spread_fog(bog, Abilities.ALL["fog"])
	check(not battle.watch.sees_point(foe, bog) and pull() == BogLight.Pull.SURE, "it shines through fog")


func test_what_ends_it() -> void:
	await set_out()
	await cast_at(ID, bog, magus)
	await battle.lingering.pass_turn()
	check(light() != null, "it is there for a second turn")
	await battle.lingering.pass_turn()
	check(light() == null and not foe.lured, "and then no longer")
	await cast_at(ID, bog, magus)
	battle.lingering.heat(PackedVector3Array([bog]), 1.0)
	check(battle.lingering.of(Swamp).is_empty() and light() == null, "it goes with the bog, when fire dries it")

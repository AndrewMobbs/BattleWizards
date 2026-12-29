extends BattleTest
## The witchfinders' bombard, the Foe's Blight, and what can be done about either.


func attacked_by(side: Faction.Side, style := "lowland", initiates := 0.0) -> void:
	var mission := Mission.new()
	mission.hundred = Hundred.create("Castle", Hundred.Kind.CASTLE)
	mission.hundred.style = style
	mission.hundred.holder = Faction.PLAYER
	mission.defending = true
	mission.enemy = side
	mission.initiates = initiates
	mission.count = 8
	for id: String in ["magus", "druid", "augur"]:
		mission.party.append(Wizard.create(id, 0))
	await go_to_mission(mission)


func guns() -> Gunnery:
	return battle.siege.guns


func door_hp() -> int:
	return guns().mark.hp if is_instance_valid(guns().mark) else 0


func keep_only(men: Array[Unit]) -> void:
	for foe in battle.living(Unit.Team.FOE):
		if foe not in men:
			foe.alive = false
			foe.collision_layer = 0


func test_gun_stands_out_of_reach() -> void:
	for style: String in ["lowland", "college", "palace"]:
		await attacked_by(Faction.WITCHFINDERS, style)
		check(guns().gun != null, "witchfinders bring a bombard against the %s" % style)
		var at := guns().gun.global_position
		var nearest := Abilities.ALL["fireball"]["range"] as float
		check(guns().mark.global_position.distance_to(at) > nearest, "further from the door than a fireball is at its best: %.0f m" % guns().mark.global_position.distance_to(at))
		check(guns().crew.size() == Gunnery.CREW and guns().is_manned(), "with a crew beside it")
		check(battle.living(Unit.Team.FOE).size() == 8, "who are among those that came")
	await attacked_by(Faction.FOE)
	check(guns().gun == null, "the Foe has none")


func test_gun_breaks_the_door() -> void:
	await attacked_by(Faction.WITCHFINDERS)
	keep_only(guns().crew)
	var whole := door_hp()
	await guns().fire()
	check(door_hp() == whole - Abilities.ALL["bombard"]["structure_damage"], "it strikes the door that it was laid on")
	battle.turn += 1
	await guns().fire()
	check(door_hp() == whole / 2, "then has to be loaded")
	battle.turn += 1
	var man := battle.living(Unit.Team.FOE)[1]
	var home := man.global_position
	man.global_position = guns().mark.front()[0]
	await guns().fire()
	check(door_hp() == whole / 2, "it isn't fired over their own people")
	man.global_position = home
	await guns().fire()
	check(door_hp() == 0, "and brings down the door with the second shot")


## Once the door is down, or in the meantime, the battlements are no safe place.
func test_gun_strikes_the_battlements() -> void:
	await attacked_by(Faction.WITCHFINDERS)
	keep_only(guns().crew)
	await battle.siege.stand_all(true)
	var up := battle.nav.position_of(battle.nav.node_at(Vector3(-0.5, 6.0, 14.0), 1.5))
	await place(battle.units[0], up)
	battle.watch.known[battle.units[0]] = up
	battle.watch.exposed[battle.units[0]] = true
	var pieces := battle.map.pieces.size()
	var worn := func() -> int: return battle.map.pieces.reduce(func(sum: int, piece: Piece) -> int: return sum + (piece.whole - piece.hp if piece.building else 0), 0)
	var before: int = worn.call()
	await guns().fire()
	check(worn.call() > before or battle.map.pieces.size() < pieces, "it is turned on the wall that a wizard is standing behind")


func test_gun_can_be_silenced() -> void:
	await attacked_by(Faction.WITCHFINDERS)
	keep_only(guns().crew)
	var whole := door_hp()
	for man in guns().crew:
		man.nerve.broken = true
	await guns().fire()
	check(door_hp() == whole, "it needs somebody to fire it")
	for man in guns().crew:
		man.nerve.broken = false
	var wizard := battle.units[0]
	check(guns().tasks(wizard).is_empty(), "nobody can spike it from afar")
	await place(wizard, guns().gun.to_global(Vector3(1.2, 0, 0)))
	var tasks := battle.siege.tasks(wizard)
	check(tasks.size() == 1 and tasks[0]["reason"] == "", "whoever gets to it can")
	await tasks[0]["act"].call()
	await guns().fire()
	check(door_hp() == whole, "and it is fired no more")


func test_powder_goes_up() -> void:
	await attacked_by(Faction.WITCHFINDERS)
	var man := guns().crew[0]
	var was := man.hp
	var at := guns().gun.global_position + Vector3.UP * 0.7
	check(guns().harm_to(at, 3.0, 40).contains("40 of 60"), "a wizard is told what a fireball would do to it")
	var broken := battle.map.blast(at, 1.6, Bombard.HP, true)
	await battle.harm.bring_down(broken, at, 1.6)
	check(guns().gun == null and not guns().is_manned(), "it can be broken")
	check(man.hp < was, "which its crew don't enjoy")
	check("" not in battle.map.lost, "and leaves nothing to remember on the map")


func test_blight() -> void:
	await attacked_by(Faction.FOE, "lowland", 1.0)
	var casters := battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return "blight" in foe.abilities)
	check(not casters.is_empty(), "the Foe's wizards know Blight")
	var caster: Unit = casters[0]
	keep_only([caster])
	var gate: Door = battle.siege.doors().filter(func(door: Door) -> bool: return door.called == "gate")[0]
	await place(caster, gate.global_transform * Vector3(0, 0, 11))
	await battle.siege.confer()
	check(battle.siege.target == gate, "one who is shut out goes for the gate")
	var chosen := FoeAi.spell(battle, caster)
	check(chosen != null and chosen.id == "blight", "with Blight")
	var strength: int = Abilities.ALL["blight"]["structure_damage"]
	await battle.perform(chosen)
	check(gate.hp == Door.HP - strength, "which rots it")
	var wall: Piece = battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.building is Rampart and piece.can_crack())[0]
	var before := wall.hp
	var at := wall.global_position
	await Spells.of("blight").happen(Cast.new(battle, caster, "blight", at))
	check(before - wall.hp < strength / 4, "but does little to a castle wall")
	for i in 2:
		await Spells.of("blight").happen(Cast.new(battle, caster, "blight", gate.global_transform * Vector3(0, 1.3, 0.1)))
	check(battle.siege.doors().size() == 1, "three of them destroy a door")


func test_blight_takes_away_cover() -> void:
	await attacked_by(Faction.FOE, "lowland", 1.0)
	var caster: Unit = battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return "blight" in foe.abilities)[0]
	keep_only([caster])
	var wizard := battle.units[0]
	var wall: Piece = battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.called == "wall" and piece.building == null)[0]
	await place(wizard, wall.to_global(Vector3(0, 0, 0.9)))
	await place(caster, wall.to_global(Vector3(0, 0, -8.0)))
	battle.watch.look()
	battle.watch.known[wizard] = wizard.global_position
	battle.watch.exposed[wizard] = true
	var before := battle.aim.exposure_of(caster.eye(), wizard)
	check(before < 0.5, "a field wall hides most of a wizard: %.2f shows" % before)
	var chosen := FoeAi.spell(battle, caster)
	check(chosen != null and chosen.id == "blight", "so an acolyte blights it")
	if chosen:
		await battle.perform(chosen)
	check(battle.aim.exposure_of(caster.eye(), wizard) > before, "and has a better view")

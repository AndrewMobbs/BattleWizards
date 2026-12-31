extends BattleTest
## Buildings and scenery on fire: what lights them, how long they last, what
## puts them out, and who gets out of the way.


func farm() -> void:
	await go_to(Hundred.create("Trial", Hundred.Kind.FARM))


## A part of something that burns: a wall with open ground beside it, if there is one.
func part_of(called: String) -> Kindling.Part:
	var spare: Kindling.Part
	for part: Kindling.Part in battle.fires.kindling.parts.values():
		if (part.piece.building.called if part.piece.building else part.piece.called) == called:
			spare = part
			if part.piece.building and part.box.size.y > 1.0 and beside(part) != Vector3.INF:
				return part
	check(spare != null, "there is a %s that burns" % called)
	return spare


## Sets light to one part of something, as if someone had just done it.
func light(called: String) -> Blaze:
	battle.fires.ignite(PackedVector3Array([part_of(called).middle]), 0.3, Unit.Team.WIZARDS)
	check(battle.fires.blazes().size() == 1, "the %s is on fire" % called)
	return battle.fires.blazes()[0]


## Lets it burn for a turn, with nobody doing anything.
func burn() -> void:
	await battle.fires.burn()
	battle.lingering.pass_turn()


## How many turns it takes something to come down.
func turns_to_fall(blaze: Blaze) -> int:
	for turn in range(1, 20):
		await burn()
		if blaze.is_collapsing:
			return turn
	return 99


## Sends everyone but some off the map.
func only(these: Array[Unit]) -> void:
	for unit in battle.units:
		if unit not in these:
			unit.alive = false
			unit.collision_layer = 0


func hardy(unit: Unit) -> void:
	unit.max_hp = 1000
	unit.hp = 1000


## Open ground within reach of the fire in a wall, or INF if there is none.
func beside(part: Kindling.Part) -> Vector3:
	for x in range(-8, 9):
		for z in range(-8, 9):
			for id in battle.nav.nodes_over(part.middle + Vector3(x, 0, z) * 0.25):
				var at := battle.nav.position_of(id)
				if part.gap_to(at + Vector3.UP * 0.9) < Elements.FIRE_HEAT - 0.2 and battle.map.building_at(at) == null and is_open(at, part):
					return at
	return Vector3.INF


## Whether there is room to walk straight away from a wall for a few metres, with
## a clear view of it from there.
func is_open(at: Vector3, part: Kindling.Part) -> bool:
	var out := at + away(at, part) * 6.0
	return part.gap_to(battle.aim.impact_point(battle.nav.ground_below(at + away(at, part) * 5.0) + Vector3.UP * 1.6, part.middle)) < 0.4 and battle.nav.node_at(battle.nav.ground_below(out)) >= 0 and battle.map.building_at(out) == null and battle.lingering.flame_line(at, out).size() > 6


func away(at: Vector3, part: Kindling.Part) -> Vector3:
	return (at - part.middle).slide(Vector3.UP).normalized()


func test_what_lights_a_fire() -> void:
	var mage := battle.units[0]
	var foe := lone_foe()
	var part := part_of("house")
	await battle.harm.ground_changed(part.middle, 1.0)
	await place(foe, beside(part))
	hardy(foe)
	mage.global_position = foe.global_position + away(foe.global_position, part) * 3.0
	await battle.physics_settled()
	var bolt := Cast.new(battle, mage, "firebolt", foe.global_position, foe)
	await bolt.spell.loose(bolt, battle.aim.mark(mage.eye(), foe), true)
	check(battle.fires.blazes().is_empty(), "a firebolt that hits somebody lights nothing")
	await cast_at("fireball", part.middle)
	check(battle.fires.blazes().size() == 1, "a fireball does")
	check(battle.fires.blazes()[0].thing == battle.map.buildings[0], "to the building that it hit")
	check(battle.fires.blazes()[0].alight.size() < battle.fires.kindling.things[battle.map.buildings[0]].size() / 2.0, "but only to the part that it reached")


## Puts the mage where they can throw a firebolt at a wall, and aims at that.
func aim_at_wall(called: String) -> Cast:
	var part := part_of(called)
	var mage := battle.units[0]
	var at := beside(part)
	await place(mage, at + away(at, part) * 4.0)
	return Cast.new(battle, mage, "firebolt", part.middle)


func test_firebolt_lights_one_place() -> void:
	only([battle.units[0], lone_foe()])
	battle.living(Unit.Team.FOE)[0].global_position = Vector3(0, 60, 0)
	var cast := await aim_at_wall("house")
	check(cast.problem() == "", "a house can be aimed at, with nobody there: " + cast.problem())
	check("35% to set fire to the house" in cast.spell.describe(cast), "and the player is told the chance: " + cast.spell.describe(cast))
	check(Cast.new(battle, cast.unit, "firebolt", cast.unit.global_position + Vector3(0.5, 0, 0)).problem() != "", "but not bare ground")
	var lit := 0
	const THROWS := 60
	for i in THROWS:
		await cast.spell.loose(cast, cast.spell.landing(cast), true)
		if battle.fires.blazes().is_empty():
			continue
		lit += 1
		check(battle.fires.blazes()[0].alight.size() == 1, "only one part catches")
		battle.fires.put_out(PackedInt32Array(battle.fires.blazes()[0].alight.keys()))
		battle.fires.wet.clear()
	check(lit > THROWS * 0.15 and lit < THROWS * 0.55, "about a third of them light it: %d of %d" % [lit, THROWS])
	battle.fires.light(PackedInt32Array([battle.fires.touched(cast.spell.landing(cast))]), Unit.Team.WIZARDS)
	await burn()
	check(battle.fires.blazes()[0].alight.size() > 1, "and it spreads from there")


func test_firebolt_that_misses() -> void:
	var foe := lone_foe()
	only([battle.units[0], foe])
	var cast := await aim_at_wall("house")
	var part := part_of("house")
	await place(foe, beside(part) + away(beside(part), part) * 1.5)
	cast.target = foe
	var at: Vector3 = cast.spell.wide(cast, battle.aim.mark(cast.unit.eye(), foe) + Vector3.UP * 0.4)
	check(battle.fires.touched(at) >= 0, "one that misses goes on to the wall behind")


func test_what_firebolts_light() -> void:
	await farm()
	var made := {}
	for part: Kindling.Part in battle.fires.kindling.parts.values():
		var called := part.piece.building.called if part.piece.building else part.piece.called
		made[[called, part.piece.level, Kindling.surface_of(part.piece)]] = true
	check(["barn", 1, Elements.Surface.STRAW] in made and ["barn", 0, Elements.Surface.PLANKS] in made, "a barn has thatch over boards")
	check(["hayrick", Piece.OUTSIDE, Elements.Surface.STRAW] in made, "a hayrick is straw")
	var limed := TownHouse.new()
	limed.finish = TownHouse.Finish.PLAIN
	limed.build(battle.map)
	var wall: Piece = battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.building == limed and piece.outwards != Vector3.ZERO)[0]
	check(Kindling.surface_of(wall) == Elements.Surface.LIMEWASH, "limewash covers the timbers of a town house")
	check(Elements.FIREBOLT_LIGHTS.size() == Elements.Surface.size(), "every surface has a chance")


func test_wall_of_flame_lights_a_house() -> void:
	lone_foe()
	var part := part_of("house")
	var at := beside(part)
	battle.lingering.light_flames(battle.lingering.flame_line(at, at + away(at, part).cross(Vector3.UP) * 2.0), Abilities.ALL["wall_of_flame"])
	await burn()
	check(not battle.fires.blazes().is_empty(), "a wall of flame beside a house sets light to it")


func test_the_player_is_warned() -> void:
	var cast := Cast.new(battle, battle.units[0], "fireball", part_of("house").middle)
	check("Sets fire to the house" in cast.spell.describe(cast), "before a fireball lights a house: " + cast.spell.describe(cast))


func test_spreads_and_falls() -> void:
	await farm()
	only([battle.units[0], lone_foe()])
	battle.units[0].global_position = Vector3(0, 60, 0)
	var house := light("farmhouse")
	var told := house.turns_left()
	var before := house.alight.size()
	await burn()
	check(house.alight.size() > before * 2, "a fire spreads, from %d parts to %d" % [before, house.alight.size()])
	check(house.turns_left() == told - 1, "and the player is told how long is left")
	var building: Building = house.thing
	var took := await turns_to_fall(house) + 1
	check(took == told, "the house comes down when they were told, in %d turns and not %d" % [told, took])
	check(took >= 4 and took <= 7, "which is a while: %d" % took)
	check(house not in battle.fires.blazes(), "and that is the end of the fire")
	check(battle.map.pieces.all(func(piece: Piece) -> bool: return piece.building != building or Kindling.of(piece) == Elements.Tinder.NONE), "with nothing that burns left standing")
	var barn := light("barn")
	told = barn.turns_left()
	var quick := await turns_to_fall(barn)
	check(quick == told and quick < took - 1, "a thatched barn goes much sooner, in %d" % quick)


func test_scenery_burns() -> void:
	await farm()
	only([battle.units[0]])
	var rick := light("hayrick")
	check(rick.smoke != null and battle.lingering.in_fog(rick.middle()), "a hayrick smokes")
	var piece: Piece = rick.thing
	for i in rick.turns_left():
		await burn()
	check(not is_instance_valid(piece) or piece.is_queued_for_deletion(), "and burns away")
	for each in battle.map.pieces:
		check(each.building != null or each.called != "tree" or Kindling.of(each) == Elements.Tinder.NONE, "but living trees don't")


func test_stone_does_not_burn() -> void:
	await go_to(Hundred.create("Trial", Hundred.Kind.CASTLE))
	var burns := {}
	for part: Kindling.Part in battle.fires.kindling.parts.values():
		if part.piece.building:
			burns[part.piece.building.called] = true
	for each: String in ["keep", "gatehouse", "tower", "wall"]:
		check(each not in burns, "a castle's %s doesn't burn" % each)


func test_burns_people_beside_it() -> void:
	var foe := lone_foe("brute")
	var mage := battle.units[0]
	only([mage, foe])
	hardy(foe)
	hardy(mage)
	var blaze := light("house")
	var at := beside(part_of("house"))
	await place(foe, at)
	foe.mp = 0.0
	check(blaze.covers(foe.global_position), "beside the wall is too near")
	battle.lingering.suffer(foe)
	check(foe.hp == 1000 - Elements.FIRE_DAMAGE, "and it burns an enemy there, leaving %d" % foe.hp)
	await place(mage, at + away(at, part_of("house")) * 3.0)
	battle.lingering.suffer(mage)
	check(mage.hp == 1000, "but not somebody three metres off")
	check("is on fire" in battle.lingering.describe(foe.global_position), "the player is told")


func test_brine_lash() -> void:
	var witch := wizard("sea_witch")
	var foe := lone_foe()
	only([witch, foe])
	foe.global_position = Vector3(0, 60, 0)
	var part := part_of("house")
	var at := beside(part)
	await place(witch, at + away(at, part) * 5.0)
	check(Cast.new(battle, witch, "staff_bolt", part.middle).problem() != "", "there is nothing to aim at when nothing burns")
	await cast_at("fireball", part.middle, witch)
	var blaze := battle.fires.blazes()[0]
	for i in 2:
		await battle.fires.burn()
	var aim: Vector3 = part.middle
	for index: int in blaze.alight:
		var middle := battle.fires.kindling.parts[index].middle
		if middle.distance_to(witch.eye()) < aim.distance_to(witch.eye()):
			aim = middle
	var before := blaze.alight.size()
	var lash := Cast.new(battle, witch, "staff_bolt", aim)
	check(lash.problem() == "", "a burning house can be aimed at, with nobody there: " + lash.problem())
	check("Puts out" in lash.spell.describe(lash), "and says what it does")
	check(await battle.use_ability(witch, "staff_bolt", aim, null), "the lash is thrown")
	check(blaze.alight.size() < before and not blaze.alight.is_empty(), "it puts out a small part of a large fire, from %d to %d" % [before, blaze.alight.size()])
	var soaked := battle.fires.wet.keys()
	check(not battle.fires.ignite(PackedVector3Array([battle.fires.kindling.parts[soaked[0]].middle]), 0.1, Unit.Team.WIZARDS), "which won't catch again at once")
	var mage := battle.units.filter(func(unit: Unit) -> bool: return unit.class_id == "magus")[0] as Unit
	mage.alive = true
	await place(mage, witch.global_position + Vector3.UP * 0.2)
	check(Cast.new(battle, mage, "staff_bolt", aim).problem() != "", "nobody else's bolt does that")


## The blue light means that a fire would go out, so it isn't there without one.
func test_only_fire_is_lit_up_blue() -> void:
	var witch := wizard("sea_witch")
	var foe := lone_foe()
	only([witch, foe])
	var part := part_of("house")
	var at := beside(part)
	await place(foe, at)
	await place(witch, at + away(at, part) * 5.0)
	var lit := func(spell: String) -> bool:
		battle.overlays.clear_preview()
		var cast := Cast.new(battle, witch, spell, foe.global_position, foe if spell == "staff_bolt" else null)
		cast.spell.show(cast, false)
		return Masonry.material("dousing").get_shader_parameter("reach") > 0.0
	for spell: String in ["staff_bolt", "fog"]:
		check(not lit.call(spell), "%s at an enemy lights nothing up" % spell)
	battle.fires.ignite(PackedVector3Array([part.middle]), 0.3, Unit.Team.WIZARDS)
	for spell: String in ["staff_bolt", "fog"]:
		check(lit.call(spell), "but %s at an enemy beside a fire does" % spell)
	battle.overlays.clear_preview()


func test_storm_and_fog_put_it_out() -> void:
	for spell: String in ["raise_storm", "fog"]:
		await go_to(null)
		var foe := lone_foe()
		foe.global_position = Vector3(0, 60, 0)
		await cast_at("fireball", part_of("house").middle)
		var blaze := battle.fires.blazes()[0]
		await battle.fires.burn()
		var smoke := blaze.smoke
		if spell == "fog":
			battle.lingering.spread_fog(blaze.middle(), Abilities.ALL["fog"])
		else:
			battle.lingering.raise_storm(blaze.middle(), Abilities.ALL["raise_storm"])
		check(battle.fires.blazes().is_empty(), "%s over a house puts out the fire" % spell)
		check(smoke in battle.lingering.of(FogBank), "the smoke hangs about")
		for i in 2:
			battle.lingering.pass_turn()
		check(smoke not in battle.lingering.of(FogBank), "and then it clears")
		await cast_at("fireball", part_of("house").middle)
		check(battle.fires.blazes().is_empty(), "nothing catches while the %s lasts" % spell)


func test_gust_drives_it() -> void:
	var augur := wizard("augur")
	var foe := lone_foe()
	only([augur, foe])
	foe.global_position = Vector3(0, 60, 0)
	var part := part_of("house")
	var at := beside(part)
	var out := away(at, part)
	await place(augur, at + out * 5.0)
	var blaze := light("house")
	var before := blaze.alight.size()
	check(await battle.use_ability(augur, "gust", part.middle, null), "a gust can be aimed at a burning house")
	check(blaze.alight.size() > before, "and drives the fire on, from %d to %d" % [before, blaze.alight.size()])


func test_enemies_run_out() -> void:
	var foe := lone_foe("brute")
	var mage := battle.units[0]
	only([mage, foe])
	var house: Building = battle.map.buildings[0]
	await place(mage, house.place.origin + Vector3(0, 0, 25))
	hardy(foe)
	await place(foe, in_house(3.0, 0.0, 3.0))
	check(battle.map.building_at(foe.global_position) == house, "an enemy is indoors")
	var blaze := light("house")
	check(blaze.menaces(foe.global_position), "in a house on fire")
	foe.alert = true
	for i in 2:
		await battle.foe_turn.play()
	check(not blaze.menaces(foe.global_position), "and runs out of it")
	var wary := battle.nav.path_to(await battle.routes(foe, 60.0), in_house(3.0, 0.0, 3.0))
	check(wary.is_empty() or battle.lingering.dread_at(wary[-1]) >= FoeAi.IN_BURNING_HOUSE, "with good reason not to go back")


func test_villagers_run_out() -> void:
	setup.villagers = true
	await go_to(Hundred.create("Farm", Hundred.Kind.FARM, 11))
	for foe in battle.living(Unit.Team.FOE):
		foe.global_position += Vector3.UP * 60
	var inside := battle.commons.people.filter(func(villager: Commons.Villager) -> bool: return battle.map.building_at(villager.unit.global_position) != null)
	check(not inside.is_empty(), "somebody is at home")
	var home: Building = battle.map.building_at(inside[0].unit.global_position)
	inside = inside.filter(func(villager: Commons.Villager) -> bool: return battle.map.building_at(villager.unit.global_position) == home)
	light(home.called)
	for i in 3:
		await battle.commons.play()
	for villager: Commons.Villager in inside:
		check(villager.unit.fled or battle.map.building_at(villager.unit.global_position) != home, "%s gets out when it is on fire" % villager.unit.title)


func test_smoke_hides() -> void:
	await farm()
	only([battle.units[0]])
	var barn := light("barn")
	await battle.fires.burn()
	var smoke := barn.smoke
	var side := Vector3.RIGHT * (smoke.radius + 2.0) + Vector3.UP
	check(battle.lingering.hides(smoke.at - side + Vector3.UP * 2.0, smoke.at + side), "nobody sees through the smoke")
	await cast_at("fireball", smoke.at)
	check(smoke in battle.lingering.of(FogBank), "a fireball doesn't clear it, as it does fog")
	var early := smoke.radius
	battle.fires.put_out(PackedInt32Array(barn.alight.keys()))
	check(smoke.radius < early, "it shrinks once the fire is out")
	for i in 2:
		battle.lingering.pass_turn()
	check(battle.lingering.of(FogBank).is_empty(), "and then it is gone")


func test_smoke_chokes() -> void:
	await farm()
	var mage := battle.units[0]
	var foe := lone_foe("brute")
	only([mage, foe])
	var barn := light("barn")
	await battle.fires.burn()
	var at := barn.smoke.at
	mage.global_position = at
	mage.energy = 5.0
	RaisedSpirit.start_turn(battle, mage)
	check(is_equal_approx(mage.energy, 5.0 - Elements.SMOKE_CHOKES), "it costs energy to start a turn in smoke: %.1f are left" % mage.energy)
	mage.energy = 1.0
	RaisedSpirit.start_turn(battle, mage)
	check(is_zero_approx(mage.energy), "but never more than there is")
	check("costs 1.5 energy" in battle.lingering.describe(at), "the player is told")
	check(not battle.lingering.chokes(foe, at), "a soldier who needs no energy has none to lose")
	mage.global_position = at + Vector3.RIGHT * (barn.smoke.radius + 1.0)
	RaisedSpirit.start_turn(battle, mage)
	check(is_equal_approx(mage.energy, mage.energy_per_turn), "out of the smoke they get their breath back")
	battle.lingering.spread_fog(mage.global_position, Abilities.ALL["fog"])
	check(not battle.lingering.chokes(mage, mage.global_position), "and fog chokes nobody")


func test_scorching_is_remembered() -> void:
	var place_name := Hundred.create("Trial", Hundred.Kind.FARM)
	await go_to(place_name)
	only([battle.units[0]])
	var house := light("farmhouse")
	await burn()
	var worst := -1
	for index: int in house.alight:
		if worst < 0 or battle.fires.kindling.parts[index].piece.charred > battle.fires.kindling.parts[worst].piece.charred:
			worst = index
	var black := battle.fires.kindling.parts[worst].piece.charred
	check(black > 0.2, "fire blackens a wall: %.2f" % black)
	place_name.remember(battle.map, [])
	await go_to(place_name)
	check(battle.fires.blazes().is_empty(), "it has gone out by the next battle")
	check(is_equal_approx(battle.fires.kindling.parts[worst].piece.charred, black), "but the wall is still black")

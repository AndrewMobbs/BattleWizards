extends BattleTest
## The people who live where a battle is fought.


func _open_battle() -> void:
	setup.villagers = true
	await super()


func _farm(seed := 11) -> Hundred:
	var farm := Hundred.create("Farm", Hundred.Kind.FARM, seed)
	return farm


func _villagers() -> Array[Unit]:
	return battle.living(Unit.Team.COMMONS)


## A farm with one villager in the open, and one wizard and one enemy.
func _bystander() -> Unit:
	await go_to(_farm())
	lone_foe()
	alone(battle.units[0])
	return _villagers()[0]


## Open ground for a few people in a row, with nothing between them.
func _row(gaps: Array[float]) -> Array[Vector3]:
	var ground := await bare_ground()
	var places: Array[Vector3] = []
	for gap in gaps:
		places.append(ground + Vector3(gap, 0, 0))
	return places


func test_people_live_where_they_would() -> void:
	var most := 0
	for land: String in ["lowland", "forest", "coast", "moor", "waste", "mountain"]:
		var place := _farm(3) if land in ["lowland", "forest"] else Hundred.outland("Village", land, 3)
		place.style = land if land == "forest" else "lowland"
		var map := place.make_map()
		tree.root.add_child(map)
		map.build()
		var people := place.households(map)
		var again := place.households(map)
		check(people.size() >= 2 and people.size() <= 12, "a family or a few in the %s: %d" % [land, people.size()])
		check(people.map(func(person: Households.Person) -> int: return person.luck) == again.map(func(person: Households.Person) -> int: return person.luck), "and always the same ones")
		most = maxi(most, people.size())
		place.mourned.append(people[0].number)
		check(place.households(map).size() == people.size() - 1, "less any who were killed")
		map.free()
	var town := Hundred.create("Market Averel", Hundred.Kind.TOWN)
	await go_to(town)
	check(_villagers().size() > most, "and more in a town: %d" % _villagers().size())
	for kind: String in ["man", "woman", "child"]:
		check(_villagers().any(func(unit: Unit) -> bool: return unit.class_id == kind), "there is a %s" % kind)
	for unit in _villagers():
		check(battle.nav.node_at(unit.global_position) >= 0, "%s stands on solid ground" % unit.title)
	await go_to(Hundred.create("Wild", Hundred.Kind.WILD, 5))
	check(_villagers().is_empty(), "nobody lives in the wild")


func test_no_two_look_alike() -> void:
	await go_to(Hundred.create("Market Averel", Hundred.Kind.TOWN))
	var looks := {}
	var materials := {}
	for unit in _villagers():
		var figure := unit.figure as Commoner
		looks["%s %s %s %.2f" % [unit.class_id, figure.body.get_instance_shader_parameter("cloth"), figure.body.get_instance_shader_parameter("hair"), figure.tall]] = true
		materials[figure.body.material_override] = true
	check(looks.size() == _villagers().size(), "every one of them is different")
	check(materials.size() <= 3, "but there is one material for each model")


func test_nobody_attacks_villagers() -> void:
	var villager: Unit = await _bystander()
	var spots := await _row([0.0, 4.0] as Array[float])
	await place(battle.units[0], spots[0])
	await place(villager, spots[1])
	battle.watch.look()
	check(villager.spotted, "a villager in the open is seen")
	var mage := battle.units[0]
	check("no part" in Cast.new(battle, mage, "firebolt", spots[1], villager).problem(), "a wizard can't aim at one")
	check("only bystanders" in Cast.new(battle, mage, "fireball", spots[1]).problem(), "or throw a spell where there is nobody else")
	check(battle.enemies_of(battle.living(Unit.Team.FOE)[0]).all(func(unit: Unit) -> bool: return unit.team == Unit.Team.WIZARDS), "and the enemy don't hunt them")
	check(battle.over == false, "they don't keep a battle going")


func test_birds_find_only_villagers() -> void:
	await go_to(_farm())
	var foe := lone_foe()
	var augur := wizard("augur")
	alone(augur)
	var villager := _villagers()[0]
	var spots := await _row([0.0, 8.0] as Array[float])
	await place(augur, spots[0])
	await place(villager, spots[1])
	foe.global_position = spots[0] + Vector3(0, 0, 500)
	check(await battle.use_ability(augur, "scry", spots[1], null), "the birds are sent")
	check(villager.scried and foe not in battle.watch.spotted, "they find a villager, and no enemy")
	check(battle.hud.said() == "The birds find no new enemies", "and don't say that nobody is there: %s" % battle.hud.said())


func test_player_is_warned() -> void:
	var villager: Unit = await _bystander()
	var foe := battle.living(Unit.Team.FOE)[0]
	var spots := await _row([-2.0, 5.0, 6.5] as Array[float])
	await place(battle.units[0], spots[0])
	await place(foe, spots[1])
	await place(villager, spots[2])
	battle.watch.look()
	battle.ability = "fireball"
	check("BYSTANDERS" in battle.previews.at(spots[1], foe), "a fireball beside a villager comes with a warning")
	check(battle.overlays.warnings.size() == 1, "and a mark on them")
	check(Cast.new(battle, battle.units[0], "fireball", spots[1]).problem() == "", "but it can be thrown at the enemy")
	battle.ability = "firebolt"
	check("BYSTANDERS" in battle.previews.at(spots[1], foe), "so does a bolt with one behind the target")
	await place(villager, spots[1] + Vector3(0, 0, 7))
	battle.watch.look()
	battle.previews.forget()
	check("BYSTANDERS" not in battle.previews.at(spots[1], foe), "but not with one well to the side")
	check(battle.overlays.warnings.is_empty(), "and the mark goes")
	villager.spotted = false
	villager.global_position = spots[2]
	battle.previews.forget()
	check("BYSTANDERS" not in battle.previews.at(spots[1], foe), "nor does it give away anyone the squad hasn't seen")


func test_stray_shots() -> void:
	var villager: Unit = await _bystander()
	var foe := battle.living(Unit.Team.FOE)[0]
	var spots := await _row([-2.0, 5.0, 6.2] as Array[float])
	await place(battle.units[0], spots[0])
	await place(foe, spots[1])
	await place(villager, spots[2])
	var cast := Cast.new(battle, battle.units[0], "firebolt", spots[1], foe)
	var spell := cast.spell as StrikeSpell
	check(spell._astray(cast, StrikeSpell.chest(foe) + Vector3(0, 0, 0.2)) == villager, "a near miss goes on into whoever is behind")
	check(spell._astray(cast, StrikeSpell.chest(foe) + Vector3(0, 0, 1.4)) == null, "and a wide one doesn't")
	# Nobody can be hit by a miss without a warning first.
	for i in 300:
		var off := Vector3(battle.rng.randf_range(-1, 1), battle.rng.randf_range(0.4, 1.0), battle.rng.randf_range(-1, 1))
		villager.global_position = spots[1] + Vector3(battle.rng.randf_range(-5, 5), 0, battle.rng.randf_range(-2.5, 2.5))
		if spell._astray(cast, StrikeSpell.chest(foe) + off):
			check(villager in spell.bystanders(cast), "whoever could be hit is in the warning: %s" % (villager.global_position - spots[1]))


func test_falling_house() -> void:
	var villager: Unit = await _bystander()
	var home := battle.commons.people[0].home
	var room := battle.nav.ground_below(home.place * Vector3(3, 0.4, 2.0))
	await place(villager, room)
	var above := battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.building == home and piece.global_position.y > room.y + 2.0) as Array[Piece]
	var crushed := battle.harm.beneath(above)
	check(crushed.get(villager, 0) > 0, "someone indoors is under the roof")
	check(crushed.get(battle.units[0], 0) == 0, "and someone out of doors isn't")
	check(battle.map.would_fall(room + Vector3.UP * 3.0, 3.0, 9999).size() > 0 and above.all(func(piece: Piece) -> bool: return piece in battle.map.pieces), "asking what would fall harms nothing")
	var health := villager.hp
	battle.harm.culprit = Unit.Team.FOE
	battle.map.fell(above)
	await battle.harm.bring_down(above, room, 3.0)
	check(villager.hp < health, "and it hurts them when it falls")
	battle.harm.hurt(villager, 500)
	check(battle.commons.deaths == {Unit.Team.FOE: 1}, "whoever brought it down is to blame")
	check("killed by the enemy" in battle.commons.report(), "and the news says so")


func test_whole_house_falls() -> void:
	var villager: Unit = await _bystander()
	var home := battle.commons.people[0].home
	await place(villager, battle.nav.ground_below(home.place * Vector3(3, 0.4, 2.0)))
	battle.commons.people[0].hidden = true
	var all := battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.building == home) as Array[Piece]
	battle.map.fell(all)
	# This takes more than one frame, and the pieces are gone before the end.
	await battle.harm.bring_down(all, home.place.origin, 6.0)
	check(not battle.commons.people[0].hidden, "nobody goes on hiding in it")
	check(battle.map.pieces.all(func(piece: Piece) -> bool: return piece.building != home), "and nothing is left of it")


func test_villagers_take_shelter() -> void:
	await go_to(_farm())
	for foe in battle.living(Unit.Team.FOE):
		foe.alive = false
	var outside := battle.commons.people.filter(func(villager: Commons.Villager) -> bool: return battle.map.building_at(villager.unit.global_position) == null)
	check(not outside.is_empty(), "somebody is out of doors")
	await battle.commons.play()
	check(outside.all(func(villager: Commons.Villager) -> bool: return not villager.roused), "nobody runs until there is something to run from")
	battle.commons.hear(outside[0].unit.global_position, Senses.FIGHT_NOISE)
	check(outside[0].roused and outside[0].unit.figure._resting == "cower", "at a fight close by they drop where they are")
	for i in 5:
		await battle.commons.play()
	for villager: Commons.Villager in battle.commons.people:
		if villager.roused:
			check(villager.hidden and battle.map.building_at(villager.unit.global_position) == villager.home, "then they run home and hide")
	# Their home is no refuge once it starts to come down.
	battle.commons._broken[outside[0].home] = true
	outside[0].hidden = false
	for i in 6:
		await battle.commons.play()
	check(outside[0].unit.fled, "and they leave if that is broken")


func test_killing_villagers_is_not_a_deed() -> void:
	var villager: Unit = await _bystander()
	var mage := battle.units[0]
	battle.harm.strike(mage, villager, 500)
	check(mage.kills == 0 and mage.deeds == 0.0, "there is no credit in it")
	check(battle.commons.deaths == {Unit.Team.WIZARDS: 1} and not battle.over, "but it is counted")
	battle.leave_marks()
	check(battle.commons.people[0].number in battle.setup.hundred.mourned, "and the place remembers them")

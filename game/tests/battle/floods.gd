extends BattleTest
## The Sea Witch's flood, which raises a river, pond or moat for two turns.


func is_scripted() -> bool:
	return true


## Hundreds with a river that isn't frozen, except for castles.
func _watered() -> Array:
	return Realm.create(3).hundreds.filter(func(hundred: Hundred) -> bool: return "river" in hundred.lie and hundred.kind != Hundred.Kind.CASTLE)


## Goes to a place where the squad has a ford in a deep river. Returns the ford.
func _go_to_a_ford() -> Vector3:
	for hundred: Hundred in _watered():
		var map := hundred.make_map()
		map.lay_ground()
		var found: bool = hundred.kind != Hundred.Kind.TOWN and not map.river.frozen and map.river.deep and not map.river.fords.is_empty() and map.river.bridges.is_empty() and map.water != "sea"
		map.free()
		if found:
			await go_to(hundred)
			return _on_ground(battle.map.river.fords[0])
	check(false, "there is a ford somewhere")
	return Vector3.ZERO


func _on_ground(p: Vector2) -> Vector3:
	return battle.nav.ground_below(Vector3(p.x, 8, p.y))


func _flood_at(at: Vector3) -> Flood:
	await cast_at("flood", at, wizard("sea_witch"))
	return battle.lingering.of(Flood)[-1]


## Low land beside the river that the flood covers, as far from the water as there is.
func _flooded_land(flood: Flood) -> Vector3:
	var river := battle.map.river
	var best := Vector3.INF
	for corner in flood.waters.land:
		var p := Inundation.corner_point(battle.map, corner)
		if flood.waters.way_out(p) < Inundation.SLACK and battle.nav.node_at(p) >= 0 and (best == Vector3.INF or river.out(Vector2(p.x, p.z)) > river.out(Vector2(best.x, best.z))):
			best = p
	return best


func test_a_flood_rises_and_leaves_marsh() -> void:
	var ford := await _go_to_a_ford()
	lone_foe()
	var witch := wizard("sea_witch")
	alone(witch)
	check(battle.nav.node_at(ford) >= 0 and battle.nav.drag_at(ford) == Elements.WADE_COST, "a ford can be waded")
	var flood := await _flood_at(ford)
	check(battle.nav.node_at(ford) < 0 and battle.lingering.is_drowned(ford), "until a flood makes it too deep")
	var bank := _flooded_land(flood)
	check(bank != Vector3.INF and battle.nav.drag_at(bank) == Elements.WADE_COST, "the low bank is shallow water")
	check(flood.waters.land.keys().all(func(corner: Vector2i) -> bool: return not flood.waters.is_too_deep(corner)), "and no land is too deep to stand on")
	check("Flood: 2 turns left" in battle.lingering.describe(bank), "the player is told how long it lasts")
	var expected := flood.marshes()
	check(battle.lingering.made_swamps().size() == expected.size() and expected.size() > 0, "a battle that ends now leaves the marsh")
	await battle.lingering.pass_turn()
	check(battle.lingering.of(Flood).size() == 1, "it is still there in the next turn")
	await battle.lingering.pass_turn()
	check(battle.lingering.of(Flood).is_empty(), "and gone after two")
	check(battle.nav.node_at(ford) >= 0 and battle.nav.drag_at(ford) == Elements.WADE_COST and battle.nav.sunk.is_empty(), "so the ford is a ford again")
	var made: Array = battle.lingering.of(Swamp).filter(func(swamp: Swamp) -> bool: return not swamp.natural)
	check(made.size() == expected.size() and made.size() <= Inundation.MOST_MARSHES, "it leaves %d marshes" % made.size())
	for marsh: Swamp in made:
		check(battle.nav.is_mired(battle.nav.ground_below(marsh.at + Vector3.UP * 3)), "which slow people as a swamp does")
		check(battle.map.river.out(Vector2(marsh.at.x, marsh.at.z)) > 0.0, "and are on land")


func test_a_flood_carries_people_off() -> void:
	var ford := await _go_to_a_ford()
	var foe := lone_foe()
	var witch := wizard("sea_witch")
	alone(witch)
	witch.look = "fishwife"
	await place(foe, ford)
	var cast := Cast.new(battle, witch, "flood", ford)
	foe.spotted = true
	check(foe.title in cast.spell.describe(cast), "the player is told who it will carry off")
	await _flood_at(ford)
	check(foe.alive and foe.hp == foe.max_hp and foe.stuck, "it does him no harm, but he has to climb out")
	check(battle.nav.node_at(foe.global_position) >= 0 and flat_gap(foe.global_position, ford) < 10.0, "onto the bank")
	check((await battle.routes(foe, 8.0)).cost.size() > 60, "where he has room to walk")
	foe.start_turn()
	check(foe.mp == foe.max_mp * Elements.STUCK, "and he has half of his next move")


func test_a_flood_never_slows_a_selkie() -> void:
	var ford := await _go_to_a_ford()
	lone_foe()
	var selkie := wizard("sea_witch")
	alone(selkie)
	selkie.look = "selkie"
	await place(selkie, ford)
	await _flood_at(ford)
	check(not selkie.stuck and battle.nav.node_at(selkie.global_position) >= 0, "she comes ashore, and isn't slowed by it")


func test_a_flood_where_the_banks_are_low() -> void:
	var witch := wizard("sea_witch")
	check(Cast.new(battle, witch, "flood", clearing(3.0)).problem() != "", "there is nothing to raise on dry land")
	var flooded := 0
	var tried := 0
	for hundred: Hundred in _watered():
		var map := hundred.make_map()
		map.lay_ground()
		var at := map.river.middle(0.0)
		var middle := Inundation.water_near(map, Vector3(at.x, 0, at.y))
		check((middle == Vector3.INF) == map.river.frozen or map is CountryMap and map.how_far_inland(Vector3(at.x, 0, at.y)) < 4.0, "only a frozen river can't rise: %s" % hundred.title)
		if middle != Vector3.INF:
			tried += 1
			var waters := Inundation.new(map, middle, Abilities.ALL["flood"]["radius"])
			flooded += int(waters.land.size() > 40)
			for corner in waters.land:
				var p := Inundation.corner_point(map, corner)
				check(map.distance_to_house(p) > 0.3, "no house in %s is flooded" % hundred.title)
		map.free()
	check(flooded > tried * 0.7, "most rivers can come over their banks: %d of %d" % [flooded, tried])


func test_a_bridge_stands_above_a_flood() -> void:
	var called := func(hundred: Hundred) -> bool: return hundred.title == "Millbridge"
	await go_to(_watered().filter(called)[0])
	lone_foe()
	var bridge: Vector2 = battle.map.river.bridges[0]["at"]
	var deck := _on_ground(bridge)
	await place(wizard("magus"), deck)
	await _flood_at(deck)
	check(battle.lingering.of(Flood).size() == 1 and battle.nav.node_at(deck) >= 0 and battle.nav.drag_at(deck) == 1.0, "a bridge is still dry")
	check(flat_gap(wizard("magus").global_position, deck) < 0.1, "and nobody is carried off it")


func test_enemies_cope_with_a_flood() -> void:
	var ford := await _go_to_a_ford()
	var foe := lone_foe()
	foe.alert = true
	await place(foe, ford)
	await _flood_at(ford)
	await battle.end_turn()
	check(battle.player_turn and not battle.busy and battle.turn == 2, "their turn ends")
	await battle.end_turn()
	check(battle.lingering.of(Flood).is_empty() and not battle.busy, "and the flood goes with the turn after")


func test_the_widow_floods_a_ford() -> void:
	var ford := await _go_to_a_ford()
	battle.setup.hundred.coastal = false
	for i in 6:
		battle.units[i].look = "mercenary"
		await place(battle.units[i], ford + Vector3(battle.map.river.across.x, 0, battle.map.river.across.y) * (i - 2.5) * 0.9)
	await place(lone_foe(), ford + Vector3(12, 0, 12))
	var who: Chosen = Chosen.every().filter(func(each: Chosen) -> bool: return each.title == "The Widow Carrow")[0]
	var away := ford - Vector3(battle.map.river.across.x, 0, battle.map.river.across.y) * (battle.map.river.half + 8.0)
	var widow := battle.spawner.spawn(who.class_id, Unit.Team.FOE, away, true, who.look, who)
	widow.alert = true
	widow.spotted = true
	widow.start_turn()
	# Fog over so many is worth more to her.
	widow.cooldowns["fog"] = 3
	battle.watch.look()
	var spell := FoeAi.spell(battle, widow)
	check("flood" in widow.abilities, "the Widow knows it")
	check(spell != null and spell.id == "flood", "and casts it on a squad that is crossing")

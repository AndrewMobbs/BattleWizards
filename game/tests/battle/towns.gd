extends BattleTest
## The towns that are laid out from a seed.

const OUTWARDS: Array[Vector3] = [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]
## The furthest anyone should have to walk to the market, for each metre as the
## crow flies.
const DETOUR := 1.45


func test_every_town_can_be_walked() -> void:
	for town: String in MarketTown.TOWNS:
		for seed in 2:
			await go_to(Hundred.create(town, Hundred.Kind.TOWN, seed))
			_check_walks("%s %d" % [town, seed])


func _check_walks(where: String) -> void:
	var map := battle.map as MarketTown
	var nav := battle.nav
	var start := nav.ground_below(map.squad_start()[1] + Vector3.UP)
	var reach := nav.flood(start, 500.0, [] as Array[Vector3])
	for building in map.buildings:
		for door in building.doors:
			for side: float in [1.1, -1.1]:
				var step := building._section(door.x, door.y, 0.6).origin + building.place.basis * OUTWARDS[door.x] * side
				check(reach.cost.has(nav._nearest_node(nav.ground_below(step))), "%s: door %s of the %s can be walked through" % [where, door, building.called])
		if building.floors:
			for level in range(1, building.storeys):
				var upstairs := building.place * Vector3(building.size().x - 1, level * Building.STOREY + 0.1, 1)
				check(reach.cost.has(nav.node_at(nav.ground_below(upstairs))), "%s: floor %d of the %s can be reached" % [where, level, building.called])
	# Every street leads to the market, and the straightest is no maze.
	for street in map.plan.streets:
		for p in street.path:
			if maxf(absf(p.x), absf(p.y)) < map.half_size - 3.0:
				check(reach.cost.has(nav._nearest_node(map._ground_at(p))), "%s: the street at %s is open" % [where, p])
	var way := INF
	for i in 16:
		var beside := map.heart() + Vector3(2.5, 0, 0).rotated(Vector3.UP, i * TAU / 16)
		way = minf(way, reach.cost.get(nav._nearest_node(nav.ground_below(beside)), INF))
	check(way < start.distance_to(map.heart()) * DETOUR, "%s: %.0f m to a market %.0f m away" % [where, way, start.distance_to(map.heart())])
	# Nobody is shut in a yard with no way out.
	var open := 0
	var cut_off := 0
	for column in nav.count * nav.count:
		for layer in nav._columns[column].size():
			var id := column * NavField.LAYERS + layer
			var p := nav.position_of(id)
			if map.building_at(p) == null and map.is_post(p) and absf(p.y - map.ground_height(p)) < 0.5:
				open += 1
				cut_off += int(not reach.cost.has(id))
	check(cut_off < open * 0.015, "%s: %d of %d places out of doors are cut off" % [where, cut_off, open])


func test_towns_differ() -> void:
	var plans := {}
	for town: String in MarketTown.TOWNS:
		for seed in 2:
			var map := MarketTown.new(town, seed)
			map.lay_ground()
			var again := MarketTown.new(town, seed)
			again.lay_ground()
			var places := _places(map)
			check(places == _places(again) and map.heights == again.heights, "%s is the same on every visit" % town)
			check(places not in plans, "and unlike any other")
			plans[places] = true
			check(map.buildings.filter(func(b: Building) -> bool: return b.called == "church").size() == 1, "it has a church")
			check(map.buildings[map.main_building].called == "inn", "and an inn")
			map.free()
			again.free()


func _places(map: BattleMap) -> Array:
	return map.buildings.map(func(b: Building) -> Array: return [b.called, b.place])


func test_beast_markets() -> void:
	await go_to(Hundred.create("Thornwick", Hundred.Kind.TOWN, 3))
	var map := battle.map as MarketTown
	check(map.pens.size() >= 2 and map.animals.size() >= 4, "Thornwick sells beasts: %d in %d pens" % [map.animals.size(), map.pens.size()])
	for animal in map.animals:
		check(not map.is_post(animal.global_position), "the %s is in a pen" % animal.kind)
	for unit in battle.units:
		check(map.is_post(unit.global_position), "but %s isn't" % unit.title)
	check(map.gathering_places().size() == 2, "people meet there as well as in the market place")
	await go_to(Hundred.create("Oldminster", Hundred.Kind.TOWN, 3))
	check(battle.map.animals.is_empty(), "Oldminster is too grand for that")


func test_damage_to_old_towns() -> void:
	for town: String in ["Thornwick", Hundred.OLD_TOWN]:
		var place := Hundred.create(town, Hundred.Kind.TOWN, 3)
		place.ruined = {5: 1.0}
		check(SavedGame.unpack_hundred(SavedGame.pack_hundred(place)).ruined == {5: 1.0}, "%s keeps its damage" % town)
		var old := SavedGame.pack(place)
		old["layout"] = 2
		check(SavedGame.unpack_hundred(old).ruined.is_empty() == (town != Hundred.OLD_TOWN), "unless it has been laid out anew since")

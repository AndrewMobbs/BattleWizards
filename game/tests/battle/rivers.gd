extends BattleTest
## The rivers, lakes and roads of the county map, on the battlefields of the
## hundreds that they run through.


func is_scripted() -> bool:
	return true


## Every hundred that has them, except for castles.
func watered() -> Array:
	return Realm.create(3).hundreds.filter(func(hundred: Hundred) -> bool: return "river" in hundred.lie and hundred.kind != Hundred.Kind.CASTLE)


func the_one(called: String) -> Hundred:
	return Realm.create(3).hundreds.filter(func(hundred: Hundred) -> bool: return hundred.title == called)[0]


## Its map as far as where everything goes, which is quick.
func planned(hundred: Hundred) -> BattleMap:
	var map := hundred.make_map()
	map._plan_buildings()
	return map


func is_wet(river: Watercourse, p: Vector3, room := 0.0) -> bool:
	return river.out(Vector2(p.x, p.z)) < room


func test_every_river_is_on_its_battlefield() -> void:
	for hundred: Hundred in watered():
		var map := planned(hundred)
		var river: Watercourse = map.get("river")
		check(river != null, "%s has its river" % hundred.title)
		var way: Vector2 = hundred.lie["river"]["flow"]
		check(river.flow.dot(way) > 0.6 or hundred.coastal, "it runs the right way in %s" % hundred.title)
		check(river.frozen or river.bridges or river.fords, "%s has a way over" % hundred.title)
		for bridge in river.bridges:
			check(_leans(river, bridge) < 0.1, "the bridge in %s goes straight over" % hundred.title)
		check(not map.squad_start().any(func(p: Vector3) -> bool: return is_wet(river, p, 1.0)), "the squad starts on dry land in %s" % hundred.title)
		for building in map.buildings:
			var size := building.size()
			for corner: Vector3 in [Vector3.ZERO, Vector3(size.x, 0, 0), Vector3(0, 0, size.y), Vector3(size.x, 0, size.y)]:
				check(not is_wet(river, building.place * corner, 0.5), "the %s of %s stands clear of the river" % [building.called, hundred.title])
		map.free()


## How far a bridge is from square to the river there, in radians.
func _leans(river: Watercourse, bridge: Dictionary) -> float:
	var along: float = bridge["at"].dot(river.flow)
	var runs := river.middle(along - 0.5).direction_to(river.middle(along + 0.5))
	return absf(PI / 2 - absf(runs.angle_to(bridge["way"])))


## Places like those of the county map, but each from a few seeds.
func _many_watered() -> Array[BattleMap]:
	var maps: Array[BattleMap] = []
	for hundred: Hundred in watered():
		for i in 5:
			hundred.seed += i
			maps.append(planned(hundred))
	return maps


func test_ponds_keep_away_from_rivers() -> void:
	var ponds := 0
	for map in _many_watered():
		var river: Watercourse = map.get("river")
		if map.get("_pool_size"):
			ponds += 1
			var least := INF
			for tenth in range(-320, 321):
				var p := river.middle(tenth / 10.0)
				least = minf(least, map.how_far_inland(Vector3(p.x, 0, p.y)))
			check(least < -river.half or least - river.half > 10.0, "the river runs through the pond or well clear of it, not %.1f m away" % (least - river.half))
			check(least > 0.0 or river.frozen == (map.water == "ice"), "no pool is frozen where an open river runs through it")
		map.free()
	check(ponds > 5, "there are ponds to look at: %d" % ponds)


func test_few_places_have_a_bridge_and_a_ford() -> void:
	var deep := 0
	var forded := 0
	var both := 0
	for map in _many_watered():
		var river: Watercourse = map.get("river")
		if river.deep and not river.frozen:
			deep += 1
			forded += int(not river.fords.is_empty())
			both += int(not river.fords.is_empty() and not river.bridges.is_empty())
			check(river.fords.is_empty() or not river.bridges.any(func(bridge: Dictionary) -> bool: return bridge["wide"] > Watercourse.FOOTBRIDGE), "nobody needs a ford beside a bridge that carts can use")
		map.free()
	check(both > 0 and both < deep * 0.12, "a bridge beside a ford is rare: %d of %d" % [both, deep])
	check(forded > deep * 0.12, "but there are fords: %d of %d" % [forded, deep])


## Whether everyone out of doors can walk to each other and to the far bank.
func check_crossing(where: String) -> void:
	var river: Watercourse = battle.map.get("river")
	var start := battle.units[0]
	var reach := battle.nav.flood(start.global_position, 400.0, [] as Array[Vector3])
	var cut_off := battle.units.filter(func(unit: Unit) -> bool: return unit != start and battle.map.building_at(unit.global_position) == null and battle.nav.path_to(reach, unit.global_position).is_empty())
	check(cut_off.is_empty(), "nobody is cut off %s: %s" % [where, cut_off.map(func(unit: Unit) -> String: return "%s at %s" % [unit.title, unit.global_position])])
	var over := 0
	for along in range(-20, 21, 5):
		var p := river.middle(along) + river.across * (river.half + 1.8)
		var ground := battle.nav.ground_below(Vector3(p.x, 8, p.y))
		over += int(ground != Vector3.INF and not battle.nav.path_to(reach, ground).is_empty())
	check(over >= 3, "the far bank can be reached %s: %d" % [where, over])


func test_rivers_can_be_crossed() -> void:
	for called: String in ["Millbridge", "Reedham St Loy", "Porthwen", "Saltry", "Hvitfell"]:
		await go_to(the_one(called))
		check_crossing("in %s" % called)
		var river: Watercourse = battle.map.get("river")
		var spans := battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.called == "bridge")
		check(spans.size() >= river.bridges.size() * 2, "the bridges of %s are built" % called)
		if spans.is_empty():
			continue
		var at: Vector2 = river.bridges[0]["at"]
		check(battle.nav.ground_below(Vector3(at.x, 8, at.y)).y > river.level + 0.5, "the bridge in %s stands above the water" % called)
		check(river.frozen or not river.deep or battle.map.is_deep(Vector3(at.x, 0, at.y)), "which is deep there")
		# Out of the way, or they would fall in.
		for unit in battle.units:
			if is_wet(river, unit.global_position, 2.0):
				await place(unit, battle.units[0].global_position + Vector3(0, 0, 2))
		# One gap is as bad as none being left, since nobody can jump it.
		battle.map.remove([spans[spans.size() / 2]] as Array[Piece])
		await battle.harm.ground_changed(Vector3(at.x, 0, at.y), 40.0)
		check_crossing("in %s with a gap in the bridge" % called)
		spans.remove_at(spans.size() / 2)
		battle.map.remove(spans)
		await battle.harm.ground_changed(Vector3(at.x, 0, at.y), 40.0)
		check_crossing("in %s without a bridge" % called)


## A hundred whose river has to be waded: a stream, or a ford in a deep one.
func _to_wade(deep: bool) -> Hundred:
	for hundred: Hundred in watered():
		for i in 5:
			hundred.seed += i
			var map := hundred.make_map()
			map.lay_ground()
			var found: bool = not map.river.frozen and map.river.deep == deep and (not deep or not map.river.fords.is_empty())
			map.free()
			if found:
				return hundred
	return null


func test_wading_takes_twice_the_movement() -> void:
	for deep: bool in [false, true]:
		var what := "a ford" if deep else "a stream"
		await go_to(_to_wade(deep))
		var river := battle.map.river
		var at: Vector2 = river.fords[0] if deep else river.middle(0.0)
		for along in range(-20, 21):
			var here := river.middle(along)
			if not deep and river.bridges.all(func(bridge: Dictionary) -> bool: return here.distance_to(bridge["at"]) > 6.0):
				at = here
		var wet := battle.nav.ground_below(Vector3(at.x, 8, at.y))
		check(battle.nav.drag_at(wet) == Elements.WADE_COST and not battle.nav.is_mired(wet), "%s is slow, but no swamp" % what)
		check(battle.nav.drag_at(wet, true) == 1.0, "though not for a selkie")
		var dry := at + river.across * (river.half + 3.0)
		check(battle.nav.drag_at(battle.nav.ground_below(Vector3(dry.x, 8, dry.y))) == 1.0, "nor is the bank beside %s" % what)
		var next := wet + Vector3(river.flow.x, 0, river.flow.y) * 0.5
		check(is_equal_approx(battle.nav.effort(wet, next), 1.0) and is_equal_approx(battle.nav.effort(wet, next, true), 0.5), "half a metre of %s costs one" % what)
		battle.selected.look = "mercenary"
		check("2 times" in battle.lingering.describe(wet), "the player is told so")
		var by := battle.nav.position_of(battle.nav.nearest_node(wet))
		for swims: bool in [false, true]:
			var reach := battle.nav.flood(by, 30.0, [] as Array[Vector3], {}, INF, true, swims)
			var over := battle.nav.nearest_node(battle.nav.ground_below(Vector3(dry.x, 8, dry.y)))
			var gap := by.distance_to(battle.nav.position_of(over))
			var extra: float = reach.cost.get(over, INF) - gap
			check(extra < 1.0 if swims else extra > river.half * 0.6 and extra < river.half * 1.6, "wading out of %s costs %.1f m more than the %.1f m it is" % [what, extra, gap])


func test_bridges_and_ice_are_not_slow() -> void:
	await go_to(the_one("Millbridge"))
	var at: Vector2 = battle.map.river.bridges[0]["at"]
	var deck := battle.nav.ground_below(Vector3(at.x, 8, at.y))
	check(battle.nav.node_at(deck) >= 0 and battle.nav.drag_at(deck) == 1.0, "a bridge is dry")
	await go_to(the_one("Hvitfell"))
	check(battle.map.river.frozen and not battle.nav.slow.values().has(Elements.WADE_COST), "nobody wades through ice")


func test_roads_lead_out() -> void:
	for called: String in ["Millbridge", "Barrowdene", "Kaldvik", "Nant Gwyllt"]:
		var map := planned(the_one(called))
		check(not map.roads.is_empty(), "%s has a road" % called)
		for road: PackedVector2Array in map.roads:
			check(maxf(absf(road[-1].x), absf(road[-1].y)) >= map.half_size - 0.6, "it reaches the edge of %s" % called)
			check(Array(road).all(func(p: Vector2) -> bool: return map.distance_to_house(Vector3(p.x, 0, p.y)) > 0.5), "and goes round the houses")
			var crossed := Array(road).filter(func(p: Vector2) -> bool: return map.river.out(p) < -0.5 and maxf(absf(p.x), absf(p.y)) < map.half_size - 3.0)
			check(crossed.all(func(p: Vector2) -> bool: return map.river._from_bridge(p) < 1.0), "with a bridge where it meets the river")
		map.free()


func test_marshes_are_boggy() -> void:
	for called: String in ["Blackwater Moss", "Withy Moss", "Reedham St Loy", "Eelbridge"]:
		var map := the_one(called).make_map()
		tree.root.add_child(map)
		map.build()
		check(map.bogs.size() >= 3, "%s has %d bogs" % [called, map.bogs.size()])
		map.free()


func test_marsh_lies_on_low_banks_of_slow_rivers() -> void:
	var slow := 0
	var marshy := 0
	for hundred: Hundred in watered():
		var map := hundred.make_map()
		map.lay_ground()
		var river := map.river
		if hundred.kind != Hundred.Kind.TOWN and not map.snowfall and hundred.lie["river"]["fall"] <= RiverMarsh.SLOW:
			slow += 1
			marshy += int(not river.marshes.is_empty())
		elif hundred.kind == Hundred.Kind.TOWN or map.snowfall or hundred.lie["river"]["fall"] > RiverMarsh.BRISK:
			check(river.marshes.is_empty(), "%s has no marsh, because of its quays, frost or steep river" % hundred.title)
		for marsh in river.marshes:
			var bog := marsh.as_bog(river)
			for end: float in [-1.0, 0.0, 1.0]:
				var p: Vector3 = bog["at"] + bog["along"] * end
				var height := map.surface_height(p) - river.level
				check(height > 0.0 and height < 0.4, "the marsh in %s lies just above the water: %.2f m" % [hundred.title, height])
				check(map.is_soft(p) and not map.is_post(p), "it is soft, and nobody waits in it")
				check(river.from_crossing(Vector2(p.x, p.z)) > 1.0 and map.metres_from_track(p) > 1.0 and map.distance_to_house(p) > 1.0, "nor is it in anybody's way")
				var behind := river.bank(marsh.along + end * RiverMarsh.REACH, marsh.side, marsh.wide + Watercourse.BANK)
				check(map.surface_height(Vector3(behind.x, 0, behind.y)) - river.level < RiverMarsh.LOW + 0.4, "and no high bank stands behind it in %s" % hundred.title)
		map.free()
	check(marshy == slow and slow > 10, "slow rivers have marshy banks: %d of %d" % [marshy, slow])


func test_river_marsh_is_a_bog() -> void:
	await go_to(the_one("Long Ditton Moor"))
	var marshes := battle.map.river.marshes
	var strips := battle.lingering.of(Swamp).filter(func(swamp: Swamp) -> bool: return swamp.along != Vector3.ZERO)
	check(strips.size() == marshes.size() and strips.size() > 1, "each stretch of marsh is a swamp")
	for strip: Swamp in strips:
		for end: float in [-0.9, 0.0, 0.9]:
			var there := battle.nav.ground_below(strip.at + strip.along * end + Vector3.UP * 4.0)
			check(strip.natural and battle.nav.is_mired(there), "that slows people down from one end to the other")
	check_crossing("beside the marsh")
	var first: Swamp = strips[0]
	battle.lingering.heat(PackedVector3Array([first.at]), 0.5)
	check(first not in battle.lingering.of(Swamp) and battle.lingering.of(Swamp).size() >= strips.size() - 2, "fire dries the part that it meets, and not the whole bank")


func test_damage_from_before_the_rivers() -> void:
	var realm := Realm.create(3)
	for hundred: Hundred in realm.hundreds:
		hundred.ruined = {2: 0.0}
	var places := Realm.create(3).hundreds
	for i in realm.hundreds.size():
		var packed: Dictionary = SavedGame.pack(realm.hundreds[i])
		packed["layout"] = 4
		var back := SavedGame.unpack_hundred(packed, places[i].coastal, places[i].lie)
		var is_new: bool = "river" in back.lie and back.kind != Hundred.Kind.CASTLE
		check(back.ruined.is_empty() or not is_new, "%s forgets its old ruins, which have moved" % back.title)
		check(not back.ruined.is_empty() or not back.lie.is_empty() and back.kind != Hundred.Kind.CASTLE, "but %s keeps them, because nothing has" % back.title)


## Or a pool hides the rings round people who stand in it, seen from some sides.
func test_marks_are_drawn_over_water() -> void:
	battle.overlays.mark(battle.units[0], Overlays.ENEMY_COLOUR)
	for kind in Masonry.WATERS:
		check(Masonry.material(kind).render_priority < battle.overlays.marks[0].material_override.render_priority, "a mark is drawn after %s" % kind)

extends CampaignTest
## The coast, rivers, lakes and roads of the county map.

## How far a river may climb on the rough shape of the hills, which has none of
## the valleys that it cut for itself. The mountains are over 900 high.
const A_LITTLE := 25.0


func test_rivers_run_downhill() -> void:
	for river in Waters.RIVERS.size():
		var name: String = Waters.RIVERS[river]["name"]
		var course := Waters.courses[river]
		var lowest := INF
		var climb := 0.0
		for p in course:
			var height := Waters.height_at(p)
			lowest = minf(lowest, height)
			climb = maxf(climb, height - lowest)
		check(climb < A_LITTLE, "%s climbs %.0f" % [name, climb])
		check(Waters.height_at(course[0]) > Waters.height_at(course[-1]) + 100.0, "%s rises in high ground" % name)
		check(Array(course.slice(0, -1)).all(func(p: Vector2) -> bool: return Geometry2D.is_point_in_polygon(p, Atlas.coast)), "%s stays on land" % name)
		if "into" in Waters.RIVERS[river]:
			var other := Waters.courses[Waters.named(Waters.RIVERS[river]["into"])]
			check(Array(other).any(func(p: Vector2) -> bool: return p.distance_to(course[-1]) < Waters.STEP * 1.5), "%s joins another" % name)
		else:
			var shore := range(Atlas.coast.size()).map(func(i: int) -> float: return Geometry2D.get_closest_point_to_segment(course[-1], Atlas.coast[i], Atlas.coast[(i + 1) % Atlas.coast.size()]).distance_to(course[-1]))
			check(shore.min() < 0.5, "%s reaches the sea" % name)


## Two rivers that crossed would have to run through each other's hills.
func test_rivers_never_cross() -> void:
	for a in Waters.courses.size():
		for b in a:
			var crossings := 0
			for i in range(1, Waters.courses[a].size()):
				for k in range(1, Waters.courses[b].size()):
					crossings += int(Geometry2D.segment_intersects_segment(Waters.courses[a][i - 1], Waters.courses[a][i], Waters.courses[b][k - 1], Waters.courses[b][k]) != null)
			var joined: bool = Waters.RIVERS[a].get("into", "") == Waters.RIVERS[b]["name"] or Waters.RIVERS[b].get("into", "") == Waters.RIVERS[a]["name"]
			# Where one joins another it can touch both of the lines that meet there.
			check(crossings <= (2 if joined else 0), "%s and %s meet %d times" % [Waters.RIVERS[a]["name"], Waters.RIVERS[b]["name"], crossings])


func test_lakes_have_a_river() -> void:
	for i in Waters.lakes.size():
		check(Waters.courses.any(func(course: PackedVector2Array) -> bool: return Array(course).any(func(p: Vector2) -> bool: return Geometry2D.is_point_in_polygon(p, Waters.lakes[i]))), "%s drains away" % Waters.LAKES[i]["name"])


func test_roads_join_every_castle_and_town() -> void:
	var reached := [Atlas.castle_of(0)]
	for at: int in reached:
		for stretch in Roads.leaving(at):
			for end: int in stretch["ends"]:
				if end not in reached:
					reached.append(end)
	for i in 72:
		if realm.hundreds[i].kind in [Hundred.Kind.CASTLE, Hundred.Kind.TOWN]:
			check(i in reached, "a road leads to %s" % Atlas.name_of(i))
	for stretch in Roads.stretches:
		var ends: Array = stretch["ends"]
		check(ends[1] in Atlas.borders[ends[0]], "%s and %s are neighbours" % ends.map(Atlas.name_of))
		check(Array(stretch["course"]).all(func(p: Vector2) -> bool: return Geometry2D.is_point_in_polygon(p, Atlas.coast)), "the road from %s to %s stays dry" % ends.map(Atlas.name_of))
		check(not Waters.lakes.any(func(lake: PackedVector2Array) -> bool: return Array(stretch["course"]).any(func(p: Vector2) -> bool: return Geometry2D.is_point_in_polygon(p, lake))), "and goes round lakes")


func test_bridges_are_where_their_names_say() -> void:
	var names := range(72).map(Atlas.name_of)
	for place: String in ["Millbridge", "Eelbridge"]:
		var at := names.find(place)
		check(Roads.bridges.any(func(bridge: Dictionary) -> bool: return Atlas.hundred_at(bridge["at"]) == at), "%s has a bridge" % place)


func test_every_scrap_of_land_is_in_a_hundred() -> void:
	var left := Atlas.area_of(Atlas.coast)
	for cell in Atlas.cells:
		left -= Atlas.area_of(cell)
	check(absf(left) < 300.0, "%.0f of the land is nobody's" % left)
	for island in Waters.islands:
		check(Geometry2D.intersect_polygons(island, Atlas.coast).is_empty() and Atlas.hundred_at(Atlas.middle_of(island)) < 0, "the islands are for the look of it")


func test_what_the_player_is_told() -> void:
	var names := range(72).map(Atlas.name_of)
	var at := names.find("Millbridge")
	check(Waters.describe(at) == "The Harrow runs through it", "a river: " + Waters.describe(at))
	check(Roads.describe(at) == "Roads lead to Kingsford and Harrow Castle. It has a bridge over the Harrow", "its roads: " + Roads.describe(at))
	check(Roads.describe(names.find("Troll's Stair")) == "", "nothing leads to a troll")

class_name Roads
extends RefCounted
## The roads between the castles and towns of the twelve counties, and the
## bridges where they cross a river. Each road goes from the middle of one
## hundred to the middle of the next.

const ROADS := [
	# The west, and the college.
	["Dun Garve", "Cloghmor", "Tregarrow", "Caer Luan", "Nant Gwyllt", "Abbots Lea", "Harrow Castle"],
	["Caer Luan", "Porthwen", "Thornwick", "Harrow Castle"],
	["Dun Garve", "Annagh", "Glenshiel", "Drum Castle"],
	# Drummoor.
	["Drum Castle", "Cairnhead", "Abbots Lea"],
	["Drum Castle", "The Nine Sisters", "Market Averel", "Averel Castle"],
	# The north.
	["Glenshiel", "Kaldvik", "Hrafnborg"],
	["Kaldvik", "Ulfdal", "Skarnborg", "Langeskar", "Eldarn", "Jotnahall"],
	["Langeskar", "Hollinshaw", "Averel Castle"],
	["Eldarn", "Hexley", "Thornkeep"],
	# The lowlands.
	["Averel Castle", "Barrowdene", "Charwood", "Thornkeep"],
	["Averel Castle", "Kingsford", "Millbridge", "Harrow Castle"],
	["Averel Castle", "Long Ditton Moor", "Oldminster", "Minster Palace", "Fairhaven"],
	["Harrow Castle", "Summerfold", "Oldminster", "Saltry", "Marshal's Tower"],
	["Harrow Castle", "Reedham St Loy", "Marshal's Tower", "Eelbridge", "Weavers' Cross", "Minster Palace"],
	# The east.
	["Minster Palace", "Foresters' Oak", "Thornkeep", "Gallowdale", "The Black Palace"],
]

## Each stretch of road from one hundred to the next: "ends", the numbers of
## the two hundreds, and its "course" from one middle to the other.
static var stretches: Array[Dictionary] = []
## Where a road crosses a river: "at", the way the road runs ("along"), and
## the number of the "river".
static var bridges: Array[Dictionary] = []


## Works out the courses. The hundreds and the rivers must be known first.
static func survey() -> void:
	if not stretches.is_empty():
		return
	var names := range(Atlas.cells.size()).map(Atlas.name_of)
	for road: Array in ROADS:
		var stops := PackedVector2Array()
		for place: String in road:
			stops.append(Atlas.middles[names.find(place)])
		for i in road.size() - 1:
			var course := _between(stops, i)
			stretches.append({"ends": [names.find(road[i]), names.find(road[i + 1])], "course": course})
			_bridge(course)


## The road from one stop to the next, bending towards the one after that.
static func _between(stops: PackedVector2Array, i: int) -> PackedVector2Array:
	var from := stops[i]
	var to := stops[i + 1]
	var out := (to - stops[maxi(i - 1, 0)]) / 6.0
	var into := (stops[mini(i + 2, stops.size() - 1)] - from) / 6.0
	var course := PackedVector2Array()
	var steps := ceili(from.distance_to(to) / 6.0)
	for k in steps + 1:
		var t := float(k) / steps
		var p := from.bezier_interpolate(from + out, to - into, to, t)
		course.append(p + Vector2(sin(p.y * 0.11), cos(p.x * 0.10)) * 3.0 * sin(t * PI))
	return course


static func _bridge(course: PackedVector2Array) -> void:
	for river in Waters.courses.size():
		var water := Waters.courses[river]
		for i in range(1, course.size()):
			for k in range(1, water.size()):
				var meeting: Variant = Geometry2D.segment_intersects_segment(course[i - 1], course[i], water[k - 1], water[k])
				if meeting != null:
					bridges.append({"at": meeting, "along": (course[i] - course[i - 1]).normalized(), "river": river, "wide": Waters.widths[river][k]})


## The stretches that begin or end in a hundred.
static func leaving(hundred: int) -> Array[Dictionary]:
	return stretches.filter(func(stretch: Dictionary) -> bool: return hundred in stretch["ends"])


## What the player is told of the roads in a hundred, or nothing.
static func describe(hundred: int) -> String:
	var places := leaving(hundred).map(func(stretch: Dictionary) -> String: return Atlas.name_of(stretch["ends"][1 if stretch["ends"][0] == hundred else 0]))
	if places.is_empty():
		return ""
	var over := bridges.filter(func(bridge: Dictionary) -> bool: return Atlas.hundred_at(bridge["at"]) == hundred)
	var crossing := " It has a bridge over %s" % Waters.RIVERS[over[0]["river"]]["name"] if over else ""
	return "%s to %s%s" % ["A road leads" if places.size() == 1 else "Roads lead", Words.list(places), "." + crossing if over else ""]

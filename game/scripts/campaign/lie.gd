class_name Lie
extends RefCounted
## How the water and the roads of the county map lie in one hundred, for its
## battlefield to follow. North is up on both maps.

## A river further than this from the middle of a hundred isn't seen from the
## place where people fight.
const NEAR := 60.0
## How far along a road its direction is taken.
const ALONG := 36.0


## Holds only what there is of:
## "river": its number, "flow" (which way it runs), "side" (which way it lies
##     from the middle), "wide", as it is drawn, and "fall", which is how
##     steeply the land drops along it
## "roads": which way each one leaves
## "lake": which way it lies
## "bog" or "fen": true
## "sea": which way it lies
static func of(hundred: int) -> Dictionary:
	var lie := {}
	var middle := Atlas.middles[hundred]
	var river := _nearest_river(hundred)
	if river:
		lie["river"] = river
	var roads := Roads.leaving(hundred).map(func(stretch: Dictionary) -> Vector2: return _way_along(stretch, hundred))
	if roads:
		lie["roads"] = roads
	var lake := Waters.lake_in(hundred)
	if lake >= 0:
		lie["lake"] = middle.direction_to(Atlas.middle_of(Waters.lakes[lake]))
	var bog := Waters.bog_in(hundred)
	if bog >= 0:
		lie["fen" if Waters.BOGS[bog]["fen"] else "bog"] = true
	if Atlas.is_coastal(hundred):
		var shore := Atlas.coast[0]
		for p in Atlas.coast:
			if p.distance_to(middle) < shore.distance_to(middle):
				shore = p
		lie["sea"] = middle.direction_to(shore)
	return lie


static func _nearest_river(hundred: int) -> Dictionary:
	var middle := Atlas.middles[hundred]
	var found := {}
	var nearest := NEAR
	for i: int in Waters.rivers_in(hundred):
		var course := Waters.courses[i]
		for k in range(1, course.size()):
			var p := Geometry2D.get_closest_point_to_segment(middle, course[k - 1], course[k])
			if p.distance_to(middle) < nearest:
				nearest = p.distance_to(middle)
				# Over a longer stretch, because each short one wanders.
				var flow := course[maxi(k - 4, 0)].direction_to(course[mini(k + 3, course.size() - 1)])
				var above := course[maxi(k - 4, 0)]
				var below := course[mini(k + 4, course.size() - 1)]
				var fall := (Waters.height_at(above) - Waters.height_at(below)) / above.distance_to(below)
				found = {"number": i, "flow": flow, "side": middle.direction_to(p), "wide": Waters.widths[i][k], "fall": fall}
	return found


static func _way_along(stretch: Dictionary, hundred: int) -> Vector2:
	var course: PackedVector2Array = stretch["course"].duplicate()
	if stretch["ends"][0] != hundred:
		course.reverse()
	for p in course:
		if p.distance_to(course[0]) > ALONG:
			return course[0].direction_to(p)
	return course[0].direction_to(course[-1])

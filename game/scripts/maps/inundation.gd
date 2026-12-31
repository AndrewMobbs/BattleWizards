class_name Inundation
extends RefCounted
## What a river, pond or moat does to the land when it rises for a while round one
## place. The water only goes where it could run to: over low banks, but not through
## a rise, into a house or out to sea.

## How far the water rises in the middle, in metres, and from which share of the way
## out it falls away to what it was. A river's lowest banks stand about half a metre
## above it, and its bridges a little more than the most that it can rise.
const RISE := 0.9
const SLACK := 0.75
## A spell aimed at the bank takes hold of the nearest water within this distance.
const NEAR := 4.0
## Less ground than this isn't worth flooding, in squares of the ground.
const LEAST := 12
## The most marshes that are left behind, and how wide they can be. The ground can only
## show so many, and a thin strip isn't worth one, nor are fewer squares than this.
const MOST_MARSHES := 6
const MARSH := Vector2(1.1, 2.6)
const LEAST_MARSH := 5
## How far a marsh reaches past the ground that was flooded.
const SEEPS := 0.6
## The corners of a square as two triangles.
const SQUARE: Array[Vector2i] = [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.ZERO, Vector2i.ONE, Vector2i.DOWN]
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var at := Vector3.ZERO
var radius := 0.0
## Corners of the ground's squares that were dry land, and those that were water, each
## with the height that the water stands at there now.
var land: Dictionary[Vector2i, float] = {}
var channel: Dictionary[Vector2i, float] = {}
## How many of the second could be waded before, and can't be now.
var closed := 0
var _map: BattleMap


func _init(map: BattleMap, middle: Vector3, wide: float) -> void:
	_map = map
	at = middle
	radius = wide
	_spread()


## The nearest corner of the squares that the ground is made of, by its column and row.
static func corner_at(map: BattleMap, p: Vector3) -> Vector2i:
	return Vector2i(roundi((p.x + map.half_size) / BattleMap.CELL), roundi((p.z + map.half_size) / BattleMap.CELL))


static func has_corner(map: BattleMap, corner: Vector2i) -> bool:
	return corner.x >= 0 and corner.y >= 0 and corner.x < map.points and corner.y < map.points


static func corner_point(map: BattleMap, corner: Vector2i) -> Vector3:
	return map.point_at(corner.y * map.points + corner.x)


## The height of the river, pond or moat on a map, or -INF if there is none.
static func level_of(map: BattleMap) -> float:
	if map is CastleMap:
		return (map as CastleMap).water
	return map.tide if map.tide > BattleMap.BOTTOM else -INF


## How much of the rise there can be at a place, from 0 to 1. The sea takes whatever
## runs into it, and stays as it is.
static func _swelling(map: BattleMap, p: Vector3) -> float:
	if map is CountryMap and (map as CountryMap).water == "sea":
		return smoothstep(0.0, 5.0, (map as CountryMap).how_far_inland(p))
	return 1.0


## Whether there is water on the ground there that could rise. Ice can't: it lies
## almost level with the bank.
static func _is_open_water(map: BattleMap, p: Vector3) -> bool:
	return p.y < level_of(map) - Watercourse.WET and _swelling(map, p) > 0.0


## The nearest water to a place that could rise, or Vector3.INF.
static func water_near(map: BattleMap, p: Vector3) -> Vector3:
	var best := Vector3.INF
	var least := NEAR
	var reach := ceili(NEAR / BattleMap.CELL)
	var middle := corner_at(map, p)
	for z in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var corner := middle + Vector2i(x, z)
			if not has_corner(map, corner):
				continue
			var there := corner_point(map, corner)
			var gap := Paths.across(there, p)
			if gap < least and _is_open_water(map, there):
				least = gap
				best = Vector3(there.x, level_of(map), there.z)
	return best


## How far a place is towards the edge, which is 1. It isn't quite a circle, because
## water on level ground would look odd in one.
func way_out(p: Vector3) -> float:
	var off := Vector2(p.x - at.x, p.z - at.z)
	var turn := off.angle()
	return off.length() / radius * (1.08 + 0.08 * sin(turn * 3.0 + at.x) + 0.05 * sin(turn * 5.0 + at.z))


## How high the water stands at a place that it reaches.
func surface(p: Vector3) -> float:
	return level_of(_map) + RISE * _swelling(_map, p) * (1.0 - smoothstep(SLACK, 1.0, way_out(p)))


## Every square of the ground with water at any corner, by its first corner.
func squares() -> Array[Vector2i]:
	var found: Dictionary[Vector2i, bool] = {}
	for corners: Dictionary[Vector2i, float] in [land, channel]:
		for corner in corners:
			for back: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.UP, -Vector2i.ONE]:
				if has_corner(_map, corner + back) and has_corner(_map, corner + back + Vector2i.ONE):
					found[corner + back] = true
	return found.keys()


## Fills the ground from wherever there was water already.
func _spread() -> void:
	var middle := corner_at(_map, at)
	var reach := ceili(radius / BattleMap.CELL)
	var next: Array[Vector2i] = []
	for z in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var corner := middle + Vector2i(x, z)
			if not has_corner(_map, corner):
				continue
			var p := corner_point(_map, corner)
			if way_out(p) >= 1.0 or not _is_open_water(_map, p):
				continue
			channel[corner] = surface(p)
			next.append(corner)
			closed += int(not _map.is_deep(p) and is_too_deep(corner))
	while next:
		var from: Vector2i = next.pop_back()
		for side in SIDES:
			var corner := from + side
			if corner in land or corner in channel or not has_corner(_map, corner):
				continue
			var p := corner_point(_map, corner)
			var height := surface(p)
			if way_out(p) < 1.0 and p.y < height - Watercourse.WET and _map.distance_to_house(p) > 0.3:
				land[corner] = height
				next.append(corner)


## Whether it changes enough to be worth it.
func is_worth_it() -> bool:
	return land.size() + closed >= LEAST


## Whether nobody can stand on the ground there. What was land is never more than
## shallow, however low it lies.
func is_too_deep(corner: Vector2i) -> bool:
	return corner in channel and corner_point(_map, corner).y < channel[corner] - Watercourse.WADING


## Whether somebody standing there is out of their depth. A bridge keeps them dry.
func drowns(p: Vector3) -> bool:
	var corner := corner_at(_map, p)
	return is_too_deep(corner) and p.y < channel[corner] - Watercourse.WADING


## Whether that is under the water, or just above it.
func wets(p: Vector3) -> bool:
	var corner := corner_at(_map, p)
	var height: float = land.get(corner, channel.get(corner, -INF))
	return p.y < height


## Where marsh is left when the water has gone, as {"at", "radius"}: as few round
## patches as cover most of the soft ground that was under it. `is_marsh` says
## whether a place is marsh already.
func marshes(is_marsh: Callable) -> Array[Dictionary]:
	var soaked: Dictionary[Vector2i, bool] = {}
	for corner in land:
		var p := corner_point(_map, corner)
		if _map.is_soft(p) and not is_marsh.call(p):
			soaked[corner] = true
	var room := {}
	for corner in soaked:
		if corner.x % 2 == 0 and corner.y % 2 == 0:
			var wide := _room_round(corner, soaked)
			if wide >= MARSH.x:
				room[corner] = wide
	var found: Array[Dictionary] = []
	while found.size() < MOST_MARSHES and room:
		var best := Vector2i.ZERO
		var most := 0
		for corner: Vector2i in room:
			var count := _within(corner, room[corner], soaked).size()
			if count > most:
				most = count
				best = corner
		if most < LEAST_MARSH:
			break
		found.append({"at": corner_point(_map, best), "radius": room[best]})
		for corner in _within(best, room[best], soaked):
			soaked.erase(corner)
		room.erase(best)
	return found


## How far it is from there to the nearest ground that isn't soaked, up to the widest
## that a marsh can be.
func _room_round(corner: Vector2i, soaked: Dictionary[Vector2i, bool]) -> float:
	var least := MARSH.y
	var reach := ceili(MARSH.y / BattleMap.CELL)
	for z in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			if corner + Vector2i(x, z) not in soaked:
				least = minf(least, Vector2(x, z).length() * BattleMap.CELL + SEEPS)
	return least


static func _within(middle: Vector2i, wide: float, soaked: Dictionary[Vector2i, bool]) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var reach := ceili(wide / BattleMap.CELL)
	for z in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var corner := middle + Vector2i(x, z)
			if Vector2(x, z).length() * BattleMap.CELL < wide and corner in soaked:
				found.append(corner)
	return found

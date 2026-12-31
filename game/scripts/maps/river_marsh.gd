class_name RiverMarsh
extends RefCounted
## The narrow strips of marsh along a river. They form where the water is slow
## enough to drop its silt and the bank is low enough to stay wet, so a steep beck
## has none, and neither has a high bank. Each strip is made of a few stretches, and
## each of those is a bog of its own, so that fire dries only the part that it meets.

## How far the land falls along a river that is slow, and along the steepest that
## has any marsh, as Lie measures it.
const SLOW := 1.7
const BRISK := 3.0
## The most stretches on one map. The ground can only show so many bogs.
const MOST := 10
## How wide a strip is, and half the length of each stretch of it.
const WIDE := Vector2(2.4, 3.2)
const REACH := 2.4
## A bank that rises more than this from the water is too high.
const LOW := 2.0
## How much lower a bank on the inside of a bend counts as, since silt settles there.
const INSIDE := 0.5
## The least room along the river between two strips.
const APART := 13.0
## How far the marsh rises from the water's edge to its back, and how far beyond
## its ends the bank is as it would have been.
const RISE := Vector2(0.03, 0.2)
const FADE := 3.0

var side := 1.0
## Its middle, in metres along the river.
var along := 0.0
var wide := 3.0


func _init(on_side: float, at: float, of_width: float) -> void:
	side = on_side
	along = at
	wide = of_width


## Gives a map its marshes, once it is known where the houses and roads are. `rises`
## gives the height of the land at a place.
static func lay(map: CountryMap, luck: int, rises: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = luck
	var squad := map.squad_start()
	var has_room := func(p: Vector2, radius: float) -> bool:
		var at := Vector3(p.x, 0, p.y)
		return map.distance_to_house(at) > radius + 4.0 and map.metres_from_track(at) > radius + 1.2 and map.how_far_inland(at) > radius + 2.0 \
				and squad.all(func(who: Vector3) -> bool: return Paths.across(who, at) > radius + 1.5)
	map.river.marshes = along_river(map.river, map.half_size, map.lie["river"].get("fall", 0.0), rises, has_room, rng)
	for marsh in map.river.marshes:
		var bog := marsh.as_bog(map.river)
		bog["at"].y = rises.call(Vector2(bog["at"].x, bog["at"].z))
		map.bogs.append(bog)


## Chooses where they are along a river. `has_room` says whether there is nothing
## else within so many metres of a place.
static func along_river(river: Watercourse, half_size: float, fall: float, rises: Callable, has_room: Callable, rng: RandomNumberGenerator) -> Array[RiverMarsh]:
	var found: Array[RiverMarsh] = []
	if river.frozen or fall > BRISK:
		return found
	var strips := rng.randi_range(3, 4) if fall <= SLOW else rng.randi_range(1, 2)
	var likely: Array[RiverMarsh] = []
	var heights := {}
	for bank: float in [-1.0, 1.0]:
		for at in range(-int(half_size), int(half_size) + 1, 2):
			var marsh := RiverMarsh.new(bank, at + rng.randf(), rng.randf_range(WIDE.x, WIDE.y))
			if marsh._fits(river, half_size, rises, has_room):
				likely.append(marsh)
				heights[marsh] = marsh._bank_height(river, rises) - INSIDE * river.inside_bend(marsh.along, bank)
	likely.sort_custom(func(a: RiverMarsh, b: RiverMarsh) -> bool: return heights[a] < heights[b])
	for first in likely:
		if strips == 0 or found.size() >= MOST:
			break
		if found.any(func(other: RiverMarsh) -> bool: return other.side == first.side and absf(other.along - first.along) < APART):
			continue
		strips -= 1
		found.append(first)
		for step: float in [REACH * 2.0, -REACH * 2.0]:
			var next := RiverMarsh.new(first.side, first.along + step, first.wide)
			var overlaps := found.any(func(other: RiverMarsh) -> bool: return other != first and other.side == next.side and absf(other.along - next.along) < REACH * 2.0)
			if found.size() < MOST and not overlaps and next._fits(river, half_size, rises, has_room):
				found.append(next)
	return found


func _fits(river: Watercourse, half_size: float, rises: Callable, has_room: Callable) -> bool:
	for off: float in [-REACH, 0.0, REACH]:
		var p := river.bank(along + off, side, wide / 2.0)
		if maxf(absf(p.x), absf(p.y)) > half_size - 2.0 or river.from_crossing(p) < wide / 2.0 + 1.5 or not has_room.call(p, wide / 2.0):
			return false
	return _bank_height(river, rises) < LOW


## How high the land behind it stands above the water.
func _bank_height(river: Watercourse, rises: Callable) -> float:
	var highest := -INF
	for off: float in [-REACH, 0.0, REACH]:
		highest = maxf(highest, rises.call(river.bank(along + off, side, wide + Watercourse.BANK)) - river.level)
	return highest


## The same as BattleMap.bogs has it, seen from above.
func as_bog(river: Watercourse) -> Dictionary:
	var ends: Array[Vector2] = [river.bank(along - REACH, side, wide / 2.0), river.bank(along + REACH, side, wide / 2.0)]
	var middle := (ends[0] + ends[1]) / 2.0
	var half := (ends[1] - ends[0]) / 2.0
	return {"at": Vector3(middle.x, 0, middle.y), "along": Vector3(half.x, 0, half.y), "radius": wide / 2.0 + 0.2}


## How much of the bank is marsh, from 0 to 1, that far along on that side.
func share(at: float, on_side: float) -> float:
	return 0.0 if on_side != side else 1.0 - smoothstep(REACH + 0.5, REACH + 0.5 + FADE, absf(at - along))


## The height of a bank with this marsh at its foot, `gap` metres from the water.
func shape(gap: float, level: float, height: float) -> float:
	return lerpf(level + lerpf(RISE.x, RISE.y, minf(gap / wide, 1.0)), height, smoothstep(wide, wide + Watercourse.BANK, gap))

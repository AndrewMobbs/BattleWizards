class_name TownPlan
extends RefCounted
## The plan of a market town, seen from above: its market place, the streets that
## lead out of it, perhaps a beast market beside one of them, and the plots that
## are built on. Real towns grew in this order, and so does this: the open ground
## first, then houses in rows along its edges, with alleys between the rows.
##
## North is up, so x is east and y is south. All sizes are in metres.

## The outlines of market places, before they are turned. A square is the work of
## some lord who laid out a new town. A wedge is where three old roads met, and a
## street is one road that was widened for stalls.
const SHAPES := {
	"square": [Vector2(-12.5, -9), Vector2(12.5, -9), Vector2(12.5, 9), Vector2(-12.5, 9)],
	"wedge": [Vector2(-13, -11.5), Vector2(-13, 11.5), Vector2(15, 3.0), Vector2(15, -3.0)],
	"street": [Vector2(-20, -4), Vector2(0, -6.5), Vector2(20, -4.5), Vector2(20, 4), Vector2(0, 6), Vector2(-20, 4.5)],
}
## Where streets leave each of those, and which way. The first ones are always
## there. One or two of the rest may be.
const WAYS_OUT := {
	"square": [[Vector2(-11, 5.5), Vector2(-1, 0.1)], [Vector2(11, -5.5), Vector2(1, -0.1)], [Vector2(-8, -8), Vector2(-0.1, -1)], [Vector2(8, 8), Vector2(0.1, 1)]],
	"wedge": [[Vector2(13, 0), Vector2(1, 0)], [Vector2(-11.5, -8.5), Vector2(-1, -0.45)], [Vector2(-11.5, 8.5), Vector2(-1, 0.45)], [Vector2(3, 5), Vector2(0.3, 1)], [Vector2(3, -5), Vector2(0.3, -1)]],
	"street": [[Vector2(-18.5, 0), Vector2(-1, 0)], [Vector2(18.5, 0), Vector2(1, 0)], [Vector2(5, -4.5), Vector2(0.15, -1)], [Vector2(-6, 4.5), Vector2(-0.15, 1)]],
}
const ALWAYS := {"square": 2, "wedge": 3, "street": 2}
## Half the width of a high street and of a side street.
const HIGH_STREET := 2.7
const SIDE_STREET := 2.0
## The long side of a beast market, along its street, and the other.
const BEASTS := Vector2(15.5, 11.5)

## Between two houses in one row, which nobody can squeeze through, and between
## any others.
const PARTY := 1.05
const ALLEY := 2.3
## The most houses in a row without an alley, and the chance of one sooner.
const ROW := 3
const ALLEY_CHANCE := 0.35
## How far a house stands back from the street.
const DOORSTEP := 0.4
## Nothing is built nearer to the edge of the map than this, or to where the
## squad comes in.
const EDGE := 2.6
const ARRIVAL := 6.5
## The least room between a house and the river.
const QUAY := 3.0


## A road from the market place to the edge of the map.
class Street:
	var path := PackedVector2Array()
	var half := HIGH_STREET


	## Metres from its middle.
	func distance_to(p: Vector2) -> float:
		var nearest := INF
		for i in path.size() - 1:
			nearest = minf(nearest, Geometry2D.get_closest_point_to_segment(p, path[i], path[i + 1]).distance_to(p))
		return nearest


## A side of a street or a market place that houses can face.
class Frontage:
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	## Away from the street.
	var back := Vector2.ZERO
	## "market", "beasts" or "street".
	var on := "market"


## Ground that is taken, as four corners.
class Plot:
	var corners := PackedVector2Array()
	## Which row of houses it is in. Neighbours in a row can almost touch.
	var row := -1


var shape := "square"
var turn := 0.0
var market := PackedVector2Array()
## The beast market, or nothing. It lies along its street, whose side is first.
var beasts := PackedVector2Array()
var streets: Array[Street] = []
var plots: Array[Plot] = []
## Where the squad arrives, and the way into the town from there.
var arrival := Vector2.ZERO
var inwards := Vector2.ZERO
## A river along one side, or null.
var river: Watercourse
var _half := 0.0
var _rng: RandomNumberGenerator


func _init(of_shape: String, with_beasts: bool, half_size: float, rng: RandomNumberGenerator, beside: Watercourse = null) -> void:
	shape = of_shape
	river = beside
	_half = half_size
	_rng = rng
	turn = (_rng.randi() % 4) * PI / 2 + _rng.randf_range(-0.22, 0.22)
	# Seen in a mirror, a plan is another plan.
	var flip := Vector2(1, -1 if _rng.randf() < 0.5 else 1)
	var middle := Vector2(_rng.randf_range(-3, 3), _rng.randf_range(-3, 3))
	var outline := PackedVector2Array()
	for corner: Vector2 in SHAPES[shape]:
		outline.append((corner * flip + _nudge(0.8)).rotated(turn) + middle)
	market = Geometry2D.convex_hull(outline)
	# A hull repeats its first corner at the end.
	market.remove_at(market.size() - 1)
	_lay_streets(flip, middle)
	var first := _rng.randi() % streets.size()
	for i in streets.size():
		var street := streets[(first + i) % streets.size()]
		if arrival and _is_over_river(street):
			continue
		_arrive_by(street)
		if _is_over_river(street):
			# Only if every street is.
			continue
		if not with_beasts or _find_room_for_beasts():
			break


func _is_over_river(street: Street) -> bool:
	return river != null and Array(street.path).any(func(p: Vector2) -> bool: return river.out(p) < 0.0)


## Metres from the river, if there is one.
func from_river(p: Vector2) -> float:
	return river.out(p) if river else INF


func _nudge(most: float) -> Vector2:
	return Vector2(_rng.randf_range(-most, most), _rng.randf_range(-most, most))


func _lay_streets(flip: Vector2, middle: Vector2) -> void:
	var ways: Array = WAYS_OUT[shape].duplicate()
	var always: int = ALWAYS[shape]
	var others := ways.slice(always)
	ways = ways.slice(0, always)
	var first := _rng.randi() % others.size()
	for i in _rng.randi_range(1, others.size()):
		ways.append(others[(first + i) % others.size()])
	for i in ways.size():
		var street := Street.new()
		street.half = HIGH_STREET if i < 2 else SIDE_STREET
		var from: Vector2 = (ways[i][0] * flip).rotated(turn) + middle
		var way: Vector2 = (ways[i][1] * flip).rotated(turn).normalized()
		# A gentle bend, so that nobody can shoot from one end to the other.
		var bend := _rng.randf_range(0.10, 0.28) * (1.0 if _rng.randf() < 0.5 else -1.0)
		street.path.append(from)
		while maxf(absf(from.x), absf(from.y)) < _half + 4.0:
			from += way * 3.0
			way = way.rotated(bend * 0.35)
			street.path.append(from)
		streets.append(street)


## The squad comes in along a street, and starts a little way from the edge.
func _arrive_by(street: Street) -> void:
	for i in range(1, street.path.size()):
		var a := street.path[i - 1]
		var b := street.path[i]
		for step in 6:
			var p := a.lerp(b, step / 6.0)
			if maxf(absf(p.x), absf(p.y)) > _half - 4.2:
				arrival = p
				inwards = b.direction_to(a)
				return


## Beasts were sold away from the best houses, beside a road out of town.
func _find_room_for_beasts() -> bool:
	for smaller: float in [1.0, 0.9, 0.8]:
		var best := -INF
		for street in streets:
			for i in range(1, street.path.size() - 1):
				var way := street.path[i].direction_to(street.path[i + 1])
				for side: float in [-1.0, 1.0]:
					for along: float in [0.0, 1.0, 2.0]:
						var out := way.orthogonal() * side
						# It is open to the street all along one side.
						var near := street.path[i] + way * along + out * (street.half - 0.4)
						var size := BEASTS * smaller
						var ground := PackedVector2Array([near - way * size.x / 2, near + way * size.x / 2, near + way * size.x / 2 + out * size.y, near - way * size.x / 2 + out * size.y])
						var merit := _room_in(ground, street) + _rng.randf()
						if merit > best:
							best = merit
							beasts = ground
		if best > -INF:
			return true
	return false


## How good a place is for the beast market, or -INF if it doesn't fit.
func _room_in(ground: PackedVector2Array, beside: Street) -> float:
	var to_market := INF
	for p in _round(ground):
		if maxf(absf(p.x), absf(p.y)) > _half - EDGE or p.distance_to(arrival) < ARRIVAL + 1.0 or from_river(p) < QUAY:
			return -INF
		to_market = minf(to_market, _outside_of(market, p))
		if streets.any(func(street: Street) -> bool: return street != beside and street.distance_to(p) < street.half + 1.5):
			return -INF
	return -INF if to_market < 3.0 else minf(to_market, 9.0) * 0.4


# --- Asking about it ---

## Metres outside an outline, or less than 0 inside it.
static func _outside_of(outline: PackedVector2Array, p: Vector2) -> float:
	if outline.is_empty():
		return INF
	var nearest := INF
	for i in outline.size():
		nearest = minf(nearest, Geometry2D.get_closest_point_to_segment(p, outline[i], outline[(i + 1) % outline.size()]).distance_to(p))
	return -nearest if Geometry2D.is_point_in_polygon(p, outline) else nearest


## Metres outside the market place, or less than 0 within it.
func from_market(p: Vector2) -> float:
	return _outside_of(market, p)


func from_beasts(p: Vector2) -> float:
	return _outside_of(beasts, p)


## Metres from the side of the nearest street, or less than 0 on it.
func from_street(p: Vector2) -> float:
	return streets.reduce(func(least: float, street: Street) -> float: return minf(least, street.distance_to(p) - street.half), INF)


## The same for everything that is kept open.
func from_open(p: Vector2) -> float:
	return minf(minf(from_market(p), from_beasts(p)), from_street(p))


func middle_of(outline: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for corner in outline:
		sum += corner
	return sum / outline.size()


## Every side that houses can face, with the market place first.
func frontages() -> Array[Frontage]:
	var found: Array[Frontage] = []
	for i in market.size():
		found.append(_frontage(market[i], market[(i + 1) % market.size()], middle_of(market), "market"))
	if beasts:
		# Not along the back, where the pens are.
		found.append(_frontage(beasts[1], beasts[2], middle_of(beasts), "beasts"))
		found.append(_frontage(beasts[3], beasts[0], middle_of(beasts), "beasts"))
	for street in streets:
		for side: float in [-1.0, 1.0]:
			# A bend is smoothed out, so that a row of houses can stand along it.
			var last := street.path.size() - 1
			for piece in 2:
				var a := street.path[last * piece / 2]
				var b := street.path[last * (piece + 1) / 2]
				var out := a.direction_to(b).orthogonal() * side
				var bulge := 0.0
				for k in range(last * piece / 2, last * (piece + 1) / 2 + 1):
					bulge = maxf(bulge, (street.path[k] - a).dot(out))
				var off := out * (street.half + bulge)
				var front := Frontage.new()
				front.from = a + off
				front.to = b + off
				front.back = out
				front.on = "street"
				found.append(front)
	return found


func _frontage(from: Vector2, to: Vector2, middle: Vector2, on: String) -> Frontage:
	var front := Frontage.new()
	front.from = from
	front.to = to
	front.back = from.direction_to(to).orthogonal()
	if front.back.dot(from - middle) < 0.0:
		front.back = -front.back
	front.on = on
	return front


# --- Building on it ---

## A plot along a frontage: so far along it, so wide and so deep.
static func plot_on(front: Frontage, along: float, wide: float, deep: float, back := DOORSTEP) -> Plot:
	var way := front.from.direction_to(front.to)
	var near := front.from + way * along + front.back * back
	var plot := Plot.new()
	plot.corners = PackedVector2Array([near, near + way * wide, near + way * wide + front.back * deep, near + front.back * deep])
	return plot


## Whether a plot is on free ground, and leaves room to walk past.
func fits(plot: Plot) -> bool:
	for p in _round(plot.corners):
		if maxf(absf(p.x), absf(p.y)) > _half - EDGE or p.distance_to(arrival) < ARRIVAL or from_open(p) < DOORSTEP - 0.1 or from_river(p) < QUAY:
			return false
	for other in plots:
		var least := PARTY if plot.row >= 0 and other.row == plot.row else ALLEY
		if gap_between(plot.corners, other.corners) < least - 0.02:
			return false
	return true


func take(plot: Plot) -> void:
	plots.append(plot)


## Points all round an outline, no more than a metre apart.
static func _round(outline: PackedVector2Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var steps := ceili(a.distance_to(b))
		for step in steps:
			points.append(a.lerp(b, float(step) / steps))
	return points


## Metres between two outlines, or 0 if they overlap.
static func gap_between(a: PackedVector2Array, b: PackedVector2Array) -> float:
	if not Geometry2D.intersect_polygons(a, b).is_empty():
		return 0.0
	var gap := INF
	for p in a:
		gap = minf(gap, _outside_of(b, p))
	for p in b:
		gap = minf(gap, _outside_of(a, p))
	return gap


static func shuffle(spots: Array[Vector2], rng: RandomNumberGenerator) -> void:
	for i in range(spots.size() - 1, 0, -1):
		var k := rng.randi() % (i + 1)
		var kept := spots[i]
		spots[i] = spots[k]
		spots[k] = kept

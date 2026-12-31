class_name Watercourse
extends RefCounted
## A river or stream across a battlefield, with the bridges and fords over it.
## It runs nearly straight across the map, along a side of whatever is in the
## middle. Seen from above, x is east and y is south.

## Half the width of the smallest stream and of the greatest river, in metres,
## and how wide they are drawn on the county map.
const HALF := Vector2(1.5, 4.2)
const DRAWN := Vector2(1.2, 7.0)
## Anything drawn narrower than this can be waded everywhere.
const STREAM := 2.3
## How deep a stream or a ford is, and a river.
const SHALLOW := 0.32
const DEEP := 1.7
## How deep people can stand.
const WADING := 0.55
## Anything shallower than this only wets the bank.
const WET := 0.1
## How far a bank slopes, and how far the ground is levelled round a crossing.
const BANK := 4.5
const APPROACH := 7.0
## The top of a bridge above the water.
const DECK := 0.9
## The most that a river turns from running along the map or across it.
const TILT := 0.17
const FORD := 2.0
## Room between a crossing and the edge of the map.
const EDGE := 7.0
## The share of the rivers without a road over them that are forded, and how
## many of the rest have a ford as well as the footbridge, so far along.
const FORDED := 0.5
const BOTH := 0.2
const BESIDE := 9.0
const FOOTBRIDGE := 2.2
## How far a road runs straight on from the water at each end of a bridge, and
## how much further back it begins to turn towards it.
const STRAIGHT := 3.0
const TURNING := 4.0
## How far up and down the river the wreck of a bridge reaches.
const WRECK := 3.5
## The least land on the far side of it, in the country and by a town.
const BEYOND := 5.0
const BEYOND_TOWN := 3.5
const SPAN := 2.6
## The least land between a river and a pond that it doesn't run through.
const FLOODPLAIN := 12.0
## How far a river goes on into a lake or the sea before it can't be seen.
const MINGLED := 2.5

## The height of the water.
var level := 0.0
var frozen := false
var half := 2.0
var deep := false
## Which way it runs, and the way across it that leads away from the middle.
var flow := Vector2.DOWN
var across := Vector2.RIGHT
## Each with "at", "way" (along the bridge), "wide" and whether it is of "stone".
var bridges: Array[Dictionary] = []
## Places in the river that can be waded.
var fords: Array[Vector2] = []
## Where its banks are low and wet.
var marshes: Array[RiverMarsh] = []
var _offset := 0.0
var _turn := Vector2.ZERO
var _half_size := 0.0
## Whether people wade it where no road crosses, and whether they also have a ford
## where there is a footbridge.
var _wades := false
var _has_both := false
## The water that can be seen, and what `pour` was told of its shape.
var _surface: MeshInstance3D
var _gap := Callable()
var _inland := Callable()


## `river` is from Lie. Its near bank is `gap` metres from the heart.
func _init(river: Dictionary, heart: Vector2, gap: float, half_size: float, rng: RandomNumberGenerator, beyond := BEYOND) -> void:
	_half_size = half_size
	half = half_of(river)
	deep = river["wide"] >= STREAM
	across = side_of(river)
	flow = across.orthogonal()
	if flow.dot(river["flow"]) < 0.0:
		flow = -flow
	# As far towards its true direction as the map allows.
	var tilt := clampf(flow.angle_to(river["flow"]), -TILT, TILT)
	flow = flow.rotated(tilt)
	across = across.rotated(tilt)
	# With room for the far bank.
	_offset = minf(heart.dot(across) + gap + half, half_size - half - beyond)
	_turn = Vector2(rng.randf(), rng.randf()) * TAU
	_wades = rng.randf() < FORDED
	_has_both = rng.randf() < BOTH


## Half the width of a river on the battlefield.
static func half_of(river: Dictionary) -> float:
	return remap(clampf(river["wide"], DRAWN.x, DRAWN.y), DRAWN.x, DRAWN.y, HALF.x, HALF.y)


## Which side of the map a river lies on: straight north, south, east or west.
static func side_of(river: Dictionary) -> Vector2:
	var way: Vector2 = river["flow"]
	var side: Vector2 = river["side"]
	if absf(way.x) > absf(way.y):
		return Vector2(0, 1.0 if side.y >= 0.0 else -1.0)
	return Vector2(1.0 if side.x >= 0.0 else -1.0, 0)


# --- Shape ---

func _bend(along: float) -> float:
	return sin(along * 0.13 + _turn.x) * 1.0 + sin(along * 0.31 + _turn.y) * 0.35


## The middle of the river, so many metres along it.
func middle(along: float) -> Vector2:
	return flow * along + across * (_offset + _bend(along))


## Metres from the middle, more than 0 on the far side.
func _over(p: Vector2) -> float:
	return p.dot(across) - _offset - _bend(p.dot(flow))


## Metres from the water's edge, or less than 0 in the water.
func out(p: Vector2) -> float:
	return absf(_over(p)) - _half_at(p.dot(flow))


func _half_at(along: float) -> float:
	return half * (1.0 + 0.10 * sin(along * 0.23 + _turn.y))


## The place so many metres from the water's edge, on the far `side` (1) or the near one (-1).
func bank(along: float, side: float, gap: float) -> Vector2:
	return middle(along) + across * side * (_half_at(along) + gap)


## From 1 on the inside of a bend, where the water is slowest, to -1 on the outside.
func inside_bend(along: float, side: float) -> float:
	return clampf((_bend(along + 6.0) + _bend(along - 6.0) - 2.0 * _bend(along)) * side, -1.0, 1.0)


## Metres from the line of the nearest bridge, but only near its ends.
func _from_bridge(p: Vector2) -> float:
	var nearest := INF
	for bridge in bridges:
		nearest = minf(nearest, absf((p - bridge["at"]).cross(bridge["way"])) - bridge["wide"] / 2.0)
	return nearest


func _from_ford(p: Vector2) -> float:
	var nearest := INF
	for ford in fords:
		nearest = minf(nearest, absf((p - ford).dot(flow)))
	return nearest


## Metres from the nearest bridge or ford, seen along the river.
func from_crossing(p: Vector2) -> float:
	return minf(_from_bridge(p), _from_ford(p) - FORD)


## The height of the ground with the river cut into it.
func carve(p: Vector2, height: float) -> float:
	var gap := out(p)
	if gap > APPROACH * 2.0:
		return height
	var to_bridge := _from_bridge(p)
	var to_ford := _from_ford(p)
	var ends := (1.0 - smoothstep(1.0, APPROACH, minf(to_bridge, to_ford - FORD))) * (1.0 - smoothstep(APPROACH * 0.5, APPROACH * 2.0, gap))
	height = lerpf(height, level + DECK - 0.04, ends)
	if gap >= 0.0:
		var slope := lerpf(1.0, BANK, smoothstep(0.3, 2.5, to_bridge))
		var land := maxf(height, level + WADING)
		var bank_there := lerpf(level - (0.04 if frozen else 0.0), land, smoothstep(0.0, slope, gap))
		return _with_marsh(p, gap, bank_there, land)
	if frozen:
		return level - 0.04
	var bed := SHALLOW
	if deep:
		bed = lerpf(SHALLOW, DEEP, smoothstep(FORD, FORD + 1.8, to_ford))
	return level - bed * smoothstep(0.0, minf(half * 0.6, 1.5), -gap)


## The height of a bank, lowered wherever there is marsh.
func _with_marsh(p: Vector2, gap: float, height: float, land: float) -> float:
	var most := 0.0
	var lowered := height
	for marsh in marshes:
		var share := marsh.share(p.dot(flow), signf(_over(p)))
		if share > most:
			most = share
			lowered = marsh.shape(gap, level, land)
	return lerpf(height, minf(lowered, height), most)


## Where a pool belongs that was to lie at `pool`. A pond beside a river wouldn't
## last, because floods would fill it with silt or break through to it. So either
## the river runs through it, or it lies well away. `inland` gives the metres from
## any place to its edge, while it is where it was. Moving water is the last to
## freeze, and keeps a way open through any ice, so an open river `can_join` no
## frozen pool.
func place_for_pool(pool: Vector3, size: float, heart: Vector3, inland: Callable, can_join: bool) -> Vector3:
	var at := Vector2(pool.x, pool.z)
	var towards := (at - Vector2(heart.x, heart.z)).dot(across)
	if towards > size * 0.7:
		# On the river's side of the heart. South of it, it would be in the squad's way.
		if can_join and size * 0.7 > half * 1.8 and across.y < 0.5:
			at = middle(at.dot(flow))
		else:
			at -= across * towards * 2.0
	else:
		while _land_between(pool, at, inland) < FLOODPLAIN and maxf(absf(at.x), absf(at.y)) < _half_size:
			at -= across * 0.5
	return Vector3(at.x, pool.y, at.y)


func _land_between(pool: Vector3, at: Vector2, inland: Callable) -> float:
	var least := INF
	for along in range(-int(_half_size), int(_half_size) + 1):
		var off := middle(along) - at
		least = minf(least, inland.call(pool + Vector3(off.x, 0, off.y)))
	return least - half


# --- Crossings ---

## The way straight over the river at a place along it, leading away from the middle.
func _straight_over(along: float) -> Vector2:
	var bending := cos(along * 0.13 + _turn.x) * 0.13 + cos(along * 0.31 + _turn.y) * 0.35 * 0.31
	return (across - flow * bending).normalized()


## Bridges the river wherever a way goes over it, and returns the way as it then
## runs, because people build a bridge straight over and bend the road to meet
## it. `is_open` says whether there is nothing else at a place, such as the sea.
## A way that comes closer than `apart` to another crossing goes over by that.
func bridge_for(way: PackedVector2Array, wide: float, stone: bool, is_open: Callable, apart := 7.0) -> PackedVector2Array:
	return _lead_over(way, is_open, apart, func(at: Vector2, line: Vector2) -> void:
		bridges.append({"at": at, "way": line, "wide": wide, "stone": stone}))


## The same for a footpath, which may go through a ford instead.
func path_for(way: PackedVector2Array, is_open: Callable) -> PackedVector2Array:
	if not _is_forded() or bridges:
		return bridge_for(way, FOOTBRIDGE, false, is_open, 14.0)
	return _lead_over(way, is_open, 14.0, func(at: Vector2, _line: Vector2) -> void: fords.append(at))


func _is_forded() -> bool:
	return deep and not frozen and _wades


func _lead_over(way: PackedVector2Array, is_open: Callable, apart: float, make: Callable) -> PackedVector2Array:
	var bent := way
	for i in range(1, way.size()):
		var before := _over(way[i - 1])
		var after := _over(way[i])
		if signf(before) == signf(after):
			continue
		var met := way[i - 1].lerp(way[i], before / (before - after))
		if maxf(absf(met.x), absf(met.y)) > _half_size - 2.0 or not is_open.call(met):
			continue
		var others: Array = bridges.map(func(bridge: Dictionary) -> Vector2: return bridge["at"]) + Array(fords)
		others = others.filter(func(other: Vector2) -> bool: return other.distance_to(met) < apart)
		others.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(met) < b.distance_to(met))
		var at: Vector2 = others[0] if others else middle(met.dot(flow))
		var line := _straight_over(at.dot(flow)) * signf(after - before)
		if others.is_empty():
			make.call(at, line)
		bent = _bent(bent, met, at, line)
	return bent


## A way that met the river at one place, led straight over it at another.
func _bent(way: PackedVector2Array, met: Vector2, at: Vector2, line: Vector2) -> PackedVector2Array:
	var straight := half + STRAIGHT
	var over := PackedVector2Array([at - line * straight, at + line * straight])
	var before := PackedVector2Array()
	var after := PackedVector2Array()
	for i in way.size():
		var is_near := minf(way[i].distance_to(met), way[i].distance_to(at)) < straight + TURNING
		if (way[i] - at).dot(line) < 0.0:
			if i == 0 or not is_near:
				before.append(way[i])
		elif not is_near:
			after.append(way[i])
	# It still leaves the map, if the river is close to the edge.
	while after.is_empty() and maxf(absf(over[-1].x), absf(over[-1].y)) < _half_size:
		over.append(over[-1] + line * 2.0)
	return before + over + after


## Makes sure that there is a way over. Where no road crosses there is either a
## footbridge or a ford, and only seldom one for people on foot beside the other
## for carts. A `settled` place always has a bridge.
func finish_crossings(near: Vector2, is_open: Callable, settled := false) -> void:
	if frozen:
		return
	if bridges.is_empty() and fords.is_empty():
		var at := _free_place(near.dot(flow), is_open)
		if at != Vector2.INF and _is_forded() and not settled:
			fords.append(at)
		elif at != Vector2.INF:
			bridges.append({"at": at, "way": _straight_over(at.dot(flow)), "wide": FOOTBRIDGE, "stone": false})
	if deep and _has_both and fords.is_empty() and bridges.size() == 1 and bridges[0]["wide"] == FOOTBRIDGE:
		var beside := _free_place(bridges[0]["at"].dot(flow) + BESIDE, is_open)
		if beside != Vector2.INF:
			fords.append(beside)


## The place in the river nearest to so many metres along it where people could
## cross, or Vector2.INF.
func _free_place(from: float, is_open: Callable) -> Vector2:
	var found := Vector2.INF
	var best := INF
	for along in range(-int(_half_size), int(_half_size) + 1):
		var at := middle(along)
		if absf(along - from) < best and maxf(absf(at.x), absf(at.y)) < _half_size - EDGE and is_open.call(at) and _from_bridge(at) > FORD * 2.0:
			best = absf(along - from)
			found = at
	return found


## Whether somebody who stands here has their feet in the water.
func is_waded(p: Vector3) -> bool:
	return not frozen and p.y < level - WET and out(Vector2(p.x, p.z)) < 0.0


## Whether nothing should stand here, because it is wet or on the way across.
func is_in_the_way(p: Vector2, room := 1.5) -> bool:
	var gap := out(p)
	return gap < room or gap < 6.0 and from_crossing(p) < room


# --- What is seen ---

## Pours the river itself. `gap` and `inland` are as for `pour`.
func flood(map: BattleMap, gap: Callable, inland := Callable()) -> void:
	_gap = gap
	_inland = inland
	_surface = pour(map, gap, level, frozen, true, flow * 0.55, inland)


## Adds the bridges to a map as pieces that can be broken.
func build_bridges(map: BattleMap) -> void:
	for bridge_at in bridges:
		var way: Vector2 = bridge_at["way"]
		var long := (half * 1.1 + 1.3) * 2.0
		var count := maxi(ceili(long / SPAN), 2)
		var step := long / count
		var wide: float = bridge_at["wide"]
		var stone: bool = bridge_at["stone"]
		for i in count:
			var at: Vector2 = bridge_at["at"] + way * (i - (count - 1) / 2.0) * step
			var span := map.props.add(Vector3(at.x, level + DECK, at.y), -way.angle(), 90 if stone else 30)
			span.called = "bridge"
			span.stone = stone
			if deep and not frozen:
				span.when_lost = _choke.bind(map, bridge_at, at)
			span.add_block(Vector3(step + 0.02, 0.3, wide), Vector3(0, -0.14, 0))
			if stone:
				for side: float in [-1.0, 1.0]:
					span.add_block(Vector3(step, 1.0, 0.34), Vector3(0, 0.36, side * wide / 2.0))
			var draw := (_draw_stone if stone else _draw_timber).bind(step, wide, i > 0 and not frozen)
			map.give_look(span, "%s bridge %d %d %s" % ["stone" if stone else "timber", roundi(step * 20), roundi(wide * 10), i > 0 and not frozen], draw)


## What falls off a bridge lodges in the river round it, so that people can wade
## across there. Otherwise breaking the only bridge would cut the map in two. It
## reaches out on both sides, because a house may be in the way on one of them.
func _choke(map: BattleMap, bridge: Dictionary, fallen: Vector2) -> void:
	var way: Vector2 = bridge["way"]
	var reach: float = bridge["wide"] / 2.0 + WRECK
	var is_new := false
	for i in map.heights.size():
		var p := map.point_at(i)
		var off: Vector2 = Vector2(p.x, p.z) - bridge["at"]
		var down := absf(off.dot(way.orthogonal()))
		if down > reach or absf(off.dot(way)) > half + 2.0:
			continue
		var bed := level - SHALLOW - 0.8 * smoothstep(reach - 1.0, reach, down)
		if p.y < bed:
			map.heights[i] = bed
			is_new = true
	if is_new:
		map.rebuild_ground(Vector3(bridge["at"].x, 0, bridge["at"].y), half + reach)
		if _surface:
			_surface.queue_free()
			flood(map, _gap, _inland)
	if out(fallen) < 0.5:
		var at := fallen + flow * WRECK / 2.0
		Remains.heap(map, "stones" if bridge["stone"] else "timbers", Transform3D(Basis(Vector3.UP, -flow.angle()), Vector3(at.x, level - SHALLOW, at.y)))


static func _draw_stone(m: Masonry, step: float, wide: float, pier: bool) -> void:
	m.box(Vector3(step, 0.34, wide), Vector3(0, -0.16, 0), Masonry.RUBBLE)
	for side: float in [-1.0, 1.0]:
		m.box(Vector3(step, 0.72, 0.34), Vector3(0, 0.28, side * wide / 2.0), Masonry.RUBBLE)
		var x := -step / 2.0
		while x < step / 2.0 - 0.1:
			var length := minf(m.random(0.42, 0.62), step / 2.0 - x)
			m.block(Vector3(length - 0.03, 0.16, 0.44), Transform3D(Basis(), Vector3(x + length / 2.0, 0.72 + m.random(-0.01, 0.01), side * wide / 2.0)), Masonry.ASHLAR)
			x += length
	if pier:
		# A pier stands in the river between two spans, with a cutwater at each end.
		m.box(Vector3(0.9, 2.6, wide + 0.2), Vector3(-step / 2.0, -1.6, 0), Masonry.RUBBLE)
		for side: float in [-1.0, 1.0]:
			m.block(Vector3(0.64, 2.2, 0.64), Transform3D(Basis(Vector3.UP, PI / 4), Vector3(-step / 2.0, -1.6, side * (wide / 2.0 + 0.1))), Masonry.RUBBLE)


static func _draw_timber(m: Masonry, step: float, wide: float, pier: bool) -> void:
	var planks := roundi(step / 0.32)
	for i in planks:
		var x := (i + 0.5) * step / planks - step / 2.0
		m.beam(Vector3(x, -0.03, -wide / 2.0 - m.random(0, 0.08)), Vector3(x, -0.03, wide / 2.0 + m.random(0, 0.08)), step / planks - 0.02, 0.07, Masonry.OAK, Vector3.UP)
	for side: float in [-1.0, 1.0]:
		var z := side * (wide / 2.0 - 0.25)
		m.beam(Vector3(-step / 2.0, -0.18, z), Vector3(step / 2.0, -0.18, z), 0.18, 0.2)
		m.beam(Vector3(-step / 2.0, 0.85, side * wide / 2.0), Vector3(step / 2.0, 0.85, side * wide / 2.0), 0.08, 0.08)
		m.beam(Vector3(0, -0.1, side * wide / 2.0), Vector3(0, 0.9, side * wide / 2.0), 0.09, 0.09)
		if pier:
			m.limb(Vector3(-step / 2.0, -2.7, z), Vector3(-step / 2.0, -0.05, z), 0.14, 0.12)


## Tufts of sedge along the banks, but not where people cross.
func grow_reeds(map: BattleMap, rng: RandomNumberGenerator) -> void:
	var places: Array[Transform3D] = []
	for i in 420:
		var along := rng.randf_range(-_half_size, _half_size) * 1.1
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var p := middle(along) + across * side * (half + rng.randf_range(-0.9, 0.9))
		# They grow in beds, with open bank between.
		if maxf(absf(p.x), absf(p.y)) > _half_size - 0.4 or sin(along * 0.45 + _turn.x + side) < 0.0 or from_crossing(p) < 0.7:
			continue
		var at := Vector3(p.x, 0, p.y)
		at.y = map.surface_height(at)
		places.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.0, 1.7, 1.0) * rng.randf_range(0.8, 1.3)), at))
	map.add_child(tufts(places, true))


static func tufts(places: Array, sedge: bool) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Masonry.shape("heath %d" % int(sedge), Tackle.heath.bind(sedge))
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = Masonry.material("scenery")
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## How much of a sheet of water shows somewhere, from 0 to 1. See `pour`.
static func _strength(p: Vector3, gap: Callable, inland: Callable) -> float:
	var strength := 1.0 - smoothstep(0.2, 1.4, gap.call(p))
	return strength * smoothstep(-MINGLED, 0.0, inland.call(p)) if inland else strength


## A sheet of water or ice that ends where the ground comes up through it.
## `gap` gives the metres from any place to the water's edge. A river fades into
## whatever it runs into, whose edge is `inland` metres away, and that fades out
## up the river, because either would otherwise end in the squares it is made of.
static func pour(map: BattleMap, gap: Callable, height := 0.0, ice := false, calm := false, current := Vector2.ZERO, inland := Callable()) -> MeshInstance3D:
	const STEP := 1.0
	var vertices := PackedVector3Array()
	var colours := PackedColorArray()
	var normals := PackedVector3Array()
	var half_size := map.half_size
	var top := height + (0.03 if ice else 0.0)
	var count := int(2.0 * half_size / STEP)
	for z in count:
		for x in count:
			var corner := Vector3(x * STEP - half_size, 0, z * STEP - half_size)
			var corners: Array[Vector3] = [corner, corner + Vector3(STEP, 0, 0), corner + Vector3(STEP, 0, STEP), corner + Vector3(0, 0, STEP)]
			if corners.all(func(p: Vector3) -> bool: return gap.call(p) > 1.5 or inland and inland.call(p) < -MINGLED):
				continue
			for k: int in [0, 1, 2, 0, 2, 3]:
				var p := corners[k]
				var deep_here: float = -gap.call(p) * 0.2 if ice else height - map.ground_height(p)
				vertices.append(p + Vector3.UP * top)
				normals.append(Vector3.UP)
				colours.append(Color((deep_here + 0.2) / 3.0, _strength(p, gap, inland), 0))
	# At the edges of the map it goes on down to the bed, like the side of a tank.
	for side: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var along := Vector3.UP.cross(side)
		for i in count:
			var ends: Array[Vector3] = [side * half_size + along * (i * STEP - half_size), side * half_size + along * ((i + 1) * STEP - half_size)]
			if not ice and ends.any(func(p: Vector3) -> bool: return map.ground_height(p) < height) and ends.any(func(p: Vector3) -> bool: return gap.call(p) < 1.5):
				for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
					var p := ends[int(k.x)]
					var bed := minf(map.ground_height(p) - height, 0.0)
					vertices.append(p + Vector3.UP * (height + bed * k.y))
					normals.append(side)
					colours.append(Color((2.4 if bed < -0.3 else -bed * 8.0) / 3.0 + 0.067, _strength(p, gap, inland), 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	var mesh := ArrayMesh.new()
	# Colours only hold 0 to 1, so the shaders scale the depths back up.
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var surface := MeshInstance3D.new()
	surface.mesh = mesh
	surface.material_override = Masonry.material("ice" if ice else "sea")
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if calm:
		surface.set_instance_shader_parameter("calm", 1.0)
	if current:
		surface.set_instance_shader_parameter("current", current)
	map.add_child(surface)
	return surface

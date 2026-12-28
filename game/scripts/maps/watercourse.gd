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
## How far a bank slopes, and how far the ground is levelled round a crossing.
const BANK := 4.5
const APPROACH := 7.0
## The top of a bridge above the water.
const DECK := 0.9
## The most that a river turns from running along the map or across it.
const TILT := 0.17
const FORD := 2.0
## Room between a bridge and a ford, and between either and the edge of the map.
const APART := Vector2(10.0, 15.0)
const EDGE := 7.0
## The least land on the far side of it.
const BEYOND := 3.5
const SPAN := 2.6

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
var _offset := 0.0
var _turn := Vector2.ZERO
var _half_size := 0.0


## `river` is from Lie. Its near bank is `gap` metres from the heart.
func _init(river: Dictionary, heart: Vector2, gap: float, half_size: float, rng: RandomNumberGenerator) -> void:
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
	_offset = minf(heart.dot(across) + gap + half, half_size - half - BEYOND)
	_turn = Vector2(rng.randf(), rng.randf()) * TAU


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
	var along := p.dot(flow)
	return absf(_over(p)) - half * (1.0 + 0.10 * sin(along * 0.23 + _turn.y))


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
		return lerpf(level - (0.04 if frozen else 0.0), maxf(height, level + WADING), smoothstep(0.0, slope, gap))
	if frozen:
		return level - 0.04
	var bed := SHALLOW
	if deep:
		bed = lerpf(SHALLOW, DEEP, smoothstep(FORD, FORD + 1.8, to_ford))
	return level - bed * smoothstep(0.0, minf(half * 0.6, 1.5), -gap)


# --- Crossings ---

## Bridges the river wherever a way goes over it. `is_open` says whether there
## is nothing else at a place, such as the sea. No two are closer than `apart`.
func bridge_for(way: PackedVector2Array, wide: float, stone: bool, is_open: Callable, apart := 7.0) -> void:
	for i in range(1, way.size()):
		var before := _over(way[i - 1])
		var after := _over(way[i])
		if signf(before) == signf(after):
			continue
		var at := way[i - 1].lerp(way[i], before / (before - after))
		if maxf(absf(at.x), absf(at.y)) > _half_size - 2.0 or not is_open.call(at) or bridges.any(func(other: Dictionary) -> bool: return other["at"].distance_to(at) < apart):
			continue
		var line := way[i - 1].direction_to(way[i])
		if absf(line.dot(across)) < 0.8:
			line = (line + across * signf(line.dot(across)) * 1.2).normalized()
		bridges.append({"at": middle(at.dot(flow)), "way": line, "wide": wide, "stone": stone})


## Makes sure that there are at least two ways over deep water, one of which
## can't be broken.
func finish_crossings(near: Vector2, is_open: Callable, rng: RandomNumberGenerator) -> void:
	if frozen:
		return
	if bridges.is_empty():
		for shift: float in [0.0, 5.0, -5.0, 10.0, -10.0, 15.0, -15.0, 20.0, -20.0]:
			var at := middle(near.dot(flow) + shift)
			if is_open.call(at) and maxf(absf(at.x), absf(at.y)) < _half_size - EDGE:
				bridges.append({"at": at, "way": across, "wide": 2.2, "stone": false})
				break
	if not deep:
		return
	var from: float = bridges[0]["at"].dot(flow) if bridges else near.dot(flow)
	var gap := rng.randf_range(APART.x, APART.y) * (1.0 if rng.randf() < 0.5 else -1.0)
	# The free place nearest to the one that luck chose.
	var best := INF
	for along in range(-int(_half_size), int(_half_size) + 1):
		var at := middle(along)
		var off := absf(along - from - gap)
		if off < best and maxf(absf(at.x), absf(at.y)) < _half_size - FORD * 2.0 and is_open.call(at) and _from_bridge(at) > FORD * 2.0:
			best = off
			fords.assign([at])


## Whether nothing should stand here, because it is wet or on the way across.
func is_in_the_way(p: Vector2, room := 1.5) -> bool:
	var gap := out(p)
	return gap < room or gap < 6.0 and minf(_from_bridge(p), _from_ford(p) - FORD) < room


# --- What is seen ---

## Adds the bridges to a map as pieces that can be broken.
func build_bridges(map: BattleMap) -> void:
	for bridge_at in bridges:
		var way: Vector2 = bridge_at["way"]
		var long := (half * 1.1 + 1.3) * 2.0 / maxf(absf(way.dot(across)), 0.5)
		var count := maxi(ceili(long / SPAN), 2)
		var step := long / count
		var wide: float = bridge_at["wide"]
		var stone: bool = bridge_at["stone"]
		for i in count:
			var at: Vector2 = bridge_at["at"] + way * (i - (count - 1) / 2.0) * step
			var span := map.props.add(Vector3(at.x, level + DECK, at.y), -way.angle(), 90 if stone else 30)
			span.called = "bridge"
			span.stone = stone
			span.add_block(Vector3(step + 0.02, 0.3, wide), Vector3(0, -0.14, 0))
			if stone:
				for side: float in [-1.0, 1.0]:
					span.add_block(Vector3(step, 1.0, 0.34), Vector3(0, 0.36, side * wide / 2.0))
			var draw := (_draw_stone if stone else _draw_timber).bind(step, wide, i > 0 and not frozen)
			map.give_look(span, "%s bridge %d %d %s" % ["stone" if stone else "timber", roundi(step * 20), roundi(wide * 10), i > 0 and not frozen], draw)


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
		if maxf(absf(p.x), absf(p.y)) > _half_size - 0.4 or sin(along * 0.45 + _turn.x + side) < 0.0 or minf(_from_bridge(p), _from_ford(p) - FORD) < 0.7:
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


## A sheet of water or ice that ends where the ground comes up through it.
## `gap` gives the metres from any place to the water's edge.
static func pour(map: BattleMap, gap: Callable, height := 0.0, ice := false, calm := false, current := Vector2.ZERO) -> void:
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
			if corners.all(func(p: Vector3) -> bool: return gap.call(p) > 1.5):
				continue
			for k: int in [0, 1, 2, 0, 2, 3]:
				var p := corners[k]
				var deep_here: float = -gap.call(p) * 0.2 if ice else height - map.ground_height(p)
				vertices.append(p + Vector3.UP * top)
				normals.append(Vector3.UP)
				colours.append(Color((deep_here + 0.2) / 3.0, 0, 0))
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
					colours.append(Color((2.4 if bed < -0.3 else -bed * 8.0) / 3.0 + 0.067, 0, 0))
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

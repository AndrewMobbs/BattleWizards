class_name CountryMap
extends BattleMap
## Open country laid out from a seed: a farm in its fields, or wild land with a
## ruin or standing stones. The same seed always gives the same land.

## How much higher the land lies where there is water to look down on.
const RISE := 1.7
## Where the rivers are frozen when anybody fights there.
const FROZEN := ["mountain"]
## A road that leaves this much to the south is the track that the squad came by.
const SOUTHWARD := 0.75
## How far out from the middle of the yard, and how far south of it, a road
## clears the houses.
const ROUND := Vector2(13.0, 8.0)
## Metres between stretches of field wall.
const WALL_STEP := 2.4
## Buildings nearer than this stand on the same level, because there is no room
## for a bank between them.
const SHARED_YARD := 3.0

## Which of Livestock.FARMS and WILDS suits the country round here.
var country := "lowland"
var wild := false
## Pens for sheep, each with a place and a radius. Nobody waits for a battle in one.
var folds: Array[Dictionary] = []
var _seed := 0
var _rng := RandomNumberGenerator.new()
## Where the farmyard, the ruin or the stones are.
var _heart := Vector3.ZERO
## How the land rolls: lengths, heights and offsets of its waves.
var _slope := Vector2.ZERO
var _waves: Array[Vector4] = []
var _bend := 0.0
## See Lie. It is empty for places that aren't on the county map.
var lie := {}
## The roads to other places, from where they leave the track to the map's edge.
var roads: Array[PackedVector2Array] = []
## The way in from the south, if it turns aside to cross a river.
var _track := PackedVector2Array()
## What there is besides a river: "sea", "lake" or "ice", or nothing.
var water := ""
## A lake or pond.
var _pool := Vector3.ZERO
var _pool_size := 0.0
var _cut := 0.0
## Decides about rivers and roads, so that places without any stay as they were.
var _luck := RandomNumberGenerator.new()


func _init(from_seed: int, is_wild: bool, of_country := "lowland", of_lie := {}) -> void:
	_seed = from_seed
	lie = of_lie
	_luck.seed = hash([from_seed, "water"])
	_rng.seed = from_seed
	wild = is_wild
	if of_country in Livestock.FARMS:
		country = of_country


## See BattleMap.layout. This one is for the farms and wild land of the tamer counties.
static func layout() -> int:
	return 3


func heart() -> Vector3:
	return _heart


func squad_start() -> Array[Vector3]:
	return _ashore(super())


## The squad's places, moved over together until they are all clear of the river.
func _ashore(places: Array[Vector3]) -> Array[Vector3]:
	if river == null or river.across.x == 0.0:
		return places
	for i in 24:
		if places.all(func(p: Vector3) -> bool: return river.out(Vector2(p.x, p.z)) > 2.5):
			break
		for k in places.size():
			places[k].x -= signf(river.across.x) * 0.5
	return places


func is_post(p: Vector3) -> bool:
	return not folds.any(func(fold: Dictionary) -> bool: return Vector2(fold["at"].x - p.x, fold["at"].z - p.z).length() < fold["radius"]) \
			and _shore(p) > 0.5 and _from_bogs(p) > 0.5


## Metres from the water's edge, where there is any.
func how_far_inland(p: Vector3) -> float:
	if _pool_size == 0.0:
		return INF
	var off := Vector2(p.x - _pool.x, p.z - _pool.z)
	return off.length() - _pool_size * (1.0 + 0.16 * sin(off.angle() * 2.0 + _cut) + 0.08 * sin(off.angle() * 5.0))


## The same with any river.
func _shore(p: Vector3) -> float:
	return minf(how_far_inland(p), river.out(Vector2(p.x, p.z))) if river else how_far_inland(p)


## Whether all the water here is under ice.
func is_frozen() -> bool:
	return river.frozen if river else water == "ice"


func _from_bogs(p: Vector3) -> float:
	return bogs.reduce(func(least: float, bog: Dictionary) -> float: return minf(least, Paths.from_stretch(p, bog["at"], bog["along"]) - bog["radius"]), INF)


# --- Layout ---

func _plan_buildings() -> void:
	_slope = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.02, 0.07)
	for i in 3:
		_waves.append(Vector4(_rng.randf_range(0.10, 0.22), _rng.randf_range(0.10, 0.22), _rng.randf() * TAU, _rng.randf_range(0.4, 1.1 if wild else 0.7)))
	_bend = _rng.randf_range(-1.0, 1.0)
	_heart = Vector3(_rng.randf_range(-4, 4), 0, _rng.randf_range(-5, -1))
	if "lake" in lie:
		water = "lake"
		var way: Vector2 = lie["lake"]
		if "river" in lie:
			# At the end of the river, or it would take up two sides of the map.
			way = Watercourse.side_of(lie["river"])
		_cut = _luck.randf() * TAU
		_pool_size = _luck.randf_range(10.0, 12.0)
		_pool = _heart + Vector3(way.x, 0, minf(way.y, 0.3)).normalized() * (_pool_size + 11.0)
	_lay_water(5.5, 14.5, 10.5)
	if wild:
		if _rng.randf() < 0.6:
			_cottage(_heart, _rng.randf() * TAU).ground = Building.Walls.RUBBLE
		return
	# A smallholding: one house, one barn and perhaps a stable or a cow house,
	# round a yard that is open to the south.
	var turn := _rng.randf_range(-0.2, 0.2)
	var house_side := _rng.randi() % 3
	var barn_side := (house_side + 1 + _rng.randi() % 2) % 3
	for side in 3:
		var facing: float = turn + [0.0, PI / 2, -PI / 2][side]
		var out := Vector3.FORWARD.rotated(Vector3.UP, facing)
		if side == house_side:
			if _rng.randf() < 0.5:
				_farmhouse(_heart + out * 8.5, facing)
			else:
				_cottage_of_cob(_heart + out * 8.0, facing)
			main_building = buildings.size() - 1
		elif side == barn_side:
			_barn(_heart + out * 8.5, facing)
		elif _rng.randf() < 0.65:
			_stable(_heart + out * 7.5, facing)


## Puts a building with its front towards the yard.
func _put(building: Building, middle: Vector3, facing: float) -> Building:
	var basis := Basis(Vector3.UP, facing + _rng.randf_range(-0.08, 0.08))
	var at := middle - basis * Vector3(building.bays.x, 0, building.bays.y)
	at.y = _natural_height(middle)
	building.settle_at(Transform3D(basis, at))
	for other in buildings:
		if _gap_between(building, other) < SHARED_YARD:
			at.y = other.place.origin.y
			building.settle_at(Transform3D(basis, at))
			break
	building.wash = [Color.WHITE, Color("f0dab0"), Color("eed2c2"), Color("f4f4ee")][_rng.randi() % 4]
	building.timber = [Color.WHITE, Color("5c544e"), Color("c8c4ba")][_rng.randi() % 3]
	building.roof_tint = [Color.WHITE, Color(0.70, 0.78, 0.82)][_rng.randi() % 2]
	buildings.append(building)
	return building


## Metres between the walls of two buildings that don't overlap.
static func _gap_between(a: Building, b: Building) -> float:
	var gap := INF
	for corner: Vector3 in [Vector3.ZERO, Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 1)]:
		gap = minf(gap, b.distance_to(a.place * (corner * Vector3(a.size().x, 0, a.size().y))))
		gap = minf(gap, a.distance_to(b.place * (corner * Vector3(b.size().x, 0, b.size().y))))
	return gap


## Two storeys, but only 8 m long.
func _farmhouse(middle: Vector3, facing: float) -> void:
	var home := TownHouse.new()
	home.bays = Vector2i(4, 3)
	home.called = "farmhouse"
	home.doors = [Vector2i(Building.Side.FRONT, _rng.randi_range(1, 2)), Vector2i(Building.Side.RIGHT, home.bays.y - 1)]
	home.chimney = Building.Side.LEFT
	if _rng.randf() < 0.3:
		home.ground = Building.Walls.RUBBLE
	_put(home, middle, facing)
	home.suit("farmhouse", _taste(home))


## Limewashed earth on a stone foot, under thatch.
func _cottage_of_cob(middle: Vector3, facing: float) -> void:
	var home := Croft.new("limed")
	home.bays = Vector2i(_rng.randi_range(4, 5), 2)
	home.called = "cottage"
	home.roped = false
	home.doors = [Vector2i(Building.Side.FRONT, _rng.randi_range(1, 2)), Vector2i(Building.Side.BACK, 1)]
	home.chimney = Building.Side.LEFT
	_put(home, middle, facing)


## Three bays of boards and thatch, with doors opposite each other so that the
## wind blows through where corn is threshed.
func _barn(middle: Vector3, facing: float) -> void:
	var barn := Croft.new("barn")
	barn.bays = Vector2i(_rng.randi_range(4, 5), 3)
	barn.called = "barn"
	var way := _rng.randi_range(1, 2)
	barn.doors = [Vector2i(Building.Side.FRONT, way), Vector2i(Building.Side.BACK, way)]
	_put(barn, middle, facing)


## Room for a horse and a cow or two, with hay above them.
func _stable(middle: Vector3, facing: float) -> void:
	var stable := Croft.new("barn")
	stable.bays = Vector2i(3, 2)
	stable.called = "stable"
	stable.doors = [Vector2i(Building.Side.FRONT, _rng.randi_range(0, 2))]
	_put(stable, middle, facing)


func _cottage(middle: Vector3, facing: float) -> Building:
	var cottage := TownHouse.new()
	cottage.bays = Vector2i(_rng.randi_range(3, 4), 3)
	cottage.called = "cottage"
	cottage.storeys = 1
	cottage.floors = false
	cottage.doors = [Vector2i(Building.Side.FRONT, 1)]
	cottage.chimney = Building.Side.RIGHT
	_put(cottage, middle, facing)
	cottage.suit("cottage", _taste(cottage))
	return cottage


## How a house looks, from where it stands, so that nothing else depends on it.
static func _taste(home: Building) -> float:
	return (hash(Vector2i(roundi(home.place.origin.x), roundi(home.place.origin.z))) % 1000) / 1000.0


## The river's marshes, once it is known where the houses and roads are.
func _lay_out_plots() -> void:
	super()
	# Where even still water freezes, so does wet ground.
	if river and snowfall == 0.0:
		RiverMarsh.lay(self, hash([_seed, "marsh"]), func(p: Vector2) -> float: return _natural_height(Vector3(p.x, 0, p.y)))


# --- Ground ---

func _natural_height(p: Vector3) -> float:
	var height := p.x * _slope.x + p.z * _slope.y
	for wave in _waves:
		height += sin(p.x * wave.x + p.z * wave.y * 0.6 + wave.z) * cos(p.z * wave.y - wave.z) * wave.w
	return _watered(p, height)


## Lays a river along one side of the place and roads out of it. The heart moves
## up to `shift` metres away from the river, whose bank is `gap` from it, or
## `south` if it runs between the heart and the squad.
func _lay_water(shift: float, gap: float, south: float) -> void:
	var is_open := func(p: Vector2) -> bool: return how_far_inland(Vector3(p.x, 0, p.y)) > 5.0
	if "river" in lie:
		var here := _river_here()
		var side := Watercourse.side_of(here)
		if side.x:
			_heart.x = -shift * side.x if shift else _heart.x
		elif side.y > 0.0:
			_heart.z = minf(_heart.z, -6.0)
		else:
			_heart.z = maxf(_heart.z, gap + Watercourse.half_of(here) * 2.0 + Watercourse.BEYOND - half_size)
		river = Watercourse.new(here, Vector2(_heart.x, _heart.z), south if side.y > 0.0 else gap, half_size, _luck)
		river.frozen = country in FROZEN
		if _pool_size:
			_pool = river.place_for_pool(_pool, _pool_size, _heart, how_far_inland, river.frozen == (water == "ice"))
	if river or _pool_size:
		tide = 0.0
		deepest = -Watercourse.WADING
	var ways: Array = lie.get("roads", [])
	var in_from_south := PackedVector2Array()
	for i in 25:
		in_from_south.append(_track_at(lerpf(_heart.z, half_size, i / 24.0)))
	for way: Vector2 in ways:
		if way.y < SOUTHWARD:
			roads.append(_dry_road(way, in_from_south))
	if river == null:
		return
	var is_road := ways.any(func(way: Vector2) -> bool: return way.y >= SOUTHWARD)
	var stone := country not in OutlandMap.LANDS
	for i in roads.size():
		roads[i] = river.bridge_for(roads[i], 3.6, stone, is_open)
	# People on foot go round by any other crossing that isn't far.
	var track := river.bridge_for(in_from_south, 3.6, stone, is_open) if is_road else river.path_for(in_from_south, is_open)
	if track != in_from_south:
		_track = track
	# South of the houses, which may stand close to the bank.
	river.finish_crossings(Vector2(_heart.x, _heart.z + 9.0), is_open)


## The river as Lie has it.
func _river_here() -> Dictionary:
	return lie["river"]


## A road as near to its true direction as the sea and the lakes allow.
func _dry_road(way: Vector2, track: PackedVector2Array) -> PackedVector2Array:
	var road := PackedVector2Array()
	for turned: float in [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9, 1.3, -1.3]:
		road = _road_out(way.rotated(turned), track)
		if Array(road).all(func(p: Vector2) -> bool: return how_far_inland(Vector3(p.x, 0, p.y)) > 3.0):
			break
	return road


## A road that leaves the track just south of the houses, and goes round them.
func _road_out(way: Vector2, track: PackedVector2Array) -> PackedVector2Array:
	var middle := Vector2(_heart.x, _heart.z)
	var road := PackedVector2Array()
	for p in track:
		road = [p]
		if p.y > _heart.z + ROUND.y:
			break
	if way.y < 0.1:
		var side := signf(way.x)
		if absf(way.x) < 0.45 and river and river.across.x:
			side = -signf(river.across.x)
		road.append(middle + Vector2(side * ROUND.x, ROUND.y))
		if way.y < -0.35:
			road.append(middle + Vector2(side * (ROUND.x + 1.5), -3.0))
	var at := road[-1]
	while maxf(absf(at.x), absf(at.y)) < half_size:
		at += way * 2.0
		road.append(at + way.orthogonal() * sin(road.size() * 0.55 + _bend * 3.0) * 0.5)
	return road


## Metres from the nearest road, not counting the track from the south.
func _from_roads(p: Vector3) -> float:
	var nearest := INF
	var at := Vector2(p.x, p.z)
	for road in roads:
		nearest = minf(nearest, Paths.metres_from(at, road))
	return nearest


## The land above whatever water there is, and the bed below it.
func _watered(p: Vector3, height: float) -> float:
	if river == null and _pool_size == 0.0:
		return height
	height = maxf(height + RISE, 0.55)
	if _pool_size > 0.0:
		var inland := how_far_inland(p)
		height = maxf(lerpf(inland * (0.10 if inland > 0.0 else 0.20), height, smoothstep(2.5, 9.0, inland)), -2.6)
	return _with_river(p, height)


## The river cut into the land. Its channel runs on into a lake or the sea, but
## its banks don't.
func _with_river(p: Vector3, height: float) -> float:
	if river == null:
		return height
	var cut := river.carve(Vector2(p.x, p.z), height)
	return lerpf(minf(cut, height), cut, smoothstep(0.0, 5.0, how_far_inland(p)))


## The way in from the south, to the heart of the place.
func metres_from_track(p: Vector3) -> float:
	var road := _from_roads(p) if roads else INF
	if p.z < _heart.z:
		return road
	return minf(road, Paths.metres_from(Vector2(p.x, p.z), _track) if _track else absf(p.x - _track_at(p.z).x))


## Where the track is, that far south.
func _track_at(z: float) -> Vector2:
	var way := (z - _heart.z) / (half_size - _heart.z)
	return Vector2(lerpf(_heart.x, 0.0, way) + sin(way * PI * 2.0) * 2.5 * _bend, z)


func _ground_cover(p: Vector3, normal: Vector3) -> Color:
	var bank := smoothstep(0.12, 0.35, 1.0 - normal.y)
	var yard := 1.0 - smoothstep(0.3, 2.2, distance_to_house(p))
	if not wild:
		var middle := Vector2(p.x - _heart.x, p.z - _heart.z).length() + sin(p.x * 1.1) * 0.5 + cos(p.z * 0.9) * 0.5
		yard = maxf(yard, 1.0 - smoothstep(4.0, 6.5, middle))
	var path := (1.0 - smoothstep(0.4, 1.6, metres_from_track(p))) * (0.5 if wild else 1.0)
	if roads:
		path = maxf(path, 1.0 - smoothstep(1.0, 2.1, _from_roads(p)))
	if river or _pool_size:
		bank = maxf(bank, 1.0 - smoothstep(0.0, 1.0, _shore(p)))
	return Color(maxf(bank, maxf(yard, path)), smoothstep(-0.4 if wild else -0.1, 1.2, _patches(p, Vector2(_waves[0].z, _waves[1].z))), 0.0)


## Gravel along the water, and in the fords, but none in a marsh.
func _wild_cover(p: Vector3, normal: Vector3) -> Color:
	return Color(0, 0, _gravel(p), 0) if river or _pool_size else super(p, normal)


func _gravel(p: Vector3) -> float:
	return (1.0 - smoothstep(0.2, 1.5, _shore(p) + _patches(p) * 0.3)) * smoothstep(-0.4, 0.8, _from_bogs(p))


# --- Scenery ---

## The water itself, and everything that crosses it or grows in it. These are
## the first pieces of a map, if it has any.
func _flood(placed: Array[Vector3]) -> void:
	# The ice of a frozen river and pond is all one sheet.
	var is_one := water == "ice" and river != null and river.frozen
	if water and not is_one:
		Watercourse.pour(self, how_far_inland, 0.0, water == "ice", water == "lake")
	if river:
		if is_one:
			river.flood(self, _shore)
		else:
			river.flood(self, func(p: Vector3) -> float: return river.out(Vector2(p.x, p.z)), how_far_inland)
		river.build_bridges(self)
		if not river.frozen:
			river.grow_reeds(self, _luck)
	if "fen" in lie or "bog" in lie:
		_bogs(placed, _luck.randi_range(5, 6), _luck, 80)


func _scatter_props() -> void:
	var placed: Array[Vector3] = []
	_flood(placed)
	if wild:
		if buildings.is_empty():
			_stone_circle(placed)
		else:
			_fall_to_ruin(buildings[0])
		_copses(placed, _rng.randi_range(4, 6), 10)
		_strew(placed, 14, true)
		Livestock.new(self, _seed, placed).roam(country, "")
		return
	Livestock.new(self, _seed, placed).stock(country, buildings[main_building])
	_yard(placed)
	_field_walls(placed)
	_copses(placed, _rng.randi_range(2, 3) + int(country == "forest"), 6)
	_strew(placed, 7, false)
	props.clear_doorways(func(p: Vector3) -> bool: return is_free(placed, p, 3.2))


## What else a smallholding has lying about it: hay, dung, firewood, bees
## and kale.
func _yard(placed: Array[Vector3]) -> void:
	for building in buildings:
		if building == buildings[main_building]:
			_against(placed, building, "woodpile", "woodpile", 20, Vector3(2.4, 1.3, 0.7), Tackle.woodpile, "timbers")
			_kale(placed, building)
			if _rng.randf() < 0.6:
				_against(placed, building, "skeps", "beehives", 8, Vector3(2.1, 1.1, 0.5), Farmyard.skeps, "timbers")
		elif building.called == "stable":
			_against(placed, building, "dung heap", "dung heap", 20, Vector3(2.0, 0.9, 1.8), Farmyard.dung_heap, "sods")
		else:
			_against(placed, building, "rick", "hayrick", 15, Vector3(1.9, 2.0, 1.9), Farmyard.rick, "")
	for i in 40:
		var p := _heart + Vector3(_rng.randf_range(2.5, 5.0), 0, 0).rotated(Vector3.UP, _rng.randf() * TAU)
		if _rng.randf() < 0.02 or distance_to_house(p) < 2.2 or metres_from_track(p) < 1.8 or placed.any(func(other: Vector3) -> bool: return Vector2(other.x - p.x, other.z - p.z).length() < 2.6):
			continue
		props.cart(on_ground(placed, p), _rng.randf() * TAU)
		break


## Puts something behind a building or at the end of it, away from its doors.
func _against(placed: Array[Vector3], building: Building, named: String, known_as: String, hp: int, size: Vector3, draw: Callable, remains: String) -> void:
	var extent := building.size()
	for i in 30:
		var off := 1.3 + size.z / 2
		var end := _rng.randf() < 0.4
		var local := Vector3(extent.x + off, 0, _rng.randf() * extent.y) if end else Vector3(_rng.randf() * extent.x, 0, -off)
		var at := building.place * local
		if distance_to_house(at) < off - 0.4 or not is_dry(at) or maxf(absf(at.x), absf(at.z)) > half_size - 3.0 or building.doors.any(func(door: Vector2i) -> bool: return Vector2(building.section_at(door.x, door.y, 0.0).origin.x - at.x, building.section_at(door.x, door.y, 0.0).origin.z - at.z).length() < 3.2) \
				or placed.any(func(other: Vector3) -> bool: return Vector2(other.x - at.x, other.z - at.z).length() < size.x / 2 + 1.6):
			continue
		put_thing(on_ground(placed, at), building.place.basis.get_euler().y + (PI / 2 if end else 0.0), named, known_as, hp, size, draw, remains)
		return


## A bed of kale in the sun. See Props.clear_doorways.
func _kale(placed: Array[Vector3], home: Building) -> void:
	for i in 30:
		var at := home.place * Vector3(_rng.randf_range(-6, home.size().x + 6), 0, _rng.randf_range(-6, home.size().y))
		if not is_free(placed, at, 3.2):
			continue
		props.kale(on_ground(placed, at), home.place.basis.get_euler().y, i % 2)
		return


## A prop with one block to shelter behind. The name says how it is drawn.
func put_thing(at: Vector3, turn: float, named: String, known_as: String, hp: int, size: Vector3, draw: Callable, remains := "", kinds := 2) -> Piece:
	if at == Vector3.INF:
		return null
	var thing := props.add(at, turn, hp)
	thing.called = known_as
	thing.remains = remains
	thing.add_block(size, Vector3(0, size.y / 2 - 0.15, 0))
	thing.add_look(Masonry.shape("%s %d" % [named, pieces.size() % kinds], draw), Masonry.material("scenery"))
	return thing


## Whether something could stand here without blocking a way or a building.
func is_free(placed: Array[Vector3], p: Vector3, gap: float) -> bool:
	return maxf(absf(p.x), absf(p.z)) < half_size - 2.5 and p.z < 16.5 and distance_to_house(p) > 2.5 and metres_from_track(p) > 2.0 and is_dry(p) \
			and (wild or Vector2(p.x - _heart.x, p.z - _heart.z).length() > 6.0) \
			and not placed.any(func(other: Vector3) -> bool: return Vector2(other.x - p.x, other.z - p.z).length() < gap)


## Whether there is no water here, or a way over it.
func is_dry(p: Vector3) -> bool:
	return how_far_inland(p) > 1.5 and (river == null or not river.is_in_the_way(Vector2(p.x, p.z))) and _from_bogs(p) > 0.8


## Pools of mire, which slow people down.
func _bogs(placed: Array[Vector3], count: int, luck: RandomNumberGenerator, most_tries := 20) -> void:
	var reach := half_size - 6.0
	for i in count:
		for tries in most_tries:
			var radius := luck.randf_range(2.2, 4.0)
			var p := Vector3(luck.randf_range(-reach, reach), 0, luck.randf_range(2.0 - reach, half_size - 14.0))
			if is_free(placed, p, radius + 1.5) and distance_to_house(p) > radius + 3.5 and metres_from_track(p) > radius + 1.0 and _shore(p) > radius + 1.0 and p.distance_to(_heart) > radius + 7.0 \
					and (river == null or not river.is_in_the_way(Vector2(p.x, p.z), radius + 1.0)):
				bogs.append({"at": on_ground([] as Array[Vector3], p), "along": Vector3.ZERO, "radius": radius})
				break


func on_ground(placed: Array[Vector3], p: Vector3) -> Vector3:
	placed.append(p)
	p.y = ground_height(p)
	return p


## Straight runs of dry stone wall across the fields, with gaps to walk through.
func _field_walls(placed: Array[Vector3]) -> void:
	for run in _rng.randi_range(3, 4):
		var turn := (_rng.randi() % 2) * PI / 2 + _rng.randf_range(-0.2, 0.2)
		var along := Vector3.RIGHT.rotated(Vector3.UP, turn)
		var from := Vector3(_rng.randf_range(-14, 14), 0, _rng.randf_range(-16, 14))
		var gap := _rng.randi_range(2, 4)
		for i in range(-4, 5):
			var p := from + along * i * WALL_STEP
			if posmod(i, gap + 2) != gap and is_free(placed, p, WALL_STEP - 0.1):
				props.low_wall(on_ground(placed, p), turn)


func _copses(placed: Array[Vector3], count: int, trees: int) -> void:
	for copse in count:
		var middle := Vector3(_rng.randf_range(-20, 20), 0, _rng.randf_range(-20, 14))
		for i in trees:
			var p := middle + Vector3(6.0 * sqrt(_rng.randf()), 0, 0).rotated(Vector3.UP, _rng.randf() * TAU)
			if is_free(placed, p, 2.6):
				props.tree(on_ground(placed, p), _rng.randf_range(0.85, 1.25))


func _strew(placed: Array[Vector3], count: int, stones: bool) -> void:
	for i in count:
		var p := Vector3(_rng.randf_range(-20, 20), 0, _rng.randf_range(-20, 16))
		if not is_free(placed, p, 3.0):
			continue
		if stones or _rng.randf() < 0.4:
			props.boulder(on_ground(placed, p), _rng.randf() * TAU)
		else:
			props.tree(on_ground(placed, p), _rng.randf_range(0.85, 1.25))


func _stone_circle(placed: Array[Vector3]) -> void:
	var count := _rng.randi_range(8, 10)
	for i in count:
		if _rng.randf() < 0.15:
			continue
		var turn := TAU * i / count
		var p := _heart + Vector3(sin(turn), 0, cos(turn)) * 6.0
		var stone := props.add(on_ground(placed, p), turn + _rng.randf_range(-0.2, 0.2), 90)
		stone.remains = "stones"
		stone.called = "standing stone"
		stone.add_block(Vector3(1.1, 2.6, 0.7), Vector3(0, 1.0, 0))
		stone.add_look(Masonry.shape("standing stone %d" % (i % 4), _draw_standing_stone), Masonry.material("scenery"))


func _draw_standing_stone(m: Masonry) -> void:
	m.boulder(Vector3(m.random(1.1, 1.4), m.random(4.2, 5.2), m.random(0.75, 0.95)), Vector3(m.random(-0.08, 0.08), 0.3, 0), Masonry.ROCK)


## Long empty: the roof has gone, and part of the walls.
func _fall_to_ruin(building: Building) -> void:
	var gone: Array[Piece] = []
	for piece in pieces:
		if piece.building != building:
			continue
		var is_wall := piece.remains != ""
		if not is_wall and piece.support or is_wall and _rng.randf() < 0.3:
			gone.append(piece)
	remove(gone)

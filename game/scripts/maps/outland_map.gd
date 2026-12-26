class_name OutlandMap
extends CountryMap
## The north and the wild west, laid out from a seed. People live in villages
## of turf and stone, most of them by the sea. Everywhere else belongs to older
## things, and each kind has a lair of its own.

## snow: how much of the ground it covers. sea: whether villages stand on a
## shore. heath: how much heather grows. sky: see BattleMap.sky.
const LANDS := {
	"waste": {"snow": 0.62, "sea": true, "heath": 0.45, "pines": 3, "make": "turf",
			"sky": {"sun": Color("ffe6cc"), "energy": 1.15, "tilt": -0.52, "top": Color("7088a6"), "horizon": Color("ccd2d8"), "back": Color("8695a4"), "mist": Color("a9b7c6"), "thick": 0.0014}},
	"mountain": {"snow": 0.86, "sea": false, "heath": 0.3, "pines": 6, "make": "turf",
			"sky": {"sun": Color("e8ecf6"), "energy": 1.1, "tilt": -0.60, "top": Color("7d8fa6"), "horizon": Color("d3d9e0"), "back": Color("93a0ae"), "mist": Color("b9c4d0"), "thick": 0.0024}},
	"coast": {"snow": 0.0, "sea": true, "heath": 0.38, "pines": 0, "make": "stone",
			"sky": {"sun": Color("fff0d2"), "energy": 1.25, "tilt": -0.66, "top": Color("6d8598"), "horizon": Color("c8cdc6"), "back": Color("6f7f86"), "mist": Color("9fb0b2"), "thick": 0.0012}},
	"moor": {"snow": 0.0, "sea": false, "heath": 0.80, "pines": 1, "make": "stone",
			"sky": {"sun": Color("f8e4c6"), "energy": 1.35, "tilt": -0.56, "top": Color("66727f"), "horizon": Color("b3b4ae"), "back": Color("626a6c"), "mist": Color("8d9694"), "thick": 0.0024}},
}
## What each creature's home ground has: water ("sea", "lake" or "ice"), and a
## landmark at its heart.
const LAIRS := {
	"nuckelavee": {"water": "sea", "mark": "wreck", "house": "empty"},
	"lindworm": {"water": "sea", "mark": "bones", "stony": true},
	"kelpie": {"water": "lake", "mark": "ford", "driftwood": true},
	"cu_sith": {"water": "", "mark": "circle"},
	"redcap": {"water": "", "mark": "tower", "house": "tower"},
	"varg": {"water": "ice", "mark": "den", "boulders": 5},
	"draugr": {"water": "", "mark": "barrow", "ground": "mound"},
	"troll": {"water": "", "mark": "stairs", "ground": "stairs", "boulders": 6},
}
## Metres of beach between the water and the grass.
const BEACH := 7.0
## How far the sea reaches in from the edge of the map.
const SEA := 12.0
const RISE := 1.7

var land := "waste"
## Which creature lives here, or nothing if people do.
var lair := ""
## Its entry in LAIRS, or empty in a village.
var home := {}
var water := ""
## Which side the sea is on, -1 for the west.
var coast := -1.0
var _pool := Vector3.ZERO
var _pool_size := 0.0
var _cut := 0.0


func _init(from_seed: int, of_land: String, of_lair := "") -> void:
	super(from_seed, of_lair != "")
	chunks = 4
	craggy = true
	land = of_land
	lair = of_lair
	home = LAIRS.get(lair, {})


func heart() -> Vector3:
	return _heart


func squad_start() -> Array[Vector3]:
	var places: Array[Vector3] = []
	for i in 8:
		places.append(Vector3(-6.4 + i * 1.8 - coast * 3.0, 0, 27.6 + (i % 2) * 1.2))
	return places


func is_post(p: Vector3) -> bool:
	return _inland(p) > 1.0 and not bogs.any(func(bog: Dictionary) -> bool: return bog["at"].distance_to(p) < bog["radius"] + 0.5)


# --- Layout ---

func _plan_buildings() -> void:
	var look: Dictionary = LANDS[land]
	sky = look["sky"]
	snowfall = clampf(look["snow"] * 1.15, 0.0, 0.95)
	if lair:
		water = home["water"]
	elif look["sea"]:
		water = "sea"
	coast = -1.0 if _rng.randf() < 0.5 else 1.0
	_slope = Vector2(-coast * 0.02, _rng.randf_range(-0.015, 0.015))
	for i in 3:
		_waves.append(Vector4(_rng.randf_range(0.08, 0.17), _rng.randf_range(0.08, 0.17), _rng.randf() * TAU, _rng.randf_range(0.25, 0.55) * (1.5 if wild else 1.0)))
	_bend = _rng.randf_range(-1.0, 1.0)
	_cut = _rng.randf() * TAU
	_heart = Vector3(_rng.randf_range(-3, 3) - coast * (4.0 if water == "sea" else 0.0), 0, _rng.randf_range(-9, -4))
	if water in ["lake", "ice"]:
		_pool_size = _rng.randf_range(8.0, 10.0) if water == "lake" else _rng.randf_range(5.5, 7.5)
		_pool = _heart + Vector3(coast * (_pool_size + 7.0), 0, _rng.randf_range(-3, 3))
	if water:
		tide = 0.0
	if water in ["sea", "lake"]:
		deepest = -0.55
	if lair == "":
		_village()
	elif home.get("house") == "tower":
		var tower := Building.new()
		tower.bays = Vector2i(4, 3)
		tower.called = "tower"
		tower.ground = Building.Walls.RUBBLE
		tower.upper = Building.Walls.RUBBLE
		tower.doors = [Vector2i(Building.Side.FRONT, 1)]
		tower.stairs = Vector2(2, 4)
		tower.storeys = 3
		_put(tower, _heart, _rng.randf_range(-0.6, 0.6))
	elif home.get("house") == "empty" and _rng.randf() < 0.6:
		# Whoever lived this near the shore has gone.
		var house := Croft.new("stone")
		house.bays = Vector2i(4, 2)
		house.called = "empty house"
		house.doors = [Vector2i(Building.Side.FRONT, 1)]
		_put(house, _heart + Vector3(-coast * 10.0, 0, -6.0), coast * -PI / 2)


func _village() -> void:
	var make: String = LANDS[land]["make"]
	var hall := _home(make, Vector2i(6 if make == "turf" else 5, 3 if make == "turf" else 2))
	hall.called = "longhouse" if make == "turf" else "house"
	hall.carved = make == "turf"
	hall.doors.append(Vector2i(Building.Side.RIGHT, 1))
	_put(hall, _heart + Vector3(0, 0, -8.0), _rng.randf_range(-0.25, 0.25))
	if water == "sea":
		var naust := Croft.new("plank" if make == "turf" else "stone")
		naust.bays = Vector2i(4, 2)
		naust.called = "boathouse"
		naust.open_end = true
		_place(naust, func() -> Vector3: return Vector3(coast * (half_size - SEA - BEACH - 3.0), 0, _rng.randf_range(-16, 6)), 0.0 if coast > 0.0 else PI)
	for i in _rng.randi_range(4, 5):
		var kind := make
		if make == "stone" and land == "coast" and i % 2 == 0:
			kind = "limed"
		elif make == "turf" and i == 3:
			kind = "plank"
		var cottage := _home(kind, Vector2i(_rng.randi_range(3, 4), 2))
		cottage.slated = kind == "limed" and _rng.randf() < 0.4
		var facing := _rng.randf_range(-0.4, 0.4) + PI / 2 * (_rng.randi() % 4)
		_place(cottage, func() -> Vector3: return Vector3(_rng.randf_range(-25, 25), 0, _rng.randf_range(-25, 12)), facing)
	main_building = 0


func _home(make: String, bays: Vector2i) -> Croft:
	var cottage := Croft.new(make)
	cottage.bays = bays
	cottage.called = {"plank": "shed", "turf": "turf house"}.get(make, "cottage")
	cottage.doors = [Vector2i(Building.Side.FRONT, 0 if bays.x < 5 and make != "limed" else 1)]
	if make == "limed":
		cottage.chimney = Building.Side.LEFT
	return cottage


## Tries places until the building has room round it, or gives it up.
func _place(building: Building, choose: Callable, facing: float) -> void:
	for i in 60:
		var middle: Vector3 = choose.call()
		var basis := Basis(Vector3.UP, facing)
		var clear := Vector2(middle.x - _heart.x, middle.z - _heart.z).length() > 6.5
		for x: float in [-1.0, -0.33, 0.33, 1.0]:
			for z: float in [-1.0, 0.0, 1.0]:
				var p := middle + basis * Vector3(x * (building.bays.x + 0.9), 0, z * (building.bays.y + 0.9))
				clear = clear and maxf(absf(p.x), absf(p.z)) < half_size - 3.0 and _distance_to_house(p) > 3.2 and _track(p) > 2.4 \
						and _inland(p) > (3.0 if building.called == "boathouse" else BEACH + 1.0)
		if clear:
			_put(building, middle, facing)
			return


func _put(building: Building, middle: Vector3, facing: float) -> Building:
	super(building, middle, facing)
	if building is Croft:
		building.wash = [Color(1.10, 1.14, 1.24), Color(1.06, 1.07, 1.10), Color(1.02, 1.08, 1.18)][_rng.randi() % 3]
		building.timber = [Color("8f8a80"), Color("a59d90"), Color("6d655c")][_rng.randi() % 3]
		building.roof_tint = Color(0.62, 0.72, 0.80)
	return building


# --- Ground ---

## Metres from the water's edge, less than 0 in the water.
func _inland(p: Vector3) -> float:
	match water:
		"sea":
			var wobble := sin(p.z * 0.16 + _cut) * 1.7 + sin(p.z * 0.41 + _cut * 2.0) * 0.6
			return half_size - SEA - p.x * coast + wobble
		"lake", "ice":
			var out := Vector2(p.x - _pool.x, p.z - _pool.z)
			return out.length() - _pool_size * (1.0 + 0.16 * sin(out.angle() * 2.0 + _cut) + 0.08 * sin(out.angle() * 5.0))
	return INF


func _natural_height(p: Vector3) -> float:
	var height := super(p)
	match home.get("ground", ""):
		"mound":
			# A long dead king's mound, with a flat top.
			var d := Vector2(p.x - _heart.x, p.z - _heart.z).length()
			height = lerpf(height, 0.3, 1.0 - smoothstep(8.0, 13.0, d)) + 2.7 * (1.0 - smoothstep(2.2, 8.2, d))
		"stairs":
			height += _stairs(p)
	var inland := _inland(p)
	if inland == INF:
		return height
	# Rolling land behind, a beach that slopes to the water, and a bed below it.
	height = maxf(height + RISE, 0.55)
	if water == "ice":
		return lerpf(-0.04, height, smoothstep(0.0, 6.5, inland))
	var beach := inland * (0.10 if inland > 0.0 else 0.20)
	return maxf(lerpf(beach, height, smoothstep(BEACH * 0.45, BEACH * 1.6, inland)), -2.6)


## Houses stand close together here, at different heights. The nearest counts
## for most, so that no doorstep is tilted by the house next door.
func _levelled(p: Vector3, height: float) -> float:
	var level := 0.0
	var total := 0.0
	var most := 0.0
	for building in buildings:
		var gap := building.distance_to(p)
		var pull := 1.0 - smoothstep(1.5, 6.0, gap)
		if pull <= 0.0:
			continue
		var weight := pull / pow(maxf(gap - 1.4, 0.05), 2.0)
		level += (building.place.origin.y - 0.05) * weight
		total += weight
		most = maxf(most, pull)
	return height if total == 0.0 else lerpf(height, level / total, most)


## Four great steps up to the north. Each is a cliff for most of its length,
## with a slope here and there that people can climb.
func _stairs(p: Vector3) -> float:
	var height := 0.0
	for i in 4:
		var edge := 9.0 - i * 8.0 + sin(p.x * 0.13 + _cut + i * 1.9) * 2.2
		var way := sin(p.x * 0.17 + _cut * 1.7 + i * 2.6)
		var wide := lerpf(1.0, 7.5, smoothstep(0.25, 0.75, way))
		height += 2.0 * smoothstep(-wide / 2, wide / 2, edge - p.z)
	return height


func is_soft(p: Vector3) -> bool:
	return _inland(p) > BEACH * 0.5 and super(p)


## The land here is too wild for a real road: only a village has a path.
func _ground_cover(p: Vector3, normal: Vector3) -> Color:
	var cover := super(p, normal)
	if _pool_size > 0.0 or water == "sea":
		cover.r = maxf(cover.r, 1.0 - smoothstep(0.0, 1.0, _inland(p)))
	if land == "moor" or snowfall > 0.0:
		cover.g = clampf(cover.g + 0.35, 0.0, 1.0)
	return cover


func _wild_cover(p: Vector3, normal: Vector3) -> Color:
	var look: Dictionary = LANDS[land]
	var patches := sin(p.x * 0.27 + _waves[0].z) * cos(p.z * 0.31 + _waves[2].z) * 0.5 + sin(p.x * 0.11 + p.z * 0.17 + _waves[1].z) * 0.5
	var inland := _inland(p)
	var ashore := smoothstep(BEACH - 2.0, BEACH + 1.5, inland)
	# Feet have worn through to the ground round houses and along the way in.
	var worn := (1.0 - smoothstep(0.6, 2.6, _distance_to_house(p))) * 0.55
	if not wild:
		worn = maxf(worn, 1.0 - smoothstep(4.0, 7.0, Vector2(p.x - _heart.x, p.z - _heart.z).length()))
		worn = maxf(worn, 1.0 - smoothstep(0.8, 2.2, _track(p)))
	var steep := smoothstep(0.10, 0.30, 1.0 - normal.y)
	var snow := 0.0
	if look["snow"] > 0.0:
		snow = clampf(look["snow"] + patches * 0.45 - worn * 0.75 - steep * 0.8, 0.0, 1.0)
		snow *= smoothstep(1.2, 3.5, inland)
	var heath := clampf(look["heath"] * 1.25 + patches * 0.6 - 0.18, 0.0, 1.0) * ashore * (1.0 - worn)
	if water != "sea":
		var shore := 1.0 - smoothstep(1.0, 2.6, inland)
		return Color(snow, 0.0, shore if water == "lake" else 0.0, heath)
	# Sand in the west. In the north, and along the top of any beach, stones.
	var ridge := smoothstep(BEACH - 4.0, BEACH - 2.6, inland) * (1.0 - smoothstep(BEACH - 1.0, BEACH + 0.8, inland + patches))
	if snowfall > 0.0 or home.get("stony", false):
		return Color(snow, 0.0, (1.0 - ashore) * 0.95, heath)
	return Color(snow, 1.0 - smoothstep(BEACH - 1.0, BEACH + 2.0, inland + patches * 1.5), ridge * 0.72, heath)


# --- Scenery ---

func _scatter_props() -> void:
	var placed: Array[Vector3] = []
	if water:
		_pour()
	if lair:
		_landmark(placed)
	else:
		_village_props(placed)
	for i in LANDS[land]["pines"]:
		_pine_stand(placed, 7 if land == "mountain" else 5)
	if land == "moor":
		_bogs(placed)
	if not wild:
		_field_walls(placed)
	_strew(placed, 20 if wild else 9, true)
	if wild:
		for i in _rng.randi_range(3, 5):
			var crag := Vector3(_rng.randf_range(-26, 26), 0, _rng.randf_range(-26, 14))
			if crag.distance_to(_heart) > 10.0:
				_boulder_pile(placed, crag, _rng.randi_range(1, 3))
	if land in ["coast", "moor"]:
		# A few thorns, bent by the wind.
		for i in 3:
			_strew(placed, 1, false)
	_undergrowth()
	if snowfall > 0.0:
		add_child(_falling_snow())


func _is_free(placed: Array[Vector3], p: Vector3, gap: float) -> bool:
	return maxf(absf(p.x), absf(p.z)) < half_size - 2.5 and p.z < 24.0 and _distance_to_house(p) > 2.8 and _track(p) > 2.0 and _inland(p) > 1.5 \
			and (wild or Vector2(p.x - _heart.x, p.z - _heart.z).length() > 6.0) \
			and not bogs.any(func(bog: Dictionary) -> bool: return bog["at"].distance_to(Vector3(p.x, bog["at"].y, p.z)) < bog["radius"] + 0.8) \
			and not placed.any(func(other: Vector3) -> bool: return Vector2(other.x - p.x, other.z - p.z).length() < gap)


func _strew(placed: Array[Vector3], count: int, stones: bool) -> void:
	for i in count:
		var p := Vector3(_rng.randf_range(-29, 29), 0, _rng.randf_range(-29, 23))
		if not _is_free(placed, p, 3.4):
			continue
		if stones:
			_boulder(_on_ground(placed, p), _rng.randf() * TAU)
		else:
			_tree(_on_ground(placed, p), _rng.randf_range(0.65, 0.85))


## Somewhere free near a place, or INF.
func _spot(placed: Array[Vector3], middle: Vector3, spread: float, gap: float) -> Vector3:
	for i in 30:
		var p := middle + Vector3(spread * sqrt(_rng.randf()), 0, 0).rotated(Vector3.UP, _rng.randf() * TAU)
		if _is_free(placed, p, gap):
			return _on_ground(placed, p)
	return Vector3.INF


## Somewhere free on the beach that far from the water, or INF.
func _on_beach(placed: Array[Vector3], inland: float, gap: float) -> Vector3:
	for i in 40:
		var p := Vector3(coast * (half_size - SEA - inland), 0, _rng.randf_range(-27, 22))
		p.x += coast * (_inland(p) - inland)
		if _is_free(placed, p, gap):
			return _on_ground(placed, p)
	return Vector3.INF


## A prop with one block to shelter behind. The name says how it is drawn.
func _thing(at: Vector3, turn: float, named: String, called: String, hp: int, size: Vector3, draw: Callable, remains := "", kinds := 2) -> Piece:
	if at == Vector3.INF:
		return null
	var thing := _prop(at, turn, hp)
	thing.called = called
	thing.remains = remains
	thing.add_block(size, Vector3(0, size.y / 2 - 0.15, 0))
	thing.add_look(Masonry.shape("%s %d" % [named, pieces.size() % kinds], draw), Masonry.material("scenery"))
	return thing


func _village_props(placed: Array[Vector3]) -> void:
	var north: bool = LANDS[land]["make"] == "turf"
	if water == "sea":
		_jetty(placed)
		var up := 0.0 if coast > 0.0 else PI
		for i in 3:
			var at := _on_beach(placed, _rng.randf_range(2.6, 4.6), 5.0)
			if at == Vector3.INF:
				continue
			var turn := up + _rng.randf_range(-0.5, 0.5)
			if not north and i > 0:
				_thing(at, turn, "currach", "upturned boat", 25, Vector3(4.2, 1.35, 1.1), Tackle.currach, "timbers", 1)
			else:
				_boat(at, turn, north and i == 0)
		for i in 2:
			_nets(_on_beach(placed, BEACH + _rng.randf_range(-0.5, 2.0), 4.6), PI / 2 + _rng.randf_range(-0.4, 0.4))
		for i in 3 if north else 1:
			_thing(_spot(placed, _heart + Vector3(coast * 9.0, 0, _rng.randf_range(-6, 14)), 9.0, 5.2), _rng.randf_range(-0.3, 0.3), "fish rack", "drying rack", 20, Vector3(4.2, 1.5, 0.9), Tackle.fish_rack, "timbers", 1)
		for i in 5:
			var at := _on_beach(placed, BEACH + _rng.randf_range(-1.0, 1.5), 2.2)
			_thing(at, _rng.randf() * TAU, "creels", "creels", 8, Vector3(1.7, 0.85, 0.8), Tackle.creels)
		_thing(_on_beach(placed, 5.0, 4.0), _rng.randf() * TAU, "driftwood", "driftwood", 30, Vector3(3.2, 0.75, 0.6), Tackle.driftwood)
	elif north:
		_thing(_spot(placed, _heart, 12.0, 4.0), _rng.randf_range(-0.3, 0.3), "fish rack", "drying rack", 20, Vector3(4.2, 1.5, 0.9), Tackle.fish_rack, "timbers", 1)
	for building in buildings:
		var side: Vector3 = building.place * Vector3(building.size().x * _rng.randf(), 0, -2.9)
		if _is_free(placed, side, 2.6):
			if north and _rng.randf() < 0.6:
				_thing(_on_ground(placed, side), building.place.basis.get_euler().y, "woodpile", "woodpile", 20, Vector3(2.4, 1.3, 0.7), Tackle.woodpile, "timbers")
			else:
				_thing(_on_ground(placed, side), building.place.basis.get_euler().y, "peat", "peat stack", 20, Vector3(2.3, 1.05, 1.0), Tackle.peat, "sods")
	if north:
		var stone := _spot(placed, _heart + Vector3(0, 0, 9.0), 5.0, 3.0)
		_thing(stone, _rng.randf_range(-0.4, 0.4), "rune stone", "rune stone", 90, Vector3(1.0, 2.3, 0.6), Tackle.rune_stone, "stones", 1)
	else:
		_thing(_spot(placed, _heart + Vector3(0, 0, 10.0), 6.0, 3.0), 0.0, "cairn", "cairn", 60, Vector3(1.3, 1.5, 1.3), Tackle.cairn, "stones", 1)
	for i in 4:
		var at := _spot(placed, _heart, 11.0, 1.6)
		if at != Vector3.INF:
			_barrel(at)
	var by := _spot(placed, _heart, 12.0, 4.0)
	if by != Vector3.INF:
		_cart(by, _rng.randf() * TAU)
	by = _spot(placed, _heart + Vector3(-coast * 8, 0, 4), 12.0, 3.0)
	if by != Vector3.INF:
		_horse("draught", by, _rng.randf() * TAU, "graze")


## A boat on the beach leans with it, so that the ground doesn't come up inside.
func _boat(at: Vector3, turn: float, longship: bool, afloat := false) -> void:
	var boat: Piece
	if longship:
		boat = _thing(at, turn, "longship", "longship", 60, Vector3(6.6, 1.2, 1.5), func(m: Masonry) -> void:
			Tackle.hull(m, 8.4, 2.1, 0.95, 0.85, 7)
			Tackle.dragon(m, Vector3(4.15, 1.75, 0), 1.0)
			for i in 6:
				for side: float in [-1.0, 1.0]:
					# Shields along the side.
					var middle := Vector3(-2.2 + i * 0.86, 0.98, side * 1.08)
					m.disc(0.34, Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), middle), Masonry.CANVAS, [Color("7a2b22"), Color("c2a45a"), Color("33434f")][i % 3])
					m.disc(0.34, Transform3D(Basis(Vector3.UP, PI if side > 0.0 else 0.0), middle - Vector3(0, 0, side * 0.03)), Masonry.BOARDS)
					m.ball(middle + Vector3(0, 0, side * 0.02), 0.08, Color("8d9094"), 0.6), "timbers", 1)
	else:
		boat = _thing(at, turn, "boat", "boat", 30, Vector3(3.6, 0.95, 1.1), func(m: Masonry) -> void: Tackle.hull(m, 4.8, 1.5, 0.72, 0.42, 5), "timbers", 2)
	if afloat:
		return
	var along := Basis(Vector3.UP, turn).x * (2.6 if longship else 1.5)
	var beside := Basis(Vector3.UP, turn).z * 0.6
	var ground := func(p: Vector3) -> Vector3: return Vector3(p.x, surface_height(p), p.z)
	var x: Vector3 = (ground.call(at + along) - ground.call(at - along)).normalized()
	var y: Vector3 = (ground.call(at + beside) - ground.call(at - beside)).cross(x).normalized()
	boat.basis = Basis(x, y, x.cross(y))


func _nets(at: Vector3, turn: float) -> void:
	# Nets hide nobody and stop nothing.
	if at == Vector3.INF:
		return
	var poles := _prop(at, turn, 10)
	poles.called = "nets"
	for x: float in [-2.0, 0.0, 2.0]:
		poles.add_block(Vector3(0.12, 1.8, 0.12), Vector3(x, 0.9, 0))
	poles.add_look(Masonry.shape("net poles", Tackle.net_poles), Masonry.material("scenery"))
	poles.add_look(Masonry.shape("net", Tackle.net), Masonry.material("foliage"))


## A plank jetty out into the water, with a boat tied up beside it.
func _jetty(placed: Array[Vector3]) -> void:
	const LENGTH := 2.6
	var z := _rng.randf_range(4.0, 12.0)
	var edge := Vector3(coast * (half_size - SEA), 0, z)
	edge.x += coast * _inland(edge)
	for i in 5:
		var at := Vector3(edge.x + coast * (i * LENGTH - 3.4), 0.42, z)
		var span := _prop(at, 0.0 if coast > 0.0 else PI, 30)
		span.called = "jetty"
		span.add_block(Vector3(LENGTH, 0.16, 2.1), Vector3(0, -0.05, 0))
		span.add_look(Masonry.shape("jetty", Tackle.jetty.bind(LENGTH)), Masonry.material("scenery"))
		placed.append(Vector3(at.x, 0, z))
	var moored := Vector3(edge.x + coast * 5.0, -0.26, z + 2.3)
	_boat(moored, 0.1, false, true)


## What marks the heart of each creature's ground.
func _landmark(placed: Array[Vector3]) -> void:
	match home["mark"]:
		"circle":
			_stone_circle(placed)
		"tower":
			_break_tower(buildings[0])
			for i in 3:
				_thing(_spot(placed, _heart, 12.0, 4.0), _rng.randf() * TAU, "cairn", "cairn", 60, Vector3(1.3, 1.5, 1.3), Tackle.cairn, "stones", 1)
		"barrow":
			_barrow(placed)
		"stairs", "den":
			_boulder_pile(placed, _heart, home["boulders"])
			for i in 3:
				_bones(_spot(placed, _heart, 11.0, 4.5))
		"bones":
			for i in 4:
				_bones(_spot(placed, _heart + Vector3(coast * 5.0, 0, 0), 12.0, 5.0))
		"ford":
			_thing(_spot(placed, _heart, 6.0, 3.0), 0.0, "cairn", "cairn", 60, Vector3(1.3, 1.5, 1.3), Tackle.cairn, "stones", 1)
		"wreck":
			for building in buildings:
				_fall_to_ruin(building)
			var at := _on_beach(placed, 3.5, 6.0)
			if at != Vector3.INF:
				_boat(at, _rng.randf() * TAU, false)
				pieces[-1].rotation.x = 0.35
			_bones(_on_beach(placed, 5.5, 5.0))
	if water == "sea":
		for i in 4:
			_thing(_on_beach(placed, _rng.randf_range(2.5, 6.0), 4.0), _rng.randf() * TAU, "driftwood", "driftwood", 30, Vector3(3.2, 0.75, 0.6), Tackle.driftwood)
	elif home.get("driftwood", false):
		for i in 2:
			_thing(_spot(placed, _pool, _pool_size + 8.0, 4.0), _rng.randf() * TAU, "driftwood", "fallen tree", 30, Vector3(3.2, 0.75, 0.6), Tackle.driftwood)


## The roof and floors have gone, and the walls end in a ragged edge that is
## highest at one corner.
func _break_tower(tower: Building) -> void:
	var gone: Array[Piece] = []
	var corner := tower.place * Vector3(tower.size().x * float(_rng.randi() % 2), 0, 0)
	for piece in pieces:
		if piece.building != tower or piece.support == null and piece.level == 0:
			continue
		var is_wall := piece.support != null and piece.level < tower.storeys
		var away := Vector2(piece.position.x - corner.x, piece.position.z - corner.z).length()
		if not is_wall or away + _rng.randf_range(-1.0, 1.0) > (6.5 if piece.level == 1 else 3.2):
			gone.append(piece)
	remove(gone)


func _bones(at: Vector3) -> void:
	_thing(at, _rng.randf() * TAU, "bones", "bones", 25, Vector3(3.4, 1.1, 0.5), Tackle.bones, "", 2)


## Rocks heaped round a hollow, open towards the south.
func _boulder_pile(placed: Array[Vector3], middle: Vector3, count: int) -> void:
	for i in count:
		var turn := PI + (i - (count - 1) / 2.0) * 0.62
		var p := middle + Vector3(sin(turn), 0, cos(turn)) * 4.4
		if not _is_free(placed, p, 1.6):
			continue
		var rock := _prop(_on_ground(placed, p), _rng.randf() * TAU, 120)
		rock.remains = "stones"
		rock.called = "crag"
		rock.add_block(Vector3(2.2, 2.6, 1.8), Vector3(0, 1.0, 0))
		rock.add_look(Masonry.shape("crag %d" % (i % 3), func(m: Masonry) -> void:
			var tall := m.random(4.6, 6.4)
			m.boulder(Vector3(m.random(2.1, 2.7), tall, m.random(1.6, 2.1)), Vector3(0, 0.1, 0), Masonry.ROCK)
			for side: float in [-1.0, 1.0]:
				m.boulder(Vector3(m.random(1.2, 1.9), tall * m.random(0.45, 0.75), m.random(1.2, 1.7)), Vector3(side * m.random(0.8, 1.2), 0, m.random(-0.4, 0.6)), Masonry.ROCK)), Masonry.material("scenery"))


## The mound's door, and standing stones in the outline of a ship before it.
func _barrow(placed: Array[Vector3]) -> void:
	var door := _heart + Vector3(0, 0, 7.4)
	door.y = ground_height(door)
	placed.append(door)
	var mouth := _prop(door, 0.0, 120)
	mouth.called = "barrow door"
	mouth.remains = "stones"
	for x: float in [-1.0, 1.0]:
		mouth.add_block(Vector3(0.7, 2.4, 1.6), Vector3(x, 0.9, 0))
	mouth.add_block(Vector3(3.0, 0.6, 1.8), Vector3(0, 2.2, 0))
	mouth.add_block(Vector3(1.4, 2.4, 0.4), Vector3(0, 0.9, -0.6))
	mouth.add_look(Masonry.shape("barrow door", func(m: Masonry) -> void:
		for x: float in [-1.0, 1.0]:
			m.boulder(Vector3(0.95, 3.0, 1.9), Vector3(x, 0.75, 0), Masonry.ROCK)
			m.boulder(Vector3(1.3, 1.7, 1.2), Vector3(x * 2.0, 0.25, -0.2), Masonry.ROCK)
		m.boulder(Vector3(3.4, 0.85, 2.1), Vector3(0, 2.25, 0), Masonry.ROCK)
		# Nothing can be seen inside.
		m.box(Vector3(1.6, 2.2, 0.1), Vector3(0, 0.9, -0.45), Masonry.CANVAS, Color(0.012, 0.012, 0.016))), Masonry.material("scenery"))
	for i in 14:
		var t := i / 14.0 * TAU
		var p := _heart + Vector3(sin(t) * 2.7 * (1.0 - 0.25 * absf(cos(t))), 0, 15.4 + cos(t) * 5.6)
		var high := 0.7 + 0.8 * pow(absf(cos(t)), 3.0)
		if _distance_to_house(p) < 2.0 or absf(p.x) > half_size - 2.0:
			continue
		var stone := _prop(_on_ground(placed, p), t, 60)
		stone.remains = "stones"
		stone.called = "standing stone"
		stone.add_block(Vector3(0.7, high * 1.6, 0.5), Vector3(0, high * 0.6, 0))
		stone.add_look(Masonry.shape("ship stone %d" % roundi(high * 5), func(m: Masonry) -> void:
			m.boulder(Vector3(0.8, high * 2.9, 0.55), Vector3(0, high * 0.1, 0), Masonry.ROCK)), Masonry.material("scenery"))


func _pine_stand(placed: Array[Vector3], trees: int) -> void:
	var middle := Vector3(_rng.randf_range(-27, 27), 0, _rng.randf_range(-27, 14))
	for i in trees:
		var at := _spot(placed, middle, 7.0, 2.9)
		if at != Vector3.INF:
			_pine(at, _rng.randf_range(0.75, 1.15))


func _pine(at: Vector3, size: float) -> void:
	var tree := _prop(at, 0.0, 12)
	tree.remains = "stump"
	tree.called = "tree"
	tree.add_block(Vector3(0.42, 3.0, 0.42), Vector3(0, 1.3, 0))
	var kind := pieces.size() % 3
	var turn := Basis(Vector3.UP, at.x * 2.4).scaled(Vector3(size, size, size))
	tree.add_look(Masonry.shape("pine trunk %d" % kind, Tackle.pine_trunk), Masonry.material("scenery")).basis = turn
	var crown := tree.add_look(Masonry.shape("pine crown %d" % kind, Tackle.pine_crown), Masonry.material("foliage"))
	crown.basis = turn
	_crowns.append(crown)


func _bogs(placed: Array[Vector3]) -> void:
	for i in _rng.randi_range(3, 5):
		for tries in 20:
			var radius := _rng.randf_range(2.2, 4.0)
			var p := Vector3(_rng.randf_range(-26, 26), 0, _rng.randf_range(-24, 18))
			if _is_free(placed, p, radius + 1.5) and _distance_to_house(p) > radius + 3.5 and _track(p) > radius + 1.0 and p.distance_to(_heart) > radius + 7.0:
				bogs.append({"at": _on_ground([] as Array[Vector3], p), "radius": radius})
				break


## Heather and sedge standing out of the ground, thickest where it is wildest.
func _undergrowth() -> void:
	var places: Array = [[], []]
	for i in 3200:
		var p := Vector3(_rng.randf_range(-half_size, half_size), 0, _rng.randf_range(-half_size, half_size))
		var tint := _rng.randf()
		var size := _rng.randf_range(0.7, 1.3)
		var turn := _rng.randf() * TAU
		if _distance_to_house(p) < 1.6:
			continue
		if water == "lake" and _inland(p) > -1.6 and _inland(p) < 1.8:
			# Reeds stand in the shallows.
			p.y = surface_height(p)
			places[1].append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(1.1, 2.0, 1.1) * size), p))
			continue
		var cover := _wild_cover(p, Vector3.UP)
		if cover.a < 0.35 or cover.g + cover.b > 0.4 or cover.r > 0.75 or _ground_cover(p, Vector3.UP).r > 0.4:
			continue
		p.y = surface_height(p)
		# Deep snow leaves only the tips showing.
		places[int(tint < 0.38)].append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), p - Vector3(0, cover.r * 0.10, 0)))
	for sedge in 2:
		if places[sedge].is_empty():
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = Masonry.shape("heath %d" % sedge, Tackle.heath.bind(sedge == 1))
		many.instance_count = places[sedge].size()
		for i in places[sedge].size():
			many.set_instance_transform(i, places[sedge][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = Masonry.material("scenery")
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


## A sheet of water or ice that ends where the ground comes up through it.
func _pour() -> void:
	const STEP := 1.0
	var vertices := PackedVector3Array()
	var colours := PackedColorArray()
	var normals := PackedVector3Array()
	var level := 0.03 if water == "ice" else 0.0
	var count := int(2.0 * half_size / STEP)
	for z in count:
		for x in count:
			var corner := Vector3(x * STEP - half_size, 0, z * STEP - half_size)
			var corners: Array[Vector3] = [corner, corner + Vector3(STEP, 0, 0), corner + Vector3(STEP, 0, STEP), corner + Vector3(0, 0, STEP)]
			if corners.all(func(p: Vector3) -> bool: return _inland(p) > 1.5):
				continue
			for k: int in [0, 1, 2, 0, 2, 3]:
				var p := corners[k]
				var deep := -_inland(p) * 0.2 if water == "ice" else -ground_height(p)
				vertices.append(p + Vector3.UP * level)
				normals.append(Vector3.UP)
				colours.append(Color((deep + 0.2) / 3.0, 0, 0))
	# At the edges of the map it goes on down to the bed, like the side of a tank.
	for side: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var along := Vector3.UP.cross(side)
		for i in count:
			var ends: Array[Vector3] = [side * half_size + along * (i * STEP - half_size), side * half_size + along * ((i + 1) * STEP - half_size)]
			if water != "ice" and ends.any(func(p: Vector3) -> bool: return ground_height(p) < 0.0):
				for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
					var p := ends[int(k.x)]
					var bed := minf(ground_height(p), 0.0)
					vertices.append(p + Vector3.UP * bed * k.y)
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
	surface.material_override = Masonry.material("ice" if water == "ice" else "sea")
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if water == "lake":
		surface.set_instance_shader_parameter("calm", 1.0)
	add_child(surface)


func _falling_snow() -> GPUParticles3D:
	var flakes := GPUParticles3D.new()
	flakes.amount = 900
	flakes.lifetime = 9.0
	flakes.preprocess = 9.0
	flakes.visibility_aabb = AABB(Vector3(-half_size, -2, -half_size), Vector3(half_size * 2, 16, half_size * 2))
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(half_size, 1.0, half_size)
	move.direction = Vector3(0.35, -1, 0.1)
	move.spread = 12.0
	move.initial_velocity_min = 1.1
	move.initial_velocity_max = 1.7
	move.gravity = Vector3.ZERO
	flakes.process_material = move
	flakes.position.y = 13.0
	var flake := QuadMesh.new()
	flake.size = Vector2(0.07, 0.07)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	look.albedo_color = Color(0.93, 0.95, 1.0)
	# Soft and round, and gone before one can fill the screen.
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var round_flake := GradientTexture2D.new()
	round_flake.gradient = fade
	round_flake.fill = GradientTexture2D.FILL_RADIAL
	round_flake.fill_from = Vector2(0.5, 0.5)
	round_flake.fill_to = Vector2(1.0, 0.5)
	round_flake.width = 32
	round_flake.height = 32
	look.albedo_texture = round_flake
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	look.distance_fade_min_distance = 3.0
	look.distance_fade_max_distance = 8.0
	flake.material = look
	flakes.draw_pass_1 = flake
	return flakes

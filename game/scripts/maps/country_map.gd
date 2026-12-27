class_name CountryMap
extends BattleMap
## Open country laid out from a seed: a farm in its fields, or wild land with a
## ruin or standing stones. The same seed always gives the same land.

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


func _init(from_seed: int, is_wild: bool, of_country := "lowland") -> void:
	_seed = from_seed
	_rng.seed = from_seed
	wild = is_wild
	if of_country in Livestock.FARMS:
		country = of_country


func is_post(p: Vector3) -> bool:
	return not folds.any(func(fold: Dictionary) -> bool: return Vector2(fold["at"].x - p.x, fold["at"].z - p.z).length() < fold["radius"])


## Metres from the water's edge, where there is any.
func _inland(_p: Vector3) -> float:
	return INF


# --- Layout ---

func _plan_buildings() -> void:
	_slope = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.02, 0.07)
	for i in 3:
		_waves.append(Vector4(_rng.randf_range(0.10, 0.22), _rng.randf_range(0.10, 0.22), _rng.randf() * TAU, _rng.randf_range(0.4, 1.1 if wild else 0.7)))
	_bend = _rng.randf_range(-1.0, 1.0)
	_heart = Vector3(_rng.randf_range(-4, 4), 0, _rng.randf_range(-5, -1))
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
	var home := Building.new()
	home.bays = Vector2i(4, 3)
	home.called = "farmhouse"
	home.doors = [Vector2i(Building.Side.FRONT, _rng.randi_range(1, 2)), Vector2i(Building.Side.RIGHT, home.bays.y - 1)]
	home.chimney = Building.Side.LEFT
	if _rng.randf() < 0.3:
		home.ground = Building.Walls.RUBBLE
	_put(home, middle, facing)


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
	var cottage := Building.new()
	cottage.bays = Vector2i(_rng.randi_range(3, 4), 3)
	cottage.called = "cottage"
	cottage.storeys = 1
	cottage.floors = false
	cottage.doors = [Vector2i(Building.Side.FRONT, 1)]
	cottage.chimney = Building.Side.RIGHT
	return _put(cottage, middle, facing)


# --- Ground ---

func _natural_height(p: Vector3) -> float:
	var height := p.x * _slope.x + p.z * _slope.y
	for wave in _waves:
		height += sin(p.x * wave.x + p.z * wave.y * 0.6 + wave.z) * cos(p.z * wave.y - wave.z) * wave.w
	return height


## The way in from the south, to the heart of the place.
func _track(p: Vector3) -> float:
	if p.z < _heart.z:
		return INF
	var way := (p.z - _heart.z) / (half_size - _heart.z)
	return absf(p.x - lerpf(_heart.x, 0.0, way) - sin(way * PI * 2.0) * 2.5 * _bend)


func _ground_cover(p: Vector3, normal: Vector3) -> Color:
	var bank := smoothstep(0.12, 0.35, 1.0 - normal.y)
	var yard := 1.0 - smoothstep(0.3, 2.2, _distance_to_house(p))
	if not wild:
		var middle := Vector2(p.x - _heart.x, p.z - _heart.z).length() + sin(p.x * 1.1) * 0.5 + cos(p.z * 0.9) * 0.5
		yard = maxf(yard, 1.0 - smoothstep(4.0, 6.5, middle))
	var path := (1.0 - smoothstep(0.4, 1.6, _track(p))) * (0.5 if wild else 1.0)
	return Color(maxf(bank, maxf(yard, path)), smoothstep(-0.4 if wild else -0.1, 1.2, _patches(p, Vector2(_waves[0].z, _waves[1].z))), 0.0)


# --- Scenery ---

func _scatter_props() -> void:
	var placed: Array[Vector3] = []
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
		if _rng.randf() < 0.02 or _distance_to_house(p) < 2.2 or _track(p) < 1.8 or placed.any(func(other: Vector3) -> bool: return Vector2(other.x - p.x, other.z - p.z).length() < 2.6):
			continue
		_cart(_on_ground(placed, p), _rng.randf() * TAU)
		break


## Puts something behind a building or at the end of it, away from its doors.
func _against(placed: Array[Vector3], building: Building, named: String, known_as: String, hp: int, size: Vector3, draw: Callable, remains: String) -> void:
	var extent := building.size()
	for i in 30:
		var off := 1.3 + size.z / 2
		var end := _rng.randf() < 0.4
		var local := Vector3(extent.x + off, 0, _rng.randf() * extent.y) if end else Vector3(_rng.randf() * extent.x, 0, -off)
		var at := building.place * local
		if _distance_to_house(at) < off - 0.4 or maxf(absf(at.x), absf(at.z)) > half_size - 3.0 or building.doors.any(func(door: Vector2i) -> bool: return Vector2(building._section(door.x, door.y, 0.0).origin.x - at.x, building._section(door.x, door.y, 0.0).origin.z - at.z).length() < 3.2) \
				or placed.any(func(other: Vector3) -> bool: return Vector2(other.x - at.x, other.z - at.z).length() < size.x / 2 + 1.6):
			continue
		_thing(_on_ground(placed, at), building.place.basis.get_euler().y + (PI / 2 if end else 0.0), named, known_as, hp, size, draw, remains)
		return


## A bed of kale in the sun. It stops nobody.
func _kale(placed: Array[Vector3], home: Building) -> void:
	for i in 30:
		var at := home.place * Vector3(_rng.randf_range(-6, home.size().x + 6), 0, _rng.randf_range(-6, home.size().y))
		if not _is_free(placed, at, 3.2):
			continue
		var bed := MeshInstance3D.new()
		bed.mesh = Masonry.shape("kale %d" % (i % 2), Farmyard.kale)
		bed.material_override = Masonry.material("scenery")
		add_child(bed)
		bed.position = _on_ground(placed, at)
		bed.rotation.y = home.place.basis.get_euler().y
		return


## A prop with one block to shelter behind. The name says how it is drawn.
func _thing(at: Vector3, turn: float, named: String, known_as: String, hp: int, size: Vector3, draw: Callable, remains := "", kinds := 2) -> Piece:
	if at == Vector3.INF:
		return null
	var thing := _prop(at, turn, hp)
	thing.called = known_as
	thing.remains = remains
	thing.add_block(size, Vector3(0, size.y / 2 - 0.15, 0))
	thing.add_look(Masonry.shape("%s %d" % [named, pieces.size() % kinds], draw), Masonry.material("scenery"))
	return thing


## Whether something could stand here without blocking a way or a building.
func _is_free(placed: Array[Vector3], p: Vector3, gap: float) -> bool:
	return maxf(absf(p.x), absf(p.z)) < half_size - 2.5 and p.z < 16.5 and _distance_to_house(p) > 2.5 and _track(p) > 2.0 \
			and (wild or Vector2(p.x - _heart.x, p.z - _heart.z).length() > 6.0) \
			and not placed.any(func(other: Vector3) -> bool: return Vector2(other.x - p.x, other.z - p.z).length() < gap)


func _on_ground(placed: Array[Vector3], p: Vector3) -> Vector3:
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
			if posmod(i, gap + 2) != gap and _is_free(placed, p, WALL_STEP - 0.1):
				_low_wall(_on_ground(placed, p), turn)


func _copses(placed: Array[Vector3], count: int, trees: int) -> void:
	for copse in count:
		var middle := Vector3(_rng.randf_range(-20, 20), 0, _rng.randf_range(-20, 14))
		for i in trees:
			var p := middle + Vector3(6.0 * sqrt(_rng.randf()), 0, 0).rotated(Vector3.UP, _rng.randf() * TAU)
			if _is_free(placed, p, 2.6):
				_tree(_on_ground(placed, p), _rng.randf_range(0.85, 1.25))


func _strew(placed: Array[Vector3], count: int, stones: bool) -> void:
	for i in count:
		var p := Vector3(_rng.randf_range(-20, 20), 0, _rng.randf_range(-20, 16))
		if not _is_free(placed, p, 3.0):
			continue
		if stones or _rng.randf() < 0.4:
			_boulder(_on_ground(placed, p), _rng.randf() * TAU)
		else:
			_tree(_on_ground(placed, p), _rng.randf_range(0.85, 1.25))


func _stone_circle(placed: Array[Vector3]) -> void:
	var count := _rng.randi_range(8, 10)
	for i in count:
		if _rng.randf() < 0.15:
			continue
		var turn := TAU * i / count
		var p := _heart + Vector3(sin(turn), 0, cos(turn)) * 6.0
		var stone := _prop(_on_ground(placed, p), turn + _rng.randf_range(-0.2, 0.2), 90)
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

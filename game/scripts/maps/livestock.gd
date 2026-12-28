class_name Livestock
extends RefCounted
## Decides which animals a place has, and where they stand. Smallholdings kept a
## few of whatever suited the land: cows where the grass is rich, sheep on the
## hills and heaths, pigs near the kitchen or the woods, and fowls by the door.
## No place has everything, and many wild places have nothing at all.
##
## It has its own dice, so that a map laid out before there were any animals
## keeps everything else where it was.

## The chance of each kind on a farm in each land, and how many. A flock has a
## fold, and pigs have a sty.
const FARMS := {
	"lowland": {"cow": [0.65, 2, 3], "sheep": [0.40, 4, 5], "pig": [0.60, 1, 2], "hen": [0.80, 3, 5]},
	"forest": {"cow": [0.30, 1, 1], "pig": [0.95, 2, 3], "hen": [0.65, 3, 4]},
	"coast": {"kyloe": [0.50, 1, 2], "heath_sheep": [0.70, 4, 5], "hen": [0.60, 3, 4]},
	"moor": {"kyloe": [0.35, 1, 2], "heath_sheep": [0.90, 4, 6], "hen": [0.40, 3, 3]},
	"waste": {"kyloe": [0.25, 1, 1], "heath_sheep": [0.75, 4, 5], "hen": [0.45, 3, 3]},
	"mountain": {"heath_sheep": [0.85, 4, 6], "hen": [0.35, 3, 3]},
}
## The chance that a wild place has any animals, and which: one of these.
const WILDS := {
	"lowland": [0.50, ["deer", "deer", "fox"]],
	"forest": [0.65, ["deer", "deer", "wolf", "fox", "bear"]],
	"coast": [0.35, ["fox", "deer"]],
	"moor": [0.40, ["deer", "deer", "fox", "wolf"]],
	"waste": [0.40, ["wolf", "fox", "deer"]],
	"mountain": [0.45, ["bear", "wolf", "deer"]],
}
## Hurdles along each side of a fold, each 2 m long. Those of stone are smaller.
const HURDLES := 3
const STONES := 2
## Wild animals begin at least this far from where a squad arrives.
const OUT_OF_SIGHT := 24.0
## Places tried before going without.
const TRIES := 80

var _map: CountryMap
var _placed: Array[Vector3]
var _rng := RandomNumberGenerator.new()


func _init(map: CountryMap, seed: int, placed: Array[Vector3]) -> void:
	_map = map
	_placed = placed
	_rng.seed = hash([seed, "livestock"])


# --- Farms ---

## Stocks a farm. `home` is the building that people live in.
func stock(land: String, home: Building) -> void:
	var keeps := {}
	for kind: String in FARMS[land]:
		var chance: Array = FARMS[land][kind]
		# Both are always drawn, so that changing one chance changes nothing else.
		var luck := _rng.randf()
		var count := _rng.randi_range(chance[1], chance[2])
		if luck < chance[0]:
			keeps[kind] = count
	if "cow" in keeps and "sheep" in keeps:
		# Too much for one family.
		keeps.erase("sheep" if _rng.randf() < 0.6 else "cow")
	for kind: String in ["sheep", "heath_sheep"]:
		if kind in keeps:
			_fold(kind, keeps[kind], land != "lowland")
	if "pig" in keeps:
		_pigs(home, keeps["pig"])
	for kind: String in ["cow", "kyloe"]:
		if kind in keeps:
			_herd(kind, keeps[kind])
	if "hen" in keeps:
		_fowls(home, keeps["hen"])


## A small square pen with a gap for a gate: wattle hurdles in the lowlands, and
## dry stone in the hills.
func _fold(kind: String, count: int, stony: bool) -> void:
	var step := CountryMap.WALL_STEP if stony else 2.04
	var along := STONES if stony else HURDLES
	var half := step * along / 2.0
	var turn := _rng.randf_range(-0.3, 0.3)
	var middle := _room(half * 1.45, _rng.randf_range(12.0, 15.0), _map.half_size - 18.0)
	if middle == Vector3.INF:
		# No level ground for one, so they are out on the hill.
		_herd(kind, count - 1)
		return
	_map.folds.append({"at": middle, "radius": half * 1.45})
	var basis := Basis(Vector3.UP, turn)
	var gate := _rng.randi() % 4
	for side in 4:
		var facing := basis * Basis(Vector3.UP, side * PI / 2)
		for i in along:
			var at := _map.on_ground(_placed, middle + facing * Vector3((i - (along - 1) / 2.0) * step, 0, half))
			if side == gate and i == 1:
				if not stony:
					# The hurdle that closes it, swung open.
					_hurdle(at + facing * Vector3(-step / 2, 0, step / 2 + 0.05), turn + side * PI / 2 + PI / 2)
			elif stony:
				_map.props.low_wall(at, turn + side * PI / 2)
			else:
				_hurdle(at, turn + side * PI / 2)
	# Spread over the fold, but clear of the gate.
	var first := _rng.randi() % 9
	for i in count:
		var cell := Vector2((first + i * 2) % 3 - 1, ((first + i * 2) % 9) / 3 - 1)
		var at := middle + basis * Vector3(cell.x, 0, cell.y) * (half - (0.95 if stony else 1.15)) + _nudge(0.25)
		_stand(kind, at, _rng.randf() * TAU)


func _hurdle(at: Vector3, turn: float) -> void:
	at.y = _map.ground_height(at)
	raise_hurdle(_map, at, turn).called = "sheepfold"


static func raise_hurdle(map: BattleMap, at: Vector3, turn: float) -> Piece:
	var hurdle := map.props.add(at, turn, 8)
	hurdle.add_block(Vector3(2.0, 1.25, 0.12), Vector3(0, 0.50, 0))
	map.give_look(hurdle, "hurdle %d" % (map.pieces.size() % 3), Farmyard.hurdle)
	return hurdle


## Pigs lived near the house, where they ate whatever the kitchen threw out.
func _pigs(home: Building, count: int) -> void:
	var at := _beside(home, 2.4, 1.9)
	if at == Vector3.INF:
		return
	var turn := _outwards(home, at) + _rng.randf_range(-0.2, 0.2)
	var sty := _map.put_thing(_map.on_ground(_placed, at), turn, "sty", "sty", 40, Vector3(2.5, 1.45, 1.6), Farmyard.sty, "stones", 1)
	# Moves the cover to the back, where the roof is, and leaves the run open.
	(sty.get_child(0) as Node3D).position.z = -0.55
	for x: float in [-1.15, 1.15]:
		sty.add_block(Vector3(0.24, 0.6, 1.5), Vector3(x, 0.30, 0.95))
	var basis := Basis(Vector3.UP, turn)
	_stand("pig", at + basis * Vector3(-0.35, 0, 0.75), turn + PI + _rng.randf_range(-0.2, 0.2))
	for i in range(1, count):
		var by := _near(at, 2.6, 5.0, 1.8)
		if by != Vector3.INF:
			_stand("pig", by, _rng.randf() * TAU)


## Out at grass, near each other.
func _herd(kind: String, count: int) -> void:
	var middle := _room(2.0, _rng.randf_range(10.0, 14.0), _map.half_size - 18.0)
	if middle == Vector3.INF:
		return
	for i in count:
		var at := middle if i == 0 else _near(middle, 2.6, 6.0, 2.4)
		if at != Vector3.INF:
			_stand(kind, at, _rng.randf() * TAU)


func _fowls(home: Building, count: int) -> void:
	var at := _beside(home, 1.9, 1.5)
	if at == Vector3.INF:
		return
	_map.put_thing(_map.on_ground(_placed, at), _outwards(home, at) + _rng.randf_range(-0.4, 0.4), "hen house", "hen house", 12, Vector3(1.3, 1.7, 0.95), Farmyard.hen_house, "timbers", 1)
	for i in count:
		var by := _near(at, 1.4, 5.0, 0.7)
		if by != Vector3.INF:
			_loose("cock" if i == 0 else "hen", by, "graze" if _rng.randf() < 0.7 else "idle")


# --- The wild ---

## Sometimes a few wild animals, all of one kind and well away from the squad.
func roam(land: String, lair: String) -> void:
	var chance: Array = WILDS[land]
	var luck := _rng.randf()
	var kind: String = chance[1][_rng.randi() % chance[1].size()]
	# Nothing else hunts where the great wolves do.
	if luck > chance[0] or lair == "varg":
		return
	var start: Vector3 = _map.squad_start()[3]
	for i in TRIES:
		var edge := _map.half_size - 5.0
		var at := Vector3(_rng.randf_range(-edge, edge), 0, _rng.randf_range(-edge, edge))
		if at.distance_to(start) < OUT_OF_SIGHT or not _map.is_free(_placed, at, 2.5):
			continue
		match kind:
			"deer":
				_loose("stag" if _rng.randf() < 0.6 else "hind", at, "idle")
				for k in _rng.randi_range(1, 2):
					_add_near(at, "hind")
			"wolf":
				_loose("wolf", at, "idle")
				_add_near(at, "wolf")
			_:
				_loose(kind, at, "idle" if _rng.randf() < 0.5 else "graze")
		return


func _add_near(at: Vector3, kind: String) -> void:
	var by := _near(at, 2.5, 6.0, 2.2)
	if by != Vector3.INF:
		_loose(kind, by, "graze")


# --- Places ---

func _nudge(most: float) -> Vector3:
	return Vector3(_rng.randf_range(-most, most), 0, _rng.randf_range(-most, most))


## The middle of a clear, fairly level space that far from the yard, or INF.
func _room(radius: float, from_heart: float, spread: float) -> Vector3:
	for i in TRIES:
		var out := Vector3(from_heart + _rng.randf_range(0, spread), 0, 0).rotated(Vector3.UP, _rng.randf() * TAU)
		var at := _map.heart() + out
		var clear := _map.is_free(_placed, at, radius + 1.2)
		var low := _map.ground_height(at)
		var high := low
		for k in 8:
			var p := at + Vector3(radius, 0, 0).rotated(Vector3.UP, TAU * k / 8)
			clear = clear and _map.is_free(_placed, p, 1.6)
			low = minf(low, _map.ground_height(p))
			high = maxf(high, _map.ground_height(p))
		if clear and high - low < radius * 0.75:
			return at
	return Vector3.INF


## Somewhere free that far from a point, or INF.
func _near(middle: Vector3, least: float, most: float, gap: float) -> Vector3:
	for i in TRIES:
		var at := middle + Vector3(_rng.randf_range(least, most), 0, 0).rotated(Vector3.UP, _rng.randf() * TAU)
		if _is_clear(at, gap):
			return at
	return Vector3.INF


## A place against the outside of a building, clear of its doors, or INF.
func _beside(home: Building, off: float, gap: float) -> Vector3:
	var size := home.size()
	for i in TRIES:
		var side := _rng.randi() % 3
		var along := _rng.randf_range(0.15, 0.85)
		var at: Vector3 = home.place * [Vector3(-off, 0, along * size.y), Vector3(size.x + off, 0, along * size.y), Vector3(along * size.x, 0, -off)][side]
		if _is_clear(at, gap) and not _at_door(at):
			return at
	return Vector3.INF


## The turn that puts something's back to the building it is beside.
func _outwards(home: Building, at: Vector3) -> float:
	var local := home.place.affine_inverse() * at
	var out := Vector3.LEFT if local.x < 0.0 else Vector3.RIGHT if local.x > home.size().x else Vector3.FORWARD
	out = home.place.basis * out
	return atan2(out.x, out.z)


## Like the map's own rule, but things can stand in the yard and near a house.
func _is_clear(at: Vector3, gap: float) -> bool:
	return maxf(absf(at.x), absf(at.z)) < _map.half_size - 2.5 and at.z < _map.squad_start()[0].z - 4.0 and _map.distance_to_house(at) > 1.1 \
			and _map.metres_from_track(at) > 1.6 and _map.is_dry(at) and not _placed.any(func(other: Vector3) -> bool: return Vector2(other.x - at.x, other.z - at.z).length() < gap) \
			and not _map.pieces.any(func(piece: Piece) -> bool: return piece.level == Piece.OUTSIDE and piece.position.distance_to(at) < piece.reach + 0.6)


func _at_door(at: Vector3) -> bool:
	for building: Building in _map.buildings_near(at):
		for door in building.doors:
			var way := building.section_at(door.x, door.y, 0.0).origin
			if Vector2(way.x - at.x, way.z - at.z).length() < 3.4:
				return true
	return false


## Those that block the way stand still, and can be sheltered behind.
func _stand(kind: String, at: Vector3, turn: float) -> void:
	var resting := "graze" if _rng.randf() < 0.65 else "idle"
	stand_still(_map, kind, _map.on_ground(_placed, at), turn, resting, _rng.randi())


static func stand_still(map: BattleMap, kind: String, at: Vector3, turn: float, resting: String, luck: int) -> void:
	var looks: Dictionary = Animal.KINDS[kind]
	var size: Vector3 = looks["size"]
	var stand := map.props.add(at, turn, 0)
	stand.make_unbreakable()
	stand.called = looks["called"]
	stand.add_block(Vector3(size.x, size.y, size.z), Vector3(0, size.y / 2, 0))
	_bring(map, kind, stand, resting, luck)


## Those that run away don't.
func _loose(kind: String, at: Vector3, resting: String) -> void:
	var holder := Node3D.new()
	_map.add_child(holder)
	holder.position = _map.on_ground(_placed, at)
	holder.rotation.y = _rng.randf() * TAU
	_bring(_map, kind, holder, resting, _rng.randi())


static func _bring(map: BattleMap, kind: String, holder: Node3D, resting: String, luck: int) -> void:
	var animal := Animal.new()
	holder.add_child(animal)
	animal.setup(kind, resting, map, luck)
	map.animals.append(animal)

class_name Muster
extends RefCounted
## Decides who the enemy are and where they wait, afresh for each battle, so
## that a place already fought over is a new problem the next time.

## CAMP keeps most of them together with a few sentries out, PATROLS splits them
## into bands, GARRISON puts them in and around a building, and PICKETS spreads
## them thinly.
enum Plan { CAMP, PATROLS, GARRISON, PICKETS }

## Nobody starts nearer to the squad than this, or closer to the edge.
const CLEAR_OF_SQUAD := 16.0
const CLEAR_OF_EDGE := 3.0
## Creatures start further off, so that nobody shoots them in their sleep before
## they have taken a step.
const CLEAR_OF_LAIR := 30.0
## Room between any two, and the most of them at windows and inside at the start.
const APART := 2.5
const MOST_UPSTAIRS := 3
const MOST_INSIDE := 3
## The share of archers among the chief's men.
const ARCHERS := Vector2(0.4, 0.7)
## And in a castle, where there are walls for them to shoot from.
const CASTLE_ARCHERS := Vector2(0.55, 0.75)
## The share of a castle's archers who are on the walls over the way in, and how much
## of it, from 0 to 1, somebody has to see to be of use there.
const ON_WALLS := Vector2(0.7, 1.0)
const COVERS := 0.4
## Room between two of those. They can be closer than others, as there are few gaps.
const SHOULDER_TO_SHOULDER := 1.5
## How often a place is drawn before settling for the last.
const TRIES := 60

var plan := Plan.CAMP
var _map: BattleMap
var _rng: RandomNumberGenerator
var _squad: Array[Vector3] = []
## Where someone could wait and still walk to the squad.
var _outside: Array[Vector3] = []
var _inside: Array[Vector3] = []
var _upstairs: Array[Vector3] = []
## Those of them that are on the walls of a castle.
var _walls: Array[Vector3] = []
## Gaps in the battlements from which archers can shoot at whoever is on the way in.
var gaps: Array[Vector3] = []
var _posts: Array[Dictionary] = []


func _init(map: BattleMap, nav: NavField, squad: Array[Vector3], rng: RandomNumberGenerator) -> void:
	_map = map
	_rng = rng
	_squad = squad
	var edge := map.half_size - CLEAR_OF_EDGE
	for id: int in nav.flood(squad[0], map.half_size * 8.0, []).cost:
		var p := nav.position_of(id)
		if maxf(absf(p.x), absf(p.z)) > edge or squad.any(func(other: Vector3) -> bool: return other.distance_to(p) < CLEAR_OF_SQUAD):
			continue
		if not map.is_post(p):
			continue
		var building := map.building_at(p)
		if building == null:
			_outside.append(p)
		elif building.level_at(p) == 0:
			_inside.append(p)
		elif is_lookout(building, p):
			_upstairs.append(p)
			_walls.append(p)
		elif building.is_wall_walk():
			# On the stair of a tower they would be in the way.
			continue
		elif building.level_at(p) < building.storeys and building.depth_inside(p) < 1.6:
			_upstairs.append(p)


## Whether archers can shoot over the battlements from there.
static func is_lookout(building: Building, p: Vector3) -> bool:
	var gate := building as Gatehouse
	return gate.is_on_balcony(p) if gate else building.is_wall_walk() and building.level_at(p) == building.top()


## Finds the gaps in the battlements, by what can be seen from everywhere on the walls.
func look_out(aim: Aim, approach: Array[Vector3]) -> void:
	for p in _walls:
		var seen := 0.0
		for at in approach:
			seen += aim.exposure(p + Vector3.UP * Senses.EYE, at) / approach.size()
		if seen >= COVERS:
			gaps.append(p)


## Returns the class and place of each enemy, the chief first. `last` is the
## plan used here the time before, which isn't used twice running.
func arrange(count: int, last := -1) -> Array[Dictionary]:
	var plans := Plan.values().filter(func(p: int) -> bool: return p != last and (p != Plan.GARRISON or not _inside.is_empty()))
	plan = plans[_rng.randi() % plans.size()]
	_posts.clear()
	var share := ARCHERS if gaps.is_empty() else CASTLE_ARCHERS
	var archers := roundi((count - 1) * _rng.randf_range(share.x, share.y))
	var brutes := count - 1 - archers
	var guards := 0 if gaps.is_empty() else roundi(archers * _rng.randf_range(ON_WALLS.x, ON_WALLS.y))
	archers -= guards
	var middle := _pick(_outside)
	match plan:
		Plan.CAMP:
			var sentries := mini(_rng.randi_range(2, 3), archers)
			_post("chief", _near(middle, 3.0))
			_band(middle, 7.0, brutes, archers - sentries)
			for i in sentries:
				_post("archer", _far_out(10.0) if _walls.is_empty() else _pick(_walls))
		Plan.PATROLS:
			_post("chief", _near(middle, 3.0))
			var bands := clampi(roundi(count / 3.0), 1, 3)
			for i in bands:
				# The first band is the chief's own.
				var at := middle if i == 0 else _far_out(12.0)
				_band(at, 5.0, _share(brutes, bands, i), _share(archers, bands, bands - 1 - i))
		Plan.GARRISON:
			var door := _pick(_inside)
			var building := _map.building_at(door)
			var windows := _upstairs.filter(func(p: Vector3) -> bool: return _map.building_at(p) == building or p in _walls)
			var rooms := _inside.filter(func(p: Vector3) -> bool: return _map.building_at(p) == building)
			var above := mini(_rng.randi_range(1, MOST_UPSTAIRS), archers) if not windows.is_empty() else 0
			var within := mini(_rng.randi_range(1, MOST_INSIDE), brutes)
			_post("chief", _pick(rooms))
			for i in above:
				_post("archer", _pick(windows))
			for i in within:
				_post("brute", _pick(rooms))
			_band(door, 12.0, brutes - within, archers - above)
		Plan.PICKETS:
			_post("chief", _near(middle, 3.0))
			for i in brutes + archers:
				var at_window := i < archers and not _upstairs.is_empty() and _rng.randf() < 0.25
				_post("archer" if i < archers else "brute", _pick(_upstairs) if at_window else _far_out(6.0))
	_man_the_walls(guards)
	return _posts


## Posts archers at the gaps in the battlements, to watch the way in. They spread
## out along the walls, so that one fire doesn't take them all.
func _man_the_walls(guards: int) -> void:
	for i in guards:
		var at := _pick(gaps, SHOULDER_TO_SHOULDER)
		for again in 3:
			var other := _pick(gaps, SHOULDER_TO_SHOULDER)
			at = other if _gap(other) > _gap(at) else at
		# When every gap is taken, the rest are elsewhere on the walls.
		_post("archer", at if _gap(at) >= SHOULDER_TO_SHOULDER else _pick(_walls))
		_posts[-1]["watching"] = _squad[_squad.size() / 2]


## Where creatures are: most often at their lair, but sometimes roaming. A pack
## may be split in two.
func prowl(creature: String, count: int, lair: Vector3) -> Array[Dictionary]:
	_posts.clear()
	var further := _outside.filter(func(p: Vector3) -> bool: return _squad.all(func(other: Vector3) -> bool: return other.distance_to(p) > CLEAR_OF_LAIR))
	if not further.is_empty():
		_outside.assign(further)
	var home := _pick(_outside) if _rng.randf() < 0.35 else _near(lair, 6.0)
	var away := _far_out(12.0) if count >= 4 and _rng.randf() < 0.5 else home
	for i in count:
		_post(creature, _near(home if i % 2 == 0 else away, 7.0))
	return _posts


func _post(id: String, at: Vector3) -> void:
	_posts.append({"class": id, "at": at, "exact": true})


func _band(middle: Vector3, spread: float, brutes: int, archers: int) -> void:
	for i in brutes + archers:
		_post("brute" if i < brutes else "archer", _near(middle, spread))


## The size of one of several nearly equal shares.
func _share(total: int, shares: int, which: int) -> int:
	return total / shares + int(which < total % shares)


## One of the places at random, with room around it if there is any.
func _pick(places: Array, apart := APART) -> Vector3:
	var at: Vector3
	for i in TRIES:
		at = places[_rng.randi() % places.size()]
		if _gap(at) >= apart:
			break
	return at


## Somewhere outside within `spread` metres. It widens the search if it's full.
func _near(middle: Vector3, spread: float) -> Vector3:
	var close := _outside.filter(func(p: Vector3) -> bool: return p.distance_to(middle) < spread and _gap(p) >= APART)
	return _near(middle, spread * 1.5) if close.is_empty() and spread < _map.half_size * 3.0 else _pick(close if not close.is_empty() else _outside)


## Somewhere outside, away from everyone else.
func _far_out(gap: float) -> Vector3:
	while true:
		for i in TRIES:
			var at: Vector3 = _outside[_rng.randi() % _outside.size()]
			if _gap(at) >= gap:
				return at
		gap *= 0.8
	return Vector3.ZERO


func _gap(at: Vector3) -> float:
	return _posts.reduce(func(least: float, post: Dictionary) -> float: return minf(least, post["at"].distance_to(at)), INF)

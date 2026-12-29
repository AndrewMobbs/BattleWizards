class_name Animal
extends AnimatedModel
## An ordinary animal, tame or wild, made by art/animals. It takes no side in a
## battle, and nothing harms it.
##
## Cattle, sheep and pigs only start at a loud noise. Fowls scatter a little way
## and settle again. Wild animals run off the map from anyone they notice.

## `scale` makes each the size that it was in the 16th century, when farm animals
## were small, because the models are all made near the size of a large dog.
## `size` is the space that it fills, for those that block the way. `wary` is how
## near someone can come before it moves off, and `pace` is metres a second.
const KINDS := {
	"cow": {"called": "cow", "scale": 1.22, "size": Vector3(0.56, 1.22, 1.75)},
	"kyloe": {"called": "cow", "scale": 1.10, "size": Vector3(0.54, 1.10, 1.60)},
	"sheep": {"called": "sheep", "scale": 0.80, "size": Vector3(0.36, 0.66, 0.95)},
	"heath_sheep": {"called": "sheep", "scale": 0.72, "size": Vector3(0.34, 0.60, 0.85)},
	"pig": {"called": "pig", "scale": 0.80, "size": Vector3(0.32, 0.70, 1.15)},
	"hen": {"called": "hen", "scale": 0.46, "wary": 2.4, "pace": 2.6},
	"cock": {"called": "cock", "scale": 0.52, "wary": 2.0, "pace": 2.6},
	"stag": {"called": "stag", "scale": 1.28, "wary": 17.0, "pace": 9.5},
	"hind": {"called": "hind", "scale": 1.12, "wary": 17.0, "pace": 9.5},
	"wolf": {"called": "wolf", "scale": 0.84, "wary": 12.0, "pace": 8.0},
	"fox": {"called": "fox", "scale": 0.42, "wary": 10.0, "pace": 6.5},
	"bear": {"called": "bear", "scale": 1.08, "wary": 11.0, "pace": 6.5},
}
const FOWLS := ["hen", "cock"]
## Seconds that each takes to look up before it runs, where that isn't at once.
const HESITATES := {"bear": 2.9, "hind": 0.35, "stag": 0.5, "wolf": 0.45, "fox": 0.3}
## How many ways to run it chooses between, and how far apart it looks along each.
const WAYS := 16
const LOOK_EVERY := 1.0
## Metres that a frightened fowl runs, and the seconds between its strolls.
const FLURRY := Vector2(2.5, 4.5)
const STROLL := Vector2(5.0, 16.0)

var kind := ""
var gone := false
var _map: BattleMap
var _calm := "idle"
var _rng := RandomNumberGenerator.new()
## Where it is running or strolling to, how fast, and how long until it begins.
var _to := Vector3.INF
var _pace := 0.0
var _wait := 0.0
var _until_stroll := 0.0


func _ready() -> void:
	# Only those that are moving, and fowls, need to think.
	set_process(false)


## `resting` is idle or graze. `on` is the map that it moves over.
func setup(of_kind: String, resting: String, on: BattleMap, seed: int) -> void:
	kind = of_kind
	_map = on
	_calm = resting
	_rng.seed = seed
	blend = 0.3
	_load_model("res://models/animals/%s.glb" % kind, KINDS[kind]["scale"] * _rng.randf_range(0.94, 1.06))
	body.material_override = _paint("animals/" + kind)
	_rest_after_actions()
	rest(resting)
	_player.seek(_rng.randf() * _player.current_animation_length, true)
	if kind in FOWLS:
		_until_stroll = _rng.randf_range(STROLL.x, STROLL.y)
		set_process(true)
	_rest_when_out_of_view()


func is_wild() -> bool:
	return "wary" in KINDS[kind] and kind not in FOWLS


## Someone it can see has moved near it.
func notice(someone: Vector3) -> void:
	if KINDS[kind].get("wary", 0.0) > global_position.distance_to(someone):
		_run_from(someone)


## A noise close by.
func take_fright(noise: Vector3) -> void:
	if "wary" in KINDS[kind]:
		_run_from(noise)
	else:
		act("start")


func _run_from(danger: Vector3) -> void:
	if gone or _to != Vector3.INF and _pace == KINDS[kind]["pace"]:
		return
	var away := Vector3(global_position.x - danger.x, 0, global_position.z - danger.z)
	if away.length() < 0.1:
		away = Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU)
	var far := _map.half_size * 3.0 if is_wild() else _rng.randf_range(FLURRY.x, FLURRY.y)
	_to = _best_way(away.normalized(), far)
	if _to == Vector3.INF:
		return
	_pace = KINDS[kind]["pace"]
	_wait = HESITATES.get(kind, 0.0)
	if _wait > 0.0:
		_turn_to(danger)
		act("start")
	else:
		rest("run")
	set_process(true)


## Where to run to: the way that is clear for longest and most nearly away from
## the danger. A wild animal's ends beyond the edge of the map.
func _best_way(away: Vector3, far: float) -> Vector3:
	var best := Vector3.INF
	var most := -INF
	for i in WAYS:
		var way := away.rotated(Vector3.UP, TAU * i / WAYS)
		var clear := _clear_along(way, far)
		var out := not _on_map(global_position + way * (clear + LOOK_EVERY))
		var worth := way.dot(away) * 10.0 + (minf(clear, 20.0) if not out else 30.0)
		if clear >= LOOK_EVERY and worth > most:
			most = worth
			best = global_position + way * clear
	return best


## How far it could go one way before something is in the way.
func _clear_along(way: Vector3, far: float) -> float:
	var clear := 0.0
	var in_way := _beside(way, far)
	while clear < far:
		var p := global_position + way * (clear + LOOK_EVERY)
		if not _on_map(p):
			return clear + LOOK_EVERY * 2.0
		p.y = _map.surface_height(p)
		if _map.building_at(p) or _map.is_deep(p) or p.y < _map.tide or absf(p.y - _map.surface_height(p - way)) > 1.1:
			return clear
		for piece in in_way:
			if piece.position.distance_to(p) < piece.reach + 1.0 and piece.gap_to(p + Vector3.UP * 0.3) < 0.5:
				return clear
		clear += LOOK_EVERY
	return far


## The scenery close to a straight line from here. A map has hundreds of pieces, and
## most of them are nowhere near.
func _beside(way: Vector3, far: float) -> Array[Piece]:
	var found: Array[Piece] = []
	var here := global_position
	for piece in _map.pieces:
		if piece.level != Piece.OUTSIDE:
			continue
		var x := piece.position.x - here.x
		var z := piece.position.z - here.z
		var room := piece.reach + 1.0
		var along := x * way.x + z * way.z
		if absf(x * way.z - z * way.x) < room and along > -room and along < far + LOOK_EVERY + room:
			found.append(piece)
	return found


func _on_map(p: Vector3) -> bool:
	return maxf(absf(p.x), absf(p.z)) < _map.half_size - 0.5


func _process(delta: float) -> void:
	if _to == Vector3.INF:
		_until_stroll -= delta
		if _until_stroll < 0.0:
			_stroll()
		return
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			rest("run")
		return
	var left := Vector3(_to.x - global_position.x, 0, _to.z - global_position.z)
	var step := _pace * delta
	if left.length() <= step or not _on_map(global_position):
		_arrive()
		return
	var p := global_position + left.normalized() * step
	p.y = _map.surface_height(p)
	global_position = p
	_turn_to(_to, delta * 9.0)


func _arrive() -> void:
	_to = Vector3.INF
	if not _on_map(global_position):
		# Over the hill, for as long as the battle lasts.
		gone = true
		visible = false
		set_process(false)
		return
	_until_stroll = _rng.randf_range(STROLL.x, STROLL.y)
	rest(_calm)
	set_process(kind in FOWLS)


## A few steps to another patch of ground.
func _stroll() -> void:
	_until_stroll = _rng.randf_range(STROLL.x, STROLL.y)
	var way := Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU)
	var clear := _clear_along(way, _rng.randf_range(1.0, 2.0))
	if clear < LOOK_EVERY:
		return
	_to = global_position + way * clear
	_pace = 0.55
	rest("walk")


func _turn_to(p: Vector3, share := 1.0) -> void:
	var turn := atan2(global_position.x - p.x, global_position.z - p.z)
	global_rotation.y = lerp_angle(global_rotation.y, turn, clampf(share, 0.0, 1.0))

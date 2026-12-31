class_name WalkPlan
extends RefCounted
## Where the selected wizard can go this turn, on foot or by a flight that they
## have been given, and the drawing of it.

var battle: Battle
## Everywhere in reach, or null when nobody is about to walk.
var reach: NavField.Reach
## The same without walking through fire, or null if nothing burns.
var safe: NavField.Reach
## Where a flight could take them, or null if they can't fly. Anywhere else in
## reach they walk to.
var landing: Flying.Landing
## The shape that was drawn last.
var shape: ReachView
## Walls and towers whose tops the wizard could walk along, as last drawn.
var climbed: Array[Building] = []
## How many drawings are being made. The ground must not change until there are none.
var at_work := 0

## Goes up when a drawing is out of date.
var _latest := 0
## Drawings under way on other threads, which read the map.
var _tasks: Array[int] = []


func _init(for_battle: Battle) -> void:
	battle = for_battle


func forget() -> void:
	_latest += 1
	if shape:
		shape.cancelled = true
	reach = null
	safe = null
	landing = null


## Finds out where someone can walk within a distance, or fly with this much
## movement, and draws it.
func work_out(unit: Unit, distance: float, movement: float) -> void:
	var others := battle.positions_except(unit, true)
	var swims := unit.is_at_home_in_water()
	reach = battle.nav.flood(unit.global_position, distance, others, {}, INF, false, swims)
	if not battle.lingering.hot.is_empty():
		safe = battle.nav.flood(unit.global_position, distance, others, battle.lingering.hot, INF, false, swims)
	if Flying.is_ready(unit):
		landing = battle.flying.landings(unit, movement)
	_draw(unit, distance)


## Whether they would fly to a place, and not walk.
func is_flight(destination: Vector3) -> bool:
	return landing != null and landing.cost.has(battle.nav.node_at(destination))


## A path to a place, which avoids fire if it can.
func route(destination: Vector3) -> PackedVector3Array:
	if is_flight(destination):
		return battle.flying.route(landing, destination)
	if safe:
		var path := battle.nav.path_to(safe, destination)
		if not path.is_empty():
			return path
	return battle.nav.path_to(reach, destination) if reach else PackedVector3Array()


## The ground must not change while another thread is reading it.
func finished() -> void:
	while at_work > 0:
		await battle.get_tree().process_frame


## Waits for other threads, because the map is about to go.
func close() -> void:
	if shape:
		shape.cancelled = true
	for task in _tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	_tasks.clear()


## The work is done on another thread, so that it doesn't hold up the picture.
func _draw(unit: Unit, distance: float) -> void:
	var drawing := _latest
	at_work += 1
	# A truer measure than the quick one that orders use until this is ready. It
	# goes a little further than they can walk, to know how the edge runs.
	var others := battle.positions_except(unit, true)
	var exact := await battle.nav.flood_in_background(battle.get_tree(), unit.global_position, distance + 1.0, others, {}, INF, true, unit.is_at_home_in_water())
	exact.limit = distance
	var out_of_fire: NavField.Reach = null
	if drawing == _latest and safe:
		out_of_fire = await battle.nav.flood_in_background(battle.get_tree(), unit.global_position, distance, others, battle.lingering.hot.duplicate(), INF, true, unit.is_at_home_in_water())
	if drawing == _latest:
		reach = exact
		safe = out_of_fire
		await _outline()
	at_work -= 1


## Draws the same area again, after a change in which floors are shown.
func redraw() -> void:
	# Until the truer measure is ready, there is no drawing to replace.
	if reach == null or reach.limit == INF:
		return
	at_work += 1
	await _outline()
	at_work -= 1


## Everywhere they can go, on foot or through the air.
func _all_in_reach() -> NavField.Reach:
	if landing == null:
		return reach
	var all := NavField.Reach.new()
	all.start = reach.start
	all.limit = landing.limit
	all.cost = landing.cost.duplicate()
	for id: int in reach.cost:
		# As far from the edge as it is on foot.
		all.cost[id] = minf(all.cost.get(id, INF), all.limit - reach.limit + reach.cost[id])
	return all


func _outline() -> void:
	if shape:
		shape.cancelled = true
	var made := battle.cutaway.reach_view(_all_in_reach())
	shape = made
	var task := WorkerThreadPool.add_task(made.build)
	_tasks.append(task)
	while not WorkerThreadPool.is_task_completed(task):
		await battle.get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	_tasks.erase(task)
	if not made.cancelled:
		climbed = made.climbed
		battle.overlays.show_reach(made)

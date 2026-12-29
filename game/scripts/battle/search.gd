class_name Search
extends RefCounted
## Looks for the best place that somebody could get to. What makes a place good is
## up to whoever asks: they give a score for each, and the highest wins.
##
##     var search := Search.new(battle, await battle.routes(unit, unit.mp), unit.global_position)
##     var goal := await search.best(search.some(40), func(node: int) -> float: return -search.cost(node))
##     var path := search.way(goal)

## Stands for just where they are, which may be between two places on the grid. A
## step back from the battlements, they might see nothing.
const HERE := -1
## What `best` finds when nowhere will do.
const NOWHERE := -2

var _battle: Battle
var _reach: NavField.Reach
var _from: Vector3


func _init(battle: Battle, reach: NavField.Reach, from: Vector3) -> void:
	_battle = battle
	_reach = reach
	_from = from


## Everywhere that can be reached.
func all() -> Array[int]:
	var found: Array[int] = []
	found.assign(_reach.cost.keys())
	return found


func has(node: int) -> bool:
	return _reach.cost.has(node)


## Everywhere that will do, in the same order. It takes as many frames as it needs,
## as there can be more than ten thousand places.
func where(will_do: Callable) -> Array[int]:
	var found: Array[int] = []
	var pacer := Pacer.new(_battle.get_tree())
	for node: int in _reach.cost:
		if pacer.is_due():
			await pacer.rest()
		if will_do.call(node):
			found.append(node)
	return found


## Staying put, and up to so many other places.
func here_or_some(most: int) -> Array[int]:
	var found: Array[int] = [HERE]
	found.append_array(some(most))
	return found


## Up to so many places at random, out of all that can be reached or those in `among`.
## The same one may be there twice.
func some(most: int, among := all()) -> Array[int]:
	var found: Array[int] = []
	for i in mini(most, among.size()):
		found.append(among[_battle.rng.randi() % among.size()])
	return found


func place(node: int) -> Vector3:
	return _from if node == HERE else _battle.nav.position_of(node)


## What it takes to walk there.
func cost(node: int) -> float:
	return 0.0 if node == HERE else _reach.cost[node]


## How far it is there from the nearest of some people, up to `most`.
func gap(node: int, people: Array, most: float) -> float:
	var nearest := most
	for unit: Unit in people:
		nearest = minf(nearest, unit.global_position.distance_to(place(node)))
	return nearest


## Whichever has the highest score, if that is more than `least`, or NOWHERE. The
## first wins a tie. It takes as many frames as it needs.
func best(nodes: Array[int], score: Callable, least := -INF) -> int:
	var goal := NOWHERE
	var most := least
	var pacer := Pacer.new(_battle.get_tree())
	for node in nodes:
		if pacer.is_due():
			await pacer.rest()
		var worth: float = score.call(node)
		if worth > most:
			most = worth
			goal = node
	return goal


## The path there, or nothing if there is no need to move.
func way(node: int) -> PackedVector3Array:
	if node < 0:
		return PackedVector3Array()
	var path := _battle.nav.path_to(_reach, place(node))
	return path if path.size() > 1 else PackedVector3Array()

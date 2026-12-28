class_name Sightlines
extends Node
## Remembers who could see and be seen from places that the enemy are thinking
## of. The wizards stand still in the enemy's turn, so what one bandit has worked
## out is true for the rest. While somebody walks or shoots, it works ahead on
## the places that the next ones will ask about, so that nobody waits for them to
## make up their minds.

## Longest time to spend on that in each frame.
const SLICE_USEC := 2000

var battle: Battle
## By wizard, and then by place: the share of a person standing there that the
## wizard could see, and the share of the wizard that they could.
var _shown := {}
var _seen := {}
## Where each wizard was thought to be when that was worked out, and what the
## walls and fog were like.
var _places := {}
var _state := 0
## Pairs of a place and a wizard to look at when there is time.
var _ahead: Array[Vector2i] = []
var _next := 0
var _wizards: Array[Unit] = []


func _init(for_battle: Battle) -> void:
	battle = for_battle


func _ready() -> void:
	set_process(false)


## Forgets everything, at the start of a turn.
func forget() -> void:
	_shown.clear()
	_seen.clear()
	_places.clear()
	stop()


## Gives up on whatever nobody has asked about yet.
func stop() -> void:
	_ahead.clear()
	_next = 0
	set_process(false)


## Throws away what is no longer true. Call it before asking anything, whenever
## somebody may have been moved, or a wall or some fog may have changed.
func check() -> void:
	var state := battle.nav.version
	for fog: FogBank in battle.lingering.of(FogBank):
		state = hash([state, fog.at, fog.radius])
	if state != _state:
		_state = state
		_shown.clear()
		_seen.clear()
		_places.clear()
	for wizard: Unit in battle.watch.known:
		var at: Vector3 = battle.watch.known[wizard]
		if _places.get(wizard, Vector3.INF) != at:
			_places[wizard] = at
			_shown[wizard] = {}
			_seen[wizard] = {}


## How much of somebody standing at a place a wizard would see, from 0 to 1.
func shown(node: int, wizard: Unit) -> float:
	var known: Dictionary = _shown[wizard]
	if not known.has(node):
		known[node] = battle.aim.exposure(_places[wizard] + Vector3.UP * wizard.eye_height(), battle.nav.position_of(node))
	return known[node]


## How much of a wizard they would see from there.
func seen(node: int, wizard: Unit) -> float:
	var known: Dictionary = _seen[wizard]
	if not known.has(node):
		known[node] = battle.aim.exposure(battle.nav.position_of(node) + Vector3.UP * Senses.EYE, _places[wizard])
	return known[node]


## Looks at these places, as seen by every wizard, when there is time.
func look_ahead(nodes: Array[int]) -> void:
	_wizards.assign(battle.watch.known.keys())
	for node in nodes:
		for i in _wizards.size():
			_ahead.append(Vector2i(node, i))
	set_process(true)


func _process(_delta: float) -> void:
	check()
	var began := Time.get_ticks_usec()
	while _next < _ahead.size() and Time.get_ticks_usec() - began < SLICE_USEC:
		var pair := _ahead[_next]
		_next += 1
		var wizard := _wizards[pair.y]
		if wizard in battle.watch.known:
			shown(pair.x, wizard)
			seen(pair.x, wizard)
	if _next >= _ahead.size():
		stop()

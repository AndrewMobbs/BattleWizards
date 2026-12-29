class_name BattleTest
extends TestCase
## The base of every test that needs a battle. Each test gets a fresh one, on
## the plain map unless it goes elsewhere.

var battle: Battle
## How the next battle is set out.
var setup: Setup


## Whether everyone is seen and alert and nobody reacts. See Setup.simplify.
func is_scripted() -> bool:
	return false


func is_in_town() -> bool:
	return false


func before() -> void:
	setup = Setup.new().rehearse()
	if is_scripted():
		setup.simplify()
	setup.in_town = is_in_town()
	await _open_battle()


func after() -> void:
	battle.queue_free()
	await tree.process_frame


func _open_battle() -> void:
	Battle.next = setup
	battle = load("res://scenes/main.tscn").instantiate()
	Battle.next = null
	tree.root.add_child(battle)
	while battle.busy:
		await tree.process_frame


func place(unit: Unit, at: Vector3) -> void:
	unit.global_position = battle.nav.ground_below(at)
	await battle.physics_settled()
	battle.refresh()


func in_house(x: float, y: float, z: float) -> Vector3:
	return battle.map.house * Vector3(x, y + 0.1, z)


func wizard(id: String) -> Unit:
	for unit in battle.units:
		if unit.class_id == id:
			return unit
	return null


## Moves every bandit out of the way, leaving one to use.
func lone_foe(kind := "") -> Unit:
	var foes := battle.living(Unit.Team.FOE)
	if kind:
		foes.sort_custom(func(a: Unit, b: Unit) -> bool: return a.class_id == kind and b.class_id != kind)
	for i in range(1, foes.size()):
		foes[i].alive = false
		foes[i].collision_layer = 0
	return foes[0]


## Takes every other wizard out of the battle.
func alone(who: Unit) -> void:
	for unit in battle.living(Unit.Team.WIZARDS):
		if unit != who:
			unit.alive = false
			unit.collision_layer = 0


func flat_gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## A wide open stretch of ground: no scenery within the radius.
func clearing(radius: float) -> Vector3:
	for z in range(14, -18, -1):
		for x in range(-16, 17):
			var p := Vector3(x, 0, z)
			var clear := battle.map.distance_to_house(p) > radius + 2.0
			for piece in battle.map.pieces:
				if piece.level == Piece.OUTSIDE and flat_gap(piece.position, p) < radius + 1.3:
					clear = false
			if clear:
				p.y = battle.map.ground_height(p)
				return p
	check(false, "the map has a clearing")
	return Vector3.ZERO


## Has a spell happen somewhere, however far away that is.
func cast_at(id: String, at: Vector3, by: Unit = battle.units[0]) -> void:
	var cast := Cast.new(battle, by, id, at)
	await cast.spell.happen(cast)


## How many casts it takes until a piece is gone.
func casts_to_break(piece: Piece, at: Vector3) -> int:
	var druid := wizard("druid")
	for i in 6:
		await cast_at("break_stone", at, druid)
		if not is_instance_valid(piece) or piece.is_queued_for_deletion():
			return i + 1
	return 99


## Two units facing each other across open ground.
func duel(gap: float, foe_class := "brute") -> Array[Unit]:
	var foe: Unit
	for unit in battle.living(Unit.Team.FOE):
		if unit.class_id == foe_class and foe == null:
			foe = unit
		else:
			unit.alive = false
			unit.collision_layer = 0
	var centre := clearing(4.0)
	for i in range(1, 6):
		battle.units[i].alive = false
	await place(battle.selected, centre + Vector3(0, 0, gap / 2))
	await place(foe, centre + Vector3(0, 0, -gap / 2))
	foe.face(battle.selected.global_position)
	foe.start_turn()
	return [battle.selected, foe]


## Open ground well away from the house, with every tree and stone removed.
func bare_ground() -> Vector3:
	var at := Vector3.INF
	for z in range(10, -11, -1):
		for x in range(-10, 11):
			if at == Vector3.INF and battle.map.distance_to_house(Vector3(x, 0, z)) > 8.0:
				at = Vector3(x, 0, z)
	check(at != Vector3.INF, "there is open ground")
	for piece: Piece in battle.map.pieces.duplicate():
		if piece.level == Piece.OUTSIDE and flat_gap(piece.position, at) < 10.0:
			battle.map.pieces.erase(piece)
			piece.queue_free()
	await battle.harm.ground_changed(at, 11.0)
	return battle.nav.ground_below(at + Vector3.UP * 5)


## Fights the battle that a campaign asks for.
func go_to_mission(mission: Mission) -> void:
	await after()
	setup.mission = mission
	setup.hundred = mission.hundred
	await _open_battle()


## Leaves for another place, with a new battle there.
func go_to(hundred: Hundred) -> void:
	await after()
	setup.mission = null
	setup.hundred = hundred
	await _open_battle()


## Leaves every door of a stronghold standing open, for tests of what is behind them.
func open_doors() -> void:
	await battle.siege.stand_all(true)


## Puts some of the squad close together, and takes the rest and all but one
## bandit out of it. Returns the middle of the ground they are on.
func huddle(count: int) -> Vector3:
	lone_foe()
	for i in range(count, 6):
		battle.units[i].alive = false
		battle.units[i].collision_layer = 0
	var at := await bare_ground()
	for i in count:
		await place(battle.units[i], at + Vector3((i - 1) * 1.1, 0, 3))
	return at

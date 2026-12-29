class_name Siege
extends RefCounted
## The doors of a stronghold: who may open them, how they are hacked down, and what
## those who came to storm the place do while they are shut out.

## Nobody shuts a door on somebody who is nearer to it than this.
const IN_THE_WAY := 0.45
## How near somebody has to be to strike at a door, from the middle of them.
const ARMS_REACH := 1.5
## A weaker door counts as nearer: each point of its health is worth so much walking.
const WEAKEST := 0.1
## How far it can be from anywhere to anywhere, in metres on foot.
const FURTHEST := 300.0

var battle: Battle
var guns: Gunnery
## What those outside are going for, or null if they have a way in, or none to a door.
var target: Door:
	get:
		return target if is_instance_valid(target) and target.hp > 0 and not target.is_open else null
## Whether they have had enough, and are going home.
var given_up := false
## Whether this is a place with doors, though they may all be down by now.
var _is_stronghold := false
## The signs over the player's own doors.
var _signs: Dictionary[Door, DoorSign] = {}
## The enemies who have no way to any wizard.
var _shut_out: Dictionary[Unit, bool] = {}
## For how many turns they have got nowhere, and how things were the turn before.
var _wasted := 0
var _state := Vector2i.ZERO


func _init(for_battle: Battle) -> void:
	battle = for_battle
	guns = Gunnery.new(for_battle)


func doors() -> Array[Door]:
	var found: Array[Door] = []
	for piece in battle.map.pieces:
		if piece is Door:
			found.append(piece)
	return found


func shut_doors() -> Array[Door]:
	return doors().filter(func(door: Door) -> bool: return not door.is_open)


## Shuts everything before the battle begins, once everyone is in their place.
func shut_up() -> void:
	_is_stronghold = not doors().is_empty()
	await stand_all(false)
	await guns.bring_up()
	if is_ours():
		for door in doors():
			_signs[door] = DoorSign.new(door)
			door.add_child(_signs[door])


## Has every door stand open or shut at once.
func stand_all(open: bool) -> void:
	for door in doors():
		door.stand(open)
	for door in doors():
		await battle.harm.ground_changed(door.global_position, door.wide + 1.0)


## The door whose sign is at a place on the screen, or null.
func door_named_at(screen: Vector2) -> Door:
	for door in doors():
		if door in _signs and _signs[door].is_at(screen):
			return door
	return null


# --- Opening and shutting ---

## Whether the player's side holds the place, and so has its keys and bars.
func is_ours() -> bool:
	return battle.warband.is_assault()


## Why the player can't open or shut a door now, or nothing.
func why_not(door: Door) -> String:
	if not is_ours():
		return "The %s is barred from inside" % door.called
	if door.moved_on == battle.turn:
		return "The %s has been opened or shut already this turn" % door.called
	if battle.fires.on(door):
		return "The %s is on fire" % door.called
	if door.is_open and battle.units.any(func(unit: Unit) -> bool: return not unit.fled and (unit.alive or unit.is_down()) and door.gap_to(unit.global_position + Vector3.UP * 0.5) < IN_THE_WAY):
		return "Somebody is standing in the doorway"
	return ""


## Opens a shut door or shuts an open one. It takes nobody's movement, but each can
## only be moved once a turn, so whoever opens one to strike leaves it open behind them.
func move(door: Door) -> void:
	if battle.busy or battle.over or not battle.player_turn:
		return
	var reason := why_not(door)
	if reason:
		battle.hud.say(reason)
		return
	battle.busy = true
	battle.ability = ""
	battle.refresh()
	door.moved_on = battle.turn
	battle.hud.say("The %s is %s" % [door.called, "shut" if door.is_open else "open"])
	await door.swing(not door.is_open)
	await battle.harm.ground_changed(door.global_position, door.wide + 1.0)
	battle.watch.look()
	battle.busy = false
	battle.refresh()


## What the player reads when pointing at a door.
func describe(door: Door) -> String:
	var lines := PackedStringArray(["The %s, %s  %d/%d" % [door.called, "open" if door.is_open else "shut", door.hp, door.whole]])
	var reason := why_not(door)
	if reason and is_ours():
		lines.append(reason)
	elif is_ours():
		lines.append("Click to %s it" % ("shut" if door.is_open else "open"))
	elif not door.is_open:
		lines.append("Barred. Fire, Break stone or blades will open it")
	return "\n".join(lines)


# --- Hacking ---

func is_beside(door: Door, at: Vector3) -> bool:
	return door.gap_to(at + Vector3.UP) < ARMS_REACH


## Whether somebody there could strike at the door that they are all going for.
func is_at_target(at: Vector3) -> bool:
	return target != null and is_beside(target, at)


## The blow that somebody would strike at a door with, or nothing.
func blow_of(unit: Unit) -> String:
	for id: String in unit.abilities:
		if unit.ability(id).get("melee", false) and unit.ability(id)["damage"] > 0:
			return id
	return ""


func damage_of(unit: Unit) -> int:
	return roundi(unit.ability(blow_of(unit))["damage"] * Rules.HACKING)


## What a wizard beside an enemy's door can do about it.
func tasks(unit: Unit) -> Array[Dictionary]:
	var list: Array[Dictionary] = guns.tasks(unit)
	if is_ours() or unit.dragging or blow_of(unit) == "":
		return list
	for door in shut_doors():
		if is_beside(door, unit.global_position):
			list.append({"name": "Hack at the %s" % door.called, "cost": Rules.HACK_COST, "reason": "not enough movement points" if unit.mp < Rules.HACK_COST else "", "act": hack.bind(unit, door)})
	return list


func hack(unit: Unit, door: Door) -> void:
	unit.mp -= Rules.HACK_COST
	unit.face(door.global_position)
	battle.harm.culprit = unit.team
	battle.harm.by_magic = false
	await unit.perform(blow_of(unit))
	var at := door.global_transform * Vector3(clampf(door.to_local(unit.global_position).x, -door.wide / 2, door.wide / 2), 1.2, Door.THICK / 2)
	var damage := damage_of(unit)
	battle.fx.burst(at, Color("8a6a45"), 16, 2.5, 0.12, 0.6)
	battle.fx.floating_text(at + Vector3.UP * 0.6, "-%d" % damage, Color("e0b878"))
	battle.watch.noise(at, Senses.BLAST_NOISE, at)
	door.hp -= damage
	if door.hp > 0:
		battle.hud.say("%s hacks at the %s" % [unit.title, door.called])
		return
	battle.hud.say("%s breaks down the %s" % [unit.title, door.called])
	await battle.harm.bring_down(battle.map.fell([door] as Array[Piece]), at, door.wide)


## Has an enemy with nobody to strike go on at the door that they have reached.
func hack_if_beside(foe: Unit) -> bool:
	if foe.mp < Rules.HACK_COST or not _can_hack(foe) or not is_at_target(foe.global_position):
		return false
	await battle.rig.frame(foe.global_position, target.global_position)
	await hack(foe, target)
	await battle.get_tree().create_timer(0.3).timeout
	battle.rig.unframe()
	return true


func _can_hack(foe: Unit) -> bool:
	return foe.ability(foe.usual_attack()).get("melee", false) and not foe.nerve.broken


## Whether they could get a door open, with a blade or by magic.
func _can_break(foe: Unit) -> bool:
	return _can_hack(foe) or "blight" in foe.abilities and not foe.nerve.broken


# --- Those outside, and those within ---

## Whether somebody has no way to any wizard, because of a shut door.
func is_shut_out(unit: Unit) -> bool:
	return unit in _shut_out


## Finds out who can get to whom at the start of the enemy's turn, and has those who
## came to storm the place settle on a door, or give up.
func confer() -> void:
	target = null
	_shut_out.clear()
	if not _is_stronghold or not battle.setup.tactics:
		return
	if not shut_doors().is_empty():
		await _find_shut_out()
	if is_ours():
		if not _shut_out.is_empty():
			await _choose_door()
		_take_stock()


func _find_shut_out() -> void:
	var met: Dictionary[Unit, bool] = {}
	for wizard in battle.living(Unit.Team.WIZARDS):
		if wizard in met:
			continue
		var reach := await _reach_of(wizard)
		for unit in battle.units:
			if reach.cost.has(battle.nav.node_at(unit.global_position, 1.2)):
				met[unit] = true
	for foe in battle.living(Unit.Team.FOE):
		if foe not in met:
			_shut_out[foe] = true


func _reach_of(unit: Unit) -> NavField.Reach:
	return await battle.nav.flood_in_background(battle.get_tree(), unit.global_position, FURTHEST, [] as Array[Vector3])


## They all go for one: the nearest, unless another is nearly down.
func _choose_door() -> void:
	var least := INF
	var reach := await _reach_of(_shut_out.keys()[0])
	for door in shut_doors():
		var node := battle.nav.node_at(door.front()[0], 1.2)
		if reach.cost.has(node) and reach.cost[node] + door.hp * WEAKEST < least:
			least = reach.cost[node] + door.hp * WEAKEST
			target = door


## They give up when nothing has come of it for some turns, and sooner if there is
## nobody left who could break a door, or no door to get to.
func _take_stock() -> void:
	var doors_left := shut_doors().reduce(func(sum: int, door: Door) -> int: return sum + door.hp, 0) as int
	var squad := battle.living(Unit.Team.WIZARDS).reduce(func(sum: int, wizard: Unit) -> int: return sum + wizard.hp, 0) as int
	var is_better := doors_left < _state.x or squad < _state.y
	_state = Vector2i(doors_left, squad)
	_wasted = 0 if is_better else _wasted + 1
	var hopeless := _shut_out.size() == battle.living(Unit.Team.FOE).size() and (target == null or not _shut_out.keys().any(_can_break)) and not guns.is_manned()
	if _wasted >= (Bands.SIEGE_HOPELESS if hopeless else Bands.SIEGE_PATIENCE):
		given_up = true
		battle.hud.say("They have had enough, and give up the attack")

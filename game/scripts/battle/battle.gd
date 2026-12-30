class_name Battle
extends Node3D
## Runs a battle: whose turn it is, what the player orders, and how it ends.
## Everything else is in the parts below, each of which knows the battle.

## How the next battle is set out. Give it here before the scene loads.
static var next: Setup

var setup: Setup = next if next else Setup.new()
var map: BattleMap = setup.make_map()
var nav: NavField
var rng := RandomNumberGenerator.new()

# What happens to people.
var aim := Aim.new(self)
var harm := Harm.new(self)
var watch := Watch.new(self)
var morale := Morale.new(self)
var pack := Pack.new(self)
var warband := Warband.new(self)
var siege := Siege.new(self)
var sightlines := Sightlines.new(self)
var fallen := Fallen.new(self)
var lingering := Lingering.new(self)
var fires := Fires.new(self)
var walking := Walking.new(self)
var flying := Flying.new(self)
var spawner := Spawner.new(self)
var foe_turn := FoeTurn.new(self)
var commons := Commons.new(self)
var ending := Ending.new(self)

# What the player sees and points at.
var fx := Effects.new()
var rig := CameraRig.new()
var hud := Hud.new()
var overlays := Overlays.new()
var cutaway: Cutaway
var pointer := Pointer.new(self)
var walks := WalkPlan.new(self)
var previews := Previews.new(self)

var units: Array[Unit] = []
var crowd: Array[Unit] = []
var selected: Unit
var ability := ""
var sprint := false
## Whether Shift has been pressed and nothing else since. It turns sprinting on
## or off when it is let go, so that Shift+Tab doesn't.
var _only_shift := false
var turn := 1
var player_turn := true
var busy := true
var over := false
## How it ended, once it is over.
var won := false
## Where a wall of flame starts, once the player has chosen, or INF.
var line_from := Vector3.INF


func _ready() -> void:
	if setup.is_rehearsal():
		rng.seed = setup.luck
	else:
		rng.randomize()
	add_child(map)
	add_child(fx)
	add_child(lingering)
	add_child(sightlines)
	add_child(rig)
	add_child(hud)
	map.build()
	add_child(Daylight.new(map))
	if setup.hundred:
		setup.hundred.restore_land(map)
	fires.survey()
	cutaway = Cutaway.new(self)
	rig.limit = map.half_size + 2.0
	await physics_settled()
	nav = NavField.new(get_world_3d().direct_space_state, map.half_size, map.deepest)
	for bog in map.bogs:
		lingering.make_swamp(bog["at"], bog["radius"], true)
	add_child(overlays)
	spawner.everyone()
	await siege.shut_up()
	warband.begin()
	commons.settle_in()
	hud.ability_pressed.connect(choose_ability)
	hud.reserve_pressed.connect(toggle_reserve)
	hud.task_pressed.connect(do_task)
	hud.end_turn_pressed.connect(end_turn)
	hud.sprint_toggled.connect(toggle_sprint)
	await physics_settled()
	await _prepare_effects()
	if not setup.is_rehearsal():
		add_child(Fineness.new())
	watch.look()
	busy = false
	select(units[0])
	if setup.hundred:
		_restore_marks()
	hud.say("Drive them off" if setup.hundred == null else setup.hundred.title)


## Brings back what earlier battles here did to the ground.
func _restore_marks() -> void:
	for swamp in setup.hundred.swamps_left():
		lingering.make_swamp(swamp["at"], swamp["radius"])
	for scorch in setup.hundred.scorches_left():
		fx.scorch(scorch["at"], scorch["radius"], scorch["strength"])


## Has the place remember what this battle did to it.
func leave_marks() -> void:
	setup.hundred.remember(map, lingering.made_swamps())
	commons.leave_marks()


## The map goes too, so nothing may still be reading it.
func _exit_tree() -> void:
	if nav:
		nav.close()
	walks.close()


## Changes to scenery are only visible to queries after a physics step.
func physics_settled() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame


## Shows every kind of effect once behind a loading screen. The graphics driver
## prepares each on first use, which would otherwise freeze the first fireball.
func _prepare_effects() -> void:
	hud.set_loading(true)
	rig.look_at_point(units[0].global_position)
	await get_tree().process_frame
	var rehearsal := Effects.new()
	add_child(rehearsal)
	fx.kept_ready = rehearsal.rehearse(units[0].global_position + Vector3.UP)
	await get_tree().create_timer(0.3).timeout
	rehearsal.queue_free()
	hud.set_loading(false)


func living(team: Unit.Team) -> Array[Unit]:
	return units.filter(func(u: Unit) -> bool: return u.alive and u.team == team)


## The same without anyone who is only an illusion.
func real(team: Unit.Team) -> Array[Unit]:
	return living(team).filter(func(u: Unit) -> bool: return u.double_of == null)


## Where everyone else stands. With `known`, only those the player can see, so
## that nothing on the screen gives away the rest.
func positions_except(unit: Unit, known := false) -> Array[Vector3]:
	var positions: Array[Vector3] = []
	for other in units:
		if other != unit and other.alive and other.is_inside_tree() and (other.is_known() or not known):
			positions.append(other.global_position)
			# Something broad takes up the room of several people.
			for i in 6 if other.girth > Unit.RADIUS + 0.05 else 0:
				positions.append(other.global_position + Vector3(other.girth - Unit.RADIUS, 0, 0).rotated(Vector3.UP, i * TAU / 6))
	return positions


# --- Orders ---

func select(unit: Unit) -> void:
	if is_instance_valid(selected):
		selected.named = selected.is_chief or selected.is_creature or selected.chosen != null
	selected = unit
	if unit:
		unit.named = true
	ability = ""
	if unit:
		rig.follow(unit)
	refresh()


func choose_ability(id: String) -> void:
	if busy or selected == null:
		return
	var reason := selected.why_not(id)
	if reason:
		hud.say("%s: %s" % [selected.ability(id)["name"], reason])
		return
	ability = "" if ability == id else id
	refresh()


## Saves enough movement and energy for an ability, so that walking can't use
## them up, or stops saving them. Only one ability at a time.
func toggle_reserve(id: String) -> void:
	if busy or over or not player_turn or selected == null:
		return
	var reason := selected.why_not(id)
	if reason:
		hud.say("%s: %s" % [selected.ability(id)["name"], reason])
		return
	selected.reserved = "" if selected.reserved == id else id
	# Back to walking, to show what is left for it.
	ability = ""
	refresh()


## What a wizard can do besides use an ability: help the fallen, leave, or
## drink something from their belt.
func tasks_for(unit: Unit) -> Array[Dictionary]:
	if unit.double_of:
		return []
	var list := fallen.tasks(unit) + siege.tasks(unit)
	if unit.wizard == null or unit.dragging:
		return list
	for slot: String in ["belt_1", "belt_2"]:
		if slot in unit.wizard.worn:
			var item := Items.of(unit.wizard.worn[slot])
			list.append({"name": item["name"], "cost": Rules.DRINK_COST, "reason": "not enough movement points" if unit.mp < Rules.DRINK_COST else "", "act": drink_from.bind(unit, slot)})
	return list


## Drinks what is in a slot of their belt.
func drink_from(unit: Unit, slot: String) -> void:
	var item := Items.of(unit.wizard.worn[slot])
	var drink: Dictionary = item["drink"]
	unit.wizard.worn.erase(slot)
	unit.mp -= Rules.DRINK_COST
	await unit.perform("mend")
	unit.change_hp(drink.get("health", 0))
	unit.energy = minf(unit.max_energy, unit.energy + drink.get("energy", 0.0))
	morale.steady(unit, drink.get("nerve", 0.0))
	fx.burst(unit.global_position + Vector3.UP, Color(0.95, 0.75, 0.35), 20, 2.0, 0.15, 0.7)
	hud.say("%s drinks a %s" % [unit.title, item["name"].to_lower()])


## Shows who the chosen wizard is and what they carry.
func show_sheet() -> void:
	if selected and selected.wizard and not busy:
		hud.show_sheet(selected.wizard)


## Does one of the things that the wizard's surroundings allow.
func do_task(index: int) -> void:
	if busy or over or not player_turn or selected == null or not selected.alive:
		return
	var tasks := tasks_for(selected)
	if index >= tasks.size():
		return
	if tasks[index]["reason"]:
		hud.say("%s: %s" % [tasks[index]["name"], tasks[index]["reason"]])
		return
	busy = true
	ability = ""
	await tasks[index]["act"].call()
	watch.look()
	busy = false
	check_over()
	if not over and not selected.alive:
		select(living(Unit.Team.WIZARDS)[0])
	else:
		refresh()


## Nobody sprints with someone in tow.
func is_sprinting(unit: Unit) -> bool:
	return sprint and unit.dragging == null


## How much more effort walking takes than usual.
func pace(unit: Unit) -> float:
	return Rules.DRAGGING if unit.dragging else 1.0


func toggle_sprint() -> void:
	sprint = not sprint
	refresh()


## Recalculates what the selected unit can do and redraws the previews.
func refresh() -> void:
	previews.forget()
	line_from = Vector3.INF
	overlays.clear()
	walks.forget()
	var names := "Turn %d: %s" % [turn, "your wizards" if player_turn else "the enemy"]
	if setup.hiding and player_turn:
		names += "    Enemies in sight: %d" % watch.spotted.size()
	hud.set_turn(names, player_turn and not busy and not over, living(Unit.Team.WIZARDS).all(func(wizard: Unit) -> bool: return wizard.is_spent()))
	var active := selected if player_turn and is_instance_valid(selected) and selected.alive else null
	var tasks: Array[Dictionary] = []
	if active:
		if active.reserved and active.why_not(active.reserved):
			# Something else has used up what was saved.
			active.reserved = ""
		tasks = tasks_for(active)
	hud.show_unit(active, ability, sprint, tasks)
	overlays.ring.visible = active != null
	cutaway.update()
	if active == null:
		return
	overlays.ring.global_position = active.global_position + Vector3.UP * 0.05
	if not busy and ability == "":
		var kept := active.reserve()
		walks.work_out(active, Rules.max_distance(active.mp - kept.x, active.energy - kept.y, is_sprinting(active)) / pace(active), active.mp - kept.x)
	elif not busy:
		_show_range(active)


## Shows how far the chosen ability reaches, with a mark on everyone it could be
## used on from here, and on fires if it could put them out.
func _show_range(unit: Unit) -> void:
	var data: Dictionary = unit.ability(ability)
	if "douses" in data or data["kind"] in ["storm", "fog"]:
		overlays.show_fires(lingering.of(Blaze))
	overlays.spell_range.mesh = RangeView.draw(map, unit, data)
	for other in units:
		var cast := Cast.new(self, unit, ability, other.global_position, other)
		if not other.alive or not other.spotted or not cast.is_at_person() or cast.problem():
			continue
		if not cast.is_attack():
			overlays.mark(other, Overlays.FRIEND_COLOUR)
			continue
		var there := cast.faded().data
		var words := "%d%%" % roundi(aim.chance(unit, ability, other) * 100)
		if there["damage"] > 0:
			words += "  -%d" % Abilities.through_armour(there, there["damage"], other.armour)
		overlays.mark(other, Overlays.ENEMY_COLOUR, words)


## Everywhere someone not under orders might walk. They keep out of fire and storms unless
## it would take them too far round.
func routes(unit: Unit, distance: float) -> NavField.Reach:
	return await nav.flood_in_background(get_tree(), unit.global_position, distance, positions_except(unit, unit.team == Unit.Team.WIZARDS), lingering.hot, lingering.dread(unit))


func order_move(destination: Vector3) -> bool:
	if busy or selected == null or walks.reach == null:
		return false
	var landing := walks.landing if walks.is_flight(destination) else null
	var path := walks.route(destination)
	if path.is_empty():
		return false
	busy = true
	var unit := selected
	refresh()
	overlays.ring.visible = false
	if landing:
		await flying.along(unit, landing, destination)
	else:
		await walking.along(unit, path, is_sprinting(unit))
	watch.look()
	busy = false
	check_over()
	if not unit.alive and not over:
		select(selected if selected and selected.alive else living(Unit.Team.WIZARDS)[0])
	else:
		refresh()
	return true


func enemies_of(unit: Unit) -> Array[Unit]:
	return living(Unit.Team.FOE if unit.team == Unit.Team.WIZARDS else Unit.Team.WIZARDS)


## Casts or attacks, if it is allowed, and returns whether it was. A wall of
## flame runs from `point` to `line_end`.
func use_ability(unit: Unit, id: String, point: Vector3, target: Unit, line_end := Vector3.INF) -> bool:
	return await perform(Cast.new(self, unit, id, point, target, line_end))


func perform(cast: Cast) -> bool:
	if busy and player_turn:
		return false
	var problem := cast.problem()
	if problem:
		hud.say(problem)
		return false
	var unit := cast.unit
	var is_enemy := unit.team == Unit.Team.FOE
	cast = cast.faded()
	busy = true
	harm.blame(cast)
	unit.pay(cast.id)
	unit.face(cast.where())
	refresh()
	if is_enemy:
		unit.spotted = true
	var watched := is_enemy and setup.camera and not cast.is_attack()
	if cast.is_attack():
		await show_attack(unit, cast.target)
	elif watched:
		await rig.frame(unit.global_position, cast.where())
	await unit.perform(cast.id)
	if not is_enemy and setup.hiding and Abilities.is_kind(cast.data, "loud"):
		watch.noise(unit.global_position, Senses.FIGHT_NOISE, unit.global_position)
	elif cast.is_attack():
		commons.hear(unit.global_position, Senses.FIGHT_NOISE)
	await cast.spell.happen(cast)
	if watched:
		await get_tree().create_timer(0.5).timeout
		rig.unframe()
	watch.look()
	busy = not player_turn
	ability = ""
	check_over()
	if player_turn:
		refresh()
	return true


## One quick blow or shot at someone, outside of the usual order.
func strike(unit: Unit, id: String, target: Unit, aim_factor := 1.0) -> void:
	var cast := Cast.new(self, unit, id, target.global_position, target).faded()
	harm.blame(cast)
	await cast.spell.strike(cast, aim_factor)


## Brings an attacker and target into view together and marks the target. The
## player's own attacks only move the camera if one of the two is off screen.
func show_attack(attacker: Unit, target: Unit) -> void:
	if not setup.camera:
		return
	overlays.mark(target, Overlays.ENEMY_COLOUR)
	if player_turn and attacker.team == Unit.Team.WIZARDS and rig.shows(attacker.global_position) and rig.shows(target.global_position):
		return
	cutaway.subject = attacker if map.building_at(attacker.global_position) else target
	cutaway.update()
	await rig.frame(attacker.global_position, target.global_position)


## Leaves time to see the result, then lets the camera go back.
func attack_shown() -> void:
	if not setup.camera:
		await get_tree().create_timer(0.3).timeout
		return
	await get_tree().create_timer(0.7).timeout
	overlays.clear_range()
	rig.unframe()
	cutaway.subject = null
	cutaway.update()


# --- Turns ---

func end_turn() -> void:
	if busy or over or not player_turn:
		return
	busy = true
	player_turn = false
	ability = ""
	fallen.pass_turn()
	refresh()
	await foe_turn.play()
	if not over:
		await commons.play()
	for wizard in living(Unit.Team.WIZARDS):
		if over:
			break
		wizard.start_turn()
		lingering.suffer(wizard)
		lingering.peck(wizard)
		check_over()
		if wizard.nerve.broken and wizard.alive:
			await morale.panic(wizard)
			check_over()
		elif wizard.alive:
			morale.rest(wizard)
	if not over:
		await fires.burn()
		check_over()
	busy = false
	player_turn = true
	turn += 1
	lingering.pass_turn()
	watch.look()
	check_over()
	if not over:
		if selected == null or not selected.alive:
			selected = living(Unit.Team.WIZARDS)[0]
		select(selected)


func check_over() -> void:
	if over:
		return
	if living(Unit.Team.FOE).is_empty():
		over = true
		won = true
		fallen.settle(true)
		var gone := units.filter(func(u: Unit) -> bool: return u.fled and u.team != Unit.Team.COMMONS).size()
		hud.set_banner("The enemy is beaten", fallen.report() + ("\n%d of them ran for it" % gone if gone else "") + commons.report() + ending.choices())
	elif living(Unit.Team.WIZARDS).is_empty():
		over = true
		fallen.settle(false)
		var escaped := units.any(func(u: Unit) -> bool: return u.fled and u.team == Unit.Team.WIZARDS)
		hud.set_banner("Your squad has withdrawn" if escaped else "Your squad has fallen", fallen.report() + commons.report() + ending.choices())


# --- Input ---

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode in Keys.BATTLE["sprint"]["keys"]:
		if event.pressed and not event.echo:
			_only_shift = true
		elif not event.pressed and _only_shift:
			_only_shift = false
			toggle_sprint()
		return
	if (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		_only_shift = false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		click(pointer.pick(event.position))
	else:
		_obey(Keys.pressed(event, Keys.BATTLE), event)


## Does what a key asks for, by its name in Keys.
func _obey(order: String, event: InputEvent) -> void:
	if order in ["choose", "reserve"] and selected:
		var i: int = Keys.BATTLE[order]["keys"].find(event.keycode)
		if i >= selected.abilities.size():
			do_task(i - selected.abilities.size())
		elif order == "reserve":
			toggle_reserve(selected.abilities[i])
		else:
			choose_ability(selected.abilities[i])
	var orders := {
		"end_turn": end_turn, "next": _select_next, "freshest": _select_freshest, "cancel": _put_away,
		"floor_down": cutaway.step.bind(-1), "floor_up": cutaway.step.bind(1), "sheet": show_sheet, "help": hud.toggle_help,
		"crowd": spawner.toggle_crowd, "restart": ending.fight_again, "travel": ending.travel,
	}
	if order in orders:
		orders[order].call()


func _put_away() -> void:
	ability = ""
	refresh()


func _select_next() -> void:
	var squad := living(Unit.Team.WIZARDS)
	if not busy and player_turn and not squad.is_empty():
		select(squad[(squad.find(selected) + 1) % squad.size()])


## Goes to whoever has the most movement left. Those who have as much as each
## other take turns.
func _select_freshest() -> void:
	var squad := living(Unit.Team.WIZARDS)
	if busy or not player_turn or squad.is_empty():
		return
	var most: float = squad.map(func(wizard: Unit) -> float: return wizard.mp).max()
	for i in squad.size():
		var wizard := squad[(squad.find(selected) + 1 + i) % squad.size()]
		if wizard.mp >= most - 0.05:
			if wizard == selected:
				hud.say("%s has the most movement left" % wizard.title)
			select(wizard)
			return


## What a click there does. `found` is from Pointer.pick.
func click(found: Dictionary) -> void:
	if busy or over or not player_turn or found.is_empty():
		return
	var unit: Unit = found.get("unit")
	if ability and Abilities.is_kind(selected.ability(ability), "line") and line_from == Vector3.INF:
		# The first click sets one end, and the second the other.
		var problem := Cast.new(self, selected, ability, found["point"]).problem()
		if problem:
			hud.say(problem)
		else:
			line_from = found["point"]
			previews.forget()
			hud.say("Now choose the other end")
	elif ability and line_from != Vector3.INF:
		use_ability(selected, ability, line_from, null, found["point"])
	elif ability:
		use_ability(selected, ability, found["point"], unit)
	elif unit and unit.is_down():
		fallen.tend_to(unit)
	elif unit and unit.team == Unit.Team.WIZARDS:
		select(unit)
	elif unit and unit.team == Unit.Team.COMMONS:
		hud.say("%s has no part in this" % unit.title)
	elif unit:
		hud.say("Choose an attack first")
	elif found.get("door"):
		siege.move(found["door"])
	elif selected and not await order_move(found["point"]):
		hud.say("Can't reach that spot")


func _process(delta: float) -> void:
	cutaway.look_past(delta)
	hud.set_stats("%d frames per second\n%d draw calls\n%d units\nWalkable area rebuilt in %.0f ms" % [
		Engine.get_frames_per_second(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		living(Unit.Team.WIZARDS).size() + living(Unit.Team.FOE).size() + crowd.size(),
		nav.last_rebuild_ms if nav else 0.0])
	if nav:
		if cutaway.open_towers():
			cutaway.update()
		cutaway.show_units()
		lingering.sink_people(delta)
		previews.hover(get_viewport().get_mouse_position())

class_name Battle
extends Node3D
## Runs a battle: turns, orders, spells and the previews shown before the
## player commits to anything.

## Metres walked between looks around.
const STRIDE := 0.6

## Set before the scene loads. M switches between them.
static var in_town := false
## Where the battle is, which remembers the damage. Null for the plain map.
static var hundred: Hundred
static var hundreds: Array[Hundred] = []
## Set when the battle is part of the strategic game. See Realm.mission().
static var mission: Mission
## Everyone is seen and alert, and nobody reacts. For the performance demo, and
## for tests of other rules.
static var scripted := false
## The same luck and the same enemies every time, for tests and demos.
static var rehearsed := false
## The enemy's plan last time in a place that isn't one of the hundreds.
static var last_plan := -1

var map: BattleMap = hundred.make_map() if hundred else TownMap.new() if in_town else BattleMap.new()
var nav: NavField
var watch := Watch.new(self)
var morale := Morale.new(self)
var lingering := Lingering.new(self)
var fallen := Fallen.new(self)
var fx := Effects.new()
var rig := CameraRig.new()
var hud := Hud.new()
var rng := RandomNumberGenerator.new()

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
var overlays := Overlays.new()
var pointer := Pointer.new(self)
var walks := WalkPlan.new(self)
var cutaway: Cutaway
## Where a wall of flame starts, once the player has chosen, or INF.
var line_from := Vector3.INF
var previews := Previews.new(self)
var aim := Aim.new(self)
var harm := Harm.new(self)


func _ready() -> void:
	if rehearsed or scripted:
		rng.seed = 20261223
	else:
		rng.randomize()
	add_child(map)
	add_child(fx)
	add_child(lingering)
	add_child(rig)
	add_child(hud)
	map.build()
	add_child(Daylight.new(map))
	if hundred:
		hundred.restore_land(map)
	cutaway = Cutaway.new(self)
	rig.limit = map.half_size + 2.0
	await physics_settled()
	nav = NavField.new(get_world_3d().direct_space_state, map.half_size, map.deepest)
	for bog in map.bogs:
		lingering.make_swamp(bog["at"], {"radius": bog["radius"]}, true)
	add_child(overlays)
	_spawn_all()
	hud.ability_pressed.connect(choose_ability)
	hud.task_pressed.connect(do_task)
	hud.end_turn_pressed.connect(end_turn)
	hud.sprint_toggled.connect(toggle_sprint)
	await physics_settled()
	await _prepare_effects()
	watch.look()
	busy = false
	select(units[0])
	if hundred:
		_restore_marks()
	hud.say("Drive them off" if hundred == null else hundred.describe())


## Brings back what earlier battles here did to the ground.
func _restore_marks() -> void:
	for swamp in hundred.swamps_left():
		lingering.make_swamp(swamp["at"], {"radius": swamp["radius"]})
	for scorch in hundred.scorches_left():
		fx.scorch(scorch["at"], scorch["radius"], scorch["strength"])
	fx.scorches.clear()


## Has the place remember what this battle did to it.
func leave_marks() -> void:
	hundred.remember(map, fx.scorches, lingering.made_swamps())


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


# --- Units ---

func _spawn_all() -> void:
	var places := map.squad_start()
	if mission:
		_spawn_for_mission(places)
		return
	for i in Rules.SQUAD.size():
		_spawn(Rules.SQUAD[i]["class"], Unit.Team.WIZARDS, places[i], false, Rules.SQUAD[i]["look"], null if rehearsed or scripted else Wizard.looking(Rules.SQUAD[i]["class"], Rules.SQUAD[i]["look"]))
	if hundred and hundred.lair:
		_spawn_creatures(places, hundred.lair, Rules.USUAL_ENEMIES)
		return
	if hundred and hundred.holder == Faction.FOE:
		_spawn_followers(places, Rules.PALACE_ENEMIES, [Chosen.every()[rng.randi() % Chosen.FIVE.size()]], 1.0)
		return
	for foe in _enemies(places, Rules.USUAL_ENEMIES):
		var unit := _spawn(foe["class"], Unit.Team.FOE, foe["at"], foe.get("exact", false))
		_keep_watch(unit, foe)
		if hundred and hundred.land:
			unit.title = Rules.followers(Faction.NOBODY, hundred.land)[foe["class"]]
			unit.refresh_label()


func _spawn_for_mission(places: Array[Vector3]) -> void:
	var party := mission.party
	for i in mini(party.size(), places.size()):
		_spawn(party[i].class_id, Unit.Team.WIZARDS, places[i], false, party[i].look, party[i])
	if mission.creature:
		_spawn_creatures(places, mission.creature, mission.count)
		return
	if mission.strained:
		# Too many for the light they carry. See Realm.light_at.
		for wizard in units:
			wizard.nerve = wizard.max_nerve * Realm.IN_THE_DARK
			wizard.refresh_label()
	if mission.enemy == Faction.FOE:
		_spawn_followers(places, mission.count, mission.chosen, mission.initiates)
		return
	# Their leader always comes, and then as many as there are.
	for foe in _enemies(places, mission.count):
		var unit := _spawn(foe["class"], Unit.Team.FOE, foe["at"], foe.get("exact", false), Rules.LIVERY.get(mission.enemy, {}).get(foe["class"], ""))
		_keep_watch(unit, foe)
		unit.title = Rules.followers(mission.enemy, hundred.land)[foe["class"]]
		unit.refresh_label()


## The Foe's people. Its chosen take the first posts, and `initiates` is the
## share of the rest who are wizards and not bandits.
func _spawn_followers(squad: Array[Vector3], count: int, chosen: Array, initiates: float) -> void:
	var led := false
	var posts := _enemies(squad, count)
	for i in posts.size():
		var post := posts[i]
		if i < chosen.size():
			_spawn(chosen[i].class_id, Unit.Team.FOE, post["at"], post.get("exact", false), chosen[i].look, chosen[i])
			continue
		var id: String = post["class"]
		if rng.randf() < initiates:
			id = Rules.FOLK[id]["initiate"]
			if not led and count >= 8:
				# With so many, someone is there to look after them.
				id = "adept"
		led = led or id in ["chief", "adept"]
		_keep_watch(_spawn(id, Unit.Team.FOE, post["at"], post.get("exact", false)), post)


## Turns a lookout towards what they were told to watch.
func _keep_watch(unit: Unit, post: Dictionary) -> void:
	if "watching" in post:
		# Just here, and not at the nearest point of the grid: a step back from
		# the battlements, they would see nothing.
		unit.global_position = post["at"]
		unit.watching = post["watching"]
		unit.face(unit.watching)


## `men` is how many people would have been as hard to beat.
func _spawn_creatures(squad: Array[Vector3], creature: String, men: int) -> void:
	for foe in _muster(squad).prowl(creature, Rules.pack_size(creature, men), map.heart()):
		_spawn(foe["class"], Unit.Team.FOE, foe["at"], true)


func _muster(squad: Array[Vector3]) -> Muster:
	var ground: Array[Vector3] = []
	ground.assign(squad.map(func(p: Vector3) -> Vector3: return Vector3(p.x, map.ground_height(p), p.z)))
	return Muster.new(map, nav, ground, rng)


## The class and place of each enemy. They vary from battle to battle, except
## in a rehearsal of one of the two maps that aren't made from a seed.
func _enemies(squad: Array[Vector3], count: int) -> Array[Dictionary]:
	if (rehearsed or scripted) and hundred == null:
		return map.foes()
	var muster := _muster(squad)
	var watching := map.lookouts().slice(0, count - 2)
	var posts := muster.arrange(count - watching.size(), hundred.last_plan if hundred else last_plan)
	for at in watching:
		posts.append({"class": "archer", "at": at, "exact": true, "watching": squad[squad.size() / 2]})
	if hundred:
		hundred.last_plan = muster.plan
	else:
		last_plan = muster.plan
	return posts


func _spawn(id: String, team: Unit.Team, at: Vector3, exact_height := false, look := "", who: Wizard = null) -> Unit:
	var unit := Unit.new()
	unit.setup(id, team, "", look, units.size(), who)
	add_child(unit)
	units.append(unit)
	unit.global_position = _free_spot(at, exact_height)
	unit.face(Vector3.ZERO)
	if team == Unit.Team.FOE and not scripted:
		unit.alert = false
		unit.spotted = false
		if unit.chosen == null:
			unit.max_nerve = rng.randf_range(Rules.FOE_NERVE.x, Rules.FOE_NERVE.y)
		if unit.is_chief and unit.max_nerve < Rules.CHIEF_NERVE:
			unit.max_nerve = Rules.CHIEF_NERVE
		unit.max_nerve *= map.enemy_nerve()
		unit.nerve = unit.max_nerve
		unit.face(at + Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU))
		unit.refresh_label()
	return unit


## The nearest clear place to stand.
func _free_spot(at: Vector3, exact_height: bool) -> Vector3:
	if not exact_height:
		at.y = map.ground_height(at)
	var blocked := nav.blocked_by(positions_except(null))
	for ring in 12:
		for step in maxi(1, ring * 8):
			var angle := TAU * step / maxi(1, ring * 8)
			var p := at + Vector3(cos(angle), 0, sin(angle)) * ring * 0.5
			if not exact_height:
				p.y = map.ground_height(p)
			var id := nav.node_at(p)
			if id >= 0 and not blocked.has(id):
				return nav.ground_below(nav.position_of(id))
	return at


func living(team: Unit.Team) -> Array[Unit]:
	return units.filter(func(u: Unit) -> bool: return u.alive and u.team == team)


## Where everyone else stands. With `known`, only those the player can see, so
## that nothing on the screen gives away the rest.
func positions_except(unit: Unit, known := false) -> Array[Vector3]:
	var positions: Array[Vector3] = []
	for other in units:
		if other != unit and other.alive and other.is_inside_tree() and (other.spotted or not known):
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


## What a wizard can do besides use an ability: help the fallen, leave, or
## drink something from their belt.
func _tasks(unit: Unit) -> Array[Dictionary]:
	var list := fallen.tasks(unit)
	if unit.wizard == null or unit.dragging:
		return list
	for slot: String in ["belt_1", "belt_2"]:
		if slot in unit.wizard.worn:
			var item := Items.of(unit.wizard.worn[slot])
			list.append({"name": item["name"], "cost": Rules.DRINK_COST, "reason": "not enough movement points" if unit.mp < Rules.DRINK_COST else "", "act": _drink.bind(unit, slot)})
	return list


func _drink(unit: Unit, slot: String) -> void:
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
	var tasks := _tasks(selected)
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
	_check_over()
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
	if not scripted and player_turn:
		names += "    Enemies in sight: %d" % watch.spotted.size()
	hud.set_turn(names, player_turn and not busy and not over, _is_squad_done())
	var active := selected if player_turn and is_instance_valid(selected) and selected.alive else null
	var tasks: Array[Dictionary] = []
	if active:
		tasks = _tasks(active)
	hud.show_unit(active, ability, sprint, tasks)
	overlays.ring.visible = active != null
	cutaway.update()
	if active == null:
		return
	overlays.ring.global_position = active.global_position + Vector3.UP * 0.05
	if not busy and ability == "":
		walks.work_out(active, Rules.max_distance(active.mp, active.energy, is_sprinting(active)) / pace(active))
	elif not busy:
		_show_range(active)


## Shows how far the chosen ability reaches, with a mark on everyone it could be
## used on from here.
func _show_range(unit: Unit) -> void:
	var data: Dictionary = unit.ability(ability)
	overlays.spell_range.mesh = RangeView.draw(map, unit, data)
	for other in units:
		var cast := Cast.new(self, unit, ability, other.global_position, other)
		if not other.alive or not other.spotted or cast.is_at_ground() or cast.problem():
			continue
		if not cast.is_attack():
			overlays.mark(other, Overlays.FRIEND_COLOUR)
			continue
		var there := cast.faded().data
		var words := "%d%%" % roundi(aim.chance(unit, ability, other) * 100)
		if there["damage"] > 0:
			words += "  -%d" % Rules.through_armour(there, there["damage"], other.armour)
		overlays.mark(other, Overlays.ENEMY_COLOUR, words)


## Everywhere someone not under orders might walk. They keep out of fire unless
## it would take them too far round.
func routes(unit: Unit, distance: float) -> NavField.Reach:
	return await nav.flood_in_background(get_tree(), unit.global_position, distance, positions_except(unit, unit.team == Unit.Team.WIZARDS), lingering.hot, lingering.dread(unit))


func order_move(destination: Vector3) -> bool:
	if busy or selected == null or walks.reach == null:
		return false
	var path := walks.route(destination)
	if path.is_empty():
		return false
	busy = true
	var unit := selected
	refresh()
	overlays.ring.visible = false
	await walk(unit, path, is_sprinting(unit))
	watch.look()
	busy = false
	_check_over()
	if not unit.alive and not over:
		select(living(Unit.Team.WIZARDS)[0])
	else:
		refresh()
	return true


## Walks a path, paying as it goes. Enemies who see it may react, and a wizard
## stops when a new enemy comes into view.
func walk(unit: Unit, path: PackedVector3Array, sprinting := false) -> void:
	var reacted := {}
	var burned := lingering.flames_at(unit.global_position)
	unit.set_moving(true)
	# Added up exactly and paid in tenths, so that many short steps cost the
	# same as the whole walk was said to.
	var walked := Vector2.ZERO
	var paid := Vector2.ZERO
	for point in _strides(path):
		for enemy in enemies_of(unit):
			if enemy not in reacted and not scripted and not unit.has_boon("light_feet") and watch.holds(enemy, unit, unit.global_position) and not watch.holds(enemy, unit, point):
				reacted[enemy] = true
				await _react(enemy, unit, enemy.melee(), true)
				if not unit.alive:
					return
		if unit.team == Unit.Team.WIZARDS and _hidden_at(point):
			# There is somebody there after all.
			break
		walked += Rules.move_cost(nav.effort(unit.global_position, point) * pace(unit), sprinting)
		var due := Vector2(Rules.tenths(walked.x), Rules.tenths(walked.y))
		unit.mp = maxf(0.0, unit.mp - (due.x - paid.x))
		unit.energy = maxf(0.0, unit.energy - (due.y - paid.y))
		paid = due
		if unit.spotted:
			if unit.dragging:
				fallen.haul(unit, point)
			await unit.step_to(point, pace(unit), nav.is_mired(point))
		else:
			unit.face(point)
			unit.global_position = point
			await get_tree().process_frame
		lingering.burn(unit, burned)
		if not unit.alive:
			return
		if scripted:
			continue
		var fresh := watch.notice(unit)
		if unit.team == Unit.Team.FOE and not fresh.is_empty():
			rig.follow(unit)
		for enemy in enemies_of(unit):
			if enemy in reacted:
				continue
			var id := watch.reaction(enemy, unit)
			if id:
				reacted[enemy] = true
				await _react(enemy, unit, id)
				if not unit.alive:
					return
		if unit.team == Unit.Team.WIZARDS and not fresh.is_empty():
			hud.say("%s spotted" % fresh[0].title if fresh.size() == 1 else "%d enemies spotted" % fresh.size())
			await _glance(unit, fresh[0])
			break
	unit.set_moving(false)


## Shows someone who has just been spotted, if they are off the screen.
func _glance(unit: Unit, foe: Unit) -> void:
	if rig.shows(foe.global_position):
		return
	await rig.frame(unit.global_position, foe.global_position)
	await get_tree().create_timer(0.7).timeout
	rig.unframe()


## An enemy that the player doesn't know of, in the way of someone stepping here.
func _hidden_at(point: Vector3) -> Unit:
	for foe in living(Unit.Team.FOE):
		var gap := foe.global_position - point
		if not foe.spotted and absf(gap.y) < 1.2 and Vector2(gap.x, gap.z).length() < NavField.UNIT_SPACING + foe.girth - Unit.RADIUS:
			return foe
	return null


## The path in short steps, so that it can be interrupted.
func _strides(path: PackedVector3Array) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i in range(1, path.size()):
		var parts := maxi(1, ceili(path[i].distance_to(path[i - 1]) / STRIDE))
		for part in parts:
			points.append(path[i - 1].lerp(path[i], float(part + 1) / parts))
	return points


func enemies_of(unit: Unit) -> Array[Unit]:
	return living(Unit.Team.FOE if unit.team == Unit.Team.WIZARDS else Unit.Team.WIZARDS)


## An attack in the other side's turn. Striking someone who breaks away is free.
func _react(watcher: Unit, mover: Unit, id: String, free := false) -> void:
	mover.set_moving(false)
	if not free:
		watcher.pay(id)
	if watcher.team == Unit.Team.FOE:
		watcher.spotted = true
	watcher.face(mover.global_position)
	await show_attack(watcher, mover)
	fx.floating_text(watcher.eye(), "Parting blow" if free else "Reaction", Color("ffd34d"))
	await watcher.perform(id)
	await strike(watcher, id, mover, 1.0 if watcher.has_boon("steady_hand") else Rules.REACTION_AIM)
	await attack_shown()
	if mover.alive:
		mover.set_moving(true)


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
	unit.pay(cast.id)
	unit.face(cast.where())
	refresh()
	if is_enemy:
		unit.spotted = true
	var watched := is_enemy and not scripted and not cast.is_attack()
	if cast.is_attack():
		await show_attack(unit, cast.target)
	elif watched:
		await rig.frame(unit.global_position, cast.where())
	await unit.perform(cast.id)
	if not is_enemy and not scripted and Rules.is_kind(cast.data, "loud"):
		watch.noise(unit.global_position, Rules.FIGHT_NOISE, unit.global_position)
	await cast.spell.happen(cast)
	if watched:
		await get_tree().create_timer(0.5).timeout
		rig.unframe()
	watch.look()
	busy = not player_turn
	ability = ""
	_check_over()
	if player_turn:
		refresh()
	return true


## One quick blow or shot at someone, outside of the usual order.
func strike(unit: Unit, id: String, target: Unit, aim_factor := 1.0) -> void:
	var cast := Cast.new(self, unit, id, target.global_position, target).faded()
	await cast.spell.strike(cast, aim_factor)


## Brings an attacker and target into view together and marks the target. The
## player's own attacks only move the camera if one of the two is off screen.
func show_attack(attacker: Unit, target: Unit) -> void:
	if scripted:
		return
	overlays.mark(target, Overlays.ENEMY_COLOUR)
	if player_turn and attacker.team == Unit.Team.WIZARDS and rig.shows(attacker.global_position) and rig.shows(target.global_position):
		return
	cutaway.subject = attacker if map.building_at(attacker.global_position) else target
	cutaway.update()
	await rig.frame(attacker.global_position, target.global_position)


## Leaves time to see the result, then lets the camera go back.
func attack_shown() -> void:
	if scripted:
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
	for foe in living(Unit.Team.FOE):
		foe.start_turn()
	watch.beware_of_fog()
	var order := living(Unit.Team.FOE)
	var led := false
	# The chief gives his orders before anyone else moves.
	for foe in living(Unit.Team.FOE):
		if foe.is_chief:
			order.erase(foe)
			order.push_front(foe)
			if foe.alert and not foe.broken and not foe.leaving and not scripted and not led:
				led = true
				await morale.lead(foe)
	for foe in order:
		if over or not foe.alive:
			continue
		lingering.burn(foe)
		lingering.peck(foe)
		_check_over()
		if over or not foe.alive:
			continue
		if not foe.alert:
			await _stand_guard(foe)
			continue
		if foe.chosen and not scripted:
			await _speak(foe)
			if _has_had_enough(foe):
				await _withdraw(foe)
				_check_over()
				continue
		if foe.broken:
			morale.rest(foe)
			if foe.broken and not morale.is_cornered(foe):
				if foe.spotted:
					rig.follow(foe)
				if map.enemy_nerve() > 1.0:
					await morale.fall_back(foe)
				else:
					await morale.flee(foe)
				_check_over()
				continue
		for i in foe.turns:
			if not over and foe.alive:
				await _act(foe)
	for wizard in living(Unit.Team.WIZARDS):
		if over:
			break
		wizard.start_turn()
		lingering.burn(wizard)
		lingering.peck(wizard)
		_check_over()
		if wizard.broken and wizard.alive:
			await morale.panic(wizard)
			_check_over()
		elif wizard.alive:
			morale.rest(wizard)
	busy = false
	player_turn = true
	turn += 1
	lingering.pass_turn()
	watch.look()
	_check_over()
	if not over:
		if selected == null or not selected.alive:
			selected = living(Unit.Team.WIZARDS)[0]
		select(selected)


## One of the Foe's chosen says something on first seeing the squad.
func _speak(foe: Unit) -> void:
	if foe.has_spoken or not foe.spotted or watch.targets().is_empty():
		return
	foe.has_spoken = true
	var words := foe.chosen.greeting(living(Unit.Team.WIZARDS).map(func(wizard: Unit) -> String: return wizard.title))
	if words:
		await _say(foe, words)


func _say(foe: Unit, words: String) -> void:
	hud.say("%s: \"%s\"" % [foe.title, words])
	rig.follow(foe)
	fx.floating_text(foe.eye() + Vector3.UP * 0.8, foe.title, Color("ffd34d"))
	await get_tree().create_timer(2.6).timeout


## The chosen don't die for the Foe if they can help it: they leave when they
## are badly harm.hurt or their people are gone, unless there is nowhere left to go.
func _has_had_enough(foe: Unit) -> bool:
	if mission and mission.cornered:
		return false
	return foe.leaving or foe.hp < foe.max_hp * Chosen.LEAVES_AT or not living(Unit.Team.FOE).any(func(other: Unit) -> bool: return other.chosen == null)


func _withdraw(foe: Unit) -> void:
	if not foe.leaving:
		foe.leaving = true
		if foe.spotted:
			await _say(foe, foe.chosen.parting_words())
	await _cast(foe)
	if foe.alive:
		await morale.flee(foe)


## Casts whatever spell is worth more than an attack, if there is one.
func _cast(foe: Unit) -> void:
	var spell := FoeAi.spell(self, foe)
	if spell == null:
		return
	if foe.spotted:
		rig.follow(foe)
	await perform(spell)
	await get_tree().create_timer(0.25).timeout


## Moves an enemy and lets it cast a spell and attack, once each.
func _act(foe: Unit) -> void:
	if foe.max_energy > 0.0 and not scripted:
		await _cast(foe)
		if over or not foe.alive:
			return
	var plan: FoeAi.Plan = await FoeAi.plan(self, foe)
	if plan.path.is_empty() and plan.target == null:
		return
	if foe.spotted:
		rig.follow(foe)
	if not plan.path.is_empty():
		await walk(foe, plan.path)
		_check_over()
	if over or not foe.alive:
		return
	if plan.target == null and foe.is_chief:
		plan.target = FoeAi.shot(self, foe)
		plan.ability = foe.usual_attack()
	if plan.target and plan.target.alive and foe.why_not(plan.ability) == "":
		await use_ability(foe, plan.ability, plan.target.global_position, plan.target)
		await get_tree().create_timer(0.25).timeout
	elif plan.target == null and not foe.is_shaken():
		var aim := FoeAi.blind_aim(self, foe)
		if aim != Vector3.INF:
			await _shoot_blind(foe, foe.usual_attack(), aim)


## Looses a shot into fog, at nobody in particular. A cry gives away whoever it
## hits.
func _shoot_blind(foe: Unit, id: String, mark: Vector3) -> void:
	foe.pay(id)
	foe.face(mark)
	foe.spotted = true
	await rig.frame(foe.global_position, mark + Vector3.DOWN * 1.1)
	await foe.perform(id)
	var struck: Unit = null
	for wizard in living(Unit.Team.WIZARDS):
		if aim.passes(foe.eye(), mark, wizard, Rules.BLIND_WIDTH) and rng.randf() < aim.exposure_of(foe.eye(), wizard, true) \
				and (struck == null or foe.global_position.distance_to(wizard.global_position) < foe.global_position.distance_to(struck.global_position)):
			struck = wizard
	var data := foe.ability(id)
	var end := struck.global_position + Vector3.UP * 1.1 if struck else mark
	var shot := Cast.new(self, foe, id)
	await (shot.spell as StrikeSpell).loose(shot, end, struck != null)
	if struck:
		data = Rules.faded(data, foe.global_position.distance_to(struck.global_position))
		var damage := Rules.through_armour(data, data["damage"], struck.armour)
		hud.say("%s shoots into the fog, and hits %s for %d" % [foe.title, struck.title, damage])
		fx.burst(end, Color(0.7, 0.12, 0.08), 12, 2.5, 0.12, 0.5)
		harm.hurt(struck, damage)
		if struck.alive:
			watch.known[struck] = struck.global_position
	else:
		hud.say("%s shoots blindly into the fog" % foe.title)
	await get_tree().create_timer(0.5).timeout
	rig.unframe()
	watch.look()
	_check_over()


## An unaware bandit looks about, or wanders a few steps if it isn't upstairs.
func _stand_guard(foe: Unit) -> void:
	var ahead := foe.facing().rotated(Vector3.UP, rng.randf_range(-1.6, 1.6))
	if foe.watching != Vector3.INF:
		ahead = (foe.watching - foe.global_position).rotated(Vector3.UP, rng.randf_range(-0.5, 0.5))
	var path := PackedVector3Array()
	if units.find(foe) % 2 == 0 and foe.watching == Vector3.INF and map.level_at(foe.global_position) <= 0:
		var reach: NavField.Reach = await routes(foe, 5.0)
		path = nav.path_to(reach, nav.position_of(reach.cost.keys()[rng.randi() % reach.cost.size()]))
	if path.size() > 1:
		await walk(foe, path)
	elif foe.alive:
		foe.face(foe.global_position + ahead)
		watch.notice(foe)


func _check_over() -> void:
	if over:
		return
	if living(Unit.Team.FOE).is_empty():
		over = true
		won = true
		fallen.settle(true)
		var gone := units.filter(func(u: Unit) -> bool: return u.fled).size()
		hud.set_banner("The enemy is beaten", fallen.report() + ("\n%d of them ran for it" % gone if gone else "") + _after())
	elif living(Unit.Team.WIZARDS).is_empty():
		over = true
		fallen.settle(false)
		var escaped := units.any(func(u: Unit) -> bool: return u.fled and u.team == Unit.Team.WIZARDS)
		hud.set_banner("Your squad has withdrawn" if escaped else "Your squad has fallen", fallen.report() + _after())


# --- Input ---

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_SHIFT:
		if event.pressed and not event.echo:
			_only_shift = true
		elif not event.pressed and _only_shift:
			_only_shift = false
			toggle_sprint()
		return
	if (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		_only_shift = false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_click(pointer.pick(event.position))
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
				var i: int = event.keycode - KEY_1
				if selected and i < selected.abilities.size():
					choose_ability(selected.abilities[i])
				elif selected:
					do_task(i - selected.abilities.size())
			KEY_SPACE:
				end_turn()
			KEY_TAB:
				if event.shift_pressed:
					_select_freshest()
				else:
					_select_next()
			KEY_ESCAPE:
				ability = ""
				refresh()
			KEY_BRACKETLEFT:
				cutaway.step(-1)
			KEY_BRACKETRIGHT:
				cutaway.step(1)
			KEY_C:
				show_sheet()
			KEY_H:
				hud.toggle_help()
			KEY_P:
				toggle_crowd()
			KEY_R:
				_fight_again()
			KEY_M:
				_travel()


## Starts again, or if the battle is over, comes back to the same place later.
func _fight_again() -> void:
	if mission and over:
		_go_home()
		return
	if over:
		if hundred == null:
			_choose_hundred(1 if in_town else 0)
		leave_marks()
		hundred.pass_days(Rules.DAYS_AWAY)
	get_tree().reload_current_scene()


## Goes on to the next place. A battle that isn't over leaves no trace.
func _travel() -> void:
	if mission:
		hud.say("There is a battle to fight here first")
		return
	if over and hundred:
		leave_marks()
	for each in hundreds:
		each.pass_days(Rules.DAYS_AWAY)
	_choose_hundred((hundreds.find(hundred) if hundred else 1 if in_town else 0) + 1)
	get_tree().reload_current_scene()


## Sets out the battle that a campaign asks for. Then load the scene.
static func prepare(for_mission: Mission) -> void:
	mission = for_mission
	hundred = for_mission.hundred


## Takes the news of the battle back to the strategic game.
func _go_home() -> void:
	leave_marks()
	var outcome := Outcome.new()
	outcome.victory = won
	for unit: Unit in fallen.fates:
		outcome.fates[unit.wizard] = fallen.fates[unit]
		outcome.health[unit.wizard] = Fallen.soundness(unit)
		outcome.deeds[unit.wizard] = minf(unit.deeds, Rules.MOST_FOR_DEEDS)
		unit.wizard.kills += unit.kills
	for unit in units:
		if unit.team == Unit.Team.FOE and not unit.alive:
			outcome.beaten += Rules.worth(unit.class_id) if unit.chosen == null else Rules.WORTH_OF_CHOSEN * (0.4 if unit.fled else 1.0)
		if unit.chosen:
			outcome.servants[unit.chosen] = Outcome.Parting.of(not unit.alive and not unit.fled, float(unit.hp) / unit.max_hp)
			if unit.hurt_by:
				unit.chosen.grudge = unit.hurt_by
	Realm.current.finish_battle(mission, outcome)
	mission = null
	hundred = null
	get_tree().change_scene_to_file("res://scenes/realm.tscn")


func _after() -> String:
	return "\n\nPress R to go back to the map" if mission else "\n\nPress R to come back in four weeks, or M to go elsewhere"


func _choose_hundred(index: int) -> void:
	if hundreds.is_empty():
		hundreds = Hundred.examples()
	hundred = hundreds[index % hundreds.size()]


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


## Whether nobody in the squad has much left to do this turn.
func _is_squad_done() -> bool:
	return living(Unit.Team.WIZARDS).all(func(wizard: Unit) -> bool: return wizard.is_spent())


func _click(found: Dictionary) -> void:
	if busy or over or not player_turn or found.is_empty():
		return
	var unit: Unit = found.get("unit")
	if ability and Rules.is_kind(selected.ability(ability), "line") and line_from == Vector3.INF:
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
		_tend(unit)
	elif unit and unit.team == Unit.Team.WIZARDS:
		select(unit)
	elif unit:
		hud.say("Choose an attack first")
	elif selected and not await order_move(found["point"]):
		hud.say("Can't reach that spot")


## Clicking a fallen wizard does whatever the selected one can for them.
func _tend(unit: Unit) -> void:
	var tasks := _tasks(selected)
	for i in tasks.size():
		if unit in tasks[i]["act"].get_bound_arguments():
			do_task(i)
			return
	hud.say("Bring a wizard next to %s first" % unit.title)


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


# --- Performance test ---

## Adds animated bystanders until 30 figures are on the map, or removes them.
func toggle_crowd() -> void:
	if not crowd.is_empty():
		for unit in crowd:
			unit.queue_free()
		crowd.clear()
		return
	var ids := Rules.CLASSES.keys() + Rules.FOLK.keys()
	while units.size() + crowd.size() < 30:
		var unit := Unit.new()
		unit.setup(ids[crowd.size() % ids.size()], Unit.Team.WIZARDS if crowd.size() % 2 else Unit.Team.FOE, "Bystander", "", crowd.size())
		unit.collision_layer = 0
		unit._label.visible = false
		add_child(unit)
		crowd.append(unit)
		unit.global_position = _free_spot(Vector3(rng.randf_range(-18, 18), 0, rng.randf_range(6, 18)), false)
		unit.figure.rest("walk")

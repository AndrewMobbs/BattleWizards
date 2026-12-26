class_name Battle
extends Node3D
## Runs a battle: turns, orders, spells and the previews shown before the
## player commits to anything.

const BLAST_COLOUR := Color(1.0, 0.45, 0.15, 0.35)
const CALM_COLOUR := Color(0.7, 0.85, 1.0, 0.3)
const REFUSED_COLOUR := Color(0.9, 0.12, 0.1, 0.4)
const RANGE_COLOUR := Color(1.0, 0.72, 0.25)
const REACH_COLOUR := Color(0.35, 0.65, 1.0, 0.28)
const REACH_EDGE_COLOUR := Color(0.65, 0.85, 1.0, 0.75)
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
var view_level := 2
var auto_view := true
## The building that the view cuts into, or null for all of them.
var _viewed: Building
## Buildings cut down because they stand between the camera and what it looks at.
var _blocking: Array[Building] = []
var _next_look := 0.0

var _reach: NavField.Reach
## The same without walking through fire, or null if nothing burns.
var _safe_reach: NavField.Reach
## Where a wall of flame starts, once the player has chosen, or INF.
var _line_from := Vector3.INF
var _line_view := MeshInstance3D.new()
var _reach_view := MeshInstance3D.new()
## Goes up when a drawing of the walkable area is out of date.
var _reach_drawing := 0
var _drawings_at_work := 0
var _reach_shape: ReachView
## Drawings under way on other threads, which read the map.
var _reach_tasks: Array[int] = []
var _path_view := MeshInstance3D.new()
var _area_view := MeshInstance3D.new()
var _ring := MeshInstance3D.new()
## How far the chosen ability reaches, and a mark on everyone it could hit.
var _range_view := MeshInstance3D.new()
var _target_marks: Array[Node3D] = []
## The person whose floor is shown during an attack, in place of the selected one.
var _subject: Unit
var _hover_key := ""
var _hover_path := PackedVector3Array()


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
	_light()
	if hundred:
		hundred.restore_land(map)
	view_level = map.highest_level
	rig.limit = map.half_size + 2.0
	await physics_settled()
	nav = NavField.new(get_world_3d().direct_space_state, map.half_size, map.deepest)
	for bog in map.bogs:
		lingering.make_swamp(bog["at"], {"radius": bog["radius"]}, true)
	_make_overlays()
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
	if _reach_shape:
		_reach_shape.cancelled = true
	for task in _reach_tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	_reach_tasks.clear()


func _light() -> void:
	# Low, warm sun against a cool, clouded sky, so that shapes stand out and gold and silk catch the light.
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.72, 0.7, 0)
	sun.light_color = Color("ffdfb0")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)
	var look := ProceduralSkyMaterial.new()
	look.sky_top_color = Color("6f8199")
	look.sky_horizon_color = Color("c9c3b4")
	look.ground_bottom_color = Color("3a352c")
	look.ground_horizon_color = Color("8a8272")
	var sky := Sky.new()
	sky.sky_material = look
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("5c6670")
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.7
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.4
	if map.gloomy:
		# A low, cold light through mist, with the lit windows showing up against it.
		sun.rotation = Vector3(-0.50, 0.85, 0)
		sun.light_color = Color("c9cfe0")
		sun.light_energy = 1.15
		look.sky_top_color = Color("4a5058")
		look.sky_horizon_color = Color("8d948c")
		look.ground_horizon_color = Color("555a52")
		environment.background_color = Color("434a4b")
		environment.fog_enabled = true
		environment.fog_light_color = Color("4b5350")
		environment.fog_density = 0.0028
		environment.fog_height = -2.5
		environment.fog_height_density = 0.10
	if map.sky:
		sun.rotation.x = map.sky["tilt"]
		sun.light_color = map.sky["sun"]
		sun.light_energy = map.sky["energy"]
		look.sky_top_color = map.sky["top"]
		look.sky_horizon_color = map.sky["horizon"]
		environment.background_color = map.sky["back"]
		environment.fog_enabled = true
		environment.fog_light_color = map.sky["mist"]
		environment.fog_light_energy = 0.7
		environment.fog_density = map.sky["thick"]
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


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
			id = Rules.INITIATES[id]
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


# --- Sight ---

## Share of a unit's body visible from a point, 0 to 1, from nine traced lines.
## Fog stops sight but not an explosion.
## `tall` is their height as a share of a person's, and `wide` half their width.
func exposure(from: Vector3, feet: Vector3, through_fog := false, tall := 1.0, wide := Unit.RADIUS) -> float:
	var space := get_world_3d().direct_space_state
	var side := (feet - from).cross(Vector3.UP).normalized() * wide * 0.75
	var seen := 0
	for height: float in [0.3, 0.9, 1.5]:
		for offset: float in [-1.0, 0.0, 1.0]:
			var to := feet + Vector3.UP * height * tall + side * offset
			if not through_fog and not lingering.fogs.is_empty() and lingering.hides(from, to):
				continue
			var ray := PhysicsRayQueryParameters3D.create(from, to, 1)
			if space.intersect_ray(ray).is_empty():
				seen += 1
	return seen / 9.0


func exposure_of(from: Vector3, unit: Unit, through_fog := false) -> float:
	return exposure(from, unit.global_position, through_fog, unit.stature, unit.girth)


func chance_to_hit(attacker: Unit, id: String, target: Unit) -> float:
	var distance := attacker.global_position.distance_to(target.global_position)
	return Rules.hit_chance(attacker.ability(id), distance, _clear_shot(attacker, attacker.ability(id), target), target.parry) * _steadiness(attacker)


## Share of the target an attack can reach. Spirit magic and crows need no line
## of sight when an Augur guides them.
func _clear_shot(attacker: Unit, data: Dictionary, target: Unit) -> float:
	if _is_guided(attacker, data, target):
		return 1.0
	var showing := exposure_of(attacker.eye(), target)
	return 1.0 if showing > 0.0 and data.get("past_cover", false) else showing


func _is_guided(attacker: Unit, data: Dictionary, target: Unit) -> bool:
	return data.get("guided", false) and lingering.guided(attacker, target)


func _steadiness(attacker: Unit) -> float:
	return (Rules.SHAKEN_AIM if attacker.is_shaken() else 1.0) * (Rules.CROW_AIM if attacker.mobbed else 1.0)


## Where a thrown spell really lands: the first thing it meets on the way.
func impact_point(from: Vector3, to: Vector3) -> Vector3:
	var aim := to + Vector3.UP * 0.3
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, aim, 1))
	if hit.is_empty():
		return aim
	return hit.position + hit.normal * 0.15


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
func _is_sprinting(unit: Unit) -> bool:
	return sprint and unit.dragging == null


func _pace(unit: Unit) -> float:
	return Rules.DRAGGING if unit.dragging else 1.0


func toggle_sprint() -> void:
	sprint = not sprint
	refresh()


## Recalculates what the selected unit can do and redraws the previews.
func refresh() -> void:
	_hover_key = ""
	_hover_path = PackedVector3Array()
	_path_view.mesh = null
	_area_view.visible = false
	_line_view.mesh = null
	_line_from = Vector3.INF
	_reach_view.mesh = null
	_clear_range()
	_reach_drawing += 1
	if _reach_shape:
		_reach_shape.cancelled = true
	_reach = null
	_safe_reach = null
	var names := "Turn %d: %s" % [turn, "your wizards" if player_turn else "the enemy"]
	if not scripted and player_turn:
		names += "    Enemies in sight: %d" % watch.spotted.size()
	hud.set_turn(names, player_turn and not busy and not over, _is_squad_done())
	var active := selected if player_turn and is_instance_valid(selected) and selected.alive else null
	var tasks: Array[Dictionary] = []
	if active:
		tasks = _tasks(active)
	hud.show_unit(active, ability, sprint, tasks)
	_ring.visible = active != null
	_update_view_level()
	if active == null:
		return
	_ring.global_position = active.global_position + Vector3.UP * 0.05
	if not busy and ability == "":
		var distance := Rules.max_distance(active.mp, active.energy, _is_sprinting(active)) / _pace(active)
		_reach = nav.flood(active.global_position, distance, positions_except(active, true))
		if not lingering.hot.is_empty():
			_safe_reach = nav.flood(active.global_position, distance, positions_except(active, true), lingering.hot)
		_draw_reach(active, distance)
	elif not busy:
		_draw_range(active)


## A path for the selected wizard, which avoids fire if it can.
func _route(destination: Vector3) -> PackedVector3Array:
	if _safe_reach:
		var path := nav.path_to(_safe_reach, destination)
		if not path.is_empty():
			return path
	return nav.path_to(_reach, destination) if _reach else PackedVector3Array()


## Everywhere someone not under orders might walk. They keep out of fire unless
## it would take them too far round.
func routes(unit: Unit, distance: float) -> NavField.Reach:
	return await nav.flood_in_background(get_tree(), unit.global_position, distance, positions_except(unit, unit.team == Unit.Team.WIZARDS), lingering.hot, lingering.dread(unit))


func order_move(destination: Vector3) -> bool:
	if busy or selected == null or _reach == null:
		return false
	var path := _route(destination)
	if path.is_empty():
		return false
	busy = true
	var unit := selected
	refresh()
	_ring.visible = false
	await walk(unit, path, _is_sprinting(unit))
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
		for enemy in _enemies_of(unit):
			if enemy not in reacted and not scripted and not unit.has_boon("light_feet") and watch.holds(enemy, unit, unit.global_position) and not watch.holds(enemy, unit, point):
				reacted[enemy] = true
				await _react(enemy, unit, enemy.melee(), true)
				if not unit.alive:
					return
		if unit.team == Unit.Team.WIZARDS and _hidden_at(point):
			# There is somebody there after all.
			break
		walked += Rules.move_cost(nav.effort(unit.global_position, point) * _pace(unit), sprinting)
		var due := Vector2(Rules.tenths(walked.x), Rules.tenths(walked.y))
		unit.mp = maxf(0.0, unit.mp - (due.x - paid.x))
		unit.energy = maxf(0.0, unit.energy - (due.y - paid.y))
		paid = due
		if unit.spotted:
			if unit.dragging:
				fallen.haul(unit, point)
			await unit.step_to(point, _pace(unit), nav.is_mired(point))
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
		for enemy in _enemies_of(unit):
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


func _enemies_of(unit: Unit) -> Array[Unit]:
	return living(Unit.Team.FOE if unit.team == Unit.Team.WIZARDS else Unit.Team.WIZARDS)


## An attack in the other side's turn. Striking someone who breaks away is free.
func _react(watcher: Unit, mover: Unit, id: String, free := false) -> void:
	mover.set_moving(false)
	if not free:
		watcher.pay(id)
	if watcher.team == Unit.Team.FOE:
		watcher.spotted = true
	watcher.face(mover.global_position)
	await _show_attack(watcher, mover)
	fx.floating_text(watcher.eye(), "Parting blow" if free else "Reaction", Color("ffd34d"))
	await watcher.perform(id)
	await _attack(watcher, Rules.faded(watcher.ability(id), watcher.global_position.distance_to(mover.global_position)), mover, 1.0 if watcher.has_boon("steady_hand") else Rules.REACTION_AIM)
	await _attack_shown()
	if mover.alive:
		mover.set_moving(true)


## Brings an attacker and target into view together and marks the target. The
## player's own attacks only move the camera if one of the two is off screen.
func _show_attack(attacker: Unit, target: Unit) -> void:
	if scripted:
		return
	var mark := MeshInstance3D.new()
	mark.mesh = _ring.mesh
	_overlay(mark, Color("ff5a3c"), true)
	mark.global_position = target.global_position + Vector3.UP * 0.05
	_target_marks.append(mark)
	if player_turn and attacker.team == Unit.Team.WIZARDS and rig.shows(attacker.global_position) and rig.shows(target.global_position):
		return
	_subject = attacker if map.building_at(attacker.global_position) else target
	_update_view_level()
	await rig.frame(attacker.global_position, target.global_position)


## Leaves time to see the result, then lets the camera go back.
func _attack_shown() -> void:
	if scripted:
		await get_tree().create_timer(0.3).timeout
		return
	await get_tree().create_timer(0.7).timeout
	_clear_range()
	rig.unframe()
	_subject = null
	_update_view_level()


## Casts or attacks. Returns false if it isn't allowed. A wall of flame runs
## from `point` to `line_end`.
func use_ability(unit: Unit, id: String, point: Vector3, target: Unit, line_end := Vector3.INF) -> bool:
	if busy and player_turn:
		return false
	var data: Dictionary = unit.ability(id)
	var problem := target_problem(unit, id, point, target, line_end)
	if problem:
		hud.say(problem)
		return false
	data = Rules.faded(data, _gap(unit, data, point, target, line_end))
	busy = true
	unit.pay(id)
	unit.face(target.global_position if target and data["kind"] not in Rules.AT_GROUND else point)
	refresh()
	if unit.team == Unit.Team.FOE:
		unit.spotted = true
	var aimed: bool = target != null and data["kind"] in ["attack", "drain", "push", "fright", "crows"]
	if aimed:
		await _show_attack(unit, target)
	elif unit.team == Unit.Team.FOE and not scripted:
		await rig.frame(unit.global_position, target.global_position if target else point)
	await unit.perform(id)
	if unit.team == Unit.Team.WIZARDS and not scripted and data["kind"] not in ["heal", "hearten", "fright", "fog", "scry", "swamp", "crows"]:
		watch.noise(unit.global_position, Rules.FIGHT_NOISE, unit.global_position)
	match data["kind"]:
		"attack", "drain", "push", "fright":
			if target:
				# The wind takes everyone in its way, the furthest first.
				if data["kind"] == "push":
					for other in in_the_wind(unit, target):
						await _attack(unit, data, other)
				if target.alive:
					await _attack(unit, data, target)
				await _attack_shown()
			else:
				await _blow_through_fog(unit, point)
		"blast":
			await _blast(unit, data, point)
		"break":
			await _break_stone(unit, data, point)
		"flame":
			await _light_flames(data, lingering.flame_line(point, line_end))
		"fog":
			lingering.spread_fog(point, data, unit.team == Unit.Team.WIZARDS)
			hud.say("Fog rolls in")
			await get_tree().create_timer(0.6).timeout
		"swamp":
			lingering.make_swamp(point, data)
			hud.say("The ground turns to swamp")
			await get_tree().create_timer(0.8).timeout
		"scry":
			await _scry(unit, point, data)
		"crows":
			await _send_crows(unit, data, target)
			await _attack_shown()
		"heal":
			fx.burst(target.global_position + Vector3.UP, Color(0.4, 0.8, 0.9), 25, 2.5, 0.2, 0.8)
			fx.floating_text(target.eye(), "+%d" % mini(data["damage"], target.max_hp - target.hp), Color("9ff0c0"))
			unit.deeds += mini(data["damage"], target.max_hp - target.hp) * Rules.DEED_PER_HEALTH_MENDED
			target.change_hp(data["damage"])
		"hearten":
			fx.burst(target.global_position + Vector3.UP, Color(0.75, 0.55, 1.0), 25, 2.5, 0.2, 0.8)
			morale.steady(target, data["heart"])
			hud.say("%s is steadied" % target.title)
	if not aimed and unit.team == Unit.Team.FOE and not scripted:
		await get_tree().create_timer(0.5).timeout
		rig.unframe()
	watch.look()
	busy = not player_turn
	ability = ""
	_check_over()
	if player_turn:
		refresh()
	return true


## Why this can't be targeted, or empty if it can.
func target_problem(unit: Unit, id: String, point: Vector3, target: Unit, line_end := Vector3.INF) -> String:
	var data: Dictionary = unit.ability(id)
	var reason := unit.why_not(id)
	if reason:
		return reason.capitalize()
	var kind: String = data["kind"]
	if kind in Rules.AT_GROUND:
		if Rules.strength(data, _gap(unit, data, point, target, line_end)) <= 0.0:
			return "Out of range"
		if kind == "break" and map.stone_near(point, data["radius"]).is_empty():
			return "There is no stone to break here"
		if kind == "swamp" and not map.is_soft(point):
			return "Only grass and soil turn to swamp"
		if kind == "flame":
			if nav.node_at(point) < 0:
				return "Nothing to burn on here"
			if line_end != Vector3.INF and lingering.flame_line(point, line_end).size() < 3:
				return "No room for a fire here"
		return ""
	if target == null and kind == "push" and not lingering.fogs_across(lingering.gust_path(unit.global_position, point)).is_empty():
		return ""
	if target == null or not target.alive:
		return "Choose a target"
	var friendly := kind in ["heal", "hearten"]
	if (target.team == unit.team) != friendly:
		return "Choose an ally" if friendly else "Choose an enemy"
	if Rules.strength(data, unit.global_position.distance_to(target.global_position)) <= 0.0:
		return "Out of range"
	if kind == "crows":
		if target.mobbed:
			return "Already mobbed by crows"
		var refused := lingering.keeps_crows_off(target.global_position)
		if refused:
			return refused
	if kind == "fright" and target.fearless:
		return "It knows no fear"
	if kind == "hearten":
		return "Already steady" if target.nerve >= target.max_nerve else ""
	if kind == "heal":
		return "Already at full health" if target.hp == target.max_hp else ""
	if data.get("guided", false) and target.scried and _clear_shot(unit, data, target) <= 0.0:
		return "No line of sight. An Augur within %d m could guide it" % Rules.GUIDE_REACH
	if chance_to_hit(unit, id, target) <= 0.0 or not target.spotted:
		return "No line of sight"
	return ""


## How far an ability has to reach. For a wall of flame, to its far end.
func _gap(unit: Unit, data: Dictionary, point: Vector3, target: Unit, line_end := Vector3.INF) -> float:
	if target and data["kind"] not in Rules.AT_GROUND:
		point = target.global_position
	var gap := unit.global_position.distance_to(point)
	if data["kind"] == "flame" and line_end != Vector3.INF:
		var points := lingering.flame_line(point, line_end)
		if not points.is_empty():
			gap = maxf(gap, unit.global_position.distance_to(points[points.size() - 1]))
	return gap


func _light_flames(data: Dictionary, points: PackedVector3Array) -> void:
	var middle := points[points.size() / 2]
	lingering.light_flames(points, data)
	watch.noise(middle, Rules.FIGHT_NOISE, middle)
	map.startle(middle, Rules.FLAME_LENGTH)
	hud.say("A wall of flame springs up")
	for unit in units:
		if unit.alive:
			lingering.burn(unit)
	if lingering.boil_swamps(points, Rules.FLAME_WIDTH):
		hud.say("The swamp boils away in steam")
	await get_tree().create_timer(0.6).timeout


## Other enemies that a gust aimed at someone would catch, the furthest first.
func in_the_wind(unit: Unit, target: Unit) -> Array[Unit]:
	var path := lingering.gust_path(unit.global_position, target.global_position)
	var caught := _enemies_of(unit).filter(func(other: Unit) -> bool:
		var at := other.global_position
		var nearest := Geometry3D.get_closest_point_to_segment(at, path[0], path[1])
		return other != target and (other.spotted or unit.team == Unit.Team.FOE) and absf(at.y - path[0].y) < 2.0 \
				and Vector2(at.x - nearest.x, at.z - nearest.z).length() < Rules.GUST_WIDTH and exposure_of(unit.eye(), other) > 0.0)
	caught.sort_custom(func(a: Unit, b: Unit) -> bool: return a.global_position.distance_to(path[0]) > b.global_position.distance_to(path[0]))
	return caught


func _blow_through_fog(unit: Unit, point: Vector3) -> void:
	var path := lingering.gust_path(unit.global_position, point)
	lingering.clear_fog(path)
	hud.say("The wind tears a gap in the fog")
	await fx.projectile(unit.eye(), path[1] + Vector3.UP * Unit.EYE, Color(0.8, 0.9, 1.0), 0.16, 26.0, 2.5)


## Nobody can tell who sent them.
func _send_crows(unit: Unit, data: Dictionary, target: Unit) -> void:
	lingering.mob(unit, target, data)
	watch.alarm(target, target.global_position)
	hud.say("Crows mob %s" % target.title)
	await get_tree().create_timer(Flock.ARRIVAL + 0.6).timeout


func _scry(unit: Unit, point: Vector3, data: Dictionary) -> void:
	var before := watch.spotted.size()
	lingering.scry(unit, point, data)
	watch.look()
	if unit.team == Unit.Team.FOE:
		hud.say("Birds gather overhead, and watch the squad")
		await get_tree().create_timer(0.6).timeout
		return
	var found := watch.spotted.size() - before
	hud.say("The birds see nobody new" if found == 0 else "The birds find %s" % Words.count(found, "enemy", "enemies"))
	await get_tree().create_timer(0.6).timeout


func _attack(unit: Unit, data: Dictionary, target: Unit, aim_factor := 1.0) -> void:
	var melee: bool = data.get("melee", false)
	if data["kind"] == "push":
		lingering.clear_fog(lingering.gust_path(unit.global_position, target.global_position))
	var distance := unit.global_position.distance_to(target.global_position)
	var chance := Rules.hit_chance(data, distance, _clear_shot(unit, data, target), target.parry) * aim_factor * _steadiness(unit)
	# Struck through a wall, nobody can tell where it came from.
	var unseen := _is_guided(unit, data, target) and exposure_of(unit.eye(), target) <= 0.0
	if target.team == Unit.Team.FOE:
		watch.alarm(target, target.global_position if unseen else unit.global_position)
	var hit := rng.randf() < chance
	var chest := target.global_position + Vector3.UP * 1.1
	if not melee:
		var aim := chest if hit else chest + Vector3(rng.randf_range(-1, 1), rng.randf_range(0.4, 1.0), rng.randf_range(-1, 1))
		var colour: Color = data.get("shot", Color(1.0, 0.5, 0.2))
		if data["kind"] == "fright":
			colour = Color(0.45, 0.2, 0.7)
		elif data["kind"] == "drain":
			colour = Color(0.65, 0.3, 0.9)
		elif data["kind"] == "push":
			colour = Color(0.8, 0.9, 1.0)
		if unseen:
			fx.burst(unit.eye(), colour, 16, 2.0, 0.15, 0.6)
			await get_tree().create_timer(0.4).timeout
			fx.burst(aim, colour, 16, 2.0, 0.15, 0.6)
		elif "bolt" in data:
			await fx.bolts.loose(data["bolt"], unit.palm(aim), aim, unit.global_position, hit)
		else:
			await fx.projectile(unit.eye(), aim, colour, 0.16, 26.0, 1.5)
	var shot := "%s attacks %s%s: " % [unit.title, target.title, " with %s" % data["name"].to_lower() if "bolt" in data else ""]
	if not hit:
		hud.say(shot + "missed")
		fx.floating_text(target.eye(), "Miss", Color("dddddd"))
		return
	if data["kind"] == "fright":
		hud.say("%s unsettles %s" % [unit.title, target.title])
		fx.burst(chest, Color(0.45, 0.2, 0.7), 16, 2.0, 0.15, 0.8)
		fx.floating_text(chest, "-%d nerve" % roundi(minf(target.nerve, morale.felt(target, data["fright"]))), Color("c9a2ff"))
		var was_broken := target.broken
		morale.frighten(target, data["fright"])
		if target.broken and not was_broken:
			unit.deeds += Rules.DEED_ROUT
		return
	var damage := Rules.through_armour(data, data["damage"], target.armour)
	hud.say(shot + "hit for %d" % damage)
	hurt(target, damage)
	_credit(unit, target)
	fx.burst(chest, Color(0.7, 0.12, 0.08), 12, 2.5, 0.12, 0.5)
	if data["kind"] == "drain":
		unit.energy = minf(unit.max_energy, unit.energy + data["gain"])
		if data.get("life", 0) > 0 and unit.hp < unit.max_hp:
			fx.floating_text(unit.eye(), "+%d" % mini(data["life"], unit.max_hp - unit.hp), Color("9ff0c0"))
			unit.change_hp(data["life"])
	elif data["kind"] == "push" and target.alive and not target.heavy:
		await _push(target, unit.global_position, data["distance"], data.get("dash", 0.0))


## Notes who beat an enemy, if this blow did.
func _credit(unit: Unit, target: Unit) -> void:
	if target.chosen and target.team != unit.team:
		target.hurt_by = unit.title
	if target.alive or target.team == unit.team:
		return
	unit.kills += 1
	unit.deeds += Rules.DEED_KILL
	if unit.wizard:
		unit.energy = minf(unit.max_energy, unit.energy + unit.wizard.boon("reaping"))


func hurt(target: Unit, damage: int) -> void:
	if damage <= 0 or not target.alive:
		return
	fx.floating_text(target.eye(), "-%d" % damage, Color("ff8d70"))
	target.change_hp(-damage)
	if not target.alive and target.team == Unit.Team.WIZARDS:
		fallen.go_down(target)
	if target.alive:
		morale.frighten(target, damage * Rules.FRIGHT_PER_DAMAGE)
	else:
		morale.fallen(target)


## Slides a unit away in a straight line. It can go over an edge. If something
## stops it, it takes `dash` damage for every metre it had left to go.
func _push(target: Unit, from: Vector3, distance: float, dash := 0.0) -> void:
	var direction := target.global_position - from
	direction.y = 0.0
	direction = direction.normalized()
	var blocked := nav.blocked_by(positions_except(target))
	var end := target.global_position
	var stopped := 0.0
	for i in ceili(distance / 0.25):
		var next := end + direction * 0.25
		var landing := nav.ground_below(next, 0.6)
		var id := nav.node_at(landing)
		var into_water := end.y - landing.y > 0.5 and map.is_deep(landing)
		if landing.y - end.y > 0.35 or (id < 0 and not into_water) or blocked.has(id):
			stopped = distance - i * 0.25
			break
		end = Vector3(next.x, maxf(landing.y, end.y - 0.2) if end.y - landing.y < 0.5 else end.y, next.z)
		if end.y - landing.y > 0.5:
			break
	var tween := create_tween()
	tween.tween_property(target, "global_position", end, 0.25).set_ease(Tween.EASE_OUT)
	await tween.finished
	if stopped * dash >= 1.0:
		# Thrown against a wall, a rock or somebody else.
		fx.floating_text(target.eye() + Vector3.UP * 0.4, "Dashed against it", Color("ffd34d"))
		hurt(target, roundi(stopped * dash))
	await _settle_units()
	lingering.burn(target)
	if target.alive and nav.is_mired(target.global_position):
		target.stuck = true
		fx.floating_text(target.eye(), "Stuck in the mire", Color("b9c27a"))


func _blast(unit: Unit, data: Dictionary, point: Vector3) -> void:
	var astray: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf() * data.get("scatter", 0.0)
	var at := impact_point(unit.eye(), point + astray)
	await fx.projectile(unit.eye(), at, Color(1.0, 0.45, 0.1), 0.45, 18.0)
	fx.explosion(at, data["radius"])
	map.startle(at, data["radius"] * 4.0)
	watch.noise(at, Rules.BLAST_NOISE, at)
	morale.blast(at, data["radius"], unit.team)
	for victim in blast_victims(at, data):
		hurt(victim["unit"], victim["damage"])
		_credit(unit, victim["unit"])
	lingering.boil_swamps(PackedVector3Array([at]), data["radius"] * 0.5)
	var destroyed := map.blast(at, data["radius"], data["structure_damage"])
	await _bring_down(destroyed, at, data["radius"])
	await get_tree().create_timer(0.5).timeout


## Everyone a blast would hurt, friend or foe, and by how much.
func blast_victims(at: Vector3, data: Dictionary) -> Array[Dictionary]:
	var victims: Array[Dictionary] = []
	for unit in units:
		if unit.alive:
			var distance := at.distance_to(unit.global_position + Vector3.UP * 0.9)
			if distance < data["radius"] + 0.5:
				var damage := Rules.blast_damage(data["damage"], maxf(0.0, distance - 0.5), data["radius"], exposure_of(at, unit, true))
				if damage > 0:
					victims.append({"unit": unit, "damage": damage})
	return victims


## Cracks open whatever stone is there. The splinters hurt anyone next to it,
## and cover is no help, because the cover is what flies apart.
func _break_stone(unit: Unit, data: Dictionary, point: Vector3) -> void:
	const DUST := Color("8d8678")
	fx.burst(point, DUST, 24, 3.0, 0.2, 0.7)
	await get_tree().create_timer(0.25).timeout
	fx.burst(point, DUST, 50, 5.0, 0.35, 1.0)
	watch.noise(point, Rules.BLAST_NOISE, point)
	map.startle(point, data["radius"] * 4.0)
	for victim in _near_splinters(point, data):
		hurt(victim, data["damage"])
		_credit(unit, victim)
	var destroyed := map.blast(point, data["radius"], data["structure_damage"], true)
	var standing := map.stone_near(point, data["radius"])
	if not standing.is_empty():
		fx.chips(standing[0], point, unit.global_position)
	hud.say("The stone cracks" if destroyed.is_empty() else "The stone breaks apart")
	await _bring_down(destroyed, point, data["radius"])
	await get_tree().create_timer(0.4).timeout


func _near_splinters(point: Vector3, data: Dictionary) -> Array[Unit]:
	return units.filter(func(unit: Unit) -> bool: return unit.alive and point.distance_to(unit.global_position + Vector3.UP * 0.9) < data["radius"] + 0.5)


func _describe_breaking(data: Dictionary) -> String:
	var lines := PackedStringArray()
	var most := 0
	for piece in map.stone_near(_area_view.global_position, data["radius"]):
		most = maxi(most, ceili(float(piece.hp) / data["structure_damage"]))
	lines.append("Breaks this stone now" if most <= 1 else "Breaks this stone in %d casts" % most)
	for unit in _near_splinters(_area_view.global_position, data):
		if unit.spotted:
			lines.append("%s%s: %d damage" % ["ALLY " if unit.team == Unit.Team.WIZARDS else "", unit.title, data["damage"]])
	return "\n".join(lines)


## Clears away pieces that have been destroyed.
func _bring_down(destroyed: Array[Piece], at: Vector3, radius: float) -> void:
	if destroyed.is_empty():
		return
	var gone: Array[RID] = []
	var extent := radius
	for piece in destroyed:
		gone.append(piece.get_rid())
		extent = maxf(extent, Vector2(piece.global_position.x - at.x, piece.global_position.z - at.z).length() + piece.reach)
	for piece in destroyed:
		fx.debris(piece, gone)
		piece.queue_free()
	await _world_changed(at, minf(extent, radius + 12.0) + 3.0)


## Rebuilds walkable ground near a change and lets units find their footing.
func _world_changed(at: Vector3, extent: float) -> void:
	await physics_settled()
	await _drawings_finished()
	nav.rebuild(at, extent)
	lingering.find_hot_ground()
	lingering.find_mire()
	await _settle_units()


func _settle_units() -> void:
	var tween: Tween
	var falls := {}
	for unit in units:
		if unit.fled:
			continue
		# Look from well above, in case the ground has risen past the unit.
		var here := unit.global_position
		var ground := nav.ground_below(here, 0.6)
		if map.level_at(here) == Piece.OUTSIDE:
			ground = nav.ground_below(here, 2.5)
		if absf(ground.y - here.y) > 0.02:
			if tween == null:
				tween = create_tween().set_parallel()
			tween.tween_property(unit, "global_position", ground, 0.35).set_ease(Tween.EASE_IN)
			falls[unit] = here.y - ground.y
	if tween:
		await tween.finished
		for unit: Unit in falls:
			var wet := map.is_deep(unit.global_position)
			# Water breaks a fall, though not kindly.
			hurt(unit, Rules.fall_damage(falls[unit]) / (2 if wet else 1))
			if wet and (unit.alive or unit.team == Unit.Team.WIZARDS):
				await _climb_out(unit)


## Nobody stays in deep water. They come out on the nearest bank that can be
## walked to from where the squad began, and spend their next turn getting dry.
func _climb_out(unit: Unit) -> void:
	var here := unit.global_position
	var land := nav.flood(map.squad_start()[0], 500.0, positions_except(unit))
	var best := Vector3.INF
	for id: int in land.cost:
		var p := nav.position_of(id)
		# A steep climb counts for more than a swim.
		if not land.blocked.has(id) and _swim(here, p) < _swim(here, best):
			best = p
	if best == Vector3.INF:
		return
	fx.burst(Vector3(here.x, map.deepest + 0.4, here.z), Color("9fc4cf"), 30, 3.5, 0.2, 0.8)
	var tween := create_tween()
	tween.tween_property(unit, "global_position", nav.ground_below(best), 0.8).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	unit.stuck = true
	if unit.alive:
		fx.floating_text(unit.eye(), "Climbs out, soaked", Color("9fc4cf"))
		hud.say("%s climbs out of the water" % unit.title)


static func _swim(from: Vector3, to: Vector3) -> float:
	return Vector2(to.x - from.x, to.z - from.z).length() + absf(to.y - from.y) * 0.5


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
## are badly hurt or their people are gone, unless there is nowhere left to go.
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
	await use_ability(foe, spell.ability, spell.point, spell.target, spell.line_end)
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
		plan.ability = foe.abilities[1 if foe.chosen else 0]
	if plan.target and plan.target.alive and foe.why_not(plan.ability) == "":
		await use_ability(foe, plan.ability, plan.target.global_position, plan.target)
		await get_tree().create_timer(0.25).timeout
	elif plan.target == null and not foe.is_shaken():
		var aim := FoeAi.blind_aim(self, foe)
		if aim != Vector3.INF:
			await _shoot_blind(foe, foe.abilities[1 if foe.chosen else 0], aim)


## Whether a shot from one point through another passes close to someone.
func passes(from: Vector3, through: Vector3, unit: Unit, wide: float) -> bool:
	var feet := unit.global_position
	var beyond := through + from.direction_to(through) * 3.0
	var nearest := Geometry3D.get_closest_points_between_segments(from, beyond, feet + Vector3.UP * 0.3, feet + Vector3.UP * 1.7 * unit.stature)
	return nearest[0].distance_to(nearest[1]) < wide


## Looses a shot into fog, at nobody in particular. A cry gives away whoever it
## hits.
func _shoot_blind(foe: Unit, id: String, aim: Vector3) -> void:
	foe.pay(id)
	foe.face(aim)
	foe.spotted = true
	await rig.frame(foe.global_position, aim + Vector3.DOWN * 1.1)
	await foe.perform(id)
	var struck: Unit = null
	for wizard in living(Unit.Team.WIZARDS):
		if passes(foe.eye(), aim, wizard, Rules.BLIND_WIDTH) and rng.randf() < exposure_of(foe.eye(), wizard, true) \
				and (struck == null or foe.global_position.distance_to(wizard.global_position) < foe.global_position.distance_to(struck.global_position)):
			struck = wizard
	var data := foe.ability(id)
	var end := struck.global_position + Vector3.UP * 1.1 if struck else aim
	if "bolt" in data:
		await fx.bolts.loose(data["bolt"], foe.palm(end), end, foe.global_position, struck != null)
	else:
		await fx.projectile(foe.eye(), end, data.get("shot", Color(1.0, 0.5, 0.2)), 0.16, 26.0, 1.5)
	if struck:
		data = Rules.faded(data, foe.global_position.distance_to(struck.global_position))
		var damage := Rules.through_armour(data, data["damage"], struck.armour)
		hud.say("%s shoots into the fog, and hits %s for %d" % [foe.title, struck.title, damage])
		fx.burst(end, Color(0.7, 0.12, 0.08), 12, 2.5, 0.12, 0.5)
		hurt(struck, damage)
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
		_click(pick(event.position))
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
				_step_view(-1)
			KEY_BRACKETRIGHT:
				_step_view(1)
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
	if ability and selected.ability(ability)["kind"] == "flame" and _line_from == Vector3.INF:
		# The first click sets one end, and the second the other.
		var problem := target_problem(selected, ability, found["point"], null)
		if problem:
			hud.say(problem)
		else:
			_line_from = found["point"]
			_hover_key = ""
			hud.say("Now choose the other end")
	elif ability and _line_from != Vector3.INF:
		use_ability(selected, ability, _line_from, null, found["point"])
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


## What is under the mouse, ignoring floors and walls hidden from view.
func pick(screen: Vector2) -> Dictionary:
	var from := rig.camera.project_ray_origin(screen)
	var ray := PhysicsRayQueryParameters3D.create(from, from + rig.camera.project_ray_normal(screen) * 150.0, 3)
	# Someone whom only the birds can see can be pointed at through a roof or wall.
	if ability == "" or selected.ability(ability)["kind"] not in Rules.AT_GROUND:
		var people := PhysicsRayQueryParameters3D.create(from, ray.to, 2)
		var found := get_world_3d().direct_space_state.intersect_ray(people)
		if not found.is_empty() and found.collider is Unit and found.collider.ghostly:
			return {"unit": found.collider, "point": found.collider.global_position}
	var skip: Array[RID] = []
	var nearest := INF
	var result := {}
	for i in 40:
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty() or from.distance_to(hit.position) > nearest:
			break
		if not (hit.collider is Piece and hit.collider.hidden_by_cutaway) and not (hit.collider is Unit and not hit.collider.visible):
			var at := _where_drawn(hit, from, ray.to)
			if at != Vector3.INF and from.distance_to(at) < nearest:
				nearest = from.distance_to(at)
				result = {"point": hit.collider.building.meant_by(at) if hit.collider is Piece and hit.collider.building else at}
				if hit.collider is Unit:
					result = {"unit": hit.collider, "point": hit.collider.global_position}
		skip.append(hit.rid)
		ray.exclude = skip
	return result


## Where a line that runs into something meets what is drawn of it, or INF. What
## stops arrows is simpler than what is seen: the arch over a gateway is one
## block, but people stand in plain view beneath it.
func _where_drawn(hit: Dictionary, from: Vector3, to: Vector3) -> Vector3:
	if not hit.collider is Piece:
		return hit.position
	var nearest := Vector3.INF
	var looks := false
	var tower: WatchTower = hit.collider.building as WatchTower
	if tower and tower.opened:
		return _where_open(tower, hit.collider, from, to)
	for look in hit.collider.get_children():
		if look is MeshInstance3D and look.mesh is ArrayMesh:
			looks = true
			var there: Transform3D = look.global_transform
			var met: Dictionary = look.mesh.generate_triangle_mesh().intersect_segment(there.affine_inverse() * from, there.affine_inverse() * to)
			if not met.is_empty():
				var at: Vector3 = there * met.position
				if nearest == Vector3.INF or from.distance_to(at) < from.distance_to(nearest):
					nearest = at
	# Close enough to the block: people walk on that, not on what is drawn.
	if not looks or nearest != Vector3.INF and nearest.distance_to(hit.position) < 0.5:
		return hit.position
	return nearest


## The same for a tower that is open to view: the first thing in the way that
## hasn't been left out, and the step that it belongs to.
func _where_open(tower: WatchTower, piece: Piece, from: Vector3, to: Vector3) -> Vector3:
	var way := from.direction_to(to)
	for look in piece.get_children():
		if not (look is MeshInstance3D and look.mesh is ArrayMesh):
			continue
		var back: Transform3D = look.global_transform.affine_inverse()
		var solid: TriangleMesh = look.mesh.generate_triangle_mesh()
		var start := from
		for i in 60:
			var met := solid.intersect_segment(back * start, back * to)
			if met.is_empty():
				break
			var at: Vector3 = look.global_transform * met.position
			if not tower.is_cut(at):
				return at
			start = at + way * 0.02
	return Vector3.INF


# --- Floors ---

func _step_view(change: int) -> void:
	var next := view_level + change
	auto_view = next > map.highest_level
	view_level = clampi(next, 0, map.highest_level)
	_update_view_level()


## With no manual choice, hides the floors above the selected unit, in its building.
func _update_view_level() -> void:
	_open_towers()
	_open_houses()
	if auto_view:
		view_level = map.highest_level
		_viewed = null
		var subject := _subject if is_instance_valid(_subject) else selected
		if is_instance_valid(subject) and subject.alive:
			_viewed = map.building_at(subject.global_position)
			if _viewed and not _is_open(_viewed):
				view_level = map.level_at(subject.global_position)
	else:
		_viewed = null
	map.set_view_level(view_level, _viewed, _blocking)
	_show_units_by_level()


func _is_open(building: Building) -> bool:
	return building in map.opened or building is WatchTower and building.opened


## Opens every house where an enemy can be seen, towards the camera, so that
## nobody has to look for them floor by floor. Returns whether that has changed.
func _open_houses() -> bool:
	var views := {}
	if auto_view:
		var inside := {}
		for unit in units:
			if unit.spotted and (unit.alive or unit.is_down()):
				var building := map.building_at(unit.global_position)
				if building and building.has_rooms():
					inside.get_or_add(building, []).append(unit)
		for building: Building in inside:
			var foes: Array = inside[building].filter(func(unit: Unit) -> bool: return unit.team == Unit.Team.FOE and unit.alive and not unit.scried)
			if foes.is_empty():
				continue
			var people: Array[Vector3] = []
			var highest := 0
			for unit: Unit in inside[building]:
				people.append(unit.global_position)
				highest = maxi(highest, building.level_at(unit.global_position))
			var storeys: Array[int] = []
			storeys.assign(foes.map(func(unit: Unit) -> int: return building.level_at(unit.global_position)))
			views[building] = {"level": highest, "cut": building.in_the_way(rig.camera.global_position, people, storeys)}
	return map.open_view(views)


## Opens a tower to view while the selected wizard is in it or beside it, or
## there is anyone to be seen on its stair. Returns whether that has changed.
func _open_towers() -> bool:
	var changed := false
	for building in map.buildings:
		var tower := building as WatchTower
		if tower == null:
			continue
		var people: Array[Vector3] = []
		var wanted := false
		var subject := _subject if is_instance_valid(_subject) else selected
		if is_instance_valid(subject) and subject.alive:
			people.append(subject.global_position)
			wanted = tower.distance_to(subject.global_position) < 2.0
		for unit in units:
			if unit.spotted and (unit.alive or unit.is_down()) and unit != subject and tower.level_at(unit.global_position) != Piece.OUTSIDE:
				people.append(unit.global_position)
				wanted = wanted or tower.has_within(unit.global_position)
		changed = changed or wanted != tower.opened
		if wanted:
			tower.open(rig.camera.global_position, people)
		elif tower.opened:
			tower.close()
	return changed


func _show_units_by_level() -> void:
	for unit in units + crowd:
		unit.visible = unit.spotted and (unit.scried or in_view(unit.global_position))
	lingering.show_by_level()


## Whether the floor someone or something is on is being shown.
func in_view(p: Vector3) -> bool:
	return map.in_view(p, view_level, _viewed, _blocking)


# --- Previews ---

func _overlay(node: MeshInstance3D, colour: Color, on_top := false) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = on_top
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _make_overlays() -> void:
	_overlay(_reach_view, Color.WHITE)
	_reach_view.material_override.vertex_color_use_as_albedo = true
	_reach_view.material_override.vertex_color_is_srgb = true
	_overlay(_path_view, Color(1.0, 0.95, 0.7, 0.9), true)
	_overlay(_area_view, BLAST_COLOUR)
	_overlay(_line_view, BLAST_COLOUR, true)
	_overlay(_ring, Color(1.0, 0.9, 0.4, 0.9))
	_overlay(_range_view, Color.WHITE, true)
	_range_view.material_override.vertex_color_use_as_albedo = true
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	_area_view.mesh = sphere
	_area_view.visible = false
	var torus := TorusMesh.new()
	torus.inner_radius = 0.45
	torus.outer_radius = 0.55
	_ring.mesh = torus


## Shows where the selected wizard can walk. The work is done on another thread,
## so that it doesn't hold up the picture.
func _draw_reach(unit: Unit, distance: float) -> void:
	var drawing := _reach_drawing
	_drawings_at_work += 1
	# A truer measure than the quick one that orders use until this is ready. It
	# goes a little further than they can walk, to know how the edge runs.
	var others := positions_except(unit, true)
	var exact := await nav.flood_in_background(get_tree(), unit.global_position, distance + 1.0, others, {}, INF, true)
	exact.limit = distance
	var safe: NavField.Reach = null
	if drawing == _reach_drawing and _safe_reach:
		safe = await nav.flood_in_background(get_tree(), unit.global_position, distance, others, lingering.hot.duplicate(), INF, true)
	if drawing == _reach_drawing:
		_reach = exact
		_safe_reach = safe
		_reach_shape = ReachView.new(map, nav, exact, view_level, _viewed, _blocking.duplicate())
		var shape := _reach_shape
		var task := WorkerThreadPool.add_task(shape.build)
		_reach_tasks.append(task)
		while not WorkerThreadPool.is_task_completed(task):
			await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(task)
		_reach_tasks.erase(task)
		if drawing == _reach_drawing:
			var colours := PackedColorArray()
			colours.resize(shape.inside.size() + shape.edge.size())
			colours.fill(REACH_COLOUR)
			for i in range(shape.inside.size(), colours.size()):
				colours[i] = REACH_EDGE_COLOUR
			_reach_view.mesh = _triangles(shape.inside + shape.edge, colours)
	_drawings_at_work -= 1


## The ground must not change while another thread is reading it.
func _drawings_finished() -> void:
	while _drawings_at_work > 0:
		await get_tree().process_frame


func _clear_range() -> void:
	_range_view.mesh = null
	for mark in _target_marks:
		mark.queue_free()
	_target_marks.clear()


## A line on the ground where the chosen ability starts to weaken, a glow that
## fades with it beyond, and a mark on everyone it could be used on from here.
func _draw_range(unit: Unit) -> void:
	const STEPS := 96
	var data: Dictionary = unit.ability(ability)
	# The line, then the glow beyond it, as strong as the ability is there.
	var reaches: Array[float] = [data["range"] - minf(0.12, data["range"] * 0.05), data["range"]]
	if not data.get("melee", false):
		for share: float in [0.15, 0.3, 0.5, 0.7, 1.0]:
			reaches.append(lerpf(data["range"], Rules.furthest(data), share))
	var rows: Array[PackedVector3Array] = []
	var level_with := _level_with(unit, reaches[-1])
	for reach in reaches:
		var row := PackedVector3Array()
		for i in STEPS + 1:
			var out := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / STEPS)
			row.append(_range_edge(unit, out, reach, level_with))
		rows.append(row)
	var vertices := PackedVector3Array()
	var colours := PackedColorArray()
	for band in rows.size() - 1:
		var outer := rows[band + 1]
		var inner := rows[band]
		var strong := Color(RANGE_COLOUR, 0.95 if band == 0 else 0.3 * Rules.strength(data, reaches[band + 1]))
		var weak := Color(RANGE_COLOUR, 0.95 if band == 0 else 0.3 * Rules.strength(data, reaches[band]))
		for i in STEPS:
			if not (_joins(inner[i], inner[i + 1]) and _joins(outer[i], outer[i + 1]) and _joins(inner[i], outer[i]) and _joins(inner[i + 1], outer[i + 1])):
				continue
			vertices.append_array([outer[i], outer[i + 1], inner[i + 1], outer[i], inner[i + 1], inner[i]])
			colours.append_array([strong, strong, weak, strong, weak, weak])
	_range_view.mesh = _triangles(vertices, colours)
	for other in units:
		if other.alive and other.spotted and data["kind"] not in Rules.AT_GROUND and target_problem(unit, ability, other.global_position, other) == "":
			_mark_target(unit, other, data["kind"] in ["heal", "hearten"])


## Whether a line on the ground can be drawn from one point to another, and
## doesn't hang over the edge of a wall or a cliff.
func _joins(a: Vector3, b: Vector3) -> bool:
	return a != Vector3.INF and b != Vector3.INF and absf(a.y - b.y) < 0.5 + 1.2 * Vector2(a.x - b.x, a.z - b.z).length()


## Where something that reaches this far comes down on the ground, or INF if the
## ground falls away there out of its reach. Range is a straight line, so it goes
## less far up or down a slope.
func _range_edge(unit: Unit, out: Vector3, reach: float, level_with: Array[Building]) -> Vector3:
	var edge := reach
	for i in 6:
		var p := unit.global_position + out * edge
		var climb := _drawing_height(unit, p, level_with) - unit.global_position.y
		var nearer := lerpf(edge, sqrt(maxf(0.0, reach * reach - climb * climb)), 0.7)
		var settled := absf(nearer - edge) < 0.02
		edge = nearer
		if settled:
			break
	# Stop at the edge of the map.
	for axis in [0, 2]:
		if absf(out[axis]) > 0.001:
			edge = minf(edge, (map.half_size * signf(out[axis]) - unit.global_position[axis]) / out[axis])
	var p := unit.global_position + out * maxf(0.0, edge)
	p.y = _drawing_height(unit, p, level_with)
	return p if p.distance_to(unit.global_position) < reach + 0.4 else Vector3.INF


## The building that a unit is in, or if it stands on the walls of a castle, all
## of them within reach.
func _level_with(unit: Unit, reach: float) -> Array[Building]:
	var home := map.building_at(unit.global_position)
	var found: Array[Building] = []
	if home:
		found.append(home)
		if not home.has_rooms():
			for other in map.buildings:
				if other != home and not other.has_rooms() and other.distance_to(unit.global_position) < reach:
					found.append(other)
	return found


## The floor that the unit stands on, in any of these buildings, or else the
## ground.
func _drawing_height(unit: Unit, p: Vector3, level_with: Array[Building]) -> float:
	var level := Vector3(p.x, unit.global_position.y, p.z)
	for building in level_with:
		if building.level_at(level) != Piece.OUTSIDE:
			return level.y + 0.08
	return map.surface_height(p) + 0.08


func _mark_target(unit: Unit, target: Unit, friendly: bool) -> void:
	var mark := MeshInstance3D.new()
	mark.mesh = _ring.mesh
	_overlay(mark, Color("7ff0b0") if friendly else Color("ff5a3c"), true)
	mark.global_position = target.global_position + Vector3.UP * 0.05
	_target_marks.append(mark)
	if friendly:
		return
	var label := Label3D.new()
	var data := Rules.faded(unit.ability(ability), unit.global_position.distance_to(target.global_position))
	label.text = "%d%%" % roundi(chance_to_hit(unit, ability, target) * 100)
	if data["damage"] > 0:
		label.text += "  -%d" % Rules.through_armour(data, data["damage"], target.armour)
	label.modulate = Color("ffd9a0")
	label.font = Chart.roman
	label.font_size = 54
	label.outline_size = 16
	label.fixed_size = true
	label.pixel_size = 0.0004
	label.no_depth_test = true
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 0.35
	mark.add_child(label)


func _triangles(vertices: PackedVector3Array, colours := PackedColorArray()) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if vertices.is_empty():
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	if not colours.is_empty():
		arrays[Mesh.ARRAY_COLOR] = colours
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Checks a few times a second whether a building is in the camera's way.
func _look_past_buildings(delta: float) -> void:
	_next_look -= delta
	if busy and nav == null or _next_look > 0.0:
		return
	_next_look = 0.15
	var eye := rig.camera.global_position
	var points: Array[Vector3] = [rig.focus + Vector3.UP]
	for feet in rig.framed:
		points.append(feet + Vector3.UP)
	map.clear_leaves(eye, points)
	var opening := _open_houses()
	var blocking: Array[Building] = []
	if auto_view:
		for point in points:
			for building in map.buildings_between(eye, point):
				if building not in blocking:
					blocking.append(building)
		for point in points:
			blocking.erase(map.building_at(point + Vector3.DOWN * 0.7))
		blocking.assign(blocking.filter(func(building: Building) -> bool: return not _is_open(building)))
	if opening or blocking != _blocking:
		_blocking = blocking
		map.set_view_level(view_level, _viewed, _blocking)
		_show_units_by_level()


func _process(delta: float) -> void:
	_look_past_buildings(delta)
	hud.set_stats("%d frames per second\n%d draw calls\n%d units\nWalkable area rebuilt in %.0f ms" % [
		Engine.get_frames_per_second(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		living(Unit.Team.WIZARDS).size() + living(Unit.Team.FOE).size() + crowd.size(),
		nav.last_rebuild_ms if nav else 0.0])
	if nav:
		if _open_towers():
			_update_view_level()
		_show_units_by_level()
		lingering.sink_people(delta)
		hover(get_viewport().get_mouse_position())


func hover(screen: Vector2) -> void:
	if busy or over or not player_turn or selected == null:
		hud.set_tooltip("")
		return
	var found := pick(screen)
	if found.is_empty():
		hud.set_tooltip("")
		_path_view.mesh = null
		_line_view.mesh = null
		_area_view.visible = false
		return
	var point: Vector3 = found["point"]
	var target: Unit = found.get("unit")
	var key := "%s %s %s" % [point.snapped(Vector3.ONE * 0.1), target, ability]
	if key != _hover_key:
		_hover_key = key
		hud.set_tooltip(_preview(point, target), screen)
	else:
		hud.set_tooltip(hud._tooltip.text, screen)


## Draws the preview for the hovered spot and returns its description.
func _preview(point: Vector3, target: Unit) -> String:
	_path_view.mesh = null
	_line_view.mesh = null
	_area_view.visible = false
	if ability:
		return _preview_ability(point, target)
	if target and target.is_down():
		return "%s is in a coma. Drag them to the edge of the map, or win" % target.title if target.asleep else "%s is dying. Bring another wizard to use the sleep-thorn" % target.title
	if target:
		return "%s  %d/%d%s" % [target.title, target.hp, target.max_hp, "" if target.alert else "\nUnaware of you"] + ("\n" + lingering.crows_left(target) if target.mobbed else "")
	_hover_path = _route(point)
	var lasting := lingering.describe(point)
	if lasting:
		lasting = "\n" + lasting
	if _hover_path.is_empty():
		return "Out of reach" + lasting
	_draw_path(_hover_path)
	var cost := Rules.move_cost(nav.effort_of(_hover_path) * _pace(selected), _is_sprinting(selected))
	var text := "%.1f movement" % Rules.tenths(cost.x)
	if cost.y > 0:
		text += ", %.1f energy" % Rules.tenths(cost.y)
	for spot in _hover_path:
		if not lingering.flames_at(spot).is_empty():
			text += "\nTHROUGH THE FIRE"
			break
	if Array(_hover_path).any(nav.is_mired):
		text += "\nWading through swamp"
	return text + lasting + "\n" + _cover_text(_hover_path[_hover_path.size() - 1])


func _cover_text(at: Vector3) -> String:
	var watchers := 0
	var worst := 0.0
	var ready := 0
	for foe in living(Unit.Team.FOE):
		if not foe.spotted:
			continue
		var seen := exposure(foe.eye(), at)
		if seen > 0.0:
			watchers += 1
			var shot := Rules.hit_chance(foe.ability(foe.abilities[0]), foe.global_position.distance_to(at), seen)
			if foe.alert and not foe.mobbed and not foe.is_shaken() and foe.why_not(foe.abilities[0]) == "" and shot * Rules.REACTION_AIM >= Rules.REACTION_MIN_CHANCE:
				ready += 1
			worst = maxf(worst, seen)
	if watchers == 0:
		return "Out of sight of known enemies"
	return "In view of %d, at most %d%% exposed\n%d could react" % [watchers, roundi(worst * 100), ready]


func _preview_ability(point: Vector3, target: Unit) -> String:
	var data: Dictionary = selected.ability(ability)
	var kind: String = data["kind"]
	if kind == "flame":
		return _preview_flame(point)
	if kind == "push" and target == null:
		var path := lingering.gust_path(selected.global_position, point)
		if not lingering.fogs_across(path).is_empty():
			_line_view.mesh = _band(_along_ground(path), Rules.GUST_WIDTH)
			_line_view.material_override.albedo_color = CALM_COLOUR
			return "Blow a gap through the fog"
	if kind in Rules.AT_GROUND:
		var at := impact_point(selected.eye(), point) if kind == "blast" else point
		_area_view.global_position = at
		_area_view.scale = Vector3.ONE * Rules.faded(data, selected.global_position.distance_to(point))["radius"]
		if kind == "swamp":
			_area_view.scale.y = 0.6
		if kind in ["fog", "scry"]:
			_area_view.scale.y = Rules.FOG_HEIGHT
		_area_view.visible = true
	var problem := target_problem(selected, ability, point, target)
	_area_view.material_override.albedo_color = REFUSED_COLOUR if problem else CALM_COLOUR if kind in ["fog", "scry", "swamp"] else BLAST_COLOUR
	if problem == "Out of range":
		var away := selected.global_position.distance_to(target.global_position if target else point)
		return "Out of range: %.0f m away, dies out at %.0f m" % [away, Rules.furthest(data)]
	if problem:
		return problem
	var gap := selected.global_position.distance_to(target.global_position if target and kind not in Rules.AT_GROUND else point)
	var left := Rules.strength(data, gap)
	data = Rules.faded(data, gap)
	var text := _describe_ability(data, target)
	return text if left >= 1.0 else text + "\nBeyond its range: %d%% strength" % roundi(left * 100)


## What an ability would do, at the strength it has left.
func _describe_ability(data: Dictionary, target: Unit) -> String:
	var kind: String = data["kind"]
	if kind == "blast":
		var lines := PackedStringArray()
		for victim in blast_victims(_area_view.global_position, data):
			var who: Unit = victim["unit"]
			if not who.spotted:
				continue
			lines.append("%s%s: %d damage" % ["ALLY " if who.team == Unit.Team.WIZARDS else "", who.title, victim["damage"]])
		if data.get("scatter", 0.0) > 0.3:
			lines.append("May land up to %.1f m away" % data["scatter"])
		return "\n".join(lines) if lines.size() else "Hits nobody"
	if kind == "fog":
		return "Fog that nobody can see through, for %d turns\nEnemies who see it will be wary of it" % data["turns"]
	if kind == "swamp":
		return "Turn the ground to swamp, which takes %d times the movement to cross" % roundi(Rules.MIRE_COST)
	if kind == "scry":
		return "See everyone in this area, even indoors, until the end of your next turn"
	if kind == "break":
		return _describe_breaking(data)
	if kind == "heal":
		return "Heal %s for %d" % [target.title, mini(data["damage"], target.max_hp - target.hp)]
	if kind == "hearten":
		return "Steady %s" % target.title
	var guide := "\nGuided by the Augur" if _is_guided(selected, data, target) else ""
	if kind == "crows":
		return "Mob %s for %s: about a third of its aim, and no reactions" % [target.title, Words.count(data["turns"], "turn")] + guide
	if kind == "fright":
		var fright := minf(target.nerve, morale.felt(target, data["fright"]))
		return "%s: %d%% to take %d of their %d nerve%s" % [target.title, roundi(chance_to_hit(selected, ability, target) * 100), roundi(fright), roundi(target.nerve), ", enough to break them" if target.nerve - morale.felt(target, data["fright"]) <= Rules.BREAKING_POINT else ""] + guide
	var through := Rules.through_armour(data, data["damage"], target.armour)
	if kind == "push":
		guide += "\nThrows them %d m, or against whatever is in the way" % roundi(data["distance"])
		for other in in_the_wind(selected, target):
			guide += "\n%s: %d%% to hit" % [other.title, roundi(chance_to_hit(selected, ability, other) * 100)]
	elif kind == "drain":
		guide += "\nGives you %d health and %d energy" % [mini(data.get("life", 0), selected.max_hp - selected.hp), roundi(minf(data["gain"], selected.max_energy - selected.energy))]
	return "%s: %d%% to hit, %d damage%s" % [target.title, roundi(chance_to_hit(selected, ability, target) * 100), through, " through armour" if through < data["damage"] else ""] + guide


## Before the first click this shows where the fire would start, and after it,
## the whole wall and whom it would burn at once.
func _preview_flame(point: Vector3) -> String:
	var data: Dictionary = selected.ability(ability)
	var started := _line_from != Vector3.INF
	var from := _line_from if started else point
	var to := point if started else Vector3.INF
	var points := lingering.flame_line(from, to) if started else PackedVector3Array([point])
	var problem := target_problem(selected, ability, from, null, to)
	_line_view.mesh = _band(points, Rules.FLAME_WIDTH)
	_line_view.material_override.albedo_color = REFUSED_COLOUR if problem else Color(BLAST_COLOUR, 0.6)
	if problem:
		return problem
	if not started:
		return "Click where the wall of flame starts"
	var gap := _gap(selected, data, from, null, to)
	var left := Rules.strength(data, gap)
	data = Rules.faded(data, gap)
	var lines := PackedStringArray(["Burns anyone who crosses it for %d, for %d turns" % [data["damage"], data["turns"]]])
	for unit in units:
		if unit.alive and unit.spotted and Lingering.near(points, unit.global_position):
			lines.append("%s%s: %d damage now" % ["ALLY " if unit.team == Unit.Team.WIZARDS else "", unit.title, data["damage"]])
	if left < 1.0:
		lines.append("Beyond its range: %d%% strength" % roundi(left * 100))
	return "\n".join(lines)


## A straight line laid over the ground.
func _along_ground(ends: PackedVector3Array) -> PackedVector3Array:
	var points := PackedVector3Array()
	var steps := ceili(ends[0].distance_to(ends[1]))
	for i in steps + 1:
		var p := ends[0].lerp(ends[1], float(i) / steps)
		p.y = maxf(p.y, map.surface_height(p))
		points.append(p)
	return points


## A strip along the ground, or a square around a single point.
func _band(points: PackedVector3Array, half_width: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var lift := Vector3.UP * 0.1
	if points.size() == 1:
		points = PackedVector3Array([points[0] + Vector3.LEFT * half_width, points[0] + Vector3.RIGHT * half_width])
	for i in range(1, points.size()):
		var side := (points[i] - points[i - 1]).cross(Vector3.UP).normalized() * half_width
		var a := points[i - 1] + lift
		var b := points[i] + lift
		vertices.append_array([a - side, a + side, b + side, a - side, b + side, b - side])
	return _triangles(vertices)


func _draw_path(path: PackedVector3Array) -> void:
	var vertices := PackedVector3Array()
	for i in range(1, path.size()):
		var along := path[i] - path[i - 1]
		var side := along.cross(Vector3.UP).normalized() * 0.05
		var lift := Vector3.UP * 0.1
		var a := path[i - 1] + lift
		var b := path[i] + lift
		vertices.append_array([a - side, a + side, b + side, a - side, b + side, b - side])
	var end := path[path.size() - 1] + Vector3.UP * 0.1
	for i in 16:
		var p := Vector3(cos(TAU * i / 16), 0, sin(TAU * i / 16)) * Unit.RADIUS
		var q := Vector3(cos(TAU * (i + 1) / 16), 0, sin(TAU * (i + 1) / 16)) * Unit.RADIUS
		vertices.append_array([end + p, end + q, end + q * 0.75, end + p, end + q * 0.75, end + p * 0.75])
	_path_view.mesh = _triangles(vertices)


# --- Performance test ---

## Adds animated bystanders until 30 figures are on the map, or removes them.
func toggle_crowd() -> void:
	if not crowd.is_empty():
		for unit in crowd:
			unit.queue_free()
		crowd.clear()
		return
	var ids := Rules.CLASSES.keys()
	while units.size() + crowd.size() < 30:
		var unit := Unit.new()
		unit.setup(ids[crowd.size() % ids.size()], Unit.Team.WIZARDS if crowd.size() % 2 else Unit.Team.FOE, "Bystander", "", crowd.size())
		unit.collision_layer = 0
		unit._label.visible = false
		add_child(unit)
		crowd.append(unit)
		unit.global_position = _free_spot(Vector3(rng.randf_range(-18, 18), 0, rng.randf_range(6, 18)), false)
		unit.figure.rest("walk")

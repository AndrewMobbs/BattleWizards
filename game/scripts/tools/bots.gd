extends Node
## Bots that play short scenes the way a player would, with the mouse and the
## keys, and measure each: how long the frames take, what is being drawn, and how
## long the game takes to answer. It writes a report and quits.
##   godot --path game res://scenes/bots.tscn -- --out=C:/some/folder
## --scenes=castle,spells plays only those: field, town, castle, palace,
## mountain, wild, spells, enemy and county.
## --size=3840x2160 sets the size of the window, which is 1920x1080 without it.
## --look=no_shadows,no_msaa changes what is drawn, to see what each part costs.
## See LOOKS. --pictures saves one of each scene.
## With Listener at the other end it also shows which functions are slow.

const LATE := 1000.0 / 60.0
## Frames slower than this, in milliseconds, are listed one by one, up to so many
## in each scene. Below 30 a second, a move no longer looks smooth.
const SLOW := 25.0
const STUTTER := 1000.0 / 30.0
const MOST_SLOW := 6
## The scenes that are a walk round one place, and which of Hundred.examples()
## it is.
const PLACES := {"field": 0, "town": 1, "wild": 3, "castle": 6, "palace": 7, "mountain": 10}
const SEED := 11

var LOOKS := {
	"no_shadows": func() -> void: _sun().shadow_enabled = false,
	"two_splits": func() -> void: _sun().directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
	"no_msaa": func() -> void: get_viewport().msaa_3d = Viewport.MSAA_DISABLED,
	"no_glow": func() -> void: _air().glow_enabled = false,
	"plain_glow": func() -> void: RenderingServer.environment_glow_set_use_bicubic_upscale(false),
	"no_reflections": func() -> void: _air().reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED,
	"no_foliage": func() -> void: _hide(func(look: GeometryInstance3D) -> bool: return look.material_override == Masonry.material("foliage")),
	"no_figures": func() -> void:
		for unit in battle.units:
			unit.figure.visible = false,
	"no_overlays": func() -> void: battle.overlays.visible = false,
	"no_hud": func() -> void: battle.hud.visible = false,
	"plain_ground": func() -> void:
		for chunk in battle.map.chunk_meshes:
			chunk.material_override = StandardMaterial3D.new(),
	"plain_walls": func() -> void: _plaster(Masonry.material("scenery")),
	"scale_77": func() -> void: _scale(0.77),
	"scale_67": func() -> void: _scale(0.67),
	"scale_50": func() -> void: _scale(0.5),
	"sharpened_77": func() -> void: _scale(0.77, Viewport.SCALING_3D_MODE_FSR),
	"sharpened_67": func() -> void: _scale(0.67, Viewport.SCALING_3D_MODE_FSR),
	# As in play, where the size follows what the graphics card can manage.
	"adapting": func() -> void: battle.add_child(Fineness.new()),
	"paced": func() -> void:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_MAILBOX)
		Pace.follow_screen(),
}

var battle: Battle
var out := "user://bots"
var wanted := PackedStringArray()
var looks := PackedStringArray()
var size := Vector2i(1920, 1080)
var pictures := false
var results: Array[Dictionary] = []
## How long the game took to answer each thing that a bot did, in milliseconds.
var answers := {}

var _view: RID
var _recording := false
var _last := 0
var _frames := PackedFloat32Array()
var _gpu := PackedFloat32Array()
var _cpu := PackedFloat32Array()
var _most := {}
## The slowest frames of this scene, the worst first, and when it began.
var _slow: Array[Dictionary] = []
var _began := 0
var _turning := 0.0


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
		elif argument.begins_with("--scenes="):
			wanted = argument.trim_prefix("--scenes=").split(",")
		elif argument.begins_with("--look="):
			looks = argument.trim_prefix("--look=").split(",")
		elif argument.begins_with("--size="):
			var sides := argument.trim_prefix("--size=").split("x")
			size = Vector2i(int(sides[0]), int(sides[1]))
		elif argument == "--pictures":
			pictures = true
	DirAccess.make_dir_recursive_absolute(out)
	# Uncapped, so that the numbers show the real headroom.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Pace.uncap()
	DisplayServer.window_set_size(size)
	_view = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_view, true)
	await _play()
	_report()
	get_tree().quit()


func _play() -> void:
	for place: String in PLACES:
		if _wants(place):
			await _walk_round(place)
	if _wants("spells"):
		await _spells()
	if _wants("enemy"):
		await _enemy()
	if _wants("county"):
		await _county()


func _wants(scene: String) -> bool:
	return wanted.is_empty() or scene in wanted


func _process(delta: float) -> void:
	if is_instance_valid(battle) and _turning != 0.0:
		battle.rig.yaw += _turning * delta
	var now := Time.get_ticks_usec()
	var doing := _doing()
	if _recording and _counts(doing):
		_note((now - _last) / 1000.0, doing)
		_frames.append((now - _last) / 1000.0)
		_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(_view))
		_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(_view) + RenderingServer.get_frame_setup_time_cpu())
		for what: String in {"draws": RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME, "objects": RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME, "triangles": RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME}:
			var kind: RenderingServer.RenderingInfo = {"draws": RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME, "objects": RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME, "triangles": RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME}[what]
			_most[what] = maxi(_most.get(what, 0), RenderingServer.get_rendering_info(kind))
	_last = now


## What is going on, to say when each slow frame was.
func _doing() -> String:
	if not is_instance_valid(battle) or battle.over:
		return "nothing"
	var moving := battle.units.any(func(unit: Unit) -> bool: return unit.moving)
	if battle.player_turn:
		return "a wizard walks" if moving else "a wizard acts" if battle.busy else "choosing"
	return "somebody walks" if moving else "the enemy's turn"


## Whether frames like this one are part of the scene, and not the bot's own work.
func _counts(_doing_what: String) -> bool:
	return true


## Remembers the slowest frames, with what went on in them. The time that scripts
## took is for the frame before, as the engine only knows it afterwards.
func _note(took: float, doing: String) -> void:
	if took <= SLOW or _slow.size() >= MOST_SLOW and took <= _slow[-1]["ms"]:
		return
	_slow.append({"ms": took, "at": (Time.get_ticks_usec() - _began) / 1000000.0, "doing": doing, "scripts": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			"physics": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, "gpu": RenderingServer.viewport_get_measured_render_time_gpu(_view)})
	_slow.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["ms"] > b["ms"])
	_slow.resize(mini(_slow.size(), MOST_SLOW))


# --- Setting out ---

func _begin(place: int) -> void:
	seed(SEED)
	Battle.next = Setup.new().rehearse()
	Battle.next.hundred = Hundred.examples()[place]
	var began := Time.get_ticks_usec()
	battle = load("res://scenes/main.tscn").instantiate()
	add_child(battle)
	while battle.busy:
		await get_tree().process_frame
	_answered("Load %s" % battle.setup.hundred.title, began)
	for look in looks:
		LOOKS[look].call()
	await _rest(1.0)


func _end() -> void:
	battle.queue_free()
	await battle.tree_exited
	battle = null
	await get_tree().process_frame


func _sun() -> DirectionalLight3D:
	return _daylight().find_children("*", "DirectionalLight3D", true, false)[0]


func _air() -> Environment:
	return _daylight().find_children("*", "WorldEnvironment", true, false)[0].environment


## The battlefield's own light. The character sheet has one too.
func _daylight() -> Node:
	return battle.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is Daylight)[0]


func _hide(which: Callable) -> void:
	for look: GeometryInstance3D in battle.find_children("*", "GeometryInstance3D", true, false):
		if which.call(look):
			look.visible = false


func _plaster(instead_of: Material) -> void:
	var plain := StandardMaterial3D.new()
	for look: GeometryInstance3D in battle.find_children("*", "GeometryInstance3D", true, false):
		if look.material_override == instead_of:
			look.material_override = plain


func _scale(share: float, how := Viewport.SCALING_3D_MODE_BILINEAR) -> void:
	get_viewport().scaling_3d_mode = how
	get_viewport().scaling_3d_scale = share


func _look(at: Vector3, yaw: float, tilt: float, distance: float) -> void:
	battle.rig.look_at_point(at)
	battle.rig.yaw = yaw
	battle.rig.tilt = tilt
	battle.rig.distance = distance


# --- What a player does ---

func _rest(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _press(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		Input.parse_input_event(event)


func _point_at(screen: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = get_viewport().get_final_transform() * screen
	event.global_position = event.position
	Input.parse_input_event(event)


func _click(screen: Vector2) -> void:
	_point_at(screen)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = get_viewport().get_final_transform() * screen
		event.global_position = event.position
		event.pressed = down
		Input.parse_input_event(event)


func _on_screen(p: Vector3) -> Vector2:
	return battle.rig.camera.unproject_position(p)


func _answered(what: String, since: int) -> void:
	var took := (Time.get_ticks_usec() - since) / 1000.0
	if what not in answers:
		answers[what] = []
	answers[what].append(took)


## Does something, and measures how long it is until `done` says that the player
## can see the result.
func _time(what: String, act: Callable, done: Callable) -> void:
	var began := Time.get_ticks_usec()
	act.call()
	await get_tree().process_frame
	await get_tree().process_frame
	while not done.call() and Time.get_ticks_usec() - began < 20000000:
		await get_tree().process_frame
	_answered(what, began)


# --- Scenes ---

## Looks at one place from afar and close to, then plays a few moves there.
func _walk_round(place: String) -> void:
	await _begin(PLACES[place])
	var heart := battle.map.heart()
	if not battle.map.buildings.is_empty():
		heart = battle.map.buildings[battle.map.main_building].place * Vector3(4, 0, 4)
	_look(heart, 0.4, 0.8, 40)
	await _measure("%s: from afar" % place, _rest.bind(2.0))
	_turning = 0.7
	_look(heart, 0.4, 0.6, 24)
	await _measure("%s: turning" % place, _rest.bind(4.0))
	_look(heart, 0.4, 0.32, 9)
	await _measure("%s: low and close" % place, _rest.bind(3.0))
	_turning = 0.0
	battle.select(battle.units[0])
	battle.rig.tilt = 0.8
	battle.rig.distance = 22
	await _rest(1.0)
	await _measure("%s: choosing a move" % place, _choose_moves)
	# Choosing where to go is the bot's own work, so it isn't measured.
	var goal := _furthest()
	await _measure("%s: walking" % place, _walk.bind(goal))
	await _end()


func _choose_moves() -> void:
	for i in 3:
		await _time("Next wizard, until their reach is drawn", _press.bind(KEY_TAB), func() -> bool: return battle.walks.at_work == 0)
		await _rest(0.5)
		var middle := _on_screen(battle.selected.global_position)
		for step in 40:
			_point_at(middle + Vector2(60 + step * 5, 0).rotated(step * 0.16))
			await get_tree().process_frame


func _furthest() -> Vector3:
	var far := battle.selected.global_position
	for id: int in battle.walks.reach.cost:
		var p := battle.nav.position_of(id)
		if p.distance_to(battle.selected.global_position) > far.distance_to(battle.selected.global_position) and battle.rig.shows(p) and not battle.nav.path_to(battle.walks.reach, p).is_empty():
			far = p
	return far


func _walk(goal: Vector3) -> void:
	await _time("Click to walk, until they set off", _click.bind(_on_screen(goal)), func() -> bool: return battle.selected.moving or not battle.busy)
	while battle.busy:
		await get_tree().process_frame


## Every spell in turn, at a farmhouse, and then all that last at once.
func _spells() -> void:
	await _begin(PLACES["field"])
	# A storm can only be raised by the sea.
	battle.setup.hundred.coastal = true
	var house := battle.map.house
	var wall: Vector3 = house * Vector3(5, 0.8, 8.1)
	var foes := battle.living(Unit.Team.FOE)
	for foe in foes:
		foe.max_hp = 10000
		foe.hp = 10000
		foe.nerve.most = 10000.0
		foe.nerve.left = 10000.0
	for i in 6:
		battle.units[i].global_position = battle.nav.ground_below(house * Vector3(1 + i * 1.6, 0.1, 16), 3.0)
	for i in 4:
		foes[i].global_position = battle.nav.ground_below(house * Vector3(1 + i * 2.0, 0.1, 11), 3.0)
	await battle.physics_settled()
	battle.watch.look()
	for unit in battle.units:
		unit.nerve.most = 10000.0
	var known := {}
	# Nobody could see to cast anything else once there is fog.
	for last: bool in [false, true]:
		for unit in battle.living(Unit.Team.WIZARDS):
			for id: String in unit.abilities:
				# Only an Augur has what they need for a spirit here.
				if id != "strike" and (id != "raise_spirit" or unit.class_id == "augur") and (unit.ability(id)["kind"] == "fog") == last:
					known[unit.ability(id)["name"]] = [unit, id]
	for spell: String in known:
		var unit: Unit = known[spell][0]
		var id: String = known[spell][1]
		unit.mp = unit.max_mp
		unit.energy = unit.max_energy
		unit.cooldowns.clear()
		for other in battle.living(Unit.Team.WIZARDS):
			other.hp = other.max_hp - 40
		battle.select(unit)
		_look(house * Vector3(5, 1, 11), 0.4, 0.7, 20)
		while battle.walks.at_work > 0:
			await get_tree().process_frame
		await _time("Choose a spell, until its range is drawn", battle.choose_ability.bind(id), func() -> bool: return battle.overlays.spell_range.mesh != null)
		var data := unit.ability(id)
		var target: Unit = null if data["kind"] in ["double", "fylgja"] or Abilities.is_at(data, Abilities.At.GROUND) else battle.units[1 if unit == battle.units[0] else 0] if data["kind"] in ["heal", "hearten"] else unit if data["kind"] == "fly" else foes[1]
		var at: Vector3 = target.global_position if target else house * Vector3(9, 0.8, 8.1) if data["kind"] == "break" else wall if data["kind"] == "blast" else house * Vector3(6, 0.1, 11)
		if data["kind"] in ["raise", "wisp"]:
			at = _ready_ground(unit, data["kind"])
		var end: Vector3 = house * Vector3(10, 0.1, 12) if Abilities.is_kind(data, "line") else Vector3.INF
		await _measure("spells: %s" % data["name"].to_lower(), _cast.bind(unit, id, at, target, end))
	await _measure("spells: all that last", _rest.bind(3.0))
	await _end()


## A place beside somebody where a spell that needs something there can be cast.
func _ready_ground(unit: Unit, kind: String) -> Vector3:
	var at := unit.global_position + unit.facing()
	if kind == "wisp":
		battle.lingering.make_swamp(at, Abilities.ALL["swamp"]["radius"])
	return at


func _cast(unit: Unit, id: String, at: Vector3, target: Unit, end: Vector3) -> void:
	if not await battle.use_ability(unit, id, at, target, end):
		print("  %s didn't cast %s: %s" % [unit.title, id, battle.hud.said()])
	await _rest(1.0)


## The enemy's turns, once they know that the squad is there.
func _enemy() -> void:
	for place: String in ["town", "palace"]:
		await _begin(PLACES[place])
		for foe in battle.living(Unit.Team.FOE):
			foe.alert = true
			battle.watch.known[battle.units[0]] = battle.units[0].global_position
		battle.watch.look()
		for turn in 2:
			await _measure("enemy: %s, turn %d" % [place, turn + 1], _pass_turn)
		await _end()


func _pass_turn() -> void:
	_press(KEY_SPACE)
	await get_tree().process_frame
	await get_tree().process_frame
	while battle.busy and not battle.over:
		await get_tree().process_frame


## The county map: pointing, choosing, reading and ending weeks.
func _county() -> void:
	seed(SEED)
	# Not among the player's own.
	Shelf.folder = "user://bots_wars"
	var realm := Realm.create(SEED)
	Realm.current = realm
	var began := Time.get_ticks_usec()
	var view: RealmView = load("res://scenes/realm.tscn").instantiate()
	add_child(view)
	# The map draws nothing while nothing changes, which would hide what a frame costs.
	OS.low_processor_usage_mode = "paced" in looks
	await get_tree().process_frame
	await get_tree().process_frame
	_answered("Open the county map", began)
	await _rest(0.5)
	await _measure("county: at rest", _rest.bind(1.5))
	await _measure("county: pointing", func() -> void:
		for i in 90:
			_point_at(Vector2(200 + i * 9, 450 + sin(i * 0.2) * 250))
			await get_tree().process_frame)
	await _measure("county: choosing hundreds", func() -> void:
		for i in 12:
			await _time("Choose a hundred", view.select.bind(i * 6), func() -> bool: return true))
	await _measure("county: a character sheet", func() -> void:
		await _time("Open a character sheet", view.show_sheet, func() -> bool: return true)
		await _rest(1.5))
	view.sheet.close()
	await _measure("county: ending weeks", func() -> void:
		for i in 6:
			realm.threats.clear()
			await _time("End the week", view.end_week, func() -> bool: return true)
			realm.questions.clear()
			while view.is_week_passing():
				await get_tree().process_frame)
	view.queue_free()
	await view.tree_exited
	Realm.current = null


# --- Measuring ---

func _measure(title: String, action: Callable) -> void:
	for i in 5:
		await get_tree().process_frame
	_frames.clear()
	_gpu.clear()
	_cpu.clear()
	_most.clear()
	_slow.clear()
	if EngineDebugger.is_active():
		EngineDebugger.send_message("bots:scene", [title])
	_last = Time.get_ticks_usec()
	_began = _last
	_recording = true
	await action.call()
	_recording = false
	if EngineDebugger.is_active():
		EngineDebugger.send_message("bots:scene", ["", _frames.size()])
	if pictures:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(title.replace(": ", "_").replace(" ", "_") + ".png"))
	if _frames.is_empty():
		# Over before a single frame was drawn.
		return
	var frames := _frames.duplicate()
	frames.sort()
	var count := frames.size()
	results.append({"scene": title, "frames": count, "fps": 1000.0 / maxf(_mean(frames), 0.001), "typical": frames[count / 2], "slow": frames[int((count - 1) * 0.99)], "worst": frames[count - 1],
			"late": Array(frames).filter(func(ms: float) -> bool: return ms > LATE).size(), "gpu": _mean(_gpu), "cpu": _mean(_cpu), "scale": get_viewport().scaling_3d_scale,
			"stutters": Array(frames).filter(func(ms: float) -> bool: return ms > STUTTER).size(), "slowest": _slow.duplicate()})
	results[-1].merge(_most)
	print("%s: %.0f fps, worst %.0f ms, %d stutters" % [title, results[-1]["fps"], results[-1]["worst"], results[-1]["stutters"]])


func _mean(of: PackedFloat32Array) -> float:
	var total := 0.0
	for each in of:
		total += each
	return total / maxi(of.size(), 1)


func _report() -> void:
	var lines := PackedStringArray(["# What the bots measured", "",
			"%s, %s, %d x %d%s" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name(), get_window().size.x, get_window().size.y, ", " + ", ".join(looks) if looks else ""], "",
			"| Scene | Frames a second | Typical ms | Slowest 1% ms | Worst ms | Late frames | Below 30 a second | Graphics card ms | Processor drawing ms | Draw calls | Objects | Triangles | 3D size |", "|---|---|---|---|---|---|---|---|---|---|---|---|---|"])
	for r in results:
		lines.append("| %s | %.0f | %.1f | %.1f | %.1f | %d of %d | %d | %.1f | %.1f | %d | %d | %d | %.2f |" % [r["scene"], r["fps"], r["typical"], r["slow"], r["worst"], r["late"], r["frames"], r["stutters"], r["gpu"], r["cpu"], r["draws"], r["objects"], r["triangles"], r["scale"]])
	lines.append_array(["", "| Answer | Times | Average ms | Longest ms |", "|---|---|---|---|"])
	for what: String in answers:
		var took := PackedFloat32Array(answers[what])
		lines.append("| %s | %d | %.0f | %.0f |" % [what, took.size(), _mean(took), Array(took).max()])
	lines.append_array(["", "| Slow frame in | ms | At, seconds | While | Scripts ms | Physics ms | Graphics card ms |", "|---|---|---|---|---|---|---|"])
	for r in results:
		for slow: Dictionary in r["slowest"]:
			lines.append("| %s | %.0f | %.1f | %s | %.0f | %.0f | %.1f |" % [r["scene"], slow["ms"], slow["at"], slow["doing"], slow["scripts"], slow["physics"], slow["gpu"]])
	var file := FileAccess.open(out.path_join("bots.md"), FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	print("\n".join(lines))
	print("Saved to " + ProjectSettings.globalize_path(out))

extends Node
## Plays a scripted battle and measures it, then writes a report and quits.
##   godot --path game res://scenes/demo.tscn -- --out=C:/some/folder
## Without --out the report goes to the game's user data folder. --quick
## shortens every scene, for checking that the demo itself works. --figures
## compares figures of different triangle counts instead of playing a battle.
## --town measures the market town instead of the field.
## --no-pictures skips the screenshots, in case saving them disturbs the timing.

const TARGET_MS := 1000.0 / 60.0

var battle: Battle
var out := "user://demo"
var quick := false
var figures := false
var pictures := true
var _picture_at := -1.0
var _began := 0
var results: Array[Dictionary] = []
var logic := {}

var _recording := false
var _last_tick := 0
var _frames := PackedFloat32Array()
var _moments := PackedFloat32Array()
var _gpu := PackedFloat32Array()
var _draw_calls := 0
var _triangles := 0
var _cpu := PackedFloat32Array()
var _orbit := 0.0
var _viewport: RID


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
		elif argument == "--quick":
			quick = true
		elif argument == "--figures":
			figures = true
		elif argument == "--town":
			Battle.in_town = true
		elif argument == "--no-pictures":
			pictures = false
	DirAccess.make_dir_recursive_absolute(out)
	seed(1)
	Battle.scripted = true
	# Uncapped, so the numbers show the real headroom.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	_viewport = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_viewport, true)
	battle = load("res://scenes/main.tscn").instantiate()
	add_child(battle)
	while battle.busy:
		await get_tree().process_frame
	logic["Work out walkable ground for the whole map"] = battle.nav.last_rebuild_ms
	await _seconds(2.0)
	if figures:
		await _compare_figures()
	else:
		await _play()
	_write_report()
	get_tree().quit()


func _process(delta: float) -> void:
	if battle and _orbit != 0.0:
		battle.rig.yaw += _orbit * delta
	var now := Time.get_ticks_usec()
	if _recording:
		_frames.append((now - _last_tick) / 1000.0)
		_moments.append((now - _began) / 1000000.0)
		_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(_viewport))
		_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(_viewport) + RenderingServer.get_frame_setup_time_cpu())
		_triangles = maxi(_triangles, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		_draw_calls = maxi(_draw_calls, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	_last_tick = now


# --- The demo ---

func _play() -> void:
	var magus := battle.units[0]
	var druid := battle.units[1]
	var house := battle.map.house

	_view(Vector3(0, 0, 7), 0.35, 0.75, 38)
	await _measure("Whole map, 16 figures", _seconds.bind(5.0))

	battle.toggle_crowd()
	_orbit = 0.5
	await _measure("Whole map, 30 animated figures, camera turning", _seconds.bind(8.0), "crowd")
	_view(Vector3(0, 0, 11), 0.2, 0.32, 12)
	await _measure("Low, close camera among 30 figures", _seconds.bind(6.0), "close")
	_orbit = 0.0

	_view(magus.global_position, 0.4, 0.8, 18)
	battle.rig.follow(magus)
	_time_logic("Find everywhere one wizard can walk", func() -> void: battle.refresh())
	await _measure("A wizard walking", _walk.bind(magus))

	await _put(magus, house * Vector3(5, 0.1, 15))
	_view(house * Vector3(5, 1, 9), 0.6, 0.6, 19)
	await _measure("One fireball breaking the house open", _fireball.bind(magus, house * Vector3(5, 0.8, 8.1)), "fireball")
	logic["Rebuild walkable ground after the fireball"] = battle.nav.last_rebuild_ms

	await _measure("Four explosions at once, close up", _barrage.bind(house * Vector3(5, 0.5, 11)), "barrage")

	await _put(druid, house * Vector3(9, 0.1, 15))
	var mound := battle.nav.ground_below(house * Vector3(9, 0.1, 19), 3.0)
	_view(mound, 0.6, 0.6, 18)
	await _measure("Raising the ground", battle.use_ability.bind(druid, "raise_earth", mound, null))
	logic["Rebuild walkable ground after raising earth"] = battle.nav.last_rebuild_ms

	var slowest := 0.0
	for foe in battle.living(Unit.Team.FOE):
		foe.start_turn()
		var began := Time.get_ticks_usec()
		await FoeAi.plan(battle, foe)
		slowest = maxf(slowest, (Time.get_ticks_usec() - began) / 1000.0)
	logic["Slowest single bandit decision, spread over frames"] = slowest
	await _measure("The bandits' whole turn", battle.end_turn)


## Crowds of animated figures at each triangle count, on the battle map.
func _compare_figures() -> void:
	for unit in battle.units:
		unit.queue_free()
	battle.units.clear()
	battle.set_process(false)
	battle.busy = true
	battle._reach_view.visible = false
	battle._ring.visible = false
	battle.hud.visible = false
	_view(Vector3(0, battle.map.ground_height(Vector3(0, 0, 10)), 10), 0.35, 0.8, 22)
	# Godot thins out distant models by default. Off here, to see the true cost.
	get_viewport().mesh_lod_threshold = 0.0
	await _crowd("No figures", "1k", 0)
	for count: int in [16, 30, 60]:
		for detail: String in Figure.DETAILS:
			await _crowd("%d figures, %s triangles" % [count, detail], detail, count)
	await _crowd("30 figures, 50k triangles, no shadows from figures", "50k", 30, false)
	get_viewport().mesh_lod_threshold = 1.0
	for detail: String in ["8k", "20k", "50k"]:
		await _crowd("30 figures, %s triangles, thinned with distance" % detail, detail, 30)
	# Shows how far heat has slowed the graphics card since the start.
	get_viewport().mesh_lod_threshold = 0.0
	await _crowd("16 figures, 1k triangles, repeated", "1k", 16)


func _crowd(title: String, detail: String, count: int, shadows := true) -> void:
	Figure.detail = detail
	var looks := Rules.CLASSES.values()
	var crowd: Array[Figure] = []
	var across := ceili(sqrt(count * 1.6))
	for i in count:
		var figure := Figure.new()
		add_child(figure)
		var look: Dictionary = looks[i % looks.size()]
		figure.setup("wizard" if i % looks.size() < 5 else "bandit", look["colour"], look["weapon"])
		if not shadows:
			figure.body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var at := Vector3((i % across - across / 2.0) * 1.5, 0, 10 + (i / across - count / across / 2.0) * 1.7)
		figure.position = Vector3(at.x, battle.map.ground_height(at), at.z)
		figure.rest(["idle", "walk", "run"][i % 3])
		crowd.append(figure)
	await _seconds(0.5)
	await _measure(title, _seconds.bind(3.0))
	for figure in crowd:
		figure.queue_free()
	await get_tree().process_frame


func _view(at: Vector3, yaw: float, tilt: float, distance: float) -> void:
	battle.rig.look_at_point(at)
	battle.rig.yaw = yaw
	battle.rig.tilt = tilt
	battle.rig.distance = distance


func _put(unit: Unit, at: Vector3) -> void:
	unit.global_position = battle.nav.ground_below(at, 3.0)
	unit.start_turn()
	await battle._physics_settled()
	battle.select(unit)


func _seconds(duration: float) -> void:
	await get_tree().create_timer(0.5 if quick else duration).timeout


func _walk(unit: Unit) -> void:
	var furthest := -1
	for id: int in battle._reach.cost:
		if furthest < 0 or battle._reach.cost[id] > battle._reach.cost[furthest]:
			furthest = id
	await battle.order_move(battle.nav.position_of(furthest))


func _fireball(unit: Unit, at: Vector3) -> void:
	await battle.use_ability(unit, "fireball", at, null)
	await _seconds(1.5)


func _barrage(at: Vector3) -> void:
	for i in 4:
		battle.fx.explosion(at + Vector3(i % 2 * 2.5, 0, i / 2 * 2.5), 3.0)
	await _seconds(2.0)


# --- Measuring ---

func _time_logic(what: String, action: Callable) -> void:
	var began := Time.get_ticks_usec()
	action.call()
	logic[what] = (Time.get_ticks_usec() - began) / 1000.0


func _measure(title: String, action: Callable, picture := "") -> void:
	# Let the camera and any loading settle before counting.
	for i in 5:
		await get_tree().process_frame
	_frames.clear()
	_gpu.clear()
	_draw_calls = 0
	_triangles = 0
	_cpu.clear()
	_last_tick = Time.get_ticks_usec()
	_began = _last_tick
	_picture_at = -1.0
	_moments.clear()
	_recording = true
	if picture and pictures:
		_photograph(picture)
	await action.call()
	_recording = false
	var worst := 0
	for i in _frames.size():
		if _frames[i] > _frames[worst]:
			worst = i
	var worst_at := _moments[worst] if _frames.size() else 0.0
	var frames := _frames.duplicate()
	frames.sort()
	var total := 0.0
	var late := 0
	for ms in frames:
		total += ms
		if ms > TARGET_MS:
			late += 1
	var gpu_total := 0.0
	for ms in _gpu:
		gpu_total += ms
	var cpu_total := 0.0
	for ms in _cpu:
		cpu_total += ms
	var count := maxi(frames.size(), 1)
	results.append({
		"scene": title,
		"frames": frames.size(),
		"average_fps": 1000.0 * count / maxf(total, 0.001),
		"slowest_1_percent_ms": frames[int((count - 1) * 0.99)] if frames.size() else 0.0,
		"worst_ms": frames[count - 1] if frames.size() else 0.0,
		"worst_at_seconds": worst_at,
		"picture_at_seconds": _picture_at,
		"frames_over_16_7_ms": late,
		"average_gpu_ms": gpu_total / count,
		"average_cpu_render_ms": cpu_total / count,
		"most_draw_calls": _draw_calls,
		"most_triangles": _triangles,
	})
	print("%s: %.0f fps" % [title, results[-1]["average_fps"]])


## Saves a picture part way through a scene. The frames spent saving it are
## left out of the measurements.
func _photograph(file: String) -> void:
	if file in ["fireball", "barrage"]:
		var before := battle.fx.get_child_count()
		while battle.fx.get_child_count() < before + 4:
			await get_tree().process_frame
		await get_tree().create_timer(0.12).timeout
	else:
		await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	_recording = false
	_picture_at = (Time.get_ticks_usec() - _began) / 1000000.0
	get_viewport().get_texture().get_image().save_png(out.path_join(file + ".png"))
	await get_tree().process_frame
	await get_tree().process_frame
	_last_tick = Time.get_ticks_usec()
	_recording = true


func _write_report() -> void:
	var machine := {
		"renderer": "%s on %s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name()],
		"graphics": RenderingServer.get_video_adapter_name(),
		"driver": " ".join(OS.get_video_adapter_driver_info()),
		"processor": OS.get_processor_name(),
		"system": "%s %s" % [OS.get_name(), OS.get_version()],
		"godot": Engine.get_version_info()["string"],
		"resolution": "%d x %d" % [get_window().size.x, get_window().size.y],
		"video_memory_mb": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
		"figure_detail": Figure.detail,
		"quick": quick,
	}
	var lines := PackedStringArray(["# Demo report", ""])
	for key: String in machine:
		lines.append("- %s: %s" % [key.replace("_", " "), machine[key]])
	lines.append_array(["", "| Scene | Average fps | Slowest 1% (ms) | Worst (ms) | Frames over 16.7 ms | GPU (ms) | CPU drawing (ms) | Draw calls | Triangles |", "|---|---|---|---|---|---|---|---|---|"])
	for r in results:
		lines.append("| %s | %.0f | %.1f | %.1f | %d of %d | %.1f | %.1f | %d | %d |" % [
			r["scene"], r["average_fps"], r["slowest_1_percent_ms"], r["worst_ms"],
			r["frames_over_16_7_ms"], r["frames"], r["average_gpu_ms"], r["average_cpu_render_ms"], r["most_draw_calls"], r["most_triangles"]])
	lines.append("")
	for r in results:
		if r["worst_ms"] > TARGET_MS:
			var picture: String = ", picture saved at %.2f s" % r["picture_at_seconds"] if r["picture_at_seconds"] >= 0.0 else ""
			lines.append("- %s: worst frame ended at %.2f s%s" % [r["scene"], r["worst_at_seconds"], picture])
	lines.append_array(["", "| Calculation | ms |", "|---|---|"])
	for what: String in logic:
		lines.append("| %s | %.1f |" % [what, logic[what]])
	var text := "\n".join(lines) + "\n"
	_save("report.md", text)
	_save("report.json", JSON.stringify({"machine": machine, "scenes": results, "calculations_ms": logic}, "  "))
	print(text)
	print("Saved to " + ProjectSettings.globalize_path(out))


func _save(file: String, text: String) -> void:
	var handle := FileAccess.open(out.path_join(file), FileAccess.WRITE)
	if handle == null:
		push_error("Can't write to " + out)
		return
	handle.store_string(text)

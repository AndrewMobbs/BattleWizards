extends SceneTree
## Listens to a running game and lists its slowest functions, and what the
## graphics card spends its time on, scene by scene.
## Start this first, and then the bots with --remote-debug:
##   godot --headless --path game --script res://scripts/tools/listener.gd -- --out=C:/some/folder
##   godot --path game --remote-debug tcp://127.0.0.1:6010 res://scenes/bots.tscn
## Being listened to slows the game's own scripts, so compare functions with
## each other here, and take the frame times from a run without it.

const PORT := 6010
const MOST := 25

var out := "user://bots"
var _names := {}
var _scene := ""
## Calls, own seconds and total seconds of each function, by scene.
var _scenes := {}
var _frames := {}
## The frame of each scene in which scripts took the longest, as it was sent.
var _worst := {}
## Frames counted, and seconds of the graphics card for each step of drawing one.
var _drawn := {}
var _steps := {}


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var server := TCPServer.new()
	server.listen(PORT, "127.0.0.1")
	while not server.is_connection_available():
		await process_frame
	var line := server.take_connection()
	var packets := PacketPeerStream.new()
	packets.input_buffer_max_size = 1 << 24
	packets.stream_peer = line
	packets.put_var(["profiler:servers", 1, [true, [512]]])
	packets.put_var(["profiler:visual", 1, [true]])
	while line.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		line.poll()
		while packets.get_available_packet_count() > 0:
			var message: Variant = packets.get_var()
			if message is Array and message.size() == 3:
				_hear(message[0], message[2])
		await process_frame
	_report()
	quit()


func _hear(what: String, data: Array) -> void:
	match what:
		"servers:function_signature":
			_names[data[1]] = data[0]
		"bots:scene":
			_scene = data[0]
			if _scene == "":
				return
			_scenes[_scene] = {}
			_frames[_scene] = 0
			_drawn[_scene] = 0
			_worst[_scene] = [0, 0.0, 0.0, 0.0, 0.0, 0.0, 0, 0]
			_steps[_scene] = {}
		"servers:profile_frame":
			if _scene:
				_frames[_scene] += 1
				_add(data, _scenes[_scene])
				if data[5] > _worst[_scene][5]:
					_worst[_scene] = data
		"visual:profile_frame":
			if _scene:
				_drawn[_scene] += 1
				_add_steps(data)
		"debug_enter":
			push_error("The game stopped: %s" % [data])


## A frame has six numbers, then the engine's own servers, then five numbers for
## each function: which it is, its calls, and its own, total and engine seconds.
## The sixth number is the seconds that scripts took.
func _add(data: Array, functions: Dictionary) -> void:
	var at := 6
	var servers: int = data[at]
	at += 1
	for i in servers:
		at += 2 + int(data[at + 1])
	var count: int = data[at] / 5
	at += 1
	for i in count:
		var sum: Array = functions.get_or_add(data[at], [0, 0.0, 0.0])
		sum[0] += data[at + 1]
		sum[1] += data[at + 2]
		sum[2] += data[at + 3]
		at += 5


## The frame's number and how many values follow: the name of each step, and when
## the processor and the graphics card came to it.
func _add_steps(data: Array) -> void:
	var steps: Dictionary = _steps[_scene]
	for i in range(2, data.size() - 3, 3):
		var took: float = data[i + 5] - data[i + 2]
		if took > 0.0 and took < 1000.0:
			steps[data[i]] = steps.get(data[i], 0.0) + took


## A row for each of the functions that took the most time of their own.
func _list(lines: PackedStringArray, functions: Dictionary, frames: int, most: int) -> void:
	var order := functions.keys()
	order.sort_custom(func(a: int, b: int) -> bool: return functions[a][1] > functions[b][1])
	for id: int in order.slice(0, most):
		var sum: Array = functions[id]
		lines.append("| %s | %.1f | %.3f | %.3f |" % [_names.get(id, id), float(sum[0]) / frames, sum[1] * 1000.0 / frames, sum[2] * 1000.0 / frames])


func _report() -> void:
	var lines := PackedStringArray(["# The slowest functions in each scene", "", "Milliseconds a frame. Own time leaves out the functions it calls."])
	for scene: String in _scenes:
		var frames: int = maxi(_frames[scene], 1)
		lines.append_array(["", "## %s (%d frames)" % [scene, frames], "", "| Function | Calls a frame | Own ms | Total ms |", "|---|---|---|---|"])
		_list(lines, _scenes[scene], frames, MOST)
		var worst := {}
		_add(_worst[scene], worst)
		lines.append_array(["", "In the frame where scripts took longest, %.0f ms:" % (_worst[scene][5] * 1000.0), "", "| Function | Calls | Own ms | Total ms |", "|---|---|---|---|"])
		_list(lines, worst, 1, 12)
		var steps: Dictionary = _steps[scene]
		var slowest := steps.keys()
		slowest.sort_custom(func(a: String, b: String) -> bool: return steps[a] > steps[b])
		lines.append_array(["", "| Step of drawing | Graphics card ms |", "|---|---|"])
		for step: String in slowest.slice(0, 16):
			lines.append("| %s | %.3f |" % [step.strip_edges(), steps[step] / maxi(_drawn[scene], 1)])
	var file := FileAccess.open(out.path_join("functions.md"), FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	print("Saved to " + ProjectSettings.globalize_path(out))

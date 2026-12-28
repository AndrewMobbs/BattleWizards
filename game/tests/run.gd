extends SceneTree
## Runs the tests, without a window:
##   godot --headless --path game --script res://tests/run.gd
## Add `--` and then any of these, to run only some:
##   code, battle, campaign  all the tests in that folder
##   spells, saving        all the tests in that file
##   fog_blocks_sight      one test, without its `test_`
##   --part=2/4            the second quarter of whatever is chosen
##   --list                only print their names
##   --record              write down new records. Only when a map is meant to change.

const FOLDERS := ["code", "campaign", "battle"]

var _errors := TestErrors.new()


func _initialize() -> void:
	OS.add_logger(_errors)
	Engine.time_scale = 10.0
	Battle.rehearsed = true
	_run()


func _run() -> void:
	var chosen := _choose(OS.get_cmdline_user_args())
	var checks := 0
	var failed := PackedStringArray()
	if _errors.count() > 0:
		failed.append("the scripts themselves")
	for each: Dictionary in chosen:
		var name: String = each["name"]
		if "--list" in OS.get_cmdline_user_args():
			print("%s/%s  %s" % [each["folder"], each["file"], name])
			continue
		var test: TestCase = each["script"].new()
		test.tree = self
		test.recording = "--record" in OS.get_cmdline_user_args()
		var before := _errors.count()
		var strays := Node.get_orphan_node_ids()
		await test.before()
		await test.call("test_" + name)
		await test.after()
		for id in Node.get_orphan_node_ids():
			if id not in strays:
				test.check(false, "%s left nothing behind, but there is a stray %s" % [name, instance_from_id(id)])
		if _errors.count() > before:
			test.check(false, "%s ran without a script error" % name)
		if test.checks == 0 and not test.recording:
			test.check(false, "%s checked something" % name)
		checks += test.checks
		if test.failures:
			failed.append(name)
		print("%s  %s" % ["FAIL" if test.failures else "ok  ", name])
	print("%d tests, %d checks, %d tests failed%s" % [chosen.size(), checks, failed.size(), ": " + ", ".join(failed) if failed else ""])
	quit(1 if failed or chosen.is_empty() else 0)


## Every test that the arguments ask for, or all of them.
func _choose(arguments: PackedStringArray) -> Array[Dictionary]:
	var wanted := Array(arguments).filter(func(argument: String) -> bool: return not argument.begins_with("--"))
	var found: Array[Dictionary] = []
	var used := {}
	for folder: String in FOLDERS:
		for path in ResourceLoader.list_directory("res://tests/" + folder):
			if not path.ends_with(".gd"):
				continue
			var script: GDScript = load("res://tests/%s/%s" % [folder, path])
			for method in script.get_script_method_list():
				var name: String = method["name"]
				if not name.begins_with("test_"):
					continue
				name = name.trim_prefix("test_")
				var file := path.get_basename()
				for by: String in [folder, file, name]:
					if by in wanted:
						used[by] = true
				if wanted.is_empty() or folder in wanted or file in wanted or name in wanted:
					found.append({"folder": folder, "file": file, "name": name, "script": script})
	for each: String in wanted:
		if each not in used:
			printerr("No test, file or folder is called %s" % each)
			return []
	for argument in arguments:
		if argument.begins_with("--part="):
			var part := argument.trim_prefix("--part=").split("/")
			var share := found
			found = []
			for i in range(int(part[0]) - 1, share.size(), int(part[1])):
				found.append(share[i])
	return found

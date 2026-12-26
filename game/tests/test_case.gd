class_name TestCase
extends RefCounted
## The base of every file of tests. Each method whose name begins with `test_`
## is one test. The runner makes a new object for each, so nothing is left over
## from the last.

var tree: SceneTree
## Whether to write down what records say, and not compare it. See Record.
var recording := false
var checks := 0
var failures := 0


## Called before each test.
func before() -> void:
	pass


## Called after each test.
func after() -> void:
	pass


func check(condition: bool, what: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("  failed: " + what)


## Compares something that must never change with what was written down when it
## was first made. `why` says who would notice if it did.
func check_record(record: String, now: Dictionary, why: String) -> void:
	var path := "res://tests/records/%s.json" % record
	if recording:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify(now, "\t") + "\n")
		return
	var earlier: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not earlier is Dictionary:
		check(false, "there is a record at %s" % path)
		return
	# Numbers are read back as floats, so both have to be.
	var same: Dictionary = JSON.parse_string(JSON.stringify(now))
	for what: String in earlier:
		check(same.get(what) == earlier[what], "%s has changed. %s\n    was %s\n    is  %s" % [what, why, earlier[what], same.get(what)])
	for what: String in same:
		check(what in earlier, "%s isn't on record. Run the test again with --record" % what)

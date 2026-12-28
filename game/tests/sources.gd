class_name Sources
extends RefCounted
## The text of every script of the game, for tests that are about the code.

const SCRIPTS := "res://scripts"


## By path, from the folder of scripts.
static func read() -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	_read(SCRIPTS, found)
	return found


static func _read(folder: String, into: Dictionary[String, String]) -> void:
	for name in ResourceLoader.list_directory(folder):
		if name.ends_with("/"):
			_read(folder.path_join(name.trim_suffix("/")), into)
		elif name.ends_with(".gd"):
			var path := folder.path_join(name)
			into[path.trim_prefix(SCRIPTS + "/")] = FileAccess.get_file_as_string(path)

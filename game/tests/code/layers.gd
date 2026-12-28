extends TestCase
## Which folder of scripts may use which. This is what keeps the campaign, the
## maps and the rules usable without a battle.

## Everything that a folder may use besides itself. Figures, effects and maps
## make up the visible world together, and may use each other.
const MAY_USE := {
	"rules": [],
	"figures": ["rules", "effects", "maps"],
	"effects": ["rules", "figures", "maps"],
	"maps": ["rules", "figures", "effects"],
	"campaign": ["rules", "figures", "effects", "maps"],
	"battle": ["rules", "figures", "effects", "maps", "campaign"],
	"interface": ["rules", "figures", "effects", "maps", "campaign", "battle"],
	"tools": ["rules", "figures", "effects", "maps", "campaign", "battle", "interface"],
}
## What breaks this today, as "script > class". Take lines out, and never add any.
const EXCEPTIONS := [
	"battle/battle.gd > Hud",
	"battle/unit.gd > Chart",
	"battle/view/overlays.gd > Chart",
]
const SCRIPTS := "res://scripts"


func test_folders_use_only_what_they_may() -> void:
	var sources := {}
	_read(SCRIPTS, sources)
	var home := {}
	var named := RegEx.create_from_string("(?m)^class_name (\\w+)")
	for path: String in sources:
		var found := named.search(sources[path])
		if found:
			home[found.get_string(1)] = path.get_slice("/", 0)
	check(home.size() > 100, "the scripts can be found")
	var word := RegEx.create_from_string("\\b[A-Z]\\w+")
	var met := {}
	for path: String in sources:
		var folder: String = path.get_slice("/", 0)
		check(folder in MAY_USE, "%s is in a folder that has a place in the order" % path)
		var seen := {}
		for found in word.search_all(_code_of(sources[path])):
			seen[found.get_string()] = true
		for name: String in seen:
			if name not in home or home[name] == folder or home[name] in MAY_USE.get(folder, []):
				continue
			var link := "%s > %s" % [path, name]
			met[link] = true
			check(link in EXCEPTIONS, "%s uses %s, which is in %s. Pass in what it needs, or move that somewhere lower" % [path, name, home[name]])
	for link: String in EXCEPTIONS:
		check(link in met, "%s is no longer so, and can come off the list" % link)


## The text of every script in a folder and those inside it, by its path.
func _read(folder: String, into: Dictionary) -> void:
	for name in ResourceLoader.list_directory(folder):
		if name.ends_with("/"):
			_read(folder.path_join(name.trim_suffix("/")), into)
		elif name.ends_with(".gd"):
			var path := folder.path_join(name)
			into[path.trim_prefix(SCRIPTS + "/")] = FileAccess.get_file_as_string(path)


## Without what is only said in comments and between quotes.
func _code_of(text: String) -> String:
	text = RegEx.create_from_string("\"(?:\\\\.|[^\"\\\\])*\"").sub(text, "", true)
	return RegEx.create_from_string("#.*").sub(text, "", true)

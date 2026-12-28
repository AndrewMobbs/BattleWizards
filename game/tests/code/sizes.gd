extends TestCase
## Keeps scripts and functions to a size that can be read at one sitting. What is
## too large today has a limit of its own, which may be lowered and never raised:
## when one of those is in the way, move something out of it.

const LINES := 600
const FUNCTION_LINES := 50
## Longer than this is hard to read, and hard to merge.
const WIDTH := 200
## How many lines are wider than that. Rows of tables don't count.
const WIDE_LINES := 93
const LARGE_SCRIPTS := {
	"battle/battle.gd": 704,
	"campaign/realm.gd": 1300,
	"effects/bolts.gd": 936,
	"effects/effects.gd": 844,
	"figures/figure.gd": 732,
	"interface/character_sheet.gd": 765,
	"maps/battle_map.gd": 793,
	"maps/buildings/building.gd": 805,
	"maps/market_town.gd": 638,
	"maps/outland_map.gd": 689,
	"maps/palace_map.gd": 629,
	"rules/rules.gd": 649,
}
## "script, function": lines.
const LONG_FUNCTIONS := {
	"battle/foe_ai.gd, _choose": 54,
	"battle/nav_field.gd, flood": 69,
	"battle/unit.gd, setup": 73,
	"battle/view/daylight.gd, _init": 55,
	"campaign/annals.gd, _words": 60,
	"campaign/chosen_plans.gd, plan": 54,
	"campaign/realm.gd, finish_battle": 92,
	"effects/bolts.gd, _falcon": 51,
	"figures/figure.gd, setup": 51,
	"interface/hud.gd, _ready": 80,
	"maps/buildings/building.gd, _draw_framed": 74,
	"maps/buildings/croft.gd, _draw_wall": 59,
	"maps/buildings/croft.gd, _draw_heavy_roof": 76,
	"maps/buildings/gatehouse.gd, build": 57,
	"maps/castle_map.gd, _plan_buildings": 53,
	"maps/palace_map.gd, _plan_buildings": 67,
	"maps/tackle.gd, hull": 58,
	"maps/town_map.gd, _plan_buildings": 72,
	"tools/demo.gd, _measure": 53,
}


func test_nothing_grows_too_large() -> void:
	var sources := Sources.read()
	var wide := 0
	for path: String in sources:
		var lines: PackedStringArray = sources[path].split("\n")
		_limit(path, lines.size(), LARGE_SCRIPTS, LINES)
		var named := ""
		var began := 0
		var last := 0
		for i in lines.size():
			var line := lines[i]
			if line.length() > WIDTH and not line.strip_edges().begins_with("\"") and not line.begins_with("const "):
				wide += 1
			if line.begins_with("func ") or line.begins_with("static func "):
				if named:
					_limit("%s, %s" % [path, named], last - began + 1, LONG_FUNCTIONS, FUNCTION_LINES)
				named = line.trim_prefix("static ").trim_prefix("func ").get_slice("(", 0)
				began = i
			if line.begins_with("\t"):
				last = i
			elif line and named and not line.begins_with("func ") and not line.begins_with("static func ") and not line.begins_with("#"):
				_limit("%s, %s" % [path, named], last - began + 1, LONG_FUNCTIONS, FUNCTION_LINES)
				named = ""
		if named:
			_limit("%s, %s" % [path, named], last - began + 1, LONG_FUNCTIONS, FUNCTION_LINES)
	check(wide <= WIDE_LINES, "%d lines are wider than %d, and there may be %d" % [wide, WIDTH, WIDE_LINES])
	for name: String in LARGE_SCRIPTS:
		check(name in sources, "%s is still there" % name)


func _limit(what: String, lines: int, exceptions: Dictionary, usual: int) -> void:
	var most: int = exceptions.get(what, usual)
	check(lines <= most, "%s has %d lines, and may have %d" % [what, lines, most])

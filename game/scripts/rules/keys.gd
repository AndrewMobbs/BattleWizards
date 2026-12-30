class_name Keys
extends RefCounted
## Every key that does something, once for each screen that answers to it. The
## help in a battle is made from what these rows say, so it can't be out of date.
##
## The "keys" are any of those that will do, "shift" is for one that needs Shift as
## well, and "does" is how the help puts it. It writes the first of the keys, unless
## the row says how it is "shown". Whatever has no "does" goes without saying, and
## whatever has no "keys" is done with the mouse. A row for "debug" is only there in
## DebugMode.

const BATTLE := {
	"click": {"shown": "Left click", "does": "select, move or cast"},
	"choose": {"keys": [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9], "shown": "1-9", "does": "abilities"},
	"reserve": {"keys": [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9], "shift": true, "shown": "Shift+1-9", "does": "reserve"},
	"sprint": {"keys": [KEY_SHIFT], "does": "sprint on or off"},
	"next": {"keys": [KEY_TAB], "does": "next wizard"},
	"freshest": {"keys": [KEY_TAB], "shift": true, "does": "most movement left"},
	"end_turn": {"keys": [KEY_SPACE], "does": "end turn"},
	"cancel": {"keys": [KEY_ESCAPE], "does": "cancel"},
	"pan_up": {"keys": [KEY_W, KEY_UP], "shown": "WASD", "does": "pan", "new_line": true},
	"pan_left": {"keys": [KEY_A, KEY_LEFT]},
	"pan_down": {"keys": [KEY_S, KEY_DOWN]},
	"pan_right": {"keys": [KEY_D, KEY_RIGHT]},
	"turn_left": {"keys": [KEY_Q], "shown": "Q/E or right-drag", "does": "rotate and tilt"},
	"turn_right": {"keys": [KEY_E]},
	"zoom": {"shown": "Wheel", "does": "zoom"},
	"floor_down": {"keys": [KEY_BRACKETLEFT], "shown": "[ and ]", "does": "hide or show floors"},
	"floor_up": {"keys": [KEY_BRACKETRIGHT]},
	"crowd": {"keys": [KEY_P], "does": "crowd test", "debug": true},
	"travel": {"keys": [KEY_M], "does": "go to the next hundred", "debug": true},
	"restart": {"keys": [KEY_R], "does": "restart", "debug": true},
	"sheet": {"keys": [KEY_C], "does": "character sheet"},
	"help": {"keys": [KEY_H], "does": "hide this"},
	"leave": {"keys": [KEY_ENTER, KEY_KP_ENTER]},
}
const COUNTY_MAP := {
	"sheet": {"keys": [KEY_C]},
	"county": {"keys": [KEY_T]},
	"events": {"keys": [KEY_E]},
	"menu": {"keys": [KEY_ESCAPE]},
	"end_week": {"keys": [KEY_SPACE]},
	"save": {"keys": [KEY_F5]},
	"load": {"keys": [KEY_F9]},
}
## The pages about a wizard and about a county. The key that opened one closes it.
const CHARACTER_SHEET := {
	"close": {"keys": [KEY_C, KEY_ESCAPE]},
	"back": {"keys": [KEY_UP]},
	"on": {"keys": [KEY_DOWN, KEY_TAB]},
}
const COUNTY_SHEET := {
	"close": {"keys": [KEY_T, KEY_ESCAPE]},
	"back": {"keys": [KEY_UP]},
	"on": {"keys": [KEY_DOWN, KEY_TAB]},
}
## The book that a war begins with.
const HISTORY := {
	"close": {"keys": [KEY_ESCAPE]},
	"back": {"keys": [KEY_LEFT, KEY_UP]},
	"on": {"keys": [KEY_RIGHT, KEY_DOWN, KEY_SPACE]},
}
## The table where a new war's wizards are dealt.
const DEALING := {
	"go_on": {"keys": [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]},
}
const SAVED_GAMES := {
	"close": {"keys": [KEY_ESCAPE]},
	"back": {"keys": [KEY_UP]},
	"on": {"keys": [KEY_DOWN]},
	"load": {"keys": [KEY_ENTER, KEY_KP_ENTER]},
}
const SCREENS := {"battle": BATTLE, "county map": COUNTY_MAP, "character sheet": CHARACTER_SHEET, "county sheet": COUNTY_SHEET, "history": HISTORY, "dealing": DEALING, "saved games": SAVED_GAMES}
const SHAPE := {"keys?": TYPE_ARRAY, "shift?": TYPE_BOOL, "shown?": TYPE_STRING, "does?": TYPE_STRING, "new_line?": TYPE_BOOL, "debug?": TYPE_BOOL}
## Keys whose own names are longer than people need.
const SHORT := {KEY_ESCAPE: "Esc"}


## Which of a screen's rows this key press asks for, or nothing. Holding a key
## down asks only once. One that is held with Shift does what it does without,
## unless there is a row for both.
static func pressed(event: InputEvent, screen: Dictionary) -> String:
	var press := event as InputEventKey
	if press == null or not press.pressed or press.echo:
		return ""
	var plain := ""
	for id: String in screen:
		if press.keycode in screen[id].get("keys", []) and _is_there(screen[id]):
			if not screen[id].get("shift", false):
				plain = id
			elif press.shift_pressed:
				return id
	return plain


static func _is_there(row: Dictionary) -> bool:
	return DebugMode.on or not row.get("debug", false)


## Whether any key of this row is down now.
static func held(row: Dictionary) -> bool:
	return row["keys"].any(func(key: Key) -> bool: return Input.is_key_pressed(key))


## How the help writes a row.
static func written(row: Dictionary) -> String:
	if "shown" in row:
		return row["shown"]
	var key: Key = row["keys"][0]
	var words: String = SHORT.get(key, OS.get_keycode_string(key))
	return "Shift+" + words if row.get("shift", false) else words


## All that a screen's rows say, for the top of it.
static func help(screen: Dictionary) -> String:
	var text := ""
	for row: Dictionary in screen.values():
		if "does" in row and _is_there(row):
			if text:
				text += "\n" if row.get("new_line", false) else "    "
			text += "%s: %s" % [written(row), row["does"]]
	return text

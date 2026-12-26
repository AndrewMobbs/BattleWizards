class_name Hud
extends CanvasLayer
## On-screen text and buttons, built in code while the layout is still changing.

signal ability_pressed(id: String)
signal end_turn_pressed
signal task_pressed(index: int)
signal sprint_toggled

const HELP := "Left click: select, move or cast    1-9: abilities    Shift: sprint on or off    Tab: next wizard    Shift+Tab: most movement left    Space: end turn    Esc: cancel" \
	+ "\nWASD: pan    Q/E or right-drag: rotate and tilt    Wheel: zoom    [ and ]: hide or show floors    P: crowd test    M: go to the next hundred    R: restart    C: character sheet    H: hide this"

const SPACE := 14.0

var _turn := Label.new()
var _stats := Label.new()
var _message := Label.new()
var _unit := Label.new()
var _tooltip := Label.new()
var _banner := Label.new()
var _report := Label.new()
var _help := Label.new()
## Whether the list of keys was put away, in battles outside a campaign.
static var _keys_hidden := false
var _end := Button.new()
## The gold around it, once nobody has much left to do.
var _rim := ColorRect.new()
var _sprint := Button.new()
var _buttons := HBoxContainer.new()
var _top: PanelContainer
var _bar: PanelContainer
var _outcome: PanelContainer
var _gauges := {
	"Health": Gauge.new("Health", Color("a8362a")),
	"Movement": Gauge.new("Movement", Color("4d7fa8")),
	"Energy": Gauge.new("Energy", Color("c98f2e")),
	"Nerve": Gauge.new("Nerve", Color("7f8f4e")),
}
var _loading := PanelContainer.new()
var _sheet := CharacterSheet.new()


func _ready() -> void:
	var root := Control.new()
	root.theme = Trim.leather()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", 0)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Trim.capitals(_turn, 25)
	_help.text = HELP
	_help.visible = not (Realm.current.keys_hidden if Realm.current else _keys_hidden)
	_help.add_theme_font_size_override("font_size", 15)
	_help.add_theme_color_override("font_color", Trim.DIM)
	top.add_child(_turn)
	top.add_child(_help)
	_top = _panel(root, top, Control.PRESET_TOP_LEFT)

	_stats.add_theme_font_size_override("font_size", 14)
	_stats.add_theme_color_override("font_color", Trim.DIM)
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_panel(root, _stats, Control.PRESET_TOP_RIGHT)

	_scrap(root, _message, 20)

	var about := HBoxContainer.new()
	about.add_theme_constant_override("separation", 22)
	about.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Trim.capitals(_unit, 27)
	about.add_child(_unit)
	for gauge: Gauge in _gauges.values():
		about.add_child(gauge)
	_buttons.add_theme_constant_override("separation", 7)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	column.add_child(about)
	column.add_child(_buttons)
	_bar = _panel(root, column, Control.PRESET_BOTTOM_LEFT)
	_bar.visible = false
	_bar.mouse_filter = Control.MOUSE_FILTER_STOP

	_end.text = "End turn"
	_end.focus_mode = Control.FOCUS_NONE
	_end.custom_minimum_size = Vector2(158, 56)
	_end.add_theme_font_override("font", Chart.capitals)
	_end.add_theme_font_size_override("font_size", 25)
	root.add_child(_end)
	_end.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	var gilt := ShaderMaterial.new()
	gilt.shader = preload("res://shaders/gilt_rim.gdshader")
	_rim.material = gilt
	_rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rim.visible = false
	_rim.resized.connect(func() -> void: gilt.set_shader_parameter("size", _rim.size))
	_end.add_child(_rim)
	_rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -4)
	_end.pressed.connect(func() -> void: end_turn_pressed.emit())

	var ending := VBoxContainer.new()
	Trim.capitals(_banner, 52, Chart.RED)
	_report.add_theme_font_size_override("font_size", 23)
	for label: Label in [_banner, _report]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ending.add_child(label)
	_outcome = _panel(root, ending, Control.PRESET_CENTER)
	_outcome.theme = Trim.parchment()
	_outcome.visible = false

	_scrap(root, _tooltip, 17)

	_loading.theme = root.theme
	var cover := Trim.panel()
	cover.scooped = false
	cover.corner = 0.0
	cover.shadow = 0.0
	_loading.add_theme_stylebox_override("panel", cover)
	_loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading.visible = false
	add_child(_loading)
	_sheet.visible = false
	add_child(_sheet)
	var text := Label.new()
	Trim.capitals(text, 40)
	text.text = "Preparing the battle"
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading.add_child(text)


func _panel(root: Control, inside: Control, preset: Control.LayoutPreset) -> PanelContainer:
	var panel := PanelContainer.new()
	# Clicks go through to the battlefield.
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(inside)
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, int(SPACE))
	if preset in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT]:
		panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	if preset in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT]:
		panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	if preset == Control.PRESET_CENTER:
		panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	return panel


## A few words on parchment, which is only there when it has something to say.
func _scrap(root: Control, label: Label, size: int) -> void:
	label.add_theme_stylebox_override("normal", Trim.scrap())
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Chart.INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.visible = false
	root.add_child(label)


func set_loading(on: bool) -> void:
	_loading.visible = on


## `squad_done` lights up the button, as nobody has much left to do.
func set_turn(text: String, player_can_act: bool, squad_done := false) -> void:
	_turn.text = text
	_top.reset_size()
	_end.disabled = not player_can_act
	_light_up(_end, player_can_act and squad_done)
	_rim.visible = player_can_act and squad_done


## Gold with dark letters, or as buttons usually are.
func _light_up(button: Button, on: bool) -> void:
	if on == button.has_theme_stylebox_override("normal"):
		return
	for state: String in ["normal", "hover", "pressed"]:
		if on:
			button.add_theme_stylebox_override(state, Trim.gold(Color("e0b04a") if state == "normal" else Color("f2c868")))
		else:
			button.remove_theme_stylebox_override(state)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		if on:
			button.add_theme_color_override(state, Color("1f1a12"))
		else:
			button.remove_theme_color_override(state)


func set_stats(text: String) -> void:
	_stats.text = text


func say(text: String) -> void:
	_message.text = text
	_message.visible = text != ""
	_message.reset_size()
	_message.position = Vector2(roundf((_message.get_viewport_rect().size.x - _message.size.x) / 2), 122)


func set_banner(text: String, details := "") -> void:
	_banner.text = text
	_report.text = details
	_report.visible = details != ""
	_outcome.visible = text != ""
	_outcome.reset_size()


func set_tooltip(text: String, at := Vector2.ZERO) -> void:
	_tooltip.text = text
	_tooltip.visible = text != ""
	_tooltip.reset_size()
	var room := _tooltip.get_viewport_rect().size - _tooltip.size
	_tooltip.position = (at + Vector2(22, 14)).clamp(Vector2.ZERO, room.max(Vector2.ZERO))


## Opens the character sheet to look at. Nobody changes clothes in a battle.
func show_sheet(wizard: Wizard) -> void:
	_sheet.open([wizard] as Array[Wizard], wizard)


## Shows or hides the list of keys, and leaves it that way for later battles.
func toggle_help() -> void:
	_help.visible = not _help.visible
	if Realm.current:
		Realm.current.keys_hidden = not _help.visible
	else:
		_keys_hidden = not _help.visible
	_top.reset_size()


func show_unit(unit: Unit, active_ability: String, sprinting: bool, tasks: Array[Dictionary]) -> void:
	for child in _buttons.get_children():
		_buttons.remove_child(child)
		child.queue_free()
	_bar.visible = unit != null
	if unit == null:
		return
	_unit.text = unit.title
	if unit.wizard and Fallen.weeks_of_rest(unit) > 0:
		_unit.text += ", needs %s of rest" % weeks(Fallen.weeks_of_rest(unit))
	_gauges["Health"].show_amount(unit.hp, unit.max_hp, "%d/%d" % [unit.hp, unit.max_hp])
	_gauges["Movement"].show_amount(unit.mp, unit.max_mp, "%.1f" % unit.mp)
	_gauges["Energy"].show_amount(unit.energy, unit.max_energy, "%.1f" % unit.energy)
	_gauges["Nerve"].show_amount(unit.nerve, unit.max_nerve, "%d/%d" % [roundi(unit.nerve), roundi(unit.max_nerve)])
	_sprint = _button("", "Sprint", "on" if sprinting else "off", sprinting)
	_sprint.pressed.connect(func() -> void: sprint_toggled.emit())
	for i in unit.abilities.size():
		var id: String = unit.abilities[i]
		var ability := unit.ability(id)
		var reason := unit.why_not(id)
		var cost := "%d move" % ability["mp"]
		if ability["energy"] > 0:
			cost += ", %s energy" % String.num(ability["energy"], 1).trim_suffix(".0")
		var button := _button(str(i + 1), ability["name"], reason.trim_suffix(" points") if reason else cost, id == active_ability, reason != "")
		button.pressed.connect(func() -> void: ability_pressed.emit(id))
	for i in tasks.size():
		var task := tasks[i]
		var cost := "%d move" % task["cost"] if task["cost"] > 0 else ""
		var button := _button(str(unit.abilities.size() + i + 1), task["name"], task["reason"] if task["reason"] else cost, false, task["reason"] != "", Color("5c6338"))
		button.pressed.connect(func() -> void: task_pressed.emit(i))
	_bar.reset_size()
	_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, int(SPACE))


## Its key and its name, above what it costs or why it can't be used. The one
## in use is gold. Things to do nearby have a `dye` of their own.
func _button(key: String, title: String, below: String, active: bool, disabled := false, dye := Color.TRANSPARENT) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = disabled
	if active:
		for state: String in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, Trim.gold(Color("d3a344") if state == "normal" else Color("e6bb5e")))
	elif dye.a > 0.0:
		button.add_theme_stylebox_override("normal", Trim.button(dye, Trim.GILT))
		button.add_theme_stylebox_override("hover", Trim.button(dye.lightened(0.15), Trim.GILT.lightened(0.2)))
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", -2)
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_line := Label.new()
	name_line.text = "%s  %s" % [key, title] if key else title
	var cost_line := Label.new()
	cost_line.text = below
	var ink := Color("2a1a0c") if active and not disabled else Color("8f8069") if disabled else Color("f3e6c6")
	Trim.capitals(name_line, 21, ink)
	cost_line.add_theme_font_size_override("font_size", 15)
	cost_line.add_theme_color_override("font_color", ink if active or disabled else Trim.DIM.lightened(0.15))
	for line: Label in [name_line, cost_line]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lines.add_child(line)
	button.add_child(lines)
	_buttons.add_child(button)
	lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.custom_minimum_size = (lines.get_combined_minimum_size() + Vector2(24, 10)).max(Vector2(96, 54))
	return button


static func weeks(count: int) -> String:
	return "%d %s" % [count, "week" if count == 1 else "weeks"]

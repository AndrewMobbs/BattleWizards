class_name Hud
extends CanvasLayer
## On-screen text and buttons, built in code while the layout is still changing.

signal ability_pressed(id: String)
signal end_turn_pressed
signal task_pressed(index: int)
signal sprint_toggled

const HELP := "Left click: select, move or cast    1-9: abilities    Shift: sprint on or off    Tab: next wizard    Shift+Tab: most movement left    Space: end turn    Esc: cancel" \
	+ "\nWASD: pan    Q/E or right-drag: rotate and tilt    Wheel: zoom    [ and ]: hide or show floors    P: crowd test    M: go to the next hundred    R: restart    C: character sheet    H: hide this"

var _turn := Label.new()
var _stats := Label.new()
var _message := Label.new()
var _unit := Label.new()
var _tooltip := Label.new()
var _banner := Label.new()
var _report := Label.new()
var _help := Label.new()
var _end := Button.new()
var _sprint := Button.new()
var _buttons := HBoxContainer.new()
var _loading := ColorRect.new()
var _sheet := CharacterSheet.new()


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_place(root, _turn, Control.PRESET_TOP_LEFT, Vector2(20, 14), 24)
	_place(root, _stats, Control.PRESET_TOP_RIGHT, Vector2(-20, 14), 15)
	_place(root, _message, Control.PRESET_CENTER_TOP, Vector2(0, 14), 20)
	_place(root, _help, Control.PRESET_TOP_LEFT, Vector2(20, 52), 13)
	_place(root, _banner, Control.PRESET_CENTER, Vector2.ZERO, 56)
	_place(root, _report, Control.PRESET_CENTER, Vector2(0, 90), 24)
	_place(root, _tooltip, Control.PRESET_TOP_LEFT, Vector2.ZERO, 16)
	_help.text = HELP
	_help.modulate.a = 0.8

	var bar := VBoxContainer.new()
	bar.add_child(_unit)
	bar.add_child(_buttons)
	root.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 20)
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_style(_unit, 20)
	_buttons.add_theme_constant_override("separation", 8)

	_end.text = "End turn"
	_end.focus_mode = Control.FOCUS_NONE
	_end.custom_minimum_size = Vector2(150, 48)
	root.add_child(_end)
	_end.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	_end.pressed.connect(func() -> void: end_turn_pressed.emit())

	_loading.color = Color("1b1d22")
	_loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading.visible = false
	add_child(_loading)
	_sheet.visible = false
	add_child(_sheet)
	var text := Label.new()
	_style(text, 28)
	text.text = "Preparing the battle"
	_loading.add_child(text)
	text.set_anchors_and_offsets_preset(Control.PRESET_CENTER)


func set_loading(on: bool) -> void:
	_loading.visible = on


func _style(label: Label, size: int) -> void:
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _place(root: Control, label: Label, preset: Control.LayoutPreset, offset: Vector2, size: int) -> void:
	_style(label, size)
	root.add_child(label)
	label.set_anchors_and_offsets_preset(preset)
	label.position += offset
	if preset == Control.PRESET_TOP_RIGHT:
		label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	elif preset != Control.PRESET_TOP_LEFT:
		label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## `squad_done` lights up the button, as nobody has much left to do.
func set_turn(text: String, player_can_act: bool, squad_done := false) -> void:
	_turn.text = text
	_end.disabled = not player_can_act
	_light_up(_end, player_can_act and squad_done)


## Gold with dark letters, or as buttons usually are.
func _light_up(button: Button, on: bool) -> void:
	if on == button.has_theme_stylebox_override("normal"):
		return
	for state: String in ["normal", "hover", "pressed"]:
		if on:
			var gold := StyleBoxFlat.new()
			gold.bg_color = Color("e0b04a") if state == "normal" else Color("f2c868")
			gold.set_corner_radius_all(3)
			button.add_theme_stylebox_override(state, gold)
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


func set_banner(text: String, details := "") -> void:
	_banner.text = text
	_report.text = details


func set_tooltip(text: String, at := Vector2.ZERO) -> void:
	_tooltip.text = text
	_tooltip.position = at + Vector2(22, 14)


## Opens the character sheet to look at. Nobody changes clothes in a battle.
func show_sheet(wizard: Wizard) -> void:
	_sheet.open([wizard] as Array[Wizard], wizard)


func toggle_help() -> void:
	_help.visible = not _help.visible


func show_unit(unit: Unit, active_ability: String, sprinting: bool, tasks: Array[Dictionary]) -> void:
	for child in _buttons.get_children():
		child.queue_free()
	if unit == null:
		_unit.text = ""
		return
	_unit.text = "%s    Health %d/%d    Movement %.1f    Energy %.1f    Nerve %d/%d" % [unit.title, unit.hp, unit.max_hp, unit.mp, unit.energy, roundi(unit.nerve), roundi(unit.max_nerve)]
	if unit.wizard and Fallen.weeks_of_rest(unit) > 0:
		_unit.text += "    Needs %s of rest" % weeks(Fallen.weeks_of_rest(unit))
	_sprint = _button("Sprint: %s" % ("on" if sprinting else "off"), sprinting)
	_sprint.pressed.connect(func() -> void: sprint_toggled.emit())
	for i in unit.abilities.size():
		var id: String = unit.abilities[i]
		var ability := unit.ability(id)
		var reason := unit.why_not(id)
		var cost := "%d move" % ability["mp"]
		if ability["energy"] > 0:
			cost += ", %s energy" % String.num(ability["energy"], 1).trim_suffix(".0")
		var button := _button("%d  %s\n%s" % [i + 1, ability["name"], reason if reason else cost], id == active_ability)
		button.disabled = reason != ""
		button.pressed.connect(func() -> void: ability_pressed.emit(id))
	for i in tasks.size():
		var task := tasks[i]
		var cost := "%d move" % task["cost"] if task["cost"] > 0 else ""
		var button := _button("%d  %s\n%s" % [unit.abilities.size() + i + 1, task["name"], task["reason"] if task["reason"] else cost], true)
		button.disabled = task["reason"] != ""
		button.pressed.connect(func() -> void: task_pressed.emit(i))


func _button(text: String, active: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(130, 52)
	if active:
		button.modulate = Color(1.0, 0.85, 0.45)
	_buttons.add_child(button)
	return button


static func weeks(count: int) -> String:
	return "%d %s" % [count, "week" if count == 1 else "weeks"]

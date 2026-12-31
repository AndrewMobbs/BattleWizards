class_name Hud
extends CanvasLayer
## On-screen text and buttons, built in code while the layout is still changing.

signal ability_pressed(id: String)
signal reserve_pressed(id: String)
signal end_turn_pressed
signal task_pressed(index: int)
signal sprint_toggled
signal leave_pressed

const SPACE := 14.0
## The width of the small button that reserves an ability.
const PIN := 22.0

var _turn := Label.new()
## Only there in debug mode.
var _stats: Label
var _message := Label.new()
var _unit := Label.new()
var _tooltip := Label.new()
var _banner := Label.new()
var _report := Label.new()
var _way_out := Trim.choice("", leave_pressed.emit)
var _help := Label.new()
## Whether the list of keys was put away, in battles outside a campaign.
static var _keys_hidden := false
var _end := Button.new()
## The gold around it, once nobody has much left to do.
var _rim: GiltRim
var _buttons := HBoxContainer.new()
## How many of them have been filled in so far this time.
var _used := 0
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
var sheet := CharacterSheet.new()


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
	_help.text = Keys.help(Keys.BATTLE)
	_help.visible = not (Realm.current.keys_hidden if Realm.current else _keys_hidden)
	_help.add_theme_font_size_override("font_size", 15)
	_help.add_theme_color_override("font_color", Trim.DIM)
	top.add_child(_turn)
	top.add_child(_help)
	_top = _panel(root, top, Control.PRESET_TOP_LEFT)

	if DebugMode.on:
		_show_stats(root)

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
	_end.add_theme_font_override("font", Fonts.capitals)
	_end.add_theme_font_size_override("font_size", 25)
	root.add_child(_end)
	_end.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	_rim = Trim.rim(_end)
	_end.pressed.connect(func() -> void: end_turn_pressed.emit())

	var ending := VBoxContainer.new()
	Trim.capitals(_banner, 52, Chart.RED)
	_report.add_theme_font_size_override("font_size", 23)
	for label: Label in [_banner, _report]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ending.add_child(label)
	_way_out.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ending.add_child(_way_out)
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
	sheet.visible = false
	add_child(sheet)
	var text := Label.new()
	Trim.capitals(text, 40)
	text.text = "Preparing the battle"
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading.add_child(text)


## How well the game runs, for testing.
func _show_stats(root: Control) -> void:
	_stats = Label.new()
	_stats.add_theme_font_size_override("font_size", 14)
	_stats.add_theme_color_override("font_color", Trim.DIM)
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_panel(root, _stats, Control.PRESET_TOP_RIGHT)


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
	Trim.light_up(_end, player_can_act and squad_done)
	_rim.visible = player_can_act and squad_done


func set_stats(text: String) -> void:
	if _stats:
		_stats.text = text


func say(text: String) -> void:
	_message.text = text
	_message.visible = text != ""
	_message.reset_size()
	_message.position = Vector2(roundf((_message.get_viewport_rect().size.x - _message.size.x) / 2), 122)


## `way_out` is what the button for leaving says. Without it there is none.
func set_banner(text: String, details := "", way_out := "") -> void:
	_banner.text = text
	_report.text = details
	_report.visible = details != ""
	_way_out.text = way_out
	_way_out.visible = way_out != ""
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
	sheet.open([wizard] as Array[Wizard], wizard)


## The last thing that the player was told.
func said() -> String:
	return _message.text


## Shows or hides the list of keys, and leaves it that way for later battles.
func toggle_help() -> void:
	_help.visible = not _help.visible
	if Realm.current:
		Realm.current.remember_keys(not _help.visible)
	else:
		_keys_hidden = not _help.visible
	_top.reset_size()


func show_unit(unit: Unit, active_ability: String, sprinting: bool, tasks: Array[Dictionary]) -> void:
	_bar.visible = unit != null
	if unit == null:
		return
	_used = 0
	_unit.text = unit.title
	if unit.wizard and Fallen.weeks_of_rest(unit) > 0:
		_unit.text += ", needs %s of rest" % Words.count(Fallen.weeks_of_rest(unit), "week")
	var kept := unit.reserve()
	_gauges["Health"].show_amount(unit.hp, unit.max_hp, "%d/%d" % [unit.hp, unit.max_hp])
	_gauges["Movement"].show_amount(unit.mp, unit.max_mp, _amount(unit.mp, kept.x), kept.x)
	_gauges["Energy"].show_amount(unit.energy, unit.max_energy, _amount(unit.energy, kept.y), kept.y)
	_gauges["Nerve"].show_amount(unit.nerve.left, unit.nerve.most, "%d/%d" % [roundi(unit.nerve.left), roundi(unit.nerve.most)])
	var sprint := _button("", "Sprint", "on" if sprinting else "off", sprinting)
	_on_press(sprint, func() -> void: sprint_toggled.emit())
	for i in unit.abilities.size():
		var id: String = unit.abilities[i]
		var ability := unit.ability(id)
		var reason := unit.why_not(id)
		var cost := "%d move" % ability["mp"]
		if ability["energy"] > 0:
			cost += ", %s energy" % String.num(ability["energy"], 1).trim_suffix(".0")
		var button := _button(str(i + 1), ability["name"], reason.trim_suffix(" points") if reason else cost, id == active_ability, reason != "")
		_on_press(button, func() -> void: ability_pressed.emit(id))
		_offer_reserve(button, id, id == unit.reserved, reason == "")
	for i in tasks.size():
		var task := tasks[i]
		var cost := "%d move" % task["cost"] if task["cost"] > 0 else ""
		var button := _button(str(unit.abilities.size() + i + 1), task["name"], task["reason"] if task["reason"] else cost, false, task["reason"] != "", Color("5c6338"))
		_on_press(button, func() -> void: task_pressed.emit(i))
	while _buttons.get_child_count() > _used:
		_take_out(_buttons.get_child(_used))
	_bar.reset_size()
	_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, int(SPACE))
	if _bar.position.x + _bar.size.x > _end.position.x:
		# Somebody with much to do needs the whole width, and the last of it must not be
		# under the button that ends the turn.
		_bar.position.y = _end.position.y - _bar.size.y - SPACE / 2


## How much there is, and how much of that is being saved.
static func _amount(of: float, kept: float) -> String:
	return "%.1f" % of if kept == 0.0 else "%.1f, %s kept" % [of, String.num(kept, 1).trim_suffix(".0")]


## Puts a pin in the corner of an ability's button, which saves enough movement
## and energy for it. It isn't there if the ability can't be used.
func _offer_reserve(button: Button, id: String, on: bool, possible: bool) -> void:
	var pin: Button = button.get_node_or_null("Reserve")
	if pin == null:
		pin = Button.new()
		pin.name = "Reserve"
		pin.focus_mode = Control.FOCUS_NONE
		pin.draw.connect(_draw_pin.bind(pin))
		button.add_child(pin)
		pin.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		pin.offset_left = -PIN - 4.0
		pin.offset_right = -4.0
		pin.offset_top = 4.0
		pin.offset_bottom = PIN + 4.0
		# The name is in the middle, so it needs as much room on both sides.
		var name_line: Label = button.get_node("Lines").get_child(0)
		button.custom_minimum_size.x = maxf(button.custom_minimum_size.x, name_line.get_combined_minimum_size().x + 2.0 * (PIN + 7.0))
	pin.set_meta("on", on)
	pin.queue_redraw()
	pin.tooltip_text = "Reserved. Press to walk as far as you like again" if on else "Reserve: walk only as far as leaves enough movement and energy for this"
	pin.visible = possible
	Trim.light_up(pin, on)
	_on_press(pin, func() -> void: reserve_pressed.emit(id))


## A drawing pin, leaning over until it is pushed in.
static func _draw_pin(pin: Button) -> void:
	var on: bool = pin.get_meta("on")
	var ink := Color("2a1a0c") if on else Trim.PALE
	pin.draw_set_transform(pin.size / 2, 0.0 if on else PI / 4, Vector2.ONE * PIN / 22.0)
	pin.draw_rect(Rect2(-4.0, -7.5, 8.0, 2.2), ink)
	pin.draw_colored_polygon(PackedVector2Array([Vector2(-2.6, -5.5), Vector2(2.6, -5.5), Vector2(3.0, -1.0), Vector2(5.4, 1.6), Vector2(-5.4, 1.6), Vector2(-3.0, -1.0)]), ink)
	pin.draw_line(Vector2(0, 1.5), Vector2(0, 7.5), ink, 1.6, true)


func _on_press(button: Button, act: Callable) -> void:
	for link in button.pressed.get_connections():
		button.pressed.disconnect(link["callable"])
	button.pressed.connect(act)


func _take_out(button: Node) -> void:
	_buttons.remove_child(button)
	button.queue_free()


## The next button along. The one already there is kept if it looks right, as
## most do when somebody moves or casts a spell.
func _button(key: String, title: String, below: String, active: bool, disabled := false, dye := Color.TRANSPARENT) -> Button:
	var look := [key, title, below, active, disabled, dye]
	_used += 1
	if _buttons.get_child_count() >= _used:
		var there: Button = _buttons.get_child(_used - 1)
		if there.get_meta("look") == look:
			return there
		_take_out(there)
	var button := _make_button(key, title, below, active, disabled, dye)
	button.set_meta("look", look)
	_buttons.move_child(button, _used - 1)
	return button


## Its key and its name, above what it costs or why it can't be used. The one
## in use is gold. Things to do nearby have a `dye` of their own.
func _make_button(key: String, title: String, below: String, active: bool, disabled: bool, dye: Color) -> Button:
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
	lines.name = "Lines"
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

class_name EventsPage
extends PanelContainer
## The reports that have reached the college, the latest first.

signal closed
## Someone wants to see where a report comes from.
signal pointed_at(hundred: int)
## Someone wants to see the page about a wizard.
signal asked_about(wizard: Wizard)

const PAGE := Vector2(720, 640)

var _list := VBoxContainer.new()


func _ready() -> void:
	theme = Trim.parchment()
	theme.default_font_size = 19
	custom_minimum_size = PAGE
	visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var title := Label.new()
	title.text = "Events"
	title.add_theme_font_override("font", Chart.capitals)
	title.add_theme_font_size_override("font_size", 34)
	column.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	column.add_child(scroll)
	column.add_child(_button("Close", close))


func open(realm: Realm) -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var week := -1
	for i in range(realm.events.size() - 1, -1, -1):
		var event := realm.events[i]
		if event["week"] != week:
			week = event["week"]
			var heading := _line("This week" if week == realm.week else "Last week" if week == realm.week - 1 else "Week %d" % week, Chart.capitals, 23)
			heading.add_theme_color_override("font_color", Chart.RED)
		_line("%s:" % event["source"], Chart.italic, 18)
		_line(event["text"], Chart.roman, 19)
		if event["at"] >= 0:
			_link("Show on the map", pointed_at.emit.bind(event["at"]))
		if event["about"] == "risen":
			for wizard in realm.wizards:
				if wizard.title == event["subject"]:
					_link("Turn to their page", asked_about.emit.bind(wizard))
		_list.add_child(HSeparator.new())
	if realm.events.is_empty():
		_line("Nobody has heard anything worth repeating.", Chart.italic, 19)
	realm.unread = 0
	visible = true


func close() -> void:
	visible = false
	closed.emit()


func _line(text: String, font: Font, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	_list.add_child(label)
	return label


## A button under a report that closes this page and goes elsewhere.
func _link(text: String, act: Callable) -> void:
	var button := _button(text, func() -> void:
		close()
		act.call())
	button.size_flags_horizontal = SIZE_SHRINK_BEGIN
	button.add_theme_font_size_override("font_size", 16)
	_list.add_child(button)


func _button(text: String, act: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = FOCUS_NONE
	button.pressed.connect(act)
	return button

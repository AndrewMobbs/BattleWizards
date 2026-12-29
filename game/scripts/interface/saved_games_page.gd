class_name SavedGamesPage
extends Control
## The dialog for loading a game: a ledger of every war with its saved games on the
## left, and on the right how the land stood in the one that is chosen.

signal closed
## Someone wants to play this one.
signal chosen(entry: Shelf.Entry)

const COVER := Vector2(1320, 800)
const LEAVES := Rect2(20, 20, 1280, 760)
const FOLD := 660.0
const MAP := Rect2(728, 170, 508, 318)

var _book := Control.new()
var _list := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _title := Label.new()
var _about := Label.new()
var _land := Control.new()
var _load := Trim.choice("Load this game", _choose)
var _delete := Trim.choice("Delete it", _ask_to_delete)
var _entry: Shelf.Entry
## The war of each entry, and every entry in the order of the list.
var _wars := {}
var _entries: Array[Shelf.Entry] = []
var _buttons := {}
var _is_sure := false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Trim.parchment()
	theme.default_font_size = 19
	visible = false
	Atlas.survey()
	var night := ColorRect.new()
	night.color = Color(0.05, 0.03, 0.02, 0.72)
	night.set_anchors_preset(PRESET_FULL_RECT)
	add_child(night)
	_book.draw.connect(func() -> void: Trim.book(_book, Rect2(Vector2.ZERO, COVER), LEAVES, FOLD))
	add_child(_book)
	_book.set_anchors_preset(PRESET_CENTER)
	_book.offset_left = -COVER.x / 2
	_book.offset_top = -COVER.y / 2
	_book.offset_right = COVER.x / 2
	_book.offset_bottom = COVER.y / 2
	var heading := Label.new()
	heading.text = "Saved games"
	Trim.capitals(heading, 40, Chart.INK)
	_put(heading, Rect2(64, 44, 540, 50))
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 5)
	_scroll.add_child(_list)
	_put(_scroll, Rect2(64, 104, 560, 640))
	for label: Label in [_title, _about]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Trim.capitals(_title, 30, Chart.RED)
	_title.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_put(_title, Rect2(702, 52, 560, 84))
	_land.draw.connect(_draw_land)
	_put(_land, Rect2(Vector2.ZERO, COVER))
	_land.mouse_filter = MOUSE_FILTER_IGNORE
	_put(_about, Rect2(702, 530, 560, 140))
	Trim.light_up(_load, true)
	_put(_load, Rect2(702, 694, 260, 46))
	_put(_delete, Rect2(974, 694, 140, 46))
	_put(Trim.choice("Close", close), Rect2(1126, 694, 136, 46))


func open() -> void:
	_entry = null
	visible = true
	_fill()


func close() -> void:
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	match Keys.pressed(event, Keys.SAVED_GAMES):
		"close":
			close()
		"load":
			_choose()
		"back":
			_step(-1)
		"on":
			_step(1)


func _step(by: int) -> void:
	if _entries:
		_turn_to(_entries[clampi(_entries.find(_entry) + by, 0, _entries.size() - 1)])
		_scroll.ensure_control_visible(_buttons[_entry])


## Reads what there is, and turns to the game that was saved last.
func _fill() -> void:
	Trim.clear(_list)
	_wars.clear()
	_entries.clear()
	_buttons.clear()
	var wars := Shelf.wars()
	for series in wars:
		var name := Label.new()
		name.text = series.title
		name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		Trim.capitals(name, 24, Chart.RED)
		_list.add_child(name)
		for entry in series.entries:
			_wars[entry] = series.title
			_entries.append(entry)
			_buttons[entry] = _row(entry)
			_list.add_child(_buttons[entry])
		_list.add_child(HSeparator.new())
	if _entries.is_empty():
		var nothing := Label.new()
		nothing.text = "No wars have been written down yet."
		nothing.add_theme_font_override("font", Fonts.italic)
		_list.add_child(nothing)
	var newest := Shelf.newest(wars)
	_turn_to(newest if newest else _entries[0] if _entries else null)


func _row(entry: Shelf.Entry) -> Button:
	var words := entry.title()
	if entry.kind != Shelf.Kind.WEEK and entry.trouble == "":
		words += ", week %d" % entry.week
	var row := Trim.choice(words, _turn_to.bind(entry))
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click and click.double_click and click.button_index == MOUSE_BUTTON_LEFT:
			_turn_to(entry)
			_choose())
	var when := Label.new()
	when.text = _when(entry.saved)
	when.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	when.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	when.add_theme_font_override("font", Fonts.italic)
	when.add_theme_font_size_override("font_size", 17)
	row.add_child(when)
	when.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	when.offset_right = -14
	return row


## The day and time on the player's own clock.
static func _when(seconds: int) -> String:
	const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	var at := Time.get_datetime_dict_from_unix_time(seconds + int(Time.get_time_zone_from_system()["bias"]) * 60)
	return "%d %s, %02d:%02d" % [at["day"], MONTHS[at["month"] - 1], at["hour"], at["minute"]]


func _turn_to(entry: Shelf.Entry) -> void:
	_entry = entry
	_is_sure = false
	for each: Shelf.Entry in _buttons:
		Trim.light_up(_buttons[each], each == entry)
	_title.text = "%s\n%s" % [_wars[entry], entry.title()] if entry else ""
	_about.text = _describe(entry) if entry else ""
	_load.disabled = entry == null or entry.trouble != ""
	_delete.disabled = entry == null
	_delete.text = "Delete it"
	_land.queue_redraw()


static func _describe(entry: Shelf.Entry) -> String:
	if entry.trouble:
		return entry.trouble
	var about := entry.about
	var held := func(side: Faction.Side) -> int: return about["holders"].count(side)
	var lines := PackedStringArray(["Week %d. %s, %d riches" % [about["week"], Words.count(about["wizards"], "wizard"), about["riches"]],
			"The college holds %s, the Foe %d and the witchfinders %d" % [Words.count(held.call(Faction.PLAYER), "hundred"), held.call(Faction.FOE), held.call(Faction.WITCHFINDERS)]])
	if about["won"]:
		lines.append("The war was won")
	elif about["ending"]:
		lines.append("The war was lost")
	return "\n".join(lines)


func _choose() -> void:
	if _entry == null or _entry.trouble:
		return
	visible = false
	chosen.emit(_entry)


## The first press asks, and the second does it.
func _ask_to_delete() -> void:
	if not _is_sure:
		_is_sure = true
		_delete.text = "Really?"
		return
	Shelf.delete(_entry)
	_fill()


# --- Drawing ---

## Who held each hundred, in the colours of the county map.
func _draw_land() -> void:
	if _entry == null or _entry.trouble:
		return
	var chart := Chart.new(_land)
	chart.strapwork(MAP, Color("8a6f9c").lerp(Chart.PAPER, 0.25), false)
	_land.draw_rect(MAP, CountyMap.SEA)
	var zoom := minf(MAP.size.x / Atlas.SIZE.x, MAP.size.y / Atlas.SIZE.y)
	_land.draw_set_transform(MAP.get_center() - Atlas.SIZE * zoom / 2.0, 0.0, Vector2.ONE * zoom)
	_land.draw_colored_polygon(Atlas.coast, Chart.PAPER)
	for i in Atlas.cells.size():
		_land.draw_colored_polygon(Atlas.cells[i], Color(Faction.SIDES[_entry.about["holders"][i]]["wash"]))
		_land.draw_polyline(Chart.closed(Atlas.cells[i]), Color(Chart.INK, 0.35), 1.6, true)
	_land.draw_polyline(Chart.closed(Atlas.coast), Chart.INK, 3.0, true)
	_land.draw_set_transform(Vector2.ZERO)


func _put(part: Control, at: Rect2) -> void:
	_book.add_child(part)
	part.position = at.position
	part.size = at.size

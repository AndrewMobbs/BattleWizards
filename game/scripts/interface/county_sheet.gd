class_name CountySheet
extends Control
## The college's gazetteer: the same kind of book as the register of wizards, open
## at a page about one county. It has a map of it, what is told of it, how it is
## ruled and what its people think, each of its hundreds, and what has happened
## there since the war began. Whoever rules it can also govern it from here.

signal closed
## Someone wants to see a hundred on the county map.
signal pointed_at(hundred: int)
## Someone means to give up a county, and should be asked whether they are sure.
signal given_up(county: int)

const COVER := Vector2(1560, 868)
const NAMES_WIDE := 262.0
const LEAVES := Rect2(NAMES_WIDE + 14, 18, 1268, 832)
const FOLD := 922.0
const MAP := Rect2(342, 156, 524, 284)
## How much of the country around it is shown.
const AROUND := 26.0
const BORDER := 26.0

const LANDS := {"coast": "Sea-lochs and islands", "moor": "Moorland", "waste": "Cold fells", "mountain": "Mountains", "lowland": "Rich lowland", "forest": "Deep forest"}

var realm: Realm
var county := 0
## The hundred that is marked on its map.
var _hundred := 0
var _book := Control.new()
var _names := VBoxContainer.new()
var _painting := Control.new()
## Made when the book is first opened, because it takes a moment to print.
var _map: CountyMap
var _title := Label.new()
var _about := Label.new()
var _state := VBoxContainer.new()
var _places := VBoxContainer.new()
var _places_scroll := ScrollContainer.new()
var _past := VBoxContainer.new()
var _past_scroll := ScrollContainer.new()
## The entry about each hundred in the list.
var _entries := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Trim.parchment()
	theme.default_font_size = 18
	visible = false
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
	var list := ScrollContainer.new()
	list.theme = Trim.leather()
	_put(list, Rect2(22, 24, NAMES_WIDE - 18, COVER.y - 48))
	_fill(list, _names, 5)
	_put(_painting, Rect2(Vector2.ZERO, COVER))
	_painting.mouse_filter = MOUSE_FILTER_IGNORE
	_painting.draw.connect(_draw_frame)
	_put(_title, Rect2(394, 36, 500, 54))
	Trim.capitals(_title, 48, Chart.INK)
	_put(_about, Rect2(396, 88, 500, 26))
	var standing := ScrollContainer.new()
	_put(standing, Rect2(312, 484, 584, 350))
	_fill(standing, _state, 6)
	_put(Trim.choice("Close", close), Rect2(1412, 40, 92, 32))
	_put(_heading("The hundreds"), Rect2(956, 40, 440, 34))
	_put(_places_scroll, Rect2(956, 80, 552, 410))
	_fill(_places_scroll, _places, 4)
	_put(_heading("What has happened here"), Rect2(956, 528, 548, 34))
	_put(_past_scroll, Rect2(956, 566, 552, 268))
	_fill(_past_scroll, _past, 3)


## Opens the book at the county that a hundred is in.
func open(in_realm: Realm, at: int) -> void:
	realm = in_realm
	visible = true
	_hundred = at
	county = Atlas.county_of(at)
	if _map == null:
		_map = CountyMap.new()
		_map.view = _view_of(county)
		_map.clip_contents = true
		_put(_map, MAP)
		_map.chosen.connect(_turn_to)
	_map.realm = realm
	refresh()
	_show_hundred.call_deferred()


func close() -> void:
	visible = false
	closed.emit()


## Turns to a hundred, and to its county if that is another.
func _turn_to(at: int) -> void:
	_hundred = at
	if Atlas.county_of(at) != county:
		county = Atlas.county_of(at)
		_past_scroll.scroll_vertical = 0
	refresh()
	_show_hundred.call_deferred()


func _show_hundred() -> void:
	# The entries have to be laid out before their places are known.
	await get_tree().process_frame
	if visible and _hundred in _entries:
		_places_scroll.scroll_vertical = int(_entries[_hundred].position.y)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		match Keys.pressed(event, Keys.COUNTY_SHEET):
			"close":
				close()
			"back":
				_turn_to(Atlas.castle_of(posmod(county - 1, Atlas.COUNTIES.size())))
			"on":
				_turn_to(Atlas.castle_of(posmod(county + 1, Atlas.COUNTIES.size())))


func refresh() -> void:
	var where: Dictionary = Atlas.COUNTIES[county]
	_title.text = where["name"]
	_about.text = "%s. People %d of 5, worth %d riches a week" % [LANDS[where["land"]], where["people"], where["people"] * Realm.TAX]
	_map.view = _view_of(county)
	_map.selected = _hundred
	_map.queue_redraw()
	_painting.queue_redraw()
	_list_names()
	_tell_state()
	_tell_places()
	_tell_past()


# --- What is written ---

## Who rules a county, in a few words.
static func rule_of(in_realm: Realm, which: int) -> String:
	var ruler := in_realm.counties[which].ruler
	return "%s: %s" % [Atlas.COUNTIES[which]["name"], "ruled by %s" % Faction.cause_of(ruler) if ruler != Faction.NOBODY else "independent" if in_realm.held_by(Faction.NOBODY, which) == Atlas.HUNDREDS else "contested"]


## Who holds a hundred, in a few words.
static func hold_of(in_realm: Realm, at: int) -> String:
	var holder := in_realm.holder(at)
	if holder == Faction.NOBODY:
		var free := "Independent castle" if Atlas.is_castle(at) else "Independent"
		if in_realm.creature_at(at):
			return free if in_realm.hundreds[at].intruder < 0 else "In the hands of monsters"
		if Order.is_lawless(in_realm, at):
			return free + ", but in the hands of bandits"
		return "%s, guarded by %s" % [free, Beings.force(holder, in_realm.hundreds[at].homeland()).trim_prefix("of ")]
	return "Held by %s%s" % [Faction.cause_of(holder), ", with the castle" if Atlas.is_castle(at) else ""]


func _tell_state() -> void:
	Trim.clear(_state)
	var state := realm.counties[county]
	_line(_state, Gazetteer.of_county(county), Fonts.italic, 19)
	_state.add_child(_heading("How it stands"))
	_line(_state, _capital(rule_of(realm, county).get_slice(": ", 1)))
	_line(_state, Allegiance.describe(Allegiance.of_county(realm, county)))
	if Allegiance.mood(realm, county):
		_line(_state, Allegiance.mood(realm, county))
	if realm.counties[county].ruler == Faction.PLAYER and Dominion.describe(realm):
		_line(_state, Dominion.describe(realm))
	for side: Faction.Side in state.hatred:
		_line(_state, "They hate %s for their dead: %d%% less likely to fall to them" % [Faction.cause_of(side), roundi(state.hatred[side] * Attacks.HATRED * 100.0)])
	if state.corruption >= 10.0:
		_line(_state, "%s: corruption %d%%" % [Realm.stage(state.corruption), roundi(state.corruption)])
	if state.guard:
		_line(_state, "Garrison level %d of 3" % state.guard)
	_offer_government()


func _tell_places() -> void:
	Trim.clear(_places)
	_entries.clear()
	for at: int in Atlas.hundreds_of(county):
		var name := Trim.choice(Atlas.name_of(at), func() -> void:
			close()
			pointed_at.emit(at))
		name.tooltip_text = "Show on the county map"
		name.size_flags_horizontal = SIZE_SHRINK_BEGIN
		name.add_theme_font_override("font", Fonts.capitals)
		name.add_theme_font_size_override("font_size", 20)
		Trim.light_up(name, at == _hundred)
		_places.add_child(name)
		_entries[at] = name
		var hundred := realm.hundreds[at]
		var has_law := realm.creature_at(at) == "" or realm.holder(at) != Faction.NOBODY
		_line(_places, "%s. %s" % [hold_of(realm, at), Order.describe(hundred) if has_law else Monsters.describe(realm, at)])
		_line(_places, Allegiance.describe(hundred.support))
		_line(_places, Gazetteer.of_hundred(at), Fonts.italic)
		for told: String in [Waters.describe(at), Roads.describe(at)]:
			if told:
				_line(_places, told)
		_places.add_child(HSeparator.new())


func _tell_past() -> void:
	Trim.clear(_past)
	for week in Annals.of_county(realm, county):
		var when := _line(_past, "This week" if week["week"] == realm.week else "Week %d" % week["week"], Fonts.capitals, 19)
		when.add_theme_color_override("font_color", Chart.RED)
		for told: String in week["told"]:
			_line(_past, told)
	if _past.get_child_count() == 0:
		_line(_past, "The war hasn't come here yet.", Fonts.italic, 19)


func _offer_government() -> void:
	if realm.counties[county].ruler != Faction.PLAYER or realm.ending:
		return
	var gift := _button("Send gifts to win them over: %d riches" % realm.gift_cost(county), func() -> void:
		realm.give_gift(county)
		refresh())
	gift.disabled = realm.riches < realm.gift_cost(county) or realm.consent(county) >= 100.0
	if realm.counties[county].guard < 3:
		var guard := _button("Strengthen the garrison: %d riches" % realm.guard_cost(county), func() -> void:
			realm.add_guard(county)
			refresh())
		guard.disabled = realm.riches < realm.guard_cost(county)
	if county != Atlas.county_of(realm.home):
		_button("Give up ruling %s" % Atlas.COUNTIES[county]["name"], func() -> void:
			close()
			given_up.emit(county))


# --- Pieces of the page ---

## The counties, each with the colour of whoever rules it.
func _list_names() -> void:
	Trim.clear(_names)
	var title := Label.new()
	title.text = "Counties"
	Trim.capitals(title, 22)
	_names.add_child(title)
	for i in Atlas.COUNTIES.size():
		var button := Trim.choice(Atlas.COUNTIES[i]["name"], _turn_to.bind(Atlas.castle_of(i)))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		Trim.light_up(button, i == county)
		button.draw.connect(func() -> void:
			var ruler := realm.counties[i].ruler
			var at := Vector2(button.size.x - 20, button.size.y / 2.0)
			button.draw_circle(at, 8.0, Chart.PAPER if ruler == Faction.NOBODY else Color(Faction.SIDES[ruler]["wash"], 1.0), true, -1.0, true)
			button.draw_arc(at, 8.0, 0, TAU, 24, Chart.INK, 1.4, true))
		button.tooltip_text = rule_of(realm, i)
		_names.add_child(button)


## The county and a little of what is round it, in the shape of the frame.
static func _view_of(which: int) -> Rect2:
	var box := Rect2(Atlas.middles[Atlas.castle_of(which)], Vector2.ZERO)
	for at: int in Atlas.hundreds_of(which):
		for corner in Atlas.cells[at]:
			box = box.expand(corner)
	box = box.grow(AROUND)
	var shape := MAP.size.x / MAP.size.y
	var whole := Vector2(maxf(box.size.x, box.size.y * shape), maxf(box.size.y, box.size.x / shape))
	# Not so far that the border of the whole map shows.
	var room := CountyMap.ROOM.grow(-BORDER)
	return Rect2((box.get_center() - whole / 2.0).clamp(room.position, room.end - whole), whole)


func _draw_frame() -> void:
	if realm == null:
		return
	var chart := Chart.new(_painting)
	var dye: Color = CountyMap.EDGES[county]
	chart.initial(Rect2(312, 38, 74, 74), Atlas.COUNTIES[county]["name"][0], dye.darkened(0.3))
	chart.strapwork(MAP, dye.lerp(Chart.PAPER, 0.25), false)
	# Between the hundreds and what has happened, which scroll by themselves.
	chart.divide(Vector2(1230, 510), 274.0)


func _put(part: Control, at: Rect2) -> void:
	_book.add_child(part)
	part.position = at.position
	part.size = at.size


## A list that can be scrolled up and down.
static func _fill(scroll: ScrollContainer, list: VBoxContainer, between: int) -> void:
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", between)
	scroll.add_child(list)


static func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	Trim.capitals(label, 25, Chart.RED)
	return label


static func _line(into: Container, text: String, font: Font = null, font_size := 18) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if font:
		label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	into.add_child(label)
	label.text = text
	return label


func _button(text: String, act: Callable) -> Button:
	var button := Trim.choice(text, act)
	_state.add_child(button)
	return button


static func _capital(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)

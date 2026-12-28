class_name CharacterSheet
extends Control
## The college's register: a leather book, open at a page about one wizard. It
## says who they are, what they are good at, what they have learned and what
## they carry. Belongings can be changed when it's opened from the county map,
## and only read when it's opened in a battle.

signal closed

const COVER := Vector2(1560, 868)
## How much of the cover is for the names, at the left. In a battle there is only
## one wizard to read about, and the book is that much narrower.
const NAMES_WIDE := 262.0
const LEAVES := Rect2(NAMES_WIDE + 14, 18, 1268, 832)
const FOLD := 922.0
const PORTRAIT := Rect2(436, 204, 330, 334)

## What is laid out below the portrait: what the college owns, what merchants
## sell, or what its craftsmen can help to make.
enum Counter { STORES, SHOP, WORKSHOP }

var realm: Realm
var wizards: Array[Wizard] = []
var who: Wizard
var _book := Control.new()
var _roster := ScrollContainer.new()
var _names := VBoxContainer.new()
var _vignette := Vignette.new()
## What is painted on the page about the wizard, and changes with them.
var _painting := Control.new()
var _title := Label.new()
var _about := Label.new()
var _story := Label.new()
var _slots := {}
var _attributes_title := Label.new()
var _attributes := VBoxContainer.new()
var _vitals := Control.new()
var _spells := VBoxContainer.new()
var _talents_title := _heading("Talents")
var _talents := VBoxContainer.new()
var _store := HFlowContainer.new()
var _store_title := Label.new()
var _shop := Button.new()
var _workshop := Button.new()
var _item_name := Label.new()
var _item := Label.new()
var _counter := Counter.STORES
var _studio := SubViewport.new()
var _stand := Node3D.new()
var _shown := ""

static var _cover := Trim.panel()
static var _leaves := Trim.page()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Trim.parchment()
	theme.default_font_size = 19
	var night := ColorRect.new()
	night.color = Color(0.05, 0.03, 0.02, 0.72)
	night.set_anchors_preset(PRESET_FULL_RECT)
	add_child(night)
	_book.draw.connect(_draw_book)
	add_child(_book)
	_build_names()
	_build_person()
	_build_store()
	_build_learning()
	Trim.capitals(_attributes_title, 25, Chart.RED)
	_lay_book(false)


## In the middle of the screen, with the part for the names or without it.
func _lay_book(alone: bool) -> void:
	_roster.visible = not alone
	_book.set_anchors_preset(PRESET_CENTER)
	_book.offset_left = -COVER.x / 2 - (NAMES_WIDE / 2 if alone else 0.0)
	_book.offset_top = -COVER.y / 2
	_book.offset_right = _book.offset_left + COVER.x
	_book.offset_bottom = COVER.y / 2
	_book.queue_redraw()


func _build_names() -> void:
	_roster.theme = Trim.leather()
	_roster.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_put(_roster, Rect2(22, 24, NAMES_WIDE - 18, COVER.y - 48))
	_names.size_flags_horizontal = SIZE_EXPAND_FILL
	_names.add_theme_constant_override("separation", 3)
	_roster.add_child(_names)


func _build_person() -> void:
	_put(_painting, Rect2(Vector2.ZERO, COVER))
	_painting.mouse_filter = MOUSE_FILTER_IGNORE
	_painting.draw.connect(_draw_person)
	_put(_title, Rect2(394, 40, 410, 54))
	Trim.capitals(_title, 48, Chart.INK)
	_put(_about, Rect2(396, 92, 410, 26))
	_put(_story, Rect2(312, 119, 500, 46))
	_story.add_theme_font_override("font", Chart.italic)
	_story.add_theme_font_size_override("font_size", 17)
	_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_build_portrait()
	var i := 0
	for slot: String in Items.SLOTS:
		var square := ItemSlot.new("", slot, Items.SLOTS[slot])
		_put(square, Rect2(316 if i % 2 == 0 else 824, 200 + (i / 2) * 93, ItemSlot.SIDE, ItemSlot.SIDE))
		square.pressed.connect(_take_off.bind(slot))
		square.hovered.connect(_describe_item)
		square.received.connect(_put_on.bind(slot))
		_slots[slot] = square
		i += 1


func _build_store() -> void:
	_put(_store_title, Rect2(312, 624, 330, 32))
	Trim.capitals(_store_title, 25, Chart.RED)
	_put(_workshop, Rect2(636, 622, 122, 32))
	_put(_shop, Rect2(766, 622, 122, 32))
	_workshop.pressed.connect(_turn_to.bind(Counter.WORKSHOP))
	_shop.pressed.connect(_turn_to.bind(Counter.SHOP))
	for button: Button in [_workshop, _shop]:
		button.focus_mode = FOCUS_NONE
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_put(scroll, Rect2(312, 662, 580, 164))
	_store.size_flags_horizontal = SIZE_EXPAND_FILL
	_store.add_theme_constant_override("h_separation", 8)
	_store.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_store)


func _build_learning() -> void:
	_put(_attributes_title, Rect2(956, 40, 430, 34))
	_put(_attributes, Rect2(956, 78, 548, 162))
	_attributes.add_theme_constant_override("separation", 0)
	_put(_vitals, Rect2(956, 250, 548, 78))
	_vitals.draw.connect(_draw_vitals)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_put(scroll, Rect2(956, 344, 550, 300))
	scroll.add_child(column)
	_spells.add_theme_constant_override("separation", 2)
	for part: Control in [_heading("Attacks and spells"), _spells, _talents_title, _talents]:
		column.add_child(part)
	var note := PanelContainer.new()
	note.add_theme_stylebox_override("panel", Trim.scrap())
	note.clip_contents = true
	_put(note, Rect2(956, 656, 548, 172))
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	note.add_child(words)
	for label: Label in [_item_name, _item]:
		words.add_child(label)
	Trim.capitals(_item_name, 22, Chart.RED)
	_item.add_theme_font_size_override("font_size", 18)
	_item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_item.size_flags_vertical = SIZE_EXPAND_FILL
	_item.clip_text = true
	_put(Trim.choice("Close", _close), Rect2(1412, 40, 92, 32))


## Opens the page about one of a list of wizards. Without a realm nothing can be
## changed.
func open(list: Array[Wizard], about: Wizard, in_realm: Realm = null) -> void:
	realm = in_realm
	wizards = []
	for group in _groups_among(list):
		wizards.append_array(group["wizards"])
	who = about
	_lay_book(wizards.size() < 2)
	_counter = Counter.STORES
	visible = true
	refresh()


## Lays out one of the counters, or the stores again if it was there already.
func _turn_to(counter: Counter) -> void:
	_counter = Counter.STORES if _counter == counter else counter
	refresh()


func _close() -> void:
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo:
			match event.keycode:
				KEY_C, KEY_ESCAPE:
					_close()
				KEY_UP:
					_turn_page(-1)
				KEY_DOWN, KEY_TAB:
					_turn_page(1)


func _turn_page(by: int) -> void:
	who = wizards[posmod(wizards.find(who) + by, wizards.size())]
	refresh()


# --- Filling in the page ---

func refresh() -> void:
	_list_names()
	_title.text = who.title.substr(1)
	_about.text = "%s, level %d.  %s, %s" % [Rules.CLASSES[who.class_id]["title"], who.level, Words.count(who.battles, "battle"), Words.count(who.kills, "kill")]
	_story.text = who.story
	if not who.is_fit():
		_story.text = "%s for %s%s. %s" % [(who.note if who.note else "wounded").capitalize(), Words.count(ceili(who.recovery / 7.0), "week"), " once they reach the college" if who.is_in_coma() and realm and realm.band_of(who) else "", who.story]
	_story.add_theme_color_override("font_color", Chart.INK if who.is_fit() else Chart.RED)
	for slot: String in _slots:
		_slots[slot].id = who.worn.get(slot, "")
		_slots[slot].locked = not _can_dress()
		_slots[slot].queue_redraw()
	_vignette.class_id = who.class_id
	_painting.queue_redraw()
	_vitals.queue_redraw()
	_list_attributes()
	_list_spells()
	_list_talents()
	_list_store()
	_describe_item("")
	_show_portrait()


## The wizards in the order that the register lists them: each group, the
## chosen one first, and then those at the college.
func _groups_among(list: Array[Wizard]) -> Array[Dictionary]:
	var groups: Array[Dictionary] = []
	var left := list.duplicate()
	var bands: Array[Band] = []
	if realm:
		bands = realm.bands.duplicate()
		if realm.band in bands:
			bands.erase(realm.band)
			bands.push_front(realm.band)
	for band in bands:
		var there := band.wizards.filter(func(wizard: Wizard) -> bool: return wizard in left)
		if not there.is_empty():
			groups.append({"title": band.title(), "wizards": there})
			left = left.filter(func(wizard: Wizard) -> bool: return wizard not in there)
	if not left.is_empty():
		groups.append({"title": "At the college", "wizards": left})
	return groups


func _list_names() -> void:
	Trim.clear(_names)
	if wizards.size() < 2:
		return
	for group in _groups_among(wizards):
		var title := Label.new()
		title.text = group["title"]
		Trim.capitals(title, 22)
		_names.add_child(title)
		for wizard: Wizard in group["wizards"]:
			_names.add_child(_name_button(wizard))


func _name_button(wizard: Wizard) -> Button:
	var button := Trim.choice(wizard.title, func() -> void:
		who = wizard
		refresh())
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	Trim.light_up(button, wizard == who)
	for state: String in ["normal", "hover", "pressed"]:
		var plate: Plate = button.get_theme_stylebox(state) if wizard == who else Trim.button(Color({"normal": "6b4a30", "hover": "976b43", "pressed": "62432b"}[state]), Color("9a7a45") if state == "normal" else Color("d8b465"), state == "pressed")
		plate.content_margin_left = 42
		button.add_theme_stylebox_override(state, plate)
	var waiting := wizard.has_choices() or realm and realm.should_study(wizard)
	button.draw.connect(func() -> void:
		var chart := Chart.new(button)
		var middle := button.size.y / 2.0
		Emblem.school(chart, Vector2(21, middle), 12.5, wizard.class_id)
		if waiting:
			# The same gold as whatever there is to do on their page.
			var at := Vector2(button.size.x - 20, middle)
			button.draw_circle(at, 9.0, Chart.RED if wizard == who else Color("e0b04a"), true, -1.0, true)
			button.draw_arc(at, 9.0, 0, TAU, 24, Chart.INK, 1.2, true)
			for arm: Vector2 in [Vector2(4.5, 0), Vector2(0, 4.5)]:
				button.draw_line(at - arm, at + arm, Color("fff6dd") if wizard == who else Chart.INK, 2.2))
	if waiting:
		button.tooltip_text = "%s has something to choose or learn" % wizard.title
	return button


## Choices are made between battles, wherever the wizard is, and even by those
## who are laid up.
func _can_change() -> bool:
	return realm != null


## Belongings are kept at the college, so they can only be changed there.
func _can_dress() -> bool:
	return realm != null and realm.is_at_college(who)


func _list_attributes() -> void:
	Trim.clear(_attributes)
	var raising := who.points > 0 and _can_change()
	_attributes_title.text = "Attributes: %d to raise" % who.points if raising else "Attributes"
	for what: String in Rules.ATTRIBUTES:
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 27
		var name := Label.new()
		name.text = what.capitalize()
		name.custom_minimum_size.x = 66
		row.add_child(name)
		var pips := Control.new()
		pips.custom_minimum_size = Vector2(144, 25)
		pips.mouse_filter = MOUSE_FILTER_IGNORE
		pips.draw.connect(_draw_pips.bind(pips, who.made[what], who.attribute(what)))
		row.add_child(pips)
		var value := Label.new()
		value.text = str(who.attribute(what))
		value.custom_minimum_size.x = 28
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value.add_theme_font_size_override("font_size", 22)
		row.add_child(value)
		if raising:
			var up := Trim.choice("+", func() -> void:
				who.raise(what)
				refresh())
			Trim.shrink(up, who.can_raise(what))
			up.disabled = not who.can_raise(what)
			up.custom_minimum_size = Vector2(28, 24)
			up.size_flags_vertical = SIZE_SHRINK_CENTER
			row.add_child(up)
		var help := Label.new()
		help.text = Rules.ATTRIBUTES[what]
		help.add_theme_font_override("font", Chart.italic)
		help.add_theme_font_size_override("font_size", 17)
		help.add_theme_color_override("font_color", Color(Chart.INK, 0.8))
		help.size_flags_horizontal = SIZE_EXPAND_FILL
		help.clip_text = true
		row.add_child(help)
		_attributes.add_child(row)


## Lozenges, like those in the border of the county map. Those that come from
## belongings are gold, and those that are lost to them are only outlined.
func _draw_pips(on: Control, own: int, now: int) -> void:
	var chart := Chart.new(on)
	for i in 12:
		if i >= 10 and i >= now:
			break
		var at := Vector2(8 + i * 13.2, 14)
		var half := Vector2(5.6, 8.0)
		var lozenge := PackedVector2Array([at - Vector2(0, half.y), at + Vector2(half.x, 0), at + Vector2(0, half.y), at - Vector2(half.x, 0)])
		if i < now:
			chart.shape(lozenge, Emblem.DYES[who.class_id] if i < own else Chart.GOLD, 1.1)
		elif i < own:
			chart.shape(lozenge, Color(Chart.RED, 0.12), 1.5, Chart.RED)
		else:
			chart.shape(lozenge, Color(Chart.INK, 0.07), 0.9, Color(Chart.INK, 0.35))


func _draw_vitals() -> void:
	if who == null:
		return
	var chart := Chart.new(_vitals)
	var numbers := {
		"Health": str(who.max_hp()), "Movement": String.num(who.movement(), 1), "Nerve": str(roundi(who.max_nerve())),
		"Armour": str(who.armour()), "Parry": "%+d%%" % roundi(who.parry() * 100), "Energy": String.num(who.max_energy(), 1),
	}
	var i := 0
	for what: String in numbers:
		var at := Vector2([0.0, 158.0, 340.0][i % 3], (i / 3) * 41.0)
		Emblem.vital(chart, at + Vector2(17, 18), 13.0, what)
		_vitals.draw_string(Chart.roman, at + Vector2(40, 25), what, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Chart.INK)
		var after := 40.0 + Chart.roman.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 8.0
		_vitals.draw_string(Chart.roman, at + Vector2(after, 26), numbers[what], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Chart.INK)
		if what == "Energy":
			after += Chart.roman.get_string_size(numbers[what], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 5.0
			_vitals.draw_string(Chart.italic, at + Vector2(after, 25), "%+.1f a turn" % who.breath(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Chart.INK, 0.8))
		i += 1


func _list_spells() -> void:
	Trim.clear(_spells)
	for id: String in who.abilities():
		if id not in who.spells:
			_spells.add_child(_spell_row(id))
	if who.spells.is_empty() and not _can_change():
		return
	if who.spells.is_empty():
		_list_lessons()
		return
	var room := Label.new()
	room.text = "%d of %d spells memorised for battle" % [who.memorised.size(), who.room()]
	room.add_theme_font_override("font", Chart.italic)
	_spells.add_child(room)
	for id in who.spells:
		var row := _spell_row(id)
		var ready := id in who.memorised
		if _can_change():
			var button := Trim.choice("●" if ready else "○", func() -> void:
				who.memorise(id)
				refresh())
			Trim.shrink(button)
			button.custom_minimum_size = Vector2(28, 24)
			button.disabled = not ready and who.memorised.size() >= who.room()
			button.tooltip_text = "Forget it for now" if ready else "Make room first" if button.disabled else "Memorise it"
			row.add_child(button)
			row.move_child(button, 0)
		if not ready:
			row.modulate.a = 0.6
		_spells.add_child(row)
	if _can_change():
		_list_lessons()


## The spells they could still learn, under a line about how that's going.
func _list_lessons() -> void:
	var lessons := who.unknown_spells()
	if lessons.is_empty():
		return
	var problem := realm.why_not_study(who)
	var busy := realm.is_studying(who)
	var state := Label.new()
	state.text = "To learn, in %s at the college" % Words.count(Rules.STUDY_WEEKS, "week")
	if who.studying:
		state.text = "%s %s, %s left" % ["Learning" if busy else "Interrupted while learning", Rules.ABILITIES[who.studying]["name"], Words.count(who.weeks_to_learn(who.studying), "week")]
	elif problem:
		state.text += ". " + problem
	elif realm.is_crafting(who):
		state.text += ". It means putting down the %s" % Items.of(who.crafting)["name"].to_lower()
	state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	state.add_theme_font_override("font", Chart.italic)
	_spells.add_child(state)
	for id: String in lessons:
		var row := _spell_row(id, true)
		var button := Trim.choice("Learning" if busy and who.studying == id else "Learn", func() -> void:
			realm.study(who, id)
			refresh())
		button.disabled = problem != "" or busy and who.studying == id
		button.tooltip_text = "%s to go" % Words.count(who.weeks_to_learn(id), "week")
		Trim.shrink(button, problem == "" and not busy and not realm.is_crafting(who))
		button.add_theme_font_size_override("font_size", 17)
		button.custom_minimum_size = Vector2(82, 25)
		if problem:
			row.modulate.a = 0.75
		row.add_child(button)
		_spells.add_child(row)


## The name of a spell or an attack, and what it does in this wizard's hands.
## `brief` leaves out how well they aim it.
func _spell_row(id: String, brief := false) -> HBoxContainer:
	var data := who.ability(id)
	var parts := PackedStringArray()
	if data["damage"] > 0:
		parts.append("%s %d" % ["heals" if Rules.is_kind(data, "heals") else "damage", data["damage"]])
	if data.get("fright", 0.0) > 0.0:
		parts.append("nerve -%s" % String.num(data["fright"], 1))
	if data.get("heart", 0.0) > 0.0:
		parts.append("nerve +%s" % String.num(data["heart"], 1))
	if data.get("melee", false):
		parts.append("%d%% to hit" % roundi(Rules.hit_chance(data, 0.0, 1.0) * 100))
	elif not brief and Rules.is_at(data, Rules.At.ENEMY) and absf(data["aim"]) >= 0.005:
		parts.append("aim %+d%%" % roundi(data["aim"] * 100))
	parts.append("%s m" % String.num(data["range"], 1).trim_suffix(".0"))
	if data["cooldown"] > 0:
		parts.append("every %d turns" % (data["cooldown"] + 1))
	if data.get("coastal", false):
		parts.append("only by the sea")
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 26
	for text: String in [data["name"], ", ".join(parts)]:
		var label := Label.new()
		label.text = text
		if row.get_child_count() == 0:
			label.custom_minimum_size.x = 124
		else:
			label.add_theme_font_size_override("font_size", 17)
			label.add_theme_color_override("font_color", Color(Chart.INK, 0.85))
			label.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(label)
	return row


func _list_talents() -> void:
	Trim.clear(_talents)
	# A choice goes to the top, where it can't be missed.
	var column := _talents.get_parent()
	column.move_child(_talents_title, 0 if who.picks > 0 and _can_change() else -1)
	column.move_child(_talents, 1 if _talents_title.get_index() == 0 else -1)
	for id in who.talents:
		_talents.add_child(_talent_label(id))
	if who.picks > 0 and _can_change():
		var ask := Label.new()
		ask.text = "Choose %s" % ("a talent" if who.picks == 1 else "%d talents" % who.picks)
		ask.add_theme_font_override("font", Chart.italic)
		_talents.add_child(ask)
		for id in Talents.ahead_of(who):
			var problem := Talents.why_not(who, id)
			var button := Trim.choice("", func() -> void:
				who.take_talent(id)
				refresh())
			button.text = _talent_text(id) + (" (%s)" % problem if problem else "")
			button.disabled = problem != ""
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if problem == "":
				Trim.light_up(button, true)
			_talents.add_child(button)
	elif who.talents.is_empty():
		var none := Label.new()
		none.text = "None yet. The first comes at level 2."
		none.add_theme_font_override("font", Chart.italic)
		_talents.add_child(none)


func _talent_label(id: String) -> Label:
	var label := Label.new()
	label.text = _talent_text(id)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 17)
	return label


func _talent_text(id: String) -> String:
	return "%s: %s" % [Talents.ALL[id]["name"], ", ".join(Rules.describe_boons(Talents.ALL[id]["boons"]))]


func _list_store() -> void:
	Trim.clear(_store)
	for part: Control in [_store_title, _shop, _workshop]:
		part.visible = _can_change()
	if not _can_change():
		return
	if not _can_dress():
		_counter = Counter.STORES
	_store_title.text = {Counter.STORES: "In the stores", Counter.SHOP: "For sale", Counter.WORKSHOP: "To be made"}[_counter]
	if _counter != Counter.STORES:
		_store_title.text += ", with %d riches" % realm.riches
	_shop.text = "To the stores" if _counter == Counter.SHOP else "Buy goods"
	_workshop.text = "To the stores" if _counter == Counter.WORKSHOP else "Make magic"
	_shop.disabled = not _can_dress()
	_workshop.disabled = not _can_dress()
	match _counter:
		Counter.STORES: _list_belongings()
		Counter.SHOP: _list_goods()
		Counter.WORKSHOP: _list_crafts()


func _list_belongings() -> void:
	for id in realm.store:
		var square := _square(id)
		square.locked = not _can_dress()
		if square.locked:
			square.modulate.a = 0.45
		square.pressed.connect(_put_on.bind(square, ""))
		square.received.connect(func(from: ItemSlot) -> void: _take_off(from.slot))


func _list_goods() -> void:
	for id in Items.goods():
		var square := _square(id)
		square.tag = str(Items.of(id)["price"])
		if realm.riches < Items.of(id)["price"]:
			square.modulate.a = 0.45
		square.pressed.connect(func() -> void:
			realm.buy(id)
			refresh())


## What a wizard could make with the college's craftsmen, and what each would
## take.
func _list_crafts() -> void:
	for id in Items.crafts():
		var square := _square(id, _describe_craft)
		square.in_hand = realm.is_crafting(who) and who.crafting == id
		if who.level < Items.of(id)["level"]:
			square.tag = "level %d" % Items.of(id)["level"]
		else:
			square.tag = "%d wk left" % who.weeks_to_craft(id) if id in who.crafted else "%d, %d wk" % [Items.of(id)["price"], Items.of(id)["weeks"]]
		if realm.why_not_make(who, id):
			square.modulate.a = 0.45
		square.pressed.connect(func() -> void:
			realm.craft(who, id)
			refresh())


func _square(id: String, describe := _describe_item) -> ItemSlot:
	var square := ItemSlot.new(id)
	square.hovered.connect(describe)
	_store.add_child(square)
	return square


## What it does, and who and what it takes to make it.
func _describe_craft(id: String) -> void:
	_describe_item(id)
	if id == "":
		return
	var item := Items.of(id)
	var needs := "%s with the %s, and %d riches for materials." % [Words.count(item["weeks"], "week"), item["maker"], item["price"]]
	if id in who.crafted:
		needs = "%s left with the %s. The materials are paid for." % [Words.count(who.weeks_to_craft(id), "week"), item["maker"]]
	var problem := realm.why_not_make(who, id)
	# It comes first, so that a long description can't push it off the page.
	_item.text = "%s%s\n%s" % [needs, " %s." % problem if problem else "", _item.text]


## How things stand between this wizard and the craftsmen.
func _describe_workshop() -> String:
	var problem := realm.why_not_craft(who)
	if realm.is_crafting(who):
		return "%s is making a %s with the %s, with %s left. They can change to something else and lose nothing." % [who.title, Items.of(who.crafting)["name"].to_lower(), Items.of(who.crafting)["maker"], Words.count(who.weeks_to_craft(who.crafting), "week")]
	if problem:
		return "%s can't make anything now. %s." % [who.title, problem]
	if realm.is_studying(who):
		return "%s is learning %s. Making something would put that aside, but nothing learned is lost." % [who.title, Rules.ABILITIES[who.studying]["name"]]
	return "Click something to have %s make it with the college's craftsmen. They stay at the college until it's done%s." % [who.title, ", and leave their group" if realm.band_of(who) else ""]


func _describe_item(id: String) -> void:
	_item_name.visible = id != ""
	if id == "":
		if _counter == Counter.WORKSHOP:
			_item.text = _describe_workshop()
		elif _can_dress():
			_item.text = "Point at something to read about it. Click it, or drag it, to put it on or take it off."
		elif realm:
			_item.text = "%s is away. Belongings can only be changed at the college." % who.title
		else:
			_item.text = "Belongings can be changed between battles, at the college."
		_item.add_theme_font_override("font", Chart.italic)
		return
	var item := Items.of(id)
	_item_name.text = item["name"] + (", an artefact" if item.get("artefact", false) else "")
	_item.add_theme_font_override("font", Chart.roman)
	_item.text = "%s\n%s" % [". ".join(Items.describe(id)), item["about"]]


# --- Changing things ---

## Puts an item on, in the first free place it fits if none is named.
func _put_on(from: ItemSlot, slot: String) -> void:
	if not _can_dress() or from.id == "":
		return
	var id := from.id
	if slot == "":
		for each: String in Items.SLOTS:
			if Items.fits(id, each) and (slot == "" or slot in who.worn and each not in who.worn):
				slot = each
	if from.slot:
		realm.take_back(who, from.slot)
	realm.give(who, id, slot)
	refresh()


func _take_off(slot: String) -> void:
	if _can_dress() and slot:
		realm.take_back(who, slot)
		refresh()


# --- The portrait ---

func _build_portrait() -> void:
	var frame := SubViewportContainer.new()
	frame.stretch = true
	_put(_vignette, PORTRAIT)
	_put(frame, PORTRAIT)
	_studio.own_world_3d = true
	_studio.transparent_bg = true
	_studio.msaa_3d = Viewport.MSAA_4X
	frame.add_child(_studio)
	frame.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_stand.rotation.y += event.relative.x * 0.01)
	var camera := Camera3D.new()
	camera.fov = 24
	camera.position = Vector3(0, 1.20, 5.4)
	_studio.add_child(camera)
	camera.look_at_from_position(camera.position, Vector3(0, 1.02, 0))
	var surroundings := WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.background_mode = Environment.BG_COLOR
	surroundings.environment.background_color = Color(0, 0, 0, 0)
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.environment.ambient_light_color = Color("cfc6b4")
	surroundings.environment.ambient_light_energy = 0.75
	surroundings.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_studio.add_child(surroundings)
	for lamp: Array in [[Vector3(-0.6, 0.7, 0), Color("ffe2b8"), 1.9], [Vector3(-0.3, -2.4, 0), Color("a9bbd6"), 1.1]]:
		var light := DirectionalLight3D.new()
		light.rotation = lamp[0]
		light.light_color = lamp[1]
		light.light_energy = lamp[2]
		_studio.add_child(light)
	_studio.add_child(_stand)


func _show_portrait() -> void:
	var gear: Dictionary = Items.of(who.worn["offhand"]) if "offhand" in who.worn else {}
	var now := "%s %s %s" % [who.look, who.held(), gear.get("wear", "")]
	if now == _shown:
		return
	_shown = now
	Trim.clear(_stand)
	var figure := Figure.new()
	_stand.add_child(figure)
	figure.setup(who.look, Color.WHITE, "", -1, who.held())
	if "wear" in gear:
		figure.wear(gear["wear"])
	figure.rotation.y = PI
	_stand.rotation.y = 0.35


# --- Pieces of the page ---

## The cover, with two leaves open on it.
func _draw_book() -> void:
	var from := 0.0 if _roster.visible else NAMES_WIDE
	_book.draw_style_box(_cover, Rect2(from, 0, COVER.x - from, COVER.y))
	# The edges of the leaves underneath.
	for i in range(3, 0, -1):
		var under := LEAVES.grow_individual(i * 1.5, -8, i * 1.5, i * 1.5)
		_book.draw_rect(under, Color("cbb585") if i % 2 else Color("a48c5c"))
	_book.draw_style_box(_leaves, LEAVES)
	# They sink towards the fold in the middle.
	for side: float in [-1.0, 1.0]:
		for shade: Array in [[70.0, 0.20], [16.0, 0.26]]:
			var far: float = FOLD + side * shade[0]
			var dark := Color(0.22, 0.13, 0.05, shade[1])
			var clear := Color(dark, 0.0)
			_book.draw_polygon([Vector2(FOLD, LEAVES.position.y + 4), Vector2(far, LEAVES.position.y + 4), Vector2(far, LEAVES.end.y - 4), Vector2(FOLD, LEAVES.end.y - 4)], [dark, clear, clear, dark])
	_book.draw_line(Vector2(FOLD, LEAVES.position.y + 3), Vector2(FOLD, LEAVES.end.y - 3), Color(0.2, 0.12, 0.05, 0.6), 1.2, true)


func _draw_person() -> void:
	if who == null:
		return
	var chart := Chart.new(_painting)
	var dye: Color = Emblem.DYES[who.class_id]
	chart.initial(Rect2(312, 42, 74, 74), who.title[0], dye.darkened(0.2))
	var seal := Vector2(850, 84)
	chart.seal(seal, dye)
	for pressed: Array in [[Vector2(1, 1.4), dye.darkened(0.6)], [Vector2.ZERO, dye.lightened(0.7)]]:
		chart.write(str(who.level), seal + pressed[0] + Vector2(0, 11), 38, Chart.roman, pressed[1], 0.0, Color.TRANSPARENT)
	chart.strapwork(PORTRAIT, dye.lerp(Chart.PAPER, 0.25))
	var tube := Rect2(PORTRAIT.position.x - 20, 577, PORTRAIT.size.x + 40, 15)
	var room := Gauge.empty(_painting, tube)
	var full := who.level >= Rules.HIGHEST_LEVEL
	var share := 1.0 if full else clampf(float(who.experience) / who.next_level(), 0.0, 1.0)
	Gauge.pour(_painting, Rect2(room.position, Vector2(room.size.x * share, room.size.y)), dye.lightened(0.1))
	var words := "Nothing left for the college to teach" if full else "%d of %d experience for level %d" % [who.experience, who.next_level(), who.level + 1]
	chart.write(words, Vector2(tube.get_center().x, 610), 17, Chart.italic, Chart.INK, 0.0, Color.TRANSPARENT)
	if not _can_change():
		# Nothing from the college is laid out here, so there's room to spare.
		chart.rule(Vector2(602, 648), 250.0)
		chart.compass(Vector2(602, 750), 66.0)


func _put(part: Control, at: Rect2) -> void:
	_book.add_child(part)
	part.position = at.position
	part.size = at.size


func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	Trim.capitals(label, 25, Chart.RED)
	return label

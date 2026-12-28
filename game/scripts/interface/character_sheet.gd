class_name CharacterSheet
extends Control
## The page about each wizard: who they are, what they are good at, what they
## have learned and what they carry. Belongings can be changed when it's opened
## from the county map, and only read when it's opened in a battle.

signal closed

const PAGE := Vector2(1500, 850)

## What is laid out below the portrait: what the college owns, what merchants
## sell, or what its craftsmen can help to make.
enum Counter { STORES, SHOP, WORKSHOP }

var realm: Realm
var wizards: Array[Wizard] = []
var who: Wizard
var _names := VBoxContainer.new()
var _title := Label.new()
var _about := Label.new()
var _story := Label.new()
var _bar := ProgressBar.new()
var _experience := Label.new()
var _slots := {}
var _attributes := VBoxContainer.new()
var _numbers := Label.new()
var _spells := VBoxContainer.new()
var _talents := VBoxContainer.new()
var _store := HFlowContainer.new()
var _store_title := Label.new()
var _shop := Button.new()
var _workshop := Button.new()
var _item := Label.new()
var _counter := Counter.STORES
var _studio := SubViewport.new()
var _stand := Node3D.new()
var _shown := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = _look()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_preset(PRESET_FULL_RECT)
	add_child(shade)
	var page := Control.new()
	page.custom_minimum_size = PAGE
	page.draw.connect(_draw_page.bind(page))
	add_child(page)
	page.set_anchors_preset(PRESET_CENTER)
	page.offset_left = -PAGE.x / 2
	page.offset_top = -PAGE.y / 2
	page.offset_right = PAGE.x / 2
	page.offset_bottom = PAGE.y / 2

	_put(page, _names, Rect2(40, 60, 230, 740))
	_put(page, _title, Rect2(310, 34, 620, 52))
	_title.add_theme_font_override("font", Chart.capitals)
	_title.add_theme_font_size_override("font_size", 42)
	_put(page, _about, Rect2(310, 86, 620, 26))
	_put(page, _story, Rect2(310, 114, 620, 50))
	_story.add_theme_font_override("font", Chart.italic)
	_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_build_portrait(page)
	var i := 0
	for slot: String in Items.SLOTS:
		var square := ItemSlot.new("", slot, Items.SLOTS[slot])
		_put(page, square, Rect2(330 if i % 2 == 0 else 848, 190 + (i / 2) * 84, ItemSlot.SIDE, ItemSlot.SIDE))
		square.pressed.connect(_take_off.bind(slot))
		square.hovered.connect(_describe_item)
		square.received.connect(_put_on.bind(slot))
		_slots[slot] = square
		i += 1
	_put(page, _bar, Rect2(420, 548, 400, 30))
	_bar.show_percentage = false
	_put(page, _experience, Rect2(420, 549, 400, 28))
	_experience.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_put(page, _store_title, Rect2(310, 600, 400, 30))
	_store_title.add_theme_font_override("font", Chart.capitals)
	_store_title.add_theme_font_size_override("font_size", 24)
	_put(page, _workshop, Rect2(664, 598, 128, 32))
	_put(page, _shop, Rect2(802, 598, 128, 32))
	_workshop.pressed.connect(_turn_to.bind(Counter.WORKSHOP))
	_shop.pressed.connect(_turn_to.bind(Counter.SHOP))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_put(page, scroll, Rect2(310, 636, 620, 172))
	_store.size_flags_horizontal = SIZE_EXPAND_FILL
	_store.add_theme_constant_override("h_separation", 6)
	_store.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_store)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	var side := ScrollContainer.new()
	side.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_put(page, side, Rect2(970, 60, 490, 570))
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	side.add_child(column)
	_attributes.add_theme_constant_override("separation", 0)
	_spells.add_theme_constant_override("separation", 0)
	for part: Control in [_attributes, _numbers, _heading("Attacks and spells"), _spells, _heading("Talents"), _talents]:
		column.add_child(part)
	_put(page, _item, Rect2(970, 642, 490, 172))
	_item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_item.clip_text = true

	var close := Trim.choice("Close", _close)
	_put(page, close, Rect2(PAGE.x - 120, 18, 90, 32))


## Opens the page about one of a list of wizards. Without a realm nothing can be
## changed.
func open(list: Array[Wizard], about: Wizard, in_realm: Realm = null) -> void:
	wizards = list
	who = about
	realm = in_realm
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
	Trim.clear(_names)
	if wizards.size() > 1:
		for wizard in wizards:
			var button := Trim.choice("%s%s" % ["● " if realm and wizard in realm.party else "    ", wizard.title], func() -> void:
				who = wizard
				refresh())
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			if wizard.has_choices() or realm and realm.should_study(wizard):
				button.text += "  +"
				button.add_theme_color_override("font_color", Chart.RED)
			if wizard == who:
				button.add_theme_stylebox_override("normal", _box(Color("f6ecd2"), Chart.INK))
			_names.add_child(button)
	_title.text = who.title
	_about.text = "%s, level %d.  %s, %s%s" % [Rules.CLASSES[who.class_id]["title"], who.level, Words.count(who.battles, "battle"),
			Words.count(who.kills, "kill"), "" if who.is_fit() else ".  %s for %s" % [(who.note if who.note else "wounded").capitalize(), Words.count(ceili(who.recovery / 7.0), "week") + (" once they reach the college" if who.is_in_coma() and realm and realm.band_of(who) else "")]]
	_story.text = who.story
	_bar.max_value = who.next_level()
	_bar.value = who.experience
	_experience.text = "%d of %d experience for level %d" % [who.experience, who.next_level(), who.level + 1] if who.level < Rules.HIGHEST_LEVEL else "Nothing left for the college to teach"
	for slot: String in _slots:
		_slots[slot].id = who.worn.get(slot, "")
		_slots[slot].locked = not _can_dress()
		_slots[slot].queue_redraw()
	_list_attributes()
	_list_numbers()
	_list_spells()
	_list_talents()
	_list_store()
	_describe_item("")
	_show_portrait()


## Choices are made between battles, wherever the wizard is, and even by those
## who are laid up.
func _can_change() -> bool:
	return realm != null


## Belongings are kept at the college, so they can only be changed there.
func _can_dress() -> bool:
	return realm != null and realm.is_at_college(who)


func _list_attributes() -> void:
	Trim.clear(_attributes)
	var head := _heading("Attributes")
	if who.points > 0 and _can_change():
		head.text += ": %d to raise" % who.points
		head.add_theme_color_override("font_color", Chart.RED)
	_attributes.add_child(head)
	for what: String in Rules.ATTRIBUTES:
		var row := HBoxContainer.new()
		var name := Label.new()
		name.text = what.capitalize()
		name.custom_minimum_size.x = 66
		row.add_child(name)
		var pips := Control.new()
		pips.custom_minimum_size = Vector2(132, 25)
		pips.mouse_filter = MOUSE_FILTER_IGNORE
		pips.draw.connect(_draw_pips.bind(pips, who.made[what], who.attribute(what)))
		row.add_child(pips)
		var value := Label.new()
		value.text = str(who.attribute(what))
		value.custom_minimum_size.x = 26
		row.add_child(value)
		if who.can_raise(what) and _can_change():
			var up := Trim.choice("+", func() -> void:
				who.raise(what)
				refresh())
			up.custom_minimum_size = Vector2(26, 22)
			row.add_child(up)
		var help := Label.new()
		help.text = Rules.ATTRIBUTES[what]
		help.add_theme_font_override("font", Chart.italic)
		help.add_theme_font_size_override("font_size", 16)
		help.size_flags_horizontal = SIZE_EXPAND_FILL
		help.clip_text = true
		row.add_child(help)
		_attributes.add_child(row)


func _draw_pips(on: Control, own: int, now: int) -> void:
	for i in 12:
		if i >= 10 and i >= now:
			break
		var at := Vector2(6 + i * 11, 13)
		if i < mini(own, now):
			on.draw_circle(at, 4.2, Chart.INK, true, -1.0, true)
		elif i < now:
			on.draw_circle(at, 4.2, Chart.GOLD, true, -1.0, true)
		elif i < own:
			on.draw_circle(at, 4.2, Color(Chart.RED, 0.8), false, 1.6, true)
		else:
			on.draw_circle(at, 3.6, Color(Chart.INK, 0.35), false, 1.0, true)


func _list_numbers() -> void:
	_numbers.text = "Health %d     Movement %.1f     Nerve %d     Armour %d\nEnergy %s, and %s a turn     Parry %+d%%" % [
		who.max_hp(), who.movement(), roundi(who.max_nerve()), who.armour(), String.num(who.max_energy(), 1), String.num(who.breath(), 2), roundi(who.parry() * 100)]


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
			button.custom_minimum_size = Vector2(26, 22)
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
		button.add_theme_font_size_override("font_size", 16)
		button.custom_minimum_size.x = 76
		if problem:
			row.modulate.a = 0.75
		elif not busy and not realm.is_crafting(who):
			_invite(button)
		row.add_child(button)
		row.move_child(button, 0)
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
	var row := HBoxContainer.new()
	for text: String in [data["name"], ", ".join(parts)]:
		var label := Label.new()
		label.text = text
		label.add_theme_font_size_override("font_size", 17)
		if row.get_child_count() == 0:
			label.custom_minimum_size.x = 110
		row.add_child(label)
	return row


func _list_talents() -> void:
	Trim.clear(_talents)
	for id in who.talents:
		_talents.add_child(_talent_label(id))
	if who.picks > 0 and _can_change():
		var ask := Label.new()
		ask.text = "Choose %s:" % ("a talent" if who.picks == 1 else "%d talents" % who.picks)
		ask.add_theme_color_override("font_color", Chart.RED)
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
	var lines := _item.text.split("\n")
	var item := Items.of(id)
	var needs := "%s with the %s, and %d riches for materials." % [Words.count(item["weeks"], "week"), item["maker"], item["price"]]
	if id in who.crafted:
		needs = "%s left with the %s. The materials are paid for." % [Words.count(who.weeks_to_craft(id), "week"), item["maker"]]
	var problem := realm.why_not_make(who, id)
	# Straight after the name, where a long description can't push it off the page.
	lines.insert(1, needs + (" %s." % problem if problem else ""))
	_item.text = "\n".join(lines)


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
	if id == "":
		if _counter == Counter.WORKSHOP:
			_item.text = _describe_workshop()
		elif _can_dress():
			_item.text = "Point at something to read about it. Click it, or drag it, to put it on or take it off."
		elif realm:
			_item.text = "%s is away. Belongings can only be changed at the college." % who.title
		else:
			_item.text = "Belongings can be changed between battles, at the college."
		_item.modulate.a = 0.7
		return
	_item.modulate.a = 1.0
	var item := Items.of(id)
	_item.text = "%s%s\n%s\n%s" % [item["name"], ", an artefact" if item.get("artefact", false) else "", ". ".join(Items.describe(id)), item["about"]]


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

func _build_portrait(page: Control) -> void:
	var frame := SubViewportContainer.new()
	frame.stretch = true
	_put(page, frame, Rect2(420, 176, 400, 366))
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

func _draw_page(page: Control) -> void:
	var box := Rect2(Vector2.ZERO, PAGE)
	page.draw_rect(box, Chart.PAPER)
	page.draw_rect(box.grow(-10), Chart.INK, false, 2.5)
	page.draw_rect(box.grow(-16), Chart.INK, false, 1.0)
	for x: float in [290.0, 950.0]:
		page.draw_line(Vector2(x, 34), Vector2(x, PAGE.y - 34), Color(Chart.INK, 0.4), 1.0)
	page.draw_line(Vector2(310, 592), Vector2(930, 592), Color(Chart.INK, 0.4), 1.0)
	page.draw_line(Vector2(970, 636), Vector2(1460, 636), Color(Chart.INK, 0.4), 1.0)
	page.draw_rect(Rect2(420, 176, 400, 366), Color("d9c79d"))
	page.draw_rect(Rect2(420, 176, 400, 366), Chart.INK, false, 1.5)


func _put(page: Control, part: Control, at: Rect2) -> void:
	page.add_child(part)
	part.position = at.position
	part.size = at.size


func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", Chart.capitals)
	label.add_theme_font_size_override("font_size", 24)
	return label


## Makes a button stand out as something worth doing, in the red of the headings.
func _invite(button: Button) -> void:
	var edge := Chart.RED.darkened(0.4)
	button.add_theme_stylebox_override("normal", _box(Chart.RED, edge))
	button.add_theme_stylebox_override("hover", _box(Chart.RED.lightened(0.15), edge))
	button.add_theme_stylebox_override("pressed", _box(Chart.RED.darkened(0.2), edge))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Color("fbf1d8"))


static func _box(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	return style


static func _look() -> Theme:
	var look := Theme.new()
	look.default_font = Chart.roman
	look.default_font_size = 19
	for kind: String in ["Label", "Button"]:
		look.set_color("font_color", kind, Chart.INK)
	look.set_constant("line_spacing", "Label", 0)
	for state: String in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		look.set_color(state, "Button", Chart.INK)
	look.set_color("font_disabled_color", "Button", Color(Chart.INK, 0.45))
	look.set_stylebox("normal", "Button", _box(Color("e4d5b0"), Color(Chart.INK, 0.45)))
	look.set_stylebox("disabled", "Button", _box(Color.TRANSPARENT, Color(Chart.INK, 0.12)))
	look.set_stylebox("hover", "Button", _box(Color("f6ecd2"), Chart.INK))
	look.set_stylebox("pressed", "Button", _box(Color("d6c390"), Chart.INK))
	look.set_stylebox("background", "ProgressBar", _box(Color("d6c390"), Color(Chart.INK, 0.5)))
	look.set_stylebox("fill", "ProgressBar", _box(Chart.RED, Chart.INK))
	return look

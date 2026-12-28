class_name RealmView
extends Control
## The strategic screen: the map, a panel about the chosen hundred, the squad
## and the week's news. The rules themselves are in Realm.

const AUTOSAVE := "user://autosave.realm"
const SAVE := "user://saved.realm"
const PANEL_WIDTH := 400.0
## How long after one week ends before the next can, in seconds, so that a
## double press doesn't skip one.
const WEEK_PAUSE := 1.0
## The new week's number and news start in this light, and settle.
const FRESH := Color(1.6, 1.5, 1.3)

var realm: Realm
var map := CountyMap.new()
var _heading := Label.new()
var _about := Label.new()
var _actions := VBoxContainer.new()
var _squad := VBoxContainer.new()
var _squad_title := Label.new()
var _news := Label.new()
var _end := Button.new()
## The gold round it, once every group has moved.
var _rim: ColorRect
var _night := Nightfall.new()
## Runs while a new week begins.
var _passing: Tween
var _dialog := PanelContainer.new()
var _dialog_text := Label.new()
var _dialog_buttons := VBoxContainer.new()
var _sheet := CharacterSheet.new()
var _events := EventsPage.new()
var _treaty := TreatyPage.new()
## Whether the player has put the treaty away to look at the map.
var _treaty_read := false


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	add_child(map)
	map.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	map.offset_right = -PANEL_WIDTH
	map.chosen.connect(select)
	add_child(_night)
	_night.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_night.offset_right = -PANEL_WIDTH
	_build_panel()
	_build_dialog()
	_sheet.visible = false
	_sheet.closed.connect(refresh)
	add_child(_sheet)
	add_child(_events)
	_events.set_anchors_and_offsets_preset(PRESET_CENTER)
	_events.position.x -= PANEL_WIDTH / 2.0
	_events.pointed_at.connect(select)
	_events.asked_about.connect(show_sheet)
	add_child(_treaty)
	if Realm.current:
		_begin(Realm.current)
	else:
		_show_menu()


func _build_panel() -> void:
	var backing := ColorRect.new()
	backing.color = Color("1d140d")
	add_child(backing)
	backing.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	backing.offset_left = -PANEL_WIDTH
	var back := PanelContainer.new()
	back.theme = Trim.leather()
	back.theme.default_font_size = 17
	add_child(back)
	back.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	back.offset_left = -PANEL_WIDTH
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	back.add_child(column)
	Trim.capitals(_heading, 23)
	for label: Label in [_heading, _about, _squad_title]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(label)
		if label == _about:
			column.add_child(_actions)
			column.add_child(HSeparator.new())
	Trim.capitals(_squad_title, 22)
	_squad.add_theme_constant_override("separation", 3)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_squad.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(_squad)
	column.add_child(scroll)
	_end.custom_minimum_size.y = 48
	_end.focus_mode = FOCUS_NONE
	_end.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end.add_theme_font_override("font", Chart.capitals)
	_end.add_theme_font_size_override("font_size", 23)
	_end.pressed.connect(end_week)
	_rim = Trim.rim(_end)
	column.add_child(_end)
	add_child(_news)
	_news.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_news.grow_vertical = GROW_DIRECTION_BEGIN
	_news.position += Vector2(34, -30)
	_news.add_theme_font_override("font", Chart.roman)
	_news.add_theme_font_size_override("font_size", 18)
	_news.add_theme_constant_override("line_spacing", 0)
	_news.add_theme_color_override("font_color", Trim.PALE)
	_news.add_theme_color_override("font_outline_color", Color("2a2420"))
	_news.add_theme_constant_override("outline_size", 7)
	_news.mouse_filter = MOUSE_FILTER_IGNORE


func _build_dialog() -> void:
	_dialog.theme = Trim.parchment()
	_dialog.visible = false
	_dialog.minimum_size_changed.connect(_fit_dialog, CONNECT_DEFERRED)
	add_child(_dialog)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	_dialog.add_child(column)
	_dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialog_text.add_theme_font_size_override("font_size", 20)
	column.add_child(_dialog_text)
	column.add_child(_dialog_buttons)


# --- Starting ---

func _show_menu() -> void:
	var choices := {}
	if FileAccess.file_exists(AUTOSAVE):
		choices["Continue"] = func() -> void: _begin_saved(AUTOSAVE)
	choices["New game"] = func() -> void: _begin(Realm.create(randi() % 1000000))
	choices["Test game, with all %d wizards" % Realm.everyone()] = func() -> void: _begin(Realm.create(randi() % 1000000, true))
	choices["A single battle"] = func() -> void: get_tree().change_scene_to_file("res://scenes/main.tscn")
	_ask("Battle Wizards", choices)


func _begin_saved(path: String) -> void:
	var saved := Realm.load_from(path)
	if saved:
		_begin(saved)
	else:
		_ask(SavedGame.trouble, {"New game": func() -> void: _begin(Realm.create(randi() % 1000000))})


func _begin(with: Realm) -> void:
	realm = with
	Realm.current = with
	map.realm = with
	_treaty_read = false
	_settle()
	select(realm.squad_at)


# --- Playing ---

## Turns to a hundred, and to the group that is there if there is one.
func select(hundred: int) -> void:
	if realm == null or _is_reading():
		return
	if realm.band_at(hundred):
		realm.band = realm.band_at(hundred)
	map.selected = hundred
	refresh()


## Opens the character sheets at `about`, or else at someone with a choice to
## make, or the first of the squad.
func show_sheet(about: Wizard = null) -> void:
	if realm == null or _is_reading() or realm.wizards.is_empty():
		return
	var list := realm.party.duplicate()
	list.append_array(realm.wizards.filter(func(wizard: Wizard) -> bool: return wizard not in realm.party))
	var first: Wizard = list[0]
	for wizard in list:
		if wizard.has_choices() or realm.should_study(wizard):
			first = wizard
			break
	_sheet.open(list, about if about else first, realm)


## Opens the reports that have come in.
func show_events() -> void:
	if realm == null or _is_reading():
		return
	_events.open(realm)
	_list_squad()


## Whether something is open in front of the map.
func _is_reading() -> bool:
	return _dialog.visible or _sheet.visible or _events.visible or _treaty.visible


## Shows how the war was won, and what became of the land.
func show_treaty() -> void:
	_treaty_read = true
	_treaty.open(Treaty.of(realm), {
		"Look at the map": refresh,
		"New game": _start_again,
		"Load the saved game (F9)": _begin_saved.bind(SAVE) if FileAccess.file_exists(SAVE) else Callable()})


func _start_again() -> void:
	_begin(Realm.create(randi() % 1000000))


## Ends the week, or turns to whoever has to fight first. Once the war is won,
## goes back to the treaty.
func end_week() -> void:
	if realm == null or _is_reading() or is_week_passing():
		return
	if realm.won:
		show_treaty()
		return
	if not realm.end_week():
		if realm.attacked_band():
			_turn_to(realm.attacked_band())
		elif realm.must_form_band():
			_form_group()
		return
	realm.save(AUTOSAVE)
	_pass_week()
	refresh()


## Whether a new week is just beginning, so that it can't be ended yet.
func is_week_passing() -> bool:
	return _passing != null and _passing.is_running()


## Shows that time has gone by and that there is news. Everything but ending
## the week can be used meanwhile.
func _pass_week() -> void:
	_night.cross(WEEK_PAUSE)
	_heading.modulate = FRESH
	_news.modulate = Color(FRESH, 0.0)
	_passing = create_tween()
	_passing.tween_property(_news, "modulate:a", 1.0, WEEK_PAUSE * 0.4)
	_passing.tween_property(_news, "modulate", Color.WHITE, WEEK_PAUSE * 0.6)
	_passing.parallel().tween_property(_heading, "modulate", Color.WHITE, WEEK_PAUSE * 0.6)
	_passing.finished.connect(_settle)


func _settle() -> void:
	if _passing:
		_passing.kill()
		_passing = null
	_night.stop()
	_heading.modulate = Color.WHITE
	_news.modulate = Color.WHITE
	_show_end()


func _turn_to(band: Band) -> void:
	realm.band = band
	select(band.at)


func _form_group() -> void:
	if realm.form_band():
		select(realm.home)


func refresh() -> void:
	map.queue_redraw()
	_heading.text = "Week %d    Riches %d (%+d a week)" % [realm.week, realm.riches, realm.income()]
	_news.text = "\n".join(realm.news.slice(maxi(0, realm.news.size() - 8)))
	_describe(map.selected)
	_list_squad()
	_show_end()
	if realm.won:
		if not _treaty_read:
			show_treaty()
	elif realm.ending:
		_ask(realm.ending, {"New game": _start_again, "Load the saved game (F9)": func() -> void: _begin_saved(SAVE)})
	elif not realm.questions.is_empty():
		_put_question(realm.questions[0])


## What the button at the bottom says, and whether it can be pressed.
func _show_end() -> void:
	_end.disabled = is_week_passing()
	_end.text = "End the week"
	if realm.won:
		_end.text = "Read the treaty again"
	elif realm.attacked_band():
		_end.text = "%s is under attack" % realm.attacked_band().title()
	elif realm.must_form_band():
		_end.text = "The college is under attack: form a group"
	_rim.visible = realm.is_week_done() and not _end.disabled
	Trim.light_up(_end, _rim.visible)


func _describe(at: int) -> void:
	var county := Atlas.county_of(at)
	var state := realm.counties[county]
	var where: Dictionary = Atlas.COUNTIES[county]
	var lines := PackedStringArray()
	lines.append("%s, %s" % [Atlas.name_of(at), where["name"]])
	lines.append("%s holds this hundred%s" % [_holder(realm.holder(at)), ", and the castle" if Atlas.is_castle(at) and realm.holder(at) != Faction.NOBODY else ""] if realm.holder(at) != Faction.NOBODY else "Independent%s" % (" castle" if Atlas.is_castle(at) else ""))
	if realm.hundreds[at].lair == "" or realm.holder(at) != Faction.NOBODY:
		lines.append(Order.describe(realm.hundreds[at]))
	if realm.creature_at(at):
		lines.append("The %s has its lair here" % Rules.CREATURES[realm.creature_at(at)]["title"].to_lower())
	for told: String in [Waters.describe(at), Roads.describe(at)]:
		if told:
			lines.append(told)
	for threat in realm.threats:
		if threat["at"] == at:
			var leader := ChosenPlans.leader_against(realm, at) if threat["by"] == Faction.FOE else null
			lines.append("%s will attack this week%s: %d%% to fall" % [_holder(threat["by"]), ", led by %s" % leader.known_as() if leader else "", roundi(Attacks.chance_to_fall(realm, at, threat["by"]) * 100)])
	for who in ChosenPlans.living(realm):
		if who.at == at and who.errand != Chosen.Errand.LEAD and ChosenPlans.is_seen(realm, who):
			lines.append("%s is %s" % [who.title if who.met else "One of the Foe's wizards", "passing through" if who.is_travelling() else "here" if who.errand != Chosen.Errand.WORK else "at work here, corrupting %s" % where["name"]])
	if at != realm.home and realm.is_door(at):
		lines.append("Its hidden door leads to the college and your other castles, and takes a full week's march" + ("" if realm.has_lamp(at) else ". Rule the county, and the lamp will shine through it"))
	var light := realm.light_at(at)
	lines.append("%sThe lamp shelters %d here" % ["Hostile country: %d steps to enter. " % realm.toll(at) if realm.toll(at) > 1 else "", light])
	lines.append("")
	lines.append("%s: %s" % [where["name"], "ruled by %s" % _holder(state.ruler).to_lower() if state.ruler != Faction.NOBODY else "independent" if realm.held_by(Faction.NOBODY, county) == Atlas.HUNDREDS else "contested"])
	lines.append("People %d of 5, worth %d riches a week" % [where["people"], where["people"] * Realm.TAX])
	var drift := realm.drift(county)
	lines.append("Consent to your rule %d%%%s" % [roundi(state.consent), ", %+.1f a week" % drift if state.ruler == Faction.PLAYER else ""])
	if state.ruler == Faction.PLAYER and drift < 0.0:
		lines.append("They will rebel in about %d weeks" % ceili(state.consent / -drift))
	for side: Faction.Side in state.hatred:
		lines.append("They hate %s for their dead: %d%% less likely to fall to them" % [_holder(side).to_lower(), roundi(state.hatred[side] * Attacks.HATRED * 100.0)])
	if state.corruption >= 10.0:
		lines.append("%s: corruption %d%%" % [Realm.stage(state.corruption), roundi(state.corruption)])
	if state.guard:
		lines.append("Garrison level %d of 3" % state.guard)
	_about.text = "\n".join(lines)
	Trim.clear(_actions)
	_offer_orders(at)
	_offer_government(county)


func _holder(side: Faction.Side) -> String:
	return Faction.NAMES[side]


func _offer_retreat(at: int) -> void:
	var to := realm.refuge()
	if to >= 0:
		var threat: Dictionary = realm.threats.filter(func(each: Dictionary) -> bool: return each["at"] == at)[0]
		_button(_actions, "Retreat to %s (%d%% that %s falls)" % [Atlas.name_of(to), roundi(Attacks.chance_to_fall(realm, at, threat["by"]) * 100), Atlas.name_of(at)], func() -> void:
			realm.retreat()
			select(to))
	else:
		_button(_actions, "The college can't be abandoned" if at == realm.home else "Nowhere to retreat to", Callable())


## What the squad can do with a hundred.
func _offer_orders(at: int) -> void:
	if realm.band == null:
		return
	if at != realm.squad_at:
		var reach := realm.in_range()
		if at in reach:
			_button(_actions, "March here with %s" % realm.band.title(), func() -> void:
				realm.march(at)
				refresh())
		elif realm.is_too_dark(at):
			_button(_actions, "Too dark for %d: the lamp shelters only %d there" % [realm.party.size(), realm.light_at(at)], Callable())
		else:
			_button(_actions, "Too far for this week", Callable())
		return
	var defending := realm.must_defend()
	if realm.can_hunt():
		realm.hunting = true
		var hunt := realm.mission()
		var chance := realm.odds()
		realm.hunting = false
		_button(_actions, "Hunt down %s: %d of your wizards against %d" % [ChosenPlans.quarry(realm).known_as(), hunt.party.size(), hunt.count], func() -> void:
			realm.hunting = true
			fight())
		_button(_actions, "Settle the hunt without a battle (%d%% to win)" % roundi(chance * 100), func() -> void:
			realm.hunting = true
			realm.settle_battle()
			realm.save(AUTOSAVE)
			refresh())
	if defending or realm.can_attack():
		if realm.is_willing(at) and not defending:
			_button(_actions, "Ask them to join the college", func() -> void:
				realm.ask_allegiance()
				refresh())
		var about := realm.mission()
		_button(_actions, "%s: %d of your wizards against %d" % ["Defend" if defending else "Attack", mini(about.party.size(), Realm.MOST_IN_PARTY), about.count], fight)
		_button(_actions, "Settle it without a battle (%d%% to win)" % roundi(realm.odds() * 100), func() -> void:
			realm.settle_battle()
			realm.save(AUTOSAVE)
			refresh())
		if defending:
			_offer_retreat(at)


func _offer_government(county: int) -> void:
	if realm.counties[county].ruler != Faction.PLAYER or realm.ending:
		return
	var gift := _button(_actions, "Send gifts: %d riches for 20%% consent" % realm.gift_cost(county), func() -> void:
		realm.give_gift(county)
		refresh())
	gift.disabled = realm.riches < realm.gift_cost(county) or realm.counties[county].consent >= 100.0
	if realm.counties[county].guard < 3:
		var guard := _button(_actions, "Strengthen the garrison: %d riches" % realm.guard_cost(county), func() -> void:
			realm.add_guard(county)
			refresh())
		guard.disabled = realm.riches < realm.guard_cost(county)
	if county != Atlas.county_of(realm.home):
		_button(_actions, "Give up ruling %s" % Atlas.COUNTIES[county]["name"], func() -> void:
			_ask("Leave %s to rule itself? You lose its riches, but its people will trust you more." % Atlas.COUNTIES[county]["name"], {
				"Set it free": func() -> void:
					realm.set_free(county)
					refresh(),
				"Keep it": refresh}))


## The groups, then who is in the one with the player's attention, then who is
## at the college.
func _list_squad() -> void:
	Trim.clear(_squad)
	_squad_title.text = "Groups"
	for band in realm.bands:
		var carried := band.carried().size()
		var hurt := band.awake().size() - realm.fit(band.wizards).size()
		var about := "%s: %d%s, %s" % [band.title(), band.wizards.size(), _troubles(hurt, carried), "at the college" if band.at == realm.home else Atlas.name_of(band.at)]
		if band.steps > 0:
			about += ", %s left" % Words.count(band.steps, "step")
		var button := _button(_squad, ("▶ " if band == realm.band else "    ") + about, _turn_to.bind(band))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var idle := realm.at_college()
	if not realm.fit(idle).is_empty():
		_button(_squad, "Form a new group at the college", _form_group)
	var learning := realm.wizards.filter(func(wizard: Wizard) -> bool: return wizard.has_choices() or realm.should_study(wizard)).size()
	_button(_squad, "Character sheets (C)%s" % (": %d with something to learn" % learning if learning else ""), show_sheet)
	var events := _button(_squad, "Events (E)%s" % (": %d new" % realm.unread if realm.unread else ""), show_events)
	if realm.unread:
		events.add_theme_color_override("font_color", Color("ffd97a"))
	var changing := realm.can_change_party()
	if realm.band:
		_note(_squad, "%s, %d of %d%s" % [realm.band.title(), realm.party.size(), Realm.MOST_IN_PARTY, "" if changing else ". Change it at the college"])
		for wizard in realm.party:
			_wizard_button(wizard, true, changing)
		if not realm.band.carried().is_empty():
			_note(_squad, "Only the college's healers can wake those in a death coma. Carry them there. It is one step from any castle you hold")
		if changing and not realm.party.is_empty():
			_button(_squad, "Disband this group", func() -> void:
				realm.disband()
				refresh())
	if not idle.is_empty():
		_note(_squad, "At the college")
		for wizard in idle:
			_wizard_button(wizard, false, changing and wizard.is_fit() and realm.party.size() < Realm.MOST_IN_PARTY)
	var recruit := _button(_squad, "Find another wizard: %d riches" % Realm.RECRUIT_COST, func() -> void:
		realm.recruit()
		refresh())
	recruit.disabled = realm.riches < Realm.RECRUIT_COST


func _troubles(hurt: int, carried: int) -> String:
	var parts := PackedStringArray()
	if hurt:
		parts.append("%d hurt" % hurt)
	if carried:
		parts.append("%d carried" % carried)
	return " (%s)" % ", ".join(parts) if parts else ""


## What there is to add about a wizard: a long way home, or work at the
## college.
func _doing(wizard: Wizard, here: bool) -> String:
	if here and wizard.is_in_coma():
		return " once home"
	if realm.is_studying(wizard):
		return ", learning %s, %s left" % [Rules.ABILITIES[wizard.studying]["name"], Words.count(wizard.weeks_to_learn(wizard.studying), "week")]
	if realm.is_crafting(wizard):
		return ", making a %s, %s left" % [Items.of(wizard.crafting)["name"].to_lower(), Words.count(wizard.weeks_to_craft(wizard.crafting), "week")]
	return ", could learn a spell" if realm.should_study(wizard) else ", free to make something" if realm.could_craft(wizard) else ""


func _wizard_button(wizard: Wizard, here: bool, enabled: bool) -> void:
	var button := _button(_squad, "%s %s" % ["●" if here else "○", wizard.describe() + _doing(wizard, here)], func() -> void:
		realm.swap(wizard)
		refresh())
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.disabled = not enabled


func _put_question(question: Dictionary) -> void:
	var choices := {}
	for answer in Questions.answers(realm, question):
		if answer.allowed:
			choices[answer.label] = _answer.bind(answer.act)
	_ask(Questions.text(realm, question), choices)


func _answer(act: Callable) -> void:
	act.call()
	realm.save(AUTOSAVE)
	refresh()


func fight() -> void:
	realm.save(AUTOSAVE)
	Battle.prepare(realm.mission())
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo or realm == null:
		return
	match event.keycode:
		KEY_C:
			show_sheet()
		KEY_E:
			if _events.visible:
				_events.close()
			else:
				show_events()
		KEY_ESCAPE:
			if _events.visible:
				_events.close()
		KEY_SPACE:
			end_week()
		KEY_F5:
			if realm.save(SAVE):
				_news.text = "Game saved"
		KEY_F9:
			if FileAccess.file_exists(SAVE):
				_dialog.visible = false
				_events.visible = false
				_treaty.close()
				_begin_saved(SAVE)


# --- Pieces of the screen ---

func _ask(text: String, choices: Dictionary, wide := 520) -> void:
	_dialog_text.custom_minimum_size.x = wide
	_dialog_text.text = text
	Trim.clear(_dialog_buttons)
	for choice: String in choices:
		_button(_dialog_buttons, choice, func() -> void:
			_dialog.visible = false
			choices[choice].call())
	_dialog.visible = true
	_fit_dialog()


## No taller than its words need, once they have been laid out in lines.
func _fit_dialog() -> void:
	_dialog.reset_size()
	_dialog.set_anchors_and_offsets_preset(PRESET_CENTER)
	_dialog.position.x -= PANEL_WIDTH / 2.0


func _note(into: Container, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", Color("e6c27a"))
	into.add_child(label)


func _button(into: Container, text: String, act: Callable) -> Button:
	# The words come last, so that they are only laid out once.
	var button := Trim.choice("", act)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	into.add_child(button)
	button.text = text
	return button

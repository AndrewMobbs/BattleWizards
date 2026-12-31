extends CampaignTest
## The strategic screen itself.

var view: RealmView

func before() -> void:
	super()
	clear_shelf()
	Realm.current = realm
	view = load("res://scenes/realm.tscn").instantiate()
	tree.root.add_child(view)
	await tree.process_frame


func after() -> void:
	view.queue_free()
	await tree.process_frame
	Realm.current = null
	clear_shelf()


func _press_space() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_SPACE
	event.pressed = true
	view._unhandled_key_input(event)


func test_a_double_press_ends_one_week() -> void:
	_press_space()
	check(realm.week == 2 and view.is_week_passing() and view._end.disabled, "the week ends, and the button rests")
	_press_space()
	check(realm.week == 2, "a second press doesn't skip the next week")
	view.select(Atlas.borders[realm.home][0])
	check(view.map.selected == Atlas.borders[realm.home][0] and view._end.disabled, "the map can be used meanwhile")
	for i in 100000:
		if not view.is_week_passing():
			break
		await tree.process_frame
	check(not view.is_week_passing() and not view._end.disabled and not view._night.visible, "then the button is back")
	check(view._news.modulate == Color.WHITE and view._heading.modulate == Color.WHITE, "and the light has settled")
	realm.threats.clear()
	realm.questions.clear()
	_press_space()
	check(realm.week == 3, "and the next week can end")
	view._begin(Realm.create(2))
	check(not view.is_week_passing() and not view._end.disabled, "another game doesn't wait for this one")


## An untouched map shouldn't keep the graphics card busy.
func test_nothing_moves_on_an_untouched_map() -> void:
	check(OS.low_processor_usage_mode, "only frames with something new in them are drawn")
	view.show_sheet()
	var figures := view.sheet.find_children("*", "AnimationPlayer", true, false)
	check(figures.size() == 1 and figures[0].active, "the figure on the character sheet breathes")
	view.sheet.close()
	check(not figures[0].active, "but not once the book is closed")
	var rim := Trim.rim(Button.new())
	var button := rim.get_parent()
	view.add_child(button)
	check(not rim.is_processing(), "a hidden rim doesn't shimmer")
	rim.patience = 0.1
	rim.show()
	check(rim.is_processing(), "one that is shown does")
	await tree.create_timer(rim.patience + GiltRim.BETWEEN + 1.0).timeout
	check(not rim.is_processing(), "until the player has been still for a while")
	rim.get_viewport().push_input(InputEventMouseMotion.new())
	check(rim.is_processing(), "and again when the mouse moves")
	button.queue_free()
	tree.root.remove_child(view)
	check(not OS.low_processor_usage_mode, "a battle draws every frame")
	tree.root.add_child(view)


## Nor should the opening screen, however long it is left open.
func test_nothing_moves_on_the_opening_screen() -> void:
	var rims := view.find_children("*", "GiltRim", true, false)
	for rim: GiltRim in rims:
		rim.show()
	var tweens := tree.get_processed_tweens()
	view.menu.put_away()
	check(view.menu.opening.visible and rims and rims.all(func(rim: GiltRim) -> bool: return not rim.is_processing()), "nothing shimmers behind it")
	check(tree.get_processed_tweens().all(func(tween: Tween) -> bool: return tween in tweens), "and nothing on it begins to move")


func _choices() -> Array:
	return view._dialog_buttons.get_children().filter(func(button: Node) -> bool: return not button.is_queued_for_deletion()).map(func(button: Node) -> String: return button.text)


func test_a_damaged_game_says_so() -> void:
	check(Shelf.save(realm), "a week can be saved")
	var path := Shelf.wars()[0].entries[0].path
	FileAccess.open(path, FileAccess.WRITE).store_var({"version": SavedGame.VERSION})
	view.menu.load_from(path)
	check(view._dialog.visible and "damaged" in view._dialog_text.text and _choices() == [GameMenu.TO_LOAD], "the player is told why a game can't be opened, and can choose another")


func test_a_failed_save_is_shown() -> void:
	# A file where the folder should go.
	Shelf.folder = "user://test_in_the_way"
	FileAccess.open(Shelf.folder, FileAccess.WRITE).store_string("in the way")
	view.menu.autosave()
	view.refresh()
	check(GameMenu.UNSAVED in view._news.text, "the player is told that the game can't be saved")
	view.fight(realm.mission())
	check("Fight without saving" in _choices(), "and is asked before a battle that couldn't be saved")
	DirAccess.remove_absolute(Shelf.folder)
	view.menu.autosave()
	view.refresh()
	check(GameMenu.UNSAVED not in view._news.text, "until it can be again")
	clear_shelf()
	DirAccess.remove_absolute(Shelf.folder)


func test_saving_a_week_again_asks_first() -> void:
	view.menu.save()
	check(not view._dialog.visible and Shelf.has_week(realm), "a week is saved under its number")
	realm.riches += 7
	view.menu.save()
	check(view._dialog.visible and "Week 1 of the " in view._dialog_text.text, "a second time asks before the first is lost")
	check(Shelf.wars()[0].entries[0].about["riches"] == realm.riches - 7, "and nothing happens until then")
	view.menu.save(true)
	check(Shelf.wars()[0].entries[0].about["riches"] == realm.riches, "but it can be saved over")


func test_leaving_and_coming_back() -> void:
	realm.week = 4
	view.menu.autosave()
	view.menu.put_away()
	check(view.realm == null and Realm.current == null and view.menu.opening.visible, "the campaign can be left for the opening screen")
	for frame in 2:
		await tree.process_frame
	check(view.menu.opening.fits(), "and all that it offers can be seen")
	view.menu.saved_games.open()
	view.menu.saved_games.chosen.emit(Shelf.newest(Shelf.wars()))
	check(view.realm != null and view.realm.week == 4 and view.realm.war == realm.war and not view.menu.is_open(), "and gone on with")
	view.menu.start_again()
	check(view.menu.history.visible and view.realm.week == 1 and view.realm.war != realm.war, "a new war has a name of its own, and begins with its book")
	for page in History.of(view.realm).size() + 1:
		view.menu.history.turn(1)
	check(not view.menu.history.visible and view.menu.dealing.visible, "which closes after the last page, and the cards are next")


## Each war has a name and a story of its own, and they are not equally long.
func test_the_book_fits_its_pages() -> void:
	var book := view.menu.history
	var cause := History.CHAPTERS.size() + 1
	for name: String in War.CAUSES:
		realm.war = name
		for at: int in range(cause + 2) if name == War.CAUSES.keys()[0] else [0, cause]:
			book.open(realm, at)
			for frame in 2:
				await tree.process_frame
			check(book.fits(), "%s fits on opening %d" % [name, at])


## Their drawings are found by name, so nothing else notices when one is gone.
func test_everything_on_the_land_can_be_drawn() -> void:
	var chart := Chart.new(view.map)
	var drawn := {}
	for mark in view.map.marks_on_land():
		drawn[mark["draw"]] = true
	for what: String in drawn:
		check(chart.has_method(what), "the map can draw a %s" % what)
	check(drawn.has("castle") and drawn.has("college") and drawn.has("peak"), "with castles, the college and mountains")


func test_sheets_open_without_a_group() -> void:
	while realm.groups.band:
		realm.groups.disband()
	view.refresh()
	check(realm.groups.all.is_empty() and realm.groups.at_college().size() == realm.wizards.size(), "everybody is at the college")
	view.show_sheet()
	check(view.sheet.visible and view.sheet.wizards.size() == realm.wizards.size(), "and all of their sheets can be read")


## Everything that the screen says, on buttons and beside them.
func _said() -> String:
	var said := PackedStringArray()
	for kind: String in ["Label", "Button"]:
		for part in view.find_children("*", kind, true, false):
			if not part.is_queued_for_deletion():
				said.append(part.text)
	return "\n".join(said)


## Fighting bandits is a favour to a county, and fighting its Reeve is not.
func test_the_player_is_told_whom_they_would_fight() -> void:
	const BANDITS := 55
	const REEVE := 57
	view.select(BANDITS)
	check("in the hands of bandits" in _said(), "it is known from afar where the bandits are")
	view.select(REEVE)
	check("guarded by the Reeve's men" in _said(), "and where there is a Reeve")
	realm.groups.squad_at = BANDITS
	view.select(BANDITS)
	check("against %d bandits" % realm.garrison(BANDITS) in _said(), "an attack on bandits says so")
	realm.groups.squad_at = REEVE
	view.select(REEVE)
	check("against %d of the Reeve's men" % realm.garrison(REEVE) in _said(), "and so does one on the Reeve")
	realm.take(REEVE, HUNTERS)
	view.refresh()
	check("against %d witchfinders" % realm.garrison(REEVE) in _said(), "or on the witchfinders")
	realm.take(REEVE, FOE)
	view.refresh()
	check("of the Foe's people" in _said(), "or on the Foe")
	var lair: int = range(72).filter(func(at: int) -> bool: return realm.creature_at(at) == "draugr")[0]
	realm.groups.squad_at = lair
	view.select(lair)
	check("against %d draugar" % Beings.pack_size("draugr", realm.mission().count) in _said(), "creatures are counted as they are")
	for at in range(72):
		if realm.hundreds[at].land and realm.holder(at) == NOBODY and realm.creature_at(at) == "":
			check("Reeve" not in CountySheet.hold_of(realm, at), "the north and west have leaders of their own")


func test_a_defender_is_told_who_is_coming() -> void:
	realm.threats.assign([{"at": realm.home, "by": HUNTERS}])
	realm.groups.squad_at = realm.home
	view.select(realm.home)
	check("Defend: " in _said() and "%d witchfinders" % realm.mission().count in _said(), "the attackers are named")


func test_only_debug_mode_offers_test_games() -> void:
	var was := DebugMode.on
	for on: bool in [false, true]:
		DebugMode.on = on
		view.menu.show_opening()
		var offered := view.menu.opening.find_children("*", "Button", true, false).map(func(button: Button) -> String: return button.text)
		check("New game" in offered and ("A single battle" in offered) == on, "a single battle is only for testing")
		check(offered.any(func(words: String) -> bool: return words.begins_with("Test game")) == on, "and so is a test game")
	DebugMode.on = was

extends CampaignTest
## The strategic screen itself.

var view: RealmView
## The player's own saved weeks, which ending one here would write over.
var _kept := {}


func before() -> void:
	super()
	for path in _autosaves():
		if FileAccess.file_exists(path):
			_kept[path] = FileAccess.get_file_as_bytes(path)
	Realm.current = realm
	view = load("res://scenes/realm.tscn").instantiate()
	tree.root.add_child(view)
	await tree.process_frame


func after() -> void:
	view.queue_free()
	await tree.process_frame
	Realm.current = null
	for path in _autosaves():
		if path in _kept:
			FileAccess.open(path, FileAccess.WRITE).store_buffer(_kept[path])
		elif FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _autosaves() -> PackedStringArray:
	return [RealmView.AUTOSAVE, SavedGame.spare(RealmView.AUTOSAVE, 1), SavedGame.spare(RealmView.AUTOSAVE, 2)]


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


func _choices() -> Array:
	return view._dialog_buttons.get_children().filter(func(button: Node) -> bool: return not button.is_queued_for_deletion()).map(func(button: Node) -> String: return button.text)


func test_a_damaged_week_offers_the_one_before() -> void:
	for week: int in [5, 6]:
		realm.week = week
		realm.save(RealmView.AUTOSAVE, SavedGame.SPARES)
	FileAccess.open(RealmView.AUTOSAVE, FileAccess.WRITE).store_var({"version": SavedGame.VERSION})
	view._begin_saved(RealmView.AUTOSAVE)
	check(view._dialog.visible and "damaged" in view._dialog_text.text, "the player is told why a game can't be opened")
	check(_choices() == ["Go back to an earlier save, in week 5", "New game"], "and can go back to the week before")


func test_a_failed_save_is_shown() -> void:
	# A folder where the file should go.
	DirAccess.make_dir_absolute(RealmView.AUTOSAVE + ".new")
	view._autosave()
	view.refresh()
	check(RealmView.UNSAVED in view._news.text, "the player is told that the game can't be saved")
	view.fight(realm.mission())
	check("Fight without saving" in _choices(), "and is asked before a battle that couldn't be saved")
	DirAccess.remove_absolute(RealmView.AUTOSAVE + ".new")
	view._autosave()
	view.refresh()
	check(RealmView.UNSAVED not in view._news.text, "until it can be again")


## Their drawings are found by name, so nothing else notices when one is gone.
func test_everything_on_the_land_can_be_drawn() -> void:
	var chart := Chart.new(view.map)
	var drawn := {}
	for mark in view.map.marks_on_land():
		drawn[mark["draw"]] = true
	for what: String in drawn:
		check(chart.has_method(what), "the map can draw a %s" % what)
	check(drawn.has("castle") and drawn.has("college") and drawn.has("peak"), "with castles, the college and mountains")

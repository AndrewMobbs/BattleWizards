extends CampaignTest
## The strategic screen itself.

var view: RealmView
## The player's own saved week, which ending one here would write over.
var _kept := PackedByteArray()


func before() -> void:
	super()
	_kept = FileAccess.get_file_as_bytes(RealmView.AUTOSAVE) if FileAccess.file_exists(RealmView.AUTOSAVE) else PackedByteArray()
	Realm.current = realm
	view = load("res://scenes/realm.tscn").instantiate()
	tree.root.add_child(view)
	await tree.process_frame


func after() -> void:
	view.queue_free()
	await tree.process_frame
	Realm.current = null
	if _kept.is_empty():
		DirAccess.remove_absolute(RealmView.AUTOSAVE)
	else:
		FileAccess.open(RealmView.AUTOSAVE, FileAccess.WRITE).store_buffer(_kept)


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

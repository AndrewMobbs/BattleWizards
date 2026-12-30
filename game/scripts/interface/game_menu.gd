class_name GameMenu
extends Control
## Everything about a campaign that isn't playing it: the opening screen, new wars
## with the book and the cards that they begin with, and saving and loading. The county map says which
## campaign is played, and asks the player whatever this needs to know.

## Someone wants to play this one.
signal begun(realm: Realm)
## Back to the map, which may have questions of its own.
signal returned
## A new war has its first wizards, who each have something to choose.
signal gathered
## The campaign has been left for the opening screen.
signal left
## Something to ask the player, with the answers and what each does.
signal asked(text: String, choices: Dictionary)
## Something to tell them.
signal told(text: String)

const UNSAVED := "The game can't be saved. Is the disk full?"
const TO_LOAD := "Load a game"

## What is being played, or null on the opening screen.
var realm: Realm
## Whether the last attempt to keep the campaign failed.
var unsaved := false
var opening := OpeningScreen.new()
var saved_games := SavedGamesPage.new()
var history := HistoryPage.new()
var dealing := DealingPage.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for page: Control in [opening, history, dealing, saved_games]:
		add_child(page)
	history.closed.connect(_put_away_history)
	dealing.dealt.connect(_gather)
	dealing.prepared.connect(func() -> void: history.is_held = false)
	saved_games.chosen.connect(func(entry: Shelf.Entry) -> void: load_from(entry.path))
	saved_games.closed.connect(_put_away_saved_games)


## Whether any of its pages is in front of the map.
func is_open() -> bool:
	return opening.visible or history.visible or dealing.visible or saved_games.visible


## Turns to a campaign, and away from everything else.
func play(with: Realm) -> void:
	realm = with
	unsaved = false
	for page: Control in [opening, history, dealing, saved_games]:
		page.visible = false


# --- Starting ---

func show_opening() -> void:
	realm = null
	Shelf.take_in_old()
	var last := Shelf.newest(Shelf.wars())
	var choices := {}
	if last:
		choices["Continue"] = load_from.bind(last.path)
	choices["New game"] = start_again
	choices[TO_LOAD] = show_saved_games if last else Callable()
	if DebugMode.on:
		choices["Test game, with all %d wizards" % College.everyone()] = func() -> void: begun.emit(Shelf.begin_war(true))
		choices["A single battle"] = func() -> void: get_tree().change_scene_to_file("res://scenes/main.tscn")
	choices["Quit"] = get_tree().quit
	opening.open(choices, "%s, week %d" % [last.about["war"], last.week] if last else "")


## A new war, and the book about it. The cards come after that.
func start_again() -> void:
	begun.emit(Shelf.begin_war())
	dealing.prepare(realm.rng.seed)
	history.is_held = not dealing.is_prepared()
	history.open(realm)


## The first time, the wizards are dealt next.
func _put_away_history() -> void:
	if realm.college.is_empty():
		dealing.open()
	else:
		returned.emit()


func _gather(names: Array[String]) -> void:
	realm.college.open(names)
	returned.emit()
	gathered.emit()


func load_from(path: String) -> void:
	var saved := Realm.load_from(path)
	if saved:
		begun.emit(saved)
	else:
		asked.emit(SavedGame.trouble, {TO_LOAD: show_saved_games})


func show_saved_games() -> void:
	saved_games.open()


## Back to whatever was behind the list, which may have changed.
func _put_away_saved_games() -> void:
	if realm:
		returned.emit()
	else:
		show_opening()


# --- While playing ---

func show_menu() -> void:
	asked.emit("%s, week %d" % [realm.war, realm.week], {
		"Back to the map": returned.emit,
		"Save this week (%s)" % Keys.written(Keys.COUNTY_MAP["save"]): save,
		"%s (%s)" % [TO_LOAD, Keys.written(Keys.COUNTY_MAP["load"])]: show_saved_games,
		"Read how the war began": history.open.bind(realm),
		"Leave for the opening screen": _leave.bind(put_away),
		"Quit": _leave.bind(get_tree().quit)})


## Keeps the campaign as it is now. Everything that changes it for good ends here.
func autosave() -> void:
	unsaved = not Shelf.autosave(realm)


## Saves this week under its number, and asks before that writes over an older one.
func save(is_sure := false) -> void:
	var week := "Week %d of %s" % [realm.week, War.in_a_sentence(realm.war)]
	if Shelf.has_week(realm) and not is_sure:
		asked.emit("%s is already saved. Save over it?" % week, {"Save over it": save.bind(true), "Leave it as it was": returned.emit})
		return
	var is_saved := Shelf.save(realm)
	returned.emit()
	told.emit("%s is saved" % week if is_saved else UNSAVED)


## Keeps the campaign first. One that is over was kept when it ended, and the game
## from before that is worth more than another like it.
func _leave(go: Callable) -> void:
	if realm.ending == "":
		autosave()
	if unsaved:
		asked.emit(UNSAVED, {"Stay": returned.emit, "Leave without saving": go})
	else:
		go.call()


func put_away() -> void:
	left.emit()
	show_opening()

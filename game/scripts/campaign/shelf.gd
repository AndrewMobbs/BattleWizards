class_name Shelf
extends RefCounted
## Where saved games are kept. Each war has a folder of its own, with the game as it
## was last kept by itself, the one before that, and every week that the player has
## saved. So a new war never writes over an old one.

enum Kind { LATEST, PREVIOUS, WEEK }

const LATEST := "latest.realm"
const PREVIOUS := "previous.realm"
const WEEK := "week_%d.realm"
const PLAYERS := "user://wars"
## Where games were kept when there was room for only one, each with two from before
## it: as they are kept by themselves, and by the player.
const OLD := {"autosave.realm": LATEST, "autosave.realm.1": PREVIOUS, "autosave.realm.2": "", "saved.realm": "", "saved.realm.1": "", "saved.realm.2": ""}
const OLD_PLACE := "user://"

## The tests keep theirs elsewhere, so that they never touch the player's.
static var folder := PLAYERS


## One saved game, and what SavedGame.glance says of it.
class Entry:
	var path := ""
	var kind := Kind.WEEK
	var week := 0
	## When it was saved, in seconds since 1970.
	var saved := 0
	var about := {}
	## Why it can't be read, or empty.
	var trouble := ""


	## What it is called among the others of its war.
	func title() -> String:
		match kind:
			Kind.LATEST: return "Latest autosave"
			Kind.PREVIOUS: return "Previous autosave"
		return "Week %d" % week


## The saved games of one war, the ones that are kept by themselves first and then
## the latest week.
class Series:
	var title := ""
	var entries: Array[Entry] = []


	func latest() -> int:
		return entries.map(func(entry: Entry) -> int: return entry.saved).max()


# --- Saving ---

## Keeps a game by itself, and the one that was kept before it.
static func autosave(realm: Realm) -> bool:
	return _make_room(realm) and realm.save(_place(realm, LATEST), _place(realm, PREVIOUS))


## Saves a game because the player asked, under the number of its week.
static func save(realm: Realm) -> bool:
	return _make_room(realm) and realm.save(_place(realm, WEEK % realm.week))


## Whether the player has already saved this week of this war.
static func has_week(realm: Realm) -> bool:
	return FileAccess.file_exists(_place(realm, WEEK % realm.week))


static func _place(realm: Realm, name: String) -> String:
	return _folder_of(realm.war, realm.rng.seed).path_join(name)


## Two wars can have the same name, if there are enough of them.
static func _folder_of(war: String, from_seed: int) -> String:
	return folder.path_join("%s_%d" % [war.to_lower().replace("'", "").replace(" ", "_"), from_seed])


static func _make_room(realm: Realm) -> bool:
	return DirAccess.make_dir_recursive_absolute(_place(realm, "").trim_suffix("/")) == OK


# --- Finding them again ---

## Every war that has a saved game, the one played last first.
static func wars() -> Array[Series]:
	var found: Array[Series] = []
	for name in DirAccess.get_directories_at(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray():
		var series := _read_series(name)
		if series.entries:
			found.append(series)
	found.sort_custom(func(a: Series, b: Series) -> bool: return a.latest() > b.latest())
	return found


static func _read_series(name: String) -> Series:
	var series := Series.new()
	# What it's called if none of its games can be read.
	series.title = name.rsplit("_", true, 1)[0].capitalize()
	for file in DirAccess.get_files_at(folder.path_join(name)):
		if not file.ends_with(".realm"):
			continue
		var entry := Entry.new()
		entry.path = folder.path_join(name).path_join(file)
		entry.kind = Kind.LATEST if file == LATEST else Kind.PREVIOUS if file == PREVIOUS else Kind.WEEK
		entry.saved = FileAccess.get_modified_time(entry.path)
		entry.about = SavedGame.glance(entry.path)
		entry.trouble = SavedGame.trouble
		entry.week = entry.about.get("week", file.to_int())
		if entry.about:
			series.title = entry.about["war"]
		series.entries.append(entry)
	series.entries.sort_custom(func(a: Entry, b: Entry) -> bool: return a.week > b.week if a.kind == b.kind else a.kind < b.kind)
	return series


## The game that was saved last, of those that can be read, or null.
static func newest(of: Array[Series]) -> Entry:
	var best: Entry
	for series in of:
		for entry in series.entries:
			if entry.trouble == "" and (best == null or entry.saved > best.saved or entry.saved == best.saved and entry.kind < best.kind):
				best = entry
	return best


static func delete(entry: Entry) -> bool:
	var done := DirAccess.remove_absolute(entry.path) == OK
	var home := entry.path.get_base_dir()
	if DirAccess.get_files_at(home).is_empty():
		DirAccess.remove_absolute(home)
	return done


# --- New wars and old games ---

## Begins a war with a name that no saved game has, if there is one left. It has
## everyone, or else nobody until their cards are dealt.
static func begin_war(with_everyone := false) -> Realm:
	var taken := wars().map(func(series: Series) -> String: return series.title)
	var realm: Realm
	for attempt in 30:
		realm = Realm.create(randi() % 1000000, with_everyone, taken, not with_everyone)
		if realm.war not in taken:
			break
	return realm


## Moves games from before each war had a folder into theirs. What can't be read, or
## is there already, is left where it was.
static func take_in_old(from := OLD_PLACE) -> void:
	# Tests and bots keep theirs elsewhere, and must leave the player's where they are.
	if from == OLD_PLACE and folder != PLAYERS:
		return
	for name: String in OLD:
		var path := from.path_join(name)
		var about := SavedGame.glance(path) if FileAccess.file_exists(path) else {}
		if about.is_empty():
			continue
		var home := _folder_of(about["war"], about["seed"])
		var to := home.path_join(OLD[name] if OLD[name] else WEEK % about["week"])
		if not FileAccess.file_exists(to) and DirAccess.make_dir_recursive_absolute(home) == OK:
			DirAccess.rename_absolute(path, to)

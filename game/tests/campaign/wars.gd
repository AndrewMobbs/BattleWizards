extends CampaignTest
## What each war is called, the book about it, and where its saved games are kept.


func before() -> void:
	super()
	clear_shelf()


func after() -> void:
	clear_shelf()


func test_wars_are_named_after_the_first_blow() -> void:
	var names := {}
	for game in 40:
		var other := Realm.create(game)
		names[other.war] = true
		check(War.first_blow(other) >= 0 and War.place_of(other.war) == War.first_blow(other), "%s begins where the Foe strikes first" % other.war)
	check(names.size() > 12, "and there are many of them")
	check(Realm.create(1).war == realm.war, "the same game has the same war")
	check(Realm.create(1, false, [realm.war]).war != realm.war, "unless that name is taken")
	# Wherever the Foe could strike first has names to choose from.
	for at in realm.hundreds.size():
		if Attacks.wants(realm, FOE, at):
			check(War.CAUSES.values().filter(func(cause: Dictionary) -> bool: return cause["at"] == Atlas.name_of(at)).size() >= 3, "%s has given its name to a few wars" % Atlas.name_of(at))
	for name: String in War.CAUSES:
		check(name.begins_with("The ") and War.place_of(name) >= 0, "%s was fought over somewhere" % name)


func test_the_book_can_be_written() -> void:
	for name: String in War.CAUSES:
		realm.war = name
		var chapters := History.of(realm)
		for chapter in chapters:
			check(not "%" in "".join(chapter.first + chapter.second), "every gap in it is filled")
			check(chapter.picture == "" or ResourceLoader.exists("res://interface/woodcuts/%s.webp" % chapter.picture), "every woodcut is there")
		check(War.first_blow(History.at_first(realm)) == War.place_of(name), "and its map shows where the war began")
	for who: String in Chosen.FIVE:
		check(not who in str(History.CHAPTERS, History.CAUSE, History.NOW, War.CAUSES), "it doesn't say who %s is" % who)


func test_two_games_are_kept_by_themselves() -> void:
	for week: int in [1, 2, 3]:
		realm.week = week
		check(Shelf.autosave(realm), "a game can be kept")
	check(Shelf.autosave(realm), "and kept again")
	realm.week = 2
	check(Shelf.save(realm), "a week can be saved")
	realm.week = 12
	Shelf.save(realm)
	var wars := Shelf.wars()
	check(wars.size() == 1 and wars[0].title == realm.war, "they are all under the name of the war")
	check(wars[0].entries.map(func(entry: Shelf.Entry) -> String: return entry.title()) == ["Latest autosave", "Previous autosave", "Week 12", "Week 2"], "and each has its own")
	check(wars[0].entries.map(func(entry: Shelf.Entry) -> int: return entry.week) == [3, 2, 12, 2], "keeping the same game twice doesn't lose the one before")
	Shelf.autosave(Realm.create(2))
	check(Shelf.wars().size() == 2, "another war is kept apart")


func test_what_the_list_says_is_so() -> void:
	realm.riches = 321
	Shelf.save(realm)
	var entry := Shelf.newest(Shelf.wars())
	var game := Realm.load_from(entry.path)
	check(entry.about["riches"] == 321 and entry.about["wizards"] == game.wizards.size() and entry.about["war"] == game.war, "it matches the game")
	check(entry.about["holders"] == game.hundreds.map(func(hundred: Hundred) -> int: return hundred.holder), "and its map")
	FileAccess.open(entry.path, FileAccess.WRITE).store_string("nonsense")
	entry = Shelf.wars()[0].entries[0]
	check(entry.trouble != "" and entry.week == 1 and Shelf.newest(Shelf.wars()) == null, "one that can't be read is listed, but not gone on with")
	check(Shelf.delete(entry) and Shelf.wars().is_empty(), "and can be thrown away")


## Games from before each war had a folder.
func test_old_games_are_taken_in() -> void:
	var from := "user://test_old_place_%d" % OS.get_process_id()
	DirAccess.make_dir_absolute(from)
	for name: String in ["autosave.realm", "autosave.realm.1", "saved.realm"]:
		DirAccess.copy_absolute("res://tests/saves/pr66.realm", from.path_join(name))
	FileAccess.open(from.path_join("saved.realm.1"), FileAccess.WRITE).store_string("nonsense")
	Shelf.take_in_old(from)
	var wars := Shelf.wars()
	check(wars.size() == 1 and wars[0].entries.size() == 3, "they are found among the rest")
	check(wars[0].title == Realm.load_from(wars[0].entries[0].path).war and wars[0].title in War.CAUSES, "under a name that they are given")
	check(DirAccess.get_files_at(from) == PackedStringArray(["saved.realm.1"]), "and one that can't be read stays where it was")
	DirAccess.remove_absolute(from.path_join("saved.realm.1"))
	DirAccess.remove_absolute(from)


## Going to the opening screen in a test must not touch the games of whoever runs it.
func test_the_players_games_are_left_alone() -> void:
	const THEIRS := "user://saved.realm"
	if FileAccess.file_exists(THEIRS):
		Shelf.take_in_old()
	else:
		DirAccess.copy_absolute("res://tests/saves/pr66.realm", THEIRS)
		Shelf.take_in_old()
		check(FileAccess.file_exists(THEIRS) and DirAccess.remove_absolute(THEIRS) == OK, "it is where it was")
	check(Shelf.wars().is_empty(), "and nothing is taken from them")

class_name SavedGame
extends RefCounted
## Writes a campaign to a file and reads it back.
##
## Hundreds, counties, wizards and the Foe's chosen are saved whole: each of
## their variables, under its own name. So a new variable is saved without doing
## anything here, and games from before it keep its default. But:
##
## - After renaming one, add the old name to RENAMED.
## - A new variable of the Realm itself has to be added to FIELDS, and one of its
##   College to COLLEGE_FIELDS.
## - What a variable holds is saved too. The ids of classes, looks, abilities,
##   talents and items, and the numbers of Faction.Side, Hundred.Kind and
##   Chosen.Errand, must keep their meaning. So must the order of Atlas.COUNTIES
##   and their hundreds.
## - When the way of saving changes, add a step to _make_modern, and put a game
##   from before it in tests/saves.
## - When a kind of map changes, raise its `layout`, and nothing here.

## Raise this only when older versions of the game could no longer make sense of
## a new file, because they refuse it.
const VERSION := 2
## How many of the steps in _make_modern a game that is written now has had.
const WRITTEN := 9
## What has been in every game since the first, and its type.
const ALWAYS := {"rng": TYPE_ARRAY, "week": TYPE_INT, "riches": TYPE_INT, "hundreds": TYPE_ARRAY, "counties": TYPE_ARRAY, "wizards": TYPE_ARRAY, "bands": TYPE_ARRAY}
## Where a hundred has the plan that its damage was done to.
const PLAN := "plan"

## The variables of a Realm that are saved as they are. Bands and the rest below
## need more care.
const FIELDS := ["war", "week", "riches", "threats", "plots", "questions", "news", "ending", "won", "events", "unread", "keys_hidden", "chronicle", "annals", "home"]
## And of its College.
const COLLEGE_FIELDS := ["recruited", "store", "found", "known", "deck"]
const LISTS := ["hundreds", "counties", "wizards", "chosen"]

## What variables of each class were called in older games: {"old": "new"}, or
## {"old": ""} for one that has gone.
const RENAMED := {
	"hundreds": {"layout": "", PLAN: "", "mended": "", "broken": ""},
	"counties": {"consent": ""},
	"wizards": {},
	"chosen": {},
}

## Spells that came after wizards began to be saved with those they know. Nobody
## in an older game has learned them.
const SPELLS_SINCE := ["fylgja", "doppelganger", "raise_spirit", "flood", "will_o_the_wisp"]

## Why the last game couldn't be read, to tell the player, or empty.
static var trouble := ""


## Writes beside the old file and then replaces it, so that a crash halfway
## leaves the last good one. With `keep_as`, the game that was there before is kept
## under that name, unless nothing has changed since.
static func write(realm: Realm, path: String, keep_as := "") -> bool:
	var data := {"version": VERSION, "written": WRITTEN, "edition": edition(), "rng": [realm.rng.seed, realm.rng.state], "band": realm.groups.all.find(realm.groups.band),
			"bands": realm.groups.all.map(func(band: Band) -> Dictionary: return {"at": band.at, "steps": band.steps, "wizards": band.wizards.map(func(wizard: Wizard) -> int: return realm.wizards.find(wizard))})}
	for what: String in FIELDS:
		data[what] = realm.get(what)
	for what: String in COLLEGE_FIELDS:
		data[what] = realm.college.get(what)
	for list: String in LISTS:
		data[list] = realm.get(list).map(pack_hundred if list == "hundreds" else pack)
	var unfinished := path + ".new"
	var file := FileAccess.open(unfinished, FileAccess.WRITE)
	if file == null:
		return false
	var whole := file.store_var(data)
	file.close()
	if not whole:
		return false
	if keep_as and FileAccess.file_exists(path) and FileAccess.get_md5(path) != FileAccess.get_md5(unfinished):
		DirAccess.rename_absolute(path, keep_as)
	return DirAccess.rename_absolute(unfinished, path) == OK


## Which version of Battle Wizards this is, as play.cmd noted it, or nothing.
static func edition() -> String:
	return FileAccess.get_file_as_string("res://version.txt").strip_edges() if FileAccess.file_exists("res://version.txt") else ""


## Reads a game, or returns null and puts the reason in `trouble`.
static func read(path: String) -> Realm:
	var data := _read_data(path)
	return null if data.is_empty() else _make(data)


## What a list of saved games says about one, which is much quicker than reading all
## of it: its war, and the seed that tells it from another of the same name, the
## week, riches, wizards and who holds each hundred. Empty if it can't be read, with
## the reason in `trouble`.
static func glance(path: String) -> Dictionary:
	var data := _read_data(path)
	if data.is_empty():
		return {}
	return {"war": data["war"], "seed": data["rng"][0], "week": data["week"], "riches": data["riches"], "wizards": data["wizards"].size(),
			"holders": data["hundreds"].map(func(hundred: Dictionary) -> int: return hundred.get("holder", Faction.NOBODY)), "won": data.get("won", false), "ending": data.get("ending", "")}


## All that a file holds, brought up to date and checked, or nothing.
static func _read_data(path: String) -> Dictionary:
	trouble = "That game can't be read."
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var data: Variant = file.get_var()
	if not data is Dictionary or not data.get("version") is int:
		return {}
	if data["version"] > VERSION:
		trouble = "That game was saved by a newer version. Update Battle Wizards to play it."
		return {}
	_make_modern(data)
	var missing := _missing(data)
	if missing:
		trouble = "That game is damaged: its %s can't be read." % missing
		return {}
	if data.get("war", "") == "":
		# From before wars had names.
		data["war"] = War.of_old(data["rng"][0])
	trouble = ""
	return data


# --- Older games ---

## Every change to the way of saving, oldest first. Each brings the data of a game
## from before it up to date, and does nothing to one that has it already. Add new
## ones at the end and raise WRITTEN. From there on `written` says which a game has
## had. Before that, only what is missing from it does.
static func _make_modern(data: Dictionary) -> void:
	var steps: Array[Callable] = [_since_several_bands, _since_the_college_is_a_castle, _since_rafe, _since_gunnar, _since_the_cards, _since_spells_are_spread_out, _since_the_fylgjur, _since_materials_come_back, _since_monsters_come_back]
	for i in range(clampi(data.get("written", 0), 0, steps.size()), steps.size()):
		steps[i].call(data)


## There used to be only one group.
static func _since_several_bands(data: Dictionary) -> void:
	if "bands" not in data and "party" in data:
		data["bands"] = [{"at": data.get("squad_at"), "steps": data.get("steps"), "wizards": data["party"]}]


## The college used to hide in Nant Gwyllt, and the castle of Caer Luan was an
## ordinary one. The college moves there if it still holds that castle, with
## whoever is at home and any attack on it. If not, it stays where it was.
static func _since_the_college_is_a_castle(data: Dictionary) -> void:
	const NANT_GWYLLT := 9
	const CAER_LUAN := 6
	if "home" in data:
		return
	data["home"] = NANT_GWYLLT
	# What is missing or damaged is for _missing to find.
	var hundreds: Variant = data.get("hundreds")
	if not hundreds is Array or hundreds.size() <= NANT_GWYLLT or not hundreds[CAER_LUAN] is Dictionary or hundreds[CAER_LUAN].get("holder") != Faction.PLAYER or data.get("ending", ""):
		return
	data["home"] = CAER_LUAN
	hundreds[CAER_LUAN]["style"] = "college"
	for marks: String in ["ruined", "worn", "blows", "burnt", "mounds", "swamps", "scorches"]:
		hundreds[CAER_LUAN].erase(marks)
	for band: Variant in data["bands"] if data.get("bands") is Array else []:
		if band is Dictionary and band.get("at") == NANT_GWYLLT:
			band["at"] = CAER_LUAN
	for list: String in ["threats", "plots"]:
		if not data.get(list) is Array:
			continue
		var attacks: Array = data[list]
		var is_attacked := attacks.any(func(attack: Dictionary) -> bool: return attack["at"] == CAER_LUAN)
		data[list] = attacks.filter(func(attack: Dictionary) -> bool: return not is_attacked or attack["at"] != NANT_GWYLLT)
		for attack: Dictionary in data[list]:
			if attack["at"] == NANT_GWYLLT:
				attack["at"] = CAER_LUAN


## One of the augurs had another name, and spied for kings, whom nobody has now. The
## name is in the lists of who is known and in the news, so it is changed wherever it is.
static func _since_rafe(data: Dictionary) -> void:
	_reword(data, {"A spy for two kings at once, until the rooks told each about the other.": Wizard.PEOPLE["Rafe"]["story"], "Corbin": "Rafe"})


## Four of the sea witches used to look alike. Gudrun is a fisherman now, called
## Gunnar, and Senara is a selkie. Whoever is named after them looks like them.
static func _since_gunnar(data: Dictionary) -> void:
	_reword(data, {"Came ashore in a barrel as a child, and has never explained it.": Wizard.PEOPLE["Senara"]["story"], "Gudrun": "Gunnar"})
	# What is missing or damaged is for _missing to find.
	for packed: Variant in data["wizards"] if data.get("wizards") is Array else []:
		if not packed is Dictionary:
			continue
		for name: String in ["Gunnar", "Senara"]:
			if str(packed.get("title")).begins_with(name):
				packed["look"] = Wizard.PEOPLE[name]["look"]


## Everyone arrives as a beginner now, so these three can't have been at the college before.
static func _since_the_cards(data: Dictionary) -> void:
	_reword(data, {
		"Finished the college's last course. Has not cast a shadow since, and does not discuss it.": Wizard.PEOPLE["Doctor Vane"]["story"],
		"Blind from birth, and has read every book in the college. The raven turns the pages.": Wizard.PEOPLE["Sibyl"]["story"],
		"Nobody at the college has seen what is under the mask, and one of them asked.": Wizard.PEOPLE["Hester"]["story"],
	})


## There used to be room for another spell at every level from 2 to 5. Whoever has more
## than there is room for now keeps them, with the one that they are learning. The oldest
## games don't say who knew what, so everyone there keeps all the room that they had.
## Talents came at every second level, so at an odd one they are a talent behind.
static func _since_spells_are_spread_out(data: Dictionary) -> void:
	# What is missing or damaged is for _missing to find.
	for packed: Variant in data["wizards"] if data.get("wizards") is Array else []:
		if not packed is Dictionary or not packed.get("class_id") in Beings.CLASSES:
			continue
		if packed.get("memorised") is Array:
			packed["least_room"] = packed["memorised"].size() + int(packed.get("studying", "") in Beings.spells_of(packed["class_id"]))
		else:
			packed["least_room"] = clampi(packed.get("level", 1), 1, 5) - 1
		if packed.get("level", 1) in [3, 5, 7, 9]:
			packed["picks"] = packed.get("picks", 0) + 1


## Druids used to panic animals. Whoever had learned that, or was learning it, has a
## fylgja for it.
static func _since_the_fylgjur(data: Dictionary) -> void:
	for list: String in ["wizards", "chosen"]:
		# What is missing or damaged is for _missing to find.
		for packed: Variant in data[list] if data.get(list) is Array else []:
			if not packed is Dictionary:
				continue
			_reword(packed, {"panic_beasts": "fylgja"})
			for by_spell: String in ["learned_at", "studied"]:
				if packed.get(by_spell) is Dictionary and "panic_beasts" in packed[by_spell]:
					packed[by_spell]["fylgja"] = packed[by_spell]["panic_beasts"]
					packed[by_spell].erase("panic_beasts")


## Materials used to stay paid for when a wizard changed to making something else.
## Now they are given back at once, so whoever had put something aside is owed them.
static func _since_materials_come_back(data: Dictionary) -> void:
	# What is missing or damaged is for _missing to find.
	if not data.get("riches") is int:
		return
	for packed: Variant in data["wizards"] if data.get("wizards") is Array else []:
		if not packed is Dictionary or not packed.get("crafted") is Dictionary:
			continue
		for id: Variant in packed["crafted"].keys():
			if id is String and id in Items.KINDS and Items.is_crafted(id) and id != packed.get("crafting", ""):
				data["riches"] += Items.of(id)["price"]
				if packed["crafted"][id] == 0:
					packed["crafted"].erase(id)


## Creatures used to be gone from a lair for good while somebody held it. Those that the
## college had beaten need as long as they would now, and those in counties that it has
## always held stir at different times, as in a new game.
static func _since_monsters_come_back(data: Dictionary) -> void:
	# What is missing or damaged is for _missing to find.
	if not data.get("hundreds") is Array or not data.get("rng") is Array or data["rng"].is_empty():
		return
	for i: int in data["hundreds"].size():
		var packed: Variant = data["hundreds"][i]
		if not packed is Dictionary or packed.get("lair", "") == "" or packed.get("holder") not in [Faction.PLAYER, Faction.WITCHFINDERS]:
			continue
		packed["emptied"] = data.get("annals") is Array and data["annals"].any(func(entry: Variant) -> bool: return entry is Dictionary and entry.get("what") == "monster" and entry.get("at") == i)
		packed["quiet"] = Monsters.REST.x if packed["emptied"] else Monsters.first_rest(hash(data["rng"][0]), i)


## Changes some words wherever they are in what was saved: {"old": "new"}.
static func _reword(saved: Variant, words: Dictionary) -> Variant:
	if saved is String:
		for old: String in words:
			saved = saved.replace(old, words[old])
	elif saved is Array:
		for i: int in saved.size():
			saved[i] = _reword(saved[i], words)
	elif saved is Dictionary:
		for key: Variant in saved:
			saved[key] = _reword(saved[key], words)
	return saved


## The first thing that every game has, and this one doesn't, or nothing.
static func _missing(data: Dictionary) -> String:
	for what: String in ALWAYS:
		if typeof(data.get(what)) != ALWAYS[what]:
			return what
	var fresh := Realm.new()
	for what: String in FIELDS + COLLEGE_FIELDS:
		if what in data and typeof(data[what]) != typeof((fresh.college if what in COLLEGE_FIELDS else fresh).get(what)):
			return what
	if data["rng"].size() != 2:
		return "rng"
	if data["hundreds"].size() != Atlas.COUNTIES.size() * Atlas.HUNDREDS:
		return "hundreds"
	if data["counties"].size() != Atlas.COUNTIES.size():
		return "counties"
	for list: String in LISTS:
		if not data.get(list, []).all(func(packed: Variant) -> bool: return packed is Dictionary):
			return list
	for band: Variant in data["bands"]:
		if not band is Dictionary or not band.get("at") is int or not band.get("steps") is int or not band.get("wizards") is Array:
			return "bands"
		if not band["wizards"].all(func(i: Variant) -> bool: return i is int):
			return "bands"
	return ""


static func _make(data: Dictionary) -> Realm:
	Atlas.survey()
	var realm := Realm.new()
	realm.rng.seed = data["rng"][0]
	realm.rng.state = data["rng"][1]
	realm.college.store.assign(Items.STORES)
	for what: String in FIELDS:
		if what in data:
			_put(realm, what, data[what])
	for what: String in COLLEGE_FIELDS:
		if what in data:
			_put(realm.college, what, data[what])
	for packed: Dictionary in data["hundreds"]:
		realm.hundreds.append(unpack_hundred(packed, Atlas.is_coastal(realm.hundreds.size()), Lie.of(realm.hundreds.size())))
	for packed: Dictionary in data["counties"]:
		realm.counties.append(unpack(County.new(), packed, "counties"))
	for packed: Dictionary in data["wizards"]:
		realm.wizards.append(_unpack_wizard(packed))
	for packed: Dictionary in data.get("chosen", []):
		realm.chosen.append(unpack(Chosen.new(), packed, "chosen"))
	_catch_up(realm, data)
	for saved: Dictionary in data["bands"]:
		var band := Band.new()
		band.at = saved["at"]
		band.steps = saved["steps"]
		for i: int in saved["wizards"]:
			# Someone who isn't at the college any more can't be in a group either.
			if i >= 0 and i < realm.wizards.size():
				band.wizards.append(realm.wizards[i])
		realm.groups.all.append(band)
	var turned_to: int = data.get("band", 0)
	realm.groups.turn_to(realm.groups.all[turned_to] if turned_to >= 0 and turned_to < realm.groups.all.size() else null)
	return realm


## Gives a game from before the campaign had something what it would have had. The
## oldest comes first, as later things build on it.
static func _catch_up(realm: Realm, data: Dictionary) -> void:
	_since_allegiance(realm, data)
	_since_the_chosen(realm, data)
	_since_everyone_is_known(realm, data)
	_since_annals(realm, data)
	# From before wizards were cards, or before there were as many.
	realm.college.fill_deck()


## Counties used to have only their consent to the college, which started at their
## welcome. How far it had come since is all that is kept of it.
static func _since_allegiance(realm: Realm, data: Dictionary) -> void:
	for i in realm.hundreds.size():
		if realm.hundreds[i].support.is_empty():
			var county := Atlas.county_of(i)
			realm.hundreds[i].support = Allegiance.at_first(i)
			Allegiance.sway(realm.hundreds[i].support, Faction.PLAYER, data["counties"][county].get("consent", 50.0) - Atlas.COUNTIES[county]["welcome"])
			if realm.counties[county].ruler in [Faction.FOE, Faction.WITCHFINDERS]:
				realm.counties[county].grip = maxf(realm.counties[county].corruption, Atlas.COUNTIES[county].get("grip", 0.0))


static func _since_the_chosen(realm: Realm, data: Dictionary) -> void:
	if "chosen" not in data:
		realm.chosen.assign(Chosen.every())
		ChosenPlans.plan(realm)


static func _since_everyone_is_known(realm: Realm, data: Dictionary) -> void:
	if "known" not in data:
		realm.college.known.assign(realm.wizards.map(func(wizard: Wizard) -> String: return wizard.title))


## All that is known from before there were any is what the college did.
static func _since_annals(realm: Realm, data: Dictionary) -> void:
	if "annals" not in data:
		for deed in realm.chronicle:
			realm.annals.append({"what": deed["what"], "week": deed["week"], "at": deed["at"], "who": deed["who"], "by": Faction.FOE})
		for i in realm.hundreds.size():
			realm.hundreds[i].lawless = Order.is_lawless(realm, i)


## Whether a place has been laid out anew since a game from when all maps shared
## one number for their plans. That is over, so this never needs another line: see
## BattleMap.layout.
static func _is_from_an_old_plan(hundred: Hundred, layout: int) -> bool:
	var is_farm := hundred.kind == Hundred.Kind.FARM
	var is_old_town := hundred.title == Hundred.OLD_TOWN
	return layout < 1 and hundred.style == "palace" \
			or layout < 2 and is_farm and hundred.land == "" \
			or layout < 3 and hundred.kind == Hundred.Kind.TOWN and not is_old_town \
			or layout < 4 and is_farm and hundred.land != "" and OutlandMap.LANDS[hundred.land]["sea"] and not hundred.coastal \
			or layout < 5 and not hundred.lie.is_empty() and hundred.kind != Hundred.Kind.CASTLE and not is_old_town \
			or layout < 6 and hundred.lair == "kelpie"


# --- One thing at a time ---

## A hundred is saved with the plan that its map has now, because the marks on its
## ground, and damage that is still known by number, only make sense on that.
static func pack_hundred(hundred: Hundred) -> Dictionary:
	var packed := pack(hundred)
	packed[PLAN] = hundred.layout()
	return packed


static func unpack_hundred(packed: Dictionary, coastal := false, lie := {}) -> Hundred:
	var hundred: Hundred = unpack(Hundred.new(), packed, "hundreds")
	hundred.coastal = coastal
	hundred.lie = lie
	if packed[PLAN] != hundred.layout() if PLAN in packed else _is_from_an_old_plan(hundred, packed.get("layout", 0)):
		hundred.forget_old_plan()
	return hundred


static func _unpack_wizard(packed: Dictionary) -> Wizard:
	var wizard: Wizard = unpack(Wizard.new(), packed, "wizards")
	if wizard.made.is_empty():
		# From before wizards had attributes.
		wizard.become_someone()
	if "spells" not in packed and wizard.level > 1:
		# From when everyone knew every spell. Beginners no longer do.
		wizard.know_everything()
		for id: String in SPELLS_SINCE:
			wizard.spells.erase(id)
			wizard.memorised.erase(id)
	return wizard


## The variables of one of the simple objects above, which hold only plain data.
static func pack(thing: RefCounted) -> Dictionary:
	var packed := {}
	for name in variables_of(thing):
		packed[name] = thing.get(name)
	return packed


## Fills in an object from what was saved of one from the same list of the realm.
static func unpack(thing: RefCounted, packed: Dictionary, list: String) -> RefCounted:
	var known := variables_of(thing)
	for saved: String in packed:
		var what: String = RENAMED[list].get(saved, saved)
		if what in known:
			_put(thing, what, packed[saved])
		elif what:
			push_warning("Saved %s have a variable called %s, which is lost. Is it missing from SavedGame.RENAMED?" % [list, saved])
	return thing


## What a script declares for itself, and so what gets saved.
static func variables_of(thing: RefCounted) -> PackedStringArray:
	var names := PackedStringArray()
	for property in thing.get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			names.append(property["name"])
	return names


## Lists keep the type of what they hold.
static func _put(thing: RefCounted, what: String, value: Variant) -> void:
	if thing.get(what) is Array:
		thing.get(what).assign(value)
	else:
		thing.set(what, value)

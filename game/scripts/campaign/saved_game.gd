class_name SavedGame
extends RefCounted
## Writes a campaign to a file and reads it back.
##
## Hundreds, counties, wizards and the Foe's chosen are saved whole: each of
## their variables, under its own name. So a new variable is saved without doing
## anything here, and games from before it keep its default. But:
##
## - After renaming one, add the old name to RENAMED.
## - A new variable of the Realm itself has to be added to FIELDS.
## - What a variable holds is saved too. The ids of classes, looks, abilities,
##   talents and items, and the numbers of Faction.Side, Hundred.Kind and
##   Chosen.Errand, must keep their meaning. So must the order of Atlas.COUNTIES
##   and their hundreds.
## - When the way of saving changes, put a game from before it in tests/saves.

## Raise this only when older versions of the game could no longer make sense of
## a new file, because they refuse it.
const VERSION := 1

## The variables of a Realm that are saved as they are. Bands and the rest below
## need more care.
const FIELDS := ["week", "riches", "threats", "plots", "questions", "news", "ending", "won", "recruited", "store", "found", "known", "events", "unread", "keys_hidden", "chronicle", "annals"]
const LISTS := ["hundreds", "counties", "wizards", "chosen"]

## What variables of each class were called in older games: {"old": "new"}, or
## {"old": ""} for one that has gone.
const RENAMED := {
	"hundreds": {},
	"counties": {"consent": ""},
	"wizards": {},
	"chosen": {},
}

## Spells that came after wizards began to be saved with those they know. Nobody
## in an older game has learned them.
const SPELLS_SINCE := ["panic_beasts"]

## Why the last game couldn't be read, to tell the player, or empty.
static var trouble := ""


## Writes beside the old file and then replaces it, so that a crash halfway
## leaves the last good one.
static func write(realm: Realm, path: String) -> bool:
	var data := {"version": VERSION, "rng": [realm.rng.seed, realm.rng.state], "band": realm.bands.find(realm.band),
			"bands": realm.bands.map(func(band: Band) -> Dictionary: return {"at": band.at, "steps": band.steps, "wizards": band.wizards.map(func(wizard: Wizard) -> int: return realm.wizards.find(wizard))})}
	for what: String in FIELDS:
		data[what] = realm.get(what)
	for list: String in LISTS:
		data[list] = realm.get(list).map(pack)
	var unfinished := path + ".new"
	var file := FileAccess.open(unfinished, FileAccess.WRITE)
	if file == null:
		return false
	var whole := file.store_var(data)
	file.close()
	return whole and DirAccess.rename_absolute(unfinished, path) == OK


static func read(path: String) -> Realm:
	trouble = "That game can't be read."
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var data: Variant = file.get_var()
	if not data is Dictionary or not data.get("version") is int:
		return null
	if data["version"] > VERSION:
		trouble = "That game was saved by a newer version. Update Battle Wizards to play it."
		return null
	trouble = ""
	return _make(data)


static func _make(data: Dictionary) -> Realm:
	Atlas.survey()
	var realm := Realm.new()
	realm.rng.seed = data["rng"][0]
	realm.rng.state = data["rng"][1]
	realm.store.assign(Items.STORES)
	for what: String in FIELDS:
		if what in data:
			_put(realm, what, data[what])
	for packed: Dictionary in data["hundreds"]:
		realm.hundreds.append(_unpack_hundred(packed, Atlas.is_coastal(realm.hundreds.size()), Lie.of(realm.hundreds.size())))
	for packed: Dictionary in data["counties"]:
		realm.counties.append(unpack(County.new(), packed, "counties"))
	_unpack_allegiance(realm, data["counties"])
	for packed: Dictionary in data["wizards"]:
		realm.wizards.append(_unpack_wizard(packed))
	for packed: Dictionary in data.get("chosen", []):
		realm.chosen.append(unpack(Chosen.new(), packed, "chosen"))
	if "chosen" not in data:
		# From before the Foe had any.
		realm.chosen = Chosen.every()
		ChosenPlans.plan(realm)
	if "known" not in data:
		realm.known.assign(realm.wizards.map(func(wizard: Wizard) -> String: return wizard.title))
	_unpack_bands(realm, data)
	if "annals" not in data:
		# All that is known from before there were any is what the college did.
		for deed in realm.chronicle:
			realm.annals.append({"what": deed["what"], "week": deed["week"], "at": deed["at"], "who": deed["who"], "by": Faction.FOE})
		for i in realm.hundreds.size():
			realm.hundreds[i].lawless = Order.is_lawless(realm, i)
	return realm


## Counties used to have only their consent to the college, which started at their
## welcome. How far it had come since is all that is kept of it.
static func _unpack_allegiance(realm: Realm, counties: Array) -> void:
	for i in realm.hundreds.size():
		if realm.hundreds[i].support.is_empty():
			var county := Atlas.county_of(i)
			realm.hundreds[i].support = Allegiance.at_first(i)
			Allegiance.sway(realm.hundreds[i].support, Faction.PLAYER, counties[county].get("consent", 50.0) - Atlas.COUNTIES[county]["welcome"])
			if realm.counties[county].ruler in [Faction.FOE, Faction.WITCHFINDERS]:
				realm.counties[county].grip = maxf(realm.counties[county].corruption, Atlas.GRIPS.get(county, 0.0))


static func _unpack_hundred(packed: Dictionary, coastal := false, lie := {}) -> Hundred:
	var hundred: Hundred = unpack(Hundred.new(), packed, "hundreds")
	if hundred.style == "palace" and "layout" not in packed:
		# The palace has been rebuilt to another plan since then.
		hundred.forget_damage()
	if hundred.kind == Hundred.Kind.FARM and hundred.land == "" and packed.get("layout", 1) < 2:
		# So have the farms, which used to be larger.
		hundred.forget_damage()
	if hundred.kind == Hundred.Kind.TOWN and hundred.title != Hundred.OLD_TOWN and packed.get("layout", 1) < 3:
		# And the towns, which were all copies of one.
		hundred.forget_damage()
	hundred.coastal = coastal
	if hundred.kind == Hundred.Kind.FARM and hundred.land and OutlandMap.LANDS[hundred.land]["sea"] and not coastal and packed.get("layout", 1) < 4:
		# And the villages that had a shore a long way from the sea.
		hundred.forget_damage()
	hundred.lie = lie
	if lie and hundred.kind != Hundred.Kind.CASTLE and hundred.title != Hundred.OLD_TOWN and packed.get("layout", 1) < 5:
		# And everywhere that a river or a road has come to since.
		hundred.forget_damage()
	if hundred.lair == "kelpie" and packed.get("layout", 1) < 6:
		# And the kelpies' lairs, which all had a lake.
		hundred.forget_damage()
	hundred.layout = Hundred.new().layout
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


static func _unpack_bands(realm: Realm, data: Dictionary) -> void:
	# There used to be only one group.
	for saved: Dictionary in data.get("bands", [{"at": data.get("squad_at"), "steps": data.get("steps"), "wizards": data.get("party")}]):
		var band := Band.new()
		band.at = saved["at"]
		band.steps = saved["steps"]
		for i: int in saved["wizards"]:
			band.wizards.append(realm.wizards[i])
		realm.bands.append(band)
	var turned_to: int = data.get("band", 0)
	realm.band = realm.bands[turned_to] if turned_to >= 0 and turned_to < realm.bands.size() else null


## The variables of one of the simple objects above, which hold only plain data.
static func pack(thing: RefCounted) -> Dictionary:
	var packed := {}
	for name in _variables(thing):
		packed[name] = thing.get(name)
	return packed


## Fills in an object from what was saved of one from the same list of the realm.
static func unpack(thing: RefCounted, packed: Dictionary, list: String) -> RefCounted:
	var known := _variables(thing)
	for saved: String in packed:
		var what: String = RENAMED[list].get(saved, saved)
		if what in known:
			_put(thing, what, packed[saved])
		elif what:
			push_warning("Saved %s have a variable called %s, which is lost. Is it missing from SavedGame.RENAMED?" % [list, saved])
	return thing


static func _variables(thing: RefCounted) -> PackedStringArray:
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

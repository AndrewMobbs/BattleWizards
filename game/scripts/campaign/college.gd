class_name College
extends RefCounted
## What goes on at the college itself: who joins it, what they study and make there,
## and what is in its store.

## What it costs to find the first wizard, and how much more each one costs than
## the one before: few are skilled, and fewer still will join the fight.
const FIRST_RECRUIT := 150
const DEARER_BY := 50


## The names of everyone who has ever joined, so that nobody comes twice.
var known: Array[String] = []
var recruited := 0
## Items that nobody is carrying, and the artefacts found so far.
var store: Array[String] = []
var found: Array[String] = []
## Not a plain reference, as the realm holds this too and neither would ever be freed.
var _realm: WeakRef
var realm: Realm:
	get:
		return _realm.get_ref()


func _init(of: Realm) -> void:
	_realm = weakref(of)


## Why a wizard can't start to study now, or nothing. The wounded can read in
## bed, but not those getting over a coma. Nobody can while they are making
## something: that has to be finished first, or they have to be called away from it.
func why_not_study(wizard: Wizard) -> String:
	if wizard.room() < 1:
		return "No room for one until level 2"
	if wizard.is_in_coma():
		return "Too weak from the coma"
	if not is_at_college(wizard):
		return "They are away"
	return "They are busy making a %s" % Items.of(wizard.crafting)["name"].to_lower() if is_crafting(wizard) else ""


## Sets a wizard at the college to learn a spell, taking them out of their group
## if they are in one. Weeks already spent on another spell aren't lost.
func study(wizard: Wizard, id: String) -> void:
	if realm.ending or id not in wizard.unknown_spells() or why_not_study(wizard) != "":
		return
	wizard.studying = id
	wizard.crafting = ""
	_stay_behind(wizard)


## Takes a wizard with work to do at the college out of their group.
func _stay_behind(wizard: Wizard) -> void:
	var group := realm.groups.band_of(wizard)
	if group:
		group.wizards.erase(wizard)
		realm.groups.drop_empty()


## Whether they are at work on a spell, and not away with a group.
func is_studying(wizard: Wizard) -> bool:
	return wizard.studying != "" and not wizard.is_in_coma() and realm.groups.band_of(wizard) == null


## Whether they could be learning a spell that they have room for.
func should_study(wizard: Wizard) -> bool:
	return not wizard.has_work() and wizard.spells.size() < wizard.room() and not wizard.unknown_spells().is_empty() and why_not_study(wizard) == ""


## A week of whatever they are at work on, if they are.
func work(wizard: Wizard) -> void:
	if is_studying(wizard):
		_go_on_studying(wizard)
	elif is_crafting(wizard):
		_go_on_crafting(wizard)


func _go_on_studying(wizard: Wizard) -> void:
	var id := wizard.studying
	wizard.studied[id] = wizard.studied.get(id, 0) + 1
	if wizard.weeks_to_learn(id) <= 0:
		wizard.learn_spell(id)
		realm.tell("%s has learned %s" % [wizard.title, Abilities.ALL[id]["name"]])


## Why a wizard can't work with the craftsmen now, or nothing. Unlike reading, it
## can't be done in bed. It can't be done while learning a spell either.
func why_not_craft(wizard: Wizard) -> String:
	if not is_at_college(wizard):
		return "They are away"
	if not wizard.is_fit():
		return "They have to be well first"
	return "They are busy learning %s" % Abilities.ALL[wizard.studying]["name"] if is_studying(wizard) else ""


## Why they can't make this in particular, or nothing.
func why_not_make(wizard: Wizard, id: String) -> String:
	var item := Items.of(id)
	if wizard.level < item["level"]:
		return "It takes a wizard of level %d" % item["level"]
	if id not in wizard.crafted and realm.riches < item["price"]:
		return "The college can't afford the materials"
	return why_not_craft(wizard)


## Sets a wizard at the college to make something, taking them out of their group
## if they are in one. The materials are paid for at the start. Weeks already
## spent on something else aren't lost.
func craft(wizard: Wizard, id: String) -> bool:
	if realm.ending or not Items.is_crafted(id) or wizard.crafting == id and is_crafting(wizard) or why_not_make(wizard, id) != "":
		return false
	if id not in wizard.crafted:
		realm.spend(Items.of(id)["price"])
		wizard.crafted[id] = 0
	wizard.crafting = id
	wizard.studying = ""
	_stay_behind(wizard)
	return true


## Whether they are at work with a craftsman, and not laid up or in a group.
func is_crafting(wizard: Wizard) -> bool:
	return wizard.crafting != "" and wizard.is_fit() and realm.groups.band_of(wizard) == null


## Whether they have nothing to do at the college, and could make something.
func could_craft(wizard: Wizard) -> bool:
	return not wizard.has_work() and realm.groups.band_of(wizard) == null and Items.crafts().any(func(id: String) -> bool: return why_not_make(wizard, id) == "")


func _go_on_crafting(wizard: Wizard) -> void:
	var id := wizard.crafting
	wizard.crafted[id] += 1
	if wizard.weeks_to_craft(id) <= 0:
		wizard.crafted.erase(id)
		wizard.crafting = ""
		store.append(id)
		realm.tell("%s and the %s have made a %s" % [wizard.title, Items.of(id)["maker"], Items.of(id)["name"].to_lower()])


## How many wizards there are to know by name.
static func everyone() -> int:
	var sum := 0
	for id: String in Wizard.NAMES:
		sum += Wizard.NAMES[id].size()
	return sum


func join(wizard: Wizard) -> void:
	realm.wizards.append(wizard)
	known.append(wizard.title)


func welcome_everyone() -> void:
	for id: String in Wizard.NAMES:
		for i in Wizard.NAMES[id].size():
			if Wizard.NAMES[id][i] not in known:
				join(Wizard.create(id, i))


## What it costs to find the next wizard.
func recruit_cost() -> int:
	return FIRST_RECRUIT + DEARER_BY * recruited


func recruit() -> bool:
	if realm.ending or not realm.spend(recruit_cost()):
		return false
	var id: String = Wizard.NAMES.keys()[realm.rng.randi() % Wizard.NAMES.size()]
	recruited += 1
	var index := 0
	while index < Wizard.NAMES[id].size() and Wizard.NAMES[id][index] in known:
		index += 1
	if index == Wizard.NAMES[id].size():
		index += recruited
	var wizard := Wizard.create(id, index)
	join(wizard)
	realm.tell("%s joins the college" % wizard.describe())
	return true


## An artefact has been found, and won't be again.
func gain(treasure: String) -> void:
	found.append(treasure)
	store.append(treasure)


## An artefact that nobody has come across yet, or nothing.
func unfound() -> String:
	var left := Items.artefacts().filter(func(id: String) -> bool: return id not in found and id not in Items.HOARDS.values())
	return left[realm.rng.randi() % left.size()] if not left.is_empty() else ""


## Whether a wizard is at the college, in a group or not, and so can use its
## stores.
func is_at_college(wizard: Wizard) -> bool:
	var with := realm.groups.band_of(wizard)
	return with == null or with.at == realm.home


## Puts something from the store on a wizard, and whatever was there back.
func give(wizard: Wizard, id: String, slot: String) -> bool:
	if not is_at_college(wizard) or id not in store or not Items.fits(id, slot):
		return false
	store.erase(id)
	take_back(wizard, slot)
	wizard.worn[slot] = id
	return true


func take_back(wizard: Wizard, slot: String) -> void:
	if is_at_college(wizard) and slot in wizard.worn:
		store.append(wizard.worn[slot])
		wizard.worn.erase(slot)


## Merchants only come to the college, so somebody has to be there. They have
## nothing magical, which has to be made.
func can_buy() -> bool:
	return realm.wizards.any(is_at_college)


func buy(id: String) -> bool:
	var price: int = Items.of(id).get("price", 0)
	if price == 0 or Items.is_crafted(id) or not can_buy() or not realm.spend(price):
		return false
	store.append(id)
	return true

class_name Realm
extends RefCounted
## The strategic game: who holds every hundred and county, week by week. It
## knows nothing of the screen, so whole campaigns can be played in a test.

const START_RICHES := 150
## How many a new group has if there is anyone to choose from, and at most.
const PARTY := 6
const MOST_IN_PARTY := 8
## Who the college starts with, by class and which of that class. A test game has
## everyone there is, and riches to match.
const FIRST_WIZARDS := [["magus", 0], ["druid", 0], ["sea_witch", 0], ["augur", 0], ["warlock", 0], ["magus", 1]]
const TEST_RICHES := 1000
## Hundreds a group can cross in a week, through friendly country. Where the
## people would sooner see them hanged, or serve the Foe, each takes two steps.
const STEPS := 3
const HOSTILE_STEPS := 2
## Going through a hidden door takes a group's whole week.
const DOOR_STEPS := STEPS
## How many times more of them take up arms there, and the most there can be.
const HOSTILE_NUMBERS := 1.5
## Creatures live where few people do, so a lair is never held by fewer than
## would be as hard to beat as this many men. They breed, and grow bolder, by one
## more in every so many weeks, up to a limit.
const LEAST_IN_LAIR := 8
const WEEKS_TO_BREED := 8
const MOST_IN_LAIR := 10
const LARGEST_FORCE := 16
## Support for the college in a county below which its independent hundreds are
## hostile.
const UNFRIENDLY := 16.0
## Each group carries a candle lit from the college's lamp, which keeps the Foe
## out of their minds. It shelters eight this many hundreds from the college or
## a castle in a county it rules, one fewer for every two hundreds after that, and never
## fewer than four.
const LAMP_REACH := 3
const LEAST_LIGHT := 4
## The share of their nerve that a group has if it is too big for its light.
const IN_THE_DARK := 0.6
## What each level of a county's people pays its ruler each week, what the
## college itself brings in, and what each wizard costs to keep.
const TAX := 10
const COLLEGE_INCOME := 15
const KEEP := 3
const RECRUIT_COST := 150
## Hundreds a side needs in a county, with its castle, to rule it.
const ENOUGH := 3
## Corruption at which a county of the Foe's is its seat of power, and better
## defended.
const SEAT_OF_POWER := 90.0
## Support for the college at which a hundred will declare for it without a fight,
## if it isn't ruled by anyone and has little time for the college's enemies.
const WILLING := 40.0
## Support below which a county pays the college only half its taxes.
const UNWILLING := 12.0
## Corruption at which a county ruled by force goes over to the Foe.
const LOST_TO_DARKNESS := 75.0
## Days in bed for losing all but the last of one's health, and in a coma.
const WOUND_DAYS := 45.0
const COMA_DAYS := 84.0
## Support won by driving a creature out of its lair, by taking a hundred from
## each side, by saving one, by setting a county free and by a gift.
const RID_OF_A_MONSTER := 5.0
const CONQUEST := {Faction.FOE: 8.0, Faction.NOBODY: -10.0, Faction.WITCHFINDERS: -5.0, Faction.OUTLAWS: 5.0}
## And by giving a hundred back to its own Reeve once its bandits are gone.
const HANDED_BACK := 10.0
const THANKS := 10.0
## Goodwill that the college loses in a county for each villager its squad kills
## there, and in every other county, where they only hear of it. When an enemy
## did it, the people hate that side and look to the college.
const BLOOD_PRICE := 15.0
const ILL_REPUTE := 3.0
const HATED := 25.0
const TURNED_TO := 6.0
const FORGETTING := 1.0
const GRATITUDE := 25.0
const GOODWILL_OF_GIFT := 20.0
## Support for the college in a county whose rebels it has put down.
const AFTER_FORCE := 30.0
## Corruption that comes of putting rebels down, and that goes when the Foe's
## servants are driven out. It grows each week where the Foe rules, and fades
## everywhere else.
const STAIN_OF_FORCE := 30.0
const ROOTED_OUT := 15.0
const DARKENING := 2.5
const FADING := 1.0
## Chance of finding something ordinary after a battle.
const CHANCE_OF_SPOILS := 0.5
## How much each level above the first adds to what a wizard is worth.
const WORTH_OF_LEVEL := 0.05
## And for each spell they have memorised.
const WORTH_OF_SPELL := 0.06


static var current: Realm


var week := 1
var riches := START_RICHES
var hundreds: Array[Hundred] = []
var counties: Array[County] = []
var wizards: Array[Wizard] = []
## Every group, and the one that the player is giving orders to, if there is one.
var bands: Array[Band] = []
var band: Band
## Who is in that group.
var party: Array[Wizard]:
	get:
		return band.wizards if band else [] as Array[Wizard]
## The hundred that hides the college. If it falls, so does everything.
var home := 9
## Where that group is, and how far it can still go this week.
var squad_at: int:
	get:
		return band.at if band else home
	set(value):
		band.at = value
var steps: int:
	get:
		return band.steps if band else 0
	set(value):
		if band:
			band.steps = value
## Attacks that will come at the end of the week: by whom, and where.
var threats: Array[Dictionary] = []
## Where each side means to attack in the week after, if nothing changes.
var plots: Array[Dictionary] = []
## What the college has heard, by Reports, and how much of it is new.
var events: Array[Dictionary] = []
var unread := 0
## Whether the player last put away the list of keys in a battle.
var keys_hidden := false
## The five wizards that the Foe has chosen, dead or alive.
var chosen: Array[Chosen] = []
## Whether the group has gone after one of them, and not after the hundred.
var hunting := false
## What the player must decide before the week can end: what, and which county.
var questions: Array[Dictionary] = []
var news := PackedStringArray()
## Empty until the game is won or lost, and then says how.
var ending := ""
var won := false
var recruited := 0
## The names of everyone who has ever joined, so that nobody comes twice.
var known: Array[String] = []
## What the treaty will tell of if the college wins, in order: what was done, in
## which week, in which hundred, and to whom. See Treaty.
var chronicle: Array[Dictionary] = []
## What has happened in every county, whoever did it. See Annals.
var annals: Array[Dictionary] = []
## Items that nobody is carrying, and the artefacts found so far.
var store: Array[String] = []
var found: Array[String] = []
## What one wizard is worth in a battle that is settled without being fought.
var prowess := 1.7
var rng := RandomNumberGenerator.new()


static func create(from_seed: int, with_everyone := false) -> Realm:
	Atlas.survey()
	var realm := Realm.new()
	realm.rng.seed = from_seed
	for i in Atlas.COUNTIES.size():
		var county := County.new()
		county.grip = Atlas.GRIPS.get(i, 0.0)
		realm.counties.append(county)
	for i in Atlas.cells.size():
		realm.hundreds.append(Hundred.create(Atlas.name_of(i), _kind_of(i), from_seed * 100 + i))
		realm.hundreds[i].style = "palace" if Atlas.name_of(i) == "The Black Palace" else Atlas.COUNTIES[Atlas.county_of(i)]["land"]
		realm.hundreds[i].support = Allegiance.at_first(i)
		realm.hundreds[i].coastal = Atlas.is_coastal(i)
		realm.hundreds[i].lie = Lie.of(i)
		realm.hundreds[i].order = Atlas.ORDER_OF_LAWLESS if Atlas.name_of(i) in Atlas.LAWLESS else float(Atlas.COUNTIES[Atlas.county_of(i)]["order"])
		if not Atlas.is_castle(i):
			realm.hundreds[i].land = Atlas.outland_of(i)
			realm.hundreds[i].lair = Atlas.LAIRS.get(Atlas.name_of(i), "")
	realm._give(0, Faction.PLAYER)
	realm._give(1, Faction.PLAYER)
	realm._give(8, Faction.FOE)
	realm.counties[8].corruption = 100.0
	realm.chosen = Chosen.every()
	for who in realm.chosen:
		who.at = Atlas.castle_of(8)
	realm._give(10, Faction.WITCHFINDERS)
	realm._give(11, Faction.WITCHFINDERS)
	for who: Array in FIRST_WIZARDS:
		realm._join(Wizard.create(who[0], who[1]))
	if with_everyone:
		realm.riches = TEST_RICHES
		for id: String in Wizard.NAMES:
			for i in Wizard.NAMES[id].size():
				if Wizard.NAMES[id][i] not in realm.known:
					realm._join(Wizard.create(id, i))
	for i in realm.hundreds.size():
		realm.hundreds[i].lawless = Order.is_lawless(realm, i)
	realm.store.assign(Items.STORES)
	realm.form_band()
	Attacks.plan(realm)
	Reports.gather(realm)
	realm.tell("The Foe is stirring in Blackwold. Hold back the dark.")
	return realm


## What a hundred is like to fight over.
static func _kind_of(hundred: int) -> Hundred.Kind:
	if Atlas.is_castle(hundred):
		return Hundred.Kind.CASTLE
	if hundred % Atlas.HUNDREDS == 1 and Atlas.COUNTIES[Atlas.county_of(hundred)]["people"] >= 3:
		return Hundred.Kind.TOWN
	if Atlas.outland_of(hundred):
		return Hundred.Kind.WILD if Atlas.name_of(hundred) in Atlas.LAIRS else Hundred.Kind.FARM
	var farms: int = {"lowland": 4, "forest": 1}.get(Atlas.COUNTIES[Atlas.county_of(hundred)]["land"], 1)
	return Hundred.Kind.FARM if hundred % Atlas.HUNDREDS <= farms else Hundred.Kind.WILD


# --- Asking about the world ---

func people(county: int) -> int:
	return Atlas.COUNTIES[county]["people"]


func holder(hundred: int) -> Faction.Side:
	return hundreds[hundred].holder


func held_by(side: Faction.Side, county: int) -> int:
	return Atlas.hundreds_of(county).filter(func(i: int) -> bool: return holder(i) == side).size()


func ruled_by(side: Faction.Side) -> Array:
	return range(counties.size()).filter(func(i: int) -> bool: return counties[i].ruler == side)


## Weekly income less the keep of the wizards.
func income() -> int:
	var sum := COLLEGE_INCOME - KEEP * wizards.size()
	for wizard in wizards:
		sum += int(wizard.boon("riches"))
	for i: int in ruled_by(Faction.PLAYER):
		sum += taxes(i)
	return sum


## Unwilling people pay half.
func taxes(county: int) -> int:
	return roundi(people(county) * TAX * (0.5 if consent(county) < UNWILLING else 1.0))


## How much of a county supports the college, out of 100.
func consent(county: int) -> float:
	return Allegiance.of_county(self, county)[Faction.PLAYER]


## Wins or loses the college support all over a county.
func please(county: int, amount: float) -> void:
	Allegiance.sway_county(self, county, Faction.PLAYER, amount)


## Change in that support each week under the college's rule.
func drift(county: int) -> float:
	return (Atlas.COUNTIES[county]["welcome"] - 50.0) * 0.07 - counties[county].corruption * 0.02


static func stage(corruption: float) -> String:
	return "Untouched" if corruption < 10.0 else "Tainted" if corruption < 35.0 else "Taken" if corruption < 60.0 else "Enslaved" if corruption < SEAT_OF_POWER else "Seat of power"


## How many the squad would face in a hundred. Each hundred taken from a county
## leaves its castle with fewer defenders.
func garrison(hundred: int) -> int:
	var county := Atlas.county_of(hundred)
	var count := 3 + people(county)
	if holder(hundred) == Faction.FOE:
		count += roundi(counties[county].corruption / 25.0)
		if counties[county].corruption >= SEAT_OF_POWER:
			count += 2
	if Atlas.is_castle(hundred):
		count += 3 - held_by(Faction.PLAYER, county)
	count = clampi(count, 4, 10)
	if creature_at(hundred):
		count = maxi(count, mini(LEAST_IN_LAIR + week / WEEKS_TO_BREED, MOST_IN_LAIR))
	if toll(hundred) == HOSTILE_STEPS and creature_at(hundred) == "":
		count = mini(roundi(count * HOSTILE_NUMBERS), LARGEST_FORCE)
	if Order.is_lawless(self, hundred):
		count = roundi(count * Order.BANDITS)
	return count


# --- The lamp ---

## Steps to every hundred from the nearest of these, whatever the country.
func far_from(places: Array) -> Dictionary:
	var far := {}
	var queue: Array[int] = []
	for at: int in places:
		far[at] = 0
		queue.append(at)
	while not queue.is_empty():
		var at: int = queue.pop_front()
		for near in Atlas.borders[at]:
			if near not in far:
				far[near] = far[at] + 1
				queue.append(near)
	return far


## How many wizards the candle shelters at each distance from the lamp.
static func light_after(steps_away: int) -> int:
	return clampi(MOST_IN_PARTY - ceili((steps_away - LAMP_REACH) / 2.0), LEAST_LIGHT, MOST_IN_PARTY)


func light_at(hundred: int) -> int:
	return light_after(far_from(_lamps())[hundred])


## Steps it takes to enter a hundred.
func toll(hundred: int) -> int:
	match holder(hundred):
		Faction.PLAYER: return 1
		Faction.NOBODY: return HOSTILE_STEPS if consent(Atlas.county_of(hundred)) < UNFRIENDLY else 1
	return HOSTILE_STEPS


func is_threatened(hundred: int) -> bool:
	return threats.any(func(threat: Dictionary) -> bool: return threat["at"] == hundred)


func fit(from: Array[Wizard]) -> Array[Wizard]:
	return from.filter(func(wizard: Wizard) -> bool: return wizard.is_fit())


# --- Groups ---

## Hundreds the group can still get to this week, and how many steps to each. It
## can enter a hundred that the Foe or the witchfinders hold, but not pass
## through one, and can't stop where another group is, except at the college. It
## doesn't go where its light would shelter fewer of them than there are, unless
## that is still better than where it is.
func in_range() -> Dictionary:
	if band == null:
		return {}
	var reach := _marches()
	var far := far_from(_lamps())
	for at: int in reach.keys():
		var light := light_after(far[at])
		if at != squad_at and party.size() > light and light <= light_after(far[squad_at]):
			reach.erase(at)
	for other in bands:
		if other != band and other.at != home:
			reach.erase(other.at)
	return reach


func _marches() -> Dictionary:
	var reach := {squad_at: 0}
	var queue: Array[int] = [squad_at]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		if at != squad_at and is_hostile(at):
			continue
		var ways := {}
		if is_door(at):
			for door: int in _doors():
				ways[door] = DOOR_STEPS
		for near in Atlas.borders[at]:
			ways[near] = toll(near)
		for near: int in ways:
			var cost: int = reach[at] + ways[near]
			if cost <= steps and cost < reach.get(near, 99):
				reach[near] = cost
				queue.append(near)
	return reach


## Whether the group is only kept out of a hundred by its light.
func is_too_dark(hundred: int) -> bool:
	return band != null and hundred not in in_range() and hundred in _marches() and party.size() > light_at(hundred)


func is_hostile(hundred: int) -> bool:
	return holder(hundred) in [Faction.FOE, Faction.WITCHFINDERS]


## Every castle that the college holds has a hidden door to it, and so to the
## others.
func is_door(hundred: int) -> bool:
	return hundred == home or Atlas.is_castle(hundred) and holder(hundred) == Faction.PLAYER


## The light of the lamp comes through only where the whole county is ruled.
func has_lamp(hundred: int) -> bool:
	return is_door(hundred) and (hundred == home or counties[Atlas.county_of(hundred)].ruler == Faction.PLAYER)


func _lamps() -> Array:
	return range(hundreds.size()).filter(has_lamp)


func _doors() -> Array:
	return range(hundreds.size()).filter(is_door)


func march(to: int) -> bool:
	var reach := in_range()
	if to == squad_at or to not in reach or party.is_empty() or not questions.is_empty() or ending:
		return false
	steps -= reach[to]
	squad_at = to
	_put_to_bed()
	return true


## Leaves those in a coma at the college, where they begin to recover.
func _put_to_bed() -> void:
	if not can_change_party():
		return
	for wizard in band.carried():
		party.erase(wizard)
		tell("%s is home, and in the college's care" % wizard.title)
	_drop_empty()


## The group in a hundred, or null. At the college there may be several, and
## the one with the player's attention comes first.
func band_at(hundred: int) -> Band:
	if band and band.at == hundred:
		return band
	for other in bands:
		if other.at == hundred:
			return other
	return null


func band_of(wizard: Wizard) -> Band:
	for each in bands:
		if wizard in each.wizards:
			return each
	return null


## Everyone at the college who isn't in a group.
func at_college() -> Array[Wizard]:
	return wizards.filter(func(wizard: Wizard) -> bool: return band_of(wizard) == null)


## Groups are only made and changed at the college.
func can_change_party() -> bool:
	return band != null and squad_at == home


## Makes a group of those who are at the college and fit, and turns to it.
func form_band() -> bool:
	if fit(at_college()).is_empty() or ending:
		return false
	_drop_empty()
	band = Band.new()
	band.at = home
	bands.append(band)
	muster()
	return true


## Sends the group's wizards back to their rooms.
func disband() -> void:
	if can_change_party():
		party.clear()
		_drop_empty()


func _drop_empty() -> void:
	bands = bands.filter(func(each: Band) -> bool: return not each.wizards.is_empty())
	if band not in bands:
		band = bands[0] if not bands.is_empty() else null


## Fills the group with the first wizards who are fit, one of each kind before
## a second. Those who are studying or making something are left to it.
func muster() -> void:
	if not can_change_party():
		return
	party.clear()
	for second in [false, true]:
		for wizard in fit(at_college()):
			if wizard.has_work():
				continue
			if party.size() < PARTY and (second or not party.any(func(other: Wizard) -> bool: return other.class_id == wizard.class_id)):
				party.append(wizard)


func swap(wizard: Wizard) -> void:
	if not can_change_party():
		return
	if wizard in party:
		party.erase(wizard)
	elif party.size() < MOST_IN_PARTY and wizard.is_fit() and band_of(wizard) == null:
		party.append(wizard)


# --- Study ---

## Why a wizard can't start to study now, or nothing. The wounded can read in
## bed, but not those getting over a coma.
func why_not_study(wizard: Wizard) -> String:
	if wizard.room() < 1:
		return "No room for one until level 2"
	if wizard.is_in_coma():
		return "Too weak from the coma"
	var group := band_of(wizard)
	return "" if group == null or group.at == home else "They are away"


## Sets a wizard at the college to learn a spell, taking them out of their group
## if they are in one. Weeks already spent on another spell aren't lost.
func study(wizard: Wizard, id: String) -> void:
	if ending or id not in wizard.unknown_spells() or why_not_study(wizard) != "":
		return
	wizard.studying = id
	wizard.crafting = ""
	_stay_behind(wizard)


## Takes a wizard with work to do at the college out of their group.
func _stay_behind(wizard: Wizard) -> void:
	var group := band_of(wizard)
	if group:
		group.wizards.erase(wizard)
		_drop_empty()


## Whether they are at work on a spell, and not away with a group.
func is_studying(wizard: Wizard) -> bool:
	return wizard.studying != "" and not wizard.is_in_coma() and band_of(wizard) == null


## Whether they could be learning a spell that they have room for.
func should_study(wizard: Wizard) -> bool:
	return not wizard.has_work() and wizard.spells.size() < wizard.room() and not wizard.unknown_spells().is_empty() and why_not_study(wizard) == ""


func _go_on_studying(wizard: Wizard) -> void:
	var id := wizard.studying
	wizard.studied[id] = wizard.studied.get(id, 0) + 1
	if wizard.weeks_to_learn(id) <= 0:
		wizard.learn_spell(id)
		tell("%s has learned %s" % [wizard.title, Rules.ABILITIES[id]["name"]])


# --- Crafting ---

## Why a wizard can't work with the craftsmen now, or nothing. Unlike reading, it
## can't be done in bed.
func why_not_craft(wizard: Wizard) -> String:
	if not is_at_college(wizard):
		return "They are away"
	return "" if wizard.is_fit() else "They have to be well first"


## Why they can't make this in particular, or nothing.
func why_not_make(wizard: Wizard, id: String) -> String:
	var item := Items.of(id)
	if wizard.level < item["level"]:
		return "It takes a wizard of level %d" % item["level"]
	if id not in wizard.crafted and riches < item["price"]:
		return "The college can't afford the materials"
	return why_not_craft(wizard)


## Sets a wizard at the college to make something, taking them out of their group
## if they are in one. The materials are paid for at the start. Weeks already
## spent on something else aren't lost.
func craft(wizard: Wizard, id: String) -> bool:
	if ending or not Items.is_crafted(id) or wizard.crafting == id and is_crafting(wizard) or why_not_make(wizard, id) != "":
		return false
	if id not in wizard.crafted:
		riches -= Items.of(id)["price"]
		wizard.crafted[id] = 0
	wizard.crafting = id
	wizard.studying = ""
	_stay_behind(wizard)
	return true


## Whether they are at work with a craftsman, and not laid up or in a group.
func is_crafting(wizard: Wizard) -> bool:
	return wizard.crafting != "" and wizard.is_fit() and band_of(wizard) == null


## Whether they have nothing to do at the college, and could make something.
func could_craft(wizard: Wizard) -> bool:
	return not wizard.has_work() and band_of(wizard) == null and Items.crafts().any(func(id: String) -> bool: return why_not_make(wizard, id) == "")


func _go_on_crafting(wizard: Wizard) -> void:
	var id := wizard.crafting
	wizard.crafted[id] += 1
	if wizard.weeks_to_craft(id) <= 0:
		wizard.crafted.erase(id)
		wizard.crafting = ""
		store.append(id)
		tell("%s and the %s have made a %s" % [wizard.title, Items.of(id)["maker"], Items.of(id)["name"].to_lower()])


## How many wizards there are to know by name.
static func everyone() -> int:
	var sum := 0
	for id: String in Wizard.NAMES:
		sum += Wizard.NAMES[id].size()
	return sum


func _join(wizard: Wizard) -> void:
	wizards.append(wizard)
	known.append(wizard.title)


func recruit() -> bool:
	if riches < RECRUIT_COST or ending:
		return false
	riches -= RECRUIT_COST
	var id: String = Wizard.NAMES.keys()[rng.randi() % Wizard.NAMES.size()]
	recruited += 1
	var index := 0
	while index < Wizard.NAMES[id].size() and Wizard.NAMES[id][index] in known:
		index += 1
	if index == Wizard.NAMES[id].size():
		index += recruited
	var wizard := Wizard.create(id, index)
	_join(wizard)
	tell("%s joins the college" % wizard.describe())
	return true


# --- Taking and holding ---

func can_attack() -> bool:
	return holder(squad_at) != Faction.PLAYER and steps > 0 and not fit(party).is_empty() and questions.is_empty() and not ending


## Whether the hundred would declare for the college if asked.
func is_willing(hundred: int) -> bool:
	var support := hundreds[hundred].support
	return holder(hundred) == Faction.NOBODY and support[Faction.PLAYER] >= WILLING and support[Faction.PLAYER] > support[Faction.WITCHFINDERS] + support[Faction.FOE]


func ask_allegiance() -> bool:
	if not is_willing(squad_at) or steps <= 0 or not questions.is_empty() or ending:
		return false
	steps = 0
	chronicle_deed("joined", squad_at)
	Annals.record(self, "joined", squad_at)
	tell("%s declares for the college" % Atlas.name_of(squad_at))
	take(squad_at, Faction.PLAYER)
	return true


## Gives a hundred to a side, and the whole county if that is enough to rule it.
## `willingly` is for when its people chose that.
func take(hundred: int, side: Faction.Side, willingly := false) -> void:
	var county := Atlas.county_of(hundred)
	var before := holder(hundred)
	hundreds[hundred].holder = side
	Order.keep(self, hundred)
	if before == side:
		return
	var ruler := counties[county].ruler
	if ruler != Faction.NOBODY and not _is_enough(ruler, county):
		counties[county].ruler = Faction.NOBODY
		if ruler == Faction.FOE:
			chronicle_deed("broken", hundred)
		Annals.record(self, "broken", hundred, {"by": ruler})
		tell("%s no longer rules %s" % [Faction.NAMES[ruler], Atlas.COUNTIES[county]["name"]] if ruler != Faction.WITCHFINDERS else "The witchfinders no longer rule %s" % Atlas.COUNTIES[county]["name"])
		if side == Faction.NOBODY:
			# Set free: the last of the old ruler's people leave too.
			_give(county, Faction.NOBODY)
	if side != Faction.NOBODY and counties[county].ruler != side and _is_enough(side, county):
		if side == Faction.PLAYER:
			ask("rule", county)
		else:
			_give(county, side)
			Annals.record(self, "settled" if willingly else "ruled", Atlas.castle_of(county), {"by": side})
			tell("%s has fallen to %s" % [Atlas.COUNTIES[county]["name"], Allegiance.NAMES[side]])
	ChosenPlans.scatter(self)
	_check_ending()


func _is_enough(side: Faction.Side, county: int) -> bool:
	return holder(Atlas.castle_of(county)) == side and held_by(side, county) >= ENOUGH


## Hands a whole county over.
func _give(county: int, side: Faction.Side) -> void:
	counties[county].ruler = side
	for i: int in Atlas.hundreds_of(county):
		hundreds[i].holder = side
		Order.keep(self, i)
	counties[county].guard = 0
	ChosenPlans.scatter(self)
	threats = threats.filter(func(threat: Dictionary) -> bool: return Atlas.county_of(threat["at"]) != county or not Faction.is_magical(side) and threat["by"] == Faction.WITCHFINDERS)
	threats = threats.filter(func(threat: Dictionary) -> bool: return holder(threat["at"]) != threat["by"])


## Puts a question to the player, one of those in Questions, unless it has been
## asked already. Some are about one hundred of the county.
func ask(what: String, county: int, at := -1) -> void:
	if not questions.any(func(question: Dictionary) -> bool: return question["county"] == county and question["what"] == what and question.get("at", -1) == at):
		questions.append({"what": what, "county": county, "at": at})


## Whether to keep a hundred that has been rid of its bandits, or give it back
## to its own people.
func settle_hundred(at: int, keep: bool) -> void:
	_answered(Atlas.county_of(at), at)
	if keep:
		tell("%s is under the college's protection" % Atlas.name_of(at))
		Annals.record(self, "kept", at)
		take(at, Faction.PLAYER)
	else:
		if counties[Atlas.county_of(at)].blamed == 0:
			please(Atlas.county_of(at), HANDED_BACK)
		Annals.record(self, "returned", at)
		tell("%s has its own Reeve again, and won't forget who sent the bandits packing" % Atlas.name_of(at))


## Whether to rule a county that has been taken, or leave it to itself.
func settle_county(county: int, rule: bool) -> void:
	_answered(county)
	if counties[county].ruler != Faction.PLAYER:
		chronicle_deed("won", Atlas.castle_of(county))
	var where: String = Atlas.COUNTIES[county]["name"]
	Annals.record(self, "ruled" if rule else "set_free", Atlas.castle_of(county), {"by": Faction.PLAYER})
	if rule:
		_give(county, Faction.PLAYER)
		tell("The college now rules %s" % where)
	else:
		_give(county, Faction.NOBODY)
		please(county, GRATITUDE)
		tell("%s is free, and grateful" % where)
	_check_ending()


func set_free(county: int) -> void:
	if counties[county].ruler == Faction.PLAYER and county != Atlas.county_of(home):
		settle_county(county, false)


func gift_cost(county: int) -> int:
	return 30 * people(county) * (1 + counties[county].gifts)


func give_gift(county: int) -> bool:
	if riches < gift_cost(county):
		return false
	riches -= gift_cost(county)
	counties[county].gifts += 1
	please(county, GOODWILL_OF_GIFT)
	return true


func guard_cost(county: int) -> int:
	return 40 * people(county) * (1 + counties[county].guard)


func add_guard(county: int) -> bool:
	if riches < guard_cost(county) or counties[county].guard >= 3 or counties[county].ruler != Faction.PLAYER:
		return false
	riches -= guard_cost(county)
	counties[county].guard += 1
	return true


## The three answers to a rebellion: free, pay or crush.
func answer_rebels(county: int, how: String) -> bool:
	var where: String = Atlas.COUNTIES[county]["name"]
	match how:
		"free":
			_answered(county)
			Annals.record(self, "left", Atlas.castle_of(county))
			Allegiance.overthrow(self, county)
			counties[county].blamed = Allegiance.BLAMED
			tell("The college has left %s, and nobody has taken its place yet" % where)
		"pay":
			if riches < gift_cost(county):
				return false
			_answered(county)
			Annals.record(self, "paid", Atlas.castle_of(county))
			give_gift(county)
			tell("The rebels of %s are bought off" % where)
		"crush":
			_answered(county)
			Annals.record(self, "crushed", Atlas.castle_of(county))
			Allegiance.put_down(self, county)
			please(county, maxf(0.0, AFTER_FORCE - consent(county)))
			counties[county].corruption += STAIN_OF_FORCE
			tell("The rebels of %s are put down, and something dark takes root" % where)
			if counties[county].corruption >= LOST_TO_DARKNESS:
				_give(county, Faction.FOE)
				Annals.record(self, "darkened", Atlas.castle_of(county))
				tell("%s has learned to love force, and goes over to the Foe" % where)
	_check_ending()
	return true


func _answered(county: int, at := -1) -> void:
	questions = questions.filter(func(question: Dictionary) -> bool: return question["county"] != county or question.get("at", -1) != at)


# --- Battles ---

## Which creature the squad would meet if it went into a hundred, or nothing.
## Raiders and the witchfinders fight for themselves.
func creature_at(hundred: int) -> String:
	return hundreds[hundred].lair if holder(hundred) in [Faction.NOBODY, Faction.FOE] else ""


## Everything a battle needs to know. If the squad's hundred is under attack it
## defends, and otherwise it attacks, or goes after one of the Foe's chosen.
func mission() -> Mission:
	var after := ChosenPlans.quarry(self) if hunting else null
	var defending := after == null and holder(squad_at) == Faction.PLAYER
	var enemy := Faction.FOE if after else Faction.OUTLAWS if Order.is_lawless(self, squad_at) else holder(squad_at)
	var count := garrison(squad_at)
	var leaders: Array[Chosen] = []
	if after:
		count = ChosenPlans.ESCORT
		leaders = [after]
	elif holder(squad_at) == Faction.FOE:
		leaders = ChosenPlans.guarding(self, squad_at)
	if defending:
		for threat in threats:
			if threat["at"] == squad_at:
				enemy = threat["by"]
		count = clampi(5 + week / 20, 5, 9)
		if enemy == Faction.FOE and ChosenPlans.leader_against(self, squad_at):
			leaders = [ChosenPlans.leader_against(self, squad_at)]
	var about := Mission.new()
	about.hundred = hundreds[squad_at]
	about.party = fit(party)
	about.count = count + leaders.size()
	about.enemy = enemy
	about.defending = defending
	about.hunting = after != null
	about.creature = "" if defending or after else creature_at(squad_at)
	about.chosen = leaders
	about.initiates = 1.0 if after else initiates(squad_at) if enemy == Faction.FOE else 0.0
	about.cornered = not range(hundreds.size()).any(func(i: int) -> bool: return i != squad_at and holder(i) == Faction.FOE)
	about.strained = party.size() > light_at(squad_at)
	return about


## The share of the Foe's people who are wizards. Bandits do its work at first,
## and always where it has only just arrived.
func initiates(hundred: int) -> float:
	if holder(hundred) == Faction.FOE:
		return clampf(counties[Atlas.county_of(hundred)].corruption / 80.0, 0.25, 1.0)
	return clampf(0.2 + week / 50.0, 0.0, 1.0)


## Applies the outcome of a battle to everyone who was in it, and to the hundred.
func finish_battle(about: Mission, outcome: Outcome) -> void:
	var victory := outcome.victory
	var fates := outcome.fates
	var health := outcome.health
	hunting = false
	var at_work := about.chosen.any(func(who: Chosen) -> bool: return who.errand == Chosen.Errand.WORK and not who.is_travelling())
	ChosenPlans.judge(self, about.chosen, victory, outcome.servants)
	var risen := _teach(victory, fates, outcome.beaten, outcome.deeds)
	steps = 0
	if victory and fates.values().all(func(fate: int) -> bool: return fate in [Fate.COMA, Fate.DEAD]) and Fate.COMA in fates.values():
		# Whoever holds the field has time to come round.
		var hardiest: Wizard = fates.find_key(Fate.COMA)
		fates[hardiest] = Fate.WOUNDED
		health[hardiest] = 0.1
	for wizard: Wizard in fates:
		match fates[wizard]:
			Fate.WOUNDED:
				wizard.recovery = WOUND_DAYS * (1.0 - health[wizard])
				wizard.note = ""
			Fate.COMA:
				wizard.recovery = COMA_DAYS
				wizard.note = Wizard.COMA
			Fate.DEAD, Fate.TAKEN:
				party.erase(wizard)
				wizards.erase(wizard)
				_leave_behind(wizard, victory)
				tell("%s is %s" % [wizard.title, "dead" if fates[wizard] == Fate.DEAD else "in the hands of the enemy"])
	if band and not band.can_travel():
		# There is nobody left to carry them away.
		for wizard in band.carried():
			party.erase(wizard)
			wizards.erase(wizard)
			_leave_behind(wizard, false)
			tell("%s is in the hands of the enemy" % wizard.title)
	var here := Atlas.county_of(squad_at)
	var county := counties[here]
	var where := Atlas.name_of(squad_at)
	if about.defending:
		threats = threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != squad_at)
		if victory:
			please(here, THANKS)
			Order.stir(hundreds[squad_at], Order.STOOD_FIRM)
			tell("%s is saved" % where)
			Annals.record(self, "saved", squad_at, {"by": about.enemy})
		else:
			tell("%s is lost" % where)
			Order.overrun(self, squad_at)
			var heir := Attacks.falls_to(self, squad_at, about.enemy)
			Annals.record_fall(self, squad_at, about.enemy, Faction.PLAYER, heir == about.enemy)
			take(squad_at, heir)
	elif about.hunting:
		if victory:
			please(here, THANKS)
			if at_work:
				county.darken(-ROOTED_OUT)
			tell("%s is rid of the Foe's servants" % where)
		else:
			tell("The squad is driven off, and the Foe's work in %s goes on" % where if at_work else "The squad is driven off, and the Foe's servants go on from %s" % where)
	elif victory:
		_plunder(about)
		# Nobody mourns a monster.
		if about.enemy != Faction.OUTLAWS or county.blamed == 0:
			please(here, RID_OF_A_MONSTER if about.creature else CONQUEST[about.enemy])
		if about.enemy == Faction.NOBODY and not about.creature:
			Allegiance.sway_county(self, here, Faction.WITCHFINDERS, Allegiance.ALARM)
		if about.enemy == Faction.OUTLAWS:
			Order.relieve(self, squad_at)
			tell("%s is rid of its bandits" % where)
			Annals.record(self, "cleared", squad_at)
			ask("cleared", Atlas.county_of(squad_at), squad_at)
		else:
			if about.creature:
				Order.relieve(self, squad_at)
			else:
				Order.overrun(self, squad_at)
			tell("%s is taken" % where)
			if about.creature:
				Annals.record(self, "monster", squad_at)
			else:
				Annals.record_fall(self, squad_at, Faction.PLAYER, about.enemy)
			take(squad_at, Faction.PLAYER)
	else:
		tell("The squad is driven out of %s" % where)
	_answer_for(county, outcome.wronged)
	if not victory and band:
		_fall_back()
	_put_to_bed()
	_drop_empty()
	for wizard in risen:
		if wizard in wizards:
			Reports.praise(self, wizard)
	_check_ending()


## The people turn against whoever killed their neighbours, whether or not it was
## meant.
func _answer_for(county: County, wronged: Dictionary) -> void:
	var where: String = Atlas.COUNTIES[counties.find(county)]["name"]
	for side: Faction.Side in wronged:
		var dead: int = wronged[side]
		if dead == 0:
			continue
		var who := Words.count(dead, "villager")
		Annals.record(self, "killed", squad_at, {"by": side, "count": dead})
		match side:
			Faction.PLAYER:
				for other in counties.size():
					please(other, -(BLOOD_PRICE if counties[other] == county else ILL_REPUTE) * dead)
				tell("Your squad killed %s. %s turns against the college" % [who, where])
			Faction.FOE, Faction.WITCHFINDERS:
				county.resent(side, HATED * dead)
				please(counties.find(county), TURNED_TO * dead)
				tell("%s killed %s. %s turns against them" % [Faction.NAMES[side], who, where])


## Everyone who comes home has learned something. A small squad learns more.
## Returns those who have reached another level.
func _teach(victory: bool, fates: Dictionary, beaten: float, deeds: Dictionary) -> Array[Wizard]:
	var risen: Array[Wizard] = []
	if fates.is_empty():
		return risen
	var share := beaten * PARTY / fates.size() + (Rules.WORTH_OF_WINNING if victory else 0)
	for wizard: Wizard in fates:
		if Fate.is_lost(fates[wizard]):
			continue
		wizard.battles += 1
		if wizard.learn(roundi(share + deeds.get(wizard, 0.0))) > 0:
			tell("%s is now level %d" % [wizard.title, wizard.level])
			risen.append(wizard)
	return risen


## What the lost were carrying comes home with the others if they won.
func _leave_behind(wizard: Wizard, victory: bool) -> void:
	for slot: String in wizard.worn:
		var id: String = wizard.worn[slot]
		if victory:
			store.append(id)
		elif Items.of(id).get("artefact", false):
			# It will turn up again one day.
			found.erase(id)
			tell("%s is lost" % Items.of(id)["name"])
	wizard.worn.clear()


## What the squad finds once it has won. Lairs hide artefacts, and so do the
## Foe's castles.
func _plunder(about: Mission) -> void:
	var treasure := ""
	if about.creature:
		treasure = Items.HOARDS[about.creature]
	if about.creature or about.enemy == Faction.FOE and Atlas.is_castle(squad_at):
		if treasure == "" or treasure in found:
			treasure = unfound()
	if treasure:
		found.append(treasure)
		store.append(treasure)
		tell("Among the bones is an artefact: %s" % Items.of(treasure)["name"] if about.creature else "In the treasury is an artefact: %s" % Items.of(treasure)["name"])
	elif rng.randf() < CHANCE_OF_SPOILS:
		var goods := Items.goods() + Items.crafts()
		var spoil := goods[rng.randi() % goods.size()]
		store.append(spoil)
		tell("The squad finds a %s" % Items.of(spoil)["name"].to_lower())


## An artefact that nobody has come across yet, or nothing.
func unfound() -> String:
	var left := Items.artefacts().filter(func(id: String) -> bool: return id not in found and id not in Items.HOARDS.values())
	return left[rng.randi() % left.size()] if not left.is_empty() else ""


## Whether a wizard is at the college, in a group or not, and so can use its
## stores.
func is_at_college(wizard: Wizard) -> bool:
	var with := band_of(wizard)
	return with == null or with.at == home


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
	return wizards.any(is_at_college)


func buy(id: String) -> bool:
	var price: int = Items.of(id).get("price", 0)
	if price == 0 or Items.is_crafted(id) or riches < price or not can_buy():
		return false
	riches -= price
	store.append(id)
	return true


## To friendly ground next door that no other group is on, or home if there is none.
func _fall_back() -> void:
	var free := Array(Atlas.borders[squad_at]).filter(func(near: int) -> bool: return near == home or band_at(near) == null)
	for near: int in free:
		if holder(near) == Faction.PLAYER:
			squad_at = near
			return
	for near: int in free:
		if not is_hostile(near):
			squad_at = near
			return
	squad_at = home


## Chance of winning a battle that is settled without being fought.
func odds() -> float:
	var about := mission()
	var strength := 0.0
	for wizard in about.party:
		strength += prowess * (1.0 + (wizard.level - 1) * WORTH_OF_LEVEL + wizard.memorised.size() * WORTH_OF_SPELL)
	var ours := pow(strength, 2.0)
	var theirs: float = (about.count - about.chosen.size()) * (1.0 + 0.2 * about.initiates)
	for who in about.chosen:
		theirs += who.might()
	return ours / (ours + pow(theirs, 2.0))


func settle_battle() -> void:
	var about := mission()
	var chance := odds()
	var victory := rng.randf() < chance
	var fates := {}
	var health := {}
	for wizard in about.party:
		var left := 1.0 - rng.randf() * (1.35 - chance * (0.85 if victory else 0.35))
		health[wizard] = clampf(left, 0.1, 1.0)
		fates[wizard] = Fate.WOUNDED
		if left <= 0.0:
			fates[wizard] = Fate.COMA if victory or rng.randf() < 0.6 else Fate.DEAD
		elif left > 0.7:
			health[wizard] = 1.0
			fates[wizard] = Fate.UNHURT
	var each: float = Rules.worth("brute") * about.count + (0.0 if about.creature else Rules.worth("chief") - Rules.worth("brute"))
	var servants := {}
	for who in about.chosen:
		servants[who] = Outcome.Parting.of(victory and (about.cornered or rng.randf() < 0.3), rng.randf_range(0.2, 0.5) if victory else rng.randf_range(0.6, 1.0))
	finish_battle(about, Outcome.of(victory, fates, health, each * (1.0 if victory else 0.4), {}, servants))


# --- The end of the week ---

## Whether an attack is about to fall on the group, which must fight it first.
func must_defend() -> bool:
	return _is_attacked(band)


func _is_attacked(who: Band) -> bool:
	return who != null and is_threatened(who.at) and holder(who.at) == Faction.PLAYER and not fit(who.wizards).is_empty()


## Where the group can get away to from an attack: the nearest friendly hundred,
## or else a neutral one, that isn't about to be attacked too. -1 if there is
## none. Those with someone to carry home go to the college if it is as near.
## Nobody abandons the college.
func refuge() -> int:
	if band == null or squad_at == home:
		return -1
	var near: Array = Array(Atlas.borders[squad_at])
	if is_door(squad_at) and steps >= DOOR_STEPS:
		near.append_array(_doors())
	near = near.filter(func(at: int) -> bool:
		return at == home or at != squad_at and band_at(at) == null and not is_hostile(at) and not is_threatened(at) and party.size() <= maxi(light_at(at), light_at(squad_at)))
	if home in near and not band.carried().is_empty():
		return home
	for wanted: Callable in [func(at: int) -> bool: return holder(at) == Faction.PLAYER, func(_at: int) -> bool: return true]:
		var fitting := near.filter(wanted)
		if not fitting.is_empty():
			return fitting[0]
	return -1


## Gets away from an attack on the group, with those it carries, and leaves the
## garrison to meet it alone. It takes the rest of the week.
func retreat() -> bool:
	var to := refuge()
	if not must_defend() or to < 0 or not questions.is_empty() or ending:
		return false
	tell("%s leaves %s to its garrison, and falls back to %s" % [band.title(), Atlas.name_of(squad_at), Atlas.name_of(to)])
	squad_at = to
	steps = 0
	_put_to_bed()
	return true


## A group that must fight before the week can end, or null.
func attacked_band() -> Band:
	for each in bands:
		if _is_attacked(each):
			return band if must_defend() else each
	return null


## Whether the college is about to be attacked with nobody but idle wizards in it.
func must_form_band() -> bool:
	return is_threatened(home) and holder(home) == Faction.PLAYER and not fit(at_college()).is_empty() \
			and not bands.any(func(each: Band) -> bool: return each.at == home and _is_attacked(each))


## Whether every group has made its move, so that nothing is forgotten if the
## week ends now.
func is_week_done() -> bool:
	if ending or not questions.is_empty() or attacked_band() or must_form_band():
		return false
	if bands.is_empty():
		return fit(at_college()).all(func(wizard: Wizard) -> bool: return wizard.has_work())
	return bands.all(_has_moved)


## Whether a group has marched or acted this week, or has nothing it can do. One
## that could still attack where it stands hasn't finished.
func _has_moved(who: Band) -> bool:
	if who.steps <= 0:
		return true
	var able := not fit(who.wizards).is_empty()
	if able and holder(who.at) != Faction.PLAYER:
		return false
	if who.steps < STEPS or not able and who.at == home:
		return true
	var was := band
	band = who
	var stuck := in_range().size() <= 1
	band = was
	return stuck


func end_week() -> bool:
	if ending or not questions.is_empty() or attacked_band() or must_form_band():
		return false
	_drop_empty()
	news.clear()
	week += 1
	for each in bands:
		each.steps = STEPS
	riches = maxi(0, riches + income())
	for wizard in wizards:
		if is_studying(wizard):
			_go_on_studying(wizard)
		elif is_crafting(wizard):
			_go_on_crafting(wizard)
		if wizard.is_in_coma() and band_of(wizard):
			continue
		wizard.recovery = maxf(0.0, wizard.recovery - 7.0 * (1.0 + wizard.boon("healing")))
	for i in hundreds.size():
		hundreds[i].pass_days(7.0, 0.0 if counties[Atlas.county_of(i)].corruption >= 60.0 else 1.0)
	Attacks.resolve(self)
	for i in counties.size():
		_change_county(i)
	Order.pass_week(self)
	Allegiance.pass_week(self)
	Order.notice(self)
	ChosenPlans.work(self)
	Attacks.plan(self)
	Reports.gather(self)
	_check_ending()
	return true


func _change_county(i: int) -> void:
	var county := counties[i]
	for side: Faction.Side in county.hatred.keys():
		county.resent(side, -FORGETTING)
	if county.ruler == Faction.FOE:
		county.darken(DARKENING)
	else:
		county.darken(-FADING)


func _check_ending() -> void:
	if ending:
		return
	if holder(home) != Faction.PLAYER:
		ending = "The college has fallen. The dark, or the pyre, takes everything."
		return
	if ruled_by(Faction.FOE).is_empty() and ChosenPlans.living(self).is_empty():
		# With nobody to serve it, what it still holds falls away by itself.
		for hundred in hundreds:
			if hundred.holder == Faction.FOE:
				hundred.holder = Faction.NOBODY
	if ChosenPlans.living(self).is_empty() and not hundreds.any(func(hundred: Hundred) -> bool: return hundred.holder == Faction.FOE):
		won = true
		ending = "The Foe is driven from the land. " + _truce()


## Whether a hundred is near a group, or in a county where the college holds land.
func is_near(hundred: int) -> bool:
	if held_by(Faction.PLAYER, Atlas.county_of(hundred)) > 0:
		return true
	return not bands.is_empty() and far_from(bands.map(func(each: Band) -> int: return each.at))[hundred] <= ChosenPlans.ALARM


func can_hunt() -> bool:
	return ChosenPlans.quarry(self) != null and steps > 0 and not fit(party).is_empty() and not must_defend() and questions.is_empty() and not ending


## The land's future depends on how it is divided.
func _truce() -> String:
	match Treaty.peace_of(self):
		Treaty.Peace.RULED:
			return "But magic rules nearly everywhere, and people wonder what has changed."
		Treaty.Peace.FADED:
			return "But little is left of magic, and before long there will be none."
	return "The land is divided between magic and science, and the truce holds."


func tell(what: String) -> void:
	news.append(what)


## Writes down something worth remembering once the war is over.
func chronicle_deed(what: String, at: int, who := "") -> void:
	chronicle.append({"what": what, "week": week, "at": at, "who": who})


# --- Saving ---

func save(path: String, spares := 0) -> bool:
	return SavedGame.write(self, path, spares)


## Null if there is no such game, or it can't be read. See SavedGame.trouble.
static func load_from(path: String) -> Realm:
	return SavedGame.read(path)

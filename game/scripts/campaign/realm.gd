class_name Realm
extends RefCounted
## The strategic game: who holds every hundred and county, week by week. It
## knows nothing of the screen, so whole campaigns can be played in a test.

enum Faction { NOBODY, PLAYER, FOE, WITCHFINDERS }

const SIDE_NAMES := {Faction.NOBODY: "Independent", Faction.PLAYER: "The college", Faction.FOE: "The Foe", Faction.WITCHFINDERS: "The witchfinders"}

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
## How many times more of them take up arms there, and the most there can be.
const HOSTILE_NUMBERS := 1.5
const LARGEST_FORCE := 16
## Consent below which an independent hundred is hostile.
const UNFRIENDLY := 40.0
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
## Consent at which a hundred will declare for the college without a fight.
const WILLING := 60.0
## Corruption at which a county ruled by force goes over to the Foe.
const LOST_TO_DARKNESS := 75.0
## Days in bed for losing all but the last of one's health, and in a coma.
const WOUND_DAYS := 45.0
const COMA_DAYS := 84.0
## Consent won by driving a creature out of its lair.
const RID_OF_A_MONSTER := 5.0
## Chance of finding something ordinary after a battle.
const CHANCE_OF_SPOILS := 0.5
## How much each level above the first adds to what a wizard is worth.
const WORTH_OF_LEVEL := 0.05
## And for each spell they have memorised.
const WORTH_OF_SPELL := 0.06
## The witchfinders leave the college alone for this many weeks.
const GRACE := 8

## The most of the Foe's chosen who can stand each other's company.
const TOGETHER := 3
## How likely a side is to go through with what it has plotted.
const RESOLVE := 0.75
## How much likelier an attack is to succeed with one of them to lead it.
const LEADERSHIP := 0.15
## How near a group must come to the Foe's land to bring them home, and how near
## they must be to be seen.
const ALARM := 2
## The week that the first of them goes out to work in the counties, the most
## who do so at once, the corruption they add each week, and what it takes to
## raise a hundred.
const FIRST_WORK := 3
const WORKERS := 2
const CORRUPTING := 4.5
const RIPE := 35.0
## Enemies with one of them when they are found at it.
const ESCORT := 5
## Chance that one of them learns something from taking a hundred.
const CHANCE_TO_RISE := 0.25
## Days they need to get over losing all their health.
const CHOSEN_REST := 35.0

static var current: Realm


class County:
	var ruler := Faction.NOBODY
	## How willingly its people would be ruled by the college, out of 100.
	var consent := 50.0
	## The mark the Foe has left on it, out of 100.
	var corruption := 0.0
	## Soldiers the college has paid for, from 0 to 3, and gifts it has made.
	var guard := 0
	var gifts := 0


## Some wizards who left the college together. They fight together, and stay
## together until they are back.
class Band:
	var at := 0
	var steps := STEPS
	var wizards: Array[Wizard] = []

	func title() -> String:
		if wizards.is_empty():
			return "An empty group"
		return "%s's group" % (awake() if can_travel() else wizards)[0].title

	## Those who can walk, and carry the others.
	func awake() -> Array[Wizard]:
		return wizards.filter(func(wizard: Wizard) -> bool: return not wizard.is_in_coma())

	func carried() -> Array[Wizard]:
		return wizards.filter(func(wizard: Wizard) -> bool: return wizard.is_in_coma())

	func can_travel() -> bool:
		return not awake().is_empty()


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
## Items that nobody is carrying, and the artefacts found so far.
var store: Array[String] = []
var found: Array[String] = []
## What one wizard is worth in a battle that is settled without being fought.
var prowess := 1.7
var rng := RandomNumberGenerator.new()


static func create(from_seed: int, everyone := false) -> Realm:
	Atlas.survey()
	var realm := Realm.new()
	realm.rng.seed = from_seed
	for i in Atlas.COUNTIES.size():
		var county := County.new()
		county.consent = Atlas.COUNTIES[i]["welcome"]
		realm.counties.append(county)
	for i in Atlas.cells.size():
		realm.hundreds.append(Hundred.create(Atlas.name_of(i), _kind_of(i), from_seed * 100 + i))
		realm.hundreds[i].style = "palace" if Atlas.name_of(i) == "The Black Palace" else Atlas.COUNTIES[Atlas.county_of(i)]["land"]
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
	if everyone:
		realm.riches = TEST_RICHES
		for id: String in Wizard.NAMES:
			for i in Wizard.NAMES[id].size():
				if Wizard.NAMES[id][i] not in realm.known:
					realm._join(Wizard.create(id, i))
	realm.store.assign(Items.STORES)
	realm.form_band()
	realm._plan_attacks()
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


func holder(hundred: int) -> Faction:
	return hundreds[hundred].holder


func held_by(side: Faction, county: int) -> int:
	return Atlas.hundreds_of(county).filter(func(i: int) -> bool: return holder(i) == side).size()


func ruled_by(side: Faction) -> Array:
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
	return roundi(people(county) * TAX * (0.5 if counties[county].consent < 25.0 else 1.0))


## Change in consent each week under the college's rule.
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
	if toll(hundred) == HOSTILE_STEPS and creature_at(hundred) == "":
		count = mini(roundi(count * HOSTILE_NUMBERS), LARGEST_FORCE)
	return count


# --- The lamp ---

## Steps to every hundred from the nearest of these, whatever the country.
func _far_from(places: Array) -> Dictionary:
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
	return light_after(_far_from(_lamps())[hundred])


## Steps it takes to enter a hundred.
func toll(hundred: int) -> int:
	match holder(hundred):
		Faction.PLAYER: return 1
		Faction.NOBODY: return HOSTILE_STEPS if counties[Atlas.county_of(hundred)].consent < UNFRIENDLY else 1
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
	var found := _marches()
	var far := _far_from(_lamps())
	for at: int in found.keys():
		var light := light_after(far[at])
		if at != squad_at and party.size() > light and light <= light_after(far[squad_at]):
			found.erase(at)
	for other in bands:
		if other != band and other.at != home:
			found.erase(other.at)
	return found


func _marches() -> Dictionary:
	var found := {squad_at: 0}
	var queue: Array[int] = [squad_at]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		if at != squad_at and is_hostile(at):
			continue
		var next := Array(Atlas.borders[at])
		if is_door(at):
			next.append_array(_doors())
		for near: int in next:
			var cost: int = found[at] + toll(near)
			if cost <= steps and cost < found.get(near, 99):
				found[near] = cost
				queue.append(near)
	return found


## Whether the group is only kept out of a hundred by its light.
func is_too_dark(hundred: int) -> bool:
	return band != null and hundred not in in_range() and hundred in _marches() and party.size() > light_at(hundred)


func is_hostile(hundred: int) -> bool:
	return holder(hundred) in [Faction.FOE, Faction.WITCHFINDERS]


## Every castle that the college holds has a hidden door to it, a step away.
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
## a second. Those who are studying are left to it.
func muster() -> void:
	if not can_change_party():
		return
	party.clear()
	for second in [false, true]:
		for wizard in fit(at_college()):
			if wizard.studying:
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
	var group := band_of(wizard)
	if group:
		group.wizards.erase(wizard)
		_drop_empty()


## Whether they are at work on a spell, and not away with a group.
func is_studying(wizard: Wizard) -> bool:
	return wizard.studying != "" and not wizard.is_in_coma() and band_of(wizard) == null


## Whether they could be learning a spell that they have room for.
func should_study(wizard: Wizard) -> bool:
	return wizard.studying == "" and wizard.spells.size() < wizard.room() and not wizard.unknown_spells().is_empty() and why_not_study(wizard) == ""


func _go_on_studying(wizard: Wizard) -> void:
	var id := wizard.studying
	wizard.studied[id] = wizard.studied.get(id, 0) + 1
	if wizard.weeks_to_learn(id) <= 0:
		wizard.learn_spell(id)
		tell("%s has learned %s" % [wizard.title, Rules.ABILITIES[id]["name"]])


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
	return holder(hundred) == Faction.NOBODY and counties[Atlas.county_of(hundred)].consent >= WILLING


func ask_allegiance() -> bool:
	if not is_willing(squad_at) or steps <= 0 or not questions.is_empty() or ending:
		return false
	steps = 0
	tell("%s declares for the college" % Atlas.name_of(squad_at))
	take(squad_at, Faction.PLAYER)
	return true


func take(hundred: int, side: Faction) -> void:
	var county := Atlas.county_of(hundred)
	var before := holder(hundred)
	hundreds[hundred].holder = side
	if before == side:
		return
	var ruler := counties[county].ruler
	if ruler != Faction.NOBODY and not _is_enough(ruler, county):
		counties[county].ruler = Faction.NOBODY
		tell("%s no longer rules %s" % [SIDE_NAMES[ruler], Atlas.COUNTIES[county]["name"]] if ruler != Faction.WITCHFINDERS else "The witchfinders no longer rule %s" % Atlas.COUNTIES[county]["name"])
		if side == Faction.NOBODY:
			# Set free: the last of the old ruler's people leave too.
			_give(county, Faction.NOBODY)
	if side in [Faction.PLAYER, Faction.FOE] and counties[county].ruler != side and _is_enough(side, county):
		if side == Faction.PLAYER:
			_ask("rule", county)
		else:
			_give(county, Faction.FOE)
			tell("%s has fallen to the Foe" % Atlas.COUNTIES[county]["name"])
	_scatter_chosen()
	_check_ending()


func _is_enough(side: Faction, county: int) -> bool:
	return holder(Atlas.castle_of(county)) == side and held_by(side, county) >= ENOUGH


## Hands a whole county over.
func _give(county: int, side: Faction) -> void:
	counties[county].ruler = side
	for i: int in Atlas.hundreds_of(county):
		hundreds[i].holder = side
	counties[county].guard = 0
	_scatter_chosen()
	threats = threats.filter(func(threat: Dictionary) -> bool: return Atlas.county_of(threat["at"]) != county or not _is_magical(side) and threat["by"] == Faction.WITCHFINDERS)
	threats = threats.filter(func(threat: Dictionary) -> bool: return holder(threat["at"]) != threat["by"])


static func _is_magical(side: Faction) -> bool:
	return side in [Faction.PLAYER, Faction.FOE]


func _ask(what: String, county: int) -> void:
	if not questions.any(func(question: Dictionary) -> bool: return question["county"] == county):
		questions.append({"what": what, "county": county})


## Whether to rule a county that has been taken, or leave it to itself.
func settle_county(county: int, rule: bool) -> void:
	_answered(county)
	var where: String = Atlas.COUNTIES[county]["name"]
	if rule:
		_give(county, Faction.PLAYER)
		tell("The college now rules %s" % where)
	else:
		_give(county, Faction.NOBODY)
		counties[county].consent = minf(100.0, counties[county].consent + 25.0)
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
	counties[county].consent = minf(100.0, counties[county].consent + 20.0)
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
			_give(county, Faction.NOBODY)
			counties[county].consent = 20.0
			tell("%s has its independence" % where)
		"pay":
			if riches < gift_cost(county):
				return false
			_answered(county)
			give_gift(county)
			tell("The rebels of %s are bought off" % where)
		"crush":
			_answered(county)
			counties[county].consent = 30.0
			counties[county].corruption += 30.0
			tell("The rebels of %s are put down, and something dark takes root" % where)
			if counties[county].corruption >= LOST_TO_DARKNESS:
				_give(county, Faction.FOE)
				tell("%s has learned to love force, and goes over to the Foe" % where)
	_check_ending()
	return true


func _answered(county: int) -> void:
	questions = questions.filter(func(question: Dictionary) -> bool: return question["county"] != county)


# --- Battles ---

## Which creature the squad would meet if it went into a hundred, or nothing.
## Raiders and the witchfinders fight for themselves.
func creature_at(hundred: int) -> String:
	return hundreds[hundred].lair if holder(hundred) in [Faction.NOBODY, Faction.FOE] else ""


## Everything a battle needs to know. If the squad's hundred is under attack it
## defends, and otherwise it attacks, or goes after one of the Foe's chosen.
func mission() -> Dictionary:
	var after := quarry() if hunting else null
	var defending := after == null and holder(squad_at) == Faction.PLAYER
	var enemy := Faction.FOE if after else holder(squad_at)
	var count := garrison(squad_at)
	var leaders: Array[Chosen] = []
	if after:
		count = ESCORT
		leaders = [after]
	elif holder(squad_at) == Faction.FOE:
		leaders = chosen_at(squad_at)
	if defending:
		for threat in threats:
			if threat["at"] == squad_at:
				enemy = threat["by"]
		count = clampi(5 + week / 20, 5, 9)
		if enemy == Faction.FOE and leader_against(squad_at):
			leaders = [leader_against(squad_at)]
	return {"hundred": hundreds[squad_at], "party": fit(party), "count": count + leaders.size(), "enemy": enemy, "defending": defending, "creature": "" if defending or after else creature_at(squad_at),
			"hunting": after != null, "chosen": leaders, "initiates": 1.0 if after else initiates(squad_at) if enemy == Faction.FOE else 0.0,
			"cornered": not range(hundreds.size()).any(func(i: int) -> bool: return i != squad_at and holder(i) == Faction.FOE), "strained": party.size() > light_at(squad_at)}


## The share of the Foe's people who are wizards. Bandits do its work at first,
## and always where it has only just arrived.
func initiates(hundred: int) -> float:
	if holder(hundred) == Faction.FOE:
		return clampf(counties[Atlas.county_of(hundred)].corruption / 80.0, 0.25, 1.0)
	return clampf(0.2 + week / 50.0, 0.0, 1.0)


## Applies what became of each wizard. `fates` gives each a name for how they
## ended the battle, and `health` the share of health they had left. `beaten` is
## what the enemies they beat were worth, and `deeds` what each wizard adds.
## `servants` says how each of the Foe's chosen came out of it.
func finish_battle(victory: bool, fates: Dictionary, health: Dictionary, beaten := 0.0, deeds := {}, servants := {}) -> void:
	var about := mission()
	hunting = false
	_judge_chosen(about["chosen"], victory, servants)
	var risen := _teach(victory, fates, beaten, deeds)
	steps = 0
	if victory and fates.values().all(func(fate: String) -> bool: return fate in [Fallen.COMA, Fallen.DEAD]) and Fallen.COMA in fates.values():
		# Whoever holds the field has time to come round.
		var hardiest: Wizard = fates.find_key(Fallen.COMA)
		fates[hardiest] = Fallen.WOUNDED
		health[hardiest] = 0.1
	for wizard: Wizard in fates:
		match fates[wizard]:
			Fallen.WOUNDED:
				wizard.recovery = WOUND_DAYS * (1.0 - health[wizard])
				wizard.note = ""
			Fallen.COMA:
				wizard.recovery = COMA_DAYS
				wizard.note = Wizard.COMA
			Fallen.DEAD, Fallen.TAKEN:
				party.erase(wizard)
				wizards.erase(wizard)
				_leave_behind(wizard, victory)
				tell("%s is %s" % [wizard.title, "dead" if fates[wizard] == Fallen.DEAD else "in the hands of the enemy"])
	if band and not band.can_travel():
		# There is nobody left to carry them away.
		for wizard in band.carried():
			party.erase(wizard)
			wizards.erase(wizard)
			_leave_behind(wizard, false)
			tell("%s is in the hands of the enemy" % wizard.title)
	var county := counties[Atlas.county_of(squad_at)]
	var where := Atlas.name_of(squad_at)
	if about["defending"]:
		threats = threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != squad_at)
		if victory:
			county.consent = minf(100.0, county.consent + 10.0)
			tell("%s is saved" % where)
		else:
			tell("%s is lost" % where)
			take(squad_at, Faction.FOE if about["enemy"] == Faction.FOE else Faction.NOBODY)
	elif about["hunting"]:
		if victory:
			county.consent = minf(100.0, county.consent + 10.0)
			county.corruption = maxf(0.0, county.corruption - 15.0)
			tell("%s is rid of the Foe's servants" % where)
		else:
			tell("The squad is driven off, and the Foe's work in %s goes on" % where)
	elif victory:
		_plunder(about)
		# Nobody mourns a monster.
		county.consent = clampf(county.consent + (RID_OF_A_MONSTER if about["creature"] else {Faction.FOE: 8.0, Faction.NOBODY: -10.0, Faction.WITCHFINDERS: -5.0}[about["enemy"]]), 0.0, 100.0)
		tell("%s is taken" % where)
		take(squad_at, Faction.PLAYER)
	else:
		tell("The squad is driven out of %s" % where)
	if not victory and band:
		_fall_back()
	_put_to_bed()
	_drop_empty()
	for wizard in risen:
		if wizard in wizards:
			Reports.praise(self, wizard)
	_check_ending()


## Everyone who comes home has learned something. A small squad learns more.
## Returns those who have reached another level.
func _teach(victory: bool, fates: Dictionary, beaten: float, deeds: Dictionary) -> Array[Wizard]:
	var risen: Array[Wizard] = []
	if fates.is_empty():
		return risen
	var share := beaten * PARTY / fates.size() + (Rules.WORTH_OF_WINNING if victory else 0)
	for wizard: Wizard in fates:
		if fates[wizard] in [Fallen.DEAD, Fallen.TAKEN]:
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
func _plunder(about: Dictionary) -> void:
	var treasure := ""
	if about["creature"]:
		treasure = Items.HOARDS[about["creature"]]
	if about["creature"] or about["enemy"] == Faction.FOE and Atlas.is_castle(squad_at):
		if treasure == "" or treasure in found:
			treasure = _unfound()
	if treasure:
		found.append(treasure)
		store.append(treasure)
		tell("Among the bones is an artefact: %s" % Items.of(treasure)["name"] if about["creature"] else "In the treasury is an artefact: %s" % Items.of(treasure)["name"])
	elif rng.randf() < CHANCE_OF_SPOILS:
		var goods := Items.goods()
		var spoil := goods[rng.randi() % goods.size()]
		store.append(spoil)
		tell("The squad finds a %s" % Items.of(spoil)["name"].to_lower())


## An artefact that nobody has come across yet, or nothing.
func _unfound() -> String:
	var left := Items.artefacts().filter(func(id: String) -> bool: return id not in found and id not in Items.HOARDS.values())
	return left[rng.randi() % left.size()] if not left.is_empty() else ""


## Puts something from the store on a wizard, and whatever was there back.
func give(wizard: Wizard, id: String, slot: String) -> bool:
	if id not in store or not Items.fits(id, slot):
		return false
	store.erase(id)
	take_back(wizard, slot)
	wizard.worn[slot] = id
	return true


func take_back(wizard: Wizard, slot: String) -> void:
	if slot in wizard.worn:
		store.append(wizard.worn[slot])
		wizard.worn.erase(slot)


## The college's suppliers deliver to castles in counties it rules, or to whoever is
## at home.
func can_buy() -> bool:
	return has_lamp(squad_at) or not at_college().is_empty()


func buy(id: String) -> bool:
	var price: int = Items.of(id).get("price", 0)
	if price == 0 or riches < price or not can_buy():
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
	for wizard: Wizard in about["party"]:
		strength += prowess * (1.0 + (wizard.level - 1) * WORTH_OF_LEVEL + wizard.memorised.size() * WORTH_OF_SPELL)
	var ours := pow(strength, 2.0)
	var theirs: float = (about["count"] - about["chosen"].size()) * (1.0 + 0.2 * about["initiates"])
	for who: Chosen in about["chosen"]:
		theirs += who.might()
	return ours / (ours + pow(theirs, 2.0))


func settle_battle() -> void:
	var about := mission()
	var chance := odds()
	var victory := rng.randf() < chance
	var fates := {}
	var health := {}
	for wizard: Wizard in about["party"]:
		var left := 1.0 - rng.randf() * (1.35 - chance * (0.85 if victory else 0.35))
		health[wizard] = clampf(left, 0.1, 1.0)
		fates[wizard] = Fallen.WOUNDED
		if left <= 0.0:
			fates[wizard] = Fallen.COMA if victory or rng.randf() < 0.6 else Fallen.DEAD
		elif left > 0.7:
			health[wizard] = 1.0
			fates[wizard] = Fallen.UNHURT
	var each: float = Rules.WORTH["brute"] * about["count"] + (0.0 if about["creature"] else Rules.WORTH["chief"] - Rules.WORTH["brute"])
	var servants := {}
	for who: Chosen in about["chosen"]:
		servants[who] = {"dead": victory and (about["cornered"] or rng.randf() < 0.3), "health": rng.randf_range(0.2, 0.5) if victory else rng.randf_range(0.6, 1.0)}
	finish_battle(victory, fates, health, each * (1.0 if victory else 0.4), {}, servants)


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
	if is_door(squad_at):
		near.append_array(_doors())
	near = near.filter(func(at: int) -> bool:
		return at == home or at != squad_at and band_at(at) == null and not is_hostile(at) and not is_threatened(at) and party.size() <= maxi(light_at(at), light_at(squad_at)))
	if home in near and not band.carried().is_empty():
		return home
	for wanted: Callable in [func(at: int) -> bool: return holder(at) == Faction.PLAYER, func(_at: int) -> bool: return true]:
		var found := near.filter(wanted)
		if not found.is_empty():
			return found[0]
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
		return fit(at_college()).all(func(wizard: Wizard) -> bool: return wizard.studying != "")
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
		if wizard.is_in_coma() and band_of(wizard):
			continue
		wizard.recovery = maxf(0.0, wizard.recovery - 7.0 * (1.0 + wizard.boon("healing")))
	for i in hundreds.size():
		hundreds[i].pass_days(7.0, 0.0 if counties[Atlas.county_of(i)].corruption >= 60.0 else 1.0)
	_resolve_attacks()
	for i in counties.size():
		_change_county(i)
	_chosen_at_work()
	_plan_attacks()
	Reports.gather(self)
	_check_ending()
	return true


func _change_county(i: int) -> void:
	var county := counties[i]
	if county.ruler == Faction.FOE:
		county.corruption = minf(100.0, county.corruption + 2.5)
	else:
		county.corruption = maxf(0.0, county.corruption - 1.0)
	if county.ruler == Faction.PLAYER:
		county.consent = clampf(county.consent + drift(i), 0.0, 100.0)
		if county.consent <= 0.0:
			_ask("rebels", i)
			tell("%s has risen against the college" % Atlas.COUNTIES[i]["name"])
	else:
		county.consent = move_toward(county.consent, Atlas.COUNTIES[i]["welcome"], 0.5)


func _resolve_attacks() -> void:
	for threat: Dictionary in threats.duplicate():
		var at: int = threat["at"]
		if holder(at) == threat["by"] or rng.randf() >= chance_to_fall(at, threat["by"]):
			if holder(at) == Faction.PLAYER:
				tell("%s holds against %s" % [Atlas.name_of(at), SIDE_NAMES[threat["by"]].to_lower()])
			continue
		if holder(at) == Faction.PLAYER:
			tell("%s falls to %s" % [Atlas.name_of(at), SIDE_NAMES[threat["by"]].to_lower()])
		var leader := leader_against(at)
		if leader and threat["by"] == Faction.FOE and rng.randf() < CHANCE_TO_RISE:
			leader.rise()
		take(at, Faction.FOE if threat["by"] == Faction.FOE else Faction.NOBODY)
	threats.clear()


## Chance that a hundred falls to an attack that the squad doesn't meet.
func chance_to_fall(at: int, to: Faction) -> float:
	var county := counties[Atlas.county_of(at)]
	var chance := 0.0
	if to == Faction.FOE:
		# People who trust the college know the Foe for what it is.
		chance = 0.62 - 0.08 * people(Atlas.county_of(at)) + county.corruption * 0.003 - county.consent * 0.002
		if holder(at) == Faction.PLAYER:
			# Magical rule is a door that the Foe knows how to open.
			chance += 0.12
		if leader_against(at):
			chance += LEADERSHIP
	elif holder(at) == Faction.FOE:
		chance = 0.40 + 0.04 * people(Atlas.county_of(at)) - county.corruption * 0.003
	else:
		chance = 0.45 - county.consent * 0.003
	if Atlas.is_castle(at) or at == home:
		chance -= 0.15
	return clampf(chance - county.guard * 0.12, 0.05, 0.9)


## Each side picks its targets for the coming week, and word gets out.
func _plan_attacks() -> void:
	_plan(Faction.FOE, 1 + ruled_by(Faction.FOE).size() / 4)
	_send_chosen()
	if week >= GRACE:
		_plan(Faction.WITCHFINDERS, 1 + (ruled_by(Faction.NOBODY).size() + ruled_by(Faction.WITCHFINDERS).size()) / 6)
	plots.clear()
	for side: Faction in [Faction.FOE, Faction.WITCHFINDERS]:
		var at := _pick_target(side) if side == Faction.FOE or week + 1 >= GRACE else -1
		if at >= 0:
			plots.append({"by": side, "at": at})


func _plan(side: Faction, count: int) -> void:
	for plot in plots:
		if plot["by"] == side and count > 0 and not is_threatened(plot["at"]) and _wants(side, plot["at"]) and rng.randf() < RESOLVE:
			threats.append({"by": side, "at": plot["at"]})
			count -= 1
	for attack in count:
		var at := _pick_target(side)
		if at >= 0:
			threats.append({"by": side, "at": at})


## Somewhere that a side would like to have and isn't attacking yet, or -1.
func _pick_target(side: Faction) -> int:
	var weights := {}
	var total := 0.0
	for i in hundreds.size():
		if is_threatened(i) or not _wants(side, i):
			continue
		var weight := chance_to_fall(i, side)
		if side == Faction.FOE and held_by(side, Atlas.county_of(i)) > 0:
			weight *= 2.5
		if side == Faction.WITCHFINDERS and counties[Atlas.county_of(i)].ruler != holder(i):
			weight *= 1.5
		weights[i] = weight
		total += weight
	var pick := rng.randf() * total
	for i: int in weights:
		pick -= weights[i]
		if pick <= 0.0:
			return i
	return -1


func _wants(side: Faction, at: int) -> bool:
	if side == Faction.FOE:
		return holder(at) != Faction.FOE and Array(Atlas.borders[at]).any(func(near: int) -> bool: return holder(near) == Faction.FOE)
	return _is_magical(holder(at)) and Array(Atlas.borders[at]).any(func(near: int) -> bool: return not _is_magical(holder(near)))


func _check_ending() -> void:
	if ending:
		return
	if holder(home) != Faction.PLAYER:
		ending = "The college has fallen. The dark, or the pyre, takes everything."
		return
	if ruled_by(Faction.FOE).is_empty() and living_chosen().is_empty():
		# With nobody to serve it, what it still holds falls away by itself.
		for hundred in hundreds:
			if hundred.holder == Faction.FOE:
				hundred.holder = Faction.NOBODY
	if living_chosen().is_empty() and not hundreds.any(func(hundred: Hundred) -> bool: return hundred.holder == Faction.FOE):
		won = true
		ending = "The Foe is driven from the land. " + _truce()


# --- The Foe's chosen ---

func living_chosen() -> Array[Chosen]:
	return chosen.filter(func(who: Chosen) -> bool: return not who.dead)


## Those on their feet in one of the Foe's hundreds.
func chosen_at(hundred: int) -> Array[Chosen]:
	return living_chosen().filter(func(who: Chosen) -> bool: return who.at == hundred and who.errand == Chosen.Errand.GUARD)


## Who leads the Foe's attack on a hundred, or null.
func leader_against(hundred: int) -> Chosen:
	for who in living_chosen():
		if who.at == hundred and who.errand == Chosen.Errand.LEAD:
			return who
	return null


## Whether the college knows where one of them is: at the head of an attack, near
## a group, where it rules, or wherever a report has placed them.
func is_seen(who: Chosen) -> bool:
	if who.dead or who.at < 0:
		return false
	return who.errand == Chosen.Errand.LEAD or who.sighted == who.at or _is_near(who.at)


## Whether a hundred is near a group, or in a county where the college holds land.
func _is_near(hundred: int) -> bool:
	if held_by(Faction.PLAYER, Atlas.county_of(hundred)) > 0:
		return true
	return not bands.is_empty() and _far_from(bands.map(func(each: Band) -> int: return each.at))[hundred] <= ALARM


## One of them at work in the hundred where the group is, or null.
func quarry() -> Chosen:
	for who in living_chosen():
		if band and who.at == squad_at and who.errand == Chosen.Errand.WORK:
			return who
	return null


func can_hunt() -> bool:
	return quarry() != null and steps > 0 and not fit(party).is_empty() and not must_defend() and questions.is_empty() and not ending


## What becomes of those who were in a battle.
func _judge_chosen(who_came: Array, victory: bool, servants: Dictionary) -> void:
	for who: Chosen in who_came:
		var after: Dictionary = servants.get(who, {"dead": false, "health": 0.5})
		if not who.met:
			who.met = true
			Reports.record(self, "The college library", "%s. %s" % [who.title, who.story], -1, "story", who.title)
		if after["dead"]:
			who.dead = true
			who.at = -1
			tell("%s is dead" % who.title)
			var treasure := _unfound() if victory else ""
			if treasure:
				found.append(treasure)
				store.append(treasure)
				tell("They were carrying an artefact: %s" % Items.of(treasure)["name"])
		elif victory:
			who.recovery = CHOSEN_REST * (1.0 - after["health"])
			_hide(who)
			tell("%s has got away" % who.title)
		else:
			who.recovery = CHOSEN_REST * maxf(0.0, 0.7 - after["health"])
			who.rise()
			tell("%s will remember this" % who.title)


func _hide(who: Chosen) -> void:
	who.at = -1
	who.sighted = -1
	who.errand = Chosen.Errand.HIDE


## Those who were in a hundred that the Foe has lost slip away.
func _scatter_chosen() -> void:
	for who in living_chosen():
		if who.at >= 0 and (who.errand == Chosen.Errand.GUARD and holder(who.at) != Faction.FOE or who.errand == Chosen.Errand.WORK and holder(who.at) == Faction.FOE):
			_hide(who)


## Each week they heal, and those at work in a county turn it a little further.
## Once it is ripe, they raise a hundred of it for the Foe.
func _chosen_at_work() -> void:
	for who in living_chosen():
		who.recovery = maxf(0.0, who.recovery - 7.0)
		if who.errand != Chosen.Errand.WORK:
			who.at = -1
			continue
		var county := counties[Atlas.county_of(who.at)]
		county.corruption = minf(100.0, county.corruption + CORRUPTING)


## Decides what each of them does in the coming week.
func _send_chosen() -> void:
	var land := range(hundreds.size()).filter(func(i: int) -> bool: return holder(i) == Faction.FOE)
	var ready := living_chosen().filter(func(who: Chosen) -> bool: return who.is_fit())
	for who in living_chosen():
		if not who.is_fit():
			_hide(who)
	if land.is_empty():
		_come_back()
		return
	var post := _post_to_guard(land)
	var in_danger := post[1] as bool
	ready.sort_custom(func(a: Chosen, b: Chosen) -> bool: return a.level > b.level)
	if in_danger:
		# Whoever is nearest to hand comes home first.
		ready.sort_custom(func(a: Chosen, b: Chosen) -> bool: return int(a.errand == Chosen.Errand.WORK) < int(b.errand == Chosen.Errand.WORK))
	var guards := 0
	for who: Chosen in ready:
		if guards < (TOGETHER if in_danger else 0):
			_send(who, Chosen.Errand.GUARD, post[0])
			guards += 1
			continue
		if who.errand == Chosen.Errand.WORK and who.at >= 0 and not is_threatened(who.at):
			if counties[Atlas.county_of(who.at)].corruption >= RIPE and held_by(Faction.FOE, Atlas.county_of(who.at)) == 0:
				threats.append({"by": Faction.FOE, "at": who.at})
				tell("%s has turned part of %s, and will raise it for the Foe" % [who.title if who.met else "One of the Foe's wizards", Atlas.COUNTIES[Atlas.county_of(who.at)]["name"]])
				_send(who, Chosen.Errand.LEAD, who.at)
			continue
		var fights := threats.filter(func(threat: Dictionary) -> bool: return threat["by"] == Faction.FOE and leader_against(threat["at"]) == null)
		var place := _place_to_work() if week >= FIRST_WORK else -1
		if not fights.is_empty():
			_send(who, Chosen.Errand.LEAD, fights[0]["at"])
		elif guards > 0 and place >= 0 and ready.filter(func(other: Chosen) -> bool: return other.errand == Chosen.Errand.WORK and other.at >= 0).size() < WORKERS:
			_send(who, Chosen.Errand.WORK, place)
		elif guards == 0:
			_send(who, Chosen.Errand.GUARD, post[0])
			guards += 1
		else:
			_send(who, Chosen.Errand.GUARD, land[rng.randi() % land.size()])


func _send(who: Chosen, errand: Chosen.Errand, at: int) -> void:
	if at != who.sighted:
		who.sighted = -1
	who.errand = errand
	who.at = at


## Which of the Foe's hundreds most needs guarding, and whether a group is near.
func _post_to_guard(land: Array) -> Array:
	var castles := land.filter(func(i: int) -> bool: return Atlas.is_castle(i))
	if not bands.is_empty():
		var far := _far_from(bands.map(func(each: Band) -> int: return each.at))
		var near := land.filter(func(i: int) -> bool: return far[i] <= ALARM)
		near.sort_custom(func(a: int, b: int) -> bool: return far[a] < far[b])
		if not near.is_empty():
			var castle := Atlas.castle_of(Atlas.county_of(near[0]))
			return [castle if holder(castle) == Faction.FOE else near[0], true]
	castles.sort_custom(func(a: int, b: int) -> bool: return counties[Atlas.county_of(a)].corruption > counties[Atlas.county_of(b)].corruption)
	return [castles[0] if not castles.is_empty() else land[0], false]


## Somewhere to corrupt that nobody is watching, in a county that none of the
## others is working on, or -1.
func _place_to_work() -> int:
	var far := _far_from(bands.map(func(each: Band) -> int: return each.at) + [home])
	var weights := {}
	var total := 0.0
	for i in hundreds.size():
		var county := Atlas.county_of(i)
		if holder(i) == Faction.FOE or held_by(Faction.FOE, county) > 0 or hundreds[i].lair or Atlas.is_castle(i) or is_threatened(i) or far[i] <= ALARM \
				or chosen.any(func(who: Chosen) -> bool: return who.errand == Chosen.Errand.WORK and Atlas.county_of(who.at) == county):
			continue
		weights[i] = 1.0 + people(county) * 0.3 + (100.0 - counties[county].consent) * 0.02 + counties[county].corruption * 0.04
		total += weights[i]
	var pick := rng.randf() * total
	for i: int in weights:
		pick -= weights[i]
		if pick <= 0.0:
			return i
	return -1


## With no land left, those who live wait until all are well again. Then they
## come out into the open, in one or two places, with nowhere else to run.
func _come_back() -> void:
	var left := living_chosen()
	for who in left:
		_hide(who)
	if left.is_empty() or left.any(func(who: Chosen) -> bool: return not who.is_fit()):
		return
	var from := -1
	for i in left.size():
		if i % TOGETHER == 0:
			from = _place_to_rise()
			if from < 0:
				return
			var county := counties[Atlas.county_of(from)]
			county.corruption = maxf(county.corruption, 60.0)
			hundreds[from].holder = Faction.FOE
			threats = threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != from)
			tell("The last of the Foe's chosen have come out into the open, and hold %s" % Atlas.name_of(from))
		_send(left[i], Chosen.Errand.GUARD, from)


func _place_to_rise() -> int:
	var best := -1
	var most := -INF
	for i in hundreds.size():
		if holder(i) == Faction.FOE or i == home or hundreds[i].lair or band_at(i):
			continue
		var county := counties[Atlas.county_of(i)]
		var worth := county.corruption - county.consent * 0.5 + rng.randf() * 20.0
		if holder(i) != Faction.NOBODY:
			# Only if there is nowhere else.
			worth -= 1000.0
		if worth > most:
			most = worth
			best = i
	return best


## The land's future depends on how it is divided.
func _truce() -> String:
	var magical := ruled_by(Faction.PLAYER).size()
	if magical >= 9:
		return "But magic rules nearly everywhere, and people wonder what has changed."
	if magical <= 1:
		return "But little is left of magic, and before long there will be none."
	return "The land is divided between magic and science, and the truce holds."


func tell(what: String) -> void:
	news.append(what)


# --- Saving ---

func save(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	var data := {"version": 1, "rng": [rng.seed, rng.state], "band": bands.find(band),
			"bands": bands.map(func(each: Band) -> Dictionary: return {"at": each.at, "steps": each.steps, "wizards": each.wizards.map(func(wizard: Wizard) -> int: return wizards.find(wizard))})}
	for what: String in ["week", "riches", "threats", "questions", "news", "ending", "won", "recruited", "store", "found", "known", "plots", "events", "unread", "keys_hidden"]:
		data[what] = get(what)
	for list: String in ["hundreds", "counties", "wizards", "chosen"]:
		data[list] = get(list).map(_pack)
	file.store_var(data)
	return true


static func load_from(path: String) -> Realm:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var data: Variant = file.get_var()
	if not data is Dictionary or data.get("version") != 1:
		return null
	Atlas.survey()
	var realm := Realm.new()
	realm.rng.seed = data["rng"][0]
	realm.rng.state = data["rng"][1]
	for what: String in ["week", "riches", "news", "ending", "won", "recruited"]:
		realm.set(what, data[what])
	realm.threats.assign(data["threats"])
	realm.plots.assign(data.get("plots", []))
	realm.events.assign(data.get("events", []))
	realm.unread = data.get("unread", 0)
	realm.keys_hidden = data.get("keys_hidden", false)
	realm.store.assign(data.get("store", Items.STORES))
	realm.found.assign(data.get("found", []))
	realm.questions.assign(data["questions"])
	for packed: Dictionary in data["hundreds"]:
		realm.hundreds.append(_unpack_hundred(packed))
	for packed: Dictionary in data["counties"]:
		realm.counties.append(_unpack(County.new(), packed))
	for packed: Dictionary in data["wizards"]:
		var wizard: Wizard = _unpack(Wizard.new(), packed)
		if wizard.made.is_empty():
			# From before wizards had attributes.
			wizard.become_someone()
		if "spells" not in packed and wizard.level > 1:
			# From when everyone knew every spell. Beginners no longer do.
			wizard.know_everything()
		realm.wizards.append(wizard)
	for packed: Dictionary in data.get("chosen", []):
		realm.chosen.append(_unpack(Chosen.new(), packed))
	if "chosen" not in data:
		# From before the Foe had any.
		realm.chosen = Chosen.every()
		realm._send_chosen()
	realm.known.assign(data.get("known", realm.wizards.map(func(wizard: Wizard) -> String: return wizard.title)))
	# There used to be only one group.
	for saved: Dictionary in data.get("bands", [{"at": data.get("squad_at"), "steps": data.get("steps"), "wizards": data.get("party")}]):
		var each := Band.new()
		each.at = saved["at"]
		each.steps = saved["steps"]
		for i: int in saved["wizards"]:
			each.wizards.append(realm.wizards[i])
		realm.bands.append(each)
	var turned_to: int = data.get("band", 0)
	realm.band = realm.bands[turned_to] if turned_to >= 0 and turned_to < realm.bands.size() else null
	return realm


## The variables of one of the simple objects above, which hold only plain data.
static func _pack(thing: RefCounted) -> Dictionary:
	var packed := {}
	for property in thing.get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			packed[property["name"]] = thing.get(property["name"])
	return packed


static func _unpack_hundred(packed: Dictionary) -> Hundred:
	var hundred: Hundred = _unpack(Hundred.new(), packed)
	if hundred.style == "palace" and "layout" not in packed:
		# The palace has been rebuilt to another plan since then.
		hundred.forget_damage()
	return hundred


static func _unpack(thing: RefCounted, packed: Dictionary) -> RefCounted:
	for what: String in packed:
		if thing.get(what) is Array:
			thing.get(what).assign(packed[what])
		else:
			thing.set(what, packed[what])
	return thing

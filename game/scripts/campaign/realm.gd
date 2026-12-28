class_name Realm
extends RefCounted
## The strategic game: who holds every hundred and county, week by week. It
## knows nothing of the screen, so whole campaigns can be played in a test.

const START_RICHES := 150
## Who the college starts with, by class and which of that class. A test game has
## everyone there is, and riches to match.
const FIRST_WIZARDS := [["magus", 0], ["druid", 0], ["sea_witch", 0], ["augur", 0], ["warlock", 0], ["magus", 1]]
const TEST_RICHES := 1000
## Steps it takes a group to enter hostile country, instead of one.
const HOSTILE_STEPS := 2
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
## And that there is at least where the Foe comes out into the open.
const RISEN := 60.0
## Support won by giving a hundred back to its own Reeve once its bandits are gone,
## by setting a county free, and by a gift.
const HANDED_BACK := 10.0
const GRATITUDE := 25.0
const GOODWILL_OF_GIFT := 20.0
## Support for the college in a county whose rebels it has put down.
const AFTER_FORCE := 30.0
## Hatred that is forgotten each week.
const FORGETTING := 1.0
## Corruption that comes of putting rebels down. It grows each week where the Foe
## rules, and fades everywhere else.
const STAIN_OF_FORCE := 30.0
const DARKENING := 2.5
const FADING := 1.0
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
## The college's groups of wizards, and what goes on at the college itself.
var groups := Groups.new(self)
var college := College.new(self)
## The hundred of the college. If it falls, so does everything. Older games may have another.
var home := Atlas.COLLEGE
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
## What the player must decide before the week can end: what, and which county.
var questions: Array[Dictionary] = []
var news := PackedStringArray()
## Empty until the game is won or lost, and then says how.
var ending := ""
var won := false
## What the treaty will tell of if the college wins, in order: what was done, in
## which week, in which hundred, and to whom. See Treaty.
var chronicle: Array[Dictionary] = []
## What has happened in every county, whoever did it. See Annals.
var annals: Array[Dictionary] = []
## What one wizard is worth in a battle that is settled without being fought.
var prowess := 1.7
var rng := RandomNumberGenerator.new()


static func create(from_seed: int, with_everyone := false) -> Realm:
	Atlas.survey()
	var realm := Realm.new()
	realm.rng.seed = from_seed
	for i in Atlas.cells.size():
		realm.hundreds.append(_first_hundred(i, from_seed))
	for row: Dictionary in Atlas.COUNTIES:
		var county := County.new()
		county.grip = row.get("grip", 0.0)
		county.corruption = row.get("corruption", 0.0)
		realm.counties.append(county)
	for i in Atlas.COUNTIES.size():
		if "ruler" in Atlas.COUNTIES[i]:
			realm.hand_over(i, Atlas.COUNTIES[i]["ruler"])
	realm.chosen = Chosen.every()
	for who in realm.chosen:
		who.at = Atlas.castle_of(Atlas.BLACKWOLD)
	for who: Array in FIRST_WIZARDS:
		realm.college.join(Wizard.create(who[0], who[1]))
	if with_everyone:
		realm.riches = TEST_RICHES
		realm.college.welcome_everyone()
	for i in realm.hundreds.size():
		realm.hundreds[i].lawless = Order.is_lawless(realm, i)
	realm.college.store.assign(Items.STORES)
	realm.groups.form_band()
	Attacks.plan(realm)
	Reports.gather(realm)
	realm.tell("The Foe is stirring in Blackwold. Hold back the dark.")
	return realm


## A hundred as it is when the war begins.
static func _first_hundred(i: int, from_seed: int) -> Hundred:
	var row: Dictionary = Atlas.COUNTIES[Atlas.county_of(i)]
	var hundred := Hundred.create(Atlas.name_of(i), _kind_of(i), from_seed * 100 + i)
	hundred.style = row.get("castle", row["land"]) if Atlas.is_castle(i) else row["land"]
	hundred.support = Allegiance.at_first(i)
	hundred.coastal = Atlas.is_coastal(i)
	hundred.lie = Lie.of(i)
	hundred.order = Atlas.ORDER_OF_LAWLESS if Atlas.name_of(i) in Atlas.LAWLESS else float(row["order"])
	if not Atlas.is_castle(i):
		hundred.land = Atlas.outland_of(i)
		hundred.lair = Atlas.LAIRS.get(Atlas.name_of(i), "")
	return hundred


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
	return clampi(Groups.MOST_IN_PARTY - ceili((steps_away - LAMP_REACH) / 2.0), LEAST_LIGHT, Groups.MOST_IN_PARTY)


func light_at(hundred: int) -> int:
	return light_after(far_from(lamps())[hundred])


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


func is_hostile(hundred: int) -> bool:
	return holder(hundred) in [Faction.FOE, Faction.WITCHFINDERS]


## Every castle that the college holds has a hidden door to it, and so to the
## others.
func is_door(hundred: int) -> bool:
	return hundred == home or Atlas.is_castle(hundred) and holder(hundred) == Faction.PLAYER


## The light of the lamp comes through only where the whole county is ruled.
func has_lamp(hundred: int) -> bool:
	return is_door(hundred) and (hundred == home or counties[Atlas.county_of(hundred)].ruler == Faction.PLAYER)


func lamps() -> Array:
	return range(hundreds.size()).filter(has_lamp)


func doors() -> Array:
	return range(hundreds.size()).filter(is_door)


# --- Taking and holding ---

## Whether the hundred would declare for the college if asked.
func is_willing(hundred: int) -> bool:
	var support := hundreds[hundred].support
	return holder(hundred) == Faction.NOBODY and support[Faction.PLAYER] >= WILLING and support[Faction.PLAYER] > support[Faction.WITCHFINDERS] + support[Faction.FOE]


func ask_allegiance() -> bool:
	if not is_willing(groups.squad_at) or groups.steps <= 0 or not questions.is_empty() or ending:
		return false
	groups.steps = 0
	record("joined", groups.squad_at, {}, "%s declares for the college" % Atlas.name_of(groups.squad_at))
	take(groups.squad_at, Faction.PLAYER)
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
	if ruler != Faction.NOBODY and not is_enough(ruler, county):
		counties[county].ruler = Faction.NOBODY
		record("broken", hundred, {"by": ruler}, "%s no longer %s %s" % [Faction.name_of(ruler), "rule" if ruler == Faction.WITCHFINDERS else "rules", Atlas.COUNTIES[county]["name"]])
		if side == Faction.NOBODY:
			# Set free: the last of the old ruler's people leave too.
			hand_over(county, Faction.NOBODY)
	if side != Faction.NOBODY and counties[county].ruler != side and is_enough(side, county):
		if side == Faction.PLAYER:
			ask("rule", county)
		else:
			hand_over(county, side)
			record("settled" if willingly else "ruled", Atlas.castle_of(county), {"by": side}, "%s has fallen to %s" % [Atlas.COUNTIES[county]["name"], Faction.cause_of(side)])
	ChosenPlans.scatter(self)
	check_ending()


func is_enough(side: Faction.Side, county: int) -> bool:
	return holder(Atlas.castle_of(county)) == side and held_by(side, county) >= ENOUGH


## Hands a whole county over.
func hand_over(county: int, side: Faction.Side) -> void:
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
		record("kept", at, {}, "%s is under the college's protection" % Atlas.name_of(at))
		take(at, Faction.PLAYER)
	else:
		if counties[Atlas.county_of(at)].blamed == 0:
			please(Atlas.county_of(at), HANDED_BACK)
		record("returned", at, {}, "%s has its own Reeve again, and won't forget who sent the bandits packing" % Atlas.name_of(at))


## Whether to rule a county that has been taken, or leave it to itself.
func settle_county(county: int, rule: bool) -> void:
	_answered(county)
	if counties[county].ruler != Faction.PLAYER:
		record("won", Atlas.castle_of(county))
	var where: String = Atlas.COUNTIES[county]["name"]
	record("ruled" if rule else "set_free", Atlas.castle_of(county), {"by": Faction.PLAYER})
	if rule:
		hand_over(county, Faction.PLAYER)
		tell("The college now rules %s" % where)
	else:
		hand_over(county, Faction.NOBODY)
		please(county, GRATITUDE)
		tell("%s is free, and grateful" % where)
	check_ending()


func set_free(county: int) -> void:
	if counties[county].ruler == Faction.PLAYER and county != Atlas.county_of(home):
		settle_county(county, false)


func gift_cost(county: int) -> int:
	return 30 * people(county) * (1 + counties[county].gifts)


func give_gift(county: int) -> bool:
	if not spend(gift_cost(county)):
		return false
	counties[county].gifts += 1
	please(county, GOODWILL_OF_GIFT)
	return true


func guard_cost(county: int) -> int:
	return 40 * people(county) * (1 + counties[county].guard)


func add_guard(county: int) -> bool:
	if counties[county].guard >= 3 or counties[county].ruler != Faction.PLAYER or not spend(guard_cost(county)):
		return false
	counties[county].guard += 1
	return true


## The three answers to a rebellion: free, pay or crush.
func answer_rebels(county: int, how: String) -> bool:
	var where: String = Atlas.COUNTIES[county]["name"]
	match how:
		"free":
			_answered(county)
			record("left", Atlas.castle_of(county))
			Allegiance.overthrow(self, county)
			counties[county].blamed = Allegiance.BLAMED
			tell("The college has left %s, and nobody has taken its place yet" % where)
		"pay":
			if riches < gift_cost(county):
				return false
			_answered(county)
			record("paid", Atlas.castle_of(county))
			give_gift(county)
			tell("The rebels of %s are bought off" % where)
		"crush":
			_answered(county)
			record("crushed", Atlas.castle_of(county))
			Allegiance.put_down(self, county)
			please(county, maxf(0.0, AFTER_FORCE - consent(county)))
			counties[county].corruption += STAIN_OF_FORCE
			tell("The rebels of %s are put down, and something dark takes root" % where)
			if counties[county].corruption >= LOST_TO_DARKNESS:
				hand_over(county, Faction.FOE)
				record("darkened", Atlas.castle_of(county))
				tell("%s has learned to love force, and goes over to the Foe" % where)
	check_ending()
	return true


func _answered(county: int, at := -1) -> void:
	questions = questions.filter(func(question: Dictionary) -> bool: return question["county"] != county or question.get("at", -1) != at)


# --- Battles ---

## Which creature the squad would meet if it went into a hundred, or nothing.
## Raiders and the witchfinders fight for themselves.
func creature_at(hundred: int) -> String:
	return hundreds[hundred].lair if holder(hundred) in [Faction.NOBODY, Faction.FOE] else ""


## Everything a battle needs to know. If the hundred where a group is stands under
## attack, the group defends it, and otherwise attacks. With `hunt`, it goes after
## the one of the Foe's chosen who is there instead.
func mission(hunt := false, who := groups.band) -> Mission:
	var at := who.at
	var about := Mission.new()
	about.band = who
	about.hundred = hundreds[at]
	about.party = fit(who.wizards)
	about.strained = who.wizards.size() > light_at(at)
	about.cornered = not range(hundreds.size()).any(func(i: int) -> bool: return i != at and holder(i) == Faction.FOE)
	if hunt:
		about.hunting = true
		about.enemy = Faction.FOE
		about.count = ChosenPlans.ESCORT
		about.chosen = [ChosenPlans.quarry(self, at)]
		about.initiates = 1.0
	elif holder(at) == Faction.PLAYER:
		about.defending = true
		about.enemy = Faction.PLAYER
		for threat in threats:
			if threat["at"] == at:
				about.enemy = threat["by"]
		about.count = clampi(5 + week / 20, 5, 9)
		if about.enemy == Faction.FOE and ChosenPlans.leader_against(self, at):
			about.chosen = [ChosenPlans.leader_against(self, at)]
	else:
		about.enemy = Faction.OUTLAWS if Order.is_lawless(self, at) else holder(at)
		about.count = garrison(at)
		about.creature = creature_at(at)
		if holder(at) == Faction.FOE:
			about.chosen = ChosenPlans.guarding(self, at)
	if about.enemy == Faction.FOE and not hunt:
		about.initiates = initiates(at)
	about.count += about.chosen.size()
	return about


## The share of the Foe's people who are wizards. Bandits do its work at first,
## and always where it has only just arrived.
func initiates(hundred: int) -> float:
	if holder(hundred) == Faction.FOE:
		return clampf(counties[Atlas.county_of(hundred)].corruption / 80.0, 0.25, 1.0)
	return clampf(0.2 + week / 50.0, 0.0, 1.0)


## Chance of winning a battle that is settled without being fought.
func odds(about: Mission) -> float:
	var strength := 0.0
	for wizard in about.party:
		strength += prowess * (1.0 + (wizard.level - 1) * WORTH_OF_LEVEL + wizard.memorised.size() * WORTH_OF_SPELL)
	var ours := pow(strength, 2.0)
	var theirs: float = (about.count - about.chosen.size()) * (1.0 + 0.2 * about.initiates)
	for who in about.chosen:
		theirs += who.might()
	return ours / (ours + pow(theirs, 2.0))


## Settles it by those odds.
func settle_battle(about: Mission) -> void:
	var chance := odds(about)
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
	var each: float = Beings.worth("brute") * about.count + (0.0 if about.creature else Beings.worth("chief") - Beings.worth("brute"))
	var servants := {}
	for who in about.chosen:
		servants[who] = Outcome.Parting.of(victory and (about.cornered or rng.randf() < 0.3), rng.randf_range(0.2, 0.5) if victory else rng.randf_range(0.6, 1.0))
	finish_battle(about, Outcome.of(victory, fates, health, each * (1.0 if victory else 0.4), {}, servants))


## Applies the outcome of a battle to everyone who was in it, and to the hundred.
func finish_battle(about: Mission, outcome: Outcome) -> void:
	Aftermath.new(self, about, outcome).settle()


# --- The end of the week ---

func end_week() -> bool:
	if ending or not questions.is_empty() or groups.attacked_band() or groups.must_form_band():
		return false
	groups.drop_empty()
	news.clear()
	week += 1
	for each in groups.all:
		each.steps = Groups.STEPS
	riches = maxi(0, riches + income())
	for wizard in wizards:
		college.work(wizard)
		if wizard.is_in_coma() and groups.band_of(wizard):
			continue
		wizard.recovery = maxf(0.0, wizard.recovery - 7.0 * (1.0 + wizard.boon("healing")))
	for i in hundreds.size():
		hundreds[i].pass_days(7.0, 0.0 if counties[Atlas.county_of(i)].corruption >= 60.0 else 1.0)
	Attacks.resolve(self)
	for i in counties.size():
		change_county(i)
	Order.pass_week(self)
	Allegiance.pass_week(self)
	Order.notice(self)
	ChosenPlans.work(self)
	Attacks.plan(self)
	Reports.gather(self)
	check_ending()
	return true


func change_county(i: int) -> void:
	var county := counties[i]
	for side: Faction.Side in county.hatred.keys():
		county.resent(side, -FORGETTING)
	if county.ruler == Faction.FOE:
		county.darken(DARKENING)
	else:
		county.darken(-FADING)


func check_ending() -> void:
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
	return not groups.all.is_empty() and far_from(groups.all.map(func(each: Band) -> int: return each.at))[hundred] <= ChosenPlans.ALARM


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


## Something has happened in a hundred, or in the county whose castle that is. This is
## the one place to say so: it goes into the county's annals, into the chronicle for
## the treaty if it belongs there, and into the week's news if it comes with words for
## that. See Annals for what can happen, and the details that each has.
func record(what: String, at: int, details := {}, words := "") -> void:
	if what not in Annals.LEFT_OUT:
		annals.append({"what": what, "week": week, "at": at}.merged(details))
	if Treaty.is_worth_telling(what, details):
		chronicle.append({"what": what, "week": week, "at": at, "who": details.get("who", "")})
	if words:
		tell(words)


# --- What the others change ---

## An attack will fall on a hundred at the end of the week.
func threaten(at: int, by: Faction.Side) -> void:
	threats.append({"by": by, "at": at})


func call_off(at: int) -> void:
	threats = threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != at)


## The Foe comes out into the open somewhere, without a fight.
func rise_up(at: int) -> void:
	var county := counties[Atlas.county_of(at)]
	county.corruption = maxf(county.corruption, RISEN)
	hundreds[at].holder = Faction.FOE
	call_off(at)


## Pays for something, if there is enough.
func spend(cost: int) -> bool:
	if riches < cost:
		return false
	riches -= cost
	return true


func hear(report: Dictionary) -> void:
	events.append(report)
	unread += 1


func has_read_events() -> void:
	unread = 0


func remember_keys(hidden: bool) -> void:
	keys_hidden = hidden


# --- Saving ---

func save(path: String, spares := 0) -> bool:
	return SavedGame.write(self, path, spares)


## Null if there is no such game, or it can't be read. See SavedGame.trouble.
static func load_from(path: String) -> Realm:
	return SavedGame.read(path)

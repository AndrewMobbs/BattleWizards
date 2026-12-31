class_name Allegiance
extends RefCounted
## Whom the people of each hundred would sooner live under. Their support is
## divided between four causes, in Hundred.support, and always adds up to 100: what
## one gains the others lose. The player only ever sees words.
##
## The college wins people by consent. The Foe and the witchfinders wear them down
## instead: at first they resist, more so the more they care for their freedom,
## until the grip of whoever rules them is too tight.

## Independence is the cause of nobody but the people themselves.
const CAUSES: Array[Faction.Side] = [Faction.NOBODY, Faction.PLAYER, Faction.WITCHFINDERS, Faction.FOE]

## Support a week by which people go back to what they always thought, where
## nobody rules them.
const HOMING := 0.5
## How much tighter a ruler's grip gets each week, out of 100, how fast it is
## forgotten, and the grip at which nobody resists any more.
const TIGHTENING := 2.0
const LOOSENING := 4.0
const CRUSHED := 60.0
## Support that such a ruler gains each week by then, and what it loses at first for
## each point of support that independence has always had there.
const CRUSHING := 1.5
const RESISTANCE := 0.02
## Support that the witchfinders gain in a county when magic comes to conquer it.
const ALARM := 4.0
## Support that the witchfinders gain where they free people from magic that wasn't
## wanted: in that hundred, and in the rest of the county. With this much support in a
## hundred they stay there, and otherwise leave it to itself.
const DELIVERANCE := 10.0
const EXAMPLE := 5.0
const FOLLOWING := 30.0
## What a sermon wins them, for each point of support that they have always had there,
## and the most that sermons can ever add to that. It has to be too little to win a
## county over, however long they preach.
const SERMON := 0.2
const MOST_BY_PREACHING := 10.0
## Support won by a sermon that people talk about afterwards.
const STIRRING := 3.0
## Support that the Foe gains each week where one of its chosen is at work.
const WHISPERS := 2.0
## Chance each week of a rising, for each point by which another cause has more
## support than the ruler, and for each point that order there falls short.
const ANGER := 0.001
const DISORDER := 0.001
const QUIET := 60.0
## Chance that a rising against the Foe or the witchfinders succeeds, and how much
## that goes up for each point of the same difference.
const LUCK := 0.15
const NUMBERS := 0.005
## What a failed one costs: the share of support that independence keeps, how much
## tighter the ruler's grip gets, and the order that is lost.
const SURVIVES := 0.7
const REPRISALS := 25.0
const BLOODSHED := 15.0
## Support and grip that the Foe or the witchfinders lose in a county when their
## men are beaten there, which gives others heart.
const HEART := 4.0
const SLIPPING := 10.0
## Weeks of lawlessness after a rising before a county settles on a side, and the
## weeks for which nobody thanks the college for ending what it began.
const UPHEAVAL := 4
const BLAMED := 20
## Order that is left in a hundred after a rising.
const RUIN := 5.0

## What the most popular cause is said to have, by how much of the support that is.
const FIRST := [[75.0, "Solidly for %s"], [50.0, "For %s"], [0.0, "Divided, though more are for %s than anyone"]]
const FREE := [[75.0, "Fiercely independent"], [50.0, "Independent-minded"], [0.0, "Divided, though most would sooner rule themselves"]]
## And the next.
const SECOND := [[30.0, ", but many are for %s"], [15.0, ", though some are for %s"]]
## The chance of a rising against the college, and what is said of it.
const MOODS := [[0.08, "They are on the brink of rising against you"], [0.04, "There is talk of a rising against you"], [0.0001, "They are muttering against you"], [0.0, "They are content with you"]]


# --- What people think ---

## What people thought when the game began, which they never quite forget. Nobody
## is loyal to a Foe who has no one left to speak for it.
static func roots(realm: Realm, at: int) -> Dictionary:
	var support := at_first(at)
	if ChosenPlans.living(realm).is_empty():
		support[Faction.NOBODY] += support[Faction.FOE]
		support[Faction.FOE] = 0.0
	return support


static func at_first(at: int) -> Dictionary:
	var shares: Array = Atlas.COUNTIES[Atlas.county_of(at)]["support"]
	var support := {}
	for i in CAUSES.size():
		support[CAUSES[i]] = float(shares[i])
	if Atlas.name_of(at) in Atlas.MOVEMENTS:
		var movement: Array = Atlas.MOVEMENTS[Atlas.name_of(at)]
		sway(support, movement[0], movement[1])
	return support


## The support of every cause in a whole county.
static func of_county(realm: Realm, county: int) -> Dictionary:
	var sum := {}
	for cause in CAUSES:
		sum[cause] = 0.0
		for i: int in Atlas.hundreds_of(county):
			sum[cause] += realm.hundreds[i].support[cause] / Atlas.HUNDREDS
	return sum


## Wins support for a cause from all the others, or loses it. What the college
## loses goes to independence and the witchfinders, whichever is stronger there,
## and what anyone else loses goes to independence.
static func sway(support: Dictionary, side: Faction.Side, amount: float) -> void:
	var others := CAUSES.filter(func(cause: Faction.Side) -> bool: return cause != side)
	if amount < 0.0:
		others = [Faction.NOBODY, Faction.WITCHFINDERS] if side == Faction.PLAYER else [Faction.NOBODY]
	var change := clampf(amount, -support[side], 100.0 - support[side])
	var sum: float = others.reduce(func(so_far: float, cause: Faction.Side) -> float: return so_far + support[cause], 0.0)
	for cause: Faction.Side in others:
		support[cause] -= change * (support[cause] / sum if sum > 0.0 else 1.0 / others.size())
	support[side] += change


static func sway_county(realm: Realm, county: int, side: Faction.Side, amount: float) -> void:
	for i: int in Atlas.hundreds_of(county):
		sway(realm.hundreds[i].support, side, amount)


## The cause with the most support, but for any of these.
static func strongest(support: Dictionary, but_for: Array = []) -> Faction.Side:
	var best := Faction.NOBODY
	var most := -1.0
	for cause in CAUSES:
		if cause not in but_for and support[cause] > most:
			most = support[cause]
			best = cause
	return best


## Whether more of them are for the college than for those who are against it. Most
## people only want to be left alone, and don't count either way.
static func likes_the_college(support: Dictionary) -> bool:
	return is_liked(support, Faction.PLAYER)


## The same of the college or the Foe.
static func is_liked(support: Dictionary, magical: Faction.Side) -> bool:
	return support[magical] > support[Faction.WITCHFINDERS] + support[Faction.FOE if magical == Faction.PLAYER else Faction.PLAYER]


## Whether people there could rise for the Foe: only if one of its chosen is
## there to lead them.
static func _has_foe(realm: Realm, county: int) -> bool:
	return ChosenPlans.living(realm).any(func(who: Chosen) -> bool: return who.at >= 0 and Atlas.county_of(who.at) == county)


static func _hopeless(realm: Realm, county: int) -> Array:
	return [] if _has_foe(realm, county) else [Faction.FOE]


# --- In words ---

static func describe(support: Dictionary) -> String:
	var first := strongest(support)
	var second := strongest(support, [first])
	return _word(FREE if first == Faction.NOBODY else FIRST, support[first], first) + _word(SECOND, support[second], second)


static func _word(words: Array, share: float, cause: Faction.Side) -> String:
	for level: Array in words:
		if share >= level[0]:
			return level[1] % Faction.cause_of(cause) if "%s" in level[1] else level[1]
	return ""


## How people are taking to whoever rules them, or nothing if nobody does.
static func mood(realm: Realm, county: int) -> String:
	var ruler := realm.counties[county].ruler
	if realm.counties[county].settling > 0:
		return "They have risen, and nobody rules here yet"
	if ruler == Faction.NOBODY:
		return ""
	if ruler == Faction.PLAYER:
		return _word(MOODS, unrest(realm, county), ruler)
	var where := of_county(realm, county)
	if where[Faction.NOBODY] < 15.0:
		return "Nobody dares to speak of independence"
	return "The movement for independence is %s" % ("being crushed" if _hold(realm, Atlas.castle_of(county), ruler) > 0.0 else "growing")


# --- Risings ---

## How much more support the strongest other cause has than the ruler.
static func _gap(realm: Realm, county: int) -> float:
	var ruler := realm.counties[county].ruler
	var support := of_county(realm, county)
	return support[strongest(support, [ruler] + _hopeless(realm, county))] - support[ruler]


## Chance that a county rises against its ruler this week.
static func unrest(realm: Realm, county: int) -> float:
	if realm.counties[county].ruler == Faction.NOBODY:
		return 0.0
	var gap := _gap(realm, county)
	if gap <= 0.0:
		return 0.0
	var order: float = Atlas.hundreds_of(county).reduce(func(sum: float, i: int) -> float: return sum + realm.hundreds[i].order / Atlas.HUNDREDS, 0.0)
	return gap * ANGER + maxf(0.0, QUIET - order) * DISORDER


## The people of a county throw out whoever rules it.
static func rise_up(realm: Realm, county: int) -> void:
	var ruler := realm.counties[county].ruler
	var where: String = Atlas.COUNTIES[county]["name"]
	var castle := Atlas.castle_of(county)
	if ruler == Faction.PLAYER:
		realm.record("rose", castle, {"by": ruler}, "%s has risen against the college" % where)
		realm.ask("rebels", county)
	elif realm.rng.randf() < LUCK + _gap(realm, county) * NUMBERS:
		realm.record("overthrown", castle, {"by": ruler}, "%s has risen, and thrown out %s" % [where, Faction.cause_of(ruler)])
		overthrow(realm, county)
	else:
		realm.record("put_down", castle, {"by": ruler}, "A rising in %s has been put down by %s" % [where, Faction.cause_of(ruler)])
		put_down(realm, county)


## The men of the Foe or the witchfinders have been beaten somewhere in a county,
## and people begin to think that it could be done again.
static func take_heart(realm: Realm, county: int, beaten: Faction.Side) -> void:
	if beaten in [Faction.FOE, Faction.WITCHFINDERS]:
		realm.counties[county].grip = maxf(0.0, realm.counties[county].grip - SLIPPING)
		sway_county(realm, county, beaten, -HEART)


## The ruler of a county is gone, and for a while nobody takes their place.
static func overthrow(realm: Realm, county: int) -> void:
	realm.hand_over(county, Faction.NOBODY)
	realm.counties[county].settling = UPHEAVAL
	realm.counties[county].grip = 0.0
	for i: int in Atlas.hundreds_of(county):
		Order.stir(realm.hundreds[i], minf(0.0, RUIN - realm.hundreds[i].order), Order.LAWLESS if Atlas.is_castle(i) else 0.0)


static func put_down(realm: Realm, county: int) -> void:
	var state := realm.counties[county]
	state.grip = minf(100.0, state.grip + REPRISALS)
	for i: int in Atlas.hundreds_of(county):
		var support := realm.hundreds[i].support
		sway(support, state.ruler, support[Faction.NOBODY] * (1.0 - SURVIVES))
		Order.stir(realm.hundreds[i], -BLOODSHED, Order.LAWLESS)


## A county that has risen goes over to whoever most of its people want.
static func _settle(realm: Realm, county: int) -> void:
	var where: String = Atlas.COUNTIES[county]["name"]
	var side := strongest(of_county(realm, county), _hopeless(realm, county))
	for i: int in Atlas.hundreds_of(county):
		if realm.holder(i) == Faction.NOBODY and realm.creature_at(i) == "":
			Order.stir(realm.hundreds[i], maxf(0.0, Order.RESTORED - realm.hundreds[i].order))
	match side:
		Faction.NOBODY:
			realm.record("settled", Atlas.castle_of(county), {"by": side}, "%s settles down under its own Reeve" % where)
		Faction.PLAYER:
			realm.ask("joins", county)
		_:
			realm.tell("%s goes over to %s" % [where, Faction.cause_of(side)])
			for i: int in Atlas.hundreds_of(county):
				# Creatures put up with the Foe, and with nobody else.
				if realm.holder(i) == Faction.NOBODY and (side == Faction.FOE or realm.creature_at(i) == ""):
					realm.take(i, side, true)


# --- What the witchfinders win by ---

## The witchfinders have beaten whoever held a hundred by magic. People thank them for
## it only where they didn't care for that magic. Call this before it changes hands.
static func deliver(realm: Realm, at: int) -> void:
	var beaten := realm.holder(at)
	if not Faction.is_magical(beaten):
		return
	for i: int in Atlas.hundreds_of(Atlas.county_of(at)):
		var support := realm.hundreds[i].support
		if not is_liked(support, beaten):
			sway(support, Faction.WITCHFINDERS, DELIVERANCE if i == at else EXAMPLE)


## Each county that the witchfinders rule sends out a preacher every week. Nobody tells
## them where to go, so they turn up anywhere that is independent, wanted or not.
static func _preach(realm: Realm) -> void:
	var places := range(realm.hundreds.size()).filter(func(i: int) -> bool: return realm.holder(i) == Faction.NOBODY and realm.creature_at(i) == "")
	if places.is_empty():
		return
	for preacher in realm.ruled_by(Faction.WITCHFINDERS).size():
		preach_at(realm, places[realm.rng.randi() % places.size()])


static func preach_at(realm: Realm, at: int) -> void:
	var support := realm.hundreds[at].support
	var always: float = roots(realm, at)[Faction.WITCHFINDERS]
	var won := clampf(always + MOST_BY_PREACHING - support[Faction.WITCHFINDERS], 0.0, always * SERMON)
	sway(support, Faction.WITCHFINDERS, won)
	if won >= STIRRING:
		realm.record("preached", at)


# --- Week by week ---

static func pass_week(realm: Realm) -> void:
	for county in realm.counties.size():
		var state := realm.counties[county]
		state.blamed = maxi(0, state.blamed - 1)
		var oppressed := state.ruler in [Faction.FOE, Faction.WITCHFINDERS]
		state.grip = clampf(state.grip + (TIGHTENING if oppressed else -LOOSENING), 0.0, 100.0)
		for i: int in Atlas.hundreds_of(county):
			change_minds(realm, i)
		if state.ruler != Faction.NOBODY:
			state.settling = 0
			if realm.rng.randf() < unrest(realm, county):
				rise_up(realm, county)
		elif state.settling > 0:
			state.settling -= 1
			if state.settling == 0:
				_settle(realm, county)
	_preach(realm)


## A week goes by in a hundred, and its people come to see things differently.
static func change_minds(realm: Realm, at: int) -> void:
	var support := realm.hundreds[at].support
	var county := Atlas.county_of(at)
	match realm.holder(at):
		Faction.FOE, Faction.WITCHFINDERS:
			sway(support, realm.holder(at), _hold(realm, at, realm.holder(at)))
			return
		Faction.PLAYER:
			if realm.counties[county].ruler == Faction.PLAYER:
				sway(support, Faction.PLAYER, realm.drift(county))
				return
	var old := roots(realm, at)
	var away := 0.0
	for cause in CAUSES:
		away += absf(old[cause] - support[cause]) / 2.0
	for cause in CAUSES:
		support[cause] = lerpf(support[cause], old[cause], minf(1.0, HOMING / away) if away > 0.0 else 0.0)


## Support that a side wins each week where it rules by fear, or loses.
static func _hold(realm: Realm, at: int, side: Faction.Side) -> float:
	# Nobody resists a side that they have always wanted.
	var old := roots(realm, at)
	var resistance: float = 0.0 if strongest(old) == side else old[Faction.NOBODY] * RESISTANCE
	return lerpf(-resistance, CRUSHING, minf(1.0, realm.counties[Atlas.county_of(at)].grip / CRUSHED))

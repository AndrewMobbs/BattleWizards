class_name Order
extends RefCounted
## Whether anyone keeps the law in a hundred, and what makes that better or
## worse. It is out of 100 in Hundred.order, but the player only ever sees words.
##
## Where it fails, a hundred that nobody holds belongs to bandits. A side that
## holds a hundred always has enough men there to keep it from coming to that,
## and so does whoever has a castle.

## Below this there is no law at all.
const LAWLESS := 20.0
## What each level is called and what it is like there, from the highest order.
const WORDS := [
	[80.0, "At peace", "people leave their doors unlocked"],
	[60.0, "Orderly", "the watch walks its rounds"],
	[40.0, "Uneasy", "people bar their doors at dusk"],
	[LAWLESS, "Unruly", "the roads aren't safe after dark"],
	[0.0, "Lawless", "bandits and outlaws do as they please"],
]
## The highest order is kept by fear where the Foe or the witchfinders hold a
## hundred, and without any love where the college does against its people's will.
const BY_FEAR := ["Firmly held", "nobody breaks the law here twice"]
const UNLOVED := ["Well kept", "the law is obeyed, though not gladly"]
## A change since last week that is large enough to be talked about.
const NOTICED := 1.5
## Order lost where a side's men are beaten, and in every other hundred that it
## holds in the county. That alone never makes a neighbour lawless.
const OVERRUN := 25.0
const SHAKEN := 8.0
## Order gained by beating off an attack, in a hundred that has been rid of its
## bandits, and in the rest of the county when they or a monster are gone.
const STOOD_FIRM := 5.0
const RESTORED := 45.0
const RELIEF := 8.0
## Order gained each week in a hundred that somebody rules by force of arms, and
## in one that answers to its own county's castle, and the most that each brings.
const HOLDING := 2.0
const MOST_BY_HOLDING := 90.0
const CASTLE := 1.0
const MOST_BY_CASTLE := 70.0
## Chance each week that the men of the castle win a lawless hundred back.
const CHANCE_TO_RESTORE := 0.03
## Bandits for each of those who would have kept the law there.
const BANDITS := 0.75
## How much likelier a lawless hundred is to fall to the Foe, who pays bandits
## well, and how much more it draws the Foe's wizards.
const FOR_SALE := 0.15
const TEMPTING := 1.0


static func is_lawless(realm: Realm, at: int) -> bool:
	return realm.holder(at) == Faction.NOBODY and realm.hundreds[at].order < LAWLESS and realm.creature_at(at) == ""


## What it's like there, for the player.
static func describe(hundred: Hundred) -> String:
	for level: Array in WORDS:
		if hundred.order >= level[0]:
			var words := level.slice(1)
			if level == WORDS[0]:
				if hundred.holder in [Faction.FOE, Faction.WITCHFINDERS]:
					words = BY_FEAR
				elif hundred.holder == Faction.PLAYER and Allegiance.strongest(hundred.support) != Faction.PLAYER:
					words = UNLOVED
			return "%s: %s%s" % [words[0], words[1], ", and it's getting worse" if hundred.stirred <= -NOTICED else ", but it's getting better" if hundred.stirred >= NOTICED and hundred.order < MOST_BY_CASTLE else ""]
	return ""


## Changes the order in a hundred, but takes it no lower than `least`.
static func stir(hundred: Hundred, amount: float, least := 0.0) -> void:
	var before := hundred.order
	hundred.order = clampf(before + amount, minf(before, least), 100.0)
	hundred.stirred += hundred.order - before


## Those who kept the law in a hundred have been beaten. Call this before it
## changes hands.
static func overrun(realm: Realm, at: int) -> void:
	var beaten := realm.holder(at)
	stir(realm.hundreds[at], -OVERRUN)
	Allegiance.take_heart(realm, Atlas.county_of(at), beaten)
	for i: int in Atlas.hundreds_of(Atlas.county_of(at)):
		if i != at and realm.holder(i) == beaten:
			stir(realm.hundreds[i], -SHAKEN, LAWLESS)


## The bandits or the monsters of a hundred are gone.
static func relieve(realm: Realm, at: int) -> void:
	for i: int in Atlas.hundreds_of(Atlas.county_of(at)):
		if i != at:
			stir(realm.hundreds[i], RELIEF)
	stir(realm.hundreds[at], maxf(0.0, RESTORED - realm.hundreds[at].order))


## Sees that there is some law wherever there is somebody to keep it.
static func keep(realm: Realm, at: int) -> void:
	if realm.holder(at) != Faction.NOBODY or Atlas.is_castle(at):
		stir(realm.hundreds[at], maxf(0.0, LAWLESS - realm.hundreds[at].order))


static func pass_week(realm: Realm) -> void:
	for hundred in realm.hundreds:
		# Talk of what has happened dies down.
		hundred.stirred *= 0.5
	for county in Atlas.COUNTIES.size():
		var has_lord := realm.holder(Atlas.castle_of(county)) == Faction.NOBODY
		var places := Atlas.hundreds_of(county)
		var troubled := places.any(func(i: int) -> bool: return is_lawless(realm, i) or realm.hundreds[i].intruder >= 0)
		for i: int in places:
			keep(realm, i)
			if realm.holder(i) != Faction.NOBODY:
				_mend(realm.hundreds[i], HOLDING, MOST_BY_HOLDING)
			elif is_lawless(realm, i):
				if has_lord and realm.rng.randf() < CHANCE_TO_RESTORE:
					relieve(realm, i)
					realm.record("restored", i, {}, "The Reeve's men have driven the bandits out of %s" % Atlas.name_of(i))
			elif has_lord and not troubled:
				# With bandits or monsters next door, it's all they can do to keep things as they are.
				_mend(realm.hundreds[i], CASTLE, MOST_BY_CASTLE)


## Writes down where bandits have taken over since last week. After a rising there is
## no law anywhere in the county, which goes without saying.
static func notice(realm: Realm) -> void:
	for at in realm.hundreds.size():
		var lawless := is_lawless(realm, at)
		if lawless and not realm.hundreds[at].lawless and realm.counties[Atlas.county_of(at)].settling == 0:
			realm.record("lawless", at)
		realm.hundreds[at].lawless = lawless


static func _mend(hundred: Hundred, amount: float, most: float) -> void:
	stir(hundred, clampf(most - hundred.order, 0.0, amount))

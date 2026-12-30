class_name Dominion
extends RefCounted
## What it costs the college to rule too much. A few counties under magic trouble
## nobody. Beyond that every one makes all of them harder to keep, however many
## soldiers there are, because people everywhere begin to ask how the college is any
## better than the Foe.

## Counties that the college can rule before anyone minds.
const WELCOME := 4
## For each county beyond that: the support it loses every week in all that it rules,
## and the corruption that grows where people would sooner have somebody else.
const RESENTMENT := 0.4
const DARKENING := 0.5
## How much further its soldiers and its goodwill have to go round for each.
const SPREAD := 0.25
## Counties beyond that for each further attack in a week, by the Foe and by the
## witchfinders alike.
const TO_PROVOKE := 2

## What is said of it, from the most counties too many.
const WORDS := [
	[5, "The college rules nearly everything, and people speak of it as they do of the Foe. No county is safe from revolt, whatever its garrison."],
	[3, "The college rules far more than it was ever asked to. Its soldiers are spread thin, and the dark finds a way in wherever people resent them."],
	[1, "The college rules more than people are easy with. Each county it adds makes all of them harder to keep."],
]


## How many counties too many the college rules.
static func excess(realm: Realm) -> int:
	return maxi(0, realm.ruled_by(Faction.PLAYER).size() - WELCOME)


## What is left of a garrison's strength, or of people's thanks, once it has to go round
## so many.
static func share(realm: Realm) -> float:
	return 1.0 / (1.0 + SPREAD * excess(realm))


static func provoked(realm: Realm) -> int:
	return excess(realm) / TO_PROVOKE


## The corruption that a week of such rule brings to a county.
static func shadow(realm: Realm, county: int) -> float:
	if realm.counties[county].ruler != Faction.PLAYER or Allegiance.strongest(Allegiance.of_county(realm, county)) == Faction.PLAYER:
		return 0.0
	return DARKENING * excess(realm)


## What people make of it, or nothing if they don't mind.
static func describe(realm: Realm) -> String:
	for level: Array in WORDS:
		if excess(realm) >= level[0]:
			return level[1]
	return ""


## What the player is told before ruling one more, if it would be too many, to go after
## another sentence.
static func warning(realm: Realm) -> String:
	var ruled := realm.ruled_by(Faction.PLAYER).size()
	return " You already rule %s counties, and each one more makes all of them harder to keep." % Words.in_words(ruled) if ruled >= WELCOME else ""

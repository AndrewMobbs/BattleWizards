class_name Monsters
extends RefCounted
## Where the creatures of the old stories are, week by week. Each has a lair in the
## north or west, but now and then one comes out and takes a hundred nearby, or its own
## lair back from whoever holds that. Nobody keeps the law where one does as it likes.
##
## They can be beaten but not wiped out. A beaten creature goes to ground, and after
## some months it is back in its lair. Hundred.quiet counts the weeks until then. The
## west has been quiet under the college, but it doesn't stay so for long.
##
## A creature is only ever in one place. While it is out, its lair is empty, and
## Hundred.intruder says in the place that it took which lair it is from.

## Creatures live where few people do, so a lair is never held by fewer than
## would be as hard to beat as this many men. They breed, and grow bolder, by one
## more in every so many weeks, up to a limit.
const LEAST_IN_LAIR := 8
const WEEKS_TO_BREED := 8
const MOST_IN_LAIR := 10
## The fewest and most weeks before one that was beaten is back, and before those in
## the college's own counties first stir.
const REST := Vector2i(18, 26)
const FIRST_REST := Vector2i(3, 14)
## The first week in which any of them comes out, the chance each week that one does,
## and how many can be out at once.
const FIRST := 3
const CHANCE := 0.18
const MOST_OUT := 3
## How much likelier one is to want its own lair back than anywhere else, and to go
## where the college would hear of it.
const HOMESICK := 3.0
const IN_EARSHOT := 2.0
## Chance each week that one goes home by itself from a place that nobody ruled.
const CHANCE_TO_LEAVE := 0.04
## Order that is left where one of them has come.
const RUIN := 5.0


## Which creature the squad would meet if it went into a hundred, or nothing. Raiders
## and the witchfinders fight for themselves.
static func at(realm: Realm, place: int) -> String:
	var hundred := realm.hundreds[place]
	if hundred.holder not in [Faction.NOBODY, Faction.FOE]:
		return ""
	if hundred.intruder >= 0:
		return realm.hundreds[hundred.intruder].lair
	return hundred.lair if is_ready(realm, place) else ""


## Whether a lair has a creature that is neither resting nor out already. It may have
## been kept out of the lair by whoever holds that.
static func is_ready(realm: Realm, lair: int) -> bool:
	return realm.hundreds[lair].lair != "" and realm.hundreds[lair].quiet == 0 \
			and not realm.hundreds.any(func(hundred: Hundred) -> bool: return hundred.intruder == lair)


## How many men the creatures of one place are worth.
static func strength(realm: Realm) -> int:
	return mini(LEAST_IN_LAIR + realm.week / WEEKS_TO_BREED, MOST_IN_LAIR)


## Weeks before a lair that the college holds when the war begins has its creature back.
static func first_rest(from_seed: int, lair: int) -> int:
	return FIRST_REST.x + posmod(hash([from_seed, lair, "monsters"]), FIRST_REST.y - FIRST_REST.x + 1)


# --- In words ---

## "the vargs", or "the nuckelavee" for one that is always alone.
static func called(creature: String) -> String:
	var kind: Dictionary = Beings.CREATURES[creature]
	var one: String = kind["title"].to_lower()
	return "the " + (one if Beings.pack_size(creature, LEAST_IN_LAIR) == 1 else kind.get("many", one + "s"))


## "the vargs of Ulfdal".
static func named(realm: Realm, lair: int) -> String:
	return "%s of %s" % [called(realm.hundreds[lair].lair), Atlas.in_a_sentence(lair)]


## What there is to say of any creature in a hundred, or on its way there.
static func describe(realm: Realm, place: int) -> String:
	var hundred := realm.hundreds[place]
	if hundred.stalked >= 0:
		return "Likely to be overrun this week by %s, unless one of your groups is here" % named(realm, hundred.stalked)
	if at(realm, place) == "":
		return ""
	if hundred.intruder >= 0:
		return "Overrun by %s, and nobody keeps the law" % named(realm, hundred.intruder)
	return "The %s has its lair here" % Beings.CREATURES[hundred.lair]["title"].to_lower()


# --- Beaten, and back again ---

## The creature in a hundred has been beaten there, and goes to ground. Returns
## whether that was its own lair.
static func beat(realm: Realm, place: int) -> bool:
	var from := realm.hundreds[place].intruder
	realm.hundreds[from if from >= 0 else place].quiet = realm.rng.randi_range(REST.x, REST.y)
	realm.hundreds[place].intruder = -1
	return from < 0


## Somebody else has taken a hundred, and whatever came there from elsewhere is gone.
static func make_way(realm: Realm, place: int) -> void:
	if realm.hundreds[place].intruder >= 0:
		beat(realm, place)


## Who holds a hundred once its county has gone to a side. A creature doesn't care who
## has the castle, though it puts up with the Foe.
static func leave_to(realm: Realm, place: int, side: Faction.Side) -> Faction.Side:
	if side not in [Faction.NOBODY, Faction.FOE] and at(realm, place):
		return Faction.NOBODY
	if side != Faction.NOBODY:
		make_way(realm, place)
	return side


## Whether a side can go on ruling a county. What creatures have overrun doesn't count
## against it, because nobody else rules there. Otherwise each would leave a county
## nearer to breaking away whole, and the college with it.
static func keeps_county(realm: Realm, side: Faction.Side, county: int) -> bool:
	var places := Atlas.hundreds_of(county).filter(func(i: int) -> bool:
		return realm.holder(i) == side or realm.holder(i) == Faction.NOBODY and at(realm, i) != "")
	return realm.holder(Atlas.castle_of(county)) == side and places.size() >= Realm.ENOUGH


# --- Week by week ---

static func pass_week(realm: Realm) -> void:
	for place in realm.hundreds.size():
		var hundred := realm.hundreds[place]
		if hundred.stalked >= 0:
			_arrive(realm, place)
		elif hundred.intruder >= 0 and hundred.held_before == Faction.NOBODY and realm.rng.randf() < CHANCE_TO_LEAVE:
			var who := named(realm, hundred.intruder)
			realm.record("wandered", place, {"who": who}, "%s is rid of %s, who went home again" % [Atlas.name_of(place), who])
			hundred.intruder = -1
	for lair in realm.hundreds.size():
		var hundred := realm.hundreds[lair]
		if hundred.quiet > 0:
			hundred.quiet -= 1
			if at(realm, lair):
				realm.record("returned_home", lair, {"who": named(realm, lair)}, "%s came out of hiding" % _capital(named(realm, lair)))
	_choose(realm)


## One of them sets its mind on somewhere, which is noticed a week before it comes.
static func _choose(realm: Realm) -> void:
	if realm.week < FIRST or realm.rng.randf() >= CHANCE:
		return
	var weights := {}
	for lair in realm.hundreds.size():
		if not is_ready(realm, lair):
			continue
		for place: int in [lair] + Array(Atlas.borders[lair]):
			if can_take(realm, lair, place):
				weights[Vector2i(lair, place)] = (HOMESICK if place == lair else 1.0) * (IN_EARSHOT if realm.is_near(place) else 1.0)
	var choice: Vector2i = Dice.weighted(weights, realm.rng, Vector2i(-1, -1))
	if choice.x >= 0:
		realm.hundreds[choice.y].stalked = choice.x


## Whether the creature of a lair could take a hundred. They keep to the wild country
## that their stories come from, and those that live in water to its shores.
static func can_take(realm: Realm, lair: int, place: int) -> bool:
	var hundred := realm.hundreds[place]
	if realm.holder(lair) == Faction.FOE or hundred.holder == Faction.FOE or place == realm.home or not is_ready(realm, lair):
		return false
	if place == lair:
		return hundred.holder != Faction.NOBODY
	return hundred.land != "" and hundred.lair == "" and hundred.intruder < 0 and _suits(realm.hundreds[lair].lair, hundred) \
			and realm.hundreds.filter(func(other: Hundred) -> bool: return other.intruder >= 0).size() < MOST_OUT


static func _suits(creature: String, hundred: Hundred) -> bool:
	match OutlandMap.LAIRS[creature]["water"]:
		"sea":
			return hundred.coastal
		"lake":
			return "lake" in hundred.lie or "river" in hundred.lie
	return true


## One has come for a hundred. It keeps away from wizards, but nobody else can stop it.
static func _arrive(realm: Realm, place: int) -> void:
	var hundred := realm.hundreds[place]
	var lair := hundred.stalked
	hundred.stalked = -1
	if not can_take(realm, lair, place):
		return
	if realm.groups.all.any(func(band: Band) -> bool: return band.at == place):
		realm.tell("%s came as far as %s, and turned back at the sight of wizards" % [_capital(named(realm, lair)), Atlas.in_a_sentence(place)])
		return
	if place != lair:
		hundred.intruder = lair
		hundred.held_before = hundred.holder
	for near: int in Atlas.hundreds_of(Atlas.county_of(place)):
		if near != place:
			Order.stir(realm.hundreds[near], -Order.SHAKEN, Order.LAWLESS)
	Order.stir(hundred, minf(0.0, RUIN - hundred.order))
	realm.take(place, Faction.NOBODY)
	realm.record("overrun", place, {"who": named(realm, lair)}, "%s overran %s, and there is no law there now" % [_capital(named(realm, lair)), Atlas.in_a_sentence(place)])


static func _capital(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)

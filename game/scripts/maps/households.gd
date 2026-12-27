class_name Households
extends RefCounted
## Decides who lives in a place: a family on each farm, a few in a village, and
## more in a town. The same people are there on every visit, unless they have been
## killed. Nobody lives in the wild, in a castle or in a house that has fallen in.

## The buildings that people live in, by what they are called.
const HOMES := ["house", "farmhouse", "cottage", "turf house", "longhouse", "shop", "inn"]
## The most families outside a town, and the most people in one.
const FAMILIES := 3
const TOWNSPEOPLE := 16
## The chance that a village house besides the main one has anyone in it now. The
## rest are out in the fields.
const AT_HOME := 0.45
## A house with a larger share of itself in ruins than this has been left.
const TOO_BROKEN := 0.3
## What people do in a town.
const TRADES := {
	Commoner.Kind.MAN: ["Baker", "Cooper", "Weaver", "Smith", "Carter", "Tailor", "Potter", "Labourer"],
	Commoner.Kind.WOMAN: ["Alewife", "Spinner", "Baker", "Dyer", "Midwife", "Maid", "Weaver", "Fishwife"],
}
const COUNTRY := {Commoner.Kind.MAN: ["Farmer", "Farmhand"], Commoner.Kind.WOMAN: ["Farmer's wife", "Dairymaid"]}


## One person, before the battle has anything to do with them.
class Person:
	var kind := Commoner.Kind.MAN
	var called := ""
	## Which of the map's buildings they live in, and their number in the place.
	var home: Building
	var number := 0
	## What decides how they look.
	var luck := 0


## Everyone who lives there and hasn't been killed.
static func of(map: BattleMap, hundred: Hundred) -> Array[Person]:
	var people: Array[Person] = []
	if hundred.kind in [Hundred.Kind.WILD, Hundred.Kind.CASTLE]:
		return people
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([hundred.title, hundred.seed, "households"])
	var town := hundred.kind == Hundred.Kind.TOWN
	var homes := 0
	var number := 0
	for i in map.buildings.size():
		var home := map.buildings[i]
		if home.called not in HOMES:
			continue
		# All of it is drawn, whoever turns out to be there, so that the rest stay the same.
		var family := _family(rng, town, home)
		var is_in := town or i == map.main_building or rng.randf() < AT_HOME
		if not is_in or not town and homes >= FAMILIES:
			continue
		homes += 1
		for person in family:
			person.number = number
			number += 1
			if person.number not in hundred.mourned and number <= TOWNSPEOPLE and map.ruin.get(home, 0.0) < TOO_BROKEN:
				people.append(person)
	return people


static func _family(rng: RandomNumberGenerator, town: bool, home: Building) -> Array[Person]:
	var kinds: Array[Commoner.Kind] = []
	var luck := rng.randf()
	if luck < 0.85:
		kinds.append(Commoner.Kind.MAN)
	if luck > 0.12:
		kinds.append(Commoner.Kind.WOMAN)
	for i in rng.randi_range(0, 1) if town else rng.randi_range(1, 3):
		kinds.append(Commoner.Kind.CHILD)
	var people: Array[Person] = []
	var trades: Dictionary = TRADES if town else COUNTRY
	for kind in kinds:
		var person := Person.new()
		person.kind = kind
		person.home = home
		person.luck = rng.randi() % 1000000
		if kind == Commoner.Kind.CHILD:
			person.called = "Child"
		else:
			# A farmer's wife needs a farmer.
			var married := kinds.has(Commoner.Kind.MAN)
			person.called = trades[kind][rng.randi() % trades[kind].size() if town else 0 if married else 1]
		people.append(person)
	return people


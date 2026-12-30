class_name Deck
extends RefCounted
## The wizards as cards. A new war begins with a pile for each school of magic, shuffled
## and face up. One is dealt from every pile, and the player takes one more from the top
## of any. The rest are shuffled together, face down, and whoever is found later in the
## war is the next of those: see College.recruit.

const SCHOOLS := ["magus", "druid", "sea_witch", "augur", "warlock"]
## How many the college begins with: one from each pile, and one that the player chooses.
const DEALT := 6

## The names in each school's pile, from the top.
var piles: Dictionary[String, Array] = {}
## Who has been dealt, in order.
var hand: Array[String] = []


func _init(from_seed: int) -> void:
	for school: String in SCHOOLS:
		var names: Array[String] = []
		names.assign(Wizard.NAMES[school])
		piles[school] = shuffled(names, hash([from_seed, school]))
		_vary(piles[school])


## Brings up the first card that doesn't look like the top one, to lie under it. The
## player chooses the sixth wizard from those, and sees five new faces there.
static func _vary(pile: Array) -> void:
	var top: String = Wizard.PEOPLE[pile[0]]["look"]
	var other := pile.find_custom(func(name: String) -> bool: return Wizard.PEOPLE[name]["look"] != top)
	if other > 1:
		pile.insert(1, pile.pop_at(other))


## In another order, which is always the same for the same seed. The campaign's own luck
## is left alone, so that who is dealt changes nothing else.
static func shuffled(names: Array[String], from_seed: int) -> Array[String]:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(["cards", from_seed])
	var left := names.duplicate()
	var order: Array[String] = []
	while not left.is_empty():
		order.append(left.pop_at(dice.randi() % left.size()))
	return order


## One from the top of every pile, together. Returns them in the order of the piles.
func deal() -> Array[String]:
	if hand.is_empty():
		for school: String in SCHOOLS:
			hand.append(piles[school].pop_front())
	return hand.duplicate()


func can_choose() -> bool:
	return not hand.is_empty() and not is_done()


## Takes one more from the top of a pile. Returns who it is, or nothing if it isn't time
## for that.
func choose(school: String) -> String:
	if not can_choose() or piles[school].is_empty():
		return ""
	hand.append(piles[school].pop_front())
	return hand[-1]


func is_done() -> bool:
	return hand.size() == DEALT

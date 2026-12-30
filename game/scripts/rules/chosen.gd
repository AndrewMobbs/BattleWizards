class_name Chosen
extends Wizard
## One of the five wizards the Foe has chosen, who go their own way about the
## county map and live on from battle to battle, as the college's do. Each is
## its answer to one of the five schools, and has lost something to the
## enlightenment.

## GUARD keeps them on the Foe's own land. LEAD puts them at the head of an
## attack. WORK sends them to corrupt a county from inside. HIDE is what they do
## when hurt, or when the Foe has no land left.
enum Errand { GUARD, LEAD, WORK, HIDE }

const FIRST_LEVEL := 3
## Health above a wizard of the college with the same attributes: a share, and
## then some for every level.
const TOUGHER := 1.35
const HEALTH_PER_LEVEL := 8
## They try to leave a battle once they have less of their health than this.
const LEAVES_AT := 0.35
## What each is like, in the order of Growth.ATTRIBUTES. `lines` are what they
## say on meeting the college's wizards for the first time, to someone who has
## hurt them before, and on leaving a battle.
const FIVE := {
	"Lady Rohese": {"class": "magus", "look": "pyre_lady", "made": [4, 6, 5, 5, 7, 7], "gear": {"weapon": "rapier"},
			"story": "Her family judged the guilty by fire for four hundred years. Then the town bought a pump on wheels, and put one of her fires out.",
			"lines": ["You carry fire in your hands, and use it to light other people's streets.", "%s. I have kept a fire in for you.", "Let it burn. I have other houses."]},
	"Brother Fenn": {"class": "druid", "look": "gardener", "made": [6, 4, 4, 8, 7, 5], "gear": {"weapon": "shillelagh"},
			"story": "He kept the garden of an abbey that was sold for the lead on its roof. He means the woods to have all of it back, and everyone in it.",
			"lines": ["Hush. Everything here was getting on so well without you.", "%s again. Weeds are the same.", "It all grows back. So shall I."]},
	"The Widow Carrow": {"class": "sea_witch", "look": "wrecker", "made": [4, 5, 5, 6, 7, 7], "gear": {"weapon": "boathook"},
			"story": "Three villages lived on the ships she sang ashore. Then somebody built a lighthouse.",
			"lines": ["Come a little closer, my dears. There's deep water all the way in.", "I had a place laid for you at the bottom, %s.", "The tide goes out. You know what it does next."]},
	"Piers Gaunt": {"class": "augur", "look": "astrologer", "made": [3, 6, 7, 4, 7, 7], "gear": {"weapon": "seeing_staff"},
			"story": "A king's astrologer, until a man with a brass tube showed the king that there are mountains on the moon.",
			"lines": ["I saw this night, and where each of you falls in it.", "You were not in the stars, %s. I have corrected them.", "Not tonight, then. I misread a figure."]},
	"Master Crake": {"class": "warlock", "look": "dean", "made": [3, 3, 4, 5, 10, 9], "gear": {"weapon": "poniard"},
			"story": "He taught at the college for thirty years and wrote half the books it still uses. He left when it began to say that some things are better not known.",
			"lines": ["Sit down, all of you. You were taught by people who were afraid of me.", "%s. You have been reading ahead.", "We shall stop there for today."]},
}

## The hundred they are in, or -1 when nobody knows, not even the Foe.
var at := -1
## The hundred they are on the way to, or -1 once they are where they want to be.
var bound := -1
## Where they went to ground, which is where they come out again.
var refuge := -1
var errand := Errand.GUARD
var dead := false
## Whether the college has met them in battle.
var met := false
## The hundred where the college last had word of them, while they stay there.
var sighted := -1
## The name of the wizard who hurt them last, whom they won't forget.
var grudge := ""


static func every() -> Array[Chosen]:
	var all: Array[Chosen] = []
	for name: String in FIVE:
		var who: Dictionary = FIVE[name]
		var chosen := Chosen.new()
		chosen.title = name
		chosen.class_id = who["class"]
		chosen.look = who["look"]
		chosen.story = who["story"]
		chosen.worn = who["gear"].duplicate()
		var i := 0
		for attribute: String in Growth.ATTRIBUTES:
			chosen.made[attribute] = who["made"][i]
			i += 1
		chosen.level = FIRST_LEVEL
		all.append(chosen)
	return all


## The Foe holds nothing back from them that they are strong enough for.
func abilities() -> Array:
	return Beings.CLASSES[class_id]["abilities"].filter(is_ready_for)


func max_hp() -> int:
	return roundi(super() * TOUGHER) + level * HEALTH_PER_LEVEL


## They learn from every fight they walk away from.
func rise() -> void:
	if level >= Growth.HIGHEST_LEVEL:
		return
	level += 1
	var what: String = ["craft", "vigour", "will", "speed"][level % 4]
	made[what] = mini(made[what] + 1, Growth.HIGHEST_ATTRIBUTE)


## What one is worth in a battle settled without being fought, in ordinary enemies.
func might() -> float:
	return 2.0 + 0.15 * (level - FIRST_LEVEL)


## What the college calls them. Nobody knows their names until they have met.
func known_as() -> String:
	return title if met else "one of the Foe's wizards"


## What they say on seeing a squad with these people in it, or nothing. They
## only introduce themselves once.
func greeting(names: Array) -> String:
	if grudge in names:
		return FIVE[title]["lines"][1] % grudge
	return "" if met else FIVE[title]["lines"][0]


func parting_words() -> String:
	return FIVE[title]["lines"][2]


## Whether they are on the road, and not yet doing what they set out to do.
func is_travelling() -> bool:
	return at >= 0 and bound >= 0


## The hundred where they mean to be: the end of their journey, or where they are.
func goal() -> int:
	return bound if bound >= 0 else at


## Is somewhere, doing something, or on the way to do it. Reports of where they
## were are no use any more.
func go(to_do: Errand, to: int, on_the_way_to := -1) -> void:
	if to != sighted:
		sighted = -1
	errand = to_do
	at = to
	bound = on_the_way_to if on_the_way_to != to else -1


## Goes to ground, where nobody will find them.
func hide() -> void:
	if at >= 0:
		refuge = at
	at = -1
	bound = -1
	sighted = -1
	errand = Errand.HIDE

class_name Faction
extends RefCounted
## The sides in the strategic game. Every hundred is held by one of them.

## Saved games hold these numbers, so new sides go at the end.
enum Side { NOBODY, PLAYER, FOE, WITCHFINDERS, OUTLAWS }

const NOBODY := Side.NOBODY
const PLAYER := Side.PLAYER
const FOE := Side.FOE
const WITCHFINDERS := Side.WITCHFINDERS
## Bandits who serve nobody. They only ever fight: a lawless hundred is still held
## by NOBODY. See Order.
const OUTLAWS := Side.OUTLAWS

## Everything that sets one side apart. `cause` is what they are called when people
## would sooner live under them, `wash` their colour on the county map, and
## `banners` what their castles fly: a cloth and its charge.
##
## Those that the squad can fight have a `temper`, one of Bands.TEMPERS, and names
## for their `followers`, with the looks they wear if they dress for the part
## (`livery`), and a `force`, which is what the player is told that they would face:
## "7 bandits". A `lord` is whoever the chief answers to, and only fights for their
## own castle. `care` is what harm to a bystander counts for with them, against as
## much harm to a wizard: those who answer to the people take care, and the rest
## don't. `conquest` is the support that the college wins in a county by taking a
## hundred from them. `plots` is what is said where they mean to attack.
const SIDES := {
	NOBODY: {"name": "Independent", "cause": "independence", "wash": Color(0, 0, 0, 0), "banners": [Color("8a2f2a"), Color("d8b55a")],
		"temper": "folk", "care": 1.0, "conquest": -10.0,
		"force": "of the {chief}'s men", "followers": {"brute": "Militiaman", "archer": "Archer", "chief": "Serjeant", "lord": "Reeve"}},
	PLAYER: {"name": "The college", "cause": "the college", "wash": Color(0.24, 0.46, 0.68, 0.46), "banners": [Color("2a5cb8"), Color("f0e6c8")]},
	FOE: {"name": "The Foe", "cause": "the Foe", "wash": Color(0.24, 0.10, 0.28, 0.62), "banners": [Color("4a1458"), Color("0c0a10")],
		"temper": "bandit", "care": 0.0, "conquest": 8.0,
		"force": "of the Foe's people", "followers": {"brute": "Bandit", "archer": "Archer", "chief": "Bandit chief"},
		"plots": [
			"The Foe's people are gathering carts and torches %s. They mean to move within a fortnight.",
			"Armed men have been asking about the garrison %s, and paying for the answers.",
			"Black candles in the windows %s. The Foe expects to have the place soon.",
		]},
	WITCHFINDERS: {"name": "The witchfinders", "cause": "the witchfinders", "wash": Color(0.80, 0.30, 0.14, 0.44), "banners": [Color("e8e2d4"), Color("b8431f")],
		"temper": "zealot", "care": 0.5, "conquest": -5.0,
		"force": "witchfinders", "followers": {"brute": "Zealot", "archer": "Gunner", "chief": "Witchfinder"}, "livery": {"brute": "zealot", "archer": "gunner", "chief": "witchfinder"},
		"plots": [
			"A witchfinder has been preaching %s. He has asked how many stakes there are in the timber yard.",
			"The witchfinders are drawing up a list of names %s.",
			"Pikes and printed sermons have been delivered by night %s. The witchfinders are coming.",
		]},
	OUTLAWS: {"name": "Bandits", "cause": "bandits", "wash": Color(0, 0, 0, 0), "banners": [Color("8a2f2a"), Color("d8b55a")],
		"temper": "outlaw", "care": 0.2, "conquest": 5.0,
		"force": "bandits", "followers": {"brute": "Bandit", "archer": "Poacher", "chief": "Bandit chief"}},
}
const RANKS := {"brute": TYPE_STRING, "archer": TYPE_STRING, "chief": TYPE_STRING, "lord?": TYPE_STRING}
## What every side has, and what those that the squad can fight have as well.
const SHAPE := {"name": TYPE_STRING, "cause": TYPE_STRING, "wash": TYPE_COLOR, "banners": TYPE_ARRAY}
const ENEMY_SHAPE := {"temper": TYPE_STRING, "care": TYPE_FLOAT, "conquest": TYPE_FLOAT, "force": TYPE_STRING, "followers": RANKS, "livery?": RANKS, "plots?": TYPE_ARRAY}


static func name_of(side: Faction.Side) -> String:
	return SIDES[side]["name"]


static func cause_of(side: Faction.Side) -> String:
	return SIDES[side]["cause"]


## The witchfinders hate both of these alike.
static func is_magical(side: Faction.Side) -> bool:
	return side in [PLAYER, FOE]

class_name Bands
extends RefCounted
## How enemies fight together and what they weigh: when a pack or a band waits, attacks
## or falls back, what sort of people they are, and what is worth doing.

## Bandits don't bother with a shot whose average result is a smaller share of
## its full damage than this.
const WORTH_A_SHOT := 0.08
## How much more bandits want to attack whoever the chief has pointed out.
const POINTED_OUT := 1.35
## He joins the fight if a wizard is this close, or he has fewer men than this.
const CHIEF_CORNERED := 5.0
const CHIEF_FEWEST_MEN := 3
## Otherwise he tries to keep this far from every wizard.
const CHIEF_KEEPS_AWAY := 11.0
## Enemies who are wary of a bank of fog wait this far outside it, at the least
## and most. Someone last seen in it is shot at with this much error.
const FOG_WAIT := Vector2(1.5, 3.0)
const BLIND_ERROR := 2.0
## A shot loosed into fog hits whoever it passes this close to.
const BLIND_WIDTH := 0.5
## How much an enemy wizard prefers someone it has a grudge against.
const GRUDGE := 1.3
## The least a spell must be worth, in health, for an enemy to cast it rather
## than attack, and how many times worse it is to hit their own side.
const WORTH_A_SPELL := 34.0
const OWN_SIDE := 1.5

## How creatures hunt together. A cry wakes everything within PACK_CRY metres,
## and they know where people are within SCENT. They creep up for no more than
## PACK_PATIENCE turns, or until this share of them are near enough to strike,
## and keep between PACK_ROOM and PACK_SPREAD from each other. They allow for ways round
## that leave this share of a straight line, PACK_DETOUR. A wizard is alone if no
## friend is within PACK_ALONE. PACK_PREY is how much more they want whoever they chose.
const PACK_CRY := 80.0
const SCENT := 40.0
const PACK_PATIENCE := 2
const PACK_ENOUGH := 0.6
const PACK_DETOUR := 0.8
const PACK_ROOM := 3.0
const PACK_SPREAD := 12.0
const PACK_ALONE := 5.0
const PACK_PREY := 1.4

## How people fight together. Those within BAND_LINK metres of each other act as
## one, or within Nerve.CHIEF_SHOUT of a leader. They attack once this share of them
## could strike at once, BAND_ENOUGH, and are then set on it for BAND_COMMITTED
## turns. They fall back no more than BAND_RETREAT metres at a time, and won't go
## further round than BAND_FURTHEST.
const BAND_LINK := 9.0
const BAND_ENOUGH := 0.5
const BAND_COMMITTED := 3
const BAND_RETREAT := 20.0
const BAND_FURTHEST := 90.0
## What a wizard, a chief and one of the Foe's chosen count for in a fight,
## against one ordinary enemy.
const MIGHT_OF_WIZARD := 1.3
const MIGHT_OF_CHIEF := 1.6
const MIGHT_OF_CHOSEN := 4.0
## Without a leader their patience is this share of what it would be.
const LEADERLESS := 0.4
## Beyond this distance, in metres, a wizard who can see them matters less, up to
## twice as far.
const DANGER_REACH := 15.0
## Those who hold a town or a castle wait this many turns longer, stand against
## worse odds by this factor, and stay this near to their posts.
const GUARDS_PATIENCE := 2
const GUARDS_DARING := 0.6
const GUARDS_LEASH := 7.0

## What sorts of people fight like. `care` is how much they mind being in view,
## and `magic` how much more or less it frightens them than it does a bandit.
## `daring` is the least strength they attack with, for each unit of the
## wizards', `patience` how many turns they would rather wait or fall back than
## attack, and `courage` how much more nerve they have. `together` is how near to
## each other they must be to act as one, against the usual distances, if it isn't 1.
const TEMPERS := {
	"bandit": {"care": 1.0, "magic": 1.0, "daring": 0.65, "patience": 3.0, "courage": 1.0},
	"outlaw": {"care": 1.0, "magic": 1.2, "daring": 0.65, "patience": 2.0, "courage": 0.85, "together": 0.5},
	"folk": {"care": 1.1, "magic": 1.4, "daring": 0.7, "patience": 3.0, "courage": 1.1},
	"zealot": {"care": 0.6, "magic": 0.6, "daring": 0.25, "patience": 1.0, "courage": 1.4},
	"dark": {"care": 0.9, "magic": 0.4, "daring": 0.6, "patience": 3.0, "courage": 1.1},
}
const TEMPER_SHAPE := {"care": TYPE_FLOAT, "magic": TYPE_FLOAT, "daring": TYPE_FLOAT, "patience": TYPE_FLOAT, "courage": TYPE_FLOAT, "together?": TYPE_FLOAT}
## Those with less care than this don't step back into cover after a shot.
const CARELESS := 0.7
## How much a bandit or a creature would give to take a point of someone's nerve,
## compared with a point of their health.
const WORTH_OF_FRIGHT := 5.0
## For how many turns those who came to storm a place go on when nothing comes of it,
## and when they have nobody left who could get in.
const SIEGE_PATIENCE := 10
const SIEGE_HOPELESS := 3

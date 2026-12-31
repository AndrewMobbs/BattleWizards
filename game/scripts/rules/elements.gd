class_name Elements
extends RefCounted
## Fire, smoke, fog, wind and swamp: how far they reach, how long they last and whom
## they hurt.

## Metres from the middle of a wall of flame that burn, and its greatest length.
const FLAME_WIDTH := 0.5
const FLAME_LENGTH := 8.0
## Metres between the points that make up a wall of flame.
const FLAME_STEP := 0.25
## A gust carries a wall of flame this far downwind, in tongues this far apart.
const FLAME_SPREAD := 3.0
const TONGUE_GAP := 0.7
## How well things burn: not at all, as timber and tiles do, or as straw does.
enum Tinder { NONE, SLOW, QUICK }
## How far fire spreads in a turn through each, in metres between the middles of
## two parts, and how many turns a part burns before it falls.
const FIRE_SPREADS := {Tinder.SLOW: 2.9, Tinder.QUICK: 4.5}
const FIRE_LASTS := {Tinder.SLOW: 4, Tinder.QUICK: 2}
## What the outside of something that burns is made of. That decides how easily a
## firebolt lights it, and Tinder how it burns after that. PLANKS covers all
## that is made of plain wood, and FRAME an oak frame that shows between plaster.
enum Surface { STRAW, WICKER, PLANKS, DAMP, FRAME, DOOR, LIMEWASH, TILES }
## The chance that a firebolt sets light to each. Fireballs and walls of flame
## are so hot that they always do.
const FIREBOLT_LIGHTS := {
	Surface.STRAW: 0.8, Surface.WICKER: 0.65, Surface.PLANKS: 0.5, Surface.DAMP: 0.4,
	Surface.FRAME: 0.35, Surface.DOOR: 0.3, Surface.LIMEWASH: 0.2, Surface.TILES: 0.1,
}
## A building comes down once this share of what burns in it has gone.
const FIRE_COLLAPSE := 0.3
## Harm to anyone this near to something on fire, in metres, in each turn.
const FIRE_DAMAGE := 20
const FIRE_HEAT := 1.2
## Turns before something that has been put out can catch fire again.
const SOAKED := 2
## How far smoke hides people round a fire, at the least and most, in metres.
const SMOKE := Vector2(1.8, 5.0)
## The energy that somebody loses by starting a turn in smoke, when they would
## otherwise have got some back.
const SMOKE_CHOKES := 1.5
## How many metres out of their way people go rather than walk through a fire or
## a storm.
const FLAME_DREAD := 10.0
## Fog is a dome this high. Nobody can see through more than this much of it.
const FOG_HEIGHT := 3.5
const FOG_SIGHT := 2.0
## How many times more movement it takes to wade through swamp, and the share
## of a turn's movement left to someone who was thrown into it.
const MIRE_COST := 4.0
const STUCK := 0.5
## The same for a stream, a ford or the wreck of a bridge.
const WADE_COST := 2.0
## The looks of those whom water never slows, whether they wade or are thrown in.
const AT_HOME_IN_WATER := ["selkie"]
## A gust clears fog this far to either side of its path.
const GUST_WIDTH := 1.6

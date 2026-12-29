class_name Rules
extends RefCounted
## What a turn is made of: movement, energy, reactions and accidents. Every number
## that balances the game is in this folder, by subject, and nothing here touches the
## scene. See also Abilities, Beings, Nerve, Bands, Elements, Growth and Senses.

const MOVE_POINTS := 12.0
const MAX_ENERGY := 10.0
const ENERGY_PER_TURN := 1.5
## Sprinting halves the movement cost of each metre but spends energy.
const SPRINT_MOVE_FACTOR := 0.5
const SPRINT_ENERGY_PER_METRE := 0.3
## Time between battles, until there is a strategic game to say.
const DAYS_AWAY := 28.0
## Turns the player has to save a dying wizard, how close another must come to
## use the sleep-thorn on them, and what it costs in movement.
const DYING_TURNS := 3
const THORN_REACH := 1.8
const THORN_COST := 6.0
## Movement to take hold of someone, and how many times more it takes to walk.
const GRAB_COST := 1.0
const DRAGGING := 2.0
const FALL_DAMAGE_PER_METRE := 15.0
const SAFE_FALL := 1.0
## Someone with less than this share of their movement has finished their turn.
const SPENT := 0.2
## The share of a blow's harm that it does to a heavy door, and the movement it takes
## to strike one well enough for that.
const HACKING := 0.25
const HACK_COST := 6.0
## Movement it takes to drink a draught.
const DRINK_COST := 3.0
## Attacks in the other side's turn are hurried, and not tried if hopeless.
const REACTION_AIM := 0.75
const REACTION_MIN_CHANCE := 0.3
## Losing no more health than this in a battle needs no rest afterwards.
const SCRATCHES := 30
## What is left of the aim of someone who is being mobbed by crows.
const CROW_AIM := 0.35
## How close an Augur must be to guide another wizard's spell to someone the
## birds can see.
const GUIDE_REACH := 5.0
## Harm from each piece of a building that falls on someone, and the most in all.
const RUBBLE := 14
const MOST_RUBBLE := 45
## A shot that misses can hit a bystander this near to where it goes, in metres,
## for as far again beyond the target.
const STRAY := 0.45
const STRAY_BEYOND := 4.0
## How far to the side a miss can go, at the distance of the target.
const WILD_MISS := 1.45


static func fall_damage(drop: float) -> int:
	return maxi(0, ceili((drop - SAFE_FALL) * FALL_DAMAGE_PER_METRE))


## Movement and energy are counted in tenths, as they are shown. Otherwise 4.96
## would look like 5.0, and not be enough for something that costs 5.
static func tenths(amount: float) -> float:
	return roundf(amount * 10.0) / 10.0


static func move_cost(metres: float, sprint: bool) -> Vector2:
	if sprint:
		return Vector2(metres * SPRINT_MOVE_FACTOR, metres * SPRINT_ENERGY_PER_METRE)
	return Vector2(metres, 0.0)


static func max_distance(mp: float, energy: float, sprint: bool) -> float:
	if sprint:
		return minf(mp / SPRINT_MOVE_FACTOR, energy / SPRINT_ENERGY_PER_METRE)
	return mp


## Someone in the air covers ground as fast as if they sprinted, but it is the
## wind that does the work.
static func max_flight(mp: float) -> float:
	return mp / SPRINT_MOVE_FACTOR


static func flight_cost(metres: float) -> float:
	return tenths(metres * SPRINT_MOVE_FACTOR)

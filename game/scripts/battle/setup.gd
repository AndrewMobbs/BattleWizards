class_name Setup
extends RefCounted
## How a battle is set out: where it is, what it is for, and which of the usual rules
## and luck it has. Whoever wants a battle fills one in and hands it to Battle.next
## before the scene loads. The battle keeps it, and each has its own.

## The luck of rehearsals, unless they ask for another.
const REHEARSED := 20261223

## What the campaign asks for, if the battle is part of one. See Realm.mission.
var mission: Mission
## Where it is, which remembers the damage. Null for the plain map, or the plain
## town if `in_town`.
var hundred: Hundred
var in_town := false
## The places that M goes round, when there is no campaign.
var tour: Array[Hundred] = []
## The enemy's plan last time in a place that isn't one of the hundreds.
var last_plan := -1

## Decides everything that is left to chance, the squad and the enemy's places among
## it, or -1 for a battle that nobody can foresee. For tests and demos.
var luck := -1
## Whether anyone lives here.
var villagers := true
## Whether the enemy start out of sight, and unaware of the squad.
var hiding := true
## Whether people strike or shoot at those who pass them out of turn.
var reactions := true
## Whether the enemy act together, take orders, cast spells and speak, and don't each
## just attack whoever they can.
var tactics := true
## Whether anybody can lose their nerve.
var fear := true
## Whether the camera goes to where something happens.
var camera := true


## The battle that a campaign asks for.
static func of(for_mission: Mission) -> Setup:
	var setup := Setup.new()
	setup.mission = for_mission
	setup.hundred = for_mission.hundred
	return setup


## The same every time, for tests and demos. There are no villagers unless they are
## what it is about.
func rehearse(with_luck := REHEARSED) -> Setup:
	luck = with_luck
	villagers = false
	return self


## Everyone is seen and alert, and only does as they are told. For measuring how fast
## the game runs, and for tests of other rules.
func simplify() -> Setup:
	hiding = false
	reactions = false
	tactics = false
	fear = false
	camera = false
	return self


func is_rehearsal() -> bool:
	return luck >= 0


func make_map() -> BattleMap:
	return hundred.make_map() if hundred else TownMap.new() if in_town else BattleMap.new()


func is_by_the_sea() -> bool:
	return hundred != null and hundred.coastal


func plan_before() -> int:
	return hundred.last_plan if hundred else last_plan


func remember_plan(plan: int) -> void:
	if hundred:
		hundred.last_plan = plan
	else:
		last_plan = plan


## Turns to the place on the tour that is this many after the present one.
func go_on(by: int) -> void:
	if tour.is_empty():
		tour = Hundred.examples()
	hundred = tour[((tour.find(hundred) if hundred else 1 if in_town else 0) + by) % tour.size()]

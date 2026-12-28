class_name Peril
extends LastingSpell
## Something lasting that hurts whoever is in it: at once, whenever they go in,
## and at the start of each of their turns there. The enemy keep out of it, and
## get out if they are caught.

var damage := 0
## The side that made it, which is to blame for whomever it hurts.
var by := Unit.Team.WIZARDS


func middle() -> Vector3:
	return Vector3.ZERO


## Every node of the walkable area that people should keep off, added to `found`
## as a set. It goes a little beyond what it hurts, because path points are up
## to a third of a metre from the real route.
func find_nodes(_found: Dictionary) -> void:
	pass


## What it does to somebody, for the player: "is burned".
func deed() -> String:
	return "is hurt"


## Shows it hurting somebody.
func show_harm(_unit: Unit) -> void:
	pass


## How much worse a place is for being in it, when an enemy chooses where to go.
func dread() -> float:
	return FoeAi.IN_FLAMES


func change_ground() -> void:
	battle.lingering.find_hot_ground()

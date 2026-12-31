class_name Flood
extends LastingSpell
## A river, pond or moat that has risen over its banks. Where people could wade it is
## too deep to stand, and low ground is shallow water. When it goes, it leaves marsh
## behind on the land.

## Room round it in which the ground is looked at again, in metres.
const ROOM := 1.0

var waters: Inundation


func _init(in_battle: Battle, risen: Inundation, for_turns: int) -> void:
	super(in_battle)
	waters = risen
	turns = for_turns
	view = FloodView.new(battle.map, waters)


func covers(p: Vector3) -> bool:
	return waters.wets(p)


func describe(p: Vector3) -> String:
	return "Flood: %s, and leaves marsh on the land" % left() if covers(p) else ""


func smothers_fire() -> bool:
	return true


## Has people come out of it, or walk through it, as they now must. This takes a few
## frames, so it isn't part of change_ground.
func settle() -> void:
	await battle.harm.ground_changed(waters.at, waters.radius + ROOM)


## Tells the walkable area which ground is out of reach, for all of the floods there are.
func change_ground() -> void:
	battle.nav.sunk.clear()
	for flood: Flood in battle.lingering.of(Flood):
		for corner in flood.waters.channel:
			if flood.waters.is_too_deep(corner):
				battle.nav.sink(Inundation.corner_point(battle.map, corner), flood.waters.channel[corner] - Watercourse.WADING)
	battle.lingering.find_slow_ground()


## The nodes in it that can be waded.
func find_shallows(found: Dictionary) -> void:
	for corners: Dictionary[Vector2i, float] in [waters.land, waters.channel]:
		for corner in corners:
			for id in battle.nav.nodes_over(Inundation.corner_point(battle.map, corner)):
				if battle.nav.position_of(id).y < corners[corner] - Watercourse.WET:
					found[id] = Elements.WADE_COST


func vanish() -> void:
	(view as FloodView).ebb()


## The marsh that it will leave.
func marshes() -> Array[Dictionary]:
	return waters.marshes(func(p: Vector3) -> bool: return battle.lingering.of(Swamp).any(func(swamp: Swamp) -> bool: return swamp.covers(p)))


func leave_behind() -> void:
	for marsh in marshes():
		battle.lingering.make_swamp(marsh["at"], marsh["radius"])
	battle.hud.say("The flood ebbs away")
	await settle()

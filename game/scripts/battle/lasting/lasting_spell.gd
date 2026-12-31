class_name LastingSpell
extends RefCounted
## Something that a spell leaves behind on the battlefield, for a few turns or
## until something ends it. Each kind says for itself what others do to it. To
## add one, extend this and have Lingering.add put it on the map. Lingering.of finds
## all of one kind.

const FOREVER := -1

var battle: Battle
## Turns of the player left before it goes, or FOREVER.
var turns := FOREVER
var view: Node3D


func _init(in_battle: Battle) -> void:
	battle = in_battle


## The class that it is looked up by. One that is only a variety of another says so.
func kind() -> Script:
	return get_script()


## Called once it is on the map.
func arrive() -> void:
	pass


## Whether somebody standing there is in it.
func covers(_p: Vector3) -> bool:
	return false


## What the player is told about it when they point there, or empty.
func describe(_p: Vector3) -> String:
	return ""


## Whether it puts out fire and keeps it from starting.
func smothers_fire() -> bool:
	return false


## Whether that puts out whatever burns at a place, which may be up on a roof.
func soaks(p: Vector3) -> bool:
	return smothers_fire() and covers(p)


## What crows won't fly into, if this is that: "fog".
func keeps_off_crows() -> String:
	return ""


## Called when something else has been cast near or far.
func meet(_other: LastingSpell) -> void:
	pass


## Called when fire touches these points. Returns whether that ended it.
func heat(_points: PackedVector3Array, _reach: float) -> bool:
	return false


## Called when a gust blows from one end of this path to the other.
func blow(_path: PackedVector3Array) -> void:
	pass


## Works out what has changed about the ground, when it comes or goes.
func change_ground() -> void:
	pass


## Shows it or hides it, with the floor that it is on.
func show_on_floor() -> void:
	pass


## Takes away what is drawn of it.
func vanish() -> void:
	view.queue_free()


## Called when its turns have run out, once it has been taken away.
func leave_behind() -> void:
	pass


func left() -> String:
	return "gone after this turn" if turns <= 1 else "%d turns left" % turns

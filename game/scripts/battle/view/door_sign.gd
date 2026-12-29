class_name DoorSign
extends HangingSign
## What hangs over each door of a place that the player holds: whether it is shut,
## and how much of it is left. It can be clicked in place of the door, which is
## nearly always out of sight behind the gatehouse that it belongs to.

var door: Door


func _init(over: Door) -> void:
	super(over.tall + 0.4)
	door = over


func _process(_delta: float) -> void:
	text = "%s: %s" % [door.called.capitalize(), "open" if door.is_open else "shut"] + ("\n%d/%d" % [door.hp, door.whole] if door.hp < door.whole else "")

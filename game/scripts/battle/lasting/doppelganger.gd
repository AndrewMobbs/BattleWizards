class_name Doppelganger
extends Semblance
## A likeness of a Warlock. The enemy take it for the Warlock, and go for it.


func take_shape(sender: Unit, _data: Dictionary) -> void:
	unit.setup(sender.class_id, sender.team, sender.look, sender.wizard)
	unit.title = "%s's double" % sender.title
	unit.abilities = []
	unit.hp = sender.hp
	unit.lowest_hp = sender.lowest_hp


func about() -> String:
	return "Only a likeness, %s" % left()

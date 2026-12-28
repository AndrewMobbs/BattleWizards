class_name Band
extends RefCounted
## Some wizards who left the college together. They fight together, and stay
## together until they are back.

var at := 0
var steps := Groups.STEPS
var wizards: Array[Wizard] = []


func title() -> String:
	if wizards.is_empty():
		return "An empty group"
	return "%s's group" % (awake() if can_travel() else wizards)[0].title


## Those who can walk, and carry the others.
func awake() -> Array[Wizard]:
	return wizards.filter(func(wizard: Wizard) -> bool: return not wizard.is_in_coma())


func carried() -> Array[Wizard]:
	return wizards.filter(func(wizard: Wizard) -> bool: return wizard.is_in_coma())


func can_travel() -> bool:
	return not awake().is_empty()

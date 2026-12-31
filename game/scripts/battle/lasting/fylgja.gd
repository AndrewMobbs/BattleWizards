class_name Fylgja
extends Semblance
## The beast that goes before a Druid, and is theirs alone. The enemy leave it be, and
## it can spy on them unmolested, until it goes for one of them. What it does to
## them is to their nerve, and never to their health.


## How much it frightens them is the Druid's doing, not its own.
func take_shape(sender: Unit, data: Dictionary) -> void:
	unit.setup(beast_of(sender), sender.team)
	unit.title = "%s's %s" % [sender.title, unit.title.to_lower()]
	unit.unheeded = true
	for id: String in unit.abilities:
		unit.ability(id)["fright"] = data["fright"]


## Which of Beings.FYLGJUR goes before a druid. Outside the strategic game nobody has a
## name, so it goes by who looks like them.
static func beast_of(druid: Unit) -> String:
	if druid.wizard:
		return druid.wizard.fylgja()
	var names: Array = Wizard.NAMES["druid"].filter(func(name: String) -> bool: return Wizard.PEOPLE[name]["look"] == druid.look)
	return Wizard.PEOPLE[names[0]]["fylgja"] if names else "wolf"


func about() -> String:
	return "A fylgja, %s\n%s" % [left(), "The enemy leave it be until it attacks" if unit.unheeded else "The enemy will strike at it now"]

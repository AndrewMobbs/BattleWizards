class_name DoubleSpell
extends SemblanceSpell
## Makes a likeness of the caster. See Doppelganger.


func shape(cast: Cast, at: Vector3) -> Semblance:
	return Doppelganger.new(cast.battle, cast.unit, at, cast.data)


func news(cast: Cast) -> String:
	return "%s is in two places at once" % cast.unit.title


func describe(cast: Cast) -> String:
	return "Click to make a double of %s here, for %s\nIt walks and sees, and draws attacks. A blow that lands ends it" % [cast.unit.title, Words.count(cast.data["turns"], "turn")]

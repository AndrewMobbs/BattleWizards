class_name FylgjaSpell
extends SemblanceSpell
## Calls the caster's own beast to them. See Fylgja.


func shape(cast: Cast, at: Vector3) -> Semblance:
	return Fylgja.new(cast.battle, cast.unit, at, cast.data)


func news(cast: Cast) -> String:
	return "%s's %s goes before them" % [cast.unit.title, _beast(cast)]


func describe(cast: Cast) -> String:
	return "Click to call %s's %s here, for %s\nIt walks and sees, and its attacks take up to %d nerve and no health\nThe enemy leave it be until it attacks. A blow that lands ends it" \
			% [cast.unit.title, _beast(cast), Words.count(cast.data["turns"], "turn"), roundi(cast.data["fright"])]


static func _beast(cast: Cast) -> String:
	return Beings.FYLGJUR[Fylgja.beast_of(cast.unit)]["title"].to_lower()

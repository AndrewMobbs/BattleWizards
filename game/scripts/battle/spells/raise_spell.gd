class_name RaiseSpell
extends GroundSpell
## Raises the spirit that answers to the caster's class, out of whatever it is made of.
## See Wellspring and RaisedSpirit.

## How far from the place it may have to stand, if somebody is in the way.
const ASIDE := 4.0
## What an enemy thinks that one is worth, in health, and how much less for each metre
## that it would have to go.
const WORTH := 100.0
const WORTH_PER_METRE := 2.0


func colour() -> Color:
	return Overlays.CALM_COLOUR


func height(_radius: float) -> float:
	return Unit.HEIGHT


func unfit(cast: Cast) -> String:
	var lacking := _well(cast).lacks(cast.point)
	if lacking:
		return lacking
	if not cast.battle.aim.shows(cast.unit.eye(), cast.point, true):
		return "No line of sight"
	return "No room for it there" if _place(cast, true) == Vector3.INF else ""


## A wizard who might have been saved is past saving afterwards.
func doubt(cast: Cast) -> String:
	var well := _well(cast)
	var body := well.body_near(cast.point) if well.source == "corpse" else null
	return "%s is still dying, and can't be saved after this" % body.title if body and body.dying > 0 else ""


func happen(cast: Cast) -> void:
	var battle := cast.battle
	var at := _place(cast)
	if at == Vector3.INF:
		battle.hud.say("There is somebody in the way")
		return
	var well := _well(cast)
	well.draw_from(cast.point)
	var raised := RaisedSpirit.new(battle, cast.unit, well.spirit, at, cast.data)
	battle.lingering.add(raised)
	battle.hud.say("%s raises %s" % [cast.unit.title, raised.unit.title])
	await battle.get_tree().create_timer(RaisedSpirit.TAKES_SHAPE).timeout


func show(cast: Cast, refused: bool) -> void:
	var at := cast.point if refused else _place(cast, true)
	cast.battle.overlays.show_area(at, Vector3(Unit.RADIUS, Unit.HEIGHT, Unit.RADIUS) * 1.5, Overlays.REFUSED_COLOUR if refused else colour())


func describe(cast: Cast) -> String:
	var about: Dictionary = Beings.SPIRITS[_well(cast).spirit]
	var lines := PackedStringArray(["Raise %s, with %d health, who strikes for %d" % [about["title"], about["hp"], Abilities.ALL[about["abilities"][0]]["damage"]]])
	lines.append("Costs %s energy at the start of each of your turns, and is gone without it" % String.num(cast.data["upkeep"], 1).trim_suffix(".0"))
	lines.append("Once a battle, and it can't be sent away")
	var warning := doubt(cast)
	if warning:
		lines.append(warning.to_upper())
	return "\n".join(lines)


## As near as they can to whomever they are fighting.
func options(cast: Cast, wizards: Array[Unit]) -> Array[Cast]:
	var found: Array[Cast] = []
	for place in _well(cast).places_near(cast.unit.global_position, cast.data["range"]) if not wizards.is_empty() else ([] as Array[Vector3]):
		var gaps := wizards.map(func(wizard: Unit) -> float: return wizard.global_position.distance_to(place))
		found.append(cast.at(place).valued(WORTH - WORTH_PER_METRE * gaps.min()))
	return found


static func _well(cast: Cast) -> Wellspring:
	return Wellspring.new(cast.battle, Beings.CLASSES[cast.unit.class_id]["spirit"])


## The nearest free place where it could stand, or INF. With `known`, it goes by those
## whom the player can see, so as not to give away the rest.
func _place(cast: Cast, known := false) -> Vector3:
	var nav := cast.battle.nav
	var start := nav.nearest_node(nav.ground_below(cast.point))
	if start < 0:
		return Vector3.INF
	var here := nav.position_of(start)
	var others := cast.battle.positions_except(null, known)
	var reach := nav.flood(here, ASIDE, [] as Array[Vector3])
	var taken := nav.blocked_by(others)
	var best := Vector3.INF
	for node: int in reach.cost:
		var p := nav.position_of(node)
		if p.distance_to(here) < best.distance_to(here) and not taken.has(node) and not reach.blocked.has(node):
			best = p
	return best if best == Vector3.INF else nav.ground_below(best)

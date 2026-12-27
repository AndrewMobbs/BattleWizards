class_name GroundSpell
extends Spell
## A spell aimed at a place, whoever is there.


func problem(cast: Cast) -> String:
	if cast.strength() <= 0.0:
		return OUT_OF_RANGE
	var refused := unfit(cast)
	return refused if refused or cast.unit.team != Unit.Team.WIZARDS else _only_bystanders(cast.faded())


## Everyone that it is sure to hurt, for those that are meant to hurt people.
func meant_for(_cast: Cast) -> Array[Unit]:
	return []


## A wizard won't turn a spell on villagers when there is no enemy among them.
func _only_bystanders(cast: Cast) -> String:
	var known := cast.battle.commons.known_among(meant_for(cast))
	if known.is_empty() or meant_for(cast).any(func(unit: Unit) -> bool: return unit.team == Unit.Team.FOE and unit.spotted):
		return ""
	return "There is no enemy there, only bystanders: " + Commons.names(known)


## What harm to somebody is worth to whoever casts this, in health.
static func gain_from(cast: Cast, unit: Unit, harm: float) -> float:
	if unit.team == cast.unit.team:
		return -harm * Rules.OWN_SIDE
	if unit.team == Unit.Team.COMMONS:
		return -harm * Rules.CARE.get(Battle.mission.enemy if Battle.mission else Faction.FOE, 0.0)
	return harm


## What is wrong with the place, or empty if nothing is.
func unfit(_cast: Cast) -> String:
	return ""


## Where it really lands.
func landing(cast: Cast) -> Vector3:
	return cast.point


func colour() -> Color:
	return Overlays.HARM_COLOUR


## How high the space it fills is, when it is this wide.
func height(radius: float) -> float:
	return radius


func show(cast: Cast, refused: bool) -> void:
	var radius: float = cast.faded().data["radius"]
	cast.battle.overlays.show_area(landing(cast), Vector3(radius, height(radius), radius), Overlays.REFUSED_COLOUR if refused else colour())


## Ways to throw it over a group of wizards, worth so much for each of them. It
## isn't thrown over the caster's own side, or anywhere there is fog already.
func over_crowds(cast: Cast, wizards: Array[Unit], each: float) -> Array[Cast]:
	var found: Array[Cast] = []
	var radius: float = cast.data["radius"]
	for wizard in wizards:
		var here := wizard.global_position
		if cast.battle.lingering.in_fog(here):
			continue
		var is_caught := func(other: Unit, within: float) -> bool: return other.global_position.distance_to(here) < within
		var caught := wizards.filter(is_caught.bind(radius - 0.5)).size()
		var own := cast.battle.living(cast.unit.team).filter(is_caught.bind(radius)).size()
		found.append(cast.at(here).valued(caught * each - own * 20.0))
	return found

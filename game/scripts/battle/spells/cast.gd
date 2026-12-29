class_name Cast
extends RefCounted
## One use of an ability: who by, what, and at whom or where.

var battle: Battle
var unit: Unit
var id := ""
## The ability as this person has it. See Abilities.ALL.
var data: Dictionary
## The kind of ability, which knows what it does.
var spell: Spell
var point := Vector3.INF
var target: Unit
## The far end of anything that is laid along a line, or INF.
var line_end := Vector3.INF
## How much good it would do, when an enemy is choosing, in health.
var worth := 0.0


func _init(in_battle: Battle, by: Unit, what: String, place := Vector3.INF, whom: Unit = null, to := Vector3.INF) -> void:
	battle = in_battle
	unit = by
	id = what
	data = by.ability(what)
	spell = Spells.of(data["kind"])
	point = place
	target = whom
	line_end = to


## The same ability somewhere else, or on somebody else.
func at(place: Vector3, whom: Unit = null, to := Vector3.INF) -> Cast:
	return Cast.new(battle, unit, id, place, whom, to)


func valued(at_health: float) -> Cast:
	worth = at_health
	return self


## The same cast as weak as the distance makes it.
func faded() -> Cast:
	var weaker := at(point, target, line_end)
	weaker.data = Abilities.faded(data, spell.gap(self))
	return weaker


## What is left of its strength at that distance, from 0 to 1.
func strength() -> float:
	return Abilities.strength(data, spell.gap(self))


## Whether it is aimed at somebody, and not at a place or at nothing.
func is_at_person() -> bool:
	return Abilities.is_at(data, Abilities.At.ENEMY) or Abilities.is_at(data, Abilities.At.FRIEND)


## Whether it is aimed at an enemy.
func is_attack() -> bool:
	return target != null and Abilities.is_at(data, Abilities.At.ENEMY)


## Where the target stands, or the place it is aimed at.
func where() -> Vector3:
	if Abilities.is_at(data, Abilities.At.SELF):
		return unit.global_position
	return target.global_position if target and is_at_person() else point


## Why it isn't allowed, or empty if it is.
func problem() -> String:
	var reason := unit.why_not(id)
	return reason.capitalize() if reason else spell.problem(self)

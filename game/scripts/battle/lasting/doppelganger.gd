class_name Doppelganger
extends LastingSpell
## A likeness of a Warlock that walks where the player sends it, and sees for the
## squad. The enemy take it for the Warlock. Nothing can hurt it, but it is gone
## as soon as a blow lands on it, or when the Warlock falls or leaves.

const PALE := Color(0.7, 0.85, 1.0)

var unit := Unit.new()
var _at: Vector3


func _init(in_battle: Battle, caster: Unit, at: Vector3, data: Dictionary) -> void:
	super(in_battle)
	turns = data["turns"]
	view = unit
	_at = at
	unit.setup(caster.class_id, caster.team, caster.look, caster.wizard)
	unit.double_of = caster
	unit.title = "%s's double" % caster.title
	unit.abilities = []
	unit.place = caster.place
	unit.hp = caster.hp
	unit.lowest_hp = caster.lowest_hp
	unit.energy = caster.energy
	unit.nerve.fearless = true
	unit.embody(battle.units.find(caster))


func arrive() -> void:
	battle.units.append(unit)
	unit.global_position = _at
	unit.face(_at + unit.double_of.facing())
	unit.figure.turn_to_mist()
	battle.fx.burst(unit.global_position + Vector3.UP, PALE, 30, 1.8, 0.15, 0.9)


## It stays in the scene, out of sight, since others may still be thinking of it.
func vanish() -> void:
	battle.fx.burst(unit.global_position + Vector3.UP, PALE, 40, 2.5, 0.18, 1.0)
	unit.leave()
	unit.process_mode = Node.PROCESS_MODE_DISABLED
	# A new list, because somebody may be going through the old one.
	battle.units = battle.units.filter(func(other: Unit) -> bool: return other != unit)
	if battle.selected == unit:
		battle.selected = unit.double_of if unit.double_of.alive else null


## The one that is somebody's double, or that somebody has, or null.
static func of(in_battle: Battle, who: Unit) -> Doppelganger:
	for double: Doppelganger in in_battle.lingering.of(Doppelganger):
		if who in [double.unit, double.unit.double_of]:
			return double
	return null


## Ends it, if there is one.
static func dispel(in_battle: Battle, who: Unit) -> void:
	var double := of(in_battle, who)
	if double:
		in_battle.lingering.remove(double)

class_name Semblance
extends LastingSpell
## The shape of somebody or something that a wizard sends out for a few turns. The
## player walks it about, and the squad sees what it sees. Nothing can hurt it, but it
## is gone as soon as a blow lands on it, or when its wizard falls or leaves. What
## shape it has is for whatever extends this to say.

const PALE := Color(0.7, 0.85, 1.0)

var unit := Unit.new()
var _at: Vector3


func _init(in_battle: Battle, sender: Unit, at: Vector3, data: Dictionary) -> void:
	super(in_battle)
	turns = data["turns"]
	view = unit
	_at = at
	take_shape(sender, data)
	unit.sent_by = sender
	unit.place = sender.place
	unit.max_mp = sender.max_mp
	unit.mp = unit.max_mp
	unit.max_energy = sender.max_energy
	unit.energy = sender.energy
	unit.nerve.fearless = true
	unit.embody(battle.units.find(sender))


## They are all looked up together, since a wizard has only one of any kind.
func kind() -> Script:
	return Semblance


## Sets up the unit as whatever it is.
func take_shape(_sender: Unit, _data: Dictionary) -> void:
	pass


## What it is, for the player who points at it.
func about() -> String:
	return ""


func arrive() -> void:
	battle.units.append(unit)
	unit.global_position = _at
	unit.face(_at + unit.sent_by.facing())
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
		battle.selected = unit.sent_by if unit.sent_by.alive else null


## The one that this is, or that somebody has sent out, or null.
static func of(in_battle: Battle, who: Unit) -> Semblance:
	for shape: Semblance in in_battle.lingering.of(Semblance):
		if who in [shape.unit, shape.unit.sent_by]:
			return shape
	return null


## Ends it, if there is one.
static func dispel(in_battle: Battle, who: Unit) -> void:
	var shape := of(in_battle, who)
	if shape:
		in_battle.lingering.remove(shape)

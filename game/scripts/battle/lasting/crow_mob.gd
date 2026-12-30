class_name CrowMob
extends LastingSpell
## Crows around one person.

var target: Unit
var damage := 0
var fright := 0.0


func _init(in_battle: Battle, from: Vector3, around: Unit, data: Dictionary) -> void:
	super(in_battle)
	target = around
	damage = data["damage"]
	fright = data["fright"]
	turns = data["turns"]
	view = Flock.new(from, target)
	target.mobbed = true


func meet(_other: LastingSpell) -> void:
	leave_if_they_must()


## They go when their target is in fog or fire, or gone.
func leave_if_they_must() -> void:
	if not target.alive or battle.lingering.keeps_crows_off(target.global_position):
		battle.lingering.remove(self)


## What they do at the start of their target's turn.
func peck() -> void:
	if target.spotted:
		battle.hud.say("The crows tear at %s" % target.title)
		battle.fx.burst(target.eye(), Crow.PLUMAGE, 10, 1.5, 0.1, 0.9)
	battle.harm.hurt(target, damage)
	if target.alive:
		battle.morale.frighten(target, fright, false, true)


func show_on_floor() -> void:
	view.visible = target.is_known() and battle.cutaway.in_view(target.global_position)


func vanish() -> void:
	target.mobbed = false
	(view as Flock).scatter()

class_name FirstUse
extends RefCounted
## Shows everything that a battle may need to draw once, behind a loading screen.
## The graphics driver prepares each on first use, which would otherwise freeze the
## first fireball.


static func prepare(battle: Battle) -> void:
	var at := battle.units[0].global_position
	battle.hud.set_loading(true)
	battle.rig.look_at_point(at)
	await battle.get_tree().process_frame
	var rehearsal := Effects.new()
	battle.add_child(rehearsal)
	battle.fx.kept_ready = rehearsal.rehearse(at + Vector3.UP)
	_show_doubles(battle, rehearsal, at)
	await battle.get_tree().create_timer(0.3).timeout
	rehearsal.queue_free()
	battle.hud.set_loading(false)


## Shows the double of everyone who could make one, with whatever they carry.
static func _show_doubles(battle: Battle, under: Node3D, at: Vector3) -> void:
	for who in battle.units:
		if who.abilities.any(func(id: String) -> bool: return who.ability(id)["kind"] == "double"):
			var figure := Likeness.of(who, 0)
			figure.reparent(under)
			figure.turn_to_mist()
			figure.global_position = at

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
	_show_semblances(battle, rehearsal, at)
	_show_spirits(battle, rehearsal, at)
	_show_wisp(battle, rehearsal, at)
	await battle.get_tree().create_timer(0.3).timeout
	rehearsal.queue_free()
	battle.hud.set_loading(false)


## Shows the double and the fylgja of everyone who could send one out, with whatever
## they carry.
static func _show_semblances(battle: Battle, under: Node3D, at: Vector3) -> void:
	for who in battle.units:
		for id: String in who.abilities:
			var kind: String = who.ability(id)["kind"]
			if kind not in ["double", "fylgja"]:
				continue
			var shown := who
			if kind == "fylgja":
				shown = Unit.new()
				shown.setup(Fylgja.beast_of(who), who.team)
				under.add_child(shown)
			var figure := Likeness.of(shown, 0)
			figure.reparent(under)
			figure.turn_to_mist()
			figure.global_position = at


## The same for the spirits that anyone here could raise.
static func _show_spirits(battle: Battle, under: Node3D, at: Vector3) -> void:
	for who in battle.units:
		if who.abilities.any(func(id: String) -> bool: return who.ability(id)["kind"] == "raise"):
			var spirit := Unit.new()
			spirit.setup(Beings.CLASSES[who.class_id]["spirit"], who.team)
			under.add_child(spirit)
			spirit.figure = Likeness.of(spirit, 0)
			spirit.global_position = at


## And for the light that a Magus could call up.
static func _show_wisp(battle: Battle, under: Node3D, at: Vector3) -> void:
	if battle.units.any(func(who: Unit) -> bool: return "will_o_the_wisp" in who.abilities):
		var wisp := Wisp.new()
		under.add_child(wisp)
		wisp.global_position = at

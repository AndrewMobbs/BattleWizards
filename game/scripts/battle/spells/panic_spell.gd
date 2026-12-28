class_name PanicSpell
extends GroundSpell
## Bursts where it lands, as a fireball does, and terrifies every animal near.
## People and other creatures feel nothing.


func colour() -> Color:
	return Overlays.CALM_COLOUR


## The first thing that it meets on the way.
func landing(cast: Cast) -> Vector3:
	return cast.battle.aim.impact_point(cast.unit.eye(), cast.point)


func happen(cast: Cast) -> void:
	var battle := cast.battle
	var data := cast.data
	var astray: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, battle.rng.randf() * TAU) * battle.rng.randf() * data.get("scatter", 0.0)
	var at := battle.aim.impact_point(cast.unit.eye(), cast.point + astray)
	await battle.fx.projectile(cast.unit.eye(), at, Color(0.55, 0.9, 0.3), 0.3, 18.0)
	battle.fx.panic(at, data["radius"])
	battle.map.startle(at, data["radius"] * 4.0)
	battle.watch.noise(at, Senses.FIGHT_NOISE, at)
	var caught := victims(battle, at, data)
	# Nobody is told about those they can't see.
	var seen := 0
	for unit in caught:
		battle.watch.alarm(unit, at)
		if unit.spotted:
			seen += 1
			battle.fx.floating_text(unit.eye(), "-%d nerve" % roundi(caught[unit]), Color("c9a2ff"))
		var was_broken := unit.nerve.broken
		battle.morale.frighten(unit, caught[unit], true)
		if unit.nerve.broken and not was_broken:
			cast.unit.deeds += Growth.DEED_ROUT
	battle.hud.say("%s panics %s" % [cast.unit.title, Words.count(seen, "animal")] if seen else "No animal is seen to panic")
	await battle.get_tree().create_timer(0.8).timeout


func describe(cast: Cast) -> String:
	var lines := PackedStringArray()
	var caught := victims(cast.battle, landing(cast), cast.data)
	for unit in caught:
		if unit.spotted:
			var breaks := unit.nerve.left - caught[unit] <= Nerve.BREAKING_POINT
			lines.append("%s: takes %d of their %d nerve%s" % [unit.title, roundi(caught[unit]), roundi(unit.nerve.left), ", enough to break them" if breaks else ""])
	if cast.data.get("scatter", 0.0) > 0.3:
		lines.append("May land up to %.1f m away" % cast.data["scatter"])
	return "\n".join(lines) if lines.size() else "Panics only animals, and none can be seen there"


## Every animal that it would reach, and how much nerve each would lose.
static func victims(battle: Battle, at: Vector3, data: Dictionary) -> Dictionary[Unit, float]:
	var caught: Dictionary[Unit, float] = {}
	for unit in battle.units:
		if unit.alive and unit.animal:
			var distance := at.distance_to(unit.global_position + Vector3.UP * 0.9)
			if distance < data["radius"] + 0.5:
				var fright := Abilities.blast_fright(data["fright"], maxf(0.0, distance - 0.5), data["radius"], battle.aim.exposure_of(at, unit, true))
				if fright > 0.0:
					caught[unit] = minf(unit.nerve.left, battle.morale.felt(unit, fright))
	return caught

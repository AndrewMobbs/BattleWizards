class_name BreakSpell
extends GroundSpell
## Cracks open whatever stone or house wall is there. The splinters hurt anyone next to it,
## and cover is no help, because the cover is what flies apart.

const DUST := Color("8d8678")


func unfit(cast: Cast) -> String:
	return "There is no stone, wall or door to break here" if cast.battle.map.crackable_near(cast.point, cast.data["radius"]).is_empty() else ""


func happen(cast: Cast) -> void:
	var battle := cast.battle
	var at := cast.point
	var radius: float = cast.data["radius"]
	battle.fx.burst(at, DUST, 24, 3.0, 0.2, 0.7)
	await battle.get_tree().create_timer(0.25).timeout
	battle.fx.burst(at, DUST, 50, 5.0, 0.35, 1.0)
	battle.watch.noise(at, Senses.BLAST_NOISE, at)
	battle.map.startle(at, radius * 4.0)
	for victim in _near_splinters(cast):
		battle.harm.strike(cast.unit, victim, cast.data["damage"])
	var destroyed := battle.map.blast(at, radius, cast.data["structure_damage"], true)
	var standing := battle.map.crackable_near(at, radius)
	if not standing.is_empty():
		battle.fx.rubble.chips(standing[0], at, cast.unit.global_position)
	battle.hud.say("It cracks" if destroyed.is_empty() else "It breaks apart")
	await battle.harm.bring_down(destroyed, at, radius)
	await battle.get_tree().create_timer(0.4).timeout


func describe(cast: Cast) -> String:
	var most := 0
	for piece in cast.battle.map.crackable_near(cast.point, cast.data["radius"]):
		most = maxi(most, ceili(float(piece.hp) / cast.data["structure_damage"]))
	var lines := PackedStringArray(["Breaks through now" if most <= 1 else "Breaks through in %d casts" % most])
	for unit in _near_splinters(cast):
		if unit.spotted and unit.team != Unit.Team.COMMONS:
			lines.append(toll(unit, cast.data["damage"]))
	var crushed := cast.battle.harm.beneath(falling(cast))
	for unit in crushed:
		if unit.spotted and unit.team != Unit.Team.COMMONS:
			lines.append(toll(unit, crushed[unit], " from what falls"))
	return "\n".join(lines)


func bystanders(cast: Cast) -> Array[Unit]:
	return villagers_among(_near_splinters(cast) + cast.battle.harm.beneath(falling(cast)).keys())


func falling(cast: Cast) -> Array[Piece]:
	return cast.battle.map.would_fall(cast.point, cast.data["radius"], cast.data["structure_damage"], true)


func _near_splinters(cast: Cast) -> Array[Unit]:
	return cast.battle.units.filter(func(unit: Unit) -> bool: return unit.alive and cast.point.distance_to(unit.global_position + Vector3.UP * 0.9) < cast.data["radius"] + 0.5)

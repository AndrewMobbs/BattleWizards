class_name StormSpell
extends GroundSpell
## Raises a storm over a place, which strikes everyone in it for a few turns.
## Whether there is any sea near enough to raise it from is up to Unit.why_not.


func height(_radius: float) -> float:
	return 3.0


func happen(cast: Cast) -> void:
	var battle := cast.battle
	battle.lingering.raise_storm(cast.point, cast.data, cast.unit.team)
	battle.watch.noise(cast.point, Rules.BLAST_NOISE, cast.point)
	battle.map.startle(cast.point, cast.data["radius"] * 4.0)
	battle.hud.say("A storm comes in from the sea")
	await battle.get_tree().create_timer(0.7).timeout
	for unit in _caught(cast):
		battle.lingering.suffer(unit)
	await battle.get_tree().create_timer(0.8).timeout


func show(cast: Cast, refused: bool) -> void:
	super(cast, refused)
	if not refused:
		cast.battle.overlays.show_dousing(cast.point, cast.data["radius"], true)


func describe(cast: Cast) -> String:
	var lines := PackedStringArray(["Strikes everyone in it for %d, now and in each of %d turns" % [cast.data["damage"], cast.data["turns"]]])
	for unit in _caught(cast):
		if unit.spotted and unit.team != Unit.Team.COMMONS:
			lines.append(toll(unit, cast.data["damage"], " now"))
	if cast.battle.fires.within_ring(cast.point, cast.data["radius"]):
		lines.append("Puts out the fire under it")
	return "\n".join(lines)


func meant_for(cast: Cast) -> Array[Unit]:
	return _caught(cast)


func bystanders(cast: Cast) -> Array[Unit]:
	return villagers_among(_caught(cast))


## Nobody can be out of it before their next turn begins, so it strikes twice.
func options(cast: Cast, wizards: Array[Unit]) -> Array[Cast]:
	var found: Array[Cast] = []
	for wizard in wizards:
		var aimed := cast.at(wizard.global_position)
		var harm := 0.0
		for unit in _caught(aimed):
			harm += gain_from(cast, unit, minf(cast.data["damage"] * 2, unit.hp))
		found.append(aimed.valued(harm))
	return found


## Everyone whom it would strike at once, friend or foe.
func _caught(cast: Cast) -> Array[Unit]:
	return cast.battle.units.filter(func(unit: Unit) -> bool: return unit.alive and LastingSpell.across(unit.global_position, cast.point) < cast.data["radius"])

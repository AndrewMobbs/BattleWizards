class_name FlameSpell
extends GroundSpell
## A wall of flame from one place to another.


func unfit(cast: Cast) -> String:
	if cast.battle.nav.node_at(cast.point) < 0:
		return "Nothing to burn on here"
	if cast.line_end != Vector3.INF and _line(cast).size() < 3:
		return "No room for a fire here"
	return ""


## It has to reach the far end too.
func gap(cast: Cast) -> float:
	var far := super(cast)
	if cast.line_end != Vector3.INF:
		var points := _line(cast)
		if not points.is_empty():
			far = maxf(far, cast.unit.global_position.distance_to(points[points.size() - 1]))
	return far


func happen(cast: Cast) -> void:
	var battle := cast.battle
	var points := _line(cast)
	var middle := points[points.size() / 2]
	battle.lingering.light_flames(points, cast.data, cast.unit.team)
	battle.watch.noise(middle, Senses.FIGHT_NOISE, middle)
	battle.map.startle(middle, Elements.FLAME_LENGTH)
	battle.hud.say("A wall of flame springs up")
	for unit in battle.units:
		if unit.alive:
			battle.lingering.suffer(unit)
	if battle.lingering.heat(points, Elements.FLAME_WIDTH):
		battle.hud.say("The swamp boils away in steam")
	await battle.get_tree().create_timer(0.6).timeout


## Before the first click this shows where the fire would start, and after it
## the whole wall.
func show(cast: Cast, refused: bool) -> void:
	cast.battle.overlays.show_band(_line(cast), Elements.FLAME_WIDTH, Overlays.REFUSED_COLOUR if refused else Color(colour(), 0.6))


func describe(cast: Cast) -> String:
	if cast.line_end == Vector3.INF:
		return "Click where the wall of flame starts"
	var lines := PackedStringArray(["Burns anyone who crosses it for %d, for %d turns" % [cast.data["damage"], cast.data["turns"]]])
	for unit in _burned(cast):
		if unit.spotted and unit.team != Unit.Team.COMMONS:
			lines.append(toll(unit, cast.data["damage"], " now"))
	return "\n".join(lines + on_fire(cast.battle, kindling(cast)))


func kindling(cast: Cast) -> PackedInt32Array:
	return cast.battle.fires.would_catch(_line(cast), Elements.FLAME_WIDTH + Fires.LICKS)


func meant_for(cast: Cast) -> Array[Unit]:
	return _burned(cast)


func bystanders(cast: Cast) -> Array[Unit]:
	return villagers_among(_burned(cast))


## Through someone, towards whoever stands nearest to them.
func options(cast: Cast, wizards: Array[Unit]) -> Array[Cast]:
	var found: Array[Cast] = []
	for wizard in wizards:
		var there := wizard.global_position
		var along := (there - cast.unit.global_position).cross(Vector3.UP).normalized()
		for other in wizards:
			if other != wizard and other.global_position.distance_to(there) < Elements.FLAME_LENGTH - 1.0:
				along = (other.global_position - there).normalized()
				break
		var from := cast.battle.nav.ground_below(there - along)
		var aimed := cast.at(from, null, from + along * Elements.FLAME_LENGTH)
		var harm := 0.0
		for unit in _burned(aimed):
			harm += gain_from(cast, unit, minf(cast.data["damage"], unit.hp))
		if harm > 0.0:
			found.append(aimed.valued(harm + 12.0))
	return found


## Everywhere that it would burn, or just where it starts.
func _line(cast: Cast) -> PackedVector3Array:
	return PackedVector3Array([cast.point]) if cast.line_end == Vector3.INF else cast.battle.lingering.flame_line(cast.point, cast.line_end)


func _burned(cast: Cast) -> Array[Unit]:
	var points := _line(cast)
	return cast.battle.units.filter(func(unit: Unit) -> bool: return unit.alive and WallOfFlame.would_burn(points, unit.global_position))

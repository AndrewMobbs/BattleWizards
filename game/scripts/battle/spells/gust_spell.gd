class_name GustSpell
extends StrikeSpell
## A blast of wind. It throws everyone in its way, and tears a gap in any fog,
## which can be done with nobody to aim at.


func goes_with_moving() -> bool:
	return false


func problem(cast: Cast) -> String:
	return "" if _is_for_fog(cast) else super(cast)


## Blown through fog, it goes as far as it can.
func gap(cast: Cast) -> float:
	return super(cast) if cast.target else 0.0


## The wind takes everyone in its way, the furthest first.
func happen(cast: Cast) -> void:
	if cast.target == null:
		await _blow_through_fog(cast)
		return
	for other in in_the_way(cast) + bystanders(cast):
		var also := cast.at(other.global_position, other)
		also.data = cast.data
		await strike(also)
	await super(cast)


func let_go(cast: Cast) -> void:
	cast.battle.lingering.blow(_path(cast))


func landed(cast: Cast) -> void:
	super(cast)
	if cast.target.alive and not cast.target.heavy:
		await cast.battle.harm.push(cast.target, cast.unit.global_position, cast.data["distance"], cast.data.get("dash", 0.0))


func show(cast: Cast, _refused: bool) -> void:
	if _is_for_fog(cast):
		cast.battle.overlays.show_band(cast.battle.map.along_ground(_path(cast)), Rules.GUST_WIDTH, Overlays.CALM_COLOUR)


func describe(cast: Cast) -> String:
	if cast.target == null:
		return "Blow a gap through the fog"
	var text := super(cast) + "\nThrows them %d m, or against whatever is in the way" % roundi(cast.data["distance"])
	for other in in_the_way(cast):
		text += "\n%s: %d%% to hit" % [other.title, chance(cast.at(other.global_position, other))]
	return text


func options(cast: Cast, wizards: Array[Unit]) -> Array[Cast]:
	var found: Array[Cast] = []
	var from := cast.unit.global_position
	for wizard in wizards:
		var there := wizard.global_position
		var close := there.distance_to(from) < 2.5
		var high := cast.battle.nav.ground_below(there + (there - from).normalized() * 2.0).y < there.y - 1.5
		if close or high:
			found.append(cast.at(there, wizard).valued((75.0 if high else 55.0) * cast.battle.aim.chance(cast.unit, cast.id, wizard)))
	return found


## The wind goes where it is sent, but takes everyone who is there.
func can_stray(_cast: Cast) -> bool:
	return false


func bystanders(cast: Cast) -> Array[Unit]:
	return [] if cast.target == null else _swept(cast, cast.battle.living(Unit.Team.COMMONS))


## Other enemies that it would catch on the way, the furthest first.
func in_the_way(cast: Cast) -> Array[Unit]:
	return _swept(cast, cast.battle.enemies_of(cast.unit).filter(func(other: Unit) -> bool: return other.spotted or cast.unit.team == Unit.Team.FOE))


func _swept(cast: Cast, people: Array[Unit]) -> Array[Unit]:
	var battle := cast.battle
	var unit := cast.unit
	var path := _path(cast)
	var caught := people.filter(func(other: Unit) -> bool:
		var there := other.global_position
		var nearest := Geometry3D.get_closest_point_to_segment(there, path[0], path[1])
		return other != cast.target and absf(there.y - path[0].y) < 2.0 \
				and Vector2(there.x - nearest.x, there.z - nearest.z).length() < Rules.GUST_WIDTH and battle.aim.exposure_of(unit.eye(), other) > 0.0)
	caught.sort_custom(func(a: Unit, b: Unit) -> bool: return a.global_position.distance_to(path[0]) > b.global_position.distance_to(path[0]))
	return caught


func _path(cast: Cast) -> PackedVector3Array:
	return cast.battle.lingering.gust_path(cast.unit.global_position, cast.where())


func _is_for_fog(cast: Cast) -> bool:
	return cast.target == null and cast.battle.lingering.is_fog_across(_path(cast))


func _blow_through_fog(cast: Cast) -> void:
	var path := _path(cast)
	cast.battle.lingering.blow(path)
	cast.battle.hud.say("The wind tears a gap in the fog")
	await cast.battle.fx.bolts.loose("wind", cast.unit.eye(), path[1] + Vector3.UP * Unit.EYE, cast.unit.global_position, true)

class_name GustSpell
extends StrikeSpell
## A blast of wind. It throws everyone in its way, tears a gap in any fog and
## fans any wall of flame, which can both be done with nobody to aim at.


func goes_with_moving() -> bool:
	return false


func problem(cast: Cast) -> String:
	if cast.target:
		return super(cast)
	if not _fanned(cast).is_empty():
		return _only_bystanders(cast) if cast.unit.team == Unit.Team.WIZARDS else ""
	return "" if _is_for_fog(cast) else super(cast)


## Blown through fog or fire, it goes as far as it can.
func gap(cast: Cast) -> float:
	return super(cast) if cast.target else 0.0


## The wind takes everyone in its way, the furthest first. Fire follows it, so
## whoever was thrown clear isn't burned.
func happen(cast: Cast) -> void:
	var path := _path(cast)
	if cast.target == null:
		await _blow_over_ground(cast)
		await _fan(cast, path)
		return
	for other in in_the_way(cast) + _villagers_in_the_way(cast):
		var also := cast.at(other.global_position, other)
		also.data = cast.data
		await strike(also)
	if cast.target.alive:
		await strike(cast)
	await _fan(cast, path)
	await cast.battle.attack_shown()


func let_go(cast: Cast) -> void:
	cast.battle.lingering.blow(_path(cast))


func landed(cast: Cast) -> void:
	super(cast)
	if cast.target.alive and not cast.target.heavy:
		await cast.battle.harm.push(cast.target, cast.unit.global_position, cast.data["distance"], cast.data.get("dash", 0.0))


func show(cast: Cast, _refused: bool) -> void:
	var tongues: Array[PackedVector3Array] = []
	for lines: Array[PackedVector3Array] in _fanned(cast).values():
		tongues.append_array(lines)
	if not tongues.is_empty():
		cast.battle.overlays.show_bands(tongues, Elements.FLAME_WIDTH, Overlays.HARM_COLOUR)
	elif _is_for_fog(cast) or (cast.target == null and not _fanned(cast).is_empty()):
		cast.battle.overlays.show_band(cast.battle.map.along_ground(_path(cast)), Elements.GUST_WIDTH, Overlays.CALM_COLOUR)


func describe(cast: Cast) -> String:
	if cast.target == null:
		var does := PackedStringArray()
		if _is_for_fog(cast):
			does.append("Blow a gap through the fog" if cast.battle.lingering.of(FogBank).any(func(fog: FogBank) -> bool: return fog is not SmokeBank and fog.is_across(_path(cast))) else "Blow a gap through the smoke")
		return "\n".join(does + _on_fire(cast))
	var text := super(cast) + "\nThrows them %d m, or against whatever is in the way" % roundi(cast.data["distance"])
	for other in in_the_way(cast):
		text += "\n%s: %d%% to hit" % [other.title, chance(cast.at(other.global_position, other))]
	return "\n".join(PackedStringArray([text]) + _on_fire(cast))


## What it would do to any fire, for the player.
func _on_fire(cast: Cast) -> PackedStringArray:
	var lines := PackedStringArray()
	var fanned := _fanned(cast)
	if fanned.is_empty():
		return lines
	for flame in fanned:
		if flame.when_fanned() not in lines:
			lines.append(flame.when_fanned())
	var caught := _caught(cast)
	for unit in caught:
		if unit.spotted and unit.team != Unit.Team.COMMONS:
			lines.append(toll(unit, caught[unit], " from the fire"))
	return lines


func options(cast: Cast, wizards: Array[Unit]) -> Array[Cast]:
	var found: Array[Cast] = []
	var from := cast.unit.global_position
	for wizard in wizards:
		var there := wizard.global_position
		var close := there.distance_to(from) < 2.5
		var high := cast.battle.nav.ground_below(there + (there - from).normalized() * 2.0).y < there.y - 1.5
		if close or high:
			var aimed := cast.at(there, wizard)
			found.append(aimed.valued((75.0 if high else 55.0) * cast.battle.aim.chance(cast.unit, cast.id, wizard) + _burning_gain(aimed)))
		var over := cast.at(there)
		var gained := _burning_gain(over)
		if gained > 0.0:
			found.append(over.valued(gained))
	return found


## What the fire that it spreads is worth to an enemy, in health.
func _burning_gain(cast: Cast) -> float:
	var sum := 0.0
	var caught := _caught(cast)
	for unit in caught:
		sum += gain_from(cast, unit, minf(caught[unit], unit.hp))
	return sum


## The wind goes where it is sent, but takes everyone who is there.
func can_stray(_cast: Cast) -> bool:
	return false


func bystanders(cast: Cast) -> Array[Unit]:
	var people := _villagers_in_the_way(cast)
	people.append_array(villagers_among(meant_for(cast)))
	return people


## Villagers whom it would throw.
func _villagers_in_the_way(cast: Cast) -> Array[Unit]:
	if cast.target == null:
		return []
	return _swept(cast, cast.battle.living(Unit.Team.COMMONS))


func meant_for(cast: Cast) -> Array[Unit]:
	var people: Array[Unit] = []
	people.assign(_caught(cast).keys())
	return people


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
				and Vector2(there.x - nearest.x, there.z - nearest.z).length() < Elements.GUST_WIDTH and battle.aim.exposure_of(unit.eye(), other) > 0.0)
	caught.sort_custom(func(a: Unit, b: Unit) -> bool: return a.global_position.distance_to(path[0]) > b.global_position.distance_to(path[0]))
	return caught


func _path(cast: Cast) -> PackedVector3Array:
	return cast.battle.lingering.gust_path(cast.unit.global_position, cast.where())


func _is_for_fog(cast: Cast) -> bool:
	return cast.target == null and cast.battle.lingering.is_fog_across(_path(cast))


func _blow_over_ground(cast: Cast) -> void:
	var path := _path(cast)
	if _is_for_fog(cast):
		cast.battle.lingering.blow(path)
		cast.battle.hud.say("The wind tears a gap in it")
	await cast.battle.fx.bolts.loose("wind", cast.unit.eye(), path[1] + Vector3.UP * Senses.EYE, cast.unit.global_position, true)


## Every fire that it reaches, with the tongues that it would blow out of it.
func _fanned(cast: Cast) -> Dictionary[Peril, Array]:
	return cast.battle.lingering.fanned(_path(cast), cast.unit.eye())


## Everyone whom the fire would spread to, and how much it would burn them. The
## wind throws some people clear of it first.
func _caught(cast: Cast) -> Dictionary[Unit, int]:
	var caught: Dictionary[Unit, int] = {}
	var fanned := _fanned(cast)
	if fanned.is_empty():
		return caught
	var thrown: Array[Unit] = []
	if cast.target:
		thrown = in_the_way(cast) + _villagers_in_the_way(cast)
		thrown.append(cast.target)
	for flame in fanned:
		for unit in cast.battle.units:
			var there := unit.global_position
			if unit.alive and unit not in thrown and not flame.covers(there) \
					and fanned[flame].any(func(line: PackedVector3Array) -> bool: return WallOfFlame.would_burn(line, there)):
				caught[unit] = caught.get(unit, 0) + flame.damage
	return caught


## Spreads every fire on its path, which burns whoever it newly reaches.
func _fan(cast: Cast, path: PackedVector3Array) -> void:
	var battle := cast.battle
	var fanned := battle.lingering.fanned(path, cast.unit.eye())
	if fanned.is_empty():
		return
	# Whoever is in a fire already has been burned by it.
	var already := {}
	for unit in battle.units:
		already[unit] = battle.lingering.perils_at(unit.global_position)
	var spread := PackedVector3Array()
	for flame in fanned:
		flame.fan(fanned[flame], cast.unit.team, path, cast.unit.eye())
		for line: PackedVector3Array in fanned[flame]:
			spread.append_array(line)
	battle.hud.say("The wind fans the flames")
	if spread.is_empty():
		return
	var middle := spread[spread.size() / 2]
	battle.watch.noise(middle, Senses.FIGHT_NOISE, middle)
	battle.map.startle(middle, Elements.FLAME_LENGTH)
	for unit in battle.units:
		if unit.alive:
			battle.lingering.suffer(unit, already[unit])
	if battle.lingering.heat(spread, Elements.FLAME_WIDTH):
		battle.hud.say("The swamp boils away in steam")
	await battle.get_tree().create_timer(0.6).timeout

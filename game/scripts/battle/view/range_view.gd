class_name RangeView
extends RefCounted
## Draws how far an ability reaches from where someone stands.

const COLOUR := Color(1.0, 0.72, 0.25)


## A line on the ground where the chosen ability starts to weaken, a glow that
## fades with it beyond.
static func draw(map: BattleMap, unit: Unit, data: Dictionary) -> ArrayMesh:
	const STEPS := 96
	# The line, then the glow beyond it, as strong as the ability is there.
	var reaches: Array[float] = [data["range"] - minf(0.12, data["range"] * 0.05), data["range"]]
	if not Abilities.is_close(data):
		for share: float in [0.15, 0.3, 0.5, 0.7, 1.0]:
			reaches.append(lerpf(data["range"], Abilities.furthest(data), share))
	var rows: Array[PackedVector3Array] = []
	var level_with := _level_with(map, unit, reaches[-1])
	for reach in reaches:
		var row := PackedVector3Array()
		for i in STEPS + 1:
			var out := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / STEPS)
			row.append(_edge(map, unit, out, reach, level_with))
		rows.append(row)
	var vertices := PackedVector3Array()
	var colours := PackedColorArray()
	for band in rows.size() - 1:
		var outer := rows[band + 1]
		var inner := rows[band]
		var strong := Color(COLOUR, 0.95 if band == 0 else 0.3 * Abilities.strength(data, reaches[band + 1]))
		var weak := Color(COLOUR, 0.95 if band == 0 else 0.3 * Abilities.strength(data, reaches[band]))
		for i in STEPS:
			if not (_joins(inner[i], inner[i + 1]) and _joins(outer[i], outer[i + 1]) and _joins(inner[i], outer[i]) and _joins(inner[i + 1], outer[i + 1])):
				continue
			vertices.append_array([outer[i], outer[i + 1], inner[i + 1], outer[i], inner[i + 1], inner[i]])
			colours.append_array([strong, strong, weak, strong, weak, weak])
	return Ribbon.mesh(vertices, colours)


## Whether a line on the ground can be drawn from one point to another, and
## doesn't hang over the edge of a wall or a cliff.
static func _joins(a: Vector3, b: Vector3) -> bool:
	return a != Vector3.INF and b != Vector3.INF and absf(a.y - b.y) < 0.5 + 1.2 * Vector2(a.x - b.x, a.z - b.z).length()


## Where something that reaches this far comes down on the ground, or INF if the
## ground falls away there out of its reach. Range is a straight line, so it goes
## less far up or down a slope.
static func _edge(map: BattleMap, unit: Unit, out: Vector3, reach: float, level_with: Array[Building]) -> Vector3:
	var edge := reach
	for i in 6:
		var p := unit.global_position + out * edge
		var climb := _drawing_height(map, unit, p, level_with) - unit.global_position.y
		var nearer := lerpf(edge, sqrt(maxf(0.0, reach * reach - climb * climb)), 0.7)
		var settled := absf(nearer - edge) < 0.02
		edge = nearer
		if settled:
			break
	# Stop at the edge of the map.
	for axis in [0, 2]:
		if absf(out[axis]) > 0.001:
			edge = minf(edge, (map.half_size * signf(out[axis]) - unit.global_position[axis]) / out[axis])
	var p := unit.global_position + out * maxf(0.0, edge)
	p.y = _drawing_height(map, unit, p, level_with)
	return p if p.distance_to(unit.global_position) < reach + 0.4 else Vector3.INF


## The building that a unit is in, or if it stands on the walls of a castle, all
## of them within reach.
static func _level_with(map: BattleMap, unit: Unit, reach: float) -> Array[Building]:
	var home := map.building_at(unit.global_position)
	var found: Array[Building] = []
	if home:
		found.append(home)
		if not home.has_rooms():
			for other in map.buildings:
				if other != home and not other.has_rooms() and other.distance_to(unit.global_position) < reach:
					found.append(other)
	return found


## The floor that the unit stands on, in any of these buildings, or else the
## ground.
static func _drawing_height(map: BattleMap, unit: Unit, p: Vector3, level_with: Array[Building]) -> float:
	var level := Vector3(p.x, unit.global_position.y, p.z)
	for building in level_with:
		if building.level_at(level) != Piece.OUTSIDE:
			return level.y + 0.08
	return map.surface_height(p) + 0.08

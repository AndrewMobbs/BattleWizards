class_name WallOfFlame
extends Peril

## Paths that avoid it keep this far from its middle.
const BERTH := Elements.FLAME_WIDTH + Lingering.BERTH

## Everywhere that it burns.
var points: PackedVector3Array
## The same as lines: the wall that was lit, and tongues that the wind has
## blown out of it.
var lines: Array[PackedVector3Array] = []


func _init(in_battle: Battle, along: PackedVector3Array, data: Dictionary) -> void:
	super(in_battle)
	points = along.duplicate()
	lines = [along]
	damage = data["damage"]
	lasts = data["turns"]
	turns = lasts
	view = Node3D.new()
	view.add_child(battle.fx.fire.flames(points))
	battle.fires.char_line(points)


func covers(p: Vector3) -> bool:
	return would_burn(points, p)


## Whether a fire made of these points would burn someone standing at `p`.
static func would_burn(fire: PackedVector3Array, p: Vector3) -> bool:
	for point in fire:
		if absf(point.y - p.y) < 1.0 and Paths.across(point, p) < Elements.FLAME_WIDTH:
			return true
	return false


func middle() -> Vector3:
	return points[points.size() / 2]


func describe(p: Vector3) -> String:
	return "Wall of flame: burns for %d, %s" % [damage, left()] if covers(p) else ""


## Goes out wherever the other covers it.
func meet(other: LastingSpell) -> void:
	if other.smothers_fire():
		put_out(other.covers)


## Whether any of it is this near.
func is_near(at: Vector3, reach: float) -> bool:
	return Array(points).any(func(point: Vector3) -> bool: return point.distance_to(at) <= reach)


## Puts out every point of it that `is_wet` is true of.
func put_out(is_wet: Callable) -> void:
	var burning := PackedVector3Array()
	var left_alight: Array[PackedVector3Array] = []
	for line in lines:
		var alight := PackedVector3Array()
		for point in line:
			if not is_wet.call(point):
				alight.append(point)
		if not alight.is_empty():
			left_alight.append(alight)
			burning.append_array(alight)
	if burning.size() == points.size():
		return
	if burning.is_empty():
		battle.lingering.remove(self)
		return
	view.queue_free()
	points = burning
	lines = left_alight
	view = Node3D.new()
	for line in lines:
		view.add_child(battle.fx.fire.flames(line))
	battle.lingering.add_child(view)
	change_ground()


## The parts of it that a gust going that way from `eye` would reach. Fog doesn't
## stop the wind, but walls do.
func _in_wind(path: PackedVector3Array, eye: Vector3) -> PackedVector3Array:
	var reached := PackedVector3Array()
	for point in points:
		var nearest := Geometry3D.get_closest_point_to_segment(point, path[0], path[1])
		# It climbs a slope, but not a wall.
		if absf(point.y - path[0].y) < 2.0 + Paths.across(point, path[0]) * 0.25 and Paths.across(point, nearest) < Elements.GUST_WIDTH and battle.aim.exposure(eye, point, true) > 0.0:
			reached.append(point)
	return reached


func is_fanned(path: PackedVector3Array, eye: Vector3) -> bool:
	return not _in_wind(path, eye).is_empty()


## They lie side by side, and each starts from whatever burns furthest downwind.
func tongues(path: PackedVector3Array, eye: Vector3) -> Array[PackedVector3Array]:
	var wind := path[0].direction_to(path[1])
	var side := wind.cross(Vector3.UP)
	var starts := {}
	var furthest := {}
	for point in _in_wind(path, eye):
		var off := (point - path[0]).dot(side) / Elements.TONGUE_GAP
		var row := roundi(off)
		# Of those that are level, the one nearest the middle of its row.
		var far := (point - path[0]).dot(wind) - absf(off - row) * 0.1
		if far > furthest.get(row, -INF):
			furthest[row] = far
			starts[row] = point
	var found: Array[PackedVector3Array] = []
	for start: Vector3 in starts.values():
		var line := battle.lingering.flame_line(start, start + wind * Elements.FLAME_SPREAD)
		if line.size() > 1:
			found.append(line)
	return found


func fan(along: Array[PackedVector3Array], side: Unit.Team, _path: PackedVector3Array, _eye: Vector3) -> void:
	turns = lasts
	by = side
	for line in along:
		lines.append(line)
		points.append_array(line)
		view.add_child(battle.fx.fire.flames(line, true))
		battle.fires.char_line(line)
	change_ground()


func find_nodes(found: Dictionary) -> void:
	var r := ceili(BERTH / NavField.CELL)
	for point in points:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var id := battle.nav.node_at(point + Vector3(dx, 0, dz) * NavField.CELL, 1.0)
				if id >= 0 and Paths.across(battle.nav.position_of(id), point) < BERTH:
					found[id] = true


func deed() -> String:
	return "is burned"


func show_on_floor() -> void:
	view.visible = battle.cutaway.in_view(middle())


func keeps_off_crows() -> String:
	return "fire"

class_name WatchTower
extends RoundTower
## A hollow round tower with a winding stair in it, open to the sky at the top.
## Angles are measured from the foot of the stair, which climbs anticlockwise
## as seen from above, once round for each storey. Its place faces the door.

## The room inside, and the post that the stair winds about.
const ROOM := 1.75
const NEWEL := 0.16
## Straight pieces that make up a circle.
const SIDES := 16
## Where the door is, how wide, and how high.
const DOOR := -PI / 8
const DOOR_HALF := 0.57
const DOOR_HEAD := 2.3
## The floor at the top covers this much of the room, from the head of the
## stair. Any more, and there would be no headroom on the way up.
const LANDING := PI / 2
const RIM := 0.36
const TREAD := 0.22
const PARAPET := 0.95


func _init() -> void:
	super()
	called = "watchtower"
	storeys = 2


## Someone on the stair or at the top is in the tower, and not on its wall.
func level_at(p: Vector3) -> int:
	if distance_to(p) > RIM or p.y < place.origin.y - 0.5:
		return Piece.OUTSIDE
	return clampi(int((p.y - place.origin.y + 0.4) / STOREY), 0, storeys)


## The two gaps in the battlements that look most nearly towards a point, and
## where people stand to keep watch from them.
func lookouts(towards: Vector3) -> Array[Vector3]:
	var way := _inverse * towards
	var gaps := range(1, SIDES, 2).map(func(i: int) -> float: return (i + 0.5) * TAU / SIDES)
	gaps.sort_custom(func(a: float, b: float) -> bool: return absf(angle_difference(a, atan2(way.x, way.z))) < absf(angle_difference(b, atan2(way.x, way.z))))
	var places: Array[Vector3] = []
	for angle: float in gaps.slice(0, 2):
		places.append(place * (_out(angle) * (radius - 0.5) + Vector3.UP * storeys * STOREY))
	return places


func build(map: BattleMap) -> void:
	_map = map
	var below: Piece = null
	for level in storeys + 1:
		var part := _piece(level)
		part.transform = place * Transform3D(Basis(), Vector3.UP * level * STOREY)
		part.support = below
		part.hp = 160 if level < storeys else 60
		if level < storeys:
			if level == 0:
				part.remains = "rubble"
			_wall_blocks(part, level)
			for i in SIDES:
				_add_tilted(part, _tread(i))
			_show(part, "watchtower %d %.2f" % [level, radius], _draw_storey.bind(level))
		else:
			_top_blocks(part)
			_show(part, "watchtower top %.2f" % radius, _draw_top)
		below = part


## The way out from the middle, at an angle.
static func _out(angle: float) -> Vector3:
	return Vector3(sin(angle), 0, cos(angle))


## A block of the wall, or anything else that goes round: its middle is `far`
## from the centre, and it turns its broad side outwards.
static func _around(angle: float, far: float, y: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, angle), _out(angle) * far + Vector3.UP * y)


static func _add_tilted(part: Piece, block: Array) -> void:
	part.add_block(block[0], Vector3.ZERO)
	var shape: CollisionShape3D = part.get_child(part.get_child_count() - 1)
	shape.transform = block[1]
	part.reach = maxf(part.reach, (block[1] as Transform3D).origin.length() + (block[0] as Vector3).length() / 2.0)


func _is_door(angle: float) -> bool:
	return absf(angle_difference(angle, DOOR)) < 0.5 * TAU / SIDES + 0.01


## The size and place of one length of the stair, as a sloping slab.
func _tread(i: int) -> Array:
	var turn := TAU / SIDES
	var middle := (ROOM + NEWEL) / 2.0
	var rise := STOREY / SIDES
	var long := middle * turn
	var lean := Basis(Vector3.UP, (i + 0.5) * turn) * Basis(Vector3.BACK, atan2(rise, long))
	# Long enough at the outside to leave no gap.
	var size := Vector3(2.0 * ROOM * tan(turn / 2) + 0.04, TREAD, ROOM - NEWEL + 0.1)
	return [size, Transform3D(lean, _out((i + 0.5) * turn) * middle + Vector3.UP * ((i + 0.5) * rise) - lean.y * TREAD / 2)]


func _wall_blocks(part: Piece, level: int) -> void:
	var thick := radius - ROOM
	var long := 2.0 * radius * tan(PI / SIDES)
	for i in SIDES:
		var angle := i * TAU / SIDES + PI / SIDES
		if level == 0 and _is_door(angle):
			_add_tilted(part, [Vector3(long, STOREY - DOOR_HEAD, thick), _around(angle, ROOM + thick / 2, (STOREY + DOOR_HEAD) / 2)])
			continue
		_add_tilted(part, [Vector3(long, STOREY, thick), _around(angle, ROOM + thick / 2, STOREY / 2)])
	part.add_drum(NEWEL, STOREY, Vector3.UP * STOREY / 2)


func _top_blocks(part: Piece) -> void:
	var rim := radius + RIM
	for i in SIDES:
		var angle := i * TAU / SIDES + PI / SIDES
		var long := 2.0 * rim * tan(PI / SIDES)
		_add_tilted(part, [Vector3(long, TREAD, rim - ROOM), _around(angle, (rim + ROOM) / 2, -TREAD / 2)])
		if angle < LANDING:
			_add_tilted(part, [Vector3(2.0 * ROOM * tan(PI / SIDES), TREAD, ROOM), _around(angle, ROOM / 2, -TREAD / 2)])
		_add_tilted(part, [Vector3(long, PARAPET, 0.36), _around(angle, rim - 0.18, PARAPET / 2)])
		if i % 2 == 0:
			_add_tilted(part, [Vector3(0.95, 0.9, 0.36), _around(angle, rim - 0.18, PARAPET + 0.45)])


func _draw_storey(m: Masonry, level: int) -> void:
	var thick := radius - ROOM
	var long := 2.0 * radius * tan(PI / SIDES)
	var low := -0.5 if level == 0 else 0.0
	for i in SIDES:
		var angle := i * TAU / SIDES + PI / SIDES
		var from := low
		if level == 0 and _is_door(angle):
			from = DOOR_HEAD
		m.block(Vector3(long, STOREY - from, thick - 0.3), _around(angle, radius - (thick - 0.3) / 2, (STOREY + from) / 2), Masonry.ASHLAR)
		m.block(Vector3(2.0 * (ROOM + 0.3) * tan(PI / SIDES), STOREY - from, 0.3), _around(angle, ROOM + 0.15, (STOREY + from) / 2), Masonry.RUBBLE)
		if level == 0 and not _is_door(angle):
			# The foot spreads, as that of the castle does.
			m.block(Vector3(long + 0.10, 1.0, 0.26), _around(angle, radius + 0.08, 0.0), Masonry.ASHLAR)
			m.block(Vector3(long + 0.06, 0.12, 0.20), _around(angle, radius + 0.04, 0.55), Masonry.ASHLAR)
		if level == 1:
			m.block(Vector3(long + 0.04, 0.16, 0.16), _around(angle, radius + 0.03, 0.05), Masonry.ASHLAR)
		if i % 4 == 1 + level * 2:
			Rampart.draw_loop(m, _around(angle, radius, 1.5))
	if level == 0:
		# Jambs, a lintel and a worn step, and the door standing open.
		for x: float in [-1.0, 1.0]:
			m.block(Vector3(0.26, DOOR_HEAD + 0.3, 0.55), _around(DOOR, radius - 0.18, DOOR_HEAD / 2) * Transform3D(Basis(), Vector3(x * (DOOR_HALF + 0.07), -0.1, 0)), Masonry.ASHLAR)
		m.block(Vector3(DOOR_HALF * 2 + 0.5, 0.34, 0.5), _around(DOOR, radius - 0.13, DOOR_HEAD + 0.12), Masonry.ASHLAR)
		m.block(Vector3(DOOR_HALF * 2, 0.3, thick + 0.5), _around(DOOR, ROOM + thick / 2 + 0.2, -0.16), Masonry.FLAGS)
		m.block(Vector3(0.08, 2.1, 1.1), _around(DOOR, radius + 0.6, 1.08) * Transform3D(Basis(Vector3.UP, 0.35), Vector3(DOOR_HALF + 0.36, 0, 0)), Masonry.BOARDS)
		m.disc(ROOM + 0.05, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.UP * -0.02), Masonry.FLAGS)
	m.drum(NEWEL, NEWEL, 0.0, STOREY, Masonry.ASHLAR, Color.WHITE, 10)
	# Wedge-shaped steps, two for each length of the slope that people walk on.
	const STEPS := SIDES * 2
	for i in STEPS:
		var angle := (i + 0.5) * TAU / STEPS
		var y := (i + 0.5) * STOREY / STEPS
		m.block(Vector3(2.0 * ROOM * tan(PI / STEPS) + 0.05, 0.20, ROOM), _around(angle, ROOM / 2, y - 0.15), Masonry.FLAGS)


func _draw_top(m: Masonry) -> void:
	_draw_corbels(m)
	var rim := radius + RIM
	var long := 2.0 * rim * tan(PI / SIDES)
	for i in SIDES:
		var angle := i * TAU / SIDES + PI / SIDES
		m.block(Vector3(long, TREAD, rim - ROOM), _around(angle, (rim + ROOM) / 2, -TREAD / 2), Masonry.FLAGS)
		m.block(Vector3(long + 0.02, TREAD + 0.04, 0.12), _around(angle, rim - 0.04, -TREAD / 2), Masonry.ASHLAR)
		if angle < LANDING:
			m.block(Vector3(2.0 * ROOM * tan(PI / SIDES), TREAD, ROOM), _around(angle, ROOM / 2, -TREAD / 2), Masonry.FLAGS)
		m.block(Vector3(long, PARAPET, 0.36), _around(angle, rim - 0.18, PARAPET / 2), Masonry.ASHLAR)
		if i % 2 == 0:
			Rampart.draw_merlon(m, _around(angle, rim - 0.18, PARAPET), Vector2(0.95, 0.9), 0.36)

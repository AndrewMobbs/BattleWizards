class_name WatchTower
extends RoundTower
## A hollow round tower with a winding stair in it, open to the sky at the top.
## Angles are measured from the foot of the stair, which climbs anticlockwise
## as seen from above, once round for each storey. Its place faces the foot of
## the stair. While someone is on the stair, it opens towards the camera.
## Those of a castle are solid below the wall walk, where their door is.

## The room inside, and the post that the stair winds about.
const ROOM := 1.75
const NEWEL := 0.16
## Straight pieces that make up a circle.
const SIDES := 16
## Where the door is, half the width between its jambs, and how high it is.
const DOOR := -PI / 8
const DOOR_HALF := 0.64
const DOOR_HEAD := 2.3
## The floor at the top covers this much of the room, from the head of the
## stair. Any more, and there would be no headroom on the way up.
const LANDING := PI / 2
const RIM := 0.36
const TREAD := 0.22
const PARAPET := 0.95
const BATTLEMENT := 0.36
## As many people as the shader makes room for.
const MOST_SHOWN := 12

## The storey that the door and the foot of the stair are on.
var foot := 0

var _eye := Vector3.BACK
var _people: Array[Vector3] = []
var _all_of_top := false
var _torches: Array[OmniLight3D] = []
var _look: ShaderMaterial


func _init() -> void:
	super()
	called = "watchtower"
	storeys = 2


## Someone on the stair or at the top is in the tower, and not on its wall.
func level_at(p: Vector3) -> int:
	if distance_to(p) > RIM or p.y < place.origin.y - 0.5:
		return Piece.OUTSIDE
	return clampi(int((p.y - place.origin.y + 0.4) / STOREY), 0, storeys)


func encloses(p: Vector3) -> bool:
	return distance_to(p) < 0.4 and p.y > place.origin.y and p.y < place.origin.y + storeys * STOREY + 1.8


func is_wall_walk() -> bool:
	return foot > 0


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


func _material() -> ShaderMaterial:
	# One each, because each opens in its own way.
	if _look == null:
		_look = Masonry.material("tower").duplicate()
	return _look


func opens() -> bool:
	return true


## Whether someone is near enough to its door or its stair to want to look in.
func is_by(p: Vector3) -> bool:
	return distance_to(p) < 2.0 and p.y > place.origin.y + foot * STOREY - 1.0


func clear_over(feet: PackedVector3Array) -> void:
	_material().set_shader_parameter("seen", feet)
	_material().set_shader_parameter("seen_count", feet.size())


## Whether someone is on the stair, below the open floor at the top.
func has_within(p: Vector3) -> bool:
	return level_at(p) >= foot and p.y < place.origin.y + storeys * STOREY - 0.6


## Leaves out the side towards `eye`, to show the stair on every storey at once,
## with a clear view of everyone in `people`. The first of them is the one being watched, who may need all of the floor above.
func open(eye: Vector3, people: Array[Vector3]) -> void:
	opened = true
	for torch in _torches:
		torch.visible = true
	_all_of_top = not people.is_empty() and level_at(people[0]) == storeys
	_eye = _inverse * eye
	_people.assign(people.slice(0, MOST_SHOWN).map(func(feet: Vector3) -> Vector3: return _inverse * feet))
	var look := _material()
	look.set_shader_parameter("opened", true)
	look.set_shader_parameter("inward", _inverse)
	look.set_shader_parameter("eye", _eye)
	look.set_shader_parameter("room", ROOM)
	look.set_shader_parameter("foot", foot * STOREY)
	look.set_shader_parameter("top", storeys * STOREY)
	look.set_shader_parameter("sides", float(SIDES))
	look.set_shader_parameter("landing", LANDING)
	look.set_shader_parameter("people", PackedVector3Array(_people))
	look.set_shader_parameter("crowd", _people.size())
	look.set_shader_parameter("all_of_top", _all_of_top)
	look.set_shader_parameter("rim", radius + RIM - BATTLEMENT)


func close() -> void:
	opened = false
	for torch in _torches:
		torch.visible = false
	_material().set_shader_parameter("opened", false)


## The same as in tower_cut.gdshaderinc.
func is_cut(at: Vector3) -> bool:
	if not opened:
		return false
	var p := _inverse * at
	if p.y < foot * STOREY - 0.01:
		return false
	var far := Vector2(p.x, p.z).length()
	var top_floor := storeys * STOREY
	var angle := atan2(p.x, p.z)
	if far > ROOM - 0.03 or (p.y > top_floor - 0.225 and angle > 0.0 and angle < LANDING):
		var turn := TAU / SIDES
		var out := _out((floorf(angle / turn) + 0.5) * turn)
		if out.dot(Vector3(_eye.x, 0, _eye.z).normalized()) > -0.15:
			var stays := _all_of_top or _people.any(func(feet: Vector3) -> bool: return feet.y > top_floor - 0.6 and out.dot(Vector3(feet.x, 0, feet.z).normalized()) > 0.9)
			if not stays or p.y < top_floor - 0.225 or far > radius + RIM - BATTLEMENT:
				return true
	for feet in _people:
		var body := feet + Vector3.UP * 0.9
		var way := body.direction_to(_eye)
		var along := (p - body).dot(way)
		if along > 0.5 and p.y > feet.y + 0.3 and p.distance_to(body + way * along) < 0.75:
			return true
	return false


## Pointing at the wall behind the stair, or at the edge of a step, means the
## step below. At the top it means the floor inside the battlements.
func meant_by(at: Vector3) -> Vector3:
	if not opened:
		return at
	var p := _inverse * at
	var far := Vector2(p.x, p.z).length()
	var angle := fposmod(atan2(p.x, p.z), TAU)
	var top_floor := storeys * STOREY
	if p.y > top_floor - 0.25:
		return place * (_out(angle) * minf(far, radius - 0.45) + Vector3.UP * top_floor)
	if far > ROOM + 0.05 or p.y < foot * STOREY - 0.25:
		return at
	var y := foot * STOREY
	for storey in range(foot, storeys):
		var step := (storey + angle / TAU) * STOREY
		if step < p.y + 0.35:
			y = step
	return place * (_out(angle) * clampf(far, 0.7, 1.3) + Vector3.UP * y)


func build(map: BattleMap) -> void:
	_map = map
	var below: Piece = null
	for level in storeys + 1:
		var part := _new_part(level, below)
		if level < foot:
			_fill(part)
		elif level < storeys:
			if level == 0:
				part.remains = "rubble"
			_wall_blocks(part, level)
			for i in SIDES:
				_add_tilted(part, _tread(i))
			give_look(part, "watchtower %d %d %d %.2f" % [level, foot, storeys, radius], _draw_storey.bind(level))
			_light(part)
		else:
			_top_blocks(part)
			give_look(part, "watchtower top %.2f" % radius, _draw_top)
		below = part


## Without a light of its own, the stair is too dark to make people out.
func _light(part: Piece) -> void:
	var torch := OmniLight3D.new()
	torch.light_color = Color("ffc583")
	torch.light_energy = 1.6
	torch.omni_range = 4.5
	torch.position = Vector3.UP * 2.0
	torch.visible = false
	part.add_child(torch)
	part.tree_exiting.connect(func() -> void: _torches.erase(torch))
	_torches.append(torch)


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
		if level == foot and _is_door(angle):
			_add_tilted(part, [Vector3(long, STOREY - DOOR_HEAD, thick), _around(angle, ROOM + thick / 2, (STOREY + DOOR_HEAD) / 2)])
			continue
		if level == foot and absf(angle_difference(angle, DOOR)) < 2.0 * TAU / SIDES:
			_beside_door(part, angle)
			continue
		_add_tilted(part, [Vector3(long, STOREY, thick), _around(angle, ROOM + thick / 2, STOREY / 2)])
	if level == foot:
		for x: float in [-1.0, 1.0]:
			_add_tilted(part, _jamb(x))
	part.add_drum(NEWEL, STOREY, Vector3.UP * STOREY / 2)


## A length of the wall next to the door, in layers that narrow towards the
## room. A single block would be as broad inside as out, and narrow the way in.
func _beside_door(part: Piece, angle: float) -> void:
	const LAYERS := 6
	var thick := (radius - ROOM) / LAYERS
	for i in LAYERS:
		var far := ROOM + (i + 1) * thick
		_add_tilted(part, [Vector3(2.0 * far * tan(PI / SIDES), STOREY, thick), _around(angle, far - thick / 2, STOREY / 2)])


## The size and place of the stone at one side of the door, which reaches from
## there to where the wall begins.
func _jamb(side: float) -> Array:
	var wide := radius * sin(TAU / SIDES) + 0.04 - DOOR_HALF
	return [Vector3(wide, DOOR_HEAD + 0.25, 0.55), _around(DOOR, radius - 0.18, DOOR_HEAD / 2) * Transform3D(Basis(), Vector3(side * (DOOR_HALF + wide / 2), -0.12, 0))]


func _top_blocks(part: Piece) -> void:
	var rim := radius + RIM
	for i in SIDES:
		var angle := i * TAU / SIDES + PI / SIDES
		var long := 2.0 * rim * tan(PI / SIDES)
		_add_tilted(part, [Vector3(long, TREAD, rim - ROOM), _around(angle, (rim + ROOM) / 2, -TREAD / 2)])
		if angle < LANDING:
			_add_tilted(part, [Vector3(2.0 * ROOM * tan(PI / SIDES), TREAD, ROOM), _around(angle, ROOM / 2, -TREAD / 2)])
		_add_tilted(part, [Vector3(long, PARAPET, BATTLEMENT), _around(angle, rim - BATTLEMENT / 2, PARAPET / 2)])
		if i % 2 == 0:
			_add_tilted(part, [Vector3(0.95, 0.9, BATTLEMENT), _around(angle, rim - BATTLEMENT / 2, PARAPET + 0.45)])


## A length of a ring, from one distance and height to another. Lengths meet
## edge to edge. If they overlapped, two faces at one height would flicker.
static func _wedge(m: Masonry, i: int, sides: int, far: Vector2, high: Vector2, layer: int) -> void:
	var turn := TAU / sides
	# The flat of each side is as far out as the blocks that people bump into.
	var stretch := 1.0 / cos(turn / 2)
	var ways: Array[Vector3] = [_out(i * turn), _out((i + 1) * turn)]
	var across := _out((i + 0.5) * turn)
	for y: float in [high.x, high.y]:
		var corners: Array[Vector3] = []
		var uvs: Array[Vector2] = []
		for at: Vector3 in [ways[0] * far.x, ways[1] * far.x, ways[1] * far.y, ways[0] * far.y]:
			corners.append(at * stretch + Vector3.UP * y)
			uvs.append(Vector2(at.x, at.z) * stretch / Masonry.METRES)
		m.face(corners, uvs, Vector3.UP if y == high.y else Vector3.DOWN, layer)
	for r: float in [far.x, far.y]:
		if r > 0.0:
			var half := r * tan(turn / 2)
			var along := (i + 0.5) * 2.0 * half
			_side(m, ways[0] * r * stretch, ways[1] * r * stretch, Vector2(along - half, along + half), high, across if r == far.y else -across, layer)
	_side(m, ways[0] * far.x * stretch, ways[0] * far.y * stretch, far, high, _out(i * turn - PI / 2), layer)
	_side(m, ways[1] * far.x * stretch, ways[1] * far.y * stretch, far, high, _out((i + 1) * turn + PI / 2), layer)


static func _side(m: Masonry, from: Vector3, to: Vector3, along: Vector2, high: Vector2, normal: Vector3, layer: int) -> void:
	var corners: Array[Vector3] = [from + Vector3.UP * high.x, to + Vector3.UP * high.x, to + Vector3.UP * high.y, from + Vector3.UP * high.y]
	var uvs: Array[Vector2] = [Vector2(along.x, -high.x), Vector2(along.y, -high.x), Vector2(along.y, -high.y), Vector2(along.x, -high.y)]
	for k in 4:
		uvs[k] /= Masonry.METRES
	m.face(corners, uvs, normal, layer)


func _draw_storey(m: Masonry, level: int) -> void:
	const LINING := 0.3
	# It goes down into the ground, or stands on solid stone.
	var low := -0.5 if level == 0 else 0.0
	# The floor at the top lies on the wall, and not level with it.
	var tall := STOREY if level < storeys - 1 else STOREY - TREAD + 0.01
	for i in SIDES:
		var angle := i * TAU / SIDES + PI / SIDES
		var from := DOOR_HEAD if level == foot and _is_door(angle) else low
		_wedge(m, i, SIDES, Vector2(ROOM + LINING, radius), Vector2(from, tall), Masonry.ASHLAR)
		_wedge(m, i, SIDES, Vector2(ROOM, ROOM + LINING), Vector2(from, tall), Masonry.RUBBLE)
		if level == 0 and not _is_door(angle):
			# The foot spreads, as that of the castle does.
			_wedge(m, i, SIDES, Vector2(radius - 0.05, radius + 0.20), Vector2(-0.5, 0.5), Masonry.ASHLAR)
			_wedge(m, i, SIDES, Vector2(radius - 0.05, radius + 0.13), Vector2(0.5, 0.62), Masonry.ASHLAR)
		if level == 1:
			_wedge(m, i, SIDES, Vector2(radius - 0.05, radius + 0.11), Vector2(-0.03, 0.13), Masonry.ASHLAR)
		if foot > 0:
			if i % 4 == 1:
				_draw_window(m, _around(angle, radius, 1.5), false)
		elif i % 4 == 1 + level * 2:
			Rampart.draw_loop(m, _around(angle, radius, 1.5))
	if level == foot:
		_draw_door(m)
	m.drum(NEWEL, NEWEL, 0.0, tall, Masonry.ASHLAR, Color.WHITE, 10)
	# Two steps for each length of the slope that people walk on.
	const STEPS := SIDES * 2
	for i in STEPS:
		var y := (i + 0.5) * STOREY / STEPS - 0.05
		_wedge(m, i, STEPS, Vector2(0.05, ROOM + 0.02), Vector2(y - 0.2, y), Masonry.FLAGS)


## Jambs, a lintel and a worn step, and the door standing open. On a wall walk
## there is no room for the door.
func _draw_door(m: Masonry) -> void:
	var thick := radius - ROOM
	for x: float in [-1.0, 1.0]:
		var jamb := _jamb(x)
		m.block(jamb[0], jamb[1], Masonry.ASHLAR)
	m.block(Vector3(DOOR_HALF * 2 + 0.5, 0.34, 0.5), _around(DOOR, radius - 0.13, DOOR_HEAD + 0.12), Masonry.ASHLAR)
	m.block(Vector3(DOOR_HALF * 2, 0.3, thick + 0.5), _around(DOOR, ROOM + thick / 2 + 0.2, -0.16), Masonry.FLAGS)
	if foot > 0:
		m.disc(ROOM + 0.05, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.UP * 0.02), Masonry.FLAGS)
		return
	m.block(Vector3(0.08, 2.1, 1.1), _around(DOOR, radius + 0.6, 1.08) * Transform3D(Basis(Vector3.UP, 0.35), Vector3(DOOR_HALF + 0.30, 0, 0)), Masonry.BOARDS)
	m.disc(ROOM + 0.05, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.UP * -0.03), Masonry.FLAGS)


func _draw_top(m: Masonry) -> void:
	const WALL_THICK := BATTLEMENT
	_draw_corbels(m)
	var rim := radius + RIM
	for i in SIDES:
		var angle := i * TAU / SIDES + PI / SIDES
		_wedge(m, i, SIDES, Vector2(0.0 if angle < LANDING else ROOM, rim - WALL_THICK), Vector2(-TREAD, 0.0), Masonry.FLAGS)
		_wedge(m, i, SIDES, Vector2(rim - WALL_THICK, rim), Vector2(-TREAD - 0.02, PARAPET), Masonry.ASHLAR)
		if i % 2 == 0:
			Rampart.draw_merlon(m, _around(angle, rim - WALL_THICK / 2, PARAPET), Vector2(0.95, 0.9), WALL_THICK)

class_name TownHouse
extends Building
## A house as Pieter Bruegel painted them in the towns and villages of Flanders:
## many have their timbers hidden under limewash or red ochre, which has fallen
## away in places from the daub. Roofs are cut back at the ends, lofts have a
## hatch, and brick houses end in steps.
##
## The half-timbered ones follow yeomen's houses that still stand in the east of
## England: close studs, curved braces and rows of leaded lights.
##
## All of this is only for the look of it. What a house is made of, how it burns
## and where its pieces are is as Building says.

## How a wall on an oak frame is finished. BOARDED is plain below, with boards
## over the storeys above. LIMED has limewash over its timbers as well as between.
enum Finish { FRAMED, LIMED, PLAIN, BOARDED }

const RED := Color("9d6b59")
const GOLD := Color("e8cf9c")
const BONE := Color("f3ead2")
## Fresh limewash. Above 1, as the plaster under it is the colour of sand.
const LIME := Color(1.04, 1.08, 1.17)
## Oak that was never tarred: brown where it is sheltered, and grey elsewhere.
const OAK_FOOT := Color(0.62, 0.56, 0.50)
const OAK_HEAD := Color(0.70, 0.58, 0.47)
## Metres from one stud to the next.
const STUDS := 0.4
const UMBER := Color("c79a6c")
## Tarred and rained on for years.
const DARK_BOARDS := Color(0.44, 0.40, 0.37)
## How far the plaster stands out to cover the timbers.
const COAT := 0.27
## Metres that a hip falls for each metre inwards, and the furthest it goes in.
const HIP_PITCH := 1.3
const HIP_REACH := 1.7
## Height and width of the steps of a gable, and how far they stand above the roof.
const STEP := 0.5
const PARAPET := 0.42
## The stones along the top are black with rain.
const COPING := Color(0.62, 0.60, 0.57)

var finish := Finish.FRAMED
## The ends whose roof is cut back, from Side.LEFT and Side.RIGHT.
var hipped: Array[int] = []
## Whether there is a hatch in each gable, to haul things up to the loft.
var hatches := false
## The sections of the front that have a window in the roof.
var dormers: Array[int] = []


## Chooses how a house of a town is finished, by `luck` from 0 to 1. Half or
## so are half-timbered, and more of the merchants'. Those of brick to the top have stepped gables.
func suit(kind: String, luck: float) -> void:
	hatches = kind != "cottage"
	if upper == Walls.BRICK:
		return
	for end: int in [Side.LEFT, Side.RIGHT]:
		if end != chimney and fposmod(luck * 7.0, 1.0) < 0.75:
			hipped.append(end)
	if bays.y > 2 and kind in ["merchant", "house", "inn"]:
		dormers.assign([1, 4] if bays.x > 5 else [2])
	if luck < (0.75 if kind == "merchant" else 0.54):
		finish = Finish.FRAMED if luck < 0.42 or kind == "merchant" else Finish.LIMED
		wash = LIME
		worn = 0.2
		return
	finish = Finish.BOARDED if luck > 0.87 else Finish.PLAIN
	wash = [LIME, RED, GOLD, BONE, UMBER, RED, LIME, GOLD][int(fposmod(luck * 23.0, 1.0) * 8)]
	worn = lerpf(0.3, 0.75, fposmod(luck * 41.0, 1.0))


func give_look(piece: Piece, named: String, draw: Callable) -> void:
	# Houses share the shapes of their pieces, so the name has whatever changes one.
	super(piece, "%d %s" % [finish, named] if piece.outwards else named, draw)


func _gable_name(side: int, i: int) -> String:
	var foot := _hip_foot(side) if side in hipped else 0.0
	return "%s %d %d %s %.2f" % [super(side, i), side, finish, hatches and chimney != side, foot]


# --- Walls ---

func _half_thick(level: int) -> float:
	return super(level) if _shows_frame() else COAT / 2


func _draw_framed(m: Masonry, kind: String, level: int, out: float, corner: int, braced: bool, last: bool) -> void:
	if _shows_frame():
		if kind in ["solid", "window"]:
			_draw_studs(m, kind, level, out, corner, braced, last)
		else:
			super(m, kind, level, out, corner, braced, last)
		return
	var foot := -0.4
	if level == 0 and kind != "arch":
		foot = 0.35
		if kind != "door":
			m.box(Vector3(2, foot + 0.4, COAT + 0.05), Vector3(0, (foot - 0.4) / 2, 0), Masonry.RUBBLE)
	elif level > 0:
		foot = 0.0
	match kind:
		"window":
			_fill(m, Rect2(-1, foot, 2, 1.0 - foot), level, out)
			_fill(m, Rect2(-1, 2.1, 2, WALL - 2.1), level, out)
			for x: float in [-1.0, 0.6]:
				_fill(m, Rect2(x, 1.0, 0.4, 1.1), level, out)
			_frame_opening(m, 0.6, 1.0, 2.1)
			_draw_glazing(m)
			for side: float in [-1.0, 1.0]:
				_hang_shutter(m, side, out)
		"shop":
			_fill(m, Rect2(-1, foot, 2, 0.9 - foot), level, out)
			_fill(m, Rect2(-1, 2.2, 2, WALL - 2.2), level, out)
			_draw_shop_front(m, out)
			for x: float in [-0.9, 0.9]:
				m.beam(Vector3(x, 0.9, 0), Vector3(x, 2.2, 0), 0.2, COAT + 0.02)
		"door", "arch":
			var head := 2.2 if kind == "door" else 2.35
			_fill(m, Rect2(-1, head, 2, WALL - head), level, out)
			for x: float in [-0.93, 0.93]:
				m.beam(Vector3(x, -0.2, 0), Vector3(x, head, 0), 0.15, COAT + 0.05)
			m.beam(Vector3(-1, head + 0.08, 0), Vector3(1, head + 0.08, 0), 0.18, COAT + 0.06)
			if kind == "door":
				m.box(Vector3(1.8, 0.24, 0.5), Vector3(0, -0.105, out * 0.12), Masonry.FLAGS)
		_:
			_fill(m, Rect2(-1, foot, 2, WALL - foot), level, out)
	m.box(Vector3(2, SLAB, COAT), Vector3(0, WALL + SLAB / 2, 0), Masonry.PLASTER)
	if last or finish == Finish.BOARDED:
		m.beam(Vector3(-1, WALL + 0.1, out * 0.08), Vector3(1, WALL + 0.1, out * 0.08), 0.2, 0.18)
	if corner:
		var low := -0.4 if level == 0 else 0.0
		if finish == Finish.BOARDED and level > 0:
			m.beam(Vector3(corner, low, 0), Vector3(corner, STOREY, 0), 0.32, 0.32)
		else:
			m.box(Vector3(COAT + 0.03, STOREY - low, COAT + 0.03), Vector3(corner, (STOREY + low) / 2, 0), Masonry.PLASTER)


func _shows_frame() -> bool:
	return finish in [Finish.FRAMED, Finish.LIMED]


## Studs hardly further apart than they are wide, from a sill near the ground to
## the plate, and curved braces on the storeys above.
func _draw_studs(m: Masonry, kind: String, level: int, out: float, corner: int, braced: bool, last: bool) -> void:
	var foot := 0.0
	if level == 0:
		foot = 0.4
		m.box(Vector3(2, foot + 0.4, 0.28), Vector3(0, (foot - 0.4) / 2, 0), Masonry.RUBBLE)
	var lights := kind == "window"
	if lights:
		m.box(Vector3(2, 1.0 - foot, FILL), Vector3(0, (1.0 + foot) / 2, 0), Masonry.PLASTER)
		m.box(Vector3(2, WALL - 2.1, FILL), Vector3(0, (WALL + 2.1) / 2, 0), Masonry.PLASTER)
		for x: float in [-0.8, 0.8]:
			m.box(Vector3(0.4, 1.1, FILL), Vector3(x, 1.55, 0), Masonry.PLASTER)
			_timber(m, Vector3(x * 0.8, foot, 0), Vector3(x * 0.8, WALL, 0), 0.13, FRAME + 0.02, out)
		_draw_lights(m, out)
	else:
		m.box(Vector3(2, WALL - foot, FILL), Vector3(0, (WALL + foot) / 2, 0), Masonry.PLASTER)
	for i in 5:
		var x := (i - 2) * STUDS + m.random(-0.025, 0.025)
		if not lights:
			_timber(m, Vector3(x, foot, 0), Vector3(x + m.random(-0.02, 0.02), WALL, 0), m.random(0.10, 0.15), FRAME, out)
		elif absf(x) < 0.6:
			_timber(m, Vector3(x, foot, 0), Vector3(x, 1.0, 0), 0.11, FRAME, out)
			_timber(m, Vector3(x, 2.1, 0), Vector3(x, WALL, 0), 0.11, FRAME, out)
	_timber(m, Vector3(-1, foot + 0.08, 0), Vector3(1, foot + 0.08, 0), 0.17, FRAME + 0.05, out)
	_timber(m, Vector3(-1, WALL - 0.08, 0), Vector3(1, WALL - 0.08, 0), 0.16, FRAME + 0.03, out)
	if level > 0 and not lights:
		if corner:
			_draw_brace(m, Vector2(corner * 0.92, 2.3), Vector2(corner * -0.62, 0.15))
		elif braced:
			for side: float in [-1.0, 1.0]:
				_draw_brace(m, Vector2(side * 0.03, 2.25), Vector2(side * 0.92, 0.15))
	if last:
		_timber(m, Vector3(-1, WALL + 0.1, out * 0.06), Vector3(1, WALL + 0.1, out * 0.06), 0.2, 0.16, out)
	else:
		_draw_jetty(m, out)
	if corner:
		_timber(m, Vector3(corner, -0.1 if level == 0 else -0.15, 0), Vector3(corner, STOREY, 0), 0.32, 0.32, out)


## One timber of the frame, as rough as it was hewn, or a ridge under limewash.
func _timber(m: Masonry, from: Vector3, to: Vector3, width: float, depth: float, out: float) -> void:
	if finish == Finish.LIMED:
		m.beam(from, to, width, depth, Masonry.PLASTER)
	else:
		m.hewn(from, to, width, depth, Vector3(0, 0, out), OAK_FOOT, OAK_HEAD)


## A brace cut from a bough that grew bent. It springs out from its post, and
## then drops to the sill.
func _draw_brace(m: Masonry, head: Vector2, foot: Vector2) -> void:
	const PARTS := 5
	var before := head
	for k in range(1, PARTS + 1):
		var t := k / float(PARTS)
		var next := head.lerp(foot, t) + Vector2(foot.x - head.x, 0) * sin(t * PI) * 0.16 + Vector2(0, sin(t * PI) * 0.12)
		var on := (next - before) * 0.08
		var from := Vector3(before.x - on.x, before.y - on.y, 0)
		var to := Vector3(next.x + on.x, next.y + on.y, 0)
		m.beam(from, to, 0.15, FRAME + 0.015, Masonry.PLASTER if finish == Finish.LIMED else Masonry.OAK)
		before = next


## A row of narrow leaded lights between oak mullions.
func _draw_lights(m: Masonry, out: float) -> void:
	for y: float in [1.0, 2.12]:
		m.beam(Vector3(-0.72, y, 0), Vector3(0.72, y, 0), 0.12, FRAME + 0.08)
	for x: float in [-0.56, -0.19, 0.19, 0.56]:
		m.beam(Vector3(x, 1.0, 0), Vector3(x, 2.1, 0), 0.075, 0.14)
	# The upper half is leaded shut. People lean out below it.
	for x: float in [-0.44, -0.31, -0.065, 0.065, 0.31, 0.44]:
		m.box(Vector3(0.012, 0.5, 0.015), Vector3(x, 1.85, out * 0.03), Masonry.CANVAS, LEAD)
	for i in 4:
		m.box(Vector3(1.12, 0.012, 0.015), Vector3(0, 1.62 + i * 0.13, out * 0.03), Masonry.CANVAS, LEAD)


## Covers a part of a wall with plaster, and with boards too if it should have them.
func _fill(m: Masonry, part: Rect2, level: int, out: float) -> void:
	var middle := part.get_center()
	m.box(Vector3(part.size.x, part.size.y, COAT), Vector3(middle.x, middle.y, 0), Masonry.PLASTER)
	if finish != Finish.BOARDED or level == 0:
		return
	var count := maxi(1, roundi(part.size.x / 0.25))
	for i in count:
		var wide := part.size.x / count
		_board(m, part.position.x + (i + 0.5) * wide, part.position.y, part.end.y, wide, out, i % 2)


## An upright board. Every other one laps over its neighbours.
func _board(m: Masonry, x: float, low: float, high: float, wide: float, out: float, under: int) -> void:
	var z := out * (COAT / 2 + (0.012 if under else 0.035))
	var tint := DARK_BOARDS * m.random(0.75, 1.1)
	m.hewn(Vector3(x, low, z), Vector3(x, high, z), wide + (0.06 if under else 0.01), 0.03, Vector3(0, 0, out), tint, tint)


## Oak round a window, which stands a little proud of the plaster.
func _frame_opening(m: Masonry, half: float, low: float, high: float) -> void:
	for x: float in [-half - 0.04, half + 0.04]:
		m.beam(Vector3(x, low, 0), Vector3(x, high, 0), 0.10, COAT + 0.04)
	m.beam(Vector3(-half - 0.14, high + 0.05, 0), Vector3(half + 0.14, high + 0.05, 0), 0.12, COAT + 0.05)
	m.beam(Vector3(-half - 0.18, low - 0.03, 0), Vector3(half + 0.18, low - 0.03, 0), 0.09, COAT + 0.12)


## A shutter left as the last person to touch it left it.
func _hang_shutter(m: Masonry, side: float, out: float) -> void:
	const WIDE := 0.5
	# From flat against the wall to nearly square with it.
	var ajar := m.random(0.12, 0.45) if m.random(0, 1) < 0.65 else m.random(0.8, 1.3)
	var hinge := Vector3(side * 0.66, 1.55, out * (COAT / 2 + 0.04))
	var along := Vector3(side * cos(ajar), 0, out * sin(ajar))
	var ways := along.cross(Vector3.UP)
	for i in 3:
		var at := hinge + along * (i + 0.5) * WIDE / 3
		m.beam(at + Vector3(0, -0.53, 0), at + Vector3(0, 0.53, 0), WIDE / 3 - 0.008, 0.035, Masonry.OAK, ways)
	for y: float in [-0.33, 0.33]:
		m.beam(hinge + Vector3(0, y, 0), hinge + along * WIDE * 0.96 + Vector3(0, y, 0), 0.08, 0.07, Masonry.OAK, ways)


# --- Gables ---

## Where a hip meets the end wall, above the foot of the gable.
func _hip_foot(end: int) -> float:
	return size().y / 2 * PITCH - (_hip_reach(end) - VERGE) * HIP_PITCH


## How far along the ridge a hip goes, leaving room for a chimney.
func _hip_reach(end: int) -> float:
	var nearest := 0 if end == Side.LEFT else bays.x - 1
	return 0.95 if ridge_chimney == nearest else minf(HIP_REACH, size().y / 4)


func _draw_gable(m: Masonry, side: int, i: int) -> void:
	var out := 1.0 if side == Side.RIGHT else -1.0
	if upper == Walls.BRICK:
		_draw_steps(m, i)
	else:
		_draw_plain_gable(m, side, i, out)
	if hatches and chimney != side:
		_draw_hatch(m, side, i, out)


func _draw_plain_gable(m: Masonry, side: int, i: int, out: float) -> void:
	const PARTS := 8
	var most := _hip_foot(side) if side in hipped else INF
	var tops: Array[Vector2] = []
	for k in PARTS + 1:
		var x := lerpf(1.0, -1.0, k / float(PARTS))
		tops.append(Vector2(x, minf(_under_roof(i, x), most)))
	var half := FILL / 2 if _shows_frame() else COAT / 2
	for z: float in [-half, half]:
		var corners: Array[Vector3] = [Vector3(-1, 0, z), Vector3(1, 0, z)]
		for top in tops:
			corners.append(Vector3(top.x, top.y, z))
		m.flat_wall(corners, Masonry.PLASTER)
	match finish:
		Finish.BOARDED:
			for k in PARTS:
				var high := maxf(tops[k].y, tops[k + 1].y)
				if high > 0.1:
					_board(m, (tops[k].x + tops[k + 1].x) / 2, m.random(-0.12, -0.04), high, 0.25, out, k % 2)
		Finish.FRAMED, Finish.LIMED:
			_timber(m, Vector3(-1, 0.08, 0), Vector3(1, 0.08, 0), 0.18, FRAME + 0.03, out)
			for k in 5:
				var x := (k - 2) * STUDS + m.random(-0.02, 0.02)
				var high := minf(_under_roof(i, x), most)
				if high > 0.25:
					_timber(m, Vector3(x, 0.1, 0), Vector3(x, high, 0), m.random(0.10, 0.14), FRAME, out)


## Brick that goes up in steps above the roof, each with a flat stone on it.
func _draw_steps(m: Masonry, i: int) -> void:
	const THICK := 0.28
	for k in 4:
		var x := -1.0 + (k + 0.5) * STEP
		var high := maxf(_under_roof(i, x - STEP / 2), _under_roof(i, x + STEP / 2)) + PARAPET
		m.box(Vector3(STEP, high, THICK), Vector3(x, high / 2, 0), Masonry.BRICK)
		m.box(Vector3(STEP + 0.08, 0.09, THICK + 0.10), Vector3(x, high + 0.045, 0), Masonry.ASHLAR, COPING)
	# A last step over the middle, which may be where two sections meet.
	var middle := i * 2.0 + 1.0 - size().y / 2
	if middle > -1.0 and middle < 0.1:
		var top := size().y / 2 * PITCH + PARAPET + 0.05
		m.box(Vector3(STEP, 0.5, THICK), Vector3(middle, top + 0.25, 0), Masonry.BRICK)
		m.box(Vector3(STEP + 0.08, 0.09, THICK + 0.10), Vector3(middle, top + 0.54, 0), Masonry.ASHLAR, COPING)


## A dark opening under the ridge, with its shutter thrown back.
func _draw_hatch(m: Masonry, side: int, i: int, out: float) -> void:
	var middle := i * 2.0 + 1.0 - size().y / 2
	if middle <= -1.0 or middle > 0.1:
		return
	const HALF := 0.34
	var top := minf(_hip_foot(side) if side in hipped else INF, size().y / 2 * PITCH - 0.9) - 0.26
	var low := top - 0.72
	var face := out * COAT / 2
	m.box(Vector3(HALF * 2, top - low, 0.05), Vector3(middle, (top + low) / 2, face + out * 0.05), Masonry.CANVAS, Color(0.05, 0.04, 0.035))
	for x: float in [-HALF, HALF]:
		m.beam(Vector3(middle + x, low, face + out * 0.05), Vector3(middle + x, top, face + out * 0.05), 0.09, 0.12)
	for y: float in [low, top]:
		m.beam(Vector3(middle - HALF - 0.08, y, face + out * 0.05), Vector3(middle + HALF + 0.08, y, face + out * 0.05), 0.09, 0.15)
	var hinge := Vector3(middle + HALF + 0.05, (top + low) / 2, face + out * 0.12)
	var along := Vector3(cos(0.5), 0, out * sin(0.5))
	m.beam(hinge, hinge + along * 0.6, top - low, 0.04, Masonry.BOARDS, along.cross(Vector3.UP))
	if side not in hipped:
		# A beam to hang a pulley from, and its rope.
		m.beam(Vector3(middle, top + 0.24, 0), Vector3(middle, top + 0.24, out * 0.95), 0.13, 0.13, Masonry.OAK, Vector3.UP)
		m.beam(Vector3(middle, top + 0.2, out * 0.85), Vector3(middle, low + 0.1, out * 0.85), 0.02, 0.02, Masonry.THATCH)


# --- Roofs ---

func _cover(roof: Piece, side: int, slope: Vector3, low: bool, high: bool) -> void:
	# The back slope is turned round, so its left end is on its right.
	var ends: Array[float] = [0.0, 0.0]
	var from := -slope.x / 2
	var to := slope.x / 2
	for k in 2:
		if not (low if k == 0 else high):
			continue
		var end := Side.LEFT if (k == 0) == (side == Side.FRONT) else Side.RIGHT
		if end in hipped:
			ends[k] = _hip_reach(end)
		elif upper == Walls.BRICK:
			# It stops behind the steps.
			from += VERGE if k == 0 else 0.0
			to -= VERGE if k == 1 else 0.0
	roof.add_block(Vector3(to - from, slope.y, slope.z), Vector3((from + to) / 2, 0, 0))
	var lines := PackedVector3Array()
	var outline := _outline(from, to, slope.z / 2, slope.z / 2, ends)
	for k in outline.size():
		var next := outline[(k + 1) % outline.size()]
		# Not where it meets the next length of roof.
		if outline[k].x != next.x or (low if next.x < 0.0 else high):
			lines.append_array([Vector3(outline[k].x, 0, outline[k].y), Vector3(next.x, 0, next.y)])
	roof.edges = lines
	var window := -1
	if side == Side.FRONT:
		window = dormers.find(roundi((place.affine_inverse() * roof.position).x - 1.0) / 2)
	var named := "roof %d %.2f %.2f %s %s %s" % [bays.y, from, to, ends, [low, high], window >= 0]
	give_look(roof, named, _draw_cut_roof.bind(slope.z, Vector2(from, to), ends, [low, high], window >= 0))


## The corners of a slope, as x and z. `ends` is how far the hips reach along the
## ridge, or 0 for none, and `ridge` how far the ridge is above the middle.
func _outline(from: float, to: float, ridge: float, half: float, ends: Array[float]) -> Array[Vector2]:
	var fall := HIP_PITCH / sin(atan(PITCH))
	var corners: Array[Vector2] = [Vector2(to, half), Vector2(from, half)]
	if ends[0]:
		corners.append(Vector2(from, -ridge + ends[0] * fall))
	corners.append(Vector2(from + ends[0], -ridge))
	corners.append(Vector2(to - ends[1], -ridge))
	if ends[1]:
		corners.append(Vector2(to, -ridge + ends[1] * fall))
	return corners


func _draw_cut_roof(m: Masonry, long: float, along: Vector2, ends: Array[float], is_end: Array, window: bool) -> void:
	const TOP := 0.09
	var half := long / 2
	# The tiles lie above the middle of the slope, so they go on a little to meet
	# those of the other side.
	var ridge := half + TOP * PITCH
	var outline := _outline(along.x, along.y, ridge, half, ends)
	for y: float in [TOP, -0.015]:
		var corners: Array[Vector3] = []
		var uvs: Array[Vector2] = []
		for corner in outline:
			corners.append(Vector3(corner.x, y, corner.y))
			uvs.append(corner / Masonry.METRES)
		m.face(corners, uvs, Vector3(0, signf(y), 0), Masonry.TILES if y > 0.0 else Masonry.BOARDS)
	m.box(Vector3(along.y - along.x, TOP, 0.04), Vector3((along.x + along.y) / 2, TOP / 2, half - 0.02), Masonry.TILES)
	var fall := HIP_PITCH / sin(atan(PITCH))
	var count := roundi((along.y - along.x) / 0.5)
	for i in count:
		var x := along.x + (i + 0.5) * (along.y - along.x) / count
		var cut := maxf(maxf(ends[0] - (x - along.x), ends[1] - (along.y - x)), 0.0) * fall
		m.beam(Vector3(x, -0.07, -half + 0.1 + cut), Vector3(x, -0.07, half - 0.04), 0.10, 0.12, Masonry.OAK, Vector3.UP)
	for k in 2:
		var x := along[k]
		if ends[k]:
			_draw_hip(m, x, -1.0 if k == 0 else 1.0, ridge, ends[k])
		if is_end[k] and upper != Walls.BRICK:
			var turn := -0.02 if k else 0.02
			m.beam(Vector3(x + turn, 0.0, -half + ends[k] * fall), Vector3(x + turn, 0.0, half), 0.06, 0.24, Masonry.OAK, Vector3.UP)
	# Ridge tiles, bedded across the join.
	_draw_ridge(m, Vector3(along.x + ends[0], 0.10, -half + 0.05), Vector3(along.y - ends[1], 0.10, -half + 0.05))
	if window:
		_draw_dormer(m, half)


func _draw_ridge(m: Masonry, from: Vector3, to: Vector3) -> void:
	var count := maxi(1, roundi(from.distance_to(to) / 0.34))
	for i in count:
		m.limb(from.lerp(to, i / float(count)), from.lerp(to, (i + 1.12) / count), 0.115, 0.10, 6, Masonry.TILES, Color("c8b8b0"))


## Half of a hip: it leans back from the end wall to the ridge, and the other slope
## has the other half. `end` is -1 or 1 for the left or right of this slope.
func _draw_hip(m: Masonry, x: float, end: float, top: float, reach: float) -> void:
	var angle := atan(PITCH)
	var drop := reach * HIP_PITCH
	# Straight down, in a frame that is tilted with the roof.
	var down := Vector3(0, -cos(angle), sin(angle))
	var ridge := Vector3(x, 0.09, -top)
	var peak := ridge - Vector3(end * reach, 0, 0)
	var middle := ridge + down * drop
	var side := Vector3(x, 0.09, -top + drop / sin(angle))
	var normal := (Vector3(end, 0, 0) * HIP_PITCH - down).normalized()
	var wide := middle.distance_to(side)
	var tall := peak.distance_to(middle)
	for turn: float in [1.0, -1.0]:
		var inwards := normal * (0.0 if turn > 0.0 else -0.08)
		var corners: Array[Vector3] = [peak + inwards, middle + inwards, side + inwards]
		var uvs: Array[Vector2] = [Vector2(0, 0), Vector2(0, tall) / Masonry.METRES, Vector2(wide, tall) / Masonry.METRES]
		m.face(corners, uvs, normal * turn, Masonry.TILES if turn > 0.0 else Masonry.BOARDS)
	m.beam(middle - normal * 0.05, side - normal * 0.05, 0.10, 0.10, Masonry.OAK, normal)
	_draw_ridge(m, peak, side)


## A small window that stands up out of the slope, under a roof of its own. It
## stops nobody, as nobody can stand up there.
func _draw_dormer(m: Masonry, half: float) -> void:
	const HALF := 0.55
	const TALL := 0.95
	const PEAK := 1.6
	# Upright, with the slope rising towards -z from its foot.
	var foot := Transform3D(Basis(Vector3.RIGHT, -atan(PITCH)), Vector3(0, 0.09, -half + 3.15))
	var on := func(p: Vector3) -> Vector3: return foot * p
	m.block(Vector3(HALF * 2, TALL + 0.3, 0.08), foot * Transform3D(Basis(), Vector3(0, (TALL - 0.3) / 2, 0)), Masonry.PLASTER)
	m.block(Vector3(0.62, 0.62, 0.05), foot * Transform3D(Basis(), Vector3(0, 0.55, 0.03)), Masonry.CANVAS, Color(0.05, 0.05, 0.045))
	for x: float in [-0.36, 0.0, 0.36]:
		m.beam(on.call(Vector3(x, 0.2, 0.05)), on.call(Vector3(x, 0.9, 0.05)), 0.08 if x else 0.05, 0.08, Masonry.OAK, foot.basis.z)
	for y: float in [0.2, 0.9]:
		m.beam(on.call(Vector3(-HALF, y, 0.05)), on.call(Vector3(HALF, y, 0.05)), 0.09, 0.10, Masonry.OAK, foot.basis.z)
	var part := func(points: Array, normal: Vector3, layer: int, u: Vector3, v: Vector3) -> void:
		var corners: Array[Vector3] = []
		var uvs: Array[Vector2] = []
		for p: Vector3 in points:
			corners.append(foot * p)
			uvs.append(Vector2(p.dot(u), p.dot(v)) / Masonry.METRES)
		m.face(corners, uvs, foot.basis * normal, layer)
	part.call([Vector3(-HALF, TALL, 0.04), Vector3(HALF, TALL, 0.04), Vector3(0, PEAK - 0.05, 0.04)], Vector3.BACK, Masonry.PLASTER, Vector3.RIGHT, Vector3.DOWN)
	for side: float in [-1.0, 1.0]:
		part.call([Vector3(side * HALF, -0.05, 0), Vector3(side * HALF, TALL, 0), Vector3(side * HALF, TALL, -TALL / PITCH)], Vector3(side, 0, 0), Masonry.PLASTER, Vector3.BACK, Vector3.DOWN)
		# The eaves hang a little below the top of the wall.
		var eave := Vector2(side * (HALF + 0.17), PEAK - (HALF + 0.17) * (PEAK - TALL) / HALF)
		var normal := Vector3(side * (PEAK - TALL), HALF, 0).normalized()
		var fall := Vector3(side * HALF, TALL - PEAK, 0).normalized()
		for turn: float in [1.0, -1.0]:
			var under := normal * (0.05 if turn > 0.0 else 0.0)
			part.call([Vector3(0, PEAK, 0.22) + under, Vector3(eave.x, eave.y, 0.22) + under, Vector3(eave.x, eave.y, -eave.y / PITCH) + under, Vector3(0, PEAK, -PEAK / PITCH) + under],
					normal * turn, Masonry.TILES if turn > 0.0 else Masonry.BOARDS, Vector3.BACK, fall)
		m.beam(on.call(Vector3(0, PEAK - 0.02, 0.2)), on.call(Vector3(eave.x, eave.y - 0.02, 0.2)), 0.12, 0.06, Masonry.OAK, foot.basis.z)
	_draw_ridge(m, on.call(Vector3(0, PEAK + 0.02, 0.22)), on.call(Vector3(0, PEAK + 0.02, -PEAK / PITCH)))

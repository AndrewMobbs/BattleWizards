class_name Farmyard
extends RefCounted
## How the things about a smallholding are drawn: folds, sties, hen houses,
## hay, dung and rows of kale. Each function adds one to a mesh. They follow
## what is known of small farms in England and the Low Countries before 1600.

const STRAW := Color(0.92, 0.82, 0.60)
const DUNG := Color(0.30, 0.30, 0.28)
const WITHY := Color(0.86, 0.74, 0.60)


## One wattle hurdle, 2 m long: hazel rods woven between upright stakes. Folds
## were made of these so that they could be moved each night to dung new ground.
static func hurdle(m: Masonry) -> void:
	const STAKES := 7
	for i in STAKES:
		var x := lerpf(-0.94, 0.94, float(i) / (STAKES - 1))
		m.limb(Vector3(x, -0.35, 0), Vector3(x + m.random(-0.02, 0.02), m.random(1.10, 1.22), 0), 0.026, 0.020, 5, Masonry.OAK, WITHY)
	for row in 13:
		var y := 0.07 + row * 0.080
		var before := Vector3(-1.03, y, 0)
		for i in range(1, STAKES * 2):
			var x := lerpf(-1.10, 1.10, float(i) / (STAKES * 2 - 1))
			# Over one stake and under the next, the other way about in each row.
			var next := Vector3(x, y + m.random(-0.012, 0.012), sin((x + 0.94) / 1.88 * (STAKES - 1) * PI + PI / 2 + row * PI) * 0.034)
			m.limb(before, next, 0.026, 0.024, 4, Masonry.BARK, WITHY)
			before = next


## A low sty of rough stone and boards, thatched at the back, with a small run
## in front that is open towards +z.
static func sty(m: Masonry) -> void:
	for x: float in [-1.15, 1.15]:
		m.box(Vector3(0.24, 1.70, 0.80), Vector3(x, 0.44, -0.92), Masonry.RUBBLE)
		m.box(Vector3(0.23, 1.44, 0.80), Vector3(x, 0.31, -0.15), Masonry.RUBBLE)
		m.box(Vector3(0.22, 0.95, 1.5), Vector3(x, 0.12, 0.90), Masonry.RUBBLE)
	m.box(Vector3(2.5, 1.6, 0.24), Vector3(0, 0.40, -1.25), Masonry.RUBBLE)
	for i in 4:
		m.beam(Vector3(-1.04 + i * 0.22, 0.02, 0.16), Vector3(-1.04 + i * 0.22, 0.98, 0.16), 0.20, 0.05, Masonry.BOARDS)
	m.beam(Vector3(-1.2, 0.98, 0.18), Vector3(1.2, 0.98, 0.18), 0.12, 0.12)
	for y: float in [0.22, 0.44, 0.66]:
		m.beam(Vector3(-1.1, y, 1.62), Vector3(0.35, y + 0.02, 1.62), 0.12, 0.04, Masonry.BOARDS)
	for x: float in [-1.1, 0.35]:
		m.beam(Vector3(x, -0.3, 1.60), Vector3(x, 0.86, 1.60), 0.10, 0.10)
	_thatch(m, Vector3(0, 1.20, -0.52), Vector2(2.75, 1.95), 0.34, 0.20)
	# Straw, and a trough hollowed out of a log.
	for i in 14:
		m.tuft(Vector3(m.random(-0.9, 0.9), 0.0, m.random(-0.9, 1.3)), 0.12, 0.25, Masonry.DRY_GRASS, STRAW)
	trough(m, Vector3(0.65, 0.0, 1.05), 0.9)


## A slope of thatch, higher towards -z.
static func _thatch(m: Masonry, middle: Vector3, size: Vector2, rise: float, thick: float) -> void:
	var rows: Array = []
	var under: Array = [[], []]
	for r in 6:
		var row: Array[Vector3] = []
		for c in 7:
			var x := lerpf(-size.x / 2, size.x / 2, c / 6.0)
			var z := lerpf(-size.y / 2, size.y / 2, r / 5.0)
			row.append(middle + Vector3(x, -z * rise + thick + sin(x * 3.0 + r) * 0.02 - (0.09 if r == 5 else 0.0), z))
		rows.append(row)
	m.sheet(rows, Masonry.THATCH)
	for c in 7:
		under[0].append(rows[5][c])
		under[1].append(rows[5][c] - Vector3(0, thick * 0.6, 0.03))
	m.sheet(under, Masonry.THATCH, Color(0.75, 0.75, 0.75))
	var tilt := Basis(Vector3.RIGHT, atan(rise))
	m.block(Vector3(size.x - 0.04, thick * 0.7, size.y / cos(atan(rise)) - 0.10), Transform3D(tilt, middle + Vector3(0, thick * 0.45, 0)), Masonry.THATCH, Color(0.78, 0.78, 0.78))


static func trough(m: Masonry, at: Vector3, long: float) -> void:
	m.box(Vector3(0.34, 0.08, long), at + Vector3(0, 0.08, 0), Masonry.OAK)
	for x: float in [-0.17, 0.17]:
		m.beam(at + Vector3(x, 0.17, -long / 2), at + Vector3(x, 0.17, long / 2), 0.05, 0.22, Masonry.OAK, Vector3.UP)
	for z: float in [-long / 2, long / 2]:
		m.box(Vector3(0.36, 0.22, 0.06), at + Vector3(0, 0.16, z), Masonry.OAK)
	m.box(Vector3(0.28, 0.02, long - 0.1), at + Vector3(0, 0.18, 0), Masonry.EARTH, DUNG)


## A hen house of boards on short legs, out of reach of foxes, with a ladder up
## to its hole.
static func hen_house(m: Masonry) -> void:
	for x: float in [-0.60, 0.60]:
		for z: float in [-0.42, 0.42]:
			m.beam(Vector3(x, -0.3, z), Vector3(x, 1.18, z), 0.09, 0.09)
	m.box(Vector3(1.36, 0.06, 1.0), Vector3(0, 0.46, 0), Masonry.BOARDS)
	for i in 6:
		var x := -0.56 + i * 0.224
		m.beam(Vector3(x, 0.48, -0.45), Vector3(x, 1.18, -0.45), 0.215, 0.035, Masonry.BOARDS)
		if i != 2:
			m.beam(Vector3(x, 0.48, 0.45), Vector3(x, 1.18, 0.45), 0.215, 0.035, Masonry.BOARDS)
	m.box(Vector3(0.24, 0.32, 0.03), Vector3(-0.112, 1.02, 0.45), Masonry.BOARDS)
	m.box(Vector3(0.22, 0.36, 0.02), Vector3(-0.112, 0.68, 0.40), Masonry.EARTH, Color(0.10, 0.09, 0.08))
	for x: float in [-0.62, 0.62]:
		for i in 4:
			var z := -0.33 + i * 0.22
			m.beam(Vector3(x, 0.48, z), Vector3(x, 1.62 - absf(z) * 1.0, z), 0.21, 0.035, Masonry.BOARDS, Vector3.RIGHT)
	for side: float in [-1.0, 1.0]:
		var tilt := Basis(Vector3.RIGHT, side * 0.80)
		m.block(Vector3(1.62, 0.13, 0.92), Transform3D(tilt, Vector3(0, 1.42, side * 0.31)), Masonry.THATCH)
	m.limb(Vector3(-0.82, 1.74, 0), Vector3(0.82, 1.74, 0), 0.10, 0.10, 7, Masonry.THATCH)
	m.beam(Vector3(-0.112, 0.48, 0.48), Vector3(-0.112, -0.02, 1.15), 0.18, 0.03, Masonry.BOARDS, Vector3.UP)
	for i in 5:
		var t := (i + 0.5) / 5.0
		m.beam(Vector3(-0.20, 0.50 - t * 0.5, 0.48 + t * 0.67), Vector3(-0.02, 0.50 - t * 0.5, 0.48 + t * 0.67), 0.025, 0.025, Masonry.OAK, Vector3.UP)


## The dung heap, which was worth as much as anything else in the yard.
static func dung_heap(m: Masonry) -> void:
	for i in 26:
		var turn := i * 2.4
		var out := 1.05 * sqrt(i / 26.0)
		# Rotted at the bottom, with fresh litter from the stalls thrown on top.
		var fresh := i % 2 == 0
		m.boulder(Vector3(m.random(0.7, 1.1), m.random(0.22, 0.36), m.random(0.7, 1.1)), Vector3(cos(turn) * out * 1.15, (0.62 if fresh else 0.50) - out * 0.46, sin(turn) * out), Masonry.THATCH if fresh else Masonry.EARTH, (STRAW * 0.42 if fresh else DUNG) * m.random(0.8, 1.2))
	m.limb(Vector3(0.35, 0.45, 0.2), Vector3(0.75, 1.55, 0.35), 0.022, 0.020, 5, Masonry.OAK)


## Hay or corn stacked round a pole and thatched, as in Bruegel's farmyards.
static func rick(m: Masonry) -> void:
	m.drum(0.98, 1.24, -0.2, 1.35, Masonry.THATCH, STRAW, 14)
	# The thatch is rounded, and overhangs so that the rain drips clear.
	var before := 1.36
	for ring in 6:
		var next := 1.36 * sqrt(maxf(0.0, 1.0 - pow((ring + 1) / 6.0, 2.0)))
		m.drum(before, next, 1.30 + ring * 0.22, 1.52 + ring * 0.22, Masonry.THATCH, Color.WHITE, 14)
		before = next
	m.drum(1.20, 1.36, 1.30, 1.31, Masonry.THATCH, Color(0.6, 0.6, 0.6), 14)
	m.limb(Vector3(0, 2.4, 0), Vector3(0.03, 3.0, 0), 0.07, 0.03, 6, Masonry.THATCH, STRAW)


## A bed of kale, dug in rows. People walk through it.
static func kale(m: Masonry) -> void:
	for row in 3:
		var z := (row - 1) * 0.62
		m.boulder(Vector3(3.3, 0.22, 0.46), Vector3(0, -0.03, z), Masonry.EARTH, Color(0.8, 0.74, 0.68))
		for i in 7:
			if m.random(0, 1) < 0.12:
				continue
			var at := Vector3(-1.38 + i * 0.46 + m.random(-0.05, 0.05), 0.06, z + m.random(-0.04, 0.04))
			m.limb(at, at + Vector3(0, 0.14, 0), 0.018, 0.018, 4, Masonry.TURF)
			m.tuft(at + Vector3(0, 0.10, 0), m.random(0.18, 0.26), 0.26, Masonry.GRASS, Color(0.55, 0.78, 0.72), 9)
			m.tuft(at + Vector3(0, 0.12, 0), m.random(0.12, 0.18), 0.12, Masonry.GRASS, Color(0.68, 0.90, 0.80), 6)


## Straw skeps for bees on a bench, as in the Limbourg brothers' February.
static func skeps(m: Masonry) -> void:
	m.box(Vector3(2.1, 0.06, 0.52), Vector3(0, 0.52, 0), Masonry.BOARDS)
	for x: float in [-0.92, 0.92]:
		for z: float in [-0.19, 0.19]:
			m.beam(Vector3(x, -0.3, z), Vector3(x, 0.50, z), 0.07, 0.07)
	for i in 4:
		var x := -0.78 + i * 0.52
		var before := 0.205
		for ring in 9:
			# Each turn of the straw rope is a little smaller than the one below.
			var next := 0.215 * sqrt(maxf(0.0, 1.0 - pow((ring + 1) / 9.6, 2.2)))
			m.drum(before + 0.008, next, 0.55 + ring * 0.045, 0.55 + (ring + 1) * 0.045 + 0.004, Masonry.THATCH, STRAW * (0.85 if ring % 2 else 1.0), 12, Vector3(x, 0, 0))
			before = next
		m.limb(Vector3(x, 0.94, 0), Vector3(x + 0.01, 1.05, 0), 0.03, 0.012, 5, Masonry.THATCH, STRAW)
		m.box(Vector3(0.09, 0.05, 0.02), Vector3(x, 0.585, 0.205), Masonry.EARTH, Color(0.08, 0.07, 0.06))

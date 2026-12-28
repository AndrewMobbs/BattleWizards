class_name Tackle
extends RefCounted
## How the things that lie about a shore or a northern farm are drawn: boats,
## nets, racks of drying fish, peat and bones. Each function adds one to a mesh.


## A clinker-built boat, keel along x and bow towards +x. `high` is how far the
## ends rise above the middle. The planks overlap, so every other one stands out.
static func hull(m: Masonry, length: float, beam: float, depth: float, high: float, strakes := 6, layer := Masonry.BOARDS, tint := Color.WHITE) -> void:
	const RIBS := 12
	# How far up the sides the bottom boards lie.
	const FLOOR := 0.5
	var at := func(along: float, up: float, side: float) -> Vector3:
		# `along` goes from -1 to 1, and `up` from the keel at 0 to the top plank at 1.
		var full := pow(maxf(0.0, 1.0 - pow(absf(along), 2.4)), 0.75)
		var wide := beam / 2 * full * pow(up, 0.55)
		var rise := high * pow(absf(along), 2.6)
		return Vector3(along * length / 2 * (0.86 + 0.14 * up), up * depth + rise * (0.35 + 0.65 * up), side * (wide + 0.03))
	for side: float in [-1.0, 1.0]:
		for s in strakes:
			var rows: Array = [[], []]
			for i in RIBS + 1:
				var along := lerpf(-1.0, 1.0, float(i) / RIBS) * side
				rows[0].append(at.call(along, float(s + 1) / strakes + 0.02, side) + Vector3(0, 0, 0))
				rows[1].append(at.call(along, float(s) / strakes, side) + Vector3(0, 0, side * 0.03))
			m.sheet(rows, layer, tint * (0.80 + 0.05 * ((s * 3) % 5)), true, Vector2(m.random(0, 1), s * 0.17))
		for i in RIBS:
			m.beam(at.call(lerpf(-1.0, 1.0, float(i) / RIBS), 1.0, side), at.call(lerpf(-1.0, 1.0, float(i + 1) / RIBS), 1.0, side), 0.09, 0.07, Masonry.OAK, Vector3.UP)
		# Behind the planks, so that nothing shows through where they overlap.
		var lining: Array = []
		for s in range(strakes, -1, -1):
			var row := []
			for i in RIBS + 1:
				row.append(at.call(lerpf(-1.0, 1.0, float(i) / RIBS) * side, float(s) / strakes, side) + Vector3(0, 0, side * 0.012))
			lining.append(row)
		m.sheet(lining, layer, tint * 0.75, true)
	# Ribs, thwarts and the posts at the ends.
	for along: float in [-0.6, -0.3, 0.0, 0.3, 0.6]:
		for side: float in [-1.0, 1.0]:
			var before: Vector3 = at.call(along, 0.02, 0.0)
			for k in range(1, 4):
				var next: Vector3 = at.call(along, k / 3.0, side) - Vector3(0, 0, side * 0.05)
				m.beam(before, next, 0.06, 0.05, Masonry.OAK, Vector3.RIGHT)
				before = next
	# Bottom boards, which also hide the ground or water that the hull sits in.
	var floor: Array = []
	for side: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		var row := []
		for i in RIBS + 1:
			var along := lerpf(-1.0, 1.0, float(i) / RIBS)
			var edge: Vector3 = at.call(along, FLOOR, 1.0)
			row.append(Vector3(edge.x, edge.y, edge.z * side))
		floor.append(row)
	m.sheet(floor, layer, tint * 0.72, true)
	for along: float in [-0.45, 0.0, 0.45]:
		var from: Vector3 = at.call(along, 0.74, -1.0)
		var to: Vector3 = at.call(along, 0.74, 1.0)
		m.beam(from, to, 0.24, 0.05, Masonry.BOARDS, Vector3.UP)
	for end: float in [-1.0, 1.0]:
		var before: Vector3 = at.call(end * 0.97, 0.0, 0.0)
		for k in range(1, 4):
			var next: Vector3 = at.call(end * (0.97 + 0.03 * k / 3.0), k / 3.0 * 1.12, 0.0)
			m.beam(before, next, 0.12, 0.10, Masonry.OAK)
			before = next
	for i in 8:
		m.beam(at.call(lerpf(-0.97, 0.97, i / 8.0), 0.0, 0.0), at.call(lerpf(-0.97, 0.97, (i + 1) / 8.0), 0.0, 0.0), 0.12, 0.08)


## The head of a beast on the prow of a longship.
static func dragon(m: Masonry, at: Vector3, side: float) -> void:
	var tar := Color(0.62, 0.55, 0.50)
	var neck: Array[Vector3] = [at, at + Vector3(0.16 * side, 0.45, 0), at + Vector3(0.10 * side, 0.85, 0), at + Vector3(0.0, 1.15, 0)]
	for i in 3:
		m.limb(neck[i], neck[i + 1], 0.13 - i * 0.02, 0.11 - i * 0.02, 7, Masonry.OAK, tar)
		m.block(Vector3(0.05, 0.16, 0.04), Transform3D(Basis(Vector3.BACK, 0.6 * side), neck[i].lerp(neck[i + 1], 0.5) - Vector3(0.15 * side, 0, 0)), Masonry.OAK, tar)
	var head := neck[3]
	m.limb(head, head + Vector3(0.34 * side, 0.03, 0), 0.10, 0.06, 7, Masonry.OAK, tar)
	m.limb(head + Vector3(0.05 * side, -0.07, 0), head + Vector3(0.28 * side, -0.14, 0), 0.06, 0.03, 6, Masonry.OAK, tar)
	for z: float in [-0.06, 0.06]:
		m.limb(head + Vector3(0.0, 0.06, z), head + Vector3(-0.20 * side, 0.24, z * 1.8), 0.04, 0.0, 5, Masonry.OAK, tar)
		m.block(Vector3(0.04, 0.04, 0.03), Transform3D(Basis(), head + Vector3(0.10 * side, 0.06, z * 1.4)), Masonry.CANVAS, Color("c8962e"))


## A currach upside down on two trestles: tarred hide over a basket of laths.
static func currach(m: Masonry) -> void:
	const LENGTH := 4.6
	var rows: Array = []
	for r in 9:
		var row: Array[Vector3] = []
		var a := lerpf(0.0, PI, r / 8.0)
		for i in 13:
			var along := lerpf(-1.0, 1.0, i / 12.0)
			# The bow is sharp and lifts, which upside down means that it droops.
			var full := pow(maxf(0.0, 1.0 - pow(absf(along), 3.0 if along < 0.0 else 2.2)), 0.6)
			row.append(Vector3(along * LENGTH / 2, 0.72 + sin(a) * 0.52 * (0.25 + 0.75 * full) - 0.30 * pow(maxf(along, 0.0), 3.0), -cos(a) * 0.58 * full))
		rows.append(row)
	m.sheet(rows, Masonry.CANVAS, Color(0.075, 0.070, 0.068), true)
	for z: float in [-0.56, 0.56]:
		m.beam(Vector3(-1.7, 0.72, z), Vector3(1.3, 0.72, z), 0.07, 0.05)
	for x: float in [-1.2, 1.0]:
		m.beam(Vector3(x, 0.66, -0.75), Vector3(x, 0.66, 0.75), 0.09, 0.09, Masonry.OAK, Vector3.UP)
		for z: float in [-0.62, 0.62]:
			m.beam(Vector3(x - 0.18, -0.1, z), Vector3(x, 0.66, z), 0.07, 0.07)
			m.beam(Vector3(x + 0.18, -0.1, z), Vector3(x, 0.66, z), 0.07, 0.07)


## A rack where split fish dry in the wind, tied in pairs over poles.
static func fish_rack(m: Masonry) -> void:
	for x: float in [-1.9, 0.0, 1.9]:
		for z: float in [-1.0, 1.0]:
			m.limb(Vector3(x, -0.3, z), Vector3(x + 0.05, 2.75, -z * 0.12), 0.07, 0.05, 6, Masonry.OAK)
		m.limb(Vector3(x, 1.25, -0.62), Vector3(x, 1.25, 0.62), 0.045, 0.045, 5, Masonry.OAK)
		m.limb(Vector3(x, 1.95, -0.36), Vector3(x, 1.95, 0.36), 0.045, 0.045, 5, Masonry.OAK)
	for at: Vector2 in [Vector2(1.30, -0.5), Vector2(1.30, 0.5), Vector2(1.30, 0.0), Vector2(2.0, -0.26), Vector2(2.0, 0.26), Vector2(2.6, 0.0)]:
		m.limb(Vector3(-2.2, at.x, at.y), Vector3(2.2, at.x, at.y), 0.035, 0.03, 5, Masonry.OAK)
		var x := -2.05
		while x < 2.05:
			for side: float in [-1.0, 1.0]:
				var long := m.random(0.42, 0.60)
				var lean := m.random(-0.12, 0.12)
				var wide := m.random(0.07, 0.10)
				var tone := m.random(0.75, 1.1)
				var top := Vector3(x, at.x, at.y + side * 0.03)
				var low := top + Vector3(lean * 0.3, -long, side * 0.05)
				var mid := top.lerp(low, 0.62)
				# A narrow tail over the pole, a broad shoulder, and no head.
				var fish: Array[Vector3] = [top + Vector3(-0.02, 0.03, 0), top + Vector3(0.02, 0.03, 0), mid + Vector3(wide, 0, side * 0.02), low + Vector3(wide * 0.6, 0, 0), low - Vector3(wide * 0.6, 0, 0), mid + Vector3(-wide, 0, side * 0.02)]
				var uvs: Array[Vector2] = []
				for p in fish:
					uvs.append(Vector2(p.x, p.y))
				for turn: float in [-1.0, 1.0]:
					m.face(fish, uvs, Vector3(0, 0, turn), Masonry.CANVAS, Color(0.56, 0.51, 0.43) * tone)
			x += m.random(0.15, 0.20)


## Poles for drying nets. The net itself is drawn by net().
static func net_poles(m: Masonry) -> void:
	for x: float in [-2.0, 0.0, 2.0]:
		m.limb(Vector3(x, -0.3, 0), Vector3(x + m.random(-0.06, 0.06), 1.85, 0), 0.06, 0.045, 6, Masonry.OAK)
	m.limb(Vector3(-2.2, 1.78, 0), Vector3(2.2, 1.80, 0), 0.04, 0.035, 5, Masonry.OAK)
	# Cork floats along the edge, and a heap on the ground.
	for i in 11:
		m.block(Vector3(0.13, 0.07, 0.09), Transform3D(Basis(Vector3.BACK, m.random(-0.4, 0.4)), Vector3(-2.0 + i * 0.4, 1.70 - 0.06 * sin(i * 1.7), 0.06)), Masonry.BARK, Color(1.2, 1.0, 0.8))


static func net(m: Masonry) -> void:
	var rows: Array = []
	for r in 7:
		var row: Array[Vector3] = []
		for i in 15:
			var x := lerpf(-2.05, 2.05, i / 14.0)
			var drop := r / 6.0
			var sag := 0.10 * absf(sin((x + 2.0) * PI / 2)) * (1.0 - drop * 0.4)
			row.append(Vector3(x, lerpf(1.80, 0.04, drop) - sag, 0.04 + drop * drop * 0.55 + sin(x * 5.0 + r) * 0.05 * drop))
		rows.append(row)
	m.sheet(rows, Masonry.NETTING, Color(1.05, 0.95, 0.85))


## Wicker pots for lobsters, with a coil of rope.
static func creels(m: Masonry) -> void:
	for i in 5:
		var at: Vector3 = [Vector3(-0.45, 0, 0.1), Vector3(0.18, 0, -0.12), Vector3(0.72, 0, 0.18), Vector3(-0.10, 0.40, 0.02), Vector3(0.48, 0.40, 0.05)][i]
		var tint := Color.WHITE.darkened(m.random(0, 0.35))
		for k in 7:
			var a := k * TAU / 7
			var b := (k + 1) * TAU / 7
			for y: float in [0.03, 0.15, 0.27]:
				var wide := 0.27 - y * 0.25
				m.limb(at + Vector3(cos(a) * wide, y, sin(a) * wide), at + Vector3(cos(b) * wide, y, sin(b) * wide), 0.014, 0.014, 4, Masonry.OAK, tint)
			m.limb(at + Vector3(cos(a) * 0.27, 0.0, sin(a) * 0.27), at + Vector3(cos(a) * 0.17, 0.33, sin(a) * 0.17), 0.013, 0.013, 4, Masonry.OAK, tint)
			m.limb(at + Vector3(cos(a) * 0.17, 0.33, sin(a) * 0.17), at + Vector3(cos(a) * 0.06, 0.38, sin(a) * 0.06), 0.013, 0.013, 4, Masonry.OAK, tint)
	for i in 14:
		var a := i * TAU / 7
		m.limb(Vector3(-0.95 + cos(a) * 0.17, 0.04 + i * 0.008, 0.25 + sin(a) * 0.17), Vector3(-0.95 + cos(a + TAU / 7) * 0.17, 0.05 + i * 0.008, 0.25 + sin(a + TAU / 7) * 0.17), 0.022, 0.022, 4, Masonry.THATCH)


## Cut peat, stacked like bricks to dry, with a rounded top.
static func peat(m: Masonry) -> void:
	for row in 6:
		var half := 1.15 - row * 0.09
		for z: float in [-1.0, 1.0]:
			var x := -half + m.random(0, 0.15)
			while x < half:
				var long := m.random(0.22, 0.32)
				m.block(Vector3(long, 0.14, 0.36), Transform3D(Basis(Vector3.RIGHT, z * 0.12) * Basis(Vector3.UP, m.random(-0.1, 0.1)), Vector3(x, 0.07 + row * 0.15, z * (0.34 - row * 0.045))), Masonry.EARTH, Color(0.40, 0.33, 0.28) * m.random(0.75, 1.15))
				x += long + 0.02


## Split logs between two posts.
static func woodpile(m: Masonry) -> void:
	for x: float in [-1.15, 1.15]:
		m.beam(Vector3(x, -0.2, 0), Vector3(x, 1.15, 0), 0.10, 0.10)
	for row in 7:
		for i in 12:
			var x := -1.02 + i * 0.185 + (row % 2) * 0.08 - 0.02
			var round := m.random(0.07, 0.092)
			var at := Vector3(x, 0.08 + row * 0.15, m.random(-0.04, 0.04))
			var near := at + Vector3(0, 0, 0.32)
			var far := at - Vector3(0, 0, 0.32)
			m.limb(far, near, round, round * m.random(0.92, 1.0), 8, Masonry.BARK)
			m.log_end(round, Transform3D(Basis(Vector3.UP, m.random(-0.08, 0.08)), near))
			m.log_end(round, Transform3D(Basis(Vector3.UP, PI), far))


## The ribs and jaw of something very large.
static func bones(m: Masonry) -> void:
	var bone := Color(0.80, 0.76, 0.66)
	for i in 6:
		var x := -1.7 + i * 0.68
		var tall := 1.55 - absf(i - 2.2) * 0.20
		for side: float in [-1.0, 1.0]:
			if (i + int(side)) % 5 == 0:
				continue
			var before := Vector3(x, -0.05, side * 0.12)
			for k in range(1, 7):
				var a := k / 6.0 * PI * 0.72
				var next := Vector3(x + k * 0.03, tall * sin(a) * 0.95, side * (0.12 + (1.0 - cos(a)) * 0.52))
				m.limb(before, next, 0.075 - k * 0.007, 0.068 - k * 0.007, 6, Masonry.CANVAS, bone)
				before = next
		m.boulder(Vector3(0.38, 0.26, 0.30), Vector3(x, 0.06, 0), Masonry.CANVAS, bone * 0.92)


## A weathered trunk, thrown up by the sea.
static func driftwood(m: Masonry) -> void:
	var grey := Color(1.35, 1.32, 1.25)
	m.limb(Vector3(-1.6, 0.22, 0), Vector3(0.2, 0.26, 0.12), 0.24, 0.20, 9, Masonry.OAK, grey)
	m.limb(Vector3(0.2, 0.26, 0.12), Vector3(1.7, 0.42, -0.1), 0.20, 0.10, 9, Masonry.OAK, grey)
	for i in 6:
		var turn := i * 1.05
		m.limb(Vector3(-1.5, 0.24, 0), Vector3(-2.0 - m.random(0, 0.2), 0.30 + sin(turn) * 0.55, cos(turn) * 0.6), 0.11, 0.02, 6, Masonry.OAK, grey)
	m.limb(Vector3(0.7, 0.32, 0.05), Vector3(1.2, 0.95, 0.35), 0.07, 0.02, 6, Masonry.OAK, grey)


## Boards of a jetty across x, on piles that reach down to the sea bed.
static func jetty(m: Masonry, length: float) -> void:
	for k in 9:
		var x := (k - 4.0) * length / 9
		m.beam(Vector3(x, 0.0, -1.0 - m.random(0, 0.12)), Vector3(x, 0.0, 1.0 + m.random(0, 0.12)), length / 9 - 0.03, 0.07, Masonry.BOARDS, Vector3.UP)
	for z: float in [-0.75, 0.75]:
		m.beam(Vector3(-length / 2, -0.12, z), Vector3(length / 2, -0.12, z), 0.15, 0.16)
		m.limb(Vector3(length / 2 - 0.3, -3.2, z * 1.25), Vector3(length / 2 - 0.3, 0.55 if z > 0.0 else 0.05, z * 1.25), 0.12, 0.11, 8, Masonry.OAK, Color(0.7, 0.7, 0.66))


## A stone carved with a serpent, whose band of runes is picked out in red.
static func rune_stone(m: Masonry) -> void:
	m.boulder(Vector3(1.25, 4.4, 0.55), Vector3(0, 0.25, 0), Masonry.ROCK)
	var red := Color(0.42, 0.09, 0.06)
	for side: float in [-1.0, 1.0]:
		var before := Vector3.INF
		for i in 34:
			var t := i / 33.0
			var a := t * TAU * 1.55 - 1.3
			var wide := 0.36 - t * 0.17
			var p := Vector3(cos(a) * wide, 1.25 + sin(a) * (0.68 - t * 0.28), side * 0.255)
			if before != Vector3.INF:
				m.limb(before, p, 0.028, 0.028, 5, Masonry.CANVAS, red)
				if i % 2 == 0:
					m.block(Vector3(0.02, 0.10, 0.04), Transform3D(Basis(Vector3.BACK, a + 0.4), p + Vector3(0, 0, side * 0.012)), Masonry.CANVAS, red)
			before = p


## A Scots pine: a bare red trunk and a few layers of branches near the top.
static func pine_trunk(m: Masonry) -> void:
	m.limb(Vector3(0, -0.4, 0), Vector3(0.02, 0.4, 0), 0.34, 0.21)
	m.limb(Vector3(0.02, 0.4, 0), Vector3(0.10, 3.0, 0.05), 0.21, 0.15, 8, Masonry.BARK, Color(1.15, 0.92, 0.78))
	m.limb(Vector3(0.10, 3.0, 0.05), Vector3(0.0, 6.4, 0.0), 0.15, 0.04, 8, Masonry.BARK, Color(1.35, 0.95, 0.72))
	for i in 5:
		var a := i * 2.4
		m.limb(Vector3(0.06, 1.5 + i * 0.3, 0.03), Vector3(0.06 + cos(a) * m.random(0.25, 0.5), 1.55 + i * 0.3, 0.03 + sin(a) * 0.4), 0.04, 0.015, 5)


static func pine_crown(m: Masonry) -> void:
	for tier in 7:
		var y := 2.5 + tier * 0.60
		var wide := 1.75 - tier * 0.20
		var count := 9 - tier
		for i in count:
			var turn := i * TAU / count + tier * 0.7 + m.random(-0.2, 0.2)
			var out := Vector3(cos(turn), 0, sin(turn))
			var reach := wide * m.random(0.85, 1.12)
			var from := Vector3(0.05, y, 0.03)
			var to := from + out * reach + Vector3.UP * m.random(-0.28, 0.05)
			_branch(m, from, to, reach * 0.60, m.random(0.75, 1.05))
	_branch(m, Vector3(0, 6.0, 0), Vector3(0.05, 7.2, 0), 0.5, 1.0)


## Two crossed cards of needles, from the trunk to the tip.
static func _branch(m: Masonry, from: Vector3, to: Vector3, wide: float, light: float) -> void:
	var along := (to - from).normalized()
	var side := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	for tilt: float in [-0.45, 0.45]:
		var across := side.rotated(along, tilt) * wide
		var normal := (Vector3.UP + along * 0.35).normalized()
		var corners := [[from - across, Vector2(0, 0)], [to - across, Vector2(1, 0)], [to + across, Vector2(1, 1)], [from - across, Vector2(0, 0)], [to + across, Vector2(1, 1)], [from + across, Vector2(0, 1)]]
		for corner: Array in corners:
			m.add_corner(corner[0], normal, corner[1], Masonry.PINE, Color(light, light, light))


## A clump of heather, or of sedge.
static func heath(m: Masonry, sedge: bool) -> void:
	for i in 5 if sedge else 6:
		var at := Vector3(m.random(-0.22, 0.22), -0.03, m.random(-0.22, 0.22))
		m.tuft(at, m.random(0.35, 0.60) if sedge else m.random(0.18, 0.32), 0.24 if sedge else 0.20, Masonry.DRY_GRASS if sedge else Masonry.HEATHER, Color(1.05, 0.95, 0.75) if sedge else Color(1.15, 1.0, 1.15), 5 if sedge else 6)


## A cairn, piled up by travellers.
static func cairn(m: Masonry) -> void:
	for i in 26:
		var up := pow(m.random(0, 1), 1.4)
		var a := m.random(0, TAU)
		var out := (1.0 - up) * 0.75
		m.boulder(Vector3(m.random(0.3, 0.5), m.random(0.2, 0.3), m.random(0.3, 0.45)), Vector3(cos(a) * out, 0.08 + up * 1.25, sin(a) * out), Masonry.ROCK)

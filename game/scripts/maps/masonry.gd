class_name Masonry
extends RefCounted
## Builds the visible shape of scenery from boxes, beams and cards, each made
## of one painted material. A finished shape is a single mesh, and every piece
## with the same name shares it, so scenery is cheap to draw.

## In the order of LAYERS in art/scenery/paint_scenery.py.
enum { PLASTER, OAK, RUBBLE, BOARDS, TILES, GRASS, EARTH, ROCK, BARK, LEAVES, FLAGS, DRY_GRASS,
		COBBLES, BRICK, ASHLAR, CANVAS, TURF, THATCH, SNOW, SAND, SHINGLE, PINE, HEATHER, NETTING,
		WEATHERED, OLD_THATCH, DRY_SAND }
## Those with holes in them, which are drawn on cards and never break into lumps.
const OPENWORK := [LEAVES, PINE, NETTING]
## The shaders of ice and water, which are see-through and drawn before all else that is.
const WATERS: Array[String] = ["ice", "sea", "water"]

## Metres covered by one repeat of a building material.
const METRES := 2.0
## How many shapes of rubble there are of each material.
const CHIPS := 5

static var _meshes := {}
static var _materials := {}

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _uvs := PackedVector2Array()
var _layers := PackedVector2Array()
var _tints := PackedColorArray()
var _rng := RandomNumberGenerator.new()


## The mesh with this name, made by `build` the first time it is asked for.
static func shape(named: String, build: Callable) -> ArrayMesh:
	if named not in _meshes:
		var masonry := Masonry.new()
		masonry._rng.seed = hash(named)
		build.call(masonry)
		_meshes[named] = masonry._finish()
	return _meshes[named]


## `kind` is the name of a shader: scenery, foliage or ground.
static func material(kind: String) -> ShaderMaterial:
	if kind not in _materials:
		var made := ShaderMaterial.new()
		made.shader = load("res://shaders/%s.gdshader" % kind)
		made.set_shader_parameter("colour_map", load("res://models/scenery/scenery_colour.webp"))
		made.set_shader_parameter("surface_map", load("res://models/scenery/scenery_surface.webp"))
		if kind in WATERS:
			# Godot sorts see-through things by their middles, so a whole pool could be
			# drawn after a mark in it, and hide it.
			made.render_priority = -1
		_materials[kind] = made
	return _materials[kind]


func _finish() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_TEX_UV2] = _layers
	arrays[Mesh.ARRAY_COLOR] = _tints
	# Triangles that meet share their corners, which are then worked out once.
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays)
	tool.index()
	var mesh := tool.commit()
	# Shadows need nothing but the outline.
	var bare := []
	bare.resize(Mesh.ARRAY_MAX)
	bare[Mesh.ARRAY_VERTEX] = _vertices
	tool.clear()
	tool.create_from_arrays(bare)
	tool.index()
	mesh.shadow_mesh = tool.commit()
	# What it breaks into: an equal share of each material it is made of.
	var broken := PackedInt32Array()
	for at in _layers:
		var layer := int(at.x)
		if layer not in OPENWORK and layer != CANVAS and layer not in broken:
			broken.append(layer)
	mesh.set_meta("broken", broken)
	return mesh


## A piece of rubble: a splinter if the material is wood, or else a lump. No two of
## the `CHIPS` shapes of each material are alike.
static func chip(layer: int, which := 0) -> ArrayMesh:
	return shape("chip %d %d" % [layer, which], func(m: Masonry) -> void:
		var size := Vector3(0.47, 0.27, 0.39)
		match layer:
			OAK: size = Vector3(0.85, 0.13, 0.13)
			BARK: size = Vector3(0.60, 0.13, 0.13)
			BOARDS, WEATHERED: size = Vector3(0.70, 0.04, 0.22)
			TILES: size = Vector3(0.30, 0.03, 0.24)
			PLASTER: size = Vector3(0.38, 0.06, 0.30)
			BRICK: size = Vector3(0.28, 0.10, 0.16)
		if layer in [OAK, BARK, BOARDS, WEATHERED]:
			m.splinter(size, layer)
		else:
			m.shard(size, layer))


func random(from: float, to: float) -> float:
	return _rng.randf_range(from, to)


## A flat face. Corners go round the edge, starting anywhere, in either direction.
func face(corners: Array[Vector3], uvs: Array[Vector2], normal: Vector3, layer: int, tint := Color.WHITE) -> void:
	for i in range(1, corners.size() - 1):
		var order := [0, i, i + 1]
		if (corners[i + 1] - corners[0]).cross(corners[i] - corners[0]).dot(normal) < 0.0:
			order = [0, i + 1, i]
		for k: int in order:
			add_corner(corners[k], normal, uvs[k], layer, tint)


## An upright face along x, whose material lines up with its neighbours'. It looks
## the way that its z lies from the middle.
func flat_wall(corners: Array[Vector3], layer: int, tint := Color.WHITE) -> void:
	var uvs: Array[Vector2] = []
	for corner in corners:
		uvs.append(Vector2(corner.x, -corner.y) / METRES)
	face(corners, uvs, Vector3(0, 0, signf(corners[0].z)), layer, tint)


## One corner of a triangle. Every three make one.
func add_corner(at: Vector3, normal: Vector3, uv: Vector2, layer: int, tint: Color) -> void:
	_vertices.append(at)
	_normals.append(normal)
	_uvs.append(uv)
	_layers.append(Vector2(layer, 0))
	# Cloth is dyed: its tint is a real colour. Other tints only lighten or darken.
	_tints.append(tint.srgb_to_linear() if layer == CANVAS else tint)


## A box whose material lines up with its neighbours: courses of stone run on
## from one wall section to the next.
func box(size: Vector3, at: Vector3, layer: int, tint := Color.WHITE) -> void:
	_box(size, Transform3D(Basis(), at), layer, tint, false)


## A timber from one point to another. The grain runs along it. Sizes vary by a
## hair, so that timbers which overlap don't flicker.
func beam(from: Vector3, to: Vector3, width: float, depth: float, layer := OAK, facing := Vector3.BACK) -> void:
	var x := (to - from).normalized()
	var y := facing.cross(x).normalized()
	var tint := Color.WHITE.darkened(random(0.0, 0.22))
	var size := Vector3(from.distance_to(to), width + random(0, 0.006), depth + random(0, 0.006))
	_box(size, Transform3D(Basis(x, y, x.cross(y)), (from + to) / 2.0), layer, tint, true)


## A board cleft and hewn by hand: its edges wander, and it is never quite
## straight. The weather has worked on it from `foot`, the colour of its lower
## end, to `head`.
func hewn(from: Vector3, to: Vector3, width: float, depth: float, facing: Vector3, foot := Color.WHITE, head := Color.WHITE) -> void:
	const LENGTHS := 4
	var along := (to - from).normalized()
	var across := facing.cross(along).normalized()
	var out := along.cross(across)
	var shift := Vector2(random(0, 1), random(0, 1))
	var tone := random(0.72, 1.12)
	var bow := random(-0.012, 0.012)
	var taper := random(-0.10, 0.10)
	var rings := []
	for i in LENGTHS + 1:
		var t := i / float(LENGTHS)
		var half := width / 2 * (1.0 + taper * (t - 0.5))
		var middle := from.lerp(to, t) + out * bow * sin(PI * t)
		var left := middle - across * (half + random(-0.012, 0.008))
		var right := middle + across * (half + random(-0.012, 0.008))
		rings.append([left + out * depth / 2, right + out * depth / 2, right - out * depth / 2, left - out * depth / 2])
	var reach := from.distance_to(to) / METRES
	for side in 4:
		var normal: Vector3 = [out, across, -out, -across][side]
		var wide := width if side % 2 == 0 else depth
		for i in LENGTHS:
			var quad := []
			for corner: Vector2i in [Vector2i(i, 0), Vector2i(i, 1), Vector2i(i + 1, 1), Vector2i(i + 1, 0)]:
				var t := corner.x / float(LENGTHS)
				quad.append([rings[corner.x][(side + corner.y) % 4], Vector2(t * reach, (corner.y + side) * wide / METRES) + shift, foot.lerp(head, smoothstep(0.0, 1.0, t)) * tone])
			var order := [0, 1, 2, 0, 2, 3]
			if (quad[2][0] - quad[0][0]).cross(quad[1][0] - quad[0][0]).dot(normal) < 0.0:
				order = [0, 2, 1, 0, 3, 2]
			for k: int in order:
				add_corner(quad[k][0], normal, quad[k][1], WEATHERED, quad[k][2])
	for end in 2:
		var ring: Array = rings[end * LENGTHS]
		var corners: Array[Vector3] = [ring[0], ring[1], ring[2], ring[3]]
		var uvs: Array[Vector2] = [shift, shift + Vector2(0, width / METRES), shift + Vector2(depth / METRES, width / METRES), shift + Vector2(depth / METRES, 0)]
		face(corners, uvs, along if end else -along, WEATHERED, (head if end else foot) * tone * 0.7)


## Fills the space above an arch, up to a level top, and lines the curve with
## a ring of stones. `spring` is where the curve begins, half the width away.
func arch(half: float, spring: float, top: float, thick: float, layer: int) -> void:
	const STEPS := 12
	const RING := 0.15
	var curve: Array[Vector3] = []
	for i in STEPS + 1:
		var a := PI * i / STEPS
		curve.append(Vector3(-cos(a) * half, spring + sin(a) * (top - spring - RING), 0))
	for i in STEPS:
		var a := curve[i]
		var b := curve[i + 1]
		for z: float in [-thick / 2, thick / 2]:
			var corners: Array[Vector3] = [Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(b.x, top, z), Vector3(a.x, top, z)]
			var uvs: Array[Vector2] = []
			for at in corners:
				uvs.append(Vector2(at.x, -at.y) / METRES)
			face(corners, uvs, Vector3(0, 0, signf(z)), layer)
		# Every other stone stands forward a little, so the ring reads as separate stones.
		var out := (b - a).cross(Vector3.BACK).normalized() * -RING / 2
		var tint := Color.WHITE.darkened(random(0.0, 0.18))
		var x := (b - a).normalized()
		_box(Vector3(a.distance_to(b) + 0.02, RING, thick + 0.05 + (i % 2) * 0.02), Transform3D(Basis(x, Vector3.BACK.cross(x), Vector3.BACK), (a + b) / 2 + out), layer, tint, true)


## A flat disc facing `at`'s z axis.
func disc(radius: float, at: Transform3D, layer: int, tint := Color.WHITE) -> void:
	var corners: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	for i in 24:
		var p := Vector2.from_angle(i * TAU / 24) * radius
		corners.append(at * Vector3(p.x, p.y, 0))
		uvs.append(p / METRES)
	face(corners, uvs, at.basis.z.normalized(), layer, tint)


## The sawn end of a log, facing `at`'s z axis. The grain of a board is bent
## round the middle to make its rings, inside a rim of bark.
func log_end(radius: float, at: Transform3D, sides := 8) -> void:
	# From one side of a single board to the other, so that no gap crosses it.
	const BOARDS_ACROSS := 9.0
	var board := floorf(random(0, BOARDS_ACROSS))
	var start := random(0, 1)
	var tint := Color.WHITE.darkened(random(0.0, 0.3))
	var normal := at.basis.z.normalized()
	var heart := Vector2(random(-0.2, 0.2), random(-0.2, 0.2)) * radius
	for i in sides:
		var a := Vector2.from_angle(i * TAU / sides)
		var b := Vector2.from_angle((i + 1) * TAU / sides)
		# There and back again, so that the ends of the rings meet.
		var u := [start + absf(i - sides / 2.0) / sides, start + absf(i + 1 - sides / 2.0) / sides]
		var ring := func(p: Vector2, along: float, out: float, colour: Color, layer: int) -> Array:
			return [at * Vector3(p.x, p.y, 0), Vector2(along, (board + lerpf(0.16, 0.86, out)) / BOARDS_ACROSS), layer, colour]
		var wood := radius * 0.86
		var core := tint.darkened(0.35)
		var corners := [ring.call(heart, u[0], 0.0, core, BOARDS), ring.call(b * wood, u[1], 1.0, tint, BOARDS), ring.call(a * wood, u[0], 1.0, tint, BOARDS)]
		for k: Vector3 in [Vector3(0, 0, wood), Vector3(1, 1, wood), Vector3(1, 1, radius), Vector3(0, 0, wood), Vector3(1, 1, radius), Vector3(0, 0, radius)]:
			corners.append(ring.call((b if k.x > 0.0 else a) * k.z, u[int(k.y)], k.z / radius, Color(0.55, 0.55, 0.55), BARK))
		for t in range(0, corners.size(), 3):
			var turn: Array = corners.slice(t, t + 3)
			if (turn[2][0] - turn[0][0]).cross(turn[1][0] - turn[0][0]).dot(normal) < 0.0:
				turn.reverse()
			for corner: Array in turn:
				add_corner(corner[0], normal, corner[1], corner[2], corner[3])


## A box set at any angle, with its own patch of the material.
func block(size: Vector3, at: Transform3D, layer: int, tint := Color.WHITE) -> void:
	_box(size, at, layer, tint, true)


func _box(size: Vector3, at: Transform3D, layer: int, tint: Color, loose: bool) -> void:
	var shift := Vector2(random(0, 1), random(0, 1)) if loose else Vector2.ZERO
	var half := size / 2.0
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			# Across and down the face, with U along x wherever it can be.
			var u := 2 if axis == 0 else 0
			var v := 1 if axis != 1 else 2
			var corners: Array[Vector3] = []
			var uvs: Array[Vector2] = []
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3.ZERO
				p[axis] = half[axis] * side
				p[u] = half[u] * corner.x
				p[v] = half[v] * corner.y
				corners.append(at * p)
				var on := p if loose else at * p
				uvs.append(Vector2(on[u], -on[v] if v == 1 else on[v]) / METRES + shift)
			var normal := Vector3.ZERO
			normal[axis] = side
			face(corners, uvs, at.basis * normal, layer, tint)


## A round, tapering limb. Bark runs along it.
func limb(from: Vector3, to: Vector3, start: float, end: float, sides := 8, layer := BARK, tint := Color.WHITE) -> void:
	var along := (to - from).normalized()
	var across := along.cross(Vector3.RIGHT if absf(along.x) < 0.8 else Vector3.UP).normalized()
	var other := along.cross(across)
	var length := from.distance_to(to) / METRES
	var shift := random(0, 1)
	for i in sides:
		var quad := []
		for corner: Vector2 in [Vector2(i, 0), Vector2(i + 1, 0), Vector2(i + 1, 1), Vector2(i, 1)]:
			var turn := corner.x * TAU / sides
			var out := across * cos(turn) + other * sin(turn)
			var at := from.lerp(to, corner.y) + out * lerpf(start, end, corner.y)
			quad.append([at, out, Vector2(corner.y * length + shift, corner.x / sides)])
		var order := [0, 1, 2, 0, 2, 3]
		if (quad[2][0] - quad[0][0]).cross(quad[1][0] - quad[0][0]).dot(quad[0][1]) < 0.0:
			order = [0, 2, 1, 0, 3, 2]
		for k: int in order:
			add_corner(quad[k][0], quad[k][1], quad[k][2], layer, tint)


## A length of an upright round tower, with smooth sides and level courses. The
## courses are measured from the piece's own foot, so they run on upwards.
func drum(low: float, high: float, from: float, to: float, layer: int, tint := Color.WHITE, sides := 20, middle := Vector3.ZERO) -> void:
	# A whole number of repeats, so that the courses join up behind.
	var around := roundf(TAU * maxf(low, high) / METRES)
	var lean := (low - high) / (to - from)
	for i in sides:
		var quad := []
		for corner: Vector2 in [Vector2(i, 0), Vector2(i + 1, 0), Vector2(i + 1, 1), Vector2(i, 1)]:
			var out := Vector3(cos(corner.x * TAU / sides), 0, sin(corner.x * TAU / sides))
			var y := lerpf(from, to, corner.y)
			quad.append([middle + out * lerpf(low, high, corner.y) + Vector3.UP * y, (out + Vector3.UP * lean).normalized(), Vector2(corner.x / sides * around, -y / METRES)])
		for k: int in [0, 1, 2, 0, 2, 3]:
			add_corner(quad[k][0], quad[k][1], quad[k][2], layer, tint)


## A curved surface through rows of points, all of the same length. The material's
## U runs along each row and its V from row to row. It faces the side from which
## the first row is at the top and points run from left to right, or both sides.
func sheet(rows: Array, layer: int, tint := Color.WHITE, both := false, shift := Vector2.ZERO) -> void:
	var across: int = rows[0].size()
	var normals: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	var down := 0.0
	for r in rows.size():
		var along := 0.0
		if r > 0:
			down += rows[r][across / 2].distance_to(rows[r - 1][across / 2])
		for i in across:
			if i > 0:
				along += rows[r][i].distance_to(rows[r][i - 1])
			var right: Vector3 = rows[r][mini(i + 1, across - 1)] - rows[r][maxi(i - 1, 0)]
			var below: Vector3 = rows[mini(r + 1, rows.size() - 1)][i] - rows[maxi(r - 1, 0)][i]
			normals.append(below.cross(right).normalized())
			uvs.append(Vector2(along, down) / METRES + shift)
	for side: float in ([1.0, -1.0] if both else [1.0]):
		for r in rows.size() - 1:
			for i in across - 1:
				var order := [[r, i], [r, i + 1], [r + 1, i + 1], [r, i], [r + 1, i + 1], [r + 1, i]]
				if side < 0.0:
					order.reverse()
				for k: Array in order:
					add_corner(rows[k[0]][k[1]], normals[k[0] * across + k[1]] * side, uvs[k[0] * across + k[1]], layer, tint)


## A tuft of grass, sedge or heather: thin blades that lean outwards.
func tuft(at: Vector3, tall: float, spread: float, layer: int, tint := Color.WHITE, blades := 6) -> void:
	for i in blades:
		var turn := i * 2.4 + random(-0.5, 0.5)
		var out := Vector3(cos(turn), 0, sin(turn))
		var side := out.cross(Vector3.UP) * tall * random(0.05, 0.09)
		var foot := at + out * spread * random(0.0, 0.4)
		var tip := at + out * spread * random(0.6, 1.3) + Vector3.UP * tall * random(0.6, 1.1)
		var uv := Vector2(random(0, 1), random(0, 1))
		for k: Array in [[foot - side, 0.0], [tip, 1.0], [foot + side, 0.0], [foot - side, 0.0], [foot + side, 0.0], [tip, 1.0]]:
			# Lit from above, like the ground it grows from.
			add_corner(k[0], (Vector3.UP + out * 0.4).normalized(), uv + Vector2(0.02, 0.05) * k[1], layer, tint * lerpf(0.65, 1.1, k[1]))


## Part of a thick wall that stands along x. It fills the space between two
## heights and is widest at the foot. The outside is at `out` times z.
func bank(from: float, to: float, low: float, high: float, inner: float, foot: float, head: float, tall: float, out: float, layer: int, tint := Color.WHITE) -> void:
	var outside := func(y: float) -> float:
		var t := clampf(y / tall, 0.0, 1.0)
		return lerpf(foot, head, t) + sin(t * PI) * 0.05
	const ROWS := 4
	var face_out: Array = []
	for r in ROWS + 1:
		var y := lerpf(high, low, float(r) / ROWS)
		var row: Array[Vector3] = [Vector3(from, y, out * outside.call(y)), Vector3(to, y, out * outside.call(y))]
		if out < 0.0:
			row.reverse()
		face_out.append(row)
	# Measured from the wall's own corner, so that courses run on.
	sheet(face_out, layer, tint, false, Vector2((from if out > 0.0 else -to) / METRES, -high / METRES))
	var z := out * inner
	var flat := func(corners: Array[Vector3], normal: Vector3, u: int, v: int) -> void:
		var uvs: Array[Vector2] = []
		for corner in corners:
			uvs.append(Vector2(corner[u], -corner[v]) / METRES)
		face(corners, uvs, normal, layer, tint)
	flat.call([Vector3(from, low, z), Vector3(to, low, z), Vector3(to, high, z), Vector3(from, high, z)] as Array[Vector3], Vector3(0, 0, -out), 0, 1)
	flat.call([Vector3(from, high, z), Vector3(to, high, z), Vector3(to, high, out * outside.call(high)), Vector3(from, high, out * outside.call(high))] as Array[Vector3], Vector3.UP, 0, 2)
	flat.call([Vector3(from, low, z), Vector3(to, low, z), Vector3(to, low, out * outside.call(low)), Vector3(from, low, out * outside.call(low))] as Array[Vector3], Vector3.DOWN, 0, 2)
	for x: float in [from, to]:
		flat.call([Vector3(x, low, z), Vector3(x, high, z), Vector3(x, high, out * outside.call(high)), Vector3(x, low, out * outside.call(low))] as Array[Vector3], Vector3.LEFT if x == from else Vector3.RIGHT, 2, 1)


## A square of leaves facing `out`, but lit as part of a crown around `centre`.
func card(at: Vector3, out: Vector3, size: float, centre: Vector3, tint: Color, layer := LEAVES) -> void:
	var across := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized().rotated(out, random(0, TAU))
	var up := out.cross(across)
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for corner: Vector2 in corners:
		var p := at + (across * corner.x + up * corner.y) * size / 2.0
		add_corner(p, (p - centre).normalized(), corner / 2.0 + Vector2(0.5, 0.5), layer, tint)


## A rounded, lumpy stone that nearly fills a box of this size.
func boulder(size: Vector3, at: Vector3, layer: int, tint := Color.WHITE) -> void:
	var rings := 9
	var sides := 14
	var lumps: Array[Vector4] = []
	for i in 7:
		var out := Vector3(random(-1, 1), random(-1, 1), random(-1, 1)).normalized()
		lumps.append(Vector4(out.x, out.y, out.z, random(0.62, 0.95)))
	var points: Array[Vector3] = []
	for r in rings + 1:
		for s in sides:
			var a := PI * r / rings
			var b := TAU * s / sides
			var out := Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b))
			# Between a ball and a box, with flat faces split off it.
			var reach := 1.0 / pow(pow(absf(out.x), 4) + pow(absf(out.y), 4) + pow(absf(out.z), 4), 0.25)
			for lump in lumps:
				var facing := out.dot(Vector3(lump.x, lump.y, lump.z))
				if facing > 0.01:
					reach = minf(reach, lump.w * 1.25 / facing)
			points.append(at + out * reach * size / 2.0)
	var smooth: Array[Vector3] = []
	smooth.resize(points.size())
	var triangles: Array[PackedInt32Array] = []
	for r in rings:
		for s in sides:
			var a := r * sides + s
			var b := r * sides + (s + 1) % sides
			for t: PackedInt32Array in [PackedInt32Array([a, b, b + sides]), PackedInt32Array([a, b + sides, a + sides])]:
				var normal := (points[t[2]] - points[t[0]]).cross(points[t[1]] - points[t[0]])
				if normal.length() < 0.00001:
					continue
				if normal.dot(points[t[0]] + points[t[1]] + points[t[2]] - at * 3.0) < 0.0:
					t = PackedInt32Array([t[0], t[2], t[1]])
					normal = -normal
				triangles.append(t)
				for k in t:
					smooth[k] += normal
	# The points at the poles coincide, so they share a direction.
	for s in sides:
		smooth[s] = Vector3.UP
		smooth[rings * sides + s] = Vector3.DOWN
	for t in triangles:
		var n := (smooth[t[0]] + smooth[t[1]] + smooth[t[2]]).abs()
		var axis := n.max_axis_index()
		for k in t:
			var p := points[k]
			var uv := Vector2(p.z, -p.y) if axis == 0 else (Vector2(p.x, p.z) if axis == 1 else Vector2(p.x, -p.y))
			add_corner(p, smooth[k].normalized(), uv / METRES, layer, tint)


## A broken lump that nearly fills a box of this size, with sharp edges and a
## crooked outline.
func shard(size: Vector3, layer: int) -> void:
	const SIDES := 7
	var outline := PackedVector2Array()
	for i in SIDES:
		outline.append(Vector2.from_angle((i + random(-0.32, 0.32)) * TAU / SIDES) * random(0.72, 1.12))
	var rings := []
	# Each layer up is narrower or wider than the last, and slides to one side.
	for level: Vector2 in [Vector2(-1.0, 0.68), Vector2(-0.35, 1.0), Vector2(0.4, 0.92), Vector2(1.0, 0.55)]:
		var ring: Array[Vector3] = []
		var slide := Vector2(random(-0.12, 0.12), random(-0.12, 0.12))
		for p in outline:
			var out := p * level.y * random(0.86, 1.12) + slide
			ring.append(Vector3(out.x, level.x + random(-0.22, 0.22), out.y) * size / 2.0)
		rings.append(ring)
	_facets(rings, layer)


## A length of wood torn from a longer one along x: uneven, a little bent, and
## with ragged ends.
func splinter(size: Vector3, layer: int) -> void:
	const CORNERS: Array[Vector2] = [Vector2(-1, -1), Vector2(0.1, -1), Vector2(1, -0.9), Vector2(1, 0.9), Vector2(-0.1, 1), Vector2(-1, 1)]
	var rings := []
	var bend := Vector2(random(-0.25, 0.25), random(-0.25, 0.25))
	for t: float in [-1.0, -0.62, 0.05, 0.6, 1.0]:
		var ring: Array[Vector3] = []
		var is_end := absf(t) == 1.0
		var thick := random(0.55, 0.8) if is_end else random(0.85, 1.05)
		for corner in CORNERS:
			var out := (corner * random(0.82, 1.08) * thick + bend * (1.0 - t * t)) * Vector2(size.z, size.y) / 2.0
			var along := t * size.x / 2.0
			if is_end:
				along *= random(0.72, 1.08)
			ring.append(Vector3(along, out.y, out.x))
		rings.append(ring)
	_facets(rings, layer)


## A solid through rings of points, all of the same number, closed at both ends.
## Every facet is flat, as if it had been split off.
func _facets(rings: Array, layer: int) -> void:
	var shift := Vector2(random(0, 1), random(0, 1))
	var middles: Array[Vector3] = []
	for ring: Array[Vector3] in rings:
		var sum := Vector3.ZERO
		for p in ring:
			sum += p
		middles.append(sum / ring.size())
	var sides: int = rings[0].size()
	for i in sides:
		var j := (i + 1) % sides
		for r in rings.size() - 1:
			var inside := (middles[r] + middles[r + 1]) / 2.0
			_facet([rings[r][i], rings[r][j], rings[r + 1][j]], inside, shift, layer)
			_facet([rings[r][i], rings[r + 1][j], rings[r + 1][i]], inside, shift, layer)
		_facet([rings[0][i], rings[0][j], middles[0]], middles[1], shift, layer)
		_facet([rings[-1][i], rings[-1][j], middles[-1]], middles[-2], shift, layer)


## One flat triangle that faces away from `inside`.
func _facet(corners: Array[Vector3], inside: Vector3, shift: Vector2, layer: int) -> void:
	var normal := (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
	if normal.dot(corners[0] + corners[1] + corners[2] - inside * 3.0) < 0.0:
		normal = -normal
	var axis := normal.abs().max_axis_index()
	var uvs: Array[Vector2] = []
	for p in corners:
		uvs.append((Vector2(p.z, -p.y) if axis == 0 else Vector2(p.x, p.z) if axis == 1 else Vector2(p.x, -p.y)) / METRES + shift)
	face(corners, uvs, normal, layer)


## A small smooth ball, such as an apple. `squash` flattens it.
func ball(at: Vector3, radius: float, tint: Color, squash := 1.0) -> void:
	const SIDES := 7
	const RINGS := 4
	for r in RINGS:
		for i in SIDES:
			var quad: Array[Vector3] = []
			for corner: Vector2i in [Vector2i(i, r), Vector2i(i + 1, r), Vector2i(i + 1, r + 1), Vector2i(i, r + 1)]:
				var a := PI * corner.y / RINGS
				var b := TAU * corner.x / SIDES
				quad.append(Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b)))
			for k: int in [0, 1, 2, 0, 2, 3]:
				var out := quad[k]
				add_corner(at + out * Vector3(1, squash, 1) * radius, out, Vector2(out.x, out.z) * 0.2, CANVAS, tint)

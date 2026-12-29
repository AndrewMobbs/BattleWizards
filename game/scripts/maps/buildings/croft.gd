class_name Croft
extends Building
## A house from the edges of the country: one low room under a heavy roof,
## with thick walls of turf, dry stone or planks. Like any building it is made
## of 2 m pieces that can each be destroyed. Models for them are the longhouses
## of Iceland, the blackhouses of the Hebrides, the roped thatch of the west of
## Ireland, Norwegian boathouses, and the boarded barns of eastern England.

## `foot` and `head` are how far the outside of the wall stands from its line at
## the bottom and the top. `over` is how far the roof reaches beyond that line,
## `verge` how far beyond the end walls, and `thick` how thick the roof is.
const MAKES := {
	"turf": {"layer": Masonry.TURF, "foot": 1.10, "head": 0.80, "over": 0.34, "verge": 0.42, "thick": 0.30, "roof": Masonry.GRASS, "gable": Masonry.BOARDS, "hp": 60, "remains": "sods"},
	"stone": {"layer": Masonry.RUBBLE, "foot": 0.72, "head": 0.58, "over": 0.30, "verge": 0.50, "thick": 0.28, "roof": Masonry.THATCH, "gable": Masonry.RUBBLE, "hp": 60, "remains": "rubble"},
	"limed": {"layer": Masonry.PLASTER, "foot": 0.46, "head": 0.38, "over": 0.60, "verge": 0.44, "thick": 0.26, "roof": Masonry.THATCH, "gable": Masonry.PLASTER, "hp": 60, "remains": "rubble"},
	"plank": {"layer": Masonry.BOARDS, "foot": 0.05, "head": 0.05, "over": 0.45, "verge": 0.40, "thick": 0.16, "roof": Masonry.GRASS, "gable": Masonry.BOARDS, "hp": 25, "remains": "timbers"},
	"barn": {"layer": Masonry.WEATHERED, "foot": 0.05, "head": 0.05, "over": 0.50, "verge": 0.40, "thick": 0.34, "roof": Masonry.OLD_THATCH, "gable": Masonry.WEATHERED, "hp": 25, "remains": "timbers"},
}
## Those with walls of boards on a timber frame.
const WOODEN := ["plank", "barn"]
## Those of the frozen north, where no window is left open to the weather, and how
## far their shutters are propped out from the wall, in radians.
const SHUTTERED := ["turf", "plank"]
const PROPPED := 0.50
## Weathered boards are damp and mossy at the foot, bleached by the sun, and
## still brown under the eaves.
const DAMP := Color(0.55, 0.58, 0.47)
const BLEACHED := Color(1.0, 1.0, 1.0)
const SHELTERED := Color(0.72, 0.60, 0.47)
## Height of the walls and of the doors in them.
const LOW := 2.05
const DOOR := 1.86
## How far the inside of a wall is from its line.
const INNER := -0.10

var make := "turf"
## Whether the roof is slate instead of what is usual.
var slated := false
## Whether the boards at the ends of the roof cross in carved heads.
var carved := false
## Whether one end is open, as in a boathouse.
var open_end := false
## Whether ropes and stones hold down its thatch, as they must by the sea.
var roped := true


func _init(of_make := "turf") -> void:
	make = of_make
	storeys = 1
	floors = false


func _roof_layer() -> int:
	return Masonry.TILES if slated else MAKES[make]["roof"]


## Height of the underside of the roof, that far in from the wall.
func _under(inwards: float) -> float:
	return LOW + (inwards + MAKES[make]["over"]) * PITCH


func encloses(p: Vector3) -> bool:
	var local := _inverse * p
	if local.x < -EAVES or local.z < -EAVES or local.x > size().x + EAVES or local.z > size().y + EAVES:
		return false
	return local.y > 0.0 and local.y < _under(minf(local.z, size().y - local.z))


func build(map: BattleMap) -> void:
	_map = map
	var below := {}
	for side in 4:
		for i in (bays.x if side < 2 else bays.y):
			var key := Vector2i(side, i)
			var kind := "solid"
			if key in doors:
				kind = "door"
			elif open_end and side == Side.RIGHT:
				continue
			elif side < 2 and i % 2 == 1:
				kind = "slit"
			below[key] = _wall(side, i, 0, kind)
	for i in bays.x:
		_roof(0, i).support = below[Vector2i(0, i)]
		_roof(1, i).support = below[Vector2i(1, i)]
	for i in bays.y:
		_gable(2, i).support = below[Vector2i(2, i)]
		if not open_end:
			_gable(3, i).support = below[Vector2i(3, i)]
	_slab_ground()
	if chimney >= 0:
		_stack()


## Thatch burns on any walls, and boards go up with it. Turf doesn't, but it
## comes down with whatever holds it up.
func tinder() -> Elements.Tinder:
	if _roof_layer() in [Masonry.THATCH, Masonry.OLD_THATCH]:
		return Elements.Tinder.QUICK
	return Elements.Tinder.SLOW if make in WOODEN else Elements.Tinder.NONE


func is_stone(level: int) -> bool:
	return level == 0 and make in ["stone", "limed"]


func _wall(side: int, i: int, _level: int, kind: String) -> Piece:
	var made: Dictionary = MAKES[make]
	var wall := new_piece(0)
	wall.outwards = _outwards(side)
	wall.transform = section_at(side, i, 0.0)
	wall.hp = made["hp"]
	wall.tinder = tinder() if make in WOODEN else Elements.Tinder.NONE
	wall.remains = made["remains"]
	var out := 1.0 if side % 2 == 1 else -1.0
	# The end walls are longer by the thickness of the others, to fill the corners.
	var from := -1.0
	var to := 1.0
	if side >= Side.LEFT:
		if i == 0:
			to += made["foot"]
		if i == bays.y - 1:
			from -= made["foot"]
	var thick: float = made["head"] - INNER
	var block := func(x0: float, x1: float, y0: float, y1: float) -> void:
		wall.add_block(Vector3(x1 - x0, y1 - y0, thick), Vector3((x0 + x1) / 2, (y0 + y1) / 2, out * (INNER + thick / 2)))
	match kind:
		"solid":
			block.call(from, to, 0.0, LOW)
		"door":
			block.call(from, -0.80, 0.0, LOW)
			block.call(0.80, to, 0.0, LOW)
			block.call(-0.80, 0.80, DOOR, LOW)
		"slit":
			block.call(from, -0.35, 0.0, LOW)
			block.call(0.35, to, 0.0, LOW)
			block.call(-0.35, 0.35, 0.0, 1.05)
			block.call(-0.35, 0.35, 1.70, LOW)
	var ends: Array[float] = []
	if side >= Side.LEFT:
		if i == 0:
			ends.append(to)
		if i == bays.y - 1:
			ends.append(from)
	var openings := {"door": Rect2(-0.80, 0, 1.60, DOOR), "slit": Rect2(-0.35, 1.05, 0.70, 0.65)}
	# As in Masonry.bank.
	var up := Piece.STUMP / LOW
	var faces := Vector2(-0.05, 0.08) if make in WOODEN else Vector2(INNER, lerpf(made["foot"], made["head"], up) + sin(up * PI) * 0.05)
	_edge_wall(wall, Vector2(from, 0), Vector2(to, LOW), out * made["head"], out * faces, ends, openings.get(kind, Rect2()))
	give_look(wall, "croft %s %s %d %.2f %.2f %d" % [make, kind, out, from, to, i % (4 if make == "barn" else 2)], _draw_wall.bind(kind, out, from, to))
	return wall


func _draw_wall(m: Masonry, kind: String, out: float, from: float, to: float) -> void:
	var made: Dictionary = MAKES[make]
	var part := func(x0: float, x1: float, y0: float, y1: float) -> void:
		if make == "barn":
			_draw_cleft(m, x0, x1, y0, y1, out)
			return
		if make in WOODEN:
			_draw_planks(m, x0, x1, y0, y1, out)
			return
		if make == "turf" and y0 < 0.0:
			# Turf rots on wet ground, so it stands on a few courses of stone.
			m.bank(x0, x1, y0, 0.42, INNER, made["foot"] + 0.05, made["head"] + 0.05, LOW, out, Masonry.RUBBLE)
			y0 = 0.42
		m.bank(x0, x1, y0, y1, INNER, made["foot"], made["head"], LOW, out, made["layer"])
	match kind:
		"solid":
			part.call(from, to, -0.4, LOW)
		"door":
			part.call(from, -0.80, -0.4, LOW)
			part.call(0.80, to, -0.4, LOW)
			if make not in WOODEN:
				part.call(-0.80, 0.80, DOOR, LOW)
			if make == "barn":
				_draw_barn_door(m, out)
				return
			# A frame at the outside of the wall, and planks lining the way through.
			var face: float = out * made["head"]
			for x: float in [-0.80, 0.80]:
				m.beam(Vector3(x, -0.2, face), Vector3(x, DOOR + 0.08, face), 0.15, 0.16)
				m.box(Vector3(0.05, DOOR, made["head"] - INNER), Vector3(x, DOOR / 2, out * (made["head"] + INNER) / 2), Masonry.BOARDS, Color(0.7, 0.7, 0.7))
			m.beam(Vector3(-0.95, DOOR + 0.08, face), Vector3(0.95, DOOR + 0.08, face), 0.19, 0.20)
			m.box(Vector3(1.6, 0.24, made["foot"] - INNER + 0.5), Vector3(0, -0.105, out * (made["foot"] + INNER + 0.5) / 2), Masonry.FLAGS)
			# The door itself, thrown back against the wall.
			m.block(Vector3(0.05, DOOR - 0.1, 0.80), Transform3D(Basis(Vector3.UP, 0.35 * out), Vector3(-0.90, DOOR / 2, out * (made["head"] + 0.42))), Masonry.BOARDS, Color(0.62, 0.60, 0.58))
		"slit":
			part.call(from, -0.35, -0.4, LOW)
			part.call(0.35, to, -0.4, LOW)
			part.call(-0.35, 0.35, -0.4, 1.05)
			part.call(-0.35, 0.35, 1.70, LOW)
			_draw_window(m, out)
			if make == "barn":
				return
	if make in ["turf", "stone"]:
		# The top of a thick wall is a ledge outside the roof, where grass grows.
		var middle: float = out * (made["over"] + made["head"]) / 2
		m.box(Vector3(to - from, 0.08, made["head"] - made["over"] + 0.10), Vector3((from + to) / 2, LOW + 0.03, middle), Masonry.GRASS)
		for i in 9:
			m.tuft(Vector3(m.random(from, to), LOW + 0.05, middle + m.random(-0.16, 0.18)), m.random(0.14, 0.26), 0.12, Masonry.DRY_GRASS if i % 3 else Masonry.GRASS)
	if make == "turf":
		for i in 5:
			m.tuft(Vector3(m.random(from, to), m.random(0.4, 1.7), out * (made["head"] + 0.13)), m.random(0.10, 0.18), 0.13, Masonry.GRASS)


## The frame of a small window, and its shutter.
func _draw_window(m: Masonry, out: float) -> void:
	if make == "barn":
		for y: float in [1.03, 1.72]:
			m.hewn(Vector3(-0.48, y, out * 0.09), Vector3(0.48, y, out * 0.09), 0.11, 0.07, Vector3(0, 0, out), SHELTERED, SHELTERED)
		# A shutter, dropped down on its leather hinges.
		m.hewn(Vector3(-0.36, 0.88, out * 0.13), Vector3(0.36, 0.88, out * 0.13), 0.28, 0.04, Vector3(0, 0, out))
		return
	var face: float = out * (MAKES[make]["head"] - 0.02)
	for y: float in [1.03, 1.72]:
		m.beam(Vector3(-0.44, y, face), Vector3(0.44, y, face), 0.08, 0.10)
	for x: float in [-0.38, 0.38]:
		m.beam(Vector3(x, 1.03, face), Vector3(x, 1.72, face), 0.07, 0.10)
	if make in SHUTTERED:
		_draw_heavy_shutter(m, face, out)


## Thick planks hung from the lintel and propped a little open, so that snow
## stays out and whoever is inside can still see and shoot under them.
func _draw_heavy_shutter(m: Masonry, face: float, out: float) -> void:
	var hinge := Vector3(0, 1.80, face + out * 0.16)
	var hang := Vector3(0, -cos(PROPPED), out * sin(PROPPED))
	var outer := Vector3(0, sin(PROPPED), out * cos(PROPPED))
	for i in 4:
		var x := (i - 1.5) * 0.235
		m.beam(hinge + Vector3(x, 0, 0), hinge + Vector3(x, 0, 0) + hang * (0.84 + m.random(-0.02, 0.02)), 0.225, 0.06, Masonry.OAK, outer)
	for down: float in [0.16, 0.66]:
		var middle := hinge + hang * down + outer * 0.05
		m.beam(middle - Vector3(0.45, 0, 0), middle + Vector3(0.45, 0, 0), 0.10, 0.05, Masonry.OAK, outer)
	# The pole that it hangs from, and the stick that holds it out.
	m.limb(hinge - Vector3(0.52, 0, 0), hinge + Vector3(0.52, 0, 0), 0.045, 0.045, 6, Masonry.OAK)
	m.limb(Vector3(0.30, 1.05, face), hinge + Vector3(0.30, 0, 0) + hang * 0.80, 0.022, 0.018, 5, Masonry.OAK)


## Upright boards, tarred, with a sill and a plate.
func _draw_planks(m: Masonry, x0: float, x1: float, y0: float, y1: float, out: float) -> void:
	if y0 < 0.0:
		m.box(Vector3(x1 - x0, 0.55, 0.34), Vector3((x0 + x1) / 2, -0.12, 0), Masonry.RUBBLE)
		y0 = 0.15
	var count := maxi(1, roundi((x1 - x0) / 0.24))
	for i in count:
		var x := x0 + (i + 0.5) * (x1 - x0) / count
		m.beam(Vector3(x, y0, out * (0.02 if i % 2 else -0.01)), Vector3(x, y1, out * (0.02 if i % 2 else -0.01)), (x1 - x0) / count - 0.01, 0.05, Masonry.BOARDS)
	m.beam(Vector3(x0, y0 + 0.04, 0), Vector3(x1, y0 + 0.04, 0), 0.12, 0.13)
	m.beam(Vector3(x0, y1 - 0.04, 0), Vector3(x1, y1 - 0.04, 0), 0.10, 0.12)


## Boards split from the log, each lapping over its neighbours, on a sill laid
## on stones. They were never cut to one length.
func _draw_cleft(m: Masonry, x0: float, x1: float, y0: float, y1: float, out: float) -> void:
	var ways := Vector3(0, 0, out)
	if y0 < 0.0:
		m.box(Vector3(x1 - x0, 0.50, 0.36), Vector3((x0 + x1) / 2, -0.17, 0), Masonry.RUBBLE)
		y0 = 0.12
	var low := DAMP.lerp(BLEACHED, clampf((y0 - 0.12) / 0.8, 0.0, 1.0))
	for lap: Vector3 in _laps(m, x0, x1):
		var dip := m.random(-0.07, 0.03) if y0 < 0.2 else 0.0
		m.hewn(Vector3(lap.x, y0 + dip, out * lap.z), Vector3(lap.x, y1 + 0.03, out * lap.z), lap.y, 0.045, ways, low, BLEACHED.lerp(SHELTERED, smoothstep(1.2, LOW, y1)))
	m.beam(Vector3(x0, y0 + 0.05, -out * 0.03), Vector3(x1, y0 + 0.05, -out * 0.03), 0.14, 0.13)
	m.beam(Vector3(x0, y1 - 0.04, -out * 0.03), Vector3(x1, y1 - 0.04, -out * 0.03), 0.12, 0.13)


## Where boards go along a wall: x is the middle of each, y its width, and z how
## far out it stands. Every other one lies over the edges of the two beside it.
func _laps(m: Masonry, x0: float, x1: float) -> Array[Vector3]:
	var count := maxi(1, roundi((x1 - x0) / 0.25))
	var edges := PackedFloat32Array()
	for i in count + 1:
		edges.append(lerpf(x0, x1, i / float(count)) + (m.random(-0.05, 0.05) if i > 0 and i < count else 0.0))
	var laps: Array[Vector3] = []
	for i in count:
		var over := i % 2 == 0
		laps.append(Vector3((edges[i] + edges[i + 1]) / 2, edges[i + 1] - edges[i] + (0.02 if over else 0.09), m.random(0.055, 0.075) if over else 0.02))
	return laps


## Two rough posts and a lintel, with braces, and a door that has dropped a
## little on its hinges.
func _draw_barn_door(m: Masonry, out: float) -> void:
	var ways := Vector3(0, 0, out)
	for x: float in [-0.86, 0.86]:
		m.hewn(Vector3(x, -0.15, out * 0.07), Vector3(x * 0.99, DOOR + 0.16, out * 0.07), 0.19, 0.20, ways, DAMP, SHELTERED)
	m.hewn(Vector3(-1.0, DOOR + 0.09, out * 0.09), Vector3(1.0, DOOR + 0.07, out * 0.09), 0.20, 0.22, ways, SHELTERED, SHELTERED)
	m.box(Vector3(1.6, 0.24, 0.7), Vector3(0, -0.105, out * 0.2), Masonry.FLAGS)
	var hung := Transform3D(Basis(Vector3.UP, 0.35 * out) * Basis(Vector3.RIGHT, 0.025), Vector3(-0.92, 0.0, out * 0.50))
	for i in 4:
		var z := -0.31 + i * 0.205
		m.hewn(hung * Vector3(0, 0.06 + m.random(-0.03, 0.03), z), hung * Vector3(0, DOOR - 0.06 + m.random(-0.04, 0.03), z), 0.212, 0.04, hung.basis.x, DAMP.lerp(BLEACHED, 0.4), BLEACHED)
	for y: float in [0.36, 1.48]:
		for side: float in [-0.035, 0.035]:
			m.hewn(hung * Vector3(side, y, -0.40), hung * Vector3(side, y + 0.02, 0.40), 0.15, 0.035, hung.basis.x * signf(side), SHELTERED, BLEACHED)


## The boards of a gable. They hang a little over the wall below, and run up
## under the thatch.
func _draw_cleft_gable(m: Masonry, from: float, to: float, out: float, height: Callable) -> void:
	var ways := Vector3(0, 0, out)
	for lap: Vector3 in _laps(m, from, to):
		# Below the thatch even at its lower corner, and into it at the higher.
		var tall: float = minf(height.call(lap.x - lap.y / 2), height.call(lap.x + lap.y / 2)) + 0.12
		if tall > 0.15:
			m.hewn(Vector3(lap.x, m.random(-0.14, -0.05), out * (lap.z + 0.06)), Vector3(lap.x, tall, out * (lap.z + 0.06)), lap.y, 0.045, ways, BLEACHED, SHELTERED)
	m.beam(Vector3(from, 0.04, -out * 0.02), Vector3(to, 0.04, -out * 0.02), 0.18, 0.16)


## Half of the roof over one section of the back (0) or front (1) wall.
func _roof(side: int, i: int) -> Piece:
	var made: Dictionary = MAKES[make]
	var roof := new_piece(1)
	roof.hp = 40
	roof.tinder = tinder() if _roof_layer() != Masonry.GRASS else Elements.Tinder.NONE
	var half := size().y / 2.0
	var left: float = made["verge"] if i == 0 else 0.0
	var right: float = made["verge"] if i == bays.x - 1 else 0.0
	var out: float = half + made["over"]
	var slope := Vector3(2 + left + right, 0.2, out * Vector2(1, PITCH).length())
	var ridge := _under(half)
	var x := i * 2 + 1 + (right - left) / 2
	var turn := Basis() if side == 1 else Basis(Vector3.UP, PI)
	var facing := 1.0 if side == 1 else -1.0
	roof.transform = place * Transform3D(turn * Basis(Vector3.RIGHT, atan(PITCH)), Vector3(x, ridge - out * PITCH / 2, half + facing * out / 2))
	roof.add_block(slope, Vector3(0, 0.1, 0))
	var low := (left if side == 1 else right) > 0.0
	var high := (right if side == 1 else left) > 0.0
	_edge_roof(roof, slope, low, high)
	give_look(roof, "croft roof %s %s %s %s %d %s %s %d" % [make, slated, carved, roped, bays.y, low, high, i % 2], _draw_heavy_roof.bind(slope, low, high))
	return roof


func _draw_heavy_roof(m: Masonry, size: Vector3, low: bool, high: bool) -> void:
	var thick: float = MAKES[make]["thick"]
	if slated:
		thick = 0.09
	var layer := _roof_layer()
	var hx := size.x / 2
	var hz := size.z / 2
	var old := layer == Masonry.OLD_THATCH
	# A little uneven, but level at the joins between lengths.
	var top := func(x: float, z: float) -> float:
		var t := (z + hz) / size.z
		var wave := sin(TAU * (x + hx) / size.x) * sin(t * 7.0 + 1.0) * 0.035 - sin(PI * t) * 0.03
		var rounding := 0.0 if slated else -pow(maxf(0.0, t - 0.86) / 0.14, 2.0) * thick * 0.55
		if old:
			# Slumped and patched, and as round at the ends as at the eaves.
			wave = wave * 1.4 + sin(TAU * 2.0 * (x + hx) / size.x) * sin(t * 13.0) * 0.022
			var beyond := maxf((x - hx) + 0.22 if high else 0.0, (-hx - x) + 0.22 if low else 0.0)
			rounding -= pow(maxf(0.0, beyond) / 0.22, 2.0) * thick * 0.45
		return thick + (0.0 if slated else wave) + rounding
	var steps := 12 if old else 4
	var rows: Array = []
	for r in 9:
		var row: Array[Vector3] = []
		for c in steps + 1:
			var x := lerpf(-hx, hx, c / float(steps))
			var z := lerpf(-hz, hz, r / 8.0)
			row.append(Vector3(x, top.call(x, z), z))
		rows.append(row)
	m.sheet(rows, layer, Color.WHITE, false, Vector2(m.random(0, 1), 0))
	# The cut edges.
	var edge: Array = [[], []]
	for c in steps + 1:
		var x := lerpf(-hx, hx, c / float(steps))
		edge[0].append(Vector3(x, top.call(x, hz), hz))
		# Old straw hangs in a ragged edge.
		var ragged := m.random(0.0, 0.07) if old and c > 0 and c < steps else 0.0
		edge[1].append(Vector3(x, -0.02 - ragged, hz - 0.02 + ragged * 0.4))
	m.sheet(edge, Masonry.TURF if layer == Masonry.GRASS else layer, Color(0.8, 0.8, 0.8))
	for end: float in [-1.0, 1.0]:
		if not (low if end < 0.0 else high):
			continue
		var side: Array = [[], []]
		for r in 9:
			var z := lerpf(-hz, hz, r / 8.0) * -end
			side[0].append(Vector3(end * hx, top.call(end * hx, z), z))
			side[1].append(Vector3(end * hx, -0.02, z))
		m.sheet(side, Masonry.TURF if layer == Masonry.GRASS else layer, Color(0.8, 0.8, 0.8))
		if make in ["turf", "plank"]:
			var x := end * (hx + 0.03)
			var past := 0.55 if carved else 0.0
			m.beam(Vector3(x, thick * 0.45, -hz - past), Vector3(x, thick * 0.45, hz), 0.07, 0.30, Masonry.OAK, Vector3.UP)
			if carved:
				# A beast's head at the end of the board, looking out over the land.
				var neck := Vector3(x, thick * 0.45, -hz - past)
				m.beam(neck, neck + Vector3(0, 0.22, -0.20), 0.07, 0.20, Masonry.OAK, Vector3.UP)
				m.beam(neck + Vector3(0, 0.20, -0.16), neck + Vector3(0, 0.36, 0.10), 0.07, 0.11, Masonry.OAK, Vector3.UP)
	m.box(Vector3(size.x, 0.03, size.z - 0.05), Vector3(0, 0.0, 0), Masonry.BOARDS)
	var count := roundi(size.x / 0.67)
	for i in count:
		var x := -hx + (i + 0.5) * size.x / count
		m.limb(Vector3(x, -0.06, -hz + 0.1), Vector3(x, -0.06, hz - 0.1), 0.07, 0.06, 5)
	# The ridge, laid over the join. Each side draws the half that faces it.
	if slated:
		m.limb(Vector3(-hx, thick * 0.6, -hz), Vector3(hx, thick * 0.6, -hz), 0.10, 0.10, 8, Masonry.TILES)
	else:
		var roll := thick * (0.64 if old else 0.78)
		m.limb(Vector3(-hx, thick * 0.55, -hz + 0.02), Vector3(hx, thick * 0.55, -hz + 0.02), roll, roll, 10, layer)
	if old:
		_draw_patches(m, size, thick, low, high)
	if layer == Masonry.GRASS:
		for i in int(size.x * size.z * 2.6):
			var x := m.random(-hx, hx)
			var z := m.random(-hz, hz)
			m.tuft(Vector3(x, top.call(x, z) - 0.03, z), m.random(0.12, 0.30), 0.14, Masonry.DRY_GRASS if m.random(0, 1) < 0.55 else Masonry.GRASS, Color.WHITE, 5)
	elif layer == Masonry.THATCH and roped and make not in WOODEN:
		_draw_ropes(m, size, top)


## The ends of the ridge, where the wind gets in, are bound with newer straw, and
## a row of split hazel holds down the rest.
func _draw_patches(m: Masonry, size: Vector3, thick: float, low: bool, high: bool) -> void:
	var hx := size.x / 2
	var ridge := -size.z / 2 + 0.02
	for end: float in [-1.0, 1.0]:
		if low if end < 0.0 else high:
			m.limb(Vector3(end * (hx + 0.03), thick * 0.60, ridge), Vector3(end * (hx - 0.62), thick * 0.60, ridge), thick * 0.70, thick * 0.67, 10, Masonry.THATCH)
	m.limb(Vector3(-hx, thick * 1.12, ridge + 0.34), Vector3(hx, thick * 1.12, ridge + 0.34), 0.016, 0.016, 4, Masonry.THATCH)


## Heather ropes over the thatch, weighted with stones against the gales.
func _draw_ropes(m: Masonry, size: Vector3, top: Callable) -> void:
	var hz := size.z / 2
	var rope := Color(0.62, 0.56, 0.46)
	var x := -size.x / 2 + 0.25
	while x < size.x / 2:
		var before := Vector3(x, top.call(x, -hz) + 0.12, -hz)
		for r in range(1, 5):
			var z := lerpf(-hz, hz, r / 4.0)
			var next := Vector3(x, top.call(x, z) + 0.012, z)
			m.limb(before, next, 0.017, 0.017, 4, Masonry.THATCH, rope)
			before = next
		# Straight down, in a frame that is tilted with the roof.
		var down := Vector3(0, -1, PITCH).normalized() if make == "stone" else Vector3(0, -1, 0.35).normalized()
		var hang := before + down * m.random(0.10, 0.20)
		m.limb(before, hang, 0.017, 0.017, 4, Masonry.THATCH, rope)
		m.block(Vector3(m.random(0.13, 0.20), m.random(0.12, 0.18), m.random(0.12, 0.17)), Transform3D(Basis.from_euler(Vector3(m.random(-0.5, 0.5), m.random(0, 3), 0.3)), hang), Masonry.ROCK)
		x += 0.5
	for z: float in [hz * 0.62]:
		m.limb(Vector3(-size.x / 2, top.call(-size.x / 2, z) + 0.02, z), Vector3(size.x / 2, top.call(size.x / 2, z) + 0.02, z), 0.017, 0.017, 4, Masonry.THATCH, rope)


## Closes the end of the roof above one section of an end wall.
func _gable(side: int, i: int) -> Piece:
	var made: Dictionary = MAKES[make]
	var gable := new_piece(1)
	gable.hp = 40
	gable.tinder = tinder() if make in WOODEN else Elements.Tinder.NONE
	gable.transform = section_at(side, i, LOW)
	var depth := size().y
	# Sections run from front to back, so local x falls as z rises.
	var height := func(x: float) -> float:
		var z := i * 2.0 + 1.0 - x
		return _under(minf(z, depth - z)) - LOW
	var out := 1.0 if side == Side.RIGHT else -1.0
	var wooden := make not in ["stone", "limed"]
	var outer: float = 0.06 if wooden else made["head"] - 0.05
	gable.add_block(Vector3(2, height.call(0.0), 0.2), Vector3(0, height.call(0.0) / 2, 0))
	var draw := func(m: Masonry) -> void:
		var from: float = -1.0 - (made["over"] if i == bays.y - 1 else 0.0)
		var to: float = 1.0 + (made["over"] if i == 0 else 0.0)
		if make == "barn":
			_draw_cleft_gable(m, from, to, out, height)
			return
		for z: float in [out * outer, -out * 0.08]:
			var corners: Array[Vector3] = [Vector3(from, 0, z), Vector3(to, 0, z), Vector3(to, height.call(to), z)]
			if absf(i * 2.0 + 1.0 - depth / 2) < 0.9:
				corners.append(Vector3(i * 2.0 + 1.0 - depth / 2, height.call(i * 2.0 + 1.0 - depth / 2), z))
			corners.append(Vector3(from, height.call(from), z))
			var uvs: Array[Vector2] = []
			for corner in corners:
				uvs.append(Vector2(-corner.y, corner.x) / Masonry.METRES if wooden else Vector2(corner.x, -corner.y) / Masonry.METRES)
			m.face(corners, uvs, Vector3(0, 0, signf(z)), made["gable"], Color(0.72, 0.70, 0.68) if wooden else Color.WHITE)
		if wooden:
			m.beam(Vector3(from, 0.06, out * 0.10), Vector3(to, 0.06, out * 0.10), 0.20, 0.16)
			for x: float in [-0.5, 0.5]:
				m.beam(Vector3(x, 0.0, out * 0.09), Vector3(x, height.call(x), out * 0.09), 0.10, 0.08)
	give_look(gable, "croft gable %s %d %d %d" % [make, bays.y, i, side], draw)
	return gable


## A low stone stack on one end wall.
func _stack() -> void:
	var stack := new_piece(1)
	stack.hp = 60
	var foot := _under(size().y / 2) - 0.35
	stack.transform = place * Transform3D(Basis(), Vector3(-0.1 if chimney == Side.LEFT else size().x + 0.1, foot, size().y / 2))
	stack.add_block(Vector3(0.6, 1.1, 0.8), Vector3(0, 0.55, 0))
	give_look(stack, "croft stack %s" % make, func(m: Masonry) -> void:
		m.box(Vector3(0.6, 1.05, 0.8), Vector3(0, 0.52, 0), MAKES[make]["layer"])
		m.box(Vector3(0.72, 0.10, 0.92), Vector3(0, 1.06, 0), Masonry.FLAGS)
		m.box(Vector3(0.40, 0.10, 0.60), Vector3(0, 1.13, 0), Masonry.RUBBLE, Color(0.12, 0.11, 0.10)))


## Trodden earth, where a better house has flagstones.
func _slab_ground() -> void:
	var slab := new_piece(0)
	slab.make_unbreakable()
	var wide := Vector3(size().x, SLAB, size().y)
	var at := Vector3(size().x / 2, -SLAB / 2, size().y / 2)
	slab.add_block(wide, at)
	give_look(slab, "earth floor %s%s" % ["barn " if make == "barn" else "", bays], func(m: Masonry) -> void:
		m.box(wide, at, Masonry.EARTH)
		if make == "barn":
			# Nobody lights a fire in here.
			return
		# A long hearth, edged with stones.
		var middle := Vector3(size().x / 2, 0.03, size().y / 2)
		m.box(Vector3(1.5, 0.04, 0.5), middle, Masonry.EARTH, Color(0.18, 0.16, 0.15))
		for i in 12:
			var side := -1.0 if i % 2 else 1.0
			m.block(Vector3(m.random(0.22, 0.30), 0.14, 0.16), Transform3D(Basis(Vector3.UP, m.random(-0.2, 0.2)), middle + Vector3((i / 2 - 2.5) * 0.28, 0.03, side * 0.33)), Masonry.ROCK))

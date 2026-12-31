class_name Gatehouse
extends Building
## Two square towers with a vaulted passage between them, after the one at
## Bodiam. It faces +z, and its place is the back left corner.

const WIDE := 10.0
const DEEP := 6.0
## Half the width of the passage, and its height.
const HALF := 1.6
const HEAD := 3.0
## The health of what is over it: enough to outlast the door below, whatever that is
## broken with.
const OVER_HP := 140
## How far back the wall over the gate stands from the towers.
const RECESS := 1.0
## The height of the closed gallery under a steep roof, and how far it stands out.
const GALLERY := 2.0
const OUT := 0.6
## The storey with the balcony over the gate, which is reached from the walk on the
## wall on either side through a room in the tower between them, how far it stands out from the towers, and the
## thickness of the walls round those rooms.
const BALCONY := 2
const BEYOND := 1.5
const SKIN := 0.5
## The gap in its floor, behind the parapet, for dealing with whoever is at the
## doors below: where it begins and ends, from the face of the towers.
const GAP := Vector2(0.85, 1.15)
## Its doors, to the walk and the balcony: half the width of each, and the height.
const DOORS := [0.62, 0.8]
const DOOR_HEAD := 2.2

## The colours of whoever holds the castle.
var colours: Array[Color] = [Color("8a2f2a"), Color("d8b55a")]
var glow := Color.BLACK
## The height of a steep roof over the whole of it, or 0 for open battlements.
var spire := 0.0


func _init() -> void:
	called = "gatehouse"
	storeys = 3


func dress(walls: Color, roofs: Color, banners: Array, light: Color) -> void:
	super(walls, roofs, banners, light)
	colours.assign(banners)
	glow = light


func is_stone(_level: int) -> bool:
	return true


func size() -> Vector2:
	return Vector2(WIDE, DEEP)


func encloses(p: Vector3) -> bool:
	return distance_to(p) < 0.4 and p.y > place.origin.y and p.y < place.origin.y + storeys * STOREY + 1.8 + spire * 0.8


func is_on_balcony(p: Vector3) -> bool:
	var local := _inverse * p
	return local.z >= DEEP and local.z < DEEP + BEYOND and absf(local.x - WIDE / 2) < HALF + 0.5 and local.y > STOREY


## The balcony stands out beyond the walls, but is part of the gatehouse.
func level_at(p: Vector3) -> int:
	return BALCONY if is_on_balcony(p) else super(p)


## Where two people stand on the balcony to cover the way in.
func lookouts(_towards: Vector3) -> Array[Vector3]:
	var places: Array[Vector3] = []
	for x: float in [-0.87, 0.87]:
		places.append(place * Vector3(WIDE / 2 + x, BALCONY * STOREY, DEEP + BEYOND - 0.85))
	return places


func has_rooms() -> bool:
	return false


func build(map: BattleMap) -> void:
	_map = map
	Door.hang(map, place * Transform3D(Basis(), Vector3(WIDE / 2, 0, DEEP - RECESS + 0.2)), Vector2(HALF * 2, HEAD - 0.15), "gate")
	var below := {}
	var wide := WIDE / 2 - HALF
	for level in storeys:
		for side: float in [-1.0, 1.0]:
			for front in 2:
				var block := new_piece(level)
				block.transform = _at(side * (HALF + WIDE / 2) / 2, level * STOREY, front)
				block.hp = 140
				block.remains = "rubble" if level == 0 else ""
				var hollow := level == BALCONY
				for box: AABB in _room(front, side, wide) if hollow else [AABB(Vector3(-wide / 2, 0, -DEEP / 4), Vector3(wide, STOREY, DEEP / 2))]:
					block.add_block(box.size, box.get_center())
				block.support = below.get(Vector2(side, front))
				below[Vector2(side, front)] = block
				if hollow:
					give_look(block, "gate room %d %d %s" % [front, side, glow], _draw_room.bind(front, side, wide))
				else:
					give_look(block, "gate tower %d %d %d" % [level, front, side], _draw_tower.bind(level, front, side, wide))
		for front in 2:
			var over := new_piece(maxi(level, 0))
			over.transform = _at(0, level * STOREY, front)
			over.hp = OVER_HP
			over.support = below[Vector2(-1, front)]
			if level == 0:
				over.add_block(Vector3(HALF * 2, STOREY - HEAD + 0.15, DEEP / 2), Vector3(0, (STOREY + HEAD - 0.15) / 2, 0))
				over.called = "gate"
				give_look(over, "gate arch %d" % front, _draw_arch.bind(front))
			elif level == BALCONY and front:
				for box: AABB in _balcony():
					over.add_block(box.size, box.get_center())
				give_look(over, "gate balcony", _draw_balcony)
			else:
				over.add_block(Vector3(HALF * 2, STOREY, DEEP / 2 - RECESS), Vector3(0, STOREY / 2, -RECESS / 2 if front else RECESS / 2))
				give_look(over, "over gate %d %d %s %s" % [level, front, glow, colours], _draw_over.bind(level, front))
			below[Vector2(0, front)] = over
	for side: float in [-1.0, 0.0, 1.0]:
		for front in 2:
			var crown := new_piece(storeys)
			crown.transform = _at(side * (HALF + WIDE / 2) / 2, storeys * STOREY, front)
			crown.hp = 60
			crown.support = below[Vector2(side, front)]
			wide = HALF * 2 if side == 0.0 else WIDE / 2 - HALF
			crown.add_block(Vector3(wide, 0.9, DEEP / 2), Vector3(0, 0.45, 0))
			if spire > 0.0:
				give_look(crown, "gate gallery %d %d" % [side, front], _draw_gallery.bind(side, front, wide))
			else:
				give_look(crown, "gate crown %d %d" % [side, front], _draw_top.bind(side, front, wide))
	if spire > 0.0:
		for front in 2:
			var roof := new_piece(storeys)
			roof.transform = place * Transform3D(Basis(), Vector3(WIDE / 2, storeys * STOREY + GALLERY, DEEP / 2))
			roof.hp = 60
			roof.support = below[Vector2(0, front)]
			give_look(roof, "gate roof %d %.1f" % [front, spire], _draw_roof_half.bind(1.0 if front else -1.0))


## The walls of the back or front half of the room in the tower on one side, about
## the middle of it. The back has a door to the walk on the wall, and the front one
## to the balcony.
func _room(front: int, tower: float, wide: float) -> Array:
	var x := wide / 2
	var z := DEEP / 4
	var outer := z - SKIN if front else -z
	var boxes := [AABB(Vector3(-x, 0, outer), Vector3(wide, STOREY, SKIN))]
	var from := -z if front else -z + SKIN
	var to := z - SKIN if front else z
	var door_side := -tower if front else tower
	var door := -0.2 if front else 0.3
	var half: float = DOORS[front]
	for side: float in [-1.0, 1.0]:
		var left := -x if side < 0.0 else x - SKIN
		if side != door_side:
			boxes.append(AABB(Vector3(left, 0, from), Vector3(SKIN, STOREY, to - from)))
			continue
		boxes.append(AABB(Vector3(left, 0, from), Vector3(SKIN, STOREY, door - half - from)))
		boxes.append(AABB(Vector3(left, 0, door + half), Vector3(SKIN, STOREY, to - door - half)))
		boxes.append(AABB(Vector3(left, DOOR_HEAD, door - half), Vector3(SKIN, STOREY - DOOR_HEAD, half * 2)))
	return boxes


func _draw_room(m: Masonry, front: int, tower: float, wide: float) -> void:
	for box: AABB in _room(front, tower, wide):
		m.box(box.size, box.get_center(), Masonry.ASHLAR)
	m.box(Vector3(wide - 0.1, 0.04, DEEP / 2), Vector3.ZERO, Masonry.FLAGS)
	if front:
		_draw_light(m, Transform3D(Basis(), Vector3(0, 1.5, DEEP / 4)))
		_draw_light(m, Transform3D(Basis(Vector3.UP, tower * PI / 2), Vector3(tower * wide / 2, 1.5, 0)))
	else:
		_draw_light(m, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.5, -DEEP / 4)))


## What is solid there: the wall at the back, the floor, and the parapet with
## three teeth. People stand in the gaps between them.
func _balcony() -> Array:
	const THICK := 0.35
	# Low enough to shoot over at whoever is on the outwork.
	const PARAPET := 0.75
	var half := HALF + 0.5
	var face := DEEP / 4
	var edge := face + BEYOND
	var boxes := [
		AABB(Vector3(-HALF, 0, -face), Vector3(HALF * 2, STOREY, 0.4)),
		AABB(Vector3(-HALF, -0.3, face - RECESS), Vector3(HALF * 2, 0.3, RECESS)),
		AABB(Vector3(-half, -0.3, face), Vector3(half * 2, 0.3, GAP.x)),
		AABB(Vector3(-half, -0.3, face + GAP.y), Vector3(half * 2, 0.3, BEYOND - GAP.y)),
		AABB(Vector3(-half, 0, edge - THICK), Vector3(half * 2, PARAPET, THICK))]
	for side: float in [-1.0, 1.0]:
		boxes.append(AABB(Vector3(-half if side < 0.0 else half - THICK, 0, face), Vector3(THICK, PARAPET, BEYOND - THICK)))
	const TOOTH := 0.5
	for x: float in [(TOOTH - half * 2) / 2, 0.0, (half * 2 - TOOTH) / 2]:
		boxes.append(AABB(Vector3(x - TOOTH / 2, PARAPET, edge - THICK), Vector3(TOOTH, 0.85, THICK)))
	return boxes


func _draw_balcony(m: Masonry) -> void:
	var boxes := _balcony()
	for i in boxes.size() - 3:
		m.box(boxes[i].size, boxes[i].get_center(), Masonry.ASHLAR)
	for tooth: AABB in boxes.slice(-3):
		Rampart.draw_merlon(m, Transform3D(Basis(), tooth.get_center() + Vector3.DOWN * tooth.size.y / 2), Vector2(tooth.size.x, tooth.size.y), tooth.size.z)
	m.box(Vector3(HALF * 2 - 0.02, 0.04, DEEP / 2 - 0.42), Vector3(0, 0, 0.2), Masonry.FLAGS)
	# Great stepped corbels carry it, as they do the gallery above.
	for x: float in [-1.75, -0.6, 0.6, 1.75]:
		for step in 4:
			var out := 0.32 + step * 0.27
			var back := DEEP / 4 - (0.0 if absf(x) > HALF else RECESS)
			m.box(Vector3(0.34, 0.30, out + DEEP / 4 - back), Vector3(x, -1.32 + step * 0.29, (back + DEEP / 4 + out) / 2), Masonry.ASHLAR)


func _at(x: float, y: float, front: int) -> Transform3D:
	return place * Transform3D(Basis(), Vector3(WIDE / 2 + x, y, DEEP * (0.25 + 0.5 * front)))


func _draw_tower(m: Masonry, level: int, front: int, side: float, wide: float) -> void:
	var low := -0.5 if level == 0 else 0.0
	var tall := STOREY - low
	m.box(Vector3(wide, tall, DEEP / 2), Vector3(0, low + tall / 2, 0), Masonry.ASHLAR)
	var out := 1.0 if front else -1.0
	var face := DEEP / 4
	if level == 0:
		m.block(Vector3(wide + 0.3, 0.9, 0.3), Transform3D(Basis(), Vector3(0, -0.05, out * face)), Masonry.ASHLAR)
		m.block(Vector3(wide + 0.16, 0.14, 0.16), Transform3D(Basis(), Vector3(0, 0.45, out * face)), Masonry.ASHLAR)
	if level == 1:
		m.box(Vector3(wide + 0.14, 0.14, DEEP / 2 + 0.07), Vector3(0, STOREY - 0.07, out * 0.035), Masonry.ASHLAR)
	var around := Basis() if front else Basis(Vector3.UP, PI)
	if front and level < 2:
		Rampart.draw_loop(m, Transform3D(around, Vector3(0, 1.6, face)))
	else:
		_draw_light(m, Transform3D(around, Vector3(0, 1.5, out * face)))
	var outside := Basis(Vector3.UP, side * PI / 2)
	if level > 1:
		_draw_light(m, Transform3D(outside, Vector3(side * wide / 2, 1.5, 0)))


## A pair of narrow pointed windows under one hood.
func _draw_light(m: Masonry, at: Transform3D) -> void:
	m.block(Vector3(1.10, 1.45, 0.10), at, Masonry.ASHLAR)
	for x: float in [-0.24, 0.24]:
		m.block(Vector3(0.34, 1.0, 0.13), at * Transform3D(Basis(), Vector3(x, -0.08, 0)), Masonry.CANVAS, glow if glow != Color.BLACK else Color(0.06, 0.07, 0.09))
		m.block(Vector3(0.24, 0.24, 0.13), at * Transform3D(Basis(Vector3.BACK, PI / 4), Vector3(x, 0.42, 0)), Masonry.CANVAS, glow if glow != Color.BLACK else Color(0.06, 0.07, 0.09))
	m.block(Vector3(1.26, 0.12, 0.26), at * Transform3D(Basis(), Vector3(0, 0.76, 0)), Masonry.ASHLAR)


## The passage, seen from either end. The portcullis is drawn up into the arch.
func _draw_arch(m: Masonry, front: int) -> void:
	m.arch(HALF, 1.75, STOREY + 0.02, DEEP / 2 - RECESS * 2, Masonry.ASHLAR)
	m.box(Vector3(HALF * 2, 0.2, DEEP / 2), Vector3(0, -0.12, 0), Masonry.COBBLES)
	if front == 0:
		return
	var iron := Color(0.20, 0.20, 0.22)
	for i in 7:
		var x := (i - 3) * 0.44
		m.beam(Vector3(x, 2.02, -0.45), Vector3(x, STOREY, -0.45), 0.10, 0.10)
		m.limb(Vector3(x, 2.06, -0.45), Vector3(x, 1.84, -0.45), 0.07, 0.0, 4, Masonry.CANVAS, iron)
	for y: float in [2.25, 2.65]:
		m.beam(Vector3(-HALF, y, -0.45), Vector3(HALF, y, -0.45), 0.10, 0.13)


func _draw_over(m: Masonry, level: int, front: int) -> void:
	var out := 1.0 if front else -1.0
	var face := DEEP / 4 - RECESS
	m.box(Vector3(HALF * 2, STOREY, DEEP / 2 - RECESS), Vector3(0, STOREY / 2, -out * RECESS / 2), Masonry.ASHLAR)
	var around := Basis() if front else Basis(Vector3.UP, PI)
	if level == 2:
		_draw_light(m, Transform3D(around, Vector3(0, 1.6, out * face)))
	elif front:
		draw_shield(m, Transform3D(around, Vector3(0, 1.75, face + 0.05)), 1.0, colours)
		for x: float in [-1.05, 1.05]:
			draw_shield(m, Transform3D(around, Vector3(x, 1.75, face + 0.05)), 0.62, [colours[1], colours[0]])
	else:
		_draw_light(m, Transform3D(around, Vector3(0, 1.5, out * face)))


## A coat of arms in a stone frame: quartered in two colours.
static func draw_shield(m: Masonry, at: Transform3D, scale: float, dyes: Array) -> void:
	m.block(Vector3(0.95, 1.25, 0.08) * scale, at * Transform3D(Basis(), Vector3(0, -0.05 * scale, 0)), Masonry.ASHLAR)
	for i in 4:
		var x := (-0.17 if i % 2 == 0 else 0.17) * scale
		var y := (0.22 if i < 2 else -0.14) * scale
		var corners: Array[Vector3] = [Vector3(x - 0.17 * scale, y + 0.2 * scale, 0.09), Vector3(x + 0.17 * scale, y + 0.2 * scale, 0.09), Vector3(x + 0.17 * scale, y - 0.16 * scale, 0.09), Vector3(x - 0.17 * scale, y - 0.16 * scale, 0.09)]
		if i >= 2:
			# The foot of the shield comes to a point.
			corners[2 if i == 2 else 3].y -= 0.26 * scale
			corners[3 if i == 2 else 2].y += 0.06 * scale
		var uvs: Array[Vector2] = []
		for corner in corners:
			uvs.append(Vector2(corner.x, corner.y))
		var placed: Array[Vector3] = []
		for corner in corners:
			placed.append(at * corner)
		m.face(placed, uvs, at.basis.z, Masonry.CANVAS, dyes[0 if i in [0, 3] else 1])


## A closed gallery standing out on corbels, with a row of small openings.
func _draw_gallery(m: Masonry, side: float, front: int, wide: float) -> void:
	var out := 1.0 if front else -1.0
	var forward := OUT if side != 0.0 else OUT - 0.25
	var edge := DEEP / 4 + forward
	var count := roundi(wide / 0.55)
	for i in count:
		var x := -wide / 2 + (i + 0.5) * wide / count
		for step in 3:
			m.block(Vector3(0.24, 0.26, 0.24 + step * 0.20), Transform3D(Basis(), Vector3(x, -0.74 + step * 0.25, out * (edge - 0.48 + step * 0.08))), Masonry.ASHLAR)
		if i % 2 == 0:
			m.block(Vector3(0.30, 0.70, 0.08), Transform3D(Basis(), Vector3(x, 1.15, out * (edge + 0.01))), Masonry.CANVAS, Color(0.05, 0.05, 0.06))
	var beyond := OUT if side != 0.0 else 0.0
	m.box(Vector3(wide + beyond, GALLERY, DEEP / 2 + forward), Vector3(side * beyond / 2, GALLERY / 2, out * forward / 2), Masonry.ASHLAR)
	if side != 0.0:
		for z: float in [-0.9, 0.3, 1.5]:
			for step in 3:
				m.block(Vector3(0.24 + step * 0.20, 0.26, 0.24), Transform3D(Basis(), Vector3(side * (wide / 2 + OUT - 0.48 + step * 0.08), -0.74 + step * 0.25, out * z)), Masonry.ASHLAR)
			m.block(Vector3(0.08, 0.70, 0.30), Transform3D(Basis(), Vector3(side * (wide / 2 + OUT + 0.01), 1.15, out * z)), Masonry.CANVAS, Color(0.05, 0.05, 0.06))
		# A little turret on each corner.
		var at := Vector3(side * (wide / 2 + OUT - 0.1), 0, out * (edge - 0.1))
		for part: Array in [[0.15, 0.62, -1.2, -0.2, Masonry.ASHLAR], [0.62, 0.62, -0.2, GALLERY + 0.9, Masonry.ASHLAR], [0.80, 0.02, GALLERY + 0.9, GALLERY + 3.7, Masonry.TILES]]:
			m.drum(part[0], part[1], part[2], part[3], part[4], Color.WHITE, 14, at)


## The front or back half of a steep roof, hipped at the ends, with a flat ridge and iron spikes.
func _draw_roof_half(m: Masonry, out: float) -> void:
	var x := WIDE / 2 + OUT + 0.25
	var z := DEEP / 2 + OUT + 0.25
	var ridge := 1.5
	# It sweeps out at the eaves, so the slope is drawn in two parts.
	var rows := [[x, z, -0.1], [x * 0.72 + ridge * 0.10, z * 0.70, spire * 0.22], [ridge, 0.0, spire]]
	for i in 2:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		var faces := [
			[Vector3(-a[0], a[2], out * a[1]), Vector3(a[0], a[2], out * a[1]), Vector3(b[0], b[2], out * b[1]), Vector3(-b[0], b[2], out * b[1])],
			[Vector3(a[0], a[2], out * a[1]), Vector3(a[0], a[2], 0), Vector3(b[0], b[2], 0), Vector3(b[0], b[2], out * b[1])],
			[Vector3(-a[0], a[2], 0), Vector3(-a[0], a[2], out * a[1]), Vector3(-b[0], b[2], out * b[1]), Vector3(-b[0], b[2], 0)]]
		for corners: Array in faces:
			var quad: Array[Vector3] = []
			quad.assign(corners)
			var normal := (quad[1] - quad[0]).cross(quad[2] - quad[0]).normalized()
			if normal.y < 0.0:
				quad.reverse()
				normal = -normal
			var along := Vector3.UP.cross(normal).normalized()
			var up := normal.cross(along)
			var uvs: Array[Vector2] = []
			for corner in quad:
				uvs.append(Vector2(corner.dot(along), -corner.dot(up)) / Masonry.METRES)
			m.face(quad, uvs, normal, Masonry.TILES)
	m.box(Vector3(x * 2, 0.05, z), Vector3(0, -0.12, out * z / 2), Masonry.BOARDS, Color(0.5, 0.5, 0.5))
	for end: float in [-1.0, 1.0]:
		m.limb(Vector3(end * ridge, spire - 0.2, 0), Vector3(end * ridge, spire + 1.8, 0), 0.07, 0.0, 6, Masonry.CANVAS, Color(0.08, 0.08, 0.09))
		m.ball(Vector3(end * ridge, spire + 0.5, 0), 0.13, Color(0.08, 0.08, 0.09))
	# A dormer, where something keeps a light.
	m.block(Vector3(0.9, 1.1, 1.2), Transform3D(Basis(), Vector3(0, spire * 0.30, out * z * 0.52)), Masonry.BOARDS, Color(0.5, 0.45, 0.45))
	m.block(Vector3(0.40, 0.60, 0.06), Transform3D(Basis(), Vector3(0, spire * 0.30, out * (z * 0.52 + 0.61))), Masonry.CANVAS, glow if glow != Color.BLACK else Color(0.05, 0.05, 0.06))
	for x_side: float in [-1.0, 1.0]:
		m.block(Vector3(0.80, 0.07, 1.4), Transform3D(Basis(Vector3.BACK, -x_side * 0.9), Vector3(x_side * 0.26, spire * 0.30 + 0.80, out * z * 0.52)), Masonry.TILES)


func _draw_top(m: Masonry, side: float, front: int, wide: float) -> void:
	var out := 1.0 if front else -1.0
	var forward := 0.45 if side != 0.0 else 0.4 - RECESS
	var edge := DEEP / 4 + forward
	m.box(Vector3(wide - 0.04, 0.14, DEEP / 2 + forward - 0.12), Vector3(0, 0.0, out * (forward / 2 - 0.06)), Masonry.FLAGS)
	# Corbels carry the battlements forward, with gaps between to drop things through.
	var count := roundi(wide / 0.55)
	for i in count:
		var x := -wide / 2 + (i + 0.5) * wide / count
		for step in 3:
			m.block(Vector3(0.26, 0.24, 0.24 + step * 0.16), Transform3D(Basis(), Vector3(x, -0.72 + step * 0.23, out * (edge - 0.38 + step * 0.06))), Masonry.ASHLAR)
	m.box(Vector3(wide, 0.95, 0.40), Vector3(0, 0.42, out * (edge - 0.2)), Masonry.ASHLAR)
	var teeth := maxi(roundi(wide / 1.65), 1)
	for i in teeth:
		var x := -wide / 2 + (i + 0.5) * wide / teeth
		Rampart.draw_merlon(m, Transform3D(Basis(), Vector3(x, 0.88, out * (edge - 0.2))), Vector2(0.95, 0.95), 0.40)
	if side != 0.0:
		var edge_x := side * (wide / 2 - 0.02)
		m.box(Vector3(0.40, 0.95, DEEP / 2 + forward), Vector3(edge_x, 0.42, out * forward / 2), Masonry.ASHLAR)
		for z: float in [-0.75, 0.75]:
			Rampart.draw_merlon(m, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(edge_x, 0.88, z)), Vector2(0.95, 0.95), 0.40)

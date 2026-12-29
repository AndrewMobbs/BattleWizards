class_name Props
extends RefCounted
## The common things that stand about on any battlefield: trees, boulders, field
## walls, carts, barrels and tethered horses. Each kind of map says where they
## go, and draws for itself what only it has.
##
## A piece is known by its number on the map, in the order they are added, so
## each of these adds exactly one.

## How long and wide a bed of kale is.
const BED := Vector2(3.3, 1.7)
## Metres in front of every door that nobody digs up.
const DOORYARD := 4.0

## The leaves of trees, which are hidden while they are between the player and
## someone who matters.
var crowns: Array[MeshInstance3D] = []
## Beds of kale. They aren't pieces, since people walk through them.
var beds: Array[MeshInstance3D] = []
var _map: BattleMap


func _init(map: BattleMap) -> void:
	_map = map


## A bare piece, for the caller to give a shape and a look.
func add(at: Vector3, angle: float, hp: int) -> Piece:
	var piece := Piece.new()
	piece.hp = hp
	piece.position = at
	piece.rotation.y = angle
	_map.add_piece(piece)
	return piece


## A bed of kale, of one of two kinds. It stops nobody.
func kale(at: Vector3, angle: float, kind: int) -> void:
	var bed := MeshInstance3D.new()
	bed.mesh = Masonry.shape("kale %d" % kind, Farmyard.kale)
	bed.material_override = Masonry.material("scenery")
	bed.position = at
	bed.rotation.y = angle
	_map.add_child(bed)
	beds.append(bed)


## Moves any bed that is in the way of a door to the nearest place that `is_free`,
## since nobody digs where everyone treads. If there is none, nobody grows any.
## This comes after everything else is placed, and without any chance in it, so
## that no piece moves and people keep the damage in their saved games.
func clear_doorways(is_free: Callable) -> void:
	for bed: MeshInstance3D in beds.duplicate():
		if from_door(bed.transform) >= DOORYARD:
			continue
		beds.erase(bed)
		var at := _away_from_doors(bed, is_free)
		if at == Vector3.INF:
			bed.free()
			continue
		bed.position = Vector3(at.x, _map.ground_height(at), at.z)
		beds.append(bed)


## The nearest place for a bed, looking further and further out, or Vector3.INF.
func _away_from_doors(bed: MeshInstance3D, is_free: Callable) -> Vector3:
	for ring in range(1, 61):
		for i in 24:
			var at := bed.position + Vector3(ring * 0.5, 0, 0).rotated(Vector3.UP, i * TAU / 24)
			if from_door(Transform3D(bed.basis, at)) >= DOORYARD and is_free.call(at) \
					and beds.all(func(other: MeshInstance3D) -> bool: return Vector2(other.position.x - at.x, other.position.z - at.z).length() > BED.x + 0.5):
				return at
	return Vector3.INF


## Metres from the edge of a bed that lies here to the nearest door.
func from_door(bed: Transform3D) -> float:
	var nearest := INF
	for building in _map.buildings:
		for door in building.doors:
			var local := bed.affine_inverse() * building.section_at(door.x, door.y, 0.0).origin
			nearest = minf(nearest, Vector2(maxf(absf(local.x) - BED.x / 2, 0.0), maxf(absf(local.z) - BED.y / 2, 0.0)).length())
	return nearest


func tree(at: Vector3, tree_scale: float) -> void:
	var piece := add(at, 0.0, 12)
	piece.remains = "stump"
	piece.called = "tree"
	piece.add_block(Vector3(0.45, 3.0, 0.45), Vector3(0, 1.3, 0))
	var kind := _map.pieces.size() % 3
	# The trunk is turned with the crown, and both vary in size with the tree.
	var turn := Basis(Vector3.UP, at.x * 2.4).scaled(Vector3(tree_scale, 1.0, tree_scale))
	piece.add_look(Masonry.shape("trunk %d" % kind, _draw_trunk), Masonry.material("scenery")).basis = turn
	var crown := piece.add_look(Masonry.shape("crown %d" % kind, _draw_crown), Masonry.material("foliage"))
	crown.basis = turn
	crowns.append(crown)


func _draw_trunk(m: Masonry) -> void:
	m.limb(Vector3(0, -0.4, 0), Vector3(0.02, 0.35, 0), 0.40, 0.24)
	m.limb(Vector3(0.02, 0.35, 0), Vector3(0.08, 2.2, 0.04), 0.24, 0.19)
	m.limb(Vector3(0.08, 2.2, 0.04), Vector3(0.0, 4.4, 0.0), 0.19, 0.07)
	for i in 6:
		var a := i * 2.4 + m.random(-0.4, 0.4)
		var from := Vector3(0.06, 1.9 + i * 0.28, 0.03)
		m.limb(from, from + Vector3(cos(a), m.random(0.7, 1.1), sin(a)) * m.random(0.9, 1.25), 0.095, 0.03, 6)


## Leaves in clumps, open enough below to see who is standing there.
func _draw_crown(m: Masonry) -> void:
	var middle := Vector3(0, 3.5, 0)
	for i in 9:
		var a := i * 2.4
		var clump := Vector3(cos(a) * 1.05, 3.1 + m.random(-0.15, 0.7), sin(a) * 1.05)
		if i >= 6:
			clump = Vector3(cos(a) * 0.45, 4.3 + m.random(0.0, 0.5), sin(a) * 0.45)
		for k in 24:
			var out := Vector3(m.random(-1, 1), m.random(-0.6, 1), m.random(-1, 1)).normalized()
			var at := clump + out * m.random(0.15, 0.68)
			# Darker inside and underneath.
			var light := clampf(0.55 + (at - middle).length() * 0.22 + (at.y - 3.4) * 0.12, 0.45, 1.05)
			var facing := (out + Vector3(m.random(-0.7, 0.7), m.random(-0.7, 0.7), m.random(-0.7, 0.7))).normalized()
			m.card(at, facing, m.random(0.85, 1.2), middle - Vector3(0, 0.6, 0), Color(light, light, light))


## A horse blocks the way and can be sheltered behind, but no spell harms it.
func horse(kind: String, at: Vector3, angle: float, resting: String) -> void:
	var stand := add(at, angle, 0)
	stand.make_unbreakable()
	stand.called = "horse"
	stand.add_block(Vector3(0.6, 0.75, 1.7), Vector3(0, 1.1, 0))
	stand.add_block(Vector3(0.4, 0.75, 1.3), Vector3(0, 0.37, 0))
	var beast := Horse.new()
	stand.add_child(beast)
	beast.setup(kind, resting, fposmod(at.x * 0.37, 1.0))
	_map.horses.append(beast)


func boulder(at: Vector3, angle: float) -> void:
	var piece := add(at, angle, 60)
	piece.remains = "stones"
	piece.called = "boulder"
	piece.add_block(Vector3(1.6, 1.5, 1.2), Vector3(0, 0.5, 0))
	var draw := func(m: Masonry) -> void:
		m.boulder(Vector3(1.75, 1.75, 1.35), Vector3(0, 0.42, 0), Masonry.ROCK)
	piece.add_look(Masonry.shape("boulder %d" % (_map.pieces.size() % 3), draw), Masonry.material("scenery"))


func low_wall(at: Vector3, angle: float) -> void:
	var wall := add(at, angle, 20)
	wall.remains = "stones"
	wall.called = "wall"
	wall.add_block(Vector3(2.4, 1.5, 0.35), Vector3(0, 0.4, 0))
	wall.add_look(Masonry.shape("field wall %d" % (_map.pieces.size() % 3), _draw_low_wall), Masonry.material("scenery"))


## Dry stone, with a row of stones set on edge along the top.
func _draw_low_wall(m: Masonry) -> void:
	m.box(Vector3(2.4, 1.3, 0.40), Vector3(0, 0.30, 0), Masonry.RUBBLE)
	for end: float in [-1.0, 1.0]:
		for y: float in [0.0, 0.32, 0.64]:
			m.boulder(Vector3(m.random(0.35, 0.5), 0.36, m.random(0.44, 0.52)), Vector3(end * 1.13, y + 0.1, 0), Masonry.ROCK)
	var x := -1.15
	while x < 1.15:
		var wide := m.random(0.16, 0.27)
		m.boulder(Vector3(wide * 1.15, m.random(0.30, 0.40), m.random(0.40, 0.48)), Vector3(x + wide / 2, 1.0, 0), Masonry.ROCK)
		x += wide


## A two-wheeled cart, loaded with sacks. Its shafts point along +x.
func cart(at: Vector3, angle: float) -> void:
	var piece := add(at, angle, 18)
	piece.called = "cart"
	piece.add_block(Vector3(2.4, 0.9, 1.4), Vector3(-0.1, 0.95, 0))
	_map.give_look(piece, "cart", _draw_cart)


func _draw_cart(m: Masonry) -> void:
	m.block(Vector3(2.5, 0.07, 1.2), Transform3D(Basis(), Vector3(-0.1, 0.92, 0)), Masonry.BOARDS)
	for z: float in [-0.5, 0.5]:
		m.beam(Vector3(-1.35, 0.85, z), Vector3(1.2, 0.85, z * 0.95), 0.10, 0.09)
		m.beam(Vector3(1.15, 0.85, z * 0.95), Vector3(3.5, 1.06, z * 0.88), 0.09, 0.075)
	for z: float in [-0.62, 0.62]:
		for x: float in [-1.25, -0.5, 0.3, 1.05]:
			m.beam(Vector3(x, 0.85, z), Vector3(x, 1.52, z * 1.12), 0.06, 0.06)
		for y: float in [1.12, 1.36]:
			m.beam(Vector3(-1.35, y, z * 1.06), Vector3(1.15, y, z * 1.06), 0.15, 0.03)
		_draw_wheel(m, Vector3(-0.1, 0.66, z * 1.28), 0.66)
	m.beam(Vector3(-1.32, 1.24, -0.6), Vector3(-1.32, 1.24, 0.6), 0.34, 0.04)
	m.beam(Vector3(-0.1, 0.66, -0.85), Vector3(-0.1, 0.66, 0.85), 0.10, 0.10, Masonry.OAK, Vector3.UP)
	for i in 6:
		m.boulder(Vector3(0.75, 0.46, 0.55), Vector3(-0.95 + (i % 3) * 0.72, 1.16 + (i / 3) * 0.30, -0.27 + (i % 2) * 0.54), Masonry.CANVAS, Color(0.80, 0.70, 0.52))


## A spoked wheel that turns about z.
func _draw_wheel(m: Masonry, at: Vector3, radius: float) -> void:
	for i in 14:
		var turn := Basis(Vector3.BACK, i * TAU / 14)
		m.block(Vector3(radius * 0.46, 0.09, 0.07), Transform3D(turn, at + turn * Vector3(0, radius - 0.045, 0)), Masonry.OAK, Color(0.85, 0.82, 0.78))
	for i in 10:
		var out := Vector3(cos(i * TAU / 10), sin(i * TAU / 10), 0)
		m.beam(at + out * 0.08, at + out * (radius - 0.06), 0.045, 0.045)
	m.limb(at - Vector3(0, 0, 0.13), at + Vector3(0, 0, 0.13), 0.11, 0.11, 8, Masonry.OAK)


## Leaves between the camera and any of these points keep only their shadow.
func clear_leaves(from: Vector3, along: Array[Vector3]) -> void:
	for crown in crowns:
		if not is_instance_valid(crown):
			continue
		var middle := crown.global_position + Vector3.UP * 3.7
		var blocks := along.any(func(to: Vector3) -> bool: return Geometry3D.get_closest_point_to_segment(middle, from, to).distance_to(middle) < 2.6)
		crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if blocks \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func barrel(at: Vector3) -> void:
	var piece := add(at, at.x, 10)
	piece.called = "barrel"
	piece.add_block(Vector3(0.62, 0.92, 0.62), Vector3(0, 0.46, 0))
	var draw := func(m: Masonry) -> void:
		m.limb(Vector3(0, 0, 0), Vector3(0, 0.46, 0), 0.27, 0.34, 12, Masonry.OAK)
		m.limb(Vector3(0, 0.46, 0), Vector3(0, 0.92, 0), 0.34, 0.27, 12, Masonry.OAK)
		m.limb(Vector3(0, 0.86, 0), Vector3(0, 0.88, 0), 0.26, 0.0, 12, Masonry.BOARDS)
		for y: float in [0.10, 0.30, 0.62, 0.82]:
			var wide := 0.283 + 0.07 * (1.0 - absf(y + 0.02 - 0.46) / 0.46)
			m.limb(Vector3(0, y, 0), Vector3(0, y + 0.04, 0), wide, wide, 12, Masonry.OAK, Color(0.35, 0.36, 0.38))
	_map.give_look(piece, "barrel", draw)

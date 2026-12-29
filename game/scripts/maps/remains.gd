class_name Remains
extends RefCounted
## What is left lying where a piece of the scenery stood, on the squad's next visit.


## Which of these it leaves is the piece's `remains`.
static func leave(map: BattleMap, piece: Piece) -> void:
	heap(map, piece.remains, piece.transform, piece.index % 3)


static func heap(map: BattleMap, kind: String, at: Transform3D, which := 0) -> void:
	var node := MeshInstance3D.new()
	var draw: Callable = {"stump": _draw_stump, "stones": _draw_stones, "rubble": _draw_rubble, "sods": _draw_sods, "timbers": _draw_timbers}[kind]
	node.mesh = Masonry.shape("%s %d" % [kind, which], draw)
	node.material_override = Masonry.material("scenery")
	map.add_child(node)
	node.transform = at


static func _draw_stump(m: Masonry) -> void:
	m.limb(Vector3(0, -0.4, 0), Vector3(0.02, 0.35, 0), 0.40, 0.24)
	m.limb(Vector3(0.02, 0.33, 0), Vector3(0.02, 0.37, 0), 0.22, 0.0, 8, Masonry.BOARDS)


static func _draw_stones(m: Masonry) -> void:
	for i in 9:
		m.boulder(Vector3(m.random(0.25, 0.5), m.random(0.2, 0.36), m.random(0.25, 0.42)), Vector3(m.random(-1.0, 1.0), 0.02, m.random(-0.45, 0.45)), Masonry.ROCK)


## Broken stone and plaster, with charred timbers across it.
static func _draw_rubble(m: Masonry) -> void:
	for i in 14:
		var spread := m.random(-0.5, 0.5)
		m.boulder(Vector3(m.random(0.2, 0.46), m.random(0.14, 0.32), m.random(0.2, 0.4)), Vector3(m.random(-0.9, 0.9), 0.10 - absf(spread) * 0.1, spread), Masonry.RUBBLE if i % 3 else Masonry.PLASTER)
	for i in 3:
		var from := Vector3(m.random(-0.9, 0.0), 0.12, m.random(-0.5, 0.5))
		m.beam(from, from + Vector3(m.random(0.7, 1.2), m.random(0.0, 0.3), m.random(-0.4, 0.4)), 0.11, 0.11, Masonry.OAK)


## A turf wall slumps into a bank.
static func _draw_sods(m: Masonry) -> void:
	for i in 11:
		var spread := m.random(-0.7, 0.7)
		m.boulder(Vector3(m.random(0.4, 0.8), m.random(0.22, 0.42), m.random(0.35, 0.6)), Vector3(m.random(-0.85, 0.85), 0.14 - absf(spread) * 0.12, spread), Masonry.TURF if i % 3 else Masonry.EARTH)
	for i in 8:
		m.tuft(Vector3(m.random(-0.9, 0.9), 0.18, m.random(-0.4, 0.4)), 0.22, 0.14, Masonry.GRASS)


static func _draw_timbers(m: Masonry) -> void:
	for i in 9:
		var from := Vector3(m.random(-1.0, 0.1), m.random(0.03, 0.12), m.random(-0.6, 0.6))
		m.beam(from, from + Vector3(m.random(0.6, 1.3), m.random(0.0, 0.22), m.random(-0.5, 0.5)), 0.20, 0.05, Masonry.BOARDS if i % 3 else Masonry.OAK, Vector3.UP)

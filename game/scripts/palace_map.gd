class_name PalaceMap
extends CastleMap
## The Foe's palace, after Corvin Castle at Hunedoara in Transylvania: a crowd
## of tall, uneven towers with steep roofs, on a rock with a ravine about it.
## The way in is a long timber bridge on stone piers. A goat path goes down
## into the ravine and up the far side, to the ledge below the postern.

## The middle and the width of the goat path's two halves, and how far along x they run.
const PATH_WIDE := 1.75
const PATH := Vector2(7.0, 21.0)
const FAR_PATH_Z := 23.3
const NEAR_PATH_Z := 17.6
const DECK := 1.9
const SPANS := 4


func _init(held_by := Realm.Faction.FOE) -> void:
	super("palace", held_by)
	moat = Vector2(20.4, 29.4)
	bed = -6.2
	water = -5.55
	causeway = false
	hall_storeys = 3
	gloomy = true


func _towers() -> void:
	# No two alike: a slim painted tower by the gate, a broad drum, a square-roofed keep and the tallest at the back.
	_corner(Vector2(-1, 1), 2.7, 5, 9.5)
	_corner(Vector2(1, 1), 3.5, 3, 5.5)
	_corner(Vector2(1, -1), 3.0, 4, 7.5)
	_corner(Vector2(-1, -1), 3.8, 5, 8.0)
	# Turrets stand out from the walls above the ravine, each with its own spire.
	for z: float in [-9.0, -3.0, 3.0]:
		_turret(Vector2(1, z / WALLS), 4 if z == -3.0 else 3)
	for x: float in [-7.5, -1.5, 4.5]:
		_turret(Vector2(x / WALLS, -1), 4 if x == -1.5 else 3)
	_turret(Vector2(-1, 5.0 / WALLS), 3)


func _corner(at: Vector2, radius: float, storeys: int, spire: float) -> void:
	_raise_tower(MIDDLE + Vector3(at.x, 0, at.y) * TOWER_AT, radius, storeys, spire)


func _turret(at: Vector2, storeys: int) -> void:
	_raise_tower(MIDDLE + Vector3(at.x, 0, at.y) * (WALLS + 0.55), 1.15, storeys, 4.2)


func _raise_tower(at: Vector3, radius: float, storeys: int, spire: float) -> void:
	var tower := RoundTower.new()
	tower.radius = radius
	tower.storeys = storeys
	tower.capped = true
	tower.spire = spire
	tower.lit = 0.4
	tower.settle_at(Transform3D(Basis(), at))
	buildings.append(tower)


func _gate() -> Gatehouse:
	var gate := super()
	gate.storeys = 4
	gate.spire = 8.5
	return gate


# --- Ground ---

func _shape_ground() -> void:
	super()
	for z in points:
		for x in points:
			var i := z * points + x
			var p := _point(x, z)
			var cut := _in_moat(p)
			if cut > 0.02:
				# Broken rock, not a dug ditch.
				heights[i] += (sin(p.x * 1.9 + p.z * 0.7) * 0.35 + sin(p.z * 2.3 - p.x * 1.1) * 0.30) * sin(cut * PI)
			var way := _path(p)
			if way.y < 1.0:
				heights[i] = lerpf(way.x, heights[i], smoothstep(0.62, 1.0, way.y))


## The height of the goat path here, and how far from its middle this is, where 1 is its edge.
func _path(p: Vector3) -> Vector2:
	var down := bed * clampf((p.x - PATH.x) / (PATH.y - PATH.x), 0.0, 1.0)
	var best := Vector2(0, INF)
	for z: float in [FAR_PATH_Z, NEAR_PATH_Z]:
		var along := maxf(PATH.x - 1.5 - p.x, p.x - PATH.y)
		var off := maxf(absf(p.z - z) / PATH_WIDE, 1.0 + along if along > 0.0 else 0.0)
		if off < best.y:
			best = Vector2(down, off)
	return best


func is_soft(p: Vector3) -> bool:
	return _path(p).y > 1.0 and super(p)


func _ground_cover(p: Vector3, normal: Vector3) -> Color:
	var cover := super(p, normal)
	# Little grows here: bare earth shows through everywhere.
	var bare := 0.45 + 0.35 * sin(p.x * 0.7 + sin(p.z * 0.5) * 2.0) * cos(p.z * 0.6)
	return Color(maxf(cover.r, maxf(bare, 1.0 if _path(p).y < 1.0 else 0.0)), 1.0, cover.b if p.z < MIDDLE.z + moat.x else 0.0)


# --- Scenery ---

func _scatter_props() -> void:
	super()
	_bridge()
	_crags()


func _low_wall(at: Vector3, angle: float) -> void:
	# The nearest cover would be over the edge.
	super(at if at.z < 0.0 else Vector3(at.x * 1.25, at.y, 26.0 + absf(at.x) * 0.06), angle)


func _tree(at: Vector3, tree_scale: float) -> void:
	if _in_moat(at) > 0.05:
		return
	# Every tree near the palace is dead.
	var tree := _prop(at, at.x * 2.0, 12)
	tree.remains = "stump"
	tree.called = "tree"
	tree.add_block(Vector3(0.45, 3.0, 0.45), Vector3(0, 1.3, 0))
	tree.add_look(Masonry.shape("dead tree %d" % (pieces.size() % 3), _draw_dead_tree), Masonry.material("scenery")).scale = Vector3.ONE * tree_scale


func _draw_dead_tree(m: Masonry) -> void:
	var bark := Color(0.42, 0.40, 0.42)
	var at := Vector3(0, -0.4, 0)
	var way := Vector3(0.06, 1, 0.03)
	var thick := 0.34
	for i in 6:
		var next := at + way.normalized() * (1.15 - i * 0.06)
		m.limb(at, next, thick, thick * 0.78, 8, Masonry.BARK, bark)
		thick *= 0.78
		at = next
		way = (way + Vector3(m.random(-0.45, 0.45), 0.15, m.random(-0.45, 0.45))).normalized()
		if i > 0:
			for k in 2:
				var out := Vector3(m.random(-1, 1), m.random(0.15, 0.8), m.random(-1, 1)).normalized()
				var elbow := at + out * m.random(0.7, 1.2)
				m.limb(at, elbow, thick * 0.62, thick * 0.34, 5, Masonry.BARK, bark)
				for twig in 2:
					var tip := elbow + (out + Vector3(m.random(-0.8, 0.8), m.random(-0.1, 0.9), m.random(-0.8, 0.8))).normalized() * m.random(0.5, 1.0)
					m.limb(elbow, tip, thick * 0.32, 0.01, 4, Masonry.BARK, bark)


## Timber between tall stone piers. The sides are high enough to duck behind.
func _bridge() -> void:
	var near := MIDDLE.z + moat.x - 0.9
	var far := MIDDLE.z + moat.y + 0.9
	var length := (far - near) / SPANS
	for i in SPANS:
		var span := _prop(Vector3(0, 0, near + (i + 0.5) * length), 0.0, 90)
		span.called = "bridge"
		span.add_block(Vector3(DECK * 2, 0.24, length), Vector3(0, -0.08, 0))
		for x: float in [-1.0, 1.0]:
			span.add_block(Vector3(0.16, 1.0, length), Vector3(x * (DECK - 0.08), 0.5, 0))
		_show(span, "palace bridge", _draw_span.bind(length))
	for i in range(1, SPANS):
		var pier := _prop(Vector3(0, 0, near + i * length), 0.0, 300)
		pier.called = "pier"
		pier.add_block(Vector3(3.2, -bed + 0.4, 1.1), Vector3(0, bed / 2 - 0.35, 0))
		_show(pier, "palace pier", _draw_pier)
	# Whoever crossed without leave is still here.
	for at: Array in [[Vector3(-2.7, 0, far + 0.5), 0.5], [Vector3(2.8, 0, far + 0.2), -0.6]]:
		var post := _prop(at[0], at[1], 14)
		post.called = "gibbet"
		post.add_block(Vector3(0.3, 4.4, 0.3), Vector3(0, 2.2, 0))
		_show(post, "gibbet", _draw_gibbet)


func _draw_span(m: Masonry, length: float) -> void:
	var dark := Color(0.40, 0.37, 0.36)
	for k in 11:
		var z := (k - 5) * length / 11
		m.beam(Vector3(-DECK - m.random(0, 0.12), 0.0, z), Vector3(DECK + m.random(0, 0.12), 0.0, z), length / 11 - 0.02, 0.08, Masonry.OAK, Vector3.UP)
	for x: float in [-1.0, 1.0]:
		m.beam(Vector3(x * 1.3, -0.20, -length / 2), Vector3(x * 1.3, -0.20, length / 2), 0.24, 0.26)
		m.beam(Vector3(x * DECK, 0.98, -length / 2), Vector3(x * DECK, 0.98, length / 2), 0.13, 0.13)
		m.beam(Vector3(x * DECK, 0.12, -length / 2), Vector3(x * DECK, 0.12, length / 2), 0.11, 0.11)
		for k in 9:
			var z := (k - 4) * length / 9
			m.block(Vector3(0.05, 0.86, length / 9 - 0.015), Transform3D(Basis(), Vector3(x * (DECK - 0.03), 0.54, z)), Masonry.BOARDS, dark)
		m.beam(Vector3(x * DECK, -0.2, -length / 2 + 0.1), Vector3(x * DECK, 1.35, -length / 2 + 0.1), 0.17, 0.17)
		m.limb(Vector3(x * DECK, 1.35, -length / 2 + 0.1), Vector3(x * DECK, 1.75, -length / 2 + 0.1), 0.06, 0.0, 4, Masonry.CANVAS, Color(0.10, 0.10, 0.11))
		# Struts down to the piers.
		for end: float in [-1.0, 1.0]:
			m.beam(Vector3(x * 1.2, -0.25, end * length * 0.12), Vector3(x * 1.2, -1.5, end * (length / 2 - 0.4)), 0.17, 0.17)


func _draw_pier(m: Masonry) -> void:
	var low := bed - 0.6
	m.box(Vector3(3.0, -low - 0.42, 0.95), Vector3(0, (low - 0.42) / 2, 0), Masonry.RUBBLE)
	m.box(Vector3(3.3, 0.24, 1.2), Vector3(0, -0.52, 0), Masonry.ASHLAR)
	m.box(Vector3(3.3, 0.18, 1.15), Vector3(0, bed * 0.55, 0), Masonry.ASHLAR)
	m.box(Vector3(3.5, 1.4, 1.4), Vector3(0, bed + 0.2, 0), Masonry.RUBBLE)


func _draw_gibbet(m: Masonry) -> void:
	var iron := Color(0.11, 0.10, 0.10)
	var bone := Color(0.62, 0.57, 0.46)
	m.beam(Vector3(0, -0.4, 0), Vector3(0, 4.4, 0), 0.24, 0.24)
	m.beam(Vector3(0, 4.2, 0), Vector3(1.35, 4.2, 0), 0.18, 0.18)
	m.beam(Vector3(0, 3.4, 0), Vector3(0.8, 4.15, 0), 0.13, 0.13)
	m.limb(Vector3(1.2, 4.15, 0), Vector3(1.2, 3.55, 0), 0.02, 0.02, 4, Masonry.CANVAS, iron)
	for i in 7:
		var out := Vector3(cos(i * TAU / 7), 0, sin(i * TAU / 7))
		var from := Vector3(1.2, 3.55, 0)
		for y: Array in [[0.0, 0.0, 0.25, 0.30], [0.25, 0.30, 1.35, 0.26], [1.35, 0.26, 1.75, 0.0]]:
			m.limb(from + out * y[1] + Vector3.DOWN * y[0], from + out * y[3] + Vector3.DOWN * y[2], 0.016, 0.016, 4, Masonry.CANVAS, iron)
	for y: float in [3.28, 2.75, 2.22]:
		for i in 10:
			var a := i * TAU / 10
			var b := (i + 1) * TAU / 10
			m.limb(Vector3(1.2 + cos(a) * 0.29, y, sin(a) * 0.29), Vector3(1.2 + cos(b) * 0.29, y, sin(b) * 0.29), 0.018, 0.018, 4, Masonry.CANVAS, iron)
	m.ball(Vector3(1.24, 3.08, 0.05), 0.12, bone, 1.15)
	m.limb(Vector3(1.22, 2.95, 0.03), Vector3(1.16, 2.35, -0.04), 0.035, 0.05, 5, Masonry.CANVAS, bone)
	for i in 4:
		var y := 2.84 - i * 0.10
		for x: float in [-1.0, 1.0]:
			m.limb(Vector3(1.2, y, 0), Vector3(1.2 + x * 0.14, y - 0.05, 0.10), 0.014, 0.010, 4, Masonry.CANVAS, bone)
	m.limb(Vector3(1.10, 2.35, 0), Vector3(1.05, 1.95, 0.12), 0.03, 0.02, 5, Masonry.CANVAS, bone)
	m.limb(Vector3(1.24, 2.35, 0), Vector3(1.32, 1.98, 0.10), 0.03, 0.02, 5, Masonry.CANVAS, bone)


## The palace grows out of the rock: slabs of it stand up round the lip of the ravine.
func _crags() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1441
	for k in 4:
		var side := Basis(Vector3.UP, k * PI / 2)
		for i in 22:
			var along := -20.0 + i * 1.9 + rng.randf_range(-0.9, 0.9)
			var out := moat.x + rng.randf_range(0.1, 1.0)
			var at := MIDDLE + side * Vector3(along, 0, out)
			if absf(at.x) < 3.4 and at.z > 0.0 or maxf(absf(at.x), absf(at.z)) > half_size - 1.0 or _path(at).y < 2.4:
				continue
			if at.x < 0.0 and absf(at.z - POSTERN_Z) < 2.4:
				continue
			var crag := MeshInstance3D.new()
			crag.mesh = Masonry.shape("crag %d" % (i % 5), _draw_crag)
			crag.material_override = Masonry.material("scenery")
			crag.transform = Transform3D(side * Basis(Vector3.UP, rng.randf_range(-0.7, 0.7)), Vector3(at.x, ground_height(at) - rng.randf_range(1.6, 2.6), at.z)).scaled_local(Vector3.ONE * rng.randf_range(0.7, 1.25))
			add_child(crag)


func _draw_crag(m: Masonry) -> void:
	for j in 5:
		var lean := Basis.from_euler(Vector3(m.random(-0.05, 0.45), m.random(-0.6, 0.6), m.random(-0.30, 0.30)))
		var tall := m.random(1.6, 3.6)
		m.block(Vector3(m.random(0.5, 1.2), tall, m.random(0.5, 1.0)), Transform3D(lean, Vector3(m.random(-0.9, 0.9), tall * 0.40, m.random(-0.4, 0.5))), Masonry.ROCK, Color(0.50, 0.47, 0.50))

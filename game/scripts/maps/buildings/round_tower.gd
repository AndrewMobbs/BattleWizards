class_name RoundTower
extends Building
## A solid round tower at the corner of a castle, taller than the walls. Its
## place is the middle of its foot.

## How far the turret on its roof is from side to side, halved.
const TURRET := 1.0

var radius := 3.4
## Whether it has a pointed roof, instead of battlements open to the sky.
var capped := false
## The height of the roof, and the share of windows that are lit.
var spire := 5.9
var lit := 1.0
## The way from its middle to the turret over the head of its stair, if it has
## battlements. The stair winds up inside the thickness of the wall, so the turret
## stands at the edge of the roof and leaves the middle clear.
var turret := Vector3.BACK
## Lights in the windows, or black for none.
var glow := Color.BLACK


func _init() -> void:
	called = "tower"
	storeys = 3


func dress(walls: Color, roofs: Color, banners: Array, light: Color) -> void:
	super(walls, roofs, banners, light)
	glow = light


func is_stone(_level: int) -> bool:
	return true


func size() -> Vector2:
	return Vector2.ONE * radius * 2.0


func distance_to(p: Vector3) -> float:
	var local := _inverse * p
	return maxf(Vector2(local.x, local.z).length() - radius, 0.0)


func depth_inside(p: Vector3) -> float:
	var local := _inverse * p
	return radius - Vector2(local.x, local.z).length()


func encloses(p: Vector3) -> bool:
	return distance_to(p) < 0.4 and p.y > place.origin.y and p.y < place.origin.y + storeys * STOREY + (1.5 + spire * 0.8 if capped else 1.8)


func has_rooms() -> bool:
	return false


func build(map: BattleMap) -> void:
	_map = map
	var below: Piece = null
	for level in storeys + 1:
		var drum := new_piece(level)
		drum.transform = place * Transform3D(Basis(), Vector3.UP * level * STOREY)
		drum.support = below
		drum.hp = 160 if level < storeys else 60
		if level < storeys:
			drum.add_drum(radius, STOREY, Vector3.UP * STOREY / 2)
			give_look(drum, "round tower %d %.2f %s %.1f" % [level, radius, glow, lit], _draw_drum.bind(level))
		else:
			drum.add_drum(radius + 0.35, 1.7, Vector3.UP * 0.85)
			give_look(drum, "tower top %.2f %s" % [radius, "%.1f" % spire if capped else "%.2v" % turret], _draw_cap if capped else _draw_crown)
		below = drum


func _draw_drum(m: Masonry, level: int) -> void:
	var low := radius
	if level == 0:
		m.drum(radius + 0.55, radius + 0.04, -0.5, 1.3, Masonry.ASHLAR)
	m.drum(low, radius, 0.0, STOREY, Masonry.ASHLAR)
	# The tower is solid, which shows when what stands on this has been hidden or
	# has fallen.
	m.disc(radius, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.UP * (STOREY - 0.02)), Masonry.RUBBLE)
	if level == 1:
		m.drum(radius + 0.10, radius + 0.10, STOREY - 0.26, STOREY - 0.10, Masonry.ASHLAR)
		m.drum(radius + 0.10, radius, STOREY - 0.10, STOREY, Masonry.ASHLAR)
	var ring := 6 if radius > 2.0 else 3
	for i in ring:
		var around := Basis(Vector3.UP, (i + 0.5 * (level % 2)) * TAU / ring + 0.26)
		var at := Transform3D(around, around * Vector3(0, 1.5, radius * 0.995))
		if level >= 2:
			_draw_window(m, at, glow != Color.BLACK and (i * 7 + level * 3) % 10 < lit * 10.0)
		elif i % 2 == level % 2:
			Rampart.draw_loop(m, at)


func _draw_window(m: Masonry, at: Transform3D, burning: bool) -> void:
	m.block(Vector3(0.72, 1.25, 0.10), at, Masonry.ASHLAR)
	m.block(Vector3(0.44, 0.95, 0.13), at, Masonry.CANVAS, glow if burning else Color(0.06, 0.07, 0.09))
	m.block(Vector3(0.06, 0.95, 0.16), at, Masonry.ASHLAR)
	m.block(Vector3(0.90, 0.12, 0.24), at * Transform3D(Basis(), Vector3(0, 0.68, 0)), Masonry.ASHLAR)


## The top stands out on corbels, so that stones can be dropped through the gaps.
func _draw_corbels(m: Masonry) -> void:
	var count := roundi(radius * 5.9)
	for i in count:
		var around := Basis(Vector3.UP, i * TAU / count)
		for step in 3:
			m.block(Vector3(0.34, 0.24, 0.26 + step * 0.16), Transform3D(around, around * Vector3(0, -0.70 + step * 0.23, radius + 0.04 + step * 0.08)), Masonry.ASHLAR)


func _draw_crown(m: Masonry) -> void:
	_draw_corbels(m)
	var rim := radius + 0.36
	m.drum(rim, rim, -0.04, 0.85, Masonry.ASHLAR)
	m.disc(rim, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.UP * 0.12), Masonry.FLAGS)
	const COUNT := 10
	for i in COUNT:
		var around := Basis(Vector3.UP, i * TAU / COUNT)
		m.block(Vector3(rim * TAU / COUNT + 0.1, 0.85, 0.36), Transform3D(around, around * Vector3(0, 0.42, rim - 0.22)), Masonry.ASHLAR)
		if (around * Vector3.BACK).angle_to(turret) * rim > TURRET + 0.55:
			Rampart.draw_merlon(m, Transform3D(around, around * Vector3(0, 0.82, rim - 0.20)), Vector2(1.25, 0.95), 0.40)
	_draw_turret(m, turret * (rim + 0.12 - TURRET))


## It stands a little out from the battlements, with a door onto the roof.
func _draw_turret(m: Masonry, at: Vector3) -> void:
	m.drum(TURRET * 0.75, TURRET, -1.1, -0.1, Masonry.ASHLAR, Color.WHITE, 16, at)
	m.drum(TURRET, TURRET, -0.1, 3.1, Masonry.ASHLAR, Color.WHITE, 16, at)
	m.drum(TURRET + 0.08, TURRET + 0.08, 2.92, 3.1, Masonry.ASHLAR, Color.WHITE, 16, at)
	m.drum(TURRET + 0.20, 0.05, 3.1, 4.1, Masonry.TILES, Color.WHITE, 16, at)
	var inward := Transform3D(Basis(Vector3.UP, atan2(-turret.x, -turret.z)), at - turret * TURRET)
	m.block(Vector3(0.95, 2.05, 0.24), inward * Transform3D(Basis(), Vector3(0, 1.10, 0)), Masonry.ASHLAR)
	m.block(Vector3(0.65, 1.78, 0.30), inward * Transform3D(Basis(), Vector3(0, 1.00, 0)), Masonry.BOARDS)


func _draw_cap(m: Masonry) -> void:
	_draw_corbels(m)
	var rim := radius + 0.36
	m.drum(rim, rim, -0.04, 1.5, Masonry.ASHLAR)
	var over := minf(0.45, radius * 0.16)
	m.drum(rim + over, rim * 0.52, 1.35, 1.35 + spire * 0.5, Masonry.TILES, Color.WHITE, 24)
	m.drum(rim * 0.52, 0.05, 1.35 + spire * 0.5, 1.35 + spire, Masonry.TILES, Color.WHITE, 24)
	m.drum(rim + over, rim - 0.1, 1.34, 1.36, Masonry.BOARDS, Color.WHITE.darkened(0.5), 24)
	for i in 8:
		var around := Basis(Vector3.UP, i * TAU / 8 + 0.2)
		m.block(Vector3(0.34, 0.5, 0.06), Transform3D(around, around * Vector3(0, 0.85, rim * 0.99)), Masonry.CANVAS, Color(0.06, 0.07, 0.09))
	m.beam(Vector3(0, 1.1 + spire, 0), Vector3(0, 2.5 + spire, 0), 0.06, 0.06)
	m.ball(Vector3(0, 1.6 + spire, 0), 0.14, Color(0.7, 0.5, 0.2))

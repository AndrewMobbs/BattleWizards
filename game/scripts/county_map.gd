class_name CountyMap
extends Control
## Draws the land in ink and wash: terrain, borders, castles, who holds what,
## where the squad is, and where the next blows will fall.

signal chosen(hundred: int)

const SEA := Color("8fa7a5")
const SEA_LINE := Color("7b9594")
const INK := Color("33281f")
const LAND := {"coast": Color("c9c79a"), "moor": Color("bdb18f"), "waste": Color("dedfd8"), "mountain": Color("cfcdc4"), "lowland": Color("d3cb8f"), "forest": Color("a3ab7c")}
const SIDES := {Realm.Faction.NOBODY: Color(0, 0, 0, 0), Realm.Faction.PLAYER: Color(0.16, 0.36, 0.72, 0.50), Realm.Faction.FOE: Color(0.22, 0.05, 0.26, 0.66), Realm.Faction.WITCHFINDERS: Color(0.78, 0.30, 0.12, 0.45)}
const REACHED := Color("ffe48a")
const SQUAD := Color("f7e3a1")

var realm: Realm
var selected := -1:
	set(value):
		selected = value
		queue_redraw()
var _hover := -1
var _zoom := 1.0
var _corner := Vector2.ZERO
var _font := ThemeDB.fallback_font


func _ready() -> void:
	Atlas.survey()
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	const ROOM := Rect2(80, 5, 1455, 985)
	_zoom = minf(size.x / ROOM.size.x, size.y / ROOM.size.y)
	_corner = (size - ROOM.size * _zoom) / 2.0 - ROOM.position * _zoom
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var under := Atlas.hundred_at((event.position - _corner) / _zoom)
		if under != _hover:
			_hover = under
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var under := Atlas.hundred_at((event.position - _corner) / _zoom)
		if under >= 0:
			chosen.emit(under)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), SEA)
	if realm == null:
		return
	draw_set_transform(_corner, 0.0, Vector2.ONE * _zoom)
	for i in 4:
		draw_polyline(_closed(Atlas.coast), Color(SEA_LINE, 0.6 - i * 0.13), 10.0 + i * 14.0, true)
	var reach := realm.in_range()
	for i in Atlas.cells.size():
		draw_colored_polygon(Atlas.cells[i], LAND[Atlas.COUNTIES[Atlas.county_of(i)]["land"]].darkened(realm.counties[Atlas.county_of(i)].corruption * 0.0025))
	for i in Atlas.cells.size():
		_draw_terrain(i)
	for i in Atlas.cells.size():
		if SIDES[realm.holder(i)].a > 0.0:
			draw_colored_polygon(Atlas.cells[i], SIDES[realm.holder(i)])
	for i in Atlas.cells.size():
		draw_polyline(_closed(Atlas.cells[i]), Color(INK, 0.35), 1.2, true)
	_draw_county_borders()
	draw_polyline(_closed(Atlas.coast), INK, 3.0, true)
	for i: int in [_hover, selected]:
		if i >= 0:
			draw_polyline(_closed(Atlas.cells[i]), Color.WHITE if i == selected else Color(1, 1, 1, 0.6), 3.0, true)
	for i in Atlas.cells.size():
		if i in reach and i != realm.squad_at:
			draw_circle(Atlas.middles[i] + Vector2(0, -15 if Atlas.is_castle(i) else 0), 6.5, INK)
			draw_circle(Atlas.middles[i] + Vector2(0, -15 if Atlas.is_castle(i) else 0), 5.0, REACHED)
		_draw_place(i, i in reach)
	for i in Atlas.COUNTIES.size():
		var at: Vector2 = Atlas.middles[Atlas.castle_of(i)] + Vector2(0, 34)
		_write(Atlas.COUNTIES[i]["name"], at, 21, Color("fff6df"), 7)
	for threat in realm.threats:
		_draw_threat(Atlas.middles[threat["at"]] + Vector2(20, -16), SIDES[threat["by"]])
	_draw_squad(Atlas.middles[realm.squad_at] + Vector2(-20, -6))
	draw_set_transform(Vector2.ZERO)
	_draw_key()


func _closed(outline: PackedVector2Array) -> PackedVector2Array:
	var closed := outline.duplicate()
	closed.append(outline[0])
	return closed


## Thick lines wherever two hundreds of different counties meet.
func _draw_county_borders() -> void:
	for i in Atlas.cells.size():
		for j in Atlas.borders[i]:
			if j < i or Atlas.county_of(i) == Atlas.county_of(j):
				continue
			var line := PackedVector2Array()
			for p in _closed(Atlas.cells[i]):
				if _is_near(p, Atlas.cells[j]):
					line.append(p)
				elif line.size() > 1:
					draw_polyline(line, Color(INK, 0.85), 3.4, true)
					line = PackedVector2Array()
				else:
					line.clear()
			if line.size() > 1:
				draw_polyline(line, Color(INK, 0.85), 3.4, true)


func _is_near(p: Vector2, outline: PackedVector2Array) -> bool:
	for q in outline:
		if p.distance_squared_to(q) < 4.0:
			return true
	return false


## Small ink marks for hills, trees, peaks, reeds and fields.
func _draw_terrain(i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = i + 1
	var land: String = Atlas.COUNTIES[Atlas.county_of(i)]["land"]
	var ink := Color(INK, 0.42)
	var count: int = {"forest": 15, "mountain": 6, "waste": 5}.get(land, 6)
	var marks: Array[Vector2] = []
	for k in count:
		marks.append(Atlas.middles[i] + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(22, 52))
	marks.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	for p in marks:
		if not Geometry2D.is_point_in_polygon(p + Vector2(0, 4), Atlas.cells[i]):
			continue
		var tall := rng.randf_range(0.8, 1.25)
		match land:
			"forest":
				draw_colored_polygon([p + Vector2(-5, 3) * tall, p + Vector2(0, -11) * tall, p + Vector2(5, 3) * tall], Color("5f6e4b"))
				draw_polyline([p + Vector2(-5, 3) * tall, p + Vector2(0, -11) * tall, p + Vector2(5, 3) * tall], ink, 1.2, true)
			"mountain", "waste":
				var peak := tall * (1.5 if land == "mountain" else 0.9)
				draw_colored_polygon([p + Vector2(-12, 5) * peak, p + Vector2(-1, -11) * peak, p + Vector2(12, 5) * peak], Color("f1f1ec"))
				draw_colored_polygon([p + Vector2(-1, -11) * peak, p + Vector2(12, 5) * peak, p + Vector2(2, 5) * peak], Color("a9a79f"))
				draw_polyline([p + Vector2(-12, 5) * peak, p + Vector2(-1, -11) * peak, p + Vector2(12, 5) * peak], ink, 1.4, true)
			"lowland":
				for line in 3:
					draw_line(p + Vector2(-8, line * 3.5 - 4), p + Vector2(8, line * 3.5 - 6), Color("8d8a4e", 0.6), 1.3, true)
			_:
				draw_arc(p, 8.0 * tall, PI, TAU, 10, ink, 1.4, true)


func _draw_key() -> void:
	var at := Vector2(18, 18)
	for side: Realm.Faction in [Realm.Faction.PLAYER, Realm.Faction.FOE, Realm.Faction.WITCHFINDERS]:
		draw_rect(Rect2(at, Vector2(18, 14)), LAND["lowland"])
		draw_rect(Rect2(at, Vector2(18, 14)), SIDES[side])
		draw_rect(Rect2(at, Vector2(18, 14)), INK, false, 1.2)
		draw_string(_font, at + Vector2(26, 13), Realm.SIDE_NAMES[side], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)
		at.y += 22
	draw_circle(at + Vector2(9, 7), 5.0, REACHED)
	draw_arc(at + Vector2(9, 7), 5.5, 0, TAU, 16, INK, 1.4, true)
	draw_string(_font, at + Vector2(26, 13), "In reach this week", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)


func _draw_place(i: int, in_reach: bool) -> void:
	var at := Atlas.middles[i]
	if i == realm.home:
		draw_arc(at, 11, 0, TAU, 24, Color("fff6df"), 3.0, true)
		for k in 5:
			var a := Vector2.from_angle(-PI / 2 + k * TAU * 2 / 5) * 10
			draw_line(at + a, at + Vector2.from_angle(-PI / 2 + (k + 1) * TAU * 2 / 5) * 10, Color("fff6df"), 1.6, true)
	elif Atlas.is_castle(i):
		_draw_castle(at, realm.counties[Atlas.county_of(i)].corruption >= 90.0)
	elif not in_reach:
		draw_circle(at, 3.2, INK)
	if not Atlas.is_castle(i) and (i == _hover or i == selected or i == realm.home):
		_write(Atlas.name_of(i), at + Vector2(0, 22), 15, Color("fff6df"), 5)


func _draw_castle(at: Vector2, palace: bool) -> void:
	var stone := Color("4a2a5c") if palace else Color("efe6d0")
	for tower: Vector3 in ([Vector3(-9, 14, 5), Vector3(9, 14, 5), Vector3(0, 27, 6)] if palace else [Vector3(-9, 13, 6), Vector3(9, 13, 6), Vector3(0, 17, 8)]):
		var box := Rect2(at.x + tower.x - tower.z / 2, at.y + 8 - tower.y, tower.z, tower.y)
		draw_rect(box, stone)
		draw_rect(box, INK, false, 1.4)
		if palace:
			var spire := PackedVector2Array([box.position + Vector2(-2, 0), box.position + Vector2(box.size.x / 2, -10), box.position + Vector2(box.size.x + 2, 0)])
			draw_colored_polygon(spire, Color("1c1026"))
	draw_rect(Rect2(at + Vector2(-9, 0), Vector2(18, 8)), stone)
	draw_rect(Rect2(at + Vector2(-9, 0), Vector2(18, 8)), INK, false, 1.4)


## Crossed swords in the colour of whoever is coming.
func _draw_threat(at: Vector2, colour: Color) -> void:
	draw_circle(at, 12, Color("fff6df"))
	draw_arc(at, 12, 0, TAU, 24, Color(colour, 1.0), 3.0, true)
	for side: float in [-1.0, 1.0]:
		draw_line(at + Vector2(-7 * side, 7), at + Vector2(7 * side, -7), INK, 2.2, true)
		draw_line(at + Vector2(-6.5 * side, 2), at + Vector2(-2 * side, 6.5), INK, 2.2, true)


func _draw_squad(at: Vector2) -> void:
	draw_line(at + Vector2(0, 12), at + Vector2(0, -26), INK, 3.0, true)
	var flag := PackedVector2Array([at + Vector2(1, -26), at + Vector2(25, -21), at + Vector2(17, -16), at + Vector2(25, -10), at + Vector2(1, -8)])
	draw_colored_polygon(flag, SQUAD)
	draw_polyline(_closed(flag), INK, 1.6, true)
	draw_arc(at + Vector2(9, -17), 4, 0, TAU, 12, Color("2a5cb8"), 2.0, true)


func _write(text: String, at: Vector2, font_size: int, colour: Color, outline: int) -> void:
	var wide := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string_outline(_font, at - Vector2(wide / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, Color(INK, 0.9))
	draw_string(_font, at - Vector2(wide / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)

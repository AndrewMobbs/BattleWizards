class_name CountyMap
extends Control
## The county map, drawn as a hand-coloured engraving of the 1570s: terrain,
## borders, castles, who holds what, where the squad is, and where the next
## blows will fall. Chart draws the pictures on it.

signal chosen(hundred: int)

const PAPER := Chart.PAPER
const INK := Chart.INK
const SEA := Color("a9b6a8")
const SEA_LINE := Color("76897f")
const RIVER := Color("6f93a0")
## A light wash over each kind of land.
const LAND := {"coast": Color("e6dfb4"), "moor": Color("dfcfa4"), "waste": Color("ece9dc"), "mountain": Color("e4dcc6"), "lowland": Color("ede2b6"), "forest": Color("d5d9ab")}
## The colour painted along the inside of each county's border.
const EDGES: Array[Color] = [Color("6f9a5a"), Color("dfae34"), Color("c86a62"), Color("dfae34"), Color("6f9a5a"), Color("d98242"), Color("dfae34"), Color("c86a62"), Color("6f9a5a"), Color("6f9a5a"), Color("d98242"), Color("c86a62")]
## The shade of a place where the law has failed, and the order at which none of
## it shows.
const SOOT := Color("2b2622")
const ORDERLY := 60.0
const PALE := Color("f3e8cf")
const NIGHT := Color("2c1a33")
const REACHED := Color("ffd84f")
const SQUAD := Color("f7e3a1")
const ROOM := Rect2(30, -62, 1580, 1172)
const ROAD := Color("e9d7a6")

var realm: Realm:
	set(value):
		realm = value
		_draw_again([_ink])
var selected := -1:
	set(value):
		selected = value
		_marks.queue_redraw()
## The part of the map that is shown, which is all of it unless a page is about one
## county.
var view := ROOM:
	set(value):
		if value != view:
			view = value
			if is_node_ready():
				_fit()
var _hover := -1
var _zoom := 1.0
var _corner := Vector2.ZERO
## Everything but the marks takes thousands of strokes to draw. It's printed on
## a picture of its own, which is only made again when something in it changes.
var _press := SubViewport.new()
## The ink has a picture of its own again, laid over the washes. It never
## changes, and most of the strokes are in it.
var _plate := SubViewport.new()
var _inked := TextureRect.new()
var _print := TextureRect.new()
var _paper := Control.new()
var _washes := Control.new()
var _ink := Control.new()
var _names := Control.new()
var _marks := Control.new()
var _shader := ShaderMaterial.new()
var _outlines: Array[PackedVector2Array] = []
## Who held each hundred, how lawless it was, and how corrupted each county was, when the washes and
## names were last drawn.
var _drawn := []


func _ready() -> void:
	Atlas.survey()
	_shader.shader = load("res://shaders/chart.gdshader")
	for press: SubViewport in [_press, _plate]:
		press.disable_3d = true
		press.gui_disable_input = true
		press.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_press)
	# Inside the other, so that it is ready when the other is printed.
	_press.add_child(_plate)
	_plate.transparent_bg = true
	for picture: Array in [[_print, _press], [_inked, _plate]]:
		var shown: TextureRect = picture[0]
		shown.texture = picture[1].get_texture()
		shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shown.mouse_filter = MOUSE_FILTER_IGNORE
	# What is drawn on nothing already has its colours lessened by its thinness.
	var over := CanvasItemMaterial.new()
	over.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_inked.material = over
	add_child(_print)
	# Only the washes, names and marks change from week to week.
	for layer: Array in [[_paper, _draw_paper], [_washes, _draw_washes], [_ink, _draw_ink], [_names, _draw_names], [_marks, _draw_marks]]:
		var sheet: Control = layer[0]
		sheet.mouse_filter = MOUSE_FILTER_IGNORE
		sheet.material = null if sheet == _marks else _shader
		sheet.draw.connect(layer[1])
		if sheet == _marks:
			add_child(sheet)
			sheet.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		else:
			(_plate if sheet == _ink else _press).add_child(sheet)
			if sheet == _ink:
				_press.add_child(_inked)
	for county in Atlas.COUNTIES.size():
		_outlines.append(_outline_of(county))
	resized.connect(_fit)
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	_zoom = minf(size.x / view.size.x, size.y / view.size.y)
	_corner = (size - view.size * _zoom) / 2.0 - view.position * _zoom
	_shader.set_shader_parameter("sheet", size)
	# One dot of the print for each dot of the screen, whatever the window's size.
	var fine := get_viewport().get_final_transform().get_scale().x
	for press: SubViewport in [_press, _plate]:
		press.size = Vector2i((size * fine).ceil()).max(Vector2i(2, 2))
		press.canvas_transform = Transform2D.IDENTITY.scaled(Vector2.ONE * fine)
		press.oversampling_override = fine
	_print.size = Vector2(_press.size) / fine
	_inked.size = _print.size
	for sheet: Control in [_paper, _washes, _ink, _names]:
		sheet.size = size
	_marks.queue_redraw()
	_draw_again([_paper, _washes, _ink, _names])


func _draw_again(sheets: Array[Control]) -> void:
	for sheet in sheets:
		sheet.queue_redraw()
	if _ink in sheets:
		_plate.render_target_update_mode = SubViewport.UPDATE_ONCE
	_press.render_target_update_mode = SubViewport.UPDATE_ONCE


## Called whenever something has happened in the realm.
func _draw() -> void:
	_marks.queue_redraw()
	if realm == null:
		return
	var state := []
	for i in Atlas.cells.size():
		state.append(realm.holder(i))
		state.append(roundi(_disorder(i) * 20.0))
	for county in realm.counties:
		state.append(county.corruption)
	if state != _drawn:
		_drawn = state
		_draw_again([_washes, _names])


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var under := Atlas.hundred_at((event.position - _corner) / _zoom)
		if under != _hover:
			_hover = under
			_marks.queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var under := Atlas.hundred_at((event.position - _corner) / _zoom)
		if under >= 0:
			chosen.emit(under)


# --- Shapes ---

## All the hundreds of a county joined together.
func _outline_of(county: int) -> PackedVector2Array:
	var whole := PackedVector2Array()
	var left := Atlas.hundreds_of(county)
	while not left.is_empty():
		var joined := false
		for i: int in left:
			if whole.is_empty():
				whole = Atlas.cells[i]
			else:
				# A hair larger, so that no gap is left along the join.
				var both := Geometry2D.merge_polygons(whole, Geometry2D.offset_polygon(Atlas.cells[i], 0.4)[0])
				if both.filter(func(p: PackedVector2Array) -> bool: return not Geometry2D.is_polygon_clockwise(p)).size() != 1:
					continue
				whole = Atlas.biggest(both)
			left.erase(i)
			joined = true
			break
		if not joined:
			break
	return whole


# --- Paper ---

func _draw_paper() -> void:
	_paper.draw_rect(Rect2(Vector2.ZERO, size), Color("d9c69c"))
	_paper.draw_set_transform(_corner, 0.0, Vector2.ONE * _zoom)
	_paper.draw_rect(ROOM, SEA)
	# The sea is engraved in fine wavering lines.
	var y := ROOM.position.y
	while y < ROOM.end.y:
		var line := PackedVector2Array()
		for i in 80:
			var x := ROOM.position.x + i * ROOM.size.x / 79
			line.append(Vector2(x, y + sin(x * 0.045 + y * 0.31) * 1.1 + sin(x * 0.013 + y * 0.07) * 1.6))
		_paper.draw_polyline(line, Color(SEA_LINE, 0.55), 1.1)
		y += 5.2
	var beyond := Atlas.roughen(Atlas.BEYOND)
	for i in 5:
		var strength := Color("5f7f84", 0.30 - i * 0.05)
		for island in Waters.islands:
			_paper.draw_polyline(Chart.closed(island), strength, 3.0 + i * 5.0, true)
		_paper.draw_polyline(Chart.closed(Atlas.coast), strength, 6.0 + i * 11.0, true)
		_paper.draw_polyline(beyond, strength, 6.0 + i * 11.0, true)
	_paper.draw_colored_polygon(beyond, PAPER)
	_paper.draw_polyline(beyond, INK, 1.6, true)
	# A headland cut off from its hundred by a sea-loch still has to be land.
	_paper.draw_colored_polygon(Atlas.coast, LAND["coast"])
	for island in Waters.islands:
		_paper.draw_colored_polygon(island, LAND["coast"])
	for i in Atlas.cells.size():
		var land: String = Atlas.COUNTIES[Atlas.county_of(i)]["land"]
		_paper.draw_colored_polygon(Atlas.cells[i], LAND[land])


# --- Washes ---

func _draw_washes() -> void:
	if realm == null:
		return
	_washes.draw_set_transform(_corner, 0.0, Vector2.ONE * _zoom)
	for i in Atlas.cells.size():
		var rot := realm.counties[Atlas.county_of(i)].corruption * 0.0026
		if rot > 0.01:
			_washes.draw_colored_polygon(Atlas.cells[i], Color(0.13, 0.07, 0.15, rot))
	for i in Atlas.cells.size():
		var wash: Color = Faction.SIDES[realm.holder(i)]["wash"]
		if wash.a > 0.0:
			_washes.draw_colored_polygon(Atlas.cells[i], wash)
			# Watercolour gathers and dries darker at its edge.
			for ring in Geometry2D.offset_polygon(Atlas.cells[i], -2.5):
				_washes.draw_polyline(Chart.closed(ring), Color(wash.darkened(0.25), 0.35), 5.0, true)
	for county in _outlines.size():
		for ring in Geometry2D.offset_polygon(_outlines[county], -2.5):
			_washes.draw_polyline(Chart.closed(ring), Color(EDGES[county], 0.7), 5.0, true)
	for i in Atlas.cells.size():
		_smudge(_washes, Atlas.cells[i], _disorder(i))


## How far a hundred is from being orderly, from 0 to 1. A creature's lair has no
## law to break.
func _disorder(at: int) -> float:
	if realm.creature_at(at) and realm.hundreds[at].intruder < 0:
		return 0.0
	# Lawless places should stand out from those that are only unruly.
	return pow(clampf(1.0 - realm.hundreds[at].order / ORDERLY, 0.0, 1.0), 1.5)


## Soot that is darkest at the border of a place and fades towards the middle, and
## comes further in the less law there is.
static func _smudge(sheet: Control, place: PackedVector2Array, disorder: float) -> void:
	if disorder <= 0.0:
		return
	var deep := lerpf(5.0, 26.0, disorder)
	var strokes := ceili(deep / 2.0)
	for i in strokes:
		var share := (i + 0.5) / strokes
		for ring in Geometry2D.offset_polygon(place, -share * deep):
			sheet.draw_polyline(Chart.closed(ring), Color(SOOT, lerpf(0.35, 0.75, disorder) * (1.0 - share)), deep / strokes + 0.6, true)


# --- Ink ---

func _draw_ink() -> void:
	if realm == null:
		return
	_ink.draw_set_transform(_corner, 0.0, Vector2.ONE * _zoom)
	var chart := Chart.new(_ink)
	_draw_waters(chart)
	for i in Atlas.cells.size():
		_ink.draw_polyline(Chart.closed(Atlas.cells[i]), Color(INK, 0.45), 1.1, true)
	for outline in _outlines:
		_draw_dotted(outline)
	_ink.draw_polyline(Chart.closed(Atlas.coast), INK, 2.2, true)
	for island in Waters.islands:
		_ink.draw_polyline(Chart.closed(island), INK, 1.6, true)
	_draw_roads(chart)
	var marks := marks_on_land()
	marks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["at"].y < b["at"].y)
	for mark in marks:
		chart.callv(mark["draw"], [mark["at"]] + mark.get("with", []))
	_draw_ornaments(chart)


func _draw_waters(chart: Chart) -> void:
	for i in Waters.bogs.size():
		chart.bog(Waters.bogs[i], Waters.BOGS[i]["fen"])
	for bank in [true, false]:
		for river in Waters.courses.size():
			var course := Waters.courses[river]
			for i in course.size() - 1:
				var wide := Waters.widths[river][i]
				_ink.draw_line(course[i], course[i + 1], INK if bank else RIVER, wide + 1.8 if bank else wide, true)
		# Rivers run through the lakes, so nothing of them shows there.
		for lake in Waters.lakes:
			if bank:
				_ink.draw_polyline(Chart.closed(lake), INK, 2.6, true)
			else:
				chart.lake(lake, RIVER)


func _draw_roads(chart: Chart) -> void:
	for bank in [true, false]:
		for stretch in Roads.stretches:
			_ink.draw_polyline(stretch["course"], Color(INK, 0.85) if bank else ROAD, 3.8 if bank else 2.1, true)
	for bridge in Roads.bridges:
		chart.bridge(bridge["at"], bridge["along"], bridge["wide"])


## Names are pale where the Foe has darkened the land.
func _draw_names() -> void:
	if realm == null:
		return
	_names.draw_set_transform(_corner, 0.0, Vector2.ONE * _zoom)
	var chart := Chart.new(_names)
	var written: Array[Rect2] = []
	for i in Atlas.COUNTIES.size():
		var at := Atlas.middles[Atlas.castle_of(i)] + Vector2(0, 37)
		var dark := realm.holder(Atlas.castle_of(i)) == Faction.FOE
		chart.write(Atlas.COUNTIES[i]["name"], at, 28, Fonts.capitals, PALE if dark else INK, 2.0, Color(NIGHT if dark else PAPER, 0.9))
		written.append(_room_for(Atlas.COUNTIES[i]["name"], at, 28, Fonts.capitals, 2.0))
	for i in Atlas.cells.size():
		if not Atlas.is_castle(i):
			var dark := realm.holder(i) == Faction.FOE
			chart.write(Atlas.name_of(i), _label_at(i, written), 18, Fonts.italic, PALE if dark else INK, 0.0, Color(NIGHT if dark else PAPER, 0.88))


func _room_for(text: String, at: Vector2, font_size: int, font: Font, spread := 0.0) -> Rect2:
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + spread * text.length()
	return Rect2(at.x - wide / 2, at.y - font_size * 0.62, wide, font_size * 0.75)


## Under the place, or as near as it can go without crossing a county's name.
func _label_at(i: int, written: Array[Rect2]) -> Vector2:
	for shift: float in [24.0, 34.0, 44.0, -15.0, -28.0]:
		var at := Atlas.middles[i] + Vector2(0, shift)
		var room := _room_for(Atlas.name_of(i), at, 18, Fonts.italic)
		if not written.any(func(other: Rect2) -> bool: return other.intersects(room)):
			return at
	return Atlas.middles[i] + Vector2(0, 24)


## A dotted line, as county borders are engraved.
func _draw_dotted(outline: PackedVector2Array) -> void:
	for i in outline.size():
		if i % 2 == 0:
			_ink.draw_line(outline[i], outline[(i + 1) % outline.size()], INK, 2.6, true)


func _draw_ornaments(chart: Chart) -> void:
	chart.ship(Vector2(420, 1010), 1.5)
	chart.ship(Vector2(88, 738), 0.85, -1.0)
	chart.ship(Vector2(1000, 975), 0.9, -1.0)
	chart.serpent(Vector2(600, 1042), 1.05)
	chart.whale(Vector2(145, 205), 1.0)
	chart.compass(Vector2(1135, 1000), 58)
	chart.write("The Western Sea", Vector2(250, 935), 34, Fonts.italic, Color(INK, 0.85), 4.0, Color(SEA, 0.8))
	chart.write("Here the roads end", Vector2(1484, 128), 19, Fonts.italic)
	var title := Rect2(1274, 726, 290, 142)
	chart.strapwork(title, Color("8b6a86"))
	var middle := title.get_center().x
	chart.write("The Twelve Counties", Vector2(middle, 768), 31, Fonts.capitals, INK, 0.0, Color(PAPER, 0))
	chart.write("with their hundreds, castles", Vector2(middle, 796), 20, Fonts.italic, INK, 0.0, Color(PAPER, 0))
	chart.write("& rivers, truly set down for", Vector2(middle, 819), 20, Fonts.italic, INK, 0.0, Color(PAPER, 0))
	chart.write("the College of Magic", Vector2(middle, 846), 23, Fonts.capitals, Chart.RED, 0.0, Color(PAPER, 0))
	chart.scale_bar(Vector2(1274, 1014), 290.0 / 3.0, 3)
	chart.write("Hundreds crossed in a week of marching", Vector2(middle, 1062), 17, Fonts.italic, INK, 0.0, Color(SEA, 0.7))
	_draw_key(chart)
	chart.border(ROOM)
	var centre := ROOM.get_center()
	for quarter: Array in [["Septentrio", Vector2(centre.x, ROOM.position.y + 12.5), 0.0], ["Meridies", Vector2(centre.x, ROOM.end.y - 12.5), 0.0],
			["Occidens", Vector2(ROOM.position.x + 12.5, centre.y), -PI / 2], ["Oriens", Vector2(ROOM.end.x - 12.5, centre.y), PI / 2]]:
		_ink.draw_set_transform(_corner + quarter[1] * _zoom, quarter[2], Vector2.ONE * _zoom)
		_ink.draw_rect(Rect2(-62, -10, 124, 20), PAPER)
		_ink.draw_rect(Rect2(-62, -10, 124, 20), INK, false, 1.2, true)
		chart.write(quarter[0], Vector2(0, 6), 18, Fonts.capitals, INK, 2.0, Color(PAPER, 0))


func _draw_key(chart: Chart) -> void:
	var panel := Rect2(82, -18, 194, 150)
	chart.strapwork(panel, Color("6f8f6a"), false)
	var at := panel.position + Vector2(12, 9)
	for side: Faction.Side in [Faction.PLAYER, Faction.FOE, Faction.WITCHFINDERS]:
		var patch := Rect2(at, Vector2(20, 15))
		_ink.draw_rect(patch, LAND["lowland"])
		_ink.draw_rect(patch, Faction.SIDES[side]["wash"])
		_ink.draw_rect(patch, INK, false, 1.1, true)
		_ink.draw_string(Fonts.roman, at + Vector2(30, 14), Faction.name_of(side), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK)
		at.y += 23
	var lawless := Rect2(at, Vector2(20, 15))
	_ink.draw_rect(lawless, LAND["lowland"])
	for i in 5:
		_ink.draw_rect(lawless.grow(-0.5 - i), Color(SOOT, 0.75 - i * 0.15), false, 1.4)
	_ink.draw_rect(lawless, INK, false, 1.1, true)
	_ink.draw_string(Fonts.roman, at + Vector2(30, 14), "Lawless", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK)
	at.y += 23
	_draw_claws(_ink, at + Vector2(11, 8), true, 0.9)
	_ink.draw_string(Fonts.roman, at + Vector2(30, 14), "Monsters", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK)
	at.y += 23
	_draw_reached(_ink, at + Vector2(10, 8))
	_ink.draw_string(Fonts.roman, at + Vector2(30, 14), "In reach this week", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK)


## Every hill, tree and town, before they are sorted from north to south: which
## function of Chart draws it, where, and what else that needs to know.
func marks_on_land() -> Array[Dictionary]:
	var marks: Array[Dictionary] = []
	for i in Atlas.cells.size():
		var at := Atlas.middles[i]
		if realm.hundreds[i].style == "college":
			marks.append({"draw": "college", "at": at})
		elif Atlas.is_castle(i):
			marks.append({"draw": "castle", "at": at, "with": [Atlas.COUNTIES[Atlas.county_of(i)]["name"] == "Blackwold"]})
		else:
			marks.append({"draw": {Hundred.Kind.TOWN: "town", Hundred.Kind.FARM: "village"}.get(realm.hundreds[i].kind, "spot"), "at": at})
		_clothe(i, marks)
	for island: Array in Waters.ISLANDS:
		if island[1] >= 9.0:
			marks.append({"draw": "hill", "at": island[0] + Vector2(0, island[1] * 0.35), "with": [island[1] / 21.0]})
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var beyond := Atlas.roughen(Atlas.BEYOND)
	for row in 13:
		for column in 5:
			var p := Vector2(1385 + column * 48 + rng.randf_range(-14, 14), 92 + row * 45 + rng.randf_range(-10, 10))
			var clear := Geometry2D.is_point_in_polygon(p, beyond) and p.x < ROOM.end.x - 44 and not Rect2(1385, 108, 200, 46).has_point(p)
			for q in Atlas.coast:
				clear = clear and q.distance_to(p) > 24.0
			if clear and Atlas.hundred_at(p) < 0:
				marks.append({"draw": "peak", "at": p, "with": [rng.randf_range(1.2, 1.9), row < 5]})
	return marks


## Whether a river, lake, bog or road is in the way of drawing something here.
func _is_wet_or_trodden(p: Vector2) -> bool:
	var near := func(course: PackedVector2Array, gap: float) -> bool:
		return Array(course).any(func(q: Vector2) -> bool: return q.distance_squared_to(p) < gap)
	return Waters.courses.any(near.bind(170.0)) or Roads.stretches.any(func(stretch: Dictionary) -> bool: return near.call(stretch["course"], 90.0)) \
			or (Waters.lakes + Waters.bogs).any(func(shape: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, shape) or near.call(shape, 120.0))


## Scatters what grows on one hundred, clear of its name, its town, water and roads.
func _clothe(i: int, marks: Array[Dictionary]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = i + 1
	var county: Dictionary = Atlas.COUNTIES[Atlas.county_of(i)]
	var land: String = county["land"]
	var middle := Atlas.middles[i]
	var taken := Rect2(middle + Vector2(-78, -34), Vector2(156, 78)) if Atlas.is_castle(i) else Rect2(middle + Vector2(-46, -24), Vector2(92, 53))
	var inside := Geometry2D.offset_polygon(Atlas.cells[i], -9.0)
	if inside.is_empty():
		return
	var gap: float = {"forest": 11.5, "mountain": 25.0, "waste": 25.0, "moor": 23.0}.get(land, 25.0)
	var placed: Array[Vector2] = []
	for attempt in 260:
		var p := middle + Vector2(rng.randf_range(-105, 105), rng.randf_range(-90, 90))
		if not Geometry2D.is_point_in_polygon(p, inside[0]) or taken.has_point(p) or placed.any(func(q: Vector2) -> bool: return q.distance_to(p) < gap):
			continue
		if _is_wet_or_trodden(p + Vector2(0, -4)):
			continue
		placed.append(p)
		var chance := rng.randf()
		var grown := rng.randf_range(0.85, 1.2)
		match land:
			"forest":
				if county["name"] == "Blackwold":
					marks.append({"draw": "fir", "at": p, "with": [grown * 1.1, Color("3d4a38").lerp(Color("55603f"), rng.randf())]})
				else:
					marks.append({"draw": "tree", "at": p, "with": [grown, Color("667a3e").lerp(Color("8a9450"), rng.randf())]})
			"mountain":
				marks.append({"draw": "peak", "at": p, "with": [grown * 1.15, chance < 0.6]})
			"waste":
				marks.append({"draw": "peak", "at": p, "with": [grown * 0.8, true]} if chance < 0.5 else {"draw": "tuft", "at": p} if chance < 0.75 else {"draw": "hill", "at": p, "with": [grown * 0.9, Color("cfcab4")]})
			"moor":
				marks.append({"draw": "hill", "at": p, "with": [grown * 1.05, Color("a98d5c")]} if chance < 0.6 else {"draw": "tuft", "at": p})
			"coast":
				marks.append({"draw": "hill", "at": p, "with": [grown]} if chance < 0.5 else {"draw": "tree", "at": p, "with": [0.8]} if chance < 0.75 else {"draw": "tuft", "at": p})
			_:
				if chance < 0.45:
					for k in 3:
						marks.append({"draw": "tree", "at": p + Vector2(k * 7 - 7, 4 if k == 1 else 0), "with": [0.72]})
				elif chance < 0.65:
					marks.append({"draw": "house", "at": p, "with": [0.7]})
				elif chance < 0.85:
					marks.append({"draw": "hill", "at": p, "with": [grown * 0.75, Color("b3b06c")]})


# --- Marks ---

func _draw_marks() -> void:
	if realm == null:
		return
	_marks.draw_set_transform(_corner, 0.0, Vector2.ONE * _zoom)
	for i: int in [_hover, selected]:
		if i >= 0:
			_marks.draw_polyline(Chart.closed(Atlas.cells[i]), Color(INK, 0.8), 7.0 if i == selected else 4.0, true)
			_marks.draw_polyline(Chart.closed(Atlas.cells[i]), Color("fffaf0") if i == selected else Color(1, 1, 1, 0.75), 3.6 if i == selected else 2.2, true)
	_draw_home(Atlas.middles[realm.home] + Vector2(0, -44 if Atlas.is_castle(realm.home) else -20))
	for i in Atlas.cells.size():
		if realm.creature_at(i) or realm.hundreds[i].stalked >= 0:
			_draw_claws(_marks, Atlas.middles[i] + Vector2(1, -21), realm.hundreds[i].stalked < 0)
	for i in realm.groups.in_range():
		if i != realm.groups.squad_at:
			_draw_reached(_marks, Atlas.middles[i] + (Vector2(27, 4) if Atlas.is_castle(i) else Vector2(21, 0)))
	for threat in realm.threats:
		_draw_threat(Atlas.middles[threat["at"]] + Vector2(26, -20), Faction.SIDES[threat["by"]]["wash"])
	var seen := {}
	for who in ChosenPlans.living(realm):
		if ChosenPlans.is_seen(realm, who):
			_draw_chosen(Atlas.middles[who.at] + Vector2(2 + 13 * seen.get(who.at, 0), -36))
			seen[who.at] = seen.get(who.at, 0) + 1
	# The group with the player's attention is drawn last, over any others at the college.
	for band in realm.groups.all:
		if band != realm.groups.band and (realm.groups.band == null or band.at != realm.groups.band.at):
			_draw_squad(Atlas.middles[band.at] + Vector2(-28, -4), SQUAD.lerp(PAPER, 0.55))
	if realm.groups.band:
		_draw_squad(Atlas.middles[realm.groups.squad_at] + Vector2(-28, -4), SQUAD)


## A gold seal.
func _draw_reached(canvas: Control, at: Vector2) -> void:
	canvas.draw_circle(at, 7.0, INK)
	canvas.draw_circle(at, 5.6, REACHED)
	canvas.draw_circle(at + Vector2(-1.5, -1.5), 1.8, Color("fff6c8"))


## The marks of three claws: red where a creature has the run of a place, and only
## scratched in ink where one is about to come.
func _draw_claws(canvas: Control, at: Vector2, is_here := true, size_of := 1.3) -> void:
	for k in 3:
		var from := at + Vector2(k * 7.5 - 5.0, -8.0 + absf(k - 1.0) * 2.0) * size_of
		var mark := PackedVector2Array([from, from + Vector2(-0.5, 8) * size_of, from + Vector2(-5, 16) * size_of, from + Vector2(-4, 7) * size_of])
		if is_here:
			canvas.draw_colored_polygon(mark, Chart.RED)
		canvas.draw_polyline(Chart.closed(mark), INK, 1.0, true)


## The college is marked with a star in a ring.
func _draw_home(at: Vector2) -> void:
	_marks.draw_circle(at, 13, Color("2a5cb8"))
	_marks.draw_arc(at, 13, 0, TAU, 28, INK, 1.8, true)
	_marks.draw_arc(at, 10.5, 0, TAU, 28, Chart.GOLD, 1.4, true)
	for k in 5:
		_marks.draw_line(at + Vector2.from_angle(-PI / 2 + k * TAU * 2 / 5) * 10, at + Vector2.from_angle(-PI / 2 + (k + 1) * TAU * 2 / 5) * 10, Color("fff6df"), 1.6, true)


## Crossed swords in the colour of whoever is coming.
func _draw_threat(at: Vector2, colour: Color) -> void:
	_marks.draw_circle(at, 12, Color("fff6df"))
	_marks.draw_arc(at, 12, 0, TAU, 24, Color(colour, 1.0), 3.0, true)
	for side: float in [-1.0, 1.0]:
		_marks.draw_line(at + Vector2(-7 * side, 7), at + Vector2(7 * side, -7), INK, 2.2, true)
		_marks.draw_line(at + Vector2(-6.5 * side, 2), at + Vector2(-2 * side, 6.5), INK, 2.2, true)


## One of the Foe's chosen: a green light behind a black seal.
func _draw_chosen(at: Vector2) -> void:
	_marks.draw_circle(at, 9.5, NIGHT)
	_marks.draw_arc(at, 9.5, 0, TAU, 20, PALE, 1.4, true)
	var eye := PackedVector2Array()
	for k in 12:
		var turn := k * TAU / 12
		eye.append(at + Vector2(cos(turn) * 6.5, sin(turn) * 3.4 * (1.0 - 0.35 * absf(cos(turn)))))
	_marks.draw_colored_polygon(eye, Color(0.62, 0.86, 0.38))
	_marks.draw_circle(at, 2.0, NIGHT)


func _draw_squad(at: Vector2, colour: Color) -> void:
	_marks.draw_line(at + Vector2(0, 12), at + Vector2(0, -26), INK, 3.0, true)
	var flag := PackedVector2Array([at + Vector2(1, -26), at + Vector2(25, -21), at + Vector2(17, -16), at + Vector2(25, -10), at + Vector2(1, -8)])
	_marks.draw_colored_polygon(flag, colour)
	_marks.draw_polyline(Chart.closed(flag), INK, 1.6, true)
	_marks.draw_arc(at + Vector2(9, -17), 4, 0, TAU, 12, Color("2a5cb8"), 2.0, true)

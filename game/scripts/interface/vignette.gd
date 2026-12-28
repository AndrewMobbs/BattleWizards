class_name Vignette
extends Control
## The painted country behind a wizard on their character sheet, in the manner
## of the county map. Each school has its own.

## Where the ground in front begins, as a share of the height.
const SHORE := 0.70

var class_id := "":
	set(value):
		if value != class_id:
			class_id = value
			queue_redraw()


func _init() -> void:
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	# The same paper as the page shows through the paint.
	var paper := TextureRect.new()
	paper.texture = load("res://interface/parchment.jpg")
	paper.stretch_mode = TextureRect.STRETCH_TILE
	paper.mouse_filter = MOUSE_FILTER_IGNORE
	var soak := CanvasItemMaterial.new()
	soak.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	paper.material = soak
	add_child(paper)
	paper.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _draw() -> void:
	if class_id == "":
		return
	var chart := Chart.new(self)
	match class_id:
		"magus": _draw_burning_house(chart)
		"druid": _draw_stones(chart)
		"sea_witch": _draw_shore(chart)
		"augur": _draw_mountains(chart)
		"warlock": _draw_night(chart)
	# Neither of the warlocks casts a shadow.
	if class_id != "warlock":
		draw_set_transform(Vector2(size.x * 0.5 + 10, size.y * 0.93), 0.0, Vector2(1.0, 0.2))
		for ring in 4:
			draw_circle(Vector2.ZERO, 66.0 - ring * 12.0, Color(Chart.INK, 0.13), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)


func _wash(from: float, to: float, top: Color, bottom: Color) -> void:
	draw_polygon([Vector2(0, from * size.y), Vector2(size.x, from * size.y), Vector2(size.x, to * size.y), Vector2(0, to * size.y)], [top, top, bottom, bottom])


## The ground they stand on, with a rough edge at the back.
func _ground(chart: Chart, top: Color, bottom: Color, tufts := true) -> void:
	var edge := PackedVector2Array()
	for i in 18:
		edge.append(Vector2(size.x * i / 17.0, size.y * SHORE + 3.0 * sin(i * 1.7) + 2.0 * sin(i * 0.6)))
	var land := edge.duplicate()
	land.append_array([size, Vector2(0, size.y)])
	var shades := PackedColorArray()
	for point in land:
		shades.append(top.lerp(bottom, clampf((point.y / size.y - SHORE) / (1.0 - SHORE), 0.0, 1.0)))
	draw_polygon(land, shades)
	chart.stroke(edge, 1.3)
	if tufts:
		for at: Vector2 in [Vector2(0.08, 0.80), Vector2(0.20, 0.91), Vector2(0.27, 0.77), Vector2(0.79, 0.79), Vector2(0.90, 0.88), Vector2(0.70, 0.96), Vector2(0.06, 0.97)]:
			chart.tuft(at * size)


func _cloud(chart: Chart, at: Vector2, wide: float, wash: Color) -> void:
	var puff := PackedVector2Array([at + Vector2(-wide, 0)])
	for lobe: Array in [[-0.6, 0.30], [-0.1, 0.46], [0.42, 0.34], [0.78, 0.20]]:
		var middle := at + Vector2(lobe[0] * wide, -lobe[1] * wide * 0.35)
		for i in 7:
			puff.append(middle + Vector2.from_angle(PI * 1.1 + i * PI * 0.8 / 6.0) * lobe[1] * wide * 0.75)
	puff.append(at + Vector2(wide, 0))
	chart.shape(puff, wash, 1.0, Color(Chart.INK, 0.6))


func _bird(chart: Chart, at: Vector2, wide: float) -> void:
	chart.stroke([at + Vector2(-wide, -wide * 0.35), at + Vector2(-wide * 0.45, -wide * 0.5), at, at + Vector2(wide * 0.45, -wide * 0.5), at + Vector2(wide, -wide * 0.3)], 1.5)


## A great house on fire, a long way behind.
func _draw_burning_house(chart: Chart) -> void:
	_wash(0.0, SHORE + 0.03, Color("d99a63"), Color("f4d9a0"))
	for smoke: Array in [[Vector2(0.80, 0.20), 44.0], [Vector2(0.70, 0.11), 58.0], [Vector2(0.44, 0.07), 50.0]]:
		_cloud(chart, smoke[0] * size, smoke[1], Color("8d7466"))
	chart.hill(Vector2(0.10, 0.72) * size, 5.2, Color("b08a55"))
	chart.hill(Vector2(0.83, 0.73) * size, 6.4, Color("a77c4d"))
	draw_set_transform(Vector2(0.83, 0.49) * size, 0.0, Vector2.ONE * 1.9)
	for flame: Array in [[-13.0, 24.0], [-5.0, 38.0], [5.0, 34.0], [13.0, 22.0]]:
		var foot := Vector2(flame[0], -2)
		var tall: float = flame[1]
		chart.shape([foot + Vector2(-6, 0), foot + Vector2(-6, -tall * 0.4), foot + Vector2(-2, -tall * 0.6), foot + Vector2(1, -tall), foot + Vector2(4, -tall * 0.6), foot + Vector2(6, -tall * 0.3), foot + Vector2(6, 0)], Color("e2702c"), 0.8)
		chart.shape([foot + Vector2(-3, 0), foot + Vector2(0, -tall * 0.6), foot + Vector2(3, 0)], Color("f6c64c"), 0.0)
	chart.castle(Vector2.ZERO, false)
	draw_set_transform(Vector2.ZERO)
	for at: Vector2 in [Vector2(0.05, 0.71), Vector2(0.16, 0.70), Vector2(0.25, 0.72)]:
		chart.tree(at * size, 2.0, Color("8a7a3e"))
	_ground(chart, Color("c9a565"), Color("a98148"))


## A ring of old stones among oaks.
func _draw_stones(chart: Chart) -> void:
	_wash(0.0, SHORE + 0.03, Color("a9c0b2"), Color("eee6c0"))
	_cloud(chart, Vector2(0.18, 0.15) * size, 42, Color("f3ead0"))
	_cloud(chart, Vector2(0.86, 0.24) * size, 34, Color("f3ead0"))
	for hill: Array in [[Vector2(0.30, 0.71), 6.0], [Vector2(0.92, 0.72), 7.0], [Vector2(0.03, 0.73), 6.5], [Vector2(0.66, 0.74), 5.0]]:
		chart.hill(hill[0] * size, hill[1], Color("93a159"))
	for at: Vector2 in [Vector2(0.93, 0.66), Vector2(0.80, 0.70), Vector2(0.99, 0.73)]:
		chart.tree(at * size, 4.0)
	_ground(chart, Color("9fae5f"), Color("73853f"))
	for stone: Array in [[0.05, 0.80, 54.0, 20.0], [0.19, 0.76, 62.0, 18.0], [0.31, 0.73, 40.0, 14.0]]:
		var foot := Vector2(stone[0], stone[1]) * size
		var tall: float = stone[2]
		var wide: float = stone[3]
		var face := PackedVector2Array([foot + Vector2(-wide * 0.5, 0), foot + Vector2(-wide * 0.46, -tall * 0.8), foot + Vector2(-wide * 0.1, -tall), foot + Vector2(wide * 0.4, -tall * 0.88), foot + Vector2(wide * 0.54, 0)])
		chart.shape(face, Color("bdb6a2"), 1.4)
		draw_colored_polygon([foot + Vector2(wide * 0.1, 0), foot + Vector2(wide * 0.06, -tall * 0.94), face[3], face[4]], Color(Chart.INK, 0.28))
		for i in 3:
			chart.stroke([foot + Vector2(-wide * 0.3, -tall * (0.25 + i * 0.2)), foot + Vector2(-wide * 0.05, -tall * (0.28 + i * 0.2))], 0.8, Color(Chart.INK, 0.5))
		chart.tuft(foot + Vector2(-wide * 0.5, 1))


## The western sea, with a ship and something else in it.
func _draw_shore(chart: Chart) -> void:
	_wash(0.0, 0.42, Color("9db9bb"), Color("ece2c2"))
	_cloud(chart, Vector2(0.80, 0.13) * size, 46, Color("f3ead0"))
	_cloud(chart, Vector2(0.14, 0.26) * size, 34, Color("f3ead0"))
	_wash(0.42, SHORE + 0.03, Color("7fa6a4"), Color("5d8b90"))
	chart.stroke([Vector2(0, 0.42) * size, Vector2(1, 0.42) * size], 1.2)
	for row in 9:
		var y := (0.445 + row * 0.03) * size.y
		for i in 6:
			var x := fposmod(i * 0.19 + row * 0.083, 1.0) * size.x
			chart.stroke([Vector2(x, y), Vector2(x + 7, y - 2), Vector2(x + 15, y), Vector2(x + 23, y - 2), Vector2(x + 31, y)], 0.9, Color(Chart.INK, 0.35))
	chart.ship(Vector2(0.17, 0.46) * size, 1.5)
	chart.serpent(Vector2(0.77, 0.62) * size, 1.25)
	_ground(chart, Color("e2cd97"), Color("c3a468"), false)
	for at: Vector2 in [Vector2(0.10, 0.84), Vector2(0.88, 0.82), Vector2(0.78, 0.93), Vector2(0.22, 0.94)]:
		var shell := at * size
		draw_arc(shell, 5.0, PI, TAU, 10, Chart.INK, 1.2, true)
		for lean: float in [-0.5, 0.0, 0.5]:
			chart.stroke([shell, shell + Vector2.from_angle(-PI / 2 + lean) * 5.0], 0.8)


## The mountains of the north, and the birds that watch them.
func _draw_mountains(chart: Chart) -> void:
	_wash(0.0, SHORE + 0.03, Color("8fa9c2"), Color("ece6d2"))
	for peak: Array in [[Vector2(0.27, 0.68), 7.0], [Vector2(0.72, 0.66), 7.6], [Vector2(0.06, 0.71), 8.4], [Vector2(0.95, 0.71), 9.0], [Vector2(0.50, 0.71), 5.0]]:
		chart.peak(peak[0] * size, peak[1], true)
	for bird: Array in [[Vector2(0.16, 0.16), 11.0], [Vector2(0.27, 0.10), 8.0], [Vector2(0.25, 0.22), 7.0], [Vector2(0.80, 0.13), 13.0], [Vector2(0.90, 0.20), 8.0]]:
		_bird(chart, bird[0] * size, bird[1])
	for at: Vector2 in [Vector2(0.10, 0.73), Vector2(0.17, 0.75), Vector2(0.88, 0.74), Vector2(0.95, 0.76)]:
		chart.fir(at * size, 2.1)
	_ground(chart, Color("efe9da"), Color("c5c6c0"))


## The Black Palace by moonlight.
func _draw_night(chart: Chart) -> void:
	_wash(0.0, SHORE + 0.03, Color("4a3f66"), Color("a78fa6"))
	var moon := Vector2(0.20, 0.19) * size
	draw_circle(moon, 25, Color("f0e3b8"), true, -1.0, true)
	draw_arc(moon, 25, 0, TAU, 32, Chart.INK, 1.2, true)
	for spot: Array in [[Vector2(-8, -5), 5.0], [Vector2(6, 6), 6.5], [Vector2(8, -9), 3.5]]:
		draw_circle(moon + spot[0], spot[1], Color("d2bf8e"), true, -1.0, true)
	for at: Vector2 in [Vector2(0.07, 0.09), Vector2(0.36, 0.10), Vector2(0.66, 0.08), Vector2(0.92, 0.12), Vector2(0.79, 0.20), Vector2(0.06, 0.33), Vector2(0.33, 0.27), Vector2(0.95, 0.31)]:
		chart.star(at * size, 4.5, Color("f0dfa6"), 1.0)
	chart.hill(Vector2(0.82, 0.73) * size, 6.6, Color("5d4d6b"))
	chart.hill(Vector2(0.14, 0.73) * size, 5.6, Color("5d4d6b"))
	draw_set_transform(Vector2(0.82, 0.49) * size, 0.0, Vector2.ONE * 1.9)
	chart.castle(Vector2.ZERO, true)
	draw_set_transform(Vector2.ZERO)
	for tree: Array in [[Vector2(0.04, 0.74), 3.8], [Vector2(0.14, 0.71), 3.2], [Vector2(0.23, 0.74), 2.8], [Vector2(0.71, 0.73), 2.5], [Vector2(0.97, 0.75), 3.4]]:
		chart.fir(tree[0] * size, tree[1], Color("3b4440"))
	_ground(chart, Color("75677a"), Color("4f4658"))

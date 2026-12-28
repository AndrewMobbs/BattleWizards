class_name Trim
extends RefCounted
## How the interface looks: dark tooled leather with gilt edges for what stays
## on the screen, and parchment for what is there to be read. The lettering is
## the same as on the county map and the character sheets.

const GILT := Color("c39a4e")
const PALE := Color("eadfc4")
const DIM := Color("b9a987")
const LEATHER := Color("5a3f2c")

static var _leather: Texture2D = load("res://interface/leather.jpg")
static var _parchment: Texture2D = load("res://interface/parchment.jpg")


## For anything on leather. Panels are plain containers with this theme.
static func leather() -> Theme:
	var look := _lettering(PALE)
	look.set_stylebox("panel", "PanelContainer", panel())
	look.set_stylebox("normal", "Button", button(Color("7a5537"), Color("9a7a45")))
	look.set_stylebox("hover", "Button", button(Color("976b43"), Color("d8b465")))
	look.set_stylebox("pressed", "Button", button(Color("62432b"), Color("c39a4e"), true))
	look.set_stylebox("disabled", "Button", button(Color("453427"), Color("5b4b34")))
	look.set_color("font_disabled_color", "Button", Color("a39478"))
	look.set_color("font_hover_color", "Button", Color("fff6dd"))
	look.set_color("font_pressed_color", "Button", Color("fff6dd"))
	return look


## For letters and questions.
static func parchment() -> Theme:
	var look := _lettering(Chart.INK)
	look.set_stylebox("panel", "PanelContainer", page())
	look.set_stylebox("normal", "Button", _slip(Color("dcc896"), Color("8b6b3a")))
	look.set_stylebox("hover", "Button", _slip(Color("f3e4bb"), Color("a8823f")))
	look.set_stylebox("pressed", "Button", _slip(Color("cbb47c"), Color("8b6b3a")))
	look.set_stylebox("disabled", "Button", _slip(Color("dccda6"), Color("b6a47d")))
	look.set_color("font_disabled_color", "Button", Color(Chart.INK, 0.5))
	look.set_color("font_hover_color", "Button", Chart.INK)
	look.set_color("font_pressed_color", "Button", Chart.INK)
	return look


static func _lettering(ink: Color) -> Theme:
	var look := Theme.new()
	look.default_font = Chart.roman
	look.default_font_size = 18
	look.set_color("font_color", "Label", ink)
	look.set_color("font_color", "Button", ink)
	look.set_constant("line_spacing", "Label", 0)
	var line := StyleBoxLine.new()
	line.color = Color(GILT, 0.6)
	line.thickness = 1
	look.set_stylebox("separator", "HSeparator", line)
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var handle := StyleBoxFlat.new()
		handle.bg_color = Color("8d7040") if state == "grabber" else GILT
		handle.set_corner_radius_all(3)
		look.set_stylebox(state, "VScrollBar", handle)
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color(0, 0, 0, 0.35)
	groove.set_corner_radius_all(3)
	groove.content_margin_left = 3
	groove.content_margin_right = 3
	look.set_stylebox("scroll", "VScrollBar", groove)
	return look


static func panel() -> Plate:
	var plate := Plate.new()
	plate.scooped = true
	plate.corner = 11.0
	plate.fill = LEATHER
	plate.grain = _leather
	plate.fall = 0.3
	plate.worn = 0.6
	plate.rim = GILT
	plate.rim_width = 3.5
	plate.inlay = 7.0
	plate.shadow = 10.0
	return _padded(plate, 20, 13)


static func button(fill: Color, edge: Color, sunken := false) -> Plate:
	var plate := Plate.new()
	plate.fill = fill
	plate.grain = _leather
	plate.fall = 0.35
	plate.rim = edge
	plate.sunken = sunken
	plate.shadow = 0.0 if sunken else 4.0
	return _padded(plate, 12, 5)


static func page() -> Plate:
	var plate := Plate.new()
	plate.scooped = true
	plate.corner = 13.0
	plate.fill = Color("ffedc6")
	plate.grain = _parchment
	plate.fall = 0.08
	plate.worn = 0.28
	plate.rim = Color("a37c3c")
	plate.rim_width = 3.5
	plate.inlay = 8.0
	plate.shadow = 16.0
	return _padded(plate, 28, 22)


## A scrap of parchment, for a line or two.
static func scrap() -> Plate:
	var plate := _slip(Color("fcebc4"), Color("6d5230"))
	plate.worn = 0.2
	plate.shadow = 7.0
	return _padded(plate, 14, 5)


static func _slip(fill: Color, edge: Color) -> Plate:
	var plate := Plate.new()
	plate.fill = fill
	plate.grain = _parchment
	plate.fall = 0.1
	plate.rim = edge
	plate.rim_width = 1.5
	plate.corner = 3.0
	return _padded(plate, 12, 6)


## Makes a button small enough to go in a line of words, in gold if it's there
## to be noticed.
static func shrink(on_button: Button, bright := false) -> void:
	light_up(on_button, bright)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var plate: Plate
		if bright and state != "disabled":
			plate = gold(Color("e0b04a") if state == "normal" else Color("f2c868"))
			plate.shadow = 2.0
		else:
			plate = _slip(Color({"normal": "dcc896", "hover": "f3e4bb", "pressed": "cbb47c", "disabled": "dccda6"}[state]), Color("b6a47d" if state == "disabled" else "8b6b3a"))
		on_button.add_theme_stylebox_override(state, _padded(plate, 6, 1))


static func gold(fill: Color) -> Plate:
	var plate := button(fill, GILT)
	plate.grain = null
	plate.fall = 0.18
	return plate


static func _padded(plate: Plate, across: float, down: float) -> Plate:
	plate.content_margin_left = across
	plate.content_margin_right = across
	plate.content_margin_top = down
	plate.content_margin_bottom = down
	return plate


static func capitals(label: Control, size: int, colour := Color("e6c27a")) -> void:
	label.add_theme_font_override("font", Chart.capitals)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", colour)


## Gold with dark letters, or as buttons usually are.
static func light_up(on_button: Button, on: bool) -> void:
	if on == on_button.has_theme_stylebox_override("normal"):
		return
	for state: String in ["normal", "hover", "pressed"]:
		if on:
			on_button.add_theme_stylebox_override(state, gold(Color("e0b04a") if state == "normal" else Color("f2c868")))
		else:
			on_button.remove_theme_stylebox_override(state)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		if on:
			on_button.add_theme_color_override(state, Color("1f1a12"))
		else:
			on_button.remove_theme_color_override(state)


## A shimmering gold rim round a button, hidden to begin with.
static func rim(on_button: Button) -> ColorRect:
	var edge := ColorRect.new()
	var gilt := ShaderMaterial.new()
	gilt.shader = preload("res://shaders/gilt_rim.gdshader")
	edge.material = gilt
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.visible = false
	edge.resized.connect(func() -> void: gilt.set_shader_parameter("size", edge.size))
	on_button.add_child(edge)
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -4)
	return edge


## An open book: a leather cover, and leaves that sink towards the fold between them.
static func book(on: CanvasItem, cover: Rect2, leaves: Rect2, fold: float) -> void:
	on.draw_style_box(panel(), cover)
	# The edges of the leaves underneath.
	for i in range(3, 0, -1):
		var under := leaves.grow_individual(i * 1.5, -8, i * 1.5, i * 1.5)
		on.draw_rect(under, Color("cbb585") if i % 2 else Color("a48c5c"))
	on.draw_style_box(page(), leaves)
	for side: float in [-1.0, 1.0]:
		for shade: Array in [[70.0, 0.20], [16.0, 0.26]]:
			var far: float = fold + side * shade[0]
			var dark := Color(0.22, 0.13, 0.05, shade[1])
			var faint := Color(dark, 0.0)
			on.draw_polygon([Vector2(fold, leaves.position.y + 4), Vector2(far, leaves.position.y + 4), Vector2(far, leaves.end.y - 4), Vector2(fold, leaves.end.y - 4)], [dark, faint, faint, dark])
	on.draw_line(Vector2(fold, leaves.position.y + 3), Vector2(fold, leaves.end.y - 3), Color(0.2, 0.12, 0.05, 0.6), 1.2, true)


## A button with words on it. Without anything to do it can't be pressed.
static func choice(words: String, act: Callable) -> Button:
	var made := Button.new()
	made.text = words
	made.focus_mode = Control.FOCUS_NONE
	if act.is_valid():
		made.pressed.connect(act)
	else:
		made.disabled = true
	return made


## Takes everything out of a list or a page, to fill it again.
static func clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()

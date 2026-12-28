class_name Gauge
extends Control
## A name, a glass tube with something in it, and how much there is.

const HEIGHT := 13.0

var _what: String
var _colour: Color
var _text := ""
var _share := 0.0
## How much of the whole tube is being saved for something.
var _kept := 0.0

static var _glass := _tube()


func _init(what: String, colour: Color) -> void:
	_what = what
	_colour = colour
	custom_minimum_size = Vector2(176, 34)
	mouse_filter = MOUSE_FILTER_IGNORE


static func _tube() -> Plate:
	var glass := Plate.new()
	glass.corner = 6.0
	glass.fill = Color("17100b")
	glass.fall = 0.0
	glass.rim = Color("8f7038")
	glass.rim_width = 2.0
	return glass


## `kept` is the part of it that is being saved.
func show_amount(amount: float, most: float, text: String, kept := 0.0) -> void:
	var share := clampf(amount / most, 0.0, 1.0) if most > 0.0 else 0.0
	var saved := clampf(kept / most, 0.0, share) if most > 0.0 else 0.0
	if share == _share and saved == _kept and text == _text:
		return
	_share = share
	_kept = saved
	_text = text
	queue_redraw()


func _draw() -> void:
	draw_string(Fonts.roman, Vector2(1, 14), _what, HORIZONTAL_ALIGNMENT_LEFT, size.x, 16, Trim.DIM)
	draw_string(Fonts.roman, Vector2(0, 14), _text, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 1, 18, Trim.PALE)
	var tube := Rect2(0, size.y - HEIGHT - 1, size.x, HEIGHT)
	var inside := empty(self, tube)
	# What is saved is at the bottom of the tube, and pale.
	var saved := Rect2(inside.position, Vector2(inside.size.x * _kept, inside.size.y))
	pour(self, saved, Trim.PALE)
	pour(self, Rect2(saved.end.x, inside.position.y, inside.size.x * (_share - _kept), inside.size.y), _colour)
	if _kept > 0.0:
		draw_rect(Rect2(saved.end.x - 1.0, inside.position.y, 2.0, inside.size.y), Color("17100b"))


## Draws a tube with nothing in it, and says where there is room.
static func empty(on: CanvasItem, tube: Rect2) -> Rect2:
	_glass.draw(on.get_canvas_item(), tube)
	return tube.grow(-2.5)


static func pour(on: CanvasItem, inside: Rect2, colour: Color) -> void:
	if inside.size.x < 1.0:
		return
	# Lit along the top, so that it looks round.
	var points := PackedVector2Array()
	var shades := PackedColorArray()
	for level: Array in [[0.0, colour], [0.3, colour.lightened(0.35)], [1.0, colour.darkened(0.5)]]:
		for end: float in [inside.position.x, inside.end.x]:
			points.append(Vector2(end, inside.position.y + inside.size.y * level[0]))
			shades.append(level[1])
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), PackedInt32Array([0, 1, 2, 1, 3, 2, 2, 3, 4, 3, 5, 4]), points, shades)

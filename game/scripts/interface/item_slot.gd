class_name ItemSlot
extends Control
## A square that shows one item. It can be clicked, or dragged onto another
## square. The pictures are made by art/items.

signal pressed
signal hovered(id: String)
## Another square's item was dropped here.
signal received(from: ItemSlot)

const SIDE := 62.0
const PICTURE := "res://interface/items/%s.webp"

var id := "":
	set(item):
		id = item
		_picture = load(PICTURE % id) if id else null
## The name of the slot when nothing is in it.
var caption := ""
## Where on the wizard it is, or "" in the store.
var slot := ""
## What to say across the bottom of something that isn't owned yet, such as its
## price.
var tag := ""
## Whether it is the one being made.
var in_hand := false
var locked := false
var _lit := false
## Whether what is being dragged could go here.
var _wanted := false
var _picture: Texture2D

static var _boxes := {
	"empty": _box(Color("cdb98a"), Color("9d8453"), 1.5, true),
	"full": _box(Color("fbe9c2"), Color("8f7038"), 2.5, false),
	"rare": _box(Color("f9dc94"), Color("e0ac3c"), 4.0, false),
}


func _init(item := "", where := "", empty_name := "") -> void:
	id = item
	slot = where
	caption = empty_name
	custom_minimum_size = Vector2(SIDE, SIDE)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_entered.connect(_light.bind(true))
	mouse_exited.connect(_light.bind(false))


static func _box(fill: Color, rim: Color, wide: float, sunken: bool) -> Plate:
	var plate := Trim.scrap()
	plate.fill = fill
	plate.rim = rim
	plate.rim_width = wide
	plate.sunken = sunken
	plate.shadow = 0.0 if sunken else 4.0
	return plate


func _light(on: bool) -> void:
	_lit = on
	hovered.emit(id if on else "")
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	# On release, so that a drag isn't also a click.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and not locked and get_rect().has_point(event.position + position):
		pressed.emit()


## Shows where something can go for as long as it's being dragged.
func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		var data: Variant = get_viewport().gui_get_drag_data()
		_wanted = slot != "" and not locked and data is ItemSlot and data != self and Items.fits(data.id, slot)
		queue_redraw()
	elif what == NOTIFICATION_DRAG_END:
		_wanted = false
		queue_redraw()


func _get_drag_data(_at: Vector2) -> Variant:
	if id == "" or locked or tag:
		return null
	var ghost := ItemSlot.new(id)
	ghost.modulate.a = 0.8
	ghost.size = Vector2(SIDE, SIDE)
	set_drag_preview(ghost)
	return self


## Anything from the store can be dropped on any part of a wizard, and the sheet
## puts it where it belongs.
func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is ItemSlot and data != self and not locked and tag == "" and (data.slot == "" or Items.fits(data.id, slot) if slot else data.slot != "")


func _drop_data(_at: Vector2, data: Variant) -> void:
	received.emit(data)


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, Vector2(SIDE, SIDE))
	var rare: bool = id != "" and Items.of(id).get("artefact", false)
	draw_style_box(_boxes["empty" if id == "" else "rare" if rare else "full"], box)
	if _wanted:
		draw_rect(box.grow(-1.5), Chart.GOLD, false, 4.0)
	if _lit:
		draw_rect(box.grow(-3), Color(1.0, 0.95, 0.75, 0.35))
	if id:
		draw_texture_rect(_picture, box.grow(-4), false)
	elif caption:
		draw_string(Fonts.italic, Vector2(3, SIDE / 2 + 5), caption, HORIZONTAL_ALIGNMENT_CENTER, SIDE - 6, 15, Color(Chart.INK, 0.6))
	if in_hand:
		draw_rect(box.grow(-1.5), Chart.RED, false, 3.0)
	if tag:
		var strip := Rect2(3, SIDE - 19, SIDE - 6, 16)
		draw_rect(strip, Color("f8ebc9", 0.94))
		draw_line(strip.position, Vector2(strip.end.x, strip.position.y), Color(Chart.INK, 0.45), 1.0)
		draw_string(Fonts.roman, Vector2(0, SIDE - 6), tag, HORIZONTAL_ALIGNMENT_CENTER, SIDE, 15, Chart.INK)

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
var _picture: Texture2D


func _init(item := "", where := "", empty_name := "") -> void:
	id = item
	slot = where
	caption = empty_name
	custom_minimum_size = Vector2(SIDE, SIDE)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_entered.connect(_light.bind(true))
	mouse_exited.connect(_light.bind(false))


func _light(on: bool) -> void:
	_lit = on
	hovered.emit(id if on else "")
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	# On release, so that a drag isn't also a click.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and not locked and get_rect().has_point(event.position + position):
		pressed.emit()


func _get_drag_data(_at: Vector2) -> Variant:
	if id == "" or locked or tag:
		return null
	var ghost := ItemSlot.new(id)
	ghost.modulate.a = 0.8
	ghost.size = Vector2(SIDE, SIDE)
	set_drag_preview(ghost)
	return self


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is ItemSlot and data != self and not locked and tag == "" and (Items.fits(data.id, slot) if slot else data.slot != "")


func _drop_data(_at: Vector2, data: Variant) -> void:
	received.emit(data)


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, Vector2(SIDE, SIDE))
	var rare: bool = id != "" and Items.of(id).get("artefact", false)
	draw_rect(box, Color("f6ecd2") if _lit else Color("e4d5b0"))
	draw_rect(box.grow(-1), Chart.GOLD if rare else Color(Chart.INK, 0.8 if id else 0.35), false, 3.0 if rare else 1.4)
	if id:
		draw_texture_rect(_picture, box.grow(-4), false)
	elif caption:
		draw_string(Chart.italic, Vector2(3, SIDE / 2 + 5), caption, HORIZONTAL_ALIGNMENT_CENTER, SIDE - 6, 15, Color(Chart.INK, 0.55))
	if in_hand:
		draw_rect(box.grow(-1.5), Chart.RED, false, 3.0)
	if tag:
		draw_rect(Rect2(1, SIDE - 17, SIDE - 2, 16), Color(Chart.PAPER, 0.92))
		draw_string(Chart.roman, Vector2(0, SIDE - 4), tag, HORIZONTAL_ALIGNMENT_CENTER, SIDE, 15, Chart.INK)

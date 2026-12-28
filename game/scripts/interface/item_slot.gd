class_name ItemSlot
extends Control
## A square that shows one item, drawn like a little woodcut. It can be
## clicked, or dragged onto another square.

signal pressed
signal hovered(id: String)
## Another square's item was dropped here.
signal received(from: ItemSlot)

const SIDE := 62.0

var id := ""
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
	draw_style_box(_boxes["empty" if id == "" else "rare" if rare else "full"], box)
	if _lit:
		draw_rect(box.grow(-3), Color(1.0, 0.95, 0.75, 0.35))
	if id:
		draw_icon(self, Items.of(id)["icon"], box.grow(-9), rare, Items.of(id).get("tint", Chart.RED))
	elif caption:
		draw_string(Chart.italic, Vector2(3, SIDE / 2 + 5), caption, HORIZONTAL_ALIGNMENT_CENTER, SIDE - 6, 15, Color(Chart.INK, 0.6))
	if in_hand:
		draw_rect(box.grow(-1.5), Chart.RED, false, 3.0)
	if tag:
		var strip := Rect2(3, SIDE - 19, SIDE - 6, 16)
		draw_rect(strip, Color("f8ebc9", 0.94))
		draw_line(strip.position, Vector2(strip.end.x, strip.position.y), Color(Chart.INK, 0.45), 1.0)
		draw_string(Chart.roman, Vector2(0, SIDE - 6), tag, HORIZONTAL_ALIGNMENT_CENTER, SIDE, 15, Chart.INK)


## Points are given from 0 to 1 across the square.
static func draw_icon(on: Control, icon: String, box: Rect2, rare := false, tint := Chart.RED) -> void:
	const STEEL := Color("b9bfc4")
	const WOOD := Color("8a6238")
	const HIDE := Color("b98a52")
	const LEAF := Color("7f8f4e")
	var gold := Chart.GOLD
	var at := func(x: float, y: float) -> Vector2: return box.position + Vector2(x, y) * box.size
	var fill := func(points: Array, colour: Color) -> void:
		var outline := PackedVector2Array(points.map(func(p: Vector2) -> Vector2: return at.call(p.x, p.y)))
		on.draw_colored_polygon(outline, colour)
		on.draw_polyline(Chart.closed(outline), Chart.INK, 1.3, true)
	var line := func(a: Vector2, b: Vector2, wide: float, colour: Color) -> void:
		on.draw_line(at.call(a.x, a.y), at.call(b.x, b.y), Chart.INK, wide + 2.4, true)
		on.draw_line(at.call(a.x, a.y), at.call(b.x, b.y), colour, wide, true)
	var ball := func(p: Vector2, radius: float, colour: Color) -> void:
		on.draw_circle(at.call(p.x, p.y), radius * box.size.x + 1.2, Chart.INK, true, -1.0, true)
		on.draw_circle(at.call(p.x, p.y), radius * box.size.x, colour, true, -1.0, true)
	var hoop := func(p: Vector2, radius: float, wide: float, colour: Color, from := 0.0, to := TAU) -> void:
		on.draw_arc(at.call(p.x, p.y), radius * box.size.x, from, to, 32, Chart.INK, wide + 2.4, true)
		on.draw_arc(at.call(p.x, p.y), radius * box.size.x, from, to, 32, colour, wide, true)
	match icon:
		"sword", "rapier", "dagger":
			var long := 0.94 if icon != "dagger" else 0.74
			var wide := 0.055 if icon == "sword" else 0.022 if icon == "rapier" else 0.05
			var blade := Color("e8d9a8") if rare else STEEL
			fill.call([Vector2(0.30 - wide, 0.70 - wide), Vector2(long - 0.06, 1.0 - long - 0.02), Vector2(long, 1.0 - long), Vector2(long + 0.02, 1.06 - long), Vector2(0.30 + wide, 0.70 + wide)], blade)
			line.call(Vector2(0.28, 0.72), Vector2(0.08, 0.92), 4.0, HIDE)
			if icon == "rapier":
				hoop.call(Vector2(0.24, 0.76), 0.13, 2.0, gold)
			line.call(Vector2(0.16, 0.56), Vector2(0.44, 0.84), 3.0, gold if rare else STEEL)
			ball.call(Vector2(0.07, 0.93), 0.05, gold if rare else STEEL)
		"club":
			line.call(Vector2(0.12, 0.92), Vector2(0.74, 0.28), 5.0, WOOD)
			ball.call(Vector2(0.78, 0.22), 0.16, WOOD)
		"hook":
			line.call(Vector2(0.10, 0.96), Vector2(0.78, 0.22), 3.5, WOOD)
			line.call(Vector2(0.78, 0.22), Vector2(0.92, 0.06), 2.5, STEEL)
			hoop.call(Vector2(0.86, 0.32), 0.13, 2.5, STEEL, -2.4, 1.4)
		"staff":
			line.call(Vector2(0.14, 0.98), Vector2(0.76, 0.18), 4.0, WOOD)
			for leaf: Vector2 in [Vector2(0.62, 0.16), Vector2(0.86, 0.30), Vector2(0.88, 0.08), Vector2(0.50, 0.32)]:
				ball.call(leaf, 0.075, LEAF)
			ball.call(Vector2(0.76, 0.18), 0.08, gold)
		"mirror":
			line.call(Vector2(0.24, 0.92), Vector2(0.42, 0.64), 4.0, WOOD)
			ball.call(Vector2(0.60, 0.38), 0.34, WOOD)
			ball.call(Vector2(0.60, 0.38), 0.26, Color("23202a"))
			hoop.call(Vector2(0.60, 0.38), 0.17, 1.2, Color("8f8aa4"), -2.2, -1.0)
		"shield":
			ball.call(Vector2(0.5, 0.5), 0.44, HIDE)
			hoop.call(Vector2(0.5, 0.5), 0.40, 2.0, STEEL)
			ball.call(Vector2(0.5, 0.5), 0.15, STEEL)
		"book":
			fill.call([Vector2(0.14, 0.18), Vector2(0.78, 0.10), Vector2(0.88, 0.80), Vector2(0.24, 0.92)], Color("6d3a34"))
			fill.call([Vector2(0.24, 0.92), Vector2(0.88, 0.80), Vector2(0.90, 0.88), Vector2(0.28, 1.0)], Chart.PAPER)
			line.call(Vector2(0.19, 0.55), Vector2(0.83, 0.45), 2.0, gold)
		"coat", "mail":
			var cloth := HIDE if icon == "coat" else LEAF if rare else STEEL
			fill.call([Vector2(0.36, 0.08), Vector2(0.64, 0.08), Vector2(0.98, 0.30), Vector2(0.88, 0.56), Vector2(0.74, 0.46), Vector2(0.78, 0.96), Vector2(0.22, 0.96), Vector2(0.26, 0.46), Vector2(0.12, 0.56), Vector2(0.02, 0.30)], cloth)
			if icon == "coat":
				line.call(Vector2(0.5, 0.12), Vector2(0.5, 0.94), 0.6, cloth)
			else:
				for row in 5:
					for i in 4:
						hoop.call(Vector2(0.32 + i * 0.12, 0.30 + row * 0.14), 0.045, 0.2, cloth, 0.0, PI)
		"boots":
			for x: float in [0.0, 0.40]:
				fill.call([Vector2(0.12 + x, 0.12), Vector2(0.36 + x, 0.12), Vector2(0.36 + x, 0.62), Vector2(0.58 + x, 0.78), Vector2(0.58 + x, 0.92), Vector2(0.12 + x, 0.92)], Color("6d3a34") if rare else HIDE)
		"ring":
			hoop.call(Vector2(0.5, 0.60), 0.30, 5.0, gold if rare else STEEL)
			ball.call(Vector2(0.5, 0.24), 0.12, Chart.RED if rare else Color("5f86a8"))
		"torc":
			hoop.call(Vector2(0.5, 0.48), 0.36, 6.0, gold, -1.1, PI + 1.1)
			for x: float in [0.33, 0.67]:
				ball.call(Vector2(x, 0.80), 0.09, gold)
		"stone":
			fill.call([Vector2(0.18, 0.40), Vector2(0.38, 0.14), Vector2(0.72, 0.16), Vector2(0.90, 0.48), Vector2(0.76, 0.84), Vector2(0.36, 0.90), Vector2(0.14, 0.68)], Color("a3503c") if rare else Color("a9a497"))
			ball.call(Vector2(0.52, 0.46), 0.12, Chart.PAPER if not rare else gold)
		"pomander":
			hoop.call(Vector2(0.5, 0.16), 0.10, 2.0, gold)
			ball.call(Vector2(0.5, 0.60), 0.32, Color("3b3440") if rare else Color("d4622c"))
			hoop.call(Vector2(0.5, 0.60), 0.32, 2.0, gold)
			line.call(Vector2(0.5, 0.29), Vector2(0.5, 0.91), 1.5, gold)
			line.call(Vector2(0.19, 0.60), Vector2(0.81, 0.60), 1.5, gold)
		"shard":
			fill.call([Vector2(0.16, 0.26), Vector2(0.56, 0.10), Vector2(0.88, 0.36), Vector2(0.62, 0.54), Vector2(0.70, 0.90), Vector2(0.34, 0.70)], Color("6f8a72"))
			hoop.call(Vector2(0.48, 0.38), 0.11, 1.5, gold)
		"collar":
			hoop.call(Vector2(0.5, 0.46), 0.34, 7.0, Color("4f6b46"))
			ball.call(Vector2(0.5, 0.84), 0.10, gold)
		"bridle":
			hoop.call(Vector2(0.42, 0.44), 0.30, 3.0, HIDE)
			line.call(Vector2(0.14, 0.56), Vector2(0.72, 0.56), 3.0, HIDE)
			line.call(Vector2(0.70, 0.56), Vector2(0.94, 0.94), 3.0, HIDE)
			ball.call(Vector2(0.72, 0.56), 0.07, gold)
		"flask":
			fill.call([Vector2(0.40, 0.10), Vector2(0.60, 0.10), Vector2(0.60, 0.40), Vector2(0.82, 0.68), Vector2(0.76, 0.94), Vector2(0.24, 0.94), Vector2(0.18, 0.68), Vector2(0.40, 0.40)], Color("a8c0ae"))
			fill.call([Vector2(0.24, 0.66), Vector2(0.76, 0.66), Vector2(0.76, 0.94), Vector2(0.24, 0.94)], tint)
			fill.call([Vector2(0.38, 0.03), Vector2(0.62, 0.03), Vector2(0.62, 0.13), Vector2(0.38, 0.13)], WOOD)

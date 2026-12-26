class_name Plate
extends StyleBox
## A piece of leather, parchment or metal with a raised rim, for panels and
## buttons. It's drawn from shapes, so that it stays sharp at any window size.

## Corners are either rounded, or scooped out like the corners of a bookplate.
var scooped := false
var corner := 4.0
var fill := Color.WHITE
var grain: Texture2D
## How much darker it gets towards the bottom, and towards the edges.
var fall := 0.2
var worn := 0.0
var rim := Color("b08a45")
var rim_width := 2.5
## A thin line drawn inside the rim, and how far in. None if it is 0.
var inlay := 0.0
var shadow := 0.0
var sunken := false

## Towards the light.
const LIGHT := Vector2(-0.5, -0.86)
## How many units across one tile of the grain is.
const TILE := 560.0


func _draw(on: RID, rect: Rect2) -> void:
	if rect.size.x < 2.0 * corner or rect.size.y < 2.0 * corner:
		return
	RenderingServer.canvas_item_set_default_texture_repeat(on, RenderingServer.CANVAS_ITEM_TEXTURE_REPEAT_ENABLED)
	if shadow > 0.0:
		var under := Rect2(rect.position + Vector2(0, shadow * 0.35), rect.size)
		_ring(on, under, shadow * 0.4, -shadow, Color(0, 0, 0, 0.5), Color(0, 0, 0, 0))
	_sheet(on, rect)
	if worn > 0.0:
		_ring(on, rect, 0.0, minf(26.0, rect.size.y * 0.3), Color(fill.darkened(0.75), worn), Color(fill.darkened(0.75), 0.0))
	if rim_width > 0.0:
		_metal(on, rect)
		# The rim casts a little shade on what's inside it.
		_ring(on, rect, rim_width, rim_width + 3.0, Color(0, 0, 0, 0.35), Color(0, 0, 0, 0))
	if inlay > 0.0:
		_ring(on, rect, inlay - 0.6, inlay + 0.6, Color(rim, 0.55), Color(rim, 0.55))


## Goes round the edge, `inset` units in from it.
func _outline(rect: Rect2, inset: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var steps := 6
	for side in 4:
		var outward := Vector2(-1, -1).rotated(side * PI / 2).round()
		var tip := rect.get_center() + outward * rect.size / 2
		for i in steps + 1:
			var part := float(i) / steps
			if scooped:
				var radius := maxf(corner + inset, 0.1)
				var least := asin(clampf(inset / radius, -1.0, 1.0))
				var angle := side * PI / 2 + lerpf(PI / 2 - least, least, part)
				points.append(tip + Vector2.from_angle(angle) * radius)
			else:
				var radius := maxf(corner - inset, 0.0)
				var middle := tip - outward * maxf(corner, inset)
				points.append(middle + Vector2.from_angle(side * PI / 2 + PI + part * PI / 2) * radius)
	return points


func _sheet(on: RID, rect: Rect2) -> void:
	var points := _outline(rect, 0.4)
	points.append(rect.get_center())
	var colours := PackedColorArray()
	var places := PackedVector2Array()
	for point in points:
		var down := (point.y - rect.position.y) / rect.size.y
		if sunken:
			down = 1.0 - down
		colours.append(Color(fill.lightened(fall * 0.25).lerp(fill.darkened(fall), down), fill.a))
		places.append(point / TILE)
	var triangles := PackedInt32Array()
	var last := points.size() - 1
	for i in last:
		triangles.append_array([last, i, (i + 1) % last])
	RenderingServer.canvas_item_add_triangle_array(on, triangles, points, colours, places, PackedInt32Array(), PackedFloat32Array(), grain.get_rid() if grain else RID())


## The rim is round in section: one side of it faces the light, the other away.
func _metal(on: RID, rect: Rect2) -> void:
	var middle := _outline(rect, rim_width * 0.5)
	var outer := PackedColorArray()
	var inner := PackedColorArray()
	var crest := PackedColorArray()
	for i in middle.size():
		var along := middle[(i + 1) % middle.size()] - middle[i - 1]
		var outward := along.orthogonal().normalized()
		var light := outward.dot(LIGHT) * (-1.0 if sunken else 1.0)
		outer.append(_lit(light))
		inner.append(_lit(-light * 0.8))
		crest.append(_lit(0.35 + 0.25 * light))
	_strip(on, _outline(rect, -0.5), _outline(rect, 0.5), _faded(outer), outer)
	_strip(on, _outline(rect, 0.5), middle, outer, crest)
	_strip(on, middle, _outline(rect, rim_width), crest, inner)


func _lit(light: float) -> Color:
	return rim.lerp(Color("fff0c4"), light * 0.6) if light > 0.0 else rim.lerp(Color("1d1208"), -light * 0.7)


func _faded(colours: PackedColorArray) -> PackedColorArray:
	var faded := PackedColorArray()
	for colour in colours:
		faded.append(Color(colour, 0.0))
	return faded


func _ring(on: RID, rect: Rect2, from: float, to: float, first: Color, second: Color) -> void:
	var outer := _outline(rect, from)
	var firsts := PackedColorArray()
	var seconds := PackedColorArray()
	firsts.resize(outer.size())
	seconds.resize(outer.size())
	firsts.fill(first)
	seconds.fill(second)
	_strip(on, outer, _outline(rect, to), firsts, seconds)


func _strip(on: RID, a: PackedVector2Array, b: PackedVector2Array, colour_a: PackedColorArray, colour_b: PackedColorArray) -> void:
	var count := a.size()
	var triangles := PackedInt32Array()
	for i in count:
		var next := (i + 1) % count
		triangles.append_array([i, next, count + i, next, count + next, count + i])
	RenderingServer.canvas_item_add_triangle_array(on, triangles, a + b, colour_a + colour_b)

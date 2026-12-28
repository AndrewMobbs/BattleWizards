class_name Chart
extends RefCounted
## Draws the ornaments and little pictures of the county map, in the manner of
## the county atlases of the 1570s: hills like molehills, trees in clumps, red
## roofed towns, ships, a sea monster and a title in a painted frame.

const INK := Color("3a2a1c")
const PAPER := Color("eee2c4")
const RED := Color("b5402e")
const GOLD := Color("d6a63c")
const GREEN := Color("7f8f4e")

var on: CanvasItem


func _init(canvas: CanvasItem) -> void:
	on = canvas


# --- Tools ---

func shape(points: PackedVector2Array, fill: Color, line := 1.1, ink := INK) -> void:
	on.draw_colored_polygon(points, fill)
	if line > 0.0:
		on.draw_polyline(closed(points), ink, line, true)


func stroke(points: PackedVector2Array, wide := 1.1, ink := INK) -> void:
	on.draw_polyline(points, ink, wide, true)


static func closed(outline: PackedVector2Array) -> PackedVector2Array:
	var all := outline.duplicate()
	all.append(outline[0])
	return all


## Lettering centred on a point. `spread` puts space between the letters.
func write(text: String, at: Vector2, size: int, font: Font, ink := INK, spread := 0.0, halo := Color(PAPER, 0.75)) -> void:
	var wide := (text.length() - 1) * spread
	for letter in text:
		wide += font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if spread == 0.0:
		wide = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var from := at - Vector2(wide / 2.0, 0)
	for round in 2:
		if round == 0 and halo.a == 0.0:
			continue
		var x := 0.0
		for part in (Array(text.split("")) if spread > 0.0 else [text]):
			if round == 0:
				on.draw_string_outline(font, from + Vector2(x, 0), part, HORIZONTAL_ALIGNMENT_LEFT, -1, size, roundi(size * 0.34), halo)
			else:
				on.draw_string(font, from + Vector2(x, 0), part, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)
			x += font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + spread


## A curl that winds in on itself, for scrollwork. `turns` may be negative.
func curl(at: Vector2, radius: float, start: float, turns: float, wide := 2.0, ink := INK) -> void:
	var points := PackedVector2Array()
	for i in 25:
		var t := i / 24.0
		points.append(at + Vector2.from_angle(start + t * turns * TAU) * radius * (1.0 - t * 0.85))
	stroke(points, wide, ink)


# --- Land ---

## Marks like this are drawn by name. See CountyMap.marks_on_land.
func hill(at: Vector2, size: float, wash := Color("a9a25c")) -> void:
	var crest := PackedVector2Array()
	for i in 11:
		var t := i / 10.0
		crest.append(at + Vector2(lerpf(-11, 11, t), -10.5 * pow(sin(PI * pow(t, 0.82)), 1.25)) * size)
	on.draw_colored_polygon(crest, Color(wash, 0.75))
	var lee := crest.slice(4)
	lee.append(at + Vector2(1.5, 0) * size)
	on.draw_colored_polygon(lee, Color(wash.darkened(0.45), 0.55))
	stroke(crest, 1.1)
	for i in 3:
		var from := crest[5 + i] + Vector2(0.4, 1.4) * size
		stroke([from, from + Vector2(1.5 + i * 0.5, 5.5 - i * 1.5) * size], 0.8, Color(INK, 0.6))


func peak(at: Vector2, size: float, snow: bool) -> void:
	var left: Array[Vector2] = [Vector2(-13, 0), Vector2(-9, -6), Vector2(-6.5, -7), Vector2(-3, -15), Vector2(0, -20)]
	var right: Array[Vector2] = [Vector2(0, -20), Vector2(3, -14), Vector2(5, -13), Vector2(9, -5), Vector2(13, 0)]
	var whole := PackedVector2Array()
	for p in left + right.slice(1):
		whole.append(at + p * size)
	on.draw_colored_polygon(whole, Color("e9e4d6") if snow else Color("c7b48c"))
	var lee := PackedVector2Array()
	for p in right + [Vector2(3, 0), Vector2(1, -8)]:
		lee.append(at + p * size)
	on.draw_colored_polygon(lee, Color("8f8b86") if snow else Color("8a7450"))
	stroke(whole, 1.2)
	for i in 4:
		var from := at + Vector2(1.5 + i * 2.4, -15.0 + i * 3.6) * size
		stroke([from, from + Vector2(0.5 + i * 0.4, 7.0 - i) * size], 0.8, Color(INK, 0.65))
	if snow:
		stroke([at + Vector2(-4, -12) * size, at + Vector2(-2, -10) * size, at + Vector2(-0.5, -13) * size, at + Vector2(1.5, -10) * size], 0.8, Color(INK, 0.6))


func tree(at: Vector2, size: float, wash := Color("6f8245")) -> void:
	stroke([at, at + Vector2(0, -4) * size], 1.4)
	on.draw_circle(at + Vector2(0.8, -7.6) * size, 4.2 * size, wash.darkened(0.35))
	on.draw_circle(at + Vector2(-0.5, -8.2) * size, 3.7 * size, wash)
	on.draw_arc(at + Vector2(0, -8) * size, 4.3 * size, 0, TAU, 12, INK, 0.9, true)
	stroke([at + Vector2(0.5, 0.2) * size, at + Vector2(6, 0.2) * size], 0.8, Color(INK, 0.45))


## A tall dark fir.
func fir(at: Vector2, size: float, wash := Color("44543a")) -> void:
	stroke([at, at + Vector2(0, -4) * size], 1.4)
	var outline := PackedVector2Array()
	for p: Vector2 in [Vector2(-4.5, -3), Vector2(-2, -7), Vector2(-3.4, -7), Vector2(-1.2, -11), Vector2(-2.2, -11), Vector2(0, -17), Vector2(2.2, -11), Vector2(1.2, -11), Vector2(3.4, -7), Vector2(2, -7), Vector2(4.5, -3)]:
		outline.append(at + p * size)
	shape(outline, wash, 0.9)


func tuft(at: Vector2) -> void:
	for lean: float in [-3.0, -1.0, 1.2, 3.2]:
		stroke([at, at + Vector2(lean, -4.5 + absf(lean) * 0.5)], 0.9, Color(INK, 0.55))


## Still water, with fine lines along it as the sea has.
func lake(outline: PackedVector2Array, water: Color) -> void:
	on.draw_colored_polygon(outline, water)
	var box := Rect2(outline[0], Vector2.ZERO)
	for p in outline:
		box = box.expand(p)
	var y := box.position.y + 4.0
	while y < box.end.y:
		for part in Geometry2D.intersect_polyline_with_polygon([Vector2(box.position.x, y), Vector2(box.end.x, y)], outline):
			stroke(part, 0.8, Color(water.darkened(0.45), 0.6))
		y += 3.6


## Wet ground: broken lines of water with sedge standing in it, or tall reeds in
## a fen.
func bog(outline: PackedVector2Array, fen: bool) -> void:
	on.draw_colored_polygon(outline, Color("7f9a86", 0.30))
	var box := Rect2(outline[0], Vector2.ZERO)
	for p in outline:
		box = box.expand(p)
	var row := 0
	var y := box.position.y + 5.0
	while y < box.end.y:
		var x := box.position.x + (row % 2) * 9.0 + 3.0
		var column := row / 2
		while x < box.end.x:
			var at := Vector2(x + sin(y * 1.7) * 2.5, y + cos(x) * 1.2)
			if Geometry2D.is_point_in_polygon(at, outline):
				stroke([at + Vector2(-6, 0), at + Vector2(6, 0)], 1.1, Color("4f7284", 0.8))
				if column % 2 == 0:
					for lean: float in [-2.0, 0.0, 2.0]:
						stroke([at + Vector2(lean * 0.5, 0), at + Vector2(lean, -8.0 if fen else -5.0)], 0.9, Color(INK, 0.65))
			x += 18.0
			column += 1
		y += 7.0
		row += 1


## Two parapets over a river.
func bridge(at: Vector2, along: Vector2, wide: float) -> void:
	var half := wide / 2.0 + 3.6
	var side := along.orthogonal() * 2.9
	shape([at - along * half - side, at + along * half - side, at + along * half + side, at - along * half + side], Color("f4ead0"), 0.0)
	for way: float in [-1.0, 1.0]:
		stroke([at - along * (half + 1.5) + side * way * 1.6, at - along * half + side * way, at + along * half + side * way, at + along * (half + 1.5) + side * way * 1.6], 1.5)


# --- Places ---

func house(at: Vector2, size: float, roof := RED) -> void:
	shape([at + Vector2(-5, 0) * size, at + Vector2(-5, -4) * size, at + Vector2(5, -4) * size, at + Vector2(5, 0) * size], PAPER, 0.9)
	shape([at + Vector2(-6, -4) * size, at + Vector2(-4, -8) * size, at + Vector2(4, -8) * size, at + Vector2(6, -4) * size], roof, 0.9)
	on.draw_rect(Rect2(at + Vector2(-1, -3) * size, Vector2(2, 3) * size), INK)


func church(at: Vector2, size: float, roof := RED) -> void:
	house(at + Vector2(6, 0) * size, size, roof)
	shape([at + Vector2(-3, 0) * size, at + Vector2(-3, -10) * size, at + Vector2(2, -10) * size, at + Vector2(2, 0) * size], PAPER, 0.9)
	shape([at + Vector2(-3.6, -10) * size, at + Vector2(-0.5, -20) * size, at + Vector2(2.6, -10) * size], roof, 0.9)
	stroke([at + Vector2(-0.5, -20) * size, at + Vector2(-0.5, -23.5) * size], 0.9)
	stroke([at + Vector2(-1.8, -22.2) * size, at + Vector2(0.8, -22.2) * size], 0.9)


func town(at: Vector2) -> void:
	house(at + Vector2(-12, -3), 0.9)
	church(at + Vector2(-1, -2), 1.0)
	house(at + Vector2(-7, 3), 0.95, RED.darkened(0.12))
	house(at + Vector2(9, 4), 0.95)


func village(at: Vector2) -> void:
	church(at + Vector2(-3, 1), 0.72)
	house(at + Vector2(-8, 4), 0.72, RED.darkened(0.12))


## Somewhere with a name but few people.
func spot(at: Vector2) -> void:
	on.draw_circle(at, 3.4, PAPER)
	on.draw_arc(at, 3.4, 0, TAU, 14, INK, 1.2, true)
	on.draw_circle(at, 1.0, INK)


func castle(at: Vector2, palace: bool) -> void:
	var stone := Color("6b5876") if palace else Color("f4ead0")
	var cap := Color("241631") if palace else RED
	# Width, height and whether it's capped, from the back to the front.
	for tower: Array in [[-6.0, 27.0, 6.0], [6.0, 27.0, 6.0], [0.0, 22.0, 9.0], [-14.0, 17.0, 7.5], [14.0, 17.0, 7.5]]:
		var foot := at + Vector2(tower[0], 9)
		var half: float = tower[2] / 2.0
		var tall: float = tower[1] * (1.12 if palace else 1.0)
		shape([foot + Vector2(-half, 0), foot + Vector2(-half, -tall), foot + Vector2(half, -tall), foot + Vector2(half, 0)], stone, 1.0)
		on.draw_rect(Rect2(foot + Vector2(half * 0.25, -tall), Vector2(half * 0.75, tall)), Color(INK, 0.20))
		if palace or tower[0] in [-6.0, 6.0]:
			shape([foot + Vector2(-half - 1.4, -tall), foot + Vector2(0, -tall - (13 if palace else 7)), foot + Vector2(half + 1.4, -tall)], cap, 1.0)
		else:
			for i in 3:
				on.draw_rect(Rect2(foot + Vector2(-half + i * half * 0.8, -tall - 2.2), Vector2(half * 0.45, 2.4)), INK)
		on.draw_rect(Rect2(foot + Vector2(-0.8, -tall + 4), Vector2(1.6, 3)), Color("a6e04a") if palace else INK)
	shape([at + Vector2(-13, 10), at + Vector2(-13, -1), at + Vector2(13, -1), at + Vector2(13, 10)], stone, 1.0)
	for i in 7:
		on.draw_rect(Rect2(at + Vector2(-12.5 + i * 3.8, -3), Vector2(2.2, 2.2)), INK)
	on.draw_rect(Rect2(at + Vector2(-2.6, 3), Vector2(5.2, 7)), INK)
	on.draw_circle(at + Vector2(0, 3), 2.6, INK)


## Two long houses between round towers with copper roofs, in a lake.
func college(at: Vector2) -> void:
	const COPPER := Color("6fa88f")
	var brick := Color("d98a6a")
	var shore := PackedVector2Array()
	for i in 24:
		shore.append(at + Vector2(0, 9) + Vector2.from_angle(i * TAU / 24) * Vector2(27, 7))
	shape(shore, Color("9fc0c4"), 0.9)
	shape([at + Vector2(-2.5, -9), at + Vector2(-2.5, -20), at + Vector2(2.5, -20), at + Vector2(2.5, -9)], brick, 1.0)
	shape([at + Vector2(-3.6, -20), at + Vector2(0, -33), at + Vector2(3.6, -20)], COPPER, 1.0)
	shape([at + Vector2(-13, 9), at + Vector2(-13, -4), at + Vector2(13, -4), at + Vector2(13, 9)], brick, 1.0)
	shape([at + Vector2(-13, -4), at + Vector2(-13, -11), at + Vector2(13, -11), at + Vector2(13, -4)], RED, 1.0)
	for side: float in [-1.0, 1.0]:
		var foot := at + Vector2(side * 15, 11)
		shape([foot + Vector2(-4.5, 0), foot + Vector2(-4.5, -17), foot + Vector2(4.5, -17), foot + Vector2(4.5, 0)], brick, 1.0)
		on.draw_rect(Rect2(foot + Vector2(1, -17), Vector2(3.5, 17)), Color(INK, 0.20))
		shape([foot + Vector2(-6, -17), foot + Vector2(0, -31), foot + Vector2(6, -17)], COPPER, 1.0)
		for y: float in [-13.0, -7.0]:
			on.draw_rect(Rect2(foot + Vector2(-1.2, y), Vector2(1.8, 3)), INK)
	for x: float in [-7.5, 5.5]:
		on.draw_rect(Rect2(at + Vector2(x, -1), Vector2(2, 3)), INK)
	on.draw_rect(Rect2(at + Vector2(-2, 3), Vector2(4, 6)), INK)


# --- Sea ---

## A galleon under full sail, heading left, or right if `size` is flipped.
func ship(at: Vector2, size: float, facing := 1.0) -> void:
	var put := func(points: Array) -> PackedVector2Array:
		var placed := PackedVector2Array()
		for p: Vector2 in points:
			placed.append(at + p * Vector2(facing, 1) * size)
		return placed
	for i in 3:
		stroke(put.call([Vector2(-26 + i * 3, 2 + i * 2.2), Vector2(-13 + i, 3.4 + i * 2.2), Vector2(2, 2.4 + i * 2.2), Vector2(16, 3.6 + i * 2.2), Vector2(29 - i * 4, 2.4 + i * 2.2)]), 0.9, Color(INK, 0.5))
	for mast: Array in [[-10.0, -30.0], [1.0, -37.0], [12.0, -27.0]]:
		stroke(put.call([Vector2(mast[0], -5), Vector2(mast[0], mast[1])]), 1.3)
		shape(put.call([Vector2(mast[0], mast[1]), Vector2(mast[0] - 8, mast[1] + 1.4), Vector2(mast[0] - 6, mast[1] + 3), Vector2(mast[0] - 9, mast[1] + 4.6), Vector2(mast[0], mast[1] + 3.6)]), RED, 0.7)
	shape(put.call([Vector2(-19, -8), Vector2(-15, -6), Vector2(6, -6), Vector2(9, -10), Vector2(18, -14), Vector2(17, -3), Vector2(13, 2), Vector2(-12, 2), Vector2(-16, -3)]), Color("8c5a34"), 1.1)
	stroke(put.call([Vector2(-17, -4), Vector2(15, -4)]), 1.0, GOLD)
	stroke(put.call([Vector2(-18, -8), Vector2(-29, -15)]), 1.3)
	for sail: Array in [[-10.0, -25.0, 7.0, 9.0], [-10.0, -15.0, 8.0, 7.5], [1.0, -32.0, 7.5, 10.0], [1.0, -21.0, 9.5, 12.0], [12.0, -22.0, 6.5, 9.0]]:
		var top := Vector2(sail[0], sail[1])
		var wide: float = sail[2]
		var deep: float = sail[3]
		shape(put.call([top + Vector2(-wide * 0.8, 0), top + Vector2(wide * 0.7, 0), top + Vector2(wide * 0.5, deep * 0.5), top + Vector2(wide * 0.85, deep), top + Vector2(-wide, deep), top + Vector2(-wide * 1.25, deep * 0.55)]), Color("f3ead4"), 1.0)
		stroke(put.call([top + Vector2(wide * 0.3, 1.5), top + Vector2(wide * 0.1, deep * 0.5), top + Vector2(wide * 0.4, deep - 1)]), 0.7, Color(INK, 0.5))
	for i in 5:
		on.draw_circle(put.call([Vector2(-10 + i * 5, -2)])[0], 0.9 * size, INK)


## A sea serpent: a snarling head and three coils out of the water.
func serpent(at: Vector2, size: float) -> void:
	var skin := Color("6d8f6a")
	for coil: Array in [[17.0, 11.0, 13.0], [40.0, 8.5, 9.5], [57.0, 6.0, 6.0]]:
		var ring := PackedVector2Array()
		for i in 11:
			ring.append(at + (Vector2(coil[0], 0) + Vector2.from_angle(PI + i * PI / 10) * Vector2(coil[1], coil[2])) * size)
		for i in range(10, -1, -1):
			ring.append(at + (Vector2(coil[0], 0) + Vector2.from_angle(PI + i * PI / 10) * Vector2(coil[1], coil[2]) * 0.52) * size)
		shape(ring, skin, 1.1)
		for i in range(1, 10):
			var out := Vector2.from_angle(PI + i * PI / 10) * Vector2(coil[1], coil[2])
			stroke([at + (Vector2(coil[0], 0) + out) * size, at + (Vector2(coil[0], 0) + out * 1.22 + Vector2(1.2, 0)) * size], 1.2, RED)
	var neck := PackedVector2Array()
	for p: Vector2 in [Vector2(-3, 0), Vector2(-5, -9), Vector2(-3, -17), Vector2(-9, -16), Vector2(-17, -13), Vector2(-10, -18), Vector2(-18, -20), Vector2(-9, -24), Vector2(-3, -27), Vector2(3, -23), Vector2(4, -12), Vector2(4, 0)]:
		neck.append(at + p * size)
	shape(neck, skin, 1.2)
	on.draw_circle(at + Vector2(-4, -22) * size, 1.6 * size, GOLD)
	on.draw_circle(at + Vector2(-4, -22) * size, 0.8 * size, INK)
	stroke([at + Vector2(-13, -16) * size, at + Vector2(-20, -16.5) * size, at + Vector2(-23, -14) * size], 1.2, RED)
	for i in 4:
		stroke([at + Vector2(2.5 + i * 0.5, -24 + i * 5.5) * size, at + Vector2(7, -26 + i * 5.5) * size], 1.4, RED)
	for i in 3:
		stroke([at + Vector2(-14 + i * 4, 1.5 + i * 2.4) * size, at + Vector2(14, 0.4 + i * 2.4) * size, at + Vector2(40, 1.6 + i * 2.4) * size, at + Vector2(68 - i * 8, 0.6 + i * 2.4) * size], 0.9, Color(INK, 0.5))


## A spouting whale, drawn by someone who had only heard of them.
func whale(at: Vector2, size: float) -> void:
	var back := PackedVector2Array()
	for p: Vector2 in [Vector2(-20, 1), Vector2(-21, -6), Vector2(-16, -12), Vector2(-6, -14), Vector2(6, -10), Vector2(15, -3), Vector2(20, -9), Vector2(27, -12), Vector2(24, -6), Vector2(28, -1), Vector2(18, 1)]:
		back.append(at + p * size)
	shape(back, Color("7d8a94"), 1.2)
	on.draw_circle(at + Vector2(-13, -7) * size, 1.7 * size, PAPER)
	on.draw_circle(at + Vector2(-13, -7) * size, 0.9 * size, INK)
	stroke([at + Vector2(-20, -2) * size, at + Vector2(-13, -3) * size, at + Vector2(-9, -1) * size], 1.1)
	for side: float in [-1.0, 1.0]:
		stroke([at + Vector2(-8, -14) * size, at + Vector2(-8 + side * 2, -21) * size, at + Vector2(-8 + side * 7, -22) * size, at + Vector2(-8 + side * 8, -18) * size], 1.2, Color("4f7284"))
	for i in 3:
		stroke([at + Vector2(-26 + i * 3, 2 + i * 2.2) * size, at + Vector2(0, 3 + i * 2.2) * size, at + Vector2(30 - i * 4, 2 + i * 2.2) * size], 0.9, Color(INK, 0.5))


## A compass rose, and the lines sailors steer by.
func compass(at: Vector2, radius: float) -> void:
	on.draw_circle(at, radius * 0.72, Color(PAPER, 0.65))
	for ring: float in [0.72, 0.66]:
		on.draw_arc(at, radius * ring, 0, TAU, 48, INK, 1.1, true)
	for step in 4:
		for i in 4 if step < 2 else 0:
			var turn := i * PI / 2 + (PI / 4 if step == 0 else 0.0)
			var tip := Vector2.from_angle(turn - PI / 2)
			var long := radius * (0.62 if step == 0 else 0.95)
			var waist := radius * 0.17
			for side: float in [-1.0, 1.0]:
				var hip := (tip + tip.orthogonal() * side).normalized() * waist
				var dye := (Color("4f7284") if step == 0 else RED) if side > 0.0 else (GOLD if step == 0 else PAPER)
				shape([at, at + hip, at + tip * long], dye, 0.9)
	on.draw_circle(at, radius * 0.08, GOLD)
	on.draw_arc(at, radius * 0.08, 0, TAU, 16, INK, 1.0, true)
	# A lily marks the north.
	var north := at + Vector2(0, -radius * 1.02)
	for lean: float in [-1.0, 0.0, 1.0]:
		stroke([north, north + Vector2(lean * 5, -6), north + Vector2(lean * 7, -11 if lean == 0.0 else -8)], 2.0, RED)
	stroke([north + Vector2(-5, -3), north + Vector2(5, -3)], 1.6, RED)


# --- Ornaments ---

## Painted strapwork round a panel of paper, for the title and the key.
func strapwork(panel: Rect2, dye: Color, fruit := true) -> void:
	var outer := panel.grow(17)
	var middle := panel.get_center()
	# Scrolls at the corners, then the bars between them.
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var at := middle + corner * outer.size / 2.0
		on.draw_circle(at, 15, dye)
		on.draw_arc(at, 15, 0, TAU, 28, INK, 1.4, true)
		on.draw_circle(at, 10, PAPER.darkened(0.08))
		curl(at, 11, corner.angle(), 1.6 * corner.x * corner.y, 2.2)
	shape([outer.position + Vector2(8, 0), Vector2(outer.end.x - 8, outer.position.y), Vector2(outer.end.x, outer.position.y + 8), outer.end - Vector2(0, 8), outer.end - Vector2(8, 0),
			Vector2(outer.position.x + 8, outer.end.y), Vector2(outer.position.x, outer.end.y - 8), outer.position + Vector2(0, 8)], dye, 1.5)
	on.draw_rect(outer.grow(-4), Color(PAPER, 0.35), false, 1.2, true)
	var lip := panel.grow(6)
	on.draw_rect(lip, GOLD)
	on.draw_rect(lip, INK, false, 1.4, true)
	on.draw_rect(panel, PAPER.lightened(0.15))
	on.draw_rect(panel, INK, false, 1.2, true)
	for side: float in [-1.0, 1.0]:
		# Half rounds stand out at the middle of each edge.
		for edge: Vector2 in [Vector2(side, 0), Vector2(0, side)]:
			var at := middle + edge * outer.size / 2.0
			var bow := PackedVector2Array()
			for i in 13:
				bow.append(at + (edge * sin(i * PI / 12) * 11.0 + edge.orthogonal() * cos(i * PI / 12) * 26.0))
			shape(bow, RED if edge.x == 0.0 else GREEN, 1.3)
			on.draw_circle(at + edge * 3.0, 3.6, GOLD)
			on.draw_arc(at + edge * 3.0, 3.6, 0, TAU, 12, INK, 1.0, true)
	if not fruit:
		return
	for side: float in [-1.0, 1.0]:
		var at := Vector2(middle.x + side * outer.size.x * 0.30, outer.position.y - 5)
		for leaf: Vector2 in [Vector2(-11, 2), Vector2(11, 2), Vector2(-7, -7), Vector2(7, -7)]:
			shape([at, at + leaf + leaf.orthogonal() * 0.35, at + leaf * 1.6, at + leaf - leaf.orthogonal() * 0.35], GREEN, 0.9)
		for berry: Vector2 in [Vector2(-4, 0), Vector2(4, 0), Vector2(0, -5), Vector2(0, 2)]:
			on.draw_circle(at + berry, 3.9, RED if berry.y >= 0.0 else GOLD)
			on.draw_arc(at + berry, 3.9, 0, TAU, 12, INK, 0.9, true)


## A pair of dividers standing on a bar marked off in days.
func scale_bar(at: Vector2, unit: float, count: int) -> void:
	var wide := unit * count
	for i in count * 2:
		var part := Rect2(at + Vector2(i * unit / 2, 0), Vector2(unit / 2, 6))
		on.draw_rect(part, INK if i % 2 else PAPER)
		on.draw_rect(part, INK, false, 1.0, true)
	on.draw_rect(Rect2(at + Vector2(0, 6), Vector2(wide, 5)), GOLD)
	on.draw_rect(Rect2(at + Vector2(0, 6), Vector2(wide, 5)), INK, false, 1.0, true)
	for i in count + 1:
		write(str(i), at + Vector2(i * unit, 27), 15, Fonts.roman, INK, 0.0, Color(PAPER, 0.5))
	var top := at + Vector2(wide / 2, -74)
	for side: float in [-1.0, 1.0]:
		var foot := at + Vector2(wide / 2 + side * unit / 2, 0)
		var out := (foot - top).orthogonal().normalized()
		shape([top + out * 3.5, top - out * 3.5, foot], GOLD, 1.1)
		var brace := top.lerp(foot, 0.45)
		curl(brace + Vector2(-side * 9, 4), 9, PI / 2 - side * PI / 2, side * 0.8, 1.6)
	on.draw_circle(top, 7, GOLD)
	on.draw_arc(top, 7, 0, TAU, 20, INK, 1.3, true)
	on.draw_circle(top, 2.2, INK)


## The painted border, with the four quarters named in it.
func border(room: Rect2) -> void:
	const WIDE := 25.0
	for band: Array in [[room, WIDE, Color("cdb277")], [room.grow(-3), 6.0, PAPER], [room.grow(-WIDE + 6), 6.0, PAPER]]:
		var r: Rect2 = band[0]
		on.draw_rect(r.grow(-band[1] / 2.0), band[2], false, band[1])
	var horizontal := [room.position + Vector2(WIDE, 0), room.position + Vector2(WIDE, room.size.y - WIDE)]
	var count := roundi((room.size.x - WIDE * 2) / 46.0)
	var step := (room.size.x - WIDE * 2) / count
	for row in 2:
		for i in count:
			_link(horizontal[row] + Vector2((i + 0.5) * step, WIDE / 2), Vector2(step, WIDE), false, i)
	count = roundi((room.size.y - WIDE * 2) / 46.0)
	step = (room.size.y - WIDE * 2) / count
	for column in 2:
		for i in count:
			_link(room.position + Vector2(WIDE / 2 + column * (room.size.x - WIDE), WIDE + (i + 0.5) * step), Vector2(step, WIDE), true, i)
	for corner in 4:
		var at := room.position + Vector2((room.size.x - WIDE) * (corner % 2), (room.size.y - WIDE) * (corner / 2))
		on.draw_rect(Rect2(at, Vector2.ONE * WIDE), RED)
		on.draw_rect(Rect2(at, Vector2.ONE * WIDE), INK, false, 1.3, true)
		on.draw_circle(at + Vector2.ONE * WIDE / 2, 7, GOLD)
		on.draw_arc(at + Vector2.ONE * WIDE / 2, 7, 0, TAU, 20, INK, 1.2, true)
	for line: float in [0.0, 3.0, 9.0, WIDE - 9.0, WIDE - 3.0, WIDE]:
		on.draw_rect(room.grow(-line), INK, false, 1.8 if line in [0.0, WIDE] else 0.9, true)


## One length of the chain that runs round the border.
func _link(at: Vector2, size: Vector2, upright: bool, i: int) -> void:
	var along := Vector2.DOWN if upright else Vector2.RIGHT
	var across := along.orthogonal()
	for side: float in [-1.0, 1.0]:
		var from := at - along * size.x / 2 * (1.0 if i % 2 else 0.0) + across * side * (size.y / 2 - 6)
		stroke([from - across * 3, from + across * 3], 0.0 + 1.0)
		if i % 2:
			on.draw_line(from, from + along * size.x, INK, 5.0)
	var lozenge := PackedVector2Array([at - along * 7, at + across * 3.2, at + along * 7, at - across * 3.2])
	shape(lozenge, RED if i % 2 else Color("4f7284"), 0.8)


## A painted letter, with a vine growing round it.
func initial(box: Rect2, letter: String, dye: Color) -> void:
	var size := box.size.x / 76.0
	on.draw_rect(box, GOLD)
	on.draw_rect(box.grow(-4), dye)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var at := box.get_center() + corner * 23.0 * size
		curl(at, 11 * size, corner.angle() + PI, 1.3 * corner.x * corner.y, 2.0, Color("9fb36a"))
		on.draw_circle(at, 2.6, Color("e0896f"))
	on.draw_rect(box, INK, false, 1.4, true)
	on.draw_rect(box.grow(-4), INK, false, 1.0, true)
	write(letter, box.get_center() + Vector2(0, 21) * size, roundi(66 * size), Fonts.roman, Color("f6dc92"), 0.0, Color(INK, 0.9))


## A line that fades towards its ends, with the college's star in the middle.
func rule(middle: Vector2, half: float) -> void:
	for side: float in [-1.0, 1.0]:
		var from := middle + Vector2(20 * side, 0)
		on.draw_polyline_colors([from, from + Vector2((half - 20) * side, 0)], [Color(INK, 0.8), Color(INK, 0.0)], 1.4, true)
		on.draw_circle(from, 2.6, RED)
	star(middle, 9.0, GOLD.darkened(0.2), 1.6)


## A stronger rule, which divides a page from edge to edge: a gilt band between inked
## lines, ending in diamonds, and the same star.
func divide(middle: Vector2, half: float) -> void:
	for side: float in [-1.0, 1.0]:
		var from := middle + Vector2(20 * side, 0)
		var to := middle + Vector2((half - 5) * side, 0)
		on.draw_line(from, to, INK, 5.0)
		on.draw_line(from, to, GOLD, 2.6)
		for end: Vector2 in [from, to]:
			shape([end + Vector2(-5, 0), end + Vector2(0, -5), end + Vector2(5, 0), end + Vector2(0, 5)], RED, 1.2)
	star(middle, 10.0, GOLD.darkened(0.35), 2.0)


func star(at: Vector2, radius: float, ink: Color, wide: float) -> void:
	for k in 5:
		on.draw_line(at + Vector2.from_angle(-PI / 2 + k * TAU * 2 / 5) * radius, at + Vector2.from_angle(-PI / 2 + (k + 1) * TAU * 2 / 5) * radius, ink, wide, true)


## Wax that has run a little, over two ends of ribbon, with a ring pressed into
## it for something to go in.
func seal(at: Vector2, wax: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var end := at + Vector2(20 * side, 58)
		on.draw_colored_polygon([at + Vector2(-9, 0), at + Vector2(9, 0), end + Vector2(9, 0), end + Vector2(0, -8), end + Vector2(-9, 0)], wax.darkened(0.35 if side < 0.0 else 0.2))
	var blot := PackedVector2Array()
	for i in 48:
		var turn := i * TAU / 48
		blot.append(Vector2.from_angle(turn) * (38.0 + 2.2 * sin(turn * 3.0 + 1.0) + 1.6 * sin(turn * 7.0)))
	var moved := func(by: Vector2, scale_of: float) -> PackedVector2Array:
		return Transform2D(0.0, Vector2.ONE * scale_of, 0.0, at + by) * blot
	on.draw_colored_polygon(moved.call(Vector2(2, 4), 1.03), Color(0, 0, 0, 0.3))
	on.draw_colored_polygon(moved.call(Vector2.ZERO, 1.0), wax.darkened(0.3))
	on.draw_colored_polygon(moved.call(Vector2(-1.2, -1.6), 0.95), wax.lightened(0.18))
	on.draw_colored_polygon(moved.call(Vector2(0.3, 0.4), 0.92), wax)
	on.draw_circle(at, 27, wax.darkened(0.18))
	on.draw_arc(at, 27, PI * 0.9, PI * 1.8, 24, wax.darkened(0.5), 2.0, true)
	on.draw_arc(at, 27, -PI * 0.1, PI * 0.8, 24, wax.lightened(0.35), 2.0, true)

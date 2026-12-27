class_name TreatyPage
extends Control
## The parchment that ends a campaign the college has won, sealed and signed, in
## front of a darkened map. Its words are in Treaty.

const PAGE := Vector2(1240, 780)
## The least that is left of the map above and below it. A long story is made
## smaller to fit.
const MARGIN := 18.0
const COLLEGE_WAX := Color("2a5cb8")
const OTHER_WAX := Color("a3271c")
const INITIAL := 78.0

var _night := ColorRect.new()
var _page := PanelContainer.new()
var _column := VBoxContainer.new()
var _entrance: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	visible = false
	_night.color = Color(0.05, 0.03, 0.02, 0.72)
	add_child(_night)
	_night.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_page.theme = Trim.parchment()
	_page.theme.default_font_size = 18
	_page.custom_minimum_size = PAGE
	_page.pivot_offset_ratio = Vector2.ONE / 2.0
	add_child(_page)
	_page.set_anchors_and_offsets_preset(PRESET_CENTER)
	_page.grow_horizontal = GROW_DIRECTION_BOTH
	_page.grow_vertical = GROW_DIRECTION_BOTH
	var margin := MarginContainer.new()
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 34)
	margin.add_child(_column)
	_page.add_child(margin)
	_column.add_theme_constant_override("separation", 9)


## Lays the treaty out. `choices` are the buttons under it: what each says, and
## does once the page has closed. Those that do nothing can't be pressed.
func open(treaty: Treaty, choices: Dictionary) -> void:
	Trim.clear(_column)
	modulate.a = 0.0
	var title := _drawn(Vector2(0, 96), func(on: Control) -> void: _draw_title(on, treaty.title))
	var preface := HBoxContainer.new()
	preface.add_theme_constant_override("separation", 14)
	var initial := _drawn(Vector2(INITIAL, INITIAL), _draw_initial.bind(treaty.preface[0]))
	initial.size_flags_vertical = SIZE_SHRINK_BEGIN
	preface.add_child(initial)
	preface.add_child(_words(treaty.preface.substr(1), Chart.roman, 21))
	var verses := _side_by_side()
	for verse: String in treaty.verses:
		var words := _words(verse, Chart.italic, 23)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		verses.add_child(words)
	var body := _side_by_side()
	body.size_flags_vertical = SIZE_EXPAND_FILL
	body.add_child(_section("How it was done", treaty.deeds, false))
	body.add_child(_section("What is agreed" if treaty.countersigned else "What is decided", treaty.terms, true))
	var hands := _side_by_side()
	var seals: Array[Control] = []
	hands.add_child(_signature(treaty.signed, treaty.signed_as, COLLEGE_WAX, seals))
	hands.add_child(_signature(treaty.countersigned, treaty.countersigned_as, OTHER_WAX, seals))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	for words: String in choices:
		var act: Callable = choices[words]
		var button := Trim.choice(words, _choose.bind(act) if act.is_valid() else act)
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		buttons.add_child(button)
	var parts: Array[Control] = [title, preface, _drawn(Vector2(0, 14), _draw_rule), verses, _drawn(Vector2(0, 14), _draw_rule), body, hands]
	for part in parts:
		_column.add_child(part)
	_column.add_child(buttons)
	visible = true
	_page.reset_size()
	# Lines are only counted once the words have been laid out.
	await get_tree().process_frame
	_enter(parts, seals)


func close() -> void:
	if _entrance:
		_entrance.kill()
	visible = false


func _choose(act: Callable) -> void:
	close()
	act.call()


## The page comes out of the dark, is written from the top, and is then sealed.
func _enter(parts: Array[Control], seals: Array[Control]) -> void:
	if _entrance:
		_entrance.kill()
	if not visible:
		return
	_page.reset_size()
	_page.set_anchors_and_offsets_preset(PRESET_CENTER)
	var fitting := Vector2.ONE * minf(1.0, (size.y - 2.0 * MARGIN) / _page.size.y)
	_page.scale = fitting * 0.94
	for part: Control in parts + seals:
		part.modulate.a = 0.0
	_entrance = create_tween()
	_entrance.tween_property(self, "modulate:a", 1.0, 0.7)
	_entrance.parallel().tween_property(_page, "scale", fitting, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for part in parts:
		_entrance.tween_property(part, "modulate:a", 1.0, 0.4)
	for seal in seals:
		seal.scale = Vector2.ONE * 1.9
		_entrance.tween_property(seal, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_entrance.parallel().tween_property(seal, "modulate:a", 1.0, 0.15)


# --- Pieces of the page ---

func _words(text: String, font: Font, size_of_font: int, ink := Chart.INK) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.size_flags_vertical = SIZE_SHRINK_BEGIN
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size_of_font)
	label.add_theme_color_override("font_color", ink)
	return label


func _drawn(least: Vector2, draw_it: Callable) -> Control:
	var part := Control.new()
	part.custom_minimum_size = least
	part.mouse_filter = MOUSE_FILTER_IGNORE
	part.draw.connect(func() -> void: draw_it.call(part))
	return part


func _side_by_side() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 44)
	return row


func _section(title: String, lines: PackedStringArray, numbered: bool) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.size_flags_horizontal = SIZE_EXPAND_FILL
	section.add_theme_constant_override("separation", 5)
	section.add_child(_words(title, Chart.capitals, 26, Chart.RED))
	for i in lines.size():
		if not numbered:
			section.add_child(_words(lines[i], Chart.roman, 18))
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var numeral := _words(["I", "II", "III", "IV"][i] + ".", Chart.roman, 18, Chart.RED)
		numeral.custom_minimum_size.x = 28
		numeral.size_flags_horizontal = SIZE_FILL
		row.add_child(numeral)
		row.add_child(_words(lines[i], Chart.roman, 18))
		section.add_child(row)
	return section


## A name on a line, and a seal beside it. Without a name, the line stays empty.
func _signature(name_of: String, role: String, wax: Color, seals: Array[Control]) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	var hand := VBoxContainer.new()
	hand.size_flags_horizontal = SIZE_EXPAND_FILL
	hand.size_flags_vertical = SIZE_SHRINK_CENTER
	hand.add_theme_constant_override("separation", 2)
	hand.add_child(_words(name_of if name_of else " ", Chart.italic, 36))
	hand.add_child(HSeparator.new())
	hand.add_child(_words(role, Chart.roman, 17))
	row.add_child(hand)
	var seal := _drawn(Vector2(92, 104), _draw_seal.bind(wax))
	seal.pivot_offset = Vector2(46, 44)
	if name_of:
		seals.append(seal)
	else:
		seal.visible = false
	row.add_child(seal)
	return row


# --- Drawing ---

func _draw_title(on: Control, title: String) -> void:
	var chart := Chart.new(on)
	var frame := Rect2(on.size.x / 2.0 - 310, 24, 620, 54)
	chart.strapwork(frame, Color("8a6f9c"))
	chart.write(title, frame.get_center() + Vector2(0, 13), 42, Chart.capitals, Chart.INK, 1.0, Color.TRANSPARENT)


## A painted letter, with a vine growing round it.
func _draw_initial(on: Control, letter: String) -> void:
	var chart := Chart.new(on)
	var box := Rect2(Vector2.ZERO, on.size).grow(-1)
	on.draw_rect(box, Chart.GOLD)
	on.draw_rect(box.grow(-4), COLLEGE_WAX.darkened(0.25))
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var at := box.get_center() + corner * 23.0
		chart.curl(at, 11, corner.angle() + PI, 1.3 * corner.x * corner.y, 2.0, Color("9fb36a"))
		on.draw_circle(at, 2.6, Color("e0896f"))
	on.draw_rect(box, Chart.INK, false, 1.4, true)
	on.draw_rect(box.grow(-4), Chart.INK, false, 1.0, true)
	chart.write(letter, box.get_center() + Vector2(0, 21), 66, Chart.roman, Color("f6dc92"), 0.0, Color(Chart.INK, 0.9))


## A line that fades towards its ends, with the college's star in the middle.
func _draw_rule(on: Control) -> void:
	var middle := on.size / 2.0
	for side: float in [-1.0, 1.0]:
		var from := middle + Vector2(20 * side, 0)
		on.draw_polyline_colors([from, from + Vector2(330 * side, 0)], [Color(Chart.INK, 0.8), Color(Chart.INK, 0.0)], 1.4, true)
		on.draw_circle(from, 2.6, Chart.RED)
	_draw_star(on, middle, 9.0, Chart.GOLD.darkened(0.2), 1.6)


func _draw_star(on: Control, at: Vector2, radius: float, ink: Color, wide: float) -> void:
	for k in 5:
		on.draw_line(at + Vector2.from_angle(-PI / 2 + k * TAU * 2 / 5) * radius, at + Vector2.from_angle(-PI / 2 + (k + 1) * TAU * 2 / 5) * radius, ink, wide, true)


## Wax that has run a little, over two ends of ribbon, with the college's star
## or the others' crossed swords pressed into it.
func _draw_seal(on: Control, wax: Color) -> void:
	var at := Vector2(46, 44)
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
	for pressed: Array in [[Vector2(1, 1.4), wax.darkened(0.55)], [Vector2.ZERO, wax.lightened(0.45)]]:
		var middle: Vector2 = at + pressed[0]
		if wax == COLLEGE_WAX:
			_draw_star(on, middle, 21.0, pressed[1], 2.6)
			continue
		for side: float in [-1.0, 1.0]:
			on.draw_line(middle + Vector2(-14 * side, 14), middle + Vector2(14 * side, -14), pressed[1], 3.0, true)
			on.draw_line(middle + Vector2(-13 * side, 4), middle + Vector2(-4 * side, 13), pressed[1], 3.0, true)

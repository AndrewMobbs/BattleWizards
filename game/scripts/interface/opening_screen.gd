class_name OpeningScreen
extends Control
## What the game opens on: a few wizards coming over a hill at dusk, and the title
## page of a book beside them, with what can be done. art/backgrounds/opening.py
## paints the picture, and leaves the side quiet where the page goes.

const PAGE := Vector2(470, 0)
const FROM_THE_EDGE := 78.0
## The picture drifts a little towards what the wizards have seen, over this many
## seconds.
const DRIFT := 40.0
const CLOSER := 1.05

var _picture := TextureRect.new()
var _page := PanelContainer.new()
var _column := VBoxContainer.new()
var _drift: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	clip_contents = true
	visible = false
	_picture.texture = load("res://interface/opening.webp")
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_picture.pivot_offset_ratio = Vector2(0.86, 0.2)
	add_child(_picture)
	_picture.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_page.theme = Trim.parchment()
	_page.theme.default_font_size = 21
	_page.custom_minimum_size = PAGE
	# The words wrap, so how tall the page is depends on how wide. A container fits it
	# again once that is known.
	var middle := CenterContainer.new()
	middle.add_child(_page)
	add_child(middle)
	middle.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	middle.offset_left = FROM_THE_EDGE
	middle.offset_right = FROM_THE_EDGE + PAGE.x
	_column.add_theme_constant_override("separation", 9)
	_page.add_child(_column)


## Shows the page. `choices` are its buttons: what each says, and does. Those that
## do nothing can't be pressed. `last` is what is said of the game that the first of
## them goes on with, if there is one.
func open(choices: Dictionary, last := "") -> void:
	Trim.clear(_column)
	_write("Battle Wizards", Fonts.capitals, 58)
	_write("being a true relation of the wars\nbetween the College and the Foe", Fonts.italic, 23)
	_column.add_child(_ornament())
	for words: String in choices:
		var button := Trim.choice(words, choices[words])
		button.custom_minimum_size.y = 42
		_column.add_child(button)
		if last and words == choices.keys()[0]:
			Trim.light_up(button, true)
			_write(last, Fonts.italic, 18)
	var edition := SavedGame.edition()
	if edition:
		_write("Version of %s" % edition, Fonts.roman, 15).modulate.a = 0.7
	visible = true
	if _drift:
		_drift.kill()
	_picture.scale = Vector2.ONE
	_drift = create_tween()
	_drift.tween_property(_picture, "scale", Vector2.ONE * CLOSER, DRIFT).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Whether the whole page can be seen.
func fits() -> bool:
	return get_global_rect().encloses(_page.get_global_rect())


func _write(words: String, font: Font, size_of_font: int) -> Label:
	var label := Label.new()
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size_of_font)
	_column.add_child(label)
	return label


func _ornament() -> Control:
	var rule := Control.new()
	rule.custom_minimum_size.y = 26
	rule.draw.connect(func() -> void: Chart.new(rule).rule(rule.size / 2.0, 180.0))
	return rule

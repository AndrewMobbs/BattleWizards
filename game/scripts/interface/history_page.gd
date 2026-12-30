class_name HistoryPage
extends Control
## The book that a new war begins with, in front of the darkened map. Its words are
## in History, and art/backgrounds/opening.py cuts its woodcuts.

signal closed

const COVER := Vector2(1440, 852)
const LEAVES := Rect2(20, 20, 1400, 812)
const FOLD := 720.0
## Where the words go on each of the two pages.
const PAGES: Array[Rect2] = [Rect2(76, 62, 580, 686), Rect2(784, 62, 580, 686)]
const FOOT := 768.0
const PICTURE := Vector2(580, 290)
const MAP := Vector2(560, 310)
## How much of the land the map shows round where the war began and the Black Palace.
const AROUND := 95.0
const INITIAL := 70.0
const DYES: Array[Color] = [Color("7a3b2e"), Color("3f5f4a"), Color("7a3b2e"), Color("2c4a7a"), Color("4a2c5a"), Color("7a3b2e"), Color("3f5f4a")]
const TURNING := 0.22
## The last page on the left has room for the hourglass.
const GLASS := Rect2(286, 566, 160, 140)
const WAITING := Rect2(76, 716, 580, 34)

## What comes after the book isn't ready. Whoever closes it waits at the last page.
var is_held := false:
	set(value):
		is_held = value
		if not value and _is_waiting:
			close()

var _realm: Realm
var _chapters: Array[History.Chapter] = []
## Which opening it is at: the title page, and then the chapters.
var _at := 0
var _book := Control.new()
var _leaves := Control.new()
var _columns: Array[VBoxContainer] = [VBoxContainer.new(), VBoxContainer.new()]
var _numbers: Array[Label] = [Label.new(), Label.new()]
var _back := Trim.choice("Turn back", turn.bind(-1))
var _on := Trim.choice("Turn the page", turn.bind(1))
var _close := Trim.choice("Close the book", close)
var _turning: Tween
var _is_waiting := false
var _hourglass := Hourglass.new()
var _waiting := Label.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Trim.parchment()
	visible = false
	var night := ColorRect.new()
	night.color = Color(0.05, 0.03, 0.02, 0.8)
	night.set_anchors_preset(PRESET_FULL_RECT)
	add_child(night)
	_book.draw.connect(func() -> void: Trim.book(_book, Rect2(Vector2.ZERO, COVER), LEAVES, FOLD))
	add_child(_book)
	_book.set_anchors_preset(PRESET_CENTER)
	_book.offset_left = -COVER.x / 2
	_book.offset_top = -COVER.y / 2
	_book.offset_right = COVER.x / 2
	_book.offset_bottom = COVER.y / 2
	_put(_book, _leaves, Rect2(Vector2.ZERO, COVER))
	for i in 2:
		_columns[i].add_theme_constant_override("separation", 11)
		_put(_leaves, _columns[i], PAGES[i])
		_numbers[i].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_numbers[i].add_theme_font_override("font", Fonts.italic)
		_put(_leaves, _numbers[i], Rect2(PAGES[i].get_center().x - 40, FOOT + 6, 80, 26))
	_put(_book, _hourglass, GLASS)
	_waiting.text = "The cards are being laid out"
	_waiting.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_waiting.add_theme_font_override("font", Fonts.italic)
	_waiting.add_theme_font_size_override("font_size", 22)
	_waiting.add_theme_color_override("font_color", Chart.INK)
	_put(_book, _waiting, WAITING)
	_put(_book, _back, Rect2(76, FOOT, 150, 38))
	_put(_book, _close, Rect2(1040, FOOT, 154, 38))
	_put(_book, _on, Rect2(1206, FOOT, 158, 38))


## Opens it at the title page, unless it is told where.
func open(realm: Realm, at := 0) -> void:
	_realm = realm
	_chapters = History.of(realm)
	_at = at
	_is_waiting = false
	visible = true
	_lay_out()


func close() -> void:
	if _turning:
		_turning.kill()
	_is_waiting = is_held
	if is_held:
		_at = _chapters.size()
		_lay_out()
		return
	visible = false
	closed.emit()


## Whether the player has closed it, but has to wait at the last page.
func is_waiting() -> bool:
	return _is_waiting


## Turns so many pages on, or back. Past the last one, the book closes.
func turn(by: int) -> void:
	if _at + by > _chapters.size():
		close()
		return
	if _at + by < 0:
		return
	_is_waiting = false
	_at += by
	if _turning:
		_turning.kill()
	_turning = create_tween()
	_turning.tween_property(_leaves, "modulate:a", 0.0, TURNING)
	_turning.tween_callback(_lay_out)
	_turning.tween_property(_leaves, "modulate:a", 1.0, TURNING)


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	match Keys.pressed(event, Keys.HISTORY):
		"close":
			close()
		"back":
			turn(-1)
		"on":
			turn(1)


## Whether everything in this opening is on its page, and not over the edge.
func fits() -> bool:
	for i in 2:
		if _columns[i].get_combined_minimum_size().y > PAGES[i].size.y:
			return false
	return true


# --- The pages ---

func _lay_out() -> void:
	_leaves.modulate.a = 1.0
	for column in _columns:
		Trim.clear(column)
	_back.disabled = _at == 0
	var is_last := _at == _chapters.size()
	_on.text = "Turn the page" if not is_last else "To the cards" if _realm.college.is_empty() else "To the map"
	_on.disabled = _is_waiting
	_hourglass.visible = _is_waiting
	_waiting.visible = _is_waiting
	_close.visible = not is_last
	Trim.light_up(_on, not _is_waiting)
	for i in 2:
		_numbers[i].text = _roman(_at * 2 + i + 1)
	if _at == 0:
		_lay_out_title()
		return
	var chapter := _chapters[_at - 1]
	var first := _columns[0]
	_write(first, chapter.title, Fonts.capitals, 31, Chart.RED)
	if chapter.picture:
		var picture := TextureRect.new()
		picture.texture = load("res://interface/woodcuts/%s.webp" % chapter.picture)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.custom_minimum_size = PICTURE
		first.add_child(picture)
	_write_all(first, chapter.first, true)
	_write_all(_columns[1], chapter.second)
	if chapter.has_map:
		_add_map(_columns[1])


## A preface on the left, and on the right what the book is.
func _lay_out_title() -> void:
	_write(_columns[0], "To whoever opens this", Fonts.capitals, 31, Chart.RED)
	_write_all(_columns[0], PackedStringArray(History.PREFACE), true)
	var page := _columns[1]
	_space(page, 70)
	_write(page, "A Chronicle of the Twelve Counties", Fonts.capitals, 46, Chart.INK, true)
	_ornament(page)
	_write(page, "with the causes of the war that is called", Fonts.italic, 24, Chart.INK, true)
	_write(page, _realm.war, Fonts.capitals, 42, Chart.RED, true)
	_ornament(page)
	_write(page, "set down by\n%s, clerk" % History.AUTHOR, Fonts.italic, 24, Chart.INK, true)
	var star := Control.new()
	star.custom_minimum_size.y = 120
	star.draw.connect(func() -> void: Chart.new(star).star(star.size / 2.0, 40.0, Chart.INK, 3.0))
	page.add_child(star)


## Paragraphs. The first of a chapter begins with a painted letter.
func _write_all(into: Container, paragraphs: PackedStringArray, is_start := false) -> void:
	for i in paragraphs.size():
		if not is_start or i > 0:
			_write(into, paragraphs[i], Fonts.roman, 21)
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var letter := Control.new()
		letter.custom_minimum_size = Vector2(INITIAL, INITIAL)
		letter.size_flags_vertical = SIZE_SHRINK_BEGIN
		letter.draw.connect(func() -> void: Chart.new(letter).initial(Rect2(Vector2.ZERO, letter.size).grow(-1), paragraphs[0][0], DYES[_at % DYES.size()]))
		row.add_child(letter)
		into.add_child(row)
		_write(row, paragraphs[0].substr(1).strip_edges(), Fonts.roman, 21)


## Where the first blow falls, on the land as it was then.
func _add_map(into: Container) -> void:
	_space(into, 8)
	var frame := Control.new()
	frame.custom_minimum_size = MAP + Vector2(0, 20)
	into.add_child(frame)
	var chart := CountyMap.new()
	var place := Rect2(Vector2(10, 10), MAP)
	frame.draw.connect(func() -> void: Chart.new(frame).strapwork(place, DYES[4].lerp(Chart.PAPER, 0.35), false))
	chart.view = _view()
	chart.clip_contents = true
	chart.mouse_filter = MOUSE_FILTER_IGNORE
	_put(frame, chart, place)
	chart.realm = History.at_first(_realm)
	chart.selected = War.place_of(_realm.war)


func _view() -> Rect2:
	Atlas.survey()
	var box := Rect2(Atlas.middles[Atlas.castle_of(Atlas.BLACKWOLD)], Vector2.ZERO)
	var at := War.place_of(_realm.war)
	if at >= 0:
		box = box.expand(Atlas.middles[at])
	box = box.grow(AROUND)
	var shape := MAP.x / MAP.y
	var whole := Vector2(maxf(box.size.x, box.size.y * shape), maxf(box.size.y, box.size.x / shape))
	var room := CountyMap.ROOM.grow(-CountySheet.BORDER)
	return Rect2((box.get_center() - whole / 2.0).clamp(room.position, room.end - whole), whole)


# --- Pieces of the page ---

static func _write(into: Container, words: String, font: Font, size_of_font: int, ink := Chart.INK, centred := false) -> void:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size_of_font)
	label.add_theme_color_override("font_color", ink)
	if centred:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	into.add_child(label)
	label.text = words


static func _space(into: Container, high: float) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = high
	into.add_child(gap)


static func _ornament(into: Container) -> void:
	var rule := Control.new()
	rule.custom_minimum_size.y = 40
	rule.draw.connect(func() -> void: Chart.new(rule).rule(rule.size / 2.0, 200.0))
	into.add_child(rule)


static func _roman(number: int) -> String:
	const TENS := ["", "x", "xx", "xxx"]
	const UNITS := ["", "i", "ii", "iii", "iv", "v", "vi", "vii", "viii", "ix"]
	return TENS[number / 10] + UNITS[number % 10]


static func _put(into: Control, part: Control, at: Rect2) -> void:
	into.add_child(part)
	part.position = at.position
	part.size = at.size

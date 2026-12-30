class_name CardPrinter
extends Node
## Prints the wizards' playing cards: the portrait from their character sheet, their
## name and the badge of their school, and the one back that all of them share. Each is
## set up as a page, photographed once and thrown away, so the cards on the table are
## only pictures.

## Nothing is left to print.
signal finished

## In pixels.
const SHEET := Vector2i(512, 768)
const PICTURE := Rect2(38, 38, 436, 560)
const BACK := Color("6d2430")
## How many frames it takes until everything on a new page has been drawn.
const FRAMES := 4

var _page := SubViewport.new()
var _stock := Control.new()
var _country := TextureRect.new()
var _window := SubViewportContainer.new()
var _studio := Studio.new()
var _over := Control.new()
## Whose card is on the page, or null for the back.
var _who: Wizard
var _orders: Array[Dictionary] = []
var _is_busy := false
## The files that have been asked for, by the name of who they show, and those in use.
var _asked: Dictionary[String, PackedStringArray] = {}
var _files: Array[Resource] = []


func _ready() -> void:
	_page.size = SHEET
	_page.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_page)
	for part: Control in [_stock, _country, _window, _over]:
		part.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_page.add_child(part)
	_stock.size = SHEET
	_stock.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_stock.draw.connect(_draw_stock)
	_country.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_country.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_window.stretch = true
	for part: Control in [_country, _window]:
		part.position = PICTURE.position
		part.size = PICTURE.size
	_window.add_child(_studio)
	# Closer than on the sheet, since a card is small.
	_studio.frame(20.0, 1.11)
	_over.size = SHEET
	_over.draw.connect(_draw_over)


## Asks for the front of a wizard's card, or the back if `who` is null. `take` gets the
## picture once it is ready.
func order(who: Wizard, take: Callable) -> void:
	_orders.append({"who": who, "take": take})
	if not _is_busy:
		_print_all()


func is_busy() -> bool:
	return _is_busy


func _print_all() -> void:
	# Without a screen there is nothing to print on, as when the tests are run.
	if DisplayServer.get_name() == "headless":
		_orders.clear()
		return
	_is_busy = true
	while not _orders.is_empty():
		var next: Dictionary = _orders.pop_front()
		if next["who"]:
			await _fetch(next["who"])
		if not _orders.is_empty() and _orders[0]["who"]:
			_ask_for(_orders[0]["who"])
		_set_up(next["who"])
		for i in FRAMES:
			# On the county map only frames with something new in them are drawn.
			_over.queue_redraw()
			await get_tree().process_frame
		_over.queue_redraw()
		await RenderingServer.frame_post_draw
		var picture := _page.get_texture().get_image()
		picture.generate_mipmaps()
		if next["take"].is_valid():
			next["take"].call(ImageTexture.create_from_image(picture))
	_studio.clear()
	_page.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_files.clear()
	_is_busy = false
	finished.emit()


## Has someone's model and pictures read in the background. That takes longer than
## anything else here, and the game would stand still for it.
func _ask_for(who: Wizard) -> void:
	if who.title in _asked:
		return
	_asked[who.title] = Figure.files_of(who.look) + PackedStringArray([Vignette.picture_of(who)])
	for path in _asked[who.title]:
		ResourceLoader.load_threaded_request(path)


## Waits until they have been read.
func _fetch(who: Wizard) -> void:
	_ask_for(who)
	var paths := Array(_asked[who.title])
	while paths.any(func(path: String) -> bool: return ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
		await get_tree().process_frame
	_files.assign(paths.map(ResourceLoader.load_threaded_get))
	_asked.erase(who.title)


func _set_up(who: Wizard) -> void:
	_who = who
	_page.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for part: Control in [_country, _window]:
		part.visible = who != null
	if who:
		_country.texture = load(Vignette.picture_of(who))
		_studio.pose(who)
	_stock.queue_redraw()
	_over.queue_redraw()


# --- The front and the back ---

func _draw_stock() -> void:
	var sheet := Rect2(Vector2.ZERO, SHEET)
	_stock.draw_texture_rect(Trim.paper(), sheet, true, Color("fff3d8") if _who else BACK.lightened(0.12))


func _draw_over() -> void:
	var chart := Chart.new(_over)
	if _who == null:
		_draw_back(chart)
		return
	var dye: Color = Emblem.DYES[_who.class_id]
	# A band of the school's colour round the edge, and a gilt one round the picture.
	_over.draw_rect(Rect2(Vector2.ZERO, SHEET).grow(-21), dye, false, 7.0)
	_over.draw_rect(PICTURE.grow(4), Chart.GOLD, false, 8.0)
	for line: float in [0.0, 8.5]:
		_over.draw_rect(PICTURE.grow(line), Chart.INK, false, 2.0)
	var middle := PICTURE.get_center().x
	var size := 66
	while Fonts.capitals.get_string_size(_who.title, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > PICTURE.size.x - 16:
		size -= 2
	chart.write(_who.title, Vector2(middle, 667), size, Fonts.capitals, Chart.INK, 0.0, Color.TRANSPARENT)
	chart.write(Beings.CLASSES[_who.class_id]["title"], Vector2(middle, 712), 38, Fonts.italic, dye.darkened(0.25), 0.0, Color.TRANSPARENT)
	Emblem.school(chart, Vector2(74, 74), 50, _who.class_id)


## Red, with a lattice of gold lozenges, and the college's star.
func _draw_back(chart: Chart) -> void:
	var sheet := Rect2(Vector2.ZERO, SHEET)
	var field := sheet.grow(-46)
	var step := Vector2(field.size.x / 7.0, field.size.y / 11.0)
	for i in 7:
		for j in 11:
			var at := field.position + step * Vector2(i + 0.5, j + 0.5)
			var lozenge := func(share: float) -> PackedVector2Array:
				return PackedVector2Array([at - Vector2(0, step.y * share), at + Vector2(step.x * share, 0), at + Vector2(0, step.y * share), at - Vector2(step.x * share, 0)])
			chart.shape(lozenge.call(0.5), BACK.darkened(0.25), 3.0, Chart.GOLD.darkened(0.15))
			chart.shape(lozenge.call(0.17), Chart.GOLD, 0.0)
	for band: Array in [[-24.0, 7.0], [-38.0, 3.0]]:
		_over.draw_rect(sheet.grow(band[0]), Chart.GOLD, false, band[1])
	var middle := sheet.get_center()
	_over.draw_circle(middle, 118, Chart.GOLD, true, -1.0, true)
	_over.draw_circle(middle, 109, BACK.darkened(0.45), true, -1.0, true)
	_over.draw_arc(middle, 98, 0, TAU, 64, Chart.GOLD, 2.5, true)
	chart.star(middle, 88, Chart.GOLD.lightened(0.15), 8.0)

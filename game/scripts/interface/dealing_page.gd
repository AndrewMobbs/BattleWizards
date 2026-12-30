class_name DealingPage
extends Control
## Who the college begins a war with, dealt from cards: one from the pile of each school,
## and then one more that the player chooses. It comes after the book and before the map.

## The player has six, and this is who they are.
signal dealt(names: Array[String])
## Everything has been made that takes a while, and it can be opened.
signal prepared

const DEAL := "Deal the cards"
const GO := "To the college"
const STRIP := Vector2(1180, 118)
## How long the gold round the button shimmers once the player is still, in seconds.
const SHIMMER := 10.0

var deck: Deck
## The table and the printer are only there while they are needed.
var _table: CardTable
var _printer: CardPrinter
## The pictures on the cards that have been printed, by name. The back has none.
var _prints: Dictionary[String, Texture2D] = {}
var _heading := Label.new()
var _strip := PanelContainer.new()
var _name := Label.new()
var _about := Label.new()
var _numbers := HBoxContainer.new()
var _go := Trim.choice(DEAL, go_on)
var _rim: GiltRim


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	visible = false
	theme = Trim.parchment()
	Trim.capitals(_heading, 40)
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading.add_theme_color_override("font_outline_color", Color("1d120a"))
	_heading.add_theme_constant_override("outline_size", 12)
	_heading.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_heading)
	_heading.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	_heading.offset_top = 14
	_build_strip()


## The strip of parchment at the bottom, about whoever is pointed at, and the button.
func _build_strip() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(row)
	row.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	row.offset_top = -STRIP.y - 14
	row.offset_bottom = -14
	_strip.custom_minimum_size = STRIP
	_strip.add_theme_stylebox_override("panel", Trim.scrap())
	row.add_child(_strip)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 0)
	_strip.add_child(column)
	Trim.capitals(_name, 27, Chart.RED)
	_about.add_theme_font_override("font", Fonts.italic)
	_about.add_theme_font_size_override("font_size", 20)
	_numbers.add_theme_constant_override("separation", 26)
	for part: Control in [_name, _about, _numbers]:
		column.add_child(part)
	_go.custom_minimum_size = Vector2(230, 62)
	_go.size_flags_vertical = SIZE_SHRINK_CENTER
	_go.add_theme_font_override("font", Fonts.capitals)
	_go.add_theme_font_size_override("font_size", 25)
	Trim.light_up(_go, true)
	_rim = Trim.rim(_go)
	_rim.patience = SHIMMER
	row.add_child(_go)


## Shuffles the piles for a war, and begins to print the cards and set up the table. That
## takes a while, and the player can read the book meanwhile.
func prepare(from_seed: int) -> void:
	deck = Deck.new(from_seed)
	_put_away()
	_printer = CardPrinter.new()
	add_child(_printer)
	_printer.finished.connect(_check_prepared)
	_table = CardTable.new()
	_table.picked.connect(choose)
	_table.pointed_at.connect(_describe)
	_table.warmed.connect(_check_prepared)
	add_child(_table)
	move_child(_table, 0)
	_table.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_table.warm_up()
	if "" not in _prints:
		_order("")
	# The tops first, and then those under them.
	for deep in deck.piles.values().map(func(pile: Array) -> int: return pile.size()).max():
		for school: String in Deck.SCHOOLS:
			if deep < deck.piles[school].size():
				_order(deck.piles[school][deep])


func is_prepared() -> bool:
	return _table != null and _table.is_warm and not _printer.is_busy()


func _check_prepared() -> void:
	if is_prepared():
		prepared.emit()


func _order(title: String) -> void:
	if title in _prints and title:
		return
	_printer.order(Wizard.called(title) if title else null, func(picture: Texture2D) -> void:
		_prints[title] = picture
		_show_prints())


func _show_prints() -> void:
	for card in _table.cards() if _table else [] as Array[PlayingCard]:
		if "" in _prints:
			card.back = _prints[""]
		if card.title in _prints:
			card.front = _prints[card.title]


func open() -> void:
	visible = true
	_table.set_out(deck.piles)
	_show_prints()
	_show_stage()


## Whatever the button does now: it deals, and once there are six it leaves for the
## college. In between it is for the player to choose.
func go_on() -> void:
	if deck.is_done():
		visible = false
		_put_away()
		_prints.clear()
		dealt.emit(deck.hand)
	elif deck.hand.is_empty():
		deck.deal()
		_table.deal()
		_table.is_choosing = true
		_show_stage()


func _put_away() -> void:
	for part: Node in [_table, _printer]:
		if part:
			part.queue_free()
	_table = null
	_printer = null


## Takes the top card of a school's pile as the sixth.
func choose(school: String) -> void:
	if deck.choose(school) == "":
		return
	_table.take(school)
	_table.is_choosing = false
	_table.shuffle()
	_show_stage()


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	if Keys.pressed(event, Keys.DEALING) == "go_on" and not _go.disabled:
		go_on()


# --- What it says ---

func _show_stage() -> void:
	_go.text = DEAL if deck.hand.is_empty() else GO
	_go.disabled = deck.can_choose()
	_rim.visible = not _go.disabled
	Trim.light_up(_go, not _go.disabled)
	_heading.text = "The college gathers" if deck.hand.is_empty() else "Choose one more, from any school" if deck.can_choose() else "These six will answer the call"
	_describe("")


## Tells of somebody, or of what there is to do.
func _describe(title: String) -> void:
	Trim.clear(_numbers)
	if title == "":
		_name.text = ""
		if deck.hand.is_empty():
			_about.text = "There is a pile for each school of magic. The top card of every one is dealt to you."
		elif deck.can_choose():
			_about.text = "Point at a card to read about them, and click the top of a pile to take that wizard as your sixth."
		else:
			_about.text = "The others are shuffled together. If the college looks for another wizard, the next card says who is found."
		_name.visible = false
		return
	var who := Wizard.called(title)
	_name.visible = true
	_name.text = "%s, %s" % [who.title, Beings.CLASSES[who.class_id]["title"]]
	_about.text = who.story
	for what: String in Growth.ATTRIBUTES:
		var number := Label.new()
		number.text = "%s %d" % [what.capitalize(), who.made[what]]
		number.add_theme_font_size_override("font_size", 21)
		_numbers.add_child(number)
	var carried := Label.new()
	carried.text = ", ".join(who.worn.values().map(func(id: String) -> String: return Items.of(id)["name"]))
	carried.add_theme_font_override("font", Fonts.italic)
	carried.add_theme_font_size_override("font_size", 20)
	_numbers.add_child(carried)

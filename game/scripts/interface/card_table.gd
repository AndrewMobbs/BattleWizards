class_name CardTable
extends SubViewportContainer
## The table that a new war's cards are dealt on: an oak board with a leather mat, five
## piles at the back of it and six places in front. It moves the cards about, and says
## which pile is pointed at. What the cards mean is for Deck and DealingPage.

## The player has clicked on a school's pile.
signal picked(school: String)
## The player points at somebody's card, or at none.
signal pointed_at(title: String)
## It has been drawn once, so it will be there at once when it is shown.
signal warmed

const PILES_Z := -1.82
const PLACES_Z := 1.88
const APART := 2.62
const PLACES := 6
## The part of the table that is covered by the mat, and how many pixels there are to it.
const MAT := Vector2(17.0, 8.3)
const FINE := 110.0
## How far a card may lie from its place, and how much it may be turned.
const ASTRAY := 0.03
const SKEW := 0.02
## How long it takes to push two halves of the deck together, in seconds.
const SLIDES := 0.26
const LOW := PlayingCard.THICK / 2.0 + 0.004
const PALE := Color("d9b467")

## The cards in each school's pile from the top, and those that have been dealt.
var piles: Dictionary[String, Array] = {}
var hand: Array[PlayingCard] = []
## The deck that the others are shuffled into.
var deck: Array[PlayingCard] = []
## Whether a pile can be picked.
var is_choosing := false:
	set(value):
		is_choosing = value
		_point(null)

## Whether that has been done.
var is_warm := false

var _room := SubViewport.new()
var _camera := Camera3D.new()
var _mat := MeshInstance3D.new()
var _pointed: PlayingCard


func _ready() -> void:
	stretch = true
	_room.own_world_3d = true
	_room.msaa_3d = Viewport.MSAA_4X
	_room.positional_shadow_atlas_size = 4096
	add_child(_room)
	_camera.fov = 18.9
	# As close to the table as it can be, or cards that lie on each other would flicker.
	_camera.near = 15.0
	_camera.far = 60.0
	_room.add_child(_camera)
	_camera.look_at_from_position(Vector3(0, 28.0, 8.6), Vector3(0, 0, 0.42))
	_light()
	var board := MeshInstance3D.new()
	board.mesh = PlaneMesh.new()
	board.mesh.size = Vector2(60, 40)
	board.position.y = -0.05
	var oak := ShaderMaterial.new()
	oak.shader = preload("res://shaders/table_top.gdshader")
	board.material_override = oak
	_room.add_child(board)
	_lay_mat()
	mouse_exited.connect(_point.bind(null))


func _light() -> void:
	var surroundings := WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.background_mode = Environment.BG_COLOR
	surroundings.environment.background_color = Color("120b07")
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.environment.ambient_light_color = Color("b9b4c4")
	surroundings.environment.ambient_light_energy = 0.5
	surroundings.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	surroundings.environment.tonemap_white = 2.0
	_room.add_child(surroundings)
	# A lamp hangs over the player's left shoulder, where it doesn't shine back from
	# cards that lie flat, but does when they bend.
	var lamp := SpotLight3D.new()
	lamp.light_color = Color("ffdfae")
	lamp.light_energy = 9.0
	lamp.spot_range = 40.0
	lamp.spot_angle = 48.0
	lamp.spot_attenuation = 0.7
	lamp.spot_angle_attenuation = 1.3
	lamp.light_size = 0.25
	lamp.shadow_enabled = true
	lamp.shadow_bias = 0.03
	lamp.shadow_normal_bias = 0.6
	lamp.shadow_blur = 1.6
	_room.add_child(lamp)
	lamp.look_at_from_position(Vector3(-8.0, 16.0, 7.0), Vector3(0.8, 0, -0.3))


# --- The mat ---

## It is drawn once, as a flat picture.
func _lay_mat() -> void:
	var sheet := SubViewport.new()
	sheet.size = Vector2i(MAT * FINE)
	sheet.transparent_bg = true
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	# Not beside the room, or the container would show it over the table.
	_mat.add_child(sheet)
	var drawing := Control.new()
	drawing.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	drawing.size = MAT * FINE
	drawing.draw.connect(_draw_mat.bind(drawing))
	sheet.add_child(drawing)
	_mat.mesh = PlaneMesh.new()
	_mat.mesh.size = MAT
	var leather := StandardMaterial3D.new()
	leather.albedo_texture = sheet.get_texture()
	leather.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	leather.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	leather.roughness = 0.62
	_mat.material_override = leather
	_room.add_child(_mat)


func _draw_mat(on: Control) -> void:
	var chart := Chart.new(on)
	var plate := Trim.panel()
	plate.fill = Color("41503a")
	plate.corner = 46.0
	plate.rim_width = 10.0
	plate.inlay = 24.0
	plate.shadow = 0.0
	plate.worn = 0.75
	on.draw_style_box(plate, Rect2(Vector2.ZERO, on.size))
	for i in Deck.SCHOOLS.size():
		var school: String = Deck.SCHOOLS[i]
		var middle := _on_mat(pile_place(i))
		_tool(on, middle)
		Emblem.school(chart, middle, 62, school)
	for i in PLACES:
		var middle := _on_mat(hand_place(i))
		_tool(on, middle)
		chart.write(["i", "ii", "iii", "iv", "v", "vi"][i], middle + Vector2(0, 26), 84, Fonts.capitals, Color(PALE, 0.55), 0.0, Color.TRANSPARENT)


## A place for a card, pressed into the leather and gilt.
func _tool(on: Control, middle: Vector2) -> void:
	var size_of_place := (PlayingCard.SIZE + Vector2(0.2, 0.2)) * FINE
	var place := StyleBoxFlat.new()
	place.bg_color = Color(0, 0, 0, 0.2)
	place.border_color = Color(PALE, 0.7)
	place.set_border_width_all(4)
	place.set_corner_radius_all(22)
	on.draw_style_box(place, Rect2(middle - size_of_place / 2.0, size_of_place))


func _on_mat(at: Vector3) -> Vector2:
	return (Vector2(at.x, at.z) / MAT + Vector2(0.5, 0.5)) * MAT * FINE


static func pile_place(i: int) -> Vector3:
	return Vector3((i - (Deck.SCHOOLS.size() - 1) / 2.0) * APART, 0, PILES_Z)


static func hand_place(i: int) -> Vector3:
	return Vector3((i - (PLACES - 1) / 2.0) * APART, 0, PLACES_Z)


## Draws the table with a card on it while nobody can see it. The first time takes a
## moment, and the screen would be black for that long.
func warm_up() -> void:
	# Without a screen there is nothing to draw, as when the tests are run.
	if DisplayServer.get_name() != "headless":
		_room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var card := PlayingCard.new()
		_room.add_child(card)
		card.lay(Vector3(0, 1, 0))
		card.fly(Vector3(2, LOW, 1), 0.3, PI, 0.4)
		await card.landed
		card.queue_free()
		_room.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	is_warm = true
	warmed.emit()


# --- Moving the cards ---

## Brings in the piles, given the names in each from the top. The cards fall onto the
## table one after another.
func set_out(names: Dictionary[String, Array]) -> void:
	for i in Deck.SCHOOLS.size():
		var school: String = Deck.SCHOOLS[i]
		piles[school] = []
		var count: int = names[school].size()
		for j in count:
			var card := PlayingCard.new()
			card.title = names[school][j]
			_room.add_child(card)
			piles[school].append(card)
			var from_below := count - 1 - j
			card.lay(pile_place(i) * 0.6 + Vector3(-3.0, 2.5, -11.0), randf_range(-0.6, 0.6))
			card.fly(_near(pile_place(i), from_below), _askew(), 0.0, 0.62, 1.6, 0.55, 0.1 + from_below * 0.11 + i * 0.05)


func cards() -> Array[PlayingCard]:
	var all: Array[PlayingCard] = hand + deck
	for school in piles:
		all.append_array(piles[school])
	return all


## Deals the top card of each pile to the next places, all together.
func deal() -> void:
	for school: String in Deck.SCHOOLS:
		_to_hand(school, hand.size() * 0.05)


## Deals one more from a pile.
func take(school: String) -> void:
	_to_hand(school, 0.0)


func _to_hand(school: String, wait: float) -> void:
	var card: PlayingCard = piles[school].pop_front()
	card.is_raised = false
	card.fly(_near(hand_place(hand.size()), 0), _askew(), 0.0, 0.72, 2.0, 0.75, wait)
	hand.append(card)


## Turns the piles over, brings them together and shuffles them into the deck.
func shuffle() -> void:
	var middle := pile_place(2)
	for i in Deck.SCHOOLS.size():
		for card: PlayingCard in piles[Deck.SCHOOLS[i]]:
			card.is_raised = false
			card.fly(_near(middle, deck.size()), _askew(), PI, 0.55, 1.7, 0.35, deck.size() * 0.045)
			deck.append(card)
	piles.clear()
	var steps := create_tween()
	steps.tween_interval(deck.size() * 0.045 + 0.65)
	for time in 2:
		_riffle(steps, middle)


## Two halves side by side, their inner edges bent up and let go one by one, and then
## pushed together with a last arch. At every moment each card is above those that it is
## to lie on, or they would cut through each other.
func _riffle(steps: Tween, middle: Vector3) -> void:
	var half := deck.size() / 2
	var set_half := func(value: float) -> void:
		for card in deck:
			card.curl = value
	steps.tween_callback(func() -> void:
		for i in deck.size():
			# The upper half is lifted off the lower one, and they don't touch.
			var is_upper := i >= half
			var beside := (PlayingCard.SIZE.x / 2.0 + ASTRAY) * (1.0 if is_upper else -1.0)
			deck[i].fly(_near(middle + Vector3(beside, 0, 0), i - half if is_upper else i), 0.0, PI, 0.22, 0.5 if is_upper else 0.0, 0.0))
	steps.tween_interval(0.27)
	steps.tween_callback(func() -> void:
		for i in deck.size():
			deck[i].hold_towards(Vector3.RIGHT if i < half else Vector3.LEFT, -0.35))
	steps.tween_method(set_half, 0.0, 0.5, 0.2)
	steps.tween_callback(func() -> void:
		var mixed: Array[PlayingCard] = []
		for i in half:
			mixed.append_array([deck[i], deck[i + half]])
		mixed.append_array(deck.slice(half * 2))
		deck = mixed
		for i in deck.size():
			var fall := deck[i].create_tween()
			fall.tween_interval(i * 0.03 + 0.001)
			fall.tween_property(deck[i], "curl", 0.0, 0.07)
			# All the while there are more cards under those that are still held.
			deck[i].fly(Vector3(deck[i].position.x, _near(middle, i).y, deck[i].position.z), 0.0, PI, deck.size() * 0.03 + 0.08, 0.0, 0.0))
	steps.tween_interval(deck.size() * 0.03 + 0.16)
	steps.tween_callback(func() -> void:
		for i in deck.size():
			deck[i].fly(_near(middle, i), _askew(), PI, SLIDES, 0.0, 0.0)
			var spring := deck[i].create_tween()
			spring.tween_interval(SLIDES + 0.02)
			# They have to be held alike to bend alike.
			spring.tween_callback(deck[i].hold_towards.bind(Vector3.RIGHT, 0.0))
			spring.tween_property(deck[i], "arch", -0.3, 0.13).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
			spring.tween_property(deck[i], "arch", 0.0, 0.12).set_delay(0.03 + i * 0.006))
	steps.tween_interval(SLIDES + 0.5)


## Somewhere near a place, on top of so many others.
func _near(at: Vector3, on_top_of: int) -> Vector3:
	return at + Vector3(randf_range(-ASTRAY, ASTRAY), LOW + on_top_of * PlayingCard.THICK, randf_range(-ASTRAY, ASTRAY))


func _askew() -> float:
	return randf_range(-SKEW, SKEW)


# --- Pointing ---

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_point(_card_at(event.position))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and is_choosing:
		var card := _card_at(event.position)
		for school in piles:
			if card and card in piles[school]:
				picked.emit(school)
				return


## The card there with its face to the player, or null.
func _card_at(place: Vector2) -> PlayingCard:
	# The room can have more pixels than the page, on a large screen.
	var pixel := place * Vector2(_room.size) / size
	var from := _camera.project_ray_origin(pixel)
	var way := _camera.project_ray_normal(pixel)
	var on_table := from - way * from.y / way.y
	for school in piles:
		if not piles[school].is_empty() and piles[school][0].covers(on_table):
			return piles[school][0]
	for card in hand:
		if card.covers(on_table):
			return card
	return null


## Raises the card that is pointed at, if it could be picked.
func _point(card: PlayingCard) -> void:
	if card and card.is_moving():
		card = null
	for school in piles:
		for each: PlayingCard in piles[school]:
			each.is_raised = is_choosing and each == card
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if is_choosing and card and card not in hand else CURSOR_ARROW
	if card != _pointed:
		_pointed = card
		pointed_at.emit(card.title if card else "")

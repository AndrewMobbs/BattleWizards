class_name GiltRim
extends ColorRect
## A shimmering gold rim round a button. While it shimmers the whole screen has to
## be drawn again in every frame, so where nothing else moves it can be told to rest
## once the player has been still for a while.

## Seconds from one glint to the next.
const BETWEEN := 3.5

## How long the player has to be still before it rests, in seconds. Never, unless
## this is set.
var patience := INF
var _gilt := ShaderMaterial.new()
## How many seconds it has shimmered, which is what the shader goes by.
var _shimmered := 0.0
var _still_for := 0.0


func _init() -> void:
	_gilt.shader = preload("res://shaders/gilt_rim.gdshader")
	_gilt.set_shader_parameter("between", BETWEEN)
	material = _gilt
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(func() -> void: _gilt.set_shader_parameter("size", size))
	visibility_changed.connect(_wake)


func _ready() -> void:
	_wake()


func _input(_event: InputEvent) -> void:
	_wake()


func _wake() -> void:
	_still_for = 0.0
	set_process(is_visible_in_tree())
	set_process_input(is_visible_in_tree())


func _process(delta: float) -> void:
	var glints := floorf(_shimmered / BETWEEN)
	_still_for += delta
	_shimmered += delta
	_gilt.set_shader_parameter("moment", _shimmered)
	# Between two glints, so that none is left standing on the rim.
	if _still_for >= patience and floorf(_shimmered / BETWEEN) > glints:
		set_process(false)

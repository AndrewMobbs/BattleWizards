class_name Nightfall
extends Control
## A faint shade of night that crosses the county map from east to west when a
## week ends.

## How dark the middle of it is.
const SHADE := Color(CountyMap.NIGHT, 0.42)
## How wide it is, as a share of the map.
const WIDTH := 1.1

var _shade := TextureRect.new()
var _crossing: Tween


func _init() -> void:
	clip_contents = true
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	var fade := Gradient.new()
	fade.offsets = [0.0, 0.5, 1.0]
	fade.colors = [Color(SHADE, 0.0), SHADE, Color(SHADE, 0.0)]
	fade.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	var across := GradientTexture2D.new()
	across.gradient = fade
	across.height = 1
	_shade.texture = across
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_shade)


func cross(seconds: float) -> void:
	stop()
	visible = true
	_crossing = create_tween()
	_crossing.tween_method(_move, 0.0, 1.0, seconds)
	_crossing.tween_callback(hide)


func stop() -> void:
	if _crossing:
		_crossing.kill()
	visible = false


func _move(part: float) -> void:
	_shade.size = Vector2(size.x * WIDTH, size.y)
	_shade.position.x = lerpf(size.x, -_shade.size.x, part)

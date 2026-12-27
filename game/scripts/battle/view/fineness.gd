class_name Fineness
extends Node
## Keeps the picture smooth on large screens. When the graphics card can't draw
## the battlefield in time for each refresh of the screen, it's drawn a little
## smaller and sharpened back up to size. Words and buttons always stay at full
## size.

const STEPS: Array[float] = [1.0, 0.85, 0.77, 0.67]
## Frames to average over, and how many such spells in a row it takes to change.
const FRAMES := 45
const BEFORE_COARSER := 2
const BEFORE_FINER := 6
## The most of the time between refreshes that drawing may take, and what it has
## to stay under to go back up a step. The gap keeps it from going to and fro.
const MOST := 0.80
const ROOM := 0.72
## How fast the time to draw grows with the size. It would be 2 if all of it were
## spent on dots. Measured on the reference machine, between 67 and 77%.
const COST := 1.4

## Which step it's at. Kept for the next battle.
static var step := 0

## Milliseconds between refreshes.
var _between := 1000.0 / 60.0
var _total := 0.0
var _frames := 0
var _late := 0
var _early := 0
var _finest := 0


func _ready() -> void:
	var refresh := DisplayServer.screen_get_refresh_rate(get_window().current_screen)
	if refresh > 0.0:
		# Nobody needs more than 60 a second at the price of a coarser picture.
		_between = 1000.0 / minf(refresh, 60.0)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_apply()


func _exit_tree() -> void:
	get_viewport().scaling_3d_scale = 1.0


func _process(_delta: float) -> void:
	_total += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	_frames += 1
	if _frames < FRAMES:
		return
	consider(_total / _frames)
	_total = 0.0
	_frames = 0


## Goes a step coarser or finer if the card has been late, or has had room to
## spare, for long enough. `took` is in milliseconds.
func consider(took: float) -> void:
	_late = _late + 1 if took > _between * MOST else 0
	var finer := took * pow(STEPS[step - 1] / STEPS[step], COST) if step > _finest else INF
	_early = _early + 1 if finer < _between * ROOM else 0
	if _late >= BEFORE_COARSER and step < STEPS.size() - 1:
		step += 1
		# What was too fine once in this battle isn't tried again.
		_finest = step
		_apply()
	elif _early >= BEFORE_FINER:
		step -= 1
		_apply()


func _apply() -> void:
	_late = 0
	_early = 0
	var view := get_viewport()
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if step == 0 else Viewport.SCALING_3D_MODE_FSR
	view.scaling_3d_scale = STEPS[step]

class_name Hourglass
extends Control
## An hourglass in ink, for while the player waits. Its sand runs down, and then it is
## turned over and begins again. It doesn't know how long the wait will be.

## Seconds for the sand, and for turning it over.
const RUNS := 2.6
const TURNS := 0.55
const SAND := Color("a8662c")
const GLASS := Color(1.0, 0.98, 0.9, 0.45)
## Half its height and half its width as parts of the room it has, and half the neck.
const HIGH := 0.46
const WIDE := 0.26
const NECK := 0.018
const STEPS := 14

var _since := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visibility_changed.connect(func() -> void: _since = 0.0)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		# After a stutter it goes on from where it was.
		_since = fmod(_since + minf(delta, 0.05), RUNS + TURNS)
		queue_redraw()


func _draw() -> void:
	var chart := Chart.new(self)
	var run := minf(_since / RUNS, 1.0)
	var over := smoothstep(0.0, 1.0, maxf(_since - RUNS, 0.0) / TURNS)
	draw_set_transform(size / 2.0, PI * over)
	var glass := PackedVector2Array()
	for i in range(-STEPS, STEPS + 1):
		glass.append(_wall(float(i) / STEPS))
	for i in range(STEPS, -STEPS - 1, -1):
		glass.append(_wall(float(i) / STEPS) * Vector2(-1, 1))
	chart.shape(glass, GLASS, 0.0)
	# What is left above sinks, and what has fallen makes a heap. That slides to the neck
	# as the glass is turned.
	_fill(chart, -0.82 * sqrt(1.0 - run), 0.0, 0.0)
	_fill(chart, 1.0 - 0.72 * sqrt(run) - 0.28 * over, 1.0 - 0.18 * over, 0.08 * (2.0 - run) * (1.0 - over))
	if run < 1.0:
		draw_line(Vector2.ZERO, _wall(1.0 - 0.72 * sqrt(run)) * Vector2(0, 1), SAND, 2.0)
	chart.stroke(Chart.closed(glass), 2.0)
	for side: float in [-1.0, 1.0]:
		var middle := side * size.y * (HIGH + 0.02)
		var half := Vector2(size.y * (WIDE + 0.06), size.y * 0.03)
		chart.shape(PackedVector2Array([Vector2(-half.x, middle - half.y), Vector2(half.x, middle - half.y), Vector2(half.x, middle + half.y), Vector2(-half.x, middle + half.y)]), Chart.GOLD, 2.0)
		for edge: float in [-1.0, 1.0]:
			if side > 0.0:
				var post := edge * size.y * (WIDE + 0.03)
				draw_line(Vector2(post, -middle + half.y), Vector2(post, middle - half.y), Chart.INK, 3.0, true)


## The glass on the right at some height, from -1 at the top through the neck to 1.
func _wall(at: float) -> Vector2:
	return Vector2(lerpf(NECK, WIDE, pow(sin(minf(absf(at) * 1.25, 1.0) * PI / 2.0), 1.6)), at * HIGH) * size.y


## Sand between two heights, `heaped` higher in the middle.
func _fill(chart: Chart, from: float, to: float, heaped: float) -> void:
	if to - from < 0.02:
		return
	var sand := PackedVector2Array([Vector2(0, (from - heaped) * HIGH * size.y)])
	for i in STEPS + 1:
		sand.append(_wall(lerpf(from, to, float(i) / STEPS)))
	for i in range(STEPS, -1, -1):
		sand.append(_wall(lerpf(from, to, float(i) / STEPS)) * Vector2(-1, 1))
	chart.shape(sand, SAND, 0.0)

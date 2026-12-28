class_name Flock
extends Node3D
## Crows mobbing somebody's head. They fly in from the caster, stay with their
## target wherever it goes, and scatter into the sky when they are done.

const COUNT := 11
## Seconds for the first crow to arrive, and between one crow and the next.
const ARRIVAL := 0.8
const STAGGER := 0.07
const LEAVING := 1.8

var target: Node3D
var from := Vector3.ZERO
var _crows: Array[Crow.Mobber] = []
var _age := 0.0
## Seconds since they gave up, or less than 0 while they are still at it.
var _gone := -1.0


func _init(caster_eye: Vector3, at: Node3D) -> void:
	from = caster_eye
	target = at
	for i in COUNT:
		var crow := Crow.Mobber.new(i)
		_crows.append(crow)
		add_child(crow.view)


func _ready() -> void:
	_process(0.0)


func scatter() -> void:
	if _gone < 0.0:
		_gone = 0.0


func _process(delta: float) -> void:
	_age += delta
	if _gone < 0.0:
		global_position = target.global_position
	else:
		_gone += delta
		if _gone > LEAVING:
			queue_free()
			return
	var start := from - global_position
	for i in _crows.size():
		var crow := _crows[i]
		var arrived := smoothstep(0.0, 1.0, (_age - i * STAGGER) / ARRIVAL)
		var at := start.lerp(crow.place(_age), arrived) + Vector3.UP * sin(arrived * PI) * 1.2
		if _gone >= 0.0:
			at += crow.way_out * _gone * (2.0 + 4.0 * _gone)
		crow.fly_to(at)

class_name Pacer
extends RefCounted
## Spreads long work over several frames, so that the picture never stops.
##
##     var pacer := Pacer.new(get_tree())
##     for each in many:
##         if pacer.is_due():
##             await pacer.rest()

## Longest time to go on for before letting a frame be drawn.
const SLICE_USEC := 3000

var _tree: SceneTree
var _slice: int
var _began := Time.get_ticks_usec()


func _init(tree: SceneTree, slice := SLICE_USEC) -> void:
	_tree = tree
	_slice = slice


func is_due() -> bool:
	return Time.get_ticks_usec() - _began > _slice


func rest() -> void:
	await _tree.process_frame
	_began = Time.get_ticks_usec()

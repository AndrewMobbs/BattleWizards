class_name AnimatedModel
extends Node3D
## The base of everyone and everything that moves: people, creatures and horses.
## It loads the model, plays its animations, and answers what a battle asks of
## it, so that nothing else needs to know which sort of model it has.

## Seconds to fade when somebody goes out of sight.
const FADE_TIME := 0.25

## Seconds to go from one animation to the next.
var blend := 0.15
var body: MeshInstance3D
## The ground that it covers once it has fallen, as x and z from where it stood.
## People fall on their backs.
var lying := Rect2(-0.7, -0.6, 1.3, 1.8)
var _model: Node3D
var _player: AnimationPlayer
var _resting := "idle"
var _aside: Tween
var _fading: Tween
var _faded := 0.0

static var _painted := {}
static var _ghost: StandardMaterial3D
static var _mist: StandardMaterial3D


## Puts a model in place. They all face +z, and the game treats -z as forward.
func _load_model(path: String, bigger := 1.0) -> Node3D:
	var model: Node3D = load(path).instantiate()
	model.scale = Vector3.ONE * bigger
	model.rotation.y = PI
	add_child(model)
	_model = model
	body = model.find_children("*", "MeshInstance3D", true, false)[0]
	_player = model.find_children("*", "AnimationPlayer", true, false)[0]
	return model


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_TREE:
		_freeze_if_hidden()


## Nobody sees a hidden figure breathe, so it stands still until it is shown.
## A fall or a spell that it has begun is still finished.
func _freeze_if_hidden() -> void:
	if _player:
		_player.active = not is_inside_tree() or is_visible_in_tree() or _player.current_animation != _resting


## Nobody sees them breathe off the screen either, where there can be a dozen.
func _rest_when_out_of_view() -> void:
	var view := VisibleOnScreenNotifier3D.new()
	view.aabb = AABB(Vector3(-1.5, -0.5, -1.5), Vector3(3, 3.5, 3))
	add_child(view)
	view.screen_exited.connect(func() -> void: _player.active = false)
	view.screen_entered.connect(_freeze_if_hidden)


## Goes back to the resting animation after each action, except a fall.
func _rest_after_actions() -> void:
	_player.animation_finished.connect(func(action: String) -> void:
		if action != "fall":
			rest(_resting))


## The painted material of a model, such as "beasts/troll", made the first time
## that it is needed. Those with the shader "figure_dyed" have a third texture.
static func _paint(model: String, shader := "figure_painted") -> ShaderMaterial:
	if model not in _painted:
		var material := ShaderMaterial.new()
		material.shader = load("res://shaders/%s.gdshader" % shader)
		material.set_shader_parameter("colour_map", load("res://models/%s_colour.webp" % model))
		material.set_shader_parameter("surface_map", load("res://models/%s_surface.webp" % model))
		if shader == "figure_dyed":
			material.set_shader_parameter("dyes_map", load("res://models/%s_dyes.webp" % model))
		_painted[model] = material
	return _painted[model]


## Loops an animation until told otherwise, such as idle, walk or run.
func rest(action: String) -> void:
	_resting = action
	if _player.current_animation != action:
		_player.play(action, blend)
	_freeze_if_hidden()


## Plays an action once, then goes back to the resting animation.
func act(action: String) -> void:
	_player.play(action, blend)
	_freeze_if_hidden()


## Leans it to match the ground that it has fallen on, in the time that the fall
## takes.
func settle_on(lean: Transform3D) -> void:
	if _aside:
		_aside.kill()
	var to := lean * Transform3D(Basis(Vector3.UP, PI).scaled(_model.scale), Vector3.ZERO)
	if not _model.transform.is_equal_approx(to):
		create_tween().tween_property(_model, "transform", to, 0.5).set_ease(Tween.EASE_IN)


## Jerks aside from a blow, and comes back.
func dodge() -> void:
	if _aside:
		_aside.kill()
	_aside = create_tween().set_trans(Tween.TRANS_QUAD)
	_aside.tween_property(_model, "position", Vector3(0.28, 0, 0.12), 0.09).set_ease(Tween.EASE_OUT)
	_aside.tween_property(_model, "position", Vector3.ZERO, 0.3).set_ease(Tween.EASE_IN_OUT)


func can(action: String) -> bool:
	return _player.has_animation(action)


## A pale shape that shows through walls and roofs.
static func ghost() -> StandardMaterial3D:
	if _ghost == null:
		_ghost = StandardMaterial3D.new()
		_ghost.albedo_color = Color(0.7, 0.85, 1.0, 0.45)
		_ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ghost.no_depth_test = true
	return _ghost


## A pale shape that what is behind it shows through. Unlike those seen by the
## birds, it is hidden by whatever stands in front. There is only one, since the
## graphics card takes most of a second to get ready for it.
static func mist() -> StandardMaterial3D:
	if _mist == null:
		_mist = StandardMaterial3D.new()
		# Bluer than the other, because daylight falls on this one and brings out its folds.
		_mist.albedo_color = Color(0.5, 0.68, 1.0, 0.6)
		_mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		# Or the far side of a sleeve would show through the near one.
		_mist.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
		_mist.emission_enabled = true
		_mist.emission = Color(0.07, 0.085, 0.1)
	return _mist


## Turns the whole of it into that, for good.
func turn_to_mist() -> void:
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		part.material_override = mist()


## Draws that shape over the figure, or stops.
func show_through(on: bool) -> void:
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		part.material_overlay = ghost() if on else null


## Fades it to a grey, half see-through shape, or brings it back.
func fade(on: bool) -> void:
	if _fading:
		_fading.kill()
	var to := float(on)
	if is_visible_in_tree():
		_fading = create_tween()
		_fading.tween_method(_set_faded, _faded, to, FADE_TIME)
	else:
		_set_faded(to)


func _set_faded(share: float) -> void:
	_faded = share
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		part.set_instance_shader_parameter("faded", share)


# --- What each sort of model does in its own way ---

## Loops the movement for going somewhere, on firm ground or through
## water or swamp, which take `drag` times as long.
func travel(drag: float) -> void:
	rest("walk" if drag > 1.0 else "run")


## Begins an attack or a spell, and returns the seconds until it takes effect.
## `action` is strike, shoot or cast.
func attack(action: String) -> float:
	act(action)
	return 0.45


## Whether it has anything to turn a blow aside with. If not, it can only dodge.
func can_parry() -> bool:
	return false


## Turns a blow aside.
func parry() -> void:
	pass


## Where blows meet what it guards itself with, once it is raised.
func guard_at() -> Vector3:
	return global_position + Vector3.UP * 1.2


func strikes_with_steel() -> bool:
	return false


func guards_with_steel() -> bool:
	return false


## Where a spell leaves it from when it is aimed at a point.
## A creature's come out of its mouth.
func palm(_towards: Vector3, eye: Vector3) -> Vector3:
	return eye


## Metres that it sinks into a swamp.
func depth_in_mire() -> float:
	return 0.24

class_name Wisp
extends AnimatedModel
## A will-o'-the-wisp: a small child of pale gold flame that hangs over the mud and
## beckons. It lights the ground beneath it. The model comes from art/human/build_wisp.py.
## BogLight is what puts one in a battle.

const MODEL := "res://models/human/wisp_8k.glb"
## Its size as a share of the model's. A child of six is as short and as round as this,
## but the model has the bones of a grown person.
const SIZE := Vector3(0.62, 0.53, 0.62)
## Metres between the ground and its toes.
const CLEARANCE := 0.16
const LIGHT := 1.7
## Seconds that it takes to kindle, and to go out.
const KINDLES := 0.8
const GOES_OUT := 0.7

var _halo: MeshInstance3D
var _lamp: OmniLight3D
var _motes: GPUParticles3D
var _gone := 0.0


func _init() -> void:
	blend = 0.3
	var model := _load_model(MODEL)
	model.scale = SIZE
	model.position.y = CLEARANCE
	body.material_override = Matter.shaded("wisp")
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_halo()
	_add_motes()
	_add_lamp()
	_rest_after_actions()
	rest("idle")


func _ready() -> void:
	# Two of them side by side shouldn't move as one.
	_player.seek(randf() * _player.current_animation_length, true)


func _add_halo() -> void:
	_halo = MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.center_offset = Vector3(0, 0.5, 0)
	_halo.mesh = sheet
	_halo.scale = Vector3(1.7, 1.75, 1.0)
	_halo.position.y = CLEARANCE * 0.5
	_halo.material_override = Matter.shaded("wisp_halo")
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# It turns to the camera, so it reaches further than its shape says.
	_halo.extra_cull_margin = 1.0
	# Drawn first, or it would lie over the child.
	_halo.sorting_offset = -1.0
	add_child(_halo)


## A few sparks that drift up from its hem.
func _add_motes() -> void:
	var speck := SphereMesh.new()
	speck.radius = 0.009
	speck.height = 0.018
	speck.radial_segments = 6
	speck.rings = 3
	var moves := Particles.in_box(Vector3(0.24, 0.25, 0.24))
	moves.merge(Particles.speeds(0.10, 0.35))
	moves.merge({"gravity": Vector3(0, 0.12, 0), "spread": 25.0, "turbulence_enabled": true, "turbulence_noise_strength": 0.5})
	var sizes: Array[Vector2] = [Vector2(0, 0), Vector2(0.2, 1), Vector2(1, 0)]
	_motes = Particles.of(speck, Matter.of("mote"), 12, 2.4, moves, sizes)
	_motes.position.y = CLEARANCE + 0.4
	Particles.already_going(_motes)
	add_child(_motes)


func _add_lamp() -> void:
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.76, 0.40)
	_lamp.light_energy = LIGHT
	_lamp.omni_range = 5.0
	_lamp.position.y = 0.75
	add_child(_lamp)


## The light wavers with the flame.
func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_lamp.light_energy = LIGHT * (1.0 - _gone) * (1.0 + 0.10 * sin(now * 5.3) + 0.07 * sin(now * 11.7 + 1.0))


## Holds out a hand and draws it in, to whoever it is facing.
func beckon() -> void:
	act("beckon")


## Flares up out of nothing.
func kindle() -> void:
	_burn(1.0, 0.0, KINDLES)


## Is drawn up into a thread and gone. Returns the seconds that it takes.
func go_out() -> float:
	_motes.emitting = false
	_burn(0.0, 1.0, GOES_OUT)
	return GOES_OUT


func _burn(from: float, to: float, seconds: float) -> void:
	_set_gone(from)
	create_tween().tween_method(_set_gone, from, to, seconds)


func _set_gone(share: float) -> void:
	_gone = share
	body.set_instance_shader_parameter("gone", share)
	_halo.set_instance_shader_parameter("gone", share)

class_name Figure
extends AnimatedModel
## An animated person. All figures share one skeleton and set of animations, and
## one material tinted for each figure. The models come from art/human.

const DETAILS := ["1k", "3k", "8k", "20k", "50k"]
## Seconds from the start of each action to the moment it takes effect.
const IMPACT := {"cast": 0.47, "strike": 0.40, "shoot": 0.66, "fire": 0.68}

## The squad are individuals, each with their own model, height and weapon.
## Their models are built only at SQUAD_DETAIL.
const SQUAD_DETAIL := "20k"
const MODEL := "res://models/human/%s_%s.glb"
## Those a stranger would take for a man or a woman say so.
const LOOKS := {
	"mercenary": {"weapon": "longsword", "height": 1.03, "seems": "male"},
	"lady": {"weapon": "", "height": 0.98, "seems": "female"},
	"herdsman": {"weapon": "shillelagh", "height": 1.06, "seems": "male"},
	"fishwife": {"weapon": "boathook", "height": 0.95, "seems": "female"},
	"fisherman": {"weapon": "boathook", "height": 1.04, "seems": "male"},
	"selkie": {"weapon": "eel_spear", "height": 0.97, "seems": "female"},
	"falconer": {"weapon": "rapier", "height": 0.94},
	# The price of what the scholar learned: nothing they stand in front of goes dark.
	"scholar": {"weapon": "dagger", "height": 1.02, "shadow": false},
	"hillwoman": {"weapon": "rowan", "height": 0.99, "seems": "female"},
	"seeress": {"weapon": "seeing_staff", "height": 1.03, "seems": "female"},
	"huntress": {"weapon": "stiletto", "height": 0.95, "seems": "female"},
	"burner": {"weapon": "charcoal_rake", "height": 1.0, "seems": "male"},
	"forester": {"weapon": "billhook", "height": 1.0, "seems": "male"},
	"novice": {"weapon": "penknife", "height": 0.96, "seems": "female", "shadow": false},
	"masker": {"weapon": "mirror", "height": 0.99, "seems": "female", "shadow": false},
	"witchfinder": {"weapon": "pricker", "height": 1.05, "seems": "male"},
	"gunner": {"weapon": "arquebus", "height": 1.0, "seems": "male"},
	"zealot": {"weapon": "war_hammer", "height": 1.02, "seems": "male"},
	# The Foe's wizards: those of its school, and the five it has chosen.
	"acolyte": {"weapon": "", "height": 0.98},
	"sworn": {"weapon": "longsword", "height": 1.06},
	"adept": {"weapon": "staff", "height": 1.03, "seems": "male"},
	"pyre_lady": {"weapon": "rapier", "height": 1.02, "seems": "female"},
	"dean": {"weapon": "dagger", "height": 1.01, "seems": "male", "shadow": false},
	"gardener": {"weapon": "shillelagh", "height": 1.08, "seems": "male"},
	"wrecker": {"weapon": "boathook", "height": 0.98, "seems": "female"},
	"astrologer": {"weapon": "seeing_staff", "height": 1.10, "seems": "male"},
	# Creatures of the old stories that are shaped like people.
	"draugr": {"weapon": "barrow_sword", "height": 1.14, "seems": "male"},
	"cailleach": {"weapon": "frost_staff", "height": 1.80, "seems": "female"},
	"washer": {"weapon": "", "height": 0.88, "seems": "female"},
	"huldra": {"weapon": "", "height": 1.0, "seems": "female"},
	# Smoke in the shape of a person, for the spirits that wizards raise.
	"spirit": {"weapon": "", "height": 1.12, "shadow": false, "smoke": true},
}

const LOOK_SHAPE := {"weapon": TYPE_STRING, "height": TYPE_FLOAT, "seems?": TYPE_STRING, "shadow?": TYPE_BOOL, "smoke?": TYPE_BOOL}

## Bandits share one model, told apart by dye, weapon and gear.
const BANDIT_DYES: Array[Color] = [
	Color("5a4636"), Color("5b5a48"), Color("6b4038"), Color("454c55"), Color("6e6248"), Color("4c4238"), Color("5d5142"),
]
const BANDIT_WEAPONS := ["sword", "axe", "bill"]
const BANDIT_GEAR := [["buckler"], ["kettle_hat"], [], ["kettle_hat", "pack"], ["pack"]]

## Triangle count used for new figures. Godot thins them with distance, so on
## the reference machine 20k costs almost the same as 8k at normal zoom.
static var detail := "20k"
static var _material: ShaderMaterial

## Where the end of the barrel is on an arquebus.
const MUZZLE := Vector3(0, 0.67, -0.026)

var has_gun := false
var _has_book := false
var _levelled: Node3D
var _weapon: Node3D
var _weapon_name := ""
## What they turn blows aside with, before any weapon.
var _shield: Node3D
var _skeleton: Skeleton3D


## The files that someone in LOOKS is made from. They are large, so whoever can wait may
## have them read in the background before setup.
static func files_of(outfit: String) -> PackedStringArray:
	return [MODEL % [outfit, SQUAD_DETAIL], "res://models/human/%s_colour.webp" % outfit, "res://models/human/%s_surface.webp" % outfit]


## `swapped` is a weapon to hold in place of the one a character usually has.
## A bandit with a variety from 0 up gets its own mix of dye, weapon and gear.
func setup(outfit: String, colour: Color, weapon: String, variety := -1, swapped: Variant = null) -> void:
	var look: Dictionary = LOOKS.get(outfit, {})
	var count := SQUAD_DETAIL if look else detail
	blend = 0.12
	var model := _load_model(MODEL % [outfit, count], look.get("height", 1.0))
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	if look and not look.get("smoke", false):
		body.material_override = _paint("human/" + outfit)
	else:
		_tint(colour, not look.is_empty())
	_rest_after_actions()
	if outfit == "bandit" and variety >= 0:
		body.set_instance_shader_parameter("cloth", BANDIT_DYES[variety % BANDIT_DYES.size()])
		var gear: Array = BANDIT_GEAR[variety % BANDIT_GEAR.size()].duplicate()
		if weapon == "bow":
			# Archers need both hands, and carry arrows where others carry a pack.
			gear.erase("buckler")
			gear.erase("pack")
			gear.append("quiver")
		else:
			weapon = BANDIT_WEAPONS[variety % BANDIT_WEAPONS.size()]
			if weapon == "bill":
				gear.erase("buckler")
		for item: String in gear:
			wear(item)
	var held: String = look.get("weapon", weapon) if swapped == null else swapped
	if held == "arquebus":
		_carry_gun()
	elif held in Armoury.WEAPONS:
		var how: Array = Armoury.WEAPONS[held]
		var item := Armoury.make(held)
		_hold("hand_l" if held == "bow" else "hand_r", item, "shoot" if held == "bow" else "idle", 0.5 if held == "bow" else 0.0, how[1], how[2])
		if held != "bow":
			_weapon = item
			_weapon_name = held
	if look and held == "":
		_open_hand()
	if not look.get("shadow", true):
		for part: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Wading.teach(_player, _skeleton)
	Parrying.teach(_player, _skeleton)
	if look:
		Soaring.teach(_player, _skeleton)
	_player.play("idle")
	_player.seek(randf() * _player.current_animation_length, true)


## Colours somebody who has no paint of their own.
func _tint(colour: Color, smoke: bool) -> void:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://shaders/figure.gdshader")
	body.material_override = Matter.shaded("spirit") if smoke else _material
	body.set_instance_shader_parameter("tint" if smoke else "cloth", colour)


## For somebody made of smoke: comes together out of nothing in so many seconds.
func gather(seconds: float) -> void:
	_blow(1.0, 0.0, seconds)


## And blows away again. Returns the seconds that it takes.
func scatter(seconds: float) -> float:
	_blow(0.0, 1.0, seconds)
	return seconds


func _blow(from: float, to: float, seconds: float) -> void:
	var share := func(gone: float) -> void: body.set_instance_shader_parameter("gone", gone)
	share.call(from)
	create_tween().tween_method(share, from, to, seconds)


## Has it burn from within, as only a spirit of fire does.
func glow() -> void:
	body.set_instance_shader_parameter("glow", 1.0)


## The gun stands on its butt like a staff, until it is levelled at someone.
func _carry_gun() -> void:
	has_gun = true
	var stood := Armoury.make("arquebus")
	var levelled := Armoury.make("arquebus")
	_hold("hand_r", stood, "idle", 0.0, Vector3(-0.05, 1, 0.05), 0.0)
	_hold("hand_l", levelled, "fire", 0.5, Vector3(0, 0.01, 1), 0.0)
	levelled.visible = false
	_levelled = levelled
	_player.current_animation_changed.connect(func(action: String) -> void:
		levelled.visible = action == "fire"
		stood.visible = action != "fire")


## Taller than his men, and the only one in both helmet and shield.
func wear_as_chief() -> void:
	scale = Vector3.ONE * 1.1
	wear("kettle_hat")
	wear("buckler")


## A gun is levelled and fired, where a bow is drawn. Whoever has a book reads from it.
func attack(action: String) -> float:
	if action == "shoot" and has_gun:
		action = "fire"
	act(Reading.NAME if action == "cast" and _has_book else action)
	return IMPACT[action]


func can_parry() -> bool:
	return _shield != null or _weapon != null


func parry() -> void:
	_player.play(Parrying.WITH_BUCKLER if _shield else Parrying.WITH_WEAPON, Parrying.RAISING)
	_freeze_if_hidden()


func guard_at() -> Vector3:
	return _shield.global_position if _shield else _weapon.global_transform * Vector3(0, 0.35, 0)


func strikes_with_steel() -> bool:
	return _weapon != null and _weapon_name not in Armoury.WOODEN


func guards_with_steel() -> bool:
	return _shield != null or strikes_with_steel()


func travel(drag: float) -> void:
	if drag >= Elements.MIRE_COST:
		rest(Wading.NAME)
	else:
		super(drag)


func depth_in_mire() -> float:
	return 0.38


## The hand that is held out furthest towards a point, or the muzzle of a gun.
func palm(towards: Vector3, _eye: Vector3) -> Vector3:
	if has_gun:
		return _levelled.global_transform * MUZZLE
	var best := global_position + Vector3.UP * 1.4
	var gap := INF
	for bone: String in ["hand_l", "hand_r"]:
		var at := _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(bone)).origin
		if at.distance_to(towards) < gap:
			gap = at.distance_to(towards)
			best = at
	return best


## The animations curl the right hand round a weapon. Without one, it relaxes.
func _open_hand() -> void:
	var bone := _skeleton.find_bone("fingers_r")
	for action in _player.get_animation_list():
		var animation := _player.get_animation(action)
		for track in range(animation.get_track_count() - 1, -1, -1):
			if animation.track_get_path(track).get_concatenated_subnames() == "fingers_r":
				animation.remove_track(track)
	_skeleton.set_bone_pose_rotation(bone, _skeleton.get_bone_rest(bone).basis.get_rotation_quaternion())


## Fixes a weapon in a hand so that it points the given way in a given pose.
func _hold(bone: String, item: GeometryInstance3D, pose: String, time: float, direction: Vector3, along: float) -> void:
	var place := place_of(bone, pose, time)
	var hand := place.basis.orthonormalized()
	var up := direction.normalized()
	var side := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.UP).normalized()
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone
	_skeleton.add_child(attachment)
	attachment.add_child(item)
	item.cast_shadow = body.cast_shadow
	item.basis = hand.inverse() * Basis(side, up, side.cross(up))
	var hollow := hand.inverse() * Vector3(-signf(place.origin.x), 0, 0)
	item.position = Vector3(0, 0.085, 0) + item.basis.y * along + hollow * 0.03


## Where a bone is at one moment of a movement. The skeleton itself can't be asked,
## because it only sometimes works out where its bones are before it is next drawn.
func place_of(named: String, pose: String, time: float) -> Transform3D:
	var bone := _skeleton.find_bone(named)
	var animation := _player.get_animation(pose)
	var place := Transform3D.IDENTITY
	while bone >= 0:
		var here := _skeleton.get_bone_rest(bone)
		for track in animation.get_track_count():
			if animation.track_get_path(track).get_concatenated_subnames() == _skeleton.get_bone_name(bone):
				match animation.track_get_type(track):
					Animation.TYPE_ROTATION_3D: here.basis = Basis(animation.rotation_track_interpolate(track, time))
					Animation.TYPE_POSITION_3D: here.origin = animation.position_track_interpolate(track, time)
		place = here * place
		bone = _skeleton.get_bone_parent(bone)
	return place


## Fixes gear to the body. Positions are for the model at rest, facing +Z.
func wear(item: String) -> void:
	match item:
		"kettle_hat": _strap("head", Armoury.make(item), Vector3(0, 1.715, -0.022), Vector3(0.05, 0, 0))
		"pack": _strap("chest", Armoury.make(item), Vector3(0, 1.30, -0.20), Vector3(0, 0, 0.12))
		"quiver": _strap("chest", Armoury.make(item), Vector3(-0.05, 1.27, -0.175), Vector3(0, 0, 0.5))
		"buckler":
			_shield = Armoury.make(item)
			_hold("hand_l", _shield, "idle", 0.0, Vector3(0.75, 0.1, 0.65), 0.05)
		"book": _carry_book()


## Shut while it is carried, and open from the moment that they begin to cast.
func _carry_book() -> void:
	_has_book = true
	Reading.teach(_player, _skeleton)
	var shut := Armoury.make("book")
	var opened := Armoury.make("open_book")
	_hold("hand_l", opened, Reading.NAME, 0.5, Vector3(0, 1, -0.45), 0.035)
	_hold("hand_l", shut, "idle", 0.0, Vector3(0.10, 1, 0.12), 0.0)
	opened.visible = false
	_player.current_animation_changed.connect(func(action: String) -> void:
		opened.visible = action == Reading.NAME
		shut.visible = action != Reading.NAME)


func _strap(bone: String, item: GeometryInstance3D, at: Vector3, tilt: Vector3) -> void:
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone
	_skeleton.add_child(attachment)
	attachment.add_child(item)
	item.cast_shadow = body.cast_shadow
	var rest := _skeleton.get_bone_global_rest(_skeleton.find_bone(bone))
	item.transform = rest.affine_inverse() * Transform3D(Basis.from_euler(tilt), at)

class_name Commoner
extends Figure
## An ordinary person, who isn't here to fight. Everyone is made from one of
## three models, and told apart by what costs next to nothing to draw: the dye
## of their clothes, their hair and skin, their height and build, and what they
## wear on their heads. Whoever has the same model is drawn with one material.

const MODELS := {Beings.Villager.MAN: "husbandman", Beings.Villager.WOMAN: "goodwife", Beings.Villager.CHILD: "child"}
const COMMON_DETAIL := "8k"
## The heights each kind can be, as a share of the model's, and how much stouter
## or thinner than usual.
const HEIGHTS := {Beings.Villager.MAN: Vector2(0.92, 1.03), Beings.Villager.WOMAN: Vector2(0.86, 0.96), Beings.Villager.CHILD: Vector2(0.58, 0.78)}
const BUILDS := Vector2(0.94, 1.09)
## What working people could afford: undyed wool, and what madder, woad, weld
## and walnut gave. Nobody here wears black, which cost too much.
const WOOLS: Array[Color] = [
	Color("605445"), Color("706b5f"), Color("48535c"), Color("6e463b"), Color("7c6c47"), Color("4e563f"), Color("514036"), Color("7c6556"), Color("3e4753"),
]
const HOSE: Array[Color] = [Color("5a5040"), Color("4a4238"), Color("6a665a"), Color("5c4a3c"), Color("454a4c")]
const APRONS: Array[Color] = [Color("a39b88"), Color("8f8672"), Color("6f7478"), Color("7a6a54")]
const HAIR: Array[Color] = [Color("3a2a1e"), Color("4d3724"), Color("6b4a2c"), Color("8a6a40"), Color("7a4426"), Color("2a211c"), Color("a3875a")]
const GREY := Color("9a958c")
const SKINS: Array[Color] = [Color(1.0, 1.0, 1.0), Color(1.12, 1.10, 1.08), Color(0.86, 0.82, 0.78), Color(0.94, 0.88, 0.84)]
## What each kind might have on their heads, as often as it is listed.
const HEADGEAR := {
	Beings.Villager.MAN: ["", "felt_hat", "felt_hat", "straw_hat", "cap", "cap", "hood"],
	Beings.Villager.WOMAN: ["", "coif", "coif", "kerchief", "kerchief", "straw_hat"],
	Beings.Villager.CHILD: ["", "", "", "cap", "coif", "hood"],
}
## Where the head turns on the neck, in the model at rest, and how much larger a
## child's is. See art/human/villagers.py.
const NECK := Vector3(0, 1.47, -0.012)
const CHILD_HEAD := 1.24

static var _headgear := {}

var kind := Beings.Villager.MAN
## Their height as a share of the model's.
var tall := 1.0


## The same `luck` always gives the same person.
func dress(as_kind: Beings.Villager, luck: int) -> void:
	kind = as_kind
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([luck, "commoner"])
	blend = 0.2
	tall = rng.randf_range(HEIGHTS[kind].x, HEIGHTS[kind].y)
	var stout := rng.randf_range(BUILDS.x, BUILDS.y)
	var model := _load_model("res://models/human/%s_%s.glb" % [MODELS[kind], COMMON_DETAIL], tall)
	model.scale = Vector3(tall * stout, tall, tall * stout)
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	body.material_override = _paint("human/" + MODELS[kind], "figure_dyed")
	var wool := WOOLS[rng.randi() % WOOLS.size()]
	var second := (APRONS if kind == Beings.Villager.WOMAN else HOSE)[rng.randi() % (APRONS if kind == Beings.Villager.WOMAN else HOSE).size()]
	var hair := HAIR[rng.randi() % HAIR.size()]
	if kind != Beings.Villager.CHILD and rng.randf() < 0.25:
		hair = hair.lerp(GREY, rng.randf_range(0.5, 1.0))
	_dye(body, "cloth", wool)
	_dye(body, "second", second)
	_dye(body, "hair", hair)
	body.set_instance_shader_parameter("skin", SKINS[rng.randi() % SKINS.size()])
	var on_head: String = HEADGEAR[kind][rng.randi() % HEADGEAR[kind].size()]
	if on_head:
		_put_on(on_head, WOOLS[rng.randi() % WOOLS.size()].darkened(0.15))
	if kind == Beings.Villager.MAN and rng.randf() < 0.55:
		_put_on("beard", hair)
	_open_hand()
	_rest_after_actions()
	Wading.teach(_player, _skeleton)
	_player.play("idle")
	_player.seek(rng.randf() * _player.current_animation_length, true)
	_rest_when_out_of_view()


func _dye(part: MeshInstance3D, what: String, colour: Color) -> void:
	var linear := colour.srgb_to_linear()
	part.set_instance_shader_parameter(what, Vector3(linear.r, linear.g, linear.b))


## Something from the model that holds all the headgear, which is made to fit a
## grown person at rest.
func _put_on(item: String, colour: Color) -> void:
	if _headgear.is_empty():
		var all: Node = load("res://models/human/headgear.glb").instantiate()
		for each: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
			_headgear[String(each.name)] = each.mesh
		all.free()
	var worn := MeshInstance3D.new()
	worn.mesh = _headgear[item]
	worn.material_override = Armoury.paint()
	if item not in ["straw_hat", "coif", "kerchief"]:
		_dye(worn, "dye", colour)
	_strap("head", worn, Vector3.ZERO, Vector3.ZERO)
	if kind == Beings.Villager.CHILD:
		worn.transform = worn.transform * Transform3D(Basis.from_scale(Vector3.ONE * CHILD_HEAD), NECK * (1.0 - CHILD_HEAD))


## Down on the ground with their arms over their head, or up again.
func cower(on: bool) -> void:
	rest("cower" if on else "idle")

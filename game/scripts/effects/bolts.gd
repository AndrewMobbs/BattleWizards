class_name Bolts
extends Node3D
## Whatever flies from one person to another: what each kind of wizard throws, what
## bows and guns shoot, and what creatures spit. See "bolt" in Rules. None of it
## glows, unless it burns.

## The kinds, by the name that Abilities gives them. Those that can `find_a_way` go round
## what is between. Those `with_a_gun` are another kind when shot from one.
const KINDS := {
	"fire": {}, "witch": {}, "flint": {}, "water": {}, "venom": {}, "falcon": {"find_a_way": true}, "shadow": {}, "arrow": {"with_a_gun": "bullet"},
	"bullet": {}, "shot": {}, "rock": {}, "breath": {}, "wind": {}, "dread": {}, "drain": {},
}
const SHAPE := {"find_a_way?": TYPE_BOOL, "with_a_gun?": TYPE_STRING}
## How many spent arrows are left standing about. Then the oldest go.
const SPENT := 40
## What spirit magic looks like. It is thicker than smoke.
const SPIRIT := Color(0.010, 0.004, 0.016, 1.9)

var fx: Effects
## The winds that carry people, besides those that are sent at them.
var wind: WindBolt
## What draws each kind.
var _drawn_by: Dictionary[String, Bolt] = {
	"fire": FireBolt.new(self, "fire"),
	"witch": FireBolt.new(self, "witch"),
	"flint": FlintBolt.new(self, "flint"),
	"water": WaterBolt.new(self, "water"),
	"venom": WaterBolt.new(self, "venom"),
	"falcon": FalconBolt.new(self, "falcon"),
	"shadow": ShadowBolt.new(self, "shadow"),
	"arrow": ArrowBolt.new(self, "arrow"),
	"bullet": BulletBolt.new(self, "bullet"),
	"shot": ShotBolt.new(self, "shot"),
	"rock": RockBolt.new(self, "rock"),
	"breath": BreathBolt.new(self, "breath"),
	"wind": WindBolt.new(self, "wind"),
	"dread": SpiritBolt.new(self, "dread"),
	"drain": SpiritBolt.new(self, "drain"),
}
var _spent: Array[Node3D] = []


func _init(effects: Effects) -> void:
	fx = effects
	wind = _drawn_by["wind"]


## Sends one off, and returns as it arrives. See Bolt.loose.
func loose(kind: String, from: Vector3, to: Vector3, feet: Vector3, hit: bool, lifted := 0.0, way := PackedVector3Array()) -> void:
	await _drawn_by[kind].loose(from, to, feet, hit, lifted, way)


## Leaves an arrow standing in something. When there are too many the oldest goes.
func leave(arrow: MeshInstance3D, on: Node3D) -> void:
	arrow.reparent(on)
	_spent.append(arrow)
	arrow.tree_exiting.connect(_spent.erase.bind(arrow))
	if _spent.size() > SPENT:
		_spent.pop_front().queue_free()


## Something unnatural gathers about somebody.
func dark_cloud(at: Vector3, colour: Color) -> void:
	for i in 3:
		wind.puff(at + Vector3.UP * (i - 0.6) * 0.4, Color(colour, 0.55), 6, 0.6, 0.4, 0.9 + i * 0.12, 0.9)


## What a wound looks like.
func blood(at: Vector3) -> void:
	wind.scatter(at, fx.spark_mesh, Matter.of("gore"), 22, 2.9, 0.075, 0.6, 9.0)


## Where a blow is turned aside: sparks if it was steel on steel, and splinters
## off anything of wood.
func clash(at: Vector3, sparks: bool) -> void:
	if not sparks:
		wind.scatter(at, Bolt.flint_mesh(), Matter.of("splinter"), 16, 2.8, 0.20, 0.7, 9.0)
		return
	wind.scatter(at, fx.spark_mesh, Matter.of("spark"), 26, 4.2, 0.045, 0.4, 9.0)
	var light := wind.lamp(fx, Color("ffb45a"), 2.0, 3.0)
	light.global_position = at
	light.create_tween().tween_property(light, "light_energy", 0.0, 0.2)
	fx.remove_later(light, 0.25)


## Shows one of each, so that nothing has to be prepared in the middle of a
## battle. Returns the materials to keep.
func rehearse(at: Vector3) -> Array[Material]:
	for kind: String in KINDS:
		loose(kind, at, at + Vector3(0.8, 0.2, 0.4), at + Vector3.DOWN, true)
	# What they throw off as they arrive would come too late to be made ready.
	for kind: String in Matter.KINDS:
		var mesh: Mesh = {"down": Bolt.feather_mesh(), "leaf": Bolt.feather_mesh(), "stone": Bolt.flint_mesh(), "splinter": Bolt.flint_mesh()}.get(kind, fx.spark_mesh)
		wind.scatter(at, mesh, Matter.of(kind), 2, 1.0, 0.04, 0.5)
	wind.puff(at, Color(0.5, 0.5, 0.5, 0.3), 2, 0.5, 0.5, 0.5)
	return Matter.kept()

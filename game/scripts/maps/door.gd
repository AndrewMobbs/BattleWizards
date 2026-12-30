class_name Door
extends Piece
## A heavy wooden door of a stronghold. It burns, and can be broken by whatever
## breaks stone, or by blades. Whether anyone may open it is up to Siege.
##
## It isn't a part of the building that it hangs in, so that a fire in it doesn't
## count as a fire in the whole gatehouse. It stands on y = 0 and opens towards +z.

const THICK := 0.24
const HP := 120
## How far the leaves swing, and for how long.
const SWING := 1.65
const SECONDS := 0.7
const IRON := Color(0.20, 0.20, 0.22)

var is_open := false
## The turn that it was last opened or shut in. Once a turn is enough.
var moved_on := 0
var wide := 0.0
var tall := 0.0
var _leaves: Array[MeshInstance3D] = []


## Hangs a door in an opening so wide and tall. It begins open, so that whoever is
## in the place can be given somewhere to stand by finding out where can be walked to.
static func hang(map: BattleMap, at: Transform3D, size: Vector2, named: String) -> Door:
	var door := Door.new()
	door.called = named
	door.hp = HP
	door.burns_as(Elements.Tinder.SLOW, Elements.Surface.DOOR)
	door.wide = size.x
	door.tall = size.y
	# Those who hold the place see to this before anything else.
	door.kept_up = true
	door.transform = at
	map.add_piece(door)
	door.add_block(Vector3(size.x, size.y, THICK), Vector3(0, size.y / 2, 0))
	var pair := size.x > 2.0
	var leaf := Vector2(size.x / (2.0 if pair else 1.0), size.y)
	for side: float in [-1.0, 1.0] if pair else [-1.0]:
		var look := door.add_look(Masonry.shape("door %s %s" % [leaf, side], _draw_leaf.bind(leaf, side)), Masonry.material("scenery"))
		look.position.x = side * size.x / 2
		door._leaves.append(look)
	door.stand(true)
	return door


func can_crack() -> bool:
	return not unbreakable


## Opens or shuts it at once.
func stand(open: bool) -> void:
	is_open = open
	collision_layer = 0 if open else 1
	for leaf in _leaves:
		leaf.rotation.y = _turn(leaf)


## The same, for people to see.
func swing(open: bool) -> void:
	is_open = open
	collision_layer = 0 if open else 1
	var tween := create_tween().set_parallel()
	for leaf in _leaves:
		tween.tween_property(leaf, "rotation:y", _turn(leaf), SECONDS).set_trans(Tween.TRANS_SINE)
	await tween.finished


func _turn(leaf: MeshInstance3D) -> float:
	return signf(leaf.position.x) * SWING if is_open else 0.0


## Where people stand to get at it from outside, from the middle outwards.
func front() -> Array[Vector3]:
	var places: Array[Vector3] = []
	for x: float in [0.0, -1.0, 1.0]:
		if absf(x) < wide / 2:
			places.append(global_transform * Vector3(x, 0, 0.9))
	return places


## Oak planks on iron straps, hung from one edge.
static func _draw_leaf(m: Masonry, size: Vector2, side: float) -> void:
	var planks := roundi(size.x / 0.27)
	for i in planks:
		m.box(Vector3(size.x / planks - 0.015, size.y, THICK - 0.06), Vector3(-side * (i + 0.5) * size.x / planks, size.y / 2, 0), Masonry.BOARDS, Color(0.72, 0.62, 0.52) * m.random(0.9, 1.05))
	for y: float in [0.16, 0.5, 0.84]:
		var middle := Vector3(-side * size.x / 2, size.y * y, 0)
		m.box(Vector3(size.x - 0.03, 0.12, THICK), middle, Masonry.CANVAS, IRON)
		for i in planks:
			for z: float in [-1.0, 1.0]:
				m.box(Vector3(0.05, 0.05, 0.03), Vector3(-side * (i + 0.5) * size.x / planks, middle.y, z * THICK / 2), Masonry.CANVAS, IRON * 1.3)

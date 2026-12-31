class_name FloodView
extends MeshInstance3D
## The water of a flood, over the river or pond that it rose from.

## How long it takes to rise and to go, in seconds.
const RISES := 1.4
const EBBS := 2.2
## How fast its ripples run where no river carries them. Water that stood quite still
## would hardly show over grass.
const DRIFT := Vector2(0.12, 0.05)

var _map: BattleMap
var _waters: Inundation
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colours := PackedColorArray()


func _init(map: BattleMap, waters: Inundation) -> void:
	_map = map
	_waters = waters
	_draw()
	material_override = Masonry.material("sea")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Drawn after the water under it, and not before.
	sorting_offset = 5.0
	set_instance_shader_parameter("calm", 1.0)
	set_instance_shader_parameter("current", map.river.flow * 0.8 if map.river else DRIFT)
	set_instance_shader_parameter("ebb", 1.0)


func _ready() -> void:
	create_tween().tween_method(_sink, 1.0, 0.0, RISES).set_trans(Tween.TRANS_SINE)


## Goes down to where it came from, and away.
func ebb() -> void:
	if not is_inside_tree():
		queue_free()
		return
	var tween := create_tween()
	tween.tween_method(_sink, 0.0, 1.0, EBBS).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(queue_free)


func _sink(share: float) -> void:
	set_instance_shader_parameter("ebb", share)


func _draw() -> void:
	for square in _waters.squares():
		for off in Inundation.SQUARE:
			_add(square + off, Vector3.UP)
		# At the edges of the map it goes on down to the ground, like the side of a tank.
		for side: Vector2i in Inundation.SIDES:
			var ends := _edge(square, side)
			if not Inundation.has_corner(_map, ends[0] + side):
				for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					_add(ends[k.x], Vector3(side.x, 0, side.y), k.y == 1)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colours
	var made := ArrayMesh.new()
	if _vertices:
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = made


## The two corners of a square on one side of it.
static func _edge(square: Vector2i, side: Vector2i) -> Array[Vector2i]:
	var first := square + Vector2i(maxi(side.x, 0), maxi(side.y, 0))
	return [first, first + Vector2i(absi(side.y), absi(side.x))]


## Red holds the depth as in `Watercourse.pour`, green how much of the water shows,
## and blue how far it has risen.
func _add(corner: Vector2i, normal: Vector3, at_the_bed := false) -> void:
	var p := Inundation.corner_point(_map, corner)
	var top := _waters.surface(p)
	var deep := top - p.y
	var shows := 1.0 - smoothstep(0.88, 1.0, _waters.way_out(p))
	# It stops at the walls of a house, and at a dry hollow that it can't run into.
	if corner not in _waters.land and corner not in _waters.channel and deep > Watercourse.WET:
		shows = 0.0
	_vertices.append(Vector3(p.x, minf(p.y, top) if at_the_bed else top, p.z))
	_normals.append(normal)
	_colours.append(Color((deep + 0.2) / 3.0, shows, 0.0 if at_the_bed else top - Inundation.level_of(_map)))

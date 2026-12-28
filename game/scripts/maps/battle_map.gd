class_name BattleMap
extends Node3D
## A battlefield: ground in chunks, buildings and other scenery. This one is a
## lone half-timbered house on sloping fields. Other maps extend it and replace
## the functions under "Layout".

const CELL := 0.5
## Lower than any ground there is.
const BOTTOM := -10.0
const CHUNK_CELLS := 32
## How near a tree or a well someone must be to be described by it.
const LANDMARK_REACH := 2.5
## Buildings are looked up by squares of the map this wide, in metres, which list
## all those less than BESIDE away.
const PLOT := 4.0
const BESIDE := 6.0

## Chunks along each side of the map. Each is 16 m wide.
var chunks := 3
var half_size := 24.0
var points := 97

var heights := PackedFloat32Array()
var pieces: Array[Piece] = []
## Buildings that are open like a doll's house to show who is inside. Each has the
## highest `level` shown, and the pieces that are `cut` out below that.
var opened := {}
var buildings: Array[Building] = []
var horses: Array[Horse] = []
var animals: Array[Animal] = []
## The buildings near each square of the map, row by row. See PLOT.
var _plots: Array[Array] = []
var _crowns: Array[MeshInstance3D] = []
## The place of the building that scripted demos and tests use, and which one it is.
var house := Transform3D()
var main_building := 0
## Whether the weather is as bad as the welcome.
var gloomy := false
## Whether steep banks are bare rock.
var craggy := false
## The colours of the light and sky, where they differ from a fine lowland day.
## See Daylight.
var sky := {}
## How much snow lies on roofs, stones and trees, and whether more is falling.
var snowfall := 0.0
## The height of the sea or a lake, and how low the ground can be before it is
## too deep to wade.
var tide := -1000.0
var deepest := BOTTOM
## Swamps that were always here, each with a place and a radius.
var bogs: Array[Dictionary] = []
## The level that shows every building whole.
var highest_level := 0
## Pieces destroyed so far, by number, and mounds raised.
var lost: Array[int] = []
var mounds: Array[Dictionary] = []
## The share of each damaged building that was already gone when the squad came.
var ruin := {}
var _chunk_meshes: Array[MeshInstance3D] = []
var _chunk_shapes: Array[CollisionShape3D] = []


## Works out where the buildings go and the shape of the ground, without making
## anything of it yet.
func lay_ground() -> void:
	half_size = chunks * CHUNK_CELLS * CELL / 2.0
	points = chunks * CHUNK_CELLS + 1
	_plan_buildings()
	_lay_out_plots()
	_shape_ground()


func build() -> void:
	lay_ground()
	# Materials outlive a map, so each sets these afresh.
	Masonry.material("ground").set_shader_parameter("tide", tide)
	for kind: String in ["scenery", "scenery_cut", "foliage"]:
		Masonry.material(kind).set_shader_parameter("snowfall", snowfall)
	for i in chunks * chunks:
		var body := StaticBody3D.new()
		body.collision_mask = 0
		var mesh := MeshInstance3D.new()
		mesh.material_override = Masonry.material("ground")
		if craggy or gloomy:
			mesh.set_instance_shader_parameter("cliffs", 1.0)
		if gloomy:
			mesh.set_instance_shader_parameter("blight", Vector3(0.62, 0.63, 0.68))
		var shape := CollisionShape3D.new()
		body.add_child(mesh)
		body.add_child(shape)
		add_child(body)
		_chunk_meshes.append(mesh)
		_chunk_shapes.append(shape)
		_build_chunk(i)
	for building in buildings:
		building.build(self)
		highest_level = maxi(highest_level, building.top())
	if not buildings.is_empty():
		house = buildings[main_building].place
	_scatter_props()
	for piece in pieces:
		piece.whole = piece.hp


func add_piece(piece: Piece) -> void:
	piece.index = pieces.size()
	add_child(piece)
	pieces.append(piece)


## Takes pieces away without any fuss, with all that stood on them, and leaves
## old rubble where they were.
func remove(gone: Array[Piece]) -> void:
	_topple(gone)
	for piece in gone:
		if piece.remains:
			_leave_remains(piece)
		# Its shape must be gone before the walkable area is worked out.
		remove_child(piece)
		piece.queue_free()


func _leave_remains(piece: Piece) -> void:
	var heap := MeshInstance3D.new()
	var draw: Callable = {"stump": _draw_stump, "stones": _draw_stones, "rubble": _draw_rubble, "sods": _draw_sods, "timbers": _draw_timbers}[piece.remains]
	heap.mesh = Masonry.shape("%s %d" % [piece.remains, piece.index % 3], draw)
	heap.material_override = Masonry.material("scenery")
	add_child(heap)
	heap.transform = piece.transform


func _draw_stump(m: Masonry) -> void:
	m.limb(Vector3(0, -0.4, 0), Vector3(0.02, 0.35, 0), 0.40, 0.24)
	m.limb(Vector3(0.02, 0.33, 0), Vector3(0.02, 0.37, 0), 0.22, 0.0, 8, Masonry.BOARDS)


func _draw_stones(m: Masonry) -> void:
	for i in 9:
		m.boulder(Vector3(m.random(0.25, 0.5), m.random(0.2, 0.36), m.random(0.25, 0.42)), Vector3(m.random(-1.0, 1.0), 0.02, m.random(-0.45, 0.45)), Masonry.ROCK)


## Broken stone and plaster, with charred timbers across it.
func _draw_rubble(m: Masonry) -> void:
	for i in 14:
		var spread := m.random(-0.5, 0.5)
		m.boulder(Vector3(m.random(0.2, 0.46), m.random(0.14, 0.32), m.random(0.2, 0.4)), Vector3(m.random(-0.9, 0.9), 0.10 - absf(spread) * 0.1, spread), Masonry.RUBBLE if i % 3 else Masonry.PLASTER)
	for i in 3:
		var from := Vector3(m.random(-0.9, 0.0), 0.12, m.random(-0.5, 0.5))
		m.beam(from, from + Vector3(m.random(0.7, 1.2), m.random(0.0, 0.3), m.random(-0.4, 0.4)), 0.11, 0.11, Masonry.OAK)


## A turf wall slumps into a bank.
func _draw_sods(m: Masonry) -> void:
	for i in 11:
		var spread := m.random(-0.7, 0.7)
		m.boulder(Vector3(m.random(0.4, 0.8), m.random(0.22, 0.42), m.random(0.35, 0.6)), Vector3(m.random(-0.85, 0.85), 0.14 - absf(spread) * 0.12, spread), Masonry.TURF if i % 3 else Masonry.EARTH)
	for i in 8:
		m.tuft(Vector3(m.random(-0.9, 0.9), 0.18, m.random(-0.4, 0.4)), 0.22, 0.14, Masonry.GRASS)


func _draw_timbers(m: Masonry) -> void:
	for i in 9:
		var from := Vector3(m.random(-1.0, 0.1), m.random(0.03, 0.12), m.random(-0.6, 0.6))
		m.beam(from, from + Vector3(m.random(0.6, 1.3), m.random(0.0, 0.22), m.random(-0.5, 0.5)), 0.20, 0.05, Masonry.BOARDS if i % 3 else Masonry.OAK, Vector3.UP)


# --- Layout ---

func _plan_buildings() -> void:
	var home := Building.new()
	home.doors = [Vector2i(Building.Side.FRONT, 1), Vector2i(Building.Side.RIGHT, 2)]
	home.stairs = Vector2(2, 6)
	home.chimney = Building.Side.LEFT
	var at := Transform3D(Basis(Vector3.UP, deg_to_rad(20.0)), Vector3(-3, 0, -5))
	at.origin.y = _natural_height(at * Vector3(6, 0, 4))
	home.settle_at(at)
	buildings.append(home)


## Which plan this kind of place is built to. Damage is saved by the number of each
## piece, in the order that they are made. So raise this when a change would give a
## place of this kind other pieces, or the same ones in another order, and saved
## games forget the damage that was done to the old plan. Each kind of map that is
## laid out in its own way has a number of its own. test_maps_on_record fails when
## one has to go up.
static func layout() -> int:
	return 1


## Where the squad gathers, and the class and place of each enemy. Those
## upstairs have their exact height too.
func squad_start() -> Array[Vector3]:
	var places: Array[Vector3] = []
	for i in 8:
		places.append(Vector3(-5.0 + i * 2.0, 0, 20.0 + (i % 2) * 1.2))
	return places


## The place that matters most, where creatures have their lair.
func heart() -> Vector3:
	return Vector3.ZERO


## Where people meet out of doors.
func gathering_places() -> Array[Vector3]:
	return [heart()]


## Whether anyone might be standing here before the battle.
func is_post(_p: Vector3) -> bool:
	return true


## Where some of the enemy always keep watch, if there are such places.
func lookouts() -> Array[Vector3]:
	return []


## Whether the water here is too deep to stand in.
func is_deep(p: Vector3) -> bool:
	return surface_height(p) < deepest


## How many times their usual nerve the enemy have here. More than 1 means that
## it is their stronghold, and that they won't run from it.
func enemy_nerve() -> float:
	return 1.0


func foes() -> Array[Dictionary]:
	var posts: Array[Dictionary] = []
	for at: Vector3 in [Vector3(-14, 0, -12), Vector3(14, 0, -9), Vector3(16, 0, 1), Vector3(-17, 0, 1)]:
		posts.append({"class": "archer", "at": at})
	for at: Vector3 in [Vector3(-12, 0, -4), Vector3(11, 0, -13), Vector3(14, 0, -3)]:
		posts.append({"class": "brute", "at": at})
	posts.append({"class": "chief", "at": Vector3(-8, 0, -7)})
	for at: Vector3 in [Vector3(3, 3.1, 6.5), Vector3(10, 3.1, 6.5)]:
		posts.append({"class": "archer", "at": house * at, "exact": true})
	return posts


# --- Ground ---

func _natural_height(p: Vector3) -> float:
	return p.x * 0.05 - p.z * 0.06 + sin(p.x * 0.17) * 0.9 + cos(p.z * 0.21 + p.x * 0.05) * 0.8


func _point(x: int, z: int) -> Vector3:
	return Vector3(x * CELL - half_size, heights[z * points + x], z * CELL - half_size)


func _shape_ground() -> void:
	heights.resize(points * points)
	for z in points:
		for x in points:
			var i := z * points + x
			var p := _point(x, z)
			heights[i] = _levelled(p, _natural_height(p))


## Level ground for each building to stand on. Houses can be close together at
## different heights. The nearest counts for most, so that the house next door
## doesn't tilt a doorstep or push earth up through a floor.
func _levelled(p: Vector3, height: float) -> float:
	var level := 0.0
	var total := 0.0
	var most := 0.0
	for building: Building in _buildings_near(p):
		var gap := building.distance_to(p)
		var pull := 1.0 - smoothstep(1.5, 6.0, gap)
		if pull <= 0.0:
			continue
		var weight := pull / pow(maxf(gap - 1.4, 0.05), 2.0)
		level += (building.place.origin.y - 0.05) * weight
		total += weight
		most = maxf(most, pull)
	return height if total == 0.0 else lerpf(height, level / total, most)


## Metres to the nearest building, or 0 inside one.
func _distance_to_house(p: Vector3) -> float:
	var nearest := INF
	for building in buildings:
		nearest = minf(nearest, building.distance_to(p))
	return nearest


func ground_height(p: Vector3) -> float:
	var x := clampi(roundi((p.x + half_size) / CELL), 0, points - 1)
	var z := clampi(roundi((p.z + half_size) / CELL), 0, points - 1)
	return heights[z * points + x]


## Exact height of the drawn surface, including between grid points.
func surface_height(p: Vector3) -> float:
	var gx := clampf((p.x + half_size) / CELL, 0.0, points - 1.001)
	var gz := clampf((p.z + half_size) / CELL, 0.0, points - 1.001)
	var i := int(gz) * points + int(gx)
	var fx := fmod(gx, 1.0)
	var fz := fmod(gz, 1.0)
	if fx + fz <= 1.0:
		return heights[i] + (heights[i + 1] - heights[i]) * fx + (heights[i + points] - heights[i]) * fz
	var far := heights[i + points + 1]
	return far + (heights[i + points] - far) * (1.0 - fx) + (heights[i + 1] - far) * (1.0 - fz)


## Whether the ground is grass or bare soil, out of doors.
func is_soft(p: Vector3) -> bool:
	return maxf(absf(p.x), absf(p.z)) < half_size - 0.5 and _distance_to_house(p) > 0.4 and _ground_cover(p, Vector3.UP).b < 0.4


## Pushes up a steep mound. Returns the half width of the area that changed.
func raise_ground(centre: Vector3, radius: float, height: float) -> float:
	mounds.append({"at": centre, "radius": radius, "height": height, "days": 0.0})
	var outer := radius + 0.7
	for z in points:
		for x in points:
			var p := _point(x, z)
			var d := Vector2(p.x - centre.x, p.z - centre.z).length()
			if d < outer:
				heights[z * points + x] += height * (1.0 - smoothstep(radius - 0.3, outer, d))
	for i in chunks * chunks:
		var size := CHUNK_CELLS * CELL
		var corner := Vector2(i % chunks, i / chunks) * size - Vector2.ONE * half_size
		if Rect2(corner, Vector2.ONE * size).grow(outer).has_point(Vector2(centre.x, centre.z)):
			_build_chunk(i)
	return outer


func _build_chunk(index: int) -> void:
	var x0 := index % chunks * CHUNK_CELLS
	var z0 := index / chunks * CHUNK_CELLS
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var cover := [PackedVector2Array(), PackedVector2Array()]
	var indices := PackedInt32Array()
	var faces := PackedVector3Array()
	var row := CHUNK_CELLS + 1
	for z in range(z0, z0 + row):
		for x in range(x0, x0 + row):
			var p := _point(x, z)
			var slope_x := _point(mini(x + 1, points - 1), z) - _point(maxi(x - 1, 0), z)
			var slope_z := _point(x, mini(z + 1, points - 1)) - _point(x, maxi(z - 1, 0))
			var normal := slope_z.cross(slope_x).normalized()
			vertices.append(p)
			normals.append(normal)
			colours.append(_ground_cover(p, normal))
			var wild := _wild_cover(p, normal)
			cover[0].append(Vector2(wild.r, wild.g))
			cover[1].append(Vector2(wild.b, wild.a))
	for z in CHUNK_CELLS:
		for x in CHUNK_CELLS:
			var a := z * row + x
			for i: int in [a, a + 1, a + row, a + 1, a + row + 1, a + row]:
				indices.append(i)
				faces.append(vertices[i])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_TEX_UV] = cover[0]
	arrays[Mesh.ARRAY_TEX_UV2] = cover[1]
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_chunk_meshes[index].mesh = mesh
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	_chunk_shapes[index].shape = shape


## Red is bare earth: on steep banks, round the house and along the path to its
## door. Green is bleached grass, on the higher and drier parts.
func _ground_cover(p: Vector3, normal: Vector3) -> Color:
	var bank := smoothstep(0.12, 0.35, 1.0 - normal.y)
	var yard := 1.0 - smoothstep(0.3, 2.6, _distance_to_house(p))
	var local := buildings[0].place.affine_inverse() * p
	var path := 0.0
	if local.z > buildings[0].size().y:
		var bend := 3.0 + sin((local.z - buildings[0].size().y) * 0.32) * 1.4
		path = 1.0 - smoothstep(0.5, 1.7, absf(local.x - bend))
	return Color(maxf(bank, maxf(yard, path)), smoothstep(-0.2, 1.3, _patches(p)), 0.0)


## Where the grass is longer and drier, from about -1.7 to 1.7. It varies slowly
## over the ground, and differently for other shifts.
static func _patches(p: Vector3, shift := Vector2(1.3, 0.0)) -> float:
	return sin(p.x * 0.31 + shift.x) * cos(p.z * 0.27) + sin(p.x * 0.13 - p.z * 0.19 + shift.y) * 0.7


## What lies over that: snow, sand, shingle and heather, in that order.
func _wild_cover(_p: Vector3, _normal: Vector3) -> Color:
	return Color(0, 0, 0, 0)


# --- Buildings ---

## Notes which buildings are near each part of the map. This is asked thousands
## of times for every drawing of where someone can walk.
func _lay_out_plots() -> void:
	var across := ceili(half_size * 2.0 / PLOT)
	for z in across:
		for x in across:
			var middle := Vector3((x + 0.5) * PLOT - half_size, 0, (z + 0.5) * PLOT - half_size)
			_plots.append(buildings.filter(func(building: Building) -> bool: return building.distance_to(middle) < BESIDE + PLOT))


## Every building less than BESIDE from a point, and perhaps others.
func _buildings_near(p: Vector3) -> Array:
	if absf(p.x) >= half_size or absf(p.z) >= half_size or _plots.is_empty():
		return buildings
	return _plots[int((p.z + half_size) / PLOT) * ceili(half_size * 2.0 / PLOT) + int((p.x + half_size) / PLOT)]


func building_at(p: Vector3) -> Building:
	for building in _buildings_near(p):
		if building.level_at(p) != Piece.OUTSIDE:
			return building
	return null


## Which storey a point is on, or Piece.OUTSIDE.
func level_at(p: Vector3) -> int:
	var building := building_at(p)
	return building.level_at(p) if building else Piece.OUTSIDE


## Opens a building to view, up to a storey, less some pieces that are in the way.
func open_view(views: Dictionary) -> bool:
	var changed := views != opened
	opened = views
	return changed


## Hides everything above a level, in one building or, with none given, in all.
## Buildings in `blocking` are also cut down to their ground floor.
## Those in `opened` go by that instead.
func set_view_level(level: int, only: Building = null, blocking: Array[Building] = []) -> void:
	for piece in pieces:
		if piece.building in opened:
			var view: Dictionary = opened[piece.building]
			var wall: bool = piece in view["cut"]
			var above: bool = piece.level > view["level"]
			var outside := piece.outwards != Vector3.ZERO
			piece.set_cutaway(wall or above, wall and outside, outside and not above)
		elif piece.level > level and (only == null or piece.building == only):
			piece.set_cutaway(true)
		else:
			piece.set_cutaway(piece.level > 0 and piece.building in blocking, true)


## A straight line laid over the ground.
func along_ground(ends: PackedVector3Array) -> PackedVector3Array:
	var line := PackedVector3Array()
	var steps := ceili(ends[0].distance_to(ends[1]))
	for i in steps + 1:
		var p := ends[0].lerp(ends[1], float(i) / steps)
		p.y = maxf(p.y, surface_height(p))
		line.append(p)
	return line


## Whether a point can be seen with that view. `opened` may be replaced at any
## time, so other threads bring the one that they began with.
func in_view(p: Vector3, level: int, only: Building = null, blocking: Array[Building] = [], views := opened) -> bool:
	var building := building_at(p)
	if building == null:
		return true
	if building in views:
		return building.level_at(p) <= views[building]["level"]
	if building in blocking and building != only:
		return building.level_at(p) == 0
	return building.level_at(p) <= level or (only != null and building != only)


## Buildings that stand between two points.
func buildings_between(from: Vector3, to: Vector3) -> Array[Building]:
	var found: Array[Building] = []
	var steps := ceili(from.distance_to(to))
	for i in steps:
		var p := from.lerp(to, float(i) / steps)
		for building in buildings:
			if building not in found and building.encloses(p):
				found.append(building)
	return found


## Leaves between the camera and any of these points keep only their shadow.
func clear_leaves(from: Vector3, along: Array[Vector3]) -> void:
	for crown in _crowns:
		if not is_instance_valid(crown):
			continue
		var middle := crown.global_position + Vector3.UP * 3.7
		var blocks := along.any(func(to: Vector3) -> bool: return Geometry3D.get_closest_point_to_segment(middle, from, to).distance_to(middle) < 2.6)
		crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if blocks \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


# --- Props ---

func _scatter_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var placed: Array[Vector3] = []
	var tries := 0
	while placed.size() < 34 and tries < 2000:
		tries += 1
		var p := Vector3(rng.randf_range(-21, 21), 0, rng.randf_range(-20, 20))
		if _distance_to_house(p) < 3.0 or p.z > 17.0:
			continue
		if placed.any(func(other: Vector3) -> bool: return other.distance_to(p) < 3.2):
			continue
		placed.append(p)
		p.y = ground_height(p)
		if placed.size() % 5 < 2:
			_tree(p, rng.randf_range(0.85, 1.25))
		elif placed.size() % 5 == 2:
			_boulder(p, rng.randf_range(0.0, TAU))
		else:
			_low_wall(p, rng.randf_range(0.0, TAU))


func _prop(at: Vector3, angle: float, hp: int) -> Piece:
	var piece := Piece.new()
	piece.hp = hp
	piece.position = at
	piece.rotation.y = angle
	add_piece(piece)
	return piece


func give_look(piece: Piece, named: String, draw: Callable) -> void:
	piece.add_look(Masonry.shape(named, draw), Masonry.material("scenery"))


func _tree(at: Vector3, tree_scale: float) -> void:
	var tree := _prop(at, 0.0, 12)
	tree.remains = "stump"
	tree.called = "tree"
	tree.add_block(Vector3(0.45, 3.0, 0.45), Vector3(0, 1.3, 0))
	var kind := pieces.size() % 3
	# The trunk is turned with the crown, and both vary in size with the tree.
	var turn := Basis(Vector3.UP, at.x * 2.4).scaled(Vector3(tree_scale, 1.0, tree_scale))
	tree.add_look(Masonry.shape("trunk %d" % kind, _draw_trunk), Masonry.material("scenery")).basis = turn
	var crown := tree.add_look(Masonry.shape("crown %d" % kind, _draw_crown), Masonry.material("foliage"))
	crown.basis = turn
	_crowns.append(crown)


func _draw_trunk(m: Masonry) -> void:
	m.limb(Vector3(0, -0.4, 0), Vector3(0.02, 0.35, 0), 0.40, 0.24)
	m.limb(Vector3(0.02, 0.35, 0), Vector3(0.08, 2.2, 0.04), 0.24, 0.19)
	m.limb(Vector3(0.08, 2.2, 0.04), Vector3(0.0, 4.4, 0.0), 0.19, 0.07)
	for i in 6:
		var a := i * 2.4 + m.random(-0.4, 0.4)
		var from := Vector3(0.06, 1.9 + i * 0.28, 0.03)
		m.limb(from, from + Vector3(cos(a), m.random(0.7, 1.1), sin(a)) * m.random(0.9, 1.25), 0.095, 0.03, 6)


## Leaves in clumps, open enough below to see who is standing there.
func _draw_crown(m: Masonry) -> void:
	var middle := Vector3(0, 3.5, 0)
	for i in 9:
		var a := i * 2.4
		var clump := Vector3(cos(a) * 1.05, 3.1 + m.random(-0.15, 0.7), sin(a) * 1.05)
		if i >= 6:
			clump = Vector3(cos(a) * 0.45, 4.3 + m.random(0.0, 0.5), sin(a) * 0.45)
		for k in 24:
			var out := Vector3(m.random(-1, 1), m.random(-0.6, 1), m.random(-1, 1)).normalized()
			var at := clump + out * m.random(0.15, 0.68)
			# Darker inside and underneath.
			var light := clampf(0.55 + (at - middle).length() * 0.22 + (at.y - 3.4) * 0.12, 0.45, 1.05)
			var facing := (out + Vector3(m.random(-0.7, 0.7), m.random(-0.7, 0.7), m.random(-0.7, 0.7))).normalized()
			m.card(at, facing, m.random(0.85, 1.2), middle - Vector3(0, 0.6, 0), Color(light, light, light))


## A horse blocks the way and can be sheltered behind, but no spell harms it.
func _horse(kind: String, at: Vector3, angle: float, resting: String) -> void:
	var stand := _prop(at, angle, 0)
	stand.make_unbreakable()
	stand.called = "horse"
	stand.add_block(Vector3(0.6, 0.75, 1.7), Vector3(0, 1.1, 0))
	stand.add_block(Vector3(0.4, 0.75, 1.3), Vector3(0, 0.37, 0))
	var horse := Horse.new()
	stand.add_child(horse)
	horse.setup(kind, resting, fposmod(at.x * 0.37, 1.0))
	horses.append(horse)


func _boulder(at: Vector3, angle: float) -> void:
	var boulder := _prop(at, angle, 60)
	boulder.remains = "stones"
	boulder.called = "boulder"
	boulder.add_block(Vector3(1.6, 1.5, 1.2), Vector3(0, 0.5, 0))
	var draw := func(m: Masonry) -> void:
		m.boulder(Vector3(1.75, 1.75, 1.35), Vector3(0, 0.42, 0), Masonry.ROCK)
	boulder.add_look(Masonry.shape("boulder %d" % (pieces.size() % 3), draw), Masonry.material("scenery"))


func _low_wall(at: Vector3, angle: float) -> void:
	var wall := _prop(at, angle, 20)
	wall.remains = "stones"
	wall.called = "wall"
	wall.add_block(Vector3(2.4, 1.5, 0.35), Vector3(0, 0.4, 0))
	wall.add_look(Masonry.shape("field wall %d" % (pieces.size() % 3), _draw_low_wall), Masonry.material("scenery"))


## Dry stone, with a row of stones set on edge along the top.
func _draw_low_wall(m: Masonry) -> void:
	m.box(Vector3(2.4, 1.3, 0.40), Vector3(0, 0.30, 0), Masonry.RUBBLE)
	for end: float in [-1.0, 1.0]:
		for y: float in [0.0, 0.32, 0.64]:
			m.boulder(Vector3(m.random(0.35, 0.5), 0.36, m.random(0.44, 0.52)), Vector3(end * 1.13, y + 0.1, 0), Masonry.ROCK)
	var x := -1.15
	while x < 1.15:
		var wide := m.random(0.16, 0.27)
		m.boulder(Vector3(wide * 1.15, m.random(0.30, 0.40), m.random(0.40, 0.48)), Vector3(x + wide / 2, 1.0, 0), Masonry.ROCK)
		x += wide


## A two-wheeled cart, loaded with sacks. Its shafts point along +x.
func _cart(at: Vector3, angle: float) -> void:
	var cart := _prop(at, angle, 18)
	cart.called = "cart"
	cart.add_block(Vector3(2.4, 0.9, 1.4), Vector3(-0.1, 0.95, 0))
	give_look(cart, "cart", _draw_cart)


func _draw_cart(m: Masonry) -> void:
	m.block(Vector3(2.5, 0.07, 1.2), Transform3D(Basis(), Vector3(-0.1, 0.92, 0)), Masonry.BOARDS)
	for z: float in [-0.5, 0.5]:
		m.beam(Vector3(-1.35, 0.85, z), Vector3(1.2, 0.85, z * 0.95), 0.10, 0.09)
		m.beam(Vector3(1.15, 0.85, z * 0.95), Vector3(3.5, 1.06, z * 0.88), 0.09, 0.075)
	for z: float in [-0.62, 0.62]:
		for x: float in [-1.25, -0.5, 0.3, 1.05]:
			m.beam(Vector3(x, 0.85, z), Vector3(x, 1.52, z * 1.12), 0.06, 0.06)
		for y: float in [1.12, 1.36]:
			m.beam(Vector3(-1.35, y, z * 1.06), Vector3(1.15, y, z * 1.06), 0.15, 0.03)
		_draw_wheel(m, Vector3(-0.1, 0.66, z * 1.28), 0.66)
	m.beam(Vector3(-1.32, 1.24, -0.6), Vector3(-1.32, 1.24, 0.6), 0.34, 0.04)
	m.beam(Vector3(-0.1, 0.66, -0.85), Vector3(-0.1, 0.66, 0.85), 0.10, 0.10, Masonry.OAK, Vector3.UP)
	for i in 6:
		m.boulder(Vector3(0.75, 0.46, 0.55), Vector3(-0.95 + (i % 3) * 0.72, 1.16 + (i / 3) * 0.30, -0.27 + (i % 2) * 0.54), Masonry.CANVAS, Color(0.80, 0.70, 0.52))


## A spoked wheel that turns about z.
func _draw_wheel(m: Masonry, at: Vector3, radius: float) -> void:
	for i in 14:
		var turn := Basis(Vector3.BACK, i * TAU / 14)
		m.block(Vector3(radius * 0.46, 0.09, 0.07), Transform3D(turn, at + turn * Vector3(0, radius - 0.045, 0)), Masonry.OAK, Color(0.85, 0.82, 0.78))
	for i in 10:
		var out := Vector3(cos(i * TAU / 10), sin(i * TAU / 10), 0)
		m.beam(at + out * 0.08, at + out * (radius - 0.06), 0.045, 0.045)
	m.limb(at - Vector3(0, 0, 0.13), at + Vector3(0, 0, 0.13), 0.11, 0.11, 8, Masonry.OAK)


func _barrel(at: Vector3) -> void:
	var barrel := _prop(at, at.x, 10)
	barrel.called = "barrel"
	barrel.add_block(Vector3(0.62, 0.92, 0.62), Vector3(0, 0.46, 0))
	var draw := func(m: Masonry) -> void:
		m.limb(Vector3(0, 0, 0), Vector3(0, 0.46, 0), 0.27, 0.34, 12, Masonry.OAK)
		m.limb(Vector3(0, 0.46, 0), Vector3(0, 0.92, 0), 0.34, 0.27, 12, Masonry.OAK)
		m.limb(Vector3(0, 0.86, 0), Vector3(0, 0.88, 0), 0.26, 0.0, 12, Masonry.BOARDS)
		for y: float in [0.10, 0.30, 0.62, 0.82]:
			var wide := 0.283 + 0.07 * (1.0 - absf(y + 0.02 - 0.46) / 0.46)
			m.limb(Vector3(0, y, 0), Vector3(0, y + 0.04, 0), wide, wide, 12, Masonry.OAK, Color(0.35, 0.36, 0.38))
	give_look(barrel, "barrel", draw)


# --- Damage ---

## Damages scenery near a blast and returns the pieces that were destroyed,
## including anything left standing on nothing. It can be made to spare whatever
## Break stone can't harm.
func blast(centre: Vector3, radius: float, damage: int, only_cracking := false) -> Array[Piece]:
	var destroyed: Array[Piece] = []
	for piece in _within(centre, radius, only_cracking):
		piece.hp -= damage
		if piece.hp <= 0:
			destroyed.append(piece)
		else:
			piece.strike(centre)
	_topple(destroyed)
	return destroyed


## The pieces that a blast there would destroy, with all that stands on them.
## Nothing is harmed by asking.
func would_fall(centre: Vector3, radius: float, damage: int, only_cracking := false) -> Array[Piece]:
	var struck := _within(centre, radius, only_cracking).filter(func(piece: Piece) -> bool: return piece.hp <= damage)
	_add_what_stands_on(struck)
	return struck


## Takes these off the map, with all that stands on them, and returns the lot.
func fell(burned: Array[Piece]) -> Array[Piece]:
	_topple(burned)
	return burned


func _within(centre: Vector3, radius: float, only_cracking: bool) -> Array[Piece]:
	return pieces.filter(func(piece: Piece) -> bool:
		return piece.global_position.distance_to(centre) <= piece.reach + radius and (not only_cracking or piece.can_crack()) and gap_to(piece, centre) < radius * 0.75)


func _add_what_stands_on(fallen: Array[Piece]) -> void:
	var changed := not fallen.is_empty()
	while changed:
		changed = false
		for piece in pieces:
			if piece.support and piece.support in fallen and piece not in fallen:
				fallen.append(piece)
				changed = true


## Takes pieces off the map, and adds to the list all that stood on them.
func _topple(destroyed: Array[Piece]) -> void:
	_add_what_stands_on(destroyed)
	for piece in destroyed:
		pieces.erase(piece)
		lost.append(piece.index)


## The stonework and house walls that Break stone would strike if aimed here.
func crackable_near(centre: Vector3, radius: float) -> Array[Piece]:
	return _within(centre, radius, true)


## Horses near a blast rear in fright, and other animals start or run.
func startle(centre: Vector3, reach: float) -> void:
	for horse in horses:
		if horse.global_position.distance_to(centre) < reach:
			horse.take_fright()
	for animal in animals:
		if animal.global_position.distance_to(centre) < reach * (2.0 if animal.is_wild() else 1.0):
			animal.take_fright(centre)


## Tells the animals that someone is walking here.
func disturb(someone: Vector3) -> void:
	for animal in animals:
		animal.notice(someone)


func gap_to(piece: Piece, p: Vector3) -> float:
	var local := piece.global_transform.affine_inverse() * p
	var nearest := INF
	for child in piece.get_children():
		var shape := child as CollisionShape3D
		if shape:
			var q := shape.transform.affine_inverse() * local
			var drum := shape.shape as CylinderShape3D
			if drum:
				var beyond := Vector2(Vector2(q.x, q.z).length() - drum.radius, absf(q.y) - drum.height / 2.0)
				nearest = minf(nearest, beyond.max(Vector2.ZERO).length())
				continue
			var half: Vector3 = (shape.shape as BoxShape3D).size / 2.0
			nearest = minf(nearest, q.distance_to(q.clamp(-half, half)))
	return nearest


## How people would say where this is, such as "near the well", or nothing if
## there is nothing to tell it by.
func whereabouts(p: Vector3) -> String:
	var inside := building_at(p)
	if inside:
		return "in the %s" % inside.called if inside.level_at(p) == 0 else "upstairs in the %s" % inside.called
	var nearest: Piece
	var gap := LANDMARK_REACH
	var trees := 0
	for piece in pieces:
		if not piece.called or piece.position.distance_to(p) > LANDMARK_REACH + piece.reach:
			continue
		trees += int(piece.called == "tree")
		var to_piece := gap_to(piece, p)
		if to_piece < gap:
			gap = to_piece
			nearest = piece
	if nearest:
		return "among the trees" if nearest.called == "tree" and trees >= 3 else "near the %s" % nearest.called
	for building in buildings:
		if building.distance_to(p) < LANDMARK_REACH:
			return "beside the %s" % building.called
	return ""


## Whether someone standing here is close enough to the edge to leave the map.
func at_edge(p: Vector3) -> bool:
	return maxf(absf(p.x), absf(p.z)) > half_size - 2.0

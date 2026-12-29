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
var props := Props.new(self)
## The buildings near each square of the map, row by row. See PLOT.
var _plots: Array[Array] = []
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
## Pieces destroyed so far, by Piece.id, and mounds raised.
var lost: Array[String] = []
var mounds: Array[Dictionary] = []
## Burns that this battle has left on the ground, in the same way.
var scorches: Array[Dictionary] = []
## The share of each damaged building that was already gone when the squad came.
var ruin := {}
var chunk_meshes: Array[MeshInstance3D] = []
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
		chunk_meshes.append(mesh)
		_chunk_shapes.append(shape)
		_build_chunk(i)
	for building in buildings:
		building.build(self)
		highest_level = maxi(highest_level, building.top())
	if not buildings.is_empty():
		house = buildings[main_building].place
	_scatter_props()
	PieceNames.give(self)
	for piece in pieces:
		piece.whole = piece.hp
	# What it was built without isn't damage.
	lost.clear()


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
			Remains.leave(self, piece)
		# Its shape must be gone before the walkable area is worked out.
		remove_child(piece)
		piece.queue_free()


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


## Which plan this kind of place is built to. Raise it when a change would give a
## place of this kind other pieces, or the same ones in another order. Damage is
## saved by what each piece is called, and stays wherever there is still a piece of
## that name: see PieceNames. But until December 2026 it was saved by number, in the
## order that they are made, so a place that nobody has been back to since then
## forgets it, and any place forgets its mounds, swamps and burns, since the ground
## may have moved. Each kind of map that is laid out in its own way has a number of
## its own. test_maps_on_record fails when one has to go up.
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
	for building: Building in buildings_near(p):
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
func distance_to_house(p: Vector3) -> float:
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
	return maxf(absf(p.x), absf(p.z)) < half_size - 0.5 and distance_to_house(p) > 0.4 and _ground_cover(p, Vector3.UP).b < 0.4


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
	chunk_meshes[index].mesh = mesh
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	_chunk_shapes[index].shape = shape


## Red is bare earth: on steep banks, round the house and along the path to its
## door. Green is bleached grass, on the higher and drier parts.
func _ground_cover(p: Vector3, normal: Vector3) -> Color:
	var bank := smoothstep(0.12, 0.35, 1.0 - normal.y)
	var yard := 1.0 - smoothstep(0.3, 2.6, distance_to_house(p))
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
func buildings_near(p: Vector3) -> Array:
	if absf(p.x) >= half_size or absf(p.z) >= half_size or _plots.is_empty():
		return buildings
	return _plots[int((p.z + half_size) / PLOT) * ceili(half_size * 2.0 / PLOT) + int((p.x + half_size) / PLOT)]


func building_at(p: Vector3) -> Building:
	for building in buildings_near(p):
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
	for crown in props.crowns:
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
		if distance_to_house(p) < 3.0 or p.z > 17.0:
			continue
		if placed.any(func(other: Vector3) -> bool: return other.distance_to(p) < 3.2):
			continue
		placed.append(p)
		p.y = ground_height(p)
		if placed.size() % 5 < 2:
			props.tree(p, rng.randf_range(0.85, 1.25))
		elif placed.size() % 5 == 2:
			props.boulder(p, rng.randf_range(0.0, TAU))
		else:
			props.low_wall(p, rng.randf_range(0.0, TAU))


func give_look(piece: Piece, named: String, draw: Callable) -> void:
	piece.add_look(Masonry.shape(named, draw), Masonry.material("scenery"))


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
		return piece.global_position.distance_to(centre) <= piece.reach + radius and (not only_cracking or piece.can_crack()) and piece.gap_to(centre) < radius * 0.75)


func _add_what_stands_on(fallen: Array[Piece]) -> void:
	# A whole house is a hundred of them, on a map of thousands.
	var is_down: Dictionary[Piece, bool] = {}
	for piece in fallen:
		is_down[piece] = true
	var changed := not fallen.is_empty()
	while changed:
		changed = false
		for piece in pieces:
			if piece.support and piece.support in is_down and piece not in is_down:
				is_down[piece] = true
				fallen.append(piece)
				changed = true


## Takes pieces off the map, and adds to the list all that stood on them.
func _topple(destroyed: Array[Piece]) -> void:
	_add_what_stands_on(destroyed)
	for piece in destroyed:
		pieces.erase(piece)
		lost.append(piece.id)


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
		var to_piece := piece.gap_to(p)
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

class_name PalaceMap
extends CastleMap
## The Foe's palace, after Corvin Castle at Hunedoara in Transylvania: a crowd
## of tall, uneven towers with steep roofs, on a rock with a ravine about it.
## No two of its seven walls are the same length or meet at the same angle.
##
## A timber bridge leads to an outwork on a pinnacle in the ravine, bends there
## and goes on to the gate. Inside is a low, crooked yard. A ramp climbs from it
## to the upper ward, where the school of dark magic stands. A goat path goes
## down into the ravine and up to a ledge below the postern.

## The inside of the walls, anticlockwise from the south-west corner.
const OUTLINE: Array[Vector2] = [Vector2(-17, 5), Vector2(-6, 9), Vector2(8, 5), Vector2(17, -7), Vector2(13, -22), Vector2(1, -26), Vector2(-18, -20)]
## Which of the walls is broken by the gate, counting from the first corner.
const GATE_WALL := 2
## The radius, storeys and roof height of the tower at each corner.
const CORNERS := [[4.2, 7, 9.5], [2.6, 4, 7.5], [3.0, 3, 5.5], [3.4, 5, 8.0], [2.4, 4, 9.0], [3.6, 6, 7.0], [3.0, 5, 8.0]]
## Metres from the walls' inner edge to the lip of the rock, and to the far bank.
const LIP := 6.6
const FAR_BANK := 15.0
## The rock left round the foot of a tower: enough to walk past it.
const FOOTING := 2.1

## The height of the upper ward, and the edge of it that looks over the yard.
const TERRACE := 3.0
const EDGE: Array[Vector2] = [Vector2(5, -22.6), Vector2(5, -11.5), Vector2(1.2, -11.5), Vector2(-0.3, -4), Vector2(-3, 2.5), Vector2(-8, 5), Vector2(-17, 5)]
## The foot and the head of the ramp up to it, and half its width.
const RAMP_FOOT := Vector2(2.6, -2.9)
const RAMP_HEAD := Vector2(3.1, -11.6)
const RAMP_HALF := 1.75

## The pinnacle with the outwork, and how wide its top is.
const PINNACLE := Vector2(25.4, 8.7)
const PINNACLE_TOP := 4.7
## Where the bridges start and end.
const BRIDGES: Array[Vector2] = [Vector2(25.4, 21.4), Vector2(25.4, 12.4), Vector2(22.5, 6.6), Vector2(17.2, 2.6)]
const DECK := 1.9

## The goat path, with its height at each bend, and half its width.
const PATH: Array[Vector3] = [Vector3(-1, 0, 24.4), Vector3(-20, -3.8, 18.6), Vector3(-13, 0, 13)]
const PATH_WIDE := 1.75

## The middle and radius of whatever stands out from the walls and needs rock under it.
var _footings: Array[Vector3] = []
var _school: Building
var _watch: WatchTower


func _init(held_by := Faction.FOE) -> void:
	super("palace", held_by)
	bed = -6.2
	water = -5.55
	causeway = false
	gloomy = true


func _plan_buildings() -> void:
	_school = _house(Vector2(-10.3, -6.5), Vector2(1, 0), Vector2i(7, 4), TERRACE)
	_school.called = "school of dark magic"
	_school.church = true
	_school.floors = false
	_school.storeys = 3
	_school.ground = Building.Walls.ASHLAR
	_school.upper = Building.Walls.ASHLAR
	_school.glass = Color(0.33, 0.46, 0.13)
	_school.doors = [Vector2i(Building.Side.FRONT, 1), Vector2i(Building.Side.FRONT, 5), Vector2i(Building.Side.RIGHT, 2)]
	var masters := _house(Vector2(-6.5, -19.9), Vector2(0.301, 0.955), Vector2i(4, 3), TERRACE)
	masters.called = "masters' house"
	masters.ground = Building.Walls.RUBBLE
	masters.doors = [Vector2i(Building.Side.FRONT, 0), Vector2i(Building.Side.FRONT, 3)]
	masters.timber = BLACK_OAK
	masters.wash = Color("8f8a94")
	masters.ridge_chimney = 0
	var hall := _house(Vector2(11.7, -12.8), Vector2(-0.966, 0.258), Vector2i(6, 3), 0.0)
	hall.called = "guard hall"
	hall.ground = Building.Walls.RUBBLE
	hall.doors = [Vector2i(Building.Side.FRONT, 1), Vector2i(Building.Side.FRONT, 4), Vector2i(Building.Side.RIGHT, 1)]
	hall.timber = SILVER_OAK
	hall.wash = Color("7d7884")
	hall.chimney = Building.Side.LEFT

	for i in OUTLINE.size():
		var from := OUTLINE[i]
		var to := OUTLINE[(i + 1) % OUTLINE.size()]
		if i == GATE_WALL:
			var spare := (from.distance_to(to) - Gatehouse.WIDE) / 2
			_wall(from, to, spare - 4.0, 2)
			_wall(from, to, spare + Gatehouse.WIDE, 2)
			var gate := Gatehouse.new()
			gate.storeys = 4
			gate.spire = 8.5
			gate.balcony = true
			gate.settle_at(_along(from, to, spare, -0.8, 0.0))
			buildings.append(gate)
			continue
		var bays := ceili(from.distance_to(to) / 2 + 0.3)
		var wall := _wall(from, to, from.distance_to(to) / 2 - bays, bays, TERRACE if i >= 5 else 0.0)
		match i:
			0: wall.postern = 3
			1: wall.steps = 3.4
			4: wall.steps = 2.6
			6: wall.steps = 2.0
	for i in OUTLINE.size():
		var before := OUTLINE[i] - OUTLINE[i - 1]
		var after := OUTLINE[(i + 1) % OUTLINE.size()] - OUTLINE[i]
		var out := (_outwards(before) + _outwards(after)).normalized()
		_raise_tower(OUTLINE[i] + out * (CORNERS[i][0] + 1.2), CORNERS[i][0], CORNERS[i][1], CORNERS[i][2])
	# Turrets stand out from the walls above the ravine, in no particular order.
	for each: Array in [[3, 5.0, 4], [3, 9.5, 3], [5, 5.5, 4], [5, 13.0, 5], [6, 7.0, 4], [6, 13.5, 6], [6, 18.0, 4], [1, 5.0, 3]]:
		var from := OUTLINE[each[0]]
		var at := _along(from, OUTLINE[(each[0] + 1) % OUTLINE.size()], each[1], Rampart.THICK + 0.55, 0.0).origin
		_raise_tower(Vector2(at.x, at.z), 1.15, each[2], 4.2)
	# A tall bell tower against the end of the school, and one alone in the yard,
	# where those who displease its masters are left to starve.
	_raise_tower(Vector2(-10.3, 2.3), 2.1, 5, 8.5, TERRACE)
	_raise_tower(Vector2(6.7, -2.9), 1.6, 3, 5.0).called = "hunger tower"
	_watch = WatchTower.new()
	_watch.radius = 2.85
	var stands := PINNACLE + Vector2(2.2, -3.2)
	# The door looks back at the middle of the outwork.
	_watch.settle_at(Transform3D(Basis(Vector3.UP, atan2(-2.2, 3.2) - WatchTower.DOOR), Vector3(stands.x, 0, stands.y)))
	buildings.append(_watch)
	_footings.append(Vector3(stands.x, _watch.radius - 0.6, stands.y))
	_dress(Color("a9c955"))


## `facing` is the way its front looks.
func _house(centre: Vector2, facing: Vector2, bays: Vector2i, height: float) -> Building:
	var house := _building(centre, facing, bays, false)
	house.settle_at(house.place.translated(Vector3.UP * height))
	return house


static func _outwards(along: Vector2) -> Vector2:
	return Vector2(-along.y, along.x).normalized()


## A place on the wall from one corner to another: metres along it, and outwards
## from its inner edge.
func _along(from: Vector2, to: Vector2, metres: float, out: float, height: float) -> Transform3D:
	var way := (to - from).normalized()
	var at := from + way * metres + _outwards(way) * out
	return Transform3D(Basis(Vector3.UP, atan2(-way.y, way.x)), Vector3(at.x, height, at.y))


func _wall(from: Vector2, to: Vector2, start: float, bays: int, height := 0.0) -> Rampart:
	var wall := Rampart.new()
	wall.bays = Vector2i(bays, 1)
	wall.settle_at(_along(from, to, start, 0.0, height))
	buildings.append(wall)
	return wall


func _raise_tower(at: Vector2, radius: float, storeys: int, spire: float, height := 0.0) -> RoundTower:
	var tower := RoundTower.new()
	tower.radius = radius
	tower.storeys = storeys
	tower.capped = true
	tower.spire = spire
	tower.lit = 0.4
	tower.settle_at(Transform3D(Basis(), Vector3(at.x, height, at.y)))
	buildings.append(tower)
	if _outside(OUTLINE, at) > 0.0:
		_footings.append(Vector3(at.x, radius, at.y))
	return tower


func squad_start() -> Array[Vector3]:
	var places: Array[Vector3] = []
	for i in 8:
		if defended:
			places.append(Vector3(1.0 + (i % 4) * 1.7, 0, 0.6 + (i / 4) * 1.7))
		else:
			places.append(Vector3(8.0 + i * 1.5, 0, 25.0 + (i % 2) * 1.5))
	return places


func foes() -> Array[Dictionary]:
	var posts: Array[Dictionary] = []
	for at: Vector3 in [Vector3(8.5, 0, -4.5), Vector3(-1.5, 0, -12)]:
		posts.append({"class": "archer", "at": at})
	for at: Vector3 in [Vector3(4, 0, 1), Vector3(1, 0, 3), Vector3(-3, 0, -5)]:
		posts.append({"class": "brute", "at": at})
	posts.append({"class": "chief", "at": Vector3(-4.0, 0, -9)})
	for each: Array in [[0, 3.0, 6.0], [1, 11.5, 6.0], [6, 19.0, 9.0]]:
		posts.append({"class": "archer", "at": _along(OUTLINE[each[0]], OUTLINE[(each[0] + 1) % OUTLINE.size()], each[1], 1.2, each[2]).origin, "exact": true})
	return posts


func lookouts() -> Array[Vector3]:
	if defended:
		return []
	var way_in := Vector3(BRIDGES[0].x, 0, BRIDGES[0].y)
	var places := _watch.lookouts(way_in)
	for building in buildings:
		if building != _watch:
			places.append_array(building.lookouts(way_in))
	return places


func enemy_nerve() -> float:
	return 1.0 if defended else Rules.PALACE_NERVE


func is_post(p: Vector3) -> bool:
	if defended:
		return _over_far_bank(p) > 0.0
	return _outside(OUTLINE, _flat(p)) < Rampart.THICK


# --- Ground ---

static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


## Metres outside a shape, or less than 0 within it.
static func _outside(shape: Array[Vector2], p: Vector2) -> float:
	var nearest := INF
	var within := false
	for i in shape.size():
		var a := shape[i - 1]
		var b := shape[i]
		nearest = minf(nearest, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
		if (a.y > p.y) != (b.y > p.y) and p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x:
			within = not within
	return -sqrt(nearest) if within else sqrt(nearest)


## The rock stands out wherever there is a tower on it, and its lip is broken.
func _past_bank(p: Vector3) -> float:
	var at := _flat(p)
	var past := _outside(OUTLINE, at) - LIP
	for tower in _footings:
		past = minf(past, at.distance_to(_flat(tower)) - tower.y - FOOTING)
	past = minf(past, at.distance_to(PINNACLE) - PINNACLE_TOP)
	return past + sin(p.x * 0.9 + p.z * 0.4) * 0.18 + cos(p.z * 1.3 - p.x * 0.5) * 0.14


func _over_far_bank(p: Vector3) -> float:
	var at := _flat(p)
	return minf(_outside(OUTLINE, at) - FAR_BANK, at.distance_to(PINNACLE) - 12.1) + sin(p.x * 0.35) * 0.3


func _in_moat(p: Vector3) -> float:
	var near := smoothstep(-0.3, 0.9, _past_bank(p))
	return minf(near, smoothstep(-0.3, 0.9, -_over_far_bank(p))) if near > 0.0 else 0.0


## How far a point is into the upper ward: 0 in the yard and 1 on the terrace.
## Outside the walls it takes in the rock below them.
func _raised(p: Vector3) -> float:
	const UPPER: Array[Vector2] = [Vector2(5, -40), Vector2(5, -11.5), Vector2(1.2, -11.5), Vector2(-0.3, -4), Vector2(-3, 2.5), Vector2(-8, 5), Vector2(-17, 5), Vector2(-40, 12), Vector2(-40, -40)]
	return 1.0 - smoothstep(-0.55, 0.05, _outside(UPPER, _flat(p)))


func _shape_ground() -> void:
	heights.resize(points * points)
	for z in points:
		for x in points:
			var p := _point(x, z)
			var cut := _in_moat(p)
			var height := -0.05 + bed * cut
			if cut < 1.0:
				height += TERRACE * _raised(p) * (1.0 - cut)
			height += smoothstep(1.0, 6.0, _over_far_bank(p)) * (sin(p.x * 0.21) * 0.25 + 0.35)
			var ramp := (RAMP_HEAD - RAMP_FOOT).normalized()
			var up := (_flat(p) - RAMP_FOOT).dot(ramp) / RAMP_HEAD.distance_to(RAMP_FOOT)
			if up > 0.0 and up <= 1.05 and absf((_flat(p) - RAMP_FOOT).cross(ramp)) < RAMP_HALF:
				height = maxf(height, TERRACE * minf(up, 1.0) - 0.05)
			if cut > 0.02:
				# Broken rock, not a dug ditch.
				height += (sin(p.x * 1.9 + p.z * 0.7) * 0.35 + sin(p.z * 2.3 - p.x * 1.1) * 0.30) * sin(cut * PI)
			var way := _path(p)
			if way.y < 1.0:
				height = lerpf(way.x, height, smoothstep(0.62, 1.0, way.y))
			heights[z * points + x] = height


## The height of the goat path here, and how far from its middle this is, where 1 is its edge.
func _path(p: Vector3) -> Vector2:
	var best := Vector2(0, INF)
	for i in PATH.size() - 1:
		var from := _flat(PATH[i])
		var to := _flat(PATH[i + 1])
		var near := Geometry2D.get_closest_point_to_segment(_flat(p), from, to)
		var off := near.distance_to(_flat(p)) / PATH_WIDE
		if off < best.y:
			best = Vector2(lerpf(PATH[i].y, PATH[i + 1].y, from.distance_to(near) / from.distance_to(to)) - 0.05, off)
	return best


func is_soft(p: Vector3) -> bool:
	return _path(p).y > 1.0 and super(p)


func _ground_cover(p: Vector3, _normal: Vector3) -> Color:
	# Little grows here: bare earth shows through everywhere.
	var bare := 0.45 + 0.35 * sin(p.x * 0.7 + sin(p.z * 0.5) * 2.0) * cos(p.z * 0.6)
	var at := _flat(p)
	if _path(p).y < 1.0 or _in_moat(p) > 0.4:
		return Color(1.0, 1.0, 0.0)
	# Cobbles from the gate, round the foot of the ramp and up it, and before the school.
	const WAY: Array[Vector2] = [Vector2(17, 2.4), Vector2(9.5, -3.2), Vector2(5.5, 0.8), Vector2(2.4, -1.5), Vector2(3.1, -13.5), Vector2(-3.5, -14.0), Vector2(-3.8, -3.0)]
	var off := at.distance_to(PINNACLE) - 3.6
	for i in WAY.size() - 1:
		off = minf(off, at.distance_to(Geometry2D.get_closest_point_to_segment(at, WAY[i], WAY[i + 1])) - 1.9)
	var paved := 1.0 - smoothstep(-0.4, 0.8, off + sin(p.x * 0.9) * 0.3 + cos(p.z * 1.1 + p.x * 0.4) * 0.3)
	if _outside(OUTLINE, at) < 0.0:
		bare = maxf(bare, 0.85)
	return Color(bare, 1.0, paved)


# --- Scenery ---

func _scatter_props() -> void:
	_water()
	for i in EDGE.size() - 1:
		if i != 1:
			_retaining_wall(EDGE[i], EDGE[i + 1])
	_retaining_wall(EDGE[1], Vector2(RAMP_HEAD.x + RAMP_HALF, EDGE[1].y), false)
	_ramp_sides()
	DarkSchool.new(self, _school).furnish()
	# Two of its founders keep watch over the door, and others over the way in.
	for each: Array in [[Vector2(-5.0, -8.3), PI / 2], [Vector2(-5.0, -12.7), PI / 2], [Vector2(22.9, 11.6), 2.5], [Vector2(28.6, 23.2), PI + 0.3]]:
		_founder(each[0], each[1])
	for each: Array in [[Vector2(3.0, 4.2), 0.3], [Vector2(-1.9, 3.6), 1.15], [Vector2(9.8, 1.0), 0.9]]:
		_cage(each[0], each[1])
	# The towers keep the sun out of the yard.
	const EMBERS := Color(1.0, 0.56, 0.22)
	for each: Array in [[Vector2(9.0, 1.9), EMBERS], [Vector2(0.4, 2.6), EMBERS], [Vector2(5.95, -11.6), EMBERS], [Vector2(-1.4, -9.0), DarkSchool.WITCHLIGHT], [Vector2(-5.2, 3.0), DarkSchool.WITCHLIGHT], [Vector2(0.6, -20.8), DarkSchool.WITCHLIGHT]]:
		_brazier(each[0], each[1])
	_well(Vector3(-2.6, TERRACE, -11.2))
	_cart(Vector3(6.2, 0, 2.6), 0.5)
	for at: Vector3 in [Vector3(5.9, 0, -8.4), Vector3(5.8, 0, -9.3), Vector3(-6.2, 0, 7.6), Vector3(-4.2, TERRACE, 0.2)]:
		_barrel(at)
	for at: Vector3 in [Vector3(0.3, 0, 0.4), Vector3(6.1, 0, -22.2), Vector3(-1.2, TERRACE, -6.4), Vector3(2.4, TERRACE, -17.5), Vector3(-13.4, TERRACE, -16.6)]:
		_crates(at, at.x * 1.7)
	# Cover on the bank, and the ruins of a parapet round the outwork.
	for at: Array in [[Vector2(11.0, 22.6), 0.1], [Vector2(15.5, 22.9), -0.15], [Vector2(21.6, 24.0), 0.4], [Vector2(3.0, 25.6), 0.3], [Vector2(-6.0, 27.0), -0.2]]:
		_field_wall(at[0], at[1])
	for turn: float in [0.25, 0.75, 2.45, -1.75]:
		_field_wall(PINNACLE + Vector2.from_angle(turn) * 3.9, PI / 2 - turn)
	_bridges()
	_hang_banners()
	_crags()
	for at: Array in [[Vector2(-29.5, 28.5), 1.2], [Vector2(30, 28), 1.15], [Vector2(-22, 25.5), 1.0], [Vector2(-9.5, 29.6), 1.1], [Vector2(3.5, 29.8), 0.95], [Vector2(20.5, 29.5), 1.0]]:
		var p := Vector3(at[0].x, 0, at[0].y)
		p.y = ground_height(p)
		_tree(p, at[1])


func _water() -> void:
	deepest = water - WADING
	var surface := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	# Not under the southern bank, where it would show below the edge of the map.
	const SHORE := 24.5
	plane.size = Vector2(half_size * 2.0, half_size + SHORE)
	surface.mesh = plane
	surface.material_override = Masonry.material("water")
	surface.position = Vector3(0, water, (SHORE - half_size) / 2)
	add_child(surface)


func _field_wall(at: Vector2, angle: float) -> void:
	_low_wall(Vector3(at.x, ground_height(Vector3(at.x, 0, at.y)), at.y), angle)


## Holds up the terrace. Its parapet is high enough to shelter behind.
func _retaining_wall(from: Vector2, to: Vector2, parapet := true) -> void:
	var count := maxi(1, roundi(from.distance_to(to) / 2.0))
	var length := from.distance_to(to) / count
	var way := (to - from).normalized()
	for i in count:
		var at := from + way * (i + 0.5) * length
		var wall := _prop(Vector3(at.x, 0, at.y), atan2(-way.y, way.x), 120)
		wall.called = "terrace"
		var top := TERRACE + (0.95 if parapet else 0.0)
		wall.add_block(Vector3(length, top, 0.5), Vector3(0, top / 2, 0))
		give_look(wall, "retaining wall %.1f %s" % [length, parapet], _draw_retaining.bind(length, top))


func _draw_retaining(m: Masonry, length: float, top: float) -> void:
	m.box(Vector3(length + 0.1, top + 0.4, 0.5), Vector3(0, top / 2 - 0.2, 0), Masonry.RUBBLE)
	m.box(Vector3(length + 0.12, 0.14, 0.66), Vector3(0, top, 0), Masonry.ASHLAR)
	m.box(Vector3(length + 0.12, 0.12, 0.62), Vector3(0, TERRACE - 0.15, 0), Masonry.ASHLAR)
	m.box(Vector3(0.55, TERRACE + 0.2, 0.9), Vector3(0, TERRACE / 2 - 0.3, 0), Masonry.ASHLAR)


## Stepped walls up both sides of the ramp.
func _ramp_sides() -> void:
	const COUNT := 4
	var way := (RAMP_HEAD - RAMP_FOOT) / COUNT
	for i in COUNT:
		var tall := TERRACE * (i + 1.0) / COUNT + 0.55
		for side: float in [-1.0, 1.0]:
			var at := RAMP_FOOT + way * (i + 0.5) + _outwards(way) * side * (RAMP_HALF + 0.1)
			var wall := _prop(Vector3(at.x, 0, at.y), atan2(-way.y, way.x), 90)
			wall.called = "ramp"
			wall.add_block(Vector3(way.length(), tall, 0.4), Vector3(0, tall / 2, 0))
			give_look(wall, "ramp side %d" % i, func(m: Masonry) -> void:
				m.box(Vector3(way.length() + 0.02, tall + 0.4, 0.4), Vector3(0, tall / 2 - 0.2, 0), Masonry.RUBBLE)
				m.box(Vector3(way.length() + 0.08, 0.13, 0.54), Vector3(0, tall, 0), Masonry.ASHLAR))


## A hooded figure in stone, with its face in shadow.
func _founder(at: Vector2, angle: float) -> void:
	var p := Vector3(at.x, 0, at.y)
	p.y = ground_height(p)
	var statue := _prop(p, angle, 60)
	statue.called = "statue"
	statue.remains = "stones"
	statue.add_block(Vector3(0.9, 3.2, 0.9), Vector3(0, 1.6, 0))
	give_look(statue, "founder", _draw_founder)


func _draw_founder(m: Masonry) -> void:
	var grey := Color(0.62, 0.60, 0.62)
	m.box(Vector3(1.1, 0.9, 1.1), Vector3(0, 0.05, 0), Masonry.ASHLAR)
	m.box(Vector3(1.24, 0.14, 1.24), Vector3(0, 0.5, 0), Masonry.ASHLAR)
	# The robe falls in folds from narrow shoulders.
	m.drum(0.44, 0.27, 0.55, 2.35, Masonry.ROCK, grey, 14)
	for i in 9:
		var out := Vector3(cos(i * TAU / 9), 0, sin(i * TAU / 9))
		m.limb(out * 0.42 + Vector3.UP * 0.55, out * 0.25 + Vector3.UP * 2.2, 0.075, 0.03, 5, Masonry.ROCK, grey)
	m.drum(0.33, 0.13, 2.2, 2.62, Masonry.ROCK, grey, 14)
	# The hood, open at the front on nothing at all.
	m.boulder(Vector3(0.46, 0.62, 0.52), Vector3(0, 2.80, 0.03), Masonry.ROCK, grey)
	m.ball(Vector3(0, 2.77, 0.20), 0.13, Color(0.02, 0.02, 0.025), 1.35)
	for x: float in [-1.0, 1.0]:
		m.limb(Vector3(x * 0.27, 2.25, 0.02), Vector3(x * 0.32, 1.75, 0.20), 0.11, 0.12, 7, Masonry.ROCK, grey)
		m.limb(Vector3(x * 0.32, 1.75, 0.20), Vector3(x * 0.06, 1.72, 0.44), 0.13, 0.09, 7, Masonry.ROCK, grey)
	# A closed book in its hands.
	m.block(Vector3(0.34, 0.44, 0.11), Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 1.80, 0.50)), Masonry.ROCK, grey.lightened(0.2))


## Coals in an iron basket on legs. The Foe's own burn green.
func _brazier(at: Vector2, colour: Color) -> void:
	var p := Vector3(at.x, 0, at.y)
	p.y = ground_height(p)
	var brazier := _prop(p, at.x, 12)
	brazier.called = "brazier"
	brazier.add_block(Vector3(0.6, 1.1, 0.6), Vector3(0, 0.55, 0))
	give_look(brazier, "brazier %s" % colour, func(m: Masonry) -> void:
		var iron := Color(0.11, 0.10, 0.10)
		m.drum(0.20, 0.36, 0.72, 1.02, Masonry.CANVAS, iron, 10)
		m.disc(0.33, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.UP * 0.96), Masonry.CANVAS, colour.darkened(0.4))
		for i in 3:
			var out := Vector3(cos(i * TAU / 3), 0, sin(i * TAU / 3))
			m.limb(out * 0.36 - Vector3.UP * 0.1, out * 0.22 + Vector3.UP * 0.80, 0.03, 0.03, 5, Masonry.CANVAS, iron)
		for i in 9:
			var out := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * m.random(0.02, 0.24)
			m.boulder(Vector3.ONE * m.random(0.10, 0.17), out + Vector3.UP * 1.0, Masonry.CANVAS, colour.darkened(m.random(0.1, 0.85))))
	var flame := MeshInstance3D.new()
	flame.mesh = Masonry.shape("brazier flame", func(m: Masonry) -> void:
		for i in 6:
			var out := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.13
			m.limb(out + Vector3.UP * 0.98, out * 0.5 + Vector3(m.random(-0.06, 0.06), m.random(1.25, 1.55), m.random(-0.06, 0.06)), m.random(0.05, 0.08), 0.0, 6, Masonry.CANVAS))
	flame.material_override = Effects.glow(colour, 1.6)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	brazier.add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = colour.lerp(Color.WHITE, 0.2)
	light.light_energy = 1.5
	light.omni_range = 8.5
	light.position.y = 1.9
	brazier.add_child(light)


## An iron cage on the ground, for lessons that need somebody.
func _cage(at: Vector2, angle: float) -> void:
	var p := Vector3(at.x, 0, at.y)
	p.y = ground_height(p)
	var cage := _prop(p, angle, 25)
	cage.called = "cage"
	cage.add_block(Vector3(1.6, 1.0, 1.2), Vector3(0, 0.5, 0))
	give_look(cage, "cage", func(m: Masonry) -> void:
		var iron := Color(0.12, 0.11, 0.11)
		m.box(Vector3(1.7, 0.12, 1.3), Vector3(0, 0.06, 0), Masonry.OAK)
		m.box(Vector3(1.5, 0.05, 1.1), Vector3(0, 0.14, 0), Masonry.THATCH)
		for y: float in [0.75, 1.42]:
			for z: float in [-0.6, 0.6]:
				m.block(Vector3(1.64, 0.05, 0.05), Transform3D(Basis(), Vector3(0, y, z)), Masonry.CANVAS, iron)
			for x: float in [-0.8, 0.8]:
				m.block(Vector3(0.05, 0.05, 1.24), Transform3D(Basis(), Vector3(x, y, 0)), Masonry.CANVAS, iron)
		for i in 9:
			for z: float in [-0.6, 0.6]:
				m.limb(Vector3(-0.8 + i * 0.2, 0.1, z), Vector3(-0.8 + i * 0.2, 1.42, z), 0.018, 0.018, 4, Masonry.CANVAS, iron)
			if i < 7:
				for x: float in [-0.8, 0.8]:
					m.limb(Vector3(x, 0.1, -0.6 + i * 0.2), Vector3(x, 1.42, -0.6 + i * 0.2), 0.018, 0.018, 4, Masonry.CANVAS, iron)
				m.limb(Vector3(-0.8, 1.42, -0.6 + i * 0.2), Vector3(0.8, 1.42, -0.6 + i * 0.2), 0.014, 0.014, 4, Masonry.CANVAS, iron))


func _tree(at: Vector3, tree_scale: float) -> void:
	# Every tree near the palace is dead.
	var tree := _prop(at, at.x * 2.0, 12)
	tree.remains = "stump"
	tree.called = "tree"
	tree.add_block(Vector3(0.45, 3.0, 0.45), Vector3(0, 1.3, 0))
	tree.add_look(Masonry.shape("dead tree %d" % (pieces.size() % 3), _draw_dead_tree), Masonry.material("scenery")).scale = Vector3.ONE * tree_scale


func _draw_dead_tree(m: Masonry) -> void:
	var bark := Color(0.42, 0.40, 0.42)
	var at := Vector3(0, -0.4, 0)
	var way := Vector3(0.06, 1, 0.03)
	var thick := 0.34
	for i in 6:
		var next := at + way.normalized() * (1.15 - i * 0.06)
		m.limb(at, next, thick, thick * 0.78, 8, Masonry.BARK, bark)
		thick *= 0.78
		at = next
		way = (way + Vector3(m.random(-0.45, 0.45), 0.15, m.random(-0.45, 0.45))).normalized()
		if i > 0:
			for k in 2:
				var out := Vector3(m.random(-1, 1), m.random(0.15, 0.8), m.random(-1, 1)).normalized()
				var elbow := at + out * m.random(0.7, 1.2)
				m.limb(at, elbow, thick * 0.62, thick * 0.34, 5, Masonry.BARK, bark)
				for twig in 2:
					var tip := elbow + (out + Vector3(m.random(-0.8, 0.8), m.random(-0.1, 0.9), m.random(-0.8, 0.8))).normalized() * m.random(0.5, 1.0)
					m.limb(elbow, tip, thick * 0.32, 0.01, 4, Masonry.BARK, bark)


## From the bank to the outwork, and from there to the gate.
func _bridges() -> void:
	for i in range(0, BRIDGES.size(), 2):
		_bridge(BRIDGES[i], BRIDGES[i + 1], roundi(BRIDGES[i].distance_to(BRIDGES[i + 1]) / 2.9))
	# Whoever crossed without leave is still here.
	for each: Array in [[Vector2(22.7, 21.9), 0.5], [Vector2(18.9, 24.4), -0.6]]:
		var at := Vector3(each[0].x, 0, each[0].y)
		at.y = ground_height(at)
		var post := _prop(at, each[1], 14)
		post.called = "gibbet"
		post.add_block(Vector3(0.3, 4.4, 0.3), Vector3(0, 2.2, 0))
		give_look(post, "gibbet", _draw_gibbet)


## Timber between tall stone piers. The sides are high enough to duck behind.
func _bridge(from: Vector2, to: Vector2, spans: int) -> void:
	var step := (to - from) / spans
	var length := step.length()
	var turn := atan2(step.x, step.y)
	for i in spans:
		var at := from + step * (i + 0.5)
		var span := _prop(Vector3(at.x, 0, at.y), turn, 90)
		span.called = "bridge"
		span.add_block(Vector3(DECK * 2, 0.24, length), Vector3(0, -0.08, 0))
		for x: float in [-1.0, 1.0]:
			span.add_block(Vector3(0.16, 1.0, length), Vector3(x * (DECK - 0.08), 0.5, 0))
		give_look(span, "palace bridge %.2f" % length, _draw_span.bind(length))
	for i in range(1, spans):
		var at := from + step * i
		var pier := _prop(Vector3(at.x, 0, at.y), turn, 300)
		pier.called = "pier"
		pier.stone = true
		pier.add_block(Vector3(3.2, -bed + 0.4, 1.1), Vector3(0, bed / 2 - 0.35, 0))
		give_look(pier, "palace pier", _draw_pier)


func _draw_span(m: Masonry, length: float) -> void:
	var dark := Color(0.40, 0.37, 0.36)
	for k in 11:
		var z := (k - 5) * length / 11
		m.beam(Vector3(-DECK - m.random(0, 0.12), 0.0, z), Vector3(DECK + m.random(0, 0.12), 0.0, z), length / 11 - 0.02, 0.08, Masonry.OAK, Vector3.UP)
	for x: float in [-1.0, 1.0]:
		m.beam(Vector3(x * 1.3, -0.20, -length / 2), Vector3(x * 1.3, -0.20, length / 2), 0.24, 0.26)
		m.beam(Vector3(x * DECK, 0.98, -length / 2), Vector3(x * DECK, 0.98, length / 2), 0.13, 0.13)
		m.beam(Vector3(x * DECK, 0.12, -length / 2), Vector3(x * DECK, 0.12, length / 2), 0.11, 0.11)
		for k in 9:
			var z := (k - 4) * length / 9
			m.block(Vector3(0.05, 0.86, length / 9 - 0.015), Transform3D(Basis(), Vector3(x * (DECK - 0.03), 0.54, z)), Masonry.BOARDS, dark)
		m.beam(Vector3(x * DECK, -0.2, -length / 2 + 0.1), Vector3(x * DECK, 1.35, -length / 2 + 0.1), 0.17, 0.17)
		m.limb(Vector3(x * DECK, 1.35, -length / 2 + 0.1), Vector3(x * DECK, 1.75, -length / 2 + 0.1), 0.06, 0.0, 4, Masonry.CANVAS, Color(0.10, 0.10, 0.11))
		# Struts down to the piers.
		for end: float in [-1.0, 1.0]:
			m.beam(Vector3(x * 1.2, -0.25, end * length * 0.12), Vector3(x * 1.2, -1.5, end * (length / 2 - 0.4)), 0.17, 0.17)


func _draw_pier(m: Masonry) -> void:
	var low := bed - 0.6
	m.box(Vector3(3.0, -low - 0.42, 0.95), Vector3(0, (low - 0.42) / 2, 0), Masonry.RUBBLE)
	m.box(Vector3(3.3, 0.24, 1.2), Vector3(0, -0.52, 0), Masonry.ASHLAR)
	m.box(Vector3(3.3, 0.18, 1.15), Vector3(0, bed * 0.55, 0), Masonry.ASHLAR)
	m.box(Vector3(3.5, 1.4, 1.4), Vector3(0, bed + 0.2, 0), Masonry.RUBBLE)


func _draw_gibbet(m: Masonry) -> void:
	var iron := Color(0.11, 0.10, 0.10)
	var bone := Color(0.62, 0.57, 0.46)
	m.beam(Vector3(0, -0.4, 0), Vector3(0, 4.4, 0), 0.24, 0.24)
	m.beam(Vector3(0, 4.2, 0), Vector3(1.35, 4.2, 0), 0.18, 0.18)
	m.beam(Vector3(0, 3.4, 0), Vector3(0.8, 4.15, 0), 0.13, 0.13)
	m.limb(Vector3(1.2, 4.15, 0), Vector3(1.2, 3.55, 0), 0.02, 0.02, 4, Masonry.CANVAS, iron)
	for i in 7:
		var out := Vector3(cos(i * TAU / 7), 0, sin(i * TAU / 7))
		var from := Vector3(1.2, 3.55, 0)
		for y: Array in [[0.0, 0.0, 0.25, 0.30], [0.25, 0.30, 1.35, 0.26], [1.35, 0.26, 1.75, 0.0]]:
			m.limb(from + out * y[1] + Vector3.DOWN * y[0], from + out * y[3] + Vector3.DOWN * y[2], 0.016, 0.016, 4, Masonry.CANVAS, iron)
	for y: float in [3.28, 2.75, 2.22]:
		for i in 10:
			var a := i * TAU / 10
			var b := (i + 1) * TAU / 10
			m.limb(Vector3(1.2 + cos(a) * 0.29, y, sin(a) * 0.29), Vector3(1.2 + cos(b) * 0.29, y, sin(b) * 0.29), 0.018, 0.018, 4, Masonry.CANVAS, iron)
	m.ball(Vector3(1.24, 3.08, 0.05), 0.12, bone, 1.15)
	m.limb(Vector3(1.22, 2.95, 0.03), Vector3(1.16, 2.35, -0.04), 0.035, 0.05, 5, Masonry.CANVAS, bone)
	for i in 4:
		var y := 2.84 - i * 0.10
		for x: float in [-1.0, 1.0]:
			m.limb(Vector3(1.2, y, 0), Vector3(1.2 + x * 0.14, y - 0.05, 0.10), 0.014, 0.010, 4, Masonry.CANVAS, bone)
	m.limb(Vector3(1.10, 2.35, 0), Vector3(1.05, 1.95, 0.12), 0.03, 0.02, 5, Masonry.CANVAS, bone)
	m.limb(Vector3(1.24, 2.35, 0), Vector3(1.32, 1.98, 0.10), 0.03, 0.02, 5, Masonry.CANVAS, bone)


## The palace grows out of the rock: slabs of it stand up round the lip of the ravine.
func _crags() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1441
	for from: Array in [[Vector2(-1, -9), 84], [PINNACLE, 14]]:
		for i in from[1]:
			var way := Vector2.from_angle((i + rng.randf_range(-0.3, 0.3)) * TAU / from[1])
			var out := 1.0
			var at := Vector3.ZERO
			while out < 40.0 and (out < 2.0 or _past_bank(at) < 0.4):
				out += 0.25
				at = Vector3(from[0].x + way.x * out, 0, from[0].y + way.y * out)
			if maxf(absf(at.x), absf(at.z)) > half_size - 1.0 or _path(at).y < 1.9 or _near_bridge(at) < DECK + 1.3:
				continue
			var crag := MeshInstance3D.new()
			crag.mesh = Masonry.shape("crag %d" % (i % 5), _draw_crag)
			crag.material_override = Masonry.material("scenery")
			crag.transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.y) + rng.randf_range(-0.7, 0.7)), Vector3(at.x, ground_height(at) - rng.randf_range(1.6, 2.6), at.z)).scaled_local(Vector3.ONE * rng.randf_range(0.7, 1.25))
			add_child(crag)


func _near_bridge(p: Vector3) -> float:
	var nearest := INF
	for i in range(0, BRIDGES.size(), 2):
		nearest = minf(nearest, _flat(p).distance_to(Geometry2D.get_closest_point_to_segment(_flat(p), BRIDGES[i], BRIDGES[i + 1])))
	return nearest


func _draw_crag(m: Masonry) -> void:
	for j in 5:
		var lean := Basis.from_euler(Vector3(m.random(-0.05, 0.45), m.random(-0.6, 0.6), m.random(-0.30, 0.30)))
		var tall := m.random(1.6, 3.6)
		m.block(Vector3(m.random(0.5, 1.2), tall, m.random(0.5, 1.0)), Transform3D(lean, Vector3(m.random(-0.9, 0.9), tall * 0.40, m.random(-0.4, 0.5))), Masonry.ROCK, Color(0.50, 0.47, 0.50))

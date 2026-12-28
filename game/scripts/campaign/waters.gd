class_name Waters
extends RefCounted
## The hills, rivers, lakes, bogs and islands of the twelve counties. Water
## rises in the high ground and runs down to the sea, so the hills say where the
## rivers can go. Places that monsters live in have no say in it.

## High ground, as ridges from one point to another: how high they stand, and
## how far they reach to each side.
const HILLS := [
	# The mountains in the north east, and the range beyond them.
	[Vector2(1040, 150), Vector2(1330, 170), 900.0, 95.0],
	[Vector2(1500, 180), Vector2(1580, 620), 1000.0, 105.0],
	# The fells on each side of the long northern valley.
	[Vector2(440, 126), Vector2(1000, 128), 400.0, 34.0],
	[Vector2(680, 304), Vector2(930, 292), 400.0, 34.0],
	[Vector2(440, 306), Vector2(560, 306), 190.0, 26.0],
	# Drummoor, and its spur towards the mountains of Caer Luan.
	[Vector2(500, 385), Vector2(590, 400), 470.0, 75.0],
	[Vector2(520, 440), Vector2(470, 610), 400.0, 60.0],
	[Vector2(470, 610), Vector2(365, 655), 330.0, 48.0],
	[Vector2(305, 730), Vector2(355, 790), 200.0, 30.0],
	# Inishgarve.
	[Vector2(230, 395), Vector2(300, 395), 170.0, 36.0],
	[Vector2(250, 530), Vector2(330, 535), 160.0, 30.0],
	# The low hills between the rivers of the south and east.
	[Vector2(650, 345), Vector2(790, 400), 210.0, 45.0],
	[Vector2(764, 668), Vector2(764, 700), 90.0, 28.0],
	[Vector2(604, 640), Vector2(626, 760), 120.0, 30.0],
	[Vector2(1040, 330), Vector2(1030, 480), 260.0, 48.0],
	[Vector2(975, 610), Vector2(965, 790), 120.0, 34.0],
	[Vector2(1200, 660), Vector2(1190, 760), 130.0, 36.0],
	[Vector2(1310, 420), Vector2(1330, 440), 160.0, 38.0],
]
## Courses from the source down to the sea, or to the river in "into" that they
## join. wide: how wide they are drawn at the source and at the mouth.
const RIVERS := [
	{"name": "the Averel", "wide": Vector2(1.6, 7.0), "course": [Vector2(1076, 224), Vector2(1066, 268), Vector2(1020, 302), Vector2(962, 336), Vector2(938, 402), Vector2(922, 470), Vector2(872, 520), Vector2(858, 580), Vector2(838, 640), Vector2(838, 704), Vector2(806, 750), Vector2(806, 818), Vector2(830, 874), Vector2(832, 908), Vector2(808, 944), Vector2(808, 988)]},
	{"name": "the Harrow", "wide": Vector2(1.4, 5.5), "course": [Vector2(588, 420), Vector2(610, 470), Vector2(628, 536), Vector2(662, 556), Vector2(714, 586), Vector2(716, 640), Vector2(706, 690), Vector2(694, 750), Vector2(684, 812), Vector2(700, 870), Vector2(700, 925), Vector2(706, 990)]},
	{"name": "the Mere Water", "wide": Vector2(2.4, 6.0), "course": [Vector2(1452, 322), Vector2(1398, 352), Vector2(1325, 350), Vector2(1258, 396), Vector2(1218, 440), Vector2(1190, 510), Vector2(1140, 560), Vector2(1108, 630), Vector2(1086, 690), Vector2(1056, 760), Vector2(1052, 815), Vector2(1062, 880)]},
	{"name": "the Hrafn", "wide": Vector2(2.0, 5.5), "course": [Vector2(966, 176), Vector2(910, 184), Vector2(866, 204), Vector2(790, 206), Vector2(700, 214), Vector2(640, 224), Vector2(560, 222), Vector2(500, 234), Vector2(452, 218), Vector2(396, 206)]},
	{"name": "the Blackwater", "wide": Vector2(1.4, 4.2), "course": [Vector2(470, 440), Vector2(424, 442), Vector2(374, 456), Vector2(322, 462), Vector2(262, 460), Vector2(214, 450), Vector2(170, 440)]},
	{"name": "the Shiel", "wide": Vector2(1.4, 3.8), "course": [Vector2(512, 336), Vector2(486, 318), Vector2(440, 316), Vector2(400, 326), Vector2(366, 308), Vector2(336, 276)]},
	{"name": "the Garrow", "wide": Vector2(1.2, 3.4), "course": [Vector2(446, 588), Vector2(400, 588), Vector2(360, 566), Vector2(322, 568), Vector2(290, 581), Vector2(262, 588)]},
	{"name": "the Luan", "wide": Vector2(1.4, 4.4), "course": [Vector2(470, 640), Vector2(464, 690), Vector2(430, 720), Vector2(420, 770), Vector2(434, 800), Vector2(432, 836)]},
	{"name": "the Ddu", "wide": Vector2(1.2, 3.0), "course": [Vector2(345, 664), Vector2(306, 660), Vector2(280, 648), Vector2(250, 640)]},
	{"name": "the Thorn", "wide": Vector2(1.2, 4.2), "course": [Vector2(508, 610), Vector2(530, 660), Vector2(556, 705), Vector2(564, 760), Vector2(540, 806), Vector2(524, 860)]},
	{"name": "the Is", "wide": Vector2(1.2, 3.0), "course": [Vector2(540, 134), Vector2(552, 108), Vector2(549, 70)]},
	{"name": "the Var", "wide": Vector2(1.2, 3.0), "course": [Vector2(862, 118), Vector2(850, 84), Vector2(856, 10)]},
	{"name": "the Hvit", "wide": Vector2(1.2, 3.2), "course": [Vector2(1130, 116), Vector2(1104, 80), Vector2(1106, 15)]},
	{"name": "the King's Water", "wide": Vector2(1.2, 3.2), "into": "the Averel", "course": [Vector2(668, 392), Vector2(680, 440), Vector2(686, 500), Vector2(740, 528), Vector2(776, 584), Vector2(842, 626)]},
	{"name": "the Char", "wide": Vector2(1.2, 2.8), "into": "the Averel", "course": [Vector2(1030, 436), Vector2(988, 452), Vector2(948, 480), Vector2(904, 492)]},
	{"name": "the Deep Beck", "wide": Vector2(1.2, 3.0), "into": "the Mere Water", "course": [Vector2(1192, 282), Vector2(1172, 340), Vector2(1178, 400), Vector2(1218, 440)]},
	{"name": "the Mirk", "wide": Vector2(1.2, 3.2), "into": "the Mere Water", "course": [Vector2(1504, 392), Vector2(1492, 452), Vector2(1436, 480), Vector2(1370, 494), Vector2(1310, 508), Vector2(1250, 504), Vector2(1190, 510)]},
]
## Lakes lie along a river, each from one end to the other and that far across.
const LAKES := [
	{"name": "Langvatn", "ends": [Vector2(698, 214), Vector2(852, 206)], "across": 25.0},
	{"name": "Llyn Luan", "ends": [Vector2(454, 698), Vector2(418, 780)], "across": 33.0},
	{"name": "the Wychmere", "ends": [Vector2(1424, 336), Vector2(1478, 312)], "across": 40.0},
]
## Wet ground that never dries: blanket bog on the high moors, where rain can't
## drain away, and fen where the slow rivers of the south come down to the sea.
const BOGS := [
	{"name": "Blackwater Moss", "at": Vector2(420, 450), "size": Vector2(56, 34), "fen": false},
	{"name": "Withy Moss", "at": Vector2(618, 506), "size": Vector2(40, 40), "fen": false},
	{"name": "the Reedham Fen", "at": Vector2(700, 806), "size": Vector2(44, 40), "fen": true},
	{"name": "the Eel Fen", "at": Vector2(832, 908), "size": Vector2(40, 34), "fen": true},
]
## Rocks and islands off the west, each with a size. Nobody goes there yet.
const ISLANDS := [
	[Vector2(76, 250), 15.0], [Vector2(104, 226), 8.0], [Vector2(62, 284), 6.0], [Vector2(142, 262), 7.0], [Vector2(128, 244), 4.0],
	[Vector2(74, 566), 17.0], [Vector2(92, 606), 13.0], [Vector2(76, 640), 10.0], [Vector2(98, 664), 7.0], [Vector2(80, 684), 5.0], [Vector2(64, 524), 6.0], [Vector2(66, 498), 4.0],
	[Vector2(118, 790), 9.0], [Vector2(100, 816), 6.0], [Vector2(134, 768), 4.0], [Vector2(196, 880), 7.0], [Vector2(214, 896), 4.0],
	[Vector2(250, 190), 10.0], [Vector2(262, 214), 5.0],
]
## The plains rise gently for this far from the shore.
const INLAND := 150.0
## How far apart the points of a drawn river are.
const STEP := 7.0

## The drawn course of each river, down to where it meets the sea or another
## river, and how wide it is at each point.
static var courses: Array[PackedVector2Array] = []
static var widths: Array[PackedFloat32Array] = []
static var lakes: Array[PackedVector2Array] = []
static var bogs: Array[PackedVector2Array] = []
static var islands: Array[PackedVector2Array] = []


## Works out the shapes. The coast must be known first.
static func survey() -> void:
	if not courses.is_empty():
		return
	for river: Dictionary in RIVERS:
		var course := _wander(river["course"])
		if "into" in river:
			course = _join(course, courses[named(river["into"])])
		else:
			course = _to_the_sea(course)
		var wide := PackedFloat32Array()
		for i in course.size():
			wide.append(lerpf(river["wide"].x, river["wide"].y, float(i) / (course.size() - 1)))
		courses.append(course)
		widths.append(wide)
	for lake: Dictionary in LAKES:
		lakes.append(_long_shape(lake["ends"][0], lake["ends"][1], lake["across"] / 2.0))
	for bog: Dictionary in BOGS:
		bogs.append(_blob(bog["at"], bog["size"]))
	for island: Array in ISLANDS:
		islands.append(_blob(island[0], Vector2(island[1] * 0.8, island[1])))


static func named(river: String) -> int:
	return range(RIVERS.size()).filter(func(i: int) -> bool: return RIVERS[i]["name"] == river)[0]


## How high the land is, in no particular unit. It falls to nothing at the sea.
static func height_at(p: Vector2) -> float:
	var height := 0.0
	for hill: Array in HILLS:
		var gap := Geometry2D.get_closest_point_to_segment(p, hill[0], hill[1]).distance_to(p)
		height += hill[2] * exp(-pow(gap / hill[3], 2.0) / 2.0)
	return height + 0.45 * minf(_from_the_sea(p), INLAND)


static func _from_the_sea(p: Vector2) -> float:
	var nearest := INF
	for i in Atlas.COAST.size():
		var a := Atlas.COAST[i]
		var b := Atlas.COAST[(i + 1) % Atlas.COAST.size()]
		# The mountains go on in the east.
		if minf(a.x, b.x) < 1300.0:
			nearest = minf(nearest, Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p))
	return nearest


## Bends a few points into a river.
static func _wander(course: Array) -> PackedVector2Array:
	var curve := Curve2D.new()
	for i in course.size():
		var pull: Vector2 = (course[mini(i + 1, course.size() - 1)] - course[maxi(i - 1, 0)]) / 5.0
		curve.add_point(course[i], -pull, pull)
	var river := PackedVector2Array()
	for p in curve.tessellate_even_length(5, STEP):
		river.append(p + Vector2(sin(p.y * 0.13 + p.x * 0.05), cos(p.x * 0.15 + p.y * 0.04)) * 4.5)
	return river


## A river as far as the shore.
static func _to_the_sea(course: PackedVector2Array) -> PackedVector2Array:
	for i in range(1, course.size()):
		if Geometry2D.is_point_in_polygon(course[i - 1], Atlas.coast) and not Geometry2D.is_point_in_polygon(course[i], Atlas.coast):
			var kept := course.slice(0, i)
			for k in Atlas.coast.size():
				var shore: Variant = Geometry2D.segment_intersects_segment(course[i - 1], course[i], Atlas.coast[k], Atlas.coast[(k + 1) % Atlas.coast.size()])
				if shore != null:
					kept.append(shore)
					break
			return kept
	return course


## A river as far as where it first meets another.
static func _join(course: PackedVector2Array, other: PackedVector2Array) -> PackedVector2Array:
	for i in range(1, course.size()):
		for k in range(1, other.size()):
			var meeting: Variant = Geometry2D.segment_intersects_segment(course[i - 1], course[i], other[k - 1], other[k])
			if meeting != null:
				var kept := course.slice(0, i)
				kept.append(meeting)
				return kept
	var nearest := other[0]
	for p in other:
		if p.distance_to(course[-1]) < nearest.distance_to(course[-1]):
			nearest = p
	course.append(nearest)
	return course


## Widest in the middle, with bays along its shores.
static func _long_shape(a: Vector2, b: Vector2, half: float) -> PackedVector2Array:
	var shape := PackedVector2Array()
	var across := (b - a).normalized().orthogonal()
	var steps := ceili(a.distance_to(b) / 5.0)
	for side: float in [1.0, -1.0]:
		for i in steps:
			var t := (i + 0.5) / steps if side > 0.0 else 1.0 - (i + 0.5) / steps
			var out := pow(sin(t * PI), 0.55) * (1.0 + 0.16 * sin(t * 11.0 + side * 2.0) + 0.10 * sin(t * 23.0 + side))
			shape.append(a.lerp(b, t) + across * (side * out + 0.35 * sin(t * PI * 2.0)) * half)
	return shape


static func _blob(at: Vector2, size: Vector2) -> PackedVector2Array:
	var shape := PackedVector2Array()
	for i in 22:
		var turn := i * TAU / 22
		var out := 1.0 + 0.13 * sin(turn * 2.0 + at.x) + 0.12 * sin(turn * 3.0 + at.y) + 0.07 * sin(turn * 5.0 + at.x * 0.7)
		shape.append(at + Vector2.from_angle(turn) * size * out)
	return shape


# --- One hundred ---

## The rivers in a hundred that run at least this far there, by number.
const FAR_ENOUGH := 34.0


static func rivers_in(hundred: int) -> Array:
	return range(courses.size()).filter(func(river: int) -> bool:
		var length := 0.0
		for part in Geometry2D.intersect_polyline_with_polygon(courses[river], Atlas.cells[hundred]):
			for i in part.size() - 1:
				length += part[i].distance_to(part[i + 1])
		return length >= FAR_ENOUGH)


## The number of the lake that a hundred has a good share of, or -1.
static func lake_in(hundred: int) -> int:
	return _share_of(lakes, hundred, 260.0)


static func bog_in(hundred: int) -> int:
	return _share_of(bogs, hundred, 900.0)


static func _share_of(shapes: Array[PackedVector2Array], hundred: int, enough: float) -> int:
	for i in shapes.size():
		var area := 0.0
		for part in Geometry2D.intersect_polygons(shapes[i], Atlas.cells[hundred]):
			area += Atlas.area_of(part)
		if area >= enough:
			return i
	return -1


## What the player is told of the water in a hundred, or nothing.
static func describe(hundred: int) -> String:
	var parts := PackedStringArray()
	var rivers := rivers_in(hundred).map(func(river: int) -> String: return RIVERS[river]["name"])
	if rivers:
		parts.append("%s %s through it" % [Words.list(rivers), "runs" if rivers.size() == 1 else "run"])
	for wet: Array in [[LAKES, lake_in(hundred)], [BOGS, bog_in(hundred)]]:
		if wet[1] >= 0 and wet[0][wet[1]]["name"] != Atlas.name_of(hundred):
			parts.append("%s lies in it" % wet[0][wet[1]]["name"])
	var told := ", and ".join(parts)
	return told.left(1).to_upper() + told.substr(1)

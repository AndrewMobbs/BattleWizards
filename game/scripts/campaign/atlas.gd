class_name Atlas
extends RefCounted
## The lie of the land in the strategic game: twelve counties of six hundreds,
## their borders, and who they border. It never changes during a game. The
## first hundred of each county has its castle.

const SIZE := Vector2(1600, 1000)

## land: sets what its hundreds are like to fight over. people: from 1 to 5, and
## brings power and riches. welcome: how willingly they live under magic, out
## of 100. order: how well the law is kept when the game starts, out of 100.
## support: how much independence, the college, the witchfinders and the Foe each
## have at the start, which adds up to 100. See Allegiance. ruler: who rules it when
## the game starts, if anyone does, with how tight a grip and how corrupt it is by
## then. Saltmarch was only taken lately. See County. castle: the style of its castle, if that isn't
## like the rest of its land.
const COUNTIES := [
	{"name": "Inishgarve", "at": Vector2(250, 400), "land": "coast", "people": 1, "welcome": 85, "order": 75, "support": [35, 60, 3, 2], "ruler": Faction.PLAYER, "hundreds": ["Dun Garve", "Teampall", "Carrick Ree", "Sealstrand", "Cloghmor", "Annagh"]},
	{"name": "Caer Luan", "at": Vector2(330, 690), "land": "coast", "people": 2, "welcome": 80, "order": 80, "support": [12, 83, 3, 2], "ruler": Faction.PLAYER, "castle": "college", "hundreds": ["Caer Luan", "Porthwen", "Llanfaen", "Nant Gwyllt", "Tregarrow", "Morfa Ddu"]},
	{"name": "Drummoor", "at": Vector2(520, 460), "land": "moor", "people": 1, "welcome": 60, "order": 60, "support": [53, 41, 3, 3], "hundreds": ["Drum Castle", "Cairnhead", "Blackwater Moss", "Glenshiel", "The Nine Sisters", "Withy Moss"]},
	{"name": "Hrafnmark", "at": Vector2(470, 170), "land": "waste", "people": 1, "welcome": 55, "order": 60, "support": [59, 34, 4, 3], "hundreds": ["Hrafnborg", "Kaldvik", "Ormsness", "Thingvold", "Skaldic", "Isfjord"]},
	{"name": "Skarnholt", "at": Vector2(800, 150), "land": "waste", "people": 1, "welcome": 50, "order": 60, "support": [59, 30, 3, 8], "hundreds": ["Skarnborg", "Ulfdal", "Frostheim", "Varghol", "Langeskar", "Grimsby Fell"]},
	{"name": "Jotnafell", "at": Vector2(1130, 170), "land": "mountain", "people": 1, "welcome": 45, "order": 55, "support": [62, 19, 5, 14], "hundreds": ["Jotnahall", "Stonegate", "Hvitfell", "Troll's Stair", "Bleakrigg", "Eldarn"]},
	{"name": "Averelshire", "at": Vector2(800, 430), "land": "lowland", "people": 4, "welcome": 25, "order": 70, "support": [64, 13, 20, 3], "hundreds": ["Averel Castle", "Market Averel", "Hollinshaw", "Barrowdene", "Long Ditton Moor", "Kingsford"]},
	{"name": "Thornwold", "at": Vector2(1070, 460), "land": "forest", "people": 2, "welcome": 35, "order": 50, "support": [59, 15, 10, 16], "hundreds": ["Thornkeep", "Charwood", "Hexley", "Deepholm", "Owlers", "Foresters' Oak"]},
	{"name": "Blackwold", "at": Vector2(1360, 400), "land": "forest", "people": 1, "welcome": 30, "order": 90, "support": [6, 2, 2, 90], "ruler": Faction.FOE, "grip": 100.0, "corruption": 100.0, "castle": "palace", "hundreds": ["The Black Palace", "Dolorous Edge", "Mirkhanger", "Gallowdale", "Hollow Pines", "Wychmere"]},
	{"name": "Harrowdene", "at": Vector2(630, 710), "land": "lowland", "people": 4, "welcome": 20, "order": 28, "support": [58, 14, 23, 5], "hundreds": ["Harrow Castle", "Thornwick", "Abbots Lea", "Millbridge", "Summerfold", "Cold Hatch"]},
	{"name": "Oldminster", "at": Vector2(980, 720), "land": "lowland", "people": 5, "welcome": 10, "order": 85, "support": [10, 3, 85, 2], "ruler": Faction.WITCHFINDERS, "grip": 100.0, "hundreds": ["Minster Palace", "Oldminster", "Candlegate", "Bishopsfield", "Fairhaven", "Weavers' Cross"]},
	{"name": "Saltmarch", "at": Vector2(760, 890), "land": "lowland", "people": 3, "welcome": 20, "order": 70, "support": [34, 6, 57, 3], "ruler": Faction.WITCHFINDERS, "hundreds": ["Marshal's Tower", "Saltry", "Eelbridge", "Gunfleet", "Staithe", "Reedham St Loy"]},
]
const COUNTY_SHAPE := {"name": TYPE_STRING, "at": TYPE_VECTOR2, "land": TYPE_STRING, "people": TYPE_INT, "welcome": TYPE_INT, "order": TYPE_INT, "support": TYPE_ARRAY, "hundreds": TYPE_ARRAY, "ruler?": TYPE_INT, "grip?": TYPE_FLOAT, "corruption?": TYPE_FLOAT, "castle?": TYPE_STRING}
const HUNDREDS := 6
## The Foe's own county.
const BLACKWOLD := 8
## The hundred of the college, which is the castle of its county.
const COLLEGE := 6
## Hundreds in the north and west that belong to a creature. People live in the
## rest of those counties. Each is in the country and beside the kind of water
## that its stories come from. See art/beasts/README.md.
const LAIRS := {
	"Sealstrand": "aughisky", "Cloghmor": "cu_sidhe", "Nant Gwyllt": "ceffyl_dwr", "Morfa Ddu": "twrch_trwyth",
	"Glenshiel": "kelpie", "The Nine Sisters": "cu_sith", "Withy Moss": "redcap",
	"Ormsness": "lindworm", "Skaldic": "nuckelavee", "Ulfdal": "varg", "Varghol": "varg", "Frostheim": "draugr",
	"Hvitfell": "varg", "Troll's Stair": "troll", "Bleakrigg": "draugr",
}

## Hundreds that bandits have the run of when the game starts, near enough to the
## college to be its first battles.
const LAWLESS := ["Thornwick", "Abbots Lea", "Cold Hatch"]
const ORDER_OF_LAWLESS := 8.0

## The county where people are still told the old tales. See BogLight.
const OLD_TALES := "Saltmarch"

## Hundreds that lead a movement in their county: which, and how much more of the
## support it has there.
const MOVEMENTS := {
	"Carrick Ree": [Faction.NOBODY, 25.0], "Gunfleet": [Faction.NOBODY, 20.0], "Reedham St Loy": [Faction.NOBODY, 15.0], "Cairnhead": [Faction.PLAYER, 12.0],
	"Market Averel": [Faction.WITCHFINDERS, 15.0], "Summerfold": [Faction.WITCHFINDERS, 15.0], "Owlers": [Faction.FOE, 12.0], "Bleakrigg": [Faction.FOE, 10.0],
}
## Roughly how far the land reaches. The hundreds spread out in this before the
## sea cuts into it, so the shape of the coast doesn't move those inland.
const EXTENT: PackedVector2Array = [
	Vector2(330, 90), Vector2(400, 40), Vector2(520, 62), Vector2(640, 30), Vector2(760, 48), Vector2(900, 22), Vector2(1040, 40), Vector2(1200, 26), Vector2(1320, 70),
	Vector2(1370, 170), Vector2(1470, 240), Vector2(1520, 360), Vector2(1510, 500), Vector2(1440, 580), Vector2(1310, 600), Vector2(1230, 680), Vector2(1200, 800),
	Vector2(1110, 860), Vector2(1000, 850), Vector2(930, 910), Vector2(850, 960), Vector2(720, 975), Vector2(610, 940), Vector2(560, 850), Vector2(470, 830), Vector2(400, 870),
	Vector2(270, 860), Vector2(180, 800), Vector2(250, 750), Vector2(160, 700), Vector2(230, 640), Vector2(270, 580), Vector2(180, 560), Vector2(110, 480), Vector2(190, 440),
	Vector2(90, 390), Vector2(130, 310), Vector2(210, 330), Vector2(200, 250), Vector2(310, 270), Vector2(370, 220), Vector2(300, 170)]
## Clockwise from the north west. Ice cut the west into long sea-lochs, with
## headlands between them. The land ends at mountains in the east.
const COAST: PackedVector2Array = [
	Vector2(292, 128), Vector2(312, 92), Vector2(372, 98), Vector2(376, 84), Vector2(346, 62), Vector2(392, 36), Vector2(462, 52), Vector2(526, 50), Vector2(541, 88), Vector2(554, 84), Vector2(562, 44),
	Vector2(640, 30), Vector2(760, 48), Vector2(900, 22), Vector2(1040, 40), Vector2(1200, 26), Vector2(1320, 70),
	Vector2(1370, 170), Vector2(1470, 240), Vector2(1520, 360), Vector2(1510, 500), Vector2(1440, 580), Vector2(1310, 600), Vector2(1230, 680), Vector2(1200, 800),
	Vector2(1110, 860), Vector2(1000, 850), Vector2(930, 910), Vector2(850, 960), Vector2(720, 975), Vector2(610, 940), Vector2(560, 850), Vector2(492, 836),
	Vector2(450, 852), Vector2(443, 834), Vector2(434, 812), Vector2(430, 813), Vector2(422, 838), Vector2(414, 868), Vector2(384, 884), Vector2(354, 872), Vector2(337, 846), Vector2(331, 830), Vector2(328, 846), Vector2(318, 868), Vector2(286, 888), Vector2(250, 866), Vector2(226, 838), Vector2(214, 852), Vector2(188, 842), Vector2(160, 808), Vector2(176, 792),
	Vector2(220, 784), Vector2(258, 768), Vector2(276, 758), Vector2(256, 753), Vector2(214, 756), Vector2(178, 762), Vector2(140, 744), Vector2(120, 712), Vector2(136, 696), Vector2(158, 702), Vector2(172, 698), Vector2(160, 688), Vector2(146, 676), Vector2(180, 668), Vector2(222, 662), Vector2(250, 650), Vector2(270, 640), Vector2(248, 635), Vector2(214, 634), Vector2(178, 646), Vector2(146, 626), Vector2(160, 608),
	Vector2(200, 606), Vector2(240, 602), Vector2(276, 591), Vector2(295, 581), Vector2(274, 575), Vector2(236, 576), Vector2(196, 584), Vector2(150, 572), Vector2(112, 540), Vector2(124, 526), Vector2(152, 525), Vector2(168, 518), Vector2(150, 512), Vector2(122, 505), Vector2(88, 490), Vector2(92, 468), Vector2(140, 462), Vector2(172, 448), Vector2(188, 440), Vector2(170, 434), Vector2(138, 438), Vector2(98, 436),
	Vector2(66, 410), Vector2(74, 388), Vector2(110, 387), Vector2(126, 380), Vector2(108, 373), Vector2(72, 364), Vector2(80, 338), Vector2(118, 340), Vector2(96, 312), Vector2(112, 288), Vector2(146, 300), Vector2(172, 322), Vector2(200, 343), Vector2(217, 349), Vector2(208, 328), Vector2(194, 302), Vector2(178, 268), Vector2(190, 236), Vector2(222, 230), Vector2(234, 250), Vector2(243, 268), Vector2(249, 250), Vector2(252, 226),
	Vector2(276, 228), Vector2(302, 256), Vector2(328, 282), Vector2(348, 292), Vector2(341, 272), Vector2(326, 252), Vector2(320, 236), Vector2(342, 229), Vector2(376, 222), Vector2(394, 216), Vector2(414, 204), Vector2(392, 201), Vector2(366, 205), Vector2(312, 206), Vector2(284, 176), Vector2(290, 152), Vector2(318, 153), Vector2(334, 148), Vector2(316, 143)]
## The unmapped country beyond the mountains. Where the land meets this, there is
## no sea.
const BEYOND: PackedVector2Array = [Vector2(1300, 62), Vector2(1380, 40), Vector2(1470, 58), Vector2(1560, 30), Vector2(1610, 44), Vector2(1610, 664), Vector2(1540, 640), Vector2(1440, 652), Vector2(1370, 622), Vector2(1310, 604)]
## Hundreds that change places once the land has been divided, so that Sealstrand
## and Morfa Ddu, whose creatures come out of the sea, are beside it.
const SWAPPED := {3: 5, 11: 9}

## Hundreds whose middles are further apart than this can't touch.
const TOO_FAR := 260.0

## Outline of every hundred, the middle of each, and the numbers of those it
## borders. Hundreds are numbered through the counties in order.
static var cells: Array[PackedVector2Array] = []
static var middles := PackedVector2Array()
static var borders: Array[PackedInt32Array] = []
static var coast := PackedVector2Array()
static var _coastal: Array[bool] = []


static func county_of(hundred: int) -> int:
	return hundred / HUNDREDS


## The name of the county that a hundred is in, or nothing if it is on no map.
static func county_around(called: String) -> String:
	for county: Dictionary in COUNTIES:
		if called in county["hundreds"]:
			return county["name"]
	return ""


static func castle_of(county: int) -> int:
	return county * HUNDREDS


static func is_castle(hundred: int) -> bool:
	return hundred % HUNDREDS == 0


static func name_of(hundred: int) -> String:
	return COUNTIES[county_of(hundred)]["hundreds"][hundred % HUNDREDS]


## Its name as it's written in the middle of a sentence.
static func in_a_sentence(hundred: int) -> String:
	var name := name_of(hundred)
	return "the " + name.trim_prefix("The ") if name.begins_with("The ") else name


## The wild kind of land that a hundred is in, or nothing in tamer counties.
static func outland_of(hundred: int) -> String:
	var land: String = COUNTIES[county_of(hundred)]["land"]
	return land if land in OutlandMap.LANDS else ""


## What a hundred is like to fight over.
static func kind_of(hundred: int) -> Hundred.Kind:
	if is_castle(hundred):
		return Hundred.Kind.CASTLE
	if hundred % HUNDREDS == 1 and COUNTIES[county_of(hundred)]["people"] >= 3:
		return Hundred.Kind.TOWN
	if outland_of(hundred):
		return Hundred.Kind.WILD if name_of(hundred) in LAIRS else Hundred.Kind.FARM
	var farms: int = {"lowland": 4, "forest": 1}.get(COUNTIES[county_of(hundred)]["land"], 1)
	return Hundred.Kind.FARM if hundred % HUNDREDS <= farms else Hundred.Kind.WILD


## Whether any of its edge is on the sea.
static func is_coastal(hundred: int) -> bool:
	return _coastal[hundred]


static func hundreds_of(county: int) -> Array:
	return range(county * HUNDREDS, (county + 1) * HUNDREDS)


## Divides the land up. The middles spread out until all are of a similar size.
static func survey() -> void:
	if not cells.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1531
	var sites := PackedVector2Array()
	for county: Dictionary in COUNTIES:
		var turn := rng.randf() * TAU
		sites.append(county["at"])
		for i in HUNDREDS - 1:
			sites.append(county["at"] + Vector2.from_angle(turn + i * TAU / (HUNDREDS - 1)) * rng.randf_range(75, 105))
	for step in 14:
		for i in sites.size():
			var cell := biggest(Geometry2D.intersect_polygons(_cell(sites, i), EXTENT))
			if not cell.is_empty():
				var pull := middle_of(cell).lerp(COUNTIES[county_of(i)]["at"], 0.06)
				sites[i] = sites[i].lerp(pull, 0.8)
	for i: int in SWAPPED:
		var site := sites[i]
		sites[i] = sites[SWAPPED[i]]
		sites[SWAPPED[i]] = site
	coast = roughen(COAST)
	var beyond := roughen(BEYOND)
	# A set of places, rounded so that those worked out twice are the same.
	var shore := {}
	for p in coast:
		if not Geometry2D.is_point_in_polygon(p, beyond):
			shore[p.snappedf(0.1)] = true
	for i in sites.size():
		var cell := biggest(Geometry2D.intersect_polygons(roughen(_cell(sites, i)), coast))
		cells.append(cell)
		middles.append(middle_of(cell))
		# Two of its corners, because one may only be where its neighbours meet.
		_coastal.append(Array(cell).filter(func(corner: Vector2) -> bool: return shore.has(corner.snappedf(0.1))).size() >= 2)
	for i in sites.size():
		var near := PackedInt32Array()
		for j in sites.size():
			if i != j and sites[i].distance_to(sites[j]) < TOO_FAR and _shares_border(sites, i, j):
				near.append(j)
		borders.append(near)
	Waters.survey()
	Roads.survey()


## All the land nearer to one site than to any other.
static func _cell(sites: PackedVector2Array, i: int) -> PackedVector2Array:
	var cell := PackedVector2Array([Vector2(-200, -200), Vector2(SIZE.x + 200, -200), SIZE + Vector2(200, 200), Vector2(-200, SIZE.y + 200)])
	for j in sites.size():
		if j == i:
			continue
		var middle := (sites[i] + sites[j]) / 2.0
		var towards := (sites[j] - sites[i]).normalized()
		var kept := PackedVector2Array()
		for k in cell.size():
			var a := cell[k]
			var b := cell[(k + 1) % cell.size()]
			var da := (a - middle).dot(towards)
			var db := (b - middle).dot(towards)
			if da <= 0.0:
				kept.append(a)
			if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
				kept.append(a.lerp(b, da / (da - db)))
		cell = kept
	return cell


## Whether two cells meet along a stretch of dry land.
static func _shares_border(sites: PackedVector2Array, i: int, j: int) -> bool:
	var middle := (sites[i] + sites[j]) / 2.0
	var along := (sites[j] - sites[i]).normalized().orthogonal()
	var found := 0
	for step in range(-40, 41):
		var p := middle + along * step * 5.0
		var gap := p.distance_to(sites[i])
		if Geometry2D.is_point_in_polygon(p, coast) and not Array(sites).any(func(site: Vector2) -> bool: return site.distance_to(p) < gap - 0.01):
			found += 1
	return found >= 4


## Bends straight edges. The bend depends only on the place, so two cells still
## meet exactly.
static func roughen(outline: PackedVector2Array) -> PackedVector2Array:
	var rough := PackedVector2Array()
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var parts := maxi(1, roundi(a.distance_to(b) / 9.0))
		for part in parts:
			var p := a.lerp(b, float(part) / parts)
			rough.append(p + Vector2(sin(p.y * 0.071 + sin(p.x * 0.05) * 2.0), sin(p.x * 0.067 + 2.0 + sin(p.y * 0.06) * 2.0)) * 5.0 \
					+ Vector2(sin(p.y * 0.31), cos(p.x * 0.29)) * 1.8)
	return rough


static func biggest(shapes: Array[PackedVector2Array]) -> PackedVector2Array:
	var best := PackedVector2Array()
	for shape in shapes:
		if not Geometry2D.is_polygon_clockwise(shape) and area_of(shape) > area_of(best):
			best = shape
	return best


static func area_of(outline: PackedVector2Array) -> float:
	var sum := 0.0
	for i in outline.size():
		sum += outline[i].cross(outline[(i + 1) % outline.size()])
	return absf(sum) / 2.0


static func middle_of(outline: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	var area := 0.0
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		sum += (a + b) * a.cross(b)
		area += a.cross(b)
	return sum / (3.0 * area) if absf(area) > 0.001 else outline[0]


static func hundred_at(p: Vector2) -> int:
	for i in cells.size():
		if Geometry2D.is_point_in_polygon(p, cells[i]):
			return i
	return -1

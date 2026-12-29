class_name MarketTown
extends TownMap
## A market town grown from a seed on one of several kinds of plan. See TownPlan.
## The same name and seed always give the same town. Market Averel is older than
## this, and has a TownMap of its own.

## What each town of the county map is known for. Wealth runs from 0 to 2. It
## brings brick, slate and a third storey.
const TOWNS := {
	"Thornwick": {"shape": "wedge", "beasts": true, "wealth": 0},
	"Oldminster": {"shape": "square", "beasts": false, "wealth": 2},
	"Saltry": {"shape": "street", "beasts": true, "wealth": 1},
}
## The most houses along the streets besides the inn, and the most buildings
## behind those.
const MOST_HOUSES := 13
const MOST_BEHIND := 7
## What is sold in the beast market, with how many fill a pen.
const LOTS := [["cow", 2], ["sheep", 4], ["pig", 2]]
const HURDLE := 2.04
## Room to walk between any two things in the way.
const WAY_BY := 1.3
## From the middle of a town to the nearer bank of its river, and how far below
## the streets the water is.
const TO_RIVER := 22.0
const BELOW := 0.9
const TRIES := 60
const WASHES := [CREAM, OCHRE, PINK, WHITE, GREY_BLUE]
const OAKS := [BLACK_OAK, BROWN_OAK, SILVER_OAK]
const DYES := ["a5483a", "4f6b52", "a98434", "50627c", "8a4a3a", "6b4a63"]
const GOODS := ["fruit", "bread", "cloth", "pots"]

var plan: TownPlan
## See Lie.
var lie := {}
var river: Watercourse
var wealth := 1
## The pens of the beast market, which nobody waits in.
var pens: Array[PackedVector2Array] = []
var _seed := 0
var _shape := ""
var _with_beasts := false
var _rng := RandomNumberGenerator.new()
var _slope := Vector2.ZERO
var _roll := Vector2.ZERO
## Every thing in the way that isn't a building: where it is, and its radius.
var _things: Array[Vector3] = []
var _church: Building
var _inn: TownHouse


func _init(called: String, from_seed: int, of_lie := {}) -> void:
	super()
	lie = of_lie
	_seed = from_seed
	_rng.seed = hash([called, from_seed, "town"])
	var known: Dictionary = TOWNS.get(called, {})
	_shape = known.get("shape", TownPlan.SHAPES.keys()[_rng.randi() % TownPlan.SHAPES.size()])
	_with_beasts = known.get("beasts", _rng.randf() < 0.5)
	wealth = known.get("wealth", _rng.randi() % 3)


# --- Layout ---

func _natural_height(p: Vector3) -> float:
	var out := smoothstep(23.0, 32.0, maxf(absf(p.x), absf(p.z)))
	var height := p.x * _slope.x + p.z * _slope.y + out * (sin(p.x * 0.13 + _roll.x) * 0.8 + cos(p.z * 0.16 + p.x * 0.05 + _roll.y) * 0.7)
	return river.carve(Vector2(p.x, p.z), maxf(height, river.level + Watercourse.WADING)) if river else height


func _plan_buildings() -> void:
	_slope = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, 0.03)
	_roll = Vector2(_rng.randf(), _rng.randf()) * TAU
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([_seed, "water"])
	if "river" in lie:
		river = Watercourse.new(lie["river"], Vector2.ZERO, TO_RIVER, half_size, luck)
		river.level = -BELOW
		tide = river.level
		deepest = river.level - Watercourse.WADING
	plan = TownPlan.new(_shape, _with_beasts, half_size, _rng, river)
	if river:
		var is_open := func(_p: Vector2) -> bool: return true
		for street in plan.streets:
			river.bridge_for(street.path, street.half * 2.0 - 0.6, true, is_open)
		river.finish_crossings(Vector2.ZERO, is_open, luck)
	var fronts := plan.frontages()
	_place_church(fronts)
	if _shape != "street":
		_place_hall()
	_place_inn(fronts)
	var houses := 0
	for i in fronts.size():
		houses += _line_with_houses(fronts[i], i, MOST_HOUSES - houses)
	_fill_behind(MOST_BEHIND)
	main_building = buildings.find(_inn)


## Puts a building on a plot with its front to the street. See TownMap._building.
func _raise(building: Building, plot: TownPlan.Plot, gable: bool) -> Building:
	var middle := plan.middle_of(plot.corners)
	var facing := (plot.corners[0] - plot.corners[3]).normalized()
	building.settle_at(_standing(middle, facing, building.bays, gable))
	buildings.append(building)
	plan.take(plot)
	return building


## Where a building stands if this is its middle, on the ground as it lies there.
func _standing(middle: Vector2, facing: Vector2, bays: Vector2i, gable: bool) -> Transform3D:
	var turn := atan2(-facing.y, facing.x) if gable else atan2(facing.x, facing.y)
	var basis := Basis(Vector3.UP, turn)
	var at := Vector3(middle.x, 0, middle.y)
	at.y = _natural_height(at)
	return Transform3D(basis, at - basis * Vector3(bays.x, 0, bays.y))


## The church has the best place it can get, behind a small yard. The poorer the
## town, the smaller it is.
func _place_church(fronts: Array[TownPlan.Frontage]) -> void:
	const TOWER := 4.6
	for bays: Vector2i in [Vector2i(5 + wealth, 4), Vector2i(5, 4), Vector2i(4, 3)]:
		for front in fronts:
			var wide := bays.x * 2 + TOWER
			var plot := _free_plot(front, wide, bays.y * 2 + 4.0)
			if plot == null:
				continue
			_church = Building.new()
			_church.called = "church"
			_church.church = true
			_church.floors = false
			_church.bays = bays
			_church.ground = Building.Walls.ASHLAR if wealth else Building.Walls.RUBBLE
			_church.upper = _church.ground
			_church.doors = [Vector2i(Building.Side.FRONT, 0)]
			_church.roof_tint = SLATE if wealth else OLD_TILE
			var facing := -front.back
			# The front faces the street, so its left end depends on which side of the street it is.
			var right := Vector2(-facing.y, facing.x) * -1.0
			var middle := plan.middle_of(plot.corners) + front.back * 2.0 + right * TOWER / 2
			_church.settle_at(_standing(middle, facing, bays, false))
			buildings.append(_church)
			plan.take(plot)
			return


## Somewhere along a frontage where a plot of this size is free, or null.
func _free_plot(front: TownPlan.Frontage, wide: float, deep: float) -> TownPlan.Plot:
	var room := front.from.distance_to(front.to) + 6.0 - wide
	var first := _rng.randf()
	for i in 24:
		var plot := TownPlan.plot_on(front, fposmod(first + i / 24.0, 1.0) * room - 3.0, wide, deep)
		if plan.fits(plot):
			return plot
	return null


## The market hall stands on open arches, with a room for the guild above.
func _place_hall() -> void:
	var hall := TownHouse.new()
	hall.called = "market hall"
	hall.bays = Vector2i(4 + mini(wealth, 1), 3 if wealth else 2)
	hall.open_ground = true
	hall.ground = Building.Walls.ASHLAR if wealth else Building.Walls.FRAMED
	hall.timber = OAKS[_rng.randi() % OAKS.size()]
	hall.wash = TownHouse.LIME
	hall.roof_tint = OLD_TILE
	var facing := Vector2.DOWN.rotated(plan.turn)
	var middle := plan.middle_of(plan.market) + Vector2(_rng.randf_range(-3, 3), 0).rotated(plan.turn)
	hall.settle_at(_standing(middle, facing, hall.bays, false))
	buildings.append(hall)


func _place_inn(fronts: Array[TownPlan.Frontage]) -> void:
	for bays: Vector2i in [Vector2i(6, 4), Vector2i(5, 3), Vector2i(4, 3)]:
		for front in fronts:
			var plot := _free_plot(front, bays.x * 2.0, bays.y * 2.0)
			if plot == null:
				continue
			_inn = TownHouse.new()
			_inn.called = "inn"
			_inn.bays = bays
			_inn.doors = [Vector2i(Building.Side.FRONT, 2), Vector2i(Building.Side.BACK, bays.x - 1)]
			_inn.stairs = Vector2(2, 4)
			_inn.ridge_chimney = bays.x - 2
			_colour(_inn)
			_inn.suit("inn", _taste())
			_raise(_inn, plot, false)
			return


## How the next house looks. It has luck of its own, so that the plan of a town
## doesn't depend on it.
func _taste() -> float:
	return (hash([_seed, _shape, buildings.size()]) % 1000) / 1000.0


func _colour(building: Building) -> void:
	building.wash = WASHES[_rng.randi() % WASHES.size()]
	building.timber = OAKS[_rng.randi() % OAKS.size()]
	building.roof_tint = SLATE if _rng.randf() < 0.12 * wealth else OLD_TILE if _rng.randf() < 0.5 else Color.WHITE


## Builds along a frontage in rows of up to TownPlan.ROW houses, with alleys
## between them. Returns how many there are.
func _line_with_houses(front: TownPlan.Frontage, number: int, most: int) -> int:
	var length := front.from.distance_to(front.to)
	var along := _rng.randf_range(-2.0, 0.5)
	var built := 0
	var row := number * 100
	var in_row := 0
	while along < length - 2.0 and built < most:
		var kind := _kind_for(front.on)
		var placed := false
		# If the best doesn't fit, something smaller may.
		for smaller: String in [kind, "narrow"]:
			var size := _size_of(smaller)
			var plot := TownPlan.plot_on(front, along, size.x, size.y)
			plot.row = row
			if plan.fits(plot):
				_raise_house(smaller, plot, front.on)
				along += size.x
				placed = true
				break
		if not placed:
			along += 0.7
			row += 1
			in_row = 0
			continue
		built += 1
		in_row += 1
		if in_row >= TownPlan.ROW or _rng.randf() < TownPlan.ALLEY_CHANCE:
			along += TownPlan.ALLEY + _rng.randf_range(0.0, 0.5)
			row += 1
			in_row = 0
		else:
			along += TownPlan.PARTY
	return built


## The best houses are on the market place. Streets have more modest ones.
func _kind_for(on: String) -> String:
	var luck := _rng.randf()
	if on == "market":
		return "merchant" if luck < 0.12 + wealth * 0.10 else "narrow" if luck < 0.55 else "shop"
	if on == "beasts":
		return "house" if luck < 0.5 else "narrow"
	return "narrow" if luck < 0.35 else "shop" if luck < 0.40 + wealth * 0.12 else "cottage" if luck < 0.80 - wealth * 0.10 else "house"


## Along the street, and back from it.
static func _size_of(kind: String) -> Vector2:
	return {"merchant": Vector2(8, 6), "shop": Vector2(6, 8), "narrow": Vector2(4, 8), "house": Vector2(8, 6), "cottage": Vector2(8, 4.6)}[kind]


func _raise_house(kind: String, plot: TownPlan.Plot, on: String) -> void:
	if kind == "cottage":
		_raise_cottage(plot)
		return
	var house := TownHouse.new()
	var gable := kind in ["shop", "narrow"]
	house.bays = Vector2i(4, 2 if kind == "narrow" else 3)
	house.storeys = 3 if _rng.randf() < {"merchant": 0.8, "shop": 0.15 + 0.2 * wealth, "narrow": 0.25 + 0.2 * wealth, "house": 0.0}[kind] else 2
	_colour(house)
	if _rng.randf() < 0.15 + 0.2 * wealth and kind != "narrow":
		house.ground = Building.Walls.BRICK
		if kind == "house":
			house.upper = Building.Walls.BRICK
	elif _rng.randf() < 0.2:
		house.ground = Building.Walls.RUBBLE
	house.ridge_chimney = _rng.randi_range(0, 2)
	var sells := kind != "house" and (on == "market" or _rng.randf() < 0.4)
	if gable:
		# The street door, and one at the back into the yard.
		house.doors = [Vector2i(Building.Side.RIGHT, 1), Vector2i(Building.Side.LEFT, house.bays.y - 1)]
		for i in house.bays.y:
			if i != 1 and sells:
				house.shops.append(Vector2i(Building.Side.RIGHT, i))
	else:
		house.doors = [Vector2i(Building.Side.FRONT, 1), Vector2i(Building.Side.BACK, 3)]
		if sells:
			house.shops = [Vector2i(Building.Side.FRONT, 2), Vector2i(Building.Side.FRONT, 3)]
	house.called = "shop" if sells else "house"
	house.suit(kind, _taste())
	_raise(house, plot, gable)


## Thatched, with thick limewashed walls. Its plot leaves room for those.
func _raise_cottage(plot: TownPlan.Plot) -> void:
	var cottage := Croft.new("limed")
	cottage.bays = Vector2i(4, 2)
	cottage.called = "cottage"
	cottage.roped = false
	cottage.doors = [Vector2i(Building.Side.FRONT, _rng.randi_range(1, 2)), Vector2i(Building.Side.BACK, 1)]
	cottage.wash = WASHES[_rng.randi() % WASHES.size()]
	_raise(cottage, plot, false)


## Fills the land behind with a stable, a store and then more homes, each close to
## something else so that there is an alley between them.
func _fill_behind(most: int) -> void:
	var built := 0
	for i in TRIES * 10:
		if built == most:
			return
		var kind: String = ["stable", "store"][built] if built < 2 else ["cottage", "narrow", "narrow", "house"][_rng.randi() % 4]
		var size := Vector2(_rng.randi_range(3, 4) * 2 + 0.2, 4.2) if built < 2 else _size_of(kind)
		# Square to a neighbour, as if its owner had sold the end of a garden.
		var near := plan.plots[_rng.randi() % plan.plots.size()]
		var way := near.corners[0].direction_to(near.corners[1]).rotated((_rng.randi() % 4) * PI / 2)
		var back := way.orthogonal()
		var from := plan.middle_of(near.corners) + Vector2(_rng.randf_range(7, 13), 0).rotated(_rng.randf() * TAU)
		var plot := TownPlan.Plot.new()
		plot.corners = PackedVector2Array([from - (way * size.x + back * size.y) / 2, from + (way * size.x - back * size.y) / 2, from + (way * size.x + back * size.y) / 2, from - (way * size.x - back * size.y) / 2])
		if not plan.fits(plot) or not plan.plots.any(func(other: TownPlan.Plot) -> bool: return TownPlan.gap_between(plot.corners, other.corners) < TownPlan.ALLEY + 0.8):
			continue
		built += 1
		if built > 2:
			_raise_house(kind, plot, "yard")
			continue
		var shed := Croft.new("barn")
		shed.bays = Vector2i(int(size.x / 2), 2)
		shed.called = kind
		shed.doors = [Vector2i(Building.Side.FRONT, 1)]
		_raise(shed, plot, false)


## See BattleMap.layout. This one is for every other town.
static func layout() -> int:
	return 1


func squad_start() -> Array[Vector3]:
	var places: Array[Vector3] = []
	var across := plan.inwards.orthogonal()
	for i in 8:
		var at := plan.arrival + across * (i % 4 - 1.5) * 1.6 - plan.inwards * (i / 4) * 1.7
		places.append(Vector3(at.x, 0, at.y))
	return places


func heart() -> Vector3:
	return ground_at(plan.middle_of(plan.market))


func gathering_places() -> Array[Vector3]:
	var places: Array[Vector3] = [heart()]
	if plan.beasts:
		places.append(ground_at(plan.middle_of(plan.beasts.slice(0, 2))))
	return places


func is_post(p: Vector3) -> bool:
	return plan.from_river(Vector2(p.x, p.z)) > 0.5 and not pens.any(func(pen: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), pen))


func ground_at(p: Vector2) -> Vector3:
	var at := Vector3(p.x, 0, p.y)
	at.y = ground_height(at)
	return at


# --- Ground ---

func _ground_cover(p: Vector3, _normal: Vector3) -> Color:
	var at := Vector2(p.x, p.z)
	var wobble := sin(p.x * 0.9 + _roll.x) * 0.3 + cos(p.z * 1.1 + p.x * 0.4) * 0.3
	var street := plan.from_street(at)
	# The cobbles give out some way along each street.
	var market := plan.from_market(at)
	var cobbled := minf(market, maxf(street, market - 7.0 - wealth * 2.0))
	var paved := 1.0 - smoothstep(-0.4, 0.9, cobbled + wobble)
	var bare := minf(minf(cobbled, street) - 0.6, minf(plan.from_beasts(at) - 0.4, distance_to_house(p) - 1.3))
	var trodden := 1.0 - smoothstep(-0.3, 1.6, bare + wobble)
	if river:
		trodden = maxf(trodden, 1.0 - smoothstep(0.0, 1.0, river.out(at)))
		paved *= smoothstep(-0.2, 0.4, river.out(at))
	return Color(trodden, smoothstep(0.1, 1.4, _patches(p, _roll)), paved)


# --- Scenery ---

func _scatter_props() -> void:
	if river:
		Watercourse.pour(self, func(p: Vector3) -> float: return river.out(Vector2(p.x, p.z)), river.level, false, true, river.flow * 0.55)
		river.build_bridges(self)
		var luck := RandomNumberGenerator.new()
		luck.seed = _seed
		river.grow_reeds(self, luck)
	if _church:
		_enclose_church()
	if plan.beasts:
		_beast_market()
	_market_place()
	_horses_at_inn()
	_lean_against_walls()
	_divide_yards()
	_fill_yards()
	_plant_trees()
	props.clear_doorways(func(p: Vector3) -> bool: return _is_yard(Vector2(p.x, p.z)))


## The tower at the west end, and a wall round the yard with a way in to the door.
func _enclose_church() -> void:
	var size := _church.size()
	var tower := _church.place * Vector3(-2.2, 0, size.y / 2)
	_tower(tower, _church.place.basis.get_euler().y)
	_things.append(Vector3(tower.x, tower.z, 2.6))
	var from := -4.4
	while from < size.x - 1.0:
		var x := from + 1.2
		from += 2.4
		if absf(x - 1.0) > 2.3:
			_wall_at(_church.place * Vector3(x, 0, size.y + 3.7), _church.place.basis.get_euler().y)


func _wall_at(at: Vector3, angle: float) -> void:
	props.low_wall(ground_at(Vector2(at.x, at.z)), angle)
	_things.append(Vector3(at.x, at.z, 1.2))


## A cross, a well, and stalls in rows with room to walk between them.
func _market_place() -> void:
	var market := plan.market
	var spots: Array[Vector2] = []
	for x in range(-22, 23):
		for z in range(-11, 12):
			spots.append(plan.middle_of(market) + Vector2(x, z).rotated(plan.turn))
	TownPlan.shuffle(spots, _rng)
	var left := 5 + _rng.randi_range(0, 2)
	var wanted := ["cross", "well"]
	for spot in spots:
		var radius := 1.6
		if plan.from_market(spot) > -radius - 0.9 or not _is_clear(spot, radius):
			continue
		if wanted:
			if wanted.pop_front() == "cross":
				_market_cross(ground_at(spot))
			else:
				_well(ground_at(spot))
		else:
			var facing := -plan.turn + (PI if _rng.randf() < 0.5 else 0.0) + _rng.randf_range(-0.08, 0.08)
			_stall(ground_at(spot), facing, Color(DYES[_rng.randi() % DYES.size()]), GOODS[left % GOODS.size()])
			left -= 1
		_things.append(Vector3(spot.x, spot.y, radius))
		if left == 0:
			break


## Three pens of hurdles along the back, a trough, hay, and a horse for sale.
func _beast_market() -> void:
	var ground := plan.beasts
	var way := ground[0].direction_to(ground[1])
	var back := ground[1].direction_to(ground[2])
	var angle := atan2(-way.y, way.x)
	const SIDE := HURDLE * 2.0
	var count := mini(3, int((ground[0].distance_to(ground[1]) - 1.0) / SIDE))
	var corner := plan.middle_of(ground.slice(2, 4)) - back * (SIDE + 1.5) - way * count * SIDE / 2.0
	var first := _rng.randi() % LOTS.size()
	for i in count:
		var near := corner + way * i * SIDE
		pens.append(PackedVector2Array([near, near + way * SIDE, near + way * SIDE + back * SIDE, near + back * SIDE]))
		for k: float in [0.5, 1.5]:
			for row: float in [0.0, SIDE]:
				_hurdle(near + way * k * HURDLE + back * row, angle)
			_hurdle(near + back * k * HURDLE, angle + PI / 2)
			if i == count - 1:
				_hurdle(near + way * SIDE + back * k * HURDLE, angle + PI / 2)
		var lot: Array = LOTS[(first + i) % LOTS.size()]
		for k: int in lot[1]:
			# Side by side, heads to the buyers or away from them.
			var spread: float = (k + 0.5) / lot[1] - 0.5
			var at := near + way * (SIDE / 2 + spread * (SIDE - 0.9)) + back * (SIDE / 2 + (0.35 if k % 2 else -0.35))
			_stand(lot[0], at, angle + (PI if _rng.randf() < 0.3 else 0.0) + _rng.randf_range(-0.25, 0.25))
		_things.append(Vector3(near.x, near.y, 0.0) + Vector3((way + back).x, (way + back).y, 0) * SIDE / 2 + Vector3(0, 0, SIDE * 0.7))
	for end: float in [-1.0, 1.0]:
		var at := plan.middle_of(ground) + way * end * (ground[0].distance_to(ground[1]) / 2 - 2.0) - back * (2.0 if end < 0 else 1.0)
		if not _is_clear(at, 1.1):
			continue
		if end < 0.0:
			_trough(ground_at(at), angle + PI / 2)
		else:
			_hay(ground_at(at))
		_things.append(Vector3(at.x, at.y, 1.1))
	for i in TRIES:
		var at := plan.middle_of(ground) + way * _rng.randf_range(-5, 5) - back * _rng.randf_range(0.5, 3.5)
		if _is_clear(at, 1.1):
			props.horse("draught", ground_at(at), angle + _rng.randf_range(-0.5, 0.5), "idle")
			_things.append(Vector3(at.x, at.y, 1.1))
			break


func _hurdle(at: Vector2, angle: float) -> void:
	Livestock.raise_hurdle(self, ground_at(at), angle).called = "beast pens"


func _stand(kind: String, at: Vector2, angle: float) -> void:
	Livestock.stand_still(self, kind, ground_at(at), angle, "graze" if _rng.randf() < 0.4 else "idle", _rng.randi())


## Travellers tie their horses to a rail by the inn, and a carter has stopped.
func _horses_at_inn() -> void:
	if _inn:
		var angle := _inn.place.basis.get_euler().y
		for i in TRIES:
			var local := Vector3(_rng.randf_range(1.5, _inn.size().x - 1.5), 0, _inn.size().y + 1.1)
			var rail := _inn.place * local
			var tied := _inn.place * (local + Vector3(0, 0, 1.4))
			if absf(local.x - 5.0) < 2.9 or not _is_clear(Vector2(tied.x, tied.z), 1.5):
				continue
			_rail(ground_at(Vector2(rail.x, rail.z)), angle)
			for side: float in [-0.75, 0.75]:
				var at := _inn.place * (local + Vector3(side, 0, 1.4))
				props.horse("riding" if side < 0.0 else "mare", ground_at(Vector2(at.x, at.z)), angle + _rng.randf_range(-0.1, 0.1), "idle")
			_things.append(Vector3(tied.x, tied.z, 1.7))
			break
	for i in TRIES:
		var at := plan.middle_of(plan.market) + Vector2(_rng.randf_range(-20, 20), _rng.randf_range(-10, 10)).rotated(plan.turn)
		if plan.from_market(at) < -3.2 and _is_clear(at, 2.8):
			var angle := _rng.randf() * TAU
			props.cart(ground_at(at), angle)
			props.horse("draught", ground_at(at + Vector2(2.4, 0).rotated(-angle)), angle - PI / 2, "idle")
			_things.append(Vector3(at.x, at.y, 2.8))
			return


## Barrels and crates against the walls, where they are in nobody's way.
func _lean_against_walls() -> void:
	var left := 11
	for i in TRIES * 6:
		var building := buildings[_rng.randi() % buildings.size()]
		if building.open_ground or building == _church:
			continue
		var crates := _rng.randf() < 0.4
		var radius := 0.75 if crates else 0.4
		var size := building.size()
		var along := _rng.randf()
		var off := radius + (0.55 if building is Croft else 0.25)
		var at: Vector3 = building.place * [Vector3(along * size.x, 0, -off), Vector3(along * size.x, 0, size.y + off), Vector3(-off, 0, along * size.y), Vector3(size.x + off, 0, along * size.y)][_rng.randi() % 4]
		var spot := Vector2(at.x, at.z)
		if not _is_clear(spot, radius, building):
			continue
		if crates:
			_crates(ground_at(spot), building.place.basis.get_euler().y + (_rng.randi() % 2) * PI / 2)
		else:
			props.barrel(ground_at(spot))
		_things.append(Vector3(at.x, at.z, radius))
		left -= 1
		if left == 0:
			return


## Garden walls that run back between one yard and the next.
func _divide_yards() -> void:
	var left := 4
	for i in TRIES:
		var home := buildings[_rng.randi() % buildings.size()]
		if home.open_ground or home == _church or left == 0:
			continue
		var gable := not home.doors.is_empty() and home.doors[0].x == Building.Side.RIGHT
		var back := home.place.basis * (Vector3.LEFT if gable else Vector3.FORWARD)
		var corner := home.place * (Vector3(0, 0, home.size().y) if gable else Vector3.ZERO)
		var run: Array[Vector2] = []
		for k in 3:
			var at := corner + back * (WAY_BY + 1.4 + k * 2.4)
			var spot := Vector2(at.x, at.z)
			if plan.from_open(spot) < 1.5 or not _is_clear(spot, 1.2):
				break
			run.append(spot)
		if run.size() < 2:
			continue
		left -= 1
		for spot in run:
			_wall_at(Vector3(spot.x, 0, spot.y), atan2(-back.z, back.x))


## Firewood and kale.
func _fill_yards() -> void:
	var beds := 2
	var stacks := 2
	for i in TRIES * 5:
		var at := Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * (half_size - 4.0)
		if not _is_yard(at):
			continue
		var angle: float = -plan.turn + (_rng.randi() % 2) * PI / 2
		if beds:
			beds -= 1
			props.kale(ground_at(at), angle, beds % 2)
		elif stacks:
			stacks -= 1
			var pile := props.add(ground_at(at), angle, 20)
			pile.called = "woodpile"
			pile.remains = "timbers"
			pile.add_block(Vector3(2.4, 1.3, 0.7), Vector3(0, 0.5, 0))
			give_look(pile, "woodpile %d" % (pieces.size() % 2), Tackle.woodpile)
		else:
			return
		_things.append(Vector3(at.x, at.y, 1.4))


## Whether there is room behind a house here, off the street.
func _is_yard(at: Vector2) -> bool:
	return distance_to_house(Vector3(at.x, 0, at.y)) <= 7.0 and plan.from_open(at) >= 1.5 and _is_clear(at, 1.4)


func _plant_trees() -> void:
	var left := 15
	for i in TRIES * 6:
		var at := Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * (half_size - 2.0)
		if plan.from_open(at) < 1.6 or distance_to_house(Vector3(at.x, 0, at.y)) < 2.4 or at.distance_to(plan.arrival) < 5.0 or not _is_clear(at, 0.8):
			continue
		props.tree(ground_at(at), _rng.randf_range(0.9, 1.25))
		_things.append(Vector3(at.x, at.y, 0.8))
		left -= 1
		if left == 0:
			return


## Whether something this big can stand here and leave room to walk round it. It
## may touch the building that it is `against`.
func _is_clear(at: Vector2, radius: float, against: Building = null) -> bool:
	var p := Vector3(at.x, 0, at.y)
	if maxf(absf(at.x), absf(at.y)) > half_size - 2.0 or at.distance_to(plan.arrival) < 4.5 or river and river.is_in_the_way(at, radius + 0.6):
		return false
	for thing in _things:
		if Vector2(thing.x, thing.y).distance_to(at) < radius + thing.z + WAY_BY:
			return false
	for building in buildings:
		var gap := building.distance_to(p)
		if gap == 0.0 or building != against and gap < radius + WAY_BY:
			return false
		if gap < 5.0:
			for door in building.doors:
				var way := building.section_at(door.x, door.y, 0.0).origin
				if Vector2(way.x, way.z).distance_to(at) < radius + 1.6:
					return false
	return true

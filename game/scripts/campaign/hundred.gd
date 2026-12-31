class_name Hundred
extends RefCounted
## A small district of a county, and the ground a battle is fought over. Its
## map is built afresh from its seed each time, so all it has to remember is
## what has changed: ruins, raised earth, swamps and burns. People repair their
## buildings as time passes, and the land slowly recovers.

enum Kind { HOUSE, TOWN, FARM, WILD, CASTLE }

## Broken pieces that the people of a place put back each day. Nobody lives in
## the wild, so nothing is mended there.
const REPAIRS := {Kind.HOUSE: 0.25, Kind.FARM: 0.25, Kind.TOWN: 0.5, Kind.WILD: 0.0, Kind.CASTLE: 0.5}
## Days for each of these to disappear.
const MOUND_DAYS := 160.0
const SWAMP_DAYS := 60.0
const SCORCH_DAYS := 45.0
## The one town that was laid out by hand, before there were others.
const OLD_TOWN := "Market Averel"
## Days for a tree to grow again from its stump.
const TREE_DAYS := 700.0

var title := ""
var kind := Kind.HOUSE
var seed := 0
## Which of CastleMap.STYLES a castle is built in.
var style := "lowland"
## The wild kind of land it is in, one of OutlandMap.LANDS, or nothing in tamer
## parts. Games saved before there were any leave it out, and keep their maps.
var land := ""
## Which creature lives there, one of OutlandMap.LAIRS, or nothing.
var lair := ""
## Weeks until that creature is back from wherever it went to ground, and whether its
## hoard has been found. See Monsters.
var quiet := 0
var emptied := false
## The lair whose creature has overrun this place, and the one whose creature is about
## to come here, or -1. And who held it before that.
var intruder := -1
var stalked := -1
var held_before := 0
## Whether it touches the sea. See Atlas.is_coastal.
var coastal := false
## How the rivers, lakes and roads of the county map run through it. See Lie.
var lie := {}
## Which side holds it in the strategic game.
var holder := 0
## How well the law is kept there, out of 100, and how much that has changed
## lately. See Order. Games from before there was any are at peace.
var order := 65.0
var stirred := 0.0
## Whether it was lawless when the last week ended, so that a change is noticed.
var lawless := false
## How much support each cause has among its people, by faction. See Allegiance.
var support := {}
## Days since each broken piece was broken, by its Piece.id. This and the next three
## may still have its number instead, in a place that nobody has been to since they
## were saved in that way.
var ruined := {}
## The health left in pieces that were only damaged.
var worn := {}
## Where those pieces were struck.
var blows := {}
## How black fire has left them, from 0 to 1.
var burnt := {}
## Each has a place and a number of days, and what else it takes to draw it.
var mounds: Array[Dictionary] = []
var swamps: Array[Dictionary] = []
var scorches: Array[Dictionary] = []
## Repairs that have been done, but not yet to any particular piece.
var labour := 0.0
## The numbers of the people who lived here and were killed. See Households.
var mourned: Array[int] = []
## How the enemy were placed last time. See Muster.Plan.
var last_plan := -1


static func create(called: String, of_kind: Kind, from_seed := 0) -> Hundred:
	var hundred := Hundred.new()
	hundred.title = called
	hundred.kind = of_kind
	hundred.seed = from_seed
	return hundred


## A village in the north or west, or the lair of a creature.
static func outland(called: String, of_land: String, from_seed: int, of_lair := "") -> Hundred:
	var hundred := create(called, Kind.WILD if of_lair else Kind.FARM, from_seed)
	hundred.land = of_land
	hundred.lair = of_lair
	hundred.coastal = OutlandMap.LANDS[of_land]["sea"]
	return hundred


## Places to fight until there is a county map to choose them from.
static func examples() -> Array[Hundred]:
	var palace := create("The Black Palace", Kind.CASTLE)
	palace.style = "palace"
	palace.holder = Faction.FOE
	var college := create("Caer Luan", Kind.CASTLE)
	college.style = "college"
	college.holder = Faction.PLAYER
	var places: Array[Hundred] = [create("Hollin Hundred", Kind.HOUSE), create("Market Averel", Kind.TOWN), create("Thornwick Hundred", Kind.FARM, 11),
			create("The Nine Sisters", Kind.WILD, 5), create("Barrowdene Hundred", Kind.FARM, 23), create("Withy Moss", Kind.WILD, 8), create("Averel Castle", Kind.CASTLE), palace,
			outland("Kaldvik", "waste", 3), outland("Carrick Ree", "coast", 4), outland("Stonegate", "mountain", 9), outland("Cairnhead", "moor", 6),
			outland("Ulfdal", "waste", 12, "varg"), outland("Troll's Stair", "mountain", 5, "troll"), outland("Frostheim", "waste", 7, "draugr"), outland("Ormsness", "waste", 2, "lindworm"),
			outland("Skaldic", "waste", 8, "nuckelavee"), outland("Nant Gwyllt", "coast", 10, "ceffyl_dwr"), outland("The Nine Sisters", "moor", 5, "cu_sith"), outland("Withy Moss", "moor", 8, "redcap"),
			outland("Glenshiel", "moor", 6, "kelpie"), outland("Sealstrand", "coast", 8, "aughisky"), outland("Cloghmor", "coast", 5, "cu_sidhe"), college]
	Atlas.survey()
	for i in Atlas.cells.size():
		for place in places:
			if place.title.trim_suffix(" Hundred") == Atlas.name_of(i):
				place.coastal = Atlas.is_coastal(i)
				place.lie = Lie.of(i)
	return places


## The wild kind of land that its people come from, one of Beings.FREE_FOLK, or nothing.
## A castle has no `land`, but is built in the style of its country.
func homeland() -> String:
	return style if kind == Kind.CASTLE and style in Beings.FREE_FOLK else land


func make_map() -> BattleMap:
	if land and kind in [Kind.FARM, Kind.WILD]:
		return OutlandMap.new(seed, land, lair, coastal, lie)
	match kind:
		Kind.TOWN: return TownMap.new() if title == OLD_TOWN else MarketTown.new(title, seed, lie)
		Kind.FARM: return CountryMap.new(seed, false, style, lie)
		Kind.WILD: return CountryMap.new(seed, true, style, lie)
		Kind.CASTLE:
			match style:
				"palace": return PalaceMap.new(holder)
				"college": return CollegeMap.new(holder)
			return CastleMap.new(style, holder)
	return BattleMap.new()


## Which plan its map is built to now. See BattleMap.layout.
func layout() -> int:
	if land and kind in [Kind.FARM, Kind.WILD]:
		return OutlandMap.layout()
	match kind:
		Kind.TOWN: return TownMap.layout() if title == OLD_TOWN else MarketTown.layout()
		Kind.FARM, Kind.WILD: return CountryMap.layout()
		Kind.CASTLE: return {"palace": PalaceMap.layout(), "college": CollegeMap.layout()}.get(style, CastleMap.layout())
	return BattleMap.layout()


## Forgets whatever may no longer make sense, once the place is laid out anew: the
## marks on the ground, and damage to pieces that are only known by number.
func forget_old_plan() -> void:
	for marks: Array in [mounds, swamps, scorches]:
		marks.clear()
	for marks: Dictionary in _damage():
		for piece: Variant in marks.keys():
			if piece is int:
				marks.erase(piece)


func _damage() -> Array[Dictionary]:
	return [ruined, worn, blows, burnt]


## Puts names to the pieces that are only known by number, and forgets about those
## that this place no longer has.
func _recognise(map: BattleMap) -> void:
	var ids := {}
	for piece in map.pieces:
		ids[piece.id] = piece.id
		ids[piece.index] = piece.id
	for marks in _damage():
		for piece: Variant in marks.keys():
			var mark: Variant = marks[piece]
			marks.erase(piece)
			if piece in ids:
				marks[ids[piece]] = mark


## Lets time go by. The pieces that get mended are chosen on the next visit,
## because only the map knows what stands on what.
func pass_days(days: float, effort := 1.0) -> void:
	labour += days * REPAIRS[kind] * effort
	for piece: Variant in ruined:
		ruined[piece] += days
	for each: Array in [[mounds, MOUND_DAYS], [swamps, SWAMP_DAYS], [scorches, SCORCH_DAYS]]:
		for mark: Dictionary in each[0].duplicate():
			mark["days"] += days
			if mark["days"] >= each[1]:
				each[0].erase(mark)


## Makes a new map look as this place was left, less whatever has been mended.
## The walkable area must be worked out after this.
func restore_land(map: BattleMap) -> void:
	_recognise(map)
	_mend(map)
	var gone: Array[Piece] = []
	for piece in map.pieces:
		if piece.id in ruined:
			gone.append(piece)
		elif piece.id in worn:
			piece.hp = worn[piece.id]
			piece.blows.assign(blows.get(piece.id, []))
			piece.show_damage()
			if piece.id in burnt:
				piece.burn(burnt[piece.id], false)
	_find_ruins(map, gone)
	map.remove(gone)
	for mound in mounds:
		map.raise_ground(mound["at"], mound["radius"], mound["height"] * (1.0 - mound["days"] / MOUND_DAYS))
	# Raising them again made a second list of the same mounds.
	map.mounds.clear()


## Works out how much of each house has fallen in.
func _find_ruins(map: BattleMap, gone: Array[Piece]) -> void:
	for piece in gone:
		if piece.building:
			map.ruin[piece.building] = map.ruin.get(piece.building, 0.0) + 1.0
	for building: Building in map.ruin:
		map.ruin[building] /= map.pieces.filter(func(piece: Piece) -> bool: return piece.building == building).size()


## Builds from the bottom up: nothing goes back before what it stands on.
func _mend(map: BattleMap) -> void:
	for piece in map.pieces:
		if piece.kept_up:
			for marks in _damage():
				marks.erase(piece.id)
		if piece.id not in ruined:
			continue
		if piece.remains == "stump":
			if ruined[piece.id] >= TREE_DAYS:
				ruined.erase(piece.id)
		elif labour >= 1.0 and (piece.support == null or piece.support.id not in ruined):
			ruined.erase(piece.id)
			labour -= 1.0
	if labour >= 1.0:
		worn.clear()
		blows.clear()
		burnt.clear()
		labour = 0.0


## The swamps that are left, as {"at", "radius"}. They shrink as they dry.
func swamps_left() -> Array[Dictionary]:
	var left: Array[Dictionary] = []
	for swamp in swamps:
		left.append({"at": swamp["at"], "radius": swamp["radius"] * (1.0 - 0.6 * swamp["days"] / SWAMP_DAYS)})
	return left


## The burns that are left, as {"at", "radius", "strength"}. They fade.
func scorches_left() -> Array[Dictionary]:
	var left: Array[Dictionary] = []
	for scorch in scorches:
		left.append({"at": scorch["at"], "radius": scorch["radius"], "strength": 1.0 - scorch["days"] / SCORCH_DAYS})
	return left


## Notes down everything that a battle has changed on its map, with all the
## swamps there are now, as {"at", "radius"}.
func remember(map: BattleMap, all_swamps: Array[Dictionary]) -> void:
	for piece in map.pieces:
		if piece.hp < piece.whole:
			worn[piece.id] = piece.hp
			blows[piece.id] = Array(piece.blows)
			if piece.charred > 0.0:
				burnt[piece.id] = piece.charred
	for id in map.lost:
		ruined[id] = 0.0
		worn.erase(id)
		blows.erase(id)
		burnt.erase(id)
	mounds.append_array(map.mounds)
	scorches.append_array(map.scorches)
	# Swamps can be boiled away, so the list is made again each time.
	var before := swamps
	swamps = []
	for swamp in all_swamps:
		var known := before.filter(func(old: Dictionary) -> bool: return old["at"] == swamp["at"])
		swamps.append(known[0] if known else {"at": swamp["at"], "radius": swamp["radius"], "days": 0.0})


## Everyone who lives here and hasn't been killed. Nobody does in the wild or in a
## castle. `map` is this place's own.
func households(map: BattleMap) -> Array[Households.Person]:
	if kind in [Kind.WILD, Kind.CASTLE]:
		return []
	return Households.of(map, kind == Kind.TOWN, hash([title, seed, "households"]), mourned)

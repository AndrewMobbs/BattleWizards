class_name Wellspring
extends RefCounted
## What spirits are raised from: a fire that has spread, a tree, water, the open sky or
## somebody who has only just died. It knows whether there is enough of it at a place,
## and what becomes of it afterwards.

## How far from the place each may be, in metres.
const FIRE_REACH := 4.0
const TREE_REACH := 3.0
const WATER_REACH := 3.0
const BODY_REACH := 1.5
## How many things have to burn. One firebolt lights only one, so it has to have spread.
const FIRES := 3
## How much room the wind needs, clear of roofs, walls and trees.
const OPEN := 4.0
## For how many turns after somebody has died there is still something left to raise.
const FRESH := 3
## In how many directions, and how far off, to look for water or open sky.
const WAYS := 8
const AWAY: Array[float] = [2.0, 4.5, 7.0]

var battle: Battle
## One of Beings.SPIRITS, and what it comes out of.
var spirit := ""
var source := ""


func _init(for_battle: Battle, which: String) -> void:
	battle = for_battle
	spirit = which
	source = Beings.SPIRITS[which]["source"]


## What is missing at a place, or empty if the spirit could be raised there.
func lacks(at: Vector3) -> String:
	match source:
		"fire":
			return "" if battle.fires.within(at, FIRE_REACH).size() >= FIRES else "Needs a fire that has spread, with %d things alight close together" % FIRES
		"tree":
			return "" if _tree_near(at, TREE_REACH) else "Needs a living tree within %d m" % TREE_REACH
		"water":
			return "" if _is_by_water(at) else "Needs open water or a swamp within %d m" % WATER_REACH
		"sky":
			return "" if _is_open(at) else "Needs open sky, with no roof, wall or tree within %d m" % OPEN
	return "" if body_near(at) else "Needs somebody who died no more than %d turns ago" % FRESH


## Uses up what it was raised from. Trees, water and the sky can spare it.
func draw_from(at: Vector3) -> void:
	if source == "fire":
		battle.fires.put_out(battle.fires.within(at, FIRE_REACH))
	elif source == "corpse":
		var body := body_near(at)
		body.dying = 0
		body.died_in = Unit.NOT_DEAD
		body.spotted = false
		body.visible = false


## Places within reach of somebody that are worth a try, for those who can't look.
func places_near(who: Vector3, reach: float) -> Array[Vector3]:
	var found: Array[Vector3] = []
	match source:
		"fire":
			for blaze in battle.fires.blazes():
				for index: int in blaze.alight:
					found.append(battle.nav.ground_below(battle.fires.kindling.parts[index].middle))
		"tree":
			for tree in _trees():
				found.append(tree.global_position)
		"corpse":
			for unit in battle.units:
				# They leave the dying to die.
				if is_fresh(unit) and not unit.is_down():
					found.append(unit.global_position)
		_:
			for away in AWAY:
				for i in WAYS:
					found.append(battle.nav.ground_below(who + Vector3(away, 0, 0).rotated(Vector3.UP, TAU * i / WAYS)))
	return found.filter(func(at: Vector3) -> bool: return at.distance_to(who) <= reach and lacks(at) == "")


# --- Each kind ---

## The nearest body there that a spirit can be raised from, or null. A wizard who is
## dying will do.
func body_near(at: Vector3) -> Unit:
	var best: Unit = null
	for unit in battle.units:
		var gap := unit.global_position.distance_to(at)
		if gap < BODY_REACH and is_fresh(unit) and (best == null or gap < best.global_position.distance_to(at)):
			best = unit
	return best


## Whether that is somebody grown who is dying, or hasn't been dead for long.
func is_fresh(unit: Unit) -> bool:
	if unit.alive or unit.fled or unit.asleep or unit.is_creature or unit.is_conjured() or unit.class_id == "child":
		return false
	return unit.dying > 0 or unit.died_in != Unit.NOT_DEAD and battle.turn - unit.died_in <= FRESH


func _trees() -> Array[Piece]:
	return battle.map.pieces.filter(func(piece: Piece) -> bool: return is_instance_valid(piece) and piece.called == "tree")


func _tree_near(at: Vector3, reach: float) -> bool:
	return _trees().any(func(tree: Piece) -> bool: return Paths.across(tree.global_position, at) < reach)


func _is_by_water(at: Vector3) -> bool:
	if battle.lingering.of(Swamp).any(func(swamp: Swamp) -> bool: return swamp.gap_to(at) < WATER_REACH):
		return true
	var map := battle.map
	if battle.lingering.of(Flood).any(func(flood: Flood) -> bool: return _around(at, WATER_REACH).any(flood.covers)):
		return true
	if map is CountryMap and (map as CountryMap).is_frozen():
		return false
	return _around(at, WATER_REACH).any(func(p: Vector3) -> bool: return map.surface_height(p) < maxf(map.tide, map.deepest))


func _is_open(at: Vector3) -> bool:
	if not battle.nav.is_under_the_sky(battle.nav.nearest_node(at)) or battle.map.distance_to_house(at) < OPEN:
		return false
	return not _tree_near(at, OPEN)


## A place, and others round it as far away as that and half as far.
static func _around(at: Vector3, reach: float) -> Array[Vector3]:
	var places: Array[Vector3] = [at]
	for i in WAYS * 2:
		places.append(at + Vector3(reach * (0.5 if i % 2 else 1.0), 0, 0).rotated(Vector3.UP, TAU * i / WAYS / 2.0))
	return places

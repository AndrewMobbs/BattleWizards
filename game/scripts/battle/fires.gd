class_name Fires
extends RefCounted
## Buildings and scenery on fire: what catches, how it spreads from part to part,
## when it brings them down, and what puts it out. Nothing here is left to
## chance, so that the player can be told how long a house will stand. Only
## whether a firebolt lights anything is, and FireSpell sees to that.

## How far a gust drives a fire at once, in metres, and how much further
## fire reaches out of a wall of flame than it burns people.
const WIND_CARRIES := 3.5
const LICKS := 0.6
## A firebolt lights only what it lands on, which is within this many metres.
const TOUCH := 0.25

var battle: Battle
## What can burn here. Made when the battle begins.
var kindling: Kindling
## Turns until parts that have been put out can burn again, by number.
var wet: Dictionary[int, int] = {}


func _init(for_battle: Battle) -> void:
	battle = for_battle


func survey() -> void:
	kindling = Kindling.new(battle.map)


func blazes() -> Array[Blaze]:
	return battle.lingering.of(Blaze)


## The fire in a building or a piece of scenery, or null.
func on(thing: Object) -> Blaze:
	for blaze in blazes():
		if blaze.thing == thing:
			return blaze
	return null


func thing_of(index: int) -> Object:
	var piece := kindling.parts[index].piece
	return piece.building if piece.building else piece


# --- Catching ---

## Those of these parts that would catch if fire got to them, in the same order.
## It is quicker to ask about all of them at once than one by one.
func _catching(numbers: Array) -> PackedInt32Array:
	var burning := {}
	for blaze in blazes():
		burning.merge(blaze.alight)
	var soaking := battle.lingering.every().filter(func(spell: LastingSpell) -> bool: return spell.smothers_fire())
	var found := {}
	for index: int in numbers:
		if index in found or index in burning or index in wet or index not in kindling.parts:
			continue
		var middle := kindling.parts[index].middle
		if not soaking.any(func(spell: LastingSpell) -> bool: return spell.soaks(middle)):
			found[index] = true
	return PackedInt32Array(found.keys())


## The parts that fire from these points would set alight.
func would_catch(points: PackedVector3Array, reach: float) -> PackedInt32Array:
	return _catching(kindling.near(points, reach))


## The one part that a firebolt could light by landing there, or -1.
func touched(at: Vector3) -> int:
	var nearest := -1
	for index in would_catch(PackedVector3Array([at]), TOUCH):
		if nearest < 0 or kindling.parts[index].gap_to(at) < kindling.parts[nearest].gap_to(at):
			nearest = index
	return nearest


## Sets light to everything that burns near these points. `by` is the side to
## blame. Returns whether anything caught.
func ignite(points: PackedVector3Array, reach: float, by: Unit.Team) -> bool:
	var caught := would_catch(points, reach)
	light(caught, by)
	return not caught.is_empty()


## Sets light to these parts, which must be able to catch.
func light(caught: PackedInt32Array, by: Unit.Team) -> void:
	if caught.is_empty():
		return
	var spread := _by_thing(caught)
	for thing in spread:
		_light_in(thing, spread[thing], by)
	battle.lingering.find_hot_ground()
	give_warning()


## The same, but for many at once, a little in each frame. The ground and the
## warning are left to whoever calls this.
func _light_slowly(caught: PackedInt32Array, by: Unit.Team) -> void:
	var pacer := Pacer.new(battle.get_tree())
	var spread := _by_thing(caught)
	for thing in spread:
		if pacer.is_due():
			await pacer.rest()
		_light_in(thing, spread[thing], by)


func _by_thing(numbers: PackedInt32Array) -> Dictionary[Object, PackedInt32Array]:
	var found: Dictionary[Object, PackedInt32Array] = {}
	for index in numbers:
		found.get_or_add(thing_of(index), PackedInt32Array()).append(index)
	return found


func _light_in(thing: Object, caught: PackedInt32Array, by: Unit.Team) -> void:
	var blaze := on(thing)
	if blaze:
		blaze.take(caught)
	else:
		battle.lingering.add(Blaze.new(battle, thing, caught, by), false)
		battle.hud.say("The %s is on fire" % on(thing).called)


## Everyone in a burning building, or too near one, knows about it.
func give_warning() -> void:
	for blaze in blazes():
		for foe in battle.living(Unit.Team.FOE):
			if blaze.menaces(foe.global_position):
				battle.watch.alarm(foe, blaze.middle())
		battle.commons.flee_fire(blaze)


# --- Burning ---

## Has every fire burn for a turn. What was alight at the start spreads, and what
## has burned through comes down.
func burn() -> void:
	for index: int in wet.keys():
		wet[index] -= 1
		if wet[index] <= 0:
			wet.erase(index)
	var caught: Dictionary[Unit.Team, PackedInt32Array] = {}
	for flame: WallOfFlame in battle.lingering.of(WallOfFlame):
		caught.get_or_add(flame.by, PackedInt32Array()).append_array(would_catch(flame.points, Elements.FLAME_WIDTH + LICKS))
	var falling: Dictionary[Blaze, PackedInt32Array] = {}
	for blaze in blazes():
		var beside := {}
		for index: int in blaze.alight:
			beside.merge(kindling.beside(index))
		var catching := _catching(beside.keys())
		if not catching.is_empty():
			caught.get_or_add(blaze.by, PackedInt32Array()).append_array(catching)
	for blaze in blazes():
		falling[blaze] = blaze.burn_through()
	for by: Unit.Team in caught:
		await _feel_round(caught[by])
		# Those that another side's fire has just got to are left out.
		await _light_slowly(_catching(caught[by]), by)
	for blaze in falling:
		if not falling[blaze].is_empty() and not battle.over:
			await _bring_down(blaze, falling[blaze])
	var pacer := Pacer.new(battle.get_tree())
	for blaze in blazes().duplicate():
		blaze.settle()
		if pacer.is_due():
			await pacer.rest()
	battle.lingering.find_hot_ground()
	give_warning()
	# The player's turn takes a moment to begin, so that has a frame to itself.
	await pacer.rest()


## Gets to know the ground round these parts before it is needed, a little in each
## frame, so that the picture doesn't stop when a whole house catches fire.
func _feel_round(numbers: PackedInt32Array) -> void:
	var pacer := Pacer.new(battle.get_tree())
	for index in numbers:
		if pacer.is_due():
			await pacer.rest()
		if index in kindling.parts:
			Blaze.feel(kindling.parts[index], battle.nav)


## The same round everything that burns, after the ground has changed.
func feel_ground() -> void:
	for blaze in blazes().duplicate():
		await _feel_round(PackedInt32Array(blaze.alight.keys()))


func _bring_down(blaze: Blaze, burned: PackedInt32Array) -> void:
	var pieces: Array[Piece] = []
	for index in burned:
		if index in kindling.parts:
			pieces.append(kindling.parts[index].piece)
	if pieces.is_empty():
		return
	var middle := Vector3.ZERO
	for piece in pieces:
		middle += piece.global_position / pieces.size()
	var reach := 0.0
	for piece in pieces:
		reach = maxf(reach, Paths.across(piece.global_position, middle))
	if blaze.is_collapsing:
		battle.hud.say(("The %s comes down in flames" if blaze.thing is Building else "The %s has burned away") % blaze.called)
		battle.watch.noise(middle, Senses.BLAST_NOISE, middle)
	if battle.rig.shows(middle):
		battle.fx.fire.sparks(middle, clampf(reach, 1.0, 5.0))
	var culprit := battle.harm.culprit
	battle.harm.culprit = blaze.by
	battle.harm.by_magic = false
	await battle.harm.bring_down(battle.map.fell(pieces), middle, reach)
	battle.harm.culprit = culprit


## Takes away whatever has been destroyed, by fire or anything else.
func forget(destroyed: Array[Piece]) -> void:
	var damaged := {}
	for piece in destroyed:
		if piece.index not in kindling.parts:
			continue
		damaged[thing_of(piece.index)] = true
		for blaze in blazes():
			blaze.alight.erase(piece.index)
		wet.erase(piece.index)
		kindling.forget(piece.index)
	for blaze: Blaze in blazes().duplicate():
		# The rest burn on as they did.
		if blaze.thing in damaged:
			blaze.settle()


## How many turns the building has left, if nothing is done about the fire, or 0
## if that would go out before it comes down.
func turns_left(blaze: Blaze) -> int:
	const FURTHEST := 30
	var numbers := kindling.things[blaze.thing]
	var health := {}
	var above := {}
	for index in numbers:
		if index in kindling.parts:
			health[index] = kindling.parts[index].piece.hp
			above.get_or_add(kindling.parts[index].support, []).append(index)
	var alight := blaze.alight.duplicate()
	# Those with something beside them that hasn't caught yet.
	var spreading := alight.duplicate()
	for turn in range(1, FURTHEST + 1):
		if alight.is_empty():
			return 0
		var next := {}
		var fallen: Array = []
		for index: int in spreading.keys():
			var is_done := true
			for other: int in kindling.beside(index):
				if other in health and other not in alight:
					if wet.get(other, 0) <= turn:
						next[other] = true
					else:
						is_done = false
			if is_done:
				spreading.erase(index)
		for index: int in alight:
			health[index] -= kindling.parts[index].loss
			if health[index] <= 0:
				fallen.append(index)
		while not fallen.is_empty():
			var index: int = fallen.pop_back()
			fallen.append_array(above.get(index, []))
			health.erase(index)
			alight.erase(index)
			spreading.erase(index)
		if 1.0 - float(health.size()) / numbers.size() >= Elements.FIRE_COLLAPSE:
			return turn
		for index: int in next:
			if index in health:
				alight[index] = true
				spreading[index] = true
	return 0


# --- Putting it out ---

## The burning parts within `radius` of a place.
func within(at: Vector3, radius: float) -> PackedInt32Array:
	var found := PackedInt32Array()
	for index in kindling.near(PackedVector3Array([at]), radius):
		if blazes().any(func(blaze: Blaze) -> bool: return index in blaze.alight):
			found.append(index)
	return found


## Whether anything burns within `radius` of a place on the map, however high up.
func within_ring(at: Vector3, radius: float) -> bool:
	return blazes().any(func(blaze: Blaze) -> bool: return blaze.alight.keys().any(func(index: int) -> bool: return Paths.across(kindling.parts[index].middle, at) < radius)) \
			or battle.lingering.of(WallOfFlame).any(func(flame: WallOfFlame) -> bool: return Array(flame.points).any(func(point: Vector3) -> bool: return Paths.across(point, at) < radius))


## Whether there is any fire there to put out, of either sort.
func is_burning_near(at: Vector3, radius: float) -> bool:
	return not within(at, radius).is_empty() or battle.lingering.of(WallOfFlame).any(func(flame: WallOfFlame) -> bool: return flame.is_near(at, radius))


## Puts out everything within `radius` of a place. Returns whether it did.
func douse(at: Vector3, radius: float) -> bool:
	if not is_burning_near(at, radius):
		return false
	put_out(within(at, radius))
	for flame: WallOfFlame in battle.lingering.of(WallOfFlame).duplicate():
		flame.put_out(func(point: Vector3) -> bool: return point.distance_to(at) <= radius)
	return true


func put_out(numbers: PackedInt32Array) -> void:
	if numbers.is_empty():
		return
	for index in numbers:
		wet[index] = Elements.SOAKED
	for blaze in blazes().duplicate():
		var before: int = blaze.alight.size()
		for index in numbers:
			blaze.alight.erase(index)
		if blaze.alight.size() == before:
			continue
		blaze.redraw()
		if blaze.alight.is_empty():
			battle.lingering.remove(blaze)
			battle.hud.say("The fire in the %s is out" % blaze.called if blaze.thing is Building else "The %s is no longer burning" % blaze.called)
	battle.lingering.find_hot_ground()


## What each fire will do if it is left alone, for the player.
func outlook() -> PackedStringArray:
	var lines := PackedStringArray()
	for blaze in blazes():
		lines.append("The %s: %s" % [blaze.called, blaze.when_it_falls(blaze.turns_left()).to_lower()])
	return lines


# --- Wind ---

## The parts that a gust would drive the fire into: those downwind of what burns
## in its way.
func would_drive(blaze: Blaze, path: PackedVector3Array, eye: Vector3) -> PackedInt32Array:
	var wind := path[0].direction_to(path[1])
	var found := {}
	for index in blaze.in_wind(path, eye):
		var from := kindling.parts[index].middle
		for other in kindling.near(PackedVector3Array([from, from + wind * WIND_CARRIES * 0.5, from + wind * WIND_CARRIES]), 0.8):
			if other not in found and (kindling.parts[other].middle - from).dot(wind) > 0.0:
				found[other] = true
	return _catching(found.keys())


## Leaves a burn on the ground, for good.
func scorch(at: Vector3, radius: float) -> void:
	battle.map.scorches.append({"at": at, "radius": radius, "days": 0.0})
	battle.fx.scorch(at, radius)


## Burnt ground along a line, which stays after the fire is out.
func char_line(points: PackedVector3Array) -> void:
	for i in range(0, points.size(), 4):
		scorch(points[i], 0.85)

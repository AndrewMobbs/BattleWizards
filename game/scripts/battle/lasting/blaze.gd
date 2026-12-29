class_name Blaze
extends Peril
## A building or a piece of scenery that is on fire. It burns whoever is beside
## it, and nobody stays inside. What it does from turn to turn is up to Fires.

## A Building, or a Piece of scenery.
var thing: Object
## What people call that.
var called := ""
## The parts that are on fire, by number.
var alight: Dictionary[int, bool] = {}
## Whether what is falling now is the last of it.
var is_collapsing := false
var smoke: SmokeBank
## How far nodes of the walkable area that are near enough to matter are from the
## fire, in metres.
var _heat: Dictionary[int, float] = {}
## The version of the walkable area that this is true for, or -1 if other parts burn now.
var _heat_version := -1
var _fires: Fires
## Turns until it comes down, once worked out, or -1.
var _left := -1
## The burning parts and the middle of them, kept until others burn.
var _burning: Array[Kindling.Part] = []
var _middle := Vector3.ZERO
## What Piece.cutaways was when the flames were last shown or hidden.
var _shown_at := -1


func _init(in_battle: Battle, what: Object, first: PackedInt32Array, side: Unit.Team) -> void:
	super(in_battle)
	_fires = battle.fires
	thing = what
	called = what.called
	damage = Elements.FIRE_DAMAGE
	by = side
	view = BurningView.new()
	for index in first:
		alight[index] = true
	redraw()


func take(caught: PackedInt32Array) -> void:
	for index in caught:
		alight[index] = true
	redraw()


func _parts() -> Array[Kindling.Part]:
	if _burning.size() != alight.size():
		_burning = []
		_middle = Vector3.ZERO
		for index in alight:
			var part := _fires.kindling.parts[index]
			_burning.append(part)
			_middle += part.middle / alight.size()
	return _burning


## The pieces of the map that are on fire.
func burning() -> Array[Piece]:
	var found: Array[Piece] = []
	for part in _parts():
		found.append(part.piece)
	return found


func middle() -> Vector3:
	return Vector3.ZERO if _parts().is_empty() else _middle


# --- Burning ---

## Takes a turn's worth out of whatever is alight. Returns what that brings down,
## which is everything if there isn't enough left to stand.
func burn_through() -> PackedInt32Array:
	var gone := PackedInt32Array()
	for index in alight:
		var part := _fires.kindling.parts[index]
		part.piece.hp -= part.loss
		if part.piece.hp <= 0:
			gone.append(index)
	var numbers := _fires.kindling.things[thing]
	var standing := {}
	var above := {}
	for index in numbers:
		if index in _fires.kindling.parts:
			standing[index] = true
			above.get_or_add(_fires.kindling.parts[index].support, []).append(index)
	var falling := Array(gone)
	while not falling.is_empty():
		var index: int = falling.pop_back()
		if standing.erase(index):
			falling.append_array(above.get(index, []))
	is_collapsing = not gone.is_empty() and 1.0 - float(standing.size()) / numbers.size() >= Elements.FIRE_COLLAPSE
	if is_collapsing:
		gone.append_array(PackedInt32Array(standing.keys()))
	return gone


## Goes out if there is nothing left to burn, and otherwise shows how it stands.
func settle() -> void:
	if alight.is_empty():
		battle.lingering.remove(self)
	else:
		redraw()


## Shows what is on fire now, with smoke to match.
func redraw() -> void:
	_left = -1
	_heat_version = -1
	_burning = []
	_shown_at = -1
	for index in _fires.kindling.things[thing]:
		var part: Kindling.Part = _fires.kindling.parts.get(index)
		if part and (index in alight or part.piece.charred > 0.0):
			part.piece.burn((1.0 - clampf(float(part.piece.hp) / part.piece.whole, 0.0, 1.0)) * 0.75 + 0.25 if index in alight else 0.0, index in alight)
	show_on_floor()
	if smoke:
		smoke.follow(self)
	battle.previews.forget()


## Turns until it comes down, or 0 if it won't.
func turns_left() -> int:
	if _left < 0:
		_left = _fires.turns_left(self)
	return _left


# --- Who is in it ---

func covers(p: Vector3) -> bool:
	if alight.is_empty():
		return false
	var id := battle.nav.node_at(p, 1.0)
	if id >= 0:
		return _heat.get(id, INF) <= Elements.FIRE_HEAT
	return _parts().any(func(part: Kindling.Part) -> bool: return part.gap_to(p + Vector3.UP * 0.9) <= Elements.FIRE_HEAT)


## Whether nobody should stay there: beside the fire, or in a burning building.
func menaces(p: Vector3) -> bool:
	return not alight.is_empty() and (is_inside(p) or covers(p))


func is_inside(p: Vector3) -> bool:
	return thing is Building and (thing as Building).level_at(p) != Piece.OUTSIDE


func dread_at(p: Vector3) -> float:
	return FoeAi.IN_BURNING_HOUSE if not alight.is_empty() and is_inside(p) else super(p)


func find_nodes(found: Dictionary) -> void:
	if _heat_version != battle.nav.version:
		_heat_version = battle.nav.version
		_heat.clear()
		for part in _parts():
			feel(part, battle.nav)
			for id in part.heat:
				if part.heat[id] < _heat.get(id, INF):
					_heat[id] = part.heat[id]
	found.merge(_heat)


## Works out how far the ground round a part is from it, unless that is known already.
static func feel(part: Kindling.Part, nav: NavField) -> void:
	var is_known := part.heat_version >= 0 and not nav.has_changed(part.heated, part.heat_version)
	part.heat_version = nav.version
	if is_known:
		return
	const WIDE := Elements.FIRE_HEAT + Lingering.BERTH
	const CHEST := Vector3.UP * 0.9
	var around := (part.piece.global_transform * part.box).grow(WIDE)
	part.heated = nav.square(around.get_center(), maxf(around.size.x, around.size.z) / 2.0 + NavField.CELL)
	part.heat.clear()
	for id in nav.nodes_within(around.position - CHEST, around.end - CHEST):
		var gap := part.gap_to(nav.position_of(id) + CHEST)
		if gap < WIDE:
			part.heat[id] = gap


# --- What others do to it ---

func meet(other: LastingSpell) -> void:
	if not other.smothers_fire():
		return
	var soaked := PackedInt32Array()
	for index in alight:
		if other.soaks(_fires.kindling.parts[index].middle):
			soaked.append(index)
	_fires.put_out(soaked)


## The parts of it that a gust going that way from `eye` would reach.
func in_wind(path: PackedVector3Array, eye: Vector3) -> PackedInt32Array:
	var reached := PackedInt32Array()
	for index in alight:
		var part := _fires.kindling.parts[index]
		var nearest := Geometry3D.get_closest_point_to_segment(part.middle, path[0], path[1])
		if Paths.across(part.middle, nearest) > Elements.GUST_WIDTH or absf(part.middle.y - eye.y) > 4.0 or Paths.across(part.middle, path[0]) > Paths.across(path[0], path[1]):
			continue
		# The wind gets to it if nothing but itself, or its own walls, is in the way.
		var hit := battle.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, part.middle, 1))
		if hit.is_empty() or hit.collider is Piece and (hit.collider == part.piece or thing is Building and hit.collider.building == thing):
			reached.append(index)
	return reached


func is_fanned(path: PackedVector3Array, eye: Vector3) -> bool:
	return not _fires.would_drive(self, path, eye).is_empty()


func fan(_along: Array[PackedVector3Array], side: Unit.Team, path: PackedVector3Array, eye: Vector3) -> void:
	by = side
	_fires.drive(_fires.would_drive(self, path, eye), side)


func when_fanned() -> String:
	return "Drives the fire through the %s" % called if thing is Building else "Fans the burning %s" % called


# --- What the player sees ---

func describe(p: Vector3) -> String:
	if alight.is_empty() or not (menaces(p) or _is_part_of_it(p)):
		return ""
	var left := turns_left()
	return "The %s is on fire: burns anyone beside it for %d\n%s" % [called, damage, when_it_falls(left)]


func when_it_falls(turns_to_go: int) -> String:
	if turns_to_go <= 0:
		return "It will burn out before it falls"
	var what := "Comes down" if thing is Building else "Burns away"
	return what + (" at the end of this turn" if turns_to_go == 1 else " in %d turns" % turns_to_go)


func _is_part_of_it(p: Vector3) -> bool:
	return thing is Building and (thing as Building).encloses(p) or _parts().any(func(part: Kindling.Part) -> bool: return part.gap_to(p) < 0.5)


func deed() -> String:
	return "is burned by the %s" % called


func show_on_floor() -> void:
	if _shown_at == Piece.cutaways:
		return
	_shown_at = Piece.cutaways
	(view as BurningView).show_parts(_parts().filter(func(part: Kindling.Part) -> bool: return not part.piece.hidden_by_cutaway))


func vanish() -> void:
	if smoke:
		smoke.burned_out()
	(view as BurningView).die_down()


func keeps_off_crows() -> String:
	return "fire"


func arrive() -> void:
	smoke = SmokeBank.new(battle, self)
	battle.lingering.add(smoke)

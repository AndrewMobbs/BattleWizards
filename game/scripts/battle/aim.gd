class_name Aim
extends RefCounted
## Works out what can be seen and hit from where.

## Whoever is at least this far above somebody, from eye to foot, and no further
## to one side, leans out to see them.
const LEANS_FROM := 4.4
const LEANS_ACROSS := 4.5
## How they lean, as metres ahead and up: over a parapet or out of a window, or
## down through a gap in the floor made for it.
const LEANING: Array[Vector2] = [Vector2(1.0, 0.1), Vector2(1.4, 0.0), Vector2(0.35, -2.0)]

var battle: Battle
## Used for every line that is traced, as there can be a thousand for one step.
var _ray := PhysicsRayQueryParameters3D.new()


func _init(for_battle: Battle) -> void:
	battle = for_battle
	_ray.collision_mask = 1


## Share of a unit's body visible from a point, 0 to 1, from nine traced lines.
## Fog stops sight but not an explosion.
## `tall` is their height as a share of a person's, and `wide` half their width.
func exposure(from: Vector3, feet: Vector3, through_fog := false, tall := 1.0, wide := Unit.RADIUS) -> float:
	from = vantage(from, feet)
	var seen := 0
	for to in _body(from, feet, tall, wide):
		if not through_fog and not battle.lingering.of(FogBank).is_empty() and battle.lingering.hides(from, to):
			continue
		if is_clear(from, to):
			seen += 1
	return seen / 9.0


## Whether any of that body can be seen from there, which is quicker to find out
## than how much of it can.
func shows(from: Vector3, feet: Vector3, through_fog := false, tall := 1.0, wide := Unit.RADIUS) -> bool:
	from = vantage(from, feet)
	var is_foggy := not through_fog and not battle.lingering.of(FogBank).is_empty()
	for to in _body(from, feet, tall, wide):
		if not (is_foggy and battle.lingering.hides(from, to)) and is_clear(from, to):
			return true
	return false


## The same share for somebody where they stand.
func exposure_of(from: Vector3, unit: Unit, through_fog := false) -> float:
	return exposure(from, unit.global_position, through_fog, unit.stature, unit.girth)


## Where on somebody a shot should go: the middle of the chest, or whatever shows
## nearest to it. Otherwise it would be seen to go through their cover.
func mark(from: Vector3, unit: Unit) -> Vector3:
	from = vantage(from, unit.global_position)
	var chest := StrikeSpell.chest(unit)
	if is_clear(from, chest):
		return chest
	var best := chest
	for to in _body(from, unit.global_position, unit.stature, unit.girth):
		if (best == chest or to.distance_to(chest) < best.distance_to(chest)) and is_clear(from, to):
			best = to
	return best


## Nine points spread over a body, as seen from somewhere.
func _body(from: Vector3, feet: Vector3, tall: float, wide: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	var side := (feet - from).cross(Vector3.UP).normalized() * wide * 0.75
	for height: float in [0.3, 0.9, 1.5]:
		for offset: float in [-1.0, 0.0, 1.0]:
			points.append(feet + Vector3.UP * height * tall + side * offset)
	return points


## Whether nothing solid lies between two points.
func is_clear(from: Vector3, to: Vector3) -> bool:
	_ray.from = from
	_ray.to = to
	return battle.get_world_3d().direct_space_state.intersect_ray(_ray).is_empty()


## Where someone's eye is when they look at a place. Nobody could see the foot of
## their own wall past its battlements, so whoever has a place almost straight
## below them leans out, and a gate can be defended from above it. `height` is how far
## above the ground they mean to look or to throw.
func vantage(eye: Vector3, feet: Vector3, height := 0.9) -> Vector3:
	var there := feet + Vector3.UP * height
	if eye.y - feet.y < LEANS_FROM or Paths.across(eye, feet) > LEANS_ACROSS or is_clear(eye, there):
		return eye
	for lean in LEANING:
		for i in 8:
			var out := eye + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 8) * lean.x + Vector3.UP * lean.y
			if is_clear(eye, out) and is_clear(out, there):
				return out
	return eye


## How likely an ability is to hit someone from here, from 0 to 1.
func chance(attacker: Unit, id: String, target: Unit) -> float:
	var distance := attacker.global_position.distance_to(target.global_position)
	return Abilities.hit_chance(attacker.ability(id), distance, clear_shot(attacker, attacker.ability(id), target), target.parry) * steadiness(attacker)


## Share of the target an attack can reach. Spirit magic and crows need no line
## of sight when an Augur guides them.
func clear_shot(attacker: Unit, data: Dictionary, target: Unit) -> float:
	if is_guided(attacker, data, target):
		return 1.0
	var showing := exposure_of(attacker.eye(), target)
	return 1.0 if showing > 0.0 and data.get("past_cover", false) else showing


## Whether an Augur who can see the target is helping.
func is_guided(attacker: Unit, data: Dictionary, target: Unit) -> bool:
	return data.get("guided", false) and battle.lingering.guided(attacker, target)


## How well someone aims in the state they are in, from 0 to 1.
func steadiness(attacker: Unit) -> float:
	return (Nerve.SHAKEN_AIM if attacker.nerve.is_shaken() else 1.0) * (Rules.CROW_AIM if attacker.mobbed else 1.0)


## Where a thrown spell really lands: the first thing it meets on the way.
func impact_point(from: Vector3, to: Vector3) -> Vector3:
	return first_met(vantage(from, to, 0.3), to + Vector3.UP * 0.3)


## Just in front of the first solid thing between two points, or the second of
## them if nothing is in the way.
func first_met(from: Vector3, to: Vector3) -> Vector3:
	var hit := battle.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	return to if hit.is_empty() else hit.position + hit.normal * 0.15


## Whether a shot from one point through another passes close to someone.
func passes(from: Vector3, through: Vector3, unit: Unit, wide: float) -> bool:
	var feet := unit.global_position
	var beyond := through + from.direction_to(through) * 3.0
	var nearest := Geometry3D.get_closest_points_between_segments(from, beyond, feet + Vector3.UP * 0.3, feet + Vector3.UP * 1.7 * unit.stature)
	return nearest[0].distance_to(nearest[1]) < wide

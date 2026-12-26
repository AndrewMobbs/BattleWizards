class_name Aim
extends RefCounted
## Works out what can be seen and hit from where.

var battle: Battle


func _init(for_battle: Battle) -> void:
	battle = for_battle


## Share of a unit's body visible from a point, 0 to 1, from nine traced lines.
## Fog stops sight but not an explosion.
## `tall` is their height as a share of a person's, and `wide` half their width.
func exposure(from: Vector3, feet: Vector3, through_fog := false, tall := 1.0, wide := Unit.RADIUS) -> float:
	var space := battle.get_world_3d().direct_space_state
	var side := (feet - from).cross(Vector3.UP).normalized() * wide * 0.75
	var seen := 0
	for height: float in [0.3, 0.9, 1.5]:
		for offset: float in [-1.0, 0.0, 1.0]:
			var to := feet + Vector3.UP * height * tall + side * offset
			if not through_fog and not battle.lingering.fogs.is_empty() and battle.lingering.hides(from, to):
				continue
			var ray := PhysicsRayQueryParameters3D.create(from, to, 1)
			if space.intersect_ray(ray).is_empty():
				seen += 1
	return seen / 9.0


## The same for somebody where they stand.
func exposure_of(from: Vector3, unit: Unit, through_fog := false) -> float:
	return exposure(from, unit.global_position, through_fog, unit.stature, unit.girth)


## How likely an ability is to hit someone from here, from 0 to 1.
func chance(attacker: Unit, id: String, target: Unit) -> float:
	var distance := attacker.global_position.distance_to(target.global_position)
	return Rules.hit_chance(attacker.ability(id), distance, clear_shot(attacker, attacker.ability(id), target), target.parry) * steadiness(attacker)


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
	return (Rules.SHAKEN_AIM if attacker.is_shaken() else 1.0) * (Rules.CROW_AIM if attacker.mobbed else 1.0)


## Where a thrown spell really lands: the first thing it meets on the way.
func impact_point(from: Vector3, to: Vector3) -> Vector3:
	var aim := to + Vector3.UP * 0.3
	var hit := battle.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, aim, 1))
	if hit.is_empty():
		return aim
	return hit.position + hit.normal * 0.15


## Whether a shot from one point through another passes close to someone.
func passes(from: Vector3, through: Vector3, unit: Unit, wide: float) -> bool:
	var feet := unit.global_position
	var beyond := through + from.direction_to(through) * 3.0
	var nearest := Geometry3D.get_closest_points_between_segments(from, beyond, feet + Vector3.UP * 0.3, feet + Vector3.UP * 1.7 * unit.stature)
	return nearest[0].distance_to(nearest[1]) < wide

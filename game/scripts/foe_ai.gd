class_name FoeAi
extends RefCounted
## Chooses a bandit's turn by scoring a limited set of reachable positions.

const SAMPLES := 40
## Longest time to spend thinking before letting a frame be drawn.
const SLICE_USEC := 3000


class Plan:
	var path := PackedVector3Array()
	var target: Unit
	var ability := ""


static func plan(battle: Battle, unit: Unit) -> Plan:
	var best := Plan.new()
	var id: String = unit.abilities[0]
	var ability: Dictionary = Rules.ABILITIES[id]
	var melee: bool = ability.get("melee", false)
	var wizards := battle.living(Unit.Team.WIZARDS)
	if wizards.is_empty():
		return best
	var reach: NavField.Reach = await battle.nav.flood_in_background(battle.get_tree(), unit.global_position, unit.mp, battle.positions_except(unit))

	var candidates: Array[int] = []
	var ids := reach.cost.keys()
	for i in mini(SAMPLES, ids.size()):
		candidates.append(ids[battle.rng.randi_range(0, ids.size() - 1)])
	if melee:
		# Always consider the ground right next to each wizard.
		for node: int in ids:
			var p := battle.nav.position_of(node)
			for wizard in wizards:
				if p.distance_to(wizard.global_position) < 1.4:
					candidates.append(node)

	var best_score := _score(battle, unit, id, unit.global_position, 0.0, wizards, best)
	var slice_began := Time.get_ticks_usec()
	for node in candidates:
		if Time.get_ticks_usec() - slice_began > SLICE_USEC:
			await battle.get_tree().process_frame
			slice_began = Time.get_ticks_usec()
		var trial := Plan.new()
		var p := battle.nav.position_of(node)
		var score := _score(battle, unit, id, p, reach.cost[node], wizards, trial)
		if score > best_score:
			var path := battle.nav.path_to(reach, p)
			if path.is_empty():
				continue
			trial.path = path
			best_score = score
			best = trial
	if best.target == null:
		best.path = await _approach(battle, unit, wizards)
	return best


## With nobody to attack, heads for the wizard with the shortest walking route,
## so stairs and doors are used even when they lead away at first.
static func _approach(battle: Battle, unit: Unit, wizards: Array[Unit]) -> PackedVector3Array:
	var reach: NavField.Reach = await battle.nav.flood_in_background(battle.get_tree(), unit.global_position, 90.0, battle.positions_except(unit))
	var goal := -1
	var slice_began := Time.get_ticks_usec()
	for node: int in reach.cost:
		if Time.get_ticks_usec() - slice_began > SLICE_USEC:
			await battle.get_tree().process_frame
			slice_began = Time.get_ticks_usec()
		if goal >= 0 and reach.cost[node] >= reach.cost[goal]:
			continue
		var p := battle.nav.position_of(node)
		for wizard in wizards:
			if p.distance_to(wizard.global_position) < 1.4:
				goal = node
				break
	if goal < 0:
		return PackedVector3Array()
	var path := battle.nav.path_to(reach, battle.nav.position_of(goal))
	var walked := 0.0
	for i in range(1, path.size()):
		walked += path[i].distance_to(path[i - 1])
		if walked > unit.mp:
			path = path.slice(0, i)
			break
	return path if path.size() > 1 else PackedVector3Array()


static func _score(battle: Battle, unit: Unit, id: String, at: Vector3, cost: float, wizards: Array[Unit], out: Plan) -> float:
	var ability: Dictionary = Rules.ABILITIES[id]
	var melee: bool = ability.get("melee", false)
	var can_attack: bool = unit.mp - cost >= ability["mp"]
	var nearest := INF
	var danger := 0.0
	var best_attack := 0.0
	for wizard in wizards:
		var distance := at.distance_to(wizard.global_position)
		nearest = minf(nearest, distance)
		var exposure := battle.exposure(at + Vector3.UP * Unit.EYE, wizard.global_position)
		danger += exposure
		if can_attack:
			var value: float = Rules.hit_chance(ability, distance, exposure) * ability["damage"]
			if wizard.hp <= ability["damage"]:
				value *= 1.6
			if value > best_attack:
				best_attack = value
				out.target = wizard
				out.ability = id
	return best_attack * 3.0 - danger * (0.1 if melee else 0.2) - nearest * (0.5 if melee else 0.3) - cost * 0.02

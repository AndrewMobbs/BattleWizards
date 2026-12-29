class_name Captain
extends RefCounted
## Plays the squad's side as a careful player would, for battles that are only
## fought to see how hard they are. It keeps the squad together, shoots at one
## enemy until it falls, and backs away from whatever would reach it. It isn't
## as clever as a person, so compare one battle with another and not with play.

## Places that each wizard considers before every action.
const PLACES := 24
## What a point of harm that might be done to a wizard counts for, against one
## done to an enemy.
const CAUTION := 0.35
## And what a point of movement counts for.
const EFFORT := 0.3
## Places from which each wizard considers every spell, which takes longer.
const VANTAGES := 4
## Energy that a spell takes is worth this much of its harm, as it can't be used twice.
const THRIFT := 0.04
## Movement that is kept back for a shot at whoever comes into view.
const KEPT := 4.0
## How many turns to wait for enemies who have been seen to come closer.
const PATIENCE := 2
const PATIENCE_AT_HOME := 12
## Spells that break a door, the best first, and how near to it to cast them.
const BREAKERS := ["break_stone", "fireball"]
const FROM := 12.0

var battle: Battle
## Whether to wait for the enemy, and not go looking for them for a long time.
var stays := false
var _waited := 0


class Choice:
	var who: Unit
	var path := PackedVector3Array()
	var id := ""
	var target: Unit
	## The spell, if it isn't an ordinary attack.
	var cast: Cast
	var score := 0.0


func _init(for_battle: Battle) -> void:
	battle = for_battle


## Does everything the squad will do this turn, but doesn't end it.
func play_turn() -> void:
	await _tend()
	if battle.siege.is_ours() and battle.siege.target and not battle.over:
		await _man_the_door()
	var fought := false
	var done := {}
	while not battle.over:
		var best: Choice = null
		for wizard in battle.living(Unit.Team.WIZARDS):
			if wizard in done:
				continue
			var choice := await _consider(wizard)
			if choice == null:
				done[wizard] = true
			elif best == null or choice.score > best.score:
				best = choice
		if best == null:
			break
		fought = true
		if not best.path.is_empty():
			await _walk(best.who, best.path)
		if battle.over or not best.who.alive:
			continue
		if best.cast and best.cast.target == null or best.target and best.target.alive:
			if await battle.perform(best.cast if best.cast else Cast.new(battle, best.who, best.id, best.target.global_position, best.target)):
				continue
		done[best.who] = true
	if battle.over:
		return
	var pinned := not fought and _is_noticed()
	if fought or pinned and _waited < PATIENCE:
		# Out of reach of archers on a wall, they would wait there for ever.
		_waited = _waited + 1 if pinned else 0
		for wizard in battle.living(Unit.Team.WIZARDS):
			if not battle.over and wizard.alive:
				await _back_away(wizard)
	elif _waited < (PATIENCE_AT_HOME if stays else PATIENCE) and battle.living(Unit.Team.FOE).any(func(foe: Unit) -> bool: return foe.alert):
		_waited += 1
	elif not await _break_in():
		await _advance(pinned)


func _spotted() -> Array[Unit]:
	return battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return foe.spotted)


## Whether anyone in sight knows that the squad is there. Those who don't can be
## crept up on.
func _is_noticed() -> bool:
	return _spotted().any(func(foe: Unit) -> bool: return foe.alert)


func _walk(who: Unit, path: PackedVector3Array) -> void:
	battle.busy = true
	await battle.walking.along(who, path)
	battle.watch.look()
	battle.busy = false
	battle.check_over()


## Puts the dying to sleep, if anyone can get to them.
func _tend() -> void:
	for body in battle.fallen.down():
		if body.dying == 0:
			continue
		for wizard in battle.living(Unit.Team.WIZARDS):
			if wizard.mp < Rules.THORN_COST or battle.over:
				continue
			if not battle.fallen.in_reach(wizard, body):
				var reach := await battle.routes(wizard, wizard.mp - Rules.THORN_COST)
				var goal := -1
				for id: int in reach.cost:
					if battle.nav.position_of(id).distance_to(body.global_position) < Rules.THORN_REACH - 0.3 and (goal < 0 or reach.cost[id] < reach.cost[goal]):
						goal = id
				if goal < 0:
					continue
				await _walk(wizard, battle.nav.path_to(reach, battle.nav.position_of(goal)))
			if wizard.alive and wizard.mp >= Rules.THORN_COST and battle.fallen.in_reach(wizard, body):
				await battle.fallen.put_to_sleep(wizard, body)
				break


## The best thing that a wizard could do now, or null if nothing is worth it.
func _consider(wizard: Unit) -> Choice:
	var foes := _spotted()
	var best: Choice = null
	if not wizard.is_spent():
		best = _spell_from(wizard, wizard.global_position, 0.0, foes)
	if foes.is_empty() or wizard.is_spent():
		return best
	var search := Search.new(battle, await battle.routes(wizard, wizard.mp), wizard.global_position)
	var here := _danger(wizard.global_position, foes)
	var nodes := search.here_or_some(PLACES)
	var found: Dictionary[int, Choice] = {}
	var worth := func(node: int) -> float:
		if found.get(node):
			# The same place can be drawn twice.
			return found[node].score
		var at := search.place(node)
		var trial := _attack_from(wizard, at, search.cost(node), foes)
		var spell := _spell_from(wizard, at, search.cost(node), foes) if node != Search.HERE and found.size() <= VANTAGES else null
		if spell and (trial == null or spell.score > trial.score):
			trial = spell
		found[node] = trial
		if trial == null:
			return -INF
		trial.score -= (_danger(at, foes) - here) * CAUTION + search.cost(node) * EFFORT
		return trial.score
	var goal := await search.best(nodes, worth, best.score if best else 1.0)
	if goal == Search.NOWHERE:
		return best
	found[goal].path = search.way(goal)
	return found[goal]


## The best blow or shot that a wizard could make from a place.
func _attack_from(wizard: Unit, at: Vector3, cost: float, foes: Array[Unit]) -> Choice:
	var best: Choice = null
	for foe in foes:
		var distance := at.distance_to(foe.global_position)
		var showing := battle.aim.exposure(at + Vector3.UP * wizard.eye_height(), foe.global_position, false, foe.stature, foe.girth)
		if showing <= 0.0:
			continue
		for id: String in wizard.abilities:
			var data := wizard.ability(id)
			var kind := Spells.of(data["kind"]) as StrikeSpell
			if kind == null or not kind.goes_with_moving() or wizard.why_not(id) or wizard.mp - cost < data["mp"] or Abilities.strength(data, distance) <= 0.0:
				continue
			var there := Abilities.faded(data, distance)
			var harm := kind.harm(there, foe)
			if data["damage"] > 0:
				harm = _harm(foe, harm)
			elif foe.nerve.broken or kind.unfit(Cast.new(battle, wizard, id, foe.global_position, foe)):
				continue
			var worth := (Abilities.hit_chance(data, distance, showing, foe.parry) * harm + kind.gain(there, wizard)) * _thrift(data)
			if worth > (best.score if best else 0.0):
				best = _choice(wizard, id, worth)
				best.target = foe
	return best


## The best spell that a wizard could cast from a place, going by what an enemy in
## their shoes would think of it. See Spell.options.
func _spell_from(wizard: Unit, at: Vector3, cost: float, foes: Array[Unit]) -> Choice:
	var best: Choice = null
	var stood := wizard.global_position
	wizard.global_position = at
	for id: String in wizard.abilities:
		var data := wizard.ability(id)
		if wizard.why_not(id) or wizard.mp - cost < data["mp"]:
			continue
		var any := Cast.new(battle, wizard, id)
		for cast in any.spell.options(any, foes):
			# With nobody in sight an enemy would go by what it knows of the squad.
			if foes.is_empty() and cast.target == null:
				continue
			var worth := cast.worth * _thrift(data)
			if worth > maxf(Bands.WORTH_A_SPELL * 0.5, best.score if best else 0.0) and cast.strength() >= 0.6 and cast.problem() == "":
				best = _choice(wizard, id, worth)
				best.cast = cast
				best.target = cast.target
	wizard.global_position = stood
	return best


func _choice(who: Unit, id: String, score: float) -> Choice:
	var choice := Choice.new()
	choice.who = who
	choice.id = id
	choice.score = score
	return choice


## Several cheap attacks are worth more than one that takes everything.
func _thrift(data: Dictionary) -> float:
	return 1.0 - THRIFT * data["energy"]


## What harm is worth. Finishing somebody off is worth more, and so is keeping on
## at somebody who is already hurt.
func _harm(foe: Unit, damage: float) -> float:
	return minf(damage, foe.hp) * (1.8 if damage >= foe.hp else 1.0 + 0.6 * (1.0 - float(foe.hp) / foe.max_hp))


## The harm that everyone in sight could do next turn to somebody standing here.
func _danger(at: Vector3, foes: Array[Unit]) -> float:
	var sum := 0.0
	for foe in foes:
		if foe.nerve.broken or not foe.alert:
			continue
		for id: String in foe.abilities.slice(0, 1):
			var data := foe.ability(id)
			var spare: float = foe.max_mp - data["mp"] + data["range"] - foe.global_position.distance_to(at)
			sum += data["damage"] * foe.turns * clampf(spare / 4.0 + 0.5, 0.0, 1.0)
	return sum


## Uses what movement is left to get out of reach, without leaving the others.
func _back_away(wizard: Unit) -> void:
	var foes := _spotted()
	var here := _danger(wizard.global_position, foes)
	if here <= 0.0 or wizard.mp < 1.0:
		return
	var search := Search.new(battle, await battle.routes(wizard, wizard.mp), wizard.global_position)
	var worth := func(node: int) -> float: return -_danger(search.place(node), foes) - 0.5 * _apart(wizard, search.place(node))
	var path := search.way(await search.best(search.some(PLACES * 2), worth, 5.0 + worth.call(Search.HERE)))
	if not path.is_empty():
		await _walk(wizard, path)


## How far a place is from the rest of the squad, over what is close enough.
func _apart(wizard: Unit, at: Vector3) -> float:
	var sum := 0.0
	for other in battle.living(Unit.Team.WIZARDS):
		if other != wizard:
			sum += maxf(0.0, at.distance_to(other.global_position) - 6.0)
	return sum


## Sends whoever is out of danger to where they can strike at those who are hacking
## at a door of ours.
func _man_the_door() -> void:
	var before: Array[Vector3] = battle.siege.target.front()
	for wizard in battle.living(Unit.Team.WIZARDS):
		var covers := func(p: Vector3) -> bool: return p.y > before[0].y + 2.0 and battle.aim.exposure(p + Vector3.UP * wizard.eye_height(), before[0]) > 0.3
		if battle.over or not wizard.alive or covers.call(wizard.global_position):
			continue
		var path := await FoeAi.go_to(battle, wizard, covers, wizard.mp)
		if path.size() > 1:
			await _walk(wizard, path)


## Breaks down a door, with spells or by hand, if there is no other way to anybody.
## Returns whether there was one in the way.
func _break_in() -> bool:
	var squad := battle.living(Unit.Team.WIZARDS)
	if battle.siege.is_ours() or battle.siege.shut_doors().is_empty() or not battle.living(Unit.Team.FOE).all(battle.siege.is_shut_out):
		return false
	var nearest: Door = null
	for door in battle.siege.shut_doors():
		if nearest == null or door.global_position.distance_to(squad[0].global_position) < nearest.global_position.distance_to(squad[0].global_position):
			nearest = door
	var at := nearest.global_transform * Vector3(0, 1.0, 0.2)
	var beside := nearest.front()
	for wizard in squad:
		if not is_instance_valid(nearest) or nearest.hp <= 0:
			break
		var spells := BREAKERS.filter(func(id: String) -> bool: return id in wizard.abilities)
		var can_strike := func(p: Vector3) -> bool:
			if spells.is_empty():
				return beside.any(func(place: Vector3) -> bool: return place.distance_to(p) < 0.8)
			return p.distance_to(at) < FROM and battle.aim.is_clear(p + Vector3.UP * wizard.eye_height(), at)
		if not can_strike.call(wizard.global_position):
			var path := await FoeAi.go_to(battle, wizard, can_strike, wizard.mp)
			if path.size() > 1:
				await _walk(wizard, path)
		if battle.over or not is_instance_valid(nearest) or nearest.hp <= 0:
			break
		if not wizard.alive or not can_strike.call(wizard.global_position):
			continue
		for id: String in spells:
			if is_instance_valid(nearest) and nearest.hp > 0 and wizard.why_not(id) == "":
				await battle.use_ability(wizard, id, at, null)
		if is_instance_valid(nearest) and nearest.hp > 0 and wizard.mp >= Rules.HACK_COST and battle.siege.is_beside(nearest, wizard.global_position):
			battle.busy = true
			await battle.siege.hack(wizard, nearest)
			battle.busy = false
	return true


## Goes looking for the nearest enemy, with everyone keeping together. They stop when
## they are noticed, unless they are `storming` the place.
func _advance(storming := false) -> void:
	var squad := battle.living(Unit.Team.WIZARDS)
	var foes := battle.living(Unit.Team.FOE)
	var middle := Vector3.ZERO
	for wizard in squad:
		middle += wizard.global_position / squad.size()
	foes.sort_custom(func(a: Unit, b: Unit) -> bool: return a.global_position.distance_to(middle) < b.global_position.distance_to(middle))
	var places: Array[Vector3] = [foes[0].global_position]
	squad.sort_custom(func(a: Unit, b: Unit) -> bool: return a.global_position.distance_to(places[0]) < b.global_position.distance_to(places[0]))
	var front := INF
	for wizard in squad:
		if battle.over or not wizard.alive or _is_noticed() and not storming:
			return
		var path := await FoeAi.go_to(battle, wizard, func(p: Vector3) -> bool: return p.distance_to(places[0]) < 3.0, wizard.mp - KEPT)
		if front == INF:
			# Whoever leads waits for those behind.
			var last: float = squad.map(func(other: Unit) -> float: return other.global_position.distance_to(places[0])).max()
			front = maxf(0.0, last - wizard.max_mp)
		if path.size() > 1 and path[path.size() - 1].distance_to(places[0]) >= front - 2.0:
			await _walk(wizard, path)

class_name Morale
extends RefCounted
## Nerve: what frightens people, what steadies them, and what they do when
## they break. Wounds, falling comrades and explosions all wear it down.

var battle: Battle


func _init(for_battle: Battle) -> void:
	battle = for_battle


func frighten(unit: Unit, amount: float) -> void:
	if battle.scripted or not unit.alive:
		return
	var was_shaken := unit.is_shaken()
	unit.nerve = maxf(0.0, unit.nerve - amount)
	if not unit.broken and unit.nerve <= Rules.BREAKING_POINT:
		unit.broken = true
		_announce(unit, "Breaks!")
	elif unit.is_shaken() and not was_shaken:
		_announce(unit, "Shaken")
	unit.refresh_label()


func steady(unit: Unit, amount: float) -> void:
	unit.nerve = minf(unit.max_nerve, unit.nerve + amount)
	if unit.broken and not unit.is_shaken():
		unit.broken = false
		_announce(unit, "Rallies")
	unit.refresh_label()


## Everyone who sees someone fall takes it to heart, one way or the other.
func fallen(unit: Unit) -> void:
	if battle.scripted:
		return
	for other in battle.units:
		if not other.alive or not battle.watch.sees(other, unit):
			continue
		if other.team == unit.team:
			frighten(other, Rules.FRIGHT_FALLEN)
			if other.team == Unit.Team.FOE:
				battle.watch.alarm(other, unit.global_position)
		else:
			steady(other, Rules.HEART_FALLEN)
	lost(unit.team)


## Called when someone dies or runs. Losing half the side shakes the rest.
func lost(team: Unit.Team) -> void:
	var side := battle.units.filter(func(u: Unit) -> bool: return u.team == team)
	var left := battle.living(team)
	if side.size() - left.size() == ceili(side.size() / 2.0):
		for unit in left:
			if unit.alert:
				frighten(unit, Rules.FRIGHT_HALF_LOST)
	# The last few bandits realise something is wrong and come looking, so
	# that the player doesn't have to search every room for them.
	var wizards := battle.living(Unit.Team.WIZARDS)
	if team == Unit.Team.FOE and left.size() <= side.size() * Rules.LAST_FEW and not wizards.is_empty():
		for foe in left:
			if not foe.alert:
				battle.watch.alarm(foe, wizards[0].global_position)


func blast(at: Vector3, radius: float, by: Unit.Team) -> void:
	for unit in battle.units:
		if unit.team != by and unit.global_position.distance_to(at) < radius * 2.0:
			frighten(unit, Rules.FRIGHT_BLAST)


## Recovers a little at the start of a turn, faster out of the enemy's sight.
func rest(unit: Unit) -> void:
	var hidden := unit not in battle.watch.exposed if unit.team == Unit.Team.WIZARDS else not unit.spotted
	steady(unit, Rules.NERVE_PER_TURN * (2.0 if hidden else 1.0))


## A broken bandit runs for the nearest edge of the map that is away from the
## squad, and is gone once it gets there.
func flee(foe: Unit) -> void:
	var reach: NavField.Reach = await battle.nav.flood_in_background(battle.get_tree(), foe.global_position, 120.0, battle.positions_except(foe))
	var wizards := battle.living(Unit.Team.WIZARDS)
	var goal := -1
	var best := INF
	var began := Time.get_ticks_usec()
	for id: int in reach.cost:
		if Time.get_ticks_usec() - began > FoeAi.SLICE_USEC:
			await battle.get_tree().process_frame
			began = Time.get_ticks_usec()
		var p := battle.nav.position_of(id)
		if not _at_edge(p):
			continue
		var nearest := 30.0
		for wizard in wizards:
			nearest = minf(nearest, wizard.global_position.distance_to(p))
		var score: float = reach.cost[id] - nearest
		if score < best:
			best = score
			goal = id
	if goal < 0:
		return
	var path := FoeAi.shorten(battle.nav.path_to(reach, battle.nav.position_of(goal)), foe.mp)
	if path.size() > 1:
		await battle._walk(foe, path)
	if foe.alive and _at_edge(foe.global_position):
		foe.leave()
		lost(foe.team)
		battle.hud.say("%s has fled" % foe.title)


## A broken wizard bolts for the safest place in reach, loses the turn, and
## then comes to their senses.
func panic(wizard: Unit) -> void:
	battle.rig.follow(wizard)
	battle.hud.say("%s panics" % wizard.title)
	var foes: Array[Unit] = []
	for foe in battle.living(Unit.Team.FOE):
		if foe.spotted:
			foes.append(foe)
	var reach := battle.nav.flood(wizard.global_position, wizard.mp, battle.positions_except(wizard))
	var ids := reach.cost.keys()
	var goal := -1
	var best := -INF
	for i in mini(50, ids.size()):
		var id: int = ids[battle.rng.randi() % ids.size()]
		var p := battle.nav.position_of(id)
		var score := 0.0
		for foe in foes:
			score += minf(20.0, p.distance_to(foe.global_position)) * 0.1 - battle.exposure(foe.eye(), p) * 3.0
		if score > best:
			best = score
			goal = id
	if goal >= 0:
		var path := battle.nav.path_to(reach, battle.nav.position_of(goal))
		if path.size() > 1:
			await battle._walk(wizard, path)
	if wizard.alive:
		wizard.mp = 0.0
		wizard.broken = false
		wizard.nerve = maxf(wizard.nerve, wizard.max_nerve * 0.4)
		wizard.refresh_label()


func _at_edge(p: Vector3) -> bool:
	return maxf(absf(p.x), absf(p.z)) > battle.map.half_size - 2.0


func _announce(unit: Unit, what: String) -> void:
	if unit.spotted:
		battle.fx.floating_text(unit.global_position + Vector3.UP * 2.2, what, Color("cfa8ff"))

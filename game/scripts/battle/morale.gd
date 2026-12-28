class_name Morale
extends RefCounted
## Nerve: what frightens people, what steadies them, and what they do when
## they break. Wounds, falling comrades and explosions all wear it down.

const RALLYING := ["Stand and fight!", "Turn round, you cowards!", "They bleed like anyone!", "Run and I'll find you!"]

var battle: Battle
## The wizard that the chief has told everyone to attack this turn.
var pointed_out: Unit


func _init(for_battle: Battle) -> void:
	battle = for_battle


## `as_animal` is for what reaches animals that fear nothing else, and `by_magic`
## for what troubles some people more than others.
func frighten(unit: Unit, amount: float, as_animal := false, by_magic := false) -> void:
	if battle.scripted or not unit.alive or (unit.fearless and not (as_animal and unit.animal)):
		return
	var was_shaken := unit.is_shaken()
	unit.nerve = maxf(0.0, unit.nerve - felt(unit, amount, by_magic))
	if not unit.broken and unit.nerve <= Rules.BREAKING_POINT:
		unit.broken = true
		_announce(unit, "Breaks!")
	elif unit.is_shaken() and not was_shaken:
		_announce(unit, "Shaken")
	unit.refresh_label()


## What is left of a fright once their own calm, or the chief's
## presence, has taken the edge off it.
func felt(unit: Unit, amount: float, by_magic := false) -> float:
	amount *= 1.0 - unit.calm
	if by_magic and unit.temper:
		amount *= Rules.TEMPERS[unit.temper]["magic"]
	if unit.team == Unit.Team.FOE and not unit.is_chief:
		for foe in battle.living(Unit.Team.FOE):
			if foe.is_chief and not foe.broken and not foe.leaving and foe.global_position.distance_to(unit.global_position) < Rules.CHIEF_REACH:
				return amount * Rules.CHIEF_COVER
	return amount


## The chief calms everyone near him, then shouts one thing: at a man who is
## running, at those who haven't noticed the fight, what his band is to do if
## that has changed, or about whom to attack.
func lead(chief: Unit) -> void:
	pointed_out = null
	var runner: Unit
	var unaware := false
	for foe in battle.living(Unit.Team.FOE):
		var gap := foe.global_position.distance_to(chief.global_position)
		if foe == chief or gap > Rules.CHIEF_SHOUT:
			continue
		if not foe.alert:
			unaware = unaware or gap < Rules.CHIEF_REACH
		elif gap < Rules.CHIEF_REACH:
			steady(foe, Rules.CHIEF_STEADIES)
		if foe.broken and (runner == null or gap < runner.global_position.distance_to(chief.global_position)):
			runner = foe
	var words := ""
	if runner:
		steady(runner, runner.max_nerve * Rules.SHAKEN - runner.nerve + 1.0)
		words = RALLYING[battle.rng.randi() % RALLYING.size()]
	elif unaware and not battle.watch.leads(chief).is_empty():
		battle.watch.noise(chief.global_position, Rules.CHIEF_REACH, battle.watch.leads(chief)[0])
		words = "To arms!"
	else:
		pointed_out = battle.warband.mark_of(chief)
		for wizard in battle.watch.targets() if pointed_out == null else []:
			if pointed_out == null or wizard.hp < pointed_out.hp:
				pointed_out = wizard
		if pointed_out:
			words = "Bring down the %s!" % _by_sight(pointed_out)
		var orders := battle.warband.orders(chief)
		if orders:
			words = orders
	if words:
		chief.mp = maxf(0.0, chief.mp - Rules.SHOUT_COST)
		await _shout(chief, words)


## How a stranger would point out a wizard. The enemy don't know their names,
## only their craft, what they look like and where they are.
func _by_sight(wizard: Unit) -> String:
	var craft: String = Rules.CLASSES[wizard.class_id]["title"].to_lower()
	var where := battle.map.whereabouts(wizard.global_position)
	var alike := battle.watch.targets().filter(func(other: Unit) -> bool: return other != wizard and other.class_id == wizard.class_id)
	if alike.is_empty():
		return ("%s %s" % [craft, where]).strip_edges()
	var seems: String = wizard.seems()
	if seems and alike.all(func(other: Unit) -> bool: return other.seems() not in ["", seems]):
		return "%s %s" % [seems, craft]
	if where and alike.all(func(other: Unit) -> bool: return battle.map.whereabouts(other.global_position) != where):
		return "%s %s" % [craft, where]
	if wizard.hp < wizard.max_hp and alike.all(func(other: Unit) -> bool: return other.hp == other.max_hp):
		return "wounded %s" % craft
	return craft


## Everyone hears it, even if they can't see him.
func _shout(chief: Unit, words: String) -> void:
	battle.hud.say("%s: \"%s\"" % [chief.title if chief.spotted else "A voice", words])
	if chief.spotted:
		battle.rig.follow(chief)
		battle.fx.floating_text(chief.eye() + Vector3.UP * 0.8, words, Color("ffd34d"))
	await battle.get_tree().create_timer(1.0).timeout


## Whether the chief has to fight for himself.
func must_fight(chief: Unit) -> bool:
	var men := battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return foe != chief and not foe.broken)
	return men.size() < Rules.CHIEF_FEWEST_MEN or battle.watch.targets().any(func(wizard: Unit) -> bool:
		return wizard.global_position.distance_to(chief.global_position) < Rules.CHIEF_CORNERED)


func _chief_lost(chief: Unit) -> void:
	battle.hud.say("%s %s" % [chief.title, "has fled" if chief.fled else "is down"])
	for foe in battle.living(Unit.Team.FOE):
		if foe.alert and foe.global_position.distance_to(chief.global_position) < Rules.CHIEF_SHOUT:
			frighten(foe, Rules.FRIGHT_CHIEF_LOST)


func steady(unit: Unit, amount: float) -> void:
	unit.nerve = minf(unit.max_nerve, unit.nerve + amount)
	if unit.broken and not unit.is_shaken():
		unit.broken = false
		_announce(unit, "Rallies")
	unit.refresh_label()


## Everyone who sees someone fall takes it to heart, one way or the other.
func fallen(unit: Unit) -> void:
	if battle.scripted or unit.team == Unit.Team.COMMONS:
		return
	for other in battle.units:
		if not other.alive or not battle.watch.sees(other, unit):
			continue
		if other.team == unit.team:
			frighten(other, Rules.FRIGHT_FALLEN)
		else:
			steady(other, Rules.HEART_FALLEN)
	if unit.team == Unit.Team.FOE:
		battle.watch.witness(unit)
	lost(unit.team)
	if unit.is_chief:
		_chief_lost(unit)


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
			frighten(unit, Rules.FRIGHT_BLAST, false, true)


## Recovers a little at the start of a turn, faster out of the enemy's sight.
func rest(unit: Unit) -> void:
	var hidden := unit not in battle.watch.exposed if unit.team == Unit.Team.WIZARDS else not unit.spotted
	steady(unit, Rules.NERVE_PER_TURN * (2.0 if hidden else 1.0))


## A broken bandit runs for the nearest edge of the map that is away from the
## squad, and is gone once it gets there.
func flee(foe: Unit) -> void:
	var reach: NavField.Reach = await battle.routes(foe, 120.0)
	var wizards := battle.living(Unit.Team.WIZARDS)
	var goal := -1
	var best := INF
	var pacer := Pacer.new(battle.get_tree())
	for id: int in reach.cost:
		if pacer.is_due():
			await pacer.rest()
		var p := battle.nav.position_of(id)
		if not battle.map.at_edge(p):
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
	var path := FoeAi.shorten(battle.nav, battle.nav.path_to(reach, battle.nav.position_of(goal)), foe.mp)
	if path.size() > 1:
		await battle.walking.along(foe, path)
	if foe.alive and battle.map.at_edge(foe.global_position):
		foe.leave()
		lost(foe.team)
		battle.hud.say("%s has fled" % foe.title)
		if foe.is_chief:
			_chief_lost(foe)


## Whether someone who would fall back has a wizard on top of them, and has to
## fight instead.
func is_cornered(foe: Unit) -> bool:
	return battle.map.enemy_nerve() > 1.0 and battle.watch.targets().any(func(wizard: Unit) -> bool:
		return wizard.global_position.distance_to(foe.global_position) < Rules.CHIEF_CORNERED)


## Those who hold a stronghold have nowhere safer to run to. When their nerve
## goes they make for a quiet corner of it, and pull themselves together there.
func fall_back(foe: Unit) -> void:
	const PLACES := 60
	var reach: NavField.Reach = await battle.routes(foe, 60.0)
	var wizards := battle.living(Unit.Team.WIZARDS)
	var hidden := func(p: Vector3) -> bool:
		return wizards.all(func(wizard: Unit) -> bool: return battle.aim.exposure(wizard.eye(), p) <= 0.0)
	if not (battle.map.is_post(foe.global_position) and hidden.call(foe.global_position) and battle.lingering.perils_at(foe.global_position).is_empty()):
		var within := reach.cost.keys().filter(func(id: int) -> bool: return battle.map.is_post(battle.nav.position_of(id)))
		var goal := -1
		var best := INF
		for i in mini(PLACES, within.size()):
			var id: int = within[battle.rng.randi() % within.size()]
			var p := battle.nav.position_of(id)
			var nearest := 25.0
			for wizard in wizards:
				nearest = minf(nearest, wizard.global_position.distance_to(p))
			var score: float = reach.cost[id] - nearest + (0.0 if hidden.call(p) else 30.0) + battle.lingering.dread_at(p)
			if score < best:
				best = score
				goal = id
		if goal >= 0:
			battle.hud.say("%s falls back" % foe.title)
			var path := FoeAi.shorten(battle.nav, battle.nav.path_to(reach, battle.nav.position_of(goal)), foe.mp)
			if path.size() > 1:
				await battle.walking.along(foe, path)
	if foe.alive and hidden.call(foe.global_position):
		steady(foe, foe.max_nerve * Rules.REGROUPING)


## A broken wizard bolts for the safest place in reach, loses the turn, and
## then comes to their senses.
func panic(wizard: Unit) -> void:
	battle.rig.follow(wizard)
	battle.fallen.let_go(wizard)
	battle.hud.say("%s panics" % wizard.title)
	var foes: Array[Unit] = []
	for foe in battle.living(Unit.Team.FOE):
		if foe.spotted:
			foes.append(foe)
	var reach: NavField.Reach = await battle.routes(wizard, wizard.mp)
	var ids := reach.cost.keys()
	var goal := -1
	var best := -INF
	for i in mini(50, ids.size()):
		var id: int = ids[battle.rng.randi() % ids.size()]
		var p := battle.nav.position_of(id)
		var score := 0.0
		for foe in foes:
			score += minf(20.0, p.distance_to(foe.global_position)) * 0.1 - battle.aim.exposure(foe.eye(), p) * 3.0
		if score > best:
			best = score
			goal = id
	if goal >= 0:
		var path := battle.nav.path_to(reach, battle.nav.position_of(goal))
		if path.size() > 1:
			await battle.walking.along(wizard, path)
	if wizard.alive:
		wizard.mp = 0.0
		wizard.broken = false
		wizard.nerve = maxf(wizard.nerve, wizard.max_nerve * 0.4)
		wizard.refresh_label()


func _announce(unit: Unit, what: String) -> void:
	if unit.spotted:
		battle.fx.floating_text(unit.global_position + Vector3.UP * 2.2, what, Color("cfa8ff"))

class_name Morale
extends RefCounted
## Nerve: what frightens people, what steadies them, and what they do when
## they break. Wounds, falling comrades and explosions all wear it down.

const RALLYING := ["Stand and fight!", "Turn round, you cowards!", "They bleed like anyone!", "Run and I'll find you!"]
## What the Foe's wizards shout instead. They know what wizards are, and wouldn't
## talk of them as an ordinary man does.
const RALLYING_DARKLY := ["Stand! The dark is with us!", "Turn round, you cowards!", "Their spells run dry, as mine do!", "Run, and the dark will find you!"]
## No wizard is any threat from further away than this to someone who runs, or to
## someone who only wants a quiet corner. Being in view of one there is as bad as this
## much further to go.
const FAR_ENOUGH := 30.0
const QUIET := 25.0
const IN_VIEW := 30.0

var battle: Battle
## The wizard that the chief has told everyone to attack this turn.
var pointed_out: Unit


func _init(for_battle: Battle) -> void:
	battle = for_battle


## `as_animal` is for what reaches animals that fear nothing else, and `by_magic`
## for what troubles some people more than others.
func frighten(unit: Unit, amount: float, as_animal := false, by_magic := false) -> void:
	if not battle.setup.fear or not unit.alive or (unit.nerve.fearless and not (as_animal and unit.animal)):
		return
	var was_shaken := unit.nerve.is_shaken()
	unit.nerve.left = maxf(0.0, unit.nerve.left - felt(unit, amount, by_magic))
	if not unit.nerve.broken and unit.nerve.left <= Nerve.BREAKING_POINT:
		unit.nerve.broken = true
		_announce(unit, "Breaks!")
	elif unit.nerve.is_shaken() and not was_shaken:
		_announce(unit, "Shaken")
	unit.refresh_label()


## What is left of a fright once their own calm, or the chief's
## presence, has taken the edge off it.
func felt(unit: Unit, amount: float, by_magic := false) -> float:
	amount *= 1.0 - unit.nerve.calm
	if by_magic and unit.temper:
		amount *= Bands.TEMPERS[unit.temper]["magic"]
	if unit.team == Unit.Team.FOE and not unit.is_chief:
		for foe in battle.living(Unit.Team.FOE):
			if foe.is_chief and not foe.nerve.broken and not foe.leaving and foe.global_position.distance_to(unit.global_position) < Nerve.CHIEF_REACH:
				return amount * Nerve.CHIEF_COVER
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
		if foe == chief or gap > Nerve.CHIEF_SHOUT:
			continue
		if not foe.alert:
			unaware = unaware or gap < Nerve.CHIEF_REACH
		elif gap < Nerve.CHIEF_REACH:
			steady(foe, Nerve.CHIEF_STEADIES)
		if foe.nerve.broken and (runner == null or gap < runner.global_position.distance_to(chief.global_position)):
			runner = foe
	var words := ""
	if runner:
		steady(runner, runner.nerve.most * Nerve.SHAKEN - runner.nerve.left + 1.0)
		words = rallying(chief)
	elif unaware and not battle.watch.leads(chief).is_empty():
		battle.watch.noise(chief.global_position, Nerve.CHIEF_REACH, battle.watch.leads(chief)[0])
		words = "To arms!"
	else:
		pointed_out = battle.warband.mark_of(chief)
		for wizard in battle.watch.targets() if pointed_out == null else []:
			if pointed_out == null or wizard.hp < pointed_out.hp:
				pointed_out = wizard
		if pointed_out:
			words = "Bring down the %s!" % by_sight(pointed_out)
		var orders := battle.warband.orders(chief)
		if orders:
			words = orders
	if words:
		chief.mp = maxf(0.0, chief.mp - Nerve.SHOUT_COST)
		await _shout(chief, words)


func rallying(chief: Unit) -> String:
	var cries := RALLYING_DARKLY if chief.temper == "dark" else RALLYING
	return cries[battle.rng.randi() % cries.size()]


## How a stranger would point out a wizard. The enemy don't know their names,
## only their craft, what they look like and where they are.
func by_sight(wizard: Unit) -> String:
	var craft: String = "spirit" if wizard.bound_to else Beings.CLASSES[wizard.class_id]["title"].to_lower()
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
	var men := battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return foe != chief and not foe.nerve.broken)
	return men.size() < Bands.CHIEF_FEWEST_MEN or battle.watch.targets().any(func(wizard: Unit) -> bool:
		return wizard.global_position.distance_to(chief.global_position) < Bands.CHIEF_CORNERED)


func _chief_lost(chief: Unit) -> void:
	battle.hud.say("%s %s" % [chief.title, "has fled" if chief.fled else "is down"])
	for foe in battle.living(Unit.Team.FOE):
		if foe.alert and foe.global_position.distance_to(chief.global_position) < Nerve.CHIEF_SHOUT:
			frighten(foe, Nerve.FRIGHT_CHIEF_LOST)


func steady(unit: Unit, amount: float) -> void:
	unit.nerve.left = minf(unit.nerve.most, unit.nerve.left + amount)
	if unit.nerve.broken and not unit.nerve.is_shaken():
		unit.nerve.broken = false
		_announce(unit, "Rallies")
	unit.refresh_label()


## Everyone who sees someone fall takes it to heart, one way or the other.
func fallen(unit: Unit) -> void:
	if not battle.setup.fear or unit.team == Unit.Team.COMMONS:
		return
	for other in battle.units:
		if not other.alive or not battle.watch.sees(other, unit):
			continue
		if other.team == unit.team:
			frighten(other, Nerve.FRIGHT_FALLEN)
		else:
			steady(other, Nerve.HEART_FALLEN)
	if unit.team == Unit.Team.FOE:
		battle.watch.witness(unit)
	lost(unit.team)
	if unit.is_chief:
		_chief_lost(unit)


## Called when someone dies or runs. Losing half the side shakes the rest.
func lost(team: Unit.Team) -> void:
	var side := battle.units.filter(func(u: Unit) -> bool: return u.team == team and not u.is_conjured())
	var left := battle.real(team)
	if side.size() - left.size() == ceili(side.size() / 2.0):
		for unit in left:
			if unit.alert:
				frighten(unit, Nerve.FRIGHT_HALF_LOST)
	# The last few bandits realise something is wrong and come looking, so
	# that the player doesn't have to search every room for them.
	var wizards := battle.living(Unit.Team.WIZARDS)
	if team == Unit.Team.FOE and left.size() <= side.size() * Nerve.LAST_FEW and not wizards.is_empty():
		for foe in left:
			if not foe.alert:
				battle.watch.alarm(foe, wizards[0].global_position)


func blast(at: Vector3, radius: float, by: Unit.Team) -> void:
	for unit in battle.units:
		if unit.team != by and unit.global_position.distance_to(at) < radius * 2.0:
			frighten(unit, Nerve.FRIGHT_BLAST, false, true)


## Recovers a little at the start of a turn, faster out of the enemy's sight.
func rest(unit: Unit) -> void:
	var hidden := unit not in battle.watch.exposed if unit.team == Unit.Team.WIZARDS else not unit.spotted
	steady(unit, Nerve.NERVE_PER_TURN * (2.0 if hidden else 1.0))


## A broken bandit runs for the nearest edge of the map that is away from the
## squad, and is gone once it gets there.
func flee(foe: Unit) -> void:
	var wizards := battle.living(Unit.Team.WIZARDS)
	var search := Search.new(battle, await battle.routes(foe, 120.0), foe.global_position)
	var edge := await search.where(func(node: int) -> bool: return battle.map.at_edge(search.place(node)))
	var goal := await search.best(edge, func(node: int) -> float: return search.gap(node, wizards, FAR_ENOUGH) - search.cost(node))
	if goal == Search.NOWHERE:
		return
	var path := FoeAi.shorten(battle.nav, search.way(goal), foe.mp)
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
		return wizard.global_position.distance_to(foe.global_position) < Bands.CHIEF_CORNERED)


## Those who hold a stronghold have nowhere safer to run to. When their nerve
## goes they make for a quiet corner of it, and pull themselves together there.
func fall_back(foe: Unit) -> void:
	const PLACES := 60
	var wizards := battle.living(Unit.Team.WIZARDS)
	var hidden := func(p: Vector3) -> bool:
		return wizards.all(func(wizard: Unit) -> bool: return battle.aim.exposure(wizard.eye(), p) <= 0.0)
	if not (battle.map.is_post(foe.global_position) and hidden.call(foe.global_position) and battle.lingering.is_safe(foe.global_position)):
		var search := Search.new(battle, await battle.routes(foe, 60.0), foe.global_position)
		var within := await search.where(func(node: int) -> bool: return battle.map.is_post(search.place(node)))
		var worth := func(node: int) -> float:
			var p := search.place(node)
			return search.gap(node, wizards, QUIET) - search.cost(node) - (0.0 if hidden.call(p) else IN_VIEW) - battle.lingering.dread_at(p)
		var goal := await search.best(search.some(PLACES, within), worth)
		if goal != Search.NOWHERE:
			battle.hud.say("%s falls back" % foe.title)
			var path := FoeAi.shorten(battle.nav, search.way(goal), foe.mp)
			if path.size() > 1:
				await battle.walking.along(foe, path)
	if foe.alive and hidden.call(foe.global_position):
		steady(foe, foe.nerve.most * Nerve.REGROUPING)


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
		wizard.nerve.broken = false
		wizard.nerve.left = maxf(wizard.nerve.left, wizard.nerve.most * 0.4)
		wizard.refresh_label()


func _announce(unit: Unit, what: String) -> void:
	if unit.spotted:
		battle.fx.floating_text(unit.global_position + Vector3.UP * 2.2, what, Color("cfa8ff"))

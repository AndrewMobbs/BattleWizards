class_name FoeTurn
extends RefCounted
## Plays the enemy's side. What each of them decides to do is up to FoeAi.

var battle: Battle


func _init(for_battle: Battle) -> void:
	battle = for_battle


## Everyone on the enemy's side takes their turn.
func play() -> void:
	battle.watch.forget_glimpses()
	for foe in battle.living(Unit.Team.FOE):
		RaisedSpirit.start_turn(battle, foe)
	battle.watch.beware_of_fog()
	battle.pack.confer()
	await battle.siege.guns.fire()
	if battle.over:
		return
	await battle.siege.confer()
	await battle.warband.confer()
	var order := battle.living(Unit.Team.FOE)
	var led := false
	# The chief gives his orders before anyone else moves.
	for foe in battle.living(Unit.Team.FOE):
		if foe.is_chief:
			order.erase(foe)
			order.push_front(foe)
			if foe.alert and not foe.nerve.broken and not foe.leaving and battle.setup.tactics and not led:
				led = true
				await battle.morale.lead(foe)
	for foe in order:
		if not battle.over and foe.alive:
			await _take_turn(foe)
	battle.sightlines.stop()


func _take_turn(foe: Unit) -> void:
	battle.lingering.suffer(foe)
	battle.lingering.peck(foe)
	battle.check_over()
	if battle.over or not foe.alive:
		return
	if not foe.alert:
		if not await _follow_light(foe):
			await _stand_guard(foe)
		return
	if battle.siege.given_up and foe.bound_to == null:
		await battle.morale.flee(foe)
		battle.check_over()
		return
	if foe.chosen and battle.setup.tactics:
		await _speak(foe)
		if has_had_enough(foe):
			await _withdraw(foe)
			battle.check_over()
			return
	if foe.nerve.broken:
		battle.morale.rest(foe)
		if foe.nerve.broken and not battle.morale.is_cornered(foe):
			if foe.spotted:
				battle.rig.follow(foe)
			if battle.map.enemy_nerve() > 1.0:
				await battle.morale.fall_back(foe)
			else:
				await battle.morale.flee(foe)
			battle.check_over()
			return
	for i in foe.turns:
		if not battle.over and foe.alive:
			await act(foe)


## One of the Foe's chosen says something on first seeing the squad.
func _speak(foe: Unit) -> void:
	if foe.has_spoken or not foe.spotted or battle.watch.targets().is_empty():
		return
	foe.has_spoken = true
	var words := foe.chosen.greeting(battle.real(Unit.Team.WIZARDS).map(func(wizard: Unit) -> String: return wizard.title))
	if words:
		await _say(foe, words)


func _say(foe: Unit, words: String) -> void:
	battle.hud.say("%s: \"%s\"" % [foe.title, words])
	battle.rig.follow(foe)
	battle.fx.floating_text(foe.eye() + Vector3.UP * 0.8, foe.title, Color("ffd34d"))
	await battle.get_tree().create_timer(2.6).timeout


## The chosen don't die for the Foe if they can help it: they leave when they
## are badly hurt or their people are gone, unless there is nowhere left to go.
func has_had_enough(foe: Unit) -> bool:
	if battle.setup.mission and battle.setup.mission.cornered:
		return false
	return foe.leaving or foe.hp < foe.max_hp * Chosen.LEAVES_AT or not battle.living(Unit.Team.FOE).any(func(other: Unit) -> bool: return other.chosen == null and other.bound_to == null)


func _withdraw(foe: Unit) -> void:
	if not foe.leaving:
		foe.leaving = true
		if foe.spotted:
			await _say(foe, foe.chosen.parting_words())
	await _cast(foe)
	if foe.alive:
		await battle.morale.flee(foe)


## Casts whatever spell is worth more than an attack, if there is one.
func _cast(foe: Unit) -> void:
	var spell := FoeAi.spell(battle, foe)
	if spell == null:
		return
	if foe.spotted:
		battle.rig.follow(foe)
	await battle.perform(spell)
	await battle.get_tree().create_timer(0.25).timeout


## Moves an enemy and lets it cast a spell and attack, once each.
func act(foe: Unit) -> void:
	if await _follow_light(foe):
		return
	if battle.siege.guns.serves(foe):
		var mark := FoeAi.shot(battle, foe)
		if mark:
			await battle.use_ability(foe, foe.usual_attack(), mark.global_position, mark)
		return
	if foe.max_energy > 0.0 and battle.setup.tactics:
		await _cast(foe)
		if battle.over or not foe.alive:
			return
	var plan: FoeAi.Plan = await FoeAi.plan(battle, foe)
	if plan.path.is_empty() and plan.target == null:
		await battle.siege.hack_if_beside(foe)
		return
	if foe.spotted:
		battle.rig.follow(foe)
	if not plan.path.is_empty():
		await battle.walking.along(foe, plan.path)
		battle.check_over()
	if battle.over or not foe.alive:
		return
	if plan.target == null and foe.is_chief:
		plan.target = FoeAi.shot(battle, foe)
		plan.ability = foe.usual_attack()
	if plan.target and plan.target.alive and foe.why_not(plan.ability) == "":
		await battle.use_ability(foe, plan.ability, plan.target.global_position, plan.target)
		await battle.get_tree().create_timer(0.25).timeout
		if not battle.over and foe.alive:
			await Tactics.step_back(battle, foe)
	elif plan.target == null and await battle.siege.hack_if_beside(foe):
		return
	elif plan.target == null and not foe.nerve.is_shaken():
		await shoot_at_large(foe)


## Has somebody go after a will-o'-the-wisp that they see, whether or not they know of the
## squad. They strike at whoever is in arm's reach first, and think of nobody else.
## Returns false if there is none, or no way to it, and they act as usual.
func _follow_light(foe: Unit) -> bool:
	var light := BogLight.drawing(battle, foe)
	foe.lured = light != null
	if light == null:
		return false
	var is_there := func(p: Vector3) -> bool: return p.distance_to(light.at) < BogLight.REACH
	var path := PackedVector3Array()
	if not is_there.call(foe.global_position):
		path = await FoeAi.go_to(battle, foe, is_there, foe.mp)
	if path.is_empty() and not is_there.call(foe.global_position):
		foe.lured = false
		return false
	light.beckon(foe)
	if foe.spotted:
		battle.rig.follow(foe)
	await _strike_in_reach(foe)
	if battle.over or not foe.alive:
		return true
	path = FoeAi.shorten(battle.nav, path, foe.mp)
	if not path.is_empty():
		await battle.walking.along(foe, path)
		battle.check_over()
	if not battle.over and foe.alive and is_there.call(foe.global_position):
		if foe.spotted:
			battle.hud.say("%s reaches the light, and there is nothing there" % foe.title)
		battle.lingering.remove(light)
		await battle.get_tree().create_timer(Wisp.GOES_OUT).timeout
	return true


func _strike_in_reach(foe: Unit) -> void:
	var near := battle.watch.targets().filter(func(wizard: Unit) -> bool: return wizard.global_position.distance_to(foe.global_position) <= FoeAi.ARMS_REACH)
	var blow := FoeAi.Plan.new()
	var most := 0.0
	for wizard: Unit in near if foe.alert else []:
		most = FoeAi.weigh(battle, foe, wizard, foe.global_position.distance_to(wizard.global_position), battle.aim.exposure_of(foe.eye(), wizard), FoeAi.ready(foe, 0.0), most, blow)
	if blow.target:
		await battle.use_ability(foe, blow.ability, blow.target.global_position, blow.target)
		await battle.get_tree().create_timer(0.25).timeout


## Someone with no better plan shoots into any fog that wizards may be in. But
## anyone in plain view is a better mark than that, however poor the shot. They
## may only have come into view as the shooter moved.
func shoot_at_large(foe: Unit) -> void:
	var spot := FoeAi.blind_aim(battle, foe)
	if spot == Vector3.INF:
		return
	var seen := FoeAi.shot(battle, foe, 0.0)
	if seen:
		await battle.use_ability(foe, foe.usual_attack(), seen.global_position, seen)
		await battle.get_tree().create_timer(0.25).timeout
	else:
		await shoot_blind(foe, foe.usual_attack(), spot)


## Looses a shot into fog, at nobody in particular. A cry gives away whoever it
## hits.
func shoot_blind(foe: Unit, id: String, mark: Vector3) -> void:
	foe.pay(id)
	foe.face(mark)
	foe.spotted = true
	await battle.rig.frame(foe.global_position, mark + Vector3.DOWN * 1.1)
	await foe.perform(id)
	var struck: Unit = null
	for wizard in battle.living(Unit.Team.WIZARDS):
		if wizard.sent_by == null and battle.aim.passes(foe.eye(), mark, wizard, Bands.BLIND_WIDTH) and battle.rng.randf() < battle.aim.exposure_of(foe.eye(), wizard, true) \
				and (struck == null or foe.global_position.distance_to(wizard.global_position) < foe.global_position.distance_to(struck.global_position)):
			struck = wizard
	var data := foe.ability(id)
	var end := battle.aim.mark(foe.eye(), struck) if struck else mark
	var shot := Cast.new(battle, foe, id)
	await (shot.spell as StrikeSpell).loose(shot, end, struck != null)
	if struck:
		data = Abilities.faded(data, foe.global_position.distance_to(struck.global_position))
		var damage := struck.harm_from(data)
		battle.hud.say("%s shoots into the fog, and hits %s for %d" % [foe.title, struck.title, damage])
		battle.harm.show_wound(struck, end)
		battle.harm.hurt(struck, damage)
		if struck.alive:
			battle.watch.known[struck] = struck.global_position
	else:
		battle.hud.say("%s shoots blindly into the fog" % foe.title)
	await battle.get_tree().create_timer(0.5).timeout
	battle.rig.unframe()
	battle.watch.look()
	battle.check_over()


## An unaware bandit looks about, or wanders a few steps if it isn't upstairs.
func _stand_guard(foe: Unit) -> void:
	var ahead := foe.facing().rotated(Vector3.UP, battle.rng.randf_range(-1.6, 1.6))
	if foe.watching != Vector3.INF:
		ahead = (foe.watching - foe.global_position).rotated(Vector3.UP, battle.rng.randf_range(-0.5, 0.5))
	var path := PackedVector3Array()
	if battle.units.find(foe) % 2 == 0 and foe.watching == Vector3.INF and battle.map.level_at(foe.global_position) <= 0:
		var reach: NavField.Reach = await battle.routes(foe, 5.0)
		for node in Search.new(battle, reach, foe.global_position).some(1):
			path = battle.nav.path_to(reach, battle.nav.position_of(node))
	if path.size() > 1:
		await battle.walking.along(foe, path)
	elif foe.alive:
		foe.face(foe.global_position + ahead)
		battle.watch.notice(foe)

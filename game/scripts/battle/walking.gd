class_name Walking
extends RefCounted
## Moves people along paths, and lets those who see it react.

## Metres walked between looks around.
const STRIDE := 0.6

var battle: Battle


func _init(for_battle: Battle) -> void:
	battle = for_battle


## Walks a path, paying as it goes. Enemies who see it may react, and a wizard
## stops when an enemy comes into view who hasn't been seen this turn.
func along(unit: Unit, path: PackedVector3Array, sprinting := false) -> void:
	var reacted := {}
	var suffered := battle.lingering.perils_at(unit.global_position)
	unit.set_moving(true)
	# Added up exactly and paid in tenths, so that many short steps cost the
	# same as the whole walk was said to.
	var walked := Vector2.ZERO
	var paid := Vector2.ZERO
	var least := unit.reserve()
	for point in _strides(path):
		await break_away(unit, point, reacted)
		if not unit.alive:
			return
		if unit.team == Unit.Team.WIZARDS and hidden_at(point):
			# There is somebody there after all.
			break
		walked += Rules.move_cost(battle.nav.effort(unit.global_position, point) * battle.pace(unit), sprinting)
		var due := Vector2(Rules.tenths(walked.x), Rules.tenths(walked.y))
		unit.mp = maxf(least.x, unit.mp - (due.x - paid.x))
		unit.energy = maxf(least.y, unit.energy - (due.y - paid.y))
		paid = due
		if unit.spotted:
			if unit.dragging:
				battle.fallen.haul(unit, point)
			await unit.step_to(point, battle.pace(unit), battle.nav.is_mired(point))
		else:
			unit.face(point)
			unit.global_position = point
			await battle.get_tree().process_frame
		if unit.spotted:
			# Animals that ran from someone hidden would give them away.
			battle.map.disturb(unit.global_position)
		RaisedSpirit.look_up(battle, unit)
		battle.lingering.suffer(unit, suffered)
		if not unit.alive:
			return
		if not battle.setup.reactions:
			continue
		var fresh := battle.watch.notice(unit)
		if unit.team == Unit.Team.FOE and not fresh.is_empty():
			battle.rig.follow(unit)
		await draw_fire(unit, reacted)
		if not unit.alive:
			return
		if unit.team == Unit.Team.WIZARDS and not fresh.is_empty():
			# They stand and look, rather than run on the spot.
			unit.set_moving(false)
			await point_out(unit, fresh)
			break
	unit.set_moving(false)


## Whoever has somebody within arm's reach strikes at them if they go from there
## to a point out of it. `reacted` has those who have done something already.
func break_away(unit: Unit, point: Vector3, reacted: Dictionary) -> void:
	for enemy in battle.enemies_of(unit):
		if enemy not in reacted and battle.setup.reactions and not unit.has_boon("light_feet") and battle.watch.holds(enemy, unit, unit.global_position) and not battle.watch.holds(enemy, unit, point):
			reacted[enemy] = true
			await _react(enemy, unit, enemy.melee(), true)
			if not unit.alive:
				return


## Every enemy who can attack somebody passing by does, once.
func draw_fire(unit: Unit, reacted: Dictionary) -> void:
	for enemy in battle.enemies_of(unit):
		if enemy in reacted:
			continue
		var id := battle.watch.reaction(enemy, unit)
		if id:
			reacted[enemy] = true
			await _react(enemy, unit, id)
			if not unit.alive:
				return


## Says who has just come into view, if anyone has, and shows the first of them.
func point_out(unit: Unit, fresh: Array[Unit]) -> void:
	if fresh.is_empty():
		return
	battle.hud.say("%s spotted" % fresh[0].title if fresh.size() == 1 else "%d enemies spotted" % fresh.size())
	await glance(unit, fresh[0])


## An attack in the other side's turn. Striking someone who breaks away is free.
func _react(watcher: Unit, mover: Unit, id: String, free := false) -> void:
	mover.set_moving(false)
	if not free:
		watcher.pay(id)
	if watcher.team == Unit.Team.FOE:
		battle.watch.give_away(watcher)
	watcher.face(mover.global_position)
	await battle.show_attack(watcher, mover)
	battle.fx.floating_text(watcher.eye(), "Parting blow" if free else "Reaction", Color("ffd34d"))
	await watcher.perform(id)
	await battle.strike(watcher, id, mover, 1.0 if watcher.has_boon("steady_hand") else Rules.REACTION_AIM)
	await battle.attack_shown()
	if mover.alive:
		mover.set_moving(true)


## Shows someone who has just been spotted, if they are off the screen.
func glance(unit: Unit, foe: Unit) -> void:
	if battle.rig.shows(foe.global_position):
		return
	await battle.rig.frame(unit.global_position, foe.global_position)
	await battle.get_tree().create_timer(0.7).timeout
	battle.rig.unframe()


## An enemy or a villager that the player doesn't know of, in the way of someone stepping here.
func hidden_at(point: Vector3) -> Unit:
	for foe in battle.living(Unit.Team.FOE) + battle.living(Unit.Team.COMMONS):
		var gap := foe.global_position - point
		if not foe.is_known() and absf(gap.y) < 1.2 and Vector2(gap.x, gap.z).length() < NavField.UNIT_SPACING + foe.girth - Unit.RADIUS:
			return foe
	return null


## The path in short steps, so that it can be interrupted.
func _strides(path: PackedVector3Array) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i in range(1, path.size()):
		var parts := maxi(1, ceili(path[i].distance_to(path[i - 1]) / STRIDE))
		for part in parts:
			points.append(path[i - 1].lerp(path[i], float(part + 1) / parts))
	return points

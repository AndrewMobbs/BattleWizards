class_name Harm
extends RefCounted
## What happens to people who are struck, thrown or dropped, and to walls that
## are broken.

## Longest time to spend on rubble in each frame.
const CRUMBLE_USEC := 6000
## The furthest that a flood carries anyone, in metres, and the least ground that it
## leaves them on, in nodes of the walkable area.
const ASHORE := 9.0
const ROOM_ASHORE := 60

var battle: Battle
## Whose doing it is when nobody in particular strikes the blow, such as when a
## roof comes down. It is the side that last did anything.
var culprit := Unit.Team.WIZARDS
## Whether that was magic, and not a blow.
var by_magic := false


func _init(for_battle: Battle) -> void:
	battle = for_battle


## Remembers who is doing what, for whatever comes of it.
func blame(cast: Cast) -> void:
	culprit = cast.unit.team
	by_magic = not cast.data.get("melee", false) and not cast.data.get("thrown", false)


## Takes health from someone, with everything that follows from it. `by` is the
## side to blame, if it isn't the one that is acting.
func hurt(target: Unit, damage: int, by := culprit) -> void:
	if damage <= 0 or not target.alive or target.sent_by:
		return
	battle.fx.floating_text(target.eye(), "-%d" % damage, Color("ff8d70"))
	target.change_hp(-damage)
	if target.bound_to and not target.alive:
		# It came from nowhere, and nobody mourns it.
		battle.hud.say("%s is gone" % target.title)
		return
	if not target.alive:
		target.died_in = battle.turn
	if not target.alive and target.team == Unit.Team.WIZARDS:
		battle.fallen.go_down(target)
	if target.alive:
		battle.morale.frighten(target, damage * Nerve.FRIGHT_PER_DAMAGE, false, by_magic)
		if target.team == Unit.Team.FOE:
			battle.watch.cry_out(target)
	else:
		battle.morale.fallen(target)
		if target.team == Unit.Team.COMMONS:
			battle.commons.mourn(target, by)


## The same when somebody did it, who gets the credit if that beat an enemy.
func strike(by: Unit, target: Unit, damage: int) -> void:
	hurt(target, damage, by.team)
	# Whatever a spirit does is put down to whoever raised it.
	var doer := by.master()
	if target.chosen and target.team != by.team:
		target.hurt_by = doer.title
	if target.alive or target.bound_to or target.team in [by.team, Unit.Team.COMMONS]:
		return
	doer.kills += 1
	doer.deeds += Growth.DEED_KILL
	if by.wizard:
		by.energy = minf(by.max_energy, by.energy + by.wizard.boon("reaping"))


## Shows that somebody has been wounded: blood, or some of the smoke that a spirit is.
func show_wound(target: Unit, at: Vector3) -> void:
	if target.bound_to:
		battle.fx.bolts.dark_cloud(at, Beings.SPIRITS[target.class_id]["colour"])
	else:
		battle.fx.bolts.blood(at)


## Slides a unit away in a straight line. It can go over an edge. If something
## stops it, it takes `dash` damage for every metre it had left to go.
func push(target: Unit, from: Vector3, distance: float, dash := 0.0) -> void:
	if target.sent_by:
		return
	var direction := target.global_position - from
	direction.y = 0.0
	direction = direction.normalized()
	var blocked := battle.nav.blocked_by(battle.positions_except(target))
	var end := target.global_position
	var stopped := 0.0
	for i in ceili(distance / 0.25):
		var next := end + direction * 0.25
		var landing := battle.nav.ground_below(next, 0.6)
		var id := battle.nav.node_at(landing)
		var into_water := end.y - landing.y > 0.5 and battle.map.is_deep(landing) or battle.lingering.is_drowned(landing)
		if landing.y - end.y > 0.35 or (id < 0 and not into_water) or blocked.has(id):
			stopped = distance - i * 0.25
			break
		end = Vector3(next.x, maxf(landing.y, end.y - 0.2) if end.y - landing.y < 0.5 else end.y, next.z)
		if end.y - landing.y > 0.5 or into_water:
			break
	var tween := battle.create_tween()
	tween.tween_property(target, "global_position", end, 0.25).set_ease(Tween.EASE_OUT)
	await tween.finished
	if stopped * dash >= 1.0 and target.bound_to == null:
		# Thrown against a wall, a rock or somebody else.
		battle.fx.floating_text(target.eye() + Vector3.UP * 0.4, "Dashed against it", Color("ffd34d"))
		hurt(target, roundi(stopped * dash))
	await settle()
	battle.lingering.suffer(target)
	if target.alive and battle.nav.is_mired(target.global_position) and not target.is_at_home_in_water():
		target.stuck = true
		battle.fx.floating_text(target.eye(), "Stuck in the mire", Color("b9c27a"))


## Clears away pieces that have been destroyed.
func bring_down(destroyed: Array[Piece], at: Vector3, radius: float) -> void:
	if destroyed.is_empty():
		return
	battle.fires.forget(destroyed)
	var gone: Array[RID] = []
	var extent := radius
	for piece in destroyed:
		gone.append(piece.get_rid())
		extent = maxf(extent, Vector2(piece.global_position.x - at.x, piece.global_position.z - at.z).length() + piece.reach)
	var crushed := beneath(destroyed)
	battle.commons.wreck(destroyed)
	battle.siege.guns.blow_up(destroyed)
	# From the top down, and no more in each frame than there is time for, as a house
	# breaks into a thousand bits.
	destroyed.sort_custom(func(a: Piece, b: Piece) -> bool: return a.global_position.y > b.global_position.y)
	var pacer := Pacer.new(battle.get_tree(), CRUMBLE_USEC)
	for piece in destroyed:
		if pacer.is_due():
			await pacer.rest()
		battle.fx.rubble.debris(piece, gone)
		piece.queue_free()
	for unit in crushed:
		hurt(unit, crushed[unit])
	await ground_changed(at, minf(extent, radius + 12.0) + 3.0)


## Everyone that these pieces would fall on, and the harm it would do them. A
## floor that still stands keeps off whatever is above it.
func beneath(falling: Array[Piece]) -> Dictionary[Unit, int]:
	var caught: Dictionary[Unit, int] = {}
	var rids: Array[RID] = []
	for piece in falling:
		rids.append(piece.get_rid())
	for unit in battle.units:
		# Spirits don't mind what falls on them.
		if not unit.alive or unit.bound_to:
			continue
		var head := unit.global_position + Vector3.UP * Unit.HEIGHT * unit.stature
		for piece in falling:
			if piece.building == null:
				continue
			var above := _where_over(piece, head)
			if above == Vector3.INF:
				continue
			var ray := PhysicsRayQueryParameters3D.create(head, above, 1, rids)
			if battle.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				caught[unit] = mini(caught.get(unit, 0) + Rules.RUBBLE, Rules.MOST_RUBBLE)
	return caught


## Where a piece is straight above somebody's head, or INF if it isn't. Roofs
## slope, so it looks all the way up.
func _where_over(piece: Piece, head: Vector3) -> Vector3:
	var aside := Vector2(piece.global_position.x - head.x, piece.global_position.z - head.z).length()
	var top := piece.global_position.y + piece.reach
	if aside > piece.reach or top < head.y:
		return Vector3.INF
	var y := maxf(head.y, piece.global_position.y - piece.reach)
	while y <= top:
		var p := Vector3(head.x, y, head.z)
		if piece.gap_to(p) < 0.25:
			return p
		y += 0.4
	return Vector3.INF


## Rebuilds walkable ground near a change and lets units find their footing.
func ground_changed(at: Vector3, extent: float) -> void:
	await battle.physics_settled()
	var cells := battle.nav.square(at, extent)
	var found := await battle.nav.scan_slowly(battle.get_tree(), cells)
	await battle.walks.finished()
	await battle.nav.ways_found(battle.get_tree())
	battle.nav.use_scan(cells, found)
	await battle.fires.feel_ground()
	battle.lingering.find_hot_ground()
	battle.lingering.find_slow_ground()
	await settle()


func settle() -> void:
	var tween: Tween
	var falls := {}
	for unit in battle.units:
		if unit.fled:
			continue
		# Look from well above, in case the ground has risen past the unit.
		var here := unit.global_position
		var ground := battle.nav.ground_below(here, 0.6)
		if battle.map.level_at(here) == Piece.OUTSIDE:
			ground = battle.nav.ground_below(here, 2.5)
		if absf(ground.y - here.y) > 0.02:
			if tween == null:
				tween = battle.create_tween().set_parallel()
			tween.tween_property(unit, "global_position", ground, 0.35).set_ease(Tween.EASE_IN)
			falls[unit] = here.y - ground.y
	if tween:
		await tween.finished
	for unit in battle.units:
		unit.lie()
	if tween:
		for unit: Unit in falls:
			var wet := battle.map.is_deep(unit.global_position)
			# Water breaks a fall, though not kindly.
			if unit.bound_to == null:
				hurt(unit, Rules.fall_damage(falls[unit]) / (2 if wet else 1))
			if wet and (unit.alive or unit.team == Unit.Team.WIZARDS):
				await _climb_out(unit)
	for unit in battle.units:
		if not unit.fled and (unit.alive or unit.team == Unit.Team.WIZARDS) and battle.lingering.is_drowned(unit.global_position):
			await _climb_out(unit)


## Nobody stays in deep water. They come out on the nearest bank that can be
## walked to from where the squad began, and spend their next turn getting dry,
## unless they are at home in it.
func _climb_out(unit: Unit) -> void:
	var here := unit.global_position
	var best := _nearest_shore(unit) if battle.lingering.is_drowned(here) else Vector3.INF
	if best == Vector3.INF:
		var land := battle.nav.flood(battle.map.squad_start()[0], 500.0, battle.positions_except(unit))
		for id: int in land.cost:
			var p := battle.nav.position_of(id)
			# A steep climb counts for more than a swim.
			if not land.blocked.has(id) and _swim(here, p) < _swim(here, best):
				best = p
	if best == Vector3.INF:
		return
	battle.fx.burst(Vector3(here.x, maxf(battle.map.deepest, here.y) + 0.4, here.z), Color("9fc4cf"), 30, 3.5, 0.2, 0.8)
	var tween := battle.create_tween()
	tween.tween_property(unit, "global_position", battle.nav.ground_below(best), 0.8).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	unit.stuck = not unit.is_at_home_in_water()
	if unit.alive:
		battle.fx.floating_text(unit.eye(), "Climbs out, soaked", Color("9fc4cf"))
		battle.hud.say("%s climbs out of the water" % unit.title)


## Where a flood would leave somebody. It may cut the map in two, so either bank will
## do as long as there is room to walk about on it.
func _nearest_shore(unit: Unit) -> Vector3:
	var here := unit.global_position
	var others := battle.positions_except(unit)
	var blocked := battle.nav.blocked_by(others)
	var size := Vector3(ASHORE, 3.0, ASHORE)
	var near := Array(battle.nav.nodes_within(here - size, here + size)).filter(func(id: int) -> bool: return not blocked.has(id))
	var gaps := {}
	for id: int in near:
		gaps[id] = _swim(here, battle.nav.position_of(id))
	near.sort_custom(func(a: int, b: int) -> bool: return gaps[a] < gaps[b])
	var too_small := {}
	for id: int in near:
		if id in too_small:
			continue
		var land := battle.nav.flood(battle.nav.position_of(id), ASHORE, others)
		if land.cost.size() >= ROOM_ASHORE:
			return battle.nav.position_of(id)
		too_small.merge(land.cost)
	return Vector3.INF


static func _swim(from: Vector3, to: Vector3) -> float:
	return Vector2(to.x - from.x, to.z - from.z).length() + absf(to.y - from.y) * 0.5

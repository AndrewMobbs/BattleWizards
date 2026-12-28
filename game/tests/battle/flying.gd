extends BattleTest
## The Augur's gift of flight: who can have it, where it goes and what it costs.


## Puts an augur and a warlock side by side, with nobody else about.
func pair() -> Array[Unit]:
	lone_foe().alive = false
	var augur := wizard("augur")
	var warlock := wizard("warlock")
	for other in battle.living(Unit.Team.WIZARDS):
		if other != augur and other != warlock:
			other.alive = false
			other.collision_layer = 0
	return [augur, warlock]


## Gives someone a flight and chooses them.
func lift(who: Unit) -> void:
	who.mp = who.max_mp
	who.flying = 2
	battle.select(who)


func cast_on(augur: Unit, who: Unit) -> Cast:
	return Cast.new(battle, augur, "fly", who.global_position, who)


func test_who_can_be_given_it() -> void:
	var foe := lone_foe()
	var at := await huddle(6)
	var augur := wizard("augur")
	var warlock := wizard("warlock")
	await place(foe, at + Vector3(0, 0, 9))
	await place(augur, at)
	await place(warlock, at + Vector3(3, 0, 0))
	check(cast_on(augur, augur).problem() == "", "an augur can give it to themselves")
	check(cast_on(augur, warlock).problem() == Spell.OUT_OF_RANGE, "but not to someone three metres away")
	await place(warlock, at + Vector3(1.5, 0, 0))
	check(cast_on(augur, warlock).problem() == "", "someone beside them can have it")
	await place(foe, at + Vector3(-1.5, 0, 0))
	check(cast_on(augur, foe).problem() != "", "and no enemy")
	check("can fly" in cast_on(augur, warlock).spell.preview(cast_on(augur, warlock)), "the player is told what it does")
	check(await battle.use_ability(augur, "fly", warlock.global_position, warlock), "it is cast")
	check(warlock.flying > 0 and augur.flying == 0, "on the one it was meant for")
	check(Rules.ABILITIES["fly"]["cooldown"] == 5 and augur.cooldowns["fly"] == 5, "and takes five turns to come back")
	augur.cooldowns.clear()
	augur.start_turn()
	check(cast_on(augur, warlock).problem() == "Can already fly", "nobody needs it twice")


func test_one_flight() -> void:
	var at := await huddle(6)
	var who := wizard("warlock")
	lift(who)
	var energy := who.energy
	var goal := Vector3.INF
	for id: int in battle.walks.landing.cost:
		var p := battle.nav.position_of(id)
		if goal == Vector3.INF or absf(p.distance_to(at) - 18.0) < absf(goal.distance_to(at) - 18.0):
			goal = p
	var metres := who.global_position.distance_to(goal)
	check(metres > who.max_mp + 2.0, "further than anyone could walk, %.1f m" % metres)
	check("Fly" in battle.previews.at(goal, null), "the player is told that they would fly")
	check(await battle.order_move(goal), "the flight is allowed")
	check(who.global_position.distance_to(goal) < 0.1, "it ends where it should")
	check(absf(who.max_mp - who.mp - metres * Rules.SPRINT_MOVE_FACTOR) < 0.11, "it takes half as much movement as walking")
	check(who.energy == energy, "and no energy")
	check(who.flying == 0 and not who.aloft and battle.walks.landing == null, "after that they are on foot again")


func test_it_runs_out() -> void:
	await huddle(6)
	var who := wizard("warlock")
	lift(who)
	who.start_turn()
	check(Flying.is_ready(who), "it is still there in the next turn")
	who.start_turn()
	check(not Flying.is_ready(who), "and gone in the one after")


func test_reserved_movement_is_kept() -> void:
	await huddle(6)
	var who := wizard("warlock")
	lift(who)
	var far: float = battle.walks.landing.limit
	battle.toggle_reserve("unsettle")
	check(is_equal_approx(battle.walks.landing.limit, far - who.ability("unsettle")["mp"] / Rules.SPRINT_MOVE_FACTOR), "a flight leaves what is reserved")


func test_out_of_a_house() -> void:
	var who := pair()[1]
	await place(who, in_house(6, 3, 5))
	check(battle.map.level_at(who.global_position) == 1, "they are upstairs")
	lift(who)
	var landing := battle.walks.landing
	check(NavField.length_of(landing.way_out) > 4.0, "the way out by the door counts")
	check(not landing.cost.is_empty() and landing.cost.keys().all(battle.nav.is_under_the_sky), "they can only land in the open")
	var indoors := in_house(6, 3, 3)
	check(not battle.walks.is_flight(indoors) and not battle.walks.route(indoors).is_empty(), "but can still walk about indoors")
	check(await battle.order_move(indoors) and who.flying > 0, "without using up the flight")
	var goal := battle.nav.position_of(battle.walks.landing.cost.keys().reduce(func(a: int, b: int) -> int: return a if battle.walks.landing.cost[a] > battle.walks.landing.cost[b] else b))
	check(await battle.order_move(goal) and who.global_position.distance_to(goal) < 0.1, "then out and away")


func test_nobody_is_left_on_a_roof() -> void:
	var who := pair()[1]
	await place(who, in_house(5, 0.1, 14))
	lift(who)
	var landing := battle.walks.landing
	var on_foot := battle.nav.flood(who.global_position, 300.0, [] as Array[Vector3])
	check(landing.cost.size() > 500, "there are many places to land")
	check(landing.cost.keys().all(func(id: int) -> bool: return on_foot.cost.has(id)), "and they could walk on from every one")
	var ridge := battle.nav.under_the_sky(battle.map.house * Vector3(5, 0, 4), 3.0)
	check(Array(ridge).all(func(id: int) -> bool: return not landing.cost.has(id) or battle.nav.position_of(id).y < who.global_position.y + 2.0), "so not the top of the house")


func test_into_a_castle() -> void:
	await go_to(Hundred.create("Castle", Hundred.Kind.CASTLE))
	var who := pair()[1]
	await place(who, Vector3(0, 0.5, 25))
	lift(who)
	var yard := battle.nav.ground_below(Vector3(0, 0.5, 4))
	var wall := battle.nav.ground_below(Vector3(8, 6.5, 9.6))
	check(battle.walks.is_flight(yard), "over the wall into the yard")
	check(wall.y > 5.0 and battle.walks.is_flight(wall), "or on to the wall")
	check(not battle.walks.landing.cost.keys().any(func(id: int) -> bool: return battle.map.is_deep(battle.nav.position_of(id))), "but not into the moat")
	var way := battle.walks.route(yard)
	var clear := true
	var whole := NavField.length_of(way)
	for i in range(1, 60):
		var feet := Flight.along(way, whole * i / 60.0)
		clear = clear and battle.aim.exposure(feet + Vector3.UP * 1.0, feet) > 0.99
		clear = clear and feet.y > battle.nav.ground_below(Vector3(feet.x, 19.0, feet.z), 0.9).y - 0.05
	check(clear, "the way goes over the wall and not through it")
	check(await battle.order_move(yard) and who.global_position.distance_to(yard) < 0.1, "and they get there")


func test_shot_down() -> void:
	var at := await huddle(6)
	var foe := battle.living(Unit.Team.FOE)[0]
	var who := wizard("warlock")
	alone(who)
	wizard("augur").alive = true
	await place(who, at)
	await place(foe, at + Vector3(1.2, 0, 0))
	foe.start_turn()
	foe.alert = true
	battle.watch.look()
	who.hp = 1
	battle.rng.seed = 1
	lift(who)
	var goal := battle.nav.ground_below(at + Vector3(-9, 0, 0))
	var tries := 0
	while who.alive and tries < 8:
		tries += 1
		await place(who, at)
		lift(who)
		await battle.order_move(goal)
	check(not who.alive and who.dying > 0, "an enemy in reach strikes at someone who flies off")
	check(absf(who.global_position.y - battle.nav.ground_below(who.global_position).y) < 0.05 and not who.aloft, "and they come to rest on the ground")


func test_somebody_is_there_already() -> void:
	var at := await huddle(6)
	var foe := battle.living(Unit.Team.FOE)[0]
	var who := wizard("warlock")
	var goal := battle.nav.ground_below(at + Vector3(-7, 0, 0))
	await place(foe, goal)
	foe.mp = 0.0
	foe.spotted = false
	lift(who)
	check(battle.walks.is_flight(goal), "nothing gives away an enemy that nobody has seen")
	await battle.order_move(goal)
	var gap := flat_gap(who.global_position, goal)
	check(gap >= NavField.UNIT_SPACING - 0.01 and gap < 2.0, "so they land beside him, %.1f m away" % gap)


func test_through_a_storm() -> void:
	var at := await huddle(6)
	var who := wizard("warlock")
	alone(who)
	battle.living(Unit.Team.FOE)[0].mp = 0.0
	await place(who, at)
	battle.lingering.raise_storm(at + Vector3(-6, 0, 0), Rules.ABILITIES["raise_storm"])
	lift(who)
	var landing := battle.walks.landing
	check(not landing.cost.keys().any(func(id: int) -> bool: return battle.lingering.hot.has(id)), "nobody can land in a storm")
	var beyond := battle.nav.position_of(landing.cost.keys().reduce(func(a: int, b: int) -> int: return a if battle.nav.position_of(a).distance_to(at + Vector3(-13, 0, 0)) < battle.nav.position_of(b).distance_to(at + Vector3(-13, 0, 0)) else b))
	check("DANGER" in battle.previews.at(beyond, null), "the player is warned about flying through it")
	await battle.order_move(beyond)
	check(who.hp == who.max_hp - Rules.ABILITIES["raise_storm"]["damage"], "it strikes them once on the way")
	check(who.global_position.distance_to(beyond) < 0.1, "but they get to the other side")

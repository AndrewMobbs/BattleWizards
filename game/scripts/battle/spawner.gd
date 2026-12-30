class_name Spawner
extends RefCounted
## Puts people and creatures on the map at the start of a battle.

var battle: Battle


func _init(for_battle: Battle) -> void:
	battle = for_battle


## Puts the squad on the map, and whoever they are to fight.
func everyone() -> void:
	var places := battle.map.squad_start()
	if battle.setup.mission:
		_spawn_for_mission(places)
		return
	for i in Beings.SQUAD.size():
		spawn(Beings.SQUAD[i]["class"], Unit.Team.WIZARDS, places[i], false, Beings.SQUAD[i]["look"], null if battle.setup.is_rehearsal() else Wizard.looking(Beings.SQUAD[i]["class"], Beings.SQUAD[i]["look"]))
	if battle.setup.hundred and battle.setup.hundred.lair:
		_spawn_creatures(places, battle.setup.hundred.lair, Beings.USUAL_ENEMIES)
		return
	if battle.setup.hundred and battle.setup.hundred.holder == Faction.FOE:
		_spawn_followers(places, Beings.PALACE_ENEMIES, [Chosen.every()[battle.rng.randi() % Chosen.FIVE.size()]], 1.0)
		return
	for foe in _enemies(places, Beings.USUAL_ENEMIES):
		var unit := spawn(foe["class"], Unit.Team.FOE, foe["at"], foe.get("exact", false))
		_keep_watch(unit, foe)
		if battle.setup.hundred and battle.setup.hundred.homeland():
			unit.title = Beings.followers(Faction.NOBODY, battle.setup.hundred.homeland(), _at_their_castle())[foe["class"]]
			unit.refresh_label()


func _spawn_for_mission(places: Array[Vector3]) -> void:
	var party := battle.setup.mission.party
	for i in mini(party.size(), places.size()):
		spawn(party[i].class_id, Unit.Team.WIZARDS, places[i], false, party[i].look, party[i])
	if battle.setup.mission.creature:
		_spawn_creatures(places, battle.setup.mission.creature, battle.setup.mission.count)
		return
	if battle.setup.mission.strained:
		# Too many for the light they carry. See Realm.light_at.
		for wizard in battle.units:
			wizard.nerve.left = wizard.nerve.most * Realm.IN_THE_DARK
			wizard.refresh_label()
	if battle.setup.mission.enemy == Faction.FOE:
		_spawn_followers(places, battle.setup.mission.count, battle.setup.mission.chosen, battle.setup.mission.initiates)
		return
	# Their leader always comes, and then as many as there are.
	for foe in _enemies(places, battle.setup.mission.count):
		var unit := spawn(foe["class"], Unit.Team.FOE, foe["at"], foe.get("exact", false), Faction.SIDES[battle.setup.mission.enemy].get("livery", {}).get(foe["class"], ""))
		_keep_watch(unit, foe)
		unit.title = Beings.followers(battle.setup.mission.enemy, battle.setup.hundred.homeland(), _at_their_castle())[foe["class"]]
		unit.refresh_label()


## The Foe's people. Its chosen take the first posts, and `initiates` is the
## share of the rest who are wizards and not bandits.
func _spawn_followers(squad: Array[Vector3], count: int, chosen: Array, initiates: float) -> void:
	var led := false
	var posts := _enemies(squad, count)
	for i in posts.size():
		var post := posts[i]
		if i < chosen.size():
			spawn(chosen[i].class_id, Unit.Team.FOE, post["at"], post.get("exact", false), chosen[i].look, chosen[i])
			continue
		var id: String = post["class"]
		if battle.rng.randf() < initiates:
			id = Beings.FOLK[id]["initiate"]
			if not led and count >= 8:
				# With so many, someone is there to look after them.
				id = "adept"
		led = led or id in ["chief", "adept"]
		var unit := spawn(id, Unit.Team.FOE, post["at"], post.get("exact", false))
		if id in Beings.PRESSED and not battle.setup.mission.defending and not battle.setup.mission.hunting:
			unit.title = Beings.PRESSED[id]
			unit.refresh_label()
		_keep_watch(unit, post)


## Turns a lookout towards what they were told to watch.
func _keep_watch(unit: Unit, post: Dictionary) -> void:
	if "watching" in post:
		# Just here, and not at the nearest point of the grid: a step back from
		# the battlements, they would see nothing.
		unit.global_position = post["at"]
		unit.watching = post["watching"]
		unit.face(unit.watching)


## `men` is how many people would have been as hard to beat.
func _spawn_creatures(squad: Array[Vector3], creature: String, men: int) -> void:
	for foe in _muster(squad).prowl(creature, Beings.pack_size(creature, men), battle.map.heart()):
		spawn(foe["class"], Unit.Team.FOE, foe["at"], true)


func _muster(squad: Array[Vector3]) -> Muster:
	var ground: Array[Vector3] = []
	ground.assign(squad.map(func(p: Vector3) -> Vector3: return Vector3(p.x, battle.map.ground_height(p), p.z)))
	return Muster.new(battle.map, battle.nav, ground, battle.rng)


## The class and place of each enemy. They vary from battle to battle, except
## in a rehearsal of one of the two maps that aren't made from a seed.
func _enemies(squad: Array[Vector3], count: int) -> Array[Dictionary]:
	if battle.setup.is_rehearsal() and battle.setup.hundred == null:
		return battle.map.foes()
	var muster := _muster(squad)
	if battle.map is CastleMap:
		muster.look_out(battle.aim, (battle.map as CastleMap).approach())
		battle.warband.gaps = muster.gaps
	var watching := battle.map.lookouts().slice(0, count - 2)
	var posts := muster.arrange(count - watching.size(), battle.setup.plan_before())
	for at in watching:
		posts.append({"class": "archer", "at": at, "exact": true, "watching": squad[squad.size() / 2]})
	battle.setup.remember_plan(muster.plan)
	return posts


func spawn(id: String, team: Unit.Team, at: Vector3, exact_height := false, look := "", who: Wizard = null) -> Unit:
	var unit := Unit.new()
	unit.setup(id, team, look, who)
	unit.embody(battle.units.size())
	unit.place = battle.setup.hundred
	battle.add_child(unit)
	battle.units.append(unit)
	unit.global_position = _free_spot(at, exact_height)
	unit.face(Vector3.ZERO)
	if team == Unit.Team.FOE and not unit.is_creature:
		unit.temper = _temper(id)
		unit.post = unit.global_position
		unit.on_wall = battle.warband.is_on_wall(unit.post)
	if team == Unit.Team.FOE and battle.setup.hiding:
		unit.alert = false
		unit.spotted = false
		var most := unit.nerve.most if unit.chosen else battle.rng.randf_range(Nerve.FOE_NERVE.x, Nerve.FOE_NERVE.y)
		if unit.is_chief:
			most = maxf(most, Nerve.CHIEF_NERVE)
		var courage: float = Beings.of(id).get("courage", 1.0) * (Bands.TEMPERS[unit.temper]["courage"] if unit.temper else 1.0)
		unit.nerve.fill(most * courage * battle.map.enemy_nerve())
		unit.face(at + Vector3.FORWARD.rotated(Vector3.UP, battle.rng.randf() * TAU))
		unit.refresh_label()
	return unit


## Whether the enemy hold a castle, and haven't come to take one.
func _at_their_castle() -> bool:
	return battle.setup.hundred.kind == Hundred.Kind.CASTLE and not (battle.setup.mission and battle.setup.mission.defending)


## How somebody fights goes by whom they serve.
func _temper(id: String) -> String:
	if id not in ["brute", "archer", "chief"]:
		return "dark"
	if battle.setup.mission:
		return Faction.SIDES[battle.setup.mission.enemy]["temper"]
	return Faction.SIDES[Faction.NOBODY if battle.setup.hundred and battle.setup.hundred.land else Faction.FOE]["temper"]


## The nearest clear place to stand.
func _free_spot(at: Vector3, exact_height: bool) -> Vector3:
	if not exact_height:
		at.y = battle.map.ground_height(at)
	var blocked := battle.nav.blocked_by(battle.positions_except(null))
	for ring in 12:
		for step in maxi(1, ring * 8):
			var angle := TAU * step / maxi(1, ring * 8)
			var p := at + Vector3(cos(angle), 0, sin(angle)) * ring * 0.5
			if not exact_height:
				p.y = battle.map.ground_height(p)
			var id := battle.nav.node_at(p)
			if id >= 0 and not blocked.has(id):
				return battle.nav.ground_below(battle.nav.position_of(id))
	return at


## Adds animated bystanders until 30 figures are on the map, or removes them.
func toggle_crowd() -> void:
	if not battle.crowd.is_empty():
		for unit in battle.crowd:
			unit.queue_free()
		battle.crowd.clear()
		return
	var ids := Beings.CLASSES.keys() + Beings.FOLK.keys()
	while battle.units.size() + battle.crowd.size() < 30:
		var unit := Unit.new()
		unit.setup(ids[battle.crowd.size() % ids.size()], Unit.Team.WIZARDS if battle.crowd.size() % 2 else Unit.Team.FOE)
		unit.embody(battle.crowd.size())
		unit.collision_layer = 0
		unit.hide_name()
		battle.add_child(unit)
		battle.crowd.append(unit)
		unit.global_position = _free_spot(Vector3(battle.rng.randf_range(-18, 18), 0, battle.rng.randf_range(6, 18)), false)
		unit.figure.rest("walk")

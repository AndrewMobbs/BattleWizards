extends BattleTest
## Places that look the same each time, remember their damage and are mended.

var _names := []


## Where every piece stands, and what kind each is.
func layout() -> Array:
	return battle.map.pieces.map(func(piece: Piece) -> Array: return [piece.index, piece.global_transform, piece.whole])


func test_land_is_the_same() -> void:
	for kind: Hundred.Kind in [Hundred.Kind.FARM, Hundred.Kind.WILD]:
		await go_to(Hundred.create("A", kind, 3))
		var first := layout()
		var ground := battle.map.heights.duplicate()
		await go_to(Hundred.create("A", kind, 3))
		check(layout() == first and battle.map.heights == ground, "one seed gives one landscape")
		await go_to(Hundred.create("B", kind, 4))
		check(layout() != first, "another seed gives another")
		# Everyone must be able to walk to everyone else.
		for seed in range(20, 26):
			await go_to(Hundred.create("C", kind, seed))
			var start := battle.units[0]
			var reach := battle.nav.flood(start.global_position, 400.0, [] as Array[Vector3])
			var stranded := battle.units.filter(func(unit: Unit) -> bool: return battle.nav.path_to(reach, unit.global_position).is_empty() and unit != start)
			check(stranded.is_empty(), "seed %d leaves %d people cut off" % [seed, stranded.size()])
			check(battle.living(Unit.Team.FOE).size() == 10, "and has all its bandits")


## People come and go by the doors, so nothing is grown there.
func test_kale_is_clear_of_doors() -> void:
	for seed in 12:
		var maps: Array[BattleMap] = [CountryMap.new(seed, false)]
		if seed < 4:
			maps.append(MarketTown.new(MarketTown.TOWNS.keys()[seed % MarketTown.TOWNS.size()], seed))
		for map in maps:
			tree.root.add_child(map)
			map.build()
			check(not map.props.beds.is_empty(), "somebody grows kale")
			for bed in map.props.beds:
				var gap := map.props.from_door(bed.transform)
				check(gap >= Props.DOORYARD, "map %d has kale %.1f m from a door" % [seed, gap])
				check(map.distance_to_house(bed.position) > 1.0, "and none of it is in a house")
			map.free()


func test_damage_lasts() -> void:
	var hundred := Hundred.create("Farm", Hundred.Kind.FARM, 3)
	await go_to(hundred)
	var whole := battle.map.pieces.size()
	# The boards of a barn give way to one fireball. Stone doesn't.
	var walls := battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.building != null and piece.remains == "timbers")
	var at: Vector3 = walls[0].global_position
	# From close by, with nothing in between for it to hit first.
	await place(battle.units[0], at + walls[0].outwards * 4.0)
	await cast_at("fireball", at)
	var gone := battle.map.lost.duplicate()
	check(not gone.is_empty(), "the fireball breaks something: %d" % gone.size())
	var mound := Vector3(12, 0, 14)
	mound.y = battle.map.ground_height(mound)
	battle.map.raise_ground(mound, 1.5, 2.0)
	battle.lingering.make_swamp(Vector3(-12, 0, 14), Abilities.ALL["swamp"]["radius"])
	battle.leave_marks()
	await go_to(hundred)
	check(battle.map.pieces.size() == whole - gone.size(), "it is still broken on the next visit")
	check(not battle.map.pieces.any(func(piece: Piece) -> bool: return piece.id in gone), "and the same pieces are missing")
	check(absf(battle.map.ground_height(mound) - mound.y - 2.0) < 0.1, "the mound is still there")
	check(battle.nav.is_mired(battle.nav.ground_below(Vector3(-12, 8, 14))), "and so is the swamp")
	# A visit that changes nothing should leave the same record.
	var before := [hundred.ruined.size(), hundred.mounds.size(), hundred.swamps.size(), hundred.scorches.size()]
	battle.leave_marks()
	check(before == [hundred.ruined.size(), hundred.mounds.size(), hundred.swamps.size(), hundred.scorches.size()], "coming back does not double anything")


## Until December 2026 damage was saved by number.
func test_damage_by_number() -> void:
	var hundred := Hundred.create("Farm", Hundred.Kind.FARM, 3)
	hundred.ruined = {4: 3.0, 5000: 1.0}
	hundred.worn = {6: 11}
	hundred.blows = {6: [Vector3.ONE]}
	hundred.pass_days(1)
	var map := hundred.make_map()
	tree.root.add_child(map)
	map.build()
	var names := map.pieces.map(func(piece: Piece) -> String: return piece.id)
	hundred.restore_land(map)
	check(hundred.ruined.get(names[4]) == 4.0 and not map.pieces.any(func(piece: Piece) -> bool: return piece.id == names[4]), "the same piece is missing, and is known by name from now on")
	check(hundred.ruined.keys().all(func(piece: Variant) -> bool: return piece is String), "and one that was never there is forgotten")
	check(hundred.worn == {names[6]: 11} and names[6] in hundred.blows and map.pieces.any(func(piece: Piece) -> bool: return piece.id == names[6] and piece.hp == 11), "what was only damaged still is")
	map.free()


## Something new on a map must not move the damage to what was there before.
func test_a_map_can_change() -> void:
	for changed: bool in [false, true]:
		var map := CountryMap.new(3, false)
		tree.root.add_child(map)
		map.lay_ground()
		for building in map.buildings:
			building.build(map)
		if changed:
			map.pieces.reverse()
			map.props.barrel(Vector3(1, 0, 20))
		map.props.barrel(Vector3(2, 0, 20))
		PieceNames.give(map)
		var names := map.pieces.map(func(piece: Piece) -> String: return piece.id)
		if changed:
			check(_names.all(func(id: String) -> bool: return id in names), "every piece is still called the same, in another order and with one more")
		_names = names
		map.free()


func test_repairs_go_upwards() -> void:
	var hundred := Hundred.create("Farm", Hundred.Kind.FARM, 3)
	await go_to(hundred)
	var home := battle.map.buildings[battle.map.main_building]
	for piece in battle.map.pieces:
		if piece.building == home:
			hundred.ruined[piece.id] = 0.0
	var all := hundred.ruined.size()
	var last := all
	for visit in 3:
		hundred.pass_days(80)
		await go_to(hundred)
		check(hundred.mended == 20 and hundred.ruined.size() == last - 20, "eighty days mend twenty pieces")
		last = hundred.ruined.size()
		var floating := battle.map.pieces.filter(func(piece: Piece) -> bool: return is_instance_valid(piece.support) and piece.support.id in hundred.ruined)
		check(floating.is_empty(), "and nothing is put back before what holds it up")
	hundred.pass_days(4000)
	await go_to(hundred)
	check(hundred.ruined.is_empty(), "in the end it is whole again")


func test_land_recovers() -> void:
	var wild := Hundred.create("Wild", Hundred.Kind.WILD, 5)
	await go_to(wild)
	var tree := ""
	var rock := ""
	for piece in battle.map.pieces:
		if piece.remains == "stump":
			tree = piece.id
		elif piece.remains == "stones":
			rock = piece.id
	wild.ruined = {tree: 0.0, rock: 0.0}
	wild.mounds = [{"at": Vector3(12, 0, 14), "radius": 1.5, "height": 2.0, "days": 0.0}]
	wild.swamps = [{"at": Vector3(-12, 0, 14), "radius": 4.0, "days": 0.0}]
	wild.pass_days(80)
	check(wild.mounds.size() == 1 and wild.swamps.is_empty(), "a swamp dries before a mound wears away")
	await go_to(wild)
	check(wild.ruined.size() == 2, "nobody mends anything in the wild")
	wild.pass_days(700)
	await go_to(wild)
	check(wild.ruined.keys() == [rock], "but trees grow back in two years")


func test_mission() -> void:
	Realm.current = Realm.create(5)
	var realm := Realm.current
	realm.groups.squad_at = 12
	realm.groups.party[0].recovery = 9.0
	var about := realm.mission()
	await go_to_mission(about)
	var squad := battle.living(Unit.Team.WIZARDS)
	check(squad.size() == 5, "only the fit go into battle")
	check(squad[0].wizard == realm.groups.party[1] and squad[0].title == realm.groups.party[1].title, "each as themselves")
	var foes := battle.living(Unit.Team.FOE)
	check(foes.size() == realm.garrison(12) and foes[0].is_chief, "against the garrison and its leader")
	battle.harm.hurt(squad[0], Rules.SCRATCHES)
	battle.harm.hurt(squad[1], 60)
	var weeks := Fallen.weeks_of_rest(squad[1])
	squad[1].change_hp(60)
	check(weeks > 0 and Fallen.weeks_of_rest(squad[1]) == weeks, "mending a wound doesn't shorten the rest it needs")
	battle.harm.hurt(squad[2], 500)
	for foe in foes:
		battle.harm.hurt(foe, 500)
	battle.check_over()
	check(battle.over, "the battle ends")
	var scratched := squad[0].wizard
	var hurt := squad[1].wizard
	var fallen := squad[2].wizard
	battle.ending.fight_again()
	check(realm.holder(12) == Faction.PLAYER, "and the hundred is taken")
	check(scratched.is_fit(), "scratches need no rest")
	check(not hurt.is_fit() and hurt in realm.groups.party, "the wounded need rest")
	check(fallen.recovery == Aftermath.COMA_DAYS and fallen in realm.groups.party, "and those in a coma have to be carried")
	check(Battle.next == null, "the battle leaves nothing behind")
	await tree.process_frame
	await tree.process_frame
	if tree.current_scene:
		tree.current_scene.queue_free()
	Realm.current = null


func test_wizards_differ() -> void:
	Realm.current = Realm.create(5)
	var realm := Realm.current
	realm.groups.squad_at = 12
	var ruy := Wizard.create("magus", 1)
	var isolde := Wizard.create("magus", 0)
	isolde.worn["belt_1"] = "healing_draught"
	ruy.worn["weapon"] = "tyrfing"
	ruy.worn["offhand"] = "buckler"
	ruy.worn["body"] = "mail_shirt"
	ruy.talents.assign(["light_feet"])
	realm.groups.party.assign([ruy, isolde])
	await go_to_mission(realm.mission())
	var squad := battle.living(Unit.Team.WIZARDS)
	check(squad[0].hp == ruy.max_hp() and squad[0].max_mp == ruy.movement() and squad[1].energy == isolde.max_energy(), "they start the battle as they are")
	check(squad[0].ability("strike")["damage"] > 60 and squad[0].ability("strike")["name"] == "Tyrfing", "with the weapon they carry")
	var foe := lone_foe()
	foe.alert = true
	foe.spotted = true
	var strike := {"name": "Test", "kind": "attack", "melee": true, "range": 3.0, "damage": 40, "aim": 5.0}
	var at := clearing(1.5)
	place(foe, at)
	place(squad[0], at + Vector3(1.2, 0, 0))
	place(squad[1], at + Vector3(-1.2, 0, 0))
	await battle.physics_settled()
	check(battle.aim.chance(foe, "great_axe", squad[1]) > battle.aim.chance(foe, "great_axe", squad[0]) + 0.2, "a swordsman with a buckler is hard to hit")
	check(battle.aim.chance(squad[0], "strike", foe) > battle.aim.chance(squad[1], "strike", foe) + 0.2, "and hits more often")
	# Far too well aimed to miss for long.
	var before := squad[0].hp
	while squad[0].hp == before:
		await strike_with(strike, foe, squad[0])
	check(before - squad[0].hp == 31, "mail turns part of a blow, which took %d" % (before - squad[0].hp))
	squad[1].change_hp(-60)
	var tasks := battle.tasks_for(squad[1])
	check(tasks.any(func(task: Dictionary) -> bool: return task["name"] == "Healing draught"), "a draught can be drunk")
	before = squad[1].hp
	await battle.drink_from(squad[1], "belt_1")
	check(squad[1].hp == before + 40 and isolde.worn.get("belt_1") == null, "once, and it mends")
	squad[0].energy = 2.0
	foe.hp = 5
	while foe.alive:
		await battle.strike(squad[0], "strike", foe)
	check(squad[0].energy == 5.0 and squad[0].kills == 1 and squad[0].deeds > 0.0, "Tyrfing feeds on a kill, which counts as a deed")
	battle.select(squad[1])
	battle.busy = false
	battle.show_sheet()
	check(battle.hud.sheet.visible and battle.hud.sheet.who == isolde and battle.hud.sheet._slots["weapon"].locked, "the sheet can be read in a battle, not changed")
	Realm.current = null


## Everyone can reach everyone, and every house can be entered.
func test_outland_villages() -> void:
	var lands := OutlandMap.LANDS.keys()
	for i in 12:
		var land: String = lands[i % lands.size()]
		var village := Hundred.outland("V", land, 40 + i)
		if i >= 8:
			village.coastal = false
		await go_to(village)
		var name := "%s%s %d" % ["inland " if i >= 8 else "", land, 40 + i]
		var map: OutlandMap = battle.map
		check(battle.living(Unit.Team.FOE).size() == 10 and battle.living(Unit.Team.FOE)[0].is_chief, name + " is held by people")
		var reach := battle.nav.flood(battle.units[0].global_position, 400.0, [] as Array[Vector3])
		for unit in battle.units:
			if unit != battle.units[0] and battle.nav.path_to(reach, unit.global_position).is_empty():
				check(false, "%s cuts off %s" % [name, unit.title])
		check(map.buildings.size() >= 4, "%s has %d houses" % [name, map.buildings.size()])
		for building in map.buildings:
			var hearth: Vector3 = building.place * Vector3(building.size().x - 1.5, 0.05, building.size().y / 2)
			var found := battle.nav.node_at(hearth)
			check(found >= 0 and reach.cost.has(found), "%s: the %s can be entered" % [name, building.called])
		check(i < 8 or map.water == "", name + " has no shore")
		if map.water == "sea":
			check(reach.cost.keys().all(func(id: int) -> bool: return battle.nav.position_of(id).y > map.deepest - 0.01), name + ": nobody walks on the sea bed")
			var boards := battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.called == "jetty")
			var end := battle.nav.node_at(boards[-1].global_position)
			check(end >= 0 and reach.cost.has(end), name + ": the jetty can be walked to its end")


## Houses near each other on a slope used to push earth through their floors.
func test_no_earth_indoors() -> void:
	var places: Array[Hundred] = Hundred.examples()
	places.append_array(Realm.create(1).hundreds.filter(func(hundred: Hundred) -> bool: return hundred.kind in [Hundred.Kind.FARM, Hundred.Kind.WILD]))
	for seed in 25:
		places.append(Hundred.create("Farm %d" % seed, Hundred.Kind.FARM, seed))
	var houses := 0
	for hundred in places:
		if hundred.style == "palace":
			# Its walls and towers hold up a terrace, and are solid at the foot.
			continue
		var map := hundred.make_map()
		map.lay_ground()
		for building in map.buildings:
			houses += 1
			var highest := -INF
			for i in 13:
				for j in 13:
					var p := building.place * Vector3(building.size().x * i / 12.0, 0, building.size().y * j / 12.0)
					highest = maxf(highest, map.surface_height(p) - building.place.origin.y)
			check(highest <= 0.0, "%s: earth %.2f m above the floor of a %s" % [hundred.title, highest, building.called])
		map.free()
	check(houses > 100, "in all of %d houses" % houses)


## A window would look out on the back of the stack.
func test_hearth_under_a_chimney() -> void:
	await go_to(Hundred.create("Farm", Hundred.Kind.FARM, 3))
	var found := 0
	for building in battle.map.buildings:
		if building.chimney < 0 or building is Croft:
			continue
		found += 1
		var left := building.chimney == Building.Side.LEFT
		var middle := building.size().y / 2
		var inside := func(gap: float, tall: float, z: float) -> Vector3: return building.place * Vector3(gap if left else building.size().x - gap, tall, z)
		for z: float in [middle - 0.6, middle, middle + 0.6]:
			var from: Vector3 = inside.call(1.5, 1.5, z)
			check(flat_gap(battle.aim.first_met(from, inside.call(-0.3, 1.5, z)), from) < 1.3, "the breast stands in front of the wall")
		check(battle.nav.node_at(inside.call(1.3, 0.05, middle)) >= 0, "and there is room before the hearth")
	check(found > 0, "there is a house with a chimney")


func test_turf_wall_breached() -> void:
	var hundred := Hundred.outland("T", "waste", 3)
	await go_to(hundred)
	var walls := battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.remains == "sods")
	var wall: Piece = walls[1]
	var roofs := battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.support == wall).size()
	var at := wall.global_position + Vector3.UP
	var id := wall.id
	await cast_at("fireball", at)
	check(id not in battle.map.lost, "turf stands up to one fireball")
	for i in 2:
		if id not in battle.map.lost:
			await cast_at("fireball", at)
	check(id in battle.map.lost and roofs > 0, "but not to more, and the roof comes down with it")
	battle.leave_marks()
	await go_to(hundred)
	check(not battle.map.pieces.any(func(piece: Piece) -> bool: return piece.id == id), "and it is still down on the next visit")


## Every plan on every kind of ground puts the enemy somewhere they could be.
func test_enemies_vary() -> void:
	for hundred: Hundred in [Hundred.examples()[1], Hundred.examples()[2], Hundred.examples()[4], Hundred.examples()[5], Hundred.examples()[6]]:
		await go_to(hundred)
		# As they do when everyone is given a place.
		await open_doors()
		var squad: Array[Vector3] = []
		squad.assign(battle.living(Unit.Team.WIZARDS).map(func(u: Unit) -> Vector3: return u.global_position))
		var muster := Muster.new(battle.map, battle.nav, squad, battle.rng)
		var plans := {}
		var before := []
		var repeats := 0
		var last := -1
		for i in 12:
			var count := 4 + i % 7
			var posts := muster.arrange(count, last)
			repeats += int(muster.plan == last or posts.map(func(p: Dictionary) -> Vector3: return p["at"]) == before)
			last = muster.plan
			plans[last] = true
			before = posts.map(func(p: Dictionary) -> Vector3: return p["at"])
			var chiefs := posts.filter(func(p: Dictionary) -> bool: return p["class"] == "chief")
			var clear := before.all(func(p: Vector3) -> bool: return battle.nav.node_at(p) >= 0 and squad.all(func(w: Vector3) -> bool: return w.distance_to(p) >= Muster.CLEAR_OF_SQUAD))
			if posts.size() != count or chiefs.size() != 1 or posts[0]["class"] != "chief" or not clear:
				check(false, "%s, plan %d: %s" % [hundred.title, last, posts])
			for a in before.size():
				for b in a:
					if before[a].distance_to(before[b]) < 1.0:
						check(false, "%s, plan %d: two in one place" % [hundred.title, last])
		check(repeats == 0, "never the same twice running in %s" % hundred.title)
		check(plans.size() >= 3, "several plans are used in %s, got %d" % [hundred.title, plans.size()])


func test_boats_stay_dry() -> void:
	for land: Array in [["waste", 3], ["coast", 4]]:
		await go_to(Hundred.outland("X", land[0], land[1]))
		var boats := battle.map.pieces.filter(func(piece: Piece) -> bool: return piece.called in ["boat", "longship"])
		check(boats.size() >= 2, "there are boats on the %s" % land[0])
		for boat: Piece in boats:
			var long := boat.called == "longship"
			for x: float in [-0.5, 0.0, 0.5]:
				# The bottom boards lie halfway up the sides.
				var boards: Vector3 = boat.global_transform * Vector3(x * (4.2 if long else 2.4), 0.47 if long else 0.36, 0)
				check(boards.y > maxf(battle.map.ground_height(boards), 0.0), "the %s on the %s is dry inside" % [boat.called, land[0]])


## Damage is saved by what each piece is called, and used to be by its number, so a
## change to either loses some in people's games. The first part of a record is the
## order that the map is built in, and the second what the pieces are called.
func test_maps_on_record() -> void:
	var places := {}
	for hundred in Hundred.examples():
		places["%s, %s" % [hundred.title, hundred.lair if hundred.lair else hundred.land]] = hundred
	for seed in 4:
		places["farm %d" % seed] = Hundred.create("Farm", Hundred.Kind.FARM, seed + 700)
		places["wild %d" % seed] = Hundred.create("Wild", Hundred.Kind.WILD, seed + 700)
		for land: String in OutlandMap.LANDS:
			places["%s village %d" % [land, seed]] = Hundred.outland("Village", land, seed + 700)
			if OutlandMap.LANDS[land]["sea"]:
				var inland := Hundred.outland("Village", land, seed + 700)
				inland.coastal = false
				places["inland %s village %d" % [land, seed]] = inland
	for town: String in MarketTown.TOWNS:
		places["%s 700" % town] = Hundred.create(town, Hundred.Kind.TOWN, 700)
	var now := {}
	for place: String in places:
		var map: BattleMap = places[place].make_map()
		tree.root.add_child(map)
		map.build()
		var names := map.pieces.map(func(piece: Piece) -> String: return piece.id)
		check(names.all(func(id: String) -> bool: return id != "" and names.count(id) == 1), "every piece in %s has a name to itself" % place)
		names.sort()
		now[place] = "%d pieces, %s, %s" % [map.pieces.size(), str(map.pieces.map(_signature)).sha256_text().left(16), str(names).sha256_text().left(16)]
		map.free()
	check_record("maps", now, "Raise the layout() of this kind of map. If the last part has changed, pieces have gone, moved or been renamed, and saved games lose the damage to those.")


func _signature(piece: Piece) -> Array:
	var at := piece.global_position * 100.0
	return [piece.index, piece.called, piece.remains, piece.level, 0 if piece.unbreakable else piece.whole, piece.is_stone(), roundi(at.x), roundi(at.y), roundi(at.z), piece.support.index if piece.support else -1]


## A blow with whatever weapon this describes.
func strike_with(weapon: Dictionary, foe: Unit, target: Unit) -> void:
	var cast := Cast.new(battle, foe, foe.usual_attack(), target.global_position, target)
	cast.data = weapon
	await StrikeSpell.new().strike(cast)

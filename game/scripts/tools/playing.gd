extends "res://scripts/tools/bots.gd"
## Plays whole battles as they are in the campaign, with villagers, animals and an
## enemy who thinks, and the captain for a player. Then it sets fire to things. It
## measures as Bots does, and takes the same choices after the `--`:
##   godot --path game res://scenes/playing.tscn -- --size=3840x2160 --look=adapting,paced --out=C:/some/folder
## The scenes are those in BATTLES, and house_fire, street_fire, storms and herds.
## --turns=4 plays that many turns of each battle.
##
## Frames in which the captain makes up its mind are left out. A person does that
## while the game waits.

## Where each battle is, and what else its mission says.
const BATTLES := {
	"farm": {"kind": Hundred.Kind.FARM, "seed": 11, "enemy": Faction.OUTLAWS, "count": 8},
	"town": {"kind": Hundred.Kind.TOWN, "seed": 21, "enemy": Faction.FOE, "count": 12, "initiates": 0.5},
	"averel": {"example": 1, "enemy": Faction.WITCHFINDERS, "count": 12},
	"river": {"example": 4, "enemy": Faction.WITCHFINDERS, "count": 10},
	"palace": {"example": 7, "enemy": Faction.FOE, "count": 14, "initiates": 0.5},
	"college": {"example": 23, "enemy": Faction.FOE, "count": 14, "initiates": 0.5, "defending": true},
	"varg": {"example": 12, "creature": "varg", "count": 7},
}
## No battle is played for longer than this, in seconds.
const LONGEST := 75.0

var turns := 4


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--turns="):
			turns = int(argument.trim_prefix("--turns="))
	super()


## In a battle, the player's time to think belongs to the captain.
func _counts(doing: String) -> bool:
	return doing != "choosing" or _captain == null


var _captain: Captain


func _play() -> void:
	for name: String in BATTLES:
		if _wants(name):
			await _fight(name)
	if _wants("house_fire"):
		await _house_fire()
	if _wants("street_fire"):
		await _street_fire()
	if _wants("storms"):
		await _storms()
	if _wants("herds"):
		await _herds()


func _mission(about: Dictionary) -> Mission:
	var mission := Mission.new()
	mission.hundred = Hundred.examples()[about["example"]] if "example" in about else Hundred.create("Hollin", about["kind"], about["seed"])
	mission.enemy = about.get("enemy", Faction.NOBODY)
	mission.count = about["count"]
	mission.creature = about.get("creature", "")
	mission.initiates = about.get("initiates", 0.0)
	mission.defending = about.get("defending", false)
	for i in 6:
		mission.party.append(_wizard(i))
	return mission


## One of the squad after a few battles, with as many spells as anyone can have ready, so
## that there is plenty to draw.
func _wizard(index: int) -> Wizard:
	var who: Array = (Realm.FIRST_WIZARDS + [["druid", 2], ["sea_witch", 3]])[index]
	var wizard := Wizard.create(who[0], who[1])
	while wizard.level < 5:
		wizard.learn(wizard.next_level() - wizard.experience)
	for what: String in ["craft", "vigour", "will", "speed", "skill", "might"]:
		while wizard.can_raise(what):
			wizard.raise(what)
	wizard.least_room = Growth.SPELL_LEVELS.size()
	for id: String in wizard.unknown_spells().slice(0, wizard.room()):
		wizard.learn_spell(id)
	return wizard


## A battle with everything that the campaign has in it, and the same luck each time.
func _open(name: String, setup: Setup) -> void:
	seed(SEED)
	Battle.next = setup.rehearse(SEED)
	setup.villagers = true
	var began := Time.get_ticks_usec()
	battle = load("res://scenes/main.tscn").instantiate()
	add_child(battle)
	while battle.busy:
		await get_tree().process_frame
	_answered("Load %s" % name, began)
	for look in looks:
		LOOKS[look].call()
	battle.rig.tilt = 0.8
	battle.rig.distance = 22
	await _rest(1.0)


func _fight(name: String) -> void:
	await _open(name, Setup.of(_mission(BATTLES[name])))
	# Tougher than usual, so that there is still a fight after a few turns.
	for unit in battle.units:
		if unit.team == Unit.Team.WIZARDS:
			unit.max_hp *= 3
			unit.hp = unit.max_hp
	_captain = Captain.new(battle)
	var began := Time.get_ticks_msec()
	for turn in turns:
		if battle.over or Time.get_ticks_msec() - began > LONGEST * 1000.0:
			break
		await _measure("%s: turn %d, the squad" % [name, turn + 1], _captain.play_turn)
		if not battle.over:
			await _measure("%s: turn %d, the others" % [name, turn + 1], battle.end_turn)
	_captain = null
	print("%s: %d villagers, %d enemies left after turn %d" % [name, battle.commons.people.size(), battle.living(Unit.Team.FOE).size(), battle.turn])
	await _end()


## Sets everything that burns in a building alight at once.
func _set_alight(building: Building) -> void:
	var points := PackedVector3Array()
	for index in battle.fires.kindling.things.get(building, PackedInt32Array()):
		if index in battle.fires.kindling.parts:
			points.append(battle.fires.kindling.parts[index].middle)
	battle.fires.ignite(points, 0.3, Unit.Team.WIZARDS)


## The buildings with the most to burn, the largest first.
func _largest(count: int) -> Array[Building]:
	var things := battle.fires.kindling.things
	var found: Array[Building] = []
	for thing: Object in things:
		if thing is Building:
			found.append(thing)
	found.sort_custom(func(a: Building, b: Building) -> bool: return things[a].size() > things[b].size())
	return found.slice(0, count)


## The largest house of a market town, from the first flame until it comes down.
func _house_fire() -> void:
	await _open("house_fire", Setup.of(_mission(BATTLES["averel"])))
	var house := _largest(1)[0]
	var middle := house.place * Vector3(house.size().x / 2, 1.0, house.size().y / 2)
	_look(middle, 0.5, 0.7, 20)
	await _measure("house fire: before", _rest.bind(2.0))
	await _measure("house fire: catching", func() -> void:
		_set_alight(house)
		await _rest(2.0))
	print("house fire: %d parts alight" % battle.lingering.of(Blaze).reduce(func(sum: int, blaze: Blaze) -> int: return sum + blaze.alight.size(), 0))
	_turning = 0.7
	await _measure("house fire: turning", _rest.bind(4.0))
	_look(middle, 0.5, 0.35, 9)
	await _measure("house fire: low and close", _rest.bind(4.0))
	_turning = 0.0
	_look(middle, 0.5, 0.7, 20)
	for turn in 4:
		await _measure("house fire: burning, turn %d" % (turn + 1), battle.fires.burn)
		await _measure("house fire: after turn %d" % (turn + 1), _rest.bind(1.0))
	await _end()


## Six houses at once, with everyone running from them.
func _street_fire() -> void:
	await _open("street_fire", Setup.of(_mission(BATTLES["town"])))
	var houses := _largest(6)
	_look(houses[0].place.origin, 0.4, 0.75, 34)
	await _measure("street fire: catching", func() -> void:
		for house in houses:
			_set_alight(house)
			await _rest(0.4))
	_turning = 0.6
	await _measure("street fire: turning", _rest.bind(5.0))
	_look(houses[0].place.origin, 0.4, 0.35, 11)
	await _measure("street fire: low and close", _rest.bind(4.0))
	_turning = 0.0
	await _measure("street fire: next wizard", _choose_moves)
	await _measure("street fire: walking", _walk.bind(_furthest()))
	await _measure("street fire: ending the turn", _pass_turn)
	await _end()


## Storms, fog and fire on top of each other, by the sea.
func _storms() -> void:
	var mission := _mission({"example": 9, "enemy": Faction.OUTLAWS, "count": 8})
	mission.hundred.coastal = true
	await _open("storms", Setup.of(mission))
	var heart := battle.map.heart()
	_look(heart, 0.4, 0.7, 20)
	await _measure("storms: before", _rest.bind(2.0))
	await _measure("storms: one gathers", func() -> void:
		battle.lingering.raise_storm(heart, Abilities.ALL["raise_storm"])
		await _rest(4.0))
	await _measure("storms: three, and fog", func() -> void:
		battle.lingering.raise_storm(heart + Vector3(6, 0, 3), Abilities.ALL["raise_storm"])
		battle.lingering.raise_storm(heart + Vector3(-5, 0, 5), Abilities.ALL["raise_storm"])
		battle.lingering.spread_fog(heart + Vector3(0, 0, 8), Abilities.ALL["fog"])
		await _rest(4.0))
	_turning = 0.7
	_look(heart, 0.4, 0.35, 10)
	await _measure("storms: low and close", _rest.bind(5.0))
	_turning = 0.0
	await _measure("storms: ending the turn", _pass_turn)
	await _end()


## Farms with the most animals, disturbed by somebody walking through.
func _herds() -> void:
	for from: int in [11, 23]:
		var mission := _mission({"kind": Hundred.Kind.FARM, "seed": from, "enemy": Faction.OUTLAWS, "count": 6})
		await _open("herds", Setup.of(mission))
		var animals := battle.map.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is Animal)
		print("herds: %d animals on farm %d" % [animals.size(), from])
		if not animals.is_empty():
			_look(animals[0].global_position, 0.4, 0.5, 14)
			await _measure("herds %d: at grass" % from, _rest.bind(3.0))
			await _measure("herds %d: disturbed" % from, func() -> void:
				for animal: Node3D in animals:
					battle.map.disturb(animal.global_position)
					await _rest(0.4))
		await _end()

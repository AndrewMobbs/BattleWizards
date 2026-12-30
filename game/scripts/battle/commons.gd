class_name Commons
extends RefCounted
## The people who live where a battle is fought. They take no side. They go about
## their work until they hear fighting, then run for home and hide there, or off
## the map if it isn't safe. Nobody can attack them on purpose, but a stray shot,
## a fire, an explosion or a falling roof doesn't know that, and the county will
## remember whose it was.

## They hear a noise from this many times as far away as someone on watch would,
## and those this near to anyone who runs, in metres, run too.
const NERVOUS := 1.5
const ALARMED := 8.0
## How far they would go to be safe, and how near a fire is too near.
const FURTHEST := 90.0
const TOO_HOT := 4.0
## A metre further from anyone who is fighting is worth so many on foot, up to a
## distance that is far enough.
const CLEAR_OF_FIGHTING := 1.5
const FAR_FROM_FIGHTING := 20.0
## The share of grown people and of children who are out of doors when a battle
## begins, how far from home, and how far from the squad at the least.
const OUTDOORS := {Beings.Villager.MAN: 0.75, Beings.Villager.WOMAN: 0.6, Beings.Villager.CHILD: 0.5}
const FROM_HOME := Vector2(2.5, 9.0)
const FROM_SQUAD := 10.0
## How far apart members of a family stand who are out together, and the chance
## that someone in a town is at the market.
const TOGETHER := Vector2(0.9, 1.8)
const AT_MARKET := 0.4
const TRIES := 40

## Someone who lives here.
class Villager:
	var unit: Unit
	var home: Building
	var number := 0
	## Whether they know that there is a fight, and whether they are hidden from it.
	var roused := false
	var hidden := false
	## Where the squad last saw them, or INF.
	var seen_at := Vector3.INF


var battle: Battle
var people: Array[Villager] = []
## How many were killed by each side, by Unit.Team.
var deaths := {}
## Those who have seen a spirit, and what that was: how much support the witchfinders
## will gain by it if they live to tell of it.
var _sights: Dictionary[Unit, float] = {}
## The numbers of those who were killed. The place is only told of them when the
## battle counts.
var _dead: Array[int] = []
## Houses that have been damaged in this battle, which nobody would hide in.
var _broken := {}
var _rng := RandomNumberGenerator.new()


func _init(for_battle: Battle) -> void:
	battle = for_battle


# --- At the start ---

## Puts everyone where they are when the squad arrives.
func settle_in() -> void:
	if battle.setup.hundred == null or not battle.setup.villagers:
		return
	if battle.setup.is_rehearsal():
		_rng.seed = 20261227
	else:
		_rng.randomize()
	# Where someone from each house already is, out of doors.
	var company := {}
	for person in battle.setup.hundred.households(battle.map):
		var place := Vector3.INF
		if _rng.randf() < OUTDOORS[person.kind]:
			if person.home in company:
				place = _outside(company[person.home], TOGETHER)
			elif battle.setup.hundred.kind == Hundred.Kind.TOWN and _rng.randf() < AT_MARKET:
				var places := battle.map.gathering_places()
				place = _outside(places[_rng.randi() % places.size()], FROM_HOME)
			if place == Vector3.INF:
				place = _outside(person.home.section_at(person.home.doors[0].x, person.home.doors[0].y, 0.0).origin, FROM_HOME)
		if place == Vector3.INF:
			place = _inside(person.home, true)
		if place == Vector3.INF:
			continue
		var unit := Unit.new()
		unit.setup(Beings.COMMON_KINDS[person.kind], Unit.Team.COMMONS)
		unit.title = person.called
		unit.embody(person.luck)
		battle.add_child(unit)
		battle.units.append(unit)
		unit.global_position = place
		unit.face(place + Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU))
		if person.home in company and place.distance_to(company[person.home]) < TOGETHER.y + 0.5:
			unit.face(company[person.home])
		elif battle.map.building_at(place) == null:
			company[person.home] = place
		unit.spotted = false
		var villager := Villager.new()
		villager.unit = unit
		villager.home = person.home
		villager.number = person.number
		people.append(villager)


## Somewhere out of doors that far from a point, or INF.
func _outside(near: Vector3, far: Vector2) -> Vector3:
	var squad := battle.living(Unit.Team.WIZARDS)
	var taken := _taken()
	for i in TRIES:
		var at := near + Vector3(_rng.randf_range(far.x, far.y), 0, 0).rotated(Vector3.UP, _rng.randf() * TAU)
		if maxf(absf(at.x), absf(at.z)) > battle.map.half_size - 3.0:
			continue
		at.y = battle.map.surface_height(at)
		if battle.map.building_at(at) == null and battle.map.is_post(at) and _is_room(at, taken) and squad.all(func(wizard: Unit) -> bool: return wizard.global_position.distance_to(at) > FROM_SQUAD):
			return battle.nav.ground_below(at)
	return Vector3.INF


## Somewhere on the ground floor of a house, or INF. Those who are hiding keep
## well away from the walls, unless they `may_stand_anywhere`.
func _inside(home: Building, may_stand_anywhere := false) -> Vector3:
	var best := Vector3.INF
	var taken := _taken()
	for i in TRIES:
		var at := battle.nav.ground_below(home.place * Vector3(_rng.randf_range(0.7, home.size().x - 0.7), 0.4, _rng.randf_range(0.7, home.size().y - 0.7)), 0.6)
		if home.level_at(at) != 0 or not _is_room(at, taken):
			continue
		if may_stand_anywhere:
			return at
		if best == Vector3.INF or home.depth_inside(at) > home.depth_inside(best):
			best = at
	return best


## Where somebody is already in the way. It takes a while to work out, so it is done
## once for each place that is wanted, and not for each try.
func _taken() -> Dictionary:
	return battle.nav.blocked_by(battle.positions_except(null))


func _is_room(at: Vector3, taken: Dictionary) -> bool:
	var id := battle.nav.node_at(at)
	return id >= 0 and not taken.has(id)


# --- Taking fright ---

## Everyone in earshot of a fight drops where they are, until they can run.
func hear(at: Vector3, reach: float) -> void:
	for villager in people:
		if villager.unit.alive and villager.unit.global_position.distance_to(at) < reach * NERVOUS:
			_rouse(villager)


## Panic spreads through a family, and to whoever is nearby.
func _rouse(villager: Villager) -> void:
	if villager.roused or not villager.unit.alive:
		return
	villager.roused = true
	villager.hidden = battle.map.building_at(villager.unit.global_position) != null
	(villager.unit.figure as Commoner).cower(true)
	for other in people:
		if other.home == villager.home or other.unit.global_position.distance_to(villager.unit.global_position) < ALARMED:
			_rouse(other)


## Nobody stays in a house that is coming down.
func wreck(destroyed: Array[Piece]) -> void:
	for piece in destroyed:
		if piece.building:
			_broken[piece.building] = true
	for villager in people:
		if battle.map.building_at(villager.unit.global_position) in _broken:
			villager.hidden = false


## Nor in one that is on fire. Everyone inside gets out, and so do those too near.
func flee_fire(blaze: Blaze) -> void:
	if blaze.thing is Building:
		_broken[blaze.thing] = true
	for villager in people:
		var here := villager.unit.global_position
		if villager.unit.alive and (blaze.menaces(here) or here.distance_to(blaze.middle()) < Senses.FIGHT_NOISE * NERVOUS):
			_rouse(villager)
			if blaze.menaces(here):
				villager.hidden = false


## Their turn, after the enemy's. Everyone who isn't safe runs at once, so that
## the player doesn't have to wait for them one by one.
func play() -> void:
	var running: Array[Unit] = []
	for villager in people:
		var unit := villager.unit
		battle.lingering.suffer(unit)
		if not unit.alive or not villager.roused or villager.hidden and not _is_unsafe(unit.global_position):
			continue
		var path := await _way_out(villager)
		if path.size() > 1:
			running.append(unit)
			_run(villager, path, running)
	while not running.is_empty():
		await battle.get_tree().process_frame


## Whether there is a fire too near, or a storm overhead.
func _is_unsafe(p: Vector3) -> bool:
	return battle.lingering.perils().any(func(peril: Peril) -> bool: return peril.menaces(p) or peril.is_near(p, TOO_HOT))


## The way home, if it is safe there, or else to the edge of the map.
func _way_out(villager: Villager) -> PackedVector3Array:
	var unit := villager.unit
	var reach: NavField.Reach = await battle.routes(unit, FURTHEST)
	var path := PackedVector3Array()
	if not _broken.has(villager.home) and not _is_fought_over(villager.home):
		var room := _inside(villager.home)
		if room != Vector3.INF and not _is_unsafe(room):
			path = battle.nav.path_to(reach, room)
	if path.is_empty():
		path = await _to_edge(unit, reach)
	return FoeAi.shorten(battle.nav, path, unit.max_mp)


func _is_fought_over(home: Building) -> bool:
	return battle.units.any(func(unit: Unit) -> bool: return unit.alive and unit.team != Unit.Team.COMMONS and home.distance_to(unit.global_position) <= 0.0)


## The edge of the map that is nearest, but not past anyone who is fighting.
func _to_edge(unit: Unit, reach: NavField.Reach) -> PackedVector3Array:
	var fighters := battle.units.filter(func(other: Unit) -> bool: return other.alive and other.team != Unit.Team.COMMONS)
	var search := Search.new(battle, reach, unit.global_position)
	var edge := await search.where(func(node: int) -> bool: return not reach.blocked.has(node) and battle.map.at_edge(search.place(node)))
	return search.way(await search.best(edge, func(node: int) -> float: return CLEAR_OF_FIGHTING * search.gap(node, fighters, FAR_FROM_FIGHTING) - search.cost(node)))


## Runs along a path, and takes them out of `running` at the end of it.
func _run(villager: Villager, path: PackedVector3Array, running: Array[Unit]) -> void:
	var unit := villager.unit
	var end := path[path.size() - 1]
	unit.spotted = unit.spotted or _in_sight(end)
	if unit.spotted:
		unit.set_moving(true)
		for i in range(1, path.size()):
			await unit.step_to(path[i], 1.0, battle.nav.is_mired(path[i]))
		unit.set_moving(false)
	else:
		unit.global_position = end
	if battle.map.at_edge(end) and battle.map.building_at(end) == null:
		unit.leave()
	else:
		villager.hidden = battle.map.building_at(end) == villager.home
		(unit.figure as Commoner).cower(true)
	running.erase(unit)


# --- What the squad can see ---

func _in_sight(p: Vector3) -> bool:
	return battle.lingering.scried(p) or battle.living(Unit.Team.WIZARDS).any(func(wizard: Unit) -> bool: return battle.watch.sees_point(wizard, p))


## Works out afresh whom the squad can see. While somebody is walking, `mover`,
## nobody goes out of sight.
func look(mover: Unit = null) -> void:
	var wizards := battle.living(Unit.Team.WIZARDS)
	for villager in people:
		var unit := villager.unit
		if not unit.alive or mover and unit.spotted:
			continue
		var seen := battle.watch.sees(mover, unit) if mover else wizards.any(func(wizard: Unit) -> bool: return battle.watch.sees(wizard, unit))
		unit.scried = battle.lingering.scried(unit.global_position)
		unit.ghostly = unit.scried and not seen
		unit.spotted = seen or unit.scried
		if unit.spotted:
			villager.seen_at = unit.global_position


## Whether the squad knows that somebody is there: they can see them, or saw them
## go there and haven't seen them leave.
func is_known(unit: Unit) -> bool:
	return unit.spotted or people.any(func(villager: Villager) -> bool: return villager.unit == unit and villager.seen_at.distance_to(unit.global_position) < 0.5)


## Lets everybody who can see a spirit remember it.
func behold(spirit: Unit) -> void:
	for villager in people:
		if villager.unit.alive and battle.watch.sees(villager.unit, spirit):
			_sights[villager.unit] = maxf(_sights.get(villager.unit, 0.0), Beings.SPIRITS[spirit.class_id]["alarm"])


## How much support the witchfinders gain by what people here have seen. It is only the
## worst that counts, however many saw it, so that there is no use in silencing some.
func alarm() -> float:
	var tellers := _sights.keys().filter(func(unit: Unit) -> bool: return unit.alive or unit.fled)
	return tellers.map(func(unit: Unit) -> float: return _sights[unit]).max() if tellers else 0.0


# --- Coming to harm ---

## Those among `units` whom the squad knows to be there.
func known_among(units: Array[Unit]) -> Array[Unit]:
	return units.filter(func(unit: Unit) -> bool: return unit.team == Unit.Team.COMMONS and is_known(unit))


## What the player is told, and shown, about those a spell might hurt by mistake.
func warn(cast: Cast) -> String:
	var known := known_among(cast.spell.bystanders(cast))
	battle.overlays.warn(known)
	if not known.is_empty():
		return "\nMIGHT HIT BYSTANDERS: " + names(known)
	for piece in cast.spell.falling(cast):
		# This gives nothing away: anyone can tell that people live there.
		if _may_be_home(piece.building):
			return "\nPEOPLE LIVE HERE, and may be inside"
	for index in cast.spell.kindling(cast):
		if _may_be_home(battle.fires.kindling.parts[index].piece.building):
			return "\nPEOPLE LIVE HERE, and may be inside"
	return ""


func _may_be_home(building: Building) -> bool:
	return building != null and building.called in Households.HOMES and _is_lived_in()


func _is_lived_in() -> bool:
	return battle.setup.hundred != null and battle.setup.hundred.kind not in [Hundred.Kind.WILD, Hundred.Kind.CASTLE]


## "Baker, 2 children" and so on.
static func names(units: Array[Unit]) -> String:
	var parts := PackedStringArray()
	var children := 0
	for unit in units:
		if unit.class_id == "child":
			children += 1
		else:
			parts.append(unit.title)
	if children:
		parts.append(Words.count(children, "child", "children").trim_prefix("1 "))
	return ", ".join(parts)


## Someone has been killed, and by whom.
func mourn(unit: Unit, by: Unit.Team) -> void:
	deaths[by] = deaths.get(by, 0) + 1
	battle.hud.say("%s has been killed by %s" % [unit.title if unit.class_id != "child" else "A child", "your squad" if by == Unit.Team.WIZARDS else "the enemy"])
	for villager in people:
		if villager.unit == unit and battle.setup.hundred:
			_dead.append(villager.number)
		elif villager.unit.alive:
			_rouse(villager)


## Has the place remember them.
func leave_marks() -> void:
	battle.setup.hundred.mourned.append_array(_dead)


## What is said of them when the battle is over.
func report() -> String:
	var lines := ""
	for by: Unit.Team in [Unit.Team.WIZARDS, Unit.Team.FOE]:
		if deaths.get(by, 0):
			lines += "\n%s killed by %s" % [Words.count(deaths[by], "villager"), "your squad. Their people will not forget it" if by == Unit.Team.WIZARDS else "the enemy"]
	if alarm() > 0.0:
		lines += "\nPeople here saw a spirit raised, and will tell the witchfinders"
	return lines

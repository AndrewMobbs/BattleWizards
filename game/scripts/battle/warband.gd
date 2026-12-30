class_name Warband
extends RefCounted
## How people fight together. At the start of their turn, those who are near each
## other weigh up what they are facing, and settle on one thing to do. A band
## with a leader is larger, keeps together better and goes for one wizard. What
## each of them does about it is up to Tactics, and creatures have a Pack.

enum Mood {
	## Go for them, all together.
	ATTACK,
	## Come closer, out of sight, until enough are near to attack.
	GATHER,
	## Stay near their posts, and let the wizards come.
	HOLD,
	## Get away to somewhere better, and stand together there.
	FALL_BACK,
}

## What makes somewhere good to rally: each metre from the wizards, each metre to go,
## being in view of one, and being beside a friend who hasn't joined in.
const RALLY_FAR := 0.3
const RALLY_EFFORT := 0.1
const RALLY_IN_VIEW := 2.0
const RALLY_FRIENDS := 1.5
## What makes a wizard worth going for all together: each metre away costs, and it
## counts to be in sight, hurt, within reach of each man, and far from each friend.
const MARK_DISTANCE := 0.1
const MARK_IN_SIGHT := 1.0
const MARK_HURT := 2.0
const MARK_IN_REACH := 0.3
const MARK_GUARDED := 0.4

var battle: Battle
var bands: Array[Company] = []
## Where those who came to attack the squad expect to find it, or INF.
var objective := Vector3.INF
## Gaps in the battlements that look out over the way in. See Muster.look_out.
var gaps: Array[Vector3] = []
## For how many turns each of them has put off attacking, and for how many more
## they are set on it, whatever the odds.
var _waited := {}
var _set_on_it := {}
var _last_mood := {}


class Company:
	var men: Array[Unit] = []
	## Whoever commands them, or null.
	var leader: Unit
	var mood := Mood.ATTACK
	## Whether they were doing something else last turn.
	var is_new_mood := false
	## The wizard they are after, or null.
	var mark: Unit
	## Where to make a stand after falling back, or INF.
	var rally := Vector3.INF
	var middle := Vector3.ZERO
	## How far it is on foot to the mark, or to where they expect to find somebody,
	## from everywhere.
	var way: NavField.Reach
	## On the march nobody goes nearer to it than this, so that the rest can keep up.
	var front := 0.0
	## Places that each of them will think of first, by unit.
	var places := {}


	## How far it is to walk from somewhere to the wizard they are after.
	func distance(node: int) -> float:
		return way.cost.get(node, Bands.BAND_FURTHEST) if way else 0.0


func _init(for_battle: Battle) -> void:
	battle = for_battle


## Whether somebody fights as one of a band. Creatures and spirits don't, and
## nor do the Foe's chosen, though they lead one.
func has_place_for(unit: Unit) -> bool:
	return battle.setup.tactics and not unit.is_creature and unit.chosen == null and unit.bound_to == null


## Whether the enemy live here or were set to guard it, and not to roam.
func is_guarding() -> bool:
	if battle.map.enemy_nerve() > 1.0:
		return true
	return battle.setup.hundred != null and battle.setup.hundred.kind == Hundred.Kind.TOWN and not (battle.setup.mission and battle.setup.mission.defending)


## Whether somebody stays up on the battlements, whatever the rest of their band do.
## They come down once most of the enemy are gone, or if their wall does.
func keeps_to_wall(man: Unit) -> bool:
	return man.on_wall and is_on_wall(man.global_position) and not man.ability(man.usual_attack()).get("melee", false) and not _are_few()


func is_on_wall(at: Vector3) -> bool:
	var building := battle.map.building_at(at)
	return building != null and Muster.is_lookout(building, at)


## Whether the enemy came here to attack the squad, and not the other way round.
func is_assault() -> bool:
	return battle.setup.tactics and (battle.setup.mission.defending if battle.setup.mission else battle.setup.hundred != null and battle.setup.hundred.holder == Faction.PLAYER)


## Sends the enemy against the squad from the first turn, if that is why they came.
func begin() -> void:
	if not is_assault():
		return
	var squad := battle.living(Unit.Team.WIZARDS)
	objective = squad[squad.size() / 2].global_position
	for foe in battle.living(Unit.Team.FOE):
		foe.alert = true
		foe.refresh_label()


## If they get there and find nobody, they search the place, and get warmer.
func _look_further() -> void:
	if objective == Vector3.INF or not battle.watch.known.is_empty():
		return
	if battle.living(Unit.Team.FOE).any(func(foe: Unit) -> bool: return foe.global_position.distance_to(objective) < Bands.CHIEF_CORNERED):
		var squad := battle.living(Unit.Team.WIZARDS)
		objective = squad[battle.rng.randi() % squad.size()].global_position


## Has every band decide what to do. It takes a few frames, and the picture goes
## on moving.
func confer() -> void:
	bands.clear()
	battle.sightlines.forget()
	if not battle.setup.tactics:
		return
	_look_further()
	_call_the_others()
	for men in in_companies():
		bands.append(_form(men))
	await _survey(bands)


## The band that somebody is in. Those who have only just woken or come to their
## senses join the nearest, or go it alone.
func band_of(unit: Unit) -> Company:
	for band in bands:
		if unit in band.men:
			return band
	for band in bands:
		if band.men.any(func(man: Unit) -> bool: return man.alive and man.global_position.distance_to(unit.global_position) < Bands.BAND_LINK):
			band.men.append(unit)
			return band
	var alone: Array[Unit] = [unit]
	var band := _form(alone)
	bands.append(band)
	await _survey([band] as Array[Company])
	return band


## The orders that a leader gives, or nothing if they haven't changed.
func orders(leader: Unit) -> String:
	for band in bands:
		if band.leader == leader and band.is_new_mood:
			match band.mood:
				Mood.FALL_BACK: return "Fall back! Keep together!"
				Mood.GATHER: return "Wait for the rest!"
				Mood.HOLD: return "Hold your ground!"
	return ""


## Whoever the leader's band is after, or null.
func mark_of(leader: Unit) -> Unit:
	for band in bands:
		if band.leader == leader and band.mark in battle.watch.exposed:
			return band.mark
	return null


## Anyone who knows that there is a fight shouts to those who don't.
func _call_the_others() -> void:
	for foe in battle.living(Unit.Team.FOE):
		if foe.alert and not foe.is_creature:
			var leads := battle.watch.leads(foe)
			if not leads.is_empty():
				battle.watch.noise(foe.global_position, Senses.SHOUT, leads[0])


## Everyone who can fight, in groups that are near enough to act as one. A
## leader's voice carries further than theirs.
func in_companies() -> Array[Array]:
	var left := battle.real(Unit.Team.FOE).filter(func(foe: Unit) -> bool:
		return foe.alert and not foe.is_creature and not foe.nerve.broken and not foe.leaving and not battle.siege.guns.serves(foe))
	var companies: Array[Array] = []
	while not left.is_empty():
		var men: Array[Unit] = [left.pop_back()]
		var i := 0
		while i < men.size():
			for other: Unit in left.duplicate():
				var reach := Nerve.CHIEF_SHOUT if men[i].is_chief or other.is_chief else Bands.BAND_LINK
				if men[i].global_position.distance_to(other.global_position) < reach * minf(_togetherness(men[i]), _togetherness(other)):
					men.append(other)
					left.erase(other)
			i += 1
		companies.append(men)
	return companies


static func _togetherness(man: Unit) -> float:
	return Bands.TEMPERS.get(man.temper, {}).get("together", 1.0)


func _form(men: Array[Unit]) -> Company:
	var band := Company.new()
	band.men = men
	for man in men:
		band.middle += man.global_position / men.size()
		if man.is_chief and (band.leader == null or man.chosen):
			band.leader = man
	band.mark = _choose_mark(band)
	band.mood = _choose_mood(band)
	band.is_new_mood = men.any(func(man: Unit) -> bool: return _last_mood.get(man, Mood.ATTACK) != band.mood)
	for man in men:
		_last_mood[man] = band.mood
	return band


## Wizards who matter to a band: those they know of who are near any of them.
func _facing(band: Company) -> Array[Unit]:
	var near: Array[Unit] = []
	for wizard: Unit in battle.watch.known:
		var at: Vector3 = battle.watch.known[wizard]
		if wizard.alive and band.men.any(func(man: Unit) -> bool: return man.global_position.distance_to(at) < Senses.SIGHT):
			near.append(wizard)
	return near


## With a leader they all go for whoever is nearest to most of them, hurt, and
## far from any friend. Without one it is only whoever is nearest.
func _choose_mark(band: Company) -> Unit:
	var best: Unit = null
	var most := -INF
	for wizard: Unit in battle.watch.known:
		if not wizard.alive:
			continue
		var at: Vector3 = battle.watch.known[wizard]
		var score := -band.middle.distance_to(at) * MARK_DISTANCE
		if band.leader:
			score += MARK_IN_SIGHT if wizard in battle.watch.exposed else 0.0
			score += MARK_HURT * (1.0 - float(wizard.hp) / wizard.max_hp)
			for man in band.men:
				score += float(_can_strike(man, at)) * MARK_IN_REACH
			for other: Unit in battle.watch.known:
				if other != wizard and at.distance_to(battle.watch.known[other]) < Bands.PACK_ALONE:
					score -= MARK_GUARDED
		if score > most:
			most = score
			best = wizard
	return best


## Whether somebody could get at a place this turn, going by the straight line.
func _can_strike(man: Unit, at: Vector3) -> bool:
	var data := man.ability(man.usual_attack())
	var gap := man.global_position.distance_to(at)
	return gap < Pack.spring(man) if data.get("melee", false) else gap < data["range"] * 1.1


## How a band sees its chances: its own strength for each unit of the wizards'.
func odds(band: Company) -> float:
	var ours := 0.0
	for man in band.men:
		ours += (Bands.MIGHT_OF_CHOSEN if man.chosen else Bands.MIGHT_OF_CHIEF if man.is_chief else 1.0) * man.hp / man.max_hp * (0.5 if man.nerve.is_shaken() else 1.0)
	var theirs := 0.0
	for wizard in _facing(band):
		theirs += Bands.MIGHT_OF_WIZARD * wizard.hp / wizard.max_hp
	# Those whom magic troubles more think that there is more of it.
	theirs *= lerpf(1.0, _temper(band, "magic"), 0.5)
	return ours / theirs if theirs > 0.0 else INF


func _temper(band: Company, what: String) -> float:
	return band.men.reduce(func(sum: float, man: Unit) -> float: return sum + Bands.TEMPERS[man.temper][what], 0.0) / band.men.size()


func _choose_mood(band: Company) -> Mood:
	var guarding := is_guarding()
	if is_shut_out(band):
		# Nothing is won by waiting at a shut door, and those behind it are safe there.
		return Mood.HOLD if guarding else Mood.ATTACK
	if band.mark == null and not guarding:
		return Mood.ATTACK
	var patience: float = _temper(band, "patience") + (Bands.GUARDS_PATIENCE if guarding else 0.0)
	if band.leader == null:
		patience *= Bands.LEADERLESS
	var waited: int = band.men.map(func(man: Unit) -> int: return _waited.get(man, 0)).max()
	var settled: int = band.men.map(func(man: Unit) -> int: return _set_on_it.get(man, 0)).max()
	var mood := Mood.ATTACK
	if settled > 0:
		settled -= 1
	elif band.mark == null:
		# Something is wrong, but nobody knows where the wizards are. They stay and
		# watch for a while before they go looking, unless few of them are left.
		if waited < patience and not _are_few():
			mood = Mood.HOLD
		else:
			settled = Bands.BAND_COMMITTED
	elif waited >= patience:
		# They have waited long enough, and won't get a better chance.
		settled = Bands.BAND_COMMITTED
	elif odds(band) < _temper(band, "daring") * (Bands.GUARDS_DARING if guarding else 1.0):
		mood = Mood.FALL_BACK
	elif not _is_ready(band):
		mood = Mood.HOLD if guarding else Mood.GATHER if band.leader else Mood.ATTACK
	for man in band.men:
		_waited[man] = 0 if mood == Mood.ATTACK else waited + 1
		_set_on_it[man] = settled
	return mood


## Whether a shut door keeps most of a band from every wizard.
func is_shut_out(band: Company) -> bool:
	return band.men.filter(battle.siege.is_shut_out).size() * 2 > band.men.size()


## Whether most of the enemy are gone. Then nobody waits to be found.
func _are_few() -> bool:
	var side := battle.units.filter(func(unit: Unit) -> bool: return unit.team == Unit.Team.FOE)
	return battle.living(Unit.Team.FOE).size() <= side.size() * Nerve.LAST_FEW


## Whether enough of them could strike somebody at once, or a wizard is already
## among them.
func _is_ready(band: Company) -> bool:
	var places := _facing(band).map(func(wizard: Unit) -> Vector3: return battle.watch.known[wizard])
	if band.men.any(func(man: Unit) -> bool: return places.any(func(at: Vector3) -> bool: return man.global_position.distance_to(at) < Bands.CHIEF_CORNERED)):
		return true
	var near := band.men.filter(func(man: Unit) -> bool: return places.any(func(at: Vector3) -> bool: return _can_strike(man, at)))
	return near.size() >= band.men.size() * Bands.BAND_ENOUGH


## Works out the ways to everyone's mark and where each of them could go, all at
## once on other threads. What can be seen from there is looked at afterwards,
## while the first of them move.
func _survey(new_bands: Array[Company]) -> void:
	battle.sightlines.check()
	var under_way := {}
	for band in new_bands:
		if _goal(band) != Vector3.INF:
			under_way[band] = null
			_find_way(band, under_way)
			for man in band.men:
				if has_place_for(man):
					under_way[man] = null
					_find_places(man, under_way)
	while under_way.values().has(null):
		await battle.get_tree().process_frame
	var pacer := Pacer.new(battle.get_tree())
	for band in new_bands:
		if band not in under_way:
			continue
		band.way = under_way[band]
		band.front = _front(band)
		if band.mood == Mood.FALL_BACK:
			band.rally = await _choose_rally(band)
		for man in band.men:
			if pacer.is_due():
				await pacer.rest()
			if man in under_way:
				band.places[man] = Tactics.places(battle, man, band, under_way[man])
				battle.sightlines.look_ahead(band.places[man])


## Where a band is going: to the wizard they are after, or where they expect one.
func _goal(band: Company) -> Vector3:
	if is_shut_out(band) and battle.siege.target:
		return battle.siege.target.front()[0]
	return battle.watch.known[band.mark] if band.mark else objective


## As near as the slower half of them could get this turn.
func _front(band: Company) -> float:
	var left := band.men.map(func(man: Unit) -> float: return band.distance(battle.nav.node_at(man.global_position, 1.2)) - man.max_mp)
	left.sort()
	return maxf(0.0, left[left.size() / 2])


func _find_way(band: Company, found: Dictionary) -> void:
	found[band] = await battle.nav.flood_in_background(battle.get_tree(), _goal(band), Bands.BAND_FURTHEST, [] as Array[Vector3], battle.lingering.hot, Elements.FLAME_DREAD)


func _find_places(man: Unit, found: Dictionary) -> void:
	found[man] = await battle.routes(man, man.mp)


## Somewhere further from the wizards and out of their sight, that isn't far to
## go. Best of all is beside friends who haven't joined in yet.
func _choose_rally(band: Company) -> Vector3:
	const TRIES := 60
	var friends := battle.living(Unit.Team.FOE).filter(func(foe: Unit) -> bool: return foe not in band.men and not foe.nerve.broken and not foe.leaving)
	var near: Array[int] = []
	var pacer := Pacer.new(battle.get_tree())
	for node: int in band.way.cost:
		if pacer.is_due():
			await pacer.rest()
		if battle.nav.position_of(node).distance_to(band.middle) < Bands.BAND_RETREAT and battle.map.is_post(battle.nav.position_of(node)):
			near.append(node)
	var search := Search.new(battle, band.way, band.middle)
	var worth := func(node: int) -> float:
		var p := search.place(node)
		var score := minf(band.distance(node), Senses.SIGHT) * RALLY_FAR - p.distance_to(band.middle) * RALLY_EFFORT - battle.lingering.dread_at(p)
		for wizard: Unit in battle.watch.known:
			score -= battle.sightlines.shown(node, wizard) * RALLY_IN_VIEW
		for friend: Unit in friends:
			score += maxf(0.0, 1.0 - p.distance_to(friend.global_position) / Nerve.CHIEF_SHOUT) * RALLY_FRIENDS
		return score
	return search.place(maxi(Search.HERE, await search.best(search.some(TRIES, near), worth)))

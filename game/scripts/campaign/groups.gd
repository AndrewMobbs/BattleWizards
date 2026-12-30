class_name Groups
extends RefCounted
## The college's groups of wizards on the county map: who is in each, where it can
## go, and whether it must fight where it stands. The player gives orders to one of
## them at a time.

## How many a new group has if there is anyone to choose from, and at most.
const PARTY := 6
const MOST_IN_PARTY := 8
## Hundreds a group can cross in a week, through friendly country. Where the
## people would sooner see them hanged, or serve the Foe, each takes two steps.
const STEPS := 3
## Going through a hidden door takes a group's whole week.
const DOOR_STEPS := STEPS


## Every group, and the one that the player is giving orders to, if there is one.
var all: Array[Band] = []
var band: Band
## Who is in that group, where it is, and how far it can still go this week.
var party: Array[Wizard]:
	get:
		# A bare [] here would not count as a list of wizards to whoever is given it.
		var nobody: Array[Wizard] = []
		return band.wizards if band else nobody
var squad_at: int:
	get:
		return band.at if band else realm.home
	set(value):
		band.at = value
var steps: int:
	get:
		return band.steps if band else 0
	set(value):
		if band:
			band.steps = value
## Not a plain reference, as the realm holds this too and neither would ever be freed.
var _realm: WeakRef
var realm: Realm:
	get:
		return _realm.get_ref()


func _init(of: Realm) -> void:
	_realm = weakref(of)


## Hundreds the group can still get to this week, and how many steps to each. It
## can enter a hundred that the Foe or the witchfinders hold, but not pass
## through one, and can't stop where another group is, except at the college. It
## doesn't go where its light would shelter fewer of them than there are, unless
## that is still better than where it is.
func in_range() -> Dictionary:
	if band == null:
		return {}
	var reach := _marches()
	var far := realm.far_from(realm.lamps())
	for at: int in reach.keys():
		var light := Realm.light_after(far[at])
		if at != squad_at and party.size() > light and light <= Realm.light_after(far[squad_at]):
			reach.erase(at)
	for other in all:
		if other != band and other.at != realm.home:
			reach.erase(other.at)
	return reach


func _marches() -> Dictionary:
	var reach := {squad_at: 0}
	var queue: Array[int] = [squad_at]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		if at != squad_at and realm.is_hostile(at):
			continue
		var ways := {}
		if realm.is_door(at):
			for door: int in realm.doors():
				ways[door] = DOOR_STEPS
		for near in Atlas.borders[at]:
			ways[near] = realm.toll(near)
		for near: int in ways:
			var cost: int = reach[at] + ways[near]
			if cost <= steps and cost < reach.get(near, 99):
				reach[near] = cost
				queue.append(near)
	return reach


## Whether the group is only kept out of a hundred by its light.
func is_too_dark(hundred: int) -> bool:
	return band != null and hundred not in in_range() and hundred in _marches() and party.size() > realm.light_at(hundred)


func march(to: int) -> bool:
	var reach := in_range()
	if to == squad_at or to not in reach or party.is_empty() or not realm.questions.is_empty() or realm.ending:
		return false
	steps -= reach[to]
	squad_at = to
	put_to_bed(band)
	return true


## Leaves those in a coma at the college, where they begin to recover.
func put_to_bed(who: Band) -> void:
	if who.at != realm.home:
		return
	for wizard in who.carried():
		who.wizards.erase(wizard)
		realm.tell("%s is home, and in the college's care" % wizard.title)
	drop_empty()


## The player gives orders to this one from now on.
func turn_to(who: Band) -> void:
	band = who


## The group in a hundred, or null. At the college there may be several, and
## the one with the player's attention comes first.
func band_at(hundred: int) -> Band:
	if band and band.at == hundred:
		return band
	for other in all:
		if other.at == hundred:
			return other
	return null


func band_of(wizard: Wizard) -> Band:
	for each in all:
		if wizard in each.wizards:
			return each
	return null


## Everyone at the college who isn't in a group.
func at_college() -> Array[Wizard]:
	return realm.wizards.filter(func(wizard: Wizard) -> bool: return band_of(wizard) == null)


## Groups are only made and changed at the college.
func can_change_party() -> bool:
	return band != null and squad_at == realm.home


## Makes a group of those who are at the college and fit, and turns to it.
func form_band() -> bool:
	if realm.fit(at_college()).is_empty() or realm.ending:
		return false
	drop_empty()
	band = Band.new()
	band.at = realm.home
	all.append(band)
	muster()
	return true


## Sends the group's wizards back to their rooms.
func disband() -> void:
	if can_change_party():
		party.clear()
		drop_empty()


func drop_empty() -> void:
	all = all.filter(func(each: Band) -> bool: return not each.wizards.is_empty())
	if band not in all:
		band = all[0] if not all.is_empty() else null


## Fills the group with the first wizards who are fit, one of each kind before
## a second. Those who are studying or making something are left to it, unless the
## college is attacked and there is nobody else.
func muster() -> void:
	if not can_change_party():
		return
	party.clear()
	var ready := realm.fit(at_college()).filter(func(wizard: Wizard) -> bool: return not wizard.has_work())
	if ready.is_empty() and realm.is_threatened(realm.home):
		ready = realm.fit(at_college())
	for second in [false, true]:
		for wizard: Wizard in ready:
			if party.size() < PARTY and wizard not in party and (second or not party.any(func(other: Wizard) -> bool: return other.class_id == wizard.class_id)):
				party.append(wizard)


func swap(wizard: Wizard) -> void:
	if not can_change_party():
		return
	if wizard in party:
		party.erase(wizard)
	elif party.size() < MOST_IN_PARTY and wizard.is_fit() and band_of(wizard) == null:
		party.append(wizard)


func can_attack() -> bool:
	return realm.holder(squad_at) != Faction.PLAYER and steps > 0 and not realm.fit(party).is_empty() and realm.questions.is_empty() and not realm.ending


func can_hunt() -> bool:
	return band != null and ChosenPlans.quarry(realm, squad_at) != null and steps > 0 and not realm.fit(party).is_empty() and not must_defend() and realm.questions.is_empty() and not realm.ending


## To friendly ground next door that no other group is on, or home if there is none.
func fall_back(who: Band) -> void:
	var free := Array(Atlas.borders[who.at]).filter(func(near: int) -> bool: return near == realm.home or (band_at(near) == null or band_at(near) == who))
	for near: int in free:
		if realm.holder(near) == Faction.PLAYER:
			who.at = near
			return
	for near: int in free:
		if not realm.is_hostile(near):
			who.at = near
			return
	who.at = realm.home


## Whether an attack is about to fall on the group, which must fight it first.
func must_defend() -> bool:
	return _is_attacked(band)


func _is_attacked(who: Band) -> bool:
	return who != null and realm.is_threatened(who.at) and realm.holder(who.at) == Faction.PLAYER and not realm.fit(who.wizards).is_empty()


## Where the group can get away to from an attack: the nearest friendly hundred,
## or else a neutral one, that isn't about to be attacked too. -1 if there is
## none. Those with someone to carry home go to the college if it is as near.
## Nobody abandons the college.
func refuge() -> int:
	if band == null or squad_at == realm.home:
		return -1
	var near: Array = Array(Atlas.borders[squad_at])
	if realm.is_door(squad_at) and steps >= DOOR_STEPS:
		near.append_array(realm.doors())
	near = near.filter(func(at: int) -> bool:
		return at == realm.home or at != squad_at and band_at(at) == null and not realm.is_hostile(at) and not realm.is_threatened(at) and party.size() <= maxi(realm.light_at(at), realm.light_at(squad_at)))
	if realm.home in near and not band.carried().is_empty():
		return realm.home
	for wanted: Callable in [func(at: int) -> bool: return realm.holder(at) == Faction.PLAYER, func(_at: int) -> bool: return true]:
		var fitting := near.filter(wanted)
		if not fitting.is_empty():
			return fitting[0]
	return -1


## Gets away from an attack on the group, with those it carries, and leaves the
## garrison to meet it alone. It takes the rest of the week.
func retreat() -> bool:
	var to := refuge()
	if not must_defend() or to < 0 or not realm.questions.is_empty() or realm.ending:
		return false
	realm.tell("%s leaves %s to its garrison, and falls back to %s" % [band.title(), Atlas.name_of(squad_at), Atlas.name_of(to)])
	squad_at = to
	steps = 0
	put_to_bed(band)
	return true


## A group that must fight before the week can end, or null.
func attacked_band() -> Band:
	for each in all:
		if _is_attacked(each):
			return band if must_defend() else each
	return null


## Whether the college is about to be attacked with nobody but idle wizards in it.
func must_form_band() -> bool:
	return realm.is_threatened(realm.home) and realm.holder(realm.home) == Faction.PLAYER and not realm.fit(at_college()).is_empty() \
			and not all.any(func(each: Band) -> bool: return each.at == realm.home and _is_attacked(each))


## Whether every group has made its move, so that nothing is forgotten if the
## week ends now.
func is_week_done() -> bool:
	if realm.ending or not realm.questions.is_empty() or attacked_band() or must_form_band():
		return false
	if all.is_empty():
		return realm.fit(at_college()).all(func(wizard: Wizard) -> bool: return wizard.has_work())
	return all.all(_has_moved)


## Whether a group has marched or acted this week, or has nothing it can do. One
## that could still attack where it stands hasn't finished.
func _has_moved(who: Band) -> bool:
	if who.steps <= 0:
		return true
	var able := not realm.fit(who.wizards).is_empty()
	if able and realm.holder(who.at) != Faction.PLAYER:
		return false
	if who.steps < STEPS or not able and who.at == realm.home:
		return true
	var was := band
	band = who
	var stuck := in_range().size() <= 1
	band = was
	return stuck

class_name ChosenPlans
extends RefCounted
## What the Foe's chosen are doing, and what they decide to do each week. They
## go about the county map on foot, as the college's groups do, so whatever they
## decide on has to wait until they get there.

## The most of the Foe's chosen who can stand each other's company.
const TOGETHER := 3
## How near a group must come to the Foe's land to bring them home, and how near
## they must be to be seen.
const ALARM := 2
## The steps they can take in a week, what it costs them to enter a hundred that
## the college or the witchfinders hold, and how many steps away they can be and
## still be called home.
const STEPS := 3
const HOSTILE_STEPS := 2
const CALL := 6
## The week that the first of them goes out to work in the counties, the most
## who do so at once, the corruption they add each week, and what it takes to
## raise a hundred.
const FIRST_WORK := 3
const WORKERS := 2
const CORRUPTING := 4.5
const RIPE := 35.0
## Enemies with one of them when they are found at it.
const ESCORT := 5
## Days they need to get over losing all their health.
const REST := 35.0


static func living(realm: Realm) -> Array[Chosen]:
	return realm.chosen.filter(func(who: Chosen) -> bool: return not who.dead)


## Those to be met in one of the Foe's hundreds: its guards, and any who are
## passing through.
static func guarding(realm: Realm, hundred: int) -> Array[Chosen]:
	return living(realm).filter(func(who: Chosen) -> bool: return who.at == hundred and (who.errand == Chosen.Errand.GUARD or who.is_travelling()))


## Who leads the Foe's attack on a hundred, or null.
static func leader_against(realm: Realm, hundred: int) -> Chosen:
	for who in living(realm):
		if who.at == hundred and who.errand == Chosen.Errand.LEAD:
			return who
	return null


## Whether the college knows where one of them is: at the head of an attack, near
## a group, where it rules, or wherever a report has placed them.
static func is_seen(realm: Realm, who: Chosen) -> bool:
	if who.dead or who.at < 0:
		return false
	return who.errand == Chosen.Errand.LEAD or who.sighted == who.at or realm.is_near(who.at)


## One of them at work in the hundred where the group is, or passing through it,
## or null. On the Foe's own land they are met by attacking it.
static func quarry(realm: Realm) -> Chosen:
	if realm.band == null or realm.holder(realm.squad_at) == Faction.FOE:
		return null
	for who in living(realm):
		if who.at == realm.squad_at and who.errand != Chosen.Errand.LEAD:
			return who
	return null


## What becomes of those who were in a battle.
static func judge(realm: Realm, who_came: Array[Chosen], victory: bool, servants: Dictionary) -> void:
	for who in who_came:
		var after: Outcome.Parting = servants.get(who, Outcome.Parting.new())
		if not who.met:
			who.met = true
			Reports.record(realm, "The college library", "%s. %s" % [who.title, who.story], -1, "story", who.title)
		if after.dead:
			who.dead = true
			realm.chronicle_deed("slain", realm.squad_at, who.title)
			Annals.record(realm, "slain", realm.squad_at, {"who": who.title})
			who.at = -1
			realm.tell("%s is dead" % who.title)
			var treasure := realm.unfound() if victory else ""
			if treasure:
				realm.found.append(treasure)
				realm.store.append(treasure)
				realm.tell("They were carrying an artefact: %s" % Items.of(treasure)["name"])
		elif victory:
			who.recovery = REST * (1.0 - after.health)
			who.hide()
			realm.tell("%s has got away" % who.title)
		else:
			who.recovery = REST * maxf(0.0, 0.7 - after.health)
			who.rise()
			realm.tell("%s will remember this" % who.title)


## Those who were in a hundred that the Foe has lost slip away.
static func scatter(realm: Realm) -> void:
	for who in living(realm):
		if who.at >= 0 and not who.is_travelling() and (who.errand == Chosen.Errand.GUARD and realm.holder(who.at) != Faction.FOE or who.errand == Chosen.Errand.WORK and realm.holder(who.at) == Faction.FOE):
			who.hide()


## Each week they heal, and those at work in a county turn it a little further.
## Once it is ripe, they raise a hundred of it for the Foe.
static func work(realm: Realm) -> void:
	for who in living(realm):
		who.recovery = maxf(0.0, who.recovery - 7.0)
		if who.errand == Chosen.Errand.WORK and not who.is_travelling():
			realm.counties[Atlas.county_of(who.at)].darken(CORRUPTING)
			Allegiance.sway(realm.hundreds[who.at].support, Faction.FOE, Allegiance.WHISPERS)


## Decides what each of them does in the coming week, and moves those who have
## somewhere to go.
static func plan(realm: Realm) -> void:
	var land := range(realm.hundreds.size()).filter(func(i: int) -> bool: return realm.holder(i) == Faction.FOE)
	var ready := living(realm).filter(func(who: Chosen) -> bool: return who.is_fit())
	for who in living(realm):
		if not who.is_fit():
			who.hide()
	if land.is_empty():
		_come_back(realm)
		return
	var post := _post_to_guard(realm, land)
	var in_danger := post[1] as bool
	for who: Chosen in ready:
		if who.at < 0:
			who.go(Chosen.Errand.GUARD, _way_out(realm, who, post[0]))
	ready.sort_custom(func(a: Chosen, b: Chosen) -> bool: return a.level > b.level)
	var roads := _roads_to(realm, post[0])
	if in_danger:
		# Whoever is nearest comes home first.
		ready.sort_custom(func(a: Chosen, b: Chosen) -> bool: return roads.get(a.at, INF) < roads.get(b.at, INF))
	var guards := 0
	# How many are to be in each of the Foe's hundreds.
	var posted := {}
	for who: Chosen in ready:
		if in_danger and guards < TOGETHER and roads.get(who.at, INF) <= CALL:
			_send(realm, who, Chosen.Errand.GUARD, post[0])
			guards += 1
			continue
		if who.errand == Chosen.Errand.WORK and _can_go_on(realm, who):
			if who.is_travelling():
				_send(realm, who, Chosen.Errand.WORK, who.bound)
			elif realm.counties[Atlas.county_of(who.at)].corruption >= RIPE and realm.held_by(Faction.FOE, Atlas.county_of(who.at)) == 0:
				realm.threats.append({"by": Faction.FOE, "at": who.at})
				realm.tell("%s has turned part of %s, and will raise it for the Foe" % [who.title if who.met else "One of the Foe's wizards", Atlas.COUNTIES[Atlas.county_of(who.at)]["name"]])
				Annals.record(realm, "turned", who.at)
				who.go(Chosen.Errand.LEAD, who.at)
			continue
		# They only lead what they can reach in time.
		var fights := realm.threats.filter(func(threat: Dictionary) -> bool: return threat["by"] == Faction.FOE and leader_against(realm, threat["at"]) == null and _after_a_week(realm, who.at, threat["at"]) == threat["at"])
		var place := _place_to_work(realm, who) if realm.week >= FIRST_WORK else -1
		var workers := ready.filter(func(other: Chosen) -> bool: return other != who and other.errand == Chosen.Errand.WORK).size()
		var room := land.filter(func(i: int) -> bool: return posted.get(i, 0) + (guards if i == post[0] else 0) < TOGETHER)
		if not fights.is_empty():
			who.go(Chosen.Errand.LEAD, fights[0]["at"])
		elif guards > 0 and place >= 0 and workers < WORKERS:
			_send(realm, who, Chosen.Errand.WORK, place)
		elif guards == 0:
			_send(realm, who, Chosen.Errand.GUARD, post[0])
			guards += 1
		elif room.is_empty():
			who.hide()
		else:
			var to: int = who.bound if who.errand == Chosen.Errand.GUARD and who.bound in room else room[realm.rng.randi() % room.size()]
			_send(realm, who, Chosen.Errand.GUARD, to)
			posted[to] = posted.get(to, 0) + 1


# --- The road ---

## What it costs one of them to enter a hundred.
static func _toll(realm: Realm, hundred: int) -> int:
	return HOSTILE_STEPS if realm.holder(hundred) in [Faction.PLAYER, Faction.WITCHFINDERS] else 1


## Whether they go round a hundred: the college's own, and any where a group is.
static func _is_shut(realm: Realm, hundred: int) -> bool:
	return hundred == realm.home or realm.band_at(hundred) != null


## Steps to a hundred from everywhere that they can reach it from.
static func _roads_to(realm: Realm, to: int) -> Dictionary:
	var far := {to: 0}
	var queue: Array[int] = [to]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		if at != to and _is_shut(realm, at):
			continue
		var steps: int = far[at] + _toll(realm, at)
		for near in Atlas.borders[at]:
			if steps < far.get(near, INF):
				far[near] = steps
				queue.append(near)
	return far


## Where a week on the road from one hundred to another gets them.
static func _after_a_week(realm: Realm, from: int, to: int) -> int:
	var far := _roads_to(realm, to)
	var at := from
	var left := STEPS
	while at != to:
		var next := -1
		var least := INF
		for near in Atlas.borders[at]:
			if near in far and (near == to or not _is_shut(realm, near)) and far[near] + _toll(realm, near) < least:
				next = near
				least = far[near] + _toll(realm, near)
		if next < 0 or _toll(realm, next) > left:
			break
		left -= _toll(realm, next)
		at = next
	return at


## Sets one of them on the road to do something, or further along it.
static func _send(realm: Realm, who: Chosen, to_do: Chosen.Errand, to: int) -> void:
	who.go(to_do, _after_a_week(realm, who.at, to), to)


## Where one who has been in hiding comes out: where they went to ground, or as
## near to it as the college's groups allow.
static func _way_out(realm: Realm, who: Chosen, otherwise: int) -> int:
	if who.refuge < 0:
		return otherwise
	var far := realm.far_from([who.refuge])
	for at: int in far:
		if not _is_shut(realm, at):
			return at
	return otherwise


## Whether there is still a use for one of them in the county they are working
## on, or on the way to.
static func _can_go_on(realm: Realm, who: Chosen) -> bool:
	if realm.is_threatened(who.goal()):
		return false
	return not who.is_travelling() or realm.held_by(Faction.FOE, Atlas.county_of(who.bound)) == 0


## Which of the Foe's hundreds most needs guarding, and whether a group is near.
static func _post_to_guard(realm: Realm, land: Array) -> Array:
	var castles := land.filter(func(i: int) -> bool: return Atlas.is_castle(i))
	if not realm.bands.is_empty():
		var far := realm.far_from(realm.bands.map(func(each: Band) -> int: return each.at))
		var near := land.filter(func(i: int) -> bool: return far[i] <= ALARM)
		near.sort_custom(func(a: int, b: int) -> bool: return far[a] < far[b])
		if not near.is_empty():
			var castle := Atlas.castle_of(Atlas.county_of(near[0]))
			return [castle if realm.holder(castle) == Faction.FOE else near[0], true]
	castles.sort_custom(func(a: int, b: int) -> bool: return realm.counties[Atlas.county_of(a)].corruption > realm.counties[Atlas.county_of(b)].corruption)
	return [castles[0] if not castles.is_empty() else land[0], false]


## Somewhere for one of them to corrupt that nobody is watching, in a county that
## none of the others is working on, or -1. They would sooner not go far.
static func _place_to_work(realm: Realm, who: Chosen) -> int:
	var far := realm.far_from(realm.bands.map(func(each: Band) -> int: return each.at) + [realm.home])
	var away := realm.far_from([who.at])
	var weights := {}
	for i in realm.hundreds.size():
		var county := Atlas.county_of(i)
		if realm.holder(i) == Faction.FOE or realm.held_by(Faction.FOE, county) > 0 or realm.hundreds[i].lair or Atlas.is_castle(i) or realm.is_threatened(i) or far[i] <= ALARM \
				or realm.chosen.any(func(other: Chosen) -> bool: return other != who and other.errand == Chosen.Errand.WORK and Atlas.county_of(other.goal()) == county):
			continue
		weights[i] = 1.0 + realm.people(county) * 0.3 + (100.0 - realm.consent(county)) * 0.02 + realm.counties[county].corruption * 0.04 + (Order.TEMPTING if Order.is_lawless(realm, i) else 0.0)
		weights[i] /= maxf(1.0, float(away[i]) / STEPS)
	return Dice.weighted(weights, realm.rng, -1)


## With no land left, those who live wait until all are well again. Then the
## nearest few make their way to one place, and come out into the open there with
## nowhere else to run. The others join them once there is land to stand on.
static func _come_back(realm: Realm) -> void:
	var left := living(realm)
	if left.is_empty():
		return
	if left.any(func(who: Chosen) -> bool: return not who.is_fit()):
		for who in left:
			who.hide()
		return
	var coming := left.filter(func(who: Chosen) -> bool: return who.errand == Chosen.Errand.HIDE and who.at >= 0)
	var place: int = coming[0].goal() if not coming.is_empty() else -1
	if place < 0 or not _can_rise(realm, place):
		place = _place_to_rise(realm, coming if not coming.is_empty() else left)
	if place < 0:
		return
	if coming.is_empty():
		var far := realm.far_from([place])
		for who in left:
			who.hide()
			who.go(Chosen.Errand.HIDE, _way_out(realm, who, place))
		left.sort_custom(func(a: Chosen, b: Chosen) -> bool: return far[a.at] < far[b.at])
		coming = left.slice(0, TOGETHER)
		for who in left.slice(TOGETHER):
			who.hide()
	for who: Chosen in coming:
		_send(realm, who, Chosen.Errand.HIDE, place)
	if coming.any(func(who: Chosen) -> bool: return who.is_travelling()):
		return
	var county := realm.counties[Atlas.county_of(place)]
	county.corruption = maxf(county.corruption, 60.0)
	realm.hundreds[place].holder = Faction.FOE
	realm.threats = realm.threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != place)
	realm.tell("The last of the Foe's wizards have come out into the open, and hold %s" % Atlas.name_of(place))
	for who: Chosen in coming:
		who.go(Chosen.Errand.GUARD, place)


static func _can_rise(realm: Realm, at: int) -> bool:
	return realm.holder(at) != Faction.FOE and not realm.hundreds[at].lair and not _is_shut(realm, at)


static func _place_to_rise(realm: Realm, who_comes: Array) -> int:
	var far := realm.far_from(who_comes.map(func(who: Chosen) -> int: return who.at if who.at >= 0 else who.refuge).filter(func(at: int) -> bool: return at >= 0))
	var best := -1
	var most := -INF
	for i in realm.hundreds.size():
		if not _can_rise(realm, i):
			continue
		var county := realm.counties[Atlas.county_of(i)]
		var worth: float = county.corruption - realm.consent(Atlas.county_of(i)) * 0.5 + realm.rng.randf() * 20.0 - far.get(i, 0) * 3.0
		if realm.holder(i) != Faction.NOBODY:
			# Only if there is nowhere else.
			worth -= 1000.0
		if worth > most:
			most = worth
			best = i
	return best

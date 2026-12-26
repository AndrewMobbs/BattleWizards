class_name ChosenPlans
extends RefCounted
## What the Foe's chosen are doing, and what they decide to do each week.

## The most of the Foe's chosen who can stand each other's company.
const TOGETHER := 3
## How near a group must come to the Foe's land to bring them home, and how near
## they must be to be seen.
const ALARM := 2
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


## Those on their feet in one of the Foe's hundreds.
static func guarding(realm: Realm, hundred: int) -> Array[Chosen]:
	return living(realm).filter(func(who: Chosen) -> bool: return who.at == hundred and who.errand == Chosen.Errand.GUARD)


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


## One of them at work in the hundred where the group is, or null.
static func quarry(realm: Realm) -> Chosen:
	for who in living(realm):
		if realm.band and who.at == realm.squad_at and who.errand == Chosen.Errand.WORK:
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
			who.at = -1
			realm.tell("%s is dead" % who.title)
			var treasure := realm.unfound() if victory else ""
			if treasure:
				realm.found.append(treasure)
				realm.store.append(treasure)
				realm.tell("They were carrying an artefact: %s" % Items.of(treasure)["name"])
		elif victory:
			who.recovery = REST * (1.0 - after.health)
			hide(realm, who)
			realm.tell("%s has got away" % who.title)
		else:
			who.recovery = REST * maxf(0.0, 0.7 - after.health)
			who.rise()
			realm.tell("%s will remember this" % who.title)


static func hide(realm: Realm, who: Chosen) -> void:
	who.at = -1
	who.sighted = -1
	who.errand = Chosen.Errand.HIDE


## Those who were in a hundred that the Foe has lost slip away.
static func scatter(realm: Realm) -> void:
	for who in living(realm):
		if who.at >= 0 and (who.errand == Chosen.Errand.GUARD and realm.holder(who.at) != Faction.FOE or who.errand == Chosen.Errand.WORK and realm.holder(who.at) == Faction.FOE):
			hide(realm, who)


## Each week they heal, and those at work in a county turn it a little further.
## Once it is ripe, they raise a hundred of it for the Foe.
static func work(realm: Realm) -> void:
	for who in living(realm):
		who.recovery = maxf(0.0, who.recovery - 7.0)
		if who.errand != Chosen.Errand.WORK:
			who.at = -1
			continue
		var county := realm.counties[Atlas.county_of(who.at)]
		county.darken(CORRUPTING)


## Decides what each of them does in the coming week.
static func plan(realm: Realm) -> void:
	var land := range(realm.hundreds.size()).filter(func(i: int) -> bool: return realm.holder(i) == Faction.FOE)
	var ready := living(realm).filter(func(who: Chosen) -> bool: return who.is_fit())
	for who in living(realm):
		if not who.is_fit():
			hide(realm, who)
	if land.is_empty():
		_come_back(realm)
		return
	var post := _post_to_guard(realm, land)
	var in_danger := post[1] as bool
	ready.sort_custom(func(a: Chosen, b: Chosen) -> bool: return a.level > b.level)
	if in_danger:
		# Whoever is nearest to hand comes home first.
		ready.sort_custom(func(a: Chosen, b: Chosen) -> bool: return int(a.errand == Chosen.Errand.WORK) < int(b.errand == Chosen.Errand.WORK))
	var guards := 0
	for who: Chosen in ready:
		if guards < (TOGETHER if in_danger else 0):
			send(realm, who, Chosen.Errand.GUARD, post[0])
			guards += 1
			continue
		if who.errand == Chosen.Errand.WORK and who.at >= 0 and not realm.is_threatened(who.at):
			if realm.counties[Atlas.county_of(who.at)].corruption >= RIPE and realm.held_by(Faction.FOE, Atlas.county_of(who.at)) == 0:
				realm.threats.append({"by": Faction.FOE, "at": who.at})
				realm.tell("%s has turned part of %s, and will raise it for the Foe" % [who.title if who.met else "One of the Foe's wizards", Atlas.COUNTIES[Atlas.county_of(who.at)]["name"]])
				send(realm, who, Chosen.Errand.LEAD, who.at)
			continue
		var fights := realm.threats.filter(func(threat: Dictionary) -> bool: return threat["by"] == Faction.FOE and leader_against(realm, threat["at"]) == null)
		var place := _place_to_work(realm) if realm.week >= FIRST_WORK else -1
		if not fights.is_empty():
			send(realm, who, Chosen.Errand.LEAD, fights[0]["at"])
		elif guards > 0 and place >= 0 and ready.filter(func(other: Chosen) -> bool: return other.errand == Chosen.Errand.WORK and other.at >= 0).size() < WORKERS:
			send(realm, who, Chosen.Errand.WORK, place)
		elif guards == 0:
			send(realm, who, Chosen.Errand.GUARD, post[0])
			guards += 1
		else:
			send(realm, who, Chosen.Errand.GUARD, land[realm.rng.randi() % land.size()])


static func send(realm: Realm, who: Chosen, errand: Chosen.Errand, at: int) -> void:
	if at != who.sighted:
		who.sighted = -1
	who.errand = errand
	who.at = at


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


## Somewhere to corrupt that nobody is watching, in a county that none of the
## others is working on, or -1.
static func _place_to_work(realm: Realm) -> int:
	var far := realm.far_from(realm.bands.map(func(each: Band) -> int: return each.at) + [realm.home])
	var weights := {}
	var total := 0.0
	for i in realm.hundreds.size():
		var county := Atlas.county_of(i)
		if realm.holder(i) == Faction.FOE or realm.held_by(Faction.FOE, county) > 0 or realm.hundreds[i].lair or Atlas.is_castle(i) or realm.is_threatened(i) or far[i] <= ALARM \
				or realm.chosen.any(func(who: Chosen) -> bool: return who.errand == Chosen.Errand.WORK and Atlas.county_of(who.at) == county):
			continue
		weights[i] = 1.0 + realm.people(county) * 0.3 + (100.0 - realm.counties[county].consent) * 0.02 + realm.counties[county].corruption * 0.04
		total += weights[i]
	var pick := realm.rng.randf() * total
	for i: int in weights:
		pick -= weights[i]
		if pick <= 0.0:
			return i
	return -1


## With no land left, those who live wait until all are well again. Then they
## come out into the open, in one or two places, with nowhere else to run.
static func _come_back(realm: Realm) -> void:
	var left := living(realm)
	for who in left:
		hide(realm, who)
	if left.is_empty() or left.any(func(who: Chosen) -> bool: return not who.is_fit()):
		return
	var from := -1
	for i in left.size():
		if i % TOGETHER == 0:
			from = _place_to_rise(realm)
			if from < 0:
				return
			var county := realm.counties[Atlas.county_of(from)]
			county.corruption = maxf(county.corruption, 60.0)
			realm.hundreds[from].holder = Faction.FOE
			realm.threats = realm.threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != from)
			realm.tell("The last of the Foe's realm.chosen have come out into the open, and hold %s" % Atlas.name_of(from))
		send(realm, left[i], Chosen.Errand.GUARD, from)


static func _place_to_rise(realm: Realm) -> int:
	var best := -1
	var most := -INF
	for i in realm.hundreds.size():
		if realm.holder(i) == Faction.FOE or i == realm.home or realm.hundreds[i].lair or realm.band_at(i):
			continue
		var county := realm.counties[Atlas.county_of(i)]
		var worth := county.corruption - county.consent * 0.5 + realm.rng.randf() * 20.0
		if realm.holder(i) != Faction.NOBODY:
			# Only if there is nowhere else.
			worth -= 1000.0
		if worth > most:
			most = worth
			best = i
	return best

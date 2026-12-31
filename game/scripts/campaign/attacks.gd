class_name Attacks
extends RefCounted
## Where the Foe and the witchfinders strike, and what comes of it when the squad
## isn't there.

## The witchfinders leave the college alone for this many weeks.
const GRACE := 8
## How likely a side is to go through with what it has plotted.
const RESOLVE := 0.75
## How much likelier an attack is to succeed with one of the Foe's chosen to
## lead it.
const LEADERSHIP := 0.15
## How much less likely it is to succeed for each point of hatred there.
const HATRED := 0.003
## And for each time that the college has paid for soldiers there.
const SOLDIERS := 0.12
## Chance that one of the chosen learns something from taking a hundred.
const CHANCE_TO_RISE := 0.25


## What becomes of the attacks that nobody has met.
static func resolve(realm: Realm) -> void:
	for threat: Dictionary in realm.threats.duplicate():
		var at: int = threat["at"]
		if realm.holder(at) == threat["by"] or realm.rng.randf() >= chance_to_fall(realm, at, threat["by"]):
			if realm.holder(at) == Faction.PLAYER:
				realm.tell("%s holds against %s" % [Atlas.name_of(at), Faction.name_of(threat["by"]).to_lower()])
			if realm.holder(at) != threat["by"]:
				Order.stir(realm.hundreds[at], Order.STOOD_FIRM)
				realm.record("held", at, {"by": threat["by"], "from": realm.holder(at)})
			continue
		if realm.holder(at) == Faction.PLAYER:
			realm.tell("%s falls to %s" % [Atlas.name_of(at), Faction.name_of(threat["by"]).to_lower()])
		var leader := ChosenPlans.leader_against(realm, at)
		if leader and threat["by"] == Faction.FOE and realm.rng.randf() < CHANCE_TO_RISE:
			leader.rise()
		Order.overrun(realm, at)
		var heir := falls_to(realm, at, threat["by"])
		Annals.record_fall(realm, at, threat["by"], realm.holder(at), heir == threat["by"])
		realm.take(at, heir)
	realm.threats.clear()


## Who holds a hundred once this side has beaten whoever held it. The witchfinders
## came to free it from magic, and only stay if enough of its people are for them.
static func falls_to(realm: Realm, at: int, by: Faction.Side) -> Faction.Side:
	if by == Faction.FOE:
		Allegiance.sway_county(realm, Atlas.county_of(at), Faction.WITCHFINDERS, Allegiance.ALARM)
		return Faction.FOE
	Allegiance.deliver(realm, at)
	return Faction.WITCHFINDERS if realm.hundreds[at].support[Faction.WITCHFINDERS] >= Allegiance.FOLLOWING else Faction.NOBODY


## Chance that a hundred falls to an attack that the squad doesn't meet.
static func chance_to_fall(realm: Realm, at: int, to: Faction.Side) -> float:
	var county := realm.counties[Atlas.county_of(at)]
	var chance := 0.0
	if to == Faction.FOE:
		# People who trust the college know the Foe for what it is.
		chance = 0.62 - 0.08 * realm.people(Atlas.county_of(at)) + county.corruption * 0.003 - realm.consent(Atlas.county_of(at)) * 0.002
		if realm.holder(at) == Faction.PLAYER:
			# Magical rule is a door that the Foe knows how to open.
			chance += 0.12
		if ChosenPlans.leader_against(realm, at):
			chance += LEADERSHIP
		if Order.is_lawless(realm, at):
			chance += Order.FOR_SALE
	elif realm.holder(at) == Faction.FOE:
		chance = 0.40 + 0.04 * realm.people(Atlas.county_of(at)) - county.corruption * 0.003
	else:
		chance = 0.45 - realm.consent(Atlas.county_of(at)) * 0.003
	# Nobody opens a gate to those who killed their neighbours.
	chance -= county.hatred.get(to, 0.0) * HATRED
	if Atlas.is_castle(at) or at == realm.home:
		chance -= 0.15
	return clampf(chance - county.guard * SOLDIERS * Dominion.share(realm), 0.05, 0.9)


## Each side picks its targets for the coming week, and word gets out.
static func plan(realm: Realm) -> void:
	_choose(realm, Faction.FOE, 1 + realm.ruled_by(Faction.FOE).size() / 4 + Dominion.provoked(realm))
	ChosenPlans.plan(realm)
	if realm.week >= GRACE:
		_choose(realm, Faction.WITCHFINDERS, 1 + (realm.ruled_by(Faction.NOBODY).size() + realm.ruled_by(Faction.WITCHFINDERS).size()) / 6 + Dominion.provoked(realm))
	realm.plots.clear()
	for side: Faction.Side in [Faction.FOE, Faction.WITCHFINDERS]:
		var at := _pick_target(realm, side) if side == Faction.FOE or realm.week + 1 >= GRACE else -1
		if at >= 0:
			realm.plots.append({"by": side, "at": at})


static func _choose(realm: Realm, side: Faction.Side, count: int) -> void:
	for plot in realm.plots:
		if plot["by"] == side and count > 0 and not realm.is_threatened(plot["at"]) and wants(realm, side, plot["at"]) and realm.rng.randf() < RESOLVE:
			realm.threaten(plot["at"], side)
			count -= 1
	for attack in count:
		var at := _pick_target(realm, side)
		if at >= 0:
			realm.threaten(at, side)


## Somewhere that a side would like to have and isn't attacking yet, or -1.
static func _pick_target(realm: Realm, side: Faction.Side) -> int:
	var weights := {}
	for i in realm.hundreds.size():
		if realm.is_threatened(i) or not wants(realm, side, i):
			continue
		var weight := chance_to_fall(realm, i, side)
		if side == Faction.FOE and realm.held_by(side, Atlas.county_of(i)) > 0:
			weight *= 2.5
		if side == Faction.WITCHFINDERS and realm.counties[Atlas.county_of(i)].ruler != realm.holder(i):
			weight *= 1.5
		weights[i] = weight
	return Dice.weighted(weights, realm.rng, -1)


## Whether a side would attack there. The Foe spreads from what it holds, and the
## witchfinders come for magic from anywhere that is free of it, and of monsters.
static func wants(realm: Realm, side: Faction.Side, at: int) -> bool:
	if side == Faction.FOE:
		return realm.holder(at) != Faction.FOE and Array(Atlas.borders[at]).any(func(near: int) -> bool: return realm.holder(near) == Faction.FOE)
	return Faction.is_magical(realm.holder(at)) and Array(Atlas.borders[at]).any(func(near: int) -> bool: return not Faction.is_magical(realm.holder(near)) and realm.creature_at(near) == "")

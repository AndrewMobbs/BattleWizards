extends SceneTree
## Plays whole campaigns by itself, without a window, to see which ways of winning
## the war work:
##   godot --headless --path game --script res://scripts/tools/campaigns.gd -- --plan=hold --games=100
## Battles are settled by Realm.odds. Add any of these after the `--`:
##   --plan=hold     take one county after another, rule each, and pay for soldiers
##                   there before going on to the next. Or `free`, which rules only
##                   those who would have it, and sets the rest free
##   --prowess=3.5   what a wizard is worth in a battle, against 1.7 in Realm
##   --games=100     how many to play, and --from=0 the first
##   --weeks=200     how long to follow each
##   --soldiers=2    how many times soldiers are paid for in a county, up to 3
##   --stop=12       how many counties to rule before turning on Blackwold
##   --rebels=pay    what rebels get: `pay` buys them off if there are riches, or else
##                   crushes them if that wouldn't lose the county. `free` lets them go
##   --study=no      whether wizards learn spells: `no`, or `resting` for only those who
##                   are at the college anyway, or `eager`, which brings the group home
##                   as soon as half of it could learn something
## Each game has a line of its own, and the last lines sum up how the games ended, how many counties the college ruled
## as time went by, how it lost them, and how the chance of losing one changed with
## the number that it ruled.

const EVERY := 25
## Numbers of counties ruled that are looked at together, by the least of each, and how
## many weeks later it is asked who has a county that was lost.
const BANDS := [1, 5, 7, 9]
const AFTER := 10
## The odds a group wants before it attacks, and what is left in the coffers.
const BOLD := 0.65
const RESERVE := 60
const PLENTY := 400
## Counties that the college rules when a second group is raised, and how many
## wizards there are by then.
const SECOND_AT := 3
const ONE_GROUP := 6
const TWO_GROUPS := 12

var realm: Realm
## The group that attacks, and the one that defends.
var spear: Band
var shield: Band
var _asked := {"plan": "hold", "prowess": "3.5", "games": "100", "from": "0", "weeks": "200", "soldiers": "2", "stop": "12", "rebels": "pay", "study": "no"}


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=")
		if parts.size() != 2 or parts[0] not in _asked:
			printerr("%s isn't something to ask for" % argument)
			quit(1)
			return
		_asked[parts[0]] = parts[1]
	var results: Array[Dictionary] = []
	for i in int(_asked["games"]):
		results.append(_play(int(_asked["from"]) + i))
		print(JSON.stringify(results[-1]))
	_sum_up(results)
	quit()


func _play(which: int) -> Dictionary:
	realm = Realm.create(which)
	realm.rate_wizards(float(_asked["prowess"]))
	spear = realm.groups.band
	shield = null
	var ruled := []
	var foes := []
	var content := []
	var best := {"levels": [], "spells": [], "at_books": 0}
	var most := 0
	# For each band, the weeks that counties were ruled, and how many were lost.
	var kept := {}
	var gone := {}
	# When each county was lost, and who had it a while later.
	var since := {}
	var heirs := {}
	while realm.ending == "" and realm.week < int(_asked["weeks"]):
		var before := realm.week
		var had := realm.ruled_by(Faction.PLAYER)
		_play_a_week()
		best["at_books"] += realm.wizards.filter(realm.college.is_studying).size()
		if realm.week == before and realm.ending == "":
			printerr("game %d is stuck in week %d" % [which, before])
			break
		var now := realm.ruled_by(Faction.PLAYER).size()
		most = maxi(most, now)
		var few: int = BANDS.filter(func(least: int) -> bool: return maxi(1, had.size()) >= least).max()
		kept[few] = kept.get(few, 0) + had.size()
		for county: int in had:
			if realm.counties[county].ruler != Faction.PLAYER:
				gone[few] = gone.get(few, 0) + 1
				since[county] = realm.week
		for county: int in since.keys():
			if realm.week >= since[county] + AFTER:
				var heir := Faction.name_of(realm.counties[county].ruler)
				heirs[heir] = heirs.get(heir, 0) + 1
				since.erase(county)
		if realm.week % EVERY == 0:
			ruled.append(now)
			foes.append(realm.ruled_by(Faction.FOE).size())
			best["levels"].append(_mean(_best_group().map(func(wizard: Wizard) -> int: return wizard.level)))
			best["spells"].append(_mean(_best_group().map(func(wizard: Wizard) -> int: return wizard.memorised.size())))
			content.append(realm.ruled_by(Faction.PLAYER).filter(func(county: int) -> bool: return Allegiance.unrest(realm, county) == 0.0).size())
	var lost := {}
	for entry in realm.annals:
		if entry.get("by", -1) == Faction.PLAYER and entry["what"] in ["broken", "rose"] or entry["what"] in ["left", "paid", "crushed", "darkened"]:
			lost[entry["what"]] = lost.get(entry["what"], 0) + 1
	var end := "won" if realm.won else "lost" if realm.ending else "going on"
	return {"end": end, "week": realm.week, "most": most, "last": realm.ruled_by(Faction.PLAYER).size(),
			"ruled": ruled, "foes": foes, "content": content, "events": lost, "kept": kept, "gone": gone, "heirs": heirs}.merged(best)


func _sum_up(results: Array[Dictionary]) -> void:
	print("%s, %s" % [_asked["plan"], _asked])
	for end: String in ["won", "lost", "going on"]:
		var those := results.filter(func(result: Dictionary) -> bool: return result["end"] == end)
		if not those.is_empty():
			var weeks := those.map(func(result: Dictionary) -> int: return result["week"])
			weeks.sort()
			var last := those.map(func(result: Dictionary) -> int: return result["last"])
			var many := last.filter(func(count: int) -> bool: return count >= Treaty.TOO_MANY).size()
			print("  %s: %d%%, in the middle by week %d, ruling %.1f counties at the end, and %d or more in %d games" % [
					end, roundi(100.0 * those.size() / results.size()), weeks[weeks.size() / 2], _mean(last), Treaty.TOO_MANY, many])
	print("  most counties ruled at once: %.1f" % _mean(results.map(func(result: Dictionary) -> int: return result["most"])))
	for i in int(_asked["weeks"]) / EVERY:
		var going := results.filter(func(result: Dictionary) -> bool: return result["ruled"].size() > i)
		if not going.is_empty():
			var counts := ["ruled", "content", "foes", "levels", "spells"].map(func(what: String) -> float: return _mean(going.map(func(result: Dictionary) -> float: return result[what][i])))
			print("  week %d: %d games, the college rules %.1f counties, of which %.1f are content, and the Foe %.1f. Its best six are at level %.1f with %.1f spells" % (
					[(i + 1) * EVERY, going.size()] + counts))
	print("  weeks that wizards spent learning, in each game: %.1f" % _mean(results.map(func(result: Dictionary) -> int: return result["at_books"])))
	var kept := _add_up(results, "kept")
	var gone := _add_up(results, "gone")
	for few: int in BANDS:
		if few in kept:
			print("  ruling %d or more: %.1f%% of its counties are lost in 10 weeks" % [few, 1000.0 * gone.get(few, 0.0) / kept[few]])
	for what: String in ["events", "heirs"]:
		var sum := _add_up(results, what)
		var told := sum.keys().map(func(each: String) -> String: return "%s %.1f" % [each, sum[each] / results.size()])
		print("  %s: %s" % ["in each game" if what == "events" else "who rules those lost, %d weeks later" % AFTER, ", ".join(told)])


## The most seasoned wizards, as many as make a group. Those found late would hide how
## far the others have come.
func _best_group() -> Array[Wizard]:
	var all: Array[Wizard] = realm.wizards.duplicate()
	all.sort_custom(func(a: Wizard, b: Wizard) -> bool: return a.level > b.level)
	return all.slice(0, Groups.PARTY)


static func _add_up(results: Array[Dictionary], what: String) -> Dictionary:
	var sum := {}
	for result in results:
		for each: Variant in result[what]:
			sum[each] = sum.get(each, 0.0) + result[what][each]
	return sum


static func _mean(numbers: Array) -> float:
	return numbers.reduce(func(so_far: float, number: float) -> float: return so_far + number, 0.0) / maxi(1, numbers.size())


# --- A week ---

func _play_a_week() -> void:
	_spend()
	_form_groups()
	for band in [spear, shield]:
		if band != null and band in realm.groups.all:
			realm.groups.turn_to(band)
			if band == spear:
				_advance()
			else:
				_stand_guard()
			_answer()
			if realm.ending:
				return
	while (realm.groups.attacked_band() or realm.groups.must_form_band()) and realm.ending == "":
		if realm.groups.attacked_band():
			realm.groups.turn_to(realm.groups.attacked_band())
			realm.settle_battle(realm.mission())
		else:
			realm.groups.form_band()
	_answer()
	realm.end_week()


## Wizards first, then soldiers, and then a second group.
func _spend() -> void:
	var ours := realm.ruled_by(Faction.PLAYER)
	if realm.wizards.size() < ONE_GROUP and realm.riches >= realm.college.recruit_cost() + RESERVE:
		realm.college.recruit()
	for county: int in ours:
		var spare := RESERVE if not _is_garrisoned(county) else PLENTY
		if realm.riches >= realm.guard_cost(county) + spare:
			realm.add_guard(county)
	# A gift before there is trouble, once there is plenty.
	for county: int in ours:
		if Allegiance.unrest(realm, county) > 0.0 and realm.riches >= realm.gift_cost(county) + PLENTY:
			realm.give_gift(county)
	var saves_up := ours.any(func(county: int) -> bool: return not _is_garrisoned(county))
	if ours.size() >= SECOND_AT and not saves_up and realm.wizards.size() < TWO_GROUPS and realm.riches >= realm.college.recruit_cost() + RESERVE:
		realm.college.recruit()


func _is_garrisoned(county: int) -> bool:
	return realm.counties[county].guard >= int(_asked["soldiers"])


func _form_groups() -> void:
	realm.groups.drop_empty()
	if spear not in realm.groups.all:
		spear = null
	if shield not in realm.groups.all:
		shield = null
	if _asked["study"] != "no":
		_send_to_books()
		# A group that they all left is gone.
		spear = spear if spear in realm.groups.all else null
		shield = shield if shield in realm.groups.all else null
	for band in [spear, shield]:
		if band != null and band.at == realm.home:
			realm.groups.turn_to(band)
			_top_up()
	if spear == null and _spare() >= 3 and realm.groups.form_band():
		spear = realm.groups.band
	elif shield == null and _spare() >= 4 and realm.groups.form_band():
		shield = realm.groups.band


## Whoever is at the college and has something to learn begins on it, unless the
## college is about to be attacked. The resting leave the group that they are in alone.
func _send_to_books() -> void:
	if realm.is_threatened(realm.home):
		return
	for wizard in realm.wizards:
		if realm.college.should_study(wizard) and (_asked["study"] == "eager" or realm.groups.band_of(wizard) == null or not wizard.is_fit()):
			realm.college.study(wizard, wizard.unknown_spells()[0])


## Whether enough of a group could learn something for it to be worth going home.
func _is_eager_to_learn(band: Band) -> bool:
	var ready := band.wizards.filter(func(wizard: Wizard) -> bool: return wizard.has_room_to_learn() and not wizard.unknown_spells().is_empty())
	return _asked["study"] == "eager" and ready.size() * 2 >= band.wizards.size()


## Those at the college who could go with a group.
func _idle() -> Array[Wizard]:
	return realm.fit(realm.groups.at_college()).filter(func(wizard: Wizard) -> bool: return _asked["study"] == "no" or not wizard.has_work())


func _spare() -> int:
	return _idle().size()


func _top_up() -> void:
	for wizard in realm.groups.band.wizards.duplicate():
		if not wizard.is_fit():
			realm.groups.swap(wizard)
	for wizard in _idle():
		if realm.groups.party.size() < Groups.PARTY:
			realm.groups.swap(wizard)


func _answer() -> void:
	while not realm.questions.is_empty() and realm.ending == "":
		var question: Dictionary = realm.questions[0]
		var county: int = question["county"]
		match question["what"]:
			"cleared", "rid":
				realm.settle_hundred(question["at"], _asked["plan"] == "hold" or _is_wanted(county))
			"rebels":
				_answer_rebels(county)
			_:
				realm.settle_county(county, _is_wanted(county))


## Whether the college means to rule a county once it has it.
func _is_wanted(county: int) -> bool:
	return _asked["plan"] == "hold" or Atlas.COUNTIES[county]["welcome"] >= 50


func _answer_rebels(county: int) -> void:
	if _asked["rebels"] == "pay":
		if realm.answer_rebels(county, "pay"):
			return
		if realm.counties[county].corruption + Realm.STAIN_OF_FORCE < Realm.LOST_TO_DARKNESS:
			realm.answer_rebels(county, "crush")
			return
	realm.answer_rebels(county, "free")


# --- The group that attacks ---

func _advance() -> void:
	var band := realm.groups.band
	if _is_worn_out(band):
		_go_towards(realm.home)
		return
	if realm.groups.can_hunt() and _dares(true, band.at):
		realm.settle_battle(realm.mission(true))
		return
	# It stays with a new conquest until there are soldiers to leave there.
	var unready := realm.ruled_by(Faction.PLAYER).filter(func(county: int) -> bool: return not _is_garrisoned(county))
	if _asked["plan"] == "hold" and not unready.is_empty():
		_stand_guard()
		return
	var target := _next_target()
	if target < 0:
		_stand_guard()
		return
	if not _dares(false, target):
		# It rests until its wounded are well again.
		if realm.is_hostile(band.at) or realm.holder(band.at) != Faction.PLAYER:
			_stand_guard()
		return
	if band.at != target:
		_go_towards(target)
	if band.at == target and not realm.ask_allegiance() and realm.groups.can_attack() and _dares(false, target):
		realm.settle_battle(realm.mission())


func _is_worn_out(band: Band) -> bool:
	return not band.carried().is_empty() or _is_eager_to_learn(band) or band.wizards.size() < 5 and _spare() > 0


func _dares(hunt: bool, at: int) -> bool:
	var band := realm.groups.band
	return realm.fit(band.wizards).size() >= 3 and _odds(band, hunt, at) >= BOLD


## The odds if a group were there. With `healed`, as they will be once everybody is well.
func _odds(band: Band, hunt: bool, at: int, healed := false) -> float:
	var was := band.at
	band.at = at
	var about := realm.mission(hunt)
	if healed:
		about.party = band.wizards
	band.at = was
	return realm.odds(about)


## Where to attack next, or -1: two hundreds that aren't towns, and then the castle, in
## the nearest county that the college wants. Blackwold is left until the end.
func _next_target() -> int:
	var far := realm.far_from([spear.at])
	var best := -1
	var least := INF
	for county in Atlas.COUNTIES.size():
		if not _is_to_be_taken(county):
			continue
		var at := _next_in(county)
		var cost: float = far[at] + realm.garrison(at) - 6.0 * realm.held_by(Faction.PLAYER, county) + (100.0 if county == Atlas.BLACKWOLD else 0.0)
		if _odds(spear, false, at, true) < BOLD:
			cost += 200.0
		if cost < least:
			least = cost
			best = at
	return best


func _is_to_be_taken(county: int) -> bool:
	if realm.counties[county].ruler == Faction.PLAYER:
		return false
	if county == Atlas.BLACKWOLD or realm.held_by(Faction.FOE, county) > 0:
		return true
	return _is_wanted(county) and realm.ruled_by(Faction.PLAYER).size() < int(_asked["stop"])


func _next_in(county: int) -> int:
	var places := Atlas.hundreds_of(county).filter(func(i: int) -> bool: return realm.holder(i) != Faction.PLAYER and not Atlas.is_castle(i))
	if realm.held_by(Faction.PLAYER, county) >= Realm.ENOUGH - 1 or places.is_empty():
		var castle := Atlas.castle_of(county)
		if realm.holder(castle) != Faction.PLAYER:
			return castle
	places.sort_custom(func(a: int, b: int) -> bool: return _trouble(a) < _trouble(b))
	return places[0]


func _trouble(at: int) -> int:
	return (-20 if realm.is_willing(at) else 0) + realm.garrison(at) * 10 + (50 if realm.hundreds[at].kind == Hundred.Kind.TOWN else 0) + (20 if realm.creature_at(at) else 0) + at % 6


# --- The group that defends ---

## Goes to whichever of the college's hundreds under attack matters most, or to
## the county with the fewest soldiers.
func _stand_guard() -> void:
	var band := realm.groups.band
	if _is_worn_out(band):
		_go_towards(realm.home)
		return
	if realm.groups.can_hunt() and _dares(true, band.at):
		realm.settle_battle(realm.mission(true))
		return
	var reach := realm.groups.in_range()
	var best := -1
	var most := 0.0
	for threat in realm.threats:
		var at: int = threat["at"]
		if realm.holder(at) != Faction.PLAYER or at not in reach or not _dares(false, at):
			continue
		var worth := Attacks.chance_to_fall(realm, at, threat["by"]) * (10.0 if at == realm.home else 3.0 if Atlas.is_castle(at) else 1.0)
		if worth > most:
			most = worth
			best = at
	if best >= 0:
		realm.groups.march(best)
		return
	var weakest := realm.ruled_by(Faction.PLAYER)
	# The college's own county first, if they are as well off as each other.
	var need := func(county: int) -> float: return realm.counties[county].guard - (0.5 if county == Atlas.county_of(realm.home) else 0.0)
	weakest.sort_custom(func(a: int, b: int) -> bool: return need.call(a) < need.call(b))
	if not weakest.is_empty():
		_go_towards(Atlas.castle_of(weakest[0]))


# --- The road ---

func _go_towards(to: int) -> void:
	var far := _roads_to(to)
	var reach := realm.groups.in_range()
	var here := realm.groups.squad_at
	var best := here
	for at: int in reach:
		if at != to and realm.is_hostile(at) or at not in far:
			continue
		if far[at] < far.get(best, INF) or far[at] == far.get(best, INF) and reach[at] < reach[best]:
			best = at
	if best != here:
		realm.groups.march(best)


## Steps to a hundred from everywhere. It only goes through those of an enemy where
## there is no way round.
func _roads_to(to: int) -> Dictionary:
	var far := {to: 0}
	var queue: Array[int] = [to]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		var steps: int = far[at] + realm.toll(at) + (6 if realm.is_hostile(at) and at != to else 0)
		var ways := {}
		for near in Atlas.borders[at]:
			ways[near] = steps
		if realm.is_door(at):
			for door: int in realm.doors():
				ways[door] = far[at] + Groups.DOOR_STEPS
		for near: int in ways:
			if ways[near] < far.get(near, INF):
				far[near] = ways[near]
				queue.append(near)
	return far

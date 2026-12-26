extends CampaignTest
## The land, groups, and getting about it.


## Everything that can be walked to from one hundred, within one county or all.
func _joined(from: int, county := -1) -> Array[int]:
	var found: Array[int] = [from]
	for at in found:
		for near in Atlas.borders[at]:
			if near not in found and (county < 0 or Atlas.county_of(near) == county):
				found.append(near)
	return found


func test_the_land() -> void:
	check(Atlas.cells.size() == 72 and realm.counties.size() == 12, "there are twelve counties of six hundreds")
	check(_joined(0).size() == 72, "every hundred can be reached")
	for county in 12:
		check(_joined(Atlas.castle_of(county), county).size() == 6, "%s is in one piece" % Atlas.COUNTIES[county]["name"])
	for i in 72:
		check(Atlas.hundred_at(Atlas.middles[i]) == i, "%s holds its own middle" % Atlas.name_of(i))
		for j in Atlas.borders[i]:
			check(i in Atlas.borders[j], "borders have two sides")
	var names := range(72).map(Atlas.name_of)
	for title: String in names:
		check(names.count(title) == 1, "only one place is called %s" % title)


func test_marching() -> void:
	var reach := realm.in_range()
	check(reach.values().max() == Realm.STEPS, "the squad has three steps")
	var far: int = reach.keys().filter(func(i: int) -> bool: return reach[i] == 3 and not realm.is_door(i))[0]
	check(realm.march(far) and realm.squad_at == far and realm.steps == 0, "which take it there")
	check(realm.in_range().size() == 1, "and then it can go no further")
	realm.end_week()
	# A wall of enemies stops it.
	for near in Atlas.borders[realm.squad_at]:
		realm.hundreds[near].holder = FOE
	check(realm.in_range().size() > 1 and realm.in_range().keys().all(func(i: int) -> bool: return i == realm.squad_at or i in Atlas.borders[realm.squad_at]), "enemies can be entered but not passed")


func test_groups() -> void:
	check(realm.wizards.size() == 6 and realm.bands.size() == 1 and realm.party.size() == 6, "six wizards start, in one group")
	check(not realm.form_band(), "which leaves nobody for another")
	realm = Realm.create(1, true)
	check(realm.wizards.size() == Realm.everyone() and realm.at_college().size() == Realm.everyone() - 6, "a test game has everyone")
	var first := realm.band
	for wizard in realm.at_college():
		realm.swap(wizard)
	check(realm.party.size() == Realm.MOST_IN_PARTY, "no more than eight go together")
	var near := Atlas.borders[realm.home][0]
	var other: int = Atlas.borders[realm.home][1]
	check(realm.march(near) and not realm.can_change_party(), "a group on the road stays as it is")
	check(realm.form_band() and realm.band != first and realm.squad_at == realm.home, "while another is made")
	check(not realm.party.any(func(wizard: Wizard) -> bool: return wizard in first.wizards), "of other people")
	check(near not in realm.in_range() and not realm.march(near), "two groups never share a hundred")
	check(other in realm.in_range() and realm.march(other), "but each goes its own way")
	check(first.steps == Realm.STEPS - 1 and realm.steps == Realm.STEPS - 1, "with its own steps")
	check(realm.band_at(near) == first and realm.band_at(other) == realm.band, "and can be found")
	var count := realm.mission().party.size() as int
	check(count == realm.party.size(), "everyone in a group fights")
	realm.band = first
	realm.march(realm.home)
	realm.disband()
	check(realm.bands.size() == 1 and first not in realm.bands, "a group ends where it began")
	# A ruled castle has a door to the college.
	realm.squad_at = Atlas.castle_of(0)
	realm.steps = Realm.STEPS
	check(realm.home in realm.in_range(), "a castle's door leads home")
	realm.steps = 3
	realm._give(6, YOU)
	check(Atlas.castle_of(6) in realm.in_range(), "or to another castle")


func test_groups_saved() -> void:
	const PATH := "user://test_groups.realm"
	realm = Realm.create(1, true)
	realm.march(Atlas.borders[realm.home][0])
	realm.form_band()
	realm.save(PATH)
	var again := Realm.load_from(PATH)
	check(again.bands.size() == 2 and again.band == again.bands[1] and again.bands[0].at == realm.bands[0].at and again.bands[0].steps == realm.bands[0].steps, "groups are saved")
	check(again.bands[0].wizards[0] in again.wizards and again.bands[0].wizards[0].title == realm.bands[0].wizards[0].title, "with their wizards")
	# As it was when there was only one.
	var file := FileAccess.open(PATH, FileAccess.READ)
	var data: Dictionary = file.get_var()
	for what: String in ["bands", "band", "known"]:
		data.erase(what)
	data.merge({"party": [2, 3], "squad_at": 14, "steps": 1})
	file = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_var(data)
	file.close()
	again = Realm.load_from(PATH)
	DirAccess.remove_absolute(PATH)
	check(again.bands.size() == 1 and again.squad_at == 14 and again.steps == 1 and again.party == [again.wizards[2], again.wizards[3]], "and older games have one")


func test_recruits() -> void:
	realm.riches = 100000
	for i in 30:
		realm.recruit()
	var titles := realm.wizards.map(func(wizard: Wizard) -> String: return wizard.title)
	check(realm.wizards.size() == 36 and "Oonagh" in titles and "Gudrun" in titles, "those who didn't start can be found")
	for name: String in Wizard.PEOPLE:
		check(titles.count(name) <= 1, "%s only once" % name)


func test_castle_doors() -> void:
	var castle: int = range(12).map(Atlas.castle_of).filter(func(at: int) -> bool: return realm.holder(at) != YOU and realm.light_at(at) < Realm.PARTY + 2)[0]
	var light := realm.light_at(castle)
	realm.threats.clear()
	realm.squad_at = castle
	check(realm.home not in realm.in_range(), "someone else's castle has no way home")
	realm.hundreds[castle].holder = YOU
	check(realm.is_door(castle) and realm.in_range().get(realm.home) == Realm.STEPS, "one that the college holds is a whole week from it")
	realm.steps = Realm.STEPS - 1
	check(realm.home not in realm.in_range(), "so nobody can walk there first")
	realm.steps = Realm.STEPS
	check(realm.light_at(castle) == light and not realm.has_lamp(castle), "but the lamp doesn't shine through")
	var hurt := realm.party[1]
	hurt.recovery = 80.0
	hurt.note = Wizard.COMA
	check(realm.march(realm.home) and realm.band_of(hurt) == null and realm.steps == 0, "the comatose can be brought home")
	realm.steps = Realm.STEPS
	check(castle in realm.in_range(), "and the others go back the week after")
	realm.counties[Atlas.county_of(castle)].ruler = YOU
	check(realm.light_at(castle) == 8 and realm.has_lamp(castle), "until the whole county is ruled")


func test_week_lights_up() -> void:
	realm.threats.clear()
	check(not realm.is_week_done(), "a group that hasn't moved may have been forgotten")
	var near: int = Array(Atlas.borders[realm.home]).filter(func(at: int) -> bool: return realm.holder(at) == YOU)[0]
	check(realm.march(near) and realm.steps > 0 and realm.is_week_done(), "one that has marched is where it was sent")
	var first := realm.band
	var second := Band.new()
	second.at = realm.home
	second.steps = Realm.STEPS
	second.wizards = [Wizard.create("magus", 2)] as Array[Wizard]
	realm.bands.append(second)
	check(not realm.is_week_done() and realm.band == first, "each group has to move")
	second.wizards[0].recovery = 9.0
	check(realm.is_week_done(), "but not one that is resting at the college")
	second.wizards[0].recovery = 0.0
	second.steps = 0
	check(realm.is_week_done(), "or that has no steps left")
	realm.hundreds[near].holder = NOBODY
	check(not realm.is_week_done(), "a group that could still attack hasn't finished")
	first.steps = 0
	check(realm.is_week_done(), "until it has")
	realm.threats = [{"by": FOE, "at": realm.home}] as Array[Dictionary]
	check(not realm.is_week_done(), "nor is the week over while a group is under attack")


func test_the_lamp() -> void:
	check([0, 3, 4, 5, 6, 8, 10, 40].map(Realm.light_after) == [8, 8, 7, 7, 6, 5, 4, 4], "the light is weaker further from the lamp")
	var palace := Atlas.castle_of(8)
	check(realm.light_at(realm.home) == 8 and realm.light_at(palace) == 5, "eight near home, and five at the Black Palace")
	realm._give(5, YOU)
	check(realm.light_at(palace) > 4, "but more with a door close by")
	realm = Realm.create(1)
	for county in realm.counties:
		county.consent = 100.0
	for i in 72:
		realm.hundreds[i].holder = NOBODY
	realm.squad_at = range(72).filter(func(i: int) -> bool: return realm.light_at(i) == 6)[0]
	var next: Array = Array(Atlas.borders[realm.squad_at]).filter(func(i: int) -> bool: return realm.light_at(i) == 5)
	while next.is_empty():
		realm.squad_at += 1
		next = Array(Atlas.borders[realm.squad_at]).filter(func(i: int) -> bool: return realm.light_at(i) == 5 and realm.light_at(realm.squad_at) == 6)
	check(realm.party.size() == 6 and not realm.mission().strained, "six can go as far as it shelters six")
	check(realm.is_too_dark(next[0]) and not realm.march(next[0]), "and no further")
	realm.party.pop_back()
	check(next[0] in realm.in_range(), "where five can")
	# If a door is lost behind them they can still turn back.
	realm.band.wizards.assign(realm.wizards)
	realm.squad_at = next[0]
	check(realm.mission().strained and not realm.in_range().keys().filter(func(i: int) -> bool: return realm.light_at(i) == 6).is_empty(), "too many for the light can still go back to where it is stronger")


func test_hostile_country() -> void:
	var near := Array(Atlas.borders[realm.home]).filter(func(i: int) -> bool: return realm.holder(i) == YOU)[0] as int
	check(realm.toll(near) == 1, "friends let you through")
	realm.hundreds[near].holder = NOBODY
	realm.counties[Atlas.county_of(near)].consent = 60.0
	check(realm.toll(near) == 1, "so do those who don't mind magic")
	realm.counties[Atlas.county_of(near)].consent = 20.0
	check(realm.toll(near) == 2 and realm.in_range()[near] == 2, "but others slow you down")
	realm.hundreds[near].holder = FOE
	check(realm.toll(near) == 2 and realm.march(near) and realm.steps == 1 and realm.can_attack(), "as the Foe does, though not too much to attack at once")

extends CampaignTest
## The creatures of the north and west, which take hundreds and come back when beaten.

const SEALSTRAND := 3
const DRUM_CASTLE := 12
const CAIRNHEAD := 13
const GLENSHIEL := 15
const NINE_SISTERS := 16


## The hounds of the Nine Sisters take Cairnhead, whoever holds it.
func _overrun(holder := NOBODY) -> void:
	realm.hundreds[CAIRNHEAD].holder = holder
	realm.hundreds[CAIRNHEAD].stalked = NINE_SISTERS
	Monsters.pass_week(realm)


func _win(at: int) -> void:
	realm.groups.squad_at = at
	realm.finish_battle(realm.mission(), Outcome.of(true))


func test_a_monster_takes_a_hundred() -> void:
	var next_door := realm.hundreds[GLENSHIEL - 1].order
	_overrun()
	check(realm.creature_at(CAIRNHEAD) == "cu_sith" and realm.creature_at(NINE_SISTERS) == "", "the hounds are there now, and not in their lair")
	check(realm.hundreds[CAIRNHEAD].order < Order.LAWLESS and not Order.is_lawless(realm, CAIRNHEAD), "nobody keeps the law, but no bandit would stay either")
	check(realm.hundreds[GLENSHIEL - 1].order < next_door, "and there is less of it next door")
	check("Overrun by the cù-sìth of the Nine Sisters" in Monsters.describe(realm, CAIRNHEAD), "the player is told whose they are")
	check(realm.annals[-1]["what"] == "overrun" and "overran Cairnhead" in realm.news[-1], "and that it happened")
	check(not realm.is_willing(CAIRNHEAD), "nobody there can declare for the college")
	realm.groups.squad_at = CAIRNHEAD
	check(realm.mission().creature == "cu_sith" and realm.mission().count >= Monsters.LEAST_IN_LAIR, "and they are who the squad meets")
	var order := realm.hundreds[CAIRNHEAD].order
	Order.pass_week(realm)
	check(realm.hundreds[CAIRNHEAD].order == order, "it doesn't mend while they are there")


func test_a_freed_hundred_chooses() -> void:
	_overrun()
	var found := realm.college.found.size()
	_win(CAIRNHEAD)
	check(realm.creature_at(CAIRNHEAD) == "" and realm.holder(CAIRNHEAD) == NOBODY and not Order.is_lawless(realm, CAIRNHEAD), "they can be driven out")
	check(realm.college.found.size() == found, "but their hoard is at home")
	check(realm.questions.size() == 1 and "monsters are gone" in Questions.text(realm, realm.questions[0]), "and the player says who keeps the law")
	Questions.answers(realm, realm.questions[0])[0].act.call()
	check(realm.holder(CAIRNHEAD) == YOU and realm.questions.is_empty(), "which may be the college")


func test_the_college_gets_its_own_back() -> void:
	_overrun(YOU)
	check(realm.holder(CAIRNHEAD) == NOBODY, "the college can lose a hundred to them")
	_win(CAIRNHEAD)
	check(realm.holder(CAIRNHEAD) == YOU and realm.questions.is_empty(), "and has it back without being asked")


func test_wizards_keep_them_away() -> void:
	realm.groups.squad_at = CAIRNHEAD
	_overrun()
	check(realm.creature_at(CAIRNHEAD) == "" and realm.creature_at(NINE_SISTERS) == "cu_sith", "they don't come where there is a group")
	check(realm.hundreds[CAIRNHEAD].stalked == -1 and "turned back" in realm.news[-1], "and the player knows why")


func test_the_beaten_come_back() -> void:
	_win(GLENSHIEL)
	check(realm.holder(GLENSHIEL) == YOU and realm.hundreds[GLENSHIEL].emptied and realm.college.found.has("kelpie_bridle"), "a lair can be taken, with its hoard")
	realm.take(GLENSHIEL, NOBODY)
	var weeks := 0
	while realm.creature_at(GLENSHIEL) == "" and weeks < 100:
		Monsters.pass_week(realm)
		weeks += 1
	check(weeks >= Monsters.REST.x and weeks <= Monsters.REST.y, "its creature is back after some months, and not before: %d weeks" % weeks)
	var found := realm.college.found.size()
	_win(GLENSHIEL)
	check(realm.college.found.size() == found, "but there is no second hoard")


func test_the_beaten_abroad_leave_their_lair_empty() -> void:
	_overrun()
	_win(CAIRNHEAD)
	check(realm.creature_at(NINE_SISTERS) == "" and realm.hundreds[NINE_SISTERS].quiet >= Monsters.REST.x, "wherever it was that they were beaten")


func test_the_west_wakes() -> void:
	var lairs := range(12).filter(func(i: int) -> bool: return realm.hundreds[i].lair != "")
	check(lairs.size() == 4 and lairs.all(func(i: int) -> bool: return realm.holder(i) == YOU and realm.hundreds[i].quiet > 0), "the college's own lairs are quiet at first")
	realm.hundreds[SEALSTRAND].quiet = 0
	check(realm.creature_at(SEALSTRAND) == "" and Monsters.can_take(realm, SEALSTRAND, SEALSTRAND), "then what lived there wants its lair back")
	realm.hundreds[SEALSTRAND].stalked = SEALSTRAND
	Monsters.pass_week(realm)
	check(realm.creature_at(SEALSTRAND) == "aughisky" and realm.holder(SEALSTRAND) == NOBODY and realm.hundreds[SEALSTRAND].intruder == -1, "and takes it")


func test_where_they_go() -> void:
	for hundred in realm.hundreds:
		hundred.quiet = 0
	for lair in 72:
		for place in 72:
			if realm.hundreds[lair].lair == "" or not Monsters.can_take(realm, lair, place):
				continue
			check(realm.hundreds[place].land != "" and not Atlas.is_castle(place) and place != realm.home, "%s is wild country without a castle" % Atlas.name_of(place))
			check(realm.hundreds[lair].lair != "nuckelavee" or realm.hundreds[place].coastal, "what lives in the sea stays by it")
	check(not Monsters.can_take(realm, NINE_SISTERS, DRUM_CASTLE), "a castle is safe")


func test_ruling_a_county_does_not_clear_its_lairs() -> void:
	realm.hand_over(2, YOU)
	check(realm.holder(CAIRNHEAD) == YOU and realm.creature_at(GLENSHIEL) == "kelpie" and realm.holder(GLENSHIEL) == NOBODY, "a kelpie doesn't care who rules Drummoor")
	check(realm.is_enough(YOU, 2), "and there is enough without it")
	realm.take(CAIRNHEAD, FOE)
	check(realm.counties[2].ruler == YOU, "what creatures hold doesn't bring a county nearer to breaking away")
	realm.take(DRUM_CASTLE, FOE)
	check(realm.counties[2].ruler == NOBODY, "but its castle is still needed")
	realm.hand_over(2, FOE)
	check(realm.holder(GLENSHIEL) == FOE and realm.creature_at(GLENSHIEL) == "kelpie", "and the Foe lets them be")


func test_people_hear_of_it_first() -> void:
	realm.hundreds[CAIRNHEAD].stalked = NINE_SISTERS
	Reports.gather(realm)
	check(realm.events.any(func(event: Dictionary) -> bool:
		return event["at"] == CAIRNHEAD and event["about"] == "stalking" and "cù-sìth" in event["text"] and "%" not in event["text"]), "there is always word a week before")
	realm.hundreds[GLENSHIEL].stalked = GLENSHIEL
	Reports.gather(realm)
	check(realm.events.any(func(event: Dictionary) -> bool: return event["at"] == GLENSHIEL and "kelpies" in event["text"]), "also of one that wants its lair back")


func test_they_come_out_often_enough() -> void:
	var overrun := 0
	var western := 0
	for game in 20:
		realm = Realm.create(game)
		for week in 30:
			realm.questions.clear()
			realm.threats = realm.threats.filter(func(threat: Dictionary) -> bool: return threat["at"] != realm.groups.squad_at)
			realm.end_week()
			check(realm.hundreds.filter(func(hundred: Hundred) -> bool: return hundred.intruder >= 0).size() <= Monsters.MOST_OUT, "never too many at once")
		for entry in realm.annals:
			overrun += int(entry["what"] == "overrun")
			western += int(entry["what"] == "overrun" and Atlas.county_of(entry["at"]) < 3)
	print("In 30 weeks: %.1f places overrun, %.1f in the west" % [overrun / 20.0, western / 20.0])
	check(overrun / 20.0 > 2.0 and overrun / 20.0 < 7.0 and western > overrun / 2, "a few in a campaign, and most of them in the west")


func test_it_is_saved() -> void:
	const PATH := "user://test_monsters.realm"
	_overrun(YOU)
	realm.hundreds[SEALSTRAND].quiet = 7
	realm.save(PATH)
	var again := Realm.load_from(PATH)
	DirAccess.remove_absolute(PATH)
	check(again.creature_at(CAIRNHEAD) == "cu_sith" and again.hundreds[CAIRNHEAD].held_before == YOU and again.hundreds[SEALSTRAND].quiet == 7, "who is where, and who will be back")


## This game is from when creatures were gone from their lairs for as long as somebody
## held those. The college had beaten the kelpies.
func test_older_games_have_quiet_lairs() -> void:
	var game := Realm.load_from("res://tests/saves/pr126.realm")
	for i in 72:
		if game.hundreds[i].lair:
			check((game.hundreds[i].quiet > 0) == (game.holder(i) in [YOU, HUNTERS]), "%s is quiet only if somebody holds it" % Atlas.name_of(i))
	check(game.hundreds[GLENSHIEL].emptied and game.hundreds[GLENSHIEL].quiet == Monsters.REST.x, "those that were beaten need as long as they would now")
	check(not game.hundreds[SEALSTRAND].emptied and game.hundreds[SEALSTRAND].quiet <= Monsters.FIRST_REST.y, "and those that never were still have their hoard")

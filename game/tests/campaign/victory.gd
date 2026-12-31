extends CampaignTest
## The treaty that ends a campaign the college has won.


func test_a_truce_tells_how_it_was_won() -> void:
	realm.week = 6
	realm.settle_county(11, true)
	realm.week = 19
	realm.groups.squad_at = Atlas.hundreds_of(4)[4]
	realm.groups.steps = 1
	set_consent(4, 100.0)
	check(realm.ask_allegiance(), "a hundred joins willingly")
	realm.settle_county(4, true)
	var lost := realm.wizards[-1]
	realm.wizards.erase(lost)
	realm.wizards[2].battles = 9
	realm.week = 31
	realm.groups.squad_at = Atlas.castle_of(Atlas.BLACKWOLD)
	var servants := {}
	for who in realm.chosen:
		servants[who] = Outcome.Parting.of(true, 0.0)
	ChosenPlans.judge(realm, realm.groups.squad_at, realm.chosen, true, servants)
	realm.take(realm.groups.squad_at, YOU)
	check(realm.won, "the war is won")
	var treaty := Treaty.of(realm)
	var deeds := "\n".join(treaty.deeds)
	check(treaty.peace == Treaty.Peace.SHARED and treaty.title == "The Truce of Blackwold", "the truce is named after where it ended")
	check("thirty-first week" in treaty.preface, "and dated")
	check("Saltmarch was the first county won, in the sixth week. Then came Skarnholt." in deeds, "counties are told of in order")
	check("Langeskar opened its gates" in deeds and "Blackwold was broken in the thirty-first week" in deeds, "with who joined, and when the Foe's rule broke")
	check("gave his last lesson at the Black Palace" in deeds, "the Foe's chosen have their ends")
	check("Remember %s," % lost.title in deeds, "the lost are remembered")
	check("Inishgarve, Caer Luan, Skarnholt and Saltmarch" in treaty.terms[0] and "Oldminster" in treaty.terms[1] and "other seven counties" in treaty.terms[2], "the land is divided as it stands")
	check(treaty.signed == realm.wizards[2].title and treaty.countersigned != "", "the most seasoned wizard signs, and so does someone else")


func test_other_kinds_of_peace() -> void:
	for county in 9:
		realm.counties[county].ruler = YOU
	var treaty := Treaty.of(realm)
	check(treaty.peace == Treaty.Peace.RULED and treaty.countersigned == "", "nobody else signs if magic rules nearly everywhere")
	for county in realm.counties:
		county.ruler = NOBODY
	treaty = Treaty.of(realm)
	check(treaty.peace == Treaty.Peace.FADED and "Caer Luan" in treaty.terms[0], "a college without a county keeps its hundred")
	for peace: Treaty.Peace in Treaty.Peace.values():
		check(Treaty.VERSES[peace].all(func(verse: String) -> bool: return verse.count("\n") == 3), "every peace has two verses of four lines")
	for name: String in Chosen.FIVE:
		check(name in Treaty.ENDS, "%s has an end" % name)


## Games won before there was a chronicle still get a treaty.
func test_a_win_from_an_older_version() -> void:
	var treaty := Treaty.of(Realm.load_from("res://tests/saves/pr28_won.realm"))
	check(treaty.title == "The Truce of the Twelve Counties" and "Lady Rohese's last fire is out." in "\n".join(treaty.deeds), "it says what it can")


func test_the_chronicle_is_saved() -> void:
	realm.settle_county(11, true)
	const PATH := "user://test_chronicle.realm"
	realm.save(PATH)
	check(Realm.load_from(PATH).chronicle == realm.chronicle and realm.chronicle.size() == 1, "what was done comes back")
	DirAccess.remove_absolute(PATH)


func test_numbers_in_words() -> void:
	var said := {1: "first", 5: "fifth", 12: "twelfth", 14: "fourteenth", 20: "twentieth", 31: "thirty-first", 48: "forty-eighth", 101: "101st", 112: "112th"}
	for number: int in said:
		check(Words.ordinal(number) == said[number], "%d is %s" % [number, said[number]])
	check(Words.in_words(40) == "forty" and Words.in_words(27) == "twenty-seven", "and so are plain numbers")
	check(Words.list(["a"]) == "a" and Words.list(["a", "b", "c"]) == "a, b and c", "names are listed")

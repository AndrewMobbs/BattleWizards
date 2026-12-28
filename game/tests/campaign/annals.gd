extends CampaignTest
## What is written down about each county, and the page that shows it.

const THORNWICK := 55
const HARROWDENE := 9
const AVERELSHIRE := 6


func _told(county: int) -> Array:
	var all := []
	for week in Annals.of_county(realm, county):
		all.append_array(week["told"])
	return all


func test_everywhere_has_a_story() -> void:
	check(Gazetteer.COUNTIES.size() == Atlas.COUNTIES.size() and Gazetteer.COUNTIES.all(func(county: Dictionary) -> bool: return county["hundreds"].size() == Atlas.HUNDREDS), "every county and hundred has one")
	check(realm.annals.is_empty(), "and nothing has happened yet")


func test_deeds_are_written_down() -> void:
	realm.groups.squad_at = THORNWICK
	realm.finish_battle(realm.mission(), Outcome.of(true, {}, {}, 0.0, {}, {}))
	check(_told(HARROWDENE) == ["The college's wizards rid Thornwick of its bandits"], "bandits are beaten: %s" % [_told(HARROWDENE)])
	realm.settle_hundred(THORNWICK, false)
	realm.week += 1
	realm.hand_over(AVERELSHIRE, Faction.FOE)
	Allegiance.put_down(realm, AVERELSHIRE)
	Annals.record_fall(realm, THORNWICK, Faction.FOE, Faction.NOBODY)
	var weeks := Annals.of_county(realm, HARROWDENE)
	check(weeks.size() == 2 and weeks[0]["week"] == 2 and weeks[0]["told"][0] == "The Foe took Thornwick", "the latest week comes first")
	check(weeks[1]["told"][1] == "The college gave Thornwick back to its own Reeve", "and what happened in a week is in order")


func test_risings_are_written_down() -> void:
	realm.hand_over(AVERELSHIRE, Faction.PLAYER)
	Allegiance.rise_up(realm, AVERELSHIRE)
	realm.answer_rebels(AVERELSHIRE, "free")
	check(_told(AVERELSHIRE) == ["Averelshire rose against the college", "The college withdrew, and there was no law"], "a rising and what came of it: %s" % [_told(AVERELSHIRE)])
	Order.notice(realm)
	check(_told(AVERELSHIRE).size() == 2, "nobody says again that there is no law")


func test_bandits_are_noticed_once() -> void:
	Order.notice(realm)
	check(realm.annals.is_empty(), "Harrowdene was lawless before")
	realm.hundreds[AVERELSHIRE * 6 + 2].order = 5.0
	Order.notice(realm)
	Order.notice(realm)
	check(_told(AVERELSHIRE) == ["Bandits took over Hollinshaw"], "a new gang is news, once")


## Every kind of entry that a long campaign writes can be read.
func test_a_campaign_can_be_told() -> void:
	for week in 40:
		realm.questions.clear()
		realm.threats = realm.threats.filter(func(threat: Dictionary) -> bool: return realm.holder(threat["at"]) != Faction.PLAYER)
		realm.end_week()
	check(not realm.annals.is_empty() and realm.annals.all(func(entry: Dictionary) -> bool: return Annals.tell(entry) != ""), "it all has words")
	const PATH := "user://test_annals.realm"
	realm.save(PATH)
	check(Realm.load_from(PATH).annals == realm.annals, "and it is saved")
	DirAccess.remove_absolute(PATH)


func test_the_page_opens() -> void:
	Realm.current = realm
	var view: RealmView = load("res://scenes/realm.tscn").instantiate()
	tree.root.add_child(view)
	await tree.process_frame
	view.select(THORNWICK)
	view.show_county()
	check(view.county_sheet.visible and view.county_sheet.county == HARROWDENE and view._is_reading(), "it opens at the chosen hundred's county")
	view.county_sheet._turn_to(realm.home)
	var riches := realm.riches
	var buttons := view.county_sheet._state.get_children().filter(func(part: Node) -> bool: return part is Button)
	check(buttons.size() == 2, "the college can govern its own county from there, but not give it up")
	buttons[1].pressed.emit()
	check(realm.riches < riches and realm.counties[1].guard == 1, "and strengthen its garrison")
	for county in Atlas.COUNTIES.size():
		view.county_sheet._turn_to(Atlas.castle_of(county))
	view.county_sheet.close()
	check(not view._is_reading(), "and it can be put away")
	view.queue_free()
	await tree.process_frame
	Realm.current = null

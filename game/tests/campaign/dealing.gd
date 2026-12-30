extends CampaignTest
## The cards that a war's wizards are dealt from, and how newcomers begin.


func _sum(who: Wizard) -> int:
	return who.made.values().reduce(func(sum: int, points: int) -> int: return sum + points, 0)


func test_piles_are_shuffled_for_each_war() -> void:
	var deck := Deck.new(1)
	check(Deck.SCHOOLS.size() == Beings.CLASSES.size() and Deck.SCHOOLS.all(func(school: String) -> bool: return school in Beings.CLASSES), "every school has a pile")
	for school: String in Deck.SCHOOLS:
		var names := deck.piles[school].duplicate()
		names.sort()
		var all: Array = Wizard.NAMES[school].duplicate()
		all.sort()
		check(names == all, "with everyone of that school in it")
		var tops := {}
		for war in 60:
			tops[Deck.new(war).piles[school][0]] = true
		check(tops.size() == all.size(), "and any of them can be on top")
	check(Deck.new(1).piles == deck.piles and Deck.new(2).piles != deck.piles, "the same war has the same cards, and another has others")


func test_five_are_dealt_and_one_is_chosen() -> void:
	var deck := Deck.new(4)
	var tops := Deck.SCHOOLS.map(func(school: String) -> String: return deck.piles[school][0])
	check(deck.choose("druid") == "" and not deck.can_choose(), "nobody can be chosen before the deal")
	check(deck.deal() == tops and not deck.is_done(), "one comes from each pile")
	check(deck.deal() == tops, "only once")
	var next: String = deck.piles["druid"][0]
	check(deck.choose("druid") == next and deck.hand.size() == Deck.DEALT and deck.is_done(), "and one more from the top of any")
	check(deck.choose("augur") == "" and deck.hand.size() == Deck.DEALT, "and no more than that")


func test_the_sixth_looks_like_nobody_dealt() -> void:
	var look := func(name: String) -> String: return Wizard.PEOPLE[name]["look"]
	var alike := 0
	for war in 200:
		var deck := Deck.new(war)
		var dealt := deck.deal().map(look)
		for school: String in Deck.SCHOOLS:
			var pile: Array = deck.piles[school].map(look)
			check(pile[0] not in dealt, "the next %s of war %d looks like nobody in the hand" % [school, war])
			alike += int(pile[1] == pile[0])
	check(alike > 0, "and those below come as they were shuffled")


func test_the_first_wizards_know_their_attack() -> void:
	realm = Realm.create(4, false, [], true)
	check(realm.wizards.is_empty() and realm.college.is_empty() and realm.groups.band == null, "nobody is there before the cards are dealt")
	var hand: Array[String] = ["Ruy", "Bran", "Ronat", "Sibyl", "Hester", "Hob"]
	realm.college.open(hand)
	check(realm.wizards.map(func(who: Wizard) -> String: return who.title) == Array(hand) and realm.groups.party.size() == 6, "then they are all in one group")
	check(realm.college.deck.size() == College.everyone() - 6 and not hand.any(func(name: String) -> bool: return name in realm.college.deck), "and the others are in the deck")
	for who in realm.wizards:
		check(who.level == 0 and who.has_attack and who.points == 1 and who.attack() in who.abilities(), "%s is at level 0, knows an attack and has a point to place" % who.title)
		check(_sum(who) + who.points == 32, "which came from what they had")
	var ruy := realm.wizards[0]
	check(ruy.made["skill"] == 7, "from what they are best at")
	ruy.raise("craft")
	check(ruy.level == 1 and ruy.points == 0 and ruy.made["craft"] == 5 and ruy.picks == 0, "placing it makes them level 1")


func test_newcomers_have_to_learn_their_attack() -> void:
	realm.riches = 1000
	var next := realm.college.deck.slice(0, 2)
	check(realm.college.recruit() and realm.college.recruit() and realm.wizards.slice(-2).map(func(who: Wizard) -> String: return who.title) == next, "those who are found are the next in the deck")
	var who := realm.wizards[-2]
	check(who.level == 0 and who.points == 1 and _sum(who) == 31 and who.abilities() == ["strike"], "a newcomer can only strike")
	check(realm.college.is_studying(who) and who.unknown_spells() == [who.attack()], "and is learning at once, with nobody to tell them")
	check(realm.college.why_not_make(who, "cordial") != "", "but can't make anything yet")
	check(realm.college.recruit() and realm.wizards[-1].worth() < realm.wizards[0].worth(), "they are worth less in a battle")
	check(who.learn(70) == 0 and who.level == 0, "what they learn in battle has to wait")
	var week := func() -> void:
		realm.threats.clear()
		realm.end_week()
	week.call()
	week.call()
	check(not who.has_attack and who.weeks_to_learn(who.attack()) == 1, "two weeks aren't enough")
	const PATH := "user://test_newcomer.realm"
	realm.save(PATH)
	var again := Realm.load_from(PATH)
	DirAccess.remove_absolute(PATH)
	check(again.college.deck == realm.college.deck and not again.wizards[-3].has_attack and again.wizards[-3].level == 0, "newcomers and the deck are saved")
	week.call()
	check(who.has_attack and who.studying == "" and who.spells.is_empty() and who.attack() in who.abilities(), "three are")
	check("%s has learned %s" % [who.title, who.name_of(who.attack())] in realm.news, "and the college hears of it")
	check(who.level == 0 and "attribute" in who.ahead(), "the point has still to be placed")
	who.raise("vigour")
	check(who.level == 2 and who.experience == 10 and who.points == 1 and who.picks == 1, "and then what they learned in battle counts")
	realm.riches = 1000
	realm.college.recruit()
	var other := realm.wizards[-1]
	other.raise("vigour")
	check(other.level == 0 and not other.has_attack, "placing the point first isn't enough either")
	other.learn_spell(other.attack())
	check(other.level == 1, "without the attack")


func test_older_games_have_a_deck() -> void:
	var game := Realm.load_from("res://tests/saves/pr88.realm")
	check(game.wizards.all(func(who: Wizard) -> bool: return who.has_attack and who.level > 0), "nobody forgets their attack")
	check(game.college.deck.size() + Array(game.college.known).filter(func(name: String) -> bool: return name in Wizard.PEOPLE).size() == College.everyone(), "and everyone who hasn't joined is in the deck")
	check(not game.college.deck.any(func(name: String) -> bool: return name in game.college.known), "and nobody who has")


func test_dealing_on_the_table() -> void:
	clear_shelf()
	Realm.current = null
	var view: RealmView = load("res://scenes/realm.tscn").instantiate()
	tree.root.add_child(view)
	await tree.process_frame
	view.menu.start_again()
	var page := view.menu.dealing
	view.menu.history.is_held = true
	view.menu.history.close()
	check(view.menu.history.visible and view.menu.history.is_waiting() and not page.visible, "whoever closes the book before the cards are ready waits with an hourglass")
	page.prepared.emit()
	check(not view.menu.history.visible and page.visible and view.realm.wizards.is_empty(), "the cards come after the book")
	page.choose("magus")
	check(page.deck.hand.is_empty(), "nothing can be taken before the deal")
	page.go_on()
	page.go_on()
	check(page.deck.hand.size() == 5, "the button deals once, and then waits for the player")
	page.choose("magus")
	check(page.deck.is_done(), "who takes a sixth")
	var table: CardTable = page.find_children("*", "CardTable", true, false)[0]
	check(table.hand.map(func(card: PlayingCard) -> String: return card.title) == Array(page.deck.hand), "the cards on the table are those")
	check(table.deck.size() == College.everyone() - 6, "and the others are gathered into a deck")
	for frame in 400:
		await tree.process_frame
	check(table.cards().all(func(card: PlayingCard) -> bool: return not card.is_moving() and not card.is_processing()), "in the end they all lie still")
	check(table.deck.all(func(card: PlayingCard) -> bool: return card.transform.basis.y.y < -0.99), "with the deck face down")
	var hand := page.deck.hand.duplicate()
	page.go_on()
	check(not view.menu.is_open() and view.realm.wizards.map(func(who: Wizard) -> String: return who.title) == Array(hand), "and the six are at the college")
	check(view.sheet.visible and view.sheet.who == view.realm.wizards[0], "where the register is open, for them to place their points")
	view.menu.history.open(view.realm)
	view.menu.history.close()
	check(not page.visible, "the cards are dealt only once")
	view.queue_free()
	await tree.process_frame
	Realm.current = null
	clear_shelf()


func test_newcomers_defend_the_college_if_nobody_else_can() -> void:
	realm.riches = 1000
	realm.college.recruit()
	var who := realm.wizards[-1]
	realm.groups.all.clear()
	realm.groups.band = null
	for other in realm.wizards:
		if other != who:
			other.recovery = 50.0
	realm.threats = [{"by": FOE, "at": realm.home}] as Array[Dictionary]
	check(who.has_work() and realm.groups.must_form_band(), "someone has to meet the attack")
	check(realm.groups.form_band() and realm.groups.party == [who] and not realm.groups.must_form_band(), "so the one who is studying is called away")

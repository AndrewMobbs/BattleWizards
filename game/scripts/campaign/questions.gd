class_name Questions
extends RefCounted
## What the player must decide before a week can end. A question is saved as what
## it is and the county it is about, with the hundred if it is about only one, so to add one, give it a name, ask it with
## Realm.ask, and say here how it reads and what can be answered.


class Answer:
	var label := ""
	var act: Callable
	## Whether it can be chosen as things stand.
	var allowed := true


	func _init(words: String, what_it_does: Callable, possible := true) -> void:
		label = words
		act = what_it_does
		allowed = possible


static func text(realm: Realm, question: Dictionary) -> String:
	var county: int = question["county"]
	var where: String = Atlas.COUNTIES[county]["name"]
	match question["what"]:
		"rule":
			var drift := realm.drift(county)
			var mood := "They would accept you" if drift >= 0.0 else "They would resent it, and rebel in about %d weeks" % ceili(realm.counties[county].consent / -drift)
			return "%s is yours. You hold its castle and enough of its hundreds.\n\nRule it, and it brings in %d riches a week and opens its castle to your wizards. But the Foe can reach it more easily, and the witchfinders will come for it. %s.\n\nOr set it free, and it will trust you and resist the Foe by itself." % [where, realm.taxes(county), mood]
		"rebels":
			return "%s has risen against you. Its corruption is %d%%. Force adds %d, and at %d the county goes over to the Foe." % [where, roundi(realm.counties[county].corruption), roundi(Realm.STAIN_OF_FORCE), roundi(Realm.LOST_TO_DARKNESS)]
		"cleared":
			return "The bandits are gone from %s, and its people are asking who keeps the law now.\n\nKeep it, and it is the college's to defend. The Foe and the witchfinders will both have their eyes on it, and it counts towards ruling %s.\n\nOr hand it back to its own Reeve. You gain no land, but all of %s will think better of you." % [Atlas.name_of(question["at"]), where, where]
	push_error("Nobody knows how to ask about %s" % question["what"])
	return ""


static func answers(realm: Realm, question: Dictionary) -> Array[Answer]:
	var county: int = question["county"]
	match question["what"]:
		"rule":
			return [
				Answer.new("Rule %s" % Atlas.COUNTIES[county]["name"], realm.settle_county.bind(county, true)),
				Answer.new("Set it free", realm.settle_county.bind(county, false)),
			]
		"rebels":
			return [
				Answer.new("Grant their independence", realm.answer_rebels.bind(county, "free")),
				Answer.new("Buy them off for %d riches" % realm.gift_cost(county), realm.answer_rebels.bind(county, "pay"), realm.riches >= realm.gift_cost(county)),
				Answer.new("Crush them, and let the dark in", realm.answer_rebels.bind(county, "crush")),
			]
		"cleared":
			return [
				Answer.new("Keep %s" % Atlas.name_of(question["at"]), realm.settle_hundred.bind(question["at"], true)),
				Answer.new("Hand it back to its Reeve", realm.settle_hundred.bind(question["at"], false)),
			]
	return []

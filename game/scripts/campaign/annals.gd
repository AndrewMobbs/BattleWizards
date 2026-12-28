class_name Annals
extends RefCounted
## What has happened in each county since the war began, whoever did it, in
## Realm.annals. The realm's chronicle is only of the college's own deeds, for the
## treaty at the end.
##
## Each entry is saved as what happened, in which week, in which hundred, and where
## it matters which side did it ("by"), to which side ("from"), to whom ("who") and
## how many ("count"). What is about a whole county is put down under its castle. To
## add a kind, record it where it happens and say in `_words` how it reads.


static func record(realm: Realm, what: String, at: int, details := {}) -> void:
	realm.annals.append({"what": what, "week": realm.week, "at": at}.merged(details))


## A hundred has changed hands, or been freed by the witchfinders.
static func record_fall(realm: Realm, at: int, by: Faction.Side, from: Faction.Side, keeps := true) -> void:
	record(realm, "fell" if keeps else "freed", at, {"by": by, "from": from})


## Everything that is known of a county, the latest first: the week, and what
## happened in it.
static func of_county(realm: Realm, county: int) -> Array[Dictionary]:
	var weeks: Array[Dictionary] = []
	for i in range(realm.annals.size() - 1, -1, -1):
		var entry := realm.annals[i]
		if Atlas.county_of(entry["at"]) != county:
			continue
		if weeks.is_empty() or weeks[-1]["week"] != entry["week"]:
			weeks.append({"week": entry["week"], "told": PackedStringArray()})
		weeks[-1]["told"].insert(0, tell(entry))
	return weeks


static func tell(entry: Dictionary) -> String:
	var told := _words(entry)
	return told.left(1).to_upper() + told.substr(1)


static func _words(entry: Dictionary) -> String:
	var place := Atlas.in_a_sentence(entry["at"])
	var county: String = Atlas.COUNTIES[Atlas.county_of(entry["at"])]["name"]
	var by: String = Allegiance.NAMES.get(entry.get("by"), "bandits")
	var from: String = Allegiance.NAMES.get(entry.get("from"), "bandits")
	match entry["what"]:
		"fell":
			return "%s took %s%s" % [by, place, "" if entry["from"] == Faction.NOBODY else " from %s" % from]
		"freed":
			return "%s freed %s from %s" % [by, place, from]
		"held":
			return "%s held out against %s" % [place, by] if entry["from"] == Faction.NOBODY else "%s kept %s from %s" % [from, place, by]
		"saved":
			return "the college's wizards saved %s from %s" % [place, by]
		"joined":
			return "%s declared for the college" % place
		"monster":
			return "the college's wizards drove the monsters out of %s" % place
		"lawless":
			return "bandits took over %s" % place
		"cleared":
			return "the college's wizards rid %s of its bandits" % place
		"restored":
			return "the Reeve's men drove the bandits out of %s" % place
		"kept":
			return "the college took %s under its protection" % place
		"returned":
			return "the college gave %s back to its own Reeve" % place
		"won":
			return "the college won %s" % county
		"ruled":
			return "%s came to rule %s" % [by, county]
		"broken":
			return "%s no longer ruled %s" % [by, county]
		"set_free":
			return "the college left %s to rule itself" % county
		"rose":
			return "%s rose against %s" % [county, by]
		"overthrown":
			return "%s rose, and threw out %s" % [county, by]
		"put_down":
			return "a rising was put down by %s" % by
		"left":
			return "the college withdrew, and there was no law"
		"paid":
			return "the college bought off the rebels"
		"crushed":
			return "the college crushed the rebels, and something dark took root"
		"darkened":
			return "%s learned to love force, and went over to the Foe" % county
		"settled":
			return "%s settled down under its own Reeve" % county if entry["by"] == Faction.NOBODY else "%s went over to %s" % [county, by]
		"turned":
			return "one of the Foe's wizards won people over in %s" % place
		"slain":
			return "%s was killed at %s" % [entry["who"], place]
		"killed":
			return "%s killed %s at %s" % [by, Words.count(entry["count"], "villager"), place]
	push_error("Nobody knows how to tell of %s" % entry["what"])
	return ""

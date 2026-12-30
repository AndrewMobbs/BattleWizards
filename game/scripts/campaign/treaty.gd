class_name Treaty
extends RefCounted
## The words of the parchment that ends a campaign the college has won. They
## tell how it was done, from the realm's chronicle, and what the land has come
## to. TreatyPage shows them.

## How the land is left: divided between magic and science, nearly all of it
## under magic, or with hardly any magic in it.
enum Peace { SHARED, RULED, FADED }

## Counties the college rules, out of twelve, at which magic has won too much,
## and at which it has kept too little.
const TOO_MANY := 9
const TOO_FEW := 1
## The most names in a list before the rest are only counted.
const MOST_NAMED := 3

const VERSES := {
	Peace.SHARED: ["One lamp we had against the night,\nand bore it on through wood and snow,\nand where the dark had drunk the light\nwe set it down, and let it glow.",
			"Now let the millwheel and the stone\neach keep the country it loves best:\nthe lens and loom shall have their own,\nand the old songs shall have the west."],
	Peace.RULED: ["One lamp we had against the night,\nand now no other lamps are lit.\nFrom shore to shore there is one light,\nand all the land must see by it.",
			"The mills are still. The bells are dumb.\nThe children watch us, and are good.\nWe swore the dark should never come,\nand stand, this evening, where it stood."],
	Peace.FADED: ["One lamp we had against the night,\nand spent its oil to see it through.\nNow morning comes, so broad and bright\nit has no work for lamps to do.",
			"Leave us a spring, a standing stone,\na tale for when the days are short.\nWe held the dark back. It is known\nin no school where the young are taught."],
}

## How each of the Foe's chosen ended: at a place, and in a game from before the
## chronicle, which doesn't say where.
const ENDS := {
	"Lady Rohese": ["Lady Rohese's last fire went out at %s.", "Lady Rohese's last fire is out."],
	"Brother Fenn": ["Brother Fenn lies at %s, under the weeds.", "Brother Fenn lies under the weeds."],
	"The Widow Carrow": ["The Widow Carrow sang her last at %s.", "The Widow Carrow has sung her last."],
	"Piers Gaunt": ["Piers Gaunt did not foresee %s.", "Piers Gaunt did not foresee it."],
	"Master Crake": ["Master Crake gave his last lesson at %s.", "Master Crake has given his last lesson."],
}

var peace := Peace.SHARED
var title := ""
var preface := ""
## Two verses of four lines.
var verses: Array = []
## How the war was won, a sentence or two in each.
var deeds := PackedStringArray()
## What is agreed.
var terms := PackedStringArray()
## Who signs for the college, and under that, what they are.
var signed := ""
var signed_as := ""
## Who signs for everyone else. Nobody does if magic rules nearly everywhere.
var countersigned := ""
var countersigned_as := ""


static func of(realm: Realm) -> Treaty:
	var treaty := Treaty.new()
	treaty.peace = peace_of(realm)
	treaty.verses = VERSES[treaty.peace]
	treaty.title = {Peace.SHARED: "The Truce of %s" % _last_place(realm), Peace.RULED: "The Peace of the College", Peace.FADED: "The Last Treaty"}[treaty.peace]
	treaty.preface = "Be it known in every hundred of the Twelve Counties, from the Western Sea to the mountains where the roads end, that in the %s week of %s the Foe was driven from the land. %s" % [
			Words.ordinal(realm.week), War.in_a_sentence(realm.war), {Peace.SHARED: "This is the peace that was made after it.", Peace.RULED: "What follows is the will of the college.", Peace.FADED: "Little is left of those who did it, and this is all they asked."}[treaty.peace]]
	treaty._recount(realm)
	treaty._agree(realm)
	treaty._sign(realm)
	return treaty


static func peace_of(realm: Realm) -> Peace:
	var magical := realm.ruled_by(Faction.PLAYER).size()
	return Peace.RULED if magical >= TOO_MANY else Peace.FADED if magical <= TOO_FEW else Peace.SHARED


## The land's future depends on how it is divided.
static func in_short(realm: Realm) -> String:
	match peace_of(realm):
		Peace.RULED:
			return "But magic rules nearly everywhere, and people wonder what has changed."
		Peace.FADED:
			return "But little is left of magic, and before long there will be none."
	return "The land is divided between magic and science, and the truce holds."


## Whether something that has happened belongs in the chronicle that the treaty is
## written from.
static func is_worth_telling(what: String, details: Dictionary) -> bool:
	return what in ["joined", "won", "slain"] or what == "broken" and details["by"] == Faction.FOE


## The county where the last thing worth writing down took place.
static func _last_place(realm: Realm) -> String:
	if realm.chronicle.is_empty():
		return "the Twelve Counties"
	return Atlas.COUNTIES[Atlas.county_of(realm.chronicle[-1]["at"])]["name"]


func _recount(realm: Realm) -> void:
	var won := PackedStringArray()
	var weeks := PackedInt32Array()
	var opened := PackedStringArray()
	var broken := -1
	var graves := {}
	for deed in realm.chronicle:
		var county: String = Atlas.COUNTIES[Atlas.county_of(deed["at"])]["name"]
		match deed["what"]:
			"won":
				if county not in won:
					won.append(county)
					weeks.append(deed["week"])
			"joined":
				if Atlas.in_a_sentence(deed["at"]) not in opened:
					opened.append(Atlas.in_a_sentence(deed["at"]))
			"broken":
				if Atlas.county_of(deed["at"]) == Atlas.BLACKWOLD:
					broken = deed["week"]
			"slain":
				graves[deed["who"]] = Atlas.in_a_sentence(deed["at"])
	if won:
		var first := "%s was the first county won, in the %s week." % [won[0], Words.ordinal(weeks[0])]
		deeds.append(first if won.size() == 1 else first + " Then came %s." % _some(won.slice(1), "more"))
	if opened:
		deeds.append("%s opened %s gates without a blow." % [_capital(_some(opened, "other hundreds", "other hundred")), "its" if opened.size() == 1 else "their"])
	if broken >= 0:
		deeds.append("The Foe's rule of Blackwold was broken in the %s week." % Words.ordinal(broken))
	var ends := PackedStringArray()
	for who in realm.chosen:
		if who.dead:
			ends.append(ENDS[who.title][0] % graves[who.title] if who.title in graves else ENDS[who.title][1])
	if ends:
		deeds.append(" ".join(ends))
	var here := realm.wizards.map(func(wizard: Wizard) -> String: return wizard.title)
	var lost := Array(realm.college.known).filter(func(name: String) -> bool: return name not in here)
	deeds.append("Remember %s, who did not see it." % Words.list(lost) if lost else "Everyone who set out came home.")


func _agree(realm: Realm) -> void:
	var ours := _counties(realm, Faction.PLAYER)
	var theirs := _counties(realm, Faction.WITCHFINDERS)
	var others := Atlas.COUNTIES.size() - ours.size() - theirs.size()
	match peace:
		Peace.SHARED:
			terms.append("Magic shall keep %s, and trouble nobody beyond them." % Words.list(ours))
			terms.append("The witchfinders shall keep %s, and light no more pyres." % Words.list(theirs) if theirs else "The witchfinders shall put out their pyres, and go home.")
			if others:
				terms.append("%s shall be free, and believe what %s." % ["The other county" if others == 1 else "The other %s counties" % Words.in_words(others), "it likes" if others == 1 else "they like"])
			terms.append("The lamp shall be kept burning, in case.")
		Peace.RULED:
			terms.append("The college shall rule %s of the twelve counties%s." % [Words.in_words(ours.size()), "" if ours.size() == Atlas.COUNTIES.size() else ", and advise the rest"])
			terms.append("The witchfinders shall keep to %s, until they are sent for." % Words.list(theirs) if theirs else "There are no more witchfinders. Nobody shall ask where they went.")
			terms.append("Nobody need be afraid any longer.")
		Peace.FADED:
			terms.append("Magic shall have %s, for as long as anyone there remembers it." % (ours[0] if ours else Atlas.in_a_sentence(realm.home)))
			terms.append("The witchfinders shall keep %s. They may stop looking." % Words.list(theirs) if theirs else "The witchfinders may go home. There is little left to find.")
			terms.append("Everyone else is free, and owes us nothing.")


## Whoever has seen the most battles signs for the college.
func _sign(realm: Realm) -> void:
	signed = "The College"
	signed_as = "by its own hand"
	var most := -1
	for wizard in realm.wizards:
		if wizard.battles > most:
			most = wizard.battles
			signed = wizard.title
			signed_as = "%s, for the college" % Beings.CLASSES[wizard.class_id]["title"]
	if peace == Peace.RULED:
		countersigned_as = "There was nobody else to sign"
	elif realm.ruled_by(Faction.WITCHFINDERS):
		countersigned = "The Lord Marshal"
		countersigned_as = "for the witchfinders"
	else:
		countersigned = "The Twelve Reeves"
		countersigned_as = "for the free counties"


static func _counties(realm: Realm, side: Faction.Side) -> Array:
	return realm.ruled_by(side).map(func(i: int) -> String: return Atlas.COUNTIES[i]["name"])


## The first few names, and how many more there are.
static func _some(names: PackedStringArray, others: String, other := "") -> String:
	if names.size() <= MOST_NAMED + 1:
		return Words.list(names)
	var rest := names.size() - MOST_NAMED
	return Words.list(Array(names.slice(0, MOST_NAMED)) + ["%s %s" % [Words.in_words(rest), other if other and rest == 1 else others]])


static func _capital(words: String) -> String:
	return words[0].to_upper() + words.substr(1)

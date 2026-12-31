class_name Reports
extends RefCounted
## What the college hears each week of doings elsewhere. Everything reported is
## true, but there is far more going on than anyone hears of, and gossip only
## knows the county.

## The most reports in a week, how likely the second is, and how many are kept.
const MOST := 2
const CHANCE_OF_SECOND := 0.6
const KEPT := 40
## Weeks before the same thing is worth telling again.
const STALE := 8
## How likely a report is to come from an augur, if one is at the college, and
## how likely the others are to be from a spy, not gossip.
const FROM_AUGUR := 0.5
const FROM_SPY := 0.5
## How corrupt a county is when its neighbours begin to talk.
const UNEASY := 20.0

const SIGNS := {
	"magus": "A lady in mourning, whose gloves smell of smoke, is staying %s. There have been three fires since she came.",
	"druid": "A gardener nobody hired is at work %s. Things are growing there that shouldn't, and the cattle won't go near.",
	"sea_witch": "A widow sings at the water's edge every night %s. Some who went to listen haven't come home.",
	"augur": "An old man with charts is casting fortunes %s. They all come true, and none of them are good.",
	"warlock": "A schoolmaster has opened a night school %s. The pupils no longer talk to their families.",
}
## One of the Foe's wizards on the road.
const PASSING := ["A stranger went by on foot %s, and every dog lay down until they had gone.", "Somebody asked for a bed at the inn %s, and the fire went out when they came in. They were gone by morning.", "A traveller was seen on the road %s at dusk. They cast no shadow, and seemed to be in a hurry."]
## One of the witchfinders' preachers has found people who would listen.
const SERMONS := ["A man in a tall hat has been preaching against magic %s. More people stayed to the end than he had expected.", "Printed sermons are being passed from hand to hand %s. Nobody will say who left them.", "A witchfinder stood on a barrel and preached for three hours %s. Some have hung iron over their doors since."]
## A creature that means to leave its lair, which its neighbours always hear of, and one
## that wants its lair back. The first gap is for the creature.
const STALKING := ["The dogs won't go out at night, and there are tracks round every house %s. Everyone says it's {who}, and that the tracks come closer each time.", "Half the people have packed their carts %s. They have seen {who} on the hill, and don't mean to wait."]
const HOMECOMING := ["The old people always said that the college had only driven {who} into hiding. Now nobody goes out after dark %s.", "They have stopped laughing at the old stories %s. Three people in one night have seen {who}."]
const SIGHTINGS := {
	"nuckelavee": ["Something with no skin came out of the sea %s. The barley died where it breathed.", "The fishing boats %s haven't put out for a week. The men say something is standing in the shallows, and that it's too tall."],
	"redcap": ["A pedlar was found %s, without his head. The redcaps are dyeing their caps again.", "Lights have been seen in the ruined tower %s. Nobody who lives nearby will say who is home."],
	"kelpie": ["A fine black horse is grazing %s, with water running from its mane. Two children were seen on its back, and not since.", "A bridle was found by the water %s, with a hand still holding it."],
	"ceffyl_dwr": ["A grey horse with a white mane has been carrying travellers over the ford %s. The last one was found on top of a hill.", "The priest rode a strange grey pony home %s, and says it was no trouble. The clerk tried it after him, and has not been seen."],
	"aughisky": ["A bay horse came up out of the surf %s and joined the ploughing. It was a good worker until it saw the sea.", "Seven cows are gone from the shore %s. Only the livers were left floating."],
	"cu_sidhe": ["Something barked twice from the fairy fort %s, and the whole townland went indoors.", "A green hound as big as a bullock was seen by the old stones %s. It was running in a straight line."],
	"twrch_trwyth": ["A boar the size of a hay cart swam in from the west and came ashore %s. By evening there wasn't a beast left alive in the parish.", "Something has ploughed a road through three stone walls %s. There was gold between its ears."],
	"cu_sith": ["The great green hound has been heard %s. It has barked twice.", "Paw prints as wide as a plate have been found %s. They follow the road as far as the last house."],
	"lindworm": ["A furrow as deep as a man has been ploughed through the snow %s. It wasn't made by a plough.", "A shed skin was found %s. They have roofed a barn with it."],
	"varg": ["Wolves as big as ponies are hunting %s. They leave the sheep, and take the shepherds.", "The howling %s has begun to have words in it.", "A sledge came in with nobody driving %s. The horses had run themselves to death."],
	"draugr": ["The barrows are open %s, from the inside.", "The dead have been walking on the roofs at night %s, and riding them like horses."],
	"troll": ["Another bridge has been thrown down %s. The stones were chewed.", "Shepherds %s have started leaving out one cow in ten. It's cheaper."],
}
## What the college writes of a wizard who has reached another level.
const RISEN := {
	"magus": ["The candles in the hall burned higher when %s's name was read. They are ready to further their learning.", "The hearth in the great hall won't go out, though nobody has fed it since %s came by. They are ready to be taught more."],
	"druid": ["The dead oak in the cloister has put out a green branch. %s knows why, and is ready to further their learning.", "Bees have settled in the lectern, and will move for nobody but %s, who is ready to be taught more."],
	"sea_witch": ["The well in the yard has begun to rise and fall with the tide. That is the doing of %s, who is ready to further their learning.", "There was salt on the inside of every window this morning. %s is ready to be taught more."],
	"augur": ["Every crow on the college roof has turned to face the same way. They have seen that %s is ready to further their learning.", "The weathercock has pointed at one door all week, whatever the wind. Behind it, %s is ready to be taught more."],
	"warlock": ["A locked book in the library has been found open. It was waiting for %s, who is ready to further their learning.", "The library has one more shadow than it has readers. It came for %s, who is ready to be taught more."],
}


## Adds the week's reports to the realm's events.
static func gather(realm: Realm) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([realm.rng.seed, realm.week])
	var most := MOST if dice.randf() < CHANCE_OF_SECOND else 1
	for at in realm.hundreds.size():
		var lair := realm.hundreds[at].stalked
		if lair >= 0:
			var who := Monsters.called(realm.hundreds[at].lair) if lair == at else Monsters.named(realm, lair)
			var texts := (HOMECOMING if lair == at else STALKING).map(func(text: String) -> String: return text.format({"who": who}))
			_tell(realm, {"about": "stalking", "texts": texts, "at": at}, dice)
			most -= 1
	var heard := _all(realm)
	for i in most:
		heard = heard.filter(func(tale: Dictionary) -> bool: return not _is_stale(realm, tale))
		if heard.is_empty():
			break
		var tale: Dictionary = heard[Dice.weighted(_weights(heard), dice, 0)]
		_tell(realm, tale, dice)
		# Two reports of the same sort in a week make dull reading.
		heard = heard.filter(func(other: Dictionary) -> bool: return other["about"] != tale["about"])
	while realm.events.size() > KEPT:
		realm.events.pop_front()


## Everything there is to hear about: what it's about, in how many ways it can be
## told, where it is, and how likely it is to be the one that gets out.
static func _all(realm: Realm) -> Array:
	var tales := []
	for plot in realm.plots:
		tales.append({"about": "plot %d" % plot["by"], "texts": Faction.SIDES[plot["by"]]["plots"], "at": plot["at"], "weight": 3.0})
	for who in ChosenPlans.living(realm):
		if who.is_travelling() and realm.holder(who.at) != Faction.FOE and not ChosenPlans.is_seen(realm, who):
			tales.append({"about": "chosen", "texts": [who.title + " has been seen on the road %s."] if who.met else PASSING, "at": who.at, "subject": who.title, "who": who, "weight": 3.0})
		elif who.errand == Chosen.Errand.WORK and who.at >= 0 and not ChosenPlans.is_seen(realm, who):
			var texts := [SIGNS[who.class_id]]
			if who.met:
				texts = [who.title + " has been seen %s, under another name."]
			tales.append({"about": "chosen", "texts": texts, "at": who.at, "subject": who.title, "who": who, "weight": 3.0})
		elif who.errand == Chosen.Errand.HIDE and who.met and not who.is_fit():
			tales.append({"about": "chosen", "texts": [who.title + " is hurt, and has gone to ground. Not even the Foe's people know where."], "at": -1, "subject": who.title, "who": who, "weight": 1.0})
	for entry in realm.annals:
		if entry["what"] == "preached" and entry["week"] == realm.week:
			tales.append({"about": "sermon", "texts": SERMONS, "at": entry["at"], "weight": 0.7})
	for at in realm.hundreds.size():
		var count := realm.garrison(at)
		if realm.holder(at) == Faction.PLAYER:
			continue
		if realm.creature_at(at):
			tales.append({"about": "monster", "texts": SIGHTINGS[realm.creature_at(at)], "at": at, "subject": realm.creature_at(at), "weight": 0.35})
		elif realm.is_hostile(at) and realm.is_near(at):
			tales.append({"about": "forces", "texts": ["%s have about %d under arms" % [Faction.name_of(realm.holder(at)), count] + " %s."], "at": at, "weight": 0.4})
	for i in realm.counties.size():
		var county := realm.counties[i]
		var at := Atlas.castle_of(i)
		if county.ruler != Faction.FOE and county.corruption >= UNEASY:
			tales.append({"about": "corruption", "texts": ["People have stopped meeting each other's eyes %s. The Foe has friends there."], "at": at, "vague": true, "weight": 1.0})
		if county.ruler == Faction.NOBODY and realm.consent(i) >= Realm.WILLING:
			tales.append({"about": "goodwill", "texts": ["They still leave out milk for the old ones %s, and say the college would be welcome."], "at": at, "vague": true, "weight": 0.7})
	return tales


static func _is_stale(realm: Realm, tale: Dictionary) -> bool:
	return realm.events.any(func(event: Dictionary) -> bool:
		return event["about"] == tale["about"] and event["subject"] == tale.get("subject", tale["at"]) and realm.week - event["week"] < STALE)


## How likely each is to be the one that gets out, by its place in the list.
static func _weights(tales: Array) -> Dictionary:
	var weights := {}
	for i in tales.size():
		weights[i] = tales[i]["weight"]
	return weights


static func _tell(realm: Realm, tale: Dictionary, dice: RandomNumberGenerator) -> void:
	var augurs := realm.fit(realm.groups.at_college()).filter(func(wizard: Wizard) -> bool: return wizard.class_id == "augur")
	var source := "Gossip"
	if tale.get("vague", false):
		pass
	elif not augurs.is_empty() and dice.randf() < FROM_AUGUR:
		source = "%s's birds" % augurs[dice.randi() % augurs.size()].title
	elif dice.randf() < FROM_SPY:
		source = "A spy"
	var at: int = tale["at"]
	var text: String = tale["texts"][dice.randi() % tale["texts"].size()]
	var exact := source != "Gossip"
	if at >= 0:
		var county: String = Atlas.COUNTIES[Atlas.county_of(at)]["name"]
		# Everyone knows where the monsters live.
		exact = exact or tale["about"] in ["monster", "stalking"]
		text = text % ("at %s, in %s" % [Atlas.name_of(at), county] if exact else "in %s" % county)
		if exact and "who" in tale:
			tale["who"].sighted = at
	record(realm, source, text, at if exact else -1, tale["about"], tale.get("subject", at))


## Notes that a wizard has reached another level, and what that lets them do.
static func praise(realm: Realm, wizard: Wizard) -> void:
	var texts: Array = RISEN[wizard.class_id]
	var text: String = texts[wizard.level % texts.size()] % wizard.title
	var choices: Array[String] = []
	if wizard.points > 0:
		choices.append("an attribute to raise")
	if wizard.picks > 0:
		choices.append("a talent to choose")
	if wizard.studying == "" and wizard.spells.size() < wizard.room() and not wizard.unknown_spells().is_empty():
		choices.append("room for another spell")
	if wizard.unknown_spells().any(func(id: String) -> bool: return Abilities.ALL[id].get("level", 0) == wizard.level):
		choices.append("the strength to raise a spirit, once they have learned how")
	if not choices.is_empty():
		var last: String = choices.pop_back()
		text += " They have %s." % (last if choices.is_empty() else ", ".join(choices) + " and " + last)
	record(realm, "The college register", text, -1, "risen", wizard.title)


## Writes down a report. `at` is the hundred it names, or -1. `subject` is what
## it's about, of all the things of that sort.
static func record(realm: Realm, source: String, text: String, at: int, about: String, subject: Variant) -> void:
	realm.hear({"week": realm.week, "source": source, "text": text, "at": at, "about": about, "subject": subject})

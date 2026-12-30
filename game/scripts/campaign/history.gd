class_name History
extends RefCounted
## The book that is there to be read when a war begins: how the counties came to it,
## as told by an old clerk who has read too much and been believed too little. The
## last two chapters are about this war, and the rest are the same every time.
##
## It is also where a new player gathers what each side is after, and what to do. He
## never explains that. He tells what he saw and heard, and leaves it to the reader.
##
## He knows only what people know when the war begins. So he can hint that the Foe
## won't settle for less than everything, but not why, and he can't name the wizards it has chosen or
## tell where any creature lives.

const AUTHOR := "Odo of Averel"
const PREFACE := [
	"I am Odo of Averel, clerk, and I kept the accounts of three Reeves, and was thanked by one. I have set down here how the Twelve Counties came to war with the Foe, because I am old, and everybody else who could do it is either dead or busy.",
	"What I saw, I say that I saw. What I was told, I say who told me, unless they asked me not to. Where two accounts disagree I have given the likelier. Where they all agree, I have been more careful still.",
	"I have no magic, and never had any. I hold no office from the witchfinders, and never wanted one. Both have asked me to make this clear.",
	"Read it by daylight.",
]
## Each fills two pages: the first under a woodcut if it has one, and the second beside it.
const CHAPTERS := [
	{"title": "Of the land, and who had it first", "picture": "stones", "first": [
		"Before there were counties there were hills, and in the hills there were people whom it is not lucky to count. The old songs say that they were never driven out. They went in, and shut the door behind them. They wrote down not a word of all they knew, which has been a grief to historians.",
	], "second": [
		"After them came the kings of the west, who rowed out to Inishgarve to be crowned, and asked leave of the stones before they sat down. Then the sea raiders came out of the north, with the ice behind them. They burned everything for three generations, and then settled among the ashes and made the best laws we have, there being no crime that they had not already thought of.",
		"Last came the ploughmen, and the bells. The new faith went up the rivers for as far as the rivers were warm. It reached the wastes late and out of breath, and they still keep a place at table for the old gods there, against their coming home.",
		"So the land had to be shared, and it was done in this way. People had the day, and the valleys. The others had the night, the deep wood, the moor, and the far side of the water. Milk was left on the step. A corner of the field was left uncut, and nobody asked for whom.",
		"I will not say that it was a good peace. Children were lost by it. But both sides kept it for a thousand years, and there was not a scrap of parchment to show for it. I draw the reader's attention to this, as there has been no end of parchment since.",
	]},
	{"title": "Of the new learning, and the fire", "picture": "city", "first": [
		"In my father's time a man in Oldminster ground a lens, and saw that there are mountains on the moon. Another built a clock that did not need to be told the time. A third cut letters out of lead, so that a thing could be said once and heard everywhere, whether or not it was true.",
	], "second": [
		"I cannot be sorry for it. I have worn spectacles for thirty years. But it was noticed that when a thing was measured, something went out of it. Wells that had been holy were found to be wet. And the further the lamps were set along the roads, the further off stood whatever used to wait between them.",
		"Then a third of Oldminster burned in two nights, and nobody had lit it. That much is certain, for they looked for him with great thoroughness. A fire that nobody lit must be somebody's doing, and the people settled on the wizards, who had been their physicians and sellers of weather time out of mind. The universities burned their books of magic, so as to be beforehand. When they had no more books, they began on the authors.",
		"The witchfinders came out of those years. I have known several. They are not all cruel. Most are frightened, and brave about it, which is worse to meet. They hold that all magic is one thing, and that the one thing is a crime. Their Lord Marshal has Oldminster now, and these three winters he has had Saltmarch too, to guard its coast, as he says. All the windows of his tower look inland.",
	]},
	{"title": "Of the college, and its lamp", "picture": "lamp", "first": [
		"When the ashes of the libraries were counted, they came one library short. It had gone west under a load of herring, with the scholars walking beside it, to Caer Luan, where the old princes had a castle in a lake and no more use for it.",
	], "second": [
		"There is a college there to this day. It is not what people think. The roof leaks on the second-best books, and those who teach there have the look of having been up all night with something.",
		"Five kinds of magic are studied there: the fire of the magus, the green craft of the druid, the salt of the sea witch, the long sight of the augur, and what the warlock does. I asked one of the masters if it was wise to teach the last. He said that it was not a question of wisdom, but of doors, and that he would sooner know where they all were.",
		"And there is a lamp. Nobody would tell me who first lit it. It stands in the highest room, and a candle lit from it will keep people's minds their own, in places where minds are apt to be taken. It does not shine far. The further they go from the college, the fewer it will shelter.",
		"I saw it from the road as I was leaving, across the water, when it was nearly night. I am not a fanciful man. I stood there until it was quite dark, and then for some time longer.",
	]},
	{"title": "Of Blackwold, and the Foe", "picture": "palace", "first": [
		"There was a good lord in Blackwold. I insist on it, having read his letters. The wars of the kings went over his land eleven times. Before the twelfth he walked out into the wood by himself, and made an agreement there, so that it should not happen to his people again.",
	], "second": [
		"It has not. They have been safe ever since. Nobody has left that county, and nobody has asked to. The lord had a hunting lodge there, and it has grown a tower for every year since then, though no one has seen a mason.",
		"What he made his agreement with I cannot tell you. We say the Foe, because one must say something. No two people agree on its face. I have spoken with nine who heard its voice, and all nine said that it was very reasonable.",
		"I asked each of them what it wants. Eight did not know, or did not care to. The ninth began to tell me. He said that I would not like it, because it was so nearly right. Then he begged my pardon, and got up, and I am told that he lives in Blackwold now.",
		"He was not the first to go willingly. I don't mean the poor souls that it drives in front of it with pikes. I mean the learned, and people who had lost what they loved best to the new age. There are some that it trusts above all the others. I was given their names once, by someone who then asked for the page back, and burned it, and went to live in another county.",
	]},
	{"title": "Of what each of them would have", "picture": "", "first": [
		"Strangers ask me who is in the right. I begin by telling them who there is, and by then it is usually late.",
		"I dined once with a witchfinder, a courteous man, who had that day taken down a charm from over a cradle. I asked him where it would end. He looked at me as if I had asked where sweeping ends. His is an orderly county. The doors are shut by dusk, and there are more houses than people.",
		"From Blackwold one hears less. A stranger pays a bandit's debts. There is bread in a hungry village, and nobody asks whose, and by spring they speak of the Foe there as one speaks of the weather. Three counties have sent to ask what it would settle for. The answers were very civil. The Reeves had them read out a second time, to find the part where it said.",
	], "second": [
		"Between those two is everybody else. A Reeve once told me that the best lord is one who lives a long way off, and in the north the Jarls say the same, with axes. They have been conquered a good many times, and always by somebody who came to help. They are patient about it, for a while. I hear that in Saltmarch people have begun to sing in the evenings, and that the songs are old ones.",
		"At the college I was shown a map. Somebody had drawn a line across it, in and out among the hills, and rubbed it out and drawn it again, until the paper had worn through. On one side of it was written the word lamps, and on the other nothing, out of politeness. I asked who had agreed to it. No one yet, they said.",
		"I have told that story to a witchfinder, who called it treason, and to a friend of the Foe, who called it a pretty fancy. I never knew the two to laugh at the same thing before.",
	]},
]
const CAUSE := {"title": "Of the cause of this war", "picture": "march",
	"first": "For sixty years the Foe stayed behind its border, and we grew so used to it that mothers in Averelshire frightened their children with the tax instead. There were signs. Bandits had silver to spend with no face on it. Grain was given away in Skarnholt, by nobody in particular. But the witchfinders were all looking west, at the college, and no one was looking east.",
	"then": "Wars are named after what people remember. They are calling this one %s, and this is why."}
const NOW := {"title": "How the matter stands", "first": [
	"The Foe's people are on the road to %s as I write, and will be there within the week. It is the first blow. I do not believe that it is meant for %s, or not only. That is the next place on the way to everywhere.",
	"Nobody is ready. Every Reeve is waiting for another to begin. The witchfinders will fight the Foe, and will not stop there, for they see no difference between the hand that throws the fire and the hand that puts it out.",
	"That leaves the college, which has a lamp, a bad roof, and no soldiers. It has sent for people with a gift and a reason to leave home, and %s are on the road to it. I asked how they had been chosen. The masters looked at one another, and one of them put away a pack of cards.",
], "second": [
	"They have friends in Inishgarve and at home in Caer Luan, and some goodwill in Drummoor. Everyone else will judge them by what they do. In Harrowdene, where four heirs are at law and the roads belong to bandits, they would be thanked for doing anything.",
	"I asked one of their masters how such a thing ends. With nobody left who answers to Blackwold, I was told, and with certain people dead, whose names the college would be glad to have. I asked how else it might end. The master looked up at the lamp, and then asked if I had far to go.",
	"It is said that they could take the whole land by force, and so save it. I was clerk to men who saved things in that way. Remember the lord in Blackwold, who only wanted his people to be safe. In my experience a village remembers who drove off the bandits, and remembers for longer who then went home.",
	"There may be a truce at the end of it: the wild to the wild, and the town to the town, as it used to be, but written down this time. I have cut a pen against the day.",
	"Here I must stop, for I have come to the edge of what has happened. The pages after this one are blank. I have left them so on purpose.",
]}


## One opening of the book. Without a picture, the first page is only words.
class Chapter:
	var title := ""
	var picture := ""
	var first := PackedStringArray()
	var second := PackedStringArray()
	## Whether the second page ends with a map of where the war began.
	var has_map := false


## The book as it is in this war.
static func of(realm: Realm) -> Array[Chapter]:
	var chapters: Array[Chapter] = []
	for row: Dictionary in CHAPTERS:
		chapters.append(_chapter(row["title"], row["first"], row["second"], row["picture"]))
	var story: String = War.CAUSES.get(realm.war, {}).get("story", "")
	var why := _chapter(CAUSE["title"], [CAUSE["first"], CAUSE["then"] % War.in_a_sentence(realm.war)], [story], CAUSE["picture"])
	why.has_map = true
	chapters.append(why)
	var at := War.place_of(realm.war)
	var place := Atlas.in_a_sentence(at) if at >= 0 else "the border"
	var now: Array = NOW["first"].duplicate()
	now[0] = now[0] % [place, place]
	now[2] = now[2] % Words.in_words(Realm.FIRST_WIZARDS.size())
	chapters.append(_chapter(NOW["title"], now, NOW["second"]))
	return chapters


static func _chapter(title: String, first: Array, second: Array, picture := "") -> Chapter:
	var made := Chapter.new()
	made.title = title
	made.picture = picture
	made.first = PackedStringArray(first)
	made.second = PackedStringArray(second)
	return made


## The land as it was when this war began, for the map in the book.
static func at_first(realm: Realm) -> Realm:
	var before := Realm.create(realm.rng.seed)
	var at := War.place_of(realm.war)
	if at >= 0:
		before.threats.assign([{"by": Faction.FOE, "at": at}])
	return before

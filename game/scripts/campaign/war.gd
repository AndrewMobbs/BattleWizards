class_name War
extends RefCounted
## What each war is called, and how it began. The Foe chooses where to strike first
## as a new game is made, and the war is named after something that happened there
## just before. The name is kept in Realm.war, tells its saved games from those of
## other wars, and is what History tells the end of its story from.
##
## Saved games hold these names, so they can't be changed. To add a war, add a line.
## Every hundred that the Foe can strike first needs a few.

const CAUSES := {
	"The War of the Empty Chair": {"at": "Thornkeep", "story": "At the harvest dinner in Thornkeep a chair was found at the high table that nobody had set there, of black wood, and carved better than the Reeve's own. He had it burned. At the next dinner it was back, and there was a cup before it, and the cup was half drunk. On the third night a gentleman was sitting in it. He thanked the Reeve for his patience, and asked when it would suit him to give up the rest of the furniture."},
	"The War of the Walking Hedge": {"at": "Thornkeep", "story": "The hedge at Thornkeep has always been clipped on Saint Loy's day, and in this year the gardeners found nine yards more of it than they had left. They cut it, and in the morning it stood nearer the wall. They measured it by night, with a cord and a lantern, and it was the lantern that was found. The Reeve wrote to Blackwold to complain of the hedge, since it is planted from their side. He was told that it was only coming home."},
	"The War of the Three Keys": {"at": "Thornkeep", "story": "Thornkeep has a gate with three locks, and the Reeve, the steward and the priest have a key each, so that no one of them can open it alone. In one week all three dreamed of a courteous voice that asked to borrow a key, only for the night. The Reeve and the steward refused, and said so at breakfast. The priest said nothing, and ate nothing, and it was seen that his girdle was empty. They have changed the locks since. It is thought that they changed them too late."},
	"The War of the Black Candle": {"at": "Thornkeep", "story": "A pedlar sold candles at the gate of Thornkeep, black ones, and very cheap. They burned well and gave no smell, and it was a fortnight before anyone remarked that a room was darker with one lit than without. By then there was one in every window. The Reeve had them thrown down the well, and the well has been dark at noon ever since. Then the watchmen saw the same small darkness carried along the Blackwold road, in very many hands."},
	"The War of the Reeve's Shadow": {"at": "Thornkeep", "story": "The Reeve of Thornwold rode the bounds of his county in spring, as his fathers did, and came home without his shadow. He made light of it. But the shadow was seen at Gallowdale, and at Mirkhanger, and it had put its mark to certain papers there, in a good likeness of his hand. By those papers Thornkeep was made over to Blackwold, with its woods and its people, from the first snow. The Reeve disowned them. It snowed early."},

	"The War of the Black Fleeces": {"at": "Owlers", "story": "The people of Owlers fetch wool over the border by moonlight, as everyone knows but the customs men. That autumn it came dyed already, a very good black, and at half the price. Coats were made of it from there to Oldminster. Then on one night, in every place, those who owned such a coat got out of their beds, put it on, and walked east. Some were held back by their families. The rest are in Blackwold, and when the Foe's people came to the border, it was noticed how many of them were warmly dressed."},
	"The Moonlight War": {"at": "Owlers", "story": "The moon rose full over Owlers on the feast of Saint Loy, and rose full the next night, and the next. It was full for eleven nights together, and those whose trade needs the dark sat at home and lost money. On the twelfth there was no moon, nor any star, and they went out gladly with their carts to make up for it. The carts came back by themselves in the morning. On the seat of each there was a bill for eleven nights' light, and the date by which it was to be paid."},
	"The War of the Unpaid Toll": {"at": "Owlers", "story": "There is a stone on the border at Owlers where the carters have left a penny, time out of mind, and have not asked who takes it. A new priest came, who was a brave man, and preached that they should pay nobody but the king. There has been no king for some while, so they paid nobody at all. The stone waited for a year and a day, which is lawful. Then a demand was found under every door in Owlers, very neatly written, for all the pennies since the first, with interest."},
	"The War of the Borrowed Lantern": {"at": "Owlers", "story": "A carter of Owlers, being lost in the wood, met a gentleman there who lent him a lantern, and said that he would call for it. It never needed oil. The carter lent it to his brother, and he to his neighbour, until there was not a house in Owlers that had not been glad of it. When the gentleman called, he did not ask for the lantern. He said that whoever had walked by his light had walked in his service, and he had come to see them properly enrolled."},
	"The War of the Nine Owls": {"at": "Owlers", "story": "Nine owls sat along the roof of the wool store at Owlers, in daylight, and all of them looked at one house. Within the week there was a death in it. Then they looked at the next. The people shot at them, and hit them, and were sure of it. When every house in the street but one had been looked at, they all turned their heads together to the west, and looked at Oldminster. It was taken as a declaration, and I do not know what else to call it."},

	"The War of the Cold Fires": {"at": "Deepholm", "story": "The charcoal burners at Deepholm keep their stacks alight from spring to the first snow. On the first night of November every one of them went cold. They were not put out, for the wood was red, and gave light. But it gave no heat, and a man could lay his hand in it, and several did. It was the same with the hearths in the houses, and the candles in the church. Then those who were sitting in the cold round their red fires saw others, a long way off among the trees, and there were a great many of them, and they were coming closer together."},
	"The War of the Green Door": {"at": "Deepholm", "story": "A woodcutter of Deepholm felled an oak, and found a door in the stump, painted green, with a good brass handle. He was a prudent man, and nailed a plank across it. His neighbours were not all so prudent. Each said that they had only opened it to look, and that there was nothing behind it but a stair, going down, and someone at the foot of it who was coming up. He had been coming up for as long as any of them watched. In November they heard him reach the top."},
	"The War of the Woodcutter's Ear": {"at": "Deepholm", "story": "One Jenkin, who cut wood in Deepholm, strayed over the border after a fallen ash, and the wardens of Blackwold took off his ear for it. He kept it in a jar, and showed it at fairs, and there was much indignation, and some money. But the ear went on hearing. Jenkin heard what was said in the hall where it had been cut from him, and he told the Reeve: how many they were, and by which road, and on what night. For this he was laughed at, up to the night that he had named."},
	"The War of the Silent Cuckoo": {"at": "Deepholm", "story": "No cuckoo sang at Deepholm that year, and it was said that there would be no summer. Nor was there. The leaves came out grey, and hung until the frost, and did not fall then. The old people remembered hearing that the wood had once made a bargain with Blackwold, to be one wood again when a year went by without a spring. They took axes to the trees along the border, to have a clear space there at the least. The trees they cut in the day stood again by night, one row nearer."},
	"The War of the Crooked Mile": {"at": "Deepholm", "story": "It is a mile from the church at Deepholm to the last house, and has been walked in a third part of an hour since there was a church. In the autumn it took an hour, and then a morning. The people at the far end sent word that they were well, but that they could no longer see the steeple. Then they sent word that they could see towers. When the road was paced out again it was found to be a mile still. It only no longer went to the same place."},

	"The War of the Spare Goat": {"at": "Troll's Stair", "story": "The people under Troll's Stair have always had one goat more than they need, and left it out at midwinter. Nobody has said why, and the goat has not been asked. This year one Ketil, whose wife was ill, took the goat in again and made broth of it. She mended. On the next night there was a knock, and a voice said, very low down, or from very high up, that it had come about supper. They gave it nine goats. It said that it had friends now, over the mountain, who did better by it than that."},
	"The War of the Seventh Step": {"at": "Troll's Stair", "story": "The great steps in Jotnafell were counted by a surveyor from Oldminster, who found that there were six. The people told him that there were seven, and that he should count again. He did so, by night, for the sake of the argument, and he was right, and there were six. In the morning they saw that the seventh was gone from its place at the top. It had been seen on the pass, going east, and in a while it was seen coming back, and there were others with it, and lights."},
	"The War of the Broken Bell": {"at": "Troll's Stair", "story": "There is a bell below Troll's Stair that is rung when snow comes down, or anything else does. It cracked in the frost, and they sent it over the pass to be mended, because Blackwold was near and Averel was dear. It came back whole, and with a very sweet tone. Only no one could hear it who was in danger. Three farms were lost before that was understood. By the time that they had thrown it in the lake, the whole valley had been wondering for a week why it was so quiet."},
	"The Giants' Road War": {"at": "Troll's Stair", "story": "The first road in Jotnafell was laid by giants, going away, and grass has grown on it for a thousand years. That summer the grass was found cut. In August the milestones had been set upright, and in September there was fresh gravel, and the bridge at the top had been mended with stones that no team of oxen could have moved. The people were glad of it at first, having asked their Jarl for the same thing for forty years. Then someone thought to read the milestones. They gave the distance from Blackwold."},
	"The War of the Long Shadow": {"at": "Troll's Stair", "story": "The Black Palace is four days' ride from Troll's Stair, with mountains between. Yet on the evening of the equinox the shadow of a tower fell across the pass, and lay down the valley with its point at the church door. Every evening it was a little longer. The priest had a line cut in the stones to mark how far it came, and the sexton cut another, and another, through the nave. On the day it touched the altar the sun did not rise in the valley until noon, and those who had come by night were already there."},

	"The War of the Copper Crown": {"at": "Bleakrigg", "story": "They took up the floor of the old mine at Bleakrigg to see if there was anything beneath it, being hungry, and there was a king. He sat in a chair of ore, with a copper crown on him, gone green. They took the crown to sell. A merchant from Blackwold gave a great price for it, and seemed pleased, and asked to be shown the head that it came from. Since then there has been digging every night under Bleakrigg, though the mine is shut, and it does not come from above."},
	"The War of the Kind Offer": {"at": "Bleakrigg", "story": "In the third year that the crops failed at Bleakrigg, there came grain from over the mountain, forty sacks, and no letter. In the fourth year there were eighty, and a letter, which only hoped that they were well. In the fifth they wrote back, to ask what was owed. The answer was that nothing was owed between friends, and that friends would be coming to stay. The people of Bleakrigg wrote again, at once, that they had no room. They were told not to trouble themselves. It would be made."},
	"The War of the Last Loaf": {"at": "Bleakrigg", "story": "A widow of Bleakrigg had one loaf left at midwinter, and gave half of it to a stranger. He was much moved. He said that the loaf should never grow less while she lived, and it did not, and all the valley ate of it until the spring. Then she died, being old. The loaf was opened, and I will not write what they found that they had been eating. The stranger came to the burial. He said that they were all of one household now, and he had brought the rest of the family."},
	"The War of the Sealed Gallery": {"at": "Bleakrigg", "story": "When the mine failed at Bleakrigg the last gallery was walled up, and an iron door was put in the wall, and an iron bar across the door. No one now living knew the reason. Traders from Blackwold offered to buy old iron, at more than new iron costs, and the people had children to feed. They sold the bar, and it was a hard winter, and they sold the door. They were honest, and wrote to the traders to say that there was a noise. The traders answered that they would come and see to it themselves, in numbers."},
	"The War of the Second Harvest": {"at": "Bleakrigg", "story": "At Bleakrigg the barley failed, and was ploughed in, and in November it came up again. It was tall, and black, and stood in the snow. The people were afraid of it, but they were more afraid of the winter, and they cut it, and it was good. Then there came a man with a ledger, and a cart as long as a street. He said that he had sown the second harvest and they had reaped it, which was very well, and that it only remained to bring in the third. He looked at each of them when he said it."},
}
const SHAPE := {"at": TYPE_STRING, "story": TYPE_STRING}


## Names a new war after the Foe's first attack. `taken` are the names of wars that
## the player has saved games from, to be left alone if there is any other.
static func begun(realm: Realm, taken: Array = []) -> String:
	var at := first_blow(realm)
	var fitting := CAUSES.keys().filter(func(name: String) -> bool: return at < 0 or CAUSES[name]["at"] == Atlas.name_of(at))
	var fresh := fitting.filter(func(name: String) -> bool: return name not in taken)
	return _pick(fresh if fresh else fitting, realm.rng.seed)


## What a war is called that was saved before they had names. It has to come out the
## same for every game that is saved from it, so it goes by what doesn't change.
static func of_old(from_seed: int) -> String:
	return _pick(CAUSES.keys(), from_seed)


## Where the Foe means to strike first in a game that has only just begun, or -1.
static func first_blow(realm: Realm) -> int:
	for threat in realm.threats:
		if threat["by"] == Faction.FOE:
			return threat["at"]
	return -1


## The hundred that it was fought over first, or -1.
static func place_of(name: String) -> int:
	for i in Atlas.COUNTIES.size() * Atlas.HUNDREDS:
		if name in CAUSES and Atlas.name_of(i) == CAUSES[name]["at"]:
			return i
	return -1


## Its name as it's written in the middle of a sentence.
static func in_a_sentence(name: String) -> String:
	return "the " + name.trim_prefix("The ")


## The realm's own luck is left alone, so that a name changes nothing else.
static func _pick(names: Array, from_seed: int) -> String:
	return names[posmod(hash(from_seed), names.size())]

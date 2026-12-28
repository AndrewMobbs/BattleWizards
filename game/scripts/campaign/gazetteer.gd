class_name Gazetteer
extends RefCounted
## What is told of each county and its hundreds from before the war, in the order
## of Atlas.COUNTIES. What has happened since is in Annals. Creatures can be moved
## to other lairs, so nothing here says where any of them live.

const COUNTIES := [
	{"story": "Kings came to Inishgarve to be crowned, when there were kings, and rowed home again quickly. No army has ever wintered here. The college has always been welcome, and so has the last boat out.", "hundreds": [
		"The fort was old when its first song was made. Nobody has ever finished counting its stones.",
		"The monks left, but the bell is still rung, by whoever is passing.",
		"They pay no rent here, and tell no one's rent collector why.",
		"Families claim cousins among the seals, and mend their nets with care.",
		"A great stone stands by the road. It has been moved four times, and gone back.",
		"The turf is cut in the old strips, and the last strip is left for the neighbours."]},
	{"story": "When the lowland universities burned their books of magic, the ashes were one library short. Caer Luan had it by then, and the scholars too. The mountains keep its secrets, and its people have lived beside the college for so long that they send it their difficult children.", "hundreds": [
		"The old princes left their castle in the lake to the college, and asked for nothing but a room. Their harps still hang in it, and play when it is about to rain.",
		"Its harbour sent ships to every coast once. Now it waits for a few of them.",
		"A saint asked for as much land as a bird could fly round, and chose the bird carefully.",
		"Whoever asks the way through the wild valley is told a different one each time, and all of them are wrong.",
		"Tin was dug here before iron had a name. The deepest gallery was closed from the inside.",
		"The black marsh. Its people know which lights to follow, and it isn't the bright ones."]},
	{"story": "Drummoor was fought over by two kings for ninety years, and neither could find the other in the mist. Its clans kept the peace afterwards by never agreeing who had won. They like the college well enough, and don't care to be told so.", "hundreds": [
		"Every clan has a key to the gate, and each believes that it has the only one.",
		"Every traveller adds a stone to the cairn. The college's have been carried a long way, and people remember it.",
		"The water is the colour of strong ale, and keeps what falls in it for a thousand years.",
		"The cattle road comes through here. So did the cattle thieves, who are now its best families.",
		"Nine stones on a hill. Some have counted ten, on a bad night.",
		"Baskets from here are sold as far as Oldminster. What the weavers sing to the withies is not."]},
	{"story": "Sea raiders settled Hrafnmark when they grew too old to raid. They brought their laws, which were good, and their feuds, which were better. A raven is still fed at the Jarl's table in case it carries tales.", "hundreds": [
		"The Jarl's hall is roofed with the keels of nine ships, and they all still have their names.",
		"The river is cold enough to keep fish and grudges fresh until spring.",
		"The headland has worn down the middle, as if something had once lain round it.",
		"Free people meet here to make the law. Nobody may carry a blade, and everybody asks where theirs is.",
		"A poet was given this land for a verse in praise of a Jarl, and lost it again for the second verse.",
		"The ice came down to the shore in their great-grandparents' day. They say that it's thinking about it."]},
	{"story": "Skarnholt was settled by those who lost the argument in Hrafnmark. The winters are longer here, and so are the memories. In a bad year one of the Foe's friends comes by with grain, and doesn't mention a price.", "hundreds": [
		"A hall on a ridge, with a door on every side, because the snow can choose any three of them.",
		"The shepherds here count in a language that they don't otherwise know.",
		"There are barrows all along the ridge, and people take off their hats to them.",
		"The fires are lit early here, and nobody goes out for more wood.",
		"A long ridge of rock stands up out of the fields. The farmers say that it was an island, and that they were fishermen.",
		"The fell belongs to a family called Grim, who are cheerful, and tired of being asked."]},
	{"story": "The roads end in Jotnafell. Its people say that giants laid the first of them, going the other way. It pays its taxes in copper and in excuses, and what comes over the passes from Blackwold is seldom spoken of in the valleys.", "hundreds": [
		"The hall was built for somebody taller. The Jarl has steps up to the chair.",
		"Two cliffs and a wall between them. It has never been stormed, and seldom been visited.",
		"The white fell. The snow on top is old enough to have a name, and it isn't polite to use it.",
		"The steps are each as high as a man. The people below keep goats, and are careful to have one to spare.",
		"The mine failed, and then the crops did. Some here have heard a kinder offer from over the mountain.",
		"They keep a fire on the hill all winter, for travellers, and to see who comes to it."]},
	{"story": "Averelshire grew rich on wool, and spent it on churches with clocks. It tried its last witch a hundred years ago, and has been a little ashamed ever since. It would like to be left alone to do its accounts.", "hundreds": [
		"The Reeves of Averel have dined here for three centuries, and have the bills to prove it.",
		"The market is held under the great clock. The witchfinders preach there on market days, and draw a crowd.",
		"The hedges are cut square here, and so are the opinions.",
		"The ploughmen go round the barrow, though they can't tell you why. They have lost a field's worth by it.",
		"The moor was common land, until someone found the papers. The papers have since been mislaid.",
		"A king crossed the river here, running away. The inn has kept his bill."]},
	{"story": "Nobody planted Thornwold, and nobody has managed to clear it. Charcoal burners, foresters and people who would rather not say have lived in it since before the counties had borders. The dark over the hill at Blackwold used to be the same wood.", "hundreds": [
		"The hedge round the keep was a wall once, or the wall was a hedge. It has kept out both sides.",
		"The charcoal burners work here by night, and tell each other's fires apart by the smell.",
		"Three women lived here in three cottages, and were left in peace, until the third was built.",
		"The trees stand close enough here that the snow doesn't reach the ground.",
		"They used to fetch wool across the border by moonlight. Those who buy from Blackwold find it hard to stop.",
		"The foresters have held their court under the oak for so long that it is asked to vote."]},
	{"story": "There was a good lord in Blackwold once, who was afraid for his people, and made an agreement to keep them safe. They have been safe ever since. Nobody has left, and nobody has asked to.", "hundreds": [
		"It was a hunting lodge. It has grown a tower for every year since, and nobody has seen a mason.",
		"The old frontier. The armies that came this far are still on the hill, standing in their ranks.",
		"The sun is seen here at midsummer, by special leave.",
		"The first judge of Gallowdale hanged the guilty, and the second was in more of a hurry.",
		"The pines ring when they are struck. The woodcutters gave up when something answered.",
		"The mere gives back a reflection a moment late."]},
	{"story": "Harrowdene had the best land in the south, and four heirs. While they went to law about it the watch went unpaid, and those who had been the watch found other work on the same roads. Decent people here would thank anyone who did something about it.", "hundreds": [
		"The Reeve has the castle, the seal, and nobody to send anywhere.",
		"The toll house on the west road is well run, but not by anybody that the Reeve appointed.",
		"The abbey gave alms to any who knocked. In the end they stopped knocking.",
		"Six mills stand on one river, and each miller will show you where the other five cheat.",
		"The witchfinders brought in the harvest here in the bad year, and haven't been forgotten.",
		"Drovers used to sleep here on the way to market. Now they go round."]},
	{"story": "Oldminster is where the printing presses are, and the lens grinders, and the witchfinders' school. A fire that nobody lit burned a third of the city two generations ago. Its people decided who was to blame, and have been very orderly since.", "hundreds": [
		"The bishops moved out for the Lord Marshal's officers, who have kept the wine cellar and lost the key to the chapel.",
		"Forty printers in one street, and a licence on every door.",
		"Every window had a candle in it after the fire. The custom is kept, and the names of those who forget.",
		"Two bishops fought a battle here over the date of a feast. It is still held on both days.",
		"Ships from here carry telescopes out, and bring back maps with less sea on them each year.",
		"The new looms do the work of ten. The other nine have joined the witchfinders."]},
	{"story": "Saltmarch was sea until its people drained it, and they have never owed the land to anybody. The witchfinders came to guard the coast for one winter. That was three winters ago. The dykes are still kept by the people who dug them, who meet after dark and don't only talk about dykes.", "hundreds": [
		"The Lord Marshal built it to watch the sea. All its windows look inland.",
		"The salt pans have been worked since before there was a king to tax them.",
		"Eels pay the rent here. An honest landlord gets the short ones.",
		"The boatyards built a fleet for a war that ended first. Several of its guns were never returned.",
		"At high tide the warehouses can only be reached by boat, which suits those who use them at night.",
		"The church is Saint Loy's, who mends what others break. The bell ringers have been practising a tune of their own."]},
]


static func of_county(county: int) -> String:
	return COUNTIES[county]["story"]


static func of_hundred(hundred: int) -> String:
	return COUNTIES[Atlas.county_of(hundred)]["hundreds"][hundred % Atlas.HUNDREDS]

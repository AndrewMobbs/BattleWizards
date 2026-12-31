# Battle Wizards: design document

Status: a [playable prototype](../game/README.md) of the whole campaign and its battles, from the first week to the treaty. What has been designed but not built is listed under [Not in the game yet](#not-in-the-game-yet).
Last checked against the game: 2026-12-30

Each point is marked by how settled it is:

- **Decided**: agreed, and only changed deliberately.
- **Leaning**: the current preference, still being explored.
- **Proposed**: a recommendation that has not been agreed yet.
- **Open**: still needs a decision (see [Open questions](#open-questions)).

## Concept

**Decided**

- A turn-based tactical squad game inspired by the original X-Com and Rebelstar 2, with wizards and magic in place of science fiction.
- The player controls a squad of wizards who move and fight across a map.
- Maps cover a wide variety of terrain, both urban and natural. Units can enter buildings and move between floors.

## Tone

**Decided**

- Grim, with room for anti-hero tropes and darker magic. Elric is a reference point.

## Setting

**Decided**

- A fantasy land heavily based on real Europe and Britain in the 15th and 16th centuries. The wars of religion, the witch trials and the start of the age of exploration are all material to draw on.
- It is a fantasy land, not a historical Europe. Places and faiths are invented but echo real ones, and themes and myths are mixed and matched to suit the story.
- The myths are mainly Celtic and Norse. This world's equivalent of Christianity reached the north late and weakly, so the northern wastes are still Norse, with Jötunn.
- The west is a rugged Gaelic coast.
- Creatures from mythology are real, but have been pushed out of the growing cities and the settled lowlands around them.
- Forests are still dark and unknown. Wild coasts and barren moors are ethereal, in-between places.
- Bows and swords are used alongside pike and shot. Technology must not overpower magic.
- Buildings show how close a place is to the modern world. Half-timbered, tiled buildings are the newest and most prestigious. Medieval castles, monasteries and guildhalls survive. Rural villages have rougher houses, down to turf houses at the wild edge.

**Leaning**

- A coming enlightenment is "unweaving the rainbow" and pushing magic to the edges of the world.
- The Tuatha Dé Danann, Morgan le Fay and the Cailleach appear in the west. Existing legends already fit: the Tuatha Dé went to live under the hills after they were conquered, and the Cailleach shaped the mountains, brings the winter and herds deer.

**Proposed**

- Mythical beings are not simply monsters. Some are enemies, some can be bargained with, and some have good reason to side with the Foe.
- Guns are frightening but limited. One loud shot goes through armour, then the gun is slow to reload. The smoke blocks sight, and rain or Water magic spoils the powder.
- Iron weakens magic and hurts fairy folk, as in folklore. This is why the settled, iron-working lowlands have so little magic left.
- Regions, each with its own set of building and terrain pieces for the map generator:

| Region | Buildings | What lives or fights there | Effect on magic |
|---|---|---|---|
| Towns and cities | Half-timbered and tiled houses, guildhalls, walls | Watch, witchfinders, pike and shot, bandits | Weakest |
| Settled lowlands | Villages, farms, monasteries, castles | Bandits, soldiers of the religious wars, the possessed | Weak |
| Dark forest | Charcoal burners' huts, ruins | Outlaws, beasts, older things | Strong |
| Moors and western coast | Stone and turf cottages, standing stones, mounds | The Tuatha Dé, the Cailleach, sea creatures | Strong and unpredictable |
| Northern wastes | Turf longhouses, timber halls | Norse raiders, Jötunn, the dead | Strongest |

## Story and enemies

**Decided**

- The theme is holding back the dark.
- The enemy behind everything is the Foe: unknown, ethereal, and in the mould of a Lord of the Dark.
- Early levels are against outlaws and bandits under the Foe's influence. The player does not yet know that anything connects them. (The prototype differs: the opening book and the aim of the game name the Foe from the start, and the first bandits serve nobody.)
- As the plot unfolds, a single controlling evil becomes clear, and the enemies grow more powerful: possessed individuals, minor wizards, spirits and so on.

- Three sides want three different worlds:

| Side | What they want | What they believe |
|---|---|---|
| The player | A lasting truce that divides the land between science and magic | The two can live in harmony |
| The Foe | To conquer the lands and make magic dominant | No compromise can last, so one side must dominate the other |
| The witchfinders | To purge magic from the world | All magic is hateful |

- The game can hint that our own world is the one where there was no truce, and science won.
- Religion against science is not part of this story. The witchfinders' goal is simply an end to magic.

**Proposed**

- The player learns the Foe's reason gradually. At first it is only a darkness. The truth comes out around the time of the enemy wizards, some of whom joined willingly and can argue their case.
- The squad's victories have a cost: defeating the Foe also removes something that was holding the enlightenment back. The ending asks what the player will save, and how.
- Each stage of enemy teaches the player something new:

| Stage | Enemies | What they add |
|---|---|---|
| 1. Bandits | Outlaws with blades and bows | Movement, cover, melee and basic spells. Small signs that something is wrong |
| 2. Possessed | Villagers, soldiers and former bandits | They feel no fear or pain. The squad can kill them or try to free them |
| 3. Wizards | Minor wizards serving the Foe | Enemy magic, wards and counterspells |
| 4. Named wizards | The Foe's chosen at their strongest, with spirits they have raised | Fighters that wood and fists can't hurt, and that go when their wizard falls |
| 5. The Foe | Its chosen servants, and finally the Foe | Everything combined |

- The Foe learns. It has watched the squad through its servants, so later enemies respond to the tactics the player relies on.
- Raising a spirit has a cost in the story as well as in energy: people who see it turn to the witchfinders, most of all when a Warlock raises the dead.

### The Foe's wizards

**Decided**

- Some of the Foe's wizards are named characters. The game plays them on the county map as well as in battle, and they last from one battle to the next.
- The rest are ordinary wizards who take the place of bandits and archers.

**Proposed.** Built in the prototype, as a starting point to tune.

There are five named servants, called the Foe's chosen: one for each school of magic. Each lost something real to the enlightenment and joined willingly, so they can carry the truth about the Foe's reason.

| Name | School | What the enlightenment took |
|---|---|---|
| Lady Rohese | Magus | Her family judged the guilty by fire, until the town bought a fire engine |
| Brother Fenn | Druid | The abbey garden he kept, sold for the lead on the roof |
| The Widow Carrow | Sea Witch | The ships she sang ashore, once somebody built a lighthouse |
| Piers Gaunt | Augur | His place as a king's astrologer, once a telescope found mountains on the moon |
| Master Crake | Warlock | His place at the college, when it began to say that some things are better not known |

- **On the map**, each of them guards the Foe's land, leads an attack, corrupts a county from inside, or hides. When a group nears Blackwold, up to three hurry home to meet it.
- **They travel on foot**, three steps a week, as the college's groups do. Land that the college or the witchfinders hold takes two steps to enter, and they go round the college and any group. They corrupt nothing on the way, only lead attacks they can reach in time, and only come home to guard if they are near enough. A group that meets one on the road can hunt them. After a defeat they go to ground where they were beaten, and set out again from there.
- When the Foe has no land left, those who live wait until all are well, and then three make their way to one place and hold it.
- One who is left to work in a county adds to its corruption every week, and in the end raises a hundred there for the Foe. A group can hunt them down.
- The player knows where one is if they lead an attack, if a group is close, if they are in a county where the college holds land, or if a report has placed them.
- **In battle**, they use the same spells as the player's wizards, act twice a turn, and leave when badly hurt. They come back after some weeks. They remember who hurt them, call that wizard by name, and go for them first.
- They can only be killed by being brought down before they get away. Each that dies leaves an artefact. If the hundred they are in is the last the Foe has, they fight to the death.
- **The ordinary ones** are sworn blades, who fight hand to hand and can drain life, acolytes, who throw a cold green light, and adepts, who lead them. Everyone at the Black Palace is one of these. Elsewhere, the more corrupt the county, the more of them there are among the bandits.

### Reports

**Decided**

- The player isn't told what the Foe's wizards are up to. Instead, reports come in from augurs, spies and gossip: the Foe's movements, the witchfinders' plots, monsters and so on. There are only a few each week.

**Proposed**

- The college register notes when a wizard reaches a new level, with a button that opens their page. These come on top of the week's reports.
- One or two reports a week. Each is about something real, but most of what goes on is never heard of.
- Each side plots one attack a week ahead of the attacks that are marked on the map, and goes through with it three times in four if it still can.
- An augur at the college or a spy names the hundred. Gossip only knows the county. One of the Foe's wizards who is placed by a report is marked on the map until they move.
- Nobody knows the names of the Foe's wizards until they have met them in battle.

**Open**

- What a particular augur can do at the college to hear more.

### Creatures of the wild lands

**Decided**

- In the north and west, the squad sometimes fights people in their villages and sometimes monsters in the wild.
- The Foe's wizards will control monsters later.

**Proposed.** Fourteen creatures from Celtic and Norse folklore have been modelled, and there are rules and a place to live for twelve kinds that can be fought in the prototype. The Cailleach, the washer and the huldra can't be fought yet. The cú sídhe looks like the cù-sìth, which is the same creature in another country. Sources and sizes are in [art/beasts](../art/beasts/README.md). The table gives the idea for each, and what follows it says how much is built.

| Creature | Where it could live | An idea for fighting it, or not |
|---|---|---|
| Nuckelavee | The sea-loch at Skaldic, in Hrafnmark, where no river runs | Its breath sickens everyone downwind. It can't cross fresh water, so a Sea Witch can hold it off |
| Kelpie | The river in Glenshiel, in Drummoor | Looks like a stray horse. Whoever touches it is stuck fast, and it makes for the water |
| Ceffyl dŵr | Nant Gwyllt, beside Llyn Luan, in Caer Luan | The Welsh water horse. It carries people off and drops them |
| Aughisky | The sea-loch at Sealstrand, in Inishgarve | The Irish water horse. A fine mount until it smells the sea, and then it eats its rider |
| Cú sídhe | Cloghmor, in Inishgarve | The cù-sìth as the Irish know it |
| Cù-sìth | Drummoor | It barks twice as a warning. On the third bark, anyone out in the open is struck with terror |
| Twrch Trwyth | The shore at Morfa Ddu, in Caer Luan, where he swam in from Ireland | Charges straight through walls. The treasures in its crest are worth having |
| Cailleach | The high moors, in winter | Too strong to fight. She freezes the ground each turn, and can be bargained with |
| Washer at the ford | Any river crossing | Not an enemy. The shirt she washes belongs to one of the squad, which warns the player |
| Redcap | A ruined tower at Withy Moss, in Drummoor | Quick for his size. His cap must stay wet, so he hunts whoever is bleeding |
| Draugr | The barrows at Frostheim, in Skarnholt, and Bleakrigg, in Jotnafell | Ignores wounds until it is beheaded or burned. Meeting its eyes costs morale |
| Troll | Troll's Stair, in Jotnafell | Slow, and as hard as rock. Sunlight, or a good imitation of it, turns it to stone |
| Varg | Ulfdal and Varghol, in Skarnholt, and Hvitfell, in Jotnafell | Hunts in packs, and drags away the wounded |
| Lindworm | Ormsness, in Hrafnmark | Spits venom that blinds, and coils round one victim |
| Huldra | Hollow Pines, in Blackwold | Lures one wizard away. She repays kindness, and an insult |

How they fight in the prototype. The numbers were set by simulated battles, so that a lair costs six level 3 wizards about a quarter of their health, as a castle does:

| Creature | Health | How it fights now |
|---|---|---|
| Varg | 75 | Very fast, in packs of seven to nine, and the only one that any fright can drive away |
| Redcap | 100 | A gang of nine to eleven with pikes, in and around a ruined tower |
| Draugr | 130 | Slow, fearless and heavy, with an old sword. Ten to thirteen rise together, and their dead stare takes nerve |
| Cù-sìth | 210 | Fast. It worries at whoever is close, and its howl takes nerve from one victim at a distance |
| Kelpie | 240 | Fast, and kicks hard |
| Ceffyl dŵr | 230 | The fastest of the big ones. Whoever it hits is thrown 3 m, and is hurt more against a wall or a rock |
| Aughisky | 200 | Its bite gives it back 15 health |
| Cú sídhe | 160 | As the cù-sìth |
| Troll | 520 | Slow. The hardest blow of all with its club, and it hurls rocks from a distance |
| Lindworm | 740 | Bites, and spits venom from a distance |
| Twrch Trwyth | 640 | Gores people and throws them 2.5 m, and shoots venomous bristles from a distance |
| Nuckelavee | 850 | A long reach, and foul breath that hurts from a distance |

- All but the varg know no fear, so a Warlock can't break them. A Druid's fylgja scares those that are animals: the varg, the hounds, the water horses and the lindworm. Twrch Trwyth was a man once, and isn't fooled. The hounds and water horses have 1.6 times a bandit's nerve, the varg 1.8 times and the lindworm 2.2 times, so it takes two or three blows from it to shake most of them, and more to drive them off. The big ones act twice in a turn, or three times if there is only ever one of them, and are too heavy to be pushed.
- Creatures hunt together. One cry wakes the whole lair. They know where people are by scent, creep up out of sight until most of them can strike at once, and then all go for one wizard, preferring anyone hurt or alone. After two turns of waiting they come on anyway.
- A lair has as many creatures as would match eight people, and one more for every eight weeks up to ten, however few people live in the county.
- Each creature lives in the country its stories come from, beside the right kind of water. The geography comes first, and creatures are moved to suit it. The reasons are in [art/beasts](../art/beasts/README.md).
- Fifteen named hundreds are lairs. People hold the rest of the north and west. Clearing a lair pleases the county, but a lair doesn't take a side.
- **Monsters come out of their lairs.** Now and then one overruns a hundred nearby, or takes its own lair back from whoever holds it. The hundred belongs to nobody then: there is no law there, less of it in the rest of the county, and the monster is who the squad has to fight.
  - They keep to the wild country of the north and west, and never take a castle. Those that live in water keep to the sea, or to hundreds with a lake or river. No more than three are away from home at once. The Foe's land is left alone.
  - The college always hears of it a week before. A group that is there when the monster comes keeps it away.
  - When a hundred is freed, it goes back to the college if it was the college's. If not, the player keeps it or hands it back, as with bandits.
  - **Decided:** beaten monsters come back, but not very quickly. It takes 18 to 26 weeks (the numbers are being tried). Each lair's hoard can only be found once.
  - The four lairs in Inishgarve and Caer Luan are quiet when the war begins, because the college rules there. They wake between the third and the fourteenth week.
  - A hundred with a monster in it can't declare for the college, and ruling its county doesn't clear it. But it doesn't count against whoever rules the county either, or a few monsters would bring down the college.
- The special ideas in the first table, such as sunlight on trolls and fresh water against the nuckelavee, are still to be built.

These creatures are older than the Foe and owe it nothing. Some could become allies of the college, and some could be driven or enslaved by the Foe. Witchfinders would hunt them all.

## Campaign

**Decided**

- The campaign is played on a world map, in the style of Total War. Battles take place on separate tactical maps.
- Tactical maps are procedurally generated.
- A college of magic is the squad's base and home. Its model is the Cueva de Salamanca, and emphatically not Hogwarts.
- The wizards are characters who develop over the campaign. The player chooses a squad from them for each mission.
- Injured wizards need time to recover after a mission, so the player rotates squads and needs depth on the bench.
- Wizards travel in groups of up to eight, and everyone in a group joins its battles. Several groups can be out at once. They go back to the college to regroup and reorganise.
- Two groups never fight in the same battle.
- Hostile country slows a group down, and fighting in Blackwold is hard. Marching straight there, taking the Black Palace and tidying up afterwards shouldn't be an easy win.
- The game starts with six trained battle wizards, and the college builds up from there. A test game has a larger roster.
- If the college falls, the game is lost. It also falls when the college holds fewer than three hundreds of Caer Luan, because the county then breaks away.
- The game is won by taking or freeing every county, including the Foe's base. That lies in a dark forest beside tall mountains, at the edge of civilization.
- Learning new spells means staying at the college and missing missions. So does making magic items, which gives those who stay behind something to do.
- The strategy side (world map, college, recovery and learning) is built after the tactical game. Both are now playable.

**Proposed**

- The place on the world map sets the battle map: its terrain, buildings, weather, time of day and how far the Foe's influence has spread.
- Maps are generated from a stored seed, and lasting changes are saved with it. Returning to a place shows the same map, including what was burnt or knocked down.
- Buildings and landmarks are hand-designed templates placed by the generator, so interiors make tactical sense.
- Major story battles use a hand-designed centrepiece inside generated surroundings.
- Every generated map is checked before use: the goal can be reached, both sides have cover, and nobody starts exposed.
- The world map is turn-based. The Foe's forces move and spread while the groups travel.
- The roster grows to about 12 to 16 wizards, so that injuries and study force real choices about who goes.
- The first strategy version is playable. Its rules are below as a starting point to tune:
  - A turn is a week. Each group has three steps, and takes at most one action. A hundred takes one step to enter, or two if the Foe or the witchfinders hold it or if nobody holds it and less than 16% of its county supports the college. Two groups can't stop in the same hundred, except at the college.
  - A ruled county pays 10 riches a week for each level of its people. Unwilling people pay half. The college brings in 15 a week of its own, and each wizard costs 3 to keep. Riches buy gifts, garrisons, new wizards, goods and the materials for magic items.
  - Attacks by the Foe and the witchfinders are shown a week ahead, so the player chooses which to meet.
  - Independent hundreds where at least 40% support the college, and more than support the Foe and the witchfinders together, join without a fight.
  - Every castle the player holds is a hidden door to the college and to the others. Going through takes a group's whole week, so it must start the week at one of them. The lamp only shines through, so that bigger groups can go further, once the player rules the county. Groups are only made and changed at the college itself.
  - A group in a hundred that is attacked can defend it or retreat. Retreating takes the rest of its week, brings the comatose along, and leaves the garrison to its usual chance. A group with no friendly or neutral hundred to go to has to fight, and so does one at the college.
  - If the college is attacked while fit wizards are idle there, they must form a group to defend it.
  - Rebellion has three answers: independence, gifts, or force. Force adds 30 to corruption, and at 75 the county goes to the Foe.
- In simulated campaigns, doing nothing loses in about 88 weeks, as measured on 2026-12-28. The rest of these figures are from before the Foe had wizards, and the long game is harder now. Ruling only the counties that accept magic and freeing the rest won most often. Ruling everything by force hardly ever won, because it feeds the Foe. A win took about 90 weeks and 60 battles.
- To win, the player must also kill all five of the Foe's chosen. If the Foe loses all its land they hide, heal, and come back somewhere together. Once all five are dead and the Foe rules no county, the hundreds it still holds go free.
- **Decided:** each campaign is a war with a name of its own, which its saved games go under. There are two autosaves for each war, the latest and the previous, and those that the player makes are named by the week.
- A new campaign opens with a book by a late medieval clerk, Odo of Averel: the land and its old agreement with the wild, the new learning and the witchfinders, the college and its lamp, the lord of Blackwold and the Foe, what each side would have, and the cause of this war. The war is named after the Foe's first blow, which is planned before the book is written. There are 25 such names, five for each place where the Foe can begin. Odo doesn't know who the Foe's chosen are, and says so.
- **Decided:** the book is slightly vague rather than didactic. A new player should come away with an idea of what the witchfinders, the Foe, the free counties and the college are after, but from what Odo saw and heard, not from being told.
- A won campaign ends with a parchment treaty: two verses, how the war was won, what is agreed, and signatures under seal. The game keeps a chronicle of counties won, hundreds that joined willingly and where each of the Foe's chosen died, so that no two are alike. There are three kinds:
  - A truce, which the witchfinders or the free counties sign as well.
  - The peace of the college, if it rules nine counties or more. Nobody else signs, and it sounds a little like the Foe.
  - The last treaty, if it rules one or none, when magic is nearly gone.
- A simulated good player who marched straight on Blackwold won 16 games in 16 before the Foe's wizards and the lamp, usually by week 12. Now they win 5 in 16, none before week 25.
- **Decided:** difficulty goes up in small steps, each one played before the next.
  - Step 1: half as many enemies again when attacking hostile country, up to 16. That is land held by the Foe or the witchfinders, or where few people support the college. The simulated march on Blackwold then wins 0 in 16.
  - Step 2, not built yet: people who fight hand to hand strike more than once in a turn. Until then, they are usually brought down after one blow or none. Only big creatures and the Foe's chosen act more than once so far.
- Castles are fought over on a map of their own: a moat, a causeway and gatehouse, a footbridge to a back gate, and walls that can be walked along or breached. The gatehouse is the same on both sides, so that the walk goes on through it, over the balcony. In kinder country the corner towers are open to the sky, with a winding stair up from the wall walk, and archers may stand on them. On moors, wastes and mountains they have pointed roofs and are solid. The stone, roofs and banners change with the county and its holder.

### Counties and hundreds

**Decided**

- The world map is made of counties, and each county of hundreds, the old English word for a small district. A battle is fought over one hundred.
- The map has about a dozen counties of six hundreds each. It must feel big, with the wild west, the settled lowlands and the northern wastes each a place of its own.
- Each county is ruled from a castle or palace. To take the county, a side must take the castle and at least half of the hundreds.
- A hundred's battle map is generated, and is the same every time anyone fights there. Damage to its buildings and land lasts.
- Buildings are gradually repaired as time passes.
- Most counties start independent. The player and the Foe each start with a foothold.
- The Foe takes counties. The player and the witchfinders fight back.
- The longer the Foe has held a county, the more corrupt it is: its people are enslaved to dark magic overlords, monsters roam freely, and the dark magic elite build magical castles and palaces. Counties that haven't been held for long are easier to recover.
- Population feeds power and riches. The lightly populated outlying counties are easier for either side to take. Cities and lowlands naturally resist more.
- The player chooses whether to rule a county. Ruling brings its benefits but leaves it open to magical takeover by the Foe. An independent county gives the player nothing.
- Witchfinders are independent factions of ordinary people with pikes, guns and a cause. They free every county that is controlled by magic, the player's included.
- The player can fight the witchfinders to take a county.
- Ruling a county has a cost, so that the player doesn't become the Foe in disguise and take the whole map for magic.
- Most counties don't accept magic, and will rebel against a magical ruler. The player starts in counties that do accept it. The Foe starts in a county already under their thumb.

**Proposed**

- The castle stands in one of the county's hundreds.
- Not every hundred needs a battle. Those that welcome magic, or that the player has protected, can declare for them.
- The castle can be attacked at any time, but each hundred taken weakens its garrison.
- The castle shows who rules: a plain keep at first, and a magical palace once the Foe has held it for long. So far only Blackwold has a palace, and other castles change their banners. The Foe's palace has a map of its own, after Corvin Castle: uneven towers with steep roofs, on a rock with a ravine round it.
  - Its seven walls are all different lengths and none of its corners match, so that it doesn't play like a plain castle with another skin.
  - The bridge goes to an outwork on a pinnacle and bends there before the gate, in view of the walls all the way. A watchtower stands over the bend, with a winding stair inside and two of the enemy on top, so the outwork has to be fought for first. There is no other way in, so the bridges are always rebuilt between battles, even where nothing else is. Two more stand on a balcony over the gate and cover the first bridge and the outwork, but not the second bridge, which is too close beneath them.
  - The gate opens on a low yard, with a tower standing in the way. A ramp leads up to the upper ward, whose terrace overlooks the yard.
  - The upper ward holds the school of dark magic: benches and a slate, chained books, specimens, a dissecting table and a summoning circle. It is the Foe's answer to the college.
- Repairs go from the ground up, faster in a town than on a farm, and not at all in the wild or in an enslaved county. Swamp dries in two months. Trees take two years to grow back.
- Corruption has stages, which also set what the squad meets in battle there. In the prototype, the more corrupt a county of the Foe's is, the more of its people there are wizards. The possessed aren't built, and monsters keep to their lairs:

| Stage | What it is like | Who fights there |
|---|---|---|
| Untouched | Independent or ruled by the player | Bandits |
| Tainted | Outlaws and rumours, with the Foe behind them | Bandits and a few possessed |
| Taken | The rulers serve the Foe | Possessed and minor wizards |
| Enslaved | Overlords rule openly and monsters roam | Wizards and monsters |
| Seat of power | Magical castles and palaces | The elite, and wizards who raise spirits |

- A county that is freed keeps scars for a while, and is easier to corrupt again.
- Every county has a level of support for the player's rule. It rises when the player protects people, and falls the longer they are ruled against their will. Wild counties that still live alongside magic consent easily. Cities are the richest, but resent magical rule the fastest.
- A county that would sooner have somebody else may rebel. The player can let it go, spend riches to win it back, or send wizards to crush the rebels.
- Force works at once, but corrupts. Each use moves the county a step towards the Foe, until it goes over to them. The Foe uses force freely, because corruption is what they want.
- So the whole map can't be held by force. What holds is wild lands ruled by consent and cities left free, which is the divided land the player is fighting for.
- **Decided:** taking one county after another and garrisoning each must not be a way to win. The more of the map the college rules, the more of it falls to the Foe or to anarchy, even with large garrisons.
- **Proposed.** Four counties trouble nobody. Each one beyond that takes 0.4 support a week from the college in every county it rules, and adds half a point of corruption a week where people would sooner have somebody else. Garrisons and goodwill count for less: four fifths at five counties, and under half at nine. Every second one brings another attack a week from the Foe and another from the witchfinders.
  - Simulated with wizards who win nearly every battle, over 200 weeks: before this the college ended up with about 11 of the 12 counties and most were content. Now it never keeps nine, and settles at about six. While it rules seven or eight, more than a quarter of its counties are lost every ten weeks, against 3% before, although they are well garrisoned.
  - Most of those lost are won back within ten weeks by such a player. The Foe has about two in each game that are not, and three go free.
  - Ruling only the five counties that like magic goes nearly as well as it did.

### Order and allegiance

**Decided**

- Each hundred has order. Where it is low the land is lawless, and the enemies are bandits and outlaws. Where it is higher they are the Reeve's or Jarl's people. Whoever holds a county raises order, whichever side they are on.
- A Reeve or Jarl is the head of a whole county, so they only fight in defence of its castle. Elsewhere a Serjeant leads the Reeve's men, and a Hersir the Jarl's.
- Killing a Reeve or Jarl costs the whole county order, and makes people there surer of what they already thought of the college: those who like it support it more, and those who don't are more hostile. The two effects are equally strong.
- Bandits number about three quarters of the forces of order, and are less co-ordinated.
- Beating the forces of order lowers it, and beating bandits raises it.
- Bandits are on nobody's side, though the Foe can buy some. On its own land the Foe has people pressed to fight for it.
- When a hundred's bandits are beaten, the player chooses to keep it or hand it back to its Reeve.
- Harrowdene starts with three lawless hundreds and the others close to it, so that there are easier battles to begin with than the witchfinders, monsters or friendly Drummoor.
- Disorder shows on the map as a shade along a hundred's border. Order and allegiance are told in words, not percentages.
- Allegiance is an alignment to several factions, and not only consent to the college. The college wins people by consent. The Foe and the witchfinders win them by oppression, which independent-minded counties resist. If either holds a place for long enough its independent faction is crushed, especially if rebellions fail.
- A rebellion goes through a time of disorder before the county settles on the side its people prefer.

**Proposed.** Order, allegiance, rebellion and the county pages are built in the prototype.

- Each county has a page in the college's gazetteer, a book like the register of wizards. It has the county's map, its story and a line about each hundred, how it stands, and a record of what every side has done there since the war began. Governing a county is done from its page, so that the side panel only has what is needed to give orders. The panel still warns of a rising against the player.
- The stories never say which creature lives where, so that lairs can be moved.
- Five levels: lawless, unruly, uneasy, orderly and at peace. The highest is called firmly held under the Foe or the witchfinders, who keep it by fear, and well kept where the college rules people who would sooner have somebody else. Only an independent hundred can be lawless, and never one with a castle. Creatures' lairs have no order, and a hundred that one has overrun has next to none.
- A lost battle costs most in the hundred where it was fought. Neighbours held by the same side lose less, and never become lawless from that alone, so that conquest doesn't make itself easier and easier.
- An independent county's castle has a small chance each week of driving bandits out by itself, so that lawlessness doesn't only ever spread.
- The Foe takes a lawless hundred more easily, and its wizards would sooner work in one.
- Each hundred's support is divided between independence, the college, the witchfinders and the Foe, and always adds up to 100. A few hundreds lead a movement of their own, such as Carrick Ree, for the independence of Inishgarve.
- His death costs 10 points of order in every independent hundred of the county, though that alone never makes one lawless. Where more people are for the college than for the witchfinders and the Foe together, it gains 10 points of support, and elsewhere the witchfinders do. If he flees instead, nothing comes of it. A battle that is settled without being fought kills him if it is won.
- An invasion by the college or the Foe drives people to the witchfinders.
- Beating the Foe's or the witchfinders' men in a county loosens their grip on it and gives people heart, so a few raids can bring Saltmarch to rise.
- The grip of the Foe or the witchfinders on a county tightens each week and jumps after a failed rising. An independent-minded county resists for about three months, and its movement is crushed after that. A county that has always wanted its ruler doesn't resist.
- Any ruler can face a rising when another cause has more support, and sooner where there is little order. Against the Foe or the witchfinders about four in ten succeed. Simulated campaigns have about three risings each, and more than half are put down.
- After a rising there is no law for four weeks. Then the county goes over to whoever has most support: its own Reeve, the witchfinders, the Foe, or the college if it wants it.
- The witchfinders convert people as well as freeing them from magic. All of it was asked for on 2026-12-31, and the numbers are Claude's:
  - Freeing a hundred from the college or the Foe wins them 10 points of support there and 5 in the rest of the county, but only in hundreds where that magic was disliked: where fewer were for it than for the witchfinders and the other magical side together. Where it was popular they win nothing.
  - They stay in a hundred they have freed if at least 30% there are for them, and otherwise leave it to itself. Oppression does the rest.
  - Each county they rule sends out one preacher a week, to any independent hundred, with no plan. A sermon wins a fifth of the support that the witchfinders have always had there, so it works best in Averelshire and Harrowdene. Sermons can never add more than 10 points to that, which is too little to win a county over. They still never attack independent land.
  - In 400 simulated campaigns of 100 weeks where the college plays, they gained a new county in 77% instead of 25%, and ruled 2.3 counties at the end instead of 1.8. The college fell in 12% instead of 10%, which may be chance.
- People only rise for the Foe if one of its chosen is there to lead them, so that Blackwold doesn't go back to it for ever.
- Nobody thanks the college for ending disorder that its own rule caused, for 20 weeks.

### Keeping battles different

**Decided**

- Battles must not feel too much alike, which XCom and Total War both suffer from. This is the main risk of a map this big.

**Proposed**

- The map's water follows the lie of the land. (Playable in the prototype.)
  - Every river rises in high ground and runs downhill to the sea or into a bigger river, and no two cross. The Averel and the Mere Water drain the eastern mountains to the south coast, the Harrow drains Drummoor, and the Hrafn runs west down a long northern valley.
  - The large lakes are Langvatn in the north, Llyn Luan near the college and the Wychmere in Blackwold. Blackwater Moss and Withy Moss are bogs on the high moor, and the Harrow and the Averel end in fens.
  - Monsters are moved to suit the water, never the other way round.
  - The west coast is cut by long sea-lochs, as in the west of Ireland and Scotland. The islands off it are only for the look of it, for now.
- Roads join every castle and town, through the hundreds between them, with a bridge wherever one crosses a river. (Playable in the prototype.)
- Battlefields follow the county map. (Playable in the prototype.)
  - A river lies on its real side of the farm, village, lair or town, is as wide as it is there, and runs the same way. In a village by the sea it runs down to the shore.
  - Roads leave in their real directions and cross by a bridge: stone in the tamer counties, timber in the north and west. Every bridge goes straight over, and the road bends to meet it. Where no road crosses, there is a footbridge or a ford.
  - Streams can be waded, at twice the movement, and so can fords and the wrecks of bridges. Rivers are too deep, except at a ford. A ford beside a bridge is rare, and only ever beside a footbridge, for carts when the water is low. A broken bridge leaves a wreck that can be waded, so that breaking one changes the battle but never cuts the map in two. Mountain rivers are frozen.
  - A pond lies well away from a river, or the river runs through it, because floods would soon silt up or break into one on the bank. No open river runs through a frozen pond, since moving water is the last to freeze.
  - Narrow strips of marsh lie along slow rivers, where the bank is low, and more often on the inside of a bend, where silt settles. They take the place of the gravel there, and count as bog in every way. Steep becks and high banks have none. Neither have towns, which have quays, nor the snowy lands, where wet ground is frozen. A few steeper streams have one or two.
  - The great lakes, the bogs and the fens are there too. Castles and Market Averel keep their own maps, without the river.
- The north and west have four kinds of land, each with its own villages, weather and lairs. (Playable in the prototype.)

| Land | Villages | In the wild |
|---|---|---|
| Northern wastes | Turf longhouses with carved gables, a dragon-prowed ship, fish racks and rune stones, in snow | A barrow, frozen ponds, thin pines |
| Northern mountains | Turf and plank houses among pines | Rock terraces like giant stairs, with bones |
| Western coast | Low thatched cottages of bare or limewashed stone, skin boats, nets and creels by the sea | A bare shore, or a dark lake with reeds |
| Moors | Thatched stone cottages in heather, with peat stacks | A stone circle, a ruined tower, bogs |

- Only hundreds that touch the sea on the county map have a shore, with its boats, nets and jetty. Villages further inland have none, and the creatures that come out of the sea live on the coast. (Playable in the prototype.)
- Bogs that are part of the land slow people down as a Druid's swamp does. People wade through both slowly, bent forward and up to their knees.
- Four things vary from battle to battle. The enemy, the land and the damage from before do so in the prototype. The only jobs so far are to take a place, defend one, or hunt down one of the Foe's chosen:

| What varies | Examples |
|---|---|
| The job | Stop a ritual in six turns, free a prisoner and get out, hold a village against a raid, ambush a convoy, kill a leader and vanish |
| The enemy | Bandits lose their nerve. The possessed never do, so fear is useless against them. Witchfinders bring guns, and iron that blunts magic |
| The land | Bog and sea mist in the west, snow and frozen lakes in the north, tight streets and townsfolk in the lowlands |
| History | A village the player burned, or one that declared for them and sends people to help |

- The land and its damage stay the same, but the enemy never wait in the same places twice. Each battle draws one of four plans, never the same one twice running in a place: a camp with sentries, separate patrols, a garrison in and around a building, or pickets spread thinly. The mix of swordsmen and archers varies too. (Playable in the prototype.)
- The job comes from what is happening on the map. Where the Foe is infiltrating, the squad breaks a ritual. Where the player is losing a hundred, they hold a village.
- The player can settle one-sided battles without fighting them.

### Fallen wizards

**Decided**

- A wizard at zero health is out of that battle and dying. The player has a few turns, about three, to get another wizard to them.
- That wizard uses the svefnþorn, the sleep-thorn of Norse legend, to put them into a stable coma.
- The player can withdraw from a battle and take the injured and comatose along.
- A wizard who isn't reached in time is dead for good. If the whole squad falls, everyone in it is dead.
- On the county map a comatose wizard stays with their group, which has to carry them to the college. Only there do they begin to recover. A costly battle therefore ends a campaign for the group, not just for the wizard who fell.

**Leaning**

- Comatose wizards have to be dragged to the edge of the map to withdraw.

**Proposed**

- Every wizard carries the thorn. It takes an arm's reach and half a turn's movement.
- Dragging takes twice the movement and rules out spells and sprinting. Winning the battle saves everyone who is dying or in a coma, without dragging.
- Any wizard within 2 m of the edge of the map can leave the battle, but can't come back to it. They take whoever they are dragging with them, and it is enough for either of the two to be that near.
- Bandits leave the fallen alone. Later enemies may not.
- A comatose wizard who is left behind isn't dead. The Foe takes them, and they can be rescued or come back possessed. (In the prototype they are lost for good.)
- Losing up to 30 health in a battle needs no rest. Beyond that, the rest needed goes by the lowest a wizard's health fell, not by what it was at the end. Mending someone before they are hit again still saves them weeks, but there is nothing to gain from drawing out a battle to heal everyone.
- **Decided (2026-12-30):** nobody heals in the week they were hurt in, since that week is already spent. So someone who needs one week of rest misses one week, and the number the player is shown is the number of weeks missed.
- Recovery takes weeks for wounds, and far longer for a coma, which may leave a lasting mark.

### The college

The legend of the Cueva de Salamanca is that the devil taught black magic to seven students in a crypt for seven years, and kept one of them as payment. The Marquis of Villena escaped, but lost his shadow.

**Decided**

- The college is the castle of Caer Luan, so whoever takes that castle has beaten it. It used to be hidden in Nant Gwyllt.
- It is modelled on Egeskov Castle in Denmark, and looks like nothing else in the game: two long brick houses side by side in a lake, joined by a double wall as thick as a room, with a round tower at each end of the front and a slender bell tower at the back. Its gables are plain, because stepped ones look too Dutch for this land.
  - As at Egeskov, one house can be held when the other is lost. There are only four ways through the double wall, at different ends on each floor, and each house has its own stairs.
  - There is no courtyard or wall walk. The causeway to the front door is solid and always there, and the footbridge to the bell tower can be broken.
  - The lamp stands in the hall behind the front door. There are a lecture room, a kitchen, a library along the whole first floor, and beds under the roof.

**Proposed**

- It is a place of bargains and secrets, not a cheerful school.
- Power has a price. Wizards can take a dangerous shortcut to a spell and be marked by it, for example by losing their shadow.
- **The lamp.** The college has a lamp whose light keeps the Foe out of people's minds. Each group carries one candle lit from it, and the candle weakens with distance. This is why groups are small, and why they are smaller near Blackwold.
  - It shelters eight wizards up to three hundreds from the college, then one fewer for every two hundreds beyond that, down to four.
  - A castle the player rules has a door to the college, so distance is counted from there too. Winning castles on the way is what makes a full group possible in Blackwold.
  - A group can't march to a place where the light is too weak for all of them. If it weakens behind them, because a castle is lost, they fight with less nerve until they come back into the light.

**Open**

- Why two groups can't meet away from the college. One idea is that two candles from the same lamp draw on the same light, so side by side each shelters half as many.
- What the lamp is, who lit it, and what it burns.
- The college's backstory, deliberately left for later. One idea is that it was founded on a bargain with the Foe, and the debt is now due.


## Platform and technology

**Decided**

- Engine: Godot.
- Models are created in Blender.
- The low end of the hardware target is the reference machine, a laptop with a GTX 1650 Ti. No extra margin is needed beyond what it can manage.
- Rendering uses Vulkan on the graphics card from the start of development. The project does not fall back to another renderer, so a problem shows up at once.
- The performance target is 60 frames per second on that machine. Slower is acceptable now and then, but 30 is a hard floor. The 3D scene is never drawn at less than 67% of the size.

**Proposed**

- Use Godot's Forward+ renderer, which handles many small lights well. Leave costly features such as SDFGI and volumetric fog off.

## Visual approach

**Decided: true 3D models, rendered in real time.**

| Option | Why it was or wasn't chosen |
|---|---|
| **True 3D (chosen)** | Free camera, animations shared between characters, and direct support for spell lighting and shadows |
| Pre-rendered sprites | Image count multiplies with every camera angle, animation and outfit, and rotation is limited to fixed steps |
| Sprite stacks | Every animation frame needs its own stack of slices, layers overlap heavily when drawn, and they look poor when tilted |

**Decided**

- The [setting](#setting) gives the art its subject matter: the buildings, clothes, weapons and landscapes of 15th and 16th century Europe.

**Proposed**

- Realistic proportions with rich but simplified surfaces, in place of low-poly or voxel-style. Timber framing, tiles, thatch and turf need more detail than those styles give, and tests show the reference machine can draw it.
- Characters are painted with real materials of the period: velvet, figured silk, lace, wool, felt, leather, fur and gold braid. Each squad member has one set of 2048-pixel textures.
- Buildings and landscape share one sheet of 26 painted materials, such as lime plaster, oak, brick, rubble stone, clay tile, cobbles, grass, turf, thatch and snow. New building types should reuse it, and add a material only when a county needs one.
- One building kit makes shops, inns, market halls, town houses, barns and churches from 2 m pieces. It varies their size, storeys, wall and roof materials, colours, doors, shop fronts and chimneys. The map generator can use the same kit.
- Town houses, farmhouses and cottages look as Pieter Bruegel painted them. Some hide their timbers under limewash, red ochre or yellow ochre, which has fallen from the daub in places. Many roofs are cut back at the ends, lofts have a hatch, and shops have a pentice of boards. There are no stepped gables, which are too Dutch for the rest of the game (Andrew). About half are half-timbered in the manner of eastern England, with close studs, curved braces, leaded lights and white limewash between, and on a few the limewash covers the timbers too.
- A chimney at the end of a house has a hearth on the other side of the wall, and no window behind it.
- Nothing that flies through the air glows, unless it burns. A troll's rock is a rock, foul breath is a drifting murk, and venom is a spat liquid that smokes where it lands. Gust shows as dust, leaves and torn air. Spirit magic is a dark thread, and Drain pulls blood back along it.
- Arrows and gunshots must be easy to follow without glowing. An arrow is a real one, a little thicker than life, with a faint wake, and those that miss stay standing in the ground. A gun gives a flash, a bank of powder smoke, and a line of thin smoke that hangs between the shooter and the target for a moment.
- Buildings and leaves between the camera and what it looks at are cut away, but keep their shadows.
- A building opens like a doll's house around any enemy who can be seen inside it, so the player never has to look for them floor by floor. The roof and the walls towards the camera are cut away, with whatever else is in the way. They must never seem to be missing, since they still block sight and shots, so a stump, an outline and light hatching show where they stand. Choosing a floor by hand overrides this.
- Horses are part of everyday life, for riding, carting and farm work. There are riding, draught and halter-led models. They rear when an explosion goes off nearby.
- Farms in the tamer counties are smallholdings: one small farmhouse or thatched cottage, one boarded barn and perhaps a stable, with a hayrick, a dung heap, beehives and a bed of kale. Their barns and stables are rough-hewn: boards split from the log, of no two widths, silvered by the weather, under old thatch. See [the notes on what they are based on](../art/animals/README.md).
- Farm animals suit the land. Lowland farms keep cows or sheep, and forest farms keep pigs. In the north and west there are small dark-faced sheep and a few black cattle. Pigs live by the house and hens by the door. No farm has everything, and none has more than about a dozen animals.
- Sheep are kept in folds of wattle hurdles in the lowlands and of dry stone in the hills. A cow, sheep or pig can be sheltered behind, and no spell harms it.
- About half of the wild places have a few deer, a pair of wolves, a fox or a bear. They take no side. They run off the map from any noise and from anyone near them that the player can see. They ignore enemies that nobody has spotted, so they give nothing away.
- Low, warm sunlight against a cool, clouded sky, so shapes stand out and metal and silk catch the light.
- Colour and light follow the setting: warm and solid in the towns, colder, mistier and stranger towards the edges.
- Menus, maps and spell pages look like woodcuts and early printed books. Items are the exception: their pictures are sculpted and painted like the people who carry them.
- A budget of about 20,000 triangles for each character, including clothes and equipment, thinned automatically with distance.
- One humanoid skeleton and animation set shared by all humanoid characters, with swappable gear. Squad members have their own bodies and clothes, and differ in height and build. Men and women can be told apart by their outline at the distance of a battle: men by broader shoulders and a straight waist, women by narrower shoulders, a waist, hips and a modest bust. Women are dressed and shaped as people of the time, never to be looked at, children have the plain build, and Delia, who is in her teens, is slight and athletic, with some of a woman's outline but not the bust.
- Robes animated with a few extra bones instead of cloth simulation.

## Camera

**Decided**

- The view can be rotated, zoomed (to at least some extent) and seen from above.

**Proposed, and playable in the prototype**

- The player tilts the camera freely, from low over the ground to nearly straight down.

## Map

**Decided**

- No grid for units. They stand and move anywhere there is room (see [Movement](#movement)). This replaces the original idea of a hex grid, which didn't fit straight walls and rectangular rooms.
- Buildings can be any shape and sit at any angle.
- Finer height steps and smoother transitions between levels than the original X-Com.

**Proposed**

- Height steps of about 0.25 m, with walkable surfaces allowed above one another. Stairs, slopes, ledges and upper floors then all use one system.
- Terrain and buildings assembled from a modular kit of pieces. Maps are [built by code from a seed](decisions/001-the-map-is-built-by-code.md), so there is no map editor.
- A hidden fine grid tracks spreading effects such as fire, smoke and gas.
- Building pieces tagged by floor, so the roof and upper storeys can be hidden depending on the camera or selected wizard.

## Squad

**Decided**

- A squad has 4 to 8 wizards. Six is the normal size, and up to eight gives more flexibility.
- Every squad member is an individual with an original look that fits the setting. They are not pointy-hatted, staff-wielding copies of Gandalf, and two wizards of the same class look nothing alike.
- Enemies can share models, with small changes to weapons, gear and cloth colours.

- The mercenary Magus and the Warlock below are the standard to match.
- Characters stay grounded. Avoid horns, fantasy-shaman costume and anything that looks like pantomime.
- A wizard's school shows through colour, material and small details, never as an overt motif such as painted flames.
- The squad covers a range of social classes. The main fire wizard is an aristocratic woman in travelling dress, who carries no weapon.

**Proposed**

- The six that a campaign starts with. Each can be recognised by outline alone at normal zoom:

| Class | Who they are | Outline | Weapon |
|---|---|---|---|
| Magus | A disgraced mercenary captain | Slashed and puffed sleeves and breeches, wide tilted hat with a plume | Longsword |
| Magus | An aristocrat dressed to travel, and used to being obeyed | Low open lace collar, slashed shoulders, oxblood velvet with gold edging, ankle-length split skirts that darken to smoke at the hem, copper hair in a gold net, gloves | None. Her magic is weapon enough. She wears a pomander of live embers at her girdle |
| Druid | A big, quiet hill herdsman | Shaggy green wool mantle to the calf, loose belted shirt, plain beard | Blackthorn shillelagh |
| Sea Witch | An old woman off the cold coast | Long white hair with one bound lock, ragged shawl, old fishing net round the hips, wet hem | Boathook |
| Augur | A weathered young falconer who sees through birds | Cape of barred hawk feathers, leather jerkin, short breeches, slouched thigh boots, one heavy glove | Rapier |
| Warlock | A gaunt doctor of the college | Black gown with violet facings, white ruff, square cap, chained book | Dagger |

- A second druid, augur and warlock, drawn from surviving clothes, prints and one saga. **Proposed**, waiting for review:

| Class | Who they are | Outline | Weapon |
|---|---|---|---|
| Druid | A barefoot hillwoman | Saffron shirt, laced green gown, spotted fallow deer hide, long red plaits | A rowan sapling, still in leaf |
| Augur | A blind Norse seeress | Blue mantle, black lambskin hood lined with white catskin, glass beads, a raven on her shoulder | A brass-knobbed staff |
| Warlock | A gentlewoman nobody has seen unmasked | Pale, mouthless travelling mask of old kid leather, deep black hood, ruff, violet and black gown | A black mirror |

- A third augur, asked for by Andrew: an athletic girl in her teens, after Artemis the huntress. Playing Diana in a Reeve's masque explains why someone of the 16th century wears a chiton.

| Class | Who they are | Outline | Weapon |
|---|---|---|---|
| Augur | Delia, who walked out of a masque with the Reeve's hounds | White chiton to the knee, bloused over a leather belt, with a blue hem. Laced boots, bracers, a hunting horn, hair bound up under a silver crescent | A stiletto |

- A second sea witch, asked for by Andrew: a Nordic fisherman. A man is called a witch too. In the sagas Eyvind Kelda raised a fog by magic, and lost his own men in it.

| Class | Who they are | Outline | Weapon |
|---|---|---|---|
| Sea Witch | Eyvind, a fisherman whose fog followed him home | Knitted cap, sandy beard, thick blue-green jersey, oiled skin apron to the knee, sea boots, a net with cork floats over one shoulder, dried cod at the belt | Boathook |

- A third sea witch, asked for by Andrew: a young woman of the seal people. In the stories of Orkney and the west of Ireland, a selkie who takes off her skin to dance ashore can be kept there by whoever hides it. Ronat got hers back, and wears it where she can see it. Her name means a little seal.

| Class | Who they are | Outline | Weapon |
|---|---|---|---|
| Sea Witch | Ronat, a selkie who was kept ashore, and isn't now | Long hair of wet kelp with its floats, a short dress of dappled sealskin on one strap, with the hind flippers still hanging behind, a cord belt with shells, bare feet, eyes nearly all dark | Eel spear, after one of the 15th century in the London Museum: seven flat blades and a riveted band |

- So that the six sea witches don't look alike, there are two of each kind, as Andrew asked: Muirne and Old Nell are fishwives, Eyvind and Gunnar fishermen, Ronat and Senara selkies. Gunnar used to be a woman called Gudrun, with the same story. Senara always came ashore in a barrel. Now there was a sealskin in it too.
- Water never slows a selkie, as Andrew asked. Ronat and Senara cross streams, fords, bogs and swamp as if they were firm ground, and lose no movement after being thrown into either or into deep water. They still can't stand in deep water.

- A younger druid, warlock and magus, asked for by Andrew and chosen by him from sketches. All three have run off with their work, or it has run off with them. Verderers were the officers who kept the law of a royal forest, and a hazel that is cut sprouts again from the stump. Convents chained their books, and some girls were put into them who had no wish to go. Charcoal burners lived in the woods beside their heaps and sat up with them night and day, because a heap that broke into flame was lost.

| Class | Who they are | Outline | Weapon |
|---|---|---|---|
| Druid | Wilkin, a verderer's lad whose cut hazel won't stay dead | Russet hood with a dagged cape and a short tail, patched green coat to the thigh, cross-gartered leggings, a bundle of hazel rods on his back that has come into leaf | A billhook |
| Warlock | Sidony, a novice who ran from her convent with a book | Torn grey habit, the wimple pushed down round her neck, the black veil hanging from one shoulder, hair cropped with a knife, fingers black with ink that won't wash off, a rope girdle | A penknife, and the book in her other hand |
| Magus | Hob, a charcoal burner's apprentice | Red kerchief, scorched jerkin over rolled sleeves, sacking apron with a burnt edge, clogs, sooty arms and shins, a tall basket on his back with a coal or two still glowing | A charcoal rake |

- So that there are two of every kind of wizard, as Andrew asked, four more share the models that only one had. Each has a story of another sort, which still explains the look:

| Class | Who they are | How the story fits the look |
|---|---|---|
| Magus | Miles, who carried fire to houses where it had gone out | The basket of coals, the soot, and a rake for other people's hearths. Hob kept a fire from starting, and Miles's never goes out |
| Druid | Hugh, who hedged a common for a landlord | The billhook is a hedger's tool, and hazel is what a hedge is laid with. Commons were being enclosed in the 16th century, and villages pulled the hedges up |
| Augur | Phoebe, who may be a statue of Diana | The chiton, the horn and the crescent are the statue's. Strong and slow, where Delia is quick. Phoebe is a name of the moon goddess, as Delia is |
| Warlock | Perpetua, who kept a convent's book of the dead | The habit and the inky fingers. Convents prayed for the names in such a book on the day each had died. She left it behind, so her other hand is empty |

- Sidony's book hangs shut from her hand, with the end of its chain and a splinter of the desk. When she casts a spell she holds it up open and reads from it. It is an off hand item, the unchained book: more Craft and a stronger Drain, for a little nerve.
- The witchfinders have a look of their own. **Proposed**: a leader in a tall hat and falling collar with a pricking staff, gunners in morions with arquebuses, and shaven zealots in buff coats with hammers. They carry only a little iron each: a horseshoe, or a nail on a cord. They fight as fanatics (see [How people fight together](#how-people-fight-together)) and bring a bombard against castles, but a gun still works just as a bow does.
- **The Foe's wizards** share black cloth and a cold green mark, and otherwise look like people with a former life. **Proposed**: hooded acolytes with veiled mouths, sworn blades in blackened armour, and a shaven adept with a silver circlet. Lady Rohese wears red velvet with a burning hem, Brother Fenn a habit grown over with moss and ivy, the Widow Carrow a widow's barbe and a wrecker's lantern, Piers Gaunt a star-strewn blue mantle, and Master Crake the fur-trimmed gown and spectacles of a scholar.
- No warlock casts a shadow, after the legend of the Marquis of Villena. The game never explains it, and leaves the player to notice.

### Character sheets

**Decided**

- Wizards are individuals, with attributes, belongings and experience, and all of these change how they fight.
- They can gain artefacts.
- A war begins with six wizards dealt from cards, as in a board game. There is a face-up pile for each school, shuffled for every war. The top card of each is dealt, and the player chooses one more from any school. The card under each top one always has another model, so the five to choose from look like nobody already dealt. The rest are shuffled face down, and each wizard found later is the top card. Whether that deck is ever shown in the game is still open.
- Every wizard arrives at level 0 with one attribute point to place, taken from their highest attribute. The first six know the first attack spell of their class. Those found later have to learn it, which takes three weeks, and can only fight hand to hand until then. A new spell also takes three weeks of study at the college.
- Skilled wizards who will join the fight are scarce. Each one found costs 50 riches more than the last, from 150.
- A wizard has at most five kinds of spell ready for a battle, from level 8. If they know more, the player chooses which to keep memorised.
- The second level comes quickly, the third takes much longer, and each after that longer still. Wizards should grow powerful enough to take the Black Palace, but not soon.

**Proposed, and playable in the prototype**

- Six attributes from 1 to 10. An average person has 5, and the plain numbers elsewhere in this document are for someone average:

| Attribute | What each point changes |
|---|---|
| Might | 7% on the damage of blows |
| Skill | 4% on hitting hand to hand, and on not being hit (shown as a parry) |
| Speed | 0.6 movement points |
| Vigour | 8 health |
| Craft | 5% on the strength of spells, and 1.5% on aim with them |
| Will | Half a point of energy, and one of nerve |

- Thirty named wizards each have their own attributes, a line of history and starting belongings. Their attributes add up to the same, so nobody starts out better than anyone else.
- A blow between equals lands three times in four. Enemies have skill as well: a chief is good, an archer is poor.
- Armour takes a fixed amount off blows, arrows and thrown rocks, but at least a third gets through. Spells ignore it. Chiefs, sworn blades, trolls, lindworms, draugr and Twrch Trwyth have some.
- Everyone who comes home gains experience: a share of what the beaten enemies were worth, something for winning, and a little for their own deeds, which include healing, saving the fallen and frightening enemies off. A small squad learns faster.
- A wizard rises to level 1 once they know their first attack and have placed their point. Experience gained before that is kept.
- Only the top card of a pile can be chosen as the sixth. Those found later begin to learn their attack by themselves.
- Each level gives one attribute point, and levels 2, 3, 5, 7 and 9 a talent. The choice is between seven talents for anyone and two for each school, but not all at once. Steady hand waits until level 4, and Deep well and Quick match until level 6. A talent that improves spells can only be chosen after going up a level since learning one of them, so the first talent, at level 2, is a plain one: Hardy, Unshaken, Light feet, Keen eye or Duellist. Each of those has to help in every battle, and not only when something rare happens, such as being frightened or walking away from a fight. Ten is the highest level.
- A small battle is worth about 30 to 50 experience to each wizard, and a large one 60 to 90. The levels take 60, 180, 300, 420, 560, 700, 850, 1,000 and 1,200, so level 3 comes after about four or five battles and level 5 after a dozen or more.
- The five kinds of spell include the standard attack. **Decided (2026-12-31):** the others come one at a time, at levels 2, 4, 6 and 8. Level 2 brings a talent as well, and the rest come at the levels between. There used to be one at every level from 2 to 5, which left nothing new until Raise spirit, which was at level 7. Nobody can study ahead: the second spell has to wait for level 4. From level 8 a Druid or a Warlock, who have five to learn, can study the last one too, and choose. In games from before this, everyone keeps the spells that they had ready, and those at an odd level have one more talent to choose.
- Studying takes a wizard out of their group. Being called away interrupts it without losing the weeks already spent. The wounded can study while they heal. Those recovering from a coma can't until they are well.
- The Foe's chosen know all the spells of their school.
- Eight places for belongings, which can only be changed at the college: weapon, off hand, body, boots, neck, ring and two on the belt for draughts, which are drunk in battle. A weapon replaces the basic strike, and shows in the wizard's hand.
- Ordinary goods are bought at the college or found after battles.
- Magic items can't be bought. A wizard makes them at the college with one of its craftsmen, such as the apothecary, the silversmith or the swordsmith. Some also turn up after battles.
  - A simple potion takes one week and any wizard can make it. Stronger things take up to five weeks and a wizard of up to level 5, who can make a runed sword. The materials cost riches, paid at the start.
  - It works like study. It takes the wizard out of their group, and being called away or changing to something else loses nothing. They can't study at the same time, and the wounded have to be well first.
- There are thirteen artefacts, each the only one of its kind, and each with a price. The first lair of each kind of creature hides one of nine. Water horses share one, and so do the hounds. The rest are in later lairs and the Foe's castles. An artefact lost with its owner turns up again.

- The sheet is the college's register, a leather-bound book with gilt edges, drawn like the county map. The names are on the cover, by group. Each school has a colour and a badge. Behind the portrait is a landscape in the manner of Pieter Bruegel, a different one for each wizard, taken from their story: Isolde's great house on fire, or the empty gallows that Tamsin foretold. The seal shows the wizard's level. Gold always marks something to choose or learn.

**Open**

- Enemies don't get stronger as the squad does, apart from the numbers that already grow with time.
- There are only three or four spells to learn in each school so far: three for the Magus and the Augur, and four for the Sea Witch, the Druid and the Warlock. See [Schools of magic](#schools-of-magic).

## Turns

**Proposed**

- Each side moves all its units in its own turn, as in the original X-Com.
- Movement points also pay for casting and other actions, and unspent points can pay for reactions in the enemy's turn.

**Proposed, and playable in the prototype**

- A reaction is a basic attack on an enemy who moves in view. It costs its normal points and energy, is three quarters as accurate, and each unit makes at most one a turn against each enemy, however many moves that enemy makes. A free attack on someone who breaks away counts as that one. Fireballs and other major spells are never used as reactions.
- Holding points back is a choice: walk the full distance, or stop short and cover the others.
- Anyone who breaks away from an enemy in melee reach suffers a free attack.

## Morale

**Proposed, and playable in the prototype**

- Everyone has nerve. Wounds, seeing a comrade fall and enemy explosions wear it down, and it recovers slowly. Everyone left is shaken when half their side is lost.
- Below half their nerve people are shaken: they aim worse and don't react.
- A bandit whose nerve is gone runs for the edge of the map and is out of the battle, unless they recover first. Bandits differ in how brave they are, so a battle can be won without killing everyone.
- **Decided:** those who hold a castle have much more nerve, and most of all at the Black Palace, and they don't flee their own stronghold. Bandits and the Foe's people have 1.75 times as much nerve in a castle, and 2.5 times in the palace. If it still goes, they fall back out of sight within the walls and are ready to fight again after two or three turns, or fight at once if a wizard corners them. Those who besiege a castle run as usual.
- A wizard whose nerve is gone panics: they bolt for safety, lose that turn and then recover.
- The Warlock works on nerve directly, with Unsettle against enemies and Steady for allies. Unsettle is quiet, so it doesn't give the squad away. Cover is no help against it: if any of someone shows, it works as well as in the open. That makes it the answer to enemies behind walls and at windows, where bolts mostly miss.
- The possessed will feel no fear, which takes this tool away from the player and marks them as something new.
- When only a few bandits are left, those still unaware come looking, so nobody has to search every room.

**Leaning**

- Ordinary bandits are easy to frighten, and that is fine for the early levels: people who meet magic for the first time want to live. Later enemies are braver, so difficulty rises through nerve as well as numbers.

### The bandit chief

**Decided**

- He has an area of calm around him, and can steady fleeing bandits further off by shouting at them.
- He avoids being drawn into combat and directs his men instead, but fights if he has to.

**Proposed, and playable in the prototype**

- Within 12 m of him a fright counts for half, and nerve comes back faster.
- He acts first and shouts one thing a turn: at a man who is running, up to 20 m away, to rouse those nearby who haven't noticed the fight, or to point out the weakest wizard in view. The player always hears it, even when he is out of sight.
- The enemy don't know the wizards' names. He points one out by craft and by where they stand, such as "the druid near the tree", or by looks when two share a craft, such as "the female magus".
- An adept, or one of the Foe's chosen, has their own words for turning back someone who runs. A wizard wouldn't talk of other wizards as a bandit does.
- He keeps near his men, out of sight and away from wizards. He joins in if one comes within 5 m, or when he has fewer than three men left.
- Losing him shakes every bandit within 20 m, so finding and killing him early is a way to win.

### How people fight together

**Decided**

- People make use of cover, attack as a group, and fall back within the battle to regroup when the odds are bad. That isn't running away: only those whose nerve goes do that.
- Nobody goes on standing guard when one of their own is hurt or killed in front of them.
- A band whose commander is alive fights better than one without. The commander is the one they already have: a Serjeant, Hersir, Chieftain, Witchfinder, bandit chief or adept, or one of the Foe's chosen.
- Each side has a character. Witchfinders are fanatics, and care less for their own safety than bandits do. Those who hold a town or a castle are defensive but determined. Magic troubles independent people more than it does the witchfinders or the Foe's wizards.

**Proposed, and playable in the prototype**

- At the start of their turn, those who are near each other weigh up the fight and choose one of four things: attack, come up together out of sight, hold their ground, or fall back to somewhere hidden, beside friends if there are any.
- They attack once half of them could strike at once. They only put it off for so many turns, and then come on whatever the odds, so a squad can't wait them out.
- A commander holds together everyone within 20 m, and picks one wizard for all of them. His archers and other marksmen step back into cover after a shot. The player hears his orders. Without him bands are those within 9 m of each other, who don't wait for the rest, pick their own targets and lose patience sooner.
- Someone who is hurt cries out to those within 10 m. Anyone within 8 m who can see it notices whichever way they face, and up to 16 m if it is in front of them.

| Who | Minds being shot at | Fright from magic | Falls back when they have less than |
|---|---|---|---|
| Independent people | 1.1 | 1.4 | 0.7 of the squad's strength |
| Bandits in the Foe's pay | 1 | 1 | 0.65 |
| Bandits who serve nobody | 1 | 1.2 | 0.65 |
| The Foe's wizards | 0.9 | 0.4 | 0.6 |
| Witchfinders | 0.6 | 0.6 | 0.25 |

- Those who hold a town or a castle stand against odds nearly twice as bad, wait two turns longer, and keep within 7 m of their posts until they attack.
- A castle's garrison has more archers than other bands, and most of them are on the battlements over the way in. They keep to the walls whatever the rest of their band does, so that fog in the open gateway no longer takes away most of what a castle is good for.
- **Decided (2026-12-29):** castles, the Dark Palace and the college have heavy wooden doors, shut when a battle begins. Whoever defends the place opens and shuts them. Fire, fireballs, Break stone and blades break them.
  - Whoever is high up leans out over battlements, out of windows and through the gap in a gate's balcony, to see and strike whoever is right below. Without that nobody could do anything about soldiers at a door but wait. Those below can't strike back at them, so attackers need archers to cover them from further off. The back door of the college can't be seen from above, but the footbridge to it can.
  - Ordinary soldiers hack at one door together, and withdraw when it is hopeless. There are no ladders, and no sieges on the county map.
  - **Decided:** witchfinders bring a bombard, which can't be moved and is in place before the battle, trained on a door from beyond the reach of most spells. It strikes as hard as Break stone, every other turn. It is also good against walls. **Proposed:** two gunners serve it and nobody takes their place, it can be spiked by hand, and its powder goes up if it is broken. The answer to it is a sally, so a castle that is defended has 8 m more fields on every side.
  - **Decided:** the Foe's acolytes and adepts can destroy doors and cover by magic. **Proposed:** the spell is Blight. It harms nobody, needs a clear view, and is weak against buildings, so that castle walls keep their worth.
  - **Decided (2026-12-29):** larger parties attack strongholds, because the doors, the bombard and Blight still left defending easy: 6% of the squad's health against eight witchfinders. Twice as many come as against a town or farm, so 10 in the first weeks and 18 in the end. In 20 simulated battles each, that cost six wizards 20% of their health at level 1 (10 witchfinders), 23% to 30% at level 3 (14 witchfinders or Foe's people), and 32% to 33% at level 5 (18 of either). They won all but one. That is about what storming a castle costs. Four wizards of level 1 against 10 lost 46%, and won 80%.
  - A battle that is settled without being fought has the same odds as before, as the walls make up for the numbers.
- When the enemy attack somewhere that the squad holds, they know why they came. They set out for the squad from the first turn, keeping together on the way, and storm a castle through its gates. If they find nobody where they expected, they search the place. The squad never has to come out to them.

## Hidden enemies

**Proposed, and playable in the prototype**

- Enemies appear while a wizard can see them, up to 26 m away. The squad shares what it sees. One who goes out of sight in the player's turn stays on the screen until the turn ends, or until they move, as a grey, half see-through shape that can't be aimed at. So nobody stops twice in a turn for the same enemy. After that a question mark shows where a lost enemy was last seen.
- A wizard who spots a new enemy stops, and keeps the rest of their movement.
- Bandits start unaware. They stand guard or wander, see 16 m ahead and not behind, and can be crept up on. A surprised bandit can't react until its own turn.
- One that sees a wizard, or is hurt, shouts to those within 10 m. A fight is heard 8 m away and an explosion 30 m, so a fireball is powerful but wakes everyone.
- Alert bandits share what they see too. They go to where a wizard was last seen or heard, and then search. This is what puts pressure on a squad that rests.

## Towns

**Decided**

- Every town is centred on a market place, and no two have the same layout. Some also have an animal market.

**Proposed, and playable in the prototype**

- Each town has a kind of plan that suits it. Its streets, houses and yards are laid out afresh for each new game, and then stay the same.

| Town | Plan | Animal market |
|---|---|---|
| Market Averel | A square with the high street through it, laid out by hand | No |
| Thornwick | A wedge where three roads meet, with a small timber hall. A poor farming town | Yes |
| Oldminster | A square with a stone hall and a large church. Rich, with more brick, slate and third storeys | No |
| Saltry | One long, wide street with stalls along it and no hall | Yes |

- Open ground comes first, as it did in real towns: the market place, two to five bent streets, and the animal market beside a road out of town. Houses stand in rows of up to three along the edges, with alleys at least 2.3 m wide between the rows. Stables, stores and more homes fill the land behind.
- The best houses are on the market place, and thatched cottages are on the roads out. The squad arrives along one of the streets.
- The animal market has two or three pens of hurdles with cows, sheep and pigs. Some of the townspeople gather there.
- Tests check that every door, upper floor and street can be reached, that the way to the market is direct, and that no yard is cut off.

## The people who live there

**Decided**

- Farms have small family groups and towns have more people: men, women and children.
- Spells and collapsing buildings can hurt them. The player can't attack them on purpose, and is warned on screen when a spell might hit them by mistake.
- If any are killed, the people turn against whichever faction did it.

**Proposed, and playable in the prototype**

- A farm has one family, a village up to three, and a town up to sixteen people. The same people are there on each visit, less any who were killed. Nobody lives in the wild, in a castle or in a house that is mostly in ruins.
- They take no side, and neither side aims at them. When they hear a fight they drop where they are. After the enemy's turn they run home and hide, or off the map if their house is damaged or has fighters in it.
- An explosion, a wall of flame, a gust, splinters and falling roofs and floors hurt whoever is there. A bolt, arrow or bullet that misses can hit a villager in line with the target. Falling buildings hurt fighters too.
- The warning names the villagers whom the squad knows about and puts a yellow ring round each. If a spell would bring down part of a home, it says that people live there, whether or not anyone is inside. Unseen villagers are never given away.
- A wizard won't throw a fireball or a wall of flame at villagers with no enemy among them.
- Each villager that the squad kills costs 15 points of support in that county and 3 in every other. Each one that the Foe or the witchfinders kill makes that side 7.5 percentage points less likely to take a hundred there, which fades over about six months, and wins the college 6 points of support.

## Movement

**Decided**

- Each wizard has their own pool of movement points, as in X-Com. Points are not shared across the squad.

- Movement is freeform, and distances and ranges are measured directly instead of counted in cells.
- When a squad member moves, the player watches an animation of the movement.
- Few things move at once, because the game is turn-based.

**Proposed**

- Movement points are spent by distance in metres.
- Each unit occupies a small circle, so units can't overlap and can block doorways.
- Before the player commits, the game previews the reachable area, path, cover, line of sight and the targets a spell will hit.
- Range edges are forgiving, so players don't have to hunt for the perfect position. Destinations would also snap to good cover spots, which isn't built.
- Enemy AI generates and scores a limited set of candidate positions. People weigh how much of them the squad could see there, against how much of the squad they could.

## Cover and line of sight

**Proposed**

- Cover depends on how much of the target's body the attacker can see, found by tracing several lines between them.

## Magic

**Decided**

- Magic should feel powerful and purposeful. The game must not reward simply spamming fireballs at enemies.

**Leaning**

- Energy combined with spell cool-offs, in preference to mana points.
- Each wizard's energy pays for spells and for physical effort such as fast movement and climbing.

**Proposed**

- Movement points refill every turn. Energy carries over between turns and recovers slowly.
- Basic attacks, Mend, Steady and Unsettle are limited by energy alone. Every other spell also has a cool-off, from one turn for Gust and Drain to five for Fog, Raise storm and Fly.
- The most powerful spells take time to cast: they start on one turn and land on the next, and can be interrupted. (Not built.)

### Range

**Decided, and being tried in the prototype**

- Magic doesn't stop at a line. An ability is at full strength up to its range, then its chance to hit and its effect both die away over the next half of that distance.
- Both are multiplied by (1 - f) squared, where f goes from 0 at the range to 1 at the end of the fade. The drop is fastest at first. A step past the line costs about a third of the average result, and four steps leave a desperate shot.
- Each ability fades in its own way: less damage, healing or fright, a shorter push, a lower mound. A fireball also lands further from its mark.
- Bows follow the same rule. Melee doesn't, because an arm's reach is a real limit.
- Health and damage are in tens, so that the fade doesn't turn into steps.

## Schools of magic

**Decided**

- There are five schools: Earth, Air, Fire, Water and Spirit.
- Each wizard has one strong primary school, and can learn some spells from the others.
- The spells a wizard knows are a lasting part of that character. They learn more as the game progresses.
- Earth changes the landscape by building or levelling terrain, grows plants and controls wild animals.
- Fire is raw attack and defence, including fireballs and magical barriers.
- Air gives flight to the caster or others, scries distant areas and summons illusions.
- Water is primarily healing, with some attack and defence that is weaker than Fire's.
- Spirit's main skill is calling up the dead. It also helps with energy and morale, and can possess enemies.
- Class names: Druid for Earth, Magus for Fire and Sea Witch for Water. Classes are not named after individuals from mythology.

**Leaning**

- Spells from outside the primary school cost more to learn.
- Class names: Augur for Air, with Clairvoyant as the alternative, and Warlock for Spirit in place of Shaman.

**Proposed**

- Water's darker side is drowning, floods and healing that has a price. The Breton and British folklore of sea and weather witches is a source to draw on.
- Spirit also counters magic and speaks to the dead.
- The most powerful spells of each school can only be learned by its own wizards.
- Sample spells for each school. Those in the prototype are described further down, and not all of these are among them:

| School | Class | Minor spells | Standard spells | Major spells | Weakness |
|---|---|---|---|---|---|
| Earth | Druid | Entangling roots, calm animal | Break stone, grow a thicket, command a beast | Earthquake, open a chasm | Slow; less to work with indoors |
| Fire | Magus | Firebolt, light or douse flames | Fireball, wall of flame, will-o'-the-wisp, ward against missiles | Firestorm | Endangers allies and buildings |
| Air | Augur (leaning) | Gust that pushes, feather fall | Fly, scry | Storm that grounds flyers and blocks missiles, squad-wide illusion | Little direct damage |
| Water | Sea Witch | Mend a wound, douse | Healing mist, ice patch, fog bank | Raise a storm by the sea, flood, bring back a fallen ally | Weak attack |
| Spirit | Warlock (leaning) | Unsettle | Give or drain energy, dispel, a double of oneself | Raise the dead, possess an enemy | People fear it more than any other school |

- Each class has its own basic ranged attack. They look nothing alike, but the numbers are the same for all but the Magus, whose attack hits harder and costs more:
  - **Firebolt (Magus):** a ragged tongue of flame that clings for a moment to whoever it hits. It doesn't burst, so it can't be mistaken for a fireball.
  - **Elf-shot (Druid):** old flints get up off the ground and fly. In Scotland and Ireland, prehistoric arrowheads found in the fields were said to have been shot by elves.
  - **Brine lash (Sea Witch):** a rope of seawater, which soaks the ground where it lands.
  - **Stoop (Augur):** a falcon made of wind climbs, folds its wings and drops on its mark. It can also be sent after anyone whom the Augur's own birds are watching, with no line of sight. It flies over the walls, or in by the door if they are under a roof, and they can't tell where it came from. The Foe's augur can do the same.
  - **Long shadow (Warlock):** a shadow reaches out over the ground as an arm, and the hand closes on its victim.
- Schools interact through the world. Fire burns thickets, wind spreads fire, water on fire makes steam that blocks sight, and cold freezes standing water.
- Similar effects have different jobs. An earth wall would be solid and last, a fire barrier harms whoever crosses it and fades, and fog only blocks sight.

**Proposed, and playable in the prototype**

- **Wall of flame (Magus):** a line up to 8 m long that lasts three of the bandits' turns. It burns for 40 when lit, on crossing it, and on starting a turn in it. It doesn't block sight. Bandits go up to 10 m out of their way to avoid it, or much further if they are shaken or it would kill them.
- **Will-o'-the-wisp (Magus)** supports the others and harms nobody, and goes well with the Druid's Swamp. **Decided:** a child of light gold flame, called up only over a bog or a swamp. Enemies in sight of it try to go to it, and it disappears when one reaches it. Commanders are drawn, but the Foe's wizards and the old monsters aren't, and the people of Saltmarch have an old understanding of such lights. It is a magic of the bog and not of weather, so storm and gust do nothing to it, and it shines through fog. **Being tried:** 4 movement and 4 energy, two turns, ready again after four, within 18 m and with no need to see the spot. Those who are drawn strike only at whoever is in arm's reach. Half of Saltmarch's own people know better, which leaves out witchfinders and anyone the Foe brings there. Guards who haven't noticed the squad go too, and stay unaware. It goes out if fire dries the bog. The Foe's magus doesn't use it.
- **Fog (Sea Witch):** a dome 5 m in radius that lasts three turns. Nobody can see through more than 2 m of it, so people close together inside can still fight. It hides nobody from an explosion. It puts out any fire it covers. It takes five turns to come back, so there are two clear turns between banks. With three it never had to lift, and a careful squad could walk into a castle unseen.
  - A bank that appears from nowhere rouses every enemy who sees it, and anyone within a shout of them, though they don't know who is in it. Those who fight hand to hand wait 1.5 to 3 m outside. Archers shoot into it at random, and about one shot in eight finds a lone wizard. A hit, or having seen someone go in, narrows their aim. Enemies who last saw a wizard in the fog still go in after them.
- **Raise storm (Sea Witch):** a storm 4.5 m in radius that lasts three turns. It strikes everyone in it for 35 when it is raised, on entering, and at the start of each of their turns there, on any floor and whatever cover they have. It costs 6 energy and takes five turns to come back. It is stronger than anything else a Sea Witch has, because it can only be raised in a hundred that touches the sea, whatever its battlefield looks like.
  - Enemies go up to 10 m out of their way to avoid it, or much further if they are shaken or it would kill them. Anyone caught in it gets out on their next turn, and nobody goes in to attack. So most are struck twice.
  - In ten simulated battles at a northern village, with nine enemies against six wizards of level 4, it cut the health lost from 17% to 10%.
- **Flood (Sea Witch):** **Decided:** it raises the water of a river or pond round the spell and floods the land by its lie. Shallow water turns deep and land turns to shallow water. It ebbs after two turns and leaves marsh behind on the land. **Being tried:**
  - The water rises 0.9 m, just short of a bridge's deck, and less towards the edge, 8 m from the middle. It runs only where it could, so a steep bank keeps it in and a flat one doesn't. Moats rise as well. The sea doesn't, as Raise storm is for the coast, and neither does ice.
  - It costs 5 energy and takes five turns to come back, like Fog. It does no harm: whoever is out of their depth is carried to the nearest bank with room to walk, on either side, and has half of their next move. Nobody can be left standing in deep water.
  - The marsh is ordinary swamp: fire dries it, it goes in two months, and whatever needs a bog can use it.
  - In 20 simulated battles at a farm beyond a ford, with 12 enemies against six wizards of level 6, the squad lost 14% of its health with it and 14% without. The simulated player cast it only four times, and doesn't know how to cut the enemy in two, so that says it does no damage to the balance and not what it is worth.
- **Scry (Augur):** birds show every bandit within 9 m of a spot up to 30 m away, through roofs and walls, for this turn and the next. Bandits don't notice. It gives no line of sight for spells that need one, but the Augur's own falcon can go wherever the birds can see.
- **Swamp (Druid):** grass or soil within 4 m of a spot turns to bog and stays that way. It takes four times the movement to cross, and people in it can be seen and shot as usual. Bandits go round if that is quicker. It can't be made on paving or floors, so the Druid is strongest in open country.
- **Crows (Druid):** mob one person within 18 m for two of the bandits' turns. He keeps about a third of his aim, can't react or strike people who break away, and loses 5 health and 2 nerve each turn. They silence an archer rather than kill him, and there is a turn's gap before the Druid can send them again.
- **Fylgja (Druid)** replaces Panic beasts, which was seldom any use. **Decided:** it calls the beast that goes before the Druid, in ghostly blue, for this turn and the next, and takes three turns to come back. Each druid has a different one: a stag, a wolf, a bear, an eagle or a fox. It spies and it scares: its attacks take nerve and no health. The enemy don't try to attack it until it has attacked them. Otherwise it is like the Doppelgänger. **Being tried:** a boar for the sixth druid, 4 nerve a blow (more or less with the Druid's craft) for 4 movement, and animals that fear nothing else fear it too. An enemy who sees it before then isn't alarmed. The Foe's druid doesn't use it yet.
- Fog, scrying, swamp and crows are quiet, and don't give away where the squad is. Fire does.
- Gust takes every enemy in its way, throws them 5 m, and can blow them into a fire, off a wall or into a moat. Whoever is stopped short by a wall, a rock or another person takes 8 damage for each metre they had left to go.
- **Break stone (Druid)** replaces Raise earth, which nobody had a reason to cast. It strikes stone, brick and the walls of houses within 16 m: one casting knocks a hole in a house, two castings breach a castle wall, and three bring down a tower or part of a gatehouse. It can be cast every other turn, so that a castle isn't opened in one. It takes away the cover of walls and boulders, and the splinters do 25 damage to anyone beside them. It does nothing to roofs, fences or people in the open. Damaged stone cracks where it was struck, more widely the nearer it is to breaking, and stays cracked between battles until it is mended. Each piece keeps its last two marks.
- **Drain (Warlock)** gives back health as well as energy: 36 damage, for 24 health and 3 energy. It is how a warlock stays in a long fight.
- **Doppelgänger (Warlock):** a likeness of the Warlock that the player moves, for this turn and the next. The squad sees what it sees. **Decided:** the enemy believe in it, everything loosed at it misses, and a blow that lands shatters it. It has no attacks, spells or belongings. It takes three turns to come back, so there is never more than one. It has all of a turn's movement when it appears, is gone if the Warlock falls or leaves, and is quiet to cast. The Foe's warlock doesn't use it yet.
- **Raise spirit (every school).** **Decided:** a level 6 spell, cast once a battle by each wizard, so nobody has more than one. It takes the place of demons, and a spirit only ever fades: it never breaks free, and can't be sent away, because raising it is a pact.

| Spirit | Raised by | From | How it differs |
|---|---|---|---|
| Logi, wildfire in the Norse tales | Magus | A fire that has spread to three things within 4 m, which goes out | Fire does it no harm |
| Woodwose, the wild man of English carvings | Druid | A living tree within 3 m, which still stands | The hardest to kill, and the slowest |
| Morgen, a water spirit of Wales and Brittany | Sea Witch | Water or swamp within 3 m, unless frozen | |
| Kári, the Norse wind | Augur | Open sky, with no roof, wall or tree within 4 m | The fastest and the frailest. It blows apart under a roof |
| Sending, a corpse sent to kill in Icelandic tales | Warlock | Anyone dead for no more than three turns, whose body is used up. A dying friend will do, and then can't be saved | Horrifies whoever sees it |

  - **Decided:** they look like smoke in the shape of a person, in a colour of their own. They have a strong blow and no ranged attack. The spell costs energy to cast and more each turn, less with a talent, and the spirit goes if its wizard falls or has none left. Iron, arrowheads, bullets, magic, monsters, vargs and rowan hurt them, and other wood doesn't. Ordinary animals flee.
  - **Decided:** only the Foe's named wizards raise them among the enemy, from the squad's dead too. Villagers who see one and live swing their hundred to the witchfinders, whoever raised it: heavily for a Sending, and mildly for the others. It counts once, however many saw it, so killing witnesses one by one gains little.
  - **Being tried:** 5 energy to raise and 2 a turn, or 1 with Good terms. 48 damage a blow, for 5 movement. 15 points of support for the witchfinders after a Sending, and 5 after the others. Silver does half as much harm again. The Foe's wizards raise them from level 6, and leave the dying alone.
- Nobody can stand in deep water. Someone who falls in takes half the damage of the fall, climbs out on the nearest bank and moves half as far in their next turn.
- **Fly (Augur):** gives one wizard within arm's reach, or the Augur, a single flight, to be used by the end of their next turn. It crosses walls, towers and water in a straight line, at half a point of movement for each metre and no energy, so a fresh wizard goes 24 m. It takes five turns to come back, so it puts one wizard over a wall and not a squad. Nobody can land under a roof, or on a rooftop or rock with no way down, where nothing could reach them. Enemies can strike at someone taking off and shoot at them on the way. The Foe's augur doesn't use it yet.
- Gust also tears a gap about 3 m wide through fog, up to 12 m from the Augur, that lasts as long as the fog.
- A fireball that bursts anywhere inside fog clears the whole bank, whoever cast either. Whatever the fog had soaked doesn't catch fire from that blast. Smoke stays, since the fire feeds it, and so does the steam from a swamp that the same fireball dries.
- Cast from beyond their range, fog and scrying cover a smaller area and fire burns less.

### Working together

**Decided**

- Wizards of different schools can combine their spells, and new spells are designed with that in mind. It makes for more complex teamwork and gives a reason to keep particular wizards together.
- A Warlock can Unsettle or Drain someone they can't see if he is in range and a nearby Augur has scried him. Spells that fly through the air still need a clear line.

**Proposed, and playable in the prototype**

- "Nearby" is within 5 m, so the pair have to move together and one fireball or charge threatens both.
- A victim reached this way is alarmed but can't tell where the spell came from.
- The Augur's wind and the Sea Witch's fog work together: fog hides the squad, and a gust opens a lane to attack through. The enemy can see back along it.
- Fire boils a swamp dry. The steam hides people like fog until the end of the bandits' turn, and no fire is left. Swamp also puts out any fire already burning there.
- Crows need to see their target, but an Augur beside the Druid can guide them to anyone the birds are watching, even indoors.
- Crows won't fly into fog or fire. A bandit who runs into either shakes them off, and so can the squad's own spells by mistake.
- Someone blown into a swamp by a gust is stuck, and loses half of their next turn's movement.
- A gust fans a wall of flame. The part in its lane, about 3 m wide, spreads up to 3 m downwind, and the whole fire burns for three turns again. It burns everyone it reaches, on either side, but the wind goes first, so anyone thrown clear escapes. It can be cast at the fire alone. Walls stop it. The Foe's augur does it too, if it would burn more of the squad than of their own side.
- A storm puts out the part of any fire that it covers, and nothing can be lit under it.
- Fireballs and walls of flame set light to wooden buildings and to scenery such as hayricks and carts. A firebolt only may, and in one small place: 80% of the time on thatch or straw, 50% on wood and 20% on limewash, with other materials in between or a little below. It lights what it is aimed at, or what is behind whoever it misses. Fire spreads from part to part at the end of each round, quickly through thatch and bare timber and at a moderate pace through a half-timbered house with a tiled roof. Once about a third of a building has gone, the rest falls in. Once something is alight nothing is left to chance, so the player is told how many turns are left.
- A burning building takes 20 from anyone right beside it. Enemies and villagers inside run out, and no enemy goes in. Its smoke hides people as fog does, but chokes them: whoever starts a turn in it loses 1.5 energy instead of getting any back. The Foe's wizards weigh that when they choose where to stand. Ordinary soldiers and beasts use no energy, so it does nothing to them. The smoke clears about a turn after the fire is out. Fires end with the battle, but the damage and the scorching stay.
- The Sea Witch's brine lash puts out fire within 2.2 m of where it lands. A storm or fog puts out all that it covers. A gust drives fire about 3.5 m through a building.

**Ideas for later**

- Someone who loses their nerve while stuck in a swamp surrenders instead of running.
- The Druid panics horses into a charge.

**Open**

- Whether the class names stay a mix of traditions or the game takes on a stronger single theme. Proposed: keep the mix.

## Weapons and melee

**Decided**

- Wizards can carry melee weapons, not only staffs. Gandalf with a sword and Elric are the inspirations.

**Proposed**

- Melee attacks cost movement points and a little energy, and have no cool-off.
- Moving away from an enemy in melee reach risks a free attack (see [Turns](#turns)), so closing in and breaking away both matter.
- Weapons shape how a wizard plays. A staff favours casting, a sword favours fighting up close.
- A few rare weapons have a power and a price, such as an Elric-style blade that restores energy on a kill but harms its wielder.

## Pacing

**Decided**

- Enemy AI and level design keep the squad moving, not extra limits on energy recovery.
- Enemies put pressure on a squad that sits and rests.
- Levels can use time pressure to push the squad towards its goal.

## Visual effects

**Decided**

- Spells have visual effects.

**Proposed**

- Spell areas use true shapes, such as circles, cones and lines.
- Spells light their surroundings and cast shadows, and leave marks such as scorching as decals.

## Performance

Many models will be on screen at once: squad, enemies and terrain.

Characters were tested on the reference machine at 1,000 to 50,000 triangles each. Thirty animated people took 4.2 ms of graphics time a frame at 8,000 triangles, 5.0 ms at 20,000 and 6.7 ms at 50,000. With distance thinning on, 20,000 took 4.2 ms. Sixty people at 50,000 with no thinning still ran at 95 frames per second. Triangle count is therefore not the main limit. These figures had no textures, and the camera was at normal game distance.

The grey-box battle was measured on the reference machine on 2026-12-23. With 30 placeholder figures it averaged about 237 frames per second, and 159 with four explosions at once. The graphics card needed at most 5.7 ms on average of the 16.7 ms available for each frame. Those figures were simple shapes without skeletons.

With the painted squad and scenery, on the same day and on mains power, 30 people averaged 156 to 181 frames per second in the fields and 154 to 156 in the market town. Four explosions at once gave 103 to 122. The graphics card needed at most 9.1 ms on average, and video memory was about 430 MB. Every scene averaged well above the target, but single slow frames of up to 51 ms followed a fireball. Drawing the walkable area over several frames then cut the worst frame after a fireball in the town from 30 to 34 ms down to 18 to 21 ms, with one or two slow frames each time. One valid run in the fields gave a single slow frame of 18 ms.

[Performance lessons](performance-lessons.md) lists the general kinds of problem found so far, and what to ask of every new feature.

On 2026-12-26 bots played every sort of battlefield, every spell and the county map, on a slower computer without a graphics card, to find the costliest work. These changes followed, and none of them shows:

- **Finding routes** takes about a quarter of the time, because the steps between places are worked out once, whenever the ground changes, on other threads.
- **Broken walls and houses** are scanned for new ways a little in each frame. The longest frame after Break stone fell from 78 to 20 ms with the profiler running.
- **The ground** looks up only the materials that are there, out of eight. It uses ordinary lookups, because those with given slopes blurred the grass close to the camera.
- **Figures' pictures** are compressed and have smaller copies for distance. Fifty of them had neither.
- **Buildings** have about half as many corners, and plain outlines for their shadows.
- **The interface** rebuilds only the buttons, panels and washes that have changed.
- **Hidden enemies** stand still until they are seen.
- **On large screens** the 3D scene is drawn at 85, 77 or 67% of the size and sharpened, but only while the graphics card can't keep up with 60 frames a second. At 3840 x 2160 the reference machine needed 13 to 24 ms a frame at full size, and drawing at 77% saved about 5. Words and buttons stay at full size.
- **Vsync** is of the "mailbox" kind, with a limit at the screen's own rate. Ordinary vsync kept falling to 30 frames a second on the reference machine, in a window and in full screen, even when frames were ready in time.
- **The county map** is printed on a picture of its own, and printed again only when something in it changes. It had taken about 14,000 draw calls in every frame, and now takes under 200. While nothing changes it isn't drawn at all, and the gold round the button for ending the week stops shimmering once the player has been still for about ten seconds.
- **The first Stoop** no longer waits for the graphics driver to prepare its feathers.

On the reference machine at 3840 x 2160, battles, spells and enemy turns then ran at 55 to 61 frames a second as they are played, on 2026-12-27. Before, ordinary vsync often held it at 30. The worst frame while casting fell from 690 to 49 ms, though part of that is fairer bots, and the next wizard's reach is drawn in 173 ms instead of 334.

On 2026-12-28 the enemy's thinking was spread out. Each band's routes are worked out at once on other threads, and what can be seen from the places they might go is looked at while the one before them moves. On a slower computer without a graphics card, 14 enemies in a farm, a town and a castle took 0.8 to 1.4 seconds in all to make up their minds instead of 1.8 to 3.0, and the longest frame fell from 21 to 14 ms.

On 2026-12-29 bots played whole battles on the reference machine at 3840 x 2160, after burning buildings, storms, animals, villagers, the college and the cleverer enemy had come in. The enemy's turns had frames of up to 255 ms, a house caught fire in one of 194 and came down in one of 487, and a burning street stopped the picture for 4.4 seconds. The same battles now have no frame over 45.6 ms, and almost none over 33. They run at 55 to 61 frames a second, except while a whole inn burns, which takes them to 42 at the lowest. It had been 33.

The expected limits are:

- **Draw calls**: use shared materials, a texture atlas and instanced terrain, split into chunks by area and floor.
- **Shadow-casting lights**: allow only a few at once.
- **Transparent particles**: large overlapping spell effects are the likeliest cause of frame drops.

## Prototypes

The first was a grey-box battle, with one house, simple figures and no art. It showed that the idea was fast enough and could be played without a grid. The [game](../game/README.md) has grown out of it. The map generator, which was to be a second prototype, was built straight into that.

## Not in the game yet

Everything here is in this document, but not in the prototype as of 2026-12-30. Some of it is decided, and the rest is proposed.

- **Story:** the possessed, and any way to free them. Learning the Foe's reason by degrees. A Foe that learns from the player's tactics.
- **Magic:** learning spells from another school. Possessing enemies, illusions, dispelling and wards. Earth that builds or levels the ground: Raise earth was taken out for Break stone. Ice, floods and bringing back the fallen. Spells that take a turn to cast. A price for dangerous shortcuts to a spell.
- **Creatures:** meeting the Cailleach, the washer or the huldra. Bargains with creatures. What is special about each, such as sunlight on trolls. The Foe's wizards controlling monsters.
- **People:** guns that are slow to reload, go through armour or make smoke that blocks sight. Iron that weakens magic.
- **Battles:** jobs such as breaking a ritual, freeing a prisoner or an ambush, and time limits. People striking more than once in a turn. Snapping to cover. Weather and time of day that change: each kind of land has its own light.
- **Campaign:** rescuing wizards who were taken. Palaces that grow where the Foe has ruled for long.
- **Sound.**

## Open questions

The prototype has an answer to the first six, which can still be changed.

1. **How destructible and changeable is the world?** In the prototype, walls and floors break piece by piece, and buildings burn and fall in. The ground can only be turned to swamp.
2. **Which rendering style?** Built as proposed under [Visual approach](#visual-approach): realistic proportions with painterly surfaces.
3. **How much camera tilt?** Free, within limits. See [Camera](#camera).
4. **How do turns and combat work in detail?** See [Turns](#turns), [Morale](#morale) and [Character sheets](#character-sheets). Still open: whether enemies should strike more than once in a turn, and get stronger as the squad does.
5. **How do energy and cool-offs work in detail?** See [Magic](#magic).
6. **How much minor magic is there?** Each class has a cheap ranged attack of its own. There are no cheap utility spells.
7. **What is the college's backstory?** Deliberately left for later.
8. **What does the truce look like?** There are three treaties, which depend on how many counties the college rules. See [Campaign](#campaign). Still open: whether the game should say that one ending is the best.
9. **Can the player side with the Foe, or keep part of what it was protecting?** This decides how far the moral tension goes. The prototype has no way to do either.

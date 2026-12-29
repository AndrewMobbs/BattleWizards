# Playable prototype

A strategic map and the battles fought on it, which test the riskiest ideas in the [design document](../docs/design.md): freeform movement, multi-floor buildings, destruction and performance. The people are rigged models, built by [art/human](../art/human/README.md). The house, trees, stones and ground are built by the game from materials painted by [art/scenery](../art/scenery/README.md).

## Run it

1. Install [Godot 4.8](https://godotengine.org/download) (the standard version, not .NET).
2. In Godot's project manager, choose Import and pick `game/project.godot`.
3. Press F5.

On Windows, `play.cmd` in the top folder does all of this: it gets the latest version that has passed every check, prepares it and starts the game. The opening screen shows which version that is. It needs Git and Godot 4.8 on the path. After updating by hand, let Godot import the project again before playing, or new scripts won't be found.

The game opens on a title page. A new game begins with a book: a clerk's account of the land, what he has gathered of those who fight over it, and what started this war. Each war is named after the Foe's first attack, and the book shows on a map where that will fall. Turn its pages with the arrow keys, or close it with Esc. You can read it again from the menu.

Then comes the county map. Click a hundred to see who holds it, then march a group of wizards there, attack, or ask its people to join. End the week with the button or Space. The next can't be ended for a second after that, so that a double press doesn't skip one. The button turns gold once every group has moved, unless one could still attack where it stands. Choose "Test game" on the first screen to start with all 20 wizards and 1,000 riches, or "A single battle" to fight without the map.

**Saved games** are kept under the name of their war, so one campaign never writes over another. The game saves itself whenever something is settled, and keeps the latest of those and the one before it. F5 saves the week under its number, and asks before writing over the same week. F9 lists every game, with a map of who held what, to load or delete. Esc on the map opens a menu with all of this, and the way back to the title page. Games from older versions are moved into the list, and their wars are given names.

On the map:

- **Your aim** is to drive the Foe out of every hundred and kill its five named wizards. The college is the castle of Caer Luan, marked with a star. If it falls, all is lost.
- **The Foe's chosen** are those five. You learn who they are by meeting them. They guard Blackwold, lead attacks and corrupt counties. A black seal marks any that lead an attack, are near a group or your land, or have been placed by a report. When a group stands where one is hiding, it can hunt them down.
- **Events** (E) are reports from spies, gossip and any augur at the college: what the Foe and the witchfinders mean to attack next, strangers who corrupt a county, monsters, and people who would welcome you. One or two come in each week. All are true, but gossip only knows the county. The college register also notes there when one of your wizards reaches a new level.
- **County pages:** press T, or the button in the panel, to read about the county of the chosen hundred: a map of it, its story and those of its hundreds, how it is ruled, what its people think, and what has happened there since the war began. In a county that you rule, this is where you send gifts, strengthen the garrison or give it up.
- **Rivers and roads:** the panel names the rivers, lakes and bogs in a hundred, and where its roads lead. They don't change how far a group can march. A battle there has the same river on the same side, and the same roads.
- **The lamp** at the college shelters a group from the Foe. It shelters eight near the college and fewer further away, down to four, unless you rule a county nearby, when it shines from the castle too. The panel shows how many it shelters in each hundred.
- **Order** is how well the law is kept in a hundred, from peaceful to lawless. The panel says it in words, and a sooty border on the map shows where it is failing. A lawless hundred that nobody holds belongs to bandits: three quarters as many as would have defended it, and badly led. Beating them brings order to the county, and you choose whether to keep the hundred or hand it back to its Reeve, for its people's thanks. Beating those who keep the law lowers order, most of all where the battle was. Whoever holds a hundred, or a free county's castle, slowly brings it back. Harrowdene starts with three lawless hundreds next to the college's land, which make good first battles.
- **Hostile country** has half as many enemies again, and takes two steps to enter instead of one: land held by the Foe or the witchfinders, or where few people support the college.
- **Taking a county** needs its castle and two more of its six hundreds. Then you choose to rule it, for riches, or set it free, for its people's trust.
- **Allegiance** is whom the people of a hundred would sooner live under: themselves, the college, the witchfinders or the Foe. The panel says it in words for the hundred, and the county's page for all of it. You win support by protecting people, clearing bandits and sending gifts, and lose it by conquest and by ruling counties that dislike magic. Hundreds that like you well enough join without a fight.
- **Oppression** is how the Foe and the witchfinders win support. An independent-minded county resists for some months, but the longer they hold it, the weaker its movement for independence gets, and failed risings weaken it more.
- **Risings** can happen in any county where another cause has more support than whoever rules it, and sooner where order is low. Afterwards there is no law for four weeks, and then the county goes over to whoever its people want, which may be you. If one rises against you, you can let it go, pay or use force, which brings it closer to the Foe. Setting a county free before it rises keeps the peace and earns its thanks.
- **Crossed swords** mark where an attack will fall this week. Put a group there to meet it. A group caught by an attack can defend, or retreat to the next friendly or neutral hundred and leave the garrison to hold on alone. Nobody can retreat from the college.
- **Groups** of up to eight wizards travel and fight together. Make and change them at the college. Click a group in the panel, or its flag on the map, to give it orders. Two groups can't stop in the same hundred, except at the college. Every castle you hold has a hidden door, to the college and to the others, even if you don't rule the county yet. Going through takes all three of a group's steps, so it has to start its week at one of them.
- **New wizards** can be found from the panel on the right, but few are skilled and willing to fight. The first costs 150 riches, and each one after that 50 more than the last.
- **The wounded** stay with their group and don't fight until they are well. They need up to seven weeks. It goes by the lowest their health fell in the battle, and losing 30 or less needs no rest, so there is no need to heal everyone before the last enemy falls.
- **Wizards in a coma** have to be carried to the college by their group, and take twelve weeks to recover once they are there. They get no better on the road, and still take up a place under the lamp. From a castle you hold, its hidden door gets them there in one week. If nobody in the group is left awake after a defeat, the enemy takes them.
- **Battles** can be fought or settled at the odds shown.
- **Winning** brings out a treaty, which tells how the war went and how the land is divided. It reads differently if magic rules nine counties or more, or no more than one. You can put it away to look at the map, and come back to it with the button that ends the week.

In a battle:

Controls are shown at the top of the screen. Shift+Tab goes to the wizard with the most movement left. The pin in the corner of each ability's button, or Shift and its number, shrinks the blue area to where the wizard can walk and still use it this turn. End turn turns gold, with a shimmering rim, once every wizard has less than a fifth of their movement or no energy for anything, so if it stays dark you may have forgotten someone. Six wizards face ten bandits, two of them upstairs. Press M to go on to another place.

## What to look at

- **Performance:** frame rate and draw calls are at the top right. Press P to bring the map up to 30 animated figures, then throw a fireball.
- **Keys:** the list of keys is at the top left. Press H to hide it or bring it back. Your choice is saved with the game.
- **Clarity without a grid:** hover to see the path, its cost and how exposed you would be there.
- **Floors:** floors above the selected wizard are hidden. Use [ and ] to choose for yourself. A house opens by itself around any enemy you can see in it, on whichever floor: the roof, the walls towards the camera and anything else in the way are cut away. What is cut away still stands, and still stops arrows and spells: a wall leaves a stump, pale lines show the edges of the walls, doors, windows and roof, and thin slanting strokes fill them in. The watchtower and the corner towers of a castle open towards the camera too, like a doll's house, while you are in one or can see someone on its stair. Every storey shows at once, and whatever hides a person is left out. Click on any step you can see, or on the wall behind it, to go there.
- **Destruction:** a fireball breaks walls and trees. "Walkable area rebuilt" shows how long the game took to work out the new routes.

- **Morale:** wounded and outnumbered bandits get shaken, then run for the edge of the map. Those who hold a castle have far more nerve, and more still at the Foe's palace. If it goes, they fall back out of sight and return a few turns later. Wizards can panic too. The Warlock can frighten enemies or steady allies.
- **Bands:** people fight together. They use cover, come up out of sight, attack at once, and fall back to regroup when the odds are bad. Listen for their leader's orders. Without him they are fewer to a band, each picks their own target, and archers no longer step back into cover after a shot. Witchfinders hardly ever fall back. Those who hold a town or a castle stay near their posts at first.
- **The chief:** the one in red, with a helmet and a great blade. He calms and directs the others from behind. Bring him down and they lose heart.
- **Range:** choose a spell or attack. The gold line is where it starts to weaken, and the glow shows it dying away. Each target shows the chance to hit and the damage.
- **Parrying:** when only the target's skill, talents or buckler saved them from a blow, "Parried" floats up instead of "Miss". They raise what they hold, and steel on steel strikes sparks. Animals and the unarmed dodge instead.
- **Basic attacks:** each class has its own. The Magus throws a tongue of flame, the Druid flints, the Sea Witch a lash of seawater, the Augur a falcon made of wind, and the Warlock a reaching shadow.
- **Wall of flame (Magus):** click one end and then the other. It burns anyone who crosses it or stays in it. Your wizards walk round it unless there is no other way. A gust spreads it, and a storm, fog or swamp puts it out.
- **Burning buildings:** a fireball or a wall of flame sets light to timber, thatch, hayricks, carts and the like, and says so before you cast it. A firebolt never does, and stone, living trees and bridges don't burn. Fire spreads from where it began, and a gust drives it further. A thatched barn comes down after about 3 turns and a timber-framed, tiled house after about 6. Many houses hide their timbers under plaster or boards, and burn just the same. Point at the fire to see how long is left. It takes 20 from anyone right beside it, everyone inside runs out, and nobody can see through the smoke.
- **Putting fires out (Sea Witch):** Brine lash can be aimed at a fire with nobody there, and puts out what is within 2.2 m. Raise storm or Fog puts out everything it covers. While you choose where, everything that burns glows, and the part that would go out turns blue. Soaked timber can't catch again until the end of your next turn.
- **Fog (Sea Witch):** nobody can see through it, and it puts out fire. It can be cast again after five turns, two after the last bank has gone. Enemies who see it appear call out to anyone near them. Archers shoot into it blindly, and the rest wait for you just outside. A hit gives away where you are. A fireball that bursts inside it, yours or the enemy's, clears all of it. An enemy you can't see doesn't show as a gap in the movement area, so a wizard who walks into one stops short.
- **Raise storm (Sea Witch):** only in a hundred by the sea. A small storm stands over one place for three turns, and strikes everyone in it for 35, friend or foe: at once, when they walk in, and at the start of each of their turns there. Neither cover nor a roof is any help. It puts out fire and drives off crows. Enemies go round it, and get out if they are caught. It can be cast again after five turns. The Widow Carrow knows it too.
- **Scry (Augur):** birds show you every bandit in an area, even indoors, until the end of your next turn.
- **Swamp (Druid):** grass and soil turn to bog, which takes four times the movement to cross but doesn't block sight. Fire boils it away in a cloud of steam.
- **Hundreds:** press M to go on to the next of twenty-four places: a farmhouse, a market town, two farms, two wild places, a castle, the Foe's palace, the college, four villages of the north and west, and eleven lairs. Each looks the same whenever you return, but the enemy are placed differently every time. When a battle is over, R brings you back to the same place four weeks later, with the damage still there and some of it repaired. R during a battle starts it again. In a game on the county map, damage is saved with the game.
- **Villages of the north and west:** turf longhouses in the snow, and thatched cottages by the sea and on the moor. Their people fight as bandits do. Walls of turf can be broken. The windows in the north have heavy shutters, which stand open, so people inside can still see and shoot out, and be shot at.
- **The Foe's wizards:** sworn blades fight hand to hand and drain life, acolytes throw a cold green light, and an adept leads them. Meet them at the Foe's palace, with one of the five named ones, who act twice a turn, cast your own spells at you, and leave when badly hurt.
- **The Foe's palace:** cross the bridge and turn at the outwork to reach the gate. There is no other way in. A bridge can be broken, but the Foe will have rebuilt it by your next visit. Two of them keep watch from a balcony over the gate, and shoot at anyone on the first bridge or the outwork. They can't see the second bridge. To reach them, go up to the south wall and through the gatehouse. The watchtower at the outwork is held by two of them. Climb the winding stair inside it, or bring it down. Anyone who falls in the water climbs out on the nearest bank, and moves half as far next turn. A ramp leads from the yard up to the school of dark magic. It is the eighth place in turn when you press M, and stands in Blackwold on the county map.
- **Monsters:** each lair has one kind. Big ones act two or three times a turn and can't be pushed. Only vargs lose their nerve as people do, but a Druid can also panic the hounds (cù-sìth and cú sídhe), the water horses (kelpie, ceffyl dŵr and aughisky) and the lindworm. A ceffyl dŵr and Twrch Trwyth throw whoever they hit, and an aughisky heals itself when it bites. When one of them notices you, its cry wakes the whole lair. They know where you are by scent, though not in fog. They creep up out of sight until enough of them can strike, then all go for the same wizard: one who is hurt, or on their own. A draugr's dead stare takes nerve from a distance. A lair has as many as would be as hard to beat as eight people, or ten later on, however few live in the county.
- **Character sheets:** press C on the county map to see each wizard's attributes, spells, talents and belongings, and to change them. Click or drag things to put them on. Belongings can only be changed or bought at the college, so those who are away keep what they have. Someone with a level to spend is marked in red. C in a battle shows the sheet, but nothing can be changed there. Draughts on the belt appear beside the spells.
- **First talents:** everyone chooses a talent at level 2, and another every second level. Five are open from the start. Hardy gives health, and Duellist helps hand to hand. Light feet gives 2 more movement and no parting blows. Unshaken gives 2 more energy and a third less fright. Keen eye aims spells better, and cover helps the enemy a third less against bolts.
- **Learning spells:** new wizards know only their weapon and their own ranged attack. From level 2 a wizard at the college can learn a spell of their class, which takes three weeks: choose it on their character sheet. The wounded can learn while they heal, but not those recovering from a coma. Taking a wizard away with a group interrupts it, but nothing is lost. A wizard can have one spell ready at level 2 and one more at each level up to four at level 5. If they know more than that, choose which to keep memorised on the sheet, at any time between battles. "A single battle" gives everyone all their spells.
- **Making magic items:** ordinary goods are for sale at the college, but anything magical has to be made there. Press "Make magic" on a wizard's sheet and click what they should make with the college's craftsmen. A potion takes a week, and the best sword takes five and a wizard of level 5. The materials are paid for at the start. The wizard leaves their group, and must be well. Calling them away interrupts the work, but nothing is lost.
- **Rivers:** a stream can be waded anywhere. A river is too deep, so look for a bridge, or for a ford, where the water ripples white and stones show through it. Few places have both. Bridges can be broken, stone ones with Break stone and timber ones with fire, but what falls lodges in the river, and anyone can wade across there. In the mountains rivers are frozen, and anyone can walk across. Bogs and fens slow you down.
- **Defending:** when the enemy attack a place that you hold, they come for you from the first turn. In a castle, get ready for them at the gate and the footbridge. Its doors are shut, and a sign hangs over each: click the sign or the door to open it for a sally, or to shut it again. That takes nobody's movement, but each door moves only once a turn, and not while somebody stands in the way or it burns. The enemy all go for one door and hack at it, which takes three of them about four turns once they are there, and fewer of them longer. Strike back from above: from the balcony over the gate, or from the battlements or a window over any other door, people lean out to see and hit whoever is right below them. If they have nobody left with a blade, or nothing comes of it for eight turns, they go home and you have won.
- **Castles:** archers hold the battlements on both sides of the gate, and the towers at the corners if those have a stair. They watch the causeway, stay up there whatever happens below, and step back behind the wall after a shot while they have a leader. Fog in the gateway hides you from the yard, but not from them until you are in it. They come down once most of the garrison is gone. A wall of flame along the walk, or bringing down the wall under them, gets them off it. More of them stand on the balcony over the gate, and shoot straight down at whoever is at it. Get in by the gate, by the footbridge and back gate on the west side, or through the wall: two fireballs or two castings of Break stone on one spot bring it down. Steps on the east and west sides lead up to the wall walk. From there a door in each corner tower leads to a winding stair up to its roof, unless it has a pointed one. If you hold the castle, you start inside it.
- **The college:** two long brick houses in a lake, with a round tower at each end of the front. There are two ways in: over the stone causeway to the front door, which can't be broken, and over the footbridge to the bell tower at the back. A wall as thick as a room divides the houses, with two ways through it on the ground floor and one on each floor above, so you can lose one house and hold the other. Each house has its own stairs. The squad starts in the hall, beside the lamp.
- **Fallen wizards:** a wizard with no health left is dying, and you have three turns to bring another next to them. Click the fallen wizard, or use the button that appears, to put them into a coma with the sleep-thorn. Click again to drag them. Anyone at the edge of the map can leave, with whoever they are dragging. Winning saves everyone who isn't dead yet.
- **Doors:** castles, the Foe's palace and the college have heavy wooden doors, which the enemy keep shut. Two castings of Break stone or three fireballs break one down, and it burns through in four turns if it catches fire. Anyone beside it can also hack at it, for 6 movement, which takes about a dozen blows. A door is back by your next visit.
- **Break stone (Druid):** cracks open walls, towers, boulders and anything else of stone, and knocks holes in houses whatever their walls are made of. One casting breaks a house wall, two breach a castle wall and three bring down a tower, with whoever is on it. Stone that has been struck but still stands shows it: the face is crushed where the blow fell, and cracks spread as it weakens. Fireballs mark stone too. The cracks are still there the next time you fight in the same place, unless the wall has been mended. Splinters hurt anyone next to it, whatever cover they are in. The Druid has to miss a turn between one casting and the next.
- **Gust (Augur):** throws every enemy in its way back 5 m. Being thrown against something hurts, and so does going over an edge. Aimed at a wall of flame, with or without an enemy in the way, it blows the fire up to 3 m further and starts its three turns again. Whoever the fire reaches is burned, friend or foe, but those the wind throws clear are not.
- **Fly (Augur):** lets the Augur or a wizard right beside them fly, once, this turn or next. A flight passes over walls, towers and water, and goes as far as a sprint for the same movement, but takes no energy. They must land in the open, somewhere they could walk on from. Indoors they go out by the nearest door first, and that counts towards the distance. Places in the blue area that a flight can't reach are walked to, which doesn't use it up. Enemies react to someone in the air as they do to someone walking, and a storm strikes them. It can be cast again after five turns.
- **Drain (Warlock):** takes health from an enemy, and gives you 24 health and 3 energy.
- **Crows (Druid):** mob one bandit for two turns. He keeps about a third of his aim, can't react to anyone moving past, and loses a little health and nerve each turn. Fog and fire drive them off. Beside an Augur who has scried him, the Druid can send them indoors.
- **Panic beasts (Druid):** bursts like a fireball, reaching 4 m every way, and takes up to 8 nerve from every animal in it: vargs, the great hounds, water horses and lindworms. It hurts nobody, and people, trolls, redcaps, draugar, the nuckelavee and Twrch Trwyth feel nothing. One casting sends the more timid vargs running and shakes the rest. The big ones take two or three.
- **Unsettle (Warlock):** takes 5 nerve, as much as two or three bolts, and cover is no help against it as long as you can see some of the target. A bandit with no nerve left runs. Those near their chief lose only half as much.
- **Working together:** once the Augur has scried a bandit, a Warlock within 5 m of the Augur can Unsettle or Drain him through any wall. The Augur's Gust, aimed at fog, blows a gap that you can see through.
- **Hidden enemies:** bandits marked "unaware" haven't noticed you. Come from behind, or use walls. A question mark is where one was last seen.
- **Reactions:** end a turn with movement points left, and your wizards attack bandits that move in view. Bandits do the same to you. Walking away from one in reach gives it a free blow.

## Measure performance

This plays a scripted battle for about a minute, then saves a report and pictures:

```
godot --path game res://scenes/demo.tscn -- --out=C:/some/folder
```

Add `--figures` after the `--` to compare crowds of 16, 30 and 60 animated people at 1,000 to 50,000 triangles each.

Leave the window in front while it runs. Frame rate is uncapped, so the report shows how much headroom there is.

Bots can also play short scenes of each sort of battlefield, every spell, enemy turns and the county map, with the same mouse and keys as a player:

```
godot --path game res://scenes/bots.tscn -- --out=C:/some/folder --size=3840x2160
```

`--scenes=castle,spells` plays only those. `res://scenes/playing.tscn` plays whole battles instead, with fires and storms, and says what was going on in each stutter. To see which functions are slow as well, start the listener first in another window, and add `--remote-debug tcp://127.0.0.1:6010` before the name of the scene:

```
godot --headless --path game --script res://scripts/tools/listener.gd -- --out=C:/some/folder
```

[Timing the game on the reference machine](../docs/timing-rounds.md) lists the runs that compare one version with another.

## Measure how hard battles are

This fights battles by itself, with a careful but unimaginative captain for the squad, and says how much of their health it cost:

```
godot --headless --fixed-fps 60 --path game --script res://scripts/tools/trials.gd -- --lair=varg --men=8 --level=3 --battles=8
```

`--lair` is a creature, `people` for a northern village, or `farm`, `town`, `castle` or `college` with `--side=witchfinders`, `foe` or `outlaws`. `--leader=no` takes away their commander, and `--defend=yes` has them attack the squad there. The captain isn't as good as a person, so compare one kind of battle with another. `--talent=hardy` gives everyone that talent, to compare it with another. The top of the script lists the rest.

## Not in it yet

Snapping to cover, wind-up spells, demons and sound.

## Tests and code

[docs/architecture.md](../docs/architecture.md) says how to run and add tests, how the code is arranged, and where to add an ability, an enemy, a building and so on. The decisions behind it are in [docs/decisions](../docs/decisions).

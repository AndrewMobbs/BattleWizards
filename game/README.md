# Playable prototype

A strategic map and the battles fought on it, which test the riskiest ideas in the [design document](../docs/design.md): freeform movement, multi-floor buildings, destruction and performance. The people are rigged models, built by [art/human](../art/human/README.md). The house, trees, stones and ground are built by the game from materials painted by [art/scenery](../art/scenery/README.md).

## Run it

1. Install [Godot 4.8](https://godotengine.org/download) (the standard version, not .NET).
2. In Godot's project manager, choose Import and pick `game/project.godot`.
3. Press F5.

On Windows, `play.cmd` in the top folder does all of this: it gets the latest version, prepares it and starts the game. It needs Git and Godot 4.8 on the path. After updating by hand, let Godot import the project again before playing, or new scripts won't be found.

The game opens on the county map. Click a hundred to see who holds it, then march a group of wizards there, attack, or ask its people to join. End the week with the button or Space. The button turns gold once every group has moved, unless one could still attack where it stands. F5 saves and F9 loads, and the game also saves itself every week. Choose "Test game" on the first screen to start with all 20 wizards and 1,000 riches, or "A single battle" to fight without the map.

On the map:

- **Your aim** is to drive the Foe out of every hundred and kill its five named wizards. If the hundred with the star falls, the college is lost.
- **The Foe's chosen** are those five. You learn who they are by meeting them. They guard Blackwold, lead attacks and corrupt counties. A black seal marks any that lead an attack, are near a group or your land, or have been placed by a report. When a group stands where one is hiding, it can hunt them down.
- **Events** (E) are reports from spies, gossip and any augur at the college: what the Foe and the witchfinders mean to attack next, strangers who corrupt a county, monsters, and people who would welcome you. One or two come in each week. All are true, but gossip only knows the county. The college register also notes there when one of your wizards reaches a new level.
- **The lamp** at the college shelters a group from the Foe. It shelters eight near the college and fewer further away, down to four, unless you rule a county nearby, when it shines from the castle too. The panel shows how many it shelters in each hundred.
- **Hostile country** has half as many enemies again, and takes two steps to enter instead of one: land held by the Foe or the witchfinders, or where people have less than 40% consent.
- **Taking a county** needs its castle and two more of its six hundreds. Then you choose to rule it, for riches, or set it free, for its people's trust.
- **Consent** falls in counties that dislike magic. At nothing they rebel, and crushing them brings them closer to the Foe.
- **Crossed swords** mark where an attack will fall this week. Put a group there to meet it. A group caught by an attack can defend, or retreat to the next friendly or neutral hundred and leave the garrison to hold on alone. Nobody can retreat from the college.
- **Groups** of up to eight wizards travel and fight together. Make and change them at the college. Click a group in the panel, or its flag on the map, to give it orders. Two groups can't stop in the same hundred, except at the college. Every castle you hold has a hidden door, one step from the college and from the others, even if you don't rule the county yet.
- **The wounded** stay with their group and don't fight until they are well. They need up to seven weeks. It goes by the lowest their health fell in the battle, and losing 30 or less needs no rest, so there is no need to heal everyone before the last enemy falls.
- **Wizards in a coma** have to be carried to the college by their group, and take twelve weeks to recover once they are there. They get no better on the road, and still take up a place under the lamp. A castle you hold is one step from the college, by its hidden door. If nobody in the group is left awake after a defeat, the enemy takes them.
- **Battles** can be fought or settled at the odds shown.

In a battle:

Controls are shown at the top of the screen. Shift+Tab goes to the wizard with the most movement left. End turn turns gold, with a shimmering rim, once every wizard has less than a fifth of their movement or no energy for anything, so if it stays dark you may have forgotten someone. Six wizards face ten bandits, two of them upstairs. Press M to go on to another place.

## What to look at

- **Performance:** frame rate and draw calls are at the top right. Press P to bring the map up to 30 animated figures, then throw a fireball.
- **Keys:** the list of keys is at the top left. Press H to hide it or bring it back. Your choice is saved with the game.
- **Clarity without a grid:** hover to see the path, its cost and how exposed you would be there.
- **Floors:** floors above the selected wizard are hidden. Use [ and ] to choose for yourself. A house opens by itself around any enemy you can see in it, on whichever floor: the roof, the walls towards the camera and anything else in the way are left out. The watchtower opens towards the camera too, like a doll's house, while you are in it or can see someone on its stair. Every storey shows at once, and whatever hides a person is left out. Click on any step you can see, or on the wall behind it, to go there.
- **Destruction:** a fireball breaks walls and trees. "Walkable area rebuilt" shows how long the game took to work out the new routes.

- **Morale:** wounded and outnumbered bandits get shaken, then run for the edge of the map. Those who hold a castle have far more nerve, and more still at the Foe's palace. If it goes, they fall back out of sight and return a few turns later. Wizards can panic too. The Warlock can frighten enemies or steady allies.
- **The chief:** the one in red, with a helmet and a great blade. He calms and directs the others from behind. Bring him down and they lose heart.
- **Range:** choose a spell or attack. The gold line is where it starts to weaken, and the glow shows it dying away. Each target shows the chance to hit and the damage.
- **Basic attacks:** each class has its own. The Magus throws a tongue of flame, the Druid flints, the Sea Witch a lash of seawater, the Augur a falcon made of wind, and the Warlock a reaching shadow.
- **Wall of flame (Magus):** click one end and then the other. It burns anyone who crosses it or stays in it. Your wizards walk round it unless there is no other way.
- **Fog (Sea Witch):** nobody can see through it, and it puts out fire. It can be cast again after five turns, two after the last bank has gone. Enemies who see it appear call out to anyone near them. Archers shoot into it blindly, and the rest wait for you just outside. A hit gives away where you are. An enemy you can't see doesn't show as a gap in the movement area, so a wizard who walks into one stops short.
- **Scry (Augur):** birds show you every bandit in an area, even indoors, until the end of your next turn.
- **Swamp (Druid):** grass and soil turn to bog, which takes four times the movement to cross but doesn't block sight. Fire boils it away in a cloud of steam.
- **Hundreds:** press M to go on to the next of twenty places: a farmhouse, a market town, two farms, two wild places, a castle, the Foe's palace, four villages of the north and west, and eight lairs. Each looks the same whenever you return, but the enemy are placed differently every time. When a battle is over, R brings you back to the same place four weeks later, with the damage still there and some of it repaired. R during a battle starts it again. In a game on the county map, damage is saved with the game.
- **Villages of the north and west:** turf longhouses in the snow, and thatched cottages by the sea and on the moor. Their people fight as bandits do. Walls of turf can be broken.
- **The Foe's wizards:** sworn blades fight hand to hand and drain life, acolytes throw a cold green light, and an adept leads them. Meet them at the Foe's palace, with one of the five named ones, who act twice a turn, cast your own spells at you, and leave when badly hurt.
- **The Foe's palace:** cross the bridge and turn at the outwork to reach the gate, or take the goat path through the ravine to the back gate. Two of them keep watch from a balcony over the gate, and shoot at anyone on the first bridge or the outwork. They can't see the second bridge. To reach them, go up to the south wall and through the gatehouse. The watchtower at the outwork is held by two of them. Climb the winding stair inside it, or bring it down. Anyone who falls in the water climbs out on the nearest bank, and moves half as far next turn. A ramp leads from the yard up to the school of dark magic. It is the eighth place in turn when you press M, and stands in Blackwold on the county map.
- **Monsters:** each of the eight lairs has one kind. Big ones act twice a turn and can't be pushed. Only vargs can be frightened.
- **Character sheets:** press C on the county map to see each wizard's attributes, spells, talents and belongings, and to change them. Click or drag things to put them on. Someone with a level to spend is marked in red. C in a battle shows the sheet, but nothing can be changed there. Draughts on the belt appear beside the spells.
- **Learning spells:** new wizards know only their weapon and their own ranged attack. From level 2 a wizard at the college can learn a spell of their class, which takes three weeks: choose it on their character sheet. The wounded can learn while they heal, but not those recovering from a coma. Taking a wizard away with a group interrupts it, but nothing is lost. A wizard can have one spell ready at level 2 and one more at each level up to four at level 5. If they know more than that, choose which to keep memorised on the sheet, at any time between battles. "A single battle" gives everyone all their spells.
- **Castles:** get in by the gate, by the footbridge and back gate on the west side, or through the wall: two fireballs or two castings of Break stone on one spot bring it down. Steps on the east and west sides lead up to the wall walk. If you hold the castle, you start inside it.
- **Fallen wizards:** a wizard with no health left is dying, and you have three turns to bring another next to them. Click the fallen wizard, or use the button that appears, to put them into a coma with the sleep-thorn. Click again to drag them. Anyone at the edge of the map can leave, with whoever they are dragging. Winning saves everyone who isn't dead yet.
- **Break stone (Druid):** cracks open walls, towers, boulders and anything else of stone. Two castings breach a castle wall and three bring down a tower, with whoever is on it. Stone that has been struck but still stands shows it: the face is crushed where the blow fell, and cracks spread as it weakens. Fireballs mark stone too. The cracks are still there the next time you fight in the same place, unless the wall has been mended. Splinters hurt anyone next to it, whatever cover they are in.
- **Gust (Augur):** throws every enemy in its way back 5 m. Being thrown against something hurts, and so does going over an edge.
- **Drain (Warlock):** takes health from an enemy, and gives you 24 health and 3 energy.
- **Crows (Druid):** mob one bandit for two turns. He keeps about a third of his aim, can't react to anyone moving past, and loses a little health and nerve each turn. Fog and fire drive them off. Beside an Augur who has scried him, the Druid can send them indoors.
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

## Not in it yet

Snapping to cover, wind-up spells, demons and sound.

## Tests

```
godot --headless --path game --import
godot --headless --path game --script res://tests/run.gd
```

They also run on GitHub for every pull request. Add `--` and the name of a folder, a file or a test to run only some of them, such as `-- campaign`, `-- spells` or `-- fog_blocks_sight`. Add `-- --part=1/4` to run a quarter of them, so that four can run at once, and `-- --list` for their names.

- **To add one,** write a method whose name starts with `test_` in one of the files in `tests/battle` or `tests/campaign`. `tests/battle_test.gd` has helpers for setting up a fight. A test that hits a script error fails, and so does one that checks nothing.
- **`tests/saves`** has games saved by older versions, which must always load. Add one when the way games are saved changes, and never replace those that are there.
- **`tests/records`** has what those games should hold, and how each map is built. Damage is saved by the number of each piece, so a map that is built in another order would move the ruins in people's games. After a change that is meant, run the test with `-- --record`.

## Code

| Script | Purpose |
|---|---|
| `rules.gd` | Every balance number, class and ability |
| `battle.gd` | Turns, orders, spells, input and previews |
| `battle_map.gd`, `piece.gd` | Ground, house, scenery and damage |
| `building.gd` | A kit that builds houses, shops, inns, halls and churches from 2 m pieces |
| `town_map.gd` | The market town: its layout, stalls, carts and church tower |
| `outland_map.gd` | The north and west: villages, shores, moors, mountains and lairs |
| `croft.gd`, `tackle.gd` | Turf, stone and plank houses, and the boats, racks, stones and pines around them |
| `horse.gd` | A rigged horse, built by [art/horse](../art/horse/README.md) |
| `rampart.gd`, `round_tower.gd`, `watch_tower.gd`, `gatehouse.gd` | The walls and towers of castles |
| `masonry.gd` | Turns boxes, beams and leaves into the visible shape of scenery |
| `nav_field.gd` | Hidden fine grid for finding paths |
| `watch.gd` | Who has seen whom, alarms and who can react |
| `morale.gd` | Nerve, fleeing and panic |
| `foe_ai.gd` | What enemies do, and which spells the Foe's wizards cast |
| `demo.gd` | The scripted performance demo |
| `wizard.gd`, `items.gd`, `talents.gd` | Who each wizard is, everything they can carry, and what they can learn |
| `chosen.gd` | The Foe's five named wizards |
| `reports.gd`, `events_page.gd` | What the college hears each week, and the page that shows it |
| `character_sheet.gd`, `item_slot.gd` | The page about each wizard, and the squares that hold belongings |
| `figure.gd` | The animated people, and how detailed they are |
| `wading.gd` | The slow, heavy walk through swamp |
| `beast.gd` | The animated creatures |
| `unit.gd`, `effects.gd`, `camera_rig.gd`, `hud.gd` | Figures, spell visuals, camera and interface |
| `trim.gd`, `plate.gd`, `gauge.gd` | How the interface looks: the leather and parchment themes, the panels and buttons drawn from shapes, and the tubes for health and so on. `art/interface/paint_grain.py` paints the leather and parchment |

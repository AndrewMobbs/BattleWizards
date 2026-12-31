# How the code is arranged

This is for whoever changes Battle Wizards. What the game is meant to be is in the [design document](design.md), how to play it in the [README](../game/README.md), and why things are as they are in [decisions](decisions).

## Folders

The scripts are in folders, lowest first. Each may use those above it in this table and none below, and `figures`, `effects` and `maps` may use each other. `tests/code/layers.gd` checks that. So nothing above `battle` knows how a battle is run or what is on the screen, and whole campaigns can be played in a test. When a script needs something from a lower row, have the lower one pass it in.

| Folder | What is in it |
|---|---|
| `rules` | Every balance number, by subject: `abilities.gd` (blows and spells), `beings.gd` (classes, enemies, villagers and creatures), `nerve.gd`, `bands.gd` (how enemies fight together and what they weigh), `elements.gd` (fire, fog and swamp), `growth.gd` (attributes, experience and boons), `senses.gd`, and `rules.gd` for what a turn is made of. Then wizards and what they carry and learn, the Foe's chosen and the sides. `shape.gd` says what a line of a table must look like, and `paths.gd` measures lines across the ground |
| `figures`, `effects` | Animated people and creatures, and everything that flies, burns or bursts |
| `maps`, `maps/buildings` | The places fought over. `masonry.gd` turns boxes, beams and leaves into the visible shape of scenery, and `piece.gd` is anything that can be broken |
| `campaign` | The strategic game (`realm.gd`), with the groups of wizards (`groups.gd`), work and goods at the college (`college.gd`), what a battle leaves behind (`aftermath.gd`), the lie of the land (`atlas.gd`, `waters.gd`, `roads.gd`), counties and their history (`gazetteer.gd` from before the war, `annals.gd` since), what the war is called (`war.gd`) and the book that it opens with (`history.gd`), order, allegiance, attacks, the plans of the chosen, where the monsters are (`monsters.gd`), the cards that wizards are dealt from (`deck.gd`), reports, questions for the player, what it costs to rule too much (`dominion.gd`), saved games (`saved_game.gd`) and where they are kept (`shelf.gd`) |
| `battle` | The battle (below) |
| `interface` | The county map, the character sheets and the rest of the screens. `trim.gd` has the leather and parchment themes, and `art/interface/paint_grain.py` paints those. `chart.gd` draws everything in the manner of the map, `vignette.gd` shows the country behind each wizard's portrait, painted by [art/backgrounds](../art/backgrounds/README.md), and `emblem.gd` the badges of the schools. `game_menu.gd` has everything about a campaign that isn't playing it: the opening screen, the book, the cards, saving and loading. `dealing_page.gd` deals them on a `card_table.gd`, where each is a `playing_card.gd` that bends as it moves, with a face from `card_printer.gd`. The pictures of items are made by [art/items](../art/items/README.md) |
| `tools` | The scripted performance demo, the bots, the listener, the trials with their captain, and `campaigns.gd`, which plays the strategic game by a plan |

The campaign hands a battle a `Mission` and gets an `Outcome` back. Neither side reads the other's insides.

`battle.gd` runs the turns and the player's orders. The rest is split by subject, and each part is a variable of the battle:

| Script | Purpose |
|---|---|
| `spells/` | What each kind of ability does, in a class of its own. A `Cast` is one use of one |
| `lasting/`, `lingering.gd` | Fire, storms, fog, swamps, birds and crows that stay for a while, and how they answer each other |
| `fires.gd`, `lasting/blaze.gd` | What catches fire, how that spreads, when it brings a building down and what puts it out. `maps/kindling.gd` knows what burns |
| `setup.gd`, `first_use.gd`, `ending.gd` | What a battle is told before it starts, what is drawn behind the loading screen so that nothing stalls later, and how it is wound up |
| `aim.gd`, `harm.gd` | Who can be seen and hit, and what happens to those who are struck, thrown or dropped |
| `watch.gd`, `morale.gd`, `fallen.gd` | Who has seen whom, nerve and panic, and the dying |
| `foe_ai.gd`, `foe_turn.gd` | What enemies choose, and how they carry it out |
| `siege.gd`, `view/door_sign.gd` | The doors of a stronghold: opening, shutting and hacking at them, and what those who are shut out do. `maps/door.gd` is the door itself |
| `gunnery.gd`, `view/gun_sign.gd` | The witchfinders' bombard: where it is put, who serves it, and what it is fired at. It belongs to `Siege`, and `maps/bombard.gd` is the gun itself |
| `pack.gd`, `warband.gd` | What creatures, and people, decide to do together |
| `tactics.gd`, `sightlines.gd` | Where one of a band goes, and what can be seen from there |
| `search.gd` | Finds the best place that somebody could get to. Whoever asks says what makes one good |
| `unit.gd`, `view/likeness.gd`, `view/nameplate.gd` | Somebody in the battle, their model, and the name over their head |
| `muster.gd`, `spawner.gd` | Where enemies are posted, and putting everyone on the map |
| `nav_field.gd`, `walk_plan.gd`, `walking.gd` | The hidden fine grid for finding paths, where the selected wizard can walk, and walking there |
| `flying.gd` | Where a wizard can fly to with the Augur's spell, and flying there |
| `previews.gd`, `pointer.gd` | What the player is told before they commit, and what they are pointing at |
| `view/` | The camera, daylight, buildings cut open to look inside, and what is drawn on the ground |

What it looks like is in `effects`, which knows nothing of the rules. `effects.gd` has a part for each subject: `bolts.gd`, `fire_view.gd`, `skies.gd` for fog, storms and birds, and `rubble.gd`. `Particles` makes every cloud of particles, and `Matter` what they and the bolts are made of. Marks that stay on the ground belong to the map, since they are saved with it.

A map is put together by `battle_map.gd` and whatever extends it. What several kinds of place have in common is in parts of its own: `props.gd` for trees, carts and walls, `watercourse.gd`, `river_marsh.gd`, `inundation.gd` for what a flood covers, `livestock.gd`, `remains.gd` and `buildings/`. Put new things there, and not in a map that others extend.

### To add something

The tables in `rules`, `Figure.LOOKS` and the counties have a shape beside them, such as `Abilities.KIND_SHAPE`. A test holds every line against it, so a misspelt or missing entry fails there. A new entry goes into the shape first.

- **An ability** that does what others do is a line in `Abilities.ALL`. Add its name to the `abilities` of a class or an enemy.
- **A new kind of ability** is a class in `battle/spells`, a line in `Abilities.KINDS` and one in `Spells`. Extend `StrikeSpell` if it is aimed at an enemy and may miss, `PersonSpell` if it is aimed at anyone, and `GroundSpell` if it is aimed at a place. It says when it is allowed, what happens, what the player is told, and when an enemy would cast it.
- **A kind of bolt** is a class in `effects/bolts` that extends `Bolt`, and a line in `Bolts.KINDS` and in the list below it.
- **Something that stays** is a class in `battle/lasting`, put on the map with `Lingering.add` and found with `Lingering.of`. It says for itself what fire, wind and other spells do to it. If it leaves something when its turns run out, say so in `leave_behind`. If nobody can stand on the ground while it is there, `NavField.sink` that ground and call `Harm.ground_changed`, as `Flood` does. If it hurts whoever is in it, extend `Peril`, and the enemy will keep out of it. A spirit is also a `Unit`: see [decision 014](decisions/014-a-spirit-is-bound-to-its-wizard.md). So is a `Semblance`, which is a double or a fylgja: a shape that the player walks about and that nothing but a blow can end.
- **A class of wizard** is a line in `Beings.CLASSES`, with names in `Wizard.NAMES`, a colour and a badge in `Emblem`. Its pile of cards is in `Deck.SCHOOLS`. Each name needs a story in `Wizard.PEOPLE` and a picture from `art/backgrounds`.
- **A druid** also needs a `fylgja` in `Wizard.PEOPLE` that no other has. A new one is a line in `Beings.FYLGJUR` and in `SpiritBeast.KINDS`.
- **A way of fighting** is a line in `Bands.TEMPERS`, given to a side in `Faction.SIDES`.
- **An enemy** is a line in `Beings.FOLK`, or in `Beings.CREATURES` with its model in `Beast.KINDS` or `Figure.LOOKS`.
- **A way of finishing a house** goes in `TownHouse`, which changes only how a `Building` looks. Give the shapes of its pieces a name of their own, since houses share them by name.
- **A building** extends `Building`. It says whether people can stand on it, whether it opens to view, where lookouts go and how it is dressed for whoever holds it, so that maps don't have to know what it is.
- **Something that burns** is a line in `Kindling.SCENERY`, or a building whose `tinder()` says so. Its `Surface` says how likely a firebolt is to light it, in `Elements.FIREBOLT_LIGHTS`. How fast fire spreads and how long things last are in `Rules`, by `Tinder`.
- **An item or a talent** is a line in `items.gd` or `talents.gd`. An item with a `maker` is made at the college, and one with only a `price` is sold there.
- **A key** is a row in `Keys`, under the screen that answers to it. The help in a battle is made from those rows.
- **Something that only helps to test the game** asks `DebugMode.on` first, which `play.cmd --debug` sets. A key for it is a row with `"debug": true`.
- **A new screen** arranges what it holds with Godot's containers. The older ones put things at fixed places, which is tolerable because the window has one shape, but every change to those means moving their neighbours by hand.
- **A report** is a block in `Reports._all`.
- **A river, lake, bog or island** is a line in `Waters`, and a road one in `Roads`. The tests check that rivers run downhill on the hills listed there, so a new river may need a new hill. `Lie` works out from them what each battlefield has, and `Watercourse` puts the river there. Moving a river or road also moves whatever is built beside it, so raise the number of that kind of map (below).
- **A name for a war** is a line in `War.CAUSES`, with the hundred where the Foe strikes first and the story of what happened there. The Foe can only begin where `Attacks.wants` allows, and a test checks that each of those places has several names. Names are saved in games, so don't change one.
- **A chapter of the book** is a block in `History.CHAPTERS`, with a woodcut from `art/backgrounds/opening.py`. A test checks that every page fits.
- **A question for the player** is a block in `Questions`, asked with `Realm.ask`.
- **Something that happens** in a hundred or a county is told with one call to `Realm.record`, which passes it to the annals, the treaty's chronicle and the week's news. Say how it reads in `Annals.OF_A_PLACE`, or in `Annals._words` if there is more to it than where it was.
- **A side** is a row in `Faction.SIDES`. What each county is like when the war begins, and who rules it, is in `Atlas.COUNTIES`.
- **A change to the realm** from outside goes through one of its methods. Nothing else sets its variables.
- **A variable of the campaign** is saved if it is in `SavedGame.FIELDS`. Variables of wizards, counties and hundreds are saved without that. Read the top of `saved_game.gd` before renaming any, or any id in the tables.
- **A change to a map** that moves, adds or removes pieces needs a higher number in that map's `layout()`. Damage is saved by where each piece is, as `PieceNames` writes it, so whatever is still in its place stays broken. The marks on the ground there are forgotten, and so is damage from before pieces had names.
- **A change to saved games** that older ones need help with raises `SavedGame.WRITTEN` and adds a step to its list of upgrades. Steps are never changed afterwards.

A variable or parameter that isn't used, and one that hides another of the same name, count as errors. They stop the script from loading, in the editor as in the tests.

What starts with an underscore belongs to its own script. If another needs it, give it a name without one, and a comment. `tests/code/layers.gd` checks that, and counts how often the tests themselves break it.

### Sizes

A script has up to 600 lines, a function up to 50 and a line up to 200 characters. What is larger today is listed in `tests/code/sizes.gd` with a limit of its own. Lower it when something is moved out, and never raise it.

## Tests

```
godot --headless --path game --import
godot --headless --path game --script res://tests/run.gd
```

They also run on GitHub for every pull request. Add `--` and the name of a folder, a file or a test to run only some of them, such as `-- code`, `-- campaign`, `-- spells` or `-- fog_blocks_sight`. Add `-- --part=1/4` to run a quarter of them, so that four can run at once, and `-- --list` for their names.

- **To add one,** write a method whose name starts with `test_` in one of the files in `tests/battle`, `tests/campaign` or `tests/code`. `tests/battle_test.gd` has helpers for setting up a fight. A test that hits a script error fails, and so does one that checks nothing or leaves a node outside the scene tree, which Godot would complain about when the game closes.
- **`tests/saves`** has games saved by older versions, which must always load. Add one when the way games are saved changes, and never replace those that are there.
- **`tests/records`** has what those games should hold, and how each map is built. For each map there is the order that it is built in, and then what its pieces are called. If the names change, people lose some damage in their games. After a change that is meant, run the test with `-- --record`. `campaigns.json` follows three whole campaigns, so rearranging the code of the campaign must leave it alone.
- **On GitHub** the art is prepared once and kept until it changes. A quick job then runs the tests of the code and the tables, and the tools, while the rest run in four parts. When everything has passed on `main`, the `stable` branch moves there, which is what `play.cmd` gives to players.
- **The beta** is built by a workflow of its own, which only runs when somebody starts it by hand. See [decision 015](decisions/015-betas-are-built-by-hand-on-github.md).

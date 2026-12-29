# Backgrounds of the portraits

`scenes.py` paints the country behind each wizard on their character sheet, and saves it to `game/interface/backgrounds`. There is one for everybody in `Wizard.PEOPLE`, taken from their story, in the manner of Pieter Bruegel the Elder: a wide country seen from a hilltop, bare trees at the side, and people going about their business.

| File | What it holds |
|---|---|
| `cutouts.py` | Renders the game's own people and animals in Blender, and builds the ships, barrels, bells and stones that the game has no model for. They go to `cutouts/`, which isn't kept |
| `easel.py` | The tools: the lie of the land, water, trees, houses, fire, and the finish with its brushwork, varnish and cracks |
| `strongholds.py` | Builds the college, the Foe's palace and the town in Blender for the opening screen, where they stand in the scene, so that they share its eye, sun and ground |
| `scenes.py` | One function for each wizard |
| `opening.py` | The picture behind the opening screen, and the woodcuts in the book that a new war begins with |

```
pip install bpy numpy scipy skia-python pillow
python art/backgrounds/cutouts.py              # first
python art/backgrounds/scenes.py               # everyone, at about 40 seconds each
python art/backgrounds/scenes.py isolde ruy    # only these
python art/backgrounds/opening.py              # the opening screen and all the woodcuts
python art/backgrounds/opening.py lamp         # only this one
```

skia-python needs `libegl1` and `libgl1` on Linux.

- The wizard stands in the middle third, from a sixth of the way down, so whatever matters goes to either side.
- Pictures are looked at side by side in the college's register. Two with the same skyline seem to be connected, so give each its own unless that is meant.
- On the opening screen the left third is covered by the menu. A woodcut is painted in the same way, in greys, and then cut into lines, so it needs strong lights and darks and a few large shapes.

# Human models

`build_human.py` builds the game's people in Blender and exports them to `game/models/human`. All of them share one 23-bone skeleton and the same animations: idle, walk, run, cast, strike, shoot, fire, hit and fall.

| File | What it holds |
|---|---|
| `body.py` | Measurements, rounded shapes, and the parts of a body with adjustable build. `unbuild` gives a whole figure, clothes and all, a man's or a woman's outline, by as much as its `Look` says in `man` or `woman` |
| `squad.py` | The six squad members: clothes, hair, colours and materials, at 20k triangles |
| `newcomers.py` | The second druid, sea witch, augur and warlock, the third sea witch and augur, and the younger druid, warlock and magus |
| `witchfinders.py` | The witchfinder, his gunners and his zealots |
| `darkfolk.py` | The Foe's wizards: acolyte, sworn blade, adept, and the five named ones |
| `otherfolk.py` | Creatures shaped like people: the draugr, the Cailleach, the washer at the ford and the huldra (see [art/beasts](../beasts/README.md)), and the smooth figure of every raised spirit, which `game/shaders/spirit.gdshader` turns to smoke |
| `villagers.py` | One man, one woman and one child, and the hats, hoods, caps and beard that turn them into a crowd |
| `build_villagers.py` | Builds those at 8k triangles with 1024-pixel textures, and adds a cowering animation |
| `build_wisp.py` | Builds the will-o'-the-wisp, a small child of pale gold flame in a hooded smock, at 8k triangles and without textures. It has two movements of its own, hovering and beckoning. Its points carry the numbers that `game/shaders/wisp.gdshader` turns into flame |
| `paint.py` | The squad's textures: velvet, silk, lace, gold, skin and so on, painted from the original shapes |
| `build_human.py` | The plain wizard and the bandit (1k, 3k, 8k, 20k and 50k triangles), the skeleton, the animations and the export |

```
pip install bpy scikit-image scipy pillow
python art/human/build_human.py                  # everyone
python art/human/build_human.py lady falconer     # only these
python art/human/build_wisp.py                   # the will-o'-the-wisp
```

`bpy` is Blender as a Python package. Version 5.3.1 needs Python 3.13. Each squad member takes a few minutes, mostly for painting. Set `PAINT_SIZE=512` for a quick, rough look.

Everything is described by rounded shapes blended together, so proportions and clothing are changed by editing numbers. That suits trying out designs. It is not a substitute for hand-modelled characters: the triangles don't follow the muscles, and faces have no expressions.

Weapons, bandit gear and squad heights are set in `game/scripts/figures/figure.gd`. Bandits share one model, and their dye, weapon and gear are mixed there. The plain wizard is now used only for the polygon-count test.

Villagers cost very little to vary. Whatever could be dyed is painted plain grey, and a third texture says which parts are cloth, a second cloth, hair and skin. The game gives each person colours for those, as well as a height, a build and something for their head, in `game/scripts/figures/commoner.gd`. All the men share one material, and so do all the women and all the children.

# Human model

`build_human.py` builds the game's people in Blender and exports them to `game/models/human`. There are two outfits, wizard and bandit, each at 1k, 3k, 8k, 20k and 50k triangles. All of them share one 23-bone skeleton and the same animations: idle, walk, run, cast, strike, shoot, hit and fall.

```
pip install bpy scikit-image scipy
python art/human/build_human.py
```

`bpy` is Blender as a Python package. Version 5.3.1 needs Python 3.13.

The body is described by rounded shapes blended together, so proportions and clothing are changed by editing numbers in `shapes`. That suits testing. It is not a substitute for a hand-modelled character: the triangles don't follow the muscles, there are no textures, and faces have no expressions.

In the game, cloth takes the colour of the wizard's class. `Figure.detail` in `game/scripts/figure.gd` chooses the triangle count.

# Pictures of items

`build_items.py` sculpts, paints and lights every item in Blender, and saves its picture to `game/interface/items`. Each is 256 pixels square with a clear background, a soft shadow and a thin line of ink round it.

| File | What it holds |
|---|---|
| `studio.py` | The tools: shapes, paints, the light and the camera |
| `build_items.py` | One function for each item, named after it in `game/scripts/rules/items.gd` |
| `build_icon.py` | The game's icon, for the program, its window and the taskbar. It writes `game/interface/icon.png` and `icon.ico` |

```
pip install bpy scikit-image matplotlib pillow
python art/items/build_items.py                      # all of them, in about four minutes
python art/items/build_items.py tyrfing buff_coat    # only these
```

`bpy` is Blender as a Python package. Version 5.3.1 needs Python 3.13.

To add an item, write a function with its name and add it to `ITEMS`. The game finds the picture by that name, and a test checks that no item is without one. After Godot first imports a new picture, turn on Mipmaps in its import settings, or it will look jagged when small.

Pictures are shown about 55 pixels across, so shapes are thicker than life. Things of the same kind differ in shape and not only in colour: the three draughts have three different bottles.

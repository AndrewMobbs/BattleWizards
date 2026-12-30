# Scenery materials

`paint_scenery.py` paints 27 materials that repeat without a visible join: lime plaster, oak, rubble stone, floorboards, clay tiles, grass, earth, rock, bark, oak leaves, flagstones, dry grass, cobbles, brick, dressed limestone, canvas, turf, thatch, snow, sand, shingle, pine needles, heather, netting, weathered oak, old thatch and dry sand. It needs numpy, scipy and Pillow, and takes about 15 seconds:

```
python art/scenery/paint_scenery.py
```

It writes two sheets to `game/models/scenery`. `scenery_colour.webp` holds colour, and `scenery_surface.webp` holds height, roughness and shade in the hollows. Godot cuts each sheet into the layers of a texture array, so all scenery can share a few materials.

To add a material, write a function, add it to the end of `LAYERS`, enlarge the sheet with `DOWN`, set the same number of vertical slices in both `.import` files, and add its name to the list in `game/scripts/maps/masonry.gd`.

The shapes are not modelled here. `game/scripts/maps/battle_map.gd`, `town_house.gd` (plastered, boarded and brick houses after Pieter Bruegel), `croft.gd` (houses of the north and west) and `tackle.gd` (boats, racks, nets, pines and stones) describe each wall, roof and tree as beams, boxes and leaves, and `masonry.gd` turns them into meshes. What stops people and arrows is a simpler set of boxes, close to the visible shape. Leaves stop nothing.

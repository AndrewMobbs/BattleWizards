# Battle Wizards: design document

Status: early design. No code or art exists yet.
Last updated: 2026-12-23

Each point is marked by how settled it is:

- **Decided**: agreed, and only changed deliberately.
- **Proposed**: a recommendation that has not been agreed yet.
- **Open**: still needs a decision (see [Open questions](#open-questions)).

## Concept

**Decided**

- A turn-based tactical squad game inspired by the original X-Com and Rebelstar 2, with wizards and magic in place of science fiction.
- The player controls a squad of wizards who move and fight across a map.
- Maps cover a wide variety of terrain, both urban and natural. Units can enter buildings and move between floors.

## Platform and technology

**Decided**

- Engine: Godot.
- Models are created in Blender.
- The game must run on relatively low-end hardware. The reference machine has a GTX 1650 Ti.

**Proposed**

- Start with Godot's Forward+ renderer, which handles many small lights well. Leave costly features such as SDFGI and volumetric fog off.

## Visual approach

**Decided: true 3D models, rendered in real time.**

| Option | Why it was or wasn't chosen |
|---|---|
| **True 3D (chosen)** | Free camera, animations shared between characters, and direct support for spell lighting and shadows |
| Pre-rendered sprites | Image count multiplies with every camera angle, animation and outfit, and rotation is limited to fixed steps |
| Sprite stacks | Every animation frame needs its own stack of slices, layers overlap heavily when drawn, and they look poor when tilted |

Voxel-style art is still possible, because voxel-style models can be rendered as ordinary 3D meshes.

**Proposed**

- A stylised look that is quick to produce: either low-poly or voxel-style.
- One humanoid skeleton and animation set shared by all humanoid characters, with swappable hats, robes and staffs.
- Robes animated with a few extra bones instead of cloth simulation.

## Camera

**Decided**

- The view can be rotated, zoomed (to at least some extent) and seen from above.

**Open**

- Whether the player can tilt the camera freely or the tilt is limited or fixed. 3D supports all of these.

## Map

**Decided**

- No grid for units. They stand and move anywhere there is room (see [Movement](#movement)). This replaces the original idea of a hex grid, which didn't fit straight walls and rectangular rooms.
- Buildings can be any shape and sit at any angle.
- Finer height steps and smoother transitions between levels than the original X-Com.

**Proposed**

- Height steps of about 0.25 m, with walkable surfaces allowed above one another. Stairs, slopes, ledges and upper floors then all use one system.
- Terrain and buildings assembled from a modular kit of pieces. The pieces snap to a square grid in the map editor, which players never see.
- A hidden fine grid tracks spreading effects such as fire, smoke and gas.
- Building pieces tagged by floor, so the roof and upper storeys can be hidden depending on the camera or selected wizard.

## Movement

**Decided**

- Movement is freeform, and distances and ranges are measured directly instead of counted in cells.
- When a squad member moves, the player watches an animation of the movement.
- Few things move at once, because the game is turn-based.

**Proposed**

- Movement costs distance in metres, from a per-turn budget shared with other actions. This keeps the X-Com trade-off between moving and acting.
- Each unit occupies a small circle, so units can't overlap and can block doorways.
- Before the player commits, the game previews the reachable area, path, cover, line of sight and the targets a spell will hit.
- Destinations snap to good cover spots, and range edges are forgiving, so players don't have to hunt for the perfect position.
- Enemy AI generates and scores a limited set of candidate positions.

## Cover and line of sight

**Proposed**

- Cover depends on how much of the target's body the attacker can see, found by tracing several lines between them.

## Magic and visual effects

**Decided**

- Spells have visual effects.

**Proposed**

- Spell areas use true shapes, such as circles, cones and lines.
- Spells light their surroundings and cast shadows, and leave marks such as scorching as decals.

The spells themselves, and the rules for casting them, have not been designed yet.

## Performance

Many models will be on screen at once: squad, enemies and terrain. The expected limits, none of them measured yet, are:

- **Draw calls**: use shared materials, a texture atlas and instanced terrain, split into chunks by area and floor.
- **Shadow-casting lights**: allow only a few at once.
- **Transparent particles**: large overlapping spell effects are the likeliest cause of frame drops.

## First prototype

**Proposed**: a grey-box test, built before making much art and run on the reference machine. It would contain:

- one two-storey building on sloped terrain
- about 30 animated placeholder units
- a free camera
- freeform movement, with previews of reach and cover
- one large fireball effect
- one wall that can be destroyed, to time how long walkable areas take to rebuild

It should show whether performance is acceptable, whether multi-floor buildings are readable, and whether moving and taking cover feel clear without a grid.

## Open questions

1. **How destructible is the world?** Mostly static, X-Com style (walls and floors break piece by piece), or fully carvable. Proposed: X-Com style, with intact, damaged and destroyed versions of each piece.
2. **Which art style?** Low-poly or voxel-style meshes.
3. **How much camera tilt?** Free, limited or fixed.
4. **How do turns, actions and combat work?** Only movement and cover have been discussed so far.
5. **How does magic work?** Not discussed yet.

# The bombard is brought to a map, not built with it

2026-12-29, in use

**Why it came up.** Witchfinders bring a bombard to a stronghold that the squad defends. It has to stand in plain view of a door and out of reach of most spells. No place on the 64 m map of a castle was further than 17 m from the walls, and a fireball is at its best up to 20 m.

**Decision.** `Gunnery` puts the gun on the map after the map is built and everyone is in their place. It looks for the spot furthest from every wall that has a door in view, so no map needs to say where one goes. A castle is built with five chunks to a side in place of four when it is defended, which leaves about 24 m between the gun and the nearest place on the walls. The college and the palace had enough room.

**What follows from it.** The gun has no name in saved games, isn't in `tests/records`, and is gone by the next visit. A castle's buildings and scenery stand where they did and have the same names at both sizes, so damage is remembered when it changes hands. Anything added to `CastleMap` that is placed by the size of the map would break that. Those who attack a castle still wait within the old bounds, because otherwise they take too long to arrive.

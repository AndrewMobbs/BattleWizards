# Pieces of a map go by their place

2026-12-28, in use

**Why it came up.** Saved games knew each broken piece by its number, in the order that the map was built. So one more tree in the middle of that order made all the ruins in that kind of place unusable, and they had to be forgotten.

**Decision.** A piece is called by where it is: a part of a building by its place in that building, and anything else by its place on the map. `maps/piece_names.gd` does it for all of them at the end of building, so whoever writes a map needn't think of names.

**What follows from it.** Only what has gone or moved loses its damage. A building that is the only one of its kind in a place can even be moved. Changing what a building is `called` loses the damage to it, which `tests/records/maps.json` notices. Numbers in older games are turned into names on the next visit, and are forgotten if the map's `layout()` has gone up before that. Versions from before this can't read the new games, and say so.

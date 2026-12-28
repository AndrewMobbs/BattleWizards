# Places are built by code from a seed

2026-12-28, in use

**Why it came up.** A battle can be fought again in the same place, with the damage of the last one, and there are 72 hundreds of several kinds.

**Decision.** Each map is built by its own script from a seed. A saved game keeps only which pieces are broken, by their number in the order they were built.

**What follows from it.** Saved games are small. Building anything in another order used to move the ruins in old games, so each kind of map has a `layout()` number. Since then pieces go by their place: see 007.

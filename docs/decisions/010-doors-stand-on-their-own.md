# Doors are scenery, and shut after everyone is in place

2026-12-29, in use

**Why it came up.** Castles, the palace and the college got doors that can be opened, shut, burned and broken. A door is part of a gatehouse, but fires, the cutaway view and the walkable area all work by whole buildings, and enemies are posted wherever the squad could walk to.

**Decision.** `maps/door.gd` is a `Piece` with no building, hung by the building it belongs to. So it burns by itself, without counting as a fire in the gatehouse or bringing that down. It is built open. `Siege.shut_up` shuts it once `Spawner` has put everyone in their place, because `Muster` would otherwise find nowhere behind it for the garrison to stand.

**What follows from it.** Whatever looks for places before the battle begins may walk through doors, and whatever does so afterwards may not. Tests of what is behind a door call `open_doors` first. Opening, shutting and breaking a door all go through `Harm.ground_changed`. A door is `kept_up`, so it is whole again by the next visit.

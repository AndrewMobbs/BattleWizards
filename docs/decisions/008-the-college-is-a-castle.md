# The college is the castle of its county

2026-12-28, in use

**Why it came up.** The college hid in one hundred of Caer Luan and its castle stood in another. So the game could be lost by losing a castle that had nothing to do with the college, and the college itself was fought over on the map of a lair.

**Decision.** The college is the castle of Caer Luan, `Atlas.COLLEGE`, with a map of its own: `maps/college_map.gd`, chosen by the hundred's `style`, as the Foe's palace is. `Realm.home` says where the college is, and is saved.

**What follows from it.** Games from before this move their college when they are loaded, if they still hold the castle. If they don't, it stays in Nant Gwyllt until that game ends, so nothing may assume that `home` is a castle or that it is `Atlas.COLLEGE`. The damage to the old castle is forgotten.

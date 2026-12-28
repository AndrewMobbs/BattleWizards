# Tables are dictionaries in scripts, with a shape beside them

2026-12-28, in use

**Why it came up.** Abilities, enemies, items and talents are read in many places, and most are added by copying a line.

**Decision.** They stay as constant dictionaries, not Godot resources, so that a whole table can be read and compared on one page. Each has a shape that says which entries a line may have and of what type, and a test checks every line.

**What follows from it.** Nothing is checked while typing, only by the tests. A new entry has to be added to the shape first.

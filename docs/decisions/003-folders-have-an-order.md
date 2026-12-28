# Folders have an order, and a test keeps it

2026-12-28, in use

**Why it came up.** By late 2026 half of all scripts depended on each other in one circle, so none of them could be understood or tested alone.

**Decision.** `rules`, then the visible world, `campaign`, `battle`, `interface` and `tools`. Each uses only those before it. `tests/code/layers.gd` has the few exceptions, which can only be taken away.

**What follows from it.** A lower folder sometimes has to be handed something instead of fetching it. Scripts inside `battle` still depend on each other, which is accepted.

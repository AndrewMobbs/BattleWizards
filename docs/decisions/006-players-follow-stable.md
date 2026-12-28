# Players follow the stable branch

2026-12-28, in use

**Why it came up.** `play.cmd` used to fetch `main`, so a mistake there reached players at once.

**Decision.** A job on GitHub moves `stable` to `main` once every check has passed, and `play.cmd` follows it.

**What follows from it.** An update arrives some minutes later. Nobody commits to `stable` by hand.

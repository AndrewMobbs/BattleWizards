# Old saved games always load

2026-12-28, in use

**Why it came up.** People play one campaign over many updates.

**Decision.** Every version that changed how games are saved has an example in `tests/saves`. A file is brought up to date step by step and checked before anything is built from it. How many are kept, and where, is in [009](009-each-war-has-its-own-saves.md).

**What follows from it.** Upgrade steps stay for good and are never edited. Ids in the tables can't be renamed without a step.

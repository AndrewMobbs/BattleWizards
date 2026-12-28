# Battle Wizards

A turn-based tactical game in Godot 4.8 (GDScript). The game is in `game/`, the sources of its art in `art/`, and the documents in `docs/`.

- Read `docs/architecture.md` before changing code: the folders and which may use which, where to add things, tests, sizes. `docs/decisions` says why, and `docs/design.md` what the game should be, with what is decided and what is open.
- Import, then test: `godot --headless --path game --import`, then `godot --headless --path game --script res://tests/run.gd -- <folder, file or test>`. Without a name it runs everything.
- Run `-- code tables` after any change. It takes seconds.
- Unused and shadowed variables are errors.
- Use tabs, types, and `##` comments in plain English that say why. Names are words, as in the code around them.
- Commit the `.uid` file of each new script and shader.
- The lists of exceptions in `tests/code` may only shrink. Don't skip a test, or change a record in `tests/records`, unless the change to the game is meant.
- Saved games in `tests/saves` must always load. A change to what is saved, or to the order a map is built in, needs what `docs/architecture.md` says about both.
- Balance: compare with `scripts/tools/trials.gd` before and after, at least 20 battles each.
- When a decision about the structure is made, add a page to `docs/decisions`. When behaviour changes, update `game/README.md`.

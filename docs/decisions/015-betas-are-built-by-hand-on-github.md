# Betas are built on GitHub, when asked

2026-12-31, in use

**Why it came up.** `play.cmd` needs Git and Godot, and Andrew wanted something that people can download and run without either. Windows comes first, and Linux later.

**Decision.** The Beta workflow on GitHub exports the game from the `stable` branch, starts the result on a Windows machine, and publishes it as a numbered pre-release. Somebody has to start it, because each beta is something that people download and report on, so it shouldn't change with every merge. Andrew says when. Pull requests don't build one either, so try a change to the preset with `godot --headless --path game --export-release Windows`, which needs Godot's export templates. `game/export_presets.cfg` says what goes in: everything but the tests and the tools, in one `.exe`.

**What follows from it.** Nothing in the game may use `scripts/tools` or `tests`, or it breaks only in the beta. A file that Godot doesn't import, such as `version.txt`, has to be named in the preset's `include_filter`. Exported games can't be told to start at another scene, so the tools don't work with them. Saved games are in the same place as those of `play.cmd`, so both can go on with the same war. The beta isn't signed, so Windows warns about it the first time. For Linux, add a preset, its template and a job that starts it.

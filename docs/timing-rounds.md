# Timing the game on the reference machine

How to time a version with the bots in `game/scripts/tools/bots.gd`. Import once after each checkout (`godot --headless --path game --import`), leave the machine alone while it runs, and give each run its own `--out` folder.

| Run | Command, after `godot --path game res://scenes/bots.tscn -- --out=DIR` |
|---|---|
| A. Full size | `--size=3840x2160 --pictures` |
| B. Usual size | `--size=1920x1080` |
| C. Where the time goes | `--size=3840x2160 --scenes=field,town,castle,palace,mountain,spells` with the listener, see below |
| D. One part at a time | `--size=3840x2160 --scenes=field,castle --look=X`, once for each X: `no_shadows`, `two_splits`, `no_msaa`, `no_glow`, `no_reflections`, `no_foliage`, `no_figures`, `no_overlays`, `no_hud`, `plain_ground`, `plain_walls`, `scale_77`, `scale_67` |
| E. As in play | `--size=3840x2160 --look=adapting,paced`, which draws the 3D scene smaller when the graphics card is late, and no faster than the screen |
| F. Smaller and sharpened | `--size=3840x2160 --scenes=field,castle --look=X --pictures`, for `sharpened_77` and `sharpened_67` |
| G. Whole battles | `--size=3840x2160 --look=adapting,paced --turns=4`, with `res://scenes/playing.tscn` in place of `bots.tscn` |

For C, first start `godot --headless --path game --script res://scripts/tools/listener.gd -- --out=DIR`, and give the bots `--remote-debug tcp://127.0.0.1:6010` before the name of the scene. It writes `functions.md`, with the slowest functions and the steps of drawing.

Report `bots.md` of A and B first, then the "Step of drawing" tables of C, then the "from afar" and "low and close" rows of each D. Note the graphics card's temperature and clock at the start and end, the size that the window really had, and anything that spoiled a run.

G has `Captain` play a farm, a town, a castle, a river, a palace, a college and a varg moor against the real enemy, and then burns a house and a street, raises storms and disturbs a herd. `--scenes=farm,house_fire` plays only those. Its "Slow frame in" table says what was going on in each stutter. Leave `--pictures` out when timing, because saving a picture spoils the start of the next scene.

With the listener, the game waits for ever at a script error, so stop the run if `SCRIPT ERROR` appears in its output.

To compare a change with an earlier round, do A, B, E, F and G.

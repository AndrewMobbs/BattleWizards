# Performance lessons

What the optimization passes of 26 to 29 December 2026 found, as a reminder for future work. The results are in the Performance section of the [design document](design.md), and the way to measure is in [Timing the game on the reference machine](timing-rounds.md).

The reference machine is a laptop with a GTX 1650 Ti and a 3840-wide screen. A frame has 16.7 ms. The target is 60 frames a second. Slower is acceptable now and then, but never below 30, so no frame should take over 33 ms. A pause is fine where it doesn't interrupt the flow of the game, such as before the enemy moves. It never is while somebody moves.

## Ask of every new feature

1. Does it run in every frame, or redraw when nothing has changed?
2. Does it grow with the map, the number of people or the reach of a spell?
3. Does it cover the whole screen, or cost something for every dot on it?
4. Does its first use load, build or compile anything?
5. Does it do its work while the player waits, on the thread that draws?
6. What happens when there are fourteen of them at once? One fire was quick. A street of them wasn't.

## The kinds of problem

### 1. Drawing again what hasn't changed

This was the largest single waste. The county map made 14,000 draw calls in every frame, and ran at 21 to 45 frames a second at any window size. Choosing a hundred also rebuilt every button and wash.

- Print anything intricate on a `SubViewport` once (`UPDATE_ONCE`), and print it again only when its contents change. Put what never changes on a picture of its own. `CountyMap` does both: a frame now takes 190 draw calls, and a new print 872.
- A screen that stands still should draw nothing. An untouched county map still showed a new, identical picture at every refresh, which took 40% of a graphics card. `RealmView` sets `OS.low_processor_usage_mode`, so only frames with a change in them are drawn. One shader with `TIME` in it, or one animation playing behind a closed page, is enough to undo that. Drive the first by a uniform, as `GiltRim` does, and stop the second.
- Compare the new state with the last one before calling `queue_redraw()` or rebuilding a list. `Hud` keeps the buttons that still look right, and `Plate` keeps its shapes.
- Lines and letters drawn from a script cost a draw call or more each. Check the draw calls of any new screen.

### 2. Work for every dot of a large screen

At 3840 x 2160 there are four times as many dots as at 1920 x 1080. The glow took 5 ms and the ground up to 3.5. People, plants, shadows and the interface took next to nothing, so cutting content doesn't help.

- Time at the size that is played, not only at 1920 x 1080.
- `Fineness` draws the 3D scene smaller when the card falls behind. Never do that to the interface.
- In a shader, look up only the materials whose share is above 0. Work out the texture positions before the `if`. `textureGrad` lost the sharpness close to the camera here, which only a comparison of pictures showed.
- Smoke and fog cost by how many puffs lie over each other. Fewer and denser ones look the same.
- Every lamp makes each wall near it dearer to draw. All the fires together have six.
- Any new effect over the whole screen, such as mist, blur or a second glow, has to earn its milliseconds.

### 3. Work that grows with the map

Finding routes held up the picture whenever a wizard was chosen, and in enemy turns.

- Work out what stays the same once, and keep it. `NavField.Ways` holds the steps between places, and searches take a quarter of the time.
- Divide the map into squares for questions such as "which building is here?". Asking each building in turn is cheap once and dear a hundred thousand times. See `BattleMap._buildings_near`.
- Put long work on another thread with `WorkerThreadPool`, or spread it over frames with `Pacer`. Physics queries have to stay on the main thread, so those are spread. Swap the result in all at once when it's finished, so that nobody reads half of it.
- When something is asked about many things, work out what they share before the loop. The round of 28 December found one list of who is in the way made 40 times over, and the ground round every fire measured again for each new fire. A street that caught fire stopped the picture for 4.4 seconds.
- After an `await`, anything freed in an earlier frame is gone. Finish with the pieces of a fallen house before the first pause.
- Waiting for another thread on the main one is still waiting. Look whether it's done in each frame, as `NavField.ways_found` does.
- `x in some_array` reads the whole array. Use a dictionary for anything that is asked often.

### 4. First use

The first Stoop waited about 0.7 seconds in a test here, while the driver prepared its feathers.

- Everything a new spell or effect draws belongs in `Effects.rehearse()` or `Bolts.rehearse()`, including what appears only when it lands. Those run behind the loading screen, and the materials have to be kept afterwards.
- A new material on people counts too, since the driver prepares it afresh for each shape of model. The first Doppelgänger in a battle stopped the picture that way. `FirstUse` shows one while the battle loads. To check a new effect, see whether `RenderingServer.get_rendering_info` counts more pipeline compilations after it than before. That holds on a computer without a graphics card too, where the times themselves mean little.

### 5. How frames reach the screen

Ordinary vsync held the game at 30 frames a second on the reference machine, in a window and in full screen, even when frames were ready in time. Timings with vsync off hid it. "Mailbox" vsync with a limit at the screen's rate (`Pace`) doesn't do that.

- Time the game as it is played as well as uncapped (run E).

### 6. Pictures and shapes

- Pictures for 3D models need compression and mipmaps. Fifty new ones had neither. Copy the settings in an existing `.webp.import`: `compress/mode=2`, `compress/high_quality=true`, `mipmaps/generate=true`, `detect_3d/compress_to=0`.
- Shapes built in code should share corners (`SurfaceTool.index()`) and have a plain `shadow_mesh`.
- Animations nobody can see should stop. See `AnimatedModel._freeze_if_hidden`.

### 7. Heat and battery

The card slows down from about 74 °C. A frame that only just fits when cool won't fit after half an hour, so leave about a fifth of the time free. On battery the game ran at about 30 frames a second.

## Traps in measuring

- **Quiet scenes prove little.** Everything new since the last round ran at about 60 while nothing happened. The freezes came when a fire spread, a house fell or somebody fled, so have the bots play whole battles (run G).
- **One try isn't a measurement.** The county map opened in 830, 1,625 and 719 ms in three runs. Loading varies as much, so repeat it before calling anything slower.
- **The profiler counts work on other threads too.** Hundreds of ms in `NavField.flood` or `_add_ways` may never have held up a frame. Check against the "Slow frame in" table of a run without it.
- **A run can stop without a word.** At a script error the profiled game waits for ever, which once cost three hours of a night. Give every long run a time limit, and stop it at `SCRIPT ERROR`.
- **Averages hide pauses.** Look at the worst frame and the slowest 1%, and at how long the game takes to answer.
- **The bot can be the problem.** One gave wizards 50 movement points, which made searches far larger than in play. Another spent a tenth of a second choosing where to walk, and it looked like a fault in the game.
- **Check that a setting did something.** Turning off shadows and glow first changed the character sheet's light, not the battlefield's. If no number moves at all, suspect the switch.
- **Check that each scene played.** Six spells failed to cast in the first round, and their rows showed only people standing still.
- **A tiny test project can mislead.** One suggested that full screen would cure the 30 frames a second. The real game showed that it didn't.
- **A computer without a graphics card** shows slow scripts and first uses, but neither the cost of each dot nor trouble with vsync. Both kinds of machine are needed.
- **The profiler slows scripts down**, by about half or more. Compare profiled with profiled only.
- **Differences under about 0.5 ms are noise**, and a card that starts hot can look several milliseconds slower.
- **Compare frozen pictures before and after** each change to a shader, a picture or a mesh, close to the camera as well as far away.

## Still worth doing

- **The glow** now uses plain upscaling, which saved about 1.5 ms on the varg moor and looks the same. It's still among the largest costs at full size.
- **A great fire** still runs at 42 to 46 frames a second when the whole inn burns. Drawing the scene coarser than 67% was considered and turned down, so it has to come from cheaper smoke, flames or walls.
- **The field, low and close**: the slowest 1% of frames took 49 ms at full size. The cause isn't known.
- **Watch for shimmer** on grass and battlements while the camera turns at 67%. Only still pictures have been compared.

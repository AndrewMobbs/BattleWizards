# Demo report

- renderer: forward_plus on vulkan
- graphics: 
- driver: 
- processor: Intel(R) Core(TM) i7-10750H CPU @ 2.60GHz
- system: Windows 10.0.26300
- godot: 4.8-stable (official)
- resolution: 64 x 64
- video memory mb: 0.0
- figure detail: 20k
- quick: true

| Scene | Average fps | Slowest 1% (ms) | Worst (ms) | Frames over 16.7 ms | GPU (ms) | CPU drawing (ms) | Draw calls | Triangles |
|---|---|---|---|---|---|---|---|---|
| Whole map, 16 figures | 147 | 12.7 | 13.2 | 0 of 73 | 0.0 | 0.0 | 0 | 0 |
| Whole map, 30 animated figures, camera turning | 147 | 9.9 | 14.0 | 0 of 74 | 0.0 | 0.0 | 0 | 0 |
| Low, close camera among 30 figures | 145 | 15.2 | 18.1 | 1 of 71 | 0.0 | 0.0 | 0 | 0 |
| A wizard walking | 145 | 10.8 | 24.5 | 1 of 401 | 0.0 | 0.0 | 0 | 0 |
| One fireball breaking the house open | 139 | 18.7 | 43.3 | 4 of 291 | 0.0 | 0.0 | 0 | 0 |
| Four explosions at once, close up | 145 | 15.1 | 18.0 | 1 of 72 | 0.0 | 0.0 | 0 | 0 |
| Breaking stone | 142 | 17.6 | 25.3 | 4 of 190 | 0.0 | 0.0 | 0 | 0 |
| The bandits' whole turn | 144 | 14.0 | 38.4 | 14 of 4608 | 0.0 | 0.0 | 0 | 0 |

- Low, close camera among 30 figures: worst frame ended at 0.36 s
- A wizard walking: worst frame ended at 0.02 s
- One fireball breaking the house open: worst frame ended at 1.63 s
- Four explosions at once, close up: worst frame ended at 0.32 s
- Breaking stone: worst frame ended at 0.76 s
- The bandits' whole turn: worst frame ended at 0.12 s

| Calculation | ms |
|---|---|
| Work out walkable ground for the whole map | 272.2 |
| Find everywhere one wizard can walk | 55.3 |
| Rebuild walkable ground after the fireball | 65.9 |
| Slowest single bandit decision, spread over frames | 616.2 |

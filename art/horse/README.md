# Horses

`horse.py` describes the horse as blended rounded shapes, with its coats and tack. `build_horse.py` turns it into rigged, painted models of 15,000 triangles, using the tools in [art/human](../human/README.md):

```
python art/horse/build_horse.py [riding | draught | mare ...]
```

| Name | Horse |
|---|---|
| `riding` | Bay hackney, 1.5 m at the withers, with a high-backed saddle, saddlecloth and bridle |
| `draught` | Heavier dappled grey with feathered feet, in a padded collar and cart harness |
| `mare` | Chestnut with a white blaze and socks, in a rope halter |

All three share one skeleton of 23 bones and five animations: idle, graze, walk, trot and rear. Each has 1024-pixel textures.

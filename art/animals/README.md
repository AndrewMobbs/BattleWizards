# Farm animals and wild animals

The ordinary beasts of the land, tame and wild. `build_animal.py` builds them into `game/models/animals` with the same tools as [the creatures of the old stories](../beasts/README.md).

```
python art/animals/build_animal.py                 # all thirteen
python art/animals/build_animal.py cow stag        # only these
PAINT_SIZE=512 python art/animals/build_animal.py fox hen cock eagle
```

| File | What it holds |
|---|---|
| `shared.py` | Legs, hooves, hides, and how grazing animals stand, eat, start and run |
| `farm.py` | The cow, the black hill cow, two breeds of sheep, and the pig |
| `fowls.py` | The hen and the cock, which have a skeleton of their own |
| `raptors.py` | The eagle, which is only ever on the wing |
| `wild.py` | The wolf, the fox, the stag, the hind and the bear |
| `build_animal.py` | Builds them |

They have 2,600 to 9,000 triangles and 1024-pixel textures, or 512 for the fox, the fowls and the eagle. All but the eagle can idle, graze (or sniff, or peck), walk, run and start at a noise. All but the eagle are modelled near the size of a large dog. Their real sizes are in `game/scripts/figures/animal.gd`, and where they live is in `game/scripts/maps/livestock.gd`.

The eagle is a golden eagle of its true size, with a skeleton of its own. It hovers, flies and strikes with its talons. So far it is seen only as [a Druid's fylgja](../../game/scripts/figures/spirit_beast.gd), in mist, so nobody has yet seen its colours in the game.

## What they are based on

| Animal | From the period | Ours |
|---|---|---|
| Lowland cow | Gervase Markham (1631) wrote that the cattle of Lincolnshire were ["pied, with more white than of other colours"](https://en.wikipedia.org/wiki/Lincoln_Red), and Dutch draught cattle were usually red or red and white | Red pied, horned and spare, about 1.2 m at the back |
| Hill cow | Small black cattle of the Highlands and the west | Shaggy and black, with wide horns, and smaller than the lowland cow |
| Lowland sheep | [Larger long-wools on rich grass, marsh and fen](https://wildfibres.co.uk/html/sheep_history.html) | White-faced and hornless |
| Heath sheep | [Small short-wools on hills, moors and poor pasture](https://wildfibres.co.uk/html/sheep_history.html) | Dark-faced and horned |
| Pig | [Small, lean, long in the leg and snout, with an arched, bristly back](https://leidenmedievalistsblog.nl/articles/whats-wrong-with-medieval-pigs-in-videogames), and not pink | Rust and black, caked with mud |
| Hen and cock | Farmyard fowls close to the wild jungle fowl | A partridge-brown hen and a black-red cock |
| Wolf and bear | [Both had gone from England long before](https://www.countryfile.com/animals/pets/wildlife/britains-extinct-beasts), but lasted in Scandinavia and the rest of Europe | At home in this land, but rare |

All livestock was small by later standards, though it [grew during the 16th century](https://eprints.whiterose.ac.uk/136802/17/Grau-Sologestoa-Albarella2019_Article_TheLongSixteenthCenturyAKeyPer.pdf).

## The smallholdings they live on

- Small farms had [thatched, weatherboarded barns on timber frames](https://archaeologydataservice.ac.uk/catalogue/adsdata/arch-501-1/dissemination/pdf/east_of_england/HFPC_east_of_england_38-52.pdf), and in Suffolk before 1650 often only a barn and a stable.
- [Most farms kept one or two pigs, often loose](https://historicengland.org.uk/images-books/publications/historic-farmsteads-preliminary-character-statement-yorkshire-humber/historic-farmsteads-yorkshire-humber-part3), fed on scraps and whey. [Sties stood near the kitchen or dairy, and hen houses close to the house](https://historicengland.org.uk/images-books/publications/historic-farmsteads-preliminary-character-statement-east-midlands/historic-farmsteads-east-midlands-part3).
- The wattle fold, the straw beehives on a bench and the round hayrick are all in [February](https://commons.wikimedia.org/wiki/File:Les_Tr%C3%A8s_Riches_Heures_du_duc_de_Berry_f%C3%A9vrier.jpg) from the Très Riches Heures (about 1412 to 1416).

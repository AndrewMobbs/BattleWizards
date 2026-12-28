# Creatures of the old stories

These are the creatures of Celtic and Norse folklore that live in the wild lands around the edge of the map. Twelve kinds can be fought: the varg, cù-sìth, cú sídhe, kelpie, ceffyl dŵr, aughisky, nuckelavee, Twrch Trwyth, lindworm, troll, redcap and draugr. The cú sídhe borrows the cù-sìth's model. Their rules are in `CREATURES` in `game/scripts/rules/rules.gd`. The others are models only.

`build_beast.py` builds the ones that aren't shaped like people, into `game/models/beasts`. The draugr, the Cailleach, the washer and the huldra wear clothes over a person's skeleton, so they are in [`art/human/otherfolk.py`](../human/otherfolk.py) and are built with the people.

```
python art/beasts/build_beast.py                        # all ten
python art/beasts/build_beast.py troll kelpie           # only these
python art/human/build_human.py draugr cailleach washer huldra
```

Set `PAINT_SIZE=512` for a quick, rough look.

| File | What it holds |
|---|---|
| `kit.py` | How a beast is described, shaggy relief, and hides: fur, bristle, wet hide, flesh, mossy stone and so on |
| `quadrupeds.py` | The cù-sìth, the varg, the boar, the three water horses and the nuckelavee, and how four legs move |
| `serpents.py` | The lindworm |
| `bipeds.py` | The troll and the redcap, which borrow a person's movements |
| `build_beast.py` | Meshing, thinning, skinning and export |

Each has between 20,000 and 30,000 triangles and 2048-pixel textures. All of them can idle, walk, run, strike, be hit and fall. Those in this folder also have a `call`: a howl, a bellow or a breath. Sizes are set in `game/scripts/figures/beast.gd` and `game/scripts/figures/figure.gd`.

## What the stories say, and what we made of it

| Creature | From the stories | Ours |
|---|---|---|
| [Nuckelavee](https://sacred-texts.com/neu/celt/sfft/sfft61.htm) (Orkney) | Horse and rider in one, without a skin. Black blood runs in yellow veins. One red eye, a mouth like a pig's, arms that reach the ground, fins on its legs. Its breath blights crops, and it can't cross fresh water | All of that |
| [Kelpie](https://en.wikipedia.org/wiki/Kelpie) (Scotland) | A fine horse beside the water that drowns whoever mounts it. Water weed in its mane, and hooves that point backwards | A gaunt black horse with a mane of weed, a halter of lily root and reversed hooves |
| [Ceffyl dŵr](https://en.wikipedia.org/wiki/Ceffyl_D%C5%B5r) (Wales) | A water horse of mountain pools and waterfalls, grey or black with a white mane, that throws its rider from a height | The kelpie's shape in dark grey, with a white mane and no halter or shells |
| [Aughisky](https://en.wikipedia.org/wiki/Each-uisge) (Ireland) | A water horse that gallops up out of the sea, and turns on its rider if it sees the water again | The kelpie's shape in bay, with a mane of brown wrack and shells on its hide |
| [Cù-sìth](https://en.wikipedia.org/wiki/C%C3%B9-s%C3%ACth) (Highlands) | A dark green hound as big as a young bull, with a plaited tail. It barks three times | A rough-coated deerhound with a plaited tail, and a bronze collar we invented |
| [Twrch Trwyth](https://en.wikipedia.org/wiki/Twrch_Trwyth) (Wales) | A king turned into a boar for his wickedness, with a comb, razor and shears between his ears | A giant wild boar with all three stuck in its crest |
| [Cailleach](https://blog.historicenvironment.scot/2025/12/cailleach-scotland-ice-queen/) (Scotland and Ireland) | A one-eyed, blue-faced giantess who brings winter. She freezes the ground with her staff, and made the hills by dropping stones from her creel | All of that, in a plaid that snow has settled on |
| [Bean nighe](https://en.wikipedia.org/wiki/Bean_nighe) (Highlands) | The washer at the ford: small, dressed in green, with red webbed feet. She washes the clothes of those about to die | As told, with one long tooth and a shirt that won't come clean |
| [Redcap](https://en.wikipedia.org/wiki/Redcap) (Scottish Borders) | A short, thickset old man with long teeth, talons, red eyes, iron boots and a pikestaff in his left hand. He lives in ruined castles and dyes his cap in blood | As told, wearing a string of teeth |
| [Draugr](https://hrafnar.org/?p=304) (Iceland) | A corpse, swollen and as blue as Hel, that guards its barrow. Its eyes are what Grettir feared for the rest of his life | A barrow lord in rusted mail and a [spectacle helm](https://en.wikipedia.org/wiki/Gjermundbu_helmet) |
| [Troll](https://en.wikipedia.org/wiki/Troll) (Norway) | Theodor Kittelsen painted trolls so old and slow that trees grow on them | A mossy giant with young firs on its back, and a pine torn up for a club |
| [Varg](https://en.wikipedia.org/wiki/Warg) (Norse) | A monstrous wolf of the kin of Fenrir, whom the gods chained | A lean giant wolf with a broken fetter still round its neck |
| [Lindworm](https://en.wikipedia.org/wiki/Lindworm) (Sweden) | A great limbless serpent with a mane, that spits venom | Marked with the interlace of the [Urnes carvings](https://en.wikipedia.org/wiki/Urnes_style) |
| [Huldra](https://en.wikipedia.org/wiki/Hulder) (Norway) | A beautiful woman of the forest, with a cow's tail and a back like a hollow tree | A farmer's daughter from the front, until she turns round |

## Where they live

The geography comes first, and creatures are moved to suit it. The lairs are `LAIRS` in `game/scripts/campaign/atlas.gd`. Inishgarve stands for Ireland, Caer Luan for Wales, Drummoor for Scotland, and the three northern counties for the Norse lands.

| Creature | Lair | Why there |
|---|---|---|
| Kelpie | Glenshiel | It haunts pools in Highland rivers, and the Shiel rises here |
| Ceffyl dŵr | Nant Gwyllt | Mountain water, beside Llyn Luan |
| Aughisky | Sealstrand | An Irish shore, on a sea-loch |
| Nuckelavee | Skaldic | It belongs to the Norse islands of Orkney. It can't cross fresh water, and no river runs here |
| Twrch Trwyth | Morfa Ddu | He [swam from Ireland and landed in Dyfed](https://d.lib.rochester.edu/camelot/text/guest-kilwch-and-olwen) |
| Cú sídhe | Cloghmor | Irish, at a stone circle |
| Cù-sìth | The Nine Sisters | It roams the Highland moors |
| Redcap | Withy Moss | A ruined tower on the lowland border |
| Varg | Ulfdal, Varghol, Hvitfell | Norse, and named for wolves |
| Draugr | Frostheim, Bleakrigg | Norse barrows, by the sea and in the mountains |
| Troll | Troll's Stair | Rocks, mountains and caves |
| Lindworm | Ormsness | The loosest fit, because Swedish ones live among rocks in the forest. The name means the serpent's headland |

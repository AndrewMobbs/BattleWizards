"""Paints the building and ground materials: python art/scenery/paint_scenery.py

Each material is a square that repeats without a visible join. They are laid
out in one sheet, which Godot cuts into the layers of a texture array, so that
all scenery can share one material. LAYERS here and in game/scripts/maps/masonry.gd
must be in the same order.
"""

import os
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

SIZE = int(os.environ.get("PAINT_SIZE", 1024))
ACROSS, DOWN = 4, 7
OUT = Path(__file__).resolve().parents[2] / "game/models/scenery"

V, U = np.meshgrid((np.arange(SIZE) + 0.5) / SIZE, (np.arange(SIZE) + 0.5) / SIZE, indexing="ij")


# --- Patterns that repeat -----------------------------------------------------

def noise(nu, nv=None, seed=0, u=None, v=None):
    """Smooth values from -1 to 1, with nu by nv bumps in the square."""
    nv = nv or nu
    table = np.random.default_rng(seed * 7919 + nu * 31 + nv).uniform(-1, 1, (nv, nu))
    x, y = (U if u is None else u) * nu, (V if v is None else v) * nv
    i, j = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - i, y - j
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a = table[j % nv, i % nu] * (1 - fx) + table[j % nv, (i + 1) % nu] * fx
    b = table[(j + 1) % nv, i % nu] * (1 - fx) + table[(j + 1) % nv, (i + 1) % nu] * fx
    return a * (1 - fy) + b * fy


def clouds(nu, nv=None, seed=0, layers=4, **at):
    nv = nv or nu
    return sum(noise(nu * 2 ** i, nv * 2 ** i, seed + i, **at) / 2 ** i for i in range(layers)) / 1.6


def step(low, high, x):
    t = np.clip((x - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def cells(nu, nv, seed=0, jitter=0.8, brick=True, warp=0.0):
    """Stones: a number from 0 to 1 for each, and the distance to the joint in cells. nv must be even with brick."""
    rng = np.random.default_rng(seed)
    ox, oy, ident = rng.uniform(-0.5, 0.5, (nv, nu)) * jitter, rng.uniform(-0.5, 0.5, (nv, nu)) * jitter, rng.random((nv, nu))
    x = (U + warp * noise(9, 9, seed + 50)) * nu
    y = (V + warp * noise(9, 9, seed + 51)) * nv
    first, second, which = np.full(U.shape, 9.0), np.full(U.shape, 9.0), np.zeros(U.shape)
    j0 = np.floor(y).astype(int)
    for dj in (-1, 0, 1):
        j = j0 + dj
        shift = 0.5 * (j % 2) if brick else 0.0
        i0 = np.floor(x - shift).astype(int)
        for di in (-1, 0, 1):
            i = i0 + di
            cx, cy = i + 0.5 + shift + ox[j % nv, i % nu], j + 0.5 + oy[j % nv, i % nu]
            # Rounded squares, not circles, so that stones sit in rough courses.
            d = (np.abs(x - cx) ** 3 + np.abs(y - cy) ** 3) ** (1 / 3)
            nearer = d < first
            second = np.where(nearer, first, np.minimum(second, d))
            which = np.where(nearer, ident[j % nv, i % nu], which)
            first = np.where(nearer, d, first)
    return which, second - first


def mix(a, b, t):
    return np.asarray(a) * (1 - t[..., None]) + np.asarray(b) * t[..., None]


def rgb(text):
    return np.array([int(text[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0


def shades(k, *colours):
    """Picks between several colours by a number from 0 to 1."""
    table = np.array([rgb(c) for c in colours])
    return table[np.minimum((k * len(colours)).astype(int), len(colours) - 1)]


def lit(colour, amount):
    return colour * (1 + amount)[..., None]


# --- Materials: colour, height in metres, roughness, opacity -------------------
# Buildings are 2 m to the square, ground 4 m.

def plaster():
    """Lime plaster on wattle, limewashed often and stained by rain."""
    uneven, fine = clouds(4, seed=1), clouds(40, seed=2, layers=3)
    stain = step(0.05, 0.75, clouds(9, 2, seed=5))
    c = mix(rgb("d9cba9"), rgb("b39a70"), stain * 0.55)
    crack = 1 - step(0.0, 0.018, np.abs(clouds(5, seed=9, layers=5)))
    crack *= step(0.1, 0.5, noise(3, seed=11))
    c = mix(lit(c, 0.07 * uneven + 0.05 * fine), rgb("8d7350"), crack * 0.55)
    return c, 0.008 * uneven + 0.0015 * fine - 0.003 * crack, 0.93, 1.0


def oak():
    """A weathered beam, with the grain running along U."""
    wave = 0.012 * clouds(3, 4, seed=20)
    grain = clouds(4, 90, seed=21, layers=3, v=V + wave)
    split = step(0.52, 0.68, clouds(3, 26, seed=24, layers=3, v=V + wave))
    broad = clouds(3, 6, seed=26)
    c = mix(rgb("5a4431"), rgb("7d6a55"), step(-0.5, 0.7, broad))
    return lit(mix(c, rgb("1f1610"), split * 0.85), 0.22 * grain), 0.003 * grain - 0.010 * split, 0.88, 1.0


def rubble():
    """Field stones laid in lime mortar."""
    k, gap = cells(6, 10, seed=30, jitter=0.62, warp=0.012)
    stone = step(0.05, 0.22, gap)
    rough, fine = clouds(12, seed=31), clouds(60, seed=33, layers=3)
    c = shades(k, "8b8271", "9a8e78", "77736a", "a3916f", "6f6a60", "8a7a62")
    c = lit(c, 0.18 * rough + 0.14 * fine)
    lichen = step(0.45, 0.75, clouds(8, seed=36)) * stone
    c = mix(c, rgb("a8a584"), lichen * 0.45)
    mortar = lit(np.broadcast_to(rgb("a99c80"), c.shape), 0.12 * fine - 0.18 * (1 - step(0.0, 0.05, gap)))
    height = stone * (0.030 + 0.012 * (k - 0.5)) + 0.004 * rough + 0.002 * fine
    return mix(mortar, c, stone), height, 0.92, 1.0


def planks(rows, seed, tones, joint=0.006):
    row = np.floor(V * rows)
    k = np.random.default_rng(seed).random(rows)[row.astype(int) % rows]
    y = V * rows - row
    ends = (U + k * 3.7) % 1
    edge = np.minimum(np.minimum(y, 1 - y) / rows, np.minimum(ends, 1 - ends))
    seam = step(joint * 0.3, joint, edge)
    grain = clouds(4, 80, seed=seed + 1, layers=3, u=U + k, v=V + 0.01 * clouds(4, seed=seed + 3))
    c = lit(shades(k, *tones), 0.20 * grain + 0.10 * clouds(5, seed=seed + 5))
    return c * (0.25 + 0.75 * seam)[..., None], 0.002 * grain + 0.010 * seam + 0.003 * k, 0.80, 1.0


def boards():
    return planks(9, 40, ("7a5f42", "866a4b", "6d543a", "8f7453"))


def tiles():
    """Plain clay tiles, hung in overlapping rows. V runs down the slope."""
    rows, across = 14, 12
    row = np.floor(V * rows)
    y = V * rows - row
    x = U * across + 0.5 * (row % 2) + 0.05 * noise(24, 14, seed=50)
    column = np.floor(x)
    k = np.random.default_rng(51).random((rows, across))[row.astype(int), column.astype(int) % across]
    x = x - column
    side = step(0.0, 0.07, np.minimum(x, 1 - x))
    # The lower edge of each tile is thick, and shades the row beneath it.
    lip = step(1.0, 0.93, y + 0.05 * (k - 0.5))
    shade = 0.45 + 0.55 * step(0.0, 0.16, y)
    c = shades(k, "77503f", "7c5543", "70493b", "7a5241", "6a463b", "7f5a47", "734d3e")
    c = lit(c, 0.16 * clouds(20, seed=53) + 0.10 * clouds(70, seed=55, layers=2))
    # Moss gathers under the edges. The shader adds it in broad patches.
    moss = step(0.05, 0.9, clouds(9, seed=57, layers=4) + 0.5 * (1 - y))
    c = mix(c, rgb("5b5c3c"), moss * 0.35)
    return c * (shade * (0.4 + 0.6 * side) * (0.55 + 0.45 * lip))[..., None], 0.022 * y * lip * side + 0.004 * k + 0.004 * moss, 0.86, 1.0


def blades(seed, count, length, tones, base, spread=0.9):
    """Grass, drawn blade over blade from dark to light."""
    from PIL import ImageDraw
    rng = np.random.default_rng(seed)
    scale = 2
    n = SIZE * scale
    image = Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8)).resize((n, n))
    relief = Image.new("L", (n, n), 0)
    draw, rise = ImageDraw.Draw(image), ImageDraw.Draw(relief)
    palette = np.array([rgb(t) for t in tones])
    clump = noise(7, seed=seed)
    for i in range(count):
        t = i / count
        x, y = rng.random(2)
        turn = 2.2 * clump[int(y * SIZE), int(x * SIZE)] * np.pi + rng.normal(0, spread)
        reach = length * rng.uniform(0.5, 1.3)
        dx, dy = np.cos(turn) * reach, np.sin(turn) * reach
        side = np.array([-np.sin(turn), np.cos(turn)]) * 0.0016 * rng.uniform(0.6, 1.4)
        colour = palette[rng.integers(len(palette))] * (0.50 + 0.65 * t) * rng.uniform(0.85, 1.15)
        fill = tuple(int(v) for v in np.clip(colour, 0, 1) * 255)
        for ox in (-1, 0, 1):
            for oy in (-1, 0, 1):
                px, py = x + ox, y + oy
                if -length * 1.4 < px < 1 + length * 1.4 and -length * 1.4 < py < 1 + length * 1.4:
                    points = [((px - side[0]) * n, (py - side[1]) * n), ((px + side[0]) * n, (py + side[1]) * n),
                              ((px + dx) * n, (py + dy) * n)]
                    draw.polygon(points, fill=fill)
                    rise.polygon(points, fill=int(60 + 190 * t))
    colour = np.asarray(image.resize((SIZE, SIZE), Image.LANCZOS)) / 255.0
    return colour, np.asarray(relief.resize((SIZE, SIZE), Image.LANCZOS)) / 255.0


def grass():
    earth = lit(np.broadcast_to(rgb("3b3a20"), U.shape + (3,)), 0.2 * clouds(20, seed=60))
    c, h = blades(61, 26000, 0.030, ("5f6c3e", "6c7746", "52613a", "777b50", "85815a"), earth)
    return lit(c, 0.12 * clouds(4, seed=62)), 0.03 * h, 0.95, 1.0


def dry_grass():
    """Bent, bleached grass of moor and wood edge, with some heather."""
    earth = lit(np.broadcast_to(rgb("453a26"), U.shape + (3,)), 0.2 * clouds(20, seed=64))
    c, h = blades(65, 22000, 0.042, ("948862", "827a54", "a3976e", "716b48", "646242", "735a5c"), earth, 0.5)
    return lit(c, 0.12 * clouds(4, seed=66)), 0.03 * h, 0.95, 1.0


def earth():
    """Trodden earth, with stones pressed into it."""
    broad, fine = clouds(4, seed=70), clouds(50, seed=71, layers=3)
    k, gap = cells(26, 26, seed=73, jitter=0.95, brick=False)
    pebble = step(0.10, 0.30, gap) * (k > 0.80)
    c = lit(mix(rgb("6f5a40"), rgb("8a7455"), step(-0.5, 0.6, broad)), 0.16 * fine + 0.05 * clouds(16, seed=75))
    c = mix(c, shades(k * 5 % 1, "9a907c", "857a66", "a89a7e"), pebble * 0.8)
    return c, 0.012 * broad + 0.004 * fine + 0.012 * pebble, 0.93, 1.0


def rock():
    """Weathered gritstone with lichen."""
    beds, fine = clouds(3, 9, seed=80, layers=5), clouds(48, seed=82, layers=4)
    crack = 1 - step(0.0, 0.03, np.abs(clouds(4, seed=84, layers=5)))
    c = lit(mix(rgb("6e6b62"), rgb("948c7c"), step(-0.6, 0.6, beds)), 0.20 * fine - 0.35 * crack)
    lichen = step(0.35, 0.60, clouds(7, seed=86, layers=5))
    c = mix(c, rgb("a3a37e"), lichen * 0.5)
    return mix(c, rgb("59623a"), step(0.45, 0.7, clouds(5, seed=88)) * 0.6), 0.030 * beds + 0.006 * fine - 0.02 * crack, 0.92, 1.0


def bark():
    """Oak bark. The furrows run along U, as the grain does in the beams."""
    ridge = np.abs(clouds(5, 22, seed=90, layers=3, v=V + 0.02 * clouds(8, seed=93)))
    top = step(0.03, 0.30, ridge)
    c = lit(mix(rgb("4a3d2f"), rgb("9a8b77"), top), 0.2 * clouds(40, seed=94, layers=2))
    return mix(c, rgb("66703f"), step(0.3, 0.7, clouds(4, seed=96)) * top * 0.5), 0.03 * top, 0.95, 1.0


def leaves():
    """A spray of oak leaves on clear ground, for the cards that make up a tree."""
    from PIL import ImageDraw
    rng = np.random.default_rng(100)
    n = SIZE * 2
    image, relief = Image.new("RGBA", (n, n), (62, 72, 34, 0)), Image.new("L", (n, n), 0)
    draw, rise = ImageDraw.Draw(image), ImageDraw.Draw(relief)
    tones = [rgb(t) for t in ("4f6035", "5d6d3c", "435431", "6a7444", "777748", "4a5f39")]
    for i in range(620):
        a = rng.random() * 2 * np.pi
        # Ragged sprays, so that the card itself never shows as a disc.
        r = (0.27 + 0.10 * np.sin(5 * a + 1) + 0.07 * np.sin(8 * a)) * np.sqrt(rng.random())
        at = np.array([0.5 + r * np.cos(a), 0.5 + r * np.sin(a)])
        turn = a + rng.normal(0, 0.8)
        long, wide = rng.uniform(0.055, 0.085), rng.uniform(0.020, 0.029)
        if np.linalg.norm(at - 0.5) + long * 0.6 > 0.49:
            continue
        t = np.linspace(0, 1, 26)
        lobes = wide * np.sin(np.pi * t ** 0.8) ** 0.7 * (0.76 + 0.24 * np.cos(t * 2 * np.pi * 4))
        along, off = np.array([np.cos(turn), np.sin(turn)]), np.array([-np.sin(turn), np.cos(turn)])
        spine = at + (t[:, None] - 0.5) * long * along
        outline = np.concatenate([spine + lobes[:, None] * off, (spine - lobes[:, None] * off)[::-1]]) * n
        light = 0.62 + 0.55 * i / 620
        c = tones[rng.integers(len(tones))] * light
        draw.polygon([tuple(p) for p in outline], fill=tuple(int(v * 255) for v in np.clip(c, 0, 1)) + (255,))
        vein = tuple(int(v * 255) for v in np.clip(c * 1.25, 0, 1)) + (255,)
        draw.line([tuple(p) for p in spine * n], fill=vein, width=3)
        rise.polygon([tuple(p) for p in outline], fill=int(60 + 190 * i / 620))
    small = np.asarray(image.resize((SIZE, SIZE), Image.BOX)) / 255.0
    return small[..., :3], 0.02 * np.asarray(relief.resize((SIZE, SIZE))) / 255.0, 0.75, small[..., 3]


def flags():
    """Worn flagstones."""
    k, gap = cells(4, 4, seed=110, jitter=0.45, warp=0.006)
    stone = step(0.02, 0.07, gap)
    c = lit(shades(k, "857d6e", "938a78", "787267", "9b8f7a"), 0.15 * clouds(9, seed=111) + 0.10 * clouds(60, seed=113, layers=2))
    return mix(rgb("4a4032"), c, stone), 0.018 * stone + 0.003 * clouds(9, seed=111), 0.80, 1.0


def cobbles():
    """Rounded river stones, set close in dirt and worn smooth."""
    k, gap = cells(17, 18, seed=120, jitter=0.55, warp=0.008)
    crown = step(0.02, 0.50, gap)
    c = lit(shades(k, "7b7568", "8a8272", "6b685f", "968b77", "746a5a", "5f605c"), 0.14 * clouds(30, seed=121, layers=3) - 0.30 * (1 - crown))
    c = mix(rgb("44392b"), c, step(0.03, 0.12, gap))
    straw = step(0.55, 0.75, clouds(6, seed=124, layers=5))
    return mix(c, rgb("7d6b4b"), straw * 0.4), 0.030 * crown + 0.006 * k, 0.78, 1.0


def courses(rows, across, seed, tones, joint, mortar):
    """Squared blocks in level rows, each row set half a block along from the last."""
    row = np.floor(V * rows)
    y = V * rows - row
    x = U * across + 0.5 * (row % 2)
    column = np.floor(x)
    k = np.random.default_rng(seed).random((rows, across))[row.astype(int) % rows, column.astype(int) % across]
    x = x - column
    wear = 0.25 * joint * noise(60, seed=seed + 1)
    edge = np.minimum(np.minimum(y, 1 - y) * 2.0 / rows, np.minimum(x, 1 - x) * 2.0 / across) + wear
    block = step(joint * 0.4, joint, edge)
    c = lit(shades(k, *tones), 0.13 * clouds(14, seed=seed + 2) + 0.10 * clouds(60, seed=seed + 4, layers=2))
    return mix(lit(np.broadcast_to(rgb(mortar), c.shape), 0.1 * clouds(50, seed=seed + 6, layers=2)), c, block), block, k


def brick():
    c, block, k = courses(28, 9, 130, ("85493a", "8c5040", "7a4336", "925a46", "6e4036", "885240"), 0.007, "9a7f68")
    # Red ochre and soot, washed over bricks and joints alike.
    c = mix(c, rgb("7d4336"), step(-0.5, 0.7, clouds(4, 3, seed=138)) * 0.45)
    return c, 0.007 * block + 0.004 * k + 0.0015 * clouds(50, seed=137, layers=2), 0.90, 1.0


def ashlar():
    """Squared limestone, for churches and the best buildings."""
    c, block, k = courses(6, 4, 140, ("b3a68a", "bdb196", "a99c82", "c2b59b", "aea48c"), 0.008, "8f8267")
    grime = step(0.1, 0.8, clouds(7, 3, seed=147))
    return mix(c, rgb("77705f"), grime * 0.4), 0.007 * block + 0.003 * clouds(30, seed=148), 0.90, 1.0


def canvas():
    """Plain woven cloth. The shapes made of it are dyed by their tint."""
    weave = np.sin(U * 2 * np.pi * 220) * np.sin(V * 2 * np.pi * 220)
    crease = clouds(5, seed=150, layers=5)
    return lit(np.broadcast_to(rgb("d8d0bd"), U.shape + (3,)), 0.12 * crease + 0.05 * weave), 0.010 * crease + 0.0008 * weave, 0.9, 1.0


def turf():
    """A wall of cut turf, laid in slanting blocks with a long strip between the rows."""
    rows = 5
    row = np.floor(V * rows)
    y = V * rows - row
    # Each row leans the other way from the last.
    lean = np.where(row % 2 == 0, 1.0, -1.0)
    strip = step(0.80, 0.84, y)
    x = U * 10 + lean * y * 0.75 + 0.5 * (row % 2) + 0.10 * noise(12, seed=160)
    k = np.random.default_rng(161).random((rows + 1, 10))[row.astype(int), np.floor(x).astype(int) % 10]
    side = np.minimum(x % 1, 1 - x % 1)
    seam = np.maximum((1 - step(0.02, 0.12, side)) * (1 - strip), 1 - step(0.0, 0.035, np.abs(y - 0.82)))
    seam = np.maximum(seam, 1 - step(0.0, 0.05, np.minimum(y, 1 - y)))
    rough, fine = clouds(14, seed=162), clouds(60, seed=164, layers=3)
    roots = clouds(70, 10, seed=167, layers=3)
    c = lit(shades(k, "54482f", "5c4e35", "4e432d", "615338", "574a32"), 0.16 * rough + 0.16 * fine + 0.10 * roots)
    green = step(0.0, 0.7, clouds(6, 8, seed=170) + 0.55 * seam + 0.25 * strip)
    c = mix(c, lit(np.broadcast_to(rgb("5c603a"), c.shape), 0.30 * fine), green * 0.60)
    return lit(c, -0.24 * seam), 0.030 * (1 - seam) + 0.006 * rough + 0.005 * fine, 0.96, 1.0


def thatch():
    """Bent and straw, laid from the eaves up. V runs down the slope."""
    straw = clouds(110, 5, seed=180, layers=3, u=U + 0.004 * noise(6, seed=183))
    coat = clouds(7, 6, seed=184)
    row = (V * 5 + 0.10 * noise(24, 5, seed=186)) % 1
    c = lit(mix(rgb("71654e"), rgb("918265"), step(-0.5, 0.6, coat)), 0.34 * straw - 0.22 * step(0.80, 1.0, row))
    old = step(0.0, 0.7, clouds(5, seed=188, layers=5))
    return mix(c, rgb("6c6850"), old * 0.55), 0.010 * straw + 0.018 * row + 0.006 * coat, 0.95, 1.0


def snow():
    """Old snow, combed by the wind and crusted here and there."""
    drift, fine = clouds(3, 6, seed=200), clouds(50, seed=202, layers=3)
    comb = clouds(4, 22, seed=205, layers=3, v=V + 0.02 * clouds(3, seed=208))
    c = lit(mix(rgb("d3dbe6"), rgb("f1f3f4"), step(-0.5, 0.5, drift + 0.5 * comb)), 0.03 * fine)
    return c, 0.020 * drift + 0.010 * comb + 0.002 * fine, 0.75, 1.0


def ripples(across, seed, sway=0.62, spread=0.34):
    """Ridges from 0 to 1, about that many across U, as the sea leaves them: short, bent,
    of uneven width, forking and dying out. They are noise with only the waves near one
    width and direction kept. `sway` is how far they turn from running along V, and
    `spread` how uneven they are."""
    fu, fv = np.meshgrid(np.fft.fftfreq(SIZE, 1 / SIZE), np.fft.fftfreq(SIZE, 1 / SIZE))
    width = np.exp(-((np.hypot(fu, fv) - across) / (across * spread)) ** 2)
    turn = np.exp(-(np.arctan2(fv, np.abs(fu)) / sway) ** 2)
    # From a coarse table, so that every size of picture gets the same ridges.
    ridge = np.fft.ifft2(np.fft.fft2(noise(128, seed=seed)) * width * turn).real
    # Broad, rounded backs with narrow troughs between them.
    return step(-1.1, 0.9, ridge / ridge.std())


def shells(seed, share):
    k, gap = cells(34, 34, seed=seed, jitter=0.95, brick=False)
    return step(0.12, 0.3, gap) * (k > 1 - share)


def sand():
    """Shell sand that the tide has just left, in short ridges along the shore, which is along V."""
    strength = 0.35 + 0.65 * step(-0.5, 0.4, clouds(3, seed=210))
    ridge = ripples(13, seed=212) * strength
    fine, shell = clouds(90, seed=213, layers=2), shells(215, 0.012)
    # Water lies longest in the troughs, which stay a little darker.
    c = mix(rgb("998d75"), rgb("b1a58d"), step(-0.1, 0.8, ridge + 0.25 * clouds(5, seed=217)))
    c = lit(c, 0.08 * fine + 0.05 * clouds(4, seed=218))
    return mix(c, rgb("ddd6c6"), shell * 0.7), 0.0125 * ridge + 0.001 * fine + 0.003 * shell, 0.88, 1.0


def dry_sand():
    """Loose sand above the tide, dimpled by wind, rain and feet."""
    dimple, fine = clouds(11, seed=320, layers=3), clouds(100, seed=323, layers=2)
    broad, shell = clouds(4, seed=326), shells(328, 0.016)
    hollow = step(0.15, 0.8, dimple)
    c = lit(mix(rgb("a69a82"), rgb("b9ae97"), step(-0.6, 0.6, broad)), 0.09 * fine - 0.10 * hollow)
    return mix(c, rgb("ddd6c6"), shell * 0.7), 0.003 * broad - 0.006 * hollow + 0.001 * fine + 0.004 * shell, 0.93, 1.0


def shingle():
    """Sea-worn stones of every size, dry on top."""
    k, gap = cells(15, 17, seed=220, jitter=0.95, brick=False, warp=0.010)
    k2, gap2 = cells(37, 41, seed=222, jitter=0.95, brick=False)
    big = step(0.03, 0.10, gap) * (k > 0.42)
    crown = step(0.03, 0.55, gap) * big + 0.5 * step(0.03, 0.5, gap2) * (1 - big)
    c = np.where(big[..., None] > 0.5, shades(k * 7 % 1, "77777a", "8d8a84", "63666b", "9c948a", "565a60", "85786e", "a9a59c"),
                 shades(k2, "6f6d6a", "87827a", "5c5d5f", "9a9388"))
    c = lit(c, 0.14 * clouds(40, seed=224, layers=3) - 0.45 * (1 - np.clip(crown * 2.2, 0, 1)))
    return c, 0.034 * crown, 0.80, 1.0


def pine():
    """A branch of Scots pine on clear ground: a stem along U, with tufts of needles."""
    from PIL import ImageDraw
    rng = np.random.default_rng(230)
    n = SIZE * 2
    image, relief = Image.new("RGBA", (n, n), (44, 58, 40, 0)), Image.new("L", (n, n), 0)
    draw, rise = ImageDraw.Draw(image), ImageDraw.Draw(relief)
    tones = [rgb(t) for t in ("3c5138", "4a6042", "33462f", "556b49", "5f7050")]
    twigs = [((0.03, 0.5), (0.90, 0.5))]
    for i in range(9):
        x, side = 0.10 + i * 0.088, 1 if i % 2 else -1
        reach = 0.36 * (1 - 0.65 * x) + 0.04
        twigs.append(((x, 0.5), (x + reach * 0.75, 0.5 + side * reach)))
    for a, b in twigs:
        draw.line([(a[0] * n, a[1] * n), (b[0] * n, b[1] * n)], fill=(84, 62, 44, 255), width=max(2, n // 150))
    total = 3400
    for i in range(total):
        a, b = twigs[rng.integers(len(twigs))]
        t = rng.uniform(0.15, 1.0) ** 0.7
        at = np.array(a) + (np.array(b) - np.array(a)) * t
        turn = np.arctan2(b[1] - a[1], b[0] - a[0]) + rng.choice([-1, 1]) * rng.uniform(0.15, 1.1)
        end = at + np.array([np.cos(turn), np.sin(turn)]) * rng.uniform(0.045, 0.085)
        if not (0.01 < end[0] < 0.99 and 0.01 < end[1] < 0.99):
            continue
        c = tones[rng.integers(len(tones))] * (0.55 + 0.75 * i / total)
        draw.line([(at[0] * n, at[1] * n), (end[0] * n, end[1] * n)], fill=tuple(int(v * 255) for v in np.clip(c, 0, 1)) + (255,), width=max(2, n // 260))
        rise.line([(at[0] * n, at[1] * n), (end[0] * n, end[1] * n)], fill=int(60 + 190 * i / total), width=max(2, n // 260))
    small = np.asarray(image.resize((SIZE, SIZE), Image.BOX)) / 255.0
    return small[..., :3], 0.02 * np.asarray(relief.resize((SIZE, SIZE))) / 255.0, 0.85, small[..., 3]


def heather():
    """Moorland: heather past its best, with blaeberry, moss and deer grass."""
    ground = lit(np.broadcast_to(rgb("2f2a1e"), U.shape + (3,)), 0.2 * clouds(20, seed=240))
    c, h = blades(241, 30000, 0.019, ("5b4a40", "6d5358", "4c4a33", "7a5c68", "57603a", "8a6a78", "665a3e"), ground, 1.3)
    patch = step(-0.1, 0.5, clouds(5, seed=243, layers=4))
    bloom = step(0.35, 0.75, clouds(44, seed=245, layers=2) + 0.4 * patch)
    return mix(c, rgb("8b6480"), bloom * patch * 0.38), 0.045 * h, 0.95, 1.0


def netting():
    """A tarred fishing net on clear ground."""
    twist = 0.012 * noise(6, seed=250), 0.012 * noise(6, seed=251)
    a, b = ((U + twist[0] + V + twist[1]) * 22) % 1, ((U + twist[0] - V - twist[1]) * 22) % 1
    cord = np.maximum(1 - step(0.05, 0.10, np.minimum(a, 1 - a)), 1 - step(0.05, 0.10, np.minimum(b, 1 - b)))
    c = lit(np.broadcast_to(rgb("4f4031"), U.shape + (3,)), 0.35 * clouds(30, seed=252, layers=3))
    return c, 0.01 * cord, 0.9, cord


def weathered():
    """Cleft oak after years of sun and rain: silver, furrowed and split, with
    the grain running along U. It has no joints, so it suits a board of any width."""
    # Knots, which the grain flows around.
    rng = np.random.default_rng(260)
    bend, knot = np.zeros(U.shape), np.zeros(U.shape)
    for x, y, size in zip(rng.random(11), rng.random(11), rng.uniform(0.004, 0.011, 11)):
        dx, dy = (U - x + 0.5) % 1 - 0.5, (V - y + 0.5) % 1 - 0.5
        near = np.exp(-(dx / (size * 5)) ** 2 - (dy / (size * 2.2)) ** 2)
        bend -= dy * near * 0.75
        knot = np.maximum(knot, 1 - step(0.55, 1.1, np.hypot(dx / (size * 1.7), dy / size)))
    v = V + bend + 0.008 * clouds(3, 4, seed=261)
    grain = clouds(3, 60, seed=262, layers=3, v=v)
    fibre = clouds(8, 170, seed=265, layers=2, v=v)
    furrow = step(0.15, 0.75, clouds(2, 34, seed=268, layers=3, v=v))
    # Splits are long and hair thin, and taper to nothing.
    split = np.zeros(U.shape)
    for x, y, reach, wide in zip(rng.random(34), rng.random(34), rng.uniform(0.05, 0.22, 34), rng.uniform(0.0010, 0.0026, 34)):
        dx, dy = (U - x + 0.5) % 1 - 0.5, (v - y + 0.5) % 1 - 0.5
        open_here = wide * np.clip(1 - (dx / reach) ** 2, 0, 1)
        split = np.maximum(split, step(1.0, 0.4, np.abs(dy) / np.maximum(open_here, 1e-6)) * (open_here > 0))
    c = mix(rgb("857d71"), rgb("a8a093"), step(-0.6, 0.6, clouds(3, 9, seed=274, v=v)))
    # Brown shows where the rain doesn't reach, and black where it lingers.
    c = mix(c, rgb("80694f"), step(0.0, 0.8, clouds(2, 7, seed=277, v=v)) * 0.60)
    c = mix(c, rgb("4b463f"), step(0.25, 0.9, clouds(4, 12, seed=280, v=v)) * 0.45)
    c = lit(c, 0.20 * grain + 0.14 * fibre - 0.30 * furrow)
    c = mix(c, rgb("3f3024"), knot * 0.75)
    c = mix(c, rgb("15110e"), split * 0.88)
    return c, 0.004 * grain + 0.0015 * fibre - 0.007 * furrow - 0.016 * split - 0.003 * knot, 0.95, 1.0


def old_thatch():
    """Reed that has weathered for years: a dense brown stubble of cut ends, gone
    grey. The shader adds moss in broad patches. It has no courses. V runs down the slope."""
    lean = 0.006 * noise(9, seed=290)
    ends = clouds(210, 80, seed=291, layers=2, u=U + lean)
    straw = clouds(130, 9, seed=294, layers=3, u=U + lean)
    lump = clouds(9, 7, seed=297, layers=4)
    pit = step(0.25, 0.95, clouds(120, 50, seed=301, layers=3))
    c = mix(rgb("5d5140"), rgb("877a64"), step(-0.6, 0.6, clouds(5, 4, seed=304)))
    c = mix(c, rgb("8f8a7d"), step(0.0, 0.8, clouds(4, 3, seed=308)) * 0.35)
    c = mix(c, rgb("565a38"), step(0.15, 0.8, clouds(6, 5, seed=312, layers=5)) * 0.30)
    c = lit(c, 0.26 * ends + 0.20 * straw + 0.10 * lump - 0.38 * pit)
    return c, 0.0035 * ends + 0.0025 * straw + 0.008 * lump - 0.004 * pit, 0.97, 1.0


LAYERS = (plaster, oak, rubble, boards, tiles, grass, earth, rock, bark, leaves, flags, dry_grass,
          cobbles, brick, ashlar, canvas, turf, thatch, snow, sand, shingle, pine, heather, netting,
          weathered, old_thatch, dry_sand)
RELIEF = 0.05
# Shallow materials are stored with their height exaggerated, or rounding would
# turn it into steps. LIFT in game/shaders/scenery.gdshaderinc undoes this.
LIFT = {plaster: 3.0, oak: 2.0, brick: 2.5, ashlar: 3.0, canvas: 2.5, sand: 3.0, weathered: 1.8, old_thatch: 2.0,
        dry_sand: 3.0}


def paint(index):
    colour, height, rough, opacity = LAYERS[index]()
    height = np.broadcast_to(height, U.shape)
    # Hollows are darker than their surroundings.
    hollow = gaussian_filter(height, SIZE / 90, mode="wrap") - height
    shade = np.clip(1 - np.clip(hollow, 0, None) * 45, 0.35, 1)
    height = np.clip((height - height.min()) / RELIEF * LIFT.get(LAYERS[index], 1.0), 0, 1)
    colour = np.dstack([np.clip(colour, 0, 1), np.broadcast_to(opacity, U.shape)])
    surface = np.dstack([height, np.broadcast_to(rough, U.shape), shade])
    return index, (colour * 255 + 0.5).astype(np.uint8), (surface * 255 + 0.5).astype(np.uint8)


def main():
    colours = np.zeros((DOWN * SIZE, ACROSS * SIZE, 4), np.uint8)
    surfaces = np.zeros((DOWN * SIZE, ACROSS * SIZE, 3), np.uint8)
    with ProcessPoolExecutor(int(os.environ.get("WORKERS", 4))) as pool:
        for index, colour, surface in pool.map(paint, range(len(LAYERS))):
            y, x = index // ACROSS * SIZE, index % ACROSS * SIZE
            colours[y:y + SIZE, x:x + SIZE] = colour
            surfaces[y:y + SIZE, x:x + SIZE] = surface
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else OUT
    out.mkdir(parents=True, exist_ok=True)
    # exact keeps the leaf colour under clear pixels, which would otherwise ring each leaf with black.
    Image.fromarray(colours).save(out / "scenery_colour.webp", quality=88, method=4, exact=True)
    Image.fromarray(surfaces).save(out / "scenery_surface.webp", quality=85, method=4)
    print("painted", len(LAYERS), "materials")


if __name__ == "__main__":
    main()

"""Paints a finished figure: colour, height, roughness, metal and shade.

Every pixel of the texture is traced back to its place on the original rounded
shape. Seams between cloths are therefore sharp, however few triangles the
model has, and shade in the folds comes from the shape itself.
"""

import os
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt

# 2048 gives a pixel for each millimetre or so. At 1024 the eyes break up in close views.
SIZE = int(os.environ.get("PAINT_SIZE", 2048))

# Which cloth or substance each region is made of. Anything else is wool.
SUBSTANCE = {
    "skin": "skin", "eye": "eye", "iris": "eye", "lips": "skin", "hair": "hair", "velvet": "velvet", "silk": "damask",
    "lining": "silk", "undersleeve": "silk", "gold": "gold", "metal": "iron", "ember": "ember", "linen": "linen",
    "leather": "leather", "hat": "felt", "plume": "feather", "feather": "feather", "tip": "feather",
    "jerkin": "leather", "seam": "leather", "mantle": "shaggy", "roll": "shaggy", "net": "rope", "glass": "glass",
    "antler": "bone", "paper": "paper", "inner": "wool",
}


# --- Patterns ----------------------------------------------------------------

def noise(p, scale, seed=0):
    """Smooth random values from -1 to 1, varying over about `scale` metres."""
    q = np.asarray(p, np.float32) / np.asarray(scale, np.float32) + 1000.0
    cell = np.floor(q).astype(np.int64)
    f = (q - cell).astype(np.float32)
    f = f * f * (3 - 2 * f)
    total = np.zeros(len(q), np.float32)
    for corner in range(8):
        offset = np.array([corner & 1, corner >> 1 & 1, corner >> 2 & 1])
        k = cell + offset
        h = (k[:, 0] * 73856093 ^ k[:, 1] * 19349663 ^ k[:, 2] * 83492791 ^ (seed + 1) * 2654435761) & 0xFFFFFFFF
        h = (h ^ h >> 15) * 2246822519 & 0xFFFFFFFF
        value = ((h ^ h >> 13) & 0xFFFF).astype(np.float32) / 32767.5 - 1
        total += value * np.prod(np.where(offset == 1, f, 1 - f), axis=1)
    return total


def clouds(p, scale, seed=0, layers=3):
    return sum(noise(p, np.asarray(scale) / 2 ** i, seed + i) / 2 ** i for i in range(layers)) / 1.6


def step(low, high, v):
    """0 at low and 1 at high, smoothly. low may be the larger."""
    t = np.clip((v - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def cloth_grain(p, arm):
    """Distances along and across the cloth: round the arm for sleeves, round the body elsewhere."""
    start, end = arm
    side = np.abs(p[:, :1]) * (1, 0, 0) + p * (0, 1, 1)
    axis = (end - start) / np.linalg.norm(end - start)
    along = (side - start) @ axis
    off = side - start - along[:, None] * axis
    on_arm = (np.linalg.norm(off, axis=1) < 0.10) & (along > 0.03) & (side[:, 0] > 0.19)
    across_axis = np.cross(axis, (0, 1, 0))
    u = np.where(on_arm, np.arctan2(off[:, 1], off @ across_axis) * 0.055, np.arctan2(p[:, 1], p[:, 0]) * 0.20)
    v = np.where(on_arm, along, p[:, 2])
    return u, v


def pomegranates(u, v):
    """An ogee trellis with a fruit in each space, as on silk of the period."""
    a, b = u / 0.0785, v / 0.120
    trellis = np.abs(np.cos(np.pi * a) - 0.0 + np.cos(np.pi * b * 2) * 0.55)
    line = 1 - step(0.10, 0.20, trellis)
    row = np.floor(b * 2 + 0.5)
    x = (a + 0.5 * (row % 2) + 0.5) % 1 - 0.5
    y = b * 2 + 0.5 - row - 0.5
    r = np.hypot(x * 1.5, y * 1.1)
    angle = np.arctan2(y, x)
    fruit = 1 - step(0.02, 0.05, r - 0.30 - 0.055 * np.cos(6 * angle))
    seeds = step(0.03, 0.06, r - 0.13 - 0.03 * np.cos(6 * angle))
    return np.maximum(line, fruit * seeds)


# --- Substances --------------------------------------------------------------
# Each returns colour, height in metres, roughness, metalness (or sheen below 0) and opacity.

def velvet(p, n, c, grain):
    crushed = clouds(p, 0.05, 3)
    return c * (1 + 0.38 * crushed)[:, None], 0.0006 * noise(p, 0.006, 4), 0.88 + 0.06 * crushed, -0.85, 1.0


def damask(p, n, c, grain):
    figure = pomegranates(*grain)
    slub = noise(p, (0.05, 0.05, 0.002), 7)
    tone = 0.74 + 0.52 * figure + 0.07 * slub + 0.10 * clouds(p, 0.07, 8)
    return c * tone[:, None], 0.0007 * figure + 0.0002 * slub, 0.60 - 0.24 * figure, 0.08, 1.0


def silk(p, n, c, grain):
    slub = noise(p, (0.05, 0.05, 0.002), 7)
    return c * (1 + 0.10 * slub + 0.14 * clouds(p, 0.06, 8))[:, None], 0.0003 * slub, 0.42 + 0.05 * slub, 0.05, 1.0


def gold(p, n, c, grain):
    twist = np.sin((grain[0] + grain[1]) * 2 * np.pi / 0.0085)
    worn = clouds(p, 0.03, 11)
    c = c * np.array([1.75, 1.60, 1.25])
    return c * (0.86 + 0.24 * twist + 0.12 * worn)[:, None], 0.0009 * twist, 0.36 - 0.06 * twist + 0.08 * worn, 0.85, 1.0


def iron(p, n, c, grain):
    worn = clouds(p, 0.03, 12)
    return c * (1.6 + 0.5 * worn)[:, None], 0.0004 * worn, 0.50 + 0.15 * worn, 0.75, 1.0


def linen(p, n, c, grain):
    crease = clouds(p, 0.035, 14)
    weave = np.sin(grain[0] * 2 * np.pi / 0.004) * np.sin(grain[1] * 2 * np.pi / 0.004)
    return c * (1 + 0.10 * crease + 0.03 * weave)[:, None], 0.0008 * crease + 0.0002 * weave, 0.86, -0.15, 1.0


def lace(p, n, c, grain):
    """Openwork that follows the collar: a solid neck, then rows of eyelets, then a scalloped edge."""
    angle = np.arctan2(p[:, 1] - 0.03, p[:, 0])
    rise = p[:, 2] - 1.425
    a, b = angle / (np.pi / 26), rise / 0.0165
    row = np.floor(b)
    x, y = (a + 0.5 * (row % 2)) % 1 - 0.5, b - row - 0.5
    r = np.hypot(x, y)
    hole = (r < 0.30) & (rise > 0.050) & ((row % 3 > 0) | ((a + 0.5) % 4 < 1))
    thread = step(0.33, 0.45, r)
    return c * (0.84 + 0.22 * thread)[:, None], 0.0008 * thread, 0.86, -0.1, np.where(hole, 0.0, 1.0)


def wool(p, n, c, grain):
    weave = np.sin(grain[0] * 2 * np.pi / 0.006 + grain[1] * 2 * np.pi / 0.006)
    fuzz, dye = noise(p, 0.004, 16), clouds(p, 0.09, 17)
    return c * (1 + 0.16 * dye + 0.10 * fuzz + 0.05 * weave)[:, None], 0.0005 * weave + 0.0005 * fuzz, 0.93, -0.30, 1.0


def felt(p, n, c, grain):
    fuzz, dye = noise(p, 0.005, 18), clouds(p, 0.06, 19)
    return c * (1 + 0.22 * dye + 0.10 * fuzz)[:, None], 0.0005 * fuzz, 0.92, -0.45, 1.0


def shaggy(p, n, c, grain):
    lock = clouds(p, (0.012, 0.012, 0.05), 20)
    return c * (1 + 0.65 * lock)[:, None], 0.0035 * lock, 0.95, -0.35, 1.0


def fur(p, n, c, grain):
    lock = clouds(p, (0.006, 0.006, 0.025), 21)
    return c * (1 + 0.45 * lock)[:, None], 0.0025 * lock, 0.92, -0.5, 1.0


def leather(p, n, c, grain):
    crease = 1 - np.abs(clouds(p, 0.022, 22)) * 2.2
    pores, wear = noise(p, 0.004, 23), clouds(p, 0.07, 24)
    tone = 1 + 0.30 * wear - 0.22 * step(0.80, 1.0, crease) + 0.08 * pores
    return c * tone[:, None], -0.0007 * step(0.7, 1.0, crease) + 0.0003 * pores, 0.56 + 0.14 * wear, 0.0, 1.0


def suede(p, n, c, grain):
    """Thick oiled hide with a soft nap, rubbed dark where it is handled."""
    wear, nap = clouds(p, 0.09, 35), noise(p, 0.004, 36)
    return c * (1 + 0.30 * wear + 0.09 * nap)[:, None], 0.0004 * nap + 0.0006 * clouds(p, 0.03, 37), 0.90, -0.20, 1.0


def dappled(p, n, c, grain):
    """The summer coat of a fallow deer: pale spots in loose rows, darker along the spine."""
    lock = clouds(p, (0.005, 0.005, 0.022), 38)
    u, v = grain[0] / 0.046, grain[1] / 0.046
    row = np.floor(v)
    a, b = (u + 0.5 * (row % 2)) % 1 - 0.5, v - row - 0.5
    wander = 0.18 * noise(p, 0.05, 39)
    spot = 1 - step(0.17, 0.27, np.hypot(a + wander, b - wander))
    base = c * (1 + 0.35 * lock)[:, None]
    return base * (1 - spot[:, None]) + np.array([0.52, 0.42, 0.30]) * spot[:, None], 0.0016 * lock, 0.88, -0.35, 1.0


def sealskin(p, n, c, grain):
    """The coat of a common seal: short and sleek, with dark blots that have pale rings round some of them."""
    nap = clouds(p, (0.004, 0.004, 0.014), 120)
    blot = noise(p, 0.013, 121) + 0.45 * noise(p, 0.006, 122) + 0.40 * clouds(p, 0.11, 123)
    dark, ring = step(0.22, 0.62, blot), step(-0.10, 0.12, blot) * step(0.40, 0.20, blot)
    base = c * (1 + 0.16 * nap + 0.35 * clouds(p, 0.12, 127) + 0.30 * ring - 0.58 * dark)[:, None]
    return base, 0.0006 * nap, 0.46 + 0.08 * nap, -0.10, 1.0


def kelp(p, n, c, grain):
    """Wet weed: brown at the root and yellow-green towards the ends, crinkled along its length."""
    crinkle = noise(p, (0.007, 0.007, 0.030), 124)
    end = step(1.62, 1.10, p[:, 2] + 0.08 * clouds(p, 0.05, 125))[:, None]
    tone = c * (1 - end) + (c * (1.25, 1.48, 1.05)) * end
    return tone * (1 + 0.30 * crinkle + 0.22 * clouds(p, 0.03, 126))[:, None], 0.0012 * crinkle, 0.34 + 0.08 * crinkle, 0.0, 1.0


def seal_eye(p, n, c, grain):
    """An eye that is nearly all dark, with a rim of white at the corners."""
    r = np.hypot(np.abs(p[:, 0]) - 0.0305, p[:, 2] - 1.6415)
    brown = np.array([0.030, 0.017, 0.010]) * (1 + 0.4 * noise(p, 0.0015, 30))[:, None]
    colour = np.where((r < 0.0088)[:, None], brown, np.array([0.40, 0.375, 0.35]))
    return np.where((r < 0.0048)[:, None], 0.003, colour), 0.0, 0.10, 0.0, 1.0


def blind(p, n, c, grain):
    r = np.hypot(np.abs(p[:, 0]) - 0.0305, p[:, 2] - 1.6415)
    clouded = np.array([0.40, 0.46, 0.50]) * (1 + 0.12 * noise(p, 0.003, 30))[:, None]
    return np.where((r < 0.0064)[:, None], clouded, np.array([0.46, 0.43, 0.40])), 0.0, 0.14, 0.0, 1.0


def kid(p, n, c, grain):
    """Old glove leather stretched over a form, crazed with fine cracks and grey with handling."""
    craze = np.abs(clouds(p, 0.026, 43, 2))
    crack, grey = step(0.030, 0.006, craze), clouds(p, 0.045, 44)
    low = step(1.60, 1.52, p[:, 2]) * 0.30
    tone = (1 + 0.16 * grey - low) * (1 - 0.24 * crack)
    return c * tone[:, None], -0.0006 * crack, 0.50 + 0.12 * grey, 0.0, 1.0


def void(p, n, c, grain):
    """What can be seen through the eyes of a mask, which is nothing."""
    return np.full((len(p), 3), 0.0025), 0.0, 0.55, 0.0, 1.0


def hair(p, n, c, grain):
    around = np.arctan2(p[:, 1] - 0.02, p[:, 0])
    strand = noise(np.stack([around * 0.09, p[:, 2] * 0.16, p[:, 1] * 0.10], 1), 0.0022, 25)
    lock = noise(np.stack([around * 0.09, p[:, 2] * 0.25, p[:, 1] * 0.2], 1), 0.010, 26)
    return c * (1 + 0.34 * strand + 0.30 * lock)[:, None], 0.0007 * strand + 0.0012 * lock, 0.50 + 0.10 * strand, 0.0, 1.0


def skin(p, n, c, grain):
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    blotch, pores = clouds(p, 0.03, 27), noise(p, 0.003, 28)
    tone = c * (1 + 0.07 * blotch + 0.03 * pores)[:, None]
    face = step(-0.02, -0.06, y) * step(1.52, 1.55, z)

    def flush(amount, colour):
        nonlocal tone
        tone = tone * (1 - amount[:, None]) + tone * np.asarray(colour) * amount[:, None]

    def spot(cx, cy, rx, ry):
        return np.exp(-(((x - cx) / rx) ** 2 + ((z - cy) / ry) ** 2)) * face

    flush(0.55 * spot(0.043, 1.603, 0.018, 0.016), (1.18, 0.72, 0.68))
    flush(0.45 * spot(0.0, 1.608, 0.012, 0.010), (1.15, 0.76, 0.72))
    flush(0.55 * spot(0.031, 1.641, 0.022, 0.013), (0.80, 0.64, 0.62))
    return tone, 0.00004 * pores, 0.54 + 0.05 * pores, 0.0, 1.0


def eye(p, n, c, grain):
    r = np.hypot(np.abs(p[:, 0]) - 0.0305, p[:, 2] - 1.6415)
    white = np.array([0.42, 0.385, 0.35])
    ring = np.array([0.055, 0.075, 0.060]) * (1 + 0.5 * noise(p, 0.0015, 30))[:, None]
    colour = np.where((r < 0.0066)[:, None], ring, white)
    colour = np.where((np.abs(r - 0.0064) < 0.0008)[:, None], 0.012, colour)
    return np.where((r < 0.0030)[:, None], 0.004, colour), 0.0, 0.12, 0.0, 1.0


def feather(p, n, c, grain):
    barb = np.sin((np.abs((grain[0] / 0.022) % 1 - 0.5) * 0.03 + grain[1]) * 2 * np.pi / 0.0045)
    return c * (1 + 0.16 * barb + 0.22 * clouds(p, 0.04, 31))[:, None], 0.0006 * barb, 0.74, -0.15, 1.0


def rope(p, n, c, grain):
    twist = np.sin((grain[0] * 1.3 + grain[1]) * 2 * np.pi / 0.007)
    return c * (1 + 0.22 * twist)[:, None], 0.0008 * twist, 0.94, 0.0, 1.0


def bone(p, n, c, grain):
    return c * (1 + 0.28 * clouds(p, (0.01, 0.01, 0.06), 32))[:, None], 0.0, 0.60, 0.0, 1.0


def paper(p, n, c, grain):
    leaf = np.sin(p[:, 0] * 2 * np.pi / 0.0035)
    return c * (1 + 0.14 * leaf)[:, None], 0.0004 * leaf, 0.90, 0.0, 1.0


def glass(p, n, c, grain):
    return c * (1 + 0.25 * clouds(p, 0.02, 33))[:, None], 0.0, 0.10, 0.0, 1.0


def ember(p, n, c, grain):
    crack = clouds(p, 0.009, 34)
    hot = step(-0.25, 0.35, crack)[:, None]
    return hot * np.array([1.0, 0.24, 0.03]) + (1 - hot) * np.array([0.05, 0.015, 0.010]), 0.0, 0.9, 0.0, 1.0


def pelt(p, n, c, grain):
    """Long, coarse hair: pale tips, dark roots, a darker back and a paler belly."""
    q = p * (1, 0.28, 0.55)
    q = q + 0.006 * np.stack([noise(p, 0.05, 78), noise(p, 0.05, 79), 0 * p[:, 0]], 1)
    lock, strand = clouds(q * (1, 0.6, 0.6), 0.020, 80), noise(q * (1, 0.35, 0.35), 0.0042, 81)
    back = 0.45 * np.clip(-n[:, 2], -0.8, 0.8)
    return c * np.clip(1 + 0.50 * lock + 0.42 * strand + back + 0.20 * clouds(p, 0.16, 82), 0.15, 3)[:, None], 0.0018 * lock + 0.0016 * strand, 0.90, -0.30, 1.0


def wood(p, n, c, grain):
    """Bark, cracked along its length."""
    crack = np.abs(clouds(p * (1, 1, 0.22), 0.024, 104))
    return c * (0.50 + 1.35 * np.clip(crack * 2.2, 0, 1) + 0.15 * clouds(p, 0.09, 105))[:, None], 0.0040 * np.clip(crack * 2, 0, 1) - 0.002, 0.93, 0.0, 1.0


def gore(p, n, c, grain):
    """Cloth soaked in blood, some of it fresh."""
    fresh = step(0.10, 0.60, clouds(p, 0.05, 108) - 0.35 * n[:, 2] + 0.2)
    weave = noise(p, 0.004, 109)
    return c * (0.55 + 1.5 * fresh + 0.20 * weave)[:, None] + np.array([0.012, 0.007, 0.004]) * (1 - fresh)[:, None], 0.0010 * weave, 0.88 - 0.45 * fresh, 0.0, 1.0


def fang(p, n, c, grain):
    return c * (1 + 0.30 * clouds(p, 0.012, 110))[:, None], 0.0, 0.32, 0.0, 1.0


def ice(p, n, c, grain):
    crack = np.abs(clouds(p, 0.030, 113))
    return c * (0.80 + 0.5 * np.clip(crack * 3, 0, 1))[:, None], 0.0010 * crack, 0.12, 0.0, 1.0


def rock(p, n, c, grain):
    chip = clouds(p, 0.05, 106)
    return c * (1 + 0.35 * chip + 0.12 * noise(p, 0.006, 107))[:, None], 0.0025 * chip, 0.90, 0.0, 1.0


PAINTS = {f.__name__: f for f in (pelt, wood, gore, fang, ice, rock, kid, void, velvet, damask, silk, gold, iron, linen, lace, wool, felt, shaggy, fur, leather, suede, dappled, sealskin, kelp, seal_eye,
                                  hair, skin, eye, blind, feather, rope, bone, paper, glass, ember)}


# --- Baking ------------------------------------------------------------------

def rasterise(uv, corners):
    """The point on the model behind each texture pixel. uv: (faces, 3, 2), corners: (faces, 3, 3)."""
    place = np.zeros((SIZE, SIZE, 3), np.float32)
    filled = np.zeros((SIZE, SIZE), bool)
    pixels = uv * SIZE - 0.5
    for t, c in zip(pixels, corners):
        low, high = np.floor(t.min(0)).astype(int), np.ceil(t.max(0)).astype(int) + 1
        low, high = np.maximum(low, 0), np.minimum(high, SIZE)
        (ax, ay), (bx, by), (cx, cy) = t
        area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
        if abs(area) < 1e-9 or (high <= low).any():
            continue
        x, y = np.meshgrid(np.arange(low[0], high[0]), np.arange(low[1], high[1]))
        b = ((x - ax) * (cy - ay) - (cx - ax) * (y - ay)) / area
        g = ((bx - ax) * (y - ay) - (x - ax) * (by - ay)) / area
        a = 1 - b - g
        inside = (a > -0.02) & (b > -0.02) & (g > -0.02)
        place[y[inside], x[inside]] = a[inside, None] * c[0] + b[inside, None] * c[1] + g[inside, None] * c[2]
        filled[y[inside], x[inside]] = True
    return place, filled


def in_batches(work, points, size=60_000):
    with ThreadPoolExecutor() as pool:
        return np.concatenate(list(pool.map(work, [points[i:i + size] for i in range(0, len(points), size)])))


def to_srgb(v):
    v = np.clip(v, 0, 1)
    return np.where(v <= 0.0031308, v * 12.92, 1.055 * v ** (1 / 2.4) - 0.055)


def paint(uv, corners, distances, palette, look, arm, path):
    """Writes <path>_colour.webp and <path>_surface.webp, and <path>_dyes.webp if anything is dyed."""
    place, filled = rasterise(uv, corners)
    p = place[filled]
    nearest = lambda q: np.minimum.reduce(list(distances(q.astype(np.float32)).values()))

    def slope(q):
        here = nearest(q)
        d = [nearest(q + 0.004 * axis) - here for axis in np.eye(3, dtype=np.float32)]
        g = np.stack(d, -1)
        return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-6)

    n = in_batches(slope, p)
    p = p - n * np.clip(in_batches(nearest, p), -0.01, 0.01)[:, None]

    def which(q):
        d = distances(q.astype(np.float32))
        return np.argmin(np.stack(list(d.values())), 0)

    # Beasts have looks of their own kind, with neither of these.
    dyes, face = getattr(look, "dyes", {}), getattr(look, "face", lambda q: q)
    names = list(distances(p[:2].astype(np.float32)))
    region = in_batches(which, p)

    # How much open air lies just above each point.
    shade = np.zeros(len(p), np.float32)
    for reach, weight in ((0.012, 0.30), (0.030, 0.30), (0.070, 0.25), (0.140, 0.15)):
        gap = in_batches(nearest, p + n * reach)
        shade += weight * np.clip(gap / reach, 0, 1)
    shade = 0.25 + 0.75 * shade

    u, v = cloth_grain(p, arm)
    colour = np.zeros((len(p), 4), np.float32)
    surface = np.zeros((len(p), 4), np.float32)
    colour[:, 3] = 1
    for i, name in enumerate(names):
        here = np.flatnonzero(region == i)
        if not len(here):
            continue
        q, base = p[here] if name not in ("skin", "eye", "iris") else face(p[here]), np.tile(np.asarray(palette[name][:3], np.float32), (len(here), 1))
        if name in look.smoked:
            top, bottom, end = look.smoked[name]
            ragged = q[:, 2] + 0.05 * clouds(q, 0.12, 40)
            amount = np.clip((top - ragged) / (top - bottom), 0, 1)[:, None] ** 1.6
            base = base * (1 - amount) + np.asarray(end) * amount
        if name == "skin" and look.brows:
            # Two short arcs over the eyes, broken into hairs.
            x, z = np.abs(q[:, 0]), q[:, 2]
            arc = 1.6665 + 0.006 * np.sin(np.clip((x - 0.012) / 0.040, 0, 1) * np.pi * 0.8)
            thick = 0.0034 * step(0.010, 0.018, x) * step(0.056, 0.038, x) + 1e-5
            amount = np.exp(-((z - arc) / thick) ** 2) * (q[:, 1] < -0.03) * (0.75 + 0.25 * noise(q, 0.0025, 42))
            base = base * (1 - amount[:, None]) + np.asarray(look.brows) * amount[:, None]
        substance = look.substances.get(name, SUBSTANCE.get(name, "wool"))
        c, height, rough, metal, opaque = PAINTS[substance](q, n[here], base, (u[here], v[here]))
        # A little dirt gathers in the folds and near the ground.
        grime = 1 - 0.22 * step(0.35, 0.0, q[:, 2]) * (0.6 + 0.4 * clouds(q, 0.05, 41))
        colour[here, :3] = c * (0.55 + 0.45 * shade[here])[:, None] * grime[:, None]
        colour[here, 3] = opaque
        surface[here] = np.stack(np.broadcast_arrays(0.5 + np.asarray(height) / 0.008, rough, 0.5 + 0.5 * np.asarray(metal),
                                                     shade[here]), -1)
    if dyes:
        # The nearest pixel spreads into the gaps here too, so that no edge shows.
        takes = np.zeros((SIZE, SIZE, 4), np.float32)
        takes[filled] = np.stack([sum((region == names.index(name)).astype(np.float32) for name, channel in dyes.items() if channel == i) for i in range(4)], -1)
    images = []
    _, (row, column) = distance_transform_edt(~filled, return_indices=True)
    for values, is_colour in ((colour, True), (surface, False)):
        sheet = np.zeros((SIZE, SIZE, 4), np.float32)
        sheet[filled] = values
        sheet = sheet[row, column]
        if is_colour:
            sheet[..., :3] = to_srgb(sheet[..., :3])
        images.append(Image.fromarray((np.clip(sheet, 0, 1) * 255 + 0.5).astype(np.uint8)))
    images[0].save(f"{path}_colour.webp", quality=88, method=4, exact=True)
    images[1].save(f"{path}_surface.webp", quality=88, method=4, exact=True)
    if dyes:
        sheet = takes[row, column].reshape(SIZE // 2, 2, SIZE // 2, 2, 4).mean((1, 3))
        Image.fromarray((sheet * 255 + 0.5).astype(np.uint8)).save(f"{path}_dyes.webp", lossless=True, exact=True)

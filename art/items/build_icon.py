"""Makes the game's icon, the seal of the college on fire, with the tools that make
the pictures of items.

Windows shows an icon at anything from 16 pixels to 256. The ribbons are only a blur
when it is small, and the star is too thin to see, so the small ones have a seal
without ribbons and with a bolder star.
"""
import io
import struct
import sys
import tempfile
from math import cos, pi, sin
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter
from scipy.ndimage import map_coordinates
from skimage.measure import label

import studio
from build_items import cloth
from studio import blend, carve, paint, placed, plate, sculpt

OUT = Path(__file__).resolve().parents[2] / "game/interface"
WITH_RIBBONS = [256, 128, 64, 48]
BOLD = [40, 32, 24, 20, 16]
SIDE = 640
SCALE = SIDE / 2.1  # Pixels to a unit in the studio, whose camera sees 2.1 of them.
FIRE = [(0.0, (120, 14, 4)), (0.25, (205, 44, 8)), (0.5, (250, 120, 20)), (0.75, (255, 204, 70)), (1.0, (255, 248, 205))]


# --- The seal ------------------------------------------------------------------

def wax(p):
    """A blot of wax that has spread unevenly, with a dish pressed into it."""
    r, a = np.hypot(p[..., 0], p[..., 1]), np.arctan2(p[..., 1], p[..., 0])
    edge = 0.76 + 0.045 * np.sin(3 * a + 1) + 0.03 * np.sin(5 * a + 0.6) + 0.018 * np.sin(8 * a)
    body = np.hypot(np.maximum(r - edge + 0.12, 0), np.maximum(np.abs(p[..., 2]) - 0.03, 0)) - 0.12
    body = carve(body, np.maximum(r - 0.58, 0.085 - p[..., 2]), 0.05)
    return blend(body, np.hypot(np.abs(r - 0.545), p[..., 2] - 0.085) - 0.022, 0.03)


def star(thick):
    """The star of the college, which marks it on the map."""
    tips = [np.array((0.47 * cos(pi / 2 + k * 4 * pi / 5), 0.47 * sin(pi / 2 + k * 4 * pi / 5))) for k in range(5)]

    def shape(p):
        nearest = np.full(p.shape[:-1], 9.0)
        for a, b in zip(tips, tips[1:] + tips[:1]):
            along = np.clip(((p[..., :2] - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
            nearest = np.minimum(nearest, np.linalg.norm(p[..., :2] - a - along[..., None] * (b - a), axis=-1))
        return np.hypot(nearest, p[..., 2] - 0.10) - thick
    return shape


def ribbons():
    for side, colour in ((-1, "7a1f24"), (1, "93272b")):
        across, top, end = np.array((0.93, side * 0.34)) * 0.17, np.array((side * 0.05, -0.45)), np.array((side * 0.40, -1.07))
        notch = end + np.array((-side * 0.05, 0.14))
        with placed((0, 0, -0.16)):
            plate([tuple(q) for q in (top - across, end - across, notch, end + across, top + across)], side * 0.02, 0.03 + side * 0.02, cloth(colour), 0.004)


def seal(low, size, thick, ribboned):
    """`low` is how far below the middle of the picture it sits."""
    studio.clear()
    with placed((0, -low, 0), size=size):
        sculpt(wax, paint("a81c1a", rough=0.32, mottle=0.16, grain=3, bump=0.05, dirt=0.7, coat=0.6), (-1, -1, -0.2), (1, 1, 0.25), 0.0095)
        bronze = paint("d79a48", metal=0.8, rough=0.27, mottle=0.2, grain=5, bump=0.1, dirt=0.5, wear=0.5, glow=0.12)
        sculpt(star(thick), bronze, (-0.6, -0.6, 0), (0.6, 0.6, 0.22), 0.0095)
        if ribboned:
            ribbons()
    with tempfile.TemporaryDirectory() as scratch:
        return studio.picture(f"{scratch}/icon.png")


# --- The fire ------------------------------------------------------------------

def noise(across, up, octaves, dice):
    """Clouds of about this many pixels, from 0 to 1."""
    y, x = np.mgrid[0:SIDE, 0:SIDE]
    total, weight, loud = 0.0, 0.0, 1.0
    for i in range(octaves):
        high, wide = max(up / 2 ** i, 2), max(across / 2 ** i, 2)
        grid = dice.random((int(SIDE / high) + 4, int(SIDE / wide) + 4))
        total = total + loud * map_coordinates(grid, [y / high + 1, x / wide + 1], order=3, mode="nearest")
        weight, loud = weight + loud, loud * 0.55
    return total / weight


def fire(low, size, tall):
    """Rises from behind the seal, and is torn into tongues as it cools. `tall` is in
    widths of the seal, measured from its middle."""
    dice = np.random.default_rng(1)
    torn, sway, fine = noise(62, 150, 4, dice), noise(90, 170, 3, dice), noise(26, 60, 3, dice)
    y, x = np.mgrid[0:SIDE, 0:SIDE].astype(float)
    middle, radius = SIDE / 2 + low * SCALE, 0.70 * size * SCALE + 18
    x += (sway - 0.5) * 230 * np.clip((middle - y) / middle, 0, 1.2) ** 0.8
    aside, up = np.abs(x - SIDE / 2) / radius / 1.16, (middle - y) / radius
    tongues = 0.5 + 0.5 * np.cos((x - SIDE / 2) / radius / 1.16 * 7.5 + 1 + (torn - 0.5) * 2.5)
    top = 1.12 * np.sqrt(np.clip(1 - aside ** 2, 0, 1)) + (tall - 1.12) * np.exp(-(aside / 0.62) ** 2) * (0.42 + 0.58 * tongues) + 0.02
    risen = np.clip(up / top, 0, 3)
    below = np.hypot(x - SIDE / 2, y - middle) / radius / 1.15
    heat = 1.32 - 1.12 * np.where(y < middle, np.maximum(risen, aside), below) ** 2.4
    heat += (torn - 0.5) * 1.5 * np.clip(risen * 1.2 - 0.1, 0, 1) + (fine - 0.5) * 0.55 - np.clip(-up, 0, 1) ** 2 * 0.9
    solid = np.clip((heat - 0.22) / 0.14, 0, 1)
    # Loose scraps of flame look like dirt when they are small.
    pieces = label(solid > 0)
    solid[pieces != np.bincount(pieces[pieces > 0]).argmax()] = 0
    colour = [np.interp(np.clip(heat - 0.2, 0, 1), [at for at, _ in FIRE], [c[i] for _, c in FIRE]) for i in range(3)]
    return Image.fromarray(np.dstack([*colour, solid * 255]).astype("uint8"), "RGBA")


# --- The icon ------------------------------------------------------------------

def snug(image, margin):
    """Cut to what is there, so that it fills the square."""
    left, top, right, bottom = image.getchannel("A").point(lambda a: 255 if a > 90 else 0).getbbox()
    side = max(right - left, bottom - top) + 2 * margin
    x, y = (left + right - side) // 2, (top + bottom - side) // 2
    return image.crop((x, y, x + side, y + side))


def small(image, size):
    made = image.resize((size, size), Image.LANCZOS)
    if size < 64:
        made = ImageEnhance.Contrast(made.filter(ImageFilter.UnsharpMask(0.6, 60, 0))).enhance(1.08)
    return made


def write_ico(images, path):
    """Each size has a picture of its own, which Pillow can't be told reliably."""
    files = []
    for image in images:
        held = io.BytesIO()
        image.save(held, "PNG")
        files.append(held.getvalue())
    at = 6 + 16 * len(files)
    with open(path, "wb") as out:
        out.write(struct.pack("<HHH", 0, 1, len(files)))
        for image, data in zip(images, files):
            side = image.width % 256  # 256 is written as 0.
            out.write(struct.pack("<BBBBHHII", side, side, 0, 0, 1, 32, len(data), at))
            at += len(data)
        for data in files:
            out.write(data)


if __name__ == "__main__":
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else OUT
    studio.SIZE = SIDE
    whole = snug(Image.alpha_composite(fire(0.20, 0.72, 2.25), seal(0.20, 0.72, 0.052, True)), 3)
    bold = snug(Image.alpha_composite(fire(0.26, 0.88, 1.78), seal(0.26, 0.88, 0.085, False)), 3)
    images = [small(whole, size) for size in WITH_RIBBONS] + [small(bold, size) for size in BOLD]
    images[0].save(out / "icon.png", optimize=True)
    write_ico(images, out / "icon.ico")

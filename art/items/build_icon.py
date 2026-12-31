"""Makes the game's icon, a wizard's hat over crossed swords, with the tools that
make the pictures of items.

Windows shows an icon at anything from 16 pixels to 256. The swords are only a blur
when it is small, so the small ones have a hat by itself, which fills the space.
"""
import io
import struct
import sys
import tempfile
from math import cos, pi, sin
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

import studio
from build_items import blade, cloth, gold, grip, hide, steel, wheel
from studio import ball, curve, lathe, paint, placed, plate, tube

OUT = Path(__file__).resolve().parents[2] / "game/interface"
WITH_SWORDS = [256, 128, 64, 48]
HAT_ALONE = [40, 32, 24, 20, 16]


def sword(side):
    """Points up and outwards from behind the hat."""
    with placed((side * -0.70, -0.56, -0.75), (0, 0, side * -45), 0.88):
        blade(2.25, 0.135, steel("c4ccd4"), 0.0, fuller=0.62)
        tube([(-0.30, 0.0), (0, 0.0), (0.30, 0.0)], [0.066, 0.046, 0.066], gold())
        grip(-0.26, -0.02, 0.058, hide("6b3a20"), gold())
        wheel((0, -0.33, 0), 0.10, 0.05, gold())


def star(at, radius, metal, turn=(0, 0, 0)):
    """The star of the college, which marks it on the map."""
    outline = [((radius if i % 2 == 0 else radius * 0.45) * cos(a), (radius if i % 2 == 0 else radius * 0.45) * sin(a))
               for i, a in enumerate(pi / 2 + np.arange(10) * pi / 5)]
    with placed(at, turn):
        plate(outline, -0.03, 0.05, metal, 0.015)


def hat():
    felt = cloth("3f5fae")
    with placed((0, -0.36, 0), (24, 0, 5), 0.92):
        # The brim dips at the front and curls up at the sides.
        around, across = 96, np.linspace(0.30, 0.86, 14)
        points = [(r * cos(a), 0.10 * ((r - 0.3) / 0.56) ** 2 * cos(2 * a) + lift, r * sin(a))
                  for lift in (0.0, 0.045) for r in across for a in np.arange(around) * 2 * pi / around]
        rows = len(across)
        faces = []
        for layer in (0, 1):
            for i in range(rows - 1):
                for k in range(around):
                    a, b = (layer * rows + i) * around, (layer * rows + i + 1) * around
                    n = (k + 1) % around
                    faces.append((a + k, a + n, b + n, b + k) if layer == 0 else (a + k, b + k, b + n, a + n))
        studio.mesh(points, faces, felt)
        edge = [(0.86 * cos(a), 0.10 * cos(2 * a) + 0.022, 0.86 * sin(a)) for a in np.arange(around) * 2 * pi / around]
        tube(edge, 0.042, gold(), closed=True)
        # The crown leans, creases and flops over at the tip.
        middle = curve([(0, 0.0, 0), (0.01, 0.40, 0), (-0.04, 0.80, 0), (0.06, 1.12, 0), (0.30, 1.26, 0.04), (0.50, 1.14, 0.08)], 16)
        t = np.linspace(0, 1, len(middle))
        width = np.interp(t, [0, 0.2, 0.4, 0.6, 0.8, 1], [0.50, 0.41, 0.31, 0.215, 0.125, 0.035])
        width += 0.022 * np.sin(t * 34) * np.clip((t - 0.22) * 3, 0, 1) * (1 - t)
        tube(middle, width, felt, sides=64)
        ball(middle[-1], 0.075, gold())
        lathe([(0.505, 0.03), (0.525, 0.05), (0.495, 0.21), (0.47, 0.22)], hide("6b2a22"))
        star((0, 0.135, 0.52), 0.255, paint("ffd873", metal=0.4, rough=0.35, mottle=0.1, bump=0, dirt=0.3, glow=0.35), (-8, 0, 0))


def show(*parts):
    studio.clear()
    for part in parts:
        part()
    with tempfile.TemporaryDirectory() as scratch:
        return studio.picture(f"{scratch}/icon.png")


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
    studio.SIZE = 512
    whole, alone = snug(show(lambda: sword(1), lambda: sword(-1), hat), 8), snug(show(hat), 4)
    images = [small(whole, size) for size in WITH_SWORDS] + [small(alone, size) for size in HAT_ALONE]
    images[0].save(out / "icon.png", optimize=True)
    write_ico(images, out / "icon.ico")

"""Paints the leather and parchment behind the interface.

    python art/interface/paint_grain.py game/interface

Both are grey, tile without a seam, and are tinted by game/scripts/interface/trim.gd.
"""
import sys
import numpy as np
from PIL import Image

SIZE = 1024


def cloud(rng, slope, low=1.0, stretch=1.0):
    """Noise from 0 to 1 that wraps round. A steeper slope is smoother."""
    fy = np.fft.fftfreq(SIZE)[:, None] * SIZE
    fx = np.fft.rfftfreq(SIZE)[None, :] * SIZE
    f = np.hypot(fx * stretch, fy)
    keep = np.where(f >= low, 1.0 / np.maximum(f, 1.0) ** slope, 0.0)
    noise = np.fft.irfft2(np.fft.rfft2(rng.standard_normal((SIZE, SIZE))) * keep, s=(SIZE, SIZE))
    return np.clip(0.5 + noise / noise.std() / 6.0, 0.0, 1.0)


def pebbles(rng, across):
    """How far each pixel is from the creases between scattered cells."""
    cell = SIZE / across
    seeds = rng.random((across, across, 2))
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32) / cell
    near = np.full((2, SIZE, SIZE), 9.0, np.float32)
    for dy in range(-1, 2):
        for dx in range(-1, 2):
            cy, cx = np.floor(y).astype(int) + dy, np.floor(x).astype(int) + dx
            at = seeds[cy % across, cx % across]
            d = np.hypot(cx + at[..., 0] - x, cy + at[..., 1] - y).astype(np.float32)
            near[1] = np.minimum(near[1], np.maximum(near[0], d))
            near[0] = np.minimum(near[0], d)
    return near[1] - near[0]


def leather(rng):
    height = np.clip(pebbles(rng, 110) * 2.2, 0, 1) * 0.6 + np.clip(pebbles(rng, 47) * 3.0, 0, 1) * 0.4
    height += (cloud(rng, 0.6) - 0.5) * 0.25
    lit = height - np.roll(height, (2, 2), (0, 1))
    return 0.74 + lit * 0.13 + (height - 0.6) * 0.10 + (cloud(rng, 1.7) - 0.5) * 0.34


def parchment(rng):
    fibres = cloud(rng, 0.5, 40, 0.25) * 0.5 + cloud(rng, 0.5, 40, 4.0) * 0.5
    stains = np.clip(cloud(rng, 2.0, 2) - 0.66, 0, 1)
    return 0.90 + (fibres - 0.5) * 0.09 + (cloud(rng, 1.6) - 0.5) * 0.14 - stains * 0.25


for name, paint in {"leather": leather, "parchment": parchment}.items():
    grey = np.clip(paint(np.random.default_rng(7)), 0, 1)
    Image.fromarray((grey * 255).astype(np.uint8)).save(f"{sys.argv[1]}/{name}.jpg", quality=88)

"""What every beast shares: how one is described, its hides, and how it is built.

Like the people and horses, a beast is a set of rounded shapes blended together.
Metres, Z up, facing -Y. Most are modelled near the size of a person or a horse,
and the game scales them up (see game/scripts/figures/beast.gd).
"""

import math
import sys
from dataclasses import dataclass, field
from pathlib import Path
from typing import Callable

import bpy  # noqa: F401  (Blender's vector tools can only be found once this is loaded)
import numpy as np

sys.path[:0] = [str(Path(__file__).resolve().parents[1] / folder) for folder in ("horse", "human")]
from body import blend, ellipsoid, limb  # noqa: E402
from paint import PAINTS, clouds, noise, step  # noqa: E402
from squad import union, within  # noqa: E402


@dataclass
class Beast:
    """`shapes` takes points with x >= 0 and the true x, and returns the distance to every coloured region."""
    shapes: Callable
    # name: (parent, head, tail, thickness of the flesh round it)
    bones: dict
    # name: (seconds, pose at a time from 0 to 1)
    animations: dict
    # The space it fills: (low, high) for x, y and z.
    bounds: tuple
    colours: dict
    substances: dict = field(default_factory=dict)
    smoked: dict = field(default_factory=dict)
    brows: tuple = ()
    voxel: float = 0.010
    triangles: int = 20000
    # Regions that follow only the named bones.
    held: dict = field(default_factory=dict)
    # Regions that are never cut loose from the skin beside them.
    joined: tuple = ()
    # Regions to smooth as well as the first one, because they are thick and rough.
    soft: tuple = ()
    # (points, regions, bone names, distances) -> None. Changes the distances where the usual rule doesn't suit.
    fix: Callable = None
    # How sharply the skin follows each bone.
    loose: float = 0.035
    # points -> 0 to 1: where to spend more triangles.
    detail: Callable = None


def rough(p, scale, seed=0):
    """Smooth random values from -1 to 1 for points in any arrangement."""
    return noise(p.reshape(-1, 3), scale, seed).reshape(p.shape[:-1])


def tufts(p, depth, size, length, seed=0, lie=(0, 0.75, -0.66)):
    """Shaggy locks: relief stretched along the way the coat lies. Add it to a distance."""
    lie = np.asarray(lie, np.float32) / np.linalg.norm(lie)
    along = p @ lie
    # Squeeze space along the lie, so that round noise becomes long locks.
    q = p - (along * (1 - size / length))[..., None] * lie
    return depth * (rough(q, size, seed) * 0.7 + np.abs(rough(q, size * 0.6, seed + 5)) * 0.35)


def tube(p, points, radii, k=0.0):
    """A tapering tube through several points."""
    parts = [limb(p, a, b, ra, rb) for a, b, ra, rb in zip(points, points[1:], radii, radii[1:])]
    return blend(parts, k) if k else union(*parts)


def carve(d, hole, k=0.012):
    return -blend([-d, hole], k)


# --- Hides ---------------------------------------------------------------------
# Each returns colour, height in metres, roughness, metalness (or sheen below 0) and opacity. See art/human/paint.py.

def bristle(p, n, c, grain):
    """Stiff hair, dark at the root and silver at the tip."""
    q = p * (1, 0.22, 0.45)
    strand, lock = noise(q, 0.0040, 83), clouds(q, 0.016, 84)
    q2 = np.stack([p[:, 0], p[:, 1] - 0.5 * p[:, 2], 0.10 * (p[:, 1] + p[:, 2])], 1)
    strand = noise(q2, 0.0050, 83)
    tip = step(0.05, 1.0, 0.8 * strand + 0.4 * lock)[:, None] * 0.55
    base = c * (1 + 0.30 * clouds(p, 0.14, 85))[:, None]
    return base * (1 - tip) + (base * 1.2 + np.array([0.10, 0.098, 0.092])) * tip, 0.0018 * strand + 0.0014 * lock, 0.74, -0.15, 1.0


def wet_hide(p, n, c, grain):
    """A soaked black coat, with green weed growing on it."""
    lie = noise(p, (0.004, 0.030, 0.012), 86)
    slime = step(0.10, 0.60, clouds(p, 0.10, 87) + 0.25 * n[:, 2])[:, None] * 0.75
    c = c * (1 + 0.20 * lie + 0.25 * clouds(p, 0.10, 88))[:, None]
    return c * (1 - slime) + np.array([0.030, 0.050, 0.022]) * slime, 0.0005 * lie, 0.36 + 0.24 * slime[:, 0] + 0.06 * lie + 0.10 * clouds(p, 0.05, 77), 0.0, 1.0


def weed(p, n, c, grain):
    """Wrack and pondweed: wet ribbons with a paler midrib."""
    strand, blotch = noise(p * (1, 1, 0.10), 0.0060, 89), clouds(p, 0.05, 90)
    tone = 1 + 0.45 * strand + 0.40 * blotch
    return c * tone[:, None] + np.array([0.020, 0.012, 0.0]) * np.clip(blotch, 0, 1)[:, None], 0.0018 * strand, 0.50 + 0.12 * blotch, 0.0, 1.0


def raw(p, n, c, grain):
    """Flesh without a skin: red muscle in long fibres, white sinew, and black blood in yellow veins."""
    # Fibres slope along the barrel of the horse, and run down its legs and up the rider.
    flank = np.exp(-((p[:, 2] - 1.15) / 0.22) ** 4)
    fibre, strand, bundle, pale = 0, 0, 0, 0
    for lean, share in ((0.95, flank), (0.08, 1 - flank)):
        along, over = math.sin(lean) * p[:, 1] - math.cos(lean) * p[:, 2], math.cos(lean) * p[:, 1] + math.sin(lean) * p[:, 2]
        q = np.stack([p[:, 0], over, along * 0.07], 1)
        fibre, strand = fibre + share * noise(q, 0.0065, 91), strand + share * noise(q, 0.015, 96)
        bundle, pale = bundle + share * noise(q, 0.040, 92), pale + share * noise(q, 0.022, 93)
    tone = c * np.clip(1 + 0.35 * fibre + 0.45 * strand + 0.55 * bundle, 0.12, 3)[:, None]
    # Sinew runs in thin pale cords between the muscles.
    sinew = step(0.10, 0.03, np.abs(pale))[:, None] * step(-0.1, 0.5, clouds(p, 0.20, 97))[:, None] * 0.55
    tone = tone * (1 - sinew) + np.array([0.170, 0.105, 0.070]) * (1 + 0.30 * fibre)[:, None] * sinew
    wander = np.abs(clouds(p * (1, 1, 0.55), 0.17, 94, 2) + 0.10 * noise(p, 0.030, 95))
    vein, blood = step(0.017, 0.011, wander)[:, None] * 0.9, step(0.006, 0.003, wander)[:, None]
    tone = tone * (1 - vein) + np.array([0.150, 0.100, 0.022]) * vein
    tone = tone * (1 - blood) + np.array([0.010, 0.006, 0.008]) * blood
    return tone, 0.0016 * fibre + 0.0018 * strand + 0.0016 * vein[:, 0], 0.50 + 0.10 * fibre - 0.12 * bundle, 0.0, 1.0


def wattled(p, n, c, grain):
    """Thick grey hide like weathered rock, blotched with lichen and mossy wherever rain settles."""
    crease = 1 - np.abs(clouds(p, 0.050, 96)) * 2.4
    pores, blotch = noise(p, 0.006, 97), clouds(p, 0.13, 98)
    tone = c * (1 + 0.24 * blotch - 0.38 * step(0.72, 1.0, crease) + 0.10 * pores)[:, None]
    lichen = step(0.34, 0.50, clouds(p, 0.038, 99) + 0.10 * pores)[:, None] * 0.55
    tone = tone * (1 - lichen) + np.array([0.30, 0.31, 0.22]) * lichen
    moss = step(0.35, 0.85, n[:, 2] + 0.45 * clouds(p, 0.07, 100))[:, None]
    green = np.array([0.034, 0.045, 0.014]) * (1 + 0.5 * noise(p, 0.008, 101))[:, None]
    return tone * (1 - moss) + green * moss, -0.0022 * step(0.6, 1.0, crease) + 0.0008 * pores + 0.0012 * moss[:, 0], 0.88, -0.08 * moss[:, 0], 1.0


def moss(p, n, c, grain):
    tuft = clouds(p, 0.022, 102)
    return c * (1 + 0.65 * tuft + 0.25 * noise(p, 0.005, 103))[:, None], 0.0035 * tuft, 0.97, -0.25, 1.0


def wet_mouth(p, n, c, grain):
    return c * (1 + 0.35 * clouds(p, 0.015, 111))[:, None], 0.0004 * noise(p, 0.004, 112), 0.20, 0.0, 1.0


def beast_eye(spot, radius, iris, glow=1.0, slit=0.0):
    """An eye that faces outwards from `spot`, ringed in black. slit narrows the pupil."""
    spot, iris = np.asarray(spot, float), np.asarray(iris, float)

    def eye(p, n, c, grain):
        q = np.abs(p) * (1, 0, 0) + p * (0, 1, 1) - spot
        # Distance across the front of the eyeball from the middle of the pupil.
        look = np.array([0.80, -0.58, 0.05])
        look = look / np.linalg.norm(look)
        facing = np.linalg.norm(q - (q @ look)[:, None] * look, axis=1) / radius
        side = np.abs(q @ np.array([0.58, 0.80, 0.0])) / radius
        pupil = facing < 0.34 if not slit else np.hypot(side / slit, facing * 0.9) < 0.62
        colour = iris * (0.75 + 0.6 * glow * step(0.9, 0.35, facing) + 0.2 * noise(p, radius * 0.15, 114))[:, None]
        colour = np.where((facing > 0.86)[:, None], iris * 0.12, colour)
        return np.where(pupil[:, None], 0.004, colour), 0.0, 0.08, 0.0, 1.0
    return eye


PAINTS.update({f.__name__: f for f in (bristle, wet_hide, weed, raw, wattled, moss, wet_mouth)})

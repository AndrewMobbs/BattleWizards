"""What the animals share: legs, hooves, hides, and how they stand, graze and run.

They are described like the beasts in art/beasts, and use the same skeleton of
four legs. All are modelled near the size of a large dog, so that the coats and
the skeleton's measurements suit every one of them. The game then scales each to
its real size (see game/scripts/figures/animal.gd).
"""

import math
import sys
from pathlib import Path

sys.path[:0] = [str(Path(__file__).resolve().parents[1] / "beasts")]
from kit import PAINTS, Beast, beast_eye, blend, carve, ellipsoid, limb, rough, tube, tufts, union, within  # noqa: E402,F401
from quadrupeds import WALK, bound, frame, horse_gait, horse_idle, keep_apart, planted, prowl  # noqa: E402,F401

import numpy as np  # noqa: E402
from mathutils import Vector  # noqa: E402

from build_human import X, Y, Z, forward, sequence, turn  # noqa: E402
from paint import clouds, noise, pelt, step  # noqa: E402
from squad import with_x  # noqa: E402,F401

V = lambda *a: np.array(a, float)  # noqa: E731


# --- Shapes ----------------------------------------------------------------------

def legs(p, j, upper, bone, foot=None):
    """Four legs. `upper` is how thick they are at the body, and `bone` at the shin."""
    foot = foot or bone
    return blend([
        limb(p, j["shoulder"], j["elbow"], upper, upper * 0.72), limb(p, j["elbow"], j["wrist"], upper * 0.62, bone * 1.15),
        ellipsoid(p, j["wrist"], V(1.22, 1.3, 1.6) * bone), limb(p, j["wrist"], j["fetlock"], bone, bone * 0.95),
        limb(p, j["fetlock"], j["toe"] + (0, 0.02, 0.045), bone * 1.12, foot),
        limb(p, j["hip"], j["stifle"], upper * 1.35, upper * 0.98), limb(p, j["stifle"], j["hock"] + (0, -0.01, 0.03), upper * 0.86, bone * 1.2),
        limb(p, j["hock"] + (0, 0.018, 0.02), j["stifle"] + (0, 0.11, 0.05), bone * 0.6, upper * 0.45),
        limb(p, j["hock"], j["hind_fetlock"], bone * 1.12, bone), limb(p, j["hind_fetlock"], j["hind_toe"] + (0, 0.02, 0.045), bone * 1.12, foot),
    ], 0.035)


def cloven(p, j, size):
    """Two toes on each foot, and the dew claws behind."""
    s = size
    return union(*[within(union(limb(p, toe + (dx * s, 0.006, 0.050), toe + (dx * 1.15 * s, -0.020 * s, -0.02), 0.022 * s, 0.027 * s),
                                limb(p, toe + (dx * 1.2 * s, 0.060 * s, 0.085), toe + (dx * 1.3 * s, 0.056 * s, 0.060), 0.011 * s, 0.008 * s)), 0.002 - p[..., 2])
                   for toe in (j["toe"], j["hind_toe"]) for dx in (-0.022, 0.022)])


def mouth_line(j, low=0.35):
    """The line of the closed mouth, as a height that rises towards the hinge."""
    front, back = j["nose"] * (1 - low) + j["chin"] * low, j["hinge"]
    lean = (back[2] - front[2]) / (back[1] - front[1])
    return lambda p: p[..., 2] - (front[2] + lean * (p[..., 1] - front[1]))


def lips(head, p, line, back, depth=0.004):
    """Scores the mouth into a head, from its front to `back`."""
    return carve(head, within(np.abs(line(p)) - 0.0035, p[..., 1] - back, -head - depth), 0.005)


def sound(j, line, low):
    """Keeps the legs from pulling at the skin of the belly, which begins above `low`."""
    apart = keep_apart(j, line, low)
    front, back = j["elbow"][1] + 0.03, j["stifle"][1] + 0.02

    def fix(p, regions, names, distance):
        apart(p, regions, names, distance)
        # Fades in from the elbow, the thigh and the bottom of the belly, so that the skin stretches and never tears.
        inside = np.minimum(np.minimum((p[:, 1] - front) / 0.16, (back - p[:, 1]) / 0.16), (p[:, 2] - low) / 0.10).clip(0, 1)
        for i, name in enumerate(names):
            if name.endswith(("_l", "_r")):
                distance[:, i] += 0.35 * inside
    return fix


# --- Hides -----------------------------------------------------------------------

def hide(p, n, c, grain):
    """A short, close coat."""
    lie = noise(p * (1, 0.35, 0.6), 0.005, 131)
    return c * (1 + 0.13 * lie + 0.16 * clouds(p, 0.11, 132) - 0.14 * np.clip(-n[:, 2], 0, 1))[:, None], 0.0004 * lie, 0.82, -0.15, 1.0


def pied(white, seed, share=0.0, scale=0.34):
    """A short coat with patches of white. `share` above 0 makes more of it white."""
    def coat(p, n, c, grain):
        edge = clouds(p * (1, 0.8, 0.9), scale, seed, 2) + 0.05 * noise(p, 0.012, seed + 1)
        # White runs down the face and along the belly, as it does on most pied cattle.
        edge = edge + 0.55 * step(0.62, 0.48, p[:, 2]) + 1.2 * step(0.036, 0.018, np.abs(p[:, 0]) + 0.012 * noise(p, 0.05, seed + 2)) * (p[:, 1] < -0.84)
        amount = step(0.20 - share, 0.25 - share, edge)[:, None]
        return hide(p, n, c * (1 - amount) + np.asarray(white) * amount, grain)
    return coat


def fleece(p, n, c, grain):
    """Wool in locks, grey with grease and dirt at the tips."""
    curl, lock = noise(p, 0.011, 133), clouds(p, 0.030, 134)
    dirt = step(0.62, 0.36, p[:, 2] + 0.10 * clouds(p, 0.10, 135))[:, None] * 0.45
    tone = c * (1 + 0.20 * curl + 0.24 * lock)[:, None]
    return tone * (1 - dirt) + np.array([0.150, 0.115, 0.075]) * dirt, 0.0024 * curl + 0.0022 * lock, 0.97, -0.25, 1.0


def dark_eye(p, n, c, grain):
    return np.broadcast_to(np.array([0.010, 0.007, 0.005]), p.shape), 0.0, 0.10, 0.0, 1.0


PAINTS.update(hide=hide, fleece=fleece, dark_eye=dark_eye)


# --- Movement --------------------------------------------------------------------

def reach_down(j, low):
    """How far the neck, its upper part and the head must bend for the nose to come within `low` of the ground."""
    parts = [(j["nape"] - j["neck"])[1:], (j["poll"] - j["nape"])[1:], (j["nose"] - j["poll"])[1:]]
    a, b, c = np.meshgrid(np.arange(0, 100, 2.0), np.arange(0, 42, 3.0), np.arange(-60, 1, 4.0), indexing="ij")
    total, z = 0.0, j["neck"][2] - 0.10
    for (y, up), bend in zip(parts, (a, b, c)):
        total = total + np.radians(bend)
        z = z + y * np.sin(total) + up * np.cos(total)
    # The head hangs a little forward of straight down.
    fall = np.degrees(total) + np.degrees(np.arctan2(-parts[2][1], -parts[2][0]))
    cost = (np.maximum(z - low, 0) * 100) ** 2 + (np.maximum(low - z, 0) * 200) ** 2 + ((fall - 68) / 9) ** 2 + (a / 40) ** 2 + (b / 20) ** 2
    best = np.unravel_index(np.argmin(cost), cost.shape)
    return float(a[best]), float(b[best]), float(c[best])


def graze(j, low=0.045):
    """Head down, pulling at the grass and shifting its weight now and then."""
    bend, upper, lean = reach_down(j, low)

    def at(t):
        a = t * math.tau
        pose = planted(hips_at=Vector((0, 0.01, -0.012)), hips=turn(X, 2), chest=turn(X, 6))
        pose["neck"] = turn(X, bend - 6 + 1.0 * math.sin(a)) @ turn(Z, 5 * math.sin(a))
        pose["neck_top"] = turn(X, upper) @ turn(Z, 4 * math.sin(a + 0.6))
        pose["head"] = turn(X, lean + 2.5 * math.sin(4 * a))
        pose["jaw"] = turn(X, 0.6 + 0.8 * math.sin(6 * a))
        for tag, forth in (("_l", 9), ("_r", -7)):
            pose["shoulder" + tag] = forward(forth * 0.5 + 8)
            pose["forearm" + tag] = forward(forth * 0.5)
        pose["tail"], pose["tail_end"] = turn(Y, 9 * math.sin(2 * a)), turn(Y, 14 * math.sin(2 * a - 0.9))
        return pose
    return at


def ruminate(t):
    """Stands and chews, looks about, and swings its tail."""
    pose = horse_idle(t)
    pose["jaw"] = turn(X, 0.5 + 0.7 * math.sin(8 * t * math.tau)) @ turn(Z, 2.5 * math.sin(8 * t * math.tau + 1.2))
    for name in ("thigh_l", "gaskin_l", "shank_l", "hind_hoof_l"):
        pose.pop(name)
    return pose


def start(lift=-16, back=0.07):
    """Flings its head up and shies away from a sudden noise."""
    ready = ruminate(0)
    up = planted(hips_at=Vector((0.03, back, 0.02)), hips=turn(X, -7) @ turn(Z, 5), chest=turn(Z, 6), neck=turn(X, lift) @ turn(Z, 10), neck_top=turn(X, lift * 0.5), head=turn(X, -lift * 0.7), tail=turn(X, 26))
    land = planted(hips_at=Vector((0.05, back * 1.6, -0.04)), hips=turn(Z, 8), chest=turn(Z, 7), neck=turn(X, lift * 0.6) @ turn(Z, -12), head=turn(X, 4), tail=turn(X, 10))
    for tag, k in (("_l", 1.0), ("_r", 0.6)):
        up["shoulder" + tag], up["forearm" + tag], up["cannon" + tag] = forward(16 * k), forward(24 * k), forward(-46 * k)
        land["shoulder" + tag], land["forearm" + tag] = forward(20 * k), forward(-4)
        land["thigh" + tag], land["gaskin" + tag] = forward(14 * k), forward(-20 * k)
    return sequence((0, ready), (0.18, up), (0.40, land), (0.60, land), (1, ready))


def gallop(t, reach=30, arch=8, lift=56, height=0.05, jaw=0.0):
    """Runs with its mouth shut."""
    return dict(bound(t, reach, arch, lift, height), jaw=turn(X, jaw))


def hoofed(j, stride=17, run=None, **own):
    """The movements of an animal that eats grass."""
    return {"idle-loop": (5.0, ruminate), "graze-loop": (5.0, graze(j)), "walk-loop": (1.2, lambda t: horse_gait(t, WALK, stride, 38, 0.006, 3.0)),
            "run-loop": (0.56, run or (gallop)), "start": (1.3, start()), **own}

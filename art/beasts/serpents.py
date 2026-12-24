"""The lindworm: a wingless serpent, long enough to lie in a ring round a hall. See kit.py for how a beast is described.

It is modelled lying straight along Y with its head at the front, and the
animations bend it.
"""

import math

import numpy as np
from mathutils import Vector

from kit import PAINTS, Beast, beast_eye, blend, carve, clouds, ellipsoid, limb, noise, rough, step, tube, union, within
from build_human import X, Y, Z, sequence, turn

V = lambda *a: np.array(a, float)  # noqa: E731

LENGTH, HEAD_AT = 8.4, -3.3
END = HEAD_AT + LENGTH
SPINE = 0.24
# Where one bone gives way to the next. The body turns about the root, which never leaves the ground.
FRONT = np.linspace(-0.9, HEAD_AT + 0.30, 8)
BACK = np.linspace(-0.9, END, 15)
EYE_AT = V(0.128, HEAD_AT - 0.215, SPINE + 0.108)


def girth(y):
    return np.interp(y, [HEAD_AT, HEAD_AT + 0.35, HEAD_AT + 1.2, -0.6, 1.2, 3.2, END - 0.3, END], [0.120, 0.132, 0.185, 0.245, 0.235, 0.140, 0.034, 0.010])


def mouth_line(p):
    return p[..., 2] - (SPINE - 0.002 + 0.16 * (p[..., 1] - HEAD_AT + 0.10))


def lindworm(p, across):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    r = girth(y)
    # Flat underneath, ridged along the back.
    down = np.where(z < SPINE, 0.90, 1.0)
    d = np.hypot(x / 1.06, (z - SPINE) / down) - r
    body = within(d * 0.92, HEAD_AT - 0.02 - y, y - END)
    angle = np.arctan2(z - SPINE, x)
    # Scales overlap like slates: rows round the body, each one half a scale along.
    size = 0.030 + 0.020 * np.clip(r / 0.24, 0, 1)
    row = (y - HEAD_AT) / size
    turns = angle * r / size + 0.5 * (np.floor(row) % 2)
    scale = np.clip(1 - np.hypot((turns % 1) - 0.5, (row % 1) * 0.75) * 1.25, 0, 1)
    over = step(-0.55, -0.15, z - SPINE + 0.35 * r)
    body = body - 0.007 * scale * np.clip(r * 6, 0, 1)
    # Broad plates across the belly.
    belly = within(d * 0.92 - 0.005 + 0.007 * ((y / 0.075) % 1), z - SPINE + 0.62 * r, HEAD_AT + 0.10 - y, y - END + 0.2)
    # The mane: a ragged fin of hair from the brow to past the middle, higher over the neck.
    tall = np.interp(y, [HEAD_AT - 0.10, HEAD_AT + 0.15, HEAD_AT + 0.9, 0.0, 2.4, 3.6], [0.03, 0.19, 0.21, 0.12, 0.05, 0.0])
    shag = rough(np.stack([across * 0.5, y - (z - SPINE) * 0.8, z * 0.10], -1), 0.030, 200)
    ragged = tall * (0.78 + 0.30 * shag)
    height = z - SPINE - r
    lean = across - 0.35 * np.clip(height, 0, 1) * np.sin(y * 3.1)
    mane = within((np.abs(lean) - 0.032 - 0.010 * shag + 0.10 * np.clip(height, 0, 1)) * 0.9, (height - ragged) * 0.7, -height - 0.05, HEAD_AT - 0.06 - y, y - 3.5)
    # The head, like those on the doors at Urnes and on a dragon ship: long, narrow and curled at the lip.
    h = V(0, HEAD_AT, SPINE)
    q = p - h.astype(np.float32)
    skull = blend([
        ellipsoid(q, (0, -0.10, 0.030), (0.135, 0.200, 0.115)), ellipsoid(q, (0.085, 0.010, 0.010), (0.075, 0.130, 0.095)),
        limb(q, (0, -0.18, 0.055), (0, -0.52, 0.042), 0.098, 0.050), ellipsoid(q, (0, -0.560, 0.062), (0.052, 0.046, 0.044)),
        limb(q, (0.075, -0.300, 0.120), (0.112, -0.120, 0.150), 0.022, 0.034), limb(q, (0.112, -0.120, 0.150), (0.150, 0.060, 0.170), 0.034, 0.010)], 0.045)
    skull = carve(skull, ellipsoid(q, (0.030, -0.596, 0.082), (0.012, 0.020, 0.012)), 0.008)
    lower = blend([limb(q, (0.095, 0.010, -0.040), (0.024, -0.470, -0.030), 0.052, 0.028), limb(q, (0, -0.02, -0.055), (0, -0.500, -0.035), 0.060, 0.030)], 0.03)
    line = mouth_line(p)
    gape = within(np.abs(line + 0.010) - np.clip(0.07 * (HEAD_AT - 0.10 - y), 0, 0.022), y - HEAD_AT + 0.10)
    skull = carve(skull, np.maximum(gape, line - 0.016), 0.008)
    lower = carve(lower, gape, 0.006)
    skull = carve(skull, ellipsoid(p, EYE_AT + V(0.020, -0.012, 0), (0.028, 0.040, 0.022)), 0.014)
    head = blend([skull, lower], 0.004) - 0.0022 * np.abs(rough(p, 0.020, 201))
    # Whiskers and a beard of the same hair, and two swept-back horns.
    whisk = [tube(p, [h + V(0.090, -0.050, -0.045), h + V(0.140, 0.080, -0.120), h + V(0.130, 0.230, -0.150)], [0.026, 0.020, 0.004]),
             tube(p, [h + V(0.040, -0.300, -0.050), h + V(0.050, -0.270, -0.130), h + V(0.045, -0.200, -0.175)], [0.018, 0.014, 0.003]),
             tube(p, [h + V(0.046, -0.545, 0.075), h + V(0.110, -0.510, 0.090), h + V(0.165, -0.400, 0.050), h + V(0.170, -0.280, 0.070)], [0.011, 0.009, 0.007, 0.003])]
    hair = union(mane, *whisk[:2]) + 0.005 * shag
    horn = tube(p, [h + V(0.080, 0.000, 0.120), h + V(0.125, 0.130, 0.175), h + V(0.140, 0.290, 0.175), h + V(0.120, 0.420, 0.225)], [0.032, 0.026, 0.017, 0.003], 0.01)
    horn = horn + 0.0025 * np.sin(y * 170)
    top, bottom = [], []
    for i, back in enumerate((0.545, 0.500, 0.450, 0.395, 0.340, 0.285, 0.230, 0.180)):
        wide = np.interp(back, [0.18, 0.54], [0.078, 0.034])
        long = (0.075, 0.034, 0.030, 0.060, 0.032, 0.030, 0.028, 0.022)[i]
        root = 0.004 - 0.16 * (back - 0.10)
        top.append(limb(q, (wide, -back, root + 0.022), (wide * 0.98, -back + 0.016, root + 0.012 - long), 0.0135 if long > 0.05 else 0.0100, 0.0020))
        if i in (1, 2, 4, 5, 6):
            bottom.append(limb(q, (wide * 0.86, -back + 0.024, root - 0.036), (wide * 0.92, -back + 0.034, root + long * 0.5), 0.0095, 0.0020))
    maw = within(union(limb(q, (0, -0.10, -0.012), (0, -0.46, -0.030), 0.060, 0.026)), y - HEAD_AT + 0.08)
    tongue = tube(p, [h + V(0, -0.20, 0.005), h + V(0, -0.44, -0.006), h + V(0.0, -0.62, 0.012), h + V(0.038, -0.76, -0.012)], [0.020, 0.015, 0.0095, 0.004])
    scales = blend([body, head], 0.05)
    return {"scales": scales, "belly": belly, "hair": hair, "horn": union(horn, whisk[2]), "teeth": union(*top), "teeth_low": union(*bottom), "maw": maw, "tongue": tongue,
            "eye": ellipsoid(p, EYE_AT, (0.024, 0.032, 0.026))}


def worm_scales(p, n, c, grain):
    """Dark above, with interlaced bands like those on a rune stone."""
    y, z = p[:, 1], p[:, 2] - SPINE
    r = girth(y)
    angle = np.arctan2(z, np.abs(p[:, 0]))
    size = 0.030 + 0.020 * np.clip(r / 0.24, 0, 1)
    row = (y - HEAD_AT) / size
    turns = angle * r / size + 0.5 * (np.floor(row) % 2)
    edge = np.hypot((turns % 1) - 0.5, (row % 1) * 0.75)
    each = noise(np.stack([np.floor(turns) * 0.37, np.floor(row) * 0.53, np.sign(p[:, 0])], 1), 0.2, 202)
    on_body = step(HEAD_AT - 0.02, HEAD_AT + 0.14, y)
    tone = 1 + (0.20 * each - 0.55 * step(0.50, 0.72, edge)) * on_body + 0.20 * clouds(p, 0.12, 203)
    # Two bands that cross and cross again.
    a, b = np.sin(y * 4.2), np.sin(y * 4.2 + np.pi)
    height = np.clip(angle / (np.pi / 2), -1, 1)
    strands = np.minimum(np.abs(height - 0.36 - 0.34 * a), np.abs(height - 0.36 - 0.34 * b))
    band = step(0.115, 0.085, strands) * step(HEAD_AT + 0.30, HEAD_AT + 0.8, y) * step(4.3, 3.2, y)
    rim = step(0.030, 0.012, np.abs(strands - 0.115)) * step(HEAD_AT + 0.30, HEAD_AT + 0.8, y) * step(4.3, 3.2, y)
    base = c * tone[:, None]
    base = base * (1 - band[:, None] * 0.85) + np.array([0.145, 0.052, 0.022]) * tone[:, None] * band[:, None] * 0.85
    base = base * (1 - 0.75 * rim[:, None])
    under = step(-0.35, -0.60, z / np.maximum(r, 0.02))[:, None]
    return base * (1 - under) + np.array([0.30, 0.26, 0.17]) * tone[:, None] * under, -0.0012 * step(0.45, 0.70, edge) * on_body, 0.40 + 0.12 * each, 0.0, 1.0


def belly_plates(p, n, c, grain):
    line = (p[:, 1] / 0.075) % 1
    return c * (0.72 + 0.40 * line + 0.18 * clouds(p, 0.06, 204))[:, None], 0.0010 * line, 0.45, 0.0, 1.0


PAINTS.update(worm_scales=worm_scales, belly_plates=belly_plates, worm_eye=beast_eye(EYE_AT, 0.030, (0.75, 0.42, 0.05), 1.4, 0.24))


def frame():
    table = {"hips": (None, (0, -0.72, SPINE), (0, FRONT[0], SPINE), 0.20)}
    parent = "hips"
    for i in range(len(FRONT) - 1):
        table[f"neck_{i}"] = (parent, (0, FRONT[i], SPINE), (0, FRONT[i + 1], SPINE), 0.15)
        parent = f"neck_{i}"
    table["head"] = (parent, (0, FRONT[-1], SPINE), (0, HEAD_AT - 0.60, SPINE + 0.04), 0.10)
    table["jaw"] = ("head", (0, HEAD_AT - 0.02, SPINE - 0.03), (0, HEAD_AT - 0.52, SPINE - 0.035), 0.03)
    parent = "hips"
    for i in range(len(BACK) - 1):
        table[f"tail_{i}"] = (parent, (0, BACK[i], SPINE), (0, BACK[i + 1], SPINE), 0.15)
        parent = f"tail_{i}"
    return table


def fix(p, regions, names, distance):
    """Each length of the body follows its own bone and the next, by place along it alone."""
    y = p[:, 1]
    middles = {}
    for i, name in enumerate(names):
        if name == "hips":
            middles[name] = (FRONT[0] - 0.05, FRONT[0] + 0.10)
        elif name.startswith("neck"):
            k = int(name[5:])
            middles[name] = (FRONT[k + 1], FRONT[k])
        elif name.startswith("tail"):
            k = int(name[5:])
            middles[name] = (BACK[k], BACK[k + 1])
        else:
            middles[name] = (HEAD_AT - 9, FRONT[-1])
        low, high = middles[name]
        distance[:, i] = np.maximum(np.maximum(low - y, y - high), 0)
    jaw = (mouth_line(p) < -0.008) & (y < HEAD_AT - 0.05) & (regions == "scales") | np.isin(regions, ("teeth_low", "tongue")) | (regions == "maw") & (mouth_line(p) < 0.004)
    i = names.index("jaw")
    distance[~jaw, i] = 9.0
    for k, name in enumerate(names):
        if name != "jaw":
            distance[jaw, k] = 9.0


NECK, TAIL = len(FRONT) - 1, len(BACK) - 1


def coil(t, lift=1.0, sway=1.0, wave=0.0, bend=34.0):
    """Lies in loops with its neck raised. wave slides the loops along the body."""
    a = t * math.tau
    pose = {"hips_at": Vector((0, 0, 0))}
    # The neck climbs in an S: up from the ground, then level again behind the head.
    climb = (-10, -26, -28, -18, 6, 24, 28)
    for i in range(NECK):
        side = 9 * sway * math.sin(a - i * 0.7)
        pose[f"neck_{i}"] = turn(Z, side) @ turn(X, climb[i] * lift + 1.5 * math.sin(a - i * 0.5))
    pose["head"] = turn(X, 18 * lift + 3 * math.sin(a + 0.4)) @ turn(Z, -9 * sway * math.sin(a - 1.2))
    pose["jaw"] = turn(X, 5 + 3 * math.sin(2 * a))
    for i in range(TAIL):
        pose[f"tail_{i}"] = turn(Z, bend * math.sin(i * 0.72 + 0.4 - wave) + 1.5 * math.sin(a - i * 0.5))
    return pose


def slither(t, bend=25.0, lift=0.62):
    pose = coil(t, lift, 0.5, t * math.tau, bend)
    pose["hips"] = turn(Z, -11 * math.sin(t * math.tau + 0.5))
    pose["hips_at"] = Vector((0.10 * math.sin(t * math.tau), 0, 0))
    return pose


def strike():
    ready = coil(0)
    back = coil(0, 1.25)
    for i in range(3):
        back[f"neck_{i}"] = turn(X, -30)
    back["neck_5"], back["neck_6"], back["head"], back["jaw"] = turn(X, 34), turn(X, 34), turn(X, 26), turn(X, 18)
    out = coil(0, 0.0, 0.0)
    for i, up in enumerate((-10, -10, -3, 2, 6, 6, 2)):
        out[f"neck_{i}"] = turn(X, up)
    out["hips_at"], out["head"], out["jaw"] = Vector((0, -0.45, 0)), turn(X, -10), turn(X, 44)
    shut = dict(out, jaw=turn(X, 3), head=turn(X, 4))
    return sequence((0, ready), (0.36, back), (0.52, out), (0.62, shut), (0.72, shut), (1, ready))


def spit():
    """Rears as high as it can and spits a white venom that blinds."""
    ready = coil(0)
    up = coil(0.2, 1.35, 0.4)
    blow = coil(0.2, 1.05, 0.2)
    blow["head"], blow["jaw"], blow["neck_6"] = turn(X, 30), turn(X, 48), turn(X, 36)
    return sequence((0, ready), (0.35, up), (0.50, blow), (0.75, blow), (1, ready))


def flinch():
    ready = coil(0)
    hurt = coil(0.3, 0.9, 2.6)
    hurt["jaw"], hurt["head"] = turn(X, 30), turn(X, -6) @ turn(Z, 24)
    return sequence((0, ready), (0.3, hurt), (1, ready))


def fall():
    ready = coil(0)
    writhe = coil(0.3, 1.15, 3.0, 1.2, 34)
    writhe["jaw"] = turn(X, 36)
    down = coil(0, 0.0, 0.0, 0.9, 30)
    for i in range(NECK):
        down[f"neck_{i}"] = turn(Z, (14, 18, 12, -6, -18, -20, -12)[i])
    down["head"], down["jaw"] = turn(Y, 62) @ turn(Z, -6), turn(X, 22)
    return sequence((0, ready), (0.38, writhe), (0.82, down), (1, down))


SERPENTS = {
    "lindworm": Beast(lindworm, frame(), {
        "idle-loop": (4.4, coil), "walk-loop": (1.8, slither), "run-loop": (0.9, lambda t: slither(t, 31, 0.45)), "strike": (0.9, strike()), "call": (1.8, spit()), "hit": (0.5, flinch()), "fall": (1.4, fall())},
        ((-0.40, 0.40), (HEAD_AT - 0.82, END + 0.04), (-0.03, 0.78)),
        {"scales": (0.036, 0.046, 0.034), "belly": (0.300, 0.255, 0.165), "hair": (0.150, 0.070, 0.026), "horn": (0.300, 0.250, 0.170), "teeth": (0.55, 0.46, 0.30), "teeth_low": (0.55, 0.46, 0.30),
         "maw": (0.130, 0.022, 0.024), "tongue": (0.060, 0.010, 0.022), "eye": (0, 0, 0)},
        {"scales": "worm_scales", "belly": "belly_plates", "hair": "horsehair", "horn": "horn", "teeth": "fang", "teeth_low": "fang", "maw": "wet_mouth", "tongue": "wet_mouth", "eye": "worm_eye"},
        fix=fix, loose=0.055, voxel=0.010, triangles=26000, held={"teeth": ("head",), "tongue": ("jaw",), "teeth_low": ("jaw",), "maw": ("jaw",)},
        detail=lambda p: np.clip((HEAD_AT + 0.25 - p[:, 1]) * 5, 0, 1)),
}

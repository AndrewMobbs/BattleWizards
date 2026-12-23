"""The horse: measurements, rounded shapes, coats and tack.

Metres, Z up, facing -Y. A riding horse stands 1.5 m at the withers, which was
a good size for the 16th century. Bodies mirror, so `p` has x >= 0. `across` is
the true x, for the mane, which falls to one side.
"""

import sys
from pathlib import Path

import numpy as np

sys.path.append(str(Path(__file__).resolve().parents[1] / "human"))
from body import blend, ellipsoid, limb  # noqa: E402
from paint import PAINTS, clouds, noise, step  # noqa: E402
from squad import Look, box, union, within  # noqa: E402

ELBOW = np.array([0.145, -0.30, 0.92])
KNEE = np.array([0.140, -0.355, 0.50])
FETLOCK = np.array([0.140, -0.365, 0.165])
TOE = np.array([0.140, -0.445, 0.02])
SHOULDER = np.array([0.130, -0.44, 1.16])
HIP = np.array([0.125, 0.50, 1.18])
STIFLE = np.array([0.165, 0.36, 0.90])
HOCK = np.array([0.140, 0.68, 0.565])
HIND_FETLOCK = np.array([0.140, 0.625, 0.165])
HIND_TOE = np.array([0.140, 0.545, 0.02])
WITHERS = np.array([0.0, -0.30, 1.43])
NECK_BASE = np.array([0.0, -0.50, 1.20])
NECK_MIDDLE = np.array([0.0, -0.71, 1.52])
CREST = np.array([0.0, -0.64, 1.675])
POLL = np.array([0.0, -0.93, 1.75])
MUZZLE = np.array([0.0, -1.30, 1.37])
DOCK = np.array([0.0, 0.79, 1.36])
EYE = np.array([0.078, -1.068, 1.690])


def narrow(p, amount):
    return p * np.array([amount, 1, 1], np.float32)


def slab(p, point, normal, half):
    """Distance outside a flat slice through a point."""
    normal = np.asarray(normal, float) / np.linalg.norm(normal)
    return np.abs((p - np.asarray(point, np.float32)) @ normal.astype(np.float32)) - half


def parts(p, across, heavy):
    """heavy is 0 for a riding horse and 1 for a draught horse."""
    h = heavy
    trunk = blend([
        ellipsoid(p, (0, -0.30, 1.13), (0.235 + 0.05 * h, 0.34, 0.325 + 0.03 * h)),
        ellipsoid(p, (0, 0.08, 1.12), (0.275 + 0.05 * h, 0.44, 0.285 + 0.04 * h)),
        ellipsoid(p, (0, 0.50, 1.18), (0.245 + 0.05 * h, 0.31, 0.275 + 0.02 * h)),
        ellipsoid(p, (0.10, 0.52, 1.24), (0.14 + 0.03 * h, 0.24, 0.19)),
        ellipsoid(p, (0.10, -0.42, 1.12), (0.125 + 0.03 * h, 0.17, 0.24)),
        ellipsoid(p, (0.07, -0.60, 1.10), (0.09 + 0.02 * h, 0.08, 0.13)),
        limb(p, WITHERS, (0, 0.02, 1.355), 0.065, 0.055),
        limb(p, (0, 0.02, 1.35), (0, 0.42, 1.40), 0.055, 0.06),
        limb(p, (0, 0.62, 1.40), DOCK, 0.07, 0.045),
    ], 0.07)
    q = narrow(p, 1.45 - 0.2 * h)
    neck = blend([
        limb(q, NECK_BASE + (0, 0.10, 0.02), NECK_MIDDLE, 0.255 + 0.03 * h, 0.165 + 0.035 * h),
        limb(q, NECK_MIDDLE, POLL + (0, -0.01, -0.03), 0.165 + 0.035 * h, 0.108 + 0.01 * h),
        limb(q, WITHERS + (0, -0.02, 0), CREST + (0, 0, -0.055), 0.080, 0.070),
        limb(q, CREST + (0, 0, -0.055), POLL + (0, 0.03, -0.02), 0.070, 0.060),
    ], 0.06) * 0.8

    head = blend([
        ellipsoid(p, (0, -1.005, 1.725), (0.088, 0.115, 0.095)),
        ellipsoid(p, (0.040, -1.045, 1.625), (0.040, 0.105, 0.105)),
        limb(narrow(p, 1.15), (0, -1.06, 1.695), (0, -1.265, 1.445), 0.083, 0.060),
        limb(narrow(p, 1.25), (0, -1.09, 1.57), (0, -1.24, 1.385), 0.058, 0.038),
        ellipsoid(p, MUZZLE + (0, 0.012, 0.022), (0.060, 0.066, 0.062)),
        ellipsoid(p, MUZZLE + (0, 0.050, -0.032), (0.038, 0.036, 0.028)),
        ellipsoid(p, EYE + (-0.014, 0.004, 0.012), (0.026, 0.040, 0.026)),
    ], 0.030)
    nostril = ellipsoid(p, MUZZLE + (0.047, -0.035, 0.050), (0.013, 0.017, 0.022))
    head = -blend([-head, nostril], 0.012)
    mouth = np.maximum(slab(p, MUZZLE + (0, 0, -0.012), (0, 0.55, 1), 0.0025), p[..., 1] + 1.20)
    head = np.maximum(head, -np.maximum(mouth, -head - 0.012))
    ear_line = limb(narrow(p, 1.0), (0.052, -0.950, 1.795), (0.066, -0.965, 1.945), 0.034, 0.006)
    hollow = limb(p, (0.066, -0.995, 1.83), (0.072, -0.990, 1.93), 0.020, 0.004)
    ear = -blend([-ear_line, hollow], 0.008)
    head = blend([head, ear], 0.012)

    t = 1 + 0.28 * h
    fore = blend([
        limb(p, SHOULDER, ELBOW, 0.125, 0.095 * t),
        limb(p, ELBOW, KNEE, 0.082 * t, 0.048 * t),
        ellipsoid(p, KNEE, np.array([0.049, 0.053, 0.068]) * t),
        limb(p, KNEE, FETLOCK, 0.036 * t, 0.032 * t),
        ellipsoid(p, FETLOCK + (0, 0.008, 0), np.array([0.040, 0.046, 0.045]) * t),
        limb(p, FETLOCK, TOE + (0, 0.025, 0.07), 0.034 * t, 0.040 * t),
    ], 0.030)
    hind = blend([
        ellipsoid(p, (0.125, 0.50, 1.02), (0.112 + 0.03 * h, 0.215, 0.27)),
        ellipsoid(p, STIFLE + (-0.02, 0.04, 0.02), (0.085, 0.10, 0.13)),
        limb(p, STIFLE + (-0.01, 0.07, -0.02), HOCK + (0, -0.02, 0.05), 0.098 * t, 0.046 * t),
        limb(p, HOCK + (0, 0.022, 0.035), STIFLE + (-0.01, 0.16, 0.06), 0.026 * t, 0.060 * t),
        ellipsoid(p, HOCK, np.array([0.044, 0.060, 0.070]) * t),
        limb(p, HOCK, HIND_FETLOCK, 0.040 * t, 0.034 * t),
        ellipsoid(p, HIND_FETLOCK + (0, 0.008, 0), np.array([0.041, 0.047, 0.045]) * t),
        limb(p, HIND_FETLOCK, HIND_TOE + (0, 0.025, 0.07), 0.035 * t, 0.040 * t),
    ], 0.030)

    def hoof(toe):
        r = 0.066 * (1 + 0.32 * h)
        d = limb(p, toe + (0, 0.022, 0.085), toe + (0, 0.004, -0.03), r * 0.72, r * 1.12)
        return within(d, 0.002 - p[..., 2], p[..., 2] - 0.082 + (p[..., 1] - toe[1]) * 0.22)
    hooves = union(hoof(TOE), hoof(HIND_TOE))

    coat = blend([trunk, neck], 0.09)
    coat = blend([coat, head], 0.035)
    coat = blend([coat, fore, hind], 0.05)
    coat = np.maximum(coat, 0.060 - p[..., 2])

    eye = ellipsoid(p, EYE, (0.0145, 0.0215, 0.0175))
    lid = np.maximum(ellipsoid(p, EYE, (0.0185, 0.0265, 0.0225)), EYE[2] + 0.006 - p[..., 2] - (p[..., 1] - EYE[1]) * 0.35)
    coat = np.minimum(coat, lid)

    # The mane is a ridge along the crest and a ragged fall over the right side.
    crest = union(limb(p, WITHERS + (0, -0.06, 0.055), CREST + (0, 0, 0.012), 0.022, 0.030),
                  limb(p, CREST + (0, 0, 0.012), POLL + (0, 0.035, 0.080), 0.030, 0.028))
    along = (POLL - WITHERS) / np.linalg.norm(POLL - WITHERS)
    s = (p - WITHERS) @ along.astype(np.float32)
    down = np.array([0, along[2], -along[1]]) * -1
    depth = (p - (WITHERS + (0, -0.06, 0.055))) @ down.astype(np.float32)
    ragged = 0.20 + 0.035 * np.sin(s * 47) + 0.02 * np.sin(s * 113)
    locks = 0.006 * np.sin(s * 95 + depth * 9)
    fall = within(neck - 0.020 - locks, across - 0.0, depth - ragged, -depth - 0.12, s - 0.72, 0.03 - s)
    forelock = limb(narrow(p, 0.8), (0, -0.985, 1.835), (0, -1.105, 1.715), 0.036, 0.008)
    tail = blend([
        limb(p, DOCK, (0, 0.89, 1.24), 0.040, 0.052),
        limb(p, (0, 0.89, 1.24), (0, 0.93, 0.85), 0.055, 0.075),
        limb(p, (0, 0.93, 0.85), (0, 0.90, 0.48), 0.072, 0.018),
    ], 0.04)
    tail = tail + 0.006 * np.sin(np.arctan2(p[..., 0], p[..., 1] - 0.91) * 9 + p[..., 2] * 8)
    hair = union(blend([crest, fall], 0.012), forelock, tail)
    if h > 0.5:
        feather = union(
            limb(p, FETLOCK + (0, 0.018, 0.11), TOE + (0, 0.045, 0.045), 0.040, 0.092),
            limb(p, HIND_FETLOCK + (0, 0.018, 0.11), HIND_TOE + (0, 0.045, 0.045), 0.042, 0.092))
        turn = np.arctan2(p[..., 0] - 0.14, np.where(p[..., 1] < 0.1, p[..., 1] + 0.38, p[..., 1] - 0.61))
        hair = union(hair, within(feather + 0.005 * np.sin(turn * 12), 0.030 - p[..., 2] - 0.012 * np.sin(turn * 7)))
    region = {"coat": coat, "hair": hair, "hoof": hooves, "eye": eye}
    return region, trunk, neck, head


def strap(surface, cut, thick=0.009):
    return np.maximum(surface - thick, cut)


def bridle(p, head):
    """Noseband, cheek straps, browband and headstall, with a bit ring."""
    cheek = limb(p, (0.09, -0.965, 1.76), (0.07, -1.175, 1.475), 0.012, 0.012)
    return union(
        strap(head, slab(p, (0, -1.175, 1.50), (0, 0.72, 0.62), 0.011)),
        strap(head, np.maximum(cheek - 0.002, -1.0), 0.008),
        strap(head, np.maximum(slab(p, (0, -1.030, 1.775), (0, 0.30, 1.0), 0.010), p[..., 1] + 0.985), 0.009),
        within(strap(head, slab(p, (0, -0.945, 1.76), (0, 1.0, 0.22), 0.011)), 1.55 - p[..., 2]))


def riding(p, across):
    """A saddled hackney, for a merchant or a gentlewoman."""
    region, trunk, neck, head = parts(p, across, 0.0)
    y, z = p[..., 1], p[..., 2]
    edge = np.maximum(np.maximum(-0.24 - y, y - 0.42), 0.98 - z + 0.05 * np.clip((y - 0.1) * 2, 0, 1))
    region["cloth"] = np.maximum(trunk - 0.016, edge)
    region["trim"] = np.maximum(trunk - 0.021, np.maximum(edge, -edge - 0.022))
    seat = blend([
        ellipsoid(p, (0, 0.04, 1.425), (0.150, 0.215, 0.050)),
        limb(p, (0, -0.155, 1.46), (0, -0.175, 1.565), 0.045, 0.026),
        limb(p, (0.0, 0.235, 1.44), (0.0, 0.265, 1.535), 0.055, 0.030),
        limb(p, (0.0, 0.245, 1.50), (0.13, 0.215, 1.455), 0.036, 0.026),
        limb(p, (0.0, -0.165, 1.50), (0.11, -0.150, 1.44), 0.032, 0.024),
    ], 0.035)
    flap = within(trunk - 0.032, slab(p, (0, 0.03, 0), (0, 1, 0), 0.155 - 0.10 * np.clip(1.25 - z, 0, 1)), 1.08 - z)
    girth = np.maximum(strap(trunk, slab(p, (0, -0.02, 0), (0, 1, 0), 0.036), 0.020), z - 1.15)
    leathers = limb(p, (0.292, 0.0, 1.22), (0.318, 0.0, 0.93), 0.012, 0.012)
    region["saddle"] = blend([seat, flap], 0.015)
    # The reins hang free from the bit, then lie along the neck to the pommel.
    line = slab(p, (0, -0.85, 1.455), (0, -0.16, 1), 0.010)
    reins = union(limb(p, (0.066, -1.200, 1.452), (0.098, -0.84, 1.457), 0.0095, 0.0095),
                  strap(region["coat"], np.maximum(line, np.maximum(-0.86 - y, y + 0.27)), 0.011),
                  limb(p, (0.060, -0.29, 1.540), (0.0, -0.19, 1.565), 0.0095, 0.0095))
    breast = strap(region["coat"], np.maximum(slab(p, (0, -0.60, 1.14), (0, 0.22, 1.0), 0.018), y + 0.22), 0.012)
    region["leather"] = union(girth, leathers, bridle(p, head), reins, breast)
    q = p - np.array([0.322, 0.0, 0.865], np.float32)
    iron = np.abs(np.hypot(q[..., 1], np.maximum(np.abs(q[..., 2]) - 0.012, 0)) - 0.055) - 0.009
    region["metal"] = union(np.maximum(iron, np.abs(q[..., 0]) - 0.016),
                            ellipsoid(p, (0.066, -1.200, 1.455), (0.012, 0.021, 0.021)))
    return region


def draught(p, across):
    """A heavy horse in a padded collar and cart harness."""
    region, trunk, neck, head = parts(p, across, 1.0)
    y, z = p[..., 1], p[..., 2]
    both = blend([trunk, neck], 0.09)
    axis = np.array([0, -0.86, 0.51])
    both = np.minimum(both, region["coat"])
    ring = slab(p, (0, -0.50, 1.25), axis, 0.055)
    collar = blend([np.maximum(both - 0.060, ring) - 0.012, np.maximum(both - 0.045, ring + 0.01)], 0.02)
    collar = np.maximum(collar, -(both - 0.004))
    region["collar"] = collar
    hames = np.maximum(np.abs(both - 0.082) - 0.013, slab(p, (0, -0.505, 1.252), axis, 0.016))
    region["wood"] = union(hames, limb(p, (0.028, -0.345, 1.590), (0.066, -0.340, 1.700), 0.020, 0.013))
    pad = within(trunk - 0.040, slab(p, (0, -0.02, 0), (0, 1, 0), 0.075), 1.32 - z)
    band = strap(trunk, slab(p, (0, -0.02, 0), (0, 1, 0), 0.026), 0.016)
    haunch = region["coat"]
    breeching = np.maximum(strap(haunch, slab(p, (0, 0, 1.13), (0, 0, 1), 0.026), 0.016), 0.05 - y)
    hanger = np.maximum(strap(haunch, slab(p, (0, 0.50, 0), (0, 1, 0.12), 0.017), 0.015), 1.12 - z)
    spine = np.maximum(strap(trunk, np.abs(p[..., 0]) - 0.020, 0.015), np.maximum(-0.02 - y, y - 0.60))
    trace = limb(p, (0.325, -0.52, 1.10), (0.350, 0.0, 1.09), 0.014, 0.014)
    region["leather"] = union(pad, band, breeching, hanger, spine, trace, bridle(p, head))
    region["metal"] = union(
        ellipsoid(p, (0.066, -1.200, 1.455), (0.012, 0.021, 0.021)),
        ellipsoid(p, (0.322, -0.53, 1.10), (0.024, 0.026, 0.026)),
        ellipsoid(p, (0.352, 0.0, 1.10), (0.016, 0.026, 0.026)))
    return region


def mare(p, across):
    """Unsaddled, in a rope halter."""
    region, trunk, neck, head = parts(p, across, 0.25)
    region["rope"] = bridle(p, head)
    return region


# --- Coats -------------------------------------------------------------------

def coat(p, n, c, grain):
    """Short, glossy hair that lies towards the tail."""
    lie = noise(p, (0.004, 0.030, 0.012), 60)
    bloom = clouds(p, 0.12, 61)
    tone = 1 + 0.10 * lie + 0.16 * bloom + 0.22 * np.clip(n[:, 2], -1, 1)
    return dark_points(p, c * tone[:, None]), 0.0003 * lie, 0.52 + 0.05 * lie, -0.12, 1.0


def dark_points(p, c, strength=0.93):
    """The black lower legs and dark muzzle of a bay."""
    low = step(0.66, 0.42, p[:, 2] + 0.05 * clouds(p, 0.06, 62))
    muzzle = step(0.17, 0.05, np.linalg.norm(p * (0.6, 1, 1) - MUZZLE, axis=1))
    amount = np.maximum(low, 0.9 * muzzle)[:, None] * strength
    return c * (1 - amount) + np.array([0.012, 0.010, 0.009]) * amount


def dapple(p, n, c, grain):
    """A grey, dappled over the quarters and darker at the knees and muzzle."""
    lie = noise(p, (0.004, 0.030, 0.012), 63)
    spots = step(-0.35, 0.75, clouds(p, 0.050, 64, 2))
    where = step(0.55, 0.95, p[:, 2]) * step(-1.05, -0.45, p[:, 1])
    tone = 0.58 + 0.34 * spots * where + 0.14 * (1 - where) + 0.10 * clouds(p, 0.25, 69) + 0.07 * lie + 0.10 * np.clip(n[:, 2], -1, 1)
    c = c * tone[:, None]
    joints = np.exp(-((p[:, 2] - 0.52) / 0.14) ** 2)
    muzzle = step(0.17, 0.04, np.linalg.norm(p * (0.6, 1, 1) - MUZZLE, axis=1))
    dark = np.maximum(0.65 * joints, 0.8 * muzzle)[:, None]
    return c * (1 - dark) + np.array([0.045, 0.043, 0.045]) * dark, 0.0003 * lie, 0.60, -0.15, 1.0


def blazed(p, n, c, grain):
    """A chestnut with a white blaze and socks."""
    lie = noise(p, (0.004, 0.030, 0.012), 65)
    c = c * (1 + 0.10 * lie + 0.18 * clouds(p, 0.12, 66) + 0.22 * np.clip(n[:, 2], -1, 1))[:, None]
    front = step(0.25, 0.6, -n[:, 1] * 0.75 + n[:, 2] * 0.66)
    blaze = step(0.030, 0.020, np.abs(p[:, 0]) + 0.010 * clouds(p, 0.04, 67)) * front * step(-1.02, -1.06, p[:, 1])
    socks = step(0.30, 0.25, p[:, 2] + 0.03 * clouds(p, 0.04, 68)) * (p[:, 1] > 0)
    white = np.maximum(blaze, socks)[:, None]
    c = c * (1 - white) + np.array([0.62, 0.58, 0.52]) * white
    lips = step(0.085, 0.045, np.linalg.norm(p * (0.7, 1, 1) - MUZZLE + (0, 0, 0.02), axis=1))[:, None] * 0.7
    return c * (1 - lips) + np.array([0.16, 0.10, 0.085]) * lips, 0.0003 * lie, 0.50, -0.12, 1.0


def horsehair(p, n, c, grain):
    strand = noise(p, (0.004, 0.004, 0.09), 70)
    lock = clouds(p, (0.016, 0.016, 0.15), 71)
    return c * (1 + 0.40 * strand + 0.35 * lock)[:, None], 0.0010 * strand + 0.0020 * lock, 0.58, -0.05, 1.0


def horn(p, n, c, grain):
    ring = np.sin(p[:, 2] * 2 * np.pi / 0.009 + noise(p, 0.02, 72))
    return c * (1 + 0.12 * ring + 0.2 * clouds(p, 0.03, 73))[:, None], 0.0004 * ring, 0.55, 0.0, 1.0


def horse_eye(p, n, c, grain):
    ring = np.linalg.norm((np.abs(p) * (1, 0, 0) + p * (0, 1, 1)) - EYE - (0.0145, 0, 0), axis=1)
    colour = np.where((ring < 0.015)[:, None], np.array([0.030, 0.014, 0.007]), np.array([0.045, 0.028, 0.020]))
    return np.where((ring < 0.007)[:, None], 0.003, colour), 0.0, 0.06, 0.0, 1.0


PAINTS.update(coat=coat, dapple=dapple, blazed=blazed, horsehair=horsehair, horn=horn, horse_eye=horse_eye)
COMMON = {"hair": "horsehair", "hoof": "horn", "eye": "horse_eye", "rope": "rope", "collar": "leather", "wood": "bone",
          "saddle": "leather", "leather": "leather", "metal": "iron", "trim": "gold", "cloth": "wool"}

STABLE = {
    "riding": Look(riding, {
        "coat": (0.100, 0.038, 0.017), "hair": (0.014, 0.011, 0.010), "hoof": (0.075, 0.060, 0.048), "eye": (0, 0, 0),
        "cloth": (0.045, 0.075, 0.125), "trim": (0.34, 0.22, 0.07), "saddle": (0.120, 0.048, 0.020),
        "leather": (0.045, 0.022, 0.012), "metal": (0.30, 0.29, 0.27)}, substances={**COMMON, "coat": "coat"}),
    "draught": Look(draught, {
        "coat": (0.36, 0.355, 0.345), "hair": (0.26, 0.25, 0.235), "hoof": (0.090, 0.075, 0.060), "eye": (0, 0, 0),
        "collar": (0.095, 0.040, 0.018), "wood": (0.24, 0.13, 0.055), "leather": (0.040, 0.021, 0.012),
        "metal": (0.28, 0.24, 0.16)}, substances={**COMMON, "coat": "dapple"}),
    "mare": Look(mare, {
        "coat": (0.150, 0.052, 0.020), "hair": (0.165, 0.075, 0.032), "hoof": (0.20, 0.155, 0.110), "eye": (0, 0, 0),
        "rope": (0.32, 0.25, 0.15)}, substances={**COMMON, "coat": "blazed"}),
}


def shapes(p, name):
    across = p[..., 0]
    p = np.concatenate([np.abs(across)[..., None], p[..., 1:]], -1)
    return STABLE[name].shapes(p, across)

"""Ordinary people: one man, one woman and one child, from which the game makes everybody.

Whatever could be dyed is painted plain, and the game gives it a colour for each
person, as it does their hair and skin. What they wear on their heads is made apart
from them, in headgear(), so that the same three models can be a whole town. See
squad.py for how the shapes work.
"""

import numpy as np

from body import ARM, ELBOW, HIP, KNEE, SHOULDER, WRIST, blend, body, ellipsoid, limb, skirt
from squad import Look, along_arm, box, shoes, union, with_x, within

# What anything that gets its colour in the game is painted here. See figure_painted.gdshaderinc.
PLAIN = (0.40, 0.40, 0.40)


def husbandman(p, across):
    """A working man in a laced jerkin over his shirt, with the sleeves rolled up."""
    b = body(p, girth=0.004, shoulders=0.004, jaw=0.003, nose=0.003, brow=0.002)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    # A jerkin without sleeves, open at the throat, with skirts to the thigh.
    jerkin = blend([b.torso - 0.012, skirt(p, 1.05, 0.70, 0.136, 0.205, 0.045)], 0.03)
    throat = np.where(y < 0.0, 1.335 + 2.2 * x - z, 1.0)
    jerkin = within(jerkin, z - 1.478 + 0.10 * np.clip(0.09 - x, 0, 1), -throat, 0.72 + 0.006 * np.sin(9 * angle) - z, x - 0.195)
    laces = union(*[limb(p, (0.0, -0.126 + 0.006 * i, 1.335 - 0.040 * i), (0.022, -0.123 + 0.006 * i, 1.350 - 0.040 * i), 0.0042, 0.0042) for i in range(4)])
    # The shirt is full in the arm, and turned back above the elbow.
    shirt = within(b.torso - 0.006, z - 1.492, 1.20 - z)
    sleeve = blend([along_arm(p, 0.02, 1.0, 0.066, 0.064), b.upper_arm - 0.012], 0.02)
    sleeve = sleeve + 0.0035 * np.sin(60 * (p @ ARM) + 6 * y)
    sleeve = within(sleeve, (p - (ELBOW + ARM * 0.030)) @ ARM)
    roll = within(limb(p, ELBOW - ARM * 0.005, ELBOW + ARM * 0.030, 0.064, 0.060), (p - (ELBOW + ARM * 0.036)) @ ARM)
    collar = within(limb(p, (0, 0.018, 1.445), (0, 0.012, 1.500), 0.078, 0.070), z - 1.492, np.where(y < 0, 0.010 + 0.6 * np.clip(1.49 - z, 0, 1) - x, -1.0))
    # Woollen hose, baggy at the knee, tucked into ankle shoes.
    hose = within(b.legs - 0.010 + 0.0035 * np.sin(70 * z + 9 * angle) * np.clip((0.62 - z) * 5, 0, 1), z - 1.0, 0.075 - z)
    belt = skirt(p, 1.045, 1.010, 0.152, 0.154, 0.0)
    pouch = box(signed, (0.120, -0.128, 0.955), (0.045, 0.028, 0.055), 0.020)
    knife = limb(signed, (-0.150, -0.110, 1.015), (-0.160, -0.120, 0.880), 0.013, 0.008)
    hair = blend([b.hair, limb(p, (0.066, 0.040, 1.640), (0.062, 0.052, 1.545), 0.030, 0.026)], 0.02) + 0.0025 * np.sin(150 * x + 30 * z)
    return {
        "skin": union(b.head, b.hand, b.forearm, within(b.torso, 1.28 - z)), "eye": b.eye, "hair": hair, "cloth": jerkin, "hose": hose,
        "linen": union(shirt, sleeve, roll, collar), "leather": union(belt, pouch, knife, laces, shoes(p)),
    }


def goodwife(p, across):
    """A woman in a laced kirtle and an apron, with her hair pinned up."""
    b = body(p, girth=-0.004, shoulders=-0.008, hips=0.016, bust=0.006, jaw=-0.008, nose=-0.001, brow=-0.002)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    # The kirtle is laced to the waist, and full to the ankle.
    skirts = skirt(p, 1.09, 0.09, 0.118, 0.262, 0.050) + 0.0035 * np.sin(31 * angle) * np.clip((1.02 - z) * 4, 0, 1)
    kirtle = blend([b.torso - 0.008, skirts], 0.03)
    neckline = np.where(y < 0.02, 1.315 + 0.35 * np.clip(x - 0.050, 0, 1) - z, 1.0)
    kirtle = within(kirtle, z - 1.482, np.where(y < 0.03, 0.100 - x - 0.35 * np.clip(1.40 - z, 0, 1) - np.where(z < 1.33, 1.0, 0.0), z - 1.440), -neckline, 0.10 - z)
    lacing = union(*[limb(p, (0, -0.135 + 0.012 * i, 1.290 - 0.036 * i), (0.020, -0.131 + 0.012 * i, 1.306 - 0.036 * i), 0.0040, 0.0040) for i in range(6)])
    smock = within(b.torso - 0.004, z - np.where(y < 0.02, 1.400 + 0.95 * np.clip(x - 0.030, 0, 1), 1.478), 1.25 - z)
    sleeve = blend([along_arm(p, 0.0, 1.0, 0.056, 0.056), limb(p, ELBOW, WRIST - ARM * 0.060, 0.056, 0.050)], 0.02)
    sleeve = within(sleeve + 0.003 * np.sin(65 * (p @ ARM) + 7 * y), (p - (WRIST - ARM * 0.075)) @ ARM)
    # The apron hangs from a tape round the waist.
    apron = within(kirtle - 0.007, y + 0.02, x - 0.120 - 0.10 * np.clip(1.02 - z, 0, 1), z - 1.045, 0.27 - z)
    tape = within(skirt(p, 1.052, 1.030, 0.136, 0.137, 0.0), z - 1.052)
    keys = union(limb(signed, (-0.128, -0.100, 1.03), (-0.150, -0.130, 0.905), 0.005, 0.005), box(signed, (-0.153, -0.134, 0.880), (0.014, 0.008, 0.032), 0.005))
    # Parted in the middle, and coiled in a knot behind.
    hair = blend([b.hair - 0.002, limb(p, (0.012, -0.062, 1.738), (0.078, -0.026, 1.665), 0.017, 0.019),
                  limb(p, (0.078, -0.026, 1.665), (0.078, 0.030, 1.610), 0.017, 0.020),
                  ellipsoid(p, (0, 0.124, 1.650), (0.052, 0.040, 0.048))], 0.015) + 0.0022 * np.sin(150 * x + 40 * z)
    return {
        "skin": union(b.head, b.hand, b.forearm, within(b.torso, 1.28 - z)), "eye": b.eye, "hair": hair, "cloth": union(kirtle),
        "hose": apron, "linen": union(smock, sleeve, tape), "leather": union(shoes(p), lacing, keys),
    }


CHILD_HEAD = 1.24


def child(p, across):
    """A boy or a girl of eight or so, in a coat to the shin. Children's heads are large for their size."""
    look = VILLAGERS["child"]
    b = body(p, girth=0.004, shoulders=-0.016, jaw=-0.006, brow=-0.003)
    top = body(look.face(p), jaw=-0.010, nose=-0.006, brow=-0.004)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    angle = np.arctan2(y - 0.01, across)
    coat = blend([b.torso - 0.012, skirt(p, 1.10, 0.40, 0.128, 0.240, 0.050)], 0.03)
    coat = within(coat, z - 1.440, 0.42 + 0.006 * np.sin(8 * angle) - z)
    sleeve = blend([b.upper_arm - 0.013, limb(p, ELBOW, WRIST - ARM * 0.020, 0.054, 0.050)], 0.03)
    sleeve = within(sleeve + 0.003 * np.sin(60 * (p @ ARM) + 7 * y), (p - (WRIST - ARM * 0.040)) @ ARM)
    collar = within(limb(p, (0, 0.018, 1.420), (0, 0.012, 1.480), 0.092, 0.084), z - 1.470)
    cord = skirt(p, 1.050, 1.030, 0.158, 0.159, 0.0)
    hose = within(b.legs - 0.012 + 0.003 * np.sin(70 * z + 9 * angle), z - 1.0, 0.075 - z)
    q = look.face(p)
    hair = blend([top.hair - 0.003, limb(q, (0.070, 0.020, 1.66), (0.078, 0.022, 1.560), 0.026, 0.026),
                  limb(q, (0.035, 0.070, 1.66), (0.045, 0.078, 1.545), 0.046, 0.038),
                  limb(q, (0.010, -0.070, 1.748), (0.062, -0.050, 1.700), 0.016, 0.018)], 0.018)
    hair = (hair + 0.003 * np.sin(140 * q[..., 0] + 26 * q[..., 2])) * CHILD_HEAD
    return {
        "skin": union(top.head * CHILD_HEAD, b.hand, b.forearm), "eye": top.eye * CHILD_HEAD, "hair": hair,
        "cloth": union(coat, sleeve), "hose": hose, "linen": collar, "leather": union(cord, shoes(p)),
    }


SKIN = (0.400, 0.262, 0.205)
COLOURS = {"skin": SKIN, "hair": PLAIN, "cloth": PLAIN, "hose": PLAIN, "linen": (0.400, 0.375, 0.325), "leather": (0.085, 0.050, 0.030)}
# Which channel of the third texture says how much each region takes its own colour.
DYES = {"cloth": 0, "hose": 1, "hair": 2, "skin": 3}
BROWS = (0.130, 0.080, 0.050)

VILLAGERS = {
    "husbandman": Look(husbandman, COLOURS, ("cloth",), brows=BROWS, dyes=DYES, man=1.0),
    "goodwife": Look(goodwife, COLOURS, ("cloth", "hose"), brows=BROWS, dyes=DYES, woman=0.8),
    "child": Look(child, COLOURS, ("cloth",), brows=BROWS, dyes=DYES, head=CHILD_HEAD),
}


# --- What they wear on their heads -------------------------------------------

def _wound(p):
    """Straw plait, sewn round and round."""
    return 0.0014 * np.sin(np.hypot(p[..., 0], p[..., 1] - 0.02) * 520 + p[..., 2] * 300)


def straw_hat(p, across):
    z, y = p[..., 2], p[..., 1]
    out = np.hypot(across, (y - 0.020) * 0.96)
    level = z - 1.722 - 0.05 * across + 0.05 * (y - 0.02)
    crown = blend([within(ellipsoid(p, (0, 0.022, 1.715), (0.114, 0.126, 0.108)), -level)], 0.01)
    brim = within(np.abs(level + 0.55 * np.clip(out - 0.12, 0, 1) ** 1.5) * 0.9 - 0.0055, out - 0.255 + 0.006 * np.sin(7 * np.arctan2(y, across)), 0.085 - out)
    return blend([crown, brim], 0.012) + _wound(p)


def felt_hat(p, across):
    z, y = p[..., 2], p[..., 1]
    out = np.hypot(across, (y - 0.020) * 0.94)
    level = z - 1.722 - 0.08 * across + 0.10 * (y - 0.02)
    crown = within(ellipsoid(p, (0.004, 0.024, 1.722), (0.110, 0.122, 0.104)), -level)
    crown = crown + 0.012 * np.exp(-(across / 0.028) ** 2) * np.clip((level - 0.06) * 30, 0, 1)
    brim = within(np.abs(level + 0.20 * np.clip(out - 0.11, 0, 1) - 0.010 * np.sin(2 * np.arctan2(y, across) + 1.0) * np.clip((out - 0.1) * 10, 0, 1)) * 0.9 - 0.006, out - 0.185, 0.085 - out)
    return blend([crown, brim], 0.014)


def cap(p, across):
    """Knitted and felted, with a rolled edge."""
    z, y = p[..., 2], p[..., 1]
    level = z - 1.706 - 0.30 * np.clip(-y, 0, 0.1) + 0.10 * (y - 0.02)
    crown = within(ellipsoid(p, (0.006, 0.028, 1.702), (0.108, 0.122, 0.108)), -level)
    edge = np.hypot(np.hypot(across / 0.106, (y - 0.024) / 0.120) - 1, (level - 0.012) / 0.11) * 0.11 - 0.017
    return blend([crown, edge], 0.008)


def hood(p, across):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    shell = blend([ellipsoid(p, (0, 0.030, 1.680), (0.112, 0.128, 0.120)), limb(p, (0, 0.040, 1.63), (0, 0.034, 1.50), 0.108, 0.098),
                   limb(p, (0, 0.120, 1.720), (0, 0.190, 1.590), 0.050, 0.018)], 0.035)
    opening = ellipsoid(p, (0, -0.105, 1.618), (0.068, 0.110, 0.104))
    inside = blend([ellipsoid(p, (0, 0.030, 1.680), (0.100, 0.114, 0.108)), limb(p, (0, 0.040, 1.63), (0, 0.034, 1.40), 0.094, 0.084)], 0.03)
    return np.maximum(within(-blend([-shell, opening], 0.012), 1.462 - z), -inside)


def coif(p, across):
    """Close linen, tied under the chin."""
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    shell = ellipsoid(p, (0, 0.028, 1.672), (0.096, 0.112, 0.112))
    face = (y + 0.034) * 0.9 + (z - 1.690) * 0.42
    close = within(shell, -face, 1.575 + 0.25 * np.clip(y, 0, 1) - z)
    tie = union(limb(p, (0.084, -0.010, 1.600), (0.056, -0.036, 1.535), 0.0055, 0.0055), limb(p, (0.056, -0.036, 1.535), (0.0, -0.050, 1.518), 0.0055, 0.0055))
    return union(np.maximum(close, -(shell + 0.007)), tie) + 0.0012 * np.sin(120 * x + 40 * z)


def kerchief(p, across):
    """A square of linen over the hair, knotted at the nape."""
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    shell = blend([ellipsoid(p, (0, 0.034, 1.676), (0.104, 0.118, 0.114)), ellipsoid(p, (0, 0.124, 1.640), (0.066, 0.050, 0.062))], 0.04)
    face = (y + 0.046) * 0.85 + (z - 1.700) * 0.50
    folds = 0.0035 * np.sin(26 * np.arctan2(z - 1.62, y - 0.02) + 9 * x)
    close = within(shell + folds, -face, 1.565 + 0.30 * np.clip(0.10 - y, 0, 1) - z)
    tails = blend([limb(p, (0.004, 0.145, 1.610), (0.040, 0.165, 1.480), 0.022, 0.030)], 0.01) + 0.004 * np.sin(80 * x)
    return union(np.maximum(close, -(shell + 0.010)), tails * 0.8)


def beard(p, across):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    full = blend([ellipsoid(p, (0, -0.072, 1.538), (0.050, 0.040, 0.040)), limb(p, (0, -0.080, 1.53), (0, -0.095, 1.470), 0.034, 0.014),
                  limb(p, (0.068, -0.020, 1.605), (0.040, -0.062, 1.550), 0.014, 0.022),
                  limb(p, (0.004, -0.106, 1.594), (0.044, -0.090, 1.572), 0.0085, 0.007)], 0.016)
    mouth = ellipsoid(p, (0, -0.112, 1.577), (0.020, 0.020, 0.006))
    return np.maximum(full, -mouth) + 0.0028 * np.sin(150 * x + 26 * z)


# Each with its shape and colour. White takes a colour in the game.
HEADGEAR = {
    "straw_hat": (straw_hat, (0.60, 0.50, 0.32)), "felt_hat": (felt_hat, (1, 1, 1)), "cap": (cap, (1, 1, 1)), "hood": (hood, (1, 1, 1)),
    "coif": (coif, (0.72, 0.69, 0.62)), "kerchief": (kerchief, (0.66, 0.62, 0.54)), "beard": (beard, (1, 1, 1)),
}

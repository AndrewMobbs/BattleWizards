"""The shared body: measurements, rounded shapes, and the parts of a person."""

from types import SimpleNamespace

import numpy as np

# Metres, Z up, facing -Y. Only the +X side is listed; the other is mirrored.
SHOULDER = np.array([0.18, 0.012, 1.42])
ELBOW = np.array([0.385, 0.018, 1.215])
WRIST = np.array([0.565, 0.0, 1.035])
ARM = (WRIST - ELBOW) / np.linalg.norm(WRIST - ELBOW)
PALM = np.array([-0.707, 0.0, -0.707])
KNUCKLES = WRIST + ARM * 0.095
FINGERTIPS = KNUCKLES + ARM * 0.085
HIP = np.array([0.092, 0.0, 0.93])
KNEE = np.array([0.103, -0.012, 0.50])
ANKLE = np.array([0.108, 0.022, 0.09])
BALL = np.array([0.114, -0.115, 0.035])
TOE = np.array([0.118, -0.185, 0.03])

# Colour, and how much the class colour tints it.
REGIONS = {
    "skin": ((0.56, 0.33, 0.22), 0.0),
    "eye": ((0.13, 0.10, 0.085), 0.0),
    "hair": ((0.12, 0.075, 0.045), 0.0),
    "beard": ((0.42, 0.40, 0.37), 0.0),
    "cloth": ((1.0, 1.0, 1.0), 1.0),
    "trim": ((0.55, 0.55, 0.55), 1.0),
    "trousers": ((0.085, 0.065, 0.05), 0.0),
    "leather": ((0.10, 0.052, 0.028), 0.0),
}


def ellipsoid(p, centre, radii):
    q = (p - np.asarray(centre, np.float32)) / np.asarray(radii, np.float32)
    k0 = np.sqrt((q * q).sum(-1))
    q /= np.asarray(radii, np.float32)
    k1 = np.sqrt((q * q).sum(-1)) + 1e-6
    return k0 * (k0 - 1.0) / k1


def limb(p, a, b, ra, rb):
    a = np.asarray(a, np.float32)
    ab = np.asarray(b, np.float32) - a
    t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    d = p - a - t[..., None] * ab
    return np.sqrt((d * d).sum(-1)) - (ra + (rb - ra) * t)


def blend(shapes, k):
    result = shapes[0]
    for d in shapes[1:]:
        h = np.clip(0.5 + 0.5 * (d - result) / k, 0, 1)
        result = d + (result - d) * h - k * h * (1 - h)
    return result


def skirt(p, top, bottom, r_top, r_bottom, folds):
    t = np.clip((top - p[..., 2]) / (top - bottom), 0, 1)
    x, y = p[..., 0] / 1.2, p[..., 1] - 0.005
    angle = np.arctan2(y, x)
    r = (r_top + (r_bottom - r_top) * t ** 0.8) * (1 + folds * t * np.cos(10 * angle))
    side = (np.hypot(x, y) - r) * 0.85
    return np.maximum(side, np.maximum(p[..., 2] - top, bottom - p[..., 2]))


def bump(v, centre, spread):
    """1 at the centre, falling away smoothly on both sides."""
    return np.exp(-((v - centre) / spread) ** 2)


def unbuild(p, man=0.0, woman=0.0, grown=True):
    """Where each point of a man or woman would be on the plain body that everything is measured on.

    The plain body could be either. Men are wider in the shoulder and narrower in the hip, and
    women the other way about, with a waist between. Moving the points moves clothes, belts and
    buttons along with the body, so nothing needs to be cut again. The bones stay where they are.
    A girl who isn't `grown` has the outline, but keeps the chest of the plain body.
    """
    if not man and not woman:
        return p
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    shoulders, waist, hips = bump(z, 1.41, 0.075), bump(z, 1.085, 0.080), bump(z, 0.905, 0.105)
    # Nothing moves on the middle line, in the arms, or in a cloak that hangs clear of the waist.
    beside, arm, clear = np.clip(np.abs(x) / 0.12, 0, 1), np.clip((0.40 - np.abs(x)) / 0.16, 0, 1), np.clip((0.31 - np.abs(x)) / 0.11, 0, 1)
    wider = beside * (arm * (0.020 * man - 0.015 * woman) * shoulders + clear * (man * (0.004 * waist - 0.012 * hips) + woman * (-0.026 * waist + 0.015 * hips)))
    deeper = np.clip(np.abs(y) / 0.08, 0, 1) * clear * (man * 0.007 * bump(z, 1.32, 0.09) + woman * (-0.009 * waist + 0.008 * hips * (y > 0)))
    bust = grown * woman * 0.015 * bump(np.abs(x), 0.070, 0.050) * bump(z, 1.305, 0.055) * np.clip(-y / 0.06, 0, 1)
    return np.stack([x - np.sign(x) * wider, y - np.sign(y) * deeper + bust, z], -1).astype(np.float32)


def grow(v):
    return np.asarray(v) + 0.006


def body(p, girth=0.0, shoulders=0.0, hips=0.0, bust=0.0, jaw=0.0, nose=0.0, brow=0.0):
    """Signed distances to the parts of a body, for points with x >= 0.

    Everything is in metres. girth thickens the whole body, and the others
    widen one part of it. Joints stay put, so every build shares the skeleton.
    """
    torso = blend([
        ellipsoid(p, (0, 0.01, 0.97), grow((0.158 + hips, 0.112 + hips * 0.6, 0.12))),
        ellipsoid(p, (0, 0.005, 1.10), grow((0.136, 0.096, 0.15))),
        ellipsoid(p, (0, 0.012, 1.26), grow((0.158, 0.112, 0.18))),
        ellipsoid(p, (0.072, -0.052 - bust * 0.6, 1.325 - bust * 0.5), grow((0.088, 0.055 + bust, 0.065 + bust))),
        ellipsoid(p, (0.09, 0.055, 1.29), grow((0.08, 0.055, 0.14))),
        ellipsoid(p, (0.075, 0.065, 0.935), grow((0.085, 0.078, 0.09))),
        limb(p, (0, 0.022, 1.415), (0.16, 0.015, 1.42), 0.066, 0.056),
        limb(p, (0.03, 0.03, 1.49), (0.14, 0.022, 1.44), 0.034, 0.034),
        ellipsoid(p, SHOULDER + (0.012 + shoulders, 0, -0.022), grow((0.062, 0.062, 0.075))),
    ], 0.035) - girth
    upper_arm = blend([
        limb(p, SHOULDER, ELBOW, 0.053, 0.044),
        ellipsoid(p, SHOULDER * 0.5 + ELBOW * 0.5 + (0, -0.014, 0), (0.05, 0.044, 0.05)),
    ], 0.03) - girth * 0.6
    forearm = limb(p, ELBOW, WRIST, 0.045 + girth * 0.5, 0.031)

    fingers = []
    for i, length in enumerate((0.074, 0.084, 0.079, 0.062)):
        y = np.array([0, -0.030 + i * 0.0205, 0])
        a = WRIST + ARM * 0.088 + y
        b = a + ARM * length * 0.55 + PALM * 0.008
        c = b + ARM * length * 0.42 + PALM * 0.022
        fingers += [limb(p, a, b, 0.0108, 0.0098), limb(p, b, c, 0.0098, 0.0082)]
    hand = blend([
        limb(p, WRIST - ARM * 0.02, WRIST + ARM * 0.02, 0.029, 0.029),
        ellipsoid(p, WRIST + ARM * 0.055, (0.040, 0.042, 0.040)),
        limb(p, WRIST + ARM * 0.085 - (0, 0.026, 0), WRIST + ARM * 0.085 + (0, 0.026, 0), 0.015, 0.014),
        limb(p, WRIST + ARM * 0.03 + (0, -0.026, 0), WRIST + ARM * 0.075 + (0, -0.058, 0), 0.015, 0.0125),
        limb(p, WRIST + ARM * 0.075 + (0, -0.058, 0), WRIST + ARM * 0.108 + (0, -0.066, 0) + PALM * 0.006, 0.0125, 0.0095),
    ], 0.012)
    hand = np.minimum(hand, blend([hand, np.minimum.reduce(fingers)], 0.006))

    legs = blend([
        limb(p, HIP, KNEE, 0.088, 0.057),
        limb(p, KNEE, ANKLE + (0, 0, 0.06), 0.054, 0.041),
        ellipsoid(p, (0.106, 0.036, 0.355), (0.050, 0.054, 0.115)),
        ellipsoid(p, KNEE + (0, -0.018, 0), (0.044, 0.042, 0.05)),
    ], 0.03) - girth * 0.5
    boot = blend([
        limb(p, (0.108, 0.03, 0.31), ANKLE, 0.064, 0.046),
        limb(p, (0.108, 0.048, 0.048), BALL, 0.046, 0.041),
        limb(p, BALL, TOE, 0.041, 0.031),
    ], 0.03) - girth * 0.5
    boot = np.maximum(boot, -p[..., 2])

    head = blend([
        ellipsoid(p, (0, 0.014, 1.668), (0.078, 0.097, 0.098)),
        ellipsoid(p, (0, -0.028, 1.615), (0.062, 0.066, 0.082)),
        ellipsoid(p, (0.028 + jaw, -0.038, 1.572), (0.032, 0.046, 0.030)),
        ellipsoid(p, (0, -0.078, 1.548), (0.022, 0.018, 0.017)),
        ellipsoid(p, (0.040, -0.058, 1.612), (0.024, 0.026, 0.024)),
        limb(p, (0, 0.018, 1.45), (0, 0.004, 1.57), 0.056, 0.053),
    ], 0.022)
    socket = ellipsoid(p, (0.031, -0.102, 1.643), (0.021, 0.024, 0.014))
    head = -blend([-head, socket], 0.010)
    head = blend([
        head,
        limb(p, (0.010, -0.092, 1.664), (0.044, -0.076, 1.664), 0.009 + brow, 0.007 + brow),
        limb(p, (0, -0.094, 1.652), (0, -0.114 - nose, 1.612 - nose * 0.4), 0.0075, 0.0125),
        ellipsoid(p, (0.010, -0.098, 1.607), (0.009, 0.012, 0.008)),
        ellipsoid(p, (0, -0.092, 1.583), (0.024, 0.010, 0.0065)),
        ellipsoid(p, (0, -0.090, 1.572), (0.020, 0.010, 0.007)),
    ], 0.008)
    head = blend([head, ellipsoid(p, (0.080, 0.008, 1.632), (0.010, 0.021, 0.032))], 0.008)
    eye = ellipsoid(p, (0.031, -0.076, 1.643), (0.0135, 0.0135, 0.0135))

    hair = ellipsoid(p, (0, 0.022, 1.676), (0.087, 0.101, 0.102))
    hair = np.maximum(hair, -((p[..., 1] + 0.05) * 0.85 + (p[..., 2] - 1.70) * 0.55))
    return SimpleNamespace(torso=torso, upper_arm=upper_arm, forearm=forearm, hand=hand, legs=legs,
                           boot=boot, head=head, eye=eye, hair=hair)

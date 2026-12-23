"""The squad: one look for each wizard, in the dress of an invented 16th century.

Each function returns the signed distance to every coloured region. `p` has
x >= 0, because bodies mirror. `across` is the true x, for anything one-sided.
"""

from dataclasses import dataclass, field
from typing import Callable

import numpy as np

from body import (ANKLE, ARM, BALL, ELBOW, HIP, KNEE, SHOULDER, TOE, WRIST, blend, body, ellipsoid, limb, skirt)


@dataclass
class Look:
    shapes: Callable
    colours: dict = field(default_factory=dict)
    # Regions that hang from the waist or shoulders and must not follow the arms or feet.
    hanging: tuple = ()
    # Regions that darken towards the ground, as if smoked: (height, colour there).
    smoked: dict = field(default_factory=dict)


def union(*shapes):
    return np.minimum.reduce(shapes)


def within(d, *limits):
    """The part of a shape that also satisfies every limit (each <= 0 inside)."""
    return np.maximum.reduce([d, *limits])


def around(p):
    """Angle about the body, 0 at the wearer's side and -pi/2 at the front."""
    return np.arctan2(p[..., 1] - 0.005, p[..., 0])


def box(p, centre, half, rounding):
    q = np.abs(p - np.asarray(centre, np.float32)) - (np.asarray(half, np.float32) - rounding)
    return np.sqrt((np.maximum(q, 0) ** 2).sum(-1)) + np.minimum(q.max(-1), 0) - rounding


def slashed(d, stripes, depth=0.007):
    """Splits a puffed shape into an outer cloth and the lining seen through its slashes."""
    return d + depth * np.clip(stripes * 3.0, -1, 1), d + 0.001


def along_arm(p, start, end, r_start, r_end):
    a, b = SHOULDER * (1 - start) + ELBOW * start, SHOULDER * (1 - end) + ELBOW * end
    return limb(p, a, b, r_start, r_end)


def with_x(p, across):
    return np.concatenate([across[..., None], p[..., 1:]], -1)


def shoes(p):
    """Broad, low shoes in the fashion of the time."""
    shoe = blend([
        limb(p, (0.108, 0.048, 0.046), BALL + (0, 0, 0.004), 0.047, 0.046),
        limb(p, BALL, TOE + (0.004, 0.012, 0.004), 0.046, 0.042),
        limb(p, ANKLE + (0, 0, 0.01), ANKLE, 0.046, 0.046),
    ], 0.025)
    return within(shoe, -p[..., 2])


def bare_feet(p):
    foot = blend([
        limb(p, ANKLE + (0, 0, 0.10), ANKLE, 0.042, 0.038),
        limb(p, (0.108, 0.046, 0.036), BALL - (0, 0, 0.008), 0.036, 0.030),
        ellipsoid(p, BALL + (0, -0.03, -0.012), (0.044, 0.05, 0.022)),
    ], 0.025)
    return within(foot, -p[..., 2])


# --- The six -----------------------------------------------------------------

def mercenary(p, across):
    """Magus: a disgraced mercenary captain, all slashed sleeves and feathers."""
    b = body(p, girth=0.012, shoulders=0.016, jaw=0.006, nose=0.004, brow=0.002)
    z = p[..., 2]
    t = (p - SHOULDER) @ (ELBOW - SHOULDER) / ((ELBOW - SHOULDER) @ (ELBOW - SHOULDER))
    puff = blend([along_arm(p, 0.05, 0.42, 0.085, 0.098), along_arm(p, 0.6, 0.88, 0.076, 0.066)], 0.015)
    offset = p - SHOULDER
    sleeve_angle = np.arctan2(offset[..., 1], offset @ np.array([0.707, 0, 0.707], np.float32))
    sleeve, sleeve_lining = slashed(puff, np.cos(7 * sleeve_angle))
    breeches = blend([limb(p, HIP + (0.012, 0, -0.03), HIP * 0.42 + KNEE * 0.58 + (0.012, 0, 0), 0.112, 0.108),
                      ellipsoid(p, (0, 0.012, 0.93), (0.165, 0.13, 0.11))], 0.03)
    thigh_angle = np.arctan2(p[..., 1], p[..., 0] - 0.104)
    breeches, breeches_lining = slashed(breeches, np.cos(8 * thigh_angle), 0.009)
    limit = 0.60 - z
    breeches, breeches_lining = within(breeches, limit, z - 1.03), within(breeches_lining, limit, z - 1.03)
    doublet = within(blend([b.torso - 0.008, skirt(p, 1.05, 0.93, 0.150, 0.185, 0.02)], 0.025), z - 1.475, 0.93 - z)
    collar = within(limb(p, (0, 0.018, 1.45), (0, 0.010, 1.515), 0.075, 0.068), z - 1.512)
    belt = skirt(p, 1.050, 1.012, 0.158, 0.160, 0.0)
    # A shoulder belt for the sword, worn from the wearer's left.
    strap = within(b.torso - 0.016, np.abs(across * 0.80 + (z - 1.22) * 0.60 + 0.012) - 0.026, z - 1.46, 1.03 - z)

    # The wide hat sits at an angle, with a plume sweeping back over the shoulder.
    q = with_x(p, across) - np.array([0, 0.012, 1.712], np.float32)
    tilted = np.stack([q[..., 0], q[..., 1], q[..., 2] - 0.26 * q[..., 0] + 0.05 * q[..., 1]], -1)
    wave = 0.010 * np.sin(3 * np.arctan2(q[..., 1], q[..., 0]))
    hat = blend([ellipsoid(tilted - np.stack([0 * wave, 0 * wave, wave], -1), (0.012, 0.0, 0.0), (0.205, 0.195, 0.017)),
                 ellipsoid(tilted, (0, 0.004, 0.030), (0.108, 0.118, 0.074))], 0.015)
    signed = with_x(p, across)
    plume = blend([limb(signed, (-0.10, -0.05, 1.715), (-0.18, 0.08, 1.835), 0.024, 0.042),
                   limb(signed, (-0.18, 0.08, 1.835), (-0.215, 0.23, 1.775), 0.042, 0.040),
                   limb(signed, (-0.215, 0.23, 1.775), (-0.215, 0.32, 1.635), 0.036, 0.012)], 0.02)
    plume = plume + 0.006 * np.sin(150 * p[..., 1] + 70 * z)
    moustache = blend([limb(p, (0.004, -0.103, 1.594), (0.036, -0.094, 1.588), 0.0085, 0.007),
                       limb(p, (0.036, -0.094, 1.588), (0.064, -0.088, 1.604), 0.007, 0.003)], 0.006)
    beard = blend([ellipsoid(p, (0, -0.084, 1.543), (0.028, 0.022, 0.028)),
                   limb(p, (0.066, -0.02, 1.60), (0.040, -0.062, 1.552), 0.013, 0.015)], 0.02)
    gauntlet = limb(p, WRIST - ARM * 0.11, WRIST + ARM * 0.005, 0.058, 0.040)
    return {
        "skin": union(b.head, b.hand), "eye": b.eye, "hair": union(b.hair, moustache, beard),
        "cloth": union(within(sleeve, -0.02 - t), doublet, breeches),
        "lining": union(within(sleeve_lining, -0.02 - t), breeches_lining, collar),
        "undersleeve": b.forearm - 0.006, "hose": b.legs, "leather": union(shoes(p), belt, strap, gauntlet),
        "hat": hat, "plume": plume,
    }


def noblewoman(p):
    """The figure under all three gowns: upright, narrow-waisted and unhurried."""
    b = body(p, girth=-0.010, shoulders=-0.016, hips=0.012, jaw=-0.013, nose=-0.001, brow=-0.0045)
    b.lips = union(ellipsoid(p, (0, -0.0935, 1.583), (0.020, 0.0095, 0.0058)), ellipsoid(p, (0, -0.0915, 1.573), (0.016, 0.0095, 0.0060)))
    # A stiffened bodice, flat in front and drawn to a point below the waist.
    b.bodice = blend([b.torso - 0.006, ellipsoid(p, (0, -0.004, 1.24), (0.150, 0.114, 0.17)),
                      limb(p, (0, -0.075, 1.12), (0, -0.112, 0.965), 0.060, 0.022)], 0.035)
    return b


def bell(p, top, bottom, r_top, r_bottom, folds):
    """A skirt held out by hoops: it swells at the hip, then falls almost straight."""
    t = np.clip((top - p[..., 2]) / (top - bottom), 0, 1)
    x, y = p[..., 0] / 1.12, p[..., 1] - 0.012
    angle = np.arctan2(y, x)
    r = (r_top + (r_bottom - r_top) * np.sin(t * np.pi / 2) ** 0.75) * (1 + folds * t * np.cos(16 * angle))
    side = (np.hypot(x, y) - r) * 0.80
    return np.maximum(side, np.maximum(p[..., 2] - top, bottom - p[..., 2]))


def pomander(p, across, start, end):
    """A pierced metal ball of embers and scent, hung on a chain from the girdle."""
    signed = with_x(p, across)
    a, b = np.asarray(start), np.asarray(end)
    links = [ellipsoid(signed, a + (b - a) * t, (0.0085, 0.0085, 0.014)) for t in np.linspace(0, 1, 13)]
    q = signed - b.astype(np.float32) + np.array([0, 0, 0.034], np.float32)
    ball = np.sqrt((q * q).sum(-1)) - 0.034
    ribs = np.abs(np.sin(3 * np.arctan2(q[..., 1], q[..., 0]))) * 0.034 - 0.011
    cage = np.minimum(within(ball, ribs), within(ball, np.abs(q[..., 2]) - 0.006))
    return union(*links, cage), ball + 0.006


def countess(p, across):
    """Magus: dressed for court, in a high open collar and hooped skirts."""
    b = noblewoman(p)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    skirt_shape = bell(p, 1.045, 0.035, 0.120, 0.300, 0.020)
    parting = 0.028 + 0.150 * np.clip((1.02 - z) / 1.0, 0, 1)
    front = np.where(y < 0, parting - x, -1.0)
    over = within(skirt_shape - 0.010, front)
    guard = within(skirt_shape - 0.013, front, np.where(y < 0, x - parting - 0.020, 1.0))
    bodice = within(b.bodice, z - 1.40, 0.945 - z)
    stomacher = within(b.bodice - 0.003, z - 1.392, 0.945 - z, y, x - 0.018 - 0.190 * np.clip(z - 0.97, 0, 1))
    lacing = within(b.bodice - 0.006, y, x - 0.012, z - 1.37, 1.0 - z, 0.007 - np.abs((z * 24) % 1 - 0.5) / 24)
    roll = np.hypot(np.hypot(x / 1.12, y - 0.012) - 0.140, z - 1.005 - 0.16 * (y - 0.012)) - 0.030
    roll = within(roll, -(y + 0.085))
    wing = blend([ellipsoid(p, SHOULDER + (0.010, 0, 0.004), (0.082, 0.076, 0.062)), along_arm(p, 0.05, 0.25, 0.070, 0.072)], 0.02)
    wing_angle = np.arctan2((p - SHOULDER)[..., 1], (p - SHOULDER) @ np.array([0.707, 0, 0.707], np.float32))
    wing, wing_lining = slashed(wing, np.cos(8 * wing_angle), 0.006)
    sleeve = blend([along_arm(p, 0.1, 1.0, 0.066, 0.064), limb(p, ELBOW, WRIST - ARM * 0.03, 0.062, 0.038)], 0.02)
    sleeve = sleeve + 0.0035 * np.cos(75 * (p @ ARM))
    cuffs = limb(p, WRIST - ARM * 0.045, WRIST - ARM * 0.010, 0.038, 0.056) + 0.003 * np.sin(12 * np.arctan2(y, z - 1.06))
    # The collar: wired lace, open at the throat and rising like a fan behind the head.
    height = z - 1.425
    fan_angle = np.arctan2(y - 0.03, across)
    radius = 0.082 + 0.50 * np.clip(height, 0, 1)
    fan = np.abs(np.hypot(x / 1.10, y - 0.012) - radius) * 0.80 - 0.0075
    edge = 0.045 + 0.235 * np.clip((y + 0.070) / 0.13, 0, 1) + 0.010 * np.abs(np.sin(11 * fan_angle))
    fan = within(fan, height - edge, -height, -(y + 0.070))
    pearls = union(*[ellipsoid(p, (0.0165 * i, -0.050 + 0.0045 * i * i, 1.462 + 0.0035 * i * i), (0.0105, 0.0105, 0.0105))
                     for i in range(4)])
    # Copper hair, dressed high over pads.
    hair = blend([b.hair, ellipsoid(p, (0.036, 0.004, 1.752), (0.050, 0.066, 0.042)),
                  ellipsoid(p, (0, 0.030, 1.768), (0.060, 0.072, 0.050)),
                  ellipsoid(p, (0.030, -0.040, 1.752), (0.040, 0.034, 0.034))], 0.022) + 0.0022 * np.sin(150 * x + 60 * y)
    jewel = ellipsoid(p, (0, -0.074, 1.748), (0.011, 0.010, 0.015))
    girdle = within(b.bodice - 0.005, np.abs(z - 1.035 - 0.55 * np.minimum(y, 0)) - 0.009)
    chain, embers = pomander(p, across, (0.052, -0.190, 0.960), (0.085, -0.262, 0.640))
    return {
        "skin": union(b.head, b.hand), "lips": b.lips, "eye": b.eye, "hair": hair, "velvet": union(over, bodice, roll, wing),
        "silk": union(skirt_shape, stomacher, sleeve, wing_lining), "gold": union(guard, lacing, girdle, jewel, chain),
        "ember": embers, "linen": union(fan, cuffs, within(b.torso - 0.002, z - 1.462)), "pearl": pearls, "leather": b.boot,
    }


def widow(p, across):
    """Magus: a rich widow in a loose black gown, with a smoke-coloured veil."""
    b = noblewoman(p)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    angle = np.arctan2(y - 0.01, across)
    kirtle = blend([b.bodice, skirt(p, 1.04, 0.05, 0.114, 0.235, 0.030)], 0.03)
    kirtle = within(kirtle, z - 1.462)
    # The loose gown is fastened at the waist, and falls open above and below it.
    robe = blend([b.torso - 0.024, skirt(p, 1.12, 0.035, 0.142, 0.290, 0.060)], 0.05)
    gap = 0.012 + 0.170 * np.clip((1.05 - z) / 1.0, 0, 1) + 0.26 * np.clip(z - 1.14, 0, 1)
    opening = np.where(y < 0, gap - x, -1.0)
    robe_open = within(robe, z - 1.475, opening, 0.04 - z)
    fur = within(robe - 0.007 - 0.003 * np.sin(120 * z + 60 * x), z - 1.478, opening,
                 np.where(y < 0, x - gap - 0.030, 1.0), 0.04 - z)
    hem_fur = within(robe - 0.007 - 0.003 * np.sin(40 * angle), opening, z - 0.078, 0.035 - z)
    puff = blend([along_arm(p, 0.02, 0.42, 0.080, 0.092)], 0.01) + 0.004 * np.cos(9 * np.arctan2(y, z - 1.36))
    points = union(*[ellipsoid(p, SHOULDER * (1 - t) + ELBOW * t + np.array([0.062, -0.062 * np.cos(a), 0.062 * np.sin(a) + 0.03]),
                               (0.008, 0.008, 0.014)) for t in (0.12, 0.34) for a in (0.2, 1.1)])
    sleeve = blend([along_arm(p, 0.4, 1.0, 0.052, 0.050), limb(p, ELBOW, WRIST - ARM * 0.02, 0.050, 0.037)], 0.02)
    ruff_level = z - 1.500 - 0.14 * (y - 0.01) - 0.010 * np.sin(17 * angle)
    ruff = within(np.hypot(x / 1.02, y - 0.004) - 0.120, np.abs(ruff_level) - 0.016)
    ruff = blend([ruff, limb(p, (0, 0.016, 1.45), (0, 0.008, 1.52), 0.064, 0.060)], 0.01) * 0.75
    cuffs = limb(p, WRIST - ARM * 0.035, WRIST - ARM * 0.004, 0.038, 0.050)
    # A crescent hood set back on the hair, with the veil falling from it.
    slope = (y + 0.018) * 0.90 + (z - 1.665) * 0.18
    hood = within(ellipsoid(p, (0, 0.018, 1.678), (0.097, 0.108, 0.110)), -slope - 0.004)
    billiment = within(ellipsoid(p, (0, 0.014, 1.680), (0.1005, 0.110, 0.1135)), np.abs(slope + 0.010) - 0.007, 1.595 - z)
    veil = blend([limb(p, (0.0, 0.085, 1.70), (0.0, 0.150, 1.35), 0.070, 0.055), limb(p, (0.045, 0.080, 1.66), (0.085, 0.150, 1.34), 0.050, 0.060),
                  limb(p, (0.05, 0.150, 1.34), (0.075, 0.215, 0.80), 0.075, 0.060), limb(p, (0.0, 0.150, 1.34), (0.0, 0.225, 0.80), 0.070, 0.055)], 0.04)
    veil = within(veil + 0.006 * np.sin(38 * across + 5 * np.sin(6 * z)), 0.80 + 0.03 * np.sin(20 * across) - z, -(y - 0.030))
    girdle = within(b.bodice - 0.030, np.abs(z - 1.052) - 0.010)
    chain, embers = pomander(p, across, (0.010, -0.150, 1.045), (0.020, -0.232, 0.720))
    return {
        "skin": union(b.head, b.hand), "lips": b.lips, "eye": b.eye, "hair": b.hair, "velvet": union(robe_open, puff, hood),
        "silk": union(kirtle, sleeve), "fur": union(fur, hem_fur), "gold": union(points, girdle, chain, billiment),
        "ember": embers, "linen": union(ruff, cuffs), "veil": veil, "leather": b.boot,
    }


def rider(p, across):
    """Magus: a landed lady who came on horseback, and expects to be obeyed."""
    b = noblewoman(p)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    # A tailored doublet bodice over riding skirts, hitched up at the left hip.
    doublet = blend([b.bodice - 0.004, skirt(p, 1.05, 0.925, 0.126, 0.176, 0.02)], 0.025)
    doublet = within(doublet, z - 1.475, 0.93 + 0.012 * np.cos(14 * angle) - z)
    guards = within(doublet - 0.003, y, np.abs(x - 0.050 - 0.13 * np.clip(z - 1.06, 0, 1)) - 0.0085, z - 1.455, 0.94 - z)
    buttons = union(*[ellipsoid(p, (0, front, h), (0.0085, 0.010, 0.0085)) for h, front in
                      ((1.41, -0.092), (1.36, -0.112), (1.31, -0.124), (1.26, -0.128), (1.21, -0.127), (1.16, -0.124), (1.11, -0.120))])
    hitch = np.clip((across - 0.02) * 2.6, 0, 1) * np.clip(-y * 6 + 0.6, 0, 1)
    over = bell(p, 1.02, 0.05, 0.128, 0.262, 0.045)
    over = within(over - 0.010 - 0.010 * hitch * np.sin(34 * z + 8 * angle), 0.17 + 0.36 * hitch - z)
    under = bell(p, 1.02, 0.12, 0.122, 0.236, 0.035)
    shoulder_roll = ellipsoid(p, SHOULDER + (0.004, 0, 0.010), (0.074, 0.072, 0.050)) + 0.004 * np.cos(9 * np.arctan2(y, x - 0.18))
    sleeve = blend([along_arm(p, 0.1, 1.0, 0.060, 0.053), limb(p, ELBOW, WRIST - ARM * 0.04, 0.052, 0.040)], 0.02)
    collar = within(limb(p, (0, 0.018, 1.45), (0, 0.009, 1.530), 0.070, 0.064), z - 1.522)
    level = z - 1.530 - 0.12 * (y - 0.01) - 0.007 * np.sin(18 * angle)
    ruff = within(np.hypot(x, y - 0.004) - 0.096, np.abs(level) - 0.012) * 0.8
    gloves = blend([limb(p, WRIST - ARM * 0.12, WRIST - ARM * 0.01, 0.064, 0.041), b.hand - 0.0035], 0.012)
    # A short cape worn off the left shoulder, black outside and ember-coloured within.
    cape_mid = blend([limb(signed, (0.10, 0.060, 1.43), (0.235, 0.030, 1.36), 0.085, 0.085),
                      limb(signed, (0.03, 0.115, 1.38), (0.02, 0.185, 0.88), 0.075, 0.085),
                      limb(signed, (0.17, 0.105, 1.36), (0.215, 0.170, 0.86), 0.085, 0.095)], 0.05)
    cape_mid = cape_mid + 0.006 * np.cos(30 * across)
    cape = within(cape_mid, 0.86 + 0.05 * across - z, z - 1.50, np.where(z < 1.33, 0.045 - y, -1.0))
    facing = within(cape_mid - 0.003, 0.85 + 0.05 * across - z, z - 1.33, 0.040 - y,
                    union(y - 0.085, z - 0.900 - 0.05 * across))
    cord = within(blend([b.torso - 0.018, b.bodice - 0.012], 0.02), np.abs(z - 1.405 - 0.42 * across) - 0.008, y - 0.05, z - 1.47)
    # Hair coiled round the head in one thick braid, with a small jewelled net behind.
    turn = np.arctan2(y - 0.015, x)
    crown = np.hypot(np.hypot(x / 0.92, (y - 0.016) / 1.10) - 0.088, z - 1.712 + 0.26 * (y - 0.016)) - 0.018
    crown = crown + 0.0045 * np.sin(16 * turn + 90 * (z - 1.71))
    net = ellipsoid(p, (0, 0.108, 1.640), (0.058, 0.044, 0.060))
    lattice = within(net - 0.003, np.minimum(np.abs(np.sin(70 * (x + z))), np.abs(np.sin(70 * (x - z)))) * 0.014 - 0.0035)
    belt = skirt(p, 1.046, 1.020, 0.137, 0.139, 0.0)
    chain, embers = pomander(p, across, (-0.095, -0.125, 1.02), (-0.135, -0.215, 0.800))
    return {
        "skin": b.head, "lips": b.lips, "eye": b.eye, "hair": union(b.hair, crown, net), "silk": over, "doublet": union(doublet, sleeve, shoulder_roll),
        "under": under, "velvet": cape, "lining": union(facing, guards), "gold": union(buttons, lattice, chain, cord),
        "ember": embers, "linen": ruff, "collar": collar, "leather": union(b.boot, gloves, belt),
    }


def lady(p, across):
    """Magus: a noblewoman dressed to travel. Costly, tailored, and clear of the mud."""
    b = noblewoman(p)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    angle = np.arctan2(y - 0.01, across)
    # Full skirts without hoops, cut to the ankle and split over a silk underskirt.
    under = bell(p, 1.03, 0.150, 0.120, 0.232, 0.035)
    over = bell(p, 1.04, 0.125, 0.128, 0.250, 0.040)
    parting = 0.016 + 0.105 * np.clip((1.00 - z) / 0.9, 0, 1)
    front = np.where(y < 0, parting - x, -1.0)
    over_skirt = within(over - 0.006, front)
    guard = within(over - 0.0105, union(within(front, np.where(y < 0, x - parting - 0.020, 1.0)),
                                       within(np.abs(z - 0.185) - 0.010, front)))
    # A close velvet bodice with short skirts of its own, buttoned to the throat of the shift.
    bodice = blend([b.bodice - 0.003, skirt(p, 1.045, 0.935, 0.124, 0.170, 0.03)], 0.025)
    bodice = within(bodice, z - 1.425, 0.935 + 0.010 * np.cos(12 * angle) - z)
    panel = 0.012 + 0.170 * np.clip(z - 1.06, 0, 1)
    stomacher = within(bodice - 0.003, y, x - panel, 1.05 - z)
    trim = within(bodice - 0.006, y, np.abs(x - panel - 0.004) - 0.007, 1.045 - z)
    buttons = union(*[ellipsoid(p, (0, front_y, h), (0.0095, 0.010, 0.0095)) for h, front_y in
                      ((1.385, -0.103), (1.335, -0.119), (1.285, -0.128), (1.235, -0.130), (1.185, -0.128), (1.135, -0.124))])
    # Modest slashed puffs at the shoulder, then a fitted velvet sleeve.
    puff = blend([ellipsoid(p, SHOULDER + (0.008, 0, 0.002), (0.078, 0.074, 0.058)), along_arm(p, 0.05, 0.24, 0.068, 0.068)], 0.02)
    puff_angle = np.arctan2((p - SHOULDER)[..., 1], (p - SHOULDER) @ np.array([0.707, 0, 0.707], np.float32))
    puff, puff_lining = slashed(puff, np.cos(8 * puff_angle), 0.006)
    sleeve = blend([along_arm(p, 0.1, 1.0, 0.058, 0.051), limb(p, ELBOW, WRIST - ARM * 0.03, 0.050, 0.037)], 0.02)
    band = within(sleeve - 0.004, np.abs((p - ELBOW) @ ARM + 0.015) - 0.009)
    gloves = blend([limb(p, WRIST - ARM * 0.060, WRIST - ARM * 0.005, 0.049, 0.039), b.hand - 0.003], 0.010)
    lace = limb(p, WRIST - ARM * 0.085, WRIST - ARM * 0.050, 0.042, 0.054) + 0.003 * np.sin(12 * np.arctan2(y, z - 1.08))
    # The same collar as at court, cut down to something she can turn her head in.
    height = z - 1.425
    rim = np.arctan2(y - 0.03, across)
    collar = np.abs(np.hypot(x / 1.08, y - 0.012) - 0.080 - 0.40 * np.clip(height, 0, 1)) * 0.85 - 0.0075
    top = 0.050 + 0.120 * np.clip((y + 0.070) / 0.13, 0, 1) + 0.007 * np.abs(np.sin(11 * rim))
    collar = within(collar, height - top, -height, -(y + 0.070))
    # Copper hair, swept up over a pad and caught behind in a gold net.
    hair = blend([b.hair, ellipsoid(p, (0.034, -0.004, 1.742), (0.050, 0.062, 0.036)),
                  ellipsoid(p, (0, 0.024, 1.748), (0.060, 0.070, 0.044))], 0.020) + 0.0022 * np.sin(150 * x + 60 * y)
    net = ellipsoid(p, (0, 0.105, 1.668), (0.066, 0.048, 0.062))
    lattice = within(net - 0.003, np.minimum(np.abs(np.sin(62 * (x + z))), np.abs(np.sin(62 * (x - z)))) * 0.016 - 0.0045)
    circlet = within(hair - 0.004, np.abs(z - 1.722 - 0.30 * (y + 0.05)) - 0.0065, y - 0.075)
    belt = within(bodice - 0.008, np.abs(z - 1.030 - 0.45 * np.minimum(y, 0)) - 0.011)
    chain, embers = pomander(p, across, (-0.060, -0.165, 0.985), (-0.090, -0.222, 0.770))
    return {
        "skin": b.head, "lips": b.lips, "eye": b.eye, "hair": union(hair, net),
        "velvet": union(over_skirt, bodice, puff, sleeve), "silk": union(under, stomacher, puff_lining),
        "gold": union(guard, trim, buttons, band, lattice, circlet, belt, chain), "ember": embers,
        "linen": union(collar, lace, within(b.torso - 0.002, z - 1.462)), "leather": union(b.boot, gloves),
    }


def herdsman(p, across):
    """Druid: a big, quiet hill herdsman in a shaggy wool mantle."""
    b = body(p, girth=0.018, shoulders=0.014, jaw=0.006, nose=0.005, brow=0.002)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    # A knee-length linen shirt, bloused over the belt, with wide sleeves.
    shirt = blend([b.torso - 0.006, skirt(p, 1.04, 0.50, 0.152, 0.205, 0.075)], 0.03)
    blouse = ellipsoid(p, (0, 0.006, 1.085), (0.184, 0.142, 0.075))
    shirt = within(blend([shirt, blouse], 0.03), z - 1.39, 0.52 + 0.006 * np.cos(9 * angle) - z)
    sleeve = blend([b.upper_arm - 0.012, limb(p, ELBOW, WRIST - ARM * 0.07, 0.062, 0.082)], 0.03)
    sleeve = within(sleeve, (p - (WRIST - ARM * 0.075)) @ ARM, z - 1.375)
    # The mantle: heavy shoulders, a thick rolled collar, and a fall to the calf behind.
    tufts = 0.0055 * np.sin(20 * angle + 3 * np.sin(24 * z)) * np.sin(62 * z)
    mantle = blend([
        ellipsoid(p, (0, 0.030, 1.405), (0.205, 0.140, 0.095)),
        limb(p, (0.08, 0.020, 1.45), SHOULDER + (0.062, 0.004, -0.062), 0.090, 0.094),
        limb(p, (0.10, 0.085, 1.34), (0.140, 0.150, 0.50), 0.115, 0.125),
        limb(p, (0.0, 0.100, 1.34), (0.0, 0.170, 0.50), 0.115, 0.120),
    ], 0.05)
    open_front = np.where(z < 1.37, 0.045 - y, -1.0)
    fringe = 0.42 + 0.022 * np.abs(np.sin(17 * angle)) - z
    mantle = within(mantle + tufts, z - 1.50, open_front, fringe)
    ring = np.hypot(np.hypot(x / 1.18, (y - 0.018) / 0.98) - 0.108, (z - 1.462 - 0.22 * (y - 0.018)) / 1.05)
    roll = ring - 0.040 + 0.004 * np.sin(26 * angle + 40 * z)
    pin = ellipsoid(signed, (0.050, -0.128, 1.430), (0.026, 0.016, 0.026))
    belt = skirt(p, 1.040, 1.000, 0.172, 0.174, 0.0)
    pouch = box(signed, (0.165, -0.085, 0.945), (0.040, 0.040, 0.050), 0.018)
    horn = blend([limb(signed, (-0.165, -0.080, 0.985), (-0.195, -0.095, 0.900), 0.026, 0.018),
                  limb(signed, (-0.195, -0.095, 0.900), (-0.178, -0.130, 0.835), 0.018, 0.007)], 0.012)
    # A heavy fringe and full, trimmed beard.
    hair = blend([b.hair - 0.004, limb(p, (0.060, 0.040, 1.65), (0.066, 0.045, 1.58), 0.040, 0.030),
                  limb(p, (0, 0.075, 1.65), (0, 0.090, 1.50), 0.052, 0.040),
                  limb(p, (0.0, -0.078, 1.722), (0.060, -0.045, 1.700), 0.018, 0.020)], 0.02)
    beard = blend([
        ellipsoid(p, (0, -0.066, 1.532), (0.056, 0.042, 0.044)),
        ellipsoid(p, (0, -0.092, 1.490), (0.036, 0.028, 0.040)),
        limb(p, (0.068, -0.020, 1.61), (0.040, -0.062, 1.545), 0.014, 0.024),
        limb(p, (0.004, -0.105, 1.594), (0.038, -0.094, 1.572), 0.0085, 0.009),
    ], 0.018)
    hair = union(hair, beard) + 0.0025 * np.sin(130 * x + 30 * z)
    return {
        "skin": union(b.head, b.hand, b.forearm), "eye": b.eye, "hair": hair, "hose": b.legs - 0.004,
        "cloth": union(shirt, sleeve), "mantle": mantle, "roll": roll,
        "leather": union(shoes(p), belt, pouch), "antler": horn, "metal": pin,
    }


def fishwife(p, across):
    """Sea Witch: an old woman off the cold coast, in salt-stiff wool and netting."""
    b = body(p, girth=-0.012, shoulders=-0.024, hips=0.016, jaw=-0.010, nose=0.014, brow=0.001)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y, across)
    # Age: hollow cheeks and a sharper chin.
    hollow = ellipsoid(p, (0.060, -0.066, 1.588), (0.016, 0.024, 0.026))
    head = -blend([-b.head, hollow], 0.014)
    head = blend([head, ellipsoid(p, (0, -0.088, 1.545), (0.013, 0.014, 0.013))], 0.012)
    hem = 0.15 + 0.035 * np.sin(3 * angle) + 0.022 * np.abs(np.sin(7 * angle)) + 0.010 * np.sin(23 * angle)
    under = within(skirt(p, 1.04, 0.05, 0.108, 0.225, 0.07), 0.07 + 0.012 * np.sin(13 * angle) - z)
    over = within(blend([b.torso - 0.004, skirt(p, 1.05, 0.10, 0.116, 0.250, 0.095)], 0.03), z - 1.46, hem + 0.10 - z)
    wet = within(over - 0.001, z - (0.50 + 0.05 * np.sin(5 * angle) + 0.03 * np.sin(12 * angle)))
    sleeve = blend([b.upper_arm - 0.009, limb(p, ELBOW, WRIST - ARM * 0.02, 0.050, 0.064)], 0.03)
    sleeve = within(sleeve, (p - (WRIST - ARM * 0.03)) @ ARM - 0.008 * np.sin(4 * np.arctan2(y, z - 1.1)))
    # The shawl follows the slope of narrow shoulders, long behind and crossed in front.
    drop = np.where(y > 0.02, 0.90 + 1.55 * x, 1.17 + 0.95 * np.abs(across - 0.03))
    folds = 0.006 * np.sin(48 * (z + 0.75 * x)) * np.clip((1.45 - z) * 8, 0, 1)
    shawl = blend([b.torso - 0.018, along_arm(p, 0.0, 0.50, 0.066, 0.074),
                   limb(p, (0, 0.034, 1.485), (0.13, 0.018, 1.425), 0.062, 0.058)], 0.045) + folds
    ragged = drop + 0.016 * np.abs(np.sin(30 * angle)) - z
    shawl = within(shawl, z - 1.525, ragged)
    knot = ellipsoid(signed, (0.03, -0.148, 1.225), (0.030, 0.026, 0.030))
    tails = union(limb(signed, (0.03, -0.150, 1.22), (0.062, -0.166, 1.09), 0.015, 0.022),
                  limb(signed, (0.02, -0.150, 1.22), (-0.008, -0.164, 1.12), 0.014, 0.020))
    # An old net, slung round the hips.
    swag = skirt(p, 1.06, 0.62, 0.150, 0.222, 0.05)
    low = 0.76 + 0.17 * across + 0.02 * np.sin(9 * angle)
    mesh_a = np.abs(np.sin(13 * angle + 38 * z))
    mesh_b = np.abs(np.sin(13 * angle - 38 * z))
    net = within(swag - 0.004, low - z, z - 1.03, np.minimum(mesh_a, mesh_b) * 0.035 - 0.010)
    strands = 0.007 * np.sin(22 * angle + 11 * z + 2 * np.sin(9 * z))
    hair = blend([
        ellipsoid(p, (0, 0.022, 1.680), (0.092, 0.106, 0.104)),
        limb(p, (0.068, 0.026, 1.66), (0.092, 0.020, 1.49), 0.036, 0.034),
        limb(p, (0.03, 0.080, 1.66), (0.055, 0.130, 1.38), 0.062, 0.062),
        limb(p, (0.055, 0.130, 1.38), (0.045, 0.155, 0.98), 0.062, 0.022),
    ], 0.03) + strands
    hair = within(hair, np.where(z > 1.53, -((y + 0.050) * 0.88 + (z - 1.712) * 0.47), -1.0))
    # One lock over the left shoulder, bound with cord.
    lock = blend([limb(signed, (0.082, -0.010, 1.60), (0.088, -0.095, 1.43), 0.026, 0.028),
                  limb(signed, (0.088, -0.095, 1.43), (0.080, -0.150, 1.20), 0.028, 0.013)], 0.02)
    lock = lock + 0.004 * np.sin(110 * z + 60 * across)
    binding = within(lock - 0.005, np.abs(z - 1.235) - 0.012)
    belt = skirt(p, 1.052, 1.018, 0.134, 0.136, 0.0)
    floats = union(*[ellipsoid(signed, c, (0.036, 0.036, 0.040)) for c in ((-0.150, -0.125, 0.900), (-0.200, -0.055, 0.850))])
    cord = union(limb(signed, (-0.120, -0.095, 1.03), (-0.150, -0.125, 0.94), 0.007, 0.007),
                 limb(signed, (-0.150, -0.040, 1.03), (-0.200, -0.055, 0.89), 0.007, 0.007))
    return {
        "skin": union(head, b.hand), "eye": b.eye, "hair": union(hair, lock), "cloth": union(over, sleeve),
        "wet": wet, "lining": under, "shawl": union(shawl, knot, tails), "net": net,
        "leather": union(b.boot, belt, cord, binding), "glass": floats,
    }


def falconer(p, across):
    """Augur: a weathered young falconer, dressed for the hill and not the stage."""
    b = body(p, girth=-0.004, shoulders=-0.004, hips=0.006, jaw=-0.006, nose=0.003)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed = with_x(p, across)
    # Rows of feathers: each row flares to its lower edge, where it splits into tips.
    centre = blend([ellipsoid(p, (0, 0.020, 1.42), (0.180, 0.130, 0.090)),
                    limb(p, (0.06, 0.02, 1.445), SHOULDER + (0.05, 0.01, -0.05), 0.070, 0.082),
                    limb(p, (0.10, 0.075, 1.36), (0.135, 0.150, 0.72), 0.105, 0.112),
                    limb(p, (0.0, 0.090, 1.36), (0.0, 0.170, 0.72), 0.105, 0.105)], 0.05)
    angle = np.arctan2(y - 0.02, across)
    split = np.abs(np.sin(9 * angle))
    row = (1.50 - z + 0.030 * split) / 0.105
    step = row - np.floor(row)
    tips = np.abs(np.sin(9 * angle + (np.floor(row) % 2) * np.pi / 2))
    cape = centre - 0.016 * step - 0.004 * tips
    cape = within(cape, z - 1.505, 0.66 + 0.05 * split - z, np.where(z < 1.36, 0.035 - y, -1.0))
    dark = within(cape - 0.0015, 0.70 - step)
    # A thick, straight leather jerkin to the thigh, over a loose wool shirt.
    chest = blend([b.torso - 0.010, ellipsoid(p, (0, 0.004, 1.13), (0.158, 0.118, 0.20))], 0.04)
    jerkin = blend([chest, skirt(p, 1.05, 0.79, 0.146, 0.186, 0.02)], 0.03)
    jerkin = within(jerkin, z - 1.470, 0.80 - z, np.where((y < 0) & (z < 1.0), 0.010 - np.abs(across), -1.0))
    seam = within(jerkin - 0.002, np.abs(across) - 0.007, y, 1.0 - z)
    sleeve = blend([b.upper_arm - 0.016, b.forearm - 0.014], 0.03) + 0.003 * np.sin(70 * (p @ ARM))
    collar = within(limb(p, (0, 0.018, 1.45), (0, 0.010, 1.520), 0.074, 0.069), z - 1.515)
    # Loose, short breeches tucked into tall, slouched riding boots.
    breeches = blend([limb(p, HIP, HIP * 0.35 + KNEE * 0.65, 0.104, 0.088), ellipsoid(p, (0, 0.012, 0.93), (0.150, 0.118, 0.10))], 0.03)
    breeches = within(breeches, 0.62 - z, z - 1.0)
    slouch = 0.004 * np.sin(75 * z + 2 * np.arctan2(y, x - 0.105)) * np.clip((0.60 - z) * 6, 0, 1)
    tall_boot = within(blend([b.legs - 0.014, b.boot - 0.002], 0.02) + slouch, z - 0.68)
    cuff = within(b.legs - 0.030, np.abs(z - 0.655 + 0.10 * (y - 0.0)) - 0.034)
    belt = skirt(p, 1.045, 1.005, 0.164, 0.166, 0.0)
    bag = box(signed, (0.180, 0.010, 0.930), (0.038, 0.070, 0.062), 0.020)
    crop = b.hair + 0.004 * np.sin(60 * x + 40 * z)
    loose = blend([limb(signed, (-0.02, -0.082, 1.728), (0.058, -0.056, 1.690), 0.014, 0.012),
                   limb(signed, (0.058, -0.056, 1.690), (0.080, -0.022, 1.630), 0.012, 0.006)], 0.012)
    braid = union(*[ellipsoid(signed, (0.008 * (-1) ** i, 0.128 + 0.004 * i, 1.69 - 0.030 * i),
                              (0.026 - 0.001 * i, 0.024, 0.024)) for i in range(9)])
    glove = blend([limb(p, WRIST - ARM * 0.15, WRIST, 0.070, 0.050), b.hand - 0.005], 0.015)
    glove = within(glove, -across)
    return {
        "skin": union(b.head, b.hand), "eye": b.eye, "hair": union(crop, loose, braid), "cloth": union(sleeve, collar),
        "jerkin": jerkin, "seam": seam, "feather": cape, "tip": dark, "hose": breeches,
        "leather": union(tall_boot, cuff, belt, glove, bag),
    }


def scholar(p, across):
    """Warlock: a gaunt doctor of the college, who came out without a shadow."""
    b = body(p, girth=-0.008, shoulders=-0.004, jaw=-0.008, nose=0.010, brow=0.001)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed = with_x(p, across)
    inner = blend([b.torso - 0.004, skirt(p, 1.04, 0.06, 0.112, 0.195, 0.03)], 0.03)
    inner = within(inner, z - 1.47)
    # The gown hangs open down the front, from broad square shoulders.
    gown = blend([b.torso - 0.022, limb(p, (0.05, 0.02, 1.44), SHOULDER + (0.030, 0, -0.005), 0.062, 0.070),
                  skirt(p, 1.10, 0.035, 0.138, 0.285, 0.055)], 0.04)
    gap = 0.030 + 0.080 * np.clip((1.42 - z) / 1.2, 0, 1)
    opening = np.where(y < 0, gap - x, -1.0)
    gown_body = within(gown, z - 1.485, opening, 0.04 - z)
    facing = within(gown - 0.005, z - 1.485, opening, np.where(y < 0, x - gap - 0.045, 1.0), 0.04 - z)
    # Short puffed sleeves over a tight violet one.
    puff = along_arm(p, 0.0, 0.62, 0.088, 0.104) + 0.004 * np.sin(8 * np.arctan2(y, z - 1.32))
    under = b.forearm - 0.008
    cuffs = limb(p, WRIST - ARM * 0.035, WRIST - ARM * 0.005, 0.040, 0.050)
    angle = np.arctan2(y - 0.012, across)
    level = z - 1.500 - 0.10 * (y - 0.01) - 0.011 * np.sin(20 * angle)
    ruff = within(np.hypot(p[..., 0] / 1.02, y - 0.004) - 0.150, np.abs(level) - 0.017)
    ruff = blend([ruff, limb(p, (0, 0.016, 1.47), (0, 0.008, 1.52), 0.066, 0.062)], 0.01) * 0.7
    cap = within(ellipsoid(p, (0, 0.022, 1.690), (0.096, 0.112, 0.104)), 1.690 + 0.30 * (-y - 0.02) - z)
    flap = within(ellipsoid(p, (0.070, 0.030, 1.655), (0.026, 0.050, 0.066)), 1.60 - z)
    corner = box(p, (0, 0.026, 1.782), (0.108, 0.112, 0.016), 0.010)
    beard = blend([limb(p, (0, -0.092, 1.552), (0, -0.112, 1.475), 0.017, 0.006),
                   limb(p, (0.004, -0.103, 1.594), (0.034, -0.092, 1.578), 0.007, 0.005)], 0.006)
    book = box(signed, (0.190, -0.060, 0.885), (0.030, 0.080, 0.105), 0.008)
    pages = box(signed, (0.190, -0.064, 0.885), (0.023, 0.083, 0.098), 0.004)
    chain = limb(signed, (0.150, -0.055, 1.03), (0.188, -0.060, 0.97), 0.010, 0.010)
    belt = skirt(p, 1.040, 1.012, 0.124, 0.126, 0.0)
    return {
        "skin": union(b.head, b.hand), "eye": b.eye, "hair": union(b.hair, beard),
        "cloth": union(gown_body, puff), "lining": union(facing, under), "inner": inner,
        "linen": union(ruff, cuffs), "hat": union(cap, flap, corner), "leather": union(b.boot, belt, book),
        "paper": pages, "metal": chain,
    }


SQUAD = {
    "mercenary": Look(mercenary, {
        "skin": (0.320, 0.199, 0.146), "hair": (0.119, 0.053, 0.027), "cloth": (0.207, 0.033, 0.028),
        "lining": (0.445, 0.313, 0.134), "undersleeve": (0.445, 0.313, 0.134), "hose": (0.035, 0.030, 0.030),
        "hat": (0.029, 0.023, 0.023), "plume": (0.518, 0.476, 0.402), "leather": (0.067, 0.035, 0.021),
    }),
    "countess": Look(countess, {
        "skin": (0.400, 0.290, 0.235), "hair": (0.200, 0.058, 0.018), "velvet": (0.040, 0.012, 0.012),
        "lips": (0.300, 0.165, 0.130), "silk": (0.250, 0.060, 0.016), "gold": (0.330, 0.215, 0.080), "ember": (0.550, 0.110, 0.015),
        "linen": (0.430, 0.405, 0.360), "pearl": (0.520, 0.490, 0.430), "leather": (0.030, 0.022, 0.018),
    }, ("velvet", "silk", "gold", "ember"), {"silk": (1.00, 0.10, (0.030, 0.014, 0.012))}),
    "widow": Look(widow, {
        "skin": (0.370, 0.270, 0.220), "hair": (0.150, 0.048, 0.020), "velvet": (0.018, 0.015, 0.016),
        "lips": (0.285, 0.170, 0.138), "silk": (0.215, 0.050, 0.015), "fur": (0.150, 0.130, 0.115), "gold": (0.300, 0.190, 0.070),
        "ember": (0.550, 0.110, 0.015), "linen": (0.420, 0.400, 0.360), "veil": (0.085, 0.080, 0.082),
        "leather": (0.025, 0.018, 0.016),
    }, ("velvet", "silk", "fur", "veil", "gold", "ember"), {"silk": (0.95, 0.10, (0.024, 0.014, 0.013))}),
    "rider": Look(rider, {
        "skin": (0.330, 0.220, 0.165), "hair": (0.170, 0.045, 0.015), "lips": (0.255, 0.135, 0.100), "silk": (0.170, 0.040, 0.016), "doublet": (0.050, 0.030, 0.026),
        "under": (0.060, 0.052, 0.050), "velvet": (0.022, 0.019, 0.020), "lining": (0.260, 0.070, 0.018),
        "gold": (0.300, 0.190, 0.070), "ember": (0.550, 0.110, 0.015), "linen": (0.420, 0.400, 0.360),
        "collar": (0.050, 0.030, 0.026), "leather": (0.045, 0.026, 0.018),
    }, ("silk", "under", "velvet", "lining", "gold", "ember"), {"silk": (0.95, 0.20, (0.024, 0.016, 0.015))}),
    "lady": Look(lady, {
        "skin": (0.380, 0.268, 0.212), "lips": (0.290, 0.155, 0.120), "hair": (0.190, 0.054, 0.017),
        "velvet": (0.072, 0.018, 0.015), "silk": (0.250, 0.060, 0.016), "gold": (0.300, 0.190, 0.070),
        "ember": (0.550, 0.110, 0.015), "linen": (0.430, 0.405, 0.360), "leather": (0.040, 0.024, 0.018),
    }, ("velvet", "silk", "gold", "ember"), {"silk": (0.90, 0.15, (0.030, 0.014, 0.012)),
                                             "velvet": (0.60, 0.12, (0.022, 0.012, 0.012))}),
    "herdsman": Look(herdsman, {
        "skin": (0.271, 0.165, 0.118), "hair": (0.075, 0.050, 0.034), "cloth": (0.165, 0.125, 0.078), "hose": (0.050, 0.044, 0.036),
        "mantle": (0.052, 0.062, 0.034), "roll": (0.078, 0.080, 0.046), "leather": (0.062, 0.036, 0.022),
        "antler": (0.260, 0.215, 0.150), "metal": (0.230, 0.150, 0.070),
    }, ("cloth", "mantle")),
    "fishwife": Look(fishwife, {
        "skin": (0.300, 0.215, 0.180), "hair": (0.300, 0.310, 0.290), "cloth": (0.040, 0.072, 0.080),
        "wet": (0.018, 0.036, 0.042), "lining": (0.085, 0.095, 0.088), "shawl": (0.085, 0.130, 0.122),
        "net": (0.200, 0.175, 0.125), "leather": (0.032, 0.026, 0.022),
        "glass": (0.050, 0.230, 0.150),
    }, ("cloth", "wet", "lining", "net", "hair")),
    "falconer": Look(falconer, {
        "skin": (0.258, 0.158, 0.110), "hair": (0.030, 0.018, 0.013), "cloth": (0.150, 0.160, 0.165),
        "jerkin": (0.105, 0.078, 0.056), "seam": (0.040, 0.028, 0.020), "feather": (0.300, 0.245, 0.175),
        "tip": (0.060, 0.044, 0.034), "hose": (0.060, 0.062, 0.058), "leather": (0.064, 0.038, 0.024),
    }, ("feather", "tip")),
    "scholar": Look(scholar, {
        "skin": (0.380, 0.295, 0.253), "hair": (0.023, 0.020, 0.021), "cloth": (0.016, 0.014, 0.019),
        "lining": (0.117, 0.043, 0.154), "inner": (0.046, 0.040, 0.054), "linen": (0.524, 0.508, 0.471),
        "hat": (0.013, 0.011, 0.015), "leather": (0.078, 0.033, 0.025), "paper": (0.424, 0.376, 0.287),
        "metal": (0.344, 0.265, 0.138),
    }, ("cloth", "lining", "inner")),
}

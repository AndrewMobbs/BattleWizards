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
    q = with_x(p, across) - np.array([0, 0.012, 1.745], np.float32)
    tilted = np.stack([q[..., 0], q[..., 1], q[..., 2] - 0.26 * q[..., 0] + 0.05 * q[..., 1]], -1)
    wave = 0.010 * np.sin(3 * np.arctan2(q[..., 1], q[..., 0]))
    hat = blend([ellipsoid(tilted - np.stack([0 * wave, 0 * wave, wave], -1), (0.012, 0.0, 0.0), (0.205, 0.195, 0.017)),
                 ellipsoid(tilted, (0, 0.0, 0.022), (0.112, 0.118, 0.058))], 0.015)
    signed = with_x(p, across)
    plume = blend([limb(signed, (-0.10, -0.05, 1.745), (-0.18, 0.08, 1.86), 0.024, 0.042),
                   limb(signed, (-0.18, 0.08, 1.86), (-0.215, 0.23, 1.80), 0.042, 0.040),
                   limb(signed, (-0.215, 0.23, 1.80), (-0.215, 0.32, 1.66), 0.036, 0.012)], 0.02)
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


def smith(p, across):
    """Magus: a forge-witch in a scorched apron, with sleeves rolled up."""
    b = body(p, girth=0.010, shoulders=0.010, hips=0.022, bust=0.018, jaw=-0.003)
    z, y = p[..., 2], p[..., 1]
    gown = blend([b.torso - 0.004, skirt(p, 1.05, 0.20, 0.140, 0.262, 0.05)], 0.03)
    bodice = within(gown, z - 1.40)
    shirt = blend([within(b.torso - 0.001, z - 1.485), along_arm(p, 0.0, 0.85, 0.074, 0.064)], 0.03)
    roll = limb(p, SHOULDER * 0.18 + ELBOW * 0.82, SHOULDER * 0.02 + ELBOW * 0.98, 0.069, 0.066)
    # The apron is the front of the gown, a little further out, with a bib.
    width = np.where(z > 1.06, 0.105, 0.165)
    apron = within(gown - 0.012, y + 0.035, p[..., 0] - width, z - 1.36, 0.30 - z)
    straps = within(b.torso - 0.012, np.abs(p[..., 0] - 0.088) - 0.014, 1.33 - z, z - 1.475)
    belt = skirt(p, 1.068, 1.030, 0.158, 0.160, 0.0)
    pouch = box(with_x(p, across), (0.185, -0.04, 0.955), (0.035, 0.055, 0.062), 0.016)
    scarf = ellipsoid(p, (0, 0.024, 1.682), (0.094, 0.108, 0.106))
    scarf = within(scarf, -((y + 0.052) * 0.80 + (z - 1.705) * 0.60))
    signed = with_x(p, across)
    knot = union(ellipsoid(signed, (0, 0.128, 1.635), (0.034, 0.024, 0.026)),
                 limb(signed, (0.01, 0.128, 1.63), (0.035, 0.150, 1.53), 0.017, 0.022),
                 limb(signed, (-0.01, 0.128, 1.63), (-0.028, 0.142, 1.55), 0.017, 0.020))
    fringe = blend([limb(p, (0.0, -0.080, 1.728), (0.062, -0.048, 1.700), 0.016, 0.017),
                    limb(p, (0.062, -0.048, 1.700), (0.078, -0.012, 1.63), 0.017, 0.010)], 0.012)
    glove = limb(p, WRIST - ARM * 0.09, WRIST - ARM * 0.0, 0.052, 0.040)
    return {
        "skin": union(b.head, b.forearm), "eye": b.eye, "hair": fringe, "cloth": bodice,
        "linen": union(shirt, roll), "apron": union(apron, straps),
        "leather": union(b.boot, belt, glove, pouch, b.hand - 0.003), "hat": union(scarf, knot),
    }


def woodwose(p, across):
    """Druid: a huge barefoot man of the woods, in hides and antlers."""
    b = body(p, girth=0.024, shoulders=0.022, hips=0.006, jaw=0.008, nose=0.006, brow=0.004)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    angle = around(p)
    shaggy = 0.007 * np.sin(17 * angle + 30 * z) * np.sin(55 * z + 5 * angle)
    mantle = blend([
        ellipsoid(p, (0, 0.022, 1.405), (0.215, 0.158, 0.115)),
        limb(p, (0.08, 0.02, 1.46), SHOULDER + (0.055, 0, -0.045), 0.092, 0.092),
        ellipsoid(p, (0, 0.105, 1.22), (0.190, 0.085, 0.28)),
    ], 0.05) + shaggy
    mantle = within(mantle, z - 1.52)
    tunic = blend([b.torso - 0.004, skirt(p, 1.04, 0.56, 0.158, 0.225, 0.045)], 0.03)
    tunic = within(tunic, z - 1.36, 0.56 + 0.022 * np.cos(9 * angle) - z)
    sash = skirt(p, 1.060, 0.985, 0.176, 0.182, 0.0) + 0.004 * np.sin(190 * z)
    end = limb(with_x(p, across), (0.07, -0.165, 1.00), (0.09, -0.205, 0.74), 0.018, 0.026)
    wrap = b.legs - 0.007 - 0.005 * np.sin(95 * z + 2 * np.arctan2(y, x - 0.105))
    wrap = within(wrap, z - 0.47, 0.13 - z)
    wrist = limb(p, WRIST - ARM * 0.13, WRIST - ARM * 0.02, 0.058, 0.046) + 0.003 * np.sin(140 * (p @ ARM))
    hair = blend([b.hair - 0.006, limb(p, (0.055, 0.045, 1.65), (0.088, 0.060, 1.44), 0.052, 0.040),
                  limb(p, (0, 0.085, 1.65), (0, 0.120, 1.40), 0.055, 0.045)], 0.03)
    beard = blend([
        ellipsoid(p, (0, -0.066, 1.530), (0.064, 0.044, 0.050)),
        limb(p, (0.012, -0.085, 1.52), (0.020, -0.150, 1.335), 0.044, 0.020),
        limb(p, (0.066, -0.022, 1.61), (0.040, -0.062, 1.545), 0.016, 0.026),
        limb(p, (0.004, -0.105, 1.594), (0.040, -0.094, 1.572), 0.010, 0.010),
    ], 0.02)
    hair = union(hair, beard) + 0.0035 * np.sin(120 * x + 25 * z) * (z < 1.70)
    band = within(ellipsoid(p, (0, 0.016, 1.690), (0.099, 0.113, 0.112)), np.abs(z - 1.712 - 0.10 * y) - 0.016)
    antlers = blend([
        limb(p, (0.066, 0.012, 1.735), (0.130, 0.050, 1.840), 0.020, 0.016),
        limb(p, (0.130, 0.050, 1.840), (0.235, 0.060, 1.935), 0.016, 0.0135),
        limb(p, (0.235, 0.060, 1.935), (0.255, 0.015, 2.075), 0.0135, 0.007),
        limb(p, (0.110, 0.040, 1.810), (0.120, -0.075, 1.880), 0.0135, 0.007),
        limb(p, (0.180, 0.055, 1.885), (0.165, 0.020, 2.020), 0.013, 0.007),
        limb(p, (0.235, 0.060, 1.935), (0.330, 0.050, 1.995), 0.012, 0.007),
    ], 0.012)
    return {
        "skin": union(b.head, b.hand, b.upper_arm, b.forearm, bare_feet(p), within(b.legs, z - 0.60)), "eye": b.eye,
        "hair": hair, "cloth": tunic, "fur": mantle, "leather": union(sash, end, wrist, band), "linen": wrap,
        "antler": antlers,
    }


def fishwife(p, across):
    """Sea Witch: an old woman off the cold coast, in a wet shawl and sealskin."""
    b = body(p, girth=-0.006, shoulders=-0.010, hips=0.018, bust=0.008, jaw=-0.006, nose=0.012)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(p[..., 1], across)
    hem = 0.14 + 0.030 * np.sin(3 * angle) + 0.014 * np.sin(11 * angle)
    under = within(skirt(p, 1.04, 0.05, 0.112, 0.235, 0.05), 0.07 - z)
    over = within(blend([b.torso - 0.004, skirt(p, 1.05, 0.10, 0.122, 0.262, 0.085)], 0.03), z - 1.46, hem + 0.12 - z)
    sleeve = blend([b.upper_arm - 0.010, limb(p, ELBOW, WRIST - ARM * 0.02, 0.055, 0.062)], 0.03)
    sleeve = within(sleeve, (p - (WRIST - ARM * 0.03)) @ ARM)
    # The shawl comes to a long point behind and a short one in front, knotted off-centre.
    drop = np.where(y > 0.02, 0.98 + 1.35 * x, 1.19 + 0.85 * np.abs(across - 0.03))
    shawl = blend([b.torso - 0.024, along_arm(p, -0.05, 0.42, 0.086, 0.080),
                   limb(p, (0, 0.03, 1.47), (0.12, 0.02, 1.44), 0.070, 0.070)], 0.035)
    shawl = within(shawl + 0.0035 * np.sin(85 * z + 60 * x), z - 1.515, drop + 0.012 * np.sin(70 * x) - z)
    knot = ellipsoid(signed, (0.03, -0.158, 1.245), (0.034, 0.030, 0.034))
    tails = union(limb(signed, (0.03, -0.160, 1.24), (0.065, -0.178, 1.10), 0.018, 0.026),
                  limb(signed, (0.02, -0.160, 1.24), (-0.010, -0.175, 1.13), 0.017, 0.023))
    strands = 0.006 * np.sin(24 * angle + 9 * z)
    hair = blend([
        ellipsoid(p, (0, 0.022, 1.680), (0.092, 0.105, 0.104)),
        limb(p, (0.066, 0.030, 1.66), (0.098, 0.030, 1.46), 0.036, 0.034),
        limb(p, (0.098, 0.030, 1.46), (0.100, 0.060, 1.36), 0.034, 0.012),
        limb(p, (0.03, 0.080, 1.66), (0.05, 0.135, 1.38), 0.060, 0.058),
        limb(p, (0.05, 0.135, 1.38), (0.03, 0.150, 1.02), 0.058, 0.018),
    ], 0.03) + strands
    hair = within(hair, np.where(z > 1.53, -((y + 0.050) * 0.88 + (z - 1.712) * 0.47), -1.0))
    beads = within(np.abs(b.torso - 0.026) - 0.010, np.abs(z - (1.335 + 1.9 * across ** 2 * 4)) - 0.010, y, p[..., 0] - 0.095)
    beads = beads + 0.006 * (1 + np.sin(260 * across))
    belt = skirt(p, 1.052, 1.018, 0.140, 0.142, 0.0)
    floats = union(*[ellipsoid(signed, c, (0.026, 0.026, 0.032)) for c in
                     ((-0.165, -0.050, 0.955), (-0.178, -0.005, 0.895), (-0.170, 0.045, 0.950))])
    cord = union(limb(signed, (-0.160, -0.045, 1.03), (-0.165, -0.050, 0.955), 0.007, 0.007),
                 limb(signed, (-0.165, 0.0, 1.03), (-0.178, -0.005, 0.895), 0.007, 0.007),
                 limb(signed, (-0.160, 0.040, 1.03), (-0.170, 0.045, 0.950), 0.007, 0.007))
    return {
        "skin": union(b.head, b.hand), "eye": b.eye, "hair": hair, "cloth": union(over, sleeve), "lining": under,
        "shawl": union(shawl, knot, tails), "leather": union(b.boot, belt, cord), "bone": beads, "glass": floats,
    }


def falconer(p, across):
    """Augur: young, slight and blindfolded, seeing through the birds instead."""
    b = body(p, girth=-0.010, shoulders=-0.012, hips=0.010, jaw=-0.008, nose=-0.002)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    # Rows of feathers: each row flares to its lower edge, where it splits into tips.
    centre = blend([ellipsoid(p, (0, 0.020, 1.42), (0.180, 0.130, 0.090)),
                    limb(p, (0.06, 0.02, 1.445), SHOULDER + (0.05, 0.01, -0.05), 0.070, 0.082),
                    limb(p, (0.10, 0.075, 1.36), (0.135, 0.150, 0.80), 0.105, 0.110),
                    limb(p, (0.0, 0.090, 1.36), (0.0, 0.170, 0.80), 0.105, 0.100)], 0.05)
    angle = np.arctan2(y - 0.02, across)
    split = np.abs(np.sin(9 * angle))
    row = (1.50 - z + 0.030 * split) / 0.105
    step = row - np.floor(row)
    odd = np.floor(row) % 2
    tips = np.abs(np.sin(9 * angle + odd * np.pi / 2))
    cape = centre - 0.016 * step - 0.004 * tips
    bottom = 0.74 + 0.05 * split - z
    # Open at the front, so the doublet and legs show.
    cape = within(cape, z - 1.505, bottom, np.where(z < 1.36, 0.035 - y, -1.0))
    dark = within(cape - 0.0015, 0.66 - step)
    doublet = within(blend([b.torso - 0.006, skirt(p, 1.05, 0.90, 0.118, 0.158, 0.02)], 0.025), z - 1.475, 0.90 - z)
    sleeve = blend([b.upper_arm - 0.012, b.forearm - 0.009], 0.03)
    collar = within(limb(p, (0, 0.018, 1.45), (0, 0.010, 1.530), 0.072, 0.066), z - 1.528)
    buttons = union(*[ellipsoid(p, (0, front, h), (0.009, 0.009, 0.009)) for h, front in
                      ((1.40, -0.098), (1.34, -0.121), (1.28, -0.128), (1.22, -0.122), (1.16, -0.114), (1.10, -0.112))])
    belt = skirt(p, 1.045, 1.010, 0.130, 0.132, 0.0)
    tall_boot = within(blend([b.legs - 0.010, b.boot], 0.02), z - 0.62)
    cuff = within(b.legs - 0.022, np.abs(z - 0.60) - 0.035)
    blind = within(blend([ellipsoid(p, (0, 0.012, 1.655), (0.090, 0.112, 0.098)),
                          ellipsoid(p, (0.02, -0.055, 1.645), (0.060, 0.056, 0.050))], 0.02),
                   np.abs(z - 1.647 - 0.05 * y) - 0.019)
    signed = with_x(p, across)
    ends = union(limb(signed, (0.012, 0.120, 1.65), (0.045, 0.165, 1.50), 0.013, 0.018),
                 limb(signed, (-0.008, 0.120, 1.65), (-0.030, 0.170, 1.46), 0.013, 0.018))
    crop = b.hair + 0.004 * np.sin(60 * x + 40 * z)
    braid = union(*[ellipsoid(signed, (0.008 * (-1) ** i, 0.128 + 0.004 * i, 1.69 - 0.030 * i),
                              (0.026 - 0.001 * i, 0.024, 0.024)) for i in range(9)])
    glove = blend([limb(p, WRIST - ARM * 0.15, WRIST, 0.060, 0.040), b.hand - 0.004], 0.015)
    glove = within(glove, -across)
    return {
        "skin": union(b.head, b.hand), "eye": b.eye, "hair": union(crop, braid), "cloth": union(doublet, sleeve),
        "feather": cape, "tip": dark, "linen": union(blind, ends, collar), "hose": b.legs,
        "leather": union(tall_boot, cuff, belt, glove), "bone": buttons,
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
    "smith": Look(smith, {
        "skin": (0.146, 0.080, 0.053), "hair": (0.011, 0.009, 0.008), "cloth": (0.089, 0.030, 0.023),
        "linen": (0.320, 0.278, 0.220), "apron": (0.121, 0.066, 0.038), "hat": (0.364, 0.121, 0.055),
        "leather": (0.037, 0.023, 0.017),
    }, ("cloth", "apron")),
    "woodwose": Look(woodwose, {
        "skin": (0.271, 0.171, 0.123), "hair": (0.079, 0.042, 0.024), "cloth": (0.070, 0.086, 0.039),
        "fur": (0.103, 0.074, 0.052), "leather": (0.073, 0.041, 0.026), "linen": (0.192, 0.165, 0.123),
        "antler": (0.357, 0.299, 0.225),
    }, ("cloth",)),
    "fishwife": Look(fishwife, {
        "skin": (0.347, 0.262, 0.225), "hair": (0.332, 0.348, 0.332), "cloth": (0.027, 0.067, 0.077),
        "lining": (0.089, 0.111, 0.108), "shawl": (0.069, 0.146, 0.143), "leather": (0.032, 0.027, 0.025),
        "bone": (0.467, 0.436, 0.372), "glass": (0.088, 0.226, 0.178),
    }, ("cloth", "lining", "hair")),
    "falconer": Look(falconer, {
        "skin": (0.258, 0.158, 0.110), "hair": (0.028, 0.017, 0.013), "cloth": (0.182, 0.198, 0.219),
        "feather": (0.428, 0.396, 0.338), "tip": (0.058, 0.050, 0.045), "linen": (0.508, 0.482, 0.429),
        "hose": (0.076, 0.076, 0.081), "leather": (0.097, 0.055, 0.032), "bone": (0.442, 0.363, 0.205),
    }, ("feather", "tip")),
    "scholar": Look(scholar, {
        "skin": (0.380, 0.295, 0.253), "hair": (0.023, 0.020, 0.021), "cloth": (0.016, 0.014, 0.019),
        "lining": (0.117, 0.043, 0.154), "inner": (0.046, 0.040, 0.054), "linen": (0.524, 0.508, 0.471),
        "hat": (0.013, 0.011, 0.015), "leather": (0.078, 0.033, 0.025), "paper": (0.424, 0.376, 0.287),
        "metal": (0.344, 0.265, 0.138),
    }, ("cloth", "lining", "inner")),
}

"""The Foe's wizards: the people of its school, and the five it has chosen. See squad.py for how these work."""

import numpy as np

from body import (ARM, ELBOW, HIP, KNEE, SHOULDER, WRIST, blend, body, ellipsoid, limb, skirt)
from newcomers import ring
from squad import Look, along_arm, bare_feet, box, noblewoman, shoes, union, with_x, within


def draped(p, angle, top, bottom, open_front, folds=0.008, wide=0.0):
    """A cloak from the shoulders to near the ground. `open_front` is above 0 where it is parted."""
    z = p[..., 2]
    cloak = blend([ellipsoid(p, (0, 0.028, 1.405), (0.200, 0.132, 0.085)),
                   limb(p, (0.08, 0.020, 1.445), SHOULDER + (0.054, 0.006, -0.058), 0.082, 0.082),
                   limb(p, (0.112, 0.075, 1.34), (0.182 + wide, 0.130, bottom + 0.05), 0.112, 0.125),
                   limb(p, (0.0, 0.095, 1.34), (0.0, 0.185, bottom + 0.05), 0.112, 0.130)], 0.055)
    cloak = cloak + folds * np.sin(16 * angle + 0.9 * np.sin(5 * z)) * np.clip((1.36 - z) * 2.5, 0, 1)
    return within(cloak, z - top, open_front, bottom + 0.012 * np.sin(9 * angle) - z)


def cowl(p, angle, deep=0.0):
    """A hood drawn up, which leaves the face in shade. Returns the hood and its opening."""
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    hood = blend([ellipsoid(p, (0, 0.024 - deep * 0.5, 1.682), (0.116, 0.134 + deep * 0.5, 0.128)), limb(p, (0, 0.045, 1.63), (0, 0.045, 1.47), 0.114, 0.118),
                  ellipsoid(p, (0, 0.022, 1.448), (0.176, 0.130, 0.056)), limb(p, (0, 0.120, 1.72), (0, 0.190, 1.60), 0.050, 0.024)], 0.04)
    hood = hood + 0.004 * np.sin(12 * angle) * np.clip((1.62 - z) * 5, 0, 1)
    face = ellipsoid(p, (0, -0.120, 1.612), (0.068, 0.112 + deep, 0.106))
    return within(-blend([-hood, face], 0.010), 1.405 + 0.014 * np.sin(9 * angle) - z), face


def long_sleeves(p, wide):
    """The sleeves of a scholar's gown, which widen to the wrist and hang below it."""
    sleeve = blend([along_arm(p, 0.0, 1.0, 0.070, 0.062), limb(p, ELBOW, WRIST - ARM * 0.035, 0.058, wide)], 0.03)
    sleeve = within(sleeve, (p - (WRIST - ARM * 0.030)) @ ARM)
    drop = limb(p, ELBOW * 0.6 + WRIST * 0.4 - (0, 0, 0.03), WRIST - ARM * 0.10 - (0, 0, wide + 0.075), 0.046, 0.020)
    return blend([sleeve, drop], 0.045) + 0.003 * np.sin(75 * p[..., 0] + 25 * p[..., 2])


def acolyte(p, across):
    """A pupil of the dark school. Their mouths are bound until they have something worth saying."""
    b = body(p, girth=-0.006, shoulders=-0.004, jaw=-0.006, nose=0.003, brow=0.002)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    gown = blend([b.torso - 0.010, skirt(p, 1.10, 0.05, 0.136, 0.245, 0.050)], 0.035) + 0.004 * np.sin(26 * angle) * np.clip((1.02 - z) * 3, 0, 1)
    gown = within(gown, z - 1.46, 0.055 + 0.012 * np.sin(7 * angle) - z)
    sleeves = long_sleeves(p, 0.072)
    hood, _ = cowl(p, angle, 0.012)
    # The binding goes round the jaw three times.
    band = within(b.head - 0.0055 - 0.0018 * np.sin(280 * (z + 0.10 * x)), z - 1.606 + 0.10 * np.clip(x - 0.03, 0, 1), 1.532 - z)
    # A long stole, ash grey, with marks burned into the ends.
    stole = within(blend([gown, b.torso - 0.012], 0.02) - 0.006, np.abs(x - 0.066 - 0.02 * (1.4 - z)) - 0.026, y, z - 1.42, 0.52 - z)
    marks = within(stole - 0.002, union(*[np.hypot(x - 0.066 - 0.02 * (1.4 - h), (z - h) * 0.8) - 0.011 for h in (0.57, 0.63, 0.69)]))
    cord = union(skirt(p, 1.035, 1.012, 0.150, 0.152, 0.0), limb(signed, (0.030, -0.150, 1.02), (0.036, -0.205, 0.62), 0.007, 0.007), ellipsoid(signed, (0.036, -0.207, 0.605), (0.012, 0.012, 0.020)))
    # An iron lamp, which gives no light yet.
    lamp = union(limb(signed, (-0.150, -0.140, 0.900), (-0.150, -0.140, 0.965), 0.026, 0.018), ring(signed, (-0.150, -0.140, 0.995), 0.016, 0.004))
    book = box(signed, (0.158, -0.120, 0.930), (0.024, 0.042, 0.058), 0.007)
    leaves = box(signed, (0.158, -0.120, 0.930), (0.0185, 0.0445, 0.054), 0.002)
    return {"skin": union(b.head, b.hand), "eye": b.eye, "hair": within(b.hair, y - 0.10), "cloth": union(gown, sleeves), "hood": hood, "linen": band,
            "stole": stole, "glow": marks, "rope": cord, "metal": lamp, "leather": union(book, shoes(p)), "paper": leaves}


def sworn(p, across):
    """A soldier who has given the Foe their word. Black armour of an old make, and no face to speak to."""
    b = body(p, girth=0.012, shoulders=0.016)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    # A sallet comes down over the eyes, and a bevor up over the mouth.
    dome = blend([ellipsoid(p, (0, 0.012, 1.690), (0.110, 0.130, 0.120)), limb(p, (0, 0.085, 1.655), (0, 0.205, 1.585), 0.062, 0.018)], 0.05)
    dome = blend([dome, within(ellipsoid(p, (0, 0.016, 1.700), (0.012, 0.138, 0.130)), 1.70 - z)], 0.012)
    helm = within(dome, 1.585 + 0.10 * np.clip(-y, 0, 1) - z)
    slot = within(np.abs(z - 1.648 + 0.25 * x * x) - 0.0062, y + 0.02, x - 0.082)
    helm = within(helm, -np.maximum(slot, ellipsoid(p, (0, -0.10, 1.648), (0.090, 0.090, 0.03))))
    bevor = blend([limb(p, (0, 0.004, 1.47), (0, -0.026, 1.575), 0.098, 0.082), limb(p, (0, -0.085, 1.47), (0, -0.092, 1.590), 0.030, 0.018)], 0.03)
    bevor = within(bevor, z - 1.606 + 0.20 * np.clip(y, 0, 1), 1.430 - z)
    plate = within(blend([b.torso - 0.018, ellipsoid(p, (0, -0.030, 1.270), (0.165, 0.128, 0.170)), limb(p, (0, -0.100, 1.36), (0, -0.135, 1.13), 0.040, 0.030)], 0.03), z - 1.455, 1.060 - z)
    lames = within(skirt(p, 1.075, 0.86, 0.160, 0.226, 0.0) - 0.004 * np.abs(np.sin(44 * z)), z - 1.075, 0.865 - z)
    caps = union(*[blend([ellipsoid(p, SHOULDER + (0.022 + 0.020 * i, 0, 0.010 - 0.036 * i), (0.078 - 0.005 * i, 0.090 - 0.006 * i, 0.058))], 0.01) for i in range(3)])
    caps = within(caps, SHOULDER[2] - 0.115 - z)
    elbow = union(ellipsoid(p, ELBOW, (0.060, 0.064, 0.060)), limb(p, ELBOW + ARM * 0.04, WRIST - ARM * 0.02, 0.054, 0.044))
    knee = ellipsoid(p, KNEE + (0, -0.020, 0), (0.066, 0.064, 0.066))
    greave = within(blend([b.legs - 0.012, b.boot - 0.007], 0.02), z - 0.440)
    mail = within(blend([b.torso - 0.008, b.upper_arm - 0.012, skirt(p, 1.05, 0.66, 0.158, 0.215, 0.05)], 0.03), 0.67 - z, z - 1.47)
    # A long black coat over all of it, split to ride in and torn at the hem.
    ragged = 0.022 * np.sin(6 * angle + 1) + 0.014 * np.sin(17 * angle)
    coat = within(skirt(p, 1.045, 0.30, 0.176, 0.262, 0.065), z - 1.03, 0.34 + ragged - z, np.where(y < 0, 0.020 + 0.17 * (1.03 - z) - x, 0.010 + 0.05 * (1.0 - z) - x))
    belt = skirt(p, 1.060, 1.020, 0.184, 0.186, 0.0)
    band = within(plate - 0.007, np.abs(across * 0.80 + (z - 1.24) * 0.60) - 0.030)
    return {"skin": b.head, "eye": b.eye + 0.004, "metal": union(helm, bevor, plate, lames, caps, elbow, knee, greave), "mail": union(mail, b.hand - 0.006),
            "cloth": coat, "sash": band, "leather": belt, "hose": b.legs - 0.006}


def adept(p, across):
    """Someone who has finished at the school, and teaches it to others with a squad of their own."""
    b = body(p, girth=-0.002, shoulders=0.004, jaw=-0.004, nose=0.007, brow=0.004)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    gown = blend([b.torso - 0.009, skirt(p, 1.09, 0.05, 0.134, 0.230, 0.045)], 0.035)
    gown = within(gown, z - 1.475, 0.055 - z)
    sleeves = long_sleeves(p, 0.088)
    parting = 0.058 + 0.10 * np.clip((1.36 - z) / 1.2, 0, 1)
    mantle = draped(p, angle, 1.480, 0.12, np.where(y < 0.02, parting - x, -1.0))
    fur = within(mantle - 0.011, np.where(y < 0.02, x - parting - 0.042, 1.0), z - 1.46) + 0.004 * np.sin(90 * z) * np.sin(70 * x)
    # The collar stands up behind a shaven head.
    rise = 1.500 + 0.105 * np.clip((y + 0.055) / 0.12, 0, 1)
    collar = within(np.abs(limb(p, (0, 0.018, 1.44), (0, 0.034, 1.62), 0.092, 0.130)) - 0.007, z - rise, 1.44 - z, -0.062 - y)
    circlet = within(ellipsoid(p, (0, 0.014, 1.672), (0.088, 0.108, 0.104)), np.abs(z - 1.712 - 0.16 * (y - 0.01)) - 0.008)
    chain = union(*[ellipsoid(p, (0.070 * t, -0.147 + 0.030 * t ** 2, 1.265 + 0.170 * t), (0.0085, 0.0070, 0.0105)) for t in np.linspace(0, 1, 12)])
    eye = ellipsoid(signed, (0, -0.146, 1.245), (0.028, 0.012, 0.028))
    stone = ellipsoid(signed, (0, -0.156, 1.245), (0.014, 0.008, 0.014))
    stubble = within(b.hair + 0.0045, y - 0.12)
    belt = skirt(p, 1.040, 1.005, 0.150, 0.152, 0.0)
    keys = union(*[limb(signed, (0.110 + d, -0.140, 0.99), (0.110 + d * 2.2, -0.150, 0.880), 0.005, 0.006) for d in (-0.012, 0.0, 0.012)])
    return {"skin": union(b.head, b.hand), "eye": b.eye, "hair": stubble, "cloth": mantle, "gown": union(gown, sleeves), "fur": fur, "collar": collar,
            "metal": union(circlet, chain, eye, keys), "glow": stone, "leather": union(belt, shoes(p))}


# --- The five ----------------------------------------------------------------

def pyre_lady(p, across):
    """Lady Rohese, magus: her gown is burned to the knee, and she has not changed it since."""
    b = noblewoman(p)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    char = 0.055 * np.sin(5 * angle + 0.6) + 0.030 * np.sin(12 * angle + 2) + 0.016 * np.sin(31 * angle)
    under = within(skirt(p, 1.045, 0.05, 0.122, 0.260, 0.045), 0.08 + 0.5 * np.abs(char) - z)
    over = blend([b.torso - 0.012, skirt(p, 1.10, 0.05, 0.128, 0.310, 0.055)], 0.04)
    parting = 0.028 + 0.150 * np.clip((1.02 - z) / 0.9, 0, 1)
    over = within(over, z - 1.440, np.where((y < 0) & (z < 1.02), parting - x, -1.0), 0.22 + char - z)
    # The edge still glows where it was burned.
    embers = within(over - 0.0025, z - 0.236 - char + 0.006 * np.sin(60 * angle))
    bodice = within(b.bodice - 0.006, z - 1.40, 0.97 - z)
    guard = within(union(bodice, over) - 0.004, np.minimum(np.abs(x - 0.040 - 0.10 * np.clip(z - 1.05, 0, 1)) - 0.008, np.where(z < 1.02, np.abs(x - parting - 0.010) - 0.010, 1.0)), y, z - 1.40)
    sleeve = blend([along_arm(p, 0.0, 0.55, 0.080, 0.074), along_arm(p, 0.55, 1.0, 0.062, 0.050), limb(p, ELBOW, WRIST - ARM * 0.02, 0.050, 0.038)], 0.02)
    # A high collar, open at the throat and wired to stand behind her head.
    fan = within(np.abs(limb(p, (0, 0.020, 1.43), (0, 0.060, 1.70), 0.078, 0.175)) - 0.0045, z - 1.670 + 0.6 * np.clip(0.03 - y, 0, 1) - 0.012 * np.cos(20 * angle), 1.435 - z, -0.020 - y)
    hair = blend([b.hair - 0.004, ellipsoid(p, (0.036, 0.052, 1.758), (0.056, 0.070, 0.052)), ellipsoid(p, (0, 0.105, 1.700), (0.050, 0.044, 0.056))], 0.02)
    hair = hair + 0.0030 * np.sin(130 * x + 60 * z + 40 * y)
    net = within(hair - 0.002, np.abs(z - 1.735 - 0.35 * (y - 0.02)) - 0.0065)
    jewel = union(ellipsoid(p, (0, -0.128, 1.375), (0.016, 0.010, 0.020)), ring(p, (0, 0.010, 1.470), 0.064, 0.0055, 0.30))
    ruby = union(ellipsoid(p, (0, -0.136, 1.375), (0.009, 0.007, 0.012)), ellipsoid(p, (0, -0.083, 1.742), (0.010, 0.008, 0.010)))
    girdle = within(union(bodice, over) - 0.008, np.abs(z - 1.010 - 0.45 * np.minimum(y, 0)) - 0.009)
    gloves = blend([limb(p, WRIST - ARM * 0.090, WRIST, 0.043, 0.036), b.hand - 0.003], 0.010)
    return {"skin": union(b.head, within(b.torso, 1.33 - z)), "lips": b.lips, "eye": b.eye, "hair": hair, "velvet": union(over, sleeve), "ember": union(embers, ruby), "silk": union(bodice, under),
            "gold": union(guard, net, jewel, girdle), "linen": fan, "leather": union(gloves, b.boot)}


def dean(p, across):
    """Master Crake, warlock: thirty years a teacher, and still dressed for a lecture."""
    b = body(p, girth=-0.008, shoulders=-0.010, jaw=-0.010, nose=0.012, brow=0.006)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    robe = within(blend([b.torso - 0.008, skirt(p, 1.08, 0.04, 0.128, 0.215, 0.050)], 0.035), z - 1.47, 0.05 - z)
    studs = union(*[ellipsoid(p, (0, -0.122 - 0.010 * np.sin((h - 1.0) * 7), h), (0.0075, 0.0075, 0.0075)) for h in np.linspace(1.06, 1.42, 13)])
    parting = 0.070 + 0.070 * np.clip((1.40 - z) / 1.2, 0, 1)
    gown = draped(p, angle, 1.482, 0.06, np.where(y < 0.02, parting - x, -1.0), 0.010, 0.020)
    sleeves = long_sleeves(p, 0.105)
    # A scholar's hood of black fur lies on his shoulders.
    tippet = within(blend([ellipsoid(p, (0, 0.020, 1.435), (0.190, 0.140, 0.062)), limb(p, (0.055, -0.105, 1.40), (0.090, -0.150, 0.98), 0.036, 0.034)], 0.04), np.where((y < -0.03) & (z < 1.44), 0.028 - x, -1.0), z - 1.495)
    tippet = tippet + 0.004 * np.sin(85 * z + 20 * x) * np.sin(80 * x)
    # A black cap with flaps over the ears, as old men of learning wore it.
    cap = blend([within(ellipsoid(p, (0, 0.022, 1.690), (0.103, 0.118, 0.112)), 1.690 - 0.35 * (y + 0.02) - z), limb(p, (0.088, 0.030, 1.690), (0.086, 0.036, 1.590), 0.030, 0.022)], 0.02)
    # It is soft, and four-cornered only from long use.
    cap = blend([cap, ellipsoid(p, (0.030, 0.030, 1.772), (0.076, 0.090, 0.026))], 0.04)
    beard = blend([ellipsoid(p, (0, -0.074, 1.545), (0.046, 0.034, 0.034)), limb(p, (0.020, -0.090, 1.535), (0.016, -0.140, 1.260), 0.044, 0.022), limb(p, (0.006, -0.106, 1.594), (0.044, -0.098, 1.555), 0.011, 0.007)], 0.022)
    hair = union(blend([b.hair, limb(p, (0.066, 0.055, 1.62), (0.078, 0.060, 1.49), 0.032, 0.022)], 0.02), beard) + 0.0032 * np.sin(150 * x + 22 * z + 3 * np.sin(24 * z))
    # Spectacles of horn.
    rims = np.hypot(np.hypot(x - 0.032, z - 1.642) - 0.0205, y + 0.112) - 0.0036
    rims = union(rims, limb(p, (0, -0.120, 1.648), (0.014, -0.113, 1.648), 0.0032, 0.0032), limb(p, (0.052, -0.108, 1.645), (0.086, 0.000, 1.648), 0.0026, 0.0026))
    chain = union(*[ellipsoid(p, (0.095 * t, -0.158 + 0.030 * t ** 2, 1.215 + 0.200 * t), (0.0080, 0.0070, 0.0100)) for t in np.linspace(0, 1, 15)])
    seal = ellipsoid(signed, (0, -0.168, 1.208), (0.030, 0.010, 0.030))
    book = box(signed, (0.165, -0.115, 0.900), (0.030, 0.056, 0.076), 0.008)
    leaves = box(signed, (0.165, -0.115, 0.900), (0.0235, 0.0585, 0.071), 0.002)
    clasps = union(*[box(signed, (0.168, -0.171, h), (0.030, 0.006, 0.006), 0.002) for h in (0.870, 0.930)])
    return {"skin": union(b.head, b.hand), "eye": b.eye, "hair": hair, "gown": robe, "cloth": union(gown, sleeves), "fur": tippet, "hat": cap, "rims": rims,
            "metal": union(chain, seal, studs, clasps), "leather": union(book, shoes(p)), "paper": leaves}


def gardener(p, across):
    """Brother Fenn, druid: a monk whose garden has begun to grow on him."""
    b = body(p, girth=0.014, shoulders=0.010, jaw=0.006, nose=0.004, brow=0.005)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    torn = 0.030 * np.sin(5 * angle + 2) + 0.018 * np.sin(14 * angle)
    habit = blend([b.torso - 0.014, skirt(p, 1.10, 0.08, 0.156, 0.250, 0.050)], 0.035)
    habit = within(habit, z - 1.465, 0.12 + torn - z)
    sleeves = long_sleeves(p, 0.092)
    scapular = within(habit - 0.007, x - 0.098 - 0.02 * (1.4 - z), z - 1.44, 0.20 + torn - z)
    # The hood lies back, full of moss, and more of it hangs from the shoulders like a mantle.
    cape = blend([ellipsoid(p, (0, 0.030, 1.420), (0.222, 0.158, 0.080)), limb(p, (0.10, 0.040, 1.42), SHOULDER + (0.062, 0.006, -0.090), 0.090, 0.082),
                  limb(p, (0.0, 0.130, 1.46), (0.0, 0.150, 1.02), 0.085, 0.060), limb(p, (0.09, 0.11, 1.35), (0.11, 0.14, 0.86), 0.075, 0.045)], 0.05)
    lumps = 0.010 * np.sin(38 * x + 9 * z) * np.sin(41 * z + 15 * y) + 0.006 * np.sin(83 * across + 60 * z)
    hem = np.where(y < 0.02, 1.250 + 0.06 * np.sin(8 * angle) + 0.03 * np.sin(23 * angle), 0.90 + 0.07 * np.sin(11 * angle)) - z
    moss = within(cape - 0.016 + lumps, hem, np.where(y < 0, z - 1.475, z - 1.545), -limb(p, (0, 0.004, 1.44), (0, -0.030, 1.62), 0.072, 0.090))
    # Ivy up one arm and round the neck, and roots down the skirt.
    vine = union(*[limb(signed, a, c, 0.0075, 0.0065) for a, c in zip(*[iter_pairs(k) for k in (0, 1)])])
    leaves = []
    for i, q in enumerate(IVY[:-1]):
        for k in range(4):
            t, turn = k / 4, 2.4 * (4 * i + k)
            at = np.array(q) * (1 - t) + np.array(IVY[i + 1]) * t + np.array((0.026 * np.cos(turn), -0.006, 0.030 * np.sin(turn)))
            leaves.append(ellipsoid(signed, at, (0.017 + 0.005 * np.sin(turn * 3), 0.007, 0.019 + 0.005 * np.cos(turn * 5))))
    leaves = union(*leaves)
    roots = union(*[limb(signed, (sx, -0.160, 0.86), (sx * 1.5 + 0.02, -0.235, 0.36), 0.009, 0.004) for sx in (-0.10, -0.03, 0.05, 0.12)]) + 0.003 * np.sin(50 * z)
    fringe = within(b.hair - 0.006, -within(ellipsoid(p, (0, 0.030, 1.790), (0.076, 0.082, 0.070))), z - 1.752) + 0.003 * np.sin(140 * x + 30 * z)
    beard = blend([ellipsoid(p, (0, -0.066, 1.545), (0.054, 0.042, 0.040)), limb(p, (0.020, -0.090, 1.53), (0.028, -0.125, 1.35), 0.040, 0.016), limb(p, (0.070, -0.012, 1.62), (0.045, -0.062, 1.55), 0.016, 0.022)], 0.02) + 0.005 * np.sin(95 * x + 38 * z)
    rope = union(skirt(p, 1.040, 1.010, 0.176, 0.178, 0.0), limb(signed, (0.060, -0.175, 1.02), (0.070, -0.232, 0.56), 0.010, 0.010))
    shears = union(limb(signed, (-0.165, -0.120, 1.00), (-0.180, -0.140, 0.80), 0.010, 0.004), limb(signed, (-0.180, -0.110, 1.00), (-0.172, -0.140, 0.80), 0.010, 0.004))
    return {"skin": union(b.head, b.hand, bare_feet(p)), "eye": b.eye, "hair": union(fringe, beard), "cloth": union(habit, sleeves), "scapular": scapular, "moss": moss,
            "vine": union(vine, roots), "leaf": leaves, "rope": rope, "metal": shears, "hose": b.legs}


# Where ivy climbs: over the left shoulder, round the neck and down the right breast.
IVY = [(0.300, -0.020, 1.350), (0.255, -0.070, 1.395), (0.200, -0.085, 1.440), (0.150, -0.105, 1.440), (0.100, -0.130, 1.420), (0.050, -0.150, 1.385), (0.000, -0.162, 1.340),
       (-0.050, -0.172, 1.290), (-0.085, -0.176, 1.230), (-0.080, -0.176, 1.170), (-0.115, -0.172, 1.110)]


def iter_pairs(end):
    return IVY[end:len(IVY) - 1 + end]


def wrecker(p, across):
    """The Widow Carrow, sea witch: in the black she has worn for a great many sailors."""
    b = body(p, girth=0.002, shoulders=-0.012, hips=0.016, bust=0.002, jaw=-0.008, nose=0.010, brow=0.001)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    gown = blend([b.torso - 0.009, skirt(p, 1.07, 0.04, 0.132, 0.265, 0.060)], 0.035)
    gown = within(gown, z - 1.45, 0.05 + 0.02 * np.sin(8 * angle) - z)
    sleeves = blend([b.upper_arm - 0.012, limb(p, ELBOW, WRIST - ARM * 0.03, 0.054, 0.046)], 0.03)
    parting = 0.048 + 0.16 * np.clip((1.38 - z) / 1.0, 0, 1)
    ragged = 0.05 * np.abs(np.sin(6 * angle)) + 0.03 * np.sin(19 * angle)
    cloak = within(draped(p, angle, 1.480, 0.10, np.where(y < 0.02, parting - x, -1.0), 0.010), 0.14 + ragged - z)
    # Weed has caught in the cloak and hangs from it in ribbons.
    weed = within(cloak - 0.007 - 0.003 * np.sin(70 * z), np.abs(np.sin(8.5 * angle + 0.9 * np.sin(6 * z))) * 0.10 - 0.030 * np.clip((1.36 - z) * 1.6, 0, 1), z - 1.32)
    # A widow's white barbe, pleated under the chin, and a black hood over it.
    barbe = blend([limb(p, (0, 0.010, 1.46), (0, -0.006, 1.590), 0.092, 0.079), limb(p, (0, -0.040, 1.45), (0, -0.070, 1.36), 0.088, 0.070), ellipsoid(p, (0.05, -0.030, 1.420), (0.110, 0.095, 0.050))], 0.04)
    barbe = barbe + 0.0016 * np.sin(170 * x) * np.clip((1.53 - z) * 12, 0, 1)
    barbe = within(barbe, np.where(y < -0.02, z - 1.568 - 1.1 * np.clip(x - 0.030, 0, 1), z - 1.640), 1.300 + 0.35 * x - z)
    hood, face = cowl(p, angle, 0.006)
    edge = within(hood - 0.005, face - 0.012, -face - 0.006, 1.50 - z)
    hair = limb(p, (0.012, -0.070, 1.738), (0.066, -0.048, 1.680), 0.015, 0.015) + 0.002 * np.sin(170 * x + 50 * z)
    # The lantern she hung on the cliff.
    at = np.array([0.185, -0.120, 0.800], np.float32)
    frame = union(box(signed, at + (0, 0, 0.062), (0.040, 0.040, 0.010), 0.004), box(signed, at - (0, 0, 0.062), (0.044, 0.044, 0.008), 0.004), limb(signed, at + (0, 0, 0.070), at + (0, 0, 0.105), 0.030, 0.006),
                  limb(signed, at + (0, 0, 0.105), (0.160, -0.110, 1.02), 0.0045, 0.0045), *[limb(signed, at + (i, j, -0.06), at + (i, j, 0.06), 0.0055, 0.0055) for i in (-0.034, 0.034) for j in (-0.034, 0.034)])
    flame = box(signed, at, (0.031, 0.031, 0.056), 0.004)
    belt = skirt(p, 1.040, 1.008, 0.148, 0.150, 0.0)
    rings = union(*[ring(signed, (-0.110 - 0.010 * i, -0.130, 0.965 - 0.034 * i), 0.012, 0.0035) for i in range(4)])
    return {"skin": union(b.head, b.hand), "eye": b.eye, "hair": hair, "gown": union(gown, sleeves), "cloth": cloak, "weed": weed, "linen": union(barbe, edge), "hood": hood,
            "metal": frame, "ember": flame, "gold": rings, "leather": union(belt, b.boot)}


def astrologer(p, across):
    """Piers Gaunt, augur: a king's stargazer, before the king was shown the moon through a tube."""
    b = body(p, girth=-0.014, shoulders=-0.006, jaw=-0.012, nose=0.011, brow=0.003)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    robe = within(blend([b.torso - 0.008, skirt(p, 1.09, 0.03, 0.122, 0.205, 0.045)], 0.035), z - 1.50, 0.04 - z)
    collar = within(limb(p, (0, 0.018, 1.44), (0, 0.010, 1.545), 0.080, 0.071), z - 1.540)
    parting = 0.040 + 0.085 * np.clip((1.40 - z) / 1.2, 0, 1)
    coat = draped(p, angle, 1.482, 0.05, np.where(y < 0.02, parting - x, -1.0), 0.007)
    border = within(coat - 0.004, np.where(y < 0.02, x - parting - 0.020, 1.0), z - 1.45)
    hem = within(coat - 0.004, np.abs(z - 0.115) - 0.018)
    # Constellations in silver thread, with the stars picked out.
    a, h = angle / 0.42, z / 0.19
    cell = np.stack([np.floor(a), np.floor(h)], -1)
    jitter = np.sin(cell[..., 0] * 12.99 + cell[..., 1] * 78.23) * 43758.5
    jitter = jitter - np.floor(jitter)
    star = np.hypot((a - cell[..., 0] - 0.25 - 0.5 * jitter) * 0.075, (z - (cell[..., 1] + 0.25 + 0.5 * ((jitter * 7.3) % 1)) * 0.19)) - 0.0035 - 0.003 * jitter
    stars = within(coat - 0.003, star, z - 1.38)
    sleeves = long_sleeves(p, 0.084)
    # An astrolabe on his breast, whose sky is no longer the true one.
    disc = within(np.hypot(across, z - 1.235) - 0.056, np.abs(y + 0.137) - 0.007)
    hub = within(np.abs(np.hypot(across - 0.008, z - 1.245) - 0.031) - 0.004, np.abs(y + 0.140) - 0.009)
    rule = within(np.abs((across * 0.8 + (z - 1.235) * 0.6)) - 0.0045, np.hypot(across, z - 1.235) - 0.055, np.abs(y + 0.142) - 0.010)
    chain = union(*[ellipsoid(p, (0.060 * t, -0.142 + 0.032 * t ** 2, 1.292 + 0.150 * t), (0.0060, 0.0055, 0.0085)) for t in np.linspace(0, 1, 13)])
    # Long pale hair, a close black cap, and nothing in his face that has slept.
    hair = blend([b.hair - 0.002, limb(p, (0.066, 0.030, 1.66), (0.096, 0.022, 1.36), 0.032, 0.020), limb(p, (0, 0.080, 1.66), (0, 0.125, 1.28), 0.068, 0.060)], 0.03) + 0.0030 * np.sin(125 * x + 14 * z)
    cap = within(ellipsoid(p, (0, 0.022, 1.690), (0.099, 0.113, 0.106)), 1.715 - 0.20 * (y + 0.02) - z)
    belt = skirt(p, 1.045, 1.015, 0.136, 0.138, 0.0)
    scrolls = union(*[limb(signed, (0.140 + 0.022 * i, -0.090 + 0.030 * i, 1.03), (0.150 + 0.030 * i, -0.105 + 0.030 * i, 0.76), 0.0140, 0.0140) for i in range(2)])
    return {"skin": union(b.head, b.hand), "eye": b.eye, "hair": hair, "gown": union(robe, collar), "cloth": union(coat, sleeves), "stars": stars, "border": union(border, hem), "gold": union(disc, hub, rule, chain),
            "hat": cap, "leather": union(belt, shoes(p)), "paper": scrolls}


GLOW = (0.300, 0.420, 0.120)

DARKFOLK = {
    "acolyte": Look(acolyte, {
        "skin": (0.290, 0.215, 0.175), "hair": (0.050, 0.040, 0.034), "cloth": (0.034, 0.031, 0.038), "hood": (0.024, 0.022, 0.028), "linen": (0.300, 0.280, 0.240),
        "stole": (0.120, 0.112, 0.105), "glow": GLOW, "rope": (0.170, 0.140, 0.095), "metal": (0.130, 0.130, 0.135), "leather": (0.040, 0.026, 0.020), "paper": (0.360, 0.310, 0.220),
    }, ("cloth", "stole", "glow", "rope", "metal"), {"cloth": (0.40, 0.05, (0.055, 0.047, 0.038))}, {"rope": "rope", "stole": "linen", "hood": "wool", "glow": "glass"}, brows=(0.050, 0.040, 0.034)),
    "sworn": Look(sworn, {
        "skin": (0.300, 0.230, 0.200), "eye": (0.010, 0.010, 0.010), "metal": (0.022, 0.022, 0.026), "mail": (0.045, 0.045, 0.049), "cloth": (0.022, 0.019, 0.023), "sash": (0.100, 0.090, 0.110),
        "leather": (0.034, 0.022, 0.018), "hose": (0.026, 0.023, 0.024),
    }, ("cloth",), {}, {"mail": "iron", "sash": "wool", "hose": "wool"}),
    "adept": Look(adept, {
        "skin": (0.290, 0.200, 0.155), "hair": (0.170, 0.120, 0.095), "cloth": (0.030, 0.022, 0.036), "gown": (0.022, 0.020, 0.024), "fur": (0.075, 0.066, 0.062), "collar": (0.036, 0.026, 0.044),
        "metal": (0.170, 0.165, 0.160), "glow": GLOW, "leather": (0.036, 0.024, 0.020),
    }, ("cloth", "gown", "fur"), {}, {"fur": "fur", "collar": "wool", "cloth": "wool", "glow": "glass"}, brows=(0.040, 0.034, 0.032), man=1.0),
    "pyre_lady": Look(pyre_lady, {
        "skin": (0.380, 0.255, 0.205), "lips": (0.260, 0.080, 0.070), "hair": (0.210, 0.070, 0.026), "velvet": (0.120, 0.014, 0.012), "silk": (0.080, 0.074, 0.072), "gold": (0.260, 0.165, 0.065),
        "ember": (0.900, 0.220, 0.030), "linen": (0.300, 0.285, 0.270), "leather": (0.022, 0.016, 0.016),
    }, ("velvet", "silk", "ember", "gold"), {"velvet": (0.80, 0.30, (0.012, 0.010, 0.010)), "silk": (0.55, 0.15, (0.014, 0.012, 0.012))}, {}, brows=(0.150, 0.055, 0.024), woman=1.0),
    "dean": Look(dean, {
        "skin": (0.310, 0.205, 0.155), "hair": (0.360, 0.350, 0.330), "gown": (0.050, 0.018, 0.022), "cloth": (0.018, 0.016, 0.020), "fur": (0.034, 0.030, 0.030), "hat": (0.016, 0.014, 0.017),
        "rims": (0.070, 0.045, 0.026), "metal": (0.210, 0.180, 0.110), "leather": (0.050, 0.028, 0.020), "paper": (0.380, 0.330, 0.230),
    }, ("cloth", "gown", "fur"), {}, {"fur": "fur", "rims": "bone"}, brows=(0.300, 0.290, 0.270), man=0.6),
    "gardener": Look(gardener, {
        "skin": (0.270, 0.205, 0.140), "hair": (0.070, 0.058, 0.038), "cloth": (0.055, 0.044, 0.030), "scapular": (0.040, 0.034, 0.026), "moss": (0.046, 0.060, 0.020), "vine": (0.090, 0.062, 0.036),
        "leaf": (0.022, 0.044, 0.016), "rope": (0.200, 0.160, 0.095), "metal": (0.150, 0.110, 0.085), "hose": (0.060, 0.050, 0.036),
    }, ("cloth", "scapular", "vine", "rope"), {"cloth": (0.60, 0.12, (0.040, 0.034, 0.022))}, {"moss": "shaggy", "vine": "wood", "leaf": "leather", "rope": "rope"}, brows=(0.080, 0.075, 0.045), man=1.0),
    "wrecker": Look(wrecker, {
        "skin": (0.290, 0.215, 0.175), "hair": (0.330, 0.330, 0.315), "gown": (0.022, 0.026, 0.028), "cloth": (0.012, 0.016, 0.018), "weed": (0.036, 0.046, 0.018), "linen": (0.270, 0.262, 0.235),
        "hood": (0.012, 0.014, 0.016), "metal": (0.120, 0.090, 0.060), "ember": (0.850, 0.420, 0.110), "gold": (0.300, 0.200, 0.080), "leather": (0.026, 0.022, 0.020),
    }, ("cloth", "gown", "weed", "metal", "ember"), {"gown": (0.45, 0.05, (0.050, 0.054, 0.048))}, {"weed": "leather", "cloth": "silk", "hood": "wool"}, brows=(0.200, 0.195, 0.180), woman=0.7),
    "astrologer": Look(astrologer, {
        "skin": (0.330, 0.245, 0.205), "hair": (0.460, 0.440, 0.380), "gown": (0.030, 0.030, 0.040), "cloth": (0.014, 0.022, 0.060), "stars": (0.420, 0.440, 0.470), "border": (0.200, 0.150, 0.070),
        "gold": (0.300, 0.200, 0.080), "hat": (0.014, 0.014, 0.022), "leather": (0.040, 0.028, 0.022), "paper": (0.400, 0.350, 0.250),
    }, ("cloth", "gown", "stars", "border"), {}, {"cloth": "velvet", "border": "gold", "stars": "silk"}, brows=(0.330, 0.310, 0.260), man=0.6),
}

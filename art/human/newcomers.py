"""More looks for the Druid, the Sea Witch, the Augur and the Warlock. See squad.py for how these work."""

import numpy as np

from body import (ANKLE, ARM, BALL, ELBOW, HIP, KNEE, KNUCKLES, PALM, SHOULDER, TOE, WRIST, blend, body, ellipsoid, limb, skirt)
from squad import (Look, along_arm, bare_feet, bell, box, noblewoman, slashed, union, with_x, within)


def ring(p, centre, radius, thick, tilt=0.0, stretch=1.0):
    """A hoop round the body, such as a necklace, lower at the front if tilted."""
    q = p - np.asarray(centre, np.float32)
    level = q[..., 2] - tilt * q[..., 1]
    return np.hypot(np.hypot(q[..., 0] / stretch, q[..., 1]) - radius, level) - thick


# Where the floats sit along the fisherman's net, across his chest and back.
FLOATS = ((0.096, -0.148, 1.385), (0.020, -0.172, 1.250), (-0.062, -0.172, 1.115), (0.060, 0.174, 1.320), (-0.050, 0.160, 1.130))


def hillwoman(p, across):
    """Druid: a woman of the western hills, in a saffron shirt, a laced wool gown and a fallow deer's hide."""
    b = body(p, girth=0.004, shoulders=-0.006, hips=0.018, bust=0.012, jaw=-0.006, nose=0.004, brow=-0.002)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    # The gown is sleeveless, cut low and laced under the bust, with a great many gores in the skirt.
    skirts = skirt(p, 1.10, 0.26, 0.128, 0.265, 0.060)
    pleats = 0.004 * np.sin(44 * angle) * np.clip((1.06 - z) * 4, 0, 1)
    gown = blend([b.torso - 0.009, skirts + pleats], 0.03)
    neckline = np.where(y < 0.02, 1.235 + 0.85 * np.abs(x - 0.005) - z, 1.0)
    gown = within(gown, z - 1.405, -neckline, 0.27 + 0.010 * np.sin(9 * angle) - z)
    laces = [limb(p, (0, -0.128 + 0.020 * i, 1.215 - 0.045 * i), (0.034, -0.120 + 0.020 * i, 1.200 - 0.045 * i), 0.0045, 0.0045) for i in range(3)]
    border = within(gown - 0.004, np.abs(z - 0.315) - 0.012)
    # The saffron shirt shows at the breast and hem, and its sleeves hang almost to the knee.
    shirt = within(blend([b.torso - 0.004, skirt(p, 1.06, 0.12, 0.110, 0.225, 0.085)], 0.03), z - 1.425, 0.13 + 0.010 * np.sin(11 * angle) - z)
    sleeve = blend([b.upper_arm - 0.012, limb(p, ELBOW, WRIST - ARM * 0.05, 0.056, 0.070)], 0.03)
    sleeve = within(sleeve, (p - (WRIST - ARM * 0.055)) @ ARM, z - 1.40)
    fall_from = ELBOW * 0.55 + WRIST * 0.45
    drape = blend([limb(p, ELBOW - (0, 0, 0.02), fall_from - (0, 0, 0.21), 0.044, 0.026),
                   limb(p, WRIST - ARM * 0.09, fall_from - (0, 0, 0.21), 0.050, 0.026)], 0.05)
    drape = drape + 0.004 * np.sin(70 * x + 20 * z)
    sleeves = blend([sleeve, drape], 0.03)
    # A dappled hide over the left shoulder, its forelegs knotted on the right breast.
    slope = z - 1.31 - 0.42 * across
    hide = blend([b.torso - 0.024, along_arm(p, 0.0, 0.30, 0.074, 0.070),
                  limb(p, (0, 0.045, 1.47), (0.12, 0.022, 1.435), 0.060, 0.062),
                  limb(p, (0.05, 0.120, 1.30), (0.06, 0.165, 0.80), 0.085, 0.060)], 0.045)
    ragged = 0.012 * np.sin(13 * angle) + 0.007 * np.sin(31 * angle)
    front = np.where(y < 0.03, -(slope + ragged) + 0.040, 0.80 + 0.35 * np.abs(across + 0.02) + ragged - z)
    hide = within(hide, z - 1.505 + 0.12 * np.clip(-y, 0, 1), front, np.where(y < 0.03, slope - 0.30, -1.0))
    knot = union(ellipsoid(signed, (-0.070, -0.135, 1.275), (0.028, 0.024, 0.024)),
                 limb(signed, (-0.070, -0.140, 1.275), (-0.098, -0.150, 1.170), 0.013, 0.009),
                 limb(signed, (-0.066, -0.142, 1.275), (-0.052, -0.156, 1.185), 0.013, 0.009))
    # Red hair going grey: two long plaits in front, and the rest loose behind.
    hair = blend([b.hair - 0.004, limb(p, (0.060, 0.030, 1.66), (0.078, 0.040, 1.50), 0.040, 0.036),
                  limb(p, (0.0, 0.080, 1.66), (0.0, 0.115, 1.36), 0.066, 0.070),
                  limb(p, (0.035, 0.100, 1.45), (0.050, 0.135, 1.16), 0.052, 0.020)], 0.025)
    hair = hair + 0.0030 * np.sin(120 * x + 34 * z + 3 * np.sin(20 * z))
    plait = blend([limb(p, (0.080, -0.020, 1.60), (0.088, -0.095, 1.44), 0.021, 0.022),
                   limb(p, (0.088, -0.095, 1.44), (0.094, -0.158, 1.13), 0.022, 0.012)], 0.02)
    plait = plait + 0.0045 * np.abs(np.sin(52 * z + np.where(x > 0.09, 1.2, 0.0)))
    ties = within(plait - 0.004, np.abs(z - 1.165) - 0.010)
    torc = within(ring(p, (0, 0.016, 1.462), 0.079, 0.0085, 0.42, 1.04), 0.014 - np.where(y < 0, x, 1.0))
    knobs = ellipsoid(p, (0.016, -0.062, 1.431), (0.013, 0.012, 0.013))
    belt = skirt(p, 1.045, 1.018, 0.148, 0.151, 0.0)
    herbs = blend([limb(signed, (0.150, -0.085, 1.01), (0.172, -0.100, 0.875), 0.013, 0.034)], 0.01) + 0.006 * np.sin(150 * z + 60 * across)
    # A small sickle, for cutting what the spells need.
    q = signed - np.array([-0.178, -0.065, 0.900], np.float32)
    sickle = within(np.hypot(np.hypot(q[..., 1], q[..., 2]) - 0.062, q[..., 0] * 1.6) - 0.008, -q[..., 2] - 0.030)
    grip = limb(signed, (-0.172, -0.128, 0.885), (-0.166, -0.130, 0.985), 0.011, 0.012)
    return {
        "skin": union(b.head, b.hand, bare_feet(p), b.legs, b.torso, b.forearm), "eye": b.eye, "hair": union(hair, plait),
        "gown": gown, "border": border, "saffron": union(shirt, sleeves), "hide": union(hide, knot),
        "gold": union(torc, knobs), "leather": union(belt, grip, ties, *laces), "herbs": herbs, "metal": sickle,
    }


def seeress(p, across):
    """Augur: a blind seeress of the north, dressed as the sagas describe one, with a raven to see for her."""
    b = body(p, girth=-0.006, shoulders=-0.006, hips=0.012, bust=0.006, jaw=-0.010, nose=0.008, brow=-0.002)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    gown = blend([b.torso - 0.006, skirt(p, 1.06, 0.05, 0.114, 0.215, 0.060)], 0.03)
    gown = within(gown, z - 1.45, 0.07 - z)
    sleeve = blend([b.upper_arm - 0.010, limb(p, ELBOW, WRIST - ARM * 0.02, 0.049, 0.045)], 0.03)
    # The blue mantle falls straight from the shoulders, open at the front, with stones down to the hem.
    cloak = blend([ellipsoid(p, (0, 0.026, 1.405), (0.196, 0.132, 0.090)),
                   limb(p, (0.08, 0.020, 1.445), SHOULDER + (0.056, 0.004, -0.060), 0.088, 0.086),
                   limb(p, (0.110, 0.070, 1.34), (0.180, 0.110, 0.12), 0.115, 0.130),
                   limb(p, (0.0, 0.095, 1.34), (0.0, 0.165, 0.12), 0.115, 0.135)], 0.06)
    folds = 0.0075 * np.sin(17 * angle + 0.8 * np.sin(5 * z)) * np.clip((1.36 - z) * 2.5, 0, 1)
    gap = 0.050 + 0.115 * np.clip((1.40 - z) / 0.65, 0, 1)
    opening = np.where(y < 0.02, gap - x, -1.0)
    cloak = within(cloak + folds, z - 1.485, opening, 0.075 - z)
    edge = within(cloak - 0.004, np.where(y < 0.02, x - gap - 0.024, 1.0), z - 1.335)
    heights = np.linspace(1.30, 0.16, 11)
    along = np.clip((1.40 - heights) / 0.65, 0, 1) * 0.115 + 0.066
    row = np.argmin(np.abs(z[..., None] - heights.astype(np.float32)), -1)
    offset = np.hypot(z - heights.astype(np.float32)[row], x - along.astype(np.float32)[row])
    stones = within(cloak - 0.010, offset - 0.0105, y)
    # A black lambskin hood, turned back to show its white catskin lining.
    hood = blend([ellipsoid(p, (0, 0.030, 1.678), (0.118, 0.130, 0.128)),
                  limb(p, (0, 0.042, 1.62), (0, 0.040, 1.47), 0.116, 0.114),
                  ellipsoid(p, (0, 0.022, 1.452), (0.168, 0.128, 0.052))], 0.035)
    curls = 0.004 * np.sin(95 * x + 20 * y) * np.sin(95 * z + 30 * y)
    face = ellipsoid(p, (0, -0.110, 1.615), (0.070, 0.105, 0.108))
    hole = face
    lamb = within(-blend([-(hood + curls), hole], 0.012), 1.415 + 0.015 * np.sin(9 * angle) - z)
    trim = within(hood - 0.008, hole - 0.011, -hole - 0.010, 1.44 - z)
    # Pale hair, parted under the hood.
    hair = blend([b.hair - 0.002, limb(p, (0.012, -0.066, 1.735), (0.074, -0.034, 1.660), 0.016, 0.018),
                  limb(p, (0.074, -0.034, 1.660), (0.078, -0.020, 1.600), 0.016, 0.012)], 0.015) + 0.002 * np.sin(170 * x + 50 * z)
    # Strings of glass beads between two brooches.
    brooch = ellipsoid(p, (0.076, -0.118, 1.352), (0.024, 0.015, 0.031))
    beads = []
    for drop, count in ((0.030, 7), (0.062, 9)):
        for t in np.linspace(0, 1, count):
            beads.append(ellipsoid(p, (0.070 * t, -0.128 - 0.006 * (1 - t), 1.335 - drop * (1 - t * t)), (0.0085, 0.0085, 0.0085)))
    gloves = blend([limb(p, WRIST - ARM * 0.085, WRIST, 0.050, 0.043), b.hand - 0.005], 0.012)
    belt = skirt(p, 1.050, 1.015, 0.130, 0.132, 0.0)
    pouch = box(signed, (0.075, -0.150, 0.940), (0.055, 0.028, 0.065), 0.024)
    shoes = b.boot - 0.004 + 0.003 * np.sin(120 * x) * np.sin(110 * z)
    # The raven, on her left shoulder.
    raven = blend([limb(signed, (0.176, 0.040, 1.568), (0.180, -0.008, 1.628), 0.036, 0.034),
                   ellipsoid(signed, (0.182, -0.030, 1.664), (0.026, 0.031, 0.026))], 0.02)
    tail = limb(signed, (0.176, 0.055, 1.560), (0.170, 0.158, 1.470), 0.026, 0.013)
    wings = blend([limb(signed, (0.209, 0.004, 1.622), (0.200, 0.120, 1.500), 0.019, 0.008),
                   limb(signed, (0.147, 0.004, 1.622), (0.148, 0.120, 1.500), 0.019, 0.008)], 0.004)
    bird = blend([raven, tail, wings], 0.008) + 0.0016 * np.sin(130 * z + 80 * y)
    bill = blend([limb(signed, (0.183, -0.055, 1.664), (0.186, -0.096, 1.652), 0.0105, 0.0035),
                  limb(signed, (0.168, 0.018, 1.535), (0.168, 0.010, 1.500), 0.006, 0.006),
                  limb(signed, (0.190, 0.018, 1.535), (0.190, 0.010, 1.500), 0.006, 0.006)], 0.002)
    return {
        "skin": b.head, "eye": b.eye, "hair": hair, "gown": union(gown, sleeve), "cloth": cloak, "border": edge, "stones": stones,
        "lamb": lamb, "cat": union(trim, gloves), "gold": brooch, "glass": union(*beads), "leather": union(belt, pouch), "calf": shoes,
        "raven": bird, "beak": bill,
    }


def huntress(p, across):
    """Augur: a girl who played Diana in a masque, and still wears what she wore for it."""
    b = body(p, girth=-0.013, shoulders=-0.020, hips=-0.004, bust=-0.010, jaw=-0.014, nose=-0.008, brow=-0.0055)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    # One length of white linen, pinned at the shoulders, bloused over the belt and cut to the knee to run in.
    pleats = 0.0035 * np.sin(38 * angle + 2 * np.sin(7 * z))
    skirts = skirt(p, 1.06, 0.50, 0.130, 0.200, 0.060) + pleats * np.clip((1.04 - z) * 6, 0, 1)
    blouse = ellipsoid(p, (0, 0.006, 1.098), (0.164, 0.128, 0.056)) + pleats
    top = b.torso - 0.011 + 0.0022 * np.sin(95 * x + 14 * z) * np.clip((1.42 - z) * 6, 0, 1)
    chiton = blend([top, skirts, blouse], 0.025)
    neckline = np.where(y < 0.02, 1.402, 1.420) + 2.6 * np.minimum(x, 0.128) ** 2 - 0.9 * np.maximum(x - 0.128, 0)
    armhole = x - 0.152 - 0.9 * np.clip(1.34 - z, 0, 1)
    hem = 0.515 + 0.008 * np.sin(9 * angle)
    chiton = within(chiton, z - neckline, armhole, hem - z)
    border = within(chiton - 0.003, np.abs(z - hem - 0.026) - 0.008)
    pins = ellipsoid(p, (0.122, -0.034, 1.440), (0.015, 0.014, 0.015))
    belt = within(chiton - 0.012, np.abs(z - 1.036) - 0.017)
    buckle = ellipsoid(signed, (0, -0.142, 1.036), (0.020, 0.012, 0.020))
    # A hunting horn on a strap from the right shoulder.
    strap = within(chiton - 0.007, np.abs(across * 0.80 + (z - 1.22) * 0.60) - 0.012, 1.05 - z)
    horn = blend([limb(signed, (0.205, 0.020, 0.985), (0.222, -0.050, 0.905), 0.012, 0.018),
                  limb(signed, (0.222, -0.050, 0.905), (0.220, -0.135, 0.925), 0.018, 0.030)], 0.012)
    bands = union(*[within(horn - 0.003, np.abs(y - at) - 0.005) for at in (0.005, -0.060, -0.140)])
    # Soft boots, laced up the front to the calf.
    boot = blend([b.boot - 0.001, within(b.legs - 0.010, z - 0.385)], 0.015)
    cuff = within(b.legs - 0.017, np.abs(z - 0.372) - 0.016)
    weave = np.minimum(np.abs(np.sin(34 * z + 26 * (x - 0.107))), np.abs(np.sin(34 * z - 26 * (x - 0.107))))
    laces = within(boot - 0.004, weave * 0.03 - 0.006, y + 0.012, np.abs(x - 0.107) - 0.030, 0.11 - z, z - 0.350)
    arm = blend([b.upper_arm + 0.005, b.forearm + 0.001], 0.03)
    bracer = within(b.forearm - 0.007, (p - (WRIST - ARM * 0.030)) @ ARM, (WRIST - ARM * 0.150 - p) @ ARM)
    lips = union(ellipsoid(p, (0, -0.0945, 1.583), (0.019, 0.0095, 0.0054)), ellipsoid(p, (0, -0.0925, 1.573), (0.015, 0.0095, 0.0056)))
    # Hair bound up out of the way, with the moon she wore on the stage.
    strands = 0.0024 * np.sin(140 * x + 50 * z)
    knot = blend([ellipsoid(p, (0, 0.108, 1.738), (0.044, 0.042, 0.042)), limb(p, (0, 0.060, 1.735), (0, 0.10, 1.738), 0.034, 0.026)], 0.012)
    wisps = limb(p, (0.076, -0.026, 1.672), (0.079, -0.024, 1.612), 0.0060, 0.0025)
    hair = union(blend([b.hair, knot], 0.014) + strands, wisps)
    level = z - 1.733 - 0.25 * (y + 0.05)
    fillet = union(within(b.hair - 0.0045, np.abs(level) - 0.0050), within(knot - 0.003, np.abs(y - 0.082) - 0.006))
    q = signed - np.array([0, -0.070, 1.754], np.float32)
    disc = np.hypot(across, q[..., 2]) - 0.026
    bite = 0.0225 - np.hypot(across, q[..., 2] - 0.011)
    moon = within(disc, bite, np.abs(q[..., 1]) - 0.005)
    return {
        "skin": union(b.head, b.hand, arm, within(b.torso, 1.25 - z), b.legs), "lips": lips, "eye": b.eye, "hair": hair,
        "chiton": chiton, "border": border, "leather": union(belt, strap, boot, bracer), "cuff": union(cuff, laces),
        "horn": horn, "gold": union(pins, buckle, bands), "ribbon": fillet, "silver": moon,
    }


def fisherman(p, across):
    """Sea Witch: a fisherman off the skerries of the north, dressed as they were for the winter cod."""
    b = body(p, girth=0.013, shoulders=0.012, jaw=0.006, nose=0.009, brow=0.003)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    # A thick jersey, ribbed at the neck and cuffs.
    sleeve = blend([b.upper_arm - 0.013, limb(p, ELBOW, WRIST - ARM * 0.03, 0.062, 0.052)], 0.03)
    sleeve = within(sleeve + 0.003 * np.sin(55 * (p @ ARM)), (p - (WRIST - ARM * 0.035)) @ ARM)
    turned = p - (WRIST - ARM * 0.062)
    cuffs = within(limb(p, WRIST - ARM * 0.095, WRIST - ARM * 0.028, 0.061, 0.057) + 0.002 * np.sin(16 * np.arctan2(turned[..., 1], turned @ PALM)),
                   (p - (WRIST - ARM * 0.028)) @ ARM, (WRIST - ARM * 0.095 - p) @ ARM)
    neck = blend([limb(p, (0, 0.020, 1.445), (0, 0.010, 1.505), 0.094, 0.082), limb(p, (0, 0.016, 1.495), (0, 0.012, 1.505), 0.089, 0.089)], 0.012)
    neck = within(neck + 0.002 * np.sin(30 * angle), z - 1.528)
    jersey = blend([within(b.torso - 0.011, z - 1.475, 0.90 - z), sleeve], 0.02)
    # Over it, an apron of skins soaked in cod oil, from the breast to the knee, on two straps.
    stiff = 0.004 * np.sin(5 * angle + 9 * z) * np.clip((1.0 - z) * 5, 0, 1)
    apron = blend([b.torso - 0.019, ellipsoid(p, (0, 0.004, 1.12), (0.176, 0.136, 0.20)), skirt(p, 1.06, 0.50, 0.158, 0.228, 0.035)], 0.035) + stiff
    bib = np.where(y < 0.02, 1.335 - 0.5 * np.clip(x - 0.095, 0, 1), 1.20)
    hem = 0.545 + 0.010 * np.sin(5 * angle) + 0.004 * np.sin(17 * angle)
    apron = within(apron, z - bib, hem - z)
    seams = within(apron - 0.0035, union(np.abs(z - 0.775 - 0.012 * np.sin(3 * angle)) - 0.006, within(np.abs(x - 0.108) - 0.005, 0.76 - z, z - 1.0),
                                         within(np.abs(z - bib + 0.014) - 0.010, y - 0.02)))
    braces = within(b.torso - 0.020, np.abs(x - 0.092) - 0.017, 1.19 - z)
    # A length of net over the left shoulder, with its floats still on.
    slant = -across * 0.87 + (z - 1.215) * 0.50
    chest = union(b.torso, apron)
    wide = 0.050 + 0.012 * np.sin(19 * z + 2) + 0.008 * np.sin(43 * z)
    folds = 0.011 * np.abs(np.sin(58 * slant + 3 * np.sin(11 * z)))
    bundle = within(chest - 0.036 + folds + 0.45 * np.maximum(np.abs(slant) - 0.6 * wide, 0), np.abs(slant) - wide)
    along = across * 0.50 + z * 0.87
    mesh = np.minimum(np.abs(np.sin(75 * (along + slant))), np.abs(np.sin(75 * (along - slant))))
    net = bundle + 0.006 * np.clip(mesh * 1.6, 0, 1)
    corks = union(*[ellipsoid(signed, c, (0.030, 0.027, 0.030)) for c in FLOATS])
    # Boots to the thigh, folded down below the knee.
    boot = blend([b.boot - 0.006, within(b.legs - 0.017, z - 0.475)], 0.02)
    fold = within(b.legs - 0.030 - 0.10 * np.clip(z - 0.40, 0, 1), np.abs(z - 0.435) - 0.045 - 0.008 * np.sin(2 * np.arctan2(y, x - 0.103)))
    soles = within(b.boot - 0.012, z - 0.022, -z)
    # Tarred rope for a belt, a knife on it, and what he means to eat.
    belt = np.hypot(apron - 0.006, z - 1.035) - 0.013
    tail = limb(signed, (0.030, -0.166, 1.03), (0.044, -0.186, 0.86), 0.010, 0.011)
    knots = union(ellipsoid(signed, (0.030, -0.168, 1.035), (0.022, 0.018, 0.020)),
                  *[ellipsoid(signed, (0.030 + 0.014 * t, -0.168 - 0.018 * t, 1.03 - 0.17 * t), (0.017, 0.017, 0.015)) for t in (0.38, 0.68, 1.0)])
    sheath = blend([limb(signed, (-0.052, -0.164, 1.010), (-0.040, -0.190, 0.850), 0.018, 0.009)], 0.01)
    haft = limb(signed, (-0.053, -0.164, 1.020), (-0.062, -0.166, 1.100), 0.0115, 0.0140)
    fish = []
    for at, low, turned_by in (((0.140, -0.128, 1.000), 0.690, 0.018), ((0.188, -0.085, 1.000), 0.730, 0.026)):
        top, end = np.array(at), np.array((at[0] + turned_by, at[1] - 0.045, low))
        belly, thin = top * 0.70 + end * 0.30, top * 0.18 + end * 0.82
        fork = [limb(signed, thin, end + np.array((side * 0.034, -side * 0.012, -0.006)), 0.0085, 0.0065) for side in (-1, 1)]
        fins = [limb(signed, belly + np.array((side * 0.022, 0, 0)), belly + np.array((side * 0.050, 0, -0.055)), 0.008, 0.005) for side in (-1, 1)]
        fish += [blend([limb(signed, top, belly, 0.017, 0.032), limb(signed, belly, thin, 0.032, 0.0085), *fork, *fins], 0.010)]
    fish = union(*fish)
    # A knitted cap, turned up at the edge and slipping back.
    level = z - 1.712 - 0.16 * (y - 0.02)
    head = ellipsoid(p, (0, 0.022, 1.680), (0.099, 0.114, 0.112))
    cap = blend([within(head, 0.0 - level), ellipsoid(signed, (-0.010, 0.045, 1.785), (0.074, 0.088, 0.050)),
                 ellipsoid(signed, (-0.022, 0.100, 1.775), (0.044, 0.050, 0.040))], 0.030) + 0.0014 * np.sin(48 * angle)
    brim = within(head - 0.007, np.abs(level - 0.014) - 0.021) + 0.002 * np.sin(36 * angle)
    # Sandy hair and a broad beard, both stiff with salt.
    strands = 0.0030 * np.sin(120 * x + 26 * z + 3 * np.sin(18 * z))
    hair = blend([b.hair - 0.003, limb(p, (0.066, 0.030, 1.66), (0.072, 0.036, 1.57), 0.032, 0.026),
                  limb(p, (0.0, 0.074, 1.66), (0.0, 0.080, 1.545), 0.054, 0.040), limb(p, (0.045, 0.062, 1.62), (0.050, 0.066, 1.55), 0.040, 0.028)], 0.022) + strands
    beard = blend([
        ellipsoid(p, (0, -0.068, 1.528), (0.062, 0.046, 0.050)),
        limb(p, (0.010, -0.088, 1.525), (0.014, -0.112, 1.460), 0.044, 0.024),
        limb(p, (0.030, -0.066, 1.525), (0.038, -0.092, 1.480), 0.036, 0.020),
        limb(p, (0.071, -0.016, 1.625), (0.046, -0.060, 1.545), 0.015, 0.028)], 0.020)
    moustache = blend([limb(p, (0.004, -0.108, 1.598), (0.034, -0.102, 1.582), 0.0100, 0.0105), limb(p, (0.034, -0.102, 1.582), (0.050, -0.100, 1.535), 0.0105, 0.005)], 0.008)
    beard = blend([beard, moustache], 0.006) + strands * 1.2
    return {
        "skin": union(b.head, b.hand), "eye": b.eye, "hair": hair, "beard": beard, "cloth": union(jersey, neck, cuffs),
        "apron": apron, "seam": seams, "leather": union(boot, fold, braces, sheath), "sole": soles, "hose": b.legs - 0.004,
        "net": net, "cork": corks, "rope": union(belt, tail, knots), "antler": haft, "fish": fish, "cap": cap, "brim": brim,
    }


def blade(p, path, wide, facing, ruffle=0.0):
    """A strip of kelp through the points of `path`: wide, flat towards `facing`, and frilled at the edges."""
    facing = np.asarray(facing, np.float32) / np.linalg.norm(facing)
    parts = []
    for i, (a, b) in enumerate(zip(path, path[1:])):
        a, b = np.asarray(a, np.float32), np.asarray(b, np.float32)
        # Squashing space towards the strip's own plane flattens a round limb into a ribbon.
        q = p - a
        q = q + 2.2 * (q @ facing)[..., None] * facing
        end = (b - a) + 2.2 * ((b - a) @ facing) * facing
        parts.append(limb(q, (0, 0, 0), end, wide[i], wide[i + 1]) / 2.0)
    wave = ruffle * np.sin(75 * p[..., 2] + 40 * path[0][0] + 25 * p[..., 0])
    return blend(parts, 0.008) + wave


def selkie(p, across):
    """Sea Witch: a young woman of the seal people, who wears her sealskin ashore where she can see it."""
    b = body(p, girth=-0.008, shoulders=-0.012, hips=0.006, jaw=-0.012, nose=-0.007, brow=-0.005)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    # The skin is wrapped close under the arms and held by one strap, over her left shoulder.
    top = np.where(y < 0.02, 1.392, 1.350) + 0.24 * across + 0.004 * np.sin(17 * angle)
    armhole = x - 0.150 - 0.9 * np.clip(1.34 - z, 0, 1)
    hem = 0.640 + 0.10 * across + 0.012 * np.sin(5 * angle + 1) + 0.006 * np.sin(13 * angle)
    skirts = skirt(p, 1.06, 0.56, 0.128, 0.196, 0.035)
    whole = blend([b.torso - 0.010, skirts], 0.03)
    dress = within(whole, z - top, armhole, hem - z)
    strap = within(b.torso - 0.012, np.abs(across - 0.108 - 0.10 * (z - 1.42)) - 0.027, 1.33 - z)
    # Its edges are turned over, so that the pale underside shows.
    edge = union(within(whole - 0.005, np.abs(z - top + 0.010) - 0.011, armhole), within(whole - 0.004, np.abs(z - hem - 0.010) - 0.010))
    # The hind flippers still hang behind, as a seal's do.
    flippers = []
    for side in (-1, 1):
        root, palm = np.array((side * 0.030, 0.166, 0.720)), np.array((side * 0.052, 0.196, 0.600))
        web = blade(signed, [root, palm, palm + (side * 0.012, 0.006, -0.055)], (0.030, 0.036, 0.046), (0, 1, 0.15))
        toes = [limb(signed, palm, palm + np.array((side * 0.016 + toe * 0.021, 0.008, -0.108 - 0.007 * abs(toe))), 0.012, 0.0085) for toe in (-2, -1, 0, 1, 2)]
        flippers.append(blend([web, *toes], 0.012))
    flippers = union(*flippers)
    # A belt of plaited cord, with what the tide left her.
    belt = np.hypot(whole - 0.004, z - 1.052 - 0.10 * across) - 0.0095 + 0.0018 * np.sin(60 * angle)
    ends = union(limb(signed, (-0.070, -0.136, 1.040), (-0.082, -0.172, 0.880), 0.0065, 0.0065), limb(signed, (-0.062, -0.138, 1.040), (-0.054, -0.176, 0.915), 0.0065, 0.0065))
    shells = []
    for cx, cy, cz, r in ((-0.083, -0.178, 0.868, 0.023), (-0.053, -0.181, 0.902, 0.019), (0.108, -0.122, 1.398, 0.024)):
        fan = np.arctan2(across - cx, cz + r - z)
        shells.append(ellipsoid(signed, (cx, cy, cz), (r, 0.011, r)) + 0.0016 * np.sin(17 * fan))
    chest = union(b.torso, b.head)
    necklace = within(chest - 0.005, np.abs(z - 1.412 - 10 * x * x) * 0.7 - 0.0045, x - 0.092, y)
    teeth = union(*[within(chest - 0.008, np.abs(x - at) - 0.0065 + 0.18 * (1.410 + 10 * at * at - z), np.abs(z - 1.395 - 10 * at * at) - 0.017, y) for at in (0.0, 0.021, 0.042)])
    anklet = within(blend([b.legs, bare_feet(p)], 0.02) - 0.006, np.abs(z - 0.135) - 0.006, across)
    # Kelp for hair: a mass of it on the head, and long frilled blades down her back and over her shoulders.
    strands = 0.0030 * np.sin(95 * x + 30 * z + 3 * np.sin(16 * z))
    crown = blend([b.hair - 0.004, limb(p, (0.066, 0.018, 1.670), (0.080, 0.030, 1.560), 0.032, 0.028), limb(p, (0, 0.074, 1.660), (0, 0.092, 1.450), 0.064, 0.056),
                   limb(p, (0.045, 0.080, 1.60), (0.062, 0.105, 1.38), 0.046, 0.040)], 0.025) + strands
    behind = [blade(signed, [(cx * 0.65, 0.092, 1.58), (cx, 0.150, 1.38), (cx * 1.15 + 0.012, 0.158, 1.19), (cx * 1.25 - 0.010, 0.186, low)], (0.022, 0.030, 0.028, 0.015), (cx * 2.0, 1, 0), 0.0022)
              for cx, low in ((-0.130, 1.04), (-0.080, 0.96), (-0.028, 1.02), (0.026, 0.93), (0.078, 1.03), (0.126, 0.98))]
    front = [blade(signed, path, wide, facing, 0.0020) for path, wide, facing in (
        ([(-0.082, 0.000, 1.640), (-0.106, -0.046, 1.480), (-0.112, -0.132, 1.330), (-0.122, -0.152, 1.200)], (0.015, 0.021, 0.021, 0.013), (-0.35, -1, 0.2)),
        ([(-0.080, 0.010, 1.620), (-0.138, -0.010, 1.480), (-0.152, -0.088, 1.360), (-0.158, -0.110, 1.240)], (0.014, 0.019, 0.018, 0.012), (-0.8, -1, 0.3)),
        ([(0.080, 0.010, 1.620), (0.146, 0.000, 1.490), (0.176, -0.074, 1.370), (0.172, -0.104, 1.230)], (0.014, 0.019, 0.018, 0.012), (0.8, -1, 0.3)))]
    kelp = union(crown, *behind, *front)
    # The small bladders that float it, where the blades spring from the stem.
    floats = union(*[ellipsoid(signed, c, (r, r, r * 1.35)) for c, r in (
        ((0.108, 0.000, 1.560), 0.0125), ((0.184, -0.050, 1.415), 0.0110), ((-0.096, -0.028, 1.545), 0.0120), ((-0.112, -0.105, 1.395), 0.0115),
        ((0.088, 0.000, 1.705), 0.0105), ((-0.070, 0.128, 1.470), 0.0130), ((0.054, 0.142, 1.420), 0.0135), ((0.010, 0.176, 1.270), 0.0125), ((-0.100, 0.172, 1.240), 0.0120), ((0.104, 0.170, 1.215), 0.0120))])
    lips = union(ellipsoid(p, (0, -0.0945, 1.583), (0.019, 0.0095, 0.0054)), ellipsoid(p, (0, -0.0925, 1.573), (0.015, 0.0095, 0.0056)))
    arm = blend([b.upper_arm + 0.003, b.forearm], 0.03)
    return {
        "skin": union(b.head, b.hand, arm, b.torso, b.legs, bare_feet(p)), "lips": lips, "eye": b.eye, "hair": kelp, "floats": floats,
        "sealskin": union(dress, strap), "edge": edge, "flippers": flippers, "rope": union(belt, ends, anklet, necklace), "shell": union(*shells, teeth),
    }


def novice(p, across):
    """Warlock: a novice who ran from her convent with a book out of its library."""
    b = body(p, girth=-0.009, shoulders=-0.014, hips=0.006, jaw=-0.017, nose=-0.006, brow=-0.0060)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    # A plain grey habit, a size too large, and torn to ribbons at the hem by brambles.
    folds = 0.005 * np.sin(15 * angle + 1.5 * np.sin(4 * z)) * np.clip((1.02 - z) * 3, 0, 1)
    loose = ellipsoid(p, (0, 0.006, 1.150), (0.150, 0.118, 0.145)) + 0.0025 * np.sin(13 * angle + 6 * z)
    habit = blend([b.torso - 0.012, loose, skirt(p, 1.06, 0.06, 0.128, 0.215, 0.050) + folds], 0.04)
    torn = 0.120 + 0.050 * np.abs(np.sin(6.5 * angle + 0.6)) + 0.022 * np.sin(17 * angle + 1)
    habit = within(habit, z - 1.450, torn - z)
    end = WRIST - ARM * 0.075
    sleeve = blend([b.upper_arm - 0.014, limb(p, ELBOW, end, 0.056, 0.074), limb(p, end - ARM * 0.06, end - ARM * 0.05 - (0, 0, 0.075), 0.056, 0.030)], 0.035)
    sleeve = sleeve + 0.003 * np.sin(46 * (p @ ARM))
    cut = (p - end) @ ARM
    lining = within(sleeve + 0.010, cut - 0.0025)
    sleeve = within(sleeve, cut)
    # The wimple is pushed down round her neck, and the black veil hangs from one shoulder where it was pulled off.
    around_neck = np.arctan2(y - 0.018, across)
    creases = 0.0045 * np.sin(150 * z + 2.2 * np.sin(2 * around_neck) + 40 * y)
    wimple = blend([ellipsoid(p, (0, 0.012, 1.462), (0.138, 0.112, 0.042)), limb(p, (0, 0.018, 1.470), (0, 0.010, 1.512), 0.086, 0.078)], 0.02) + creases
    rag = 0.030 * np.abs(np.sin(38 * across)) + 0.012 * np.sin(90 * across)
    drape = blend([union(b.torso - 0.020, loose - 0.013), along_arm(p, 0.0, 0.26, 0.080, 0.078), limb(p, (0.10, 0.090, 1.36), (0.12, 0.145, 0.86), 0.075, 0.060)], 0.04)
    drape = drape + 0.0030 * np.sin(70 * across + 7 * z) * np.clip((1.42 - z) * 8, 0, 1)
    veil = within(drape, 0.066 + 0.014 * np.sin(17 * z) + 0.10 * (z - 1.30) - across, across - 0.225 - 0.012 * np.sin(23 * z), z - 1.475, np.where(y < 0.02, 1.090, 0.830) + rag - z)
    # A rope for a girdle, and beads whose cross has gone.
    rope = np.hypot(within(habit, z - 1.2) - 0.004, z - 1.030) - 0.0105
    ends = union(limb(signed, (-0.040, -0.142, 1.030), (-0.052, -0.186, 0.700), 0.0085, 0.0085), limb(signed, (-0.052, -0.140, 1.030), (-0.082, -0.176, 0.760), 0.0085, 0.0085))
    knots = union(*[ellipsoid(signed, at, (0.015, 0.015, 0.016)) for at in (
        (-0.044, -0.150, 1.030), (-0.046, -0.160, 0.900), (-0.050, -0.176, 0.790), (-0.052, -0.187, 0.695), (-0.080, -0.174, 0.755))])
    loop = [(0.075 + 0.050 * np.sin(t * np.pi), -0.136 - 0.046 * np.sin(t * np.pi * 0.9), 1.02 - 0.215 * np.sin(t * np.pi * 0.62)) for t in np.linspace(0, 1, 20)]
    beads = union(*[ellipsoid(signed, at, (0.0088, 0.0088, 0.0088)) for at in loop])
    # Hair hacked off with a knife, in a hurry and without a glass.
    strands = 0.0022 * np.sin(150 * x + 40 * z) + 0.0016 * np.sin(23 * angle + 30 * z)
    fringe = [limb(signed, (0.008 + 0.018 * i, -0.034, 1.752), (0.020 + 0.0225 * i, -0.090 + 0.35 * abs(0.020 + 0.0225 * i) ** 1.4, 1.708 - 0.012 * (i % 2)), 0.019, 0.006) for i in range(-3, 3)]
    crop = blend([b.hair - 0.003, limb(p, (0.074, 0.004, 1.690), (0.083, -0.014, 1.606), 0.020, 0.007), limb(p, (0.080, 0.040, 1.660), (0.079, 0.036, 1.575), 0.022, 0.010),
                  limb(p, (0.030, 0.090, 1.640), (0.034, 0.082, 1.550), 0.036, 0.014), *fringe], 0.018)
    tufts = [limb(signed, at, to, 0.016, 0.003) for at, to in (((0.034, 0.060, 1.755), (0.056, 0.098, 1.768)), ((-0.050, 0.040, 1.745), (-0.080, 0.062, 1.752)), ((-0.010, 0.090, 1.735), (-0.014, 0.130, 1.728)))]
    hair = blend([crop + strands, *tufts], 0.010)
    lips = union(ellipsoid(p, (0, -0.0945, 1.583), (0.0190, 0.0092, 0.0048)), ellipsoid(p, (0, -0.0915, 1.573), (0.015, 0.0092, 0.0052)))
    # Her fingers are black to the second joint. It doesn't wash off.
    ink = within(b.hand - 0.0010, (KNUCKLES + ARM * (0.014 + 0.004 * np.sin(300 * y)[..., None]) - p) @ ARM)
    foot = bare_feet(p)
    soles = within(blend([limb(p, (0.108, 0.050, 0.012), BALL - (0, 0, 0.026), 0.043, 0.050), ellipsoid(p, BALL + (0, -0.035, -0.026), (0.052, 0.058, 0.022))], 0.02), z - 0.017, -z)
    straps = within(foot - 0.0045, union(np.abs(y + 0.105 - 0.25 * (x - 0.11)) - 0.010, np.abs(y + 0.045 + 0.25 * (x - 0.11)) - 0.009, np.abs(z - 0.098 + 0.3 * y) - 0.009))
    return {
        "skin": union(b.head, b.hand, b.forearm, foot, within(b.legs, z - 0.5)), "lips": lips, "ink": ink, "eye": b.eye, "hair": hair,
        "cloth": habit, "sleeve": sleeve, "lining": lining, "linen": wimple, "veil": veil, "rope": union(rope, ends, knots), "beads": beads, "leather": union(soles, straps),
    }


# The hazel on the forester's back: where each rod starts and how far it leans from the one before.
RODS = ((-0.034, 0.000, 1.86), (-0.012, 0.024, 1.93), (0.010, 0.002, 1.80), (0.032, 0.024, 1.89), (0.052, 0.004, 1.95), (-0.002, 0.046, 1.84), (0.022, 0.046, 1.97))


def forester(p, across):
    """Druid: a verderer's lad, whose cut hazel won't stay dead."""
    b = body(p, girth=0.001, shoulders=0.004, jaw=-0.006, nose=-0.001, brow=-0.004)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    # A wool coat to the middle of the thigh, open below the belt and more patch than coat.
    pleats = 0.005 * np.sin(13 * angle) * np.clip((1.02 - z) * 5, 0, 1)
    sleeve = blend([b.upper_arm - 0.014, limb(p, ELBOW, WRIST - ARM * 0.03, 0.057, 0.046)], 0.03) + 0.002 * np.sin(50 * (p @ ARM))
    sleeve = within(sleeve, (p - (WRIST - ARM * 0.035)) @ ARM)
    split = np.where(y < 0, 0.006 + 0.110 * np.clip(0.99 - z, 0, 1) - np.abs(across), -1.0)
    hem = 0.655 + 0.007 * np.sin(9 * angle) + 0.005 * np.sin(23 * angle)
    coat = blend([within(b.torso - 0.016, z - 1.475), skirt(p, 1.06, 0.60, 0.134, 0.214, 0.040) + pleats], 0.03)
    seam = 0.004 * np.exp(-(across / 0.004) ** 2) * (y < 0)
    coat = within(blend([within(coat + seam, split, hem - z), sleeve], 0.02), z - 1.475)

    def patch(px, pz, wide, high, lean, front=True):
        u, v = across - px, z - pz
        u, v = u + lean * v, v - lean * u
        return within(coat - 0.0045, np.abs(u) - wide, np.abs(v) - high, y if front else -y)

    red, moss = union(patch(0.098, 0.870, 0.033, 0.028, 0.12), patch(-0.060, 1.215, 0.022, 0.026, -0.10)), union(patch(-0.115, 0.785, 0.030, 0.036, 0.10), patch(0.090, 0.760, 0.040, 0.034, -0.08, False))
    cuffs = within(limb(p, WRIST - ARM * 0.085, WRIST - ARM * 0.025, 0.055, 0.051), (p - (WRIST - ARM * 0.026)) @ ARM, (WRIST - ARM * 0.080 - p) @ ARM)
    # A russet hood with a cape to the shoulder, cut into points, and a short tail behind.
    cape = blend([ellipsoid(p, (0, 0.016, 1.425), (0.180, 0.136, 0.086)), along_arm(p, 0.0, 0.24, 0.076, 0.078), limb(p, (0, 0.022, 1.46), (0, 0.022, 1.53), 0.090, 0.090),
                  b.torso - 0.030], 0.035) + 0.004 * np.sin(12 * angle) * np.clip((1.45 - z) * 6, 0, 1)
    points = 1.300 + 0.075 * np.abs(((angle * 8 / np.pi) % 2) - 1)
    cape = within(cape, points - z, z - 1.56)
    hood = blend([ellipsoid(p, (0, 0.028, 1.676), (0.110, 0.128, 0.124)), limb(p, (0, 0.036, 1.62), (0, 0.026, 1.49), 0.102, 0.098)], 0.03)
    tail = blend([limb(signed, (0, 0.105, 1.755), (-0.020, 0.165, 1.690), 0.056, 0.036), limb(signed, (-0.020, 0.165, 1.690), (-0.050, 0.190, 1.560), 0.034, 0.024),
                  limb(signed, (-0.050, 0.190, 1.560), (-0.072, 0.180, 1.430), 0.024, 0.011)], 0.03)
    face = ellipsoid(p, (0, -0.110, 1.622), (0.072, 0.118, 0.108))
    under = hood + 0.010
    hood = blend([hood, tail], 0.03) + 0.003 * np.sin(34 * z + 9 * y)
    rim = within(hood - 0.009, face - 0.013, -face - 0.006, 1.50 - z)
    hood = blend([-blend([-hood, face], 0.012), cape], 0.020)
    # Straw-coloured hair pushes out from under it.
    locks = [limb(signed, (0.008 + 0.018 * i, -0.040, 1.745), (0.022 + 0.0215 * i, -0.096 + 0.35 * abs(0.022 + 0.0215 * i) ** 1.4, 1.692 - 0.010 * (i % 2)), 0.018, 0.006) for i in range(-3, 3)]
    hair = blend([b.hair - 0.002, limb(p, (0.066, -0.034, 1.715), (0.074, -0.036, 1.640), 0.014, 0.007), *locks], 0.012) + 0.0025 * np.sin(150 * x + 46 * z)
    hair = within(hair, under)
    # Belt, buckle, pouch, and a horn cup.
    girdle = within(coat - 0.008, np.abs(z - 1.030) - 0.019, np.abs(x) - 0.30)
    buckle = within(box(signed, (0, -0.146, 1.030), (0.026, 0.016, 0.026), 0.006), 0.014 - np.maximum(np.abs(across), np.abs(z - 1.030)))
    pouch = blend([box(signed, (0.112, -0.146, 0.955), (0.046, 0.026, 0.050), 0.020), box(signed, (0.112, -0.156, 0.985), (0.049, 0.024, 0.026), 0.014)], 0.004)
    # Leather leggings, cross-gartered.
    leggings = within(b.legs - 0.012, z - 0.470 - 0.010 * np.sin(2 * np.arctan2(y, x - 0.105)))
    weave = np.minimum(np.abs(np.sin(27 * z + 26 * (x - 0.107))), np.abs(np.sin(27 * z - 26 * (x - 0.107))))
    garters = within(leggings - 0.0045, union(within(weave * 0.03 - 0.0055, 0.13 - z, z - 0.440), np.abs(z - 0.445) - 0.007))
    boot = within(b.boot - 0.007, z - 0.150)
    # A bundle of hazel rods, and the rope that holds it to him. Leaves have come out at the cut ends.
    rods, cut, leaves = [], [], []
    for i, (over, out, top) in enumerate(RODS):
        low, high = np.array((-0.150 + over, 0.186 + out, 0.880 - 0.02 * (i % 3))), np.array((0.205 + over * 1.7, 0.196 + out * 1.3, top))
        rods.append(limb(signed, low, high, 0.0125, 0.0105) + 0.0007 * np.sin(24 * z + 5 * i))
        cut.append(ellipsoid(signed, high + (0.002, 0, 0.004), (0.0088, 0.0088, 0.0088)))
        for n, (turned, up) in enumerate(((0.9 + i, 0.030), (3.2 + i * 1.7, -0.030), (5.0 + i * 0.8, -0.095))):
            stem = high + (high - low) / np.linalg.norm(high - low) * up
            way = np.array((np.cos(turned), np.sin(turned), 0.35))
            wide = np.array((-np.sin(turned), np.cos(turned), 0.0))
            q = signed - (stem + way * 0.042).astype(np.float32)
            u, v, w = q @ (way / np.linalg.norm(way)).astype(np.float32), q @ wide.astype(np.float32), q @ (np.cross(way / np.linalg.norm(way), wide)).astype(np.float32)
            leaves.append(ellipsoid(np.stack([u, v, w], -1), (0, 0, 0), (0.042, 0.026, 0.0070)))
    binding = []
    for t in (0.22, 0.66):
        at = np.array((-0.150, 0.186, 0.880)) * (1 - t) + np.array((0.205, 0.196, 1.88)) * t + np.array((0.016, 0.022, 0))
        lean = np.array((0.355, 0.010, 1.0)) / np.linalg.norm((0.355, 0.010, 1.0))
        q = signed - at.astype(np.float32)
        along = q @ lean.astype(np.float32)
        off = q - along[..., None] * lean.astype(np.float32)
        binding.append(np.hypot(np.hypot(off[..., 0] / 1.35, off[..., 1]) - 0.044, along) - 0.0095)
    chest = union(coat, hood)
    slant = across * 0.80 - (z - 1.225) * 0.60
    strap = np.hypot(within(chest, z - 1.50) - 0.004, slant) - 0.0095
    strap = within(strap, 1.045 - z)
    return {
        "skin": union(b.head, b.hand), "eye": b.eye, "hair": hair, "cloth": coat, "red": red, "moss": moss, "hood": hood, "rim": rim,
        "leather": union(cuffs, girdle, pouch, boot), "leggings": leggings, "garter": garters, "hose": b.legs - 0.006, "gold": buckle,
        "rods": union(*rods), "cut": union(*cut), "leaves": union(*leaves), "binding": union(*binding), "rope": strap,
    }


# Lumps of charcoal at the top of the burner's basket: where each is, and whether it is still alight.
COALS = ((-0.070, 0.150, False), (-0.030, 0.125, True), (0.020, 0.140, False), (0.066, 0.128, False), (-0.055, 0.205, False), (0.000, 0.190, False),
         (0.050, 0.200, True), (-0.020, 0.245, False), (0.030, 0.250, False), (0.082, 0.175, False))


def burner(p, across):
    """Magus: a charcoal burner's apprentice, who carries his work on his back before it has quite gone out."""
    b = body(p, girth=-0.003, shoulders=0.002, jaw=0.000, nose=0.001, brow=0.000)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    # A coarse shirt, its sleeves rolled above the elbow.
    puff = 0.004 * np.sin(9 * np.arctan2(y, z - 1.32)) * (x > 0.2)
    upto = SHOULDER * 0.14 + ELBOW * 0.86
    sleeve = within(blend([b.upper_arm - 0.016, along_arm(p, 0.2, 0.86, 0.074, 0.070)], 0.02) + puff, (p - upto) @ ARM)
    rolled = np.hypot(np.linalg.norm(np.cross(p - upto, ARM), axis=-1) - 0.060, (p - upto) @ ARM) - 0.0190
    collar = within(limb(p, (0, 0.020, 1.445), (0, 0.012, 1.500), 0.090, 0.082), 0.5 * x - 0.9 * (y + 0.02) + 1.415 - z)
    collar = within(collar, np.where(y < 0, 0.018 + 0.9 * np.clip(z - 1.44, 0, 1) - x, -1.0))
    shirt = blend([within(b.torso - 0.008, z - 1.462, 0.93 - z), sleeve], 0.02)
    # Over it a jerkin of scorched leather, laced in front and open at the neck.
    opening = np.where(y < 0, 0.010 + 0.55 * np.clip(z - 1.235, 0, 1) - x, -1.0)
    jerkin = blend([b.torso - 0.019, limb(p, (0.06, 0.02, 1.452), SHOULDER + (-0.010, 0, 0.014), 0.050, 0.056), skirt(p, 1.06, 0.88, 0.132, 0.166, 0.0)], 0.03)
    jerkin = within(jerkin, z - 1.468, 0.920 + 0.006 * np.sin(8 * angle) - z, opening, x - 0.186 - 0.35 * np.clip(1.36 - z, 0, 0.3))
    laces = union(*[limb(signed, (-side * 0.026, -0.150 + 0.016 * i, 1.085 + 0.036 * i), (side * 0.026, -0.150 + 0.016 * i, 1.105 + 0.036 * i), 0.0038, 0.0038) for i in range(4) for side in (-1, 1)])
    # Wide breeches to the knee, and a sacking apron burnt ragged along the bottom.
    breeches = blend([limb(p, HIP + (0.004, 0.004, 0), (0.108, -0.004, 0.560), 0.108, 0.088), ellipsoid(p, (0, 0.012, 0.930), (0.166, 0.128, 0.105))], 0.04)
    breeches = within(breeches + 0.005 * np.sin(9 * np.arctan2(y, x - 0.105) + 3 * z), z - 1.02, 0.535 - z)
    bands = within(limb(p, (0.105, -0.008, 0.60), KNEE, 0.074, 0.070), np.abs(z - 0.527) - 0.014)
    waist = skirt(p, 1.045, 1.012, 0.165, 0.168, 0.0)
    apron = skirt(p, 1.04, 0.50, 0.162, 0.206, 0.024) + 0.003 * np.sin(15 * angle) * np.clip((1.02 - z) * 6, 0, 1)
    burnt = 0.610 + 0.026 * np.abs(np.sin(7 * angle + 0.4)) + 0.018 * np.sin(19 * angle)
    apron = within(apron, y + 0.012, z - 1.035, burnt - z)
    apron = within(apron, -(within(apron + 0.016, y + 0.030)))
    cord = union(waist, limb(signed, (0.030, -0.150, 1.02), (0.040, -0.182, 0.860), 0.0085, 0.0075), limb(signed, (0.040, -0.150, 1.02), (0.066, -0.176, 0.900), 0.0085, 0.0075), ellipsoid(signed, (0.034, -0.152, 1.022), (0.020, 0.015, 0.016)))
    # Clogs, cut from one block each.
    clogs = blend([limb(p, (0.108, 0.050, 0.046), BALL + (0, 0, 0.012), 0.052, 0.052), limb(p, BALL + (0, 0, 0.012), TOE + (0, -0.006, 0.026), 0.052, 0.030)], 0.02)
    clogs = within(clogs, -z, -within(limb(p, ANKLE + (0, 0, 0.10), ANKLE - (0, 0, 0.02), 0.046, 0.043), 0.070 - z))
    # Soot to the elbow and up the shins, and wherever he has wiped his face.
    ragged = 0.018 * np.sin(31 * x + 40 * y) + 0.012 * np.sin(90 * y + 50 * z)
    arms, foot = union(b.hand, b.forearm), bare_feet(p)
    sooty = within(arms - 0.0008, (ELBOW + ARM * 0.075 - p) @ ARM + ragged)
    shins = within(union(b.legs, foot) - 0.0008, 0.060 - z, z - 0.300 - 1.5 * ragged)
    smears = [within(b.head - 0.0010, np.hypot((across - cx) / wide, (z - cz - 0.35 * (across - cx)) / high) * 0.02 - 0.02 + 0.3 * ragged, y + 0.03)
              for cx, cz, wide, high in ((-0.050, 1.612, 0.013, 0.009), (0.020, 1.690, 0.022, 0.006), (0.030, 1.552, 0.015, 0.007))]
    # A kerchief tied behind, with dark hair coming out below it.
    scarf = blend([ellipsoid(p, (0, 0.024, 1.682), (0.097, 0.112, 0.108)), ellipsoid(p, (0, 0.118, 1.672), (0.030, 0.026, 0.024))], 0.02)
    creases = 0.0026 * np.sin(55 * z + 26 * y + 9 * x)
    kerchief = within(scarf + creases, 1.703 - 0.42 * (y + 0.085) - z)
    hem = within(scarf - 0.0045, np.abs(z - 1.708 + 0.42 * (y + 0.085)) - 0.0075)
    tails = blend([limb(signed, (0.0, 0.132, 1.668), (-0.040, 0.158, 1.560), 0.012, 0.024), limb(signed, (0.0, 0.132, 1.668), (0.026, 0.166, 1.580), 0.012, 0.022)], 0.008)
    locks = [limb(signed, (0.058, -0.050, 1.715), (0.070, -0.066, 1.655), 0.014, 0.004), limb(signed, (-0.034, -0.076, 1.715), (-0.050, -0.090, 1.668), 0.013, 0.004)]
    hair = blend([within(b.hair, z - 1.715), limb(p, (0.078, 0.010, 1.690), (0.081, -0.008, 1.615), 0.014, 0.007), limb(p, (0.045, 0.080, 1.620), (0.045, 0.078, 1.548), 0.032, 0.012), *locks], 0.012)
    hair = within(hair + 0.0026 * np.sin(140 * x + 44 * z), z - 1.706 + 0.42 * (y + 0.085))
    # A deep wicker basket on two straps, and what is in it.
    q = signed - np.array([0, 0.196, 0], np.float32)
    t = np.clip((z - 0.985) / 0.545, 0, 1)
    round_it = np.arctan2(q[..., 1], q[..., 0])
    wall = np.hypot(q[..., 0], q[..., 1] * 1.25) - (0.100 + 0.050 * t)
    weave = 0.0048 * np.sin(12 * round_it) * np.sign(np.sin(z * np.pi / 0.021)) * np.abs(np.sin(z * np.pi / 0.021)) ** 0.5
    basket = within(wall * 0.85 + weave, z - 1.530, 0.985 - z)
    basket = within(basket, -within(wall + 0.014, 1.440 - z))
    rim = union(np.hypot(wall * 0.85, z - 1.532) - 0.0135, np.hypot(wall * 0.85, z - 0.990) - 0.0120)
    coals, embers = [within(wall + 0.012, z - 1.500, 1.440 - z)], []
    for i, (cx, cy, alight) in enumerate(COALS):
        turned = 1.1 * i
        c = signed - np.array((cx, cy + 0.008, 1.525 + 0.020 * (i % 3)), np.float32)
        c = np.stack([c[..., 0] * np.cos(turned) + c[..., 1] * np.sin(turned), c[..., 1] * np.cos(turned) - c[..., 0] * np.sin(turned), c[..., 2] + 0.4 * c[..., 0]], -1)
        (embers if alight else coals).append(box(c, (0, 0, 0), (0.034, 0.024, 0.023), 0.006))
    over = np.abs(x - 0.094) - 0.0155
    straps = within(union(jerkin, shirt) - 0.012, over, 1.060 - z - 0.6 * np.clip(-y - 0.02, 0, 0.1), z - 1.60)
    # A hatchet through the cord.
    haft = limb(signed, (-0.146, -0.092, 1.075), (-0.176, -0.122, 0.780), 0.0105, 0.0120)
    head = within(box(signed, (-0.146, -0.120, 1.062), (0.011, 0.062, 0.040), 0.004), 0.30 * (y + 0.06) + np.abs(z - 1.062) - 0.020 - 0.45 * np.clip(-y - 0.10, 0, 1))
    return {
        "skin": union(b.head, arms, foot, within(b.legs, z - 0.56)), "soot": union(sooty, shins), "smudge": union(*smears), "eye": b.eye, "hair": hair, "linen": union(shirt, collar, rolled),
        "jerkin": jerkin, "lace": union(laces, cord), "hose": breeches, "band": bands, "cloth": apron, "kerchief": union(kerchief, hem, tails), "clogs": clogs,
        "basket": basket, "rim": rim, "coal": union(*coals), "ember": union(*embers), "leather": straps, "wood": haft, "metal": head,
    }


def masker(p, across):
    """Warlock: a gentlewoman who has not been seen without her travelling mask in years."""
    b = noblewoman(p)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    # A stiff cone of a skirt, guarded with bands at the hem and front.
    under = within(skirt(p, 1.045, 0.035, 0.120, 0.315, 0.0), 0.04 - z)
    bands = within(under - 0.004, union(np.abs(z - 0.095) - 0.020, np.abs(z - 0.165) - 0.007, within(x - 0.030, y)))
    lattice = within(under - 0.0065, union(within(np.abs(z - 0.095) - 0.018, np.minimum(np.abs(np.sin(26 * angle + 55 * z)), np.abs(np.sin(26 * angle - 55 * z))) * 0.03 - 0.008),
                                           within(x - 0.026, y, np.minimum(np.abs(np.sin(60 * (z + across))), np.abs(np.sin(60 * (z - across)))) * 0.03 - 0.008)))
    bodice = within(b.bodice - 0.003, z - 1.445, 0.965 - z)
    # The loose gown over it, open in front, with rolls at the shoulder and empty sleeves behind.
    over = blend([b.torso - 0.018, skirt(p, 1.12, 0.035, 0.128, 0.345, 0.030)], 0.05)
    parting = 0.050 + 0.150 * np.clip((1.40 - z) / 1.3, 0, 1)
    front = np.where(y < 0, parting - x, -1.0)
    over = within(over, z - 1.465, front, 0.045 - z)
    guard = within(over - 0.004, np.where(y < 0, x - parting - 0.022, 1.0))
    roll = SHOULDER + (0.012, 0, 0.004)
    q = p - roll.astype(np.float32)
    along = q @ ARM
    out = np.sqrt(np.maximum((q * q).sum(-1) - along * along, 0))
    turn = np.arctan2(q[..., 1], q @ np.array([0.707, 0, 0.707], np.float32))
    wing = np.hypot(out - 0.066, along) - 0.026
    wing, wing_lining = slashed(wing, np.cos(11 * turn), 0.006)
    hanging = limb(p, SHOULDER + (0.030, 0.050, -0.030), (0.300, 0.110, 0.66), 0.036, 0.050)
    hanging = np.maximum(hanging, 0.70 - z) + 0.004 * np.sin(60 * x)
    sleeve = blend([along_arm(p, 0.05, 1.0, 0.062, 0.060), limb(p, ELBOW, WRIST - ARM * 0.03, 0.058, 0.036)], 0.02)
    sleeve, pinked = slashed(sleeve, np.sin(80 * (p @ ARM)) * np.cos(6 * turn), 0.004)
    gloves = blend([limb(p, WRIST - ARM * 0.060, WRIST - ARM * 0.005, 0.046, 0.038), b.hand - 0.003], 0.010)
    cuffs = limb(p, WRIST - ARM * 0.080, WRIST - ARM * 0.048, 0.042, 0.055) + 0.003 * np.sin(12 * np.arctan2(y, z - 1.08))
    # A close ruff, high enough to meet the mask.
    level = z - 1.522 - 0.16 * (y - 0.01) - 0.010 * np.sin(22 * angle)
    ruff = within(np.hypot(x / 1.02, y - 0.004) - 0.124, np.abs(level) - 0.020)
    ruff = blend([ruff, limb(p, (0, 0.016, 1.45), (0, 0.008, 1.52), 0.066, 0.062)], 0.01) * 0.7
    # The mask: a face with nothing in it, of pale kid leather gone dull with age. There is no mouth.
    shell = blend([
        ellipsoid(p, (0, -0.020, 1.668), (0.080, 0.088, 0.078)), ellipsoid(p, (0, -0.038, 1.610), (0.066, 0.072, 0.092)),
        ellipsoid(p, (0.046, -0.070, 1.606), (0.026, 0.030, 0.026)), ellipsoid(p, (0, -0.074, 1.545), (0.030, 0.034, 0.028))], 0.030)
    shell = -blend([-shell, ellipsoid(p, (0.033, -0.128, 1.640), (0.027, 0.030, 0.020))], 0.014)
    shell = blend([shell, limb(p, (0.012, -0.104, 1.667), (0.052, -0.086, 1.672), 0.008, 0.005),
                   limb(p, (0, -0.106, 1.655), (0, -0.126, 1.604), 0.0075, 0.0115)], 0.012)
    slant = z - 1.6400 - 0.22 * (x - 0.033)
    holes = within(np.hypot((x - 0.033) / 1.0, slant * 2.0) - 0.0185, y + 0.03)
    mask = within(-blend([-shell, holes], 0.003), y + 0.030)
    behind = within(shell + 0.006, y + 0.050, holes - 0.004)
    head = np.maximum(b.head, -(ellipsoid(p, (0, -0.128, 1.605), (0.062, 0.046, 0.075))))
    # A deep black hood, worn close round the mask and falling behind the shoulders.
    hood = blend([ellipsoid(p, (0, 0.026, 1.680), (0.114, 0.128, 0.122)), limb(p, (0, 0.045, 1.64), (0, 0.060, 1.47), 0.108, 0.116),
                  limb(p, (0.055, 0.100, 1.48), (0.080, 0.150, 1.16), 0.082, 0.070)], 0.045)
    hood = hood + 0.0045 * np.sin(13 * angle) * np.clip((1.62 - z) * 5, 0, 1)
    rim = np.where(y < 0.05, np.hypot(x / 0.078, (z - 1.612) / 0.118) - 1, 1.0) * 0.078
    hood = within(hood, -rim, np.where(y < 0.02, 1.535 - z, 1.150 + 0.02 * np.cos(9 * x * 10) - z))
    edge = within(hood - 0.004, rim - 0.0075, y - 0.02)
    hair = within(b.hair - 0.002, y + 0.02)
    belt = within(union(bodice, under) - 0.007, np.abs(z - 1.020 - 0.40 * np.minimum(y, 0)) - 0.010)
    chain = union(*[ellipsoid(signed, np.array((0.050, -0.165, 0.97)) + np.array((0.030, -0.055, -0.20)) * t, (0.007, 0.007, 0.012)) for t in np.linspace(0, 1, 12)])
    keys = union(*[blend([limb(signed, (0.080 + dx, -0.222, 0.765), (0.080 + dx * 1.6, -0.232, 0.660), 0.006, 0.005),
                          box(signed, (0.092 + dx * 1.6, -0.232, 0.668), (0.015, 0.005, 0.012), 0.002)], 0.003) for dx in (-0.020, 0.004, 0.026)])
    return {
        "skin": head, "eye": union(b.eye + 0.004, behind), "mask": mask, "hair": hair, "hood": hood, "cloth": union(over, wing, hanging), "border": guard,
        "lining": union(wing_lining, pinked), "velvet": union(bodice, sleeve), "silk": under, "guard": bands,
        "metal": union(lattice, belt, chain, keys), "linen": union(ruff, cuffs), "rim": edge,
        "leather": union(b.boot, gloves),
    }


NEWCOMERS = {
    "hillwoman": Look(hillwoman, {
        "skin": (0.330, 0.205, 0.150), "hair": (0.150, 0.052, 0.022), "gown": (0.042, 0.050, 0.030), "border": (0.150, 0.050, 0.026),
        "saffron": (0.400, 0.235, 0.055), "hide": (0.215, 0.105, 0.048), "gold": (0.300, 0.190, 0.070), "leather": (0.062, 0.036, 0.022),
        "herbs": (0.080, 0.130, 0.040), "metal": (0.260, 0.270, 0.280),
    }, ("gown", "border", "saffron", "hide"), {}, {"gown": "wool", "border": "wool", "saffron": "linen", "hide": "dappled", "herbs": "wool"},
        brows=(0.110, 0.040, 0.020), woman=1.0),
    "seeress": Look(seeress, {
        "skin": (0.400, 0.300, 0.250), "hair": (0.420, 0.370, 0.270), "gown": (0.105, 0.100, 0.092), "cloth": (0.018, 0.040, 0.110),
        "border": (0.200, 0.150, 0.075), "stones": (0.300, 0.075, 0.035), "lamb": (0.013, 0.012, 0.014), "cat": (0.500, 0.480, 0.440),
        "gold": (0.300, 0.190, 0.070), "glass": (0.070, 0.230, 0.260), "leather": (0.064, 0.038, 0.024), "calf": (0.150, 0.100, 0.070),
        "raven": (0.014, 0.017, 0.028), "beak": (0.022, 0.021, 0.022),
    }, ("gown", "cloth", "border", "stones"), {}, {
        "eye": "blind", "iris": "blind", "gown": "wool", "stones": "glass", "border": "gold", "lamb": "fur", "cat": "fur", "calf": "fur",
        "raven": "feather", "beak": "bone"}, brows=(0.300, 0.260, 0.190), woman=1.0),
    "huntress": Look(huntress, {
        "skin": (0.330, 0.210, 0.152), "lips": (0.290, 0.120, 0.090), "hair": (0.105, 0.048, 0.022), "chiton": (0.440, 0.425, 0.385), "border": (0.050, 0.105, 0.260),
        "leather": (0.120, 0.064, 0.034), "cuff": (0.210, 0.130, 0.072), "horn": (0.260, 0.215, 0.150), "gold": (0.300, 0.190, 0.070),
        "ribbon": (0.050, 0.105, 0.260), "silver": (0.400, 0.410, 0.430),
    }, ("chiton", "border"), {}, {"chiton": "linen", "border": "linen", "cuff": "leather", "horn": "bone", "ribbon": "silk", "silver": "iron"},
        brows=(0.070, 0.034, 0.018), woman=0.8, grown=False),
    "fisherman": Look(fisherman, {
        "skin": (0.330, 0.195, 0.145), "hair": (0.200, 0.120, 0.058), "beard": (0.225, 0.125, 0.058), "cloth": (0.036, 0.078, 0.092),
        "apron": (0.215, 0.128, 0.058), "seam": (0.110, 0.060, 0.028), "leather": (0.050, 0.031, 0.021), "sole": (0.022, 0.016, 0.013),
        "hose": (0.050, 0.050, 0.050), "net": (0.190, 0.165, 0.120), "cork": (0.260, 0.150, 0.075), "rope": (0.095, 0.068, 0.042),
        "antler": (0.300, 0.260, 0.190), "fish": (0.230, 0.180, 0.110), "cap": (0.150, 0.140, 0.120), "brim": (0.120, 0.112, 0.096),
    }, ("apron", "seam", "net", "fish", "rope"), {"apron": (0.86, 0.50, (0.075, 0.052, 0.030))}, {
        "beard": "hair", "apron": "suede", "seam": "rope", "sole": "leather", "cork": "bone", "rope": "rope", "fish": "kid"},
        brows=(0.150, 0.085, 0.040), man=1.0),
    "selkie": Look(selkie, {
        "skin": (0.345, 0.235, 0.185), "lips": (0.270, 0.125, 0.105), "hair": (0.056, 0.057, 0.016), "floats": (0.180, 0.135, 0.035),
        "sealskin": (0.105, 0.110, 0.114), "edge": (0.230, 0.220, 0.195), "flippers": (0.040, 0.042, 0.045), "rope": (0.150, 0.115, 0.070), "shell": (0.480, 0.430, 0.370),
    }, ("sealskin", "edge", "flippers"), {}, {
        "eye": "seal_eye", "iris": "seal_eye", "hair": "kelp", "floats": "kelp", "sealskin": "sealskin", "edge": "fur", "flippers": "leather", "rope": "rope", "shell": "bone"},
        brows=(0.075, 0.062, 0.025), held={"flippers": "hips"}, woman=1.0),
    "novice": Look(novice, {
        "skin": (0.390, 0.285, 0.240), "lips": (0.270, 0.095, 0.080), "ink": (0.012, 0.010, 0.018), "hair": (0.013, 0.009, 0.009),
        "cloth": (0.098, 0.100, 0.108), "sleeve": (0.098, 0.100, 0.108), "lining": (0.050, 0.030, 0.072), "linen": (0.440, 0.415, 0.360), "veil": (0.011, 0.010, 0.015),
        "rope": (0.260, 0.200, 0.115), "beads": (0.050, 0.022, 0.016), "leather": (0.060, 0.034, 0.021),
    }, ("cloth", "rope", "beads"), {"cloth": (0.42, 0.10, (0.070, 0.054, 0.038))}, {"ink": "skin", "lining": "wool", "beads": "bone"}, brows=(0.012, 0.008, 0.008), woman=1.0),
    "forester": Look(forester, {
        "skin": (0.330, 0.205, 0.148), "hair": (0.265, 0.165, 0.070), "cloth": (0.044, 0.048, 0.023), "red": (0.092, 0.032, 0.016), "moss": (0.085, 0.078, 0.036),
        "hood": (0.092, 0.031, 0.015), "rim": (0.066, 0.022, 0.012), "leather": (0.064, 0.038, 0.024), "leggings": (0.130, 0.076, 0.040), "garter": (0.330, 0.270, 0.175),
        "hose": (0.120, 0.100, 0.070), "gold": (0.250, 0.170, 0.075), "rods": (0.150, 0.110, 0.066), "cut": (0.480, 0.370, 0.210), "leaves": (0.105, 0.190, 0.040),
        "binding": (0.260, 0.200, 0.115), "rope": (0.260, 0.200, 0.115),
    }, ("cloth", "red", "moss"), {}, {"red": "wool", "moss": "wool", "hood": "wool", "rim": "wool", "leggings": "suede", "garter": "rope", "rods": "bone", "cut": "bone", "leaves": "felt", "binding": "rope"},
        brows=(0.110, 0.062, 0.026), man=0.5, held={"rods": "chest", "cut": "chest", "leaves": "chest", "binding": "chest"}),
    "burner": Look(burner, {
        "skin": (0.330, 0.200, 0.142), "soot": (0.040, 0.031, 0.028), "smudge": (0.150, 0.095, 0.070), "hair": (0.028, 0.018, 0.014), "linen": (0.225, 0.195, 0.145), "jerkin": (0.066, 0.036, 0.022),
        "lace": (0.200, 0.156, 0.095), "hose": (0.042, 0.037, 0.034), "band": (0.026, 0.022, 0.019), "cloth": (0.118, 0.093, 0.056), "kerchief": (0.112, 0.024, 0.016),
        "clogs": (0.145, 0.095, 0.052), "basket": (0.150, 0.088, 0.040), "rim": (0.100, 0.057, 0.027), "coal": (0.012, 0.011, 0.012), "ember": (0.550, 0.110, 0.015),
        "leather": (0.064, 0.038, 0.024), "wood": (0.220, 0.130, 0.065), "metal": (0.200, 0.205, 0.210),
    }, ("cloth", "lace"), {"cloth": (0.80, 0.58, (0.020, 0.016, 0.014)), "jerkin": (1.02, 0.90, (0.028, 0.018, 0.013))}, {
        "soot": "skin", "smudge": "skin", "lace": "rope", "cloth": "linen", "kerchief": "linen", "clogs": "bone", "basket": "bone", "rim": "rope", "coal": "rock", "wood": "bone"},
        brows=(0.022, 0.015, 0.012), man=0.8, held={"basket": "chest", "rim": "chest", "coal": "chest", "ember": "chest"}),
    "masker": Look(masker, {
        "skin": (0.360, 0.275, 0.235), "mask": (0.330, 0.305, 0.270), "hair": (0.030, 0.017, 0.012), "cloth": (0.018, 0.015, 0.023),
        "border": (0.100, 0.032, 0.140), "lining": (0.150, 0.050, 0.205), "velvet": (0.050, 0.014, 0.075), "silk": (0.075, 0.066, 0.090),
        "guard": (0.012, 0.010, 0.015), "metal": (0.270, 0.270, 0.290), "linen": (0.480, 0.465, 0.440), "hood": (0.011, 0.009, 0.013),
        "rim": (0.070, 0.022, 0.100), "leather": (0.018, 0.015, 0.017),
    }, ("cloth", "border", "silk", "guard", "metal"), {}, {"mask": "kid", "eye": "void", "iris": "void", "hood": "velvet", "rim": "velvet", "border": "velvet", "guard": "velvet"}, woman=1.0),
}

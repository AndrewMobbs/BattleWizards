"""The witchfinders: rust red, white collars and cold iron. See squad.py for how these work."""

import numpy as np

from body import (ANKLE, ARM, ELBOW, HIP, KNEE, SHOULDER, WRIST, blend, body, ellipsoid, limb, skirt)
from squad import Look, along_arm, box, shoes, union, with_x, within


def falling_collar(p, b, drop, depth=0.0):
    """A broad, plain linen collar that lies over the shoulders and parts at the throat."""
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    lies = blend([b.torso - 0.024 - depth, limb(p, (0.03, 0.020, 1.475), (0.135, 0.018, 1.438), 0.052, 0.050),
                  limb(p, (0, 0.018, 1.45), (0, 0.012, 1.51), 0.072, 0.066)], 0.030)
    edge = np.where(y < 0, drop + 0.10 * x, drop + 0.045 + 0.10 * x)
    parted = np.where(y < 0, 0.004 + 0.30 * np.clip(1.47 - z, 0, 1) - x, -1.0)
    return within(lies, z - 1.512, edge - z, parted, x - 0.178)


def buttons(p, line, heights, radius):
    return union(*[ellipsoid(p, (0, line(h), h), (radius, radius, radius)) for h in heights])


def bucket_boots(p, b):
    """Riding boots with wide tops turned down below the knee."""
    leg = blend([b.legs - 0.013, b.boot - 0.004], 0.02) + 0.003 * np.sin(80 * p[..., 2]) * np.clip((0.40 - p[..., 2]) * 6, 0, 1)
    cup = limb(p, KNEE - (0, 0, 0.115), KNEE - (0, 0, -0.012), 0.066, 0.100)
    cup = within(np.abs(cup) - 0.007, KNEE[2] - 0.105 - p[..., 2], p[..., 2] - KNEE[2] - 0.010)
    return union(within(leg, p[..., 2] - 0.47), cup)


def witchfinder(p, across):
    """Their leader: neat, tireless, and certain. The staff finds the mark that cold iron leaves."""
    b = body(p, girth=-0.002, shoulders=0.002, jaw=-0.004, nose=0.009, brow=0.003)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    # A long black coat, buttoned to the waist and open below it.
    coat = blend([b.torso - 0.010, ellipsoid(p, (0, 0.002, 1.16), (0.150, 0.118, 0.20)), skirt(p, 1.06, 0.55, 0.148, 0.225, 0.035)], 0.03)
    coat = within(coat, z - 1.475, 0.56 - z, np.where((y < 0) & (z < 0.98), 0.012 + 0.16 * (0.98 - z) - x, -1.0))
    front = lambda h: -0.118 - 0.010 * np.sin((h - 1.0) * 7)
    studs = buttons(p, front, np.linspace(1.03, 1.33, 8), 0.0095)
    sleeve = blend([b.upper_arm - 0.013, b.forearm - 0.010], 0.03)
    breeches = blend([limb(p, HIP, HIP * 0.12 + KNEE * 0.88, 0.108, 0.080), ellipsoid(p, (0, 0.012, 0.93), (0.150, 0.118, 0.10))], 0.03)
    breeches = within(breeches, 0.50 - z, z - 1.0)
    # The cape: black outside, rust within, thrown back off the right arm.
    cape = blend([ellipsoid(p, (0, 0.030, 1.405), (0.200, 0.130, 0.080)),
                  limb(p, (0.08, 0.022, 1.445), SHOULDER + (0.052, 0.012, -0.055), 0.078, 0.080),
                  limb(p, (0.115, 0.090, 1.34), (0.185, 0.170, 0.42), 0.100, 0.115),
                  limb(p, (0.0, 0.095, 1.34), (0.0, 0.215, 0.42), 0.110, 0.115)], 0.05)
    folds = 0.008 * np.sin(15 * angle) * np.clip((1.36 - z) * 2.5, 0, 1)
    open_front = np.where(z < 1.44, 0.050 - y - 0.10 * np.clip(across, 0, 0.2), -1.0)
    cape = within(cape + folds, z - 1.478, open_front, 0.40 + 0.010 * np.sin(15 * angle) - z)
    lining = within(cape - 0.002, open_front + 0.024 - 0.05, -open_front - 0.024 + 0.0, z - 1.36)
    collar = falling_collar(p, b, 1.375, 0.012)
    tie = union(limb(p, (0.006, -0.112, 1.455), (0.016, -0.150, 1.370), 0.0055, 0.0055), ellipsoid(p, (0.017, -0.152, 1.362), (0.011, 0.010, 0.017)))
    # The tall hat, with a plain buckled band.
    level = z - 1.722 - 0.05 * (y - 0.02)
    core = limb(p, (0, 0.024, 1.735), (0, 0.030, 1.915), 0.100, 0.076)
    crown = within(core, z - 1.930, -level)
    out = np.hypot(across, (y - 0.022) * 0.94)
    brim = within(np.abs(level - 0.22 * np.clip(out - 0.13, 0, 1) * np.abs(np.cos(angle))) * 0.95 - 0.0062, out - 0.212)
    band = within(core - 0.005, np.abs(level - 0.026) - 0.016)
    buckle = box(p, (0, -0.076, 1.746), (0.023, 0.012, 0.021), 0.004)
    gap = box(p, (0, -0.086, 1.746), (0.014, 0.012, 0.012), 0.002)
    # Lank hair to the collar, and a narrow beard.
    hair = blend([b.hair, limb(p, (0.072, 0.012, 1.67), (0.086, 0.000, 1.505), 0.024, 0.021), limb(p, (0.04, 0.070, 1.66), (0.052, 0.074, 1.500), 0.044, 0.036)], 0.02)
    beard = blend([ellipsoid(p, (0, -0.092, 1.545), (0.020, 0.018, 0.024)), limb(p, (0, -0.102, 1.535), (0, -0.114, 1.480), 0.014, 0.005),
                   limb(p, (0.004, -0.106, 1.594), (0.040, -0.092, 1.582), 0.0075, 0.004)], 0.008)
    hair = union(hair, beard) + 0.002 * np.sin(150 * x + 24 * z)
    gauntlet = blend([limb(p, WRIST - ARM * 0.115, WRIST - ARM * 0.010, 0.062, 0.042), b.hand - 0.003], 0.012)
    belt = skirt(p, 1.045, 1.000, 0.166, 0.168, 0.0)
    clasp = box(p, (0, -0.172, 1.022), (0.028, 0.012, 0.024), 0.005)
    # Cold iron at his belt: a horseshoe, and a ring of long nails.
    q = signed - np.array([0.120, -0.172, 0.905], np.float32)
    shoe = within(np.hypot(np.hypot(q[..., 0], q[..., 2] * 0.88) - 0.044, q[..., 1] * 1.5) - 0.0105, -q[..., 2] - 0.030)
    hung = limb(signed, (0.118, -0.150, 1.01), (0.120, -0.172, 0.945), 0.005, 0.005)
    nails = union(*[limb(signed, (-0.130 + 0.016 * i, -0.150, 0.985), (-0.142 + 0.024 * i, -0.178, 0.845 + 0.012 * (i % 2)), 0.0065, 0.0025) for i in range(4)])
    return {
        "skin": b.head, "eye": b.eye, "hair": hair, "cloth": union(coat, sleeve), "cape": cape, "lining": lining, "hose": breeches,
        "linen": union(collar, tie), "hat": union(crown, brim), "band": band, "leather": union(bucket_boots(p, b), gauntlet, belt, hung),
        "metal": union(studs, np.maximum(buckle, -gap), clasp, shoe, nails),
    }


def gunner(p, across):
    """A hired soldier with an arquebus, after Jacob de Gheyn's drill book."""
    b = body(p, girth=0.010, shoulders=0.010, jaw=0.004, nose=0.004, brow=0.002)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    # A padded doublet, pointed at the waist, with short skirts and wings at the shoulder.
    doublet = blend([b.torso - 0.012, ellipsoid(p, (0, -0.012, 1.15), (0.150, 0.132, 0.17)), skirt(p, 1.045, 0.925, 0.150, 0.190, 0.0)], 0.03)
    doublet = within(doublet, z - 1.470, 0.935 - z)
    seam = within(doublet - 0.002, y, np.minimum(np.abs(np.abs(across) - 0.075 - 0.10 * np.clip(z - 1.1, 0, 1)) - 0.006, x - 0.005), z - 1.40)
    studs = buttons(p, lambda h: -0.138 - 0.010 * np.sin((h - 1.0) * 7), np.linspace(1.02, 1.36, 11), 0.0075)
    wing = blend([ellipsoid(p, SHOULDER + (0.020, 0, 0.010), (0.066, 0.076, 0.040))], 0.01) + 0.003 * np.sin(13 * np.arctan2((p - SHOULDER)[..., 1], (p - SHOULDER)[..., 0]))
    sleeve = blend([along_arm(p, 0.05, 1.0, 0.066, 0.058), limb(p, ELBOW, WRIST - ARM * 0.02, 0.055, 0.037)], 0.03)
    cuffs = limb(p, WRIST - ARM * 0.050, WRIST - ARM * 0.018, 0.045, 0.047)
    # Full breeches, gathered below the knee and tied with garters.
    puff = 0.005 * np.sin(11 * np.arctan2(y, x - 0.110))
    breeches = blend([limb(p, HIP + (0.018, 0, -0.04), HIP * 0.25 + KNEE * 0.75 + (0.016, 0, 0), 0.122, 0.112),
                      limb(p, HIP * 0.25 + KNEE * 0.75, KNEE - (0, 0, 0.02), 0.095, 0.062), ellipsoid(p, (0, 0.012, 0.93), (0.170, 0.132, 0.10))], 0.03) + puff
    breeches = within(breeches, 0.475 - z, z - 1.0)
    garter = within(b.legs - 0.016, np.abs(z - 0.445) - 0.016)
    bow = union(ellipsoid(p, (0.172, -0.012, 0.440), (0.016, 0.030, 0.018)), limb(p, (0.172, -0.012, 0.44), (0.184, -0.030, 0.365), 0.008, 0.011))
    collar = falling_collar(p, b, 1.400, 0.008)
    # The morion: a high comb, and a brim swept up to a point before and behind.
    dome = within(ellipsoid(p, (0, 0.018, 1.692), (0.104, 0.124, 0.116)), 1.692 - z)
    comb = within(ellipsoid(p, (0, 0.022, 1.706), (0.0140, 0.146, 0.152)), 1.70 - z)
    sweep = 1.692 + 1.5 * (y - 0.018) ** 2 - 0.35 * np.clip(x - 0.100, 0, 1)
    plan = np.sqrt((across / 0.142) ** 2 + ((y - 0.018) / 0.205) ** 2) - 1
    brim = within(np.abs(z - sweep) * 0.92 - 0.0062, plan * 0.150)
    rivets = within(dome - 0.005, np.abs(z - 1.714) - 0.007, np.abs(np.sin(11 * angle)) * 0.10 - 0.030)
    helmet = blend([blend([dome, comb], 0.010), brim], 0.006)
    strap = within(b.head - 0.005, np.abs(y + 0.018 - 0.35 * (z - 1.62)) - 0.008, z - 1.70, 1.52 - z)
    hair = blend([b.hair, limb(p, (0.066, 0.040, 1.64), (0.060, 0.055, 1.54), 0.030, 0.026)], 0.02)
    beard = blend([ellipsoid(p, (0, -0.070, 1.540), (0.048, 0.036, 0.034)), limb(p, (0.066, -0.020, 1.60), (0.042, -0.060, 1.552), 0.013, 0.020),
                   limb(p, (0.004, -0.106, 1.594), (0.046, -0.092, 1.580), 0.009, 0.006)], 0.018)
    hair = union(hair, beard) + 0.0022 * np.sin(140 * x + 30 * z)
    # A belt of wooden bottles, each with one charge of powder. Slung from the left shoulder.
    chest = blend([doublet, b.torso - 0.016], 0.02)
    slope = across * 0.78 - (z - 1.20) * 0.62
    sling = within(chest - 0.010, np.abs(slope) - 0.018, z - 1.45, 0.985 - z)
    bottles = []
    for i in range(6):
        h = 1.355 - 0.062 * i
        cx = (h - 1.20) * 0.62 / 0.78
        cy = -0.150 + 0.9 * (abs(cx) ** 2) + (0.020 if h > 1.30 else 0.0)
        bottles += [limb(signed, (cx, cy - 0.010, h - 0.020), (cx, cy - 0.014, h - 0.066), 0.0145, 0.0145),
                    limb(signed, (cx, cy - 0.006, h), (cx, cy - 0.010, h - 0.014), 0.007, 0.010)]
    flask = blend([ellipsoid(signed, (-0.190, -0.050, 0.900), (0.028, 0.058, 0.066)), limb(signed, (-0.190, -0.050, 0.95), (-0.186, -0.045, 1.000), 0.014, 0.009)], 0.01)
    match = union(*[ring_loop(signed, (0.190, -0.055, 0.905), 0.046 + 0.008 * i, 0.0055, 0.008 * i) for i in range(2)])
    belt = skirt(p, 1.040, 1.005, 0.170, 0.172, 0.0)
    return {
        "skin": union(b.head, b.hand), "eye": b.eye, "hair": hair, "jerkin": union(doublet, wing), "seam": seam, "cloth": sleeve,
        "breeches": breeches, "ribbon": union(garter, bow), "hose": b.legs - 0.004, "linen": union(collar, cuffs), "metal": union(helmet, studs),
        "gold": rivets, "leather": union(shoes(p), sling, belt, strap, flask), "wood": union(*bottles), "match": match,
    }


def ring_loop(p, centre, radius, thick, lean):
    q = p - np.asarray(centre, np.float32)
    return np.hypot(np.hypot(q[..., 1], q[..., 2] * 0.70) - radius, q[..., 0] - lean) - thick


def zealot(p, across):
    """One of the faithful, in a laced buff coat and an iron collar, with nails sewn to his brow band."""
    b = body(p, girth=0.016, shoulders=0.014, jaw=0.008, nose=0.003, brow=0.004)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    # Thick ox hide: a close body, and four stiff skirts that swing out over the thigh.
    coat = blend([b.torso - 0.017, ellipsoid(p, (0, 0.002, 1.14), (0.162, 0.126, 0.18)), skirt(p, 1.075, 0.60, 0.158, 0.262, 0.030)], 0.030)
    slits = np.minimum(np.where(y < 0, x, 1.0), np.where(np.abs(y - 0.01) < 0.35, np.abs(y - 0.03) + np.where(x < 0.1, 1.0, 0.0), 1.0))
    coat = within(coat, z - 1.462, 0.61 + 0.008 * np.sin(5 * angle) - z, np.where(z < 1.00, 0.007 + 0.02 * (1.0 - z) - slits, -1.0))
    gap = within(coat - 0.0015, x - 0.006, y, 1.0 - z)
    lacing = []
    for i, h in enumerate(np.linspace(1.06, 1.38, 9)):
        front = -0.128 - 0.014 * np.sin((h - 1.0) * 6.5)
        lacing.append(limb(p, (0.0, front - 0.006, h), (0.030, front - 0.001, h + (0.012 if i % 2 else -0.012)), 0.0048, 0.0048))
    seam = within(coat - 0.003, np.abs(z - 1.055) - 0.005)
    wings = blend([limb(p, SHOULDER + (-0.004, 0, 0.040), SHOULDER + (0.060, 0, -0.034), 0.046, 0.054)], 0.01)
    # Coarse grey sleeves, wrapped at the forearm with iron splints.
    sleeve = blend([b.upper_arm - 0.012, b.forearm - 0.010], 0.03) + 0.003 * np.sin(60 * (p @ ARM))
    arm = (p - ELBOW) @ ARM
    q = p - ELBOW.astype(np.float32)
    turn = np.arctan2(q[..., 1], q @ np.array([0.707, 0, 0.707], np.float32))
    guard = b.forearm - 0.017
    splints = within(guard - 0.003, 0.045 - arm, arm - 0.205, 0.35 - np.abs(np.cos(3 * turn)))
    straps = within(guard, union(np.abs(arm - 0.075) - 0.010, np.abs(arm - 0.180) - 0.010))
    # The iron collar, worn against bewitchment.
    neck = within(blend([limb(p, (0, 0.018, 1.44), (0, 0.010, 1.520), 0.080, 0.075), ellipsoid(p, (0, 0.014, 1.445), (0.135, 0.108, 0.040))], 0.02), z - 1.518, 1.412 + 0.05 * x - z)
    rim = within(limb(p, (0, 0.018, 1.44), (0, 0.010, 1.520), 0.085, 0.080), np.abs(z - 1.510) - 0.007)
    # A shaven head, a linen band about the brow, and a row of nails in it.
    crop = b.hair + 0.0055
    band = within(ellipsoid(p, (0, 0.012, 1.690), (0.093, 0.114, 0.100)), np.abs(z - 1.702 - 0.10 * (y - 0.02)) - 0.017)
    tails = union(limb(signed, (0.020, 0.118, 1.705), (0.045, 0.150, 1.590), 0.012, 0.016), limb(signed, (-0.010, 0.118, 1.705), (-0.035, 0.146, 1.560), 0.012, 0.015))
    nails = []
    for a in (0.0, 0.30, 0.60, 0.90):
        d = np.array([np.sin(a), -np.cos(a), 0.0])
        root = np.array([0, 0.012, 1.692]) + d * (0.092, 0.110, 0)
        nails.append(limb(p, root, root + d * 0.012 + (0, 0, 0.036), 0.0058, 0.0025))
    stubble = within(b.head - 0.0012, 1.590 - 0.5 * np.clip(x - 0.03, 0, 1) - z - 0.0, y - 0.0, 1.525 - z)
    # A rust red sash, so that they know each other in the smoke.
    slope = across * 0.72 + (z - 1.22) * 0.69
    sash = within(coat - 0.009, np.abs(slope - 0.01) - 0.042, z - 1.45, 1.00 - z) + 0.003 * np.sin(120 * slope)
    knot = union(ellipsoid(signed, (0.165, -0.040, 1.010), (0.030, 0.034, 0.030)), limb(signed, (0.180, -0.040, 1.00), (0.232, -0.045, 0.80), 0.020, 0.034))
    belt = skirt(p, 1.030, 0.985, 0.186, 0.188, 0.0)
    clasp = box(p, (0, -0.190, 1.008), (0.026, 0.012, 0.026), 0.005)
    hose = blend([b.legs - 0.010, limb(p, HIP, KNEE, 0.100, 0.070)], 0.02)
    boots = within(blend([b.legs - 0.014, b.boot - 0.004], 0.02) + 0.003 * np.sin(80 * z), z - 0.44)
    return {
        "skin": union(b.head, b.hand), "stubble": stubble, "eye": b.eye, "hair": crop, "buff": union(coat, wings), "seam": union(gap, seam),
        "cloth": sleeve, "sash": union(sash, knot), "linen": union(band, tails), "metal": union(neck, rim, splints, clasp, *nails),
        "leather": union(boots, belt, straps, *lacing), "hose": hose,
    }


WITCHFINDERS = {
    "witchfinder": Look(witchfinder, {
        "skin": (0.350, 0.240, 0.190), "hair": (0.095, 0.078, 0.062), "cloth": (0.021, 0.019, 0.019), "cape": (0.014, 0.013, 0.014),
        "lining": (0.210, 0.052, 0.022), "hose": (0.030, 0.026, 0.024), "linen": (0.500, 0.480, 0.430), "hat": (0.014, 0.012, 0.012),
        "band": (0.060, 0.032, 0.020), "leather": (0.052, 0.030, 0.020), "metal": (0.240, 0.245, 0.250),
    }, ("cloth", "cape", "lining"), {}, {"cape": "wool", "lining": "silk", "band": "leather", "hose": "wool"}, brows=(0.050, 0.040, 0.032)),
    "gunner": Look(gunner, {
        "skin": (0.300, 0.180, 0.125), "hair": (0.110, 0.058, 0.030), "jerkin": (0.150, 0.105, 0.062), "seam": (0.050, 0.033, 0.022),
        "cloth": (0.085, 0.100, 0.110), "breeches": (0.230, 0.055, 0.022), "ribbon": (0.330, 0.250, 0.130), "hose": (0.120, 0.110, 0.095),
        "linen": (0.480, 0.455, 0.400), "metal": (0.200, 0.205, 0.215), "gold": (0.280, 0.180, 0.070), "leather": (0.056, 0.032, 0.020),
        "wood": (0.210, 0.110, 0.050), "match": (0.330, 0.285, 0.200),
    }, (), {}, {"jerkin": "leather", "breeches": "wool", "ribbon": "silk", "wood": "leather", "match": "rope", "hose": "wool"},
        brows=(0.075, 0.038, 0.020)),
    "zealot": Look(zealot, {
        "skin": (0.310, 0.200, 0.150), "stubble": (0.170, 0.115, 0.090), "hair": (0.070, 0.050, 0.038), "buff": (0.300, 0.205, 0.105),
        "seam": (0.090, 0.058, 0.032), "cloth": (0.120, 0.115, 0.105), "sash": (0.230, 0.050, 0.020), "linen": (0.360, 0.335, 0.285),
        "metal": (0.200, 0.205, 0.215), "leather": (0.050, 0.030, 0.020), "hose": (0.045, 0.040, 0.036),
    }, ("buff", "seam"), {}, {"buff": "suede", "stubble": "skin", "hair": "felt", "seam": "leather", "sash": "wool"}, brows=(0.050, 0.034, 0.026)),
}

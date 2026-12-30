"""Creatures of the old stories that are shaped like people: the draugr, the Cailleach, the washer at the ford and the huldra.
A raised spirit is the bare shape of a person, with no face or paint, since the game draws it as smoke.

See squad.py for how these work, and art/beasts/README.md for the folklore each one follows.
"""

import numpy as np

from body import ANKLE, ARM, BALL, ELBOW, KNEE, SHOULDER, TOE, WRIST, blend, body, ellipsoid, limb, skirt
from paint import PAINTS, clouds, noise, step
from squad import Look, along_arm, bare_feet, box, union, with_x, within


def carve(d, hole, k=0.010):
    return -blend([-d, hole], k)


def draugr(p, across):
    """A barrow lord who did not stay dead: swollen, blue-black, and still in what they buried him in."""
    b = body(p, girth=0.030, shoulders=0.030, jaw=0.008, nose=-0.004, brow=0.004)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    tatter = 0.030 * np.sin(5 * angle + 1.0) + 0.020 * np.sin(13 * angle) + 0.012 * np.sin(29 * angle)
    # The mail has rusted through in places. The wool under it has mostly gone.
    mail = blend([b.torso - 0.010, skirt(p, 1.06, 0.60, 0.172, 0.232, 0.045)], 0.03)
    sleeve = along_arm(p, 0.0, 0.78, 0.088, 0.078)
    holes = union(*[ellipsoid(signed, c, r) for c, r in (((-0.085, -0.150, 1.215), (0.052, 0.09, 0.075)), ((0.120, -0.120, 1.040), (0.038, 0.09, 0.050)), ((0.10, 0.150, 1.260), (0.060, 0.09, 0.085)),
                                                          ((-0.060, -0.240, 0.760), (0.040, 0.09, 0.090)), ((0.150, -0.180, 0.700), (0.030, 0.09, 0.075)))])
    mail = within(blend([mail, sleeve], 0.03), z - 1.510, 0.660 + tatter - z, -holes - 0.006 * np.sin(60 * z) * np.sin(55 * across))
    shirt = within(blend([b.torso - 0.002, skirt(p, 1.06, 0.50, 0.150, 0.195, 0.05)], 0.03), z - 1.44, 0.560 + 1.3 * tatter - z)
    # What is left of a cloak, pinned at one shoulder.
    cloak = blend([ellipsoid(p, (0, 0.040, 1.410), (0.215, 0.135, 0.080)), limb(p, (0.09, 0.105, 1.36), (0.155, 0.165, 0.40), 0.120, 0.120), limb(p, (0, 0.125, 1.36), (0, 0.190, 0.40), 0.110, 0.120)], 0.06)
    cloak = within(cloak + 0.012 * np.sin(15 * angle + 2 * np.sin(4 * z)) * np.clip((1.35 - z) * 2, 0, 1), z - 1.485, 0.42 + 3.0 * np.abs(tatter) - z, np.where(y < 0.03, 1.345 + 0.25 * across - z, -1.0),
                   -(ellipsoid(signed, (0.10, 0.25, 0.72), (0.055, 0.20, 0.12))))
    pin = np.hypot(np.hypot(across - 0.125, z - 1.395) - 0.026, y + 0.112) - 0.0065
    pin = union(pin, limb(signed, (0.150, -0.118, 1.440), (0.095, -0.128, 1.335), 0.0045, 0.0030))
    legs = b.legs + 0.0035 * np.sin((z + 0.35 * across) * 120) * (z < 0.48)
    bones = blend([bare_feet(p) - 0.004, limb(p, ANKLE + (0, 0, 0.10), ANKLE, 0.045, 0.040)], 0.02)
    nails = union(*[limb(p, BALL + (dx, -0.075 + abs(dx) * 0.4, -0.008), BALL + (dx * 1.05, -0.104 + abs(dx) * 0.4, -0.016), 0.0085, 0.004) for dx in (-0.026, -0.008, 0.010, 0.027)])
    # A helm with a guard like spectacles, as found at Gjermundbu, on a face gone slack.
    head = carve(b.head, ellipsoid(p, (0.052, -0.080, 1.590), (0.016, 0.030, 0.028)), 0.014)
    head = carve(head, within(np.abs(z - 1.577 + 2.0 * x * x) - 0.0065, ellipsoid(p, (0, -0.090, 1.578), (0.034, 0.030, 0.030))), 0.005)
    teeth = within(ellipsoid(p, (0, -0.070, 1.578), (0.034, 0.028, 0.018)), 0.0016 - np.abs(((x / 0.0095) % 1) - 0.5) * 0.0095)
    dome = within(ellipsoid(p, (0, 0.016, 1.682), (0.106, 0.122, 0.122)), 1.672 - z)
    bands = within(dome - 0.005, union(x - 0.013, np.abs(z - 1.684) - 0.013, np.abs(y - 0.016) - 0.013))
    spectacles = np.hypot(np.hypot((x - 0.034) / 1.12, z - 1.644) - 0.0245, y + 0.098 - 0.9 * np.maximum(x - 0.03, 0)) - 0.0062
    guard = blend([spectacles, limb(p, (0, -0.112, 1.672), (0, -0.126, 1.600), 0.0085, 0.0065), limb(p, (0.055, -0.080, 1.655), (0.092, -0.040, 1.676), 0.007, 0.008)], 0.006)
    beard = blend([limb(p, (0.012, -0.085, 1.545), (0.020, -0.135, 1.330), 0.034, 0.016), limb(p, (0.052, -0.050, 1.570), (0.040, -0.120, 1.400), 0.022, 0.014), limb(p, (0.008, -0.108, 1.597), (0.042, -0.098, 1.545), 0.0095, 0.007)], 0.02)
    hair = blend([limb(p, (0.070, 0.040, 1.66), (0.110, 0.060, 1.36), 0.040, 0.024), limb(p, (0, 0.085, 1.66), (0, 0.130, 1.34), 0.066, 0.050)], 0.03)
    strands = 0.0045 * np.sin(130 * x + 26 * z + 3 * np.sin(17 * z)) + 0.004 * np.sin(70 * x - 40 * z)
    arm_rings = union(*[ring_on_arm(p, t, 0.052 + 0.0, 0.0065) for t in (0.52, 0.60)])
    belt = skirt(p, 1.050, 1.005, 0.186, 0.190, 0.0)
    buckle = box(signed, (0.0, -0.195, 1.028), (0.034, 0.014, 0.026), 0.006)
    claws = union(*[limb(p, tip, tip + ARM * 0.026 + np.array([-0.012, 0, -0.012]), 0.0062, 0.0020) for tip in fingertips()])
    return {
        "skin": union(head, blend([b.forearm, b.hand - 0.004], 0.01), bones, b.torso), "eye": b.eye, "hair": union(hair, beard) + strands, "cloth": shirt, "cloak": cloak, "mail": mail,
        "hose": within(legs, z - 1.0), "helm": union(dome, bands, guard), "gold": union(pin, arm_rings, buckle), "leather": belt, "nail": union(claws, nails), "teeth": teeth,
    }


def fingertips():
    """Where the four fingers end in body.py."""
    palm = np.array([-0.707, 0.0, -0.707])
    return [WRIST + ARM * (0.088 + length * 0.97) + np.array([0, -0.030 + i * 0.0205, 0]) + palm * 0.030 for i, length in enumerate((0.074, 0.084, 0.079, 0.062))]


def ring_on_arm(p, along, radius, thick):
    """A hoop round the forearm, part way from elbow to wrist."""
    q = p - (ELBOW * (1 - along) + WRIST * along).astype(np.float32)
    level = q @ ARM.astype(np.float32)
    out = np.sqrt(np.maximum((q * q).sum(-1) - level * level, 0))
    return np.hypot(out - radius, level) - thick + 0.0014 * np.sin(160 * level + 6 * np.arctan2(q[..., 1], q[..., 2]))


HAG_EYE = np.array([0, -0.092, 1.652])


def cailleach(p, across):
    """The old woman of winter: a blue-faced giantess with one eye, who carries the mountains about in a creel."""
    b = body(p, girth=-0.002, shoulders=0.010, hips=0.014, bust=0.004, jaw=-0.004, nose=0.014, brow=0.0)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    # Where two eyes would be there is only skin, and one eye above the nose.
    head = blend([b.head, ellipsoid(p, (0.034, -0.076, 1.640), (0.026, 0.026, 0.022)), ellipsoid(p, (0.050, -0.066, 1.606), (0.022, 0.024, 0.018)), limb(p, (0, -0.088, 1.554), (0, -0.118, 1.540), 0.020, 0.011)], 0.014)
    head = carve(head, ellipsoid(p, HAG_EYE + (0, -0.022, 0), (0.027, 0.026, 0.0155)), 0.010)
    head = blend([head, limb(p, (0, -0.108, 1.673), (0.034, -0.096, 1.662), 0.0085, 0.006), limb(p, (0, -0.103, 1.634), (0.024, -0.096, 1.640), 0.005, 0.004)], 0.007)
    head = carve(head, ellipsoid(p, (0.054, -0.076, 1.582), (0.014, 0.024, 0.020)), 0.012)
    grin = 1.578 + 5.0 * x * x
    head = carve(head, within(np.abs(z - grin) - 0.0085, ellipsoid(p, (0, -0.090, 1.582), (0.036, 0.036, 0.040))), 0.004)
    lines = 0.0014 * noise((signed * np.array([1, 1, 2.4], np.float32)).reshape(-1, 3), 0.012, 301).reshape(z.shape) * (z > 1.52)
    teeth = union(*[limb(p, (tx, -0.090 + 6 * tx * tx, 1.586 + 5 * tx * tx), (tx, -0.096 + 6 * tx * tx, 1.572 + 5 * tx * tx), 0.0048, 0.0036) for tx in (0.005, 0.016, 0.026)])
    gown = blend([b.torso - 0.008, skirt(p, 1.08, 0.03, 0.124, 0.275, 0.075)], 0.03)
    gown = within(gown, z - 1.45, 0.045 + 0.012 * np.sin(11 * angle) - z)
    sleeve = within(blend([b.upper_arm - 0.012, limb(p, ELBOW, WRIST - ARM * 0.05, 0.056, 0.066)], 0.03), (p - (WRIST - ARM * 0.055)) @ ARM)
    # The plaid is the snow cloud: over her head, round her shoulders and trailing behind.
    plaid = blend([ellipsoid(p, (0, 0.034, 1.690), (0.112, 0.126, 0.122)), limb(p, (0, 0.050, 1.65), (0, 0.045, 1.46), 0.110, 0.122), ellipsoid(p, (0, 0.026, 1.410), (0.212, 0.148, 0.090)),
                   along_arm(p, 0.0, 0.50, 0.086, 0.092), limb(p, (0.110, 0.075, 1.36), (0.205, 0.150, 0.16), 0.115, 0.120), limb(p, (0, 0.095, 1.36), (0, 0.215, 0.16), 0.115, 0.125)], 0.055)
    folds = 0.0080 * np.sin(15 * angle + 1.2 * np.sin(4 * z)) * np.clip((1.36 - z) * 2.5, 0, 1) + 0.005 * np.sin(24 * z + 6 * across) * np.clip(1 - np.abs(z - 1.42) * 7, 0, 1)
    face = np.hypot(x / 0.074, (z - 1.612) / 0.112) * 0.074 - 0.074
    opening = np.where(y < 0.03, np.where(z > 1.50, -face, 0.075 + 0.16 * np.clip((1.36 - z) / 0.7, 0, 1) - x), -1.0)
    crossing = np.where((y < 0.03) & (z < 1.52) & (z > 1.30), -0.02, 0) + opening
    plaid = within(plaid + folds, crossing, 0.145 + 0.03 * np.sin(7 * angle) + 0.018 * np.sin(17 * angle) - z)
    # Hair like frosted brushwood.
    hair = blend([within(b.hair - 0.002, y - 0.05), limb(p, (0.050, -0.066, 1.722), (0.082, -0.066, 1.560), 0.017, 0.014), limb(p, (0.082, -0.066, 1.560), (0.088, -0.165, 1.200), 0.022, 0.010),
                  limb(p, (0.060, -0.080, 1.500), (0.045, -0.170, 1.270), 0.014, 0.006)], 0.02)
    hair = hair + 0.0050 * np.sin(150 * x + 40 * z + 4 * np.sin(19 * z)) + 0.0030 * np.sin(90 * z + 60 * x)
    # The creel, full of the stones she drops to make hills.
    q = signed - np.array([0, 0.295, 1.200], np.float32)
    around, height = np.hypot(q[..., 0], q[..., 1] * 1.08), q[..., 2]
    wall = np.abs(around - 0.168 - 0.13 * height - 0.004 * np.sin(np.arctan2(q[..., 1], q[..., 0]) * 22 + np.floor(height / 0.022) * np.pi)) - 0.010
    creel = union(within(wall * 0.8, np.abs(height) - 0.200), within(around - 0.150, np.abs(height + 0.190) - 0.012), np.hypot(around - 0.196, height - 0.200) - 0.015)
    stones = []
    for sx, sy, sz, r in ((-0.085, 0.250, 1.400, 0.092), (0.080, 0.245, 1.405, 0.086), (0.0, 0.365, 1.400, 0.098), (0.010, 0.285, 1.470, 0.078), (0.110, 0.350, 1.395, 0.062), (-0.110, 0.345, 1.390, 0.064)):
        r3 = (signed - np.array([sx, sy, sz], np.float32)) / r
        facets = np.max(np.stack([np.abs(r3 @ np.array(d, np.float32)) for d in ((0.9, 0.3, 0.3), (-0.3, 0.9, 0.3), (0.2, -0.35, 0.92), (0.66, 0.66, -0.36), (-0.6, 0.5, 0.62))]), 0)
        stones.append((facets - 0.80) * r)
    straps = within(blend([b.torso, limb(p, (0, 0.022, 1.415), (0.16, 0.015, 1.42), 0.070, 0.060)], 0.03) - 0.028, np.abs(x - 0.118) - 0.016, 1.03 - z, z - 1.52)
    apron = within(gown - 0.006, y, x - 0.115 - 0.05 * (1.0 - z), z - 1.03, 0.300 + 0.02 * np.sin(23 * across) - z)
    belt = skirt(p, 1.058, 1.024, 0.140, 0.143, 0.0)
    # Ice along the hems, and hanging from the creel.
    icicles = []
    for a in np.linspace(0, 2 * np.pi, 34, endpoint=False):
        length = 0.028 + 0.030 * (np.sin(a * 7.3) * 0.5 + 0.5)
        c = np.array([1.2 * 0.262 * np.cos(a), 0.268 * np.sin(a), 0.075])
        icicles.append(limb(signed, c, c - (0, 0, length), 0.012, 0.0025))
    for a in np.linspace(-2.6, -0.5, 9):
        c = np.array([0.150 * np.cos(a), 0.295 - 0.140 * np.sin(a), 1.005])
        icicles.append(limb(signed, c, c - (0, 0, 0.05 + 0.05 * abs(np.sin(a * 5))), 0.012, 0.002))
    ice = union(*icicles, within(gown - 0.004, z - 0.085 - 0.02 * np.sin(9 * angle)))
    return {
        "skin": union(head + lines, b.hand), "eye": ellipsoid(p, HAG_EYE, (0.0185, 0.0180, 0.0165)), "teeth": teeth, "hair": hair, "gown": union(gown, sleeve), "plaid": plaid, "apron": apron,
        "creel": creel, "stone": union(*stones), "leather": union(b.boot, belt, straps), "ice": ice,
    }


# The way something must hang from the left hand at rest, to hang straight down in the idle pose.
LEFT_DOWN = np.array([0.5144, 0.2871, -0.8081])


def washer(p, across):
    """The washer at the ford: a small drowned woman in green, washing the shirts of those about to die."""
    b = body(p, girth=-0.010, shoulders=-0.012, hips=0.008, bust=-0.004, jaw=-0.010, nose=0.004, brow=-0.002)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    # The gown is kilted up to the knee and stuck to her with water.
    pleats = 0.006 * np.sin(24 * angle + 2 * np.sin(6 * z)) * np.clip((1.02 - z) * 4, 0, 1)
    gown = blend([b.torso - 0.006, skirt(p, 1.08, 0.40, 0.114, 0.182, 0.10) + pleats], 0.03)
    gown = within(gown, z - 1.468, 0.440 + 0.035 * np.sin(6 * angle + 0.8) + 0.012 * np.sin(17 * angle) - z)
    tuck = blend([ellipsoid(signed, (0.130, -0.090, 0.930), (0.075, 0.075, 0.095)), limb(signed, (0.130, -0.100, 0.90), (0.150, -0.110, 0.62), 0.050, 0.030)], 0.04) + 0.007 * np.sin(80 * across + 20 * z)
    gown = blend([gown, tuck], 0.03)
    shift = within(blend([b.torso - 0.002, skirt(p, 1.06, 0.30, 0.104, 0.150, 0.07)], 0.03), z - 1.482, 0.335 + 0.02 * np.sin(8 * angle) - z)
    sleeve = within(blend([b.upper_arm - 0.010, limb(p, ELBOW, ELBOW * 0.55 + WRIST * 0.45, 0.054, 0.058)], 0.03) + 0.003 * np.sin(90 * (p @ ARM)), (p - (ELBOW * 0.60 + WRIST * 0.40)) @ ARM)
    # Red webbed feet, like a goose's.
    toes = [np.array([0.114 + 0.115 * np.sin(a), -0.055 - 0.175 * np.cos(a), 0.014]) for a in (-0.42, 0.02, 0.48)]
    heel = np.array([0.110, -0.030, 0.040])
    webbed = blend([limb(p, ANKLE + (0, 0, 0.16), ANKLE, 0.030, 0.027), limb(p, (0.108, 0.045, 0.028), heel, 0.027, 0.026)] + [limb(p, heel, t, 0.020, 0.0125) for t in toes], 0.014)
    q = p - np.array([0.114, -0.055, 0], np.float32)
    fan = np.arctan2(q[..., 0], -q[..., 1])
    web = within(np.abs(z - 0.016) - 0.0050, np.hypot(q[..., 0], q[..., 1]) - 0.160 + 0.022 * np.cos((fan - 0.03) * 13.5), np.abs(fan - 0.03) - 0.46)
    spurs = union(*[limb(p, t, t + (t - heel) * 0.16 + np.array([0, 0, -0.004]), 0.0070, 0.0022) for t in toes])
    feet = within(blend([webbed, web], 0.008), -z)
    # Long wet hair, hanging in ropes, and half of it over her face.
    hair = blend([b.hair - 0.001, limb(p, (0.062, 0.030, 1.680), (0.092, 0.030, 1.440), 0.034, 0.030), limb(p, (0.0, 0.085, 1.66), (0.0, 0.125, 1.02), 0.066, 0.060), limb(p, (0.055, 0.095, 1.45), (0.070, 0.130, 0.92), 0.044, 0.014)], 0.03)
    ropes = blend([limb(p, (0.082, -0.030, 1.640), (0.096, -0.100, 1.420), 0.020, 0.018), limb(p, (0.096, -0.100, 1.420), (0.088, -0.150, 1.020), 0.019, 0.007), limb(p, (0.066, -0.060, 1.520), (0.052, -0.150, 1.120), 0.015, 0.005)], 0.012)
    veil = blend([limb(signed, (-0.020, -0.070, 1.755), (-0.056, -0.094, 1.660), 0.018, 0.012), limb(signed, (-0.056, -0.094, 1.660), (-0.052, -0.106, 1.480), 0.011, 0.007), limb(signed, (0.030, -0.070, 1.748), (0.068, -0.080, 1.640), 0.014, 0.009)], 0.008)
    hair = union(hair, blend([ropes, veil], 0.01)) + 0.0038 * np.sin(120 * x + 18 * z + 3 * np.sin(11 * z))
    # One long tooth, and hollow cheeks.
    head = carve(b.head, ellipsoid(p, (0.054, -0.078, 1.590), (0.014, 0.026, 0.026)), 0.014)
    tooth = limb(signed, (0.007, -0.098, 1.584), (0.009, -0.107, 1.556), 0.0052, 0.0034)
    # The shirt she is washing, with the blood still coming out of it.
    hang = LEFT_DOWN / np.linalg.norm(LEFT_DOWN)
    wide = np.cross(hang, (0, 1, 0)) * 0.35 + np.array([0, 0.94, 0])
    wide = wide - hang * (wide @ hang)
    wide /= np.linalg.norm(wide)
    s = signed - (WRIST + ARM * 0.085 + np.array([-0.707, 0, -0.707]) * 0.022).astype(np.float32)
    down, side, deep = s @ hang.astype(np.float32), s @ wide.astype(np.float32), s @ np.cross(hang, wide).astype(np.float32)
    spread = 0.026 + 0.200 * np.clip(down / 0.30, 0, 1) ** 0.8
    ripple = (0.020 * np.sin(side * 60 + 1.5 * np.sin(down * 9)) + 0.010 * np.sin(side * 27 + 2)) * np.clip(down * 6, 0.25, 1)
    shirt = within(np.abs(deep - ripple) * 0.55 - 0.0068, np.abs(side) - spread - 0.012 * np.sin(down * 30), -0.045 - down, down - 0.560 - 0.035 * np.sin(side * 34))
    arm = within(np.hypot(side - 0.135 - 0.10 * (down - 0.25), deep - ripple - 0.012) - 0.034, np.abs(down - 0.40) - 0.24)
    drops = union(*[ellipsoid(signed, WRIST + ARM * 0.085 + hang * d + wide * w, (0.0062, 0.0062, 0.0062)) for d, w in ((0.640, -0.07), (0.665, 0.05), (0.735, -0.06))])
    belt = skirt(p, 1.052, 1.030, 0.124, 0.126, 0.0) + 0.003 * np.sin(60 * angle)
    return {
        "skin": union(head, b.hand, b.forearm, within(b.legs, z - 0.50), b.torso), "eye": b.eye, "hair": hair, "gown": union(gown, sleeve), "linen": shift, "foot": union(feet, spurs), "tooth": tooth,
        "shirt": union(shirt, arm), "blood": drops, "rope": belt,
    }


def huldra(p, across):
    """The hidden woman of the forest: a farmer's daughter from the front, and a rotten tree from behind."""
    b = body(p, girth=-0.006, shoulders=-0.012, hips=0.014, bust=0.010, jaw=-0.012, nose=-0.003, brow=-0.003)
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y - 0.01, across)
    # A linen blouse buttoned to the neck, a red laced bodice and a full skirt.
    blouse = within(blend([b.torso - 0.004, limb(p, (0, 0.018, 1.44), (0, 0.008, 1.505), 0.064, 0.060)], 0.02), z - 1.500, 1.0 - z)
    sleeve = blend([along_arm(p, 0.05, 1.0, 0.072, 0.078), limb(p, ELBOW, WRIST - ARM * 0.05, 0.078, 0.056)], 0.03) + 0.004 * np.sin(12 * np.arctan2(y, z - 1.25 + x * 0.0))
    cuff = limb(p, WRIST - ARM * 0.055, WRIST - ARM * 0.020, 0.042, 0.043)
    bodice = within(b.torso - 0.011, z - 1.340 + 0.30 * np.clip(0.10 - x, 0, 1) * (y < 0.02), 1.030 - z, np.where(y < 0, 0.030 - x, -1.0))
    edging = within(bodice - 0.004, union(np.abs(z - 1.325 + 0.30 * np.clip(0.10 - x, 0, 1) * (y < 0.02)) - 0.010, within(x - 0.048, y)))
    panel = within(b.torso - 0.009, x - 0.040, y, z - 1.285, 1.030 - z)
    clasps = union(*[limb(p, (0, -0.139 + 0.012 * i, 1.255 - 0.055 * i), (0.040, -0.133 + 0.012 * i, 1.255 - 0.055 * i), 0.0045, 0.0045) for i in range(4)])
    skirts = within(skirt(p, 1.060, 0.085, 0.128, 0.285, 0.045) + 0.0045 * np.sin(40 * angle) * np.clip((1.02 - z) * 4, 0, 1), 0.100 - z)
    border = within(skirts - 0.004, union(np.abs(z - 0.150) - 0.018, np.abs(z - 0.195) - 0.006))
    apron = within(skirts - 0.007, y, x - 0.090 - 0.075 * (1.03 - z), z - 1.040, 0.250 - z)
    belt = skirt(p, 1.068, 1.036, 0.138, 0.141, 0.0)
    # Straw-coloured hair to the hips, brought forward, and a wreath of what grows in the wood.
    hair = blend([b.hair - 0.004, limb(p, (0.064, 0.000, 1.690), (0.100, -0.020, 1.480), 0.034, 0.036), limb(p, (0.100, -0.020, 1.480), (0.112, -0.135, 1.240), 0.036, 0.034), limb(p, (0.112, -0.135, 1.240), (0.110, -0.190, 0.980), 0.034, 0.012),
                  limb(p, (0, 0.085, 1.67), (0, 0.100, 1.50), 0.070, 0.056)], 0.03)
    hair = hair + 0.0036 * np.sin(140 * x + 24 * z + 4 * np.sin(13 * z)) + 0.003 * np.sin(60 * x - 34 * z)
    level = z - 1.722 + 0.16 * (y - 0.02)
    crown_turn = np.arctan2(y - 0.020, across)
    hoop = np.hypot(np.hypot(across, (y - 0.020) * 0.88) - 0.101, level) - 0.0095
    leaves, flowers = [hoop + 0.003 * np.sin(crown_turn * 30)], []
    for i in range(24):
        a = i * 2 * np.pi / 24
        c = np.array([0.104 * np.cos(a), 0.020 + 0.118 * np.sin(a), 1.722 - 0.16 * 0.118 * np.sin(a)])
        out = np.array([np.cos(a), np.sin(a), 0])
        if i % 3 == 1:
            flowers.append(union(ellipsoid(signed, c + out * 0.010, (0.0145, 0.0145, 0.0125)), *[ellipsoid(signed, c + out * 0.010 + 0.012 * np.array([-np.sin(a) * np.cos(k), np.cos(a) * np.cos(k), np.sin(k)]), (0.0080, 0.0080, 0.0080)) for k in np.arange(0, 6.2, 1.26)]))
        else:
            leaves.append(limb(signed, c, c + out * 0.020 + np.array([-np.sin(a), np.cos(a), 0]) * 0.022 + np.array([0, 0, 0.020 * (-1) ** i]), 0.0085, 0.0025))
    # Her back: bark, with a hollow in it that goes in further than it should.
    trunk = blend([ellipsoid(p, (0, 0.070, 1.245), (0.150, 0.088, 0.215)), limb(p, (0.085, 0.085, 1.10), (0.095, 0.075, 1.38), 0.040, 0.036)], 0.03)
    ridges = 0.010 * np.abs(np.sin(38 * across + 1.6 * np.sin(8 * z))) + 0.005 * np.sin(90 * across + 14 * z)
    trunk = within(trunk + ridges - 0.012, 0.035 - y, z - 1.430)
    gap = ellipsoid(signed, (0.004, 0.165, 1.235), (0.062 + 0.0, 0.085, 0.140)) + 0.010 * np.sin(5 * np.arctan2(z - 1.235, across))
    lip = np.maximum(np.abs(gap + 0.002) - 0.014, trunk - 0.012)
    bark = blend([carve(trunk, gap, 0.012), lip], 0.012)
    behind = within(ellipsoid(signed, (0.004, 0.105, 1.235), (0.075, 0.050, 0.150)), trunk + 0.012)
    fungus = union(*[within(ellipsoid(signed, c, (r, r, r * 0.32)), c[2] - z - r * 0.1) for c, r in (((0.090, 0.150, 1.150), 0.034), ((0.100, 0.142, 1.105), 0.026), ((-0.085, 0.150, 1.330), 0.028))])
    clear = union(gap - 0.0, trunk - 0.016)
    blouse, bodice, edging = (within(d, -np.maximum(clear, 0.05 - y)) for d in (blouse, bodice, edging))
    torso = within(b.torso, y - 0.04)
    # And a cow's tail, which she would rather you had not noticed.
    path = [np.array(c) for c in ((0, 0.130, 0.960), (0.030, 0.260, 0.780), (0.050, 0.325, 0.480), (0.110, 0.335, 0.270), (0.190, 0.330, 0.200))]
    tail = union(*[limb(signed, a, c, ra, rc) for a, c, ra, rc in zip(path, path[1:], (0.022, 0.018, 0.0145, 0.013), (0.018, 0.0145, 0.013, 0.012))])
    tuft = blend([limb(signed, path[-1], path[-1] + (0.040, 0, -0.055), 0.017, 0.032), limb(signed, path[-1] + (0.040, 0, -0.055), path[-1] + (0.055, 0.005, -0.135), 0.030, 0.004)], 0.01) + 0.005 * np.sin(160 * across + 40 * z)
    return {
        "skin": union(b.head, b.hand, within(b.legs, z - 0.5), torso, bare_feet(p)), "eye": b.eye, "hair": hair, "linen": union(blouse, sleeve, cuff, apron), "bodice": bodice, "border": union(edging, border), "panel": panel,
        "gold": clasps, "cloth": skirts, "leather": belt, "leaf": union(*leaves), "flower": union(*flowers), "bark": bark, "hollow": behind, "fungus": fungus, "tail": tail, "tuft": tuft,
    }


# --- What they are made of ---------------------------------------------------------

def corpse(p, n, c, grain):
    """Skin the colour the sagas call hel-blue: black where the blood has settled, with the veins showing."""
    blotch, pore = clouds(p, 0.070, 310), noise(p, 0.0045, 311)
    settled = step(0.2, -0.7, n[:, 2]) * 0.40
    vein = step(0.040, 0.012, np.abs(clouds(p, 0.055, 312, 2)))[:, None] * 0.55
    sore = step(0.46, 0.58, clouds(p, 0.030, 313))[:, None]
    tone = c * (1 + 0.45 * blotch - settled + 0.08 * pore)[:, None]
    tone = tone * (1 - vein) + c * 0.22 * vein
    tone = tone * (1 - sore) + np.array([0.070, 0.028, 0.030]) * sore
    return tone, 0.0004 * pore + 0.0006 * vein[:, 0] - 0.0008 * sore[:, 0], 0.46 + 0.10 * blotch, 0.0, 1.0


def winter_skin(p, n, c, grain):
    """Old blue skin, with rime on whatever faces the sky."""
    crease, blotch, pore = 1 - np.abs(noise(p * (1, 1, 2.2), 0.011, 314)) * 2, clouds(p, 0.045, 315), noise(p, 0.004, 316)
    rime = (step(0.30, 0.95, n[:, 2] + 0.5 * clouds(p, 0.016, 317)) * 0.60)[:, None]
    tone = c * (1 + 0.35 * blotch - 0.38 * step(0.6, 1.0, crease) + 0.08 * pore)[:, None]
    return tone * (1 - rime) + np.array([0.46, 0.52, 0.56]) * rime, -0.0008 * step(0.6, 1.0, crease), 0.58, 0.0, 1.0


def corpse_light(p, n, c, grain):
    """Eyes like the moon seen through cloud."""
    r = np.hypot(np.abs(p[:, 0]) - 0.0305, p[:, 2] - 1.643) / 0.0100
    return np.array([0.72, 0.92, 0.95]) * (0.18 + 0.95 * step(1.0, 0.15, r))[:, None], 0.0, 0.12, 0.0, 1.0


def hag_eye(p, n, c, grain):
    r = np.hypot(p[:, 0], p[:, 2] - HAG_EYE[2]) / 0.0105
    iris = np.array([0.36, 0.52, 0.60]) * (0.55 + 0.6 * r + 0.25 * noise(p * (1, 0, 1), 0.0016, 318))[:, None]
    white = np.array([0.42, 0.40, 0.34]) * (1 - 0.35 * step(1.2, 1.8, r))[:, None]
    return np.where((r < 0.40)[:, None], 0.004, np.where((r < 1.0)[:, None], iris, white)), 0.0, 0.08, 0.0, 1.0


def mail(p, n, c, grain):
    """Rows of rings, rusted brown, and orange where they have rusted through."""
    u, v = np.arctan2(p[:, 1], p[:, 0]) * 0.16 / 0.0085, p[:, 2] / 0.0075
    row = np.floor(v)
    link = np.hypot((u + 0.5 * (row % 2)) % 1 - 0.5, v % 1 - 0.5)
    wire = step(0.20, 0.09, np.abs(link - 0.36))
    rust = step(-0.25, 0.45, clouds(p, 0.060, 319))[:, None]
    metal = np.array([0.075, 0.072, 0.070]) * (1 - rust) + np.array([0.120, 0.052, 0.022]) * rust
    return metal * (0.28 + 0.95 * wire)[:, None] * (1 + 0.25 * noise(p, 0.004, 320))[:, None], 0.0012 * wire, 0.62 + 0.25 * rust[:, 0], 0.0, 1.0


def rusted(p, n, c, grain):
    rust = step(-0.35, 0.30, clouds(p, 0.035, 321))[:, None]
    tone = c * (1 - rust) + np.array([0.110, 0.048, 0.022]) * rust
    return tone * (1 + 0.35 * noise(p, 0.005, 322))[:, None], 0.0008 * rust[:, 0] * noise(p, 0.003, 323), 0.50 + 0.35 * rust[:, 0], 0.55 * (1 - rust[:, 0]), 1.0


def plaid(p, n, c, grain):
    """Undyed wool in a wide check, white with snow along the top of every fold."""
    u, v = np.arctan2(p[:, 1] - 0.01, p[:, 0]) * 0.24 / 0.105, p[:, 2] / 0.105
    twill = 0.5 + 0.5 * np.sin((p[:, 2] + np.arctan2(p[:, 1], p[:, 0]) * 0.2) * 1400)
    dark = (np.abs(u % 1 - 0.5) < 0.17).astype(float) + (np.abs(v % 1 - 0.5) < 0.17)
    fine = (np.abs(u % 1 - 0.05) < 0.022).astype(float) + (np.abs(v % 1 - 0.05) < 0.022)
    tone = c * (1.25 - 0.40 * dark)[:, None] + np.array([0.10, 0.13, 0.17]) * 0.6 * fine[:, None]
    tone = tone * (0.86 + 0.20 * twill + 0.16 * clouds(p, 0.05, 324))[:, None]
    snow = step(0.42, 0.90, n[:, 2] + 0.35 * clouds(p, 0.022, 325))[:, None]
    return tone * (1 - snow) + np.array([0.55, 0.59, 0.63]) * snow, 0.0004 * twill + 0.0012 * snow[:, 0], 0.94, -0.20, 1.0


def wicker(p, n, c, grain):
    around, up = np.arctan2(p[:, 1] - 0.295, p[:, 0]) * 22 / np.pi, p[:, 2] / 0.022
    weave = np.sin(np.pi * around / 2 + np.floor(up) * np.pi)
    rod = np.sqrt(np.clip(1 - (2 * (up % 1) - 1) ** 2, 0, 1))
    return c * (0.40 + 0.65 * rod + 0.25 * weave * rod + 0.15 * clouds(p, 0.04, 326))[:, None], 0.0020 * rod, 0.82, 0.0, 1.0


def soaked(p, n, c, grain):
    """Wool wet through: dark, heavy and shining along the folds."""
    ribs, damp = noise(p * (1, 1, 0.12), 0.010, 327), clouds(p, 0.09, 328)
    stain = step(0.62, 0.42, p[:, 2] + 0.05 * damp)[:, None] * 0.55
    tone = c * (1 + 0.28 * ribs + 0.30 * damp)[:, None]
    return tone * (1 - stain) + np.array([0.028, 0.020, 0.012]) * stain, 0.0008 * ribs, 0.66 + 0.14 * damp, 0.0, 1.0


def bloodied(p, n, c, grain):
    """Linen that will not come clean."""
    old = step(-0.05, 0.40, clouds(p, 0.075, 329))[:, None]
    fresh = step(0.22, 0.50, clouds(p, 0.050, 330))[:, None]
    tone = c * (1 + 0.10 * noise(p, 0.004, 331))[:, None]
    tone = tone * (1 - 0.85 * old) + np.array([0.200, 0.060, 0.045]) * 0.85 * old
    return tone * (1 - fresh) + np.array([0.120, 0.006, 0.006]) * fresh, 0.0003 * noise(p, 0.003, 332), 0.55 - 0.25 * fresh[:, 0], 0.0, 1.0


def webbing(p, n, c, grain):
    """The scaly red skin of a water bird's foot."""
    scale = 1 - np.abs(noise(p * (1, 1.6, 1.6), 0.0065, 333)) * 1.6
    return c * (0.62 + 0.55 * scale + 0.20 * clouds(p, 0.03, 334))[:, None], 0.0005 * scale, 0.38, 0.0, 1.0


def leafy(p, n, c, grain):
    return c * (1 + 0.55 * clouds(p, 0.014, 335) + 0.25 * noise(p, 0.004, 336))[:, None], 0.0008 * noise(p, 0.004, 336), 0.70, 0.0, 1.0


def spirit(p, across):
    """Smoke in the shape of a person: a whole body, with no face, no clothes and nothing to tell a man from a woman."""
    b = body(p)
    legs = blend([
        b.legs,
        limb(p, KNEE, ANKLE, 0.052, 0.036),
        limb(p, ANKLE + (0, 0.012, -0.045), BALL, 0.036, 0.030),
        limb(p, BALL, TOE, 0.030, 0.022),
    ], 0.035)
    legs = np.maximum(legs, -p[..., 2])
    head = blend([
        ellipsoid(p, (0, 0.012, 1.668), (0.077, 0.096, 0.100)),
        ellipsoid(p, (0, -0.028, 1.612), (0.058, 0.064, 0.084)),
        limb(p, (0, 0.018, 1.45), (0, 0.004, 1.57), 0.055, 0.051),
    ], 0.035)
    # Only the hint of where eyes would be.
    head = -blend([-head, ellipsoid(p, (0.031, -0.100, 1.645), (0.020, 0.018, 0.014))], 0.022)
    return {"skin": blend([b.torso, b.upper_arm, b.forearm, b.hand, legs, head], 0.022)}


PAINTS.update({f.__name__: f for f in (corpse, winter_skin, corpse_light, hag_eye, mail, rusted, plaid, wicker, soaked, bloodied, webbing, leafy)})

OTHERFOLK = {
    "spirit": Look(spirit, two_eyes=False, painted=False),
    "draugr": Look(draugr, {
        "skin": (0.040, 0.058, 0.085), "hair": (0.300, 0.290, 0.250), "cloth": (0.055, 0.040, 0.030), "cloak": (0.075, 0.022, 0.018), "mail": (0.1, 0.1, 0.1), "hose": (0.050, 0.044, 0.036),
        "helm": (0.120, 0.115, 0.110), "gold": (0.300, 0.190, 0.070), "leather": (0.035, 0.024, 0.017), "nail": (0.030, 0.026, 0.022), "teeth": (0.260, 0.200, 0.110),
    }, ("cloth", "cloak", "mail"), {"cloth": (0.80, 0.50, (0.022, 0.017, 0.012)), "cloak": (0.95, 0.45, (0.024, 0.018, 0.012))}, {
        "skin": "corpse", "eye": "corpse_light", "iris": "corpse_light", "mail": "mail", "helm": "rusted", "cloak": "wool", "nail": "fang", "teeth": "fang"}, man=1.0),
    "cailleach": Look(cailleach, {
        "skin": (0.085, 0.125, 0.185), "teeth": (0.230, 0.050, 0.022), "hair": (0.460, 0.480, 0.490), "gown": (0.060, 0.066, 0.076), "plaid": (0.120, 0.125, 0.130), "apron": (0.180, 0.175, 0.160),
        "creel": (0.140, 0.095, 0.055), "stone": (0.150, 0.152, 0.158), "leather": (0.050, 0.036, 0.028), "ice": (0.420, 0.540, 0.600),
    }, ("gown", "plaid", "apron", "ice"), {"gown": (0.55, 0.06, (0.300, 0.340, 0.370))}, {
        "skin": "winter_skin", "eye": "hag_eye", "teeth": "fang", "gown": "wool", "plaid": "plaid", "apron": "linen", "creel": "wicker", "stone": "rock", "ice": "ice"},
        held={"creel": "chest", "stone": "chest"}, two_eyes=False, behind=0.16),
    "washer": Look(washer, {
        "skin": (0.235, 0.240, 0.205), "hair": (0.090, 0.092, 0.080), "gown": (0.020, 0.042, 0.026), "linen": (0.200, 0.200, 0.165), "foot": (0.260, 0.034, 0.018), "tooth": (0.360, 0.290, 0.150),
        "shirt": (0.360, 0.335, 0.285), "blood": (0.140, 0.006, 0.006), "rope": (0.120, 0.090, 0.055),
    }, ("gown", "linen"), {}, {"gown": "soaked", "linen": "soaked", "foot": "webbing", "tooth": "fang", "shirt": "bloodied", "blood": "gore", "rope": "rope", "hair": "pelt"},
        brows=(0.110, 0.105, 0.090), held={"shirt": "hand_l", "blood": "hand_l"}, woman=0.4),
    "huldra": Look(huldra, {
        "skin": (0.390, 0.270, 0.205), "hair": (0.360, 0.240, 0.100), "linen": (0.430, 0.410, 0.360), "bodice": (0.200, 0.028, 0.022), "border": (0.250, 0.165, 0.050), "panel": (0.045, 0.075, 0.045), "gold": (0.330, 0.310, 0.280),
        "cloth": (0.034, 0.044, 0.052), "leather": (0.062, 0.036, 0.022), "leaf": (0.050, 0.085, 0.024), "flower": (0.420, 0.390, 0.330), "bark": (0.085, 0.064, 0.046), "hollow": (0.006, 0.005, 0.004), "fungus": (0.260, 0.180, 0.100),
        "tail": (0.180, 0.095, 0.045), "tuft": (0.060, 0.034, 0.020),
    }, ("cloth", "border"), {}, {"bodice": "wool", "border": "wool", "panel": "wool", "leaf": "leafy", "flower": "linen", "bark": "wood", "hollow": "void", "fungus": "bone", "tail": "fur", "tuft": "pelt"},
        brows=(0.200, 0.130, 0.060), held={"tail": "hips", "tuft": "hips", "bark": "chest", "hollow": "chest", "fungus": "chest"}, woman=1.0),
}

"""The animals of the woods and hills: bears, wolves, foxes and deer.

What each is based on is in README.md. See shared.py for how one is described.
"""

from quadrupeds import DOG, DOG_BOX, FANGS, canine, canine_mouth, dog_detail, paw, stand

from shared import *  # noqa: F403
from shared import V, math, np


# --- Wolves and foxes -----------------------------------------------------------------


def watchful(t):
    """Stands with its head low, looks from side to side and tests the air."""
    a = t * math.tau
    pose = stand()
    pose["hips_at"] = Vector((0, 0, -0.008 + 0.003 * math.sin(2 * a)))
    pose["neck"] = turn(X, 14 + 4 * math.sin(a)) @ turn(Z, 14 * math.sin(a))
    pose["neck_top"] = turn(X, 4) @ turn(Z, 14 * math.sin(a + 0.3))
    pose["head"] = turn(X, -6 + 3 * math.sin(2 * a))
    pose["tail"], pose["tail_end"] = turn(X, 4 + 2 * math.sin(a)) @ turn(Y, 3 * math.sin(a)), turn(Y, 5 * math.sin(a - 0.7))
    return pose


def sniff(t):
    """Nose to the ground, following a scent."""
    a = t * math.tau
    pose = watchful(t)
    pose["neck"] = turn(X, 58 + 3 * math.sin(2 * a)) @ turn(Z, 12 * math.sin(a))
    pose["neck_top"], pose["head"] = turn(X, 22), turn(X, -22 + 5 * math.sin(3 * a))
    return pose


def slink(back=0.10):
    """Drops low, ears and tail down, and draws back from a noise."""
    ready = watchful(0)
    low = planted(hips_at=Vector((0, back, -0.09)), hips=turn(Z, 6), neck=turn(X, 22) @ turn(Z, -14), head=turn(X, -14), tail=turn(X, -14), tail_end=turn(X, -10))
    for tag, more in (("_l", 0), ("_r", 8)):
        low["thigh" + tag], low["gaskin" + tag], low["shank" + tag] = forward(24), forward(-38), forward(22)
        low["shoulder" + tag], low["forearm" + tag], low["cannon" + tag] = forward(-18 + more), forward(34), forward(-18)
    return sequence((0, ready), (0.22, low), (0.55, low), (1, ready))


def hunter(**own):
    return {"idle-loop": (5.0, watchful), "graze-loop": (4.0, sniff), "walk-loop": (1.1, prowl_walk), "run-loop": (0.54, gallop), "start": (1.2, slink()), **own}


def prowl_walk(t):
    return horse_gait(t, WALK, 19, 34, 0.006, 3.0)


def close_mouth(region, p):
    """The dogs of art/beasts bare their teeth. These have no quarrel, so their mouths are shut."""
    for part in ("mouth", "teeth", "teeth_low"):
        del region[part]
    lips_ = limb(p, (0.016, -0.790, 1.030), (0.008, -0.990, 1.012), 0.040, 0.026)
    region["coat"] = blend([region["coat"], lips_], 0.012)
    return region


def wolf(p, across):
    """A lean grey wolf, with a deep chest and a mane that darkens towards the back."""
    return close_mouth(canine(p, across, 0.024, 0.004), p)


def fox(p, across):
    """Slighter than a wolf, with large ears and a tail as thick as its body."""
    region = close_mouth(canine(p, across, 0.016, -0.016), p)
    j = DOG
    lock = tufts(with_x(p, across), 0.022, 0.034, 0.170, 171)
    brush = tube(p, [j["dock"], V(0, 0.69, 0.76), j["tail"] + (0, 0.05, -0.08), V(0, 0.88, 0.42), j["tip"] + (0, 0.03, -0.04)], [0.040, 0.085, 0.120, 0.100, 0.012], 0.03) + lock
    ears = blend([limb(p, (0.056, -0.715, 1.180), (0.094, -0.700, 1.320), 0.044, 0.006), limb(p, (0.088, -0.712, 1.170), (0.096, -0.700, 1.310), 0.034, 0.006)], 0.02)
    ears = carve(ears, limb(p, (0.080, -0.760, 1.200), (0.096, -0.728, 1.300), 0.028, 0.006), 0.008)
    region["coat"] = blend([region["coat"], brush, ears], 0.025)
    return region


def marked(p, c, *marks):
    """Lays patches of another colour over a coat: (amount from 0 to 1 at each point, colour)."""
    tone = np.broadcast_to(np.asarray(c, float), p.shape).copy()
    for amount, colour in marks:
        amount = np.clip(amount, 0, 1)[:, None]
        tone = tone * (1 - amount) + np.asarray(colour) * amount
    return tone


def wolf_coat(p, n, c, grain):
    y, z = p[:, 1], p[:, 2] + 0.03 * clouds(p, 0.06, 172)
    saddle = step(0.84, 0.97, z) * (y > -0.60) * 0.75
    pale = step(0.68, 0.52, z) * 0.7 + step(1.075, 1.045, z) * (y < -0.72)
    return pelt(p, n, marked(p, c, (saddle, (0.050, 0.045, 0.040)), (pale, (0.290, 0.250, 0.195))), grain)


def fox_coat(p, n, c, grain):
    y, z = p[:, 1], p[:, 2] + 0.02 * clouds(p, 0.05, 173)
    white = step(1.075, 1.050, z) * (y < -0.62) + step(0.94, 0.84, z) * (y < -0.46) * (z > 0.56) * (np.abs(p[:, 0]) < 0.085) + step(0.50, 0.42, z) * (y > 0.70)
    black = step(0.46, 0.36, z) * (y < 0.66) + step(1.225, 1.255, z) * (n[:, 1] > -0.1)
    return pelt(p, n, marked(p, c, (white, (0.480, 0.420, 0.340)), (black, (0.020, 0.016, 0.014))), grain)


# --- Deer ------------------------------------------------------------------------------

HIND = {
    "croup": V(0, 0.40, 0.90), "loin": V(0, 0.06, 0.89), "breast": V(0, -0.36, 0.84), "neck": V(0, -0.36, 0.90), "nape": V(0, -0.52, 1.10),
    "poll": V(0, -0.62, 1.29), "nose": V(0, -0.92, 1.12), "hinge": V(0, -0.67, 1.19), "chin": V(0, -0.88, 1.085),
    "dock": V(0, 0.57, 0.90), "tail": V(0, 0.590, 0.83), "tip": V(0, 0.595, 0.75),
    "shoulder": V(0.095, -0.35, 0.80), "elbow": V(0.110, -0.27, 0.58), "wrist": V(0.102, -0.30, 0.32), "fetlock": V(0.102, -0.305, 0.11), "toe": V(0.102, -0.345, 0.03),
    "hip": V(0.095, 0.38, 0.82), "stifle": V(0.120, 0.27, 0.58), "hock": V(0.105, 0.47, 0.37), "hind_fetlock": V(0.105, 0.425, 0.11), "hind_toe": V(0.105, 0.385, 0.03),
}
HIND_EYE = V(0.060, -0.695, 1.250)


def deer(p, across, stag=False):
    j, z = HIND, p[..., 2]
    signed = with_x(p, across)
    big = 0.014 if stag else 0.0
    trunk = blend([
        ellipsoid(p, (0, -0.24, 0.750), (0.140 + big, 0.250, 0.190 + big)), ellipsoid(p, (0, 0.08, 0.755), (0.152, 0.310, 0.165)), ellipsoid(p, (0, 0.39, 0.790), (0.132, 0.200, 0.160)),
        limb(p, (0, -0.32, 0.930), (0, 0.46, 0.920), 0.034, 0.036), ellipsoid(p, (0.070, -0.32, 0.770), (0.075, 0.120, 0.160))], 0.07)
    neck = blend([limb(p, j["neck"] + (0, 0, -0.03), j["nape"], 0.125 + big, 0.082 + big), limb(p, j["nape"], j["poll"] + (0, 0.02, -0.04), 0.080 + big, 0.060)], 0.05)
    head = blend([
        ellipsoid(p, (0, -0.670, 1.255), (0.064, 0.082, 0.064)), limb(p, (0, -0.690, 1.240), (0, -0.880, 1.135), 0.058, 0.034), limb(p, (0.022, -0.690, 1.195), (0.010, -0.850, 1.105), 0.038, 0.022),
        ellipsoid(p, HIND_EYE + (-0.012, 0.003, 0.009), (0.020, 0.028, 0.020))], 0.028)
    head = lips(head, p, mouth_line(j), -0.780)
    ear = blend([limb(p, (0.045, -0.625, 1.295), (0.115, -0.610, 1.345), 0.020, 0.034), limb(p, (0.115, -0.610, 1.345), (0.195, -0.600, 1.390), 0.034, 0.008)], 0.01)
    ear = carve(ear, limb(p, (0.090, -0.645, 1.330), (0.180, -0.632, 1.385), 0.024, 0.008), 0.008)
    coat = blend([trunk, neck], 0.08)
    if stag:
        # The mane of a stag in the rut.
        mane = blend([limb(p, (0, -0.40, 0.820), (0, -0.56, 1.040), 0.140, 0.095)], 0.02) + tufts(signed, 0.022, 0.030, 0.150, 181, (0, 0.1, -1))
        coat = blend([coat, mane], 0.05)
    coat = blend([coat, legs(p, j, 0.066, 0.023, 0.026)], 0.045)
    tail = tube(p, [j["dock"], j["tail"], j["tip"]], [0.030, 0.028, 0.012], 0.01)
    coat = np.maximum(blend([blend([coat, head], 0.04), ear, tail], 0.016), 0.055 - z)
    parts = {"coat": coat, "eye": ellipsoid(p, HIND_EYE, (0.0135, 0.0165, 0.0135)), "hoof": cloven(p, j, 0.95),
             "nose": carve(ellipsoid(p, (0, -0.908, 1.140), (0.026, 0.018, 0.021)), ellipsoid(p, (0.014, -0.928, 1.144), (0.007, 0.010, 0.008)), 0.004)}
    if stag:
        beam = [V(0.030, -0.640, 1.320), V(0.075, -0.610, 1.430), V(0.170, -0.540, 1.560), V(0.235, -0.530, 1.700), V(0.225, -0.590, 1.850)]
        tines = [(V(0.040, -0.635, 1.345), V(0.075, -0.760, 1.370), V(0.085, -0.835, 1.450)), (V(0.110, -0.585, 1.475), V(0.150, -0.680, 1.520), V(0.160, -0.735, 1.600)),
                 (V(0.215, -0.533, 1.650), V(0.250, -0.620, 1.690), V(0.262, -0.670, 1.760)), (V(0.234, -0.535, 1.710), V(0.285, -0.500, 1.800), V(0.300, -0.490, 1.880))]
        parts["antler"] = blend([tube(p, beam, [0.022, 0.019, 0.017, 0.014, 0.004], 0.006)] + [tube(p, t, [0.013, 0.010, 0.003], 0.004) for t in tines], 0.008) - 0.0015 * rough(signed, 0.010, 182)
    return parts


def deer_coat(p, n, c, grain):
    """Red-brown, darker on the back and mane, with a pale rump and belly."""
    y, z = p[:, 1], p[:, 2] + 0.02 * clouds(p, 0.06, 183)
    rump = step(0.50, 0.56, y) * step(0.70, 0.76, z)
    belly = step(-0.35, -0.75, n[:, 2]) * step(0.50, 0.56, z) * (y > -0.45) * 0.7
    mane = step(-0.40, -0.50, y) * step(1.20, 1.06, z) * 0.6
    back = step(0.86, 0.95, z) * 0.4
    return hide(p, n, marked(p, c * (1 + 0.35 * clouds(p, 0.05, 184))[:, None], (back, (0.060, 0.034, 0.020)), (rump, (0.420, 0.300, 0.170)), (belly, (0.330, 0.270, 0.200)), (mane, (0.070, 0.045, 0.028))), grain)


def leap(t):
    return gallop(t, 38, 12, 74, 0.13)


# --- Bears -----------------------------------------------------------------------------

BEAR = {
    "croup": V(0, 0.44, 0.78), "loin": V(0, 0.06, 0.80), "breast": V(0, -0.42, 0.78), "neck": V(0, -0.42, 0.80), "nape": V(0, -0.60, 0.84),
    "poll": V(0, -0.72, 0.88), "nose": V(0, -1.07, 0.72), "hinge": V(0, -0.80, 0.765), "chin": V(0, -1.00, 0.665),
    "dock": V(0, 0.66, 0.76), "tail": V(0, 0.705, 0.71), "tip": V(0, 0.715, 0.65),
    "shoulder": V(0.160, -0.40, 0.74), "elbow": V(0.190, -0.28, 0.46), "wrist": V(0.185, -0.34, 0.20), "fetlock": V(0.185, -0.350, 0.08), "toe": V(0.180, -0.430, 0.03),
    "hip": V(0.150, 0.42, 0.68), "stifle": V(0.185, 0.29, 0.42), "hock": V(0.175, 0.48, 0.17), "hind_fetlock": V(0.175, 0.440, 0.07), "hind_toe": V(0.175, 0.330, 0.03),
}
BEAR_EYE = V(0.062, -0.880, 0.880)


def bear(p, across):
    """The brown bear: a hump over the shoulders, a dished face, and paws that lie flat."""
    j, y, z = BEAR, p[..., 1], p[..., 2]
    signed = with_x(p, across)
    lock = tufts(signed, 0.028, 0.036, 0.160, 191)
    body = blend([
        ellipsoid(p, (0, -0.30, 0.680), (0.235, 0.320, 0.265)), ellipsoid(p, (0, 0.08, 0.660), (0.260, 0.380, 0.255)), ellipsoid(p, (0, 0.44, 0.665), (0.232, 0.260, 0.235)),
        ellipsoid(p, (0, -0.36, 0.930), (0.110, 0.190, 0.105)), ellipsoid(p, (0.120, -0.40, 0.700), (0.120, 0.160, 0.220)),
        limb(p, j["neck"], j["nape"] + (0, -0.02, 0), 0.195, 0.155)], 0.08)
    limbs = blend([
        limb(p, j["shoulder"], j["elbow"], 0.130, 0.105), limb(p, j["elbow"], j["wrist"], 0.098, 0.074), limb(p, j["wrist"], j["fetlock"], 0.072, 0.068),
        limb(p, j["hip"], j["stifle"], 0.170, 0.130), limb(p, j["stifle"], j["hock"], 0.115, 0.074), limb(p, j["hock"], j["hind_fetlock"], 0.072, 0.066)], 0.05)
    coat = blend([body + lock, limbs + lock * 0.7], 0.06)
    head = blend([
        ellipsoid(p, (0, -0.770, 0.860), (0.122, 0.135, 0.112)), ellipsoid(p, (0.070, -0.780, 0.805), (0.062, 0.095, 0.080)), limb(p, (0, -0.850, 0.825), (0, -1.030, 0.745), 0.074, 0.050),
        limb(p, (0.024, -0.860, 0.760), (0.012, -0.985, 0.700), 0.048, 0.032), ellipsoid(p, BEAR_EYE + (-0.014, 0.006, 0.014), (0.022, 0.030, 0.018))], 0.035)
    fine = tufts(signed, 0.010, 0.024, 0.090, 192) * np.clip((y + 1.0) * 5, 0, 1)
    head = lips(head, p, mouth_line(j), -0.880, 0.010) + fine
    ear = carve(ellipsoid(p, (0.092, -0.725, 0.975), (0.042, 0.026, 0.046)), ellipsoid(p, (0.096, -0.752, 0.978), (0.024, 0.016, 0.028)), 0.010) + fine * 0.5
    tail = limb(p, j["dock"], j["tail"], 0.050, 0.030) + lock * 0.5
    coat = np.maximum(blend([blend([coat, head], 0.06), ear, tail], 0.02), 0.014 - z)
    feet, claws = zip(paw(p, j["toe"], 1.75), paw(p, j["hind_toe"], 1.70))
    heel = within(limb(p, j["hind_toe"] + (0, 0.05, 0.020), j["hock"] + (0, 0.02, -0.120), 0.050, 0.055), 0.002 - z)
    coat = blend([coat, union(*feet), heel], 0.03)
    return {"coat": coat, "eye": ellipsoid(p, BEAR_EYE, (0.0120, 0.0145, 0.0120)), "claw": union(*claws),
            "nose": carve(ellipsoid(p, (0, -1.068, 0.760), (0.034, 0.024, 0.026)), ellipsoid(p, (0.016, -1.092, 0.760), (0.008, 0.012, 0.010)), 0.005)}


def bear_coat(p, n, c, grain):
    y, z = p[:, 1], p[:, 2] + 0.03 * clouds(p, 0.07, 193)
    return pelt(p, n, marked(p, c, (step(0.42, 0.24, z) * 0.75, (0.030, 0.020, 0.014)), (step(-0.86, -0.96, y) * 0.8, (0.190, 0.125, 0.070)), (step(0.86, 0.98, z) * 0.35, (0.230, 0.150, 0.080))), grain)


def stand_up():
    """Rises on its hind legs to see what made the noise, then drops again."""
    ready = watchful_bear(0)
    up = planted(hips_at=Vector((0, 0.10, -0.06)), hips=turn(X, -52), chest=turn(X, -14), neck=turn(X, 34), neck_top=turn(X, 12), head=turn(X, 20))
    for tag, side in (("_l", 1), ("_r", -1)):
        up["thigh" + tag], up["gaskin" + tag], up["shank" + tag] = turn(X, 46) @ turn(Y, -5 * side), forward(-14), forward(6)
        up["shoulder" + tag], up["forearm" + tag], up["cannon" + tag] = forward(-30), forward(46), forward(-44)
    look = dict(up, neck=turn(X, 30) @ turn(Z, 24), neck_top=turn(X, 12) @ turn(Z, 14))
    away = dict(up, neck=turn(X, 34) @ turn(Z, -22), neck_top=turn(X, 12) @ turn(Z, -12))
    return sequence((0, ready), (0.24, up), (0.42, look), (0.66, away), (0.76, up), (1, ready))


def watchful_bear(t):
    pose = watchful(t)
    pose["jaw"] = turn(X, 0.5)
    return pose


def lumber(t):
    return dict(horse_gait(t, WALK, 20, 26, 0.012, 2.5), jaw=turn(X, 0.5))


PAINTS.update(wolf_coat=wolf_coat, fox_coat=fox_coat, deer_coat=deer_coat, bear_coat=bear_coat)

DOG_LOOK = {part: FANGS[part] for part in ("nose", "claw", "eye")}
DOG_HIDE = {"nose": "leather", "claw": "fang", "eye": "dog_eye"}
DEER_LOOK = {"nose": (0.022, 0.018, 0.017), "hoof": (0.030, 0.024, 0.020), "eye": (0, 0, 0)}
DEER_HIDE = {"coat": "deer_coat", "nose": "leather", "hoof": "horn", "eye": "dark_eye", "antler": "horn"}


def deer_detail(p):
    return np.clip((-0.60 - p[:, 1]) * 8, 0, 1) * (p[:, 2] < 1.40)


WILD = {
    "wolf": Beast(wolf, frame(DOG), hunter(), DOG_BOX, {"coat": (0.150, 0.130, 0.105), **DOG_LOOK}, {**DOG_HIDE, "coat": "wolf_coat"},
                  triangles=8000, fix=sound(DOG, canine_mouth, 0.56), detail=dog_detail, voxel=0.008),
    "fox": Beast(fox, frame(DOG), hunter(**{"walk-loop": (0.8, prowl_walk), "run-loop": (0.42, gallop)}), ((-0.30, 0.30), (-1.10, 1.06), (-0.02, 1.38)),
                 {"coat": (0.225, 0.088, 0.030), **DOG_LOOK}, {**DOG_HIDE, "coat": "fox_coat"},
                 triangles=6000, fix=sound(DOG, canine_mouth, 0.56), detail=dog_detail, voxel=0.008),
    "hind": Beast(deer, frame(HIND, 0.9), hoofed(HIND, 19, leap), ((-0.26, 0.26), (-0.98, 0.70), (-0.02, 1.46)), {"coat": (0.122, 0.064, 0.034), **DEER_LOOK}, DEER_HIDE,
                  triangles=6000, fix=sound(HIND, mouth_line(HIND), 0.50), detail=deer_detail, voxel=0.007, loose=0.045, held={"eye": ("head",)}),
    "stag": Beast(lambda p, across: deer(p, across, True), frame(HIND, 0.9), hoofed(HIND, 19, leap), ((-0.36, 0.36), (-0.98, 0.70), (-0.02, 1.94)),
                  {"coat": (0.105, 0.053, 0.028), "antler": (0.200, 0.140, 0.085), **DEER_LOOK}, DEER_HIDE,
                  triangles=9000, fix=sound(HIND, mouth_line(HIND), 0.50), detail=deer_detail, voxel=0.007, loose=0.045, held={"eye": ("head",), "antler": ("head",)}),
    "bear": Beast(bear, frame(BEAR, 1.35), {"idle-loop": (5.5, watchful_bear), "graze-loop": (5.0, graze(BEAR, 0.06)), "walk-loop": (1.3, lumber), "run-loop": (0.60, lambda t: gallop(t, 30, 12, 40, 0.05, 4)), "start": (3.6, stand_up())},
                  ((-0.40, 0.40), (-1.14, 0.80), (-0.02, 1.12)), {"coat": (0.088, 0.043, 0.020), "nose": (0.014, 0.011, 0.010), "claw": (0.060, 0.048, 0.036), "eye": (0, 0, 0)},
                  {"coat": "bear_coat", "nose": "leather", "claw": "fang", "eye": "dark_eye"}, triangles=9000, fix=sound(BEAR, mouth_line(BEAR), 0.36),
                  detail=lambda p: np.clip((-0.68 - p[:, 1]) * 8, 0, 1), voxel=0.009, held={"eye": ("head",)}, loose=0.05),
}

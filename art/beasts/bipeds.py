"""Creatures on two legs that are not shaped like people: the troll and the redcap.

Their bones have the same names as a person's, and their arms rest at the same
angle, so they borrow a person's movements (see art/human/build_human.py).
The folklore each one follows is in README.md.
"""

import math

import numpy as np
from mathutils import Matrix, Vector

from kit import PAINTS, Beast, beast_eye, blend, carve, ellipsoid, limb, rough, tube, tufts, union, within
from body import skirt
from build_human import X, Y, Z, animations, elbow, forward, sequence, sided, stance, turn
from squad import with_x

V = lambda *a: np.array(a, float)  # noqa: E731
OUT = V(0.707, 0, -0.707)
PALM = V(-0.707, 0, -0.707)


# --- Skeleton and movement -----------------------------------------------------

def frame(j, flesh):
    """A person's bones, from a table of joints. flesh is how thick the body is beside a person's."""
    table = {
        "hips": (None, j["hips"], j["waist"], 0.12 * flesh), "spine": ("hips", j["waist"], j["ribs"], 0.11 * flesh),
        "chest": ("spine", j["ribs"], j["neck"], 0.13 * flesh), "neck": ("chest", j["neck"], j["skull"], 0.05 * flesh),
        "head": ("neck", j["skull"], j["crown"], 0.09 * flesh),
    }
    for side, tag in ((1, "_l"), (-1, "_r")):
        for name, parent, a, b, thick in (
                ("clavicle", "chest", "collar", "shoulder", 0.05), ("upper_arm", "clavicle" + tag, "shoulder", "elbow", 0.05),
                ("forearm", "upper_arm" + tag, "elbow", "wrist", 0.035), ("hand", "forearm" + tag, "wrist", "knuckles", 0.03),
                ("fingers", "hand" + tag, "knuckles", "tips", 0.012), ("thigh", "hips", "hip", "knee", 0.075),
                ("shin", "thigh" + tag, "knee", "ankle", 0.05), ("foot", "shin" + tag, "ankle", "ball", 0.04), ("toe", "foot" + tag, "ball", "toe", 0.035)):
            table[name + tag] = (parent, sided(j[a], side), sided(j[b], side), thick * flesh)
    return table


def swap(pose):
    """The same pose in a mirror."""
    flip = Matrix.Diagonal((-1, 1, 1))
    out = {"hips_at": Vector((-pose["hips_at"].x, *pose["hips_at"].yz))}
    for name, rotation in pose.items():
        if name != "hips_at":
            other = name[:-2] + {"_l": "_r", "_r": "_l"}[name[-2:]] if name.endswith(("_l", "_r")) else name
            out[other] = flip @ rotation @ flip
    return out


def borrowed(leg, left_handed=False, pace=1.0, bearing=None, call=None):
    """A person's movements for legs of another length. bearing turns bones a little more, all the time."""
    def adapt(pose_at):
        def at(t):
            pose = dict(pose_at(t))
            pose["hips_at"] = pose["hips_at"] * (leg / 0.93)
            for bone, rotation in (bearing or {}).items():
                pose[bone] = rotation @ pose.get(bone, Matrix.Identity(3))
            return swap(pose) if left_handed else pose
        return at
    moves = {**animations(), **({"call": call} if call else {})}
    return {name: (seconds * pace, adapt(pose_at)) for name, (seconds, pose_at) in moves.items() if name not in ("cast", "shoot", "fire")}


def facing(moves, side, wanted):
    """The way a tool in the hand must point at rest, to point the wanted way when standing idle."""
    pose, whole = moves["idle-loop"][1](0), Matrix.Identity(3)
    for bone in ("hips", "spine", "chest", "clavicle" + side, "upper_arm" + side, "forearm" + side, "hand" + side):
        whole = whole @ pose.get(bone, Matrix.Identity(3))
    return np.array(whole.inverted() @ Vector(wanted).normalized())


def big_hand(p, wrist, s, nails):
    """A hand with thick fingers and claws. s is its size beside a person's."""
    fingers, claws = [], []
    for i, length in enumerate((0.080, 0.090, 0.084, 0.066)):
        a = wrist + (OUT * 0.080 + V(0, -0.034 + i * 0.023, 0)) * s
        b = a + (OUT * length * 0.55 + PALM * 0.010) * s
        c = b + (OUT * length * 0.45 + PALM * 0.026) * s
        fingers += [limb(p, a, b, 0.0145 * s, 0.0130 * s), limb(p, b, c, 0.0130 * s, 0.0105 * s)]
        claws.append(limb(p, c, c + (OUT * nails + PALM * nails * 0.7) * s, 0.0085 * s, 0.002 * s))
    base = wrist + (OUT * 0.030 + V(0, -0.028, 0)) * s
    mid, end = base + (OUT * 0.045 + V(0, -0.034, 0)) * s, base + (OUT * 0.085 + V(0, -0.042, 0) + PALM * 0.014) * s
    fingers += [limb(p, base, mid, 0.019 * s, 0.0155 * s), limb(p, mid, end, 0.0155 * s, 0.012 * s)]
    claws.append(limb(p, end, end + (OUT * nails + PALM * nails * 0.5) * s, 0.0095 * s, 0.002 * s))
    palm = blend([limb(p, wrist - OUT * 0.02 * s, wrist + OUT * 0.02 * s, 0.032 * s, 0.032 * s), ellipsoid(p, wrist + OUT * 0.052 * s, V(0.042, 0.046, 0.042) * s)], 0.012 * s)
    return blend([palm, union(*fingers)], 0.010 * s), union(*claws)


# --- The troll -------------------------------------------------------------------

TROLL = {
    "hips": V(0, 0.06, 0.70), "waist": V(0, 0.07, 0.88), "ribs": V(0, 0.05, 1.08), "neck": V(0, -0.10, 1.40), "skull": V(0, -0.24, 1.45), "crown": V(0, -0.34, 1.76),
    "collar": V(0.06, 0.0, 1.40), "shoulder": V(0.340, 0.0, 1.370), "elbow": V(0.590, 0.01, 1.120), "wrist": V(0.850, -0.02, 0.860), "knuckles": V(0.965, -0.02, 0.745), "tips": V(1.070, -0.02, 0.640),
    "hip": V(0.165, 0.05, 0.68), "knee": V(0.200, -0.05, 0.385), "ankle": V(0.200, 0.05, 0.10), "ball": V(0.215, -0.12, 0.045), "toe": V(0.225, -0.235, 0.04),
}
TROLL_EYE = V(0.072, -0.492, 1.640)


def roar():
    """Leans back, then bellows with both arms spread."""
    ready = stance()
    fill = stance(chest=turn(X, -14), head=turn(X, -12), upper_arm_l=forward(20) @ turn(Y, 10), forearm_l=elbow(1, 70), upper_arm_r=forward(16) @ turn(Y, -14))
    cry = stance(hips_at=Vector((0, -0.05, -0.07)), chest=turn(X, 16), head=turn(X, -26), upper_arm_l=forward(-14) @ turn(Y, -12), forearm_l=elbow(1, 34),
                 upper_arm_r=forward(-6) @ turn(Y, 10), thigh_l=forward(22), shin_l=forward(-30), thigh_r=forward(8), shin_r=forward(-22))
    shake = dict(cry, head=turn(X, -28) @ turn(Z, 14))
    return sequence((0, ready), (0.26, fill), (0.40, cry), (0.52, shake), (0.64, dict(cry, head=turn(X, -28) @ turn(Z, -12))), (0.78, cry), (1, ready))


TROLL_MOVES = borrowed(0.68, pace=1.35, bearing={"chest": turn(X, 6), "head": turn(X, -4)}, call=(2.4, roar()))
TRUNK = facing(TROLL_MOVES, "_r", (0.10, -0.30, 1.0))


def fir(p, foot, height, lean=(0, 0, 0)):
    """A young spruce: tiers of drooping branches round a stem. Returns its needles and its stem."""
    axis = (V(*lean) + V(0, 0, 1)) / np.linalg.norm(V(*lean) + V(0, 0, 1))
    q = p - np.asarray(foot, np.float32)
    up = q @ axis.astype(np.float32)
    out = np.sqrt(np.maximum((q * q).sum(-1) - up * up, 0))
    turn_ = np.arctan2(q[..., 1], q[..., 0])
    share = np.clip(up / height, 0, 1)
    tier = (share * 5.0) % 1.0
    reach = height * (0.30 * (1 - share) + 0.012) * (1.12 - 0.62 * tier) * (1 + 0.16 * np.sin(turn_ * 7 + np.floor(share * 5.0) * 2.2))
    needles = within((out - reach) * 0.55, 0.14 * height - up, up - height)
    return needles, limb(p, foot - axis * 0.05, foot + axis * height * 0.6, height * 0.030, height * 0.015)


def troll(p, across):
    """A mountain troll: so old and so still that a wood has started on its back."""
    j = TROLL
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed = with_x(p, across)
    lumps = 0.014 * rough(signed, 0.095, 201) + 0.004 * rough(signed, 0.045, 202)
    trunk = blend([
        ellipsoid(p, (0, -0.02, 0.86), (0.275, 0.265, 0.245)), ellipsoid(p, (0, 0.04, 1.16), (0.290, 0.235, 0.260)), ellipsoid(p, (0, 0.13, 1.40), (0.275, 0.185, 0.190)),
        ellipsoid(p, (0.13, -0.110, 1.215), (0.150, 0.110, 0.120)), limb(p, (0, 0.04, 1.40), j["shoulder"], 0.150, 0.125), ellipsoid(p, j["shoulder"] + (0.02, 0, -0.02), (0.135, 0.135, 0.150)),
        ellipsoid(p, (0.12, 0.13, 0.70), (0.150, 0.150, 0.150)), limb(p, (0, 0.0, 1.38), j["skull"] + (0, -0.02, 0.03), 0.150, 0.135)], 0.07)
    arm = blend([limb(p, j["shoulder"], j["elbow"], 0.108, 0.080), ellipsoid(p, j["shoulder"] * 0.45 + j["elbow"] * 0.55 + (0, -0.03, 0), (0.095, 0.085, 0.095)),
                 limb(p, j["elbow"], j["wrist"], 0.088, 0.062), ellipsoid(p, j["elbow"] * 0.7 + j["wrist"] * 0.3, (0.100, 0.092, 0.100)), ellipsoid(p, j["elbow"] + (0.01, 0.07, 0.01), (0.045, 0.040, 0.045))], 0.05)
    leg = blend([limb(p, j["hip"], j["knee"], 0.150, 0.098), limb(p, j["knee"], j["ankle"], 0.096, 0.070), ellipsoid(p, (0.200, 0.055, 0.28), (0.085, 0.085, 0.110)), ellipsoid(p, j["knee"] + (0, -0.04, 0), (0.072, 0.056, 0.072))], 0.05)
    foot = blend([limb(p, j["ankle"], j["ankle"] - (0, 0, 0.05), 0.072, 0.074), limb(p, (0.200, 0.10, 0.050), j["ball"], 0.066, 0.078), ellipsoid(p, j["ball"] + (0, -0.02, 0.01), (0.105, 0.095, 0.052))], 0.04)
    toes, nails = [], []
    for dx, dy, r in ((-0.066, -0.012, 0.043), (0.004, 0.0, 0.034), (0.068, 0.030, 0.030)):
        tip = j["toe"] + (dx, dy, -0.006)
        toes.append(ellipsoid(p, tip, (r, r * 1.35, r)))
        nails.append(limb(p, tip + (0, -r * 0.9, 0.012), tip + (0, -r * 1.75, -0.010), r * 0.55, r * 0.22))
    foot = blend([foot, union(*toes)], 0.022)
    hand, claws = big_hand(p, j["wrist"], 1.62, 0.022)
    # The head juts forward from between the shoulders, and the nose goes ahead of it.
    skull = blend([
        ellipsoid(p, (0, -0.335, 1.640), (0.150, 0.170, 0.135)), ellipsoid(p, (0.055, -0.420, 1.545), (0.110, 0.105, 0.085)), limb(p, (0, -0.505, 1.700), (0.105, -0.455, 1.680), 0.042, 0.036),
        ellipsoid(p, (0.100, -0.435, 1.590), (0.052, 0.052, 0.045)), limb(p, (0.090, -0.34, 1.500), (0.030, -0.505, 1.440), 0.070, 0.062), ellipsoid(p, (0, -0.530, 1.430), (0.062, 0.045, 0.040))], 0.045)
    skull = carve(skull, ellipsoid(p, TROLL_EYE + (0.006, -0.030, 0), (0.034, 0.040, 0.026)), 0.016)
    nose = blend([limb(p, (0, -0.500, 1.665), (0, -0.640, 1.560), 0.036, 0.056), ellipsoid(p, (0, -0.665, 1.520), (0.062, 0.058, 0.062)), ellipsoid(p, (0.052, -0.610, 1.530), (0.036, 0.042, 0.034))], 0.035)
    nose = carve(nose, ellipsoid(p, (0.036, -0.640, 1.472), (0.018, 0.024, 0.026)), 0.010)
    wart = union(*[ellipsoid(p, c, (r, r, r)) for c, r in (((0.052, -0.690, 1.555), 0.016), ((0.118, -0.468, 1.565), 0.014), ((0.030, -0.520, 1.730), 0.013))])
    mouth = ellipsoid(p, (0, -0.520, 1.476), (0.118, 0.110, 0.0155 + 0.0))
    mouth = np.maximum(np.abs(z - 1.480 + 0.9 * x * x) - 0.011, ellipsoid(p, (0, -0.500, 1.480), (0.125, 0.110, 0.080)))
    skull = carve(blend([skull, nose, wart], 0.014), mouth, 0.010)
    ear = blend([limb(p, (0.135, -0.320, 1.625), (0.300, -0.245, 1.600), 0.052, 0.040), limb(p, (0.300, -0.245, 1.600), (0.385, -0.215, 1.535), 0.038, 0.008)], 0.03)
    ear = carve(ear, limb(p, (0.165, -0.368, 1.615), (0.350, -0.275, 1.560), 0.034, 0.012), 0.012)
    flesh = blend([blend([trunk, leg], 0.07), arm], 0.06)
    # Heavy folds round the belly and neck.
    folds = 0.010 * np.sin((z + 0.22 * x * x * 4) * 46) * np.exp(-((z - 0.93) / 0.13) ** 2) * (y < 0.05)
    flesh = blend([flesh + lumps + folds, hand + lumps * 0.4, foot + lumps * 0.4], 0.03)
    flesh = blend([flesh, blend([skull + lumps * 0.4, ear], 0.03)], 0.05)
    # Tusks and pegs, no two alike.
    pegs = [limb(p, V(0.074, -0.560, 1.462), V(0.084, -0.592, 1.530), 0.0150, 0.004)]
    pegs += [limb(signed, V(tx, -0.605 + abs(tx) * 0.5, 1.470), V(tx * 1.05, -0.610 + abs(tx) * 0.5, 1.470 + h), 0.0125, 0.007) for tx, h in ((-0.036, 0.030), (0.002, 0.018), (0.034, 0.026))]
    maw = ellipsoid(p, (0, -0.480, 1.480), (0.110, 0.100, 0.030))
    # Hair like roots and old-man's-beard lichen, from the crown, the ears and the chin.
    strand = tufts(signed, 0.034, 0.036, 0.260, 203, (0, 0.35, -1))
    mane = blend([ellipsoid(p, (0, -0.285, 1.730), (0.145, 0.165, 0.085)), limb(p, (0.110, -0.235, 1.720), (0.185, -0.150, 1.480), 0.060, 0.034), limb(p, (0.0, -0.140, 1.720), (0.0, 0.110, 1.570), 0.095, 0.095),
                  limb(p, (0.095, -0.330, 1.745), (0.150, -0.345, 1.560), 0.034, 0.012)], 0.04) + strand
    beard = blend([limb(p, (0.020, -0.530, 1.405), (0.024, -0.500, 1.180), 0.048, 0.010), limb(p, (0.085, -0.430, 1.440), (0.085, -0.400, 1.250), 0.040, 0.008)], 0.03) + strand * 0.8
    tail = tube(p, [V(0, 0.24, 0.74), V(0, 0.40, 0.62), V(0, 0.46, 0.40), V(0, 0.42, 0.22)], [0.046, 0.032, 0.024, 0.020], 0.02)
    tuft = tube(p, [V(0, 0.42, 0.24), V(0, 0.40, 0.14), V(0, 0.44, 0.04)], [0.030, 0.056, 0.012], 0.01) + strand * 0.9
    flesh = np.maximum(blend([flesh, tail], 0.03), 0.004 - z)
    # A cushion of moss over the hump and shoulders, with seedling firs and shelves of fungus.
    cushion = blend([ellipsoid(p, (0, 0.165, 1.470), (0.270, 0.170, 0.150)), ellipsoid(p, (0.27, 0.05, 1.445), (0.130, 0.120, 0.085)), limb(p, (0, 0.20, 1.44), (0, 0.27, 1.08), 0.150, 0.050)], 0.06)
    cushion = cushion + 0.022 * rough(signed, 0.060, 204) + 0.008 * rough(signed, 0.022, 205)
    trees, stems = zip(*[fir(signed, V(*foot), h, lean) for foot, h, lean in (((0.115, 0.20, 1.565), 0.42, (0.10, 0.12, 0)), ((-0.150, 0.17, 1.550), 0.30, (-0.16, 0.10, 0)), ((0.310, 0.07, 1.490), 0.21, (0.25, 0.05, 0)), ((-0.02, 0.27, 1.500), 0.24, (0, 0.30, 0)))])
    shelves = union(*[within(ellipsoid(signed, c, (r, r, r * 0.30)), c[2] - z - r * 0.10) for c, r in (((0.250, 0.205, 1.220), 0.060), ((0.235, 0.225, 1.150), 0.046), ((-0.265, 0.180, 1.120), 0.055))])
    # A kilt of whole hides, stitched with gut.
    ragged = 0.40 + 0.045 * rough(np.stack([np.arctan2(y, across) * 0.3, z * 0, z * 0], -1), 0.055, 206)
    kilt = within(blend([skirt(p, 0.80, 0.36, 0.232, 0.270, 0.05), leg - 0.022], 0.05) + tufts(signed, 0.012, 0.020, 0.090, 207), z - 0.780, ragged - z)
    belt = within(trunk - 0.020, np.abs(z - 0.775 - 0.05 * y) - 0.020 + 0.006 * np.sin(np.arctan2(y, across) * 30))
    # A pine, torn up by the roots, for a stick.
    grip = V(-j["knuckles"][0], j["knuckles"][1], j["knuckles"][2]) + V(0.707, 0, -0.707) * 0.045
    side = np.cross(TRUNK, (0, 1, 0)) / np.linalg.norm(np.cross(TRUNK, (0, 1, 0)))
    ahead = np.cross(side, TRUNK)
    pole = tube(signed, [grip - TRUNK * 0.78, grip - TRUNK * 0.05, grip + TRUNK * 0.42 + side * 0.02, grip + TRUNK * 0.86], [0.030, 0.040, 0.050, 0.075], 0.02)
    roots = []
    for i in range(7):
        a = i * math.tau / 7 + 0.4 * math.sin(i * 3.1)
        out = side * math.cos(a) + ahead * math.sin(a)
        b = grip + TRUNK * (0.95 + 0.04 * math.sin(i * 2.0)) + out * 0.13
        roots += [limb(signed, grip + TRUNK * 0.84, b, 0.045, 0.024), limb(signed, b, b + out * 0.10 + TRUNK * (0.08 * math.sin(i * 1.7)) + side * 0.03, 0.024, 0.008)]
    stubs = [limb(signed, grip + TRUNK * h, grip + TRUNK * (h - 0.05) + (side * math.cos(a) + ahead * math.sin(a)) * 0.11, 0.015, 0.008) for h, a in ((0.24, 0.4), (0.36, 2.6), (0.50, 4.4), (0.62, 1.3), (-0.34, 3.6), (-0.52, 0.9))]
    club = blend([pole, union(*roots), union(*stubs)], 0.020) + 0.006 * rough(signed, 0.030, 208)
    clod = ellipsoid(signed, grip + TRUNK * 0.93, (0.088, 0.088, 0.088)) + 0.022 * rough(signed, 0.045, 209)
    return {"hide": flesh, "eye": ellipsoid(p, TROLL_EYE, (0.0240, 0.0250, 0.0230)), "teeth": union(*pegs), "maw": maw, "hair": union(mane, beard, tuft), "moss": cushion, "fir": union(*trees),
            "bark": union(*stems), "shelf": shelves, "pelt": kilt, "gut": belt, "claw": union(claws, *nails), "club": club, "clod": clod}


def troll_skin(p, regions, names, distance):
    head = (p[:, 1] < -0.20) & (p[:, 2] > 1.36) & (np.abs(p[:, 0]) < 0.42) & np.isin(regions, ("hide", "hair", "claw"))
    skull = head & ((p[:, 1] < -0.33) | (p[:, 2] > 1.55))
    beard = (regions == "hair") & (p[:, 1] < -0.33)
    tail = (p[:, 1] > 0.33) & (p[:, 2] < 0.75)
    arm = np.abs(p[:, 0]) > 0.48
    for i, name in enumerate(names):
        if name != "head":
            distance[skull | beard, i] = 9.0
        if name != "hips":
            distance[tail, i] = 9.0
        if name.startswith(("hand", "fingers", "forearm")):
            distance[~arm, i] = 9.0
        if name.startswith(("foot", "toe")):
            distance[regions == "pelt", i] = 9.0


# --- The redcap --------------------------------------------------------------------

REDCAP = {
    "hips": V(0, 0.02, 0.50), "waist": V(0, 0.02, 0.60), "ribs": V(0, 0.02, 0.70), "neck": V(0, 0.0, 0.865), "skull": V(0, -0.03, 0.915), "crown": V(0, -0.03, 1.18),
    "collar": V(0.02, 0.01, 0.85), "shoulder": V(0.150, 0.015, 0.835), "elbow": V(0.295, 0.020, 0.690), "wrist": V(0.440, 0.0, 0.545), "knuckles": V(0.512, 0.0, 0.473), "tips": V(0.580, 0.0, 0.405),
    "hip": V(0.080, 0.02, 0.48), "knee": V(0.098, -0.02, 0.270), "ankle": V(0.100, 0.025, 0.080), "ball": V(0.110, -0.090, 0.038), "toe": V(0.114, -0.165, 0.034),
}
REDCAP_EYE = V(0.042, -0.132, 1.036)


def cackle():
    """Bangs its boots and shakes its pike at the walls."""
    ready = stance()
    up = stance(hips_at=Vector((0, 0, 0.02)), chest=turn(X, -10), head=turn(X, -20), upper_arm_r=forward(130) @ turn(Y, -10), forearm_r=elbow(-1, 40), upper_arm_l=forward(30) @ turn(Y, -10), forearm_l=elbow(1, 80),
                thigh_l=forward(48), shin_l=forward(-60))
    down = dict(up, hips_at=Vector((0, 0, -0.05)), head=turn(X, -14) @ turn(Z, 14), thigh_l=forward(12), shin_l=forward(-20), upper_arm_r=forward(105) @ turn(Y, -14))
    return sequence((0, ready), (0.20, up), (0.34, down), (0.50, up), (0.64, down), (0.80, down), (1, ready))


REDCAP_MOVES = borrowed(0.48, left_handed=True, pace=0.82, bearing={"chest": turn(X, 17), "head": turn(X, -13)}, call=(1.7, cackle()))
PIKE = facing(REDCAP_MOVES, "_l", (-0.04, -0.10, 1.0))


def redcap(p, across):
    """The murderer in the ruined tower: an old man the size of a child, with iron boots and a cap he keeps wet."""
    j = REDCAP
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed, angle = with_x(p, across), np.arctan2(y, across)
    trunk = blend([
        ellipsoid(p, (0, 0.0, 0.565), (0.145, 0.130, 0.120)), ellipsoid(p, (0, 0.020, 0.715), (0.150, 0.118, 0.140)), limb(p, (0, 0.03, 0.835), j["shoulder"], 0.070, 0.060),
        ellipsoid(p, (0, 0.070, 0.800), (0.120, 0.075, 0.090)), limb(p, (0, 0.0, 0.850), j["skull"], 0.058, 0.056)], 0.04)
    arm = blend([limb(p, j["shoulder"], j["elbow"], 0.050, 0.036), limb(p, j["elbow"], j["wrist"], 0.040, 0.027)], 0.02)
    hand, talons = big_hand(p, j["wrist"], 1.12, 0.055)
    leg = blend([limb(p, j["hip"], j["knee"], 0.080, 0.050), limb(p, j["knee"], j["ankle"], 0.050, 0.040)], 0.03)
    # The face: all nose, chin and grin, sunk in under the cap.
    skull = blend([
        ellipsoid(p, (0, -0.030, 1.070), (0.106, 0.122, 0.108)), ellipsoid(p, (0, -0.075, 1.000), (0.088, 0.080, 0.085)), limb(p, (0.012, -0.146, 1.054), (0.074, -0.112, 1.070), 0.0150, 0.0120),
        ellipsoid(p, (0.060, -0.112, 1.000), (0.030, 0.030, 0.026)), limb(p, (0.060, -0.060, 0.960), (0.012, -0.135, 0.918), 0.034, 0.024), limb(p, (0, -0.140, 0.918), (0, -0.178, 0.905), 0.024, 0.017)], 0.022)
    skull = carve(skull, ellipsoid(p, REDCAP_EYE + (0.002, -0.026, -0.001), (0.026, 0.032, 0.0125)), 0.012)
    skull = carve(skull, ellipsoid(p, (0.078, -0.100, 0.968), (0.018, 0.036, 0.020)), 0.016)
    nose = blend([limb(p, (0, -0.145, 1.050), (0, -0.188, 1.026), 0.0120, 0.0145), limb(p, (0, -0.188, 1.026), (0, -0.200, 0.984), 0.0140, 0.0080), ellipsoid(p, (0.013, -0.166, 0.998), (0.012, 0.018, 0.010))], 0.012)
    curve = 0.957 + 4.2 * x * x
    mouth = np.maximum(np.abs(z - curve) - 0.0100, ellipsoid(p, (0, -0.110, 0.965), (0.066, 0.080, 0.050)))
    skull = carve(blend([skull, nose], 0.010), mouth, 0.006)
    ear = blend([limb(p, (0.098, -0.020, 1.040), (0.190, 0.030, 1.095), 0.028, 0.017), limb(p, (0.190, 0.030, 1.095), (0.240, 0.056, 1.140), 0.016, 0.004)], 0.012)
    ear = carve(ear, limb(p, (0.108, -0.046, 1.042), (0.205, 0.018, 1.102), 0.017, 0.007), 0.007)
    wrinkle = 0.0022 * rough(signed * np.array([1, 1, 2.2], np.float32), 0.020, 220)
    skin = blend([blend([skull, ear], 0.012), arm, hand], 0.012) + wrinkle
    teeth = [limb(p, V(tx, -0.176 + 9 * tx * tx, 0.968 + 4.2 * tx * tx), V(tx + 0.001, -0.182 + 9 * tx * tx, 0.968 + 4.2 * tx * tx - h), 0.0070, 0.0022) for tx, h in ((0.007, 0.024), (0.021, 0.036), (0.034, 0.022), (0.046, 0.028))]
    teeth += [limb(p, V(tx, -0.172 + 9 * tx * tx, 0.946 + 4.2 * tx * tx), V(tx, -0.180 + 9 * tx * tx, 0.946 + 4.2 * tx * tx + h), 0.0065, 0.0020) for tx, h in ((0.014, 0.022), (0.028, 0.030), (0.041, 0.018))]
    # Grizzled hair hangs out from under the cap.
    strand = tufts(signed, 0.014, 0.016, 0.130, 221, (0, 0.25, -1))
    hair = blend([limb(p, (0.085, 0.020, 1.110), (0.125, 0.050, 0.860), 0.040, 0.018), limb(p, (0.0, 0.080, 1.090), (0.0, 0.130, 0.800), 0.070, 0.040), limb(p, (0.090, -0.055, 1.105), (0.108, -0.070, 0.985), 0.016, 0.006)], 0.03) + strand
    beard = blend([limb(p, (0.0, -0.150, 0.895), (0.006, -0.160, 0.770), 0.026, 0.006), limb(p, (0.045, -0.100, 0.915), (0.030, -0.130, 0.810), 0.022, 0.005)], 0.025) + strand * 0.6
    # The cap: tall, slouched, soaked and dripping.
    cap = blend([ellipsoid(signed, (0, -0.012, 1.110), (0.120, 0.137, 0.080)), limb(signed, (0.004, 0.010, 1.140), (0.030, 0.085, 1.195), 0.094, 0.066), limb(signed, (0.030, 0.085, 1.195), (0.085, 0.165, 1.140), 0.058, 0.040),
                  limb(signed, (0.085, 0.165, 1.140), (0.112, 0.195, 1.010), 0.038, 0.018)], 0.04)
    cap = within(cap + 0.0055 * np.sin(across * 40 + z * 70) * np.clip((z - 1.13) * 8, 0, 1) + 0.006 * rough(signed, 0.036, 222), np.where(y < 0.09, 1.082 + 0.10 * np.clip(y + 0.02, -1, 0.05) - z, -1.0))
    band = within(ellipsoid(signed, (0, -0.012, 1.098), (0.129, 0.146, 0.080)), np.abs(z - 1.096 - 0.05 * y) - 0.014) + 0.003 * rough(signed, 0.018, 223)
    runs = union(*[limb(signed, V(a, b + 0.006, 1.085), V(a * 1.02, b + 0.004, 1.085 - h), 0.0034, 0.0046) for a, b, h in ((0.052, -0.146, 0.030), (-0.022, -0.156, 0.024), (-0.080, -0.128, 0.052), (0.098, -0.096, 0.046))])
    # A coat cut down from a dead soldier's, a belt, and the boots.
    hem = 0.360 + 0.018 * np.sin(angle * 9) + 0.010 * np.sin(angle * 23)
    coat = blend([trunk - 0.012, skirt(p, 0.60, 0.34, 0.120, 0.185, 0.07)], 0.03)
    parting = np.where(y < 0, 0.012 + 0.10 * np.clip((0.52 - z) * 2, 0, 1) - x, -1.0)
    coat = within(coat, z - 0.862, hem - z, parting)
    sleeve = within(blend([limb(p, j["shoulder"], j["elbow"], 0.064, 0.052), limb(p, j["elbow"], j["elbow"] * 0.45 + j["wrist"] * 0.55, 0.052, 0.050)], 0.02) + 0.004 * rough(signed, 0.024, 224), z - 0.880)
    coat = blend([coat, sleeve], 0.02)
    shirt = within(trunk - 0.004, z - 0.870)
    belt = within(trunk - 0.022, np.abs(z - 0.585) - 0.019)
    buckle = within(np.abs(np.maximum(np.abs(across - 0.004) - 0.026, np.abs(z - 0.585) - 0.024)) - 0.005, trunk - 0.030, -trunk + 0.012, y)
    # What he takes from travellers: teeth, on a string.
    trophies = union(*[limb(p, V(0.090 * t, -0.128 + 0.030 * t * t, 0.775 + 0.055 * t * t), V(0.092 * t, -0.134 + 0.030 * t * t, 0.750 + 0.055 * t * t), 0.0070, 0.0030) for t in (0.10, 0.32, 0.54, 0.76, 0.98)])
    boot = blend([limb(p, (0.100, 0.015, 0.235), j["ankle"], 0.070, 0.056), limb(p, (0.100, 0.055, 0.045), j["ball"], 0.052, 0.054), limb(p, j["ball"], j["toe"], 0.054, 0.044)], 0.018)
    boot = within(boot, 0.0 - z, z - 0.240)
    seams = union(np.abs(z - 0.225) - 0.012, np.abs(z - 0.120) - 0.008, within(np.abs(y + 0.095) - 0.009, z - 0.11))
    boot = union(boot, within(boot - 0.006, seams, -z), *[ellipsoid(p, V(0.100 + 0.066 * math.cos(a), 0.015 + 0.066 * math.sin(a), 0.180), (0.008, 0.008, 0.008)) for a in np.arange(0, math.tau, 0.7)])
    hose = within(leg, z - 0.55)
    # The pike, in his left hand as the stories say.
    grip = j["knuckles"] + PALM * 0.030
    side = np.cross(PIKE, (0, 1, 0)) / np.linalg.norm(np.cross(PIKE, (0, 1, 0)))
    shaft = limb(signed, grip - PIKE * 0.62, grip + PIKE * 0.98, 0.0135, 0.0125)
    q = signed - (grip + PIKE * 1.10).astype(np.float32)
    up, wide, deep = q @ PIKE.astype(np.float32), q @ side.astype(np.float32), q @ np.cross(side, PIKE).astype(np.float32)
    width = 0.036 * np.clip((0.145 - up) / 0.200, 0, 1) * np.clip((up + 0.115) / 0.060, 0, 1)
    head = within(np.abs(wide) * 0.9 + np.abs(deep) * 2.2 - width - 0.001, np.abs(up - 0.015) - 0.135) * 0.7
    socket = union(limb(signed, grip + PIKE * 0.92, grip + PIKE * 1.02, 0.019, 0.015), limb(signed, grip + PIKE * 0.995 - side * 0.050, grip + PIKE * 0.995 + side * 0.050, 0.0075, 0.0075))
    return {"skin": skin, "eye": ellipsoid(p, REDCAP_EYE, (0.0150, 0.0145, 0.0120)), "teeth": union(*teeth), "maw": ellipsoid(p, (0, -0.095, 0.965), (0.058, 0.070, 0.030)), "hair": union(hair, beard), "cap": union(cap, band, runs),
            "coat": coat, "shirt": shirt, "leather": belt, "talon": talons, "trophy": trophies, "iron": union(boot, buckle), "hose": hose, "shaft": shaft, "blade": union(head, socket)}


def redcap_skin(p, regions, names, distance):
    skull = (p[:, 2] > 0.930) & (np.abs(p[:, 0]) < 0.28) | (regions == "hair") & (p[:, 2] > 0.86) | (regions == "hair") & (p[:, 1] < -0.09)
    arm = np.abs(p[:, 0]) > 0.215
    for i, name in enumerate(names):
        if name != "head":
            distance[skull, i] = 9.0
        if name.startswith(("hand", "fingers", "forearm")):
            distance[~arm, i] = 9.0
        if name.startswith(("foot", "toe")):
            distance[np.isin(regions, ("coat", "hose")), i] = 9.0
        if name.startswith(("upper", "clav")):
            distance[(p[:, 2] < 0.62) & ~arm, i] = 9.0


def bruised(p, n, c, grain):
    """An old man's skin that has not seen daylight: sallow, veined and liver-spotted."""
    from paint import clouds, noise, step
    spots, blush = step(0.42, 0.52, clouds(p, 0.013, 225)), clouds(p, 0.050, 226)
    crease = 1 - np.abs(noise(p * (1, 1, 2.0), 0.012, 227)) * 2
    tone = c * (1 + 0.22 * blush - 0.26 * step(0.6, 1.0, crease))[:, None]
    tone = tone * (1 - 0.45 * spots)[:, None] + np.array([0.045, 0.004, 0.006]) * np.clip(blush, 0, 1)[:, None]
    return tone, -0.0008 * step(0.6, 1.0, crease), 0.55, 0.0, 1.0


PAINTS.update(bruised=bruised, troll_eye=beast_eye(TROLL_EYE, 0.023, (0.42, 0.26, 0.05), 1.1), redcap_eye=beast_eye(REDCAP_EYE, 0.018, (0.30, 0.014, 0.008), 1.2))

BIPEDS = {
    "troll": Beast(troll, frame(TROLL, 1.75), TROLL_MOVES, ((-1.30, 1.20), (-1.32, 0.80), (-0.02, 2.06)),
                   {"hide": (0.115, 0.105, 0.088), "eye": (0, 0, 0), "teeth": (0.34, 0.26, 0.13), "maw": (0.050, 0.014, 0.012), "hair": (0.070, 0.066, 0.042), "moss": (0.034, 0.046, 0.014), "fir": (0.018, 0.038, 0.018),
                    "bark": (0.060, 0.042, 0.030), "shelf": (0.240, 0.150, 0.070), "pelt": (0.080, 0.052, 0.034), "gut": (0.110, 0.075, 0.045), "claw": (0.060, 0.050, 0.038), "club": (0.062, 0.047, 0.034), "clod": (0.040, 0.027, 0.018)},
                   {"hide": "wattled", "eye": "troll_eye", "teeth": "fang", "maw": "wet_mouth", "hair": "pelt", "moss": "moss", "fir": "moss", "bark": "wood", "shelf": "bone", "pelt": "pelt", "gut": "leather", "claw": "fang", "club": "wood", "clod": "moss"},
                   voxel=0.0125, triangles=30000, held={"club": ("hand_r",), "clod": ("hand_r",), "eye": ("head",), "teeth": ("head",), "maw": ("head",), "moss": ("chest", "spine", "clavicle_l", "clavicle_r"), "fir": ("chest",), "bark": ("chest",)},
                   fix=troll_skin, soft=("club", "moss", "hair", "pelt"), loose=0.045, detail=lambda p: np.clip((-p[:, 1] - 0.40) * 8, 0, 1) * (p[:, 2] > 1.38) * (np.abs(p[:, 0]) < 0.4)),
    "redcap": Beast(redcap, frame(REDCAP, 0.90), REDCAP_MOVES, ((-0.70, 0.80), (-1.16, 0.62), (-0.02, 1.36)),
                    {"skin": (0.185, 0.135, 0.088), "eye": (0, 0, 0), "teeth": (0.30, 0.22, 0.10), "maw": (0.040, 0.006, 0.006), "hair": (0.170, 0.160, 0.145), "cap": (0.062, 0.005, 0.005), "coat": (0.055, 0.044, 0.032),
                     "shirt": (0.200, 0.170, 0.120), "leather": (0.045, 0.028, 0.018), "talon": (0.055, 0.042, 0.028), "trophy": (0.42, 0.36, 0.24), "iron": (0.090, 0.080, 0.075), "hose": (0.050, 0.046, 0.042), "shaft": (0.100, 0.066, 0.040), "blade": (0.200, 0.200, 0.205)},
                    {"skin": "bruised", "eye": "redcap_eye", "teeth": "fang", "maw": "wet_mouth", "hair": "pelt", "cap": "gore", "coat": "wool", "shirt": "linen", "talon": "fang", "trophy": "fang", "iron": "iron", "hose": "wool", "shaft": "wood", "blade": "iron"},
                    smoked={"coat": (0.60, 0.34, (0.020, 0.014, 0.010))}, voxel=0.0068, triangles=24000,
                    held={"shaft": ("hand_l",), "blade": ("hand_l",), "cap": ("head",), "eye": ("head",), "teeth": ("head",), "maw": ("head",)}, fix=redcap_skin, loose=0.022,
                    detail=lambda p: np.clip((p[:, 2] - 0.86) * 12, 0, 1) * (p[:, 1] < -0.04) * (np.abs(p[:, 0]) < 0.12)),
}

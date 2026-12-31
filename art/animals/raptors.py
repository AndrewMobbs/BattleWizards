"""The eagle, on the wing. It has no other pose, since it only ever hangs in the air.

It is modelled at its true size, with its wings spread, at the height it hovers.
See shared.py for how an animal is described.
"""

from shared import *  # noqa: F403
from shared import V, math, np

from fowls import scallop

HOVER = 1.35
EAGLE = {
    "rump": V(0, 0.16, 1.345), "breast": V(0, -0.14, 1.355), "neck": V(0, -0.17, 1.375), "poll": V(0, -0.30, 1.420), "beak": V(0, -0.42, 1.405),
    "dock": V(0, 0.18, 1.350), "tail": V(0, 0.54, 1.345), "hip": V(0.062, 0.06, 1.290), "heel": V(0.072, 0.12, 1.170), "foot": V(0.072, 0.06, 1.065), "toes": V(0.072, -0.02, 1.045),
    "shoulder": V(0.075, -0.090, 1.400), "elbow": V(0.270, -0.030, 1.405), "wrist": V(0.500, -0.120, 1.405), "knuckle": V(0.660, -0.070, 1.405), "wing_tip": V(0.980, 0.060, 1.405),
}


def eagle_bones():
    j = EAGLE
    table = {"hips": (None, j["rump"], j["breast"], 0.10), "neck": ("hips", j["neck"], j["poll"], 0.06), "head": ("neck", j["poll"], j["beak"], 0.04), "tail": ("hips", j["dock"], j["tail"], 0.05)}
    for side, tag in ((1, "_l"), (-1, "_r")):
        for name, parent, a, b, thick in (("wing", "hips", "shoulder", "elbow", 0.03), ("fore", "wing" + tag, "elbow", "wrist", 0.03), ("hand", "fore" + tag, "wrist", "knuckle", 0.02), ("tip", "hand" + tag, "knuckle", "wing_tip", 0.02),
                                          ("thigh", "hips", "hip", "heel", 0.04), ("shank", "thigh" + tag, "heel", "foot", 0.02), ("foot", "shank" + tag, "foot", "toes", 0.02)):
            table[name + tag] = (parent, j[a] * (side, 1, 1), j[b] * (side, 1, 1), thick)
    return table


def feather(p, root, along, length, half, roll=0.10, droop=0.0, thick=0.0055):
    """A flat feather with a round tip. `roll` tips one edge over the next feather, as slates lie on a roof."""
    along = np.asarray(along, float) / np.linalg.norm(along)
    across = np.cross((0, 0, 1), along)
    q = p - np.asarray(root, np.float32)
    u, w = q @ along.astype(np.float32), q @ across.astype(np.float32)
    share = np.clip(u / length, 0, 1)
    wide = half * (0.55 + 0.45 * np.sin(np.clip(share * 1.9, 0, math.pi / 2)))
    flat = np.hypot(w, u - np.clip(u, 0, length - half)) - wide
    height = np.abs(q[..., 2] - w * roll + droop * share * share) - thick * (1.25 - 0.45 * share)
    # A quill down the middle, which catches the light.
    height = height - 0.0025 * np.exp(-(w / 0.005) ** 2)
    return np.maximum(flat, height)


def wing(p):
    j, feathers = EAGLE, []
    # The flight feathers of the arm trail behind it, and those of the hand spread like fingers.
    for i in range(11):
        s = i / 10
        root = V(0.085 + 0.415 * s, 0.0 - 0.085 * max(0.0, s - 0.45) / 0.55, 1.400)
        lean = 0.02 + 0.26 * s
        feathers.append(feather(p, root, (math.sin(lean), math.cos(lean), 0), 0.275 + 0.045 * math.sin(s * math.pi) + 0.03 * s, 0.031))
    for i in range(9):
        s = i / 8
        root = j["wrist"] + (0.165 * s, 0.050 * s, -0.003)
        lean = 0.34 + 1.12 * s ** 0.9
        feathers.append(feather(p, root, (math.sin(lean), math.cos(lean), 0), 0.35 + 0.13 * math.sin(0.4 + s * 2.1), 0.027 - 0.006 * s, 0.12, -0.030 * s))
    # Two rows of shorter ones lie over them.
    for row, (length, half, up, count) in enumerate(((0.185, 0.030, 0.0085, 12), (0.105, 0.025, 0.0165, 14))):
        for i in range(count):
            s = i / (count - 1)
            root = V(0.090 + 0.52 * s, -0.030 - 0.060 * max(0.0, s - 0.4) / 0.6, 1.400 + up)
            lean = 0.04 + 0.75 * s ** 1.8
            feathers.append(feather(p, root, (math.sin(lean), math.cos(lean), 0), length * (1 - 0.25 * s), half, 0.12))
    # The thumb stands a little apart at the bend.
    feathers.append(feather(p, j["wrist"] + (0.0, -0.012, 0.012), (0.90, 0.10, 0), 0.13, 0.016, 0.0))
    arm = blend([limb(p, j["shoulder"], j["elbow"], 0.046, 0.032), limb(p, j["elbow"], j["wrist"], 0.032, 0.024), limb(p, j["wrist"], j["knuckle"], 0.022, 0.010)], 0.03)
    return blend([union(*feathers), arm], 0.012)


def eagle(p, across):
    j, x, y, z = EAGLE, p[..., 0], p[..., 1], p[..., 2]
    signed = with_x(p, across)
    down = tufts(signed, 0.0045, 0.020, 0.060, 301, (0, 0.95, -0.2))
    body = blend([ellipsoid(p, (0, -0.065, 1.350), (0.105, 0.165, 0.100)), ellipsoid(p, (0, 0.08, 1.345), (0.080, 0.170, 0.075)), limb(p, j["neck"], j["poll"] + (0, 0.01, 0), 0.076, 0.046)], 0.05)
    # The long feathers of the nape stand out in points.
    body = body + down + 0.003 * np.sin(across * 260) * np.exp(-((y + 0.22) / 0.06) ** 2)
    head = blend([ellipsoid(p, (0, -0.325, 1.428), (0.040, 0.058, 0.037)), limb(p, (0, -0.35, 1.424), (0, -0.378, 1.418), 0.027, 0.019)], 0.015)
    # A heavy brow over the eye gives an eagle its frown.
    head = blend([head, limb(p, (0.021, -0.374, 1.440), (0.034, -0.322, 1.448), 0.007, 0.009)], 0.006)
    breeches = blend([limb(p, j["hip"], j["heel"], 0.054, 0.024), limb(p, j["heel"], j["foot"] + (0, 0.004, 0.018), 0.020, 0.014)], 0.02) + down
    plumage = blend([body, head, breeches], 0.014)
    fan = []
    for i in range(7):
        s = i / 6
        fan.append(feather(p, (0.028 * s, 0.17, 1.352 - 0.004 * s), (math.sin(0.44 * s), math.cos(0.44 * s), 0), 0.375 - 0.020 * s, 0.028, 0.12))
    fan.append(feather(p, (0, 0.13, 1.362), (0, 1, 0), 0.20, 0.045, 0.0))
    flight = union(wing(p), *fan)
    bill = tube(p * np.array([1.35, 1, 1], np.float32), [V(0, -0.375, 1.420), V(0, -0.405, 1.421), V(0, -0.428, 1.408), V(0, -0.433, 1.384)], [0.021, 0.0175, 0.011, 0.003], 0.006)
    bill = blend([bill, limb(p, (0, -0.375, 1.406), (0, -0.414, 1.401), 0.013, 0.006)], 0.004)
    toes, claws = [], []
    for tx, ty in ((0.004, -0.075), (0.050, -0.052), (-0.044, -0.056), (0.0, 0.052)):
        knuckle, end = j["foot"] + (tx * 0.6, ty * 0.6, 0.008), j["foot"] + (tx, ty, -0.012)
        toes += [limb(p, j["foot"] + (0, 0, 0.004), knuckle, 0.0135, 0.0125), limb(p, knuckle, end, 0.0125, 0.0100)]
        claws.append(tube(p, [end, end + (tx * 0.28, ty * 0.28, -0.012), end + (tx * 0.34, ty * 0.34, -0.038)], [0.0085, 0.0070, 0.0025], 0.004))
    return {"plumage": plumage, "flight": flight, "beak": bill, "toe": blend(toes, 0.008), "claw": union(*claws), "eye": ellipsoid(p, (0.0325, -0.352, 1.431), (0.008, 0.010, 0.009))}


# Where along the wing each bone takes over from the one before it, as metres from the middle.
HANDOVER = ((None, 0.075, 0.125), ("wing", 0.225, 0.315), ("fore", 0.455, 0.555), ("hand", 0.640, 0.760))


def split(p, regions, names, distance):
    """The wings bend by how far out a point is, so that the feathers move with the arm above them."""
    far, side = np.abs(p[:, 0]), np.where(p[:, 0] > 0, "_l", "_r")
    winged = (regions == "flight") & (p[:, 2] > 1.25) & ((far > 0.075) & (p[:, 1] < 0.0) | (far > 0.085) & (p[:, 1] < 0.17) | (far > 0.14) & (p[:, 1] < 0.345) | (far > 0.25))
    begun = [np.ones(len(p))] + [step(low, high, far) for _, low, high in HANDOVER] + [np.zeros(len(p))]
    share = {bone: begun[i] - begun[i + 1] for i, bone in enumerate(("hips", "wing", "fore", "hand", "tip"))}
    # The loose value of this beast turns these back into the same shares.
    for i, name in enumerate(names):
        bone, tag = (name[:-2], name[-2:]) if name.endswith(("_l", "_r")) else (name, "")
        mine = share.get(bone, np.zeros(len(p))) * ((side == tag) if tag else 1.0)
        distance[winged, i] = -LOOSE * np.log(np.clip(mine[winged], 1e-9, 1))
        if bone in ("wing", "fore", "hand", "tip"):
            distance[~winged, i] = 9.0
        elif bone in ("thigh", "shank", "foot"):
            distance[~winged & ((p[:, 2] > 1.29) | (regions == "flight")), i] = 9.0
        elif bone == "tail":
            distance[~winged & ((p[:, 1] < 0.17) | (regions != "flight")), i] = 9.0
        elif bone in ("neck", "head"):
            distance[~winged & (p[:, 1] > -0.12), i] = 9.0
        if bone in ("hips", "tail", "neck", "head"):
            distance[~winged & (p[:, 2] < 1.21), i] = 9.0


# --- Movement ---------------------------------------------------------------------------

def aloft(rears, wings, legs=30.0, claws=0.0, rise=0.0, look=0.0, fan=0.0):
    """A pose in the air. `rears` lifts its breast, and it keeps its head level. `wings` holds
    how far up the arm, the forearm, the hand and the tip bend, how far it is folded from 0
    to 1, and how far its front edge dips."""
    arm, fore, hand, tip, fold, dip = wings
    pose = {"hips_at": Vector((0, 0, rise)), "hips": turn(X, -rears), "neck": turn(X, rears * 0.35), "head": turn(X, rears * 0.55) @ turn(Z, look), "tail": turn(X, rears * 0.45 + fan)}
    for side, tag in ((1, "_l"), (-1, "_r")):
        pose["wing" + tag] = turn(Z, 20 * fold * side) @ turn(Y, -arm * side) @ turn(X, dip)
        pose["fore" + tag] = turn(Z, -30 * fold * side) @ turn(Y, -fore * side)
        pose["hand" + tag] = turn(Z, 42 * fold * side) @ turn(Y, -hand * side)
        pose["tip" + tag] = turn(Z, 10 * fold * side) @ turn(Y, -tip * side)
        pose["thigh" + tag], pose["shank" + tag], pose["foot" + tag] = forward(legs), forward(legs * 0.4), forward(claws)
    return pose


def beat(rears, reach, bob, legs, looks=0.0):
    """Each stroke starts at the shoulder and runs out to the tips. The wing is spread on the way down and half folded on the way up."""
    def at(t):
        a = t * math.tau
        fold = max(0.0, -math.sin(a - 0.25)) ** 1.5
        wings = (12 + reach * math.cos(a), -6 + reach * 0.42 * math.sin(a), -2 + reach * 0.60 * math.sin(a - 0.35), 4 + reach * 0.45 * math.sin(a - 0.6), 0.75 * fold, 10 * math.sin(a))
        return aloft(rears + 3 * math.sin(a - 0.6), wings, legs + 4 * math.sin(a - 1.0), -8, -bob * math.cos(a - 0.5), looks * math.sin(a * 0.5) ** 2, 5 * math.sin(a - 0.8))
    return at


def stoop():
    """Rears back with its wings high, drives its talons in, and beats its way back up."""
    ready = beat(30, 34, 0.045, -18)(0)
    return sequence((0, ready), (0.20, aloft(46, (62, 10, 14, 10, 0.15, -6), 24, -20, 0.18)), (0.40, aloft(56, (38, 26, 24, 16, 0.0, 14), 38, 22, 0.0, fan=-14)),
                    (0.52, aloft(54, (4, 8, 20, 16, 0.0, 10), 34, -34, 0.0, fan=-10)), (0.66, aloft(46, (-26, -16, -14, -6, 0.2, 0), 16, -24, 0.04)), (0.82, aloft(36, (6, -22, -30, -18, 0.75, -8), 0, -8, 0.0)), (1, ready))


CRUISE = beat(6, 32, 0.030, -62)
EAGLE_MOVES = {"idle-loop": (1.5, beat(30, 34, 0.045, -18)), "walk-loop": (1.0, CRUISE), "run-loop": (0.8, CRUISE), "strike": (1.0, stoop())}


# --- Hides -------------------------------------------------------------------------------

def golden(p, n, c, grain):
    """Dark brown, with a pale edge to each feather, and the gold on the nape that it is named for."""
    edge, mottle = scallop(p), noise(p, 0.006, 302)
    nape = (step(-0.16, -0.24, p[:, 1]) * step(1.36, 1.42, p[:, 2]))[:, None] * 0.8
    tone = c * (1 - nape) + np.array([0.290, 0.150, 0.045]) * nape
    return tone * (1 + 0.35 * step(0.7, 1.0, edge) + 0.25 * mottle)[:, None], 0.0010 * (1 - edge), 0.74, -0.15, 1.0


def quills(p, n, c, grain):
    """Flight feathers: darker towards the ends, and faintly barred."""
    out = np.maximum(step(0.62, 0.90, np.abs(p[:, 0])), step(0.40, 0.54, p[:, 1]))[:, None]
    bars = 0.16 * np.sin(p[:, 1] * 120 + 2 * noise(p, 0.03, 303))
    return c * (1 - 0.6 * out) * (1 + bars + 0.2 * noise(p * (1, 0.3, 1), 0.006, 304))[:, None], 0.0003 * noise(p, 0.004, 305), 0.66, -0.10, 1.0


PAINTS.update(golden=golden, quills=quills)

LOOSE = 0.02
RAPTORS = {
    "eagle": Beast(eagle, eagle_bones(), EAGLE_MOVES, ((-1.12, 1.12), (-0.47, 0.60), (0.98, 1.50)),
                   {"plumage": (0.085, 0.045, 0.020), "flight": (0.070, 0.038, 0.018), "beak": (0.060, 0.058, 0.060), "toe": (0.420, 0.270, 0.040), "claw": (0.012, 0.011, 0.011), "eye": (0, 0, 0)},
                   {"plumage": "golden", "flight": "quills", "beak": "horn", "toe": "horn", "claw": "horn", "eye": "dark_eye"}, triangles=9000, voxel=0.005,
                   held={"beak": ("head",), "eye": ("head",), "toe": ("foot_l", "foot_r"), "claw": ("foot_l", "foot_r")}, joined=("plumage", "flight"), fix=split, loose=LOOSE),
}

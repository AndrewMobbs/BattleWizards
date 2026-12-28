"""Beasts on four legs: the black dog of the moor, the giant wolf, the great boar, the kelpie and the nuckelavee.

The folklore each one follows is in README.md. See kit.py for how a beast is described.
"""

import math

import numpy as np
from mathutils import Vector

from kit import (PAINTS, Beast, beast_eye, blend, carve, ellipsoid, limb, rough, tube, tufts, union, within)
import horse
from build_horse import gait as horse_gait, idle as horse_idle, rear as horse_rear, stand
from build_horse import bones as horse_bones
from build_human import X, Y, Z, forward, mix, sequence, sided, turn
from squad import box, with_x

V = lambda *a: np.array(a, float)  # noqa: E731


# --- Skeleton and movement -----------------------------------------------------

def frame(j, flesh=1.0):
    """The bones of a four-legged beast, named like a horse's, from a table of joints."""
    table = {
        "hips": (None, j["croup"], j["loin"], 0.17 * flesh), "chest": ("hips", j["loin"], j["breast"], 0.19 * flesh),
        "neck": ("chest", j["neck"], j["nape"], 0.12 * flesh), "neck_top": ("neck", j["nape"], j["poll"], 0.10 * flesh),
        "head": ("neck_top", j["poll"], j["nose"], 0.08 * flesh), "jaw": ("head", j["hinge"], j["chin"], 0.02),
        "tail": ("hips", j["dock"], j["tail"], 0.05), "tail_end": ("tail", j["tail"], j["tip"], 0.05),
    }
    for side, tag in ((1, "_l"), (-1, "_r")):
        for name, parent, a, b, thick in (
                ("shoulder", "chest", "shoulder", "elbow", 0.09), ("forearm", "shoulder" + tag, "elbow", "wrist", 0.055),
                ("cannon", "forearm" + tag, "wrist", "fetlock", 0.035), ("hoof", "cannon" + tag, "fetlock", "toe", 0.04),
                ("thigh", "hips", "hip", "stifle", 0.11), ("gaskin", "thigh" + tag, "stifle", "hock", 0.06),
                ("shank", "gaskin" + tag, "hock", "hind_fetlock", 0.035), ("hind_hoof", "shank" + tag, "hind_fetlock", "hind_toe", 0.04)):
            table[name + tag] = (parent, sided(j[a], side), sided(j[b], side), thick * flesh)
    return table


def keep_apart(j, jaw_line, belly):
    """Stops legs pulling on the belly, the trunk on the legs, and the skull on the jaw."""
    def fix(p, regions, names, distance):
        # The jaw takes everything below the line of the mouth, in front of the hinge.
        gape = np.clip((j["hinge"][1] - p[:, 1]) / 0.05, 0, 1) * (jaw_line(p) < 0) * (p[:, 1] < j["hinge"][1])
        gape = np.where(np.isin(regions, ("teeth_low", "mouth")), 1.0, np.where(regions == "teeth", 0.0, gape))
        for i, name in enumerate(names):
            if name == "jaw":
                distance[gape < 0.5, i] = 9.0
            elif name in ("hips", "chest"):
                distance[p[:, 2] < belly, i] = 9.0
            if name != "jaw":
                distance[gape >= 0.5, i] += 0.3
            if name.startswith("tail"):
                distance[p[:, 1] < j["dock"][1] - 0.03, i] = 9.0
            elif not name.startswith(("hips", "thigh", "gaskin", "shank", "hind")):
                distance[p[:, 1] > j["dock"][1] + 0.05, i] = 9.0
            if name.startswith(("head", "neck_top", "jaw")):
                distance[p[:, 1] > j["neck"][1] + 0.05, i] = 9.0
            if name.startswith(("shoulder", "forearm")):
                distance[p[:, 1] < j["nape"][1], i] = 9.0
            if name.endswith(("_l", "_r")):
                distance[np.abs(p[:, 0]) < 0.055, i] = 9.0
    return fix


def prowl(t):
    a = t * math.tau
    pose = stand()
    pose["hips_at"] = Vector((0.006 * math.sin(a), 0, -0.010 + 0.004 * math.sin(2 * a)))
    pose["chest"] = turn(X, 1.2 * math.sin(2 * a))
    pose["neck"] = turn(X, 10 + 3 * math.sin(a)) @ turn(Z, 6 * math.sin(a + 0.6))
    pose["neck_top"] = turn(Z, 8 * math.sin(a + 0.3))
    pose["head"] = turn(X, -8 + 3 * math.sin(a + 1.2)) @ turn(Y, 3 * math.sin(a))
    pose["jaw"] = turn(X, 6 + 3 * math.sin(2 * a))
    pose["tail"] = turn(Y, 5 * math.sin(a))
    pose["tail_end"] = turn(Y, 9 * math.sin(a - 0.7))
    pose["thigh_l"], pose["gaskin_l"], pose["shank_l"] = forward(-9), forward(4), forward(5)
    pose["shoulder_r"], pose["forearm_r"] = forward(6), forward(-6)
    return pose


def stalk(t, reach=22, lift=48):
    pose = horse_gait(t, {"hl": 0.0, "fl": 0.25, "hr": 0.5, "fr": 0.75}, reach, lift, 0.008, 2.5)
    pose["neck"] = turn(X, 20 + 2 * math.sin(2 * t * math.tau))
    pose["head"] = turn(X, -18)
    return pose


def bound(t, reach=36, arch=13, lift=62, height=0.06):
    """A gallop: the hind legs drive together, the back arches, and the forelegs catch."""
    a = t * math.tau
    pose = stand()
    pose["hips_at"] = Vector((0, 0, -0.03 + height * math.sin(a + 0.6)))
    pose["hips"] = turn(X, 7 * math.sin(a))
    pose["chest"] = turn(X, arch * math.cos(a) - 5)
    pose["neck"] = turn(X, 12 - arch * 0.8 * math.cos(a))
    pose["head"] = turn(X, -10 + 4 * math.sin(a))
    pose["jaw"] = turn(X, 14)
    pose["tail"] = turn(X, 34 + 8 * math.sin(a))
    pose["tail_end"] = turn(X, 10 + 12 * math.sin(a - 0.8))
    for tag, late in (("_l", 0.0), ("_r", 0.45)):
        b, f = a - late, a + math.pi * 0.85 - late
        fold, fold_front = max(0.0, math.cos(b)) ** 1.3, max(0.0, math.cos(f)) ** 1.3
        pose["thigh" + tag] = forward(reach * math.sin(b) + 6)
        pose["gaskin" + tag] = forward(-lift * 0.65 * fold)
        pose["shank" + tag] = forward(lift * 0.55 * fold)
        pose["hind_hoof" + tag] = forward(-lift * 0.8 * fold)
        pose["shoulder" + tag] = forward(reach * 0.55 * math.sin(f))
        pose["forearm" + tag] = forward(reach * 0.70 * math.sin(f) + lift * 0.40 * fold_front)
        pose["cannon" + tag] = forward(-lift * 1.05 * fold_front)
        pose["hoof" + tag] = forward(-lift * 0.7 * fold_front)
    return pose


def planted(**more):
    return dict(stand(), **more)


def lunge(gape=34):
    """A crouch, then a snapping leap at the throat."""
    ready = prowl(0)
    crouch = planted(hips_at=Vector((0, 0.08, -0.10)), hips=turn(X, -3), neck=turn(X, 4), head=turn(X, -4), jaw=turn(X, 12), tail=turn(X, 20))
    leap = planted(hips_at=Vector((0, -0.30, 0.02)), hips=turn(X, -17), chest=turn(X, -5), neck=turn(X, 4), head=turn(X, 16), jaw=turn(X, gape), tail=turn(X, 40))
    snap = dict(leap, hips_at=Vector((0, -0.38, -0.02)), hips=turn(X, -9), head=turn(X, 22) @ turn(Y, 14), jaw=turn(X, 2))
    for tag, more in (("_l", 0), ("_r", 9)):
        crouch["thigh" + tag], crouch["gaskin" + tag], crouch["shank" + tag] = forward(22), forward(-34), forward(20)
        crouch["shoulder" + tag], crouch["forearm" + tag], crouch["cannon" + tag] = forward(-20), forward(34), forward(-18)
        for pose in (leap, snap):
            pose["thigh" + tag], pose["gaskin" + tag], pose["shank" + tag] = forward(-26 - more), forward(8), forward(-4)
            pose["shoulder" + tag], pose["forearm" + tag] = forward(24 + more), forward(26 - more)
            pose["cannon" + tag], pose["hoof" + tag] = forward(-26), forward(-16)
    return sequence((0, ready), (0.30, crouch), (0.48, leap), (0.60, snap), (0.72, snap), (1, ready))


def howl():
    ready = prowl(0)
    up = planted(hips_at=Vector((0, 0.03, -0.03)), hips=turn(X, -5), chest=turn(X, -6), neck=turn(X, -20), neck_top=turn(X, -20),
                 head=turn(X, -26), jaw=turn(X, 24), tail=turn(X, -6))
    shake = dict(up, neck_top=turn(X, -22) @ turn(Z, 5), jaw=turn(X, 30))
    return sequence((0, ready), (0.22, up), (0.42, shake), (0.62, up), (0.78, shake), (1, ready))


def flinch():
    ready = prowl(0)
    back = planted(hips_at=Vector((0.02, 0.10, -0.05)), hips=turn(Z, 6), chest=turn(Z, 10), neck=turn(Z, 18) @ turn(X, 18), head=turn(X, 12), jaw=turn(X, 22), tail=turn(X, -24))
    return sequence((0, ready), (0.28, back), (1, ready))


def topple(hip_height, half_width):
    """Falls on to its side."""
    ready = prowl(0)
    buckle = planted(hips_at=Vector((0.03, 0.02, -hip_height * 0.28)), hips=turn(Y, 16) @ turn(X, 7), neck=turn(X, 22), head=turn(X, 14), jaw=turn(X, 12))
    down = planted(hips_at=Vector((0.10, 0, -(hip_height - half_width))), hips=turn(Y, 86), chest=turn(Y, 2), neck=turn(X, 10) @ turn(Z, 4),
                   neck_top=turn(X, 6), head=turn(X, 8), jaw=turn(X, 16), tail=turn(Y, 6))
    for tag, k in (("_l", 1.0), ("_r", 0.55)):
        buckle["shoulder" + tag], buckle["forearm" + tag], buckle["cannon" + tag] = forward(-26 * k), forward(58 * k), forward(-70 * k)
        buckle["thigh" + tag], buckle["gaskin" + tag], buckle["shank" + tag] = forward(30 * k), forward(-52 * k), forward(36 * k)
        down["shoulder" + tag], down["forearm" + tag], down["cannon" + tag] = forward(16 * k), forward(8), forward(-34 * k)
        down["thigh" + tag], down["gaskin" + tag], down["shank" + tag] = forward(-18 * k), forward(-10), forward(8)
    return sequence((0, ready), (0.38, buckle), (0.80, down), (1, down))


def movements(hip_height, half_width, **own):
    return {"idle-loop": (3.6, prowl), "walk-loop": (1.1, stalk), "run-loop": (0.56, bound), "strike": (0.9, lunge()),
            "call": (2.4, howl()), "hit": (0.5, flinch()), "fall": (1.0, topple(hip_height, half_width)), **own}


# --- Dogs and wolves -----------------------------------------------------------

DOG = {
    "croup": V(0, 0.42, 0.86), "loin": V(0, 0.06, 0.86), "breast": V(0, -0.40, 0.80), "neck": V(0, -0.38, 0.88), "nape": V(0, -0.56, 1.02),
    "poll": V(0, -0.68, 1.12), "nose": V(0, -1.05, 1.02), "hinge": V(0, -0.77, 1.045), "chin": V(0, -0.99, 0.955),
    "dock": V(0, 0.56, 0.88), "tail": V(0, 0.76, 0.68), "tip": V(0, 0.86, 0.36),
    "shoulder": V(0.105, -0.40, 0.84), "elbow": V(0.135, -0.27, 0.57), "wrist": V(0.130, -0.32, 0.27), "fetlock": V(0.130, -0.335, 0.10), "toe": V(0.130, -0.385, 0.03),
    "hip": V(0.100, 0.36, 0.84), "stifle": V(0.135, 0.24, 0.55), "hock": V(0.125, 0.53, 0.29), "hind_fetlock": V(0.125, 0.485, 0.10), "hind_toe": V(0.125, 0.43, 0.03),
}
DOG_EYE = V(0.050, -0.808, 1.142)


def canine_mouth(p):
    """Above 0 over the line of the mouth, below 0 under it."""
    return p[..., 2] - (1.030 + 0.09 * (p[..., 1] + 0.77))


def paw(p, toe, size=1.0):
    foot = blend([ellipsoid(p, toe + (0, 0.034, 0.020), V(0.044, 0.046, 0.036) * size)]
                 + [ellipsoid(p, toe + (dx * size, dy * size - 0.004, 0.006), V(0.0170, 0.028, 0.025) * size) for dx, dy in ((-0.034, 0.014), (-0.012, 0), (0.012, 0), (0.034, 0.014))], 0.010)
    claws = union(*[limb(p, toe + (dx * size, dy * size - 0.030, 0.012), toe + (dx * size, dy * size - 0.064 * size, -0.010), 0.0080 * size, 0.0030)
                    for dx, dy in ((-0.034, 0.014), (-0.012, 0), (0.012, 0), (0.034, 0.014))])
    return within(foot, -p[..., 2]), within(claws, -p[..., 2])


def canine(p, across, shag, heavy=0.0, ears="pricked", tail="brush"):
    """A long-legged hunting beast. shag is how far its coat stands off, in metres."""
    j, h = DOG, heavy
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed = with_x(p, across)
    lock = tufts(signed, shag, 0.034, 0.170, 3)
    fine = tufts(signed, shag * 0.25, 0.024, 0.110, 9)
    trunk = blend([
        ellipsoid(p, (0, -0.30, 0.76), (0.150 + h, 0.265, 0.235 + h * 0.6)), ellipsoid(p, (0, 0.02, 0.80), (0.130 + h * 0.7, 0.32, 0.160 + h * 0.4)),
        ellipsoid(p, (0, 0.37, 0.82), (0.128 + h * 0.4, 0.205, 0.160)), limb(p, (0, -0.34, 0.985), (0, 0.10, 0.930), 0.050 + h * 0.4, 0.045),
        limb(p, (0, 0.10, 0.930), j["dock"] - (0, 0.04, 0.02), 0.045, 0.050), ellipsoid(p, (0.080, -0.38, 0.80), (0.080 + h * 0.5, 0.130, 0.170)),
    ], 0.07)
    neck = blend([limb(p, j["neck"], j["nape"], 0.140 + h, 0.112 + h * 0.6), limb(p, j["nape"], j["poll"] + (0, 0.03, -0.02), 0.112 + h * 0.6, 0.090)], 0.05)
    ruff = blend([ellipsoid(p, (0, -0.50, 0.88), (0.175 + h, 0.150, 0.235)), ellipsoid(p, (0, -0.60, 1.03), (0.146 + h * 0.6, 0.115, 0.150))], 0.06)
    legs = blend([
        limb(p, j["shoulder"], j["elbow"], 0.090, 0.064), limb(p, j["elbow"], j["wrist"], 0.058, 0.036), ellipsoid(p, j["wrist"], (0.038, 0.040, 0.050)),
        limb(p, j["wrist"], j["fetlock"], 0.034, 0.032), limb(p, j["fetlock"], j["toe"] + (0, 0.055, 0.02), 0.032, 0.034),
        ellipsoid(p, (0.112, 0.34, 0.70), (0.078, 0.150, 0.190)), limb(p, j["stifle"] + (0, 0.02, 0.05), j["hock"] + (0, -0.03, 0.05), 0.078, 0.034),
        limb(p, j["hock"] + (0, 0.018, 0.02), j["stifle"] + (0, 0.13, 0.06), 0.018, 0.045),
        limb(p, j["hock"], j["hind_fetlock"], 0.033, 0.030), limb(p, j["hind_fetlock"], j["hind_toe"] + (0, 0.055, 0.02), 0.030, 0.034),
    ], 0.035)
    # Feathering: longer hair behind the forelegs, on the breeches and under the chest.
    feather = blend([limb(p, j["elbow"] + (0, 0.060, 0.02), j["wrist"] + (0, 0.050, 0.02), 0.040, 0.018),
                     limb(p, (0.110, 0.47, 0.76), (0.125, 0.47, 0.47), 0.070, 0.028),
                     limb(p, (0, -0.42, 0.60), (0, 0.10, 0.665), 0.070, 0.035)], 0.03)
    body = blend([trunk, neck, ruff], 0.06) + lock
    body = blend([body, feather + lock * 1.3], 0.04)
    body = blend([body, legs + fine], 0.05)

    # The head: broad skull, long muzzle, jaws just parted.
    head = blend([
        ellipsoid(p, (0, -0.745, 1.128), (0.088, 0.108, 0.080)), ellipsoid(p, (0.052, -0.765, 1.085), (0.050, 0.075, 0.060)),
        limb(p, (0, -0.80, 1.110), (0, -1.005, 1.055), 0.062, 0.040), limb(p, (0.020, -0.82, 1.070), (0.014, -0.990, 1.035), 0.040, 0.028),
        limb(p, (0.028, -0.800, 1.163), (0.056, -0.770, 1.158), 0.018, 0.016)], 0.028)
    lower = blend([limb(p, (0.036, -0.77, 1.030), (0.014, -0.955, 0.972), 0.032, 0.020), limb(p, (0, -0.80, 1.005), (0, -0.970, 0.968), 0.030, 0.021)], 0.02)
    # An open wedge between the jaws.
    line = canine_mouth(p)
    gape = within(np.abs(line + 0.014) - np.clip(0.008 + 0.11 * (-0.800 - y), 0, 0.020), y + 0.800)
    upper = carve(head, np.maximum(gape, line - 0.012), 0.008)
    lower = carve(lower, gape, 0.006)
    socket = ellipsoid(p, DOG_EYE + (0.014, -0.010, 0), (0.017, 0.021, 0.013))
    upper = carve(upper, socket, 0.010)
    muzzle = np.clip((-0.80 - y) * 5, 0, 1)
    head = blend([upper + fine * (1 - 0.75 * muzzle), lower + fine * 0.5], 0.004)
    if ears == "pricked":
        ear = blend([limb(p, (0.052, -0.715, 1.180), (0.080, -0.700, 1.270), 0.038, 0.007), limb(p, (0.080, -0.712, 1.170), (0.082, -0.700, 1.262), 0.030, 0.006)], 0.02)
        ear = carve(ear, limb(p, (0.072, -0.755, 1.195), (0.082, -0.725, 1.258), 0.024, 0.006), 0.008)
    else:
        # Folded back, like a deerhound's, with long hair at the tips.
        ear = blend([limb(p, (0.060, -0.705, 1.180), (0.096, -0.650, 1.205), 0.030, 0.024), limb(p, (0.096, -0.650, 1.205), (0.118, -0.615, 1.090), 0.026, 0.012)], 0.02) + fine
    if ears != "pricked":
        beard = blend([limb(p, (0.012, -0.945, 0.975), (0.012, -0.965, 0.900), 0.026, 0.008), limb(p, (0.030, -0.970, 1.030), (0.050, -0.985, 0.985), 0.016, 0.006),
                       limb(p, (0.030, -0.835, 1.175), (0.052, -0.880, 1.150), 0.018, 0.006)], 0.015)
        head = blend([head, beard + lock * 0.4], 0.012)
    head = blend([head, ear], 0.018)
    coat = blend([body, head], 0.045)
    nose = blend([ellipsoid(p, (0, -1.036, 1.066), (0.026, 0.020, 0.020)), ellipsoid(p, (0.014, -1.038, 1.058), (0.012, 0.016, 0.013))], 0.008)
    mouth = within(blend([ellipsoid(p, (0, -0.86, 1.008), (0.036, 0.125, 0.020)), limb(p, (0, -0.83, 1.000), (0, -0.985, 0.985), 0.018, 0.013)], 0.01), y + 0.79)
    teeth = [limb(p, (0.024, -0.995, 1.022), (0.024, -1.000, 0.982), 0.0095, 0.0022)]
    below = [limb(p, (0.021, -0.958, 0.985), (0.024, -0.962, 1.022), 0.0085, 0.0022)]
    teeth += [limb(p, (0.030, py, 1.022 + 0.09 * (py + 0.99)), (0.029, py, 0.998 + 0.09 * (py + 0.99)), 0.0075, 0.0025) for py in (-0.955, -0.925, -0.895, -0.865)]
    below += [limb(p, (0.027, py, 0.985 + 0.16 * (py + 0.95) * -0.3), (0.028, py, 1.005), 0.0070, 0.0025) for py in (-0.925, -0.895, -0.865)]
    teeth += [limb(p, (px, -1.020, 1.022), (px, -1.022, 1.002), 0.0055, 0.0030) for px in (0.005, 0.015)]
    if tail == "brush":
        rump = tube(p, [j["dock"], V(0, 0.68, 0.78), j["tail"] + (0, 0.03, -0.05), V(0, 0.84, 0.46), j["tip"]], [0.050, 0.070, 0.085, 0.066, 0.010], 0.03) + lock * 1.2
        tailed = rump
    else:
        # Plaited flat, like the straw rug under a pack saddle, and curled up over the back.
        line_ = [j["dock"], V(0, 0.72, 0.90), V(0, 0.86, 1.02), V(0, 0.90, 1.18), V(0, 0.80, 1.30), V(0, 0.66, 1.31), V(0, 0.585, 1.22)]
        s = np.arctan2(z - 1.10, y - 0.72)
        core = tube(p * np.array([0.62, 1, 1], np.float32), line_, [0.050, 0.046, 0.044, 0.041, 0.037, 0.032, 0.020], 0.0)
        tailed = core * 0.9 + 0.015 * np.abs(np.sin(s * 9 + np.where(np.abs(across) > 0.018, np.pi / 2, 0) * np.sign(across)))
        tailed = blend([tailed, limb(p, (0, 0.585, 1.22), (0, 0.60, 1.08), 0.020, 0.042) + lock], 0.01)
    coat = blend([coat, tailed], 0.04)
    coat = np.maximum(coat, 0.012 - z)
    feet, claws = zip(paw(p, j["toe"], 1.12), paw(p, j["hind_toe"]))
    coat = blend([coat, union(*feet)], 0.018)
    eye = ellipsoid(p, DOG_EYE, (0.0150, 0.0180, 0.0150))
    return {"coat": coat, "eye": eye, "nose": nose, "mouth": mouth, "teeth": union(*teeth), "teeth_low": union(*below), "claw": union(*claws)}


def cu_sith(p, across):
    """The fairy hound of the Highlands: as big as a stirk, dark green, with a plaited tail."""
    region = canine(p, across, 0.034, 0.014, "folded", "plaited")
    # Bog cotton, twigs and grave-soil have caught in its coat. The collar is the fairies' own bronze.
    j = DOG
    q = p - (j["neck"] * 0.35 + j["nape"] * 0.65)
    axis = V(0, -0.72, 0.62).astype(np.float32) / np.float32(np.hypot(0.72, 0.62))
    level = q @ axis
    up = q @ np.cross(axis, (1, 0, 0)).astype(np.float32) + 0.030
    out = np.hypot(q[..., 0], up * 0.84)
    region["bronze"] = np.hypot(out - 0.170, level) - 0.0150 + 0.0030 * np.sin(18 * np.arctan2(q[..., 0], up) + 240 * level)
    return region


def varg(p, across):
    """A wolf of Fenrir's kin, scarred, high-shouldered and gaunt behind the ribs."""
    region = canine(p, across, 0.028, 0.014)
    hump = blend([ellipsoid(p, (0, -0.42, 0.985), (0.075, 0.170, 0.095))], 0.01) + tufts(with_x(p, across), 0.026, 0.020, 0.120, 21)
    region["coat"] = blend([region["coat"], hump], 0.05)
    # The end of a broken fetter is still round its neck: the gods have tried to bind its kind before.
    signed = with_x(p, across)
    j = DOG
    q = signed - (j["neck"] * 0.40 + j["nape"] * 0.60)
    axis = V(0, -0.72, 0.62).astype(np.float32) / np.float32(np.hypot(0.72, 0.62))
    link = np.arctan2(q[..., 0], q @ np.cross(axis, (1, 0, 0)).astype(np.float32))
    wave = np.sin(12 * link)
    chain = np.hypot(np.abs(region["coat"] - 0.010), np.abs(q @ axis) - 0.012 * np.abs(wave)) - 0.0085
    hang = []
    at = V(0.03, -0.60, 0.70)
    for i in range(5):
        c = at + V(0.004 * i, -0.004 * i, -0.046 * i)
        r = signed - c
        flat, thick = (r[..., 0], r[..., 1]) if i % 2 else (r[..., 1], r[..., 0])
        hang.append(np.hypot(np.hypot(flat, np.maximum(np.abs(r[..., 2]) - 0.014, 0)) - 0.017, thick) - 0.0065)
    region["iron"] = union(chain, *hang)
    return region


# --- The great boar --------------------------------------------------------------

BOAR = {
    "croup": V(0, 0.44, 0.72), "loin": V(0, 0.06, 0.74), "breast": V(0, -0.44, 0.70), "neck": V(0, -0.42, 0.74), "nape": V(0, -0.58, 0.76),
    "poll": V(0, -0.68, 0.80), "nose": V(0, -1.20, 0.46), "hinge": V(0, -0.80, 0.58), "chin": V(0, -1.08, 0.425),
    "dock": V(0, 0.68, 0.72), "tail": V(0, 0.76, 0.58), "tip": V(0, 0.78, 0.38),
    "shoulder": V(0.130, -0.40, 0.66), "elbow": V(0.155, -0.30, 0.44), "wrist": V(0.150, -0.34, 0.235), "fetlock": V(0.150, -0.345, 0.10), "toe": V(0.150, -0.40, 0.03),
    "hip": V(0.120, 0.44, 0.68), "stifle": V(0.150, 0.33, 0.45), "hock": V(0.140, 0.55, 0.26), "hind_fetlock": V(0.140, 0.52, 0.10), "hind_toe": V(0.140, 0.46, 0.03),
}
BOAR_EYE = V(0.092, -0.858, 0.730)


def boar_mouth(p):
    return p[..., 2] - (0.520 + 0.34 * (p[..., 1] + 0.86))


def boar(p, across):
    """Twrch Trwyth: a king turned into a boar, with a comb, a razor and shears between his ears."""
    j = BOAR
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed = with_x(p, across)
    lock = tufts(signed, 0.018, 0.036, 0.190, 31, (0, 0.9, -0.45))
    trunk = blend([
        ellipsoid(p, (0, -0.34, 0.70), (0.235, 0.320, 0.300)), ellipsoid(p, (0, 0.08, 0.66), (0.215, 0.38, 0.245)), ellipsoid(p, (0, 0.44, 0.66), (0.185, 0.250, 0.225)),
        ellipsoid(p, (0, -0.36, 0.92), (0.110, 0.270, 0.125)), ellipsoid(p, (0.125, -0.40, 0.68), (0.115, 0.160, 0.210)), ellipsoid(p, (0.10, 0.44, 0.60), (0.110, 0.190, 0.200)),
    ], 0.08)
    neck = blend([ellipsoid(p, (0, -0.62, 0.71), (0.195, 0.200, 0.215)), ellipsoid(p, (0.05, -0.70, 0.60), (0.120, 0.150, 0.130))], 0.06)
    legs = blend([
        limb(p, j["shoulder"], j["elbow"], 0.120, 0.082), limb(p, j["elbow"], j["wrist"], 0.070, 0.042), limb(p, j["wrist"], j["fetlock"], 0.040, 0.036),
        limb(p, j["fetlock"], j["toe"] + (0, 0.02, 0.05), 0.036, 0.036), limb(p, j["hip"], j["stifle"], 0.140, 0.100), limb(p, j["stifle"], j["hock"], 0.090, 0.043),
        limb(p, j["hock"], j["hind_fetlock"], 0.040, 0.035), limb(p, j["hind_fetlock"], j["hind_toe"] + (0, 0.02, 0.05), 0.035, 0.036)], 0.04)
    # The crest: a stiff ridge of bristles from the brow to the loins.
    ridge = np.interp(y, [-0.80, -0.62, -0.38, 0.0, 0.40], [0.915, 1.055, 1.180, 1.045, 0.915])
    spikes = 0.040 * rough(np.stack([across * 0.4, y - z * 0.45, np.zeros_like(z)], -1), 0.024, 33) + 0.022 * rough(np.stack([across, y - z * 0.45, z * 0.1], -1), 0.030, 34)
    crest = within(x - 0.030 - 0.34 * np.clip(ridge - z, 0, 0.3) + 0.010 * rough(signed, (0.012, 0.012, 0.09), 35), (z - ridge - spikes) * 0.6, 0.72 - z, np.abs(y + 0.20) - 0.62)
    body = blend([blend([trunk, neck], 0.07) + lock, crest], 0.030)
    fringe = limb(p, (0, -0.62, 0.50), (0, 0.20, 0.44), 0.075, 0.055) + lock * 1.6
    body = blend([body, fringe, legs + lock * 0.5], 0.05)
    # A long wedge of a head, with a disc of gristle at the end of it.
    head = blend([
        ellipsoid(p, (0, -0.77, 0.715), (0.140, 0.165, 0.145)), limb(p, (0, -0.84, 0.700), (0, -1.150, 0.500), 0.105, 0.056), limb(p, (0.045, -0.82, 0.600), (0.025, -1.08, 0.475), 0.082, 0.040),
        limb(p, (0.050, -0.80, 0.790), (0.088, -0.845, 0.760), 0.034, 0.026)], 0.045)
    lower = blend([limb(p, (0.045, -0.80, 0.560), (0.016, -1.050, 0.440), 0.052, 0.026), ellipsoid(p, (0.048, -0.965, 0.480), (0.034, 0.055, 0.036))], 0.03)
    line = boar_mouth(p)
    gape = within(np.abs(line + 0.012) - np.clip(0.06 * (-0.86 - y), 0, 0.010), y + 0.86)
    head = carve(blend([head, lower], 0.02), gape, 0.006)
    head = carve(head, ellipsoid(p, BOAR_EYE + (0.016, -0.006, 0), (0.016, 0.024, 0.015)), 0.010)
    smooth = np.clip((-0.86 - y) * 5, 0, 1)
    head = head + lock * 0.8 * (1 - 0.8 * smooth)
    ear = blend([limb(p, (0.095, -0.700, 0.845), (0.158, -0.668, 0.985), 0.048, 0.008)], 0.01)
    ear = carve(ear, limb(p, (0.112, -0.745, 0.860), (0.160, -0.705, 0.965), 0.030, 0.006), 0.010) + lock * 0.4
    coat = blend([body, head], 0.05)
    coat = blend([coat, ear], 0.02)
    tail = tube(p, [j["dock"], j["tail"], j["tip"] + (0, 0, 0.08)], [0.026, 0.016, 0.012], 0.01)
    tuft = limb(p, j["tip"] + (0, 0, 0.09), j["tip"], 0.016, 0.034) + lock
    coat = np.maximum(blend([coat, tail, tuft], 0.015), 0.070 - z)
    snout = blend([ellipsoid(p, (0, -1.192, 0.482), (0.060, 0.026, 0.056)), ellipsoid(p, (0, -1.175, 0.525), (0.036, 0.024, 0.024))], 0.014)
    snout = carve(snout, ellipsoid(p, (0.022, -1.218, 0.482), (0.012, 0.016, 0.017)), 0.006)
    hooves = union(*[within(union(limb(p, toe + (dx, 0.006, 0.050), toe + (dx * 1.15, -0.020, -0.02), 0.022, 0.027), limb(p, toe + (dx * 1.3, 0.075, 0.075), toe + (dx * 1.5, 0.066, 0.040), 0.013, 0.010)), 0.002 - z)
                     for toe in (j["toe"], j["hind_toe"]) for dx in (-0.022, 0.022)])
    # Tusks curl up and out from the lower jaw, and grind against shorter ones above.
    tusk = tube(p, [V(0.050, -0.975, 0.480), V(0.098, -1.010, 0.520), V(0.124, -1.010, 0.590), V(0.118, -0.975, 0.655)], [0.021, 0.019, 0.013, 0.002])
    whetter = tube(p, [V(0.050, -0.930, 0.535), V(0.088, -0.950, 0.560), V(0.098, -0.940, 0.600)], [0.018, 0.014, 0.004])
    # The treasures: a comb, a razor and a pair of shears, caught in the crest between the ears.
    q = (signed - V(0.0, -0.705, 0.880).astype(np.float32)) / 1.25
    spine = box(q, (0, 0, 0.105), (0.085, 0.010, 0.022), 0.006)
    teeth = within(box(q, (0, 0, 0.040), (0.085, 0.007, 0.060), 0.003), np.abs((across / 0.034 + 0.5) % 1 - 0.5) * 0.034 - 0.0085)
    comb = union(spine, teeth, within(np.hypot(np.hypot(q[..., 0], q[..., 2] - 0.128) - 0.030, q[..., 1]) - 0.008, 0.120 - q[..., 2]))
    s = (signed - V(0.110, -0.560, 0.940).astype(np.float32)) / 1.25
    blades = union(limb(s, (-0.018, 0, 0), (-0.004, -0.02, 0.150), 0.010, 0.004), limb(s, (0.018, 0, 0), (0.004, -0.02, 0.150), 0.010, 0.004),
                   within(np.hypot(np.hypot(s[..., 0], s[..., 2] + 0.02) - 0.024, s[..., 1]) - 0.007, s[..., 2] + 0.01))
    r = (signed - V(-0.105, -0.560, 0.960).astype(np.float32)) / 1.1
    razor = union(within(np.hypot(r[..., 1] * 0.55, r[..., 2] - 0.060) - 0.060, np.abs(r[..., 0]) - 0.0055, 0.045 - r[..., 2]), limb(r, (0, 0, -0.04), (0, 0.01, 0.055), 0.010, 0.009))
    return {"coat": coat, "eye": ellipsoid(p, BOAR_EYE, (0.0150, 0.0200, 0.0150)), "snout": snout, "hoof": hooves, "tusk": union(tusk, whetter),
            "gold": comb, "silver": union(blades, razor)}


def toss():
    """Head down, a rush, and a rip upwards with the tusks."""
    ready = prowl(0)
    low = planted(hips_at=Vector((0, 0.05, -0.03)), hips=turn(X, 3), neck=turn(X, 18), head=turn(X, 12))
    under = planted(hips_at=Vector((0, -0.24, -0.04)), hips=turn(X, 4), neck=turn(X, 24), head=turn(X, 6) @ turn(Y, 16))
    rip = planted(hips_at=Vector((0, -0.40, 0.01)), hips=turn(X, -9), neck=turn(X, -26) @ turn(Z, -12), neck_top=turn(X, -10), head=turn(X, -22) @ turn(Y, -14), jaw=turn(X, 12))
    for tag, k in (("_l", 1), ("_r", 0.7)):
        under["thigh" + tag], under["gaskin" + tag] = forward(-22 * k), forward(8)
        under["shoulder" + tag], under["forearm" + tag], under["cannon" + tag] = forward(16 * k), forward(20 * k), forward(-22)
        rip["thigh" + tag], rip["gaskin" + tag], rip["shoulder" + tag] = forward(-30 * k), forward(10), forward(14 * k)
    return sequence((0, ready), (0.24, low), (0.44, under), (0.58, rip), (0.70, rip), (1, ready))


def bellow():
    """Paws the ground, then throws its head up and squeals."""
    ready = prowl(0)
    low = planted(hips_at=Vector((0, 0.03, -0.02)), neck=turn(X, 14), head=turn(X, 8), shoulder_l=forward(26), forearm_l=forward(12), cannon_l=forward(-50))
    scrape = dict(low, shoulder_l=forward(-20), forearm_l=forward(6), cannon_l=forward(-20))
    cry = planted(hips_at=Vector((0, 0.02, -0.01)), hips=turn(X, -2), neck=turn(X, -13), neck_top=turn(X, -6), head=turn(X, -12), jaw=turn(X, 20))
    return sequence((0, ready), (0.16, low), (0.28, scrape), (0.38, low), (0.50, scrape), (0.68, cry), (0.86, cry), (1, ready))


# --- Water horses ----------------------------------------------------------------

def horse_frame(**more):
    table = dict(horse_bones(), **more)
    table["jaw"] = ("head", (0, -1.02, 1.56), (0, -1.24, 1.36), 0.02)
    return table


def horse_mouth(p):
    return (p[..., 2] - horse.MUZZLE[2] + 0.012) * 0.876 + (p[..., 1] - horse.MUZZLE[1]) * 0.482


def loose_hair(p, regions, names, distance):
    """The mane follows the neck and the tail follows itself, as on a horse."""
    tail = (p[:, 1] > 0.80) & (np.abs(p[:, 0]) < 0.24) & (regions == "hair")
    jaw = (horse_mouth(p) < 0) & (p[:, 1] < -1.10) & (p[:, 1] - p[:, 2] < -2.42)
    for i, name in enumerate(names):
        side = name.endswith(("_l", "_r"))
        if name.startswith("tail"):
            distance[~tail, i] = 9.0
        else:
            distance[tail, i] = 9.0
        if name in ("hips", "chest"):
            distance[p[:, 2] < 0.70, i] = 9.0
        if name == "jaw":
            distance[~jaw, i] = 9.0
        else:
            distance[jaw, i] += 0.3
        if side:
            distance[(regions == "hair") | (regions == "shell"), i] = 9.0


def water_horse(p, across, bridled=True, crusted=True):
    """A fine horse, if you don't look at the weed in its mane, or at which way its hooves point."""
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed = with_x(p, across)
    region, trunk, neck, head = horse.parts(p, across, 0.12)
    # Gaunt: the ribs and hip bones show through a wet coat.
    ribs = 0.007 * np.sin((y + 0.25 * z) * 62) * np.clip(1 - np.abs(y - 0.02) * 3.2, 0, 1) * np.clip((1.32 - z) * 5, 0, 1) * np.clip((z - 0.90) * 6, 0, 1)
    flank = 0.028 * np.exp(-((y - 0.30) / 0.10) ** 2 - ((z - 1.10) / 0.12) ** 2)
    coat = region["coat"] + ribs + flank
    j = horse
    # Hanging weed: broad ribbons from the crest, both sides, and rags from the jaw, chest and legs.
    along = np.array([0, -0.68, 0.73], np.float32)
    s = (p - j.WITHERS.astype(np.float32)) @ along
    ribbon = rough(np.stack([across * 0.5, y * 1.0 + 0.10 * np.sin(z * 9), z * 0.10], -1), 0.030, 41)
    ragged = 0.42 + 0.20 * rough(np.stack([across * 0.3, y, z * 0], -1), 0.045, 42)
    crest_z = np.interp(y, [-0.98, -0.93, -0.64, -0.30, -0.10], [1.72, 1.80, 1.70, 1.44, 1.38])
    drop = crest_z - z
    veil = within(union(neck - 0.022, trunk - 0.018) - 0.012 * ribbon, drop - ragged, -drop - 0.06, np.abs(y + 0.55) - 0.44, -0.012 - ribbon * 0.05)
    crest = tube(p, [j.WITHERS + (0, 0.10, 0.02), j.CREST + (0, 0, 0.004), j.POLL + (0, 0.02, 0.055)], [0.030, 0.042, 0.034], 0.02) + 0.014 * ribbon
    forelock = tube(p * np.array([0.7, 1, 1], np.float32), [V(0, -0.96, 1.83), V(0.010, -1.10, 1.735), V(0.022, -1.17, 1.60)], [0.040, 0.026, 0.006]) + 0.006 * ribbon
    strands = []
    for k, (sx, sy, sz, length, lean) in enumerate(((0.12, -0.40, 1.46, 0.95, 0.03), (0.13, -0.55, 1.50, 0.80, -0.02), (0.10, -0.70, 1.55, 0.66, 0.02), (0.17, -0.26, 1.34, 0.72, 0.05),
                                                    (0.06, -1.10, 1.50, 0.30, 0.02), (0.05, -0.62, 1.06, 0.40, 0.0), (0.20, 0.10, 1.14, 0.42, 0.03), (0.17, 0.50, 1.12, 0.46, 0.02))):
        for sign in (1, -1):
            c = V(sx * sign, sy + 0.03 * sign, sz)
            w = 0.018 * np.sin(z * 14 + k * 2 + sign)
            strands.append(tube(signed + np.stack([w * 0.4, w, w * 0], -1).astype(np.float32),
                                [c, c + V(0.08 * sign, lean, -length * 0.45), c + V(0.065 * sign, lean * 2, -length * (1.0 if sign > 0 else 0.86))], [0.022, 0.020, 0.005]))
    tail = tube(p * np.array([0.8, 1, 1], np.float32), [j.DOCK, V(0, 0.90, 1.24), V(0, 0.96, 0.80), V(0, 0.93, 0.36), V(0, 0.95, 0.05)], [0.040, 0.058, 0.088, 0.070, 0.012], 0.04)
    tail = tail + 0.020 * rough(np.stack([across, y, z * 0.10], -1), 0.020, 43)
    hair = union(blend([crest, veil], 0.012), forelock, tail, *strands)
    hair = np.maximum(hair, 0.015 - z)
    # The hooves are set on backwards.
    hooves = []
    for toe in (j.TOE, j.HIND_TOE):
        c = toe + (0, 0.050, 0)
        hoof = within(limb(p, c + (0, -0.012, 0.090), c + (0, 0.050, -0.03), 0.047, 0.078), 0.002 - z, z - 0.088 + (c[1] + 0.02 - y) * 0.24)
        hooves.append(hoof)
    # Whelks and mussels that have settled on it, and a water-lily root for a halter.
    shells = []
    for sx, sy, sz, size in ((0.165, -0.40, 1.28, 0.024), (0.190, -0.33, 1.22, 0.018), (0.150, -0.50, 1.24, 0.016), (0.235, 0.42, 1.36, 0.020), (0.215, 0.50, 1.38, 0.015), (0.10, -0.74, 1.46, 0.016), (0.112, -0.66, 1.42, 0.021)):
        shells.append(within(ellipsoid(p, (sx, sy, sz), (size, size * 1.1, size * 1.3)), coat - 0.016))
    root = within(np.abs(head - 0.006) - 0.0085, np.minimum(np.abs((p - V(0, -1.175, 1.50).astype(np.float32)) @ np.array([0, 0.756, 0.654], np.float32)) - 0.011,
                                                          within(np.abs((p - V(0, -0.945, 1.76).astype(np.float32)) @ np.array([0, 0.977, 0.215], np.float32)) - 0.011, 1.50 - z, z - 1.790)))
    parts = {"coat": np.maximum(coat, 0.060 - z), "hair": hair, "hoof": union(*hooves), "eye": region["eye"]}
    if crusted:
        parts["shell"] = union(*shells)
    if bridled:
        parts["root"] = root
    return parts


def kelpie(p, across):
    """Black, out of a Highland river."""
    return water_horse(p, across)


def ceffyl_dwr(p, across):
    """Its Welsh cousin, out of mountain pools. Nothing that lives in the sea has settled on it, and nobody has bridled it."""
    return water_horse(p, across, bridled=False, crusted=False)


def aughisky(p, across):
    """The Irish one, which comes up out of the sea with shells on its hide."""
    return water_horse(p, across, bridled=False)


RIDER = {
    "waist": V(0, 0.02, 1.42), "ribs": V(0, -0.02, 1.70), "collar": V(0, -0.10, 2.04), "crown": V(0, -0.34, 2.44),
    "arm": V(0.300, -0.08, 1.98), "crook": V(0.560, -0.06, 1.36), "wrist": V(0.640, -0.26, 0.78), "claw": V(0.655, -0.34, 0.40),
}
NUCK_EYE = V(0, -0.545, 2.292)


def nuckelavee(p, across):
    """Out of the sea off Orkney: horse and rider in one body, and no skin on either."""
    j, r = horse, RIDER
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    signed = with_x(p, across)
    region, trunk, neck, head = horse.parts(p, across, 0.75)
    flesh = region["coat"]
    # Ribs stand out, and the long muscles are laid bare.
    ribs = 0.014 * np.sin((y + 0.30 * z) * 46) * np.clip(1 - np.abs(y + 0.02) * 2.6, 0, 1) * np.clip((1.36 - z) * 5, 0, 1) * np.clip((z - 0.84) * 6, 0, 1)
    cords = 0.010 * np.abs(rough(np.stack([x, y * 0.9 + z * 0.35, z * 0.18 - y * 0.05], -1), 0.045, 51)) + 0.005 * rough(np.stack([x, y, z * 0.2], -1), 0.020, 52)
    # Muscle gone from the face: hollows before the eye, bared teeth.
    flesh = carve(flesh + ribs + cords, ellipsoid(p, (0.088, -1.120, 1.590), (0.030, 0.085, 0.034)), 0.02)
    flesh = carve(flesh, ellipsoid(p, j.EYE + (0.010, 0, 0), (0.024, 0.032, 0.028)), 0.012)
    lips = within(np.abs(horse_mouth(p)) - 0.024, y + 1.150, head - 0.006)
    flesh = carve(flesh, lips, 0.010)
    grin = within(union(np.abs(horse_mouth(p) - 0.013) - 0.011, np.abs(horse_mouth(p) + 0.013) - 0.011), head + 0.010, y + 1.140, 0.0028 - np.abs((((y - z * 0.55) / 0.021) % 1) - 0.5) * 0.021 + 0.0)
    # The rider grows out of its back.
    torso = blend([
        ellipsoid(p, (0, 0.02, 1.42), (0.215, 0.250, 0.170)), ellipsoid(p, r["waist"] + (0, 0, 0.12), (0.145, 0.115, 0.160)), ellipsoid(p, r["ribs"] + (0, 0.01, 0.10), (0.215, 0.160, 0.225)),
        ellipsoid(p, (0.105, -0.155, 1.880), (0.120, 0.070, 0.090)), limb(p, (0, 0.02, 2.02), r["arm"], 0.110, 0.088), ellipsoid(p, r["arm"], (0.100, 0.100, 0.110)),
        limb(p, (0, 0.08, 1.45), (0, 0.10, 2.00), 0.045, 0.060), limb(p, (0, 0.0, 2.02), (0, -0.20, 2.20), 0.115, 0.105)], 0.06)
    cage = 0.016 * np.sin((z - 0.35 * np.abs(y) + 0.12 * x) * 74) * np.clip(1 - np.abs(z - 1.74) * 4.4, 0, 1) * np.clip((x - 0.035) * 14, 0, 1)
    hollow = ellipsoid(p, (0, -0.175, 1.575), (0.100, 0.060, 0.090))
    torso = carve(torso + cage, hollow, 0.04)
    arm = blend([
        limb(p, r["arm"], r["crook"], 0.076, 0.050), ellipsoid(p, r["arm"] * 0.6 + r["crook"] * 0.4 + (0.012, -0.02, 0), (0.070, 0.068, 0.130)), ellipsoid(p, r["crook"], (0.056, 0.056, 0.064)),
        limb(p, r["crook"], r["wrist"], 0.056, 0.032), limb(p, r["crook"] + (0.012, 0.02, -0.05), r["wrist"] * 0.4 + r["crook"] * 0.6, 0.052, 0.036)], 0.03)
    fingers = []
    down = (r["claw"] - r["wrist"]) / np.linalg.norm(r["claw"] - r["wrist"])
    for i, (dy, length) in enumerate(((-0.055, 0.26), (-0.020, 0.31), (0.018, 0.30), (0.052, 0.25))):
        a = r["wrist"] + down * 0.115 + V(-0.004, dy, dy * -0.18)
        b = a + down * length * 0.50 + V(0.020, dy * 0.5, 0)
        c = b + down * length * 0.42 + V(-0.028, 0, 0)
        fingers += [limb(p, a, b, 0.0185, 0.0150), limb(p, b, c, 0.0155, 0.0085)]
    thumb = [limb(p, r["wrist"] + down * 0.03 + V(0, -0.04, 0), r["wrist"] + down * 0.13 + V(-0.03, -0.095, 0), 0.020, 0.015), limb(p, r["wrist"] + down * 0.13 + V(-0.03, -0.095, 0), r["wrist"] + down * 0.22 + V(-0.045, -0.105, 0), 0.015, 0.007)]
    hand = blend([limb(p, r["wrist"], r["wrist"] + down * 0.11, 0.036, 0.046), limb(p, r["wrist"] + down * 0.115 + V(0, -0.045, 0), r["wrist"] + down * 0.115 + V(0, 0.045, 0), 0.026, 0.024), union(*fingers, *thumb)], 0.016)
    # A head three feet across, too heavy for the neck, with a snout like a pig's.
    skull = blend([
        ellipsoid(p, (0, -0.300, 2.330), (0.190, 0.250, 0.185)), ellipsoid(p, (0, -0.415, 2.215), (0.200, 0.200, 0.125)), limb(p, (0, -0.47, 2.215), (0, -0.640, 2.190), 0.115, 0.080),
        ellipsoid(p, (0.120, -0.420, 2.270), (0.065, 0.080, 0.060)), limb(p, (0, -0.565, 2.352), (0.125, -0.490, 2.330), 0.044, 0.030), ellipsoid(p, (0.060, -0.230, 2.470), (0.070, 0.150, 0.040))], 0.04)
    skull = carve(skull, ellipsoid(p, NUCK_EYE + (0, -0.050, -0.004), (0.074, 0.080, 0.036)), 0.030)
    skull = carve(skull, ellipsoid(p, (0.160, -0.440, 2.225), (0.060, 0.090, 0.040)), 0.03)
    # The jaw hangs slack, too long, from strings of muscle.
    chin = blend([limb(p, (0.155, -0.31, 2.150), (0.075, -0.520, 1.900), 0.036, 0.032), limb(p, (0.075, -0.520, 1.900), (0, -0.565, 1.880), 0.032, 0.034), limb(p, (0.150, -0.40, 2.190), (0.100, -0.475, 1.930), 0.016, 0.014)], 0.03)
    maw = ellipsoid(p, (0, -0.500, 2.035), (0.098, 0.230, 0.112))
    skull = carve(blend([skull, chin], 0.03), maw, 0.012)
    snout = carve(ellipsoid(p, (0, -0.700, 2.200), (0.078, 0.034, 0.046)), ellipsoid(p, (0.030, -0.732, 2.206), (0.019, 0.022, 0.017)), 0.008)
    skull = blend([skull, snout], 0.02)
    needles = []
    for i, a in enumerate((0.08, 0.34, 0.62, 0.90, 1.18, 1.46)):
        reach = (0.026, 0.060, 0.022, 0.046, 0.018, 0.030)[i]
        up = V(0.100 * np.sin(a), -0.475 - 0.150 * np.cos(a), 2.138 - 0.028 * np.sin(a))
        needles.append(limb(p, up, up + V(0.004, 0.010, -reach), 0.0125, 0.004))
        low = V(0.080 * np.sin(a + 0.13), -0.400 - 0.150 * np.cos(a + 0.13), 1.915 + 0.060 * np.sin(a))
        needles.append(limb(p, low, low + V(-0.004, -0.010, reach), 0.0115, 0.004))
    teeth = union(*needles)
    man = blend([torso, arm, hand], 0.03)
    man = blend([man, skull], 0.05) + cords * 0.8
    flesh = blend([flesh, man], 0.07)
    # Fins behind each fetlock and hock, and a torn one along the back.
    fins = []
    for at, size in ((j.FETLOCK + (0.01, 0.05, 0.05), 1.0), (j.HIND_FETLOCK + (0.01, 0.05, 0.06), 1.1), (j.ELBOW + (0.05, 0.10, -0.12), 1.2), (j.HOCK + (0.01, 0.05, 0.10), 1.0)):
        q = (p - at.astype(np.float32)) / size
        angle, reach = np.arctan2(q[..., 2] - 0.02, q[..., 1]), np.hypot(q[..., 1], q[..., 2] - 0.02)
        edge = 0.185 + 0.030 * np.cos(angle * 16)
        fins.append(within(np.abs(q[..., 0] - 0.10 * np.clip(q[..., 1], 0, 1)) - 0.006 - 0.004 * np.cos(angle * 16) - 0.010 * np.clip(0.08 - reach, 0, 1) * 10, (reach - edge) * 0.8, np.abs(angle) - 0.95) * size)
    tall = np.interp(y, [0.24, 0.42, 0.62, 0.80], [0.03, 0.15, 0.13, 0.05]) + 0.022 * np.cos((y + 0.35 * z) * 64)
    fins.append(within(x - 0.006 - 0.004 * np.cos((y + 0.35 * z) * 64), (z - 1.42 - tall) * 0.8, 1.36 - z, np.abs(y - 0.50) - 0.28))
    tail = tube(p, [j.DOCK, V(0, 0.92, 1.20), V(0, 1.00, 0.86), V(0, 0.99, 0.58)], [0.055, 0.040, 0.026, 0.012], 0.03)
    q = p - V(0, 0.985, 0.50).astype(np.float32)
    fluke_angle = np.arctan2(q[..., 0], -q[..., 2])
    fluke = within(np.abs(q[..., 1]) - 0.006 - 0.003 * np.cos(fluke_angle * 18), (np.hypot(q[..., 0], q[..., 2]) - 0.22 - 0.025 * np.cos(fluke_angle * 18)) * 0.8, np.abs(fluke_angle) - 0.85)
    flesh = np.maximum(blend([flesh, tail], 0.03), 0.060 - z)
    # One eye, as red as fire. The horse has none.
    return {"flesh": flesh, "eye": ellipsoid(p, NUCK_EYE, (0.050, 0.044, 0.030)), "fin": union(*fins, fluke), "teeth": union(teeth, grin),
            "maw": union(ellipsoid(p, (0, -0.400, 2.040), (0.110, 0.130, 0.120)), within(head + 0.034, y + 1.10)), "hoof": region["hoof"]}


def burning_eye(p, n, c, grain):
    r = np.hypot(p[:, 0] / 1.5, p[:, 2] - NUCK_EYE[2]) / 0.031
    ring = np.clip(1 - r, 0, 1)
    colour = np.array([0.30, 0.010, 0.004]) * (0.5 + 1.3 * ring)[:, None] + np.array([0.75, 0.16, 0.01]) * (np.clip(ring - 0.42, 0, 1) * (r > 0.24))[:, None]
    colour = np.where((r > 0.86)[:, None], np.array([0.050, 0.006, 0.004]), colour)
    return np.where(((np.abs(p[:, 0]) < 0.0075) & (r < 0.60))[:, None], 0.002, colour), 0.0, 0.05, 0.0, 1.0


def membrane(p, n, c, grain):
    ray = np.abs(np.sin((p[:, 1] + 0.35 * p[:, 2]) * 64 / 2))
    return c * (0.55 + 0.9 * ray)[:, None], 0.0010 * ray, 0.25, 0.0, 1.0


PAINTS.update(dog_eye=beast_eye(DOG_EYE, 0.0165, (0.62, 0.40, 0.06)), fairy_eye=beast_eye(DOG_EYE, 0.0165, (0.26, 0.40, 0.12), 1.2),
              boar_eye=beast_eye(BOAR_EYE, 0.017, (0.40, 0.09, 0.02)), kelpie_eye=beast_eye(horse.EYE, 0.018, (0.52, 0.58, 0.44), 1.4, 0.30),
              burning_eye=burning_eye, membrane=membrane)


def rider_frame():
    r = RIDER
    more = {"waist": ("chest", r["waist"], r["ribs"], 0.15), "ribs": ("waist", r["ribs"], r["collar"], 0.17), "skull": ("ribs", r["collar"], r["crown"], 0.17)}
    for side, tag in ((1, "_l"), (-1, "_r")):
        more["arm" + tag] = ("ribs", sided(r["arm"], side), sided(r["crook"], side), 0.07)
        more["fore" + tag] = ("arm" + tag, sided(r["crook"], side), sided(r["wrist"], side), 0.05)
        more["claw" + tag] = ("fore" + tag, sided(r["wrist"], side), sided(r["claw"], side), 0.05)
    return horse_frame(**more)


RIDER_BONES = ("waist", "ribs", "skull", "arm_l", "fore_l", "claw_l", "arm_r", "fore_r", "claw_r")


def part_rider(p, regions, names, distance):
    loose_hair(p, regions, names, distance)
    away = np.abs(p[:, 0])
    # The arms hang beside the horse's flanks, so nearness alone can't tell them apart.
    arm = (away > 0.41 - 0.30 * np.clip((p[:, 2] - 1.50) * 2, 0, 0.4)) & (p[:, 1] < 0.10) & (p[:, 1] > -0.62) & (p[:, 2] < 2.10) & ~((regions == "fin") & (p[:, 2] < 0.95))
    rider = (arm | (p[:, 2] > 1.50) & (p[:, 1] > -0.80) & (p[:, 2] > 1.50 - (p[:, 1] + 0.32) * 0.9 * (p[:, 1] < -0.32)))
    for i, name in enumerate(names):
        if name in RIDER_BONES:
            distance[~rider, i] = 9.0
            if name.startswith(("arm", "fore", "claw")):
                distance[~arm & (away < 0.20), i] = 9.0
            else:
                distance[arm & (p[:, 2] < 1.80), i] = 9.0
        elif name != "chest":
            distance[rider, i] = 9.0
        else:
            distance[arm | (p[:, 2] > 1.62), i] = 9.0
    big = (p[:, 2] > 1.98) & (p[:, 1] < -0.24)
    for i, name in enumerate(names):
        if name != "skull":
            distance[big, i] = 9.0


def slump(pose, t, k=1.0):
    """The rider lolls. Its head rolls from side to side, as if it might come off."""
    a = t * math.tau
    pose["waist"] = turn(X, 5) @ turn(Y, 3 * k * math.sin(a))
    pose["ribs"] = turn(X, 6 + 2 * math.sin(2 * a)) @ turn(Z, 4 * k * math.sin(a + 0.5))
    pose["skull"] = turn(X, 4) @ turn(Y, 15 * k * math.sin(a + 0.9)) @ turn(Z, 6 * math.sin(a))
    for side, tag in ((1, "_l"), (-1, "_r")):
        pose["arm" + tag] = forward(6 + 5 * math.sin(a + side)) @ turn(Y, 7 * side)
        pose["fore" + tag] = forward(8 + 5 * math.sin(a + side - 0.6))
        pose["claw" + tag] = forward(6 * math.sin(a + side - 1.2))
    return pose


def horse_fall(half_width, rider=False):
    ready = slump(horse_idle(0), 0) if rider else horse_idle(0)
    buckle = planted(hips_at=Vector((0.05, 0.05, -0.36)), hips=turn(Y, 14) @ turn(X, 7), neck=turn(X, 26), head=turn(X, -8))
    down = planted(hips_at=Vector((0.15, 0, -(1.19 - half_width))), hips=turn(Y, 84), neck=turn(X, 18) @ turn(Z, 6), neck_top=turn(X, 5), head=turn(X, -4), jaw=turn(X, 8))
    for tag, k in (("_l", 1.0), ("_r", 0.6)):
        buckle["shoulder" + tag], buckle["forearm" + tag], buckle["cannon" + tag] = forward(-20 * k), forward(62 * k), forward(-96 * k)
        buckle["thigh" + tag], buckle["gaskin" + tag], buckle["shank" + tag] = forward(30 * k), forward(-54 * k), forward(40 * k)
        down["shoulder" + tag], down["forearm" + tag], down["cannon" + tag] = forward(20 * k), forward(8), forward(-44 * k)
        down["thigh" + tag], down["gaskin" + tag], down["shank" + tag] = forward(-14 * k), forward(-14), forward(12)
    if rider:
        slump(buckle, 0.25)
        down.update(waist=turn(Y, 5), ribs=turn(X, 18), skull=turn(X, 16) @ turn(Y, 6), arm_l=forward(60) @ turn(Y, -30), fore_l=forward(30), arm_r=forward(35) @ turn(Y, 10), fore_r=forward(20))
    return sequence((0, ready), (0.40, buckle), (0.82, down), (1, down))


def horse_bite():
    ready = horse_idle(0)
    back = planted(hips_at=Vector((0, 0.05, -0.03)), neck=turn(X, -14), head=turn(X, 20), jaw=turn(X, 10))
    snap = planted(hips_at=Vector((0, -0.22, -0.02)), hips=turn(X, 3), neck=turn(X, 34), neck_top=turn(X, 10), head=turn(X, -30), jaw=turn(X, 22), shoulder_l=forward(20), forearm_l=forward(18), cannon_l=forward(-30))
    return sequence((0, ready), (0.30, back), (0.52, snap), (0.64, dict(snap, jaw=turn(X, 0))), (1, ready))


def horse_flinch(rider=False):
    ready = slump(horse_idle(0), 0) if rider else horse_idle(0)
    back = planted(hips_at=Vector((0.03, 0.10, -0.05)), hips=turn(Z, 5), chest=turn(Z, 6), neck=turn(X, -10) @ turn(Z, 14), head=turn(X, 14))
    return sequence((0, ready), (0.3, slump(back, 0.3, 1.5) if rider else back), (1, ready))


def ridden(at):
    return lambda t: slump(at(t), t)


def sweep():
    """The rider swings one long arm across and down, while the horse steps in."""
    ready = slump(horse_idle(0), 0)
    wind = slump(planted(hips_at=Vector((0, 0.05, -0.02))), 0)
    wind.update(waist=turn(Z, -20), ribs=turn(Z, -26) @ turn(X, -4), skull=turn(Z, 30), arm_r=forward(100) @ turn(Y, 40), fore_r=forward(48), claw_r=forward(-24), arm_l=forward(-14), neck=turn(X, 12))
    swing = slump(planted(hips_at=Vector((0, -0.20, -0.04)), hips=turn(X, 3)), 0)
    swing.update(waist=turn(Z, 18) @ turn(X, 10), ribs=turn(Z, 26) @ turn(X, 14), skull=turn(Z, -22) @ turn(X, -8), arm_r=forward(62) @ turn(Y, -18), fore_r=forward(12), claw_r=forward(16), arm_l=forward(-24),
                 neck=turn(X, 20), head=turn(X, -8), jaw=turn(X, 16), shoulder_l=forward(18), forearm_l=forward(12), cannon_l=forward(-26))
    return sequence((0, ready), (0.34, wind), (0.54, swing), (0.68, swing), (1, ready))


def breathe():
    """Both mouths open: the breath that blights crops and sickens cattle."""
    ready = slump(horse_idle(0), 0)
    fill = slump(planted(hips_at=Vector((0, 0.06, -0.02)), neck=turn(X, -12), head=turn(X, 8)), 0)
    fill.update(ribs=turn(X, -14), skull=turn(X, -16), arm_l=turn(Y, -16), arm_r=turn(Y, 16))
    blow = slump(planted(hips_at=Vector((0, -0.08, -0.03)), neck=turn(X, 22), head=turn(X, -22), jaw=turn(X, 20)), 0)
    blow.update(ribs=turn(X, 22), skull=turn(X, 6), arm_l=forward(-20) @ turn(Y, -22), arm_r=forward(-20) @ turn(Y, 22))
    return sequence((0, ready), (0.30, fill), (0.45, blow), (0.75, blow), (1, ready))


WALK, TROT = {"hl": 0.0, "fl": 0.25, "hr": 0.5, "fr": 0.75}, {"hl": 0.0, "fr": 0.0, "hr": 0.5, "fl": 0.5}


def canter(t):
    pose = bound(t, 34, 7, 74, 0.07)
    pose["neck"], pose["head"] = turn(X, 10 - 6 * math.cos(t * math.tau)), turn(X, -4 + 4 * math.cos(t * math.tau))
    pose["tail"], pose["tail_end"] = turn(X, 26), turn(X, 10 + 8 * math.sin(t * math.tau))
    pose.pop("jaw")
    return pose


def horse_detail(p):
    return np.clip((-p[:, 1] - 0.85) * 5, 0, 1) * (p[:, 2] > 1.2)


FANGS = {"nose": (0.012, 0.010, 0.010), "mouth": (0.150, 0.030, 0.028), "teeth": (0.50, 0.42, 0.28), "teeth_low": (0.50, 0.42, 0.28), "claw": (0.035, 0.030, 0.026), "eye": (0, 0, 0)}
JAWS = {"nose": "leather", "mouth": "wet_mouth", "teeth": "fang", "teeth_low": "fang", "claw": "fang", "coat": "pelt"}
BITE = {"teeth": ("head",), "teeth_low": ("jaw",), "mouth": ("jaw",)}
DOG_BOX = ((-0.30, 0.30), (-1.10, 1.02), (-0.02, 1.36))


def dog_detail(p):
    return np.clip((-p[:, 1] - 0.68) * 8, 0, 1)


def dog_frame():
    table = frame(DOG)
    return table


def curled_frame():
    """The hound's tail curls over its back, so its tail bones do too."""
    table = frame(DOG)
    table["tail"] = ("hips", DOG["dock"], (0, 0.87, 1.05), 0.05)
    table["tail_end"] = ("tail", (0, 0.87, 1.05), (0, 0.60, 1.26), 0.05)
    return table


def water_beast(shapes, colours, hides={}):
    """The kelpie and its cousins, who move alike."""
    return Beast(shapes, horse_frame(), {
        "idle-loop": (4.0, horse_idle), "walk-loop": (1.2, lambda t: horse_gait(t, WALK, 17, 38, 0.008, 3.5)), "run-loop": (0.60, canter), "strike": (0.9, horse_bite()),
        "call": (2.0, horse_rear()), "hit": (0.5, horse_flinch()), "fall": (1.1, horse_fall(0.27))}, ((-0.40, 0.40), (-1.46, 1.10), (-0.03, 2.04)),
        {**colours, "eye": (0, 0, 0)},
        {"coat": "wet_hide", "hair": "weed", "hoof": "horn", "shell": "bone", "root": "wood", "eye": "kelpie_eye", **hides},
        fix=loose_hair, joined=("hair", "shell"), detail=horse_detail, loose=0.030, voxel=0.009)


QUADRUPEDS = {
    "cu_sith": Beast(cu_sith, curled_frame(), movements(0.86, 0.17), DOG_BOX,
                     {"coat": (0.024, 0.040, 0.021), "bronze": (0.170, 0.100, 0.038), **FANGS}, {**JAWS, "eye": "fairy_eye", "bronze": "gold"},
                     smoked={"coat": (0.42, 0.02, (0.085, 0.080, 0.030))}, triangles=20000, fix=keep_apart(DOG, canine_mouth, 0.56), detail=dog_detail, voxel=0.008,
                     held={"bronze": ("neck", "neck_top"), **BITE}),
    "varg": Beast(varg, dog_frame(), movements(0.86, 0.17), ((-0.30, 0.30), (-1.10, 1.02), (-0.02, 1.34)),
                  {"coat": (0.115, 0.108, 0.102), "iron": (0.120, 0.095, 0.080), **FANGS}, {**JAWS, "eye": "dog_eye", "iron": "iron"},
                  smoked={"coat": (0.62, 0.10, (0.230, 0.185, 0.130))}, fix=keep_apart(DOG, canine_mouth, 0.56), detail=dog_detail, voxel=0.008,
                  held={"iron": ("neck", "neck_top"), **BITE}),
    "boar": Beast(boar, frame(BOAR, 1.35), movements(0.72, 0.21, strike=(0.9, toss()), call=(1.6, bellow()), **{"run-loop": (0.50, lambda t: bound(t, 30, 8, 54, 0.04))}), ((-0.34, 0.34), (-1.26, 0.86), (-0.02, 1.26)),
                  {"coat": (0.050, 0.040, 0.034), "snout": (0.140, 0.085, 0.075), "hoof": (0.030, 0.025, 0.022), "tusk": (0.56, 0.47, 0.30), "gold": (0.340, 0.210, 0.060),
                   "silver": (0.34, 0.34, 0.35), "eye": (0, 0, 0)}, {"coat": "bristle", "snout": "wet_mouth", "hoof": "horn", "tusk": "fang", "gold": "gold", "silver": "iron", "eye": "boar_eye"},
                  fix=keep_apart(BOAR, boar_mouth, 0.42), detail=lambda p: np.clip((-p[:, 1] - 0.72) * 8, 0, 1), voxel=0.008,
                  held={"gold": ("head",), "silver": ("neck", "neck_top"), "tusk": ("jaw", "head")}),
    "kelpie": water_beast(kelpie, {"coat": (0.013, 0.015, 0.015), "hair": (0.022, 0.028, 0.010), "hoof": (0.045, 0.045, 0.036), "shell": (0.30, 0.28, 0.24), "root": (0.085, 0.060, 0.030)}),
    "ceffyl_dwr": water_beast(ceffyl_dwr, {"coat": (0.060, 0.064, 0.070), "hair": (0.52, 0.53, 0.52), "hoof": (0.045, 0.045, 0.040)}, {"hair": "bristle"}),
    "aughisky": water_beast(aughisky, {"coat": (0.150, 0.088, 0.046), "hair": (0.060, 0.026, 0.010), "hoof": (0.045, 0.045, 0.036), "shell": (0.30, 0.28, 0.24)}),
    "nuckelavee": Beast(nuckelavee, rider_frame(), {
        "idle-loop": (4.0, ridden(horse_idle)), "walk-loop": (1.3, ridden(lambda t: horse_gait(t, WALK, 17, 38, 0.008, 3.5))), "run-loop": (0.62, ridden(canter)), "strike": (1.1, sweep()),
        "call": (2.2, breathe()), "hit": (0.5, horse_flinch(True)), "fall": (1.2, horse_fall(0.30, True))}, ((-0.86, 0.86), (-1.46, 1.24), (-0.03, 2.62)),
        {"flesh": (0.062, 0.013, 0.011), "fin": (0.060, 0.022, 0.024), "teeth": (0.36, 0.27, 0.13), "maw": (0.012, 0.004, 0.004), "hoof": (0.050, 0.038, 0.032), "eye": (0, 0, 0)},
        {"flesh": "raw", "fin": "membrane", "teeth": "fang", "maw": "wet_mouth", "hoof": "horn", "eye": "burning_eye"}, fix=part_rider, triangles=30000, voxel=0.011,
        held={"eye": ("skull",), "teeth": ("skull", "head"), "maw": ("skull", "head")}, detail=lambda p: ((p[:, 2] > 2.0) & (p[:, 1] < -0.2)) * 0.9 + 0.5 * horse_detail(p)),
}

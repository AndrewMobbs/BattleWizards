"""Builds the will-o'-the-wisp, a small child made of pale gold flame.

It has the outline of a child in a hooded smock, and no face. The hood runs up into a
point like a candle flame, and the smock and sleeves end in ragged licks. The game
draws it with game/shaders/wisp.gdshader, which reads what marks() says about each point.
It hovers and never walks, so it has movements of its own and none of the usual ones.

    python art/human/build_wisp.py
"""

import math

import bpy  # noqa: F401 (mathutils comes with it)
import numpy as np
from mathutils import Vector

from body import ANKLE, ARM, BALL, ELBOW, HIP, KNEE, SHOULDER, TOE, WRIST, blend, body, ellipsoid, limb, skirt
from build_human import SQUAD, X, Y, Z, build, elbow, forward, sequence, turn
from squad import Look, union, within

HEAD = 1.52
# Where the tip of the hood ends, a little to one side and behind.
TIP = np.array([0.045, 0.150, 2.215])


def hem(angle):
    """How far down the smock hangs all the way round, in licks of uneven length."""
    return 0.40 + 0.050 * np.sin(5 * angle) + 0.035 * np.sin(8 * angle + 1.3) + 0.018 * np.sin(13 * angle + 0.4)


def child_of_flame(p, across):
    look = SQUAD["wisp"]
    q = look.face(p)
    b = body(p, girth=0.002, shoulders=-0.018)
    y, z = p[..., 1], p[..., 2]
    whole = np.concatenate([across[..., None], p[..., 1:]], -1)
    angle = np.arctan2(y - 0.01, across)
    # A smock without a belt, full at the hem.
    smock = blend([b.torso - 0.012, skirt(p, 1.30, 0.30, 0.122, 0.285, 0.060)], 0.045)
    smock = within(smock, z - 1.440, (hem(angle) - z) * 0.7)
    # Wide sleeves that hang from the wrist in a point.
    sleeve = blend([limb(p, SHOULDER, ELBOW, 0.062, 0.062), limb(p, ELBOW, WRIST - ARM * 0.02, 0.060, 0.082),
                    limb(p, WRIST - ARM * 0.05, WRIST + (0.010, 0.020, -0.165), 0.052, 0.008)], 0.030)
    sleeve = within(sleeve, (p - (WRIST + ARM * 0.005)) @ ARM - 0.10 * np.clip(WRIST[2] - z, 0, 1))
    # The hood closes round the face, and is drawn up into a flame.
    shell = blend([ellipsoid(q, (0, 0.022, 1.672), (0.100, 0.114, 0.114)), limb(q, (0, 0.024, 1.56), (0, 0.018, 1.49), 0.080, 0.100)], 0.045) * look.head
    flame = blend([limb(whole, (0, 0.045, 1.880), (-0.014, 0.090, 2.040), 0.112, 0.055), limb(whole, (-0.014, 0.090, 2.040), TIP, 0.055, 0.006)], 0.035)
    hood = blend([shell, flame], 0.060)
    opening = ellipsoid(q, (0, -0.112, 1.624), (0.070, 0.080, 0.088)) * look.head
    hood = -blend([-hood, opening], 0.018)
    # Smooth where a face would be.
    face = blend([ellipsoid(q, (0, 0.0, 1.655), (0.074, 0.092, 0.092)), ellipsoid(q, (0, -0.026, 1.608), (0.054, 0.060, 0.066))], 0.035) * look.head
    # Small round fists, since fingers would look like claws in this light.
    hand = blend([limb(p, WRIST - ARM * 0.06, WRIST + ARM * 0.02, 0.034, 0.032), ellipsoid(p, WRIST + ARM * 0.060, (0.044, 0.040, 0.044)), limb(p, WRIST + ARM * 0.03 + (0, -0.020, 0), WRIST + ARM * 0.075 + (0, -0.052, 0), 0.016, 0.014)], 0.016)
    legs = blend([limb(p, HIP, KNEE, 0.074, 0.060), limb(p, KNEE, ANKLE, 0.060, 0.038), limb(p, ANKLE + (0, 0.010, -0.030), BALL, 0.040, 0.038), limb(p, BALL, TOE, 0.038, 0.026)], 0.030)
    return {"skin": union(face, hand, legs), "smock": blend([smock, sleeve, hood], 0.030)}


def marks(p):
    """Red is how loosely it flies about, from 0 to 1. Green is how much it is the bare
    child, which burns brightest, rather than the smock."""
    look = SQUAD["wisp"]
    far = np.abs(p[:, 0])
    beside = np.concatenate([far[:, None], p[:, 1:]], 1)
    parts = child_of_flame(beside, p[:, 0])
    bare = (parts["skin"] < parts["smock"]).astype(float)
    crown = np.clip((p[:, 2] - 1.90) / 0.30, 0, 1) ** 1.3
    skirts = np.clip((0.75 - p[:, 2]) / 0.40, 0, 1) * (1 - bare)
    cuffs = np.clip((0.99 - p[:, 2]) / 0.14, 0, 1) * (far > 0.40) * (1 - bare)
    loose = np.maximum.reduce([crown, skirts, cuffs])
    # Its feet are hardly there.
    ends = np.clip((0.42 - p[:, 2]) / 0.38, 0, 1) * bare
    return np.stack([loose, bare, ends, np.ones(len(p))], 1)


SQUAD["wisp"] = Look(child_of_flame, hanging=("smock",), two_eyes=False, painted=False, head=HEAD, above=0.14, marks=marks)


# --- Movement ----------------------------------------------------------------

def hover(t):
    """Hangs in the air with its toes down, bobbing like a cork, and looks about."""
    a = t * math.tau
    bob, sway = math.sin(2 * a), math.sin(a)
    pose = {"hips_at": Vector((0.020 * sway, 0, 0.030 * bob)), "hips": turn(Z, 4 * sway) @ turn(X, 2 * bob), "chest": turn(X, 3 - 2 * bob) @ turn(Z, 5 * sway),
            "head": turn(Z, 14 * math.sin(a + 0.6)) @ turn(Y, 7 * sway) @ turn(X, 4)}
    for side, tag, late in ((1, "_l", 0.0), (-1, "_r", 0.9)):
        kick = math.sin(2 * a - 1.1 + late)
        pose["thigh" + tag] = forward(10 + 7 * kick)
        pose["shin" + tag] = forward(-26 + 10 * math.sin(2 * a - 2.0 + late))
        pose["foot" + tag] = forward(-42)
        pose["upper_arm" + tag] = forward(12 + 4 * bob) @ turn(Y, (14 - 6 * math.sin(2 * a - 0.8)) * side)
        pose["forearm" + tag] = elbow(side, 24 + 6 * math.sin(2 * a - 1.4))
        pose["hand" + tag] = turn(Y, -10 * side)
        pose["fingers" + tag] = turn(Y, 14 * side)
    return pose


def beckon():
    """Leans out, holds up a hand and draws it in twice, and turns half away."""
    def arm(raised, bent, **others):
        return dict(hover(0), hips_at=Vector((0, -0.05, 0.05)), hips=turn(X, 7), chest=turn(X, 5) @ turn(Z, 12), head=turn(Y, 12) @ turn(Z, -6),
                    upper_arm_r=forward(raised) @ turn(Y, -6), forearm_r=forward(bent), hand_r=forward(bent * 0.35), **others)
    out, back = arm(82, 6), arm(66, 86)
    leaving = dict(hover(0), hips=turn(Z, 38), chest=turn(Z, 16), head=turn(Z, -42) @ turn(Y, -8), hips_at=Vector((0, 0.04, 0.03)))
    return sequence((0, hover(0)), (0.18, out), (0.32, back), (0.44, out), (0.58, back), (0.78, leaving), (1, hover(0)))


if __name__ == "__main__":
    build(["wisp"], "8k", {"idle-loop": (3.2, hover), "beckon": (2.6, beckon())}, usual=False)

"""The hens and the cock of a farmyard: small, upright and close to the wild jungle fowl.

They are modelled at about twice their size, like everything else here that is
smaller than a dog. See shared.py for how an animal is described.
"""

from shared import *  # noqa: F403
from shared import V, math, np

HEN = {
    "rump": V(0, 0.10, 0.48), "breast": V(0, -0.14, 0.50), "neck": V(0, -0.16, 0.56), "nape": V(0, -0.23, 0.72), "poll": V(0, -0.25, 0.82), "beak": V(0, -0.38, 0.79),
    "dock": V(0, 0.20, 0.54), "tail": V(0, 0.46, 0.72), "hip": V(0.075, 0.02, 0.42), "knee": V(0.080, -0.03, 0.28), "heel": V(0.080, 0.03, 0.17), "foot": V(0.080, 0.01, 0.02),
    "wing": V(0.125, -0.10, 0.55), "wing_tip": V(0.125, 0.22, 0.47),
}


def fowl_bones():
    j = HEN
    table = {"hips": (None, j["rump"], j["breast"], 0.14), "neck": ("hips", j["neck"], j["nape"], 0.07), "head": ("neck", j["poll"] + (0, 0.02, 0), j["beak"], 0.05), "tail": ("hips", j["dock"], j["tail"], 0.07)}
    for side, tag in ((1, "_l"), (-1, "_r")):
        for name, parent, a, b, thick in (("wing", "hips", "wing", "wing_tip", 0.04), ("thigh", "hips", "hip", "knee", 0.05), ("shank", "thigh" + tag, "knee", "heel", 0.03), ("leg", "shank" + tag, "heel", "foot", 0.02)):
            table[name + tag] = (parent, j[a] * (side, 1, 1), j[b] * (side, 1, 1), thick)
    return table


def fowl(p, across, cock=False):
    j, x, y, z = HEN, p[..., 0], p[..., 1], p[..., 2]
    signed = with_x(p, across)
    barbs = tufts(signed, 0.007, 0.022, 0.060, 201, (0, 0.95, -0.3))
    body = blend([ellipsoid(p, (0, -0.05, 0.480), (0.130, 0.185, 0.135)), ellipsoid(p, (0, 0.11, 0.500), (0.105, 0.170, 0.110)), ellipsoid(p, (0, -0.14, 0.500), (0.105, 0.105, 0.115)),
                  limb(p, j["neck"] + (0, 0.02, 0), j["nape"], 0.088, 0.050), limb(p, j["nape"], j["poll"], 0.048, 0.036), limb(p, j["hip"], j["knee"], 0.066, 0.034)], 0.05) + barbs
    head = blend([ellipsoid(p, (0, -0.265, 0.825), (0.036, 0.048, 0.038)), limb(p, (0, -0.255, 0.80), (0, -0.300, 0.812), 0.032, 0.022)], 0.02)
    wing = blend([ellipsoid(p, (0.118, 0.02, 0.520), (0.026, 0.165, 0.080)), limb(p, (0.122, 0.08, 0.500), (0.090, 0.27, 0.480), 0.030, 0.010)], 0.03) + barbs * 1.3
    if cock:
        # Long sickle feathers that curve over and hang, and a cape of hackles.
        tail = union(*[tube(p * np.array([1.6, 1, 1], np.float32), [V(dx * 0.3, 0.16, 0.55), V(dx, 0.29, 0.72 + up), V(dx * 1.3, 0.42, 0.80 + up), V(dx * 1.5, 0.56, 0.66 + up * 1.3)], [0.035, 0.030, 0.026, 0.006], 0.02)
                       for dx, up in ((0.012, 0.10), (0.045, 0.03), (0.070, -0.06))])
        body = blend([body, limb(p, j["poll"] + (0, 0.01, -0.03), (0, -0.09, 0.600), 0.044, 0.105) + tufts(signed, 0.012, 0.016, 0.110, 202, (0, 0.2, -1))], 0.03)
    else:
        fan = [limb(p * np.array([1.5, 1, 1], np.float32), (dx * 0.4, 0.17, 0.53), (dx, 0.36 + 0.03 * k, 0.72 - 0.05 * k), 0.040, 0.022) for k, dx in enumerate((0.010, 0.040, 0.062))]
        tail = blend(fan, 0.01)
    plumage = blend([blend([body, head], 0.02), wing], 0.010)
    plumage = blend([plumage, tail + barbs * 0.6], 0.03)
    rise = 1.0 if cock else 0.55
    comb = within(np.abs(x) - 0.007, np.hypot(y + 0.268, (z - 0.850) * 1.0) - (0.050 + 0.012 * np.sin(np.arctan2(z - 0.850, y + 0.268) * 11)) * rise - 0.012, 0.848 - z)
    wattle = ellipsoid(p, (0.010, -0.300, 0.770 if cock else 0.778), V(0.008, 0.013, 0.026) * (1.0 if cock else 0.7))
    beak = limb(p, (0, -0.300, 0.820), (0, -0.348, 0.806), 0.015, 0.003)
    leg = blend([limb(p, j["knee"], j["heel"], 0.026, 0.014), limb(p, j["heel"], j["foot"] + (0, 0, 0.012), 0.0125, 0.0125)], 0.01)
    toes = union(*[limb(p, j["foot"] + (0, 0, 0.006), j["foot"] + (tx, ty, -0.006), 0.0115, 0.0070) for tx, ty in ((0, -0.095), (0.048, -0.078), (-0.048, -0.078), (0, 0.048))])
    return {"plumage": plumage, "comb": union(comb, wattle), "beak": beak, "leg": np.maximum(blend([leg, toes], 0.008), 0.001 - z), "eye": ellipsoid(p, (0.032, -0.282, 0.832), (0.007, 0.009, 0.009))}


def split(p, regions, names, distance):
    """Keeps the tail, wings and legs of a fowl from pulling at one another."""
    for i, name in enumerate(names):
        if name.startswith(("thigh", "shank", "leg")):
            distance[p[:, 2] > 0.40, i] = 9.0
            if name.startswith("leg"):
                distance[p[:, 2] > 0.20, i] = 9.0
        elif name in ("neck", "head"):
            distance[(p[:, 1] > -0.02) | (p[:, 2] < 0.48), i] = 9.0
        elif name == "tail":
            distance[p[:, 1] < 0.15, i] = 9.0
        elif name.startswith("wing"):
            distance[(np.abs(p[:, 0]) < 0.105) | (p[:, 2] > 0.63) | (p[:, 2] < 0.43), i] = 9.0
        if name != "tail":
            distance[p[:, 1] > 0.30, i] += 0.3
        if name not in ("leg_l", "leg_r", "shank_l", "shank_r"):
            distance[p[:, 2] < 0.16, i] = 9.0


# --- Movement ---------------------------------------------------------------------------

def strut(t):
    """Stands and turns its head in jerks."""
    a = t * math.tau
    look = 26 * math.tanh(4 * math.sin(a)) + 8 * math.tanh(5 * math.sin(3 * a + 1))
    return {"hips_at": Vector((0, 0, 0.003 * math.sin(2 * a))), "neck": turn(X, 2 * math.sin(2 * a)), "head": turn(Z, look) @ turn(Y, 6 * math.sin(a)), "tail": turn(X, 2 * math.sin(3 * a))}


def lean(degrees):
    """Tips the body forward over legs that stay upright."""
    return {"hips": turn(X, degrees), "thigh_l": turn(X, -degrees), "thigh_r": turn(X, -degrees)}


def peck(t):
    """Pecks four times, then looks up."""
    a = t * math.tau
    down = 0.5 - 0.5 * math.cos(min(a * 1.35, math.tau))
    tap = max(0.0, math.sin(a * 5)) * down
    return {**strut(t * 0.0), **lean(30 * down), "hips_at": Vector((0, 0.02 * down, -0.02 * down)), "neck": turn(X, 62 * down + 8 * tap), "head": turn(X, -22 * down + 10 * tap), "tail": turn(X, 6 * down)}


def step_out(t, swing, tilt, bob):
    a = t * math.tau
    pose = {**lean(tilt), "hips_at": Vector((0, 0, bob * math.cos(2 * a) - bob)), "hips": turn(X, tilt) @ turn(Y, 4 * math.sin(a))}
    # The head stays put while the body catches up, then darts on.
    pose["neck"] = turn(X, -tilt * 0.5 + 9 * math.sin(2 * a))
    pose["head"] = turn(X, -tilt * 0.4 - 7 * math.sin(2 * a))
    for tag, late in (("_l", 0.0), ("_r", math.pi)):
        s, lift = math.sin(a + late), max(0.0, math.cos(a + late))
        pose["thigh" + tag] = turn(X, -tilt) @ forward(swing * s + 12 * lift)
        pose["shank" + tag] = forward(-30 * lift)
        pose["leg" + tag] = forward(24 * lift)
    return pose


def scurry(t):
    pose = step_out(t, 40, 16, 0.012)
    beat = math.sin(t * 2 * math.tau)
    pose["wing_l"], pose["wing_r"] = turn(Y, -24 - 16 * beat), turn(Y, 24 + 16 * beat)
    return pose


def flap():
    """Leaps up in a flurry of wings."""
    ready = strut(0)

    def at(t):
        up = math.sin(min(t * 1.25, 1.0) * math.pi)
        beat = math.sin(t * 5 * math.tau)
        return {**ready, "hips_at": Vector((0, 0, 0.16 * up)), "hips": turn(X, -14 * up), "neck": turn(X, -6 * up), "head": turn(X, 14 * up),
                "wing_l": turn(Y, -(48 + 40 * beat) * up), "wing_r": turn(Y, (48 + 40 * beat) * up), "tail": turn(X, 14 * up),
                "thigh_l": forward(24 * up), "thigh_r": forward(10 * up), "shank_l": forward(-30 * up), "shank_r": forward(-24 * up)}
    return at


FOWL_MOVES = {"idle-loop": (4.0, strut), "graze-loop": (2.6, peck), "walk-loop": (0.7, lambda t: step_out(t, 26, 4, 0.006)), "run-loop": (0.36, scurry), "start": (0.8, flap())}


# --- Hides -------------------------------------------------------------------------------

def scallop(p):
    """Rows of overlapping feathers, from 0 at the root to 1 at the edge."""
    across = np.arctan2(p[:, 0], p[:, 2] - 0.42) * 0.14 / 0.030
    along = p[:, 1] / 0.034 + 0.35 * np.abs(np.sin(np.pi * across))
    return along % 1


def partridge(p, n, c, grain):
    """Brown, with a dark edge to each feather and a golden neck."""
    edge, mottle = scallop(p), noise(p, 0.006, 203)
    gold = (step(0.58, 0.68, p[:, 2]) * (p[:, 1] < 0.0))[:, None] * 0.7
    dark = (step(0.60, 0.95, edge) * 0.55 + step(0.24, 0.40, p[:, 1]) * 0.7).clip(0, 0.9)[:, None]
    tone = c * (1 - gold) + np.array([0.300, 0.150, 0.040]) * gold
    return tone * (1 - dark * (1 - gold)) * (1 + 0.25 * mottle)[:, None], 0.0012 * (1 - edge), 0.72, -0.15, 1.0


def black_red(p, n, c, grain):
    """The old colours of a cock: orange hackles and saddle, black breast, and a green gloss on the tail."""
    edge, strand = scallop(p), noise(p * (1, 0.4, 0.3), 0.006, 204)
    y, z = p[:, 1], p[:, 2]
    hackle = step(0.54, 0.62, z) * step(0.10, 0.02, y)
    saddle = step(0.53, 0.58, z) * step(-0.02, 0.06, y) * step(0.26, 0.18, y)
    wing = step(0.105, 0.120, np.abs(p[:, 0])) * step(0.50, 0.55, z)
    red = np.clip(hackle + saddle + wing * 0.8, 0, 1)[:, None]
    tail = step(0.20, 0.30, y)[:, None]
    tone = np.array([0.014, 0.013, 0.013]) * (1 - red) + (c * (1 - hackle * 0.6)[:, None] + np.array([0.420, 0.170, 0.030]) * (hackle * 0.6)[:, None]) * red
    tone = tone * (1 - tail) + np.array([0.008, 0.024, 0.019]) * tail
    return tone * (1 + 0.3 * strand)[:, None], 0.0012 * (1 - edge), np.where(tail[:, 0] > 0.5, 0.42, 0.65), -0.15, 1.0


def comb_skin(p, n, c, grain):
    return c * (1 + 0.25 * noise(p, 0.008, 205))[:, None], 0.0004 * noise(p, 0.004, 206), 0.50, 0.0, 1.0


PAINTS.update(partridge=partridge, black_red=black_red, comb_skin=comb_skin)

BOX = ((-0.24, 0.24), (-0.44, 0.66), (-0.02, 1.02))
HELD = {"comb": ("head",), "beak": ("head",), "eye": ("head",)}
SKIN = {"comb": (0.300, 0.028, 0.020), "beak": (0.210, 0.160, 0.085), "leg": (0.260, 0.200, 0.090), "eye": (0, 0, 0)}
HIDE = {"comb": "comb_skin", "beak": "horn", "leg": "horn", "eye": "dark_eye"}
FOWLS = {
    "hen": Beast(fowl, fowl_bones(), FOWL_MOVES, BOX, {"plumage": (0.150, 0.082, 0.036), **SKIN}, {"plumage": "partridge", **HIDE}, triangles=2600, voxel=0.006, held=HELD, fix=split, loose=0.02),
    "cock": Beast(lambda p, across: fowl(p, across, True), fowl_bones(), FOWL_MOVES, BOX, {"plumage": (0.260, 0.050, 0.018), **SKIN}, {"plumage": "black_red", **HIDE}, triangles=3200, voxel=0.006, held=HELD, fix=split, loose=0.02),
}

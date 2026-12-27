"""The animals of a smallholding: cattle, sheep, pigs and fowls.

What each is based on is in README.md. See shared.py for how one is described.
"""

from shared import *  # noqa: F403
from shared import V, math, np

# --- Cattle ------------------------------------------------------------------------

OX = {
    "croup": V(0, 0.50, 0.92), "loin": V(0, 0.10, 0.92), "breast": V(0, -0.46, 0.84), "neck": V(0, -0.44, 0.88), "nape": V(0, -0.66, 0.94),
    "poll": V(0, -0.82, 1.02), "nose": V(0, -1.17, 0.74), "hinge": V(0, -0.87, 0.86), "chin": V(0, -1.11, 0.68),
    "dock": V(0, 0.71, 0.93), "tail": V(0, 0.76, 0.66), "tip": V(0, 0.765, 0.32),
    "shoulder": V(0.130, -0.44, 0.80), "elbow": V(0.155, -0.34, 0.54), "wrist": V(0.145, -0.38, 0.29), "fetlock": V(0.145, -0.385, 0.11), "toe": V(0.145, -0.43, 0.03),
    "hip": V(0.135, 0.46, 0.82), "stifle": V(0.165, 0.33, 0.56), "hock": V(0.145, 0.58, 0.35), "hind_fetlock": V(0.145, 0.535, 0.11), "hind_toe": V(0.145, 0.485, 0.03),
}
OX_EYE = V(0.085, -0.915, 0.945)


def cattle(p, across, shag=0.0, horns=((0.070, -0.815, 1.065), (0.185, -0.825, 1.080), (0.265, -0.900, 1.110), (0.262, -0.975, 1.185))):
    j, y, z = OX, p[..., 1], p[..., 2]
    signed = with_x(p, across)
    lock = tufts(signed, shag, 0.034, 0.200, 141) if shag else 0.0
    trunk = blend([
        ellipsoid(p, (0, -0.28, 0.715), (0.200, 0.330, 0.250)), ellipsoid(p, (0, 0.12, 0.690), (0.232, 0.400, 0.245)), ellipsoid(p, (0, 0.50, 0.775), (0.185, 0.250, 0.195)),
        limb(p, (0, -0.42, 0.945), (0, 0.60, 0.935), 0.044, 0.046), ellipsoid(p, (0.140, 0.36, 0.895), (0.045, 0.075, 0.045)), ellipsoid(p, (0.075, 0.655, 0.900), (0.040, 0.055, 0.045)),
        ellipsoid(p, (0.105, -0.42, 0.780), (0.095, 0.150, 0.205)), ellipsoid(p, (0.120, 0.30, 0.640), (0.075, 0.130, 0.140)),
    ], 0.07)
    # A spare beast: the flank is hollow and the ribs show a little.
    trunk = trunk + 0.022 * np.exp(-((y - 0.33) / 0.09) ** 2 - ((z - 0.80) / 0.09) ** 2) + 0.0035 * np.sin((y + 0.2 * z) * 58) * np.clip(1 - np.abs(y - 0.02) * 3.4, 0, 1) * np.clip((z - 0.62) * 6, 0, 1)
    neck = blend([limb(p * np.array([1.25, 1, 1], np.float32), j["neck"], j["nape"] + (0, 0, -0.01), 0.185, 0.135), limb(p, j["nape"], j["poll"] + (0, 0.03, -0.07), 0.120, 0.095),
                  limb(p * np.array([2.2, 1, 1], np.float32), (0, -0.52, 0.600), (0, -0.80, 0.800), 0.080, 0.050)], 0.05)
    head = blend([
        ellipsoid(p, (0, -0.870, 0.960), (0.092, 0.105, 0.095)), limb(p, (0, -0.880, 0.935), (0, -1.090, 0.765), 0.092, 0.070), limb(p, (0.040, -0.880, 0.865), (0.024, -1.060, 0.735), 0.066, 0.046),
        ellipsoid(p, (0, -1.112, 0.742), (0.082, 0.066, 0.068)), ellipsoid(p, OX_EYE + (-0.016, 0.004, 0.012), (0.026, 0.036, 0.026)), ellipsoid(p, (0, -0.830, 1.045), (0.062, 0.050, 0.032))], 0.035)
    head = lips(head, p, mouth_line(j), -0.965)
    ear = limb(p * np.array([1, 1, 1.0], np.float32), (0.090, -0.805, 0.985), (0.205, -0.780, 0.960), 0.030, 0.020)
    ear = carve(ear, limb(p, (0.125, -0.835, 0.985), (0.200, -0.808, 0.968), 0.022, 0.012), 0.008)
    limbs = legs(p, j, 0.092, 0.038, 0.040)
    udder = ellipsoid(p, (0, 0.34, 0.480), (0.100, 0.120, 0.075))
    teats = union(*[limb(p, (0.045, ty, 0.430), (0.050, ty, 0.375), 0.012, 0.008) for ty in (0.29, 0.38)])
    tail = blend([tube(p, [j["dock"], j["dock"] + (0, 0.045, -0.04), j["tail"], j["tip"] + (0, 0, 0.10)], [0.034, 0.026, 0.017, 0.015], 0.01),
                  limb(p, j["tip"] + (0, 0, 0.13), j["tip"] - (0, 0, 0.03), 0.017, 0.032) + tufts(signed, 0.012, 0.014, 0.12, 142)], 0.02)
    coat = blend([blend([trunk, neck], 0.09) + lock, limbs + lock * 0.4], 0.05)
    coat = blend([coat, head + lock * 0.4], 0.05)
    if shag:
        # A long fringe over the eyes.
        coat = blend([coat, limb(p, (0.020, -0.850, 1.060), (0.035, -0.965, 0.945), 0.046, 0.016) + lock], 0.02)
    coat = np.maximum(blend([coat, ear + lock * 0.4, tail], 0.018), 0.060 - z)
    muzzle = carve(ellipsoid(p, (0, -1.158, 0.756), (0.062, 0.034, 0.046)), ellipsoid(p, (0.034, -1.190, 0.768), (0.013, 0.018, 0.013)), 0.008)
    return {"coat": coat, "eye": ellipsoid(p, OX_EYE, (0.0165, 0.0205, 0.0165)), "muzzle": muzzle, "udder": blend([udder, teats], 0.02), "hoof": cloven(p, j, 1.35),
            "horn": tube(p, [V(*h) for h in horns], [0.027, 0.023, 0.016, 0.004])}


def kyloe(p, across):
    """The small black cattle of the hills: shaggy, with horns that sweep wide."""
    return cattle(p, across, 0.024, ((0.070, -0.815, 1.060), (0.205, -0.830, 1.075), (0.335, -0.880, 1.120), (0.385, -0.905, 1.250)))


# --- Sheep --------------------------------------------------------------------------

EWE = {
    "croup": V(0, 0.38, 0.74), "loin": V(0, 0.06, 0.74), "breast": V(0, -0.33, 0.69), "neck": V(0, -0.33, 0.75), "nape": V(0, -0.47, 0.86),
    "poll": V(0, -0.55, 0.97), "nose": V(0, -0.83, 0.80), "hinge": V(0, -0.60, 0.88), "chin": V(0, -0.78, 0.755),
    "dock": V(0, 0.54, 0.74), "tail": V(0, 0.585, 0.58), "tip": V(0, 0.585, 0.42),
    "shoulder": V(0.100, -0.32, 0.64), "elbow": V(0.115, -0.25, 0.44), "wrist": V(0.110, -0.28, 0.24), "fetlock": V(0.110, -0.285, 0.10), "toe": V(0.110, -0.325, 0.03),
    "hip": V(0.100, 0.35, 0.66), "stifle": V(0.125, 0.26, 0.46), "hock": V(0.112, 0.43, 0.28), "hind_fetlock": V(0.112, 0.39, 0.10), "hind_toe": V(0.112, 0.35, 0.03),
}
EWE_EYE = V(0.060, -0.620, 0.930)


def sheep(p, across, horned=False):
    j, z = EWE, p[..., 2]
    signed = with_x(p, across)
    curl = 0.011 * rough(signed, 0.040, 151) + 0.010 * np.abs(rough(signed, 0.070, 152))
    long = tufts(signed, 0.020, 0.030, 0.150, 153, (0, 0.2, -1)) if horned else 0.0
    wool = blend([
        ellipsoid(p, (0, -0.22, 0.615), (0.185, 0.245, 0.225)), ellipsoid(p, (0, 0.08, 0.605), (0.212, 0.290, 0.215)), ellipsoid(p, (0, 0.38, 0.630), (0.185, 0.200, 0.190)),
        limb(p, (0, -0.28, 0.780), (0, 0.42, 0.785), 0.060, 0.060), limb(p, j["neck"] + (0, 0, -0.03), j["nape"] + (0, 0.01, 0.0), 0.150, 0.110),
        limb(p, j["nape"], j["poll"] + (0, 0.02, -0.03), 0.105, 0.072), limb(p, j["shoulder"], j["elbow"] + (0, 0, 0.06), 0.110, 0.066), limb(p, j["hip"], j["stifle"] + (0, 0.02, -0.02), 0.130, 0.082),
        tube(p, [j["dock"] + (0, -0.01, -0.02), j["tail"], j["tip"]], [0.050, 0.040, 0.022], 0.02)], 0.06) - curl + long
    wool = np.maximum(wool, 0.30 - z)
    bare = blend([
        legs(p, j, 0.060, 0.024, 0.026), ellipsoid(p, (0, -0.595, 0.935), (0.064, 0.080, 0.066)), limb(p, (0, -0.610, 0.915), (0, -0.775, 0.815), 0.066, 0.046),
        limb(p, (0.026, -0.625, 0.865), (0.014, -0.750, 0.785), 0.050, 0.032), ellipsoid(p, (0, -0.700, 0.878), (0.040, 0.085, 0.050)), ellipsoid(p, EWE_EYE + (-0.012, 0.003, 0.009), (0.019, 0.027, 0.019))], 0.028)
    bare = lips(bare, p, mouth_line(j), -0.690)
    ear = blend([limb(p, (0.055, -0.575, 0.950), (0.120, -0.575, 0.945), 0.020, 0.027), limb(p, (0.120, -0.575, 0.945), (0.185, -0.590, 0.910), 0.027, 0.010)], 0.01)
    bare = blend([bare, carve(ear, limb(p, (0.100, -0.602, 0.950), (0.170, -0.612, 0.920), 0.017, 0.007), 0.006)], 0.014)
    bare = np.maximum(bare, 0.055 - z)
    parts = {"wool": wool, "bare": bare, "eye": ellipsoid(p, EWE_EYE, (0.0115, 0.0145, 0.0115)), "hoof": cloven(p, j, 0.95),
             "muzzle": carve(ellipsoid(p, (0, -0.812, 0.822), (0.026, 0.018, 0.020)), ellipsoid(p, (0.014, -0.832, 0.826), (0.006, 0.010, 0.008)), 0.004)}
    if horned:
        # Each horn makes one turn beside the ear.
        ring = [V(0.036 + 0.052 * t, -0.545 + 0.075 * np.sin(t * 5.4), 0.955 + 0.068 * np.cos(t * 5.4)) for t in np.linspace(0, 1, 9)]
        parts["horn"] = tube(p, ring, np.linspace(0.026, 0.006, 9))
    return parts


# --- Pigs ---------------------------------------------------------------------------

PIG = {
    "croup": V(0, 0.44, 0.74), "loin": V(0, 0.06, 0.78), "breast": V(0, -0.42, 0.70), "neck": V(0, -0.40, 0.72), "nape": V(0, -0.56, 0.74),
    "poll": V(0, -0.66, 0.78), "nose": V(0, -1.15, 0.50), "hinge": V(0, -0.76, 0.60), "chin": V(0, -1.04, 0.465),
    "dock": V(0, 0.65, 0.72), "tail": V(0, 0.715, 0.64), "tip": V(0, 0.715, 0.52),
    "shoulder": V(0.115, -0.38, 0.64), "elbow": V(0.135, -0.29, 0.44), "wrist": V(0.130, -0.33, 0.24), "fetlock": V(0.130, -0.335, 0.10), "toe": V(0.130, -0.385, 0.03),
    "hip": V(0.110, 0.44, 0.66), "stifle": V(0.135, 0.33, 0.45), "hock": V(0.125, 0.54, 0.27), "hind_fetlock": V(0.125, 0.51, 0.10), "hind_toe": V(0.125, 0.455, 0.03),
}
PIG_EYE = V(0.078, -0.835, 0.715)


def pig(p, across):
    """Long in the leg and the snout, narrow, with an arched back and a ridge of bristles: more boar than modern pig."""
    j, y, z = PIG, p[..., 1], p[..., 2]
    signed = with_x(p, across)
    lock = tufts(signed, 0.010, 0.022, 0.110, 161, (0, 0.9, -0.45))
    body = blend([
        ellipsoid(p, (0, -0.32, 0.650), (0.165, 0.270, 0.215)), ellipsoid(p, (0, 0.06, 0.635), (0.172, 0.350, 0.205)), ellipsoid(p, (0, 0.44, 0.635), (0.145, 0.215, 0.180)),
        limb(p, (0, -0.34, 0.830), (0, 0.06, 0.855), 0.040, 0.036), limb(p, (0, 0.06, 0.855), (0, 0.58, 0.745), 0.036, 0.045), ellipsoid(p, (0.080, -0.38, 0.640), (0.085, 0.130, 0.165)),
        ellipsoid(p, (0, -0.58, 0.680), (0.125, 0.170, 0.150))], 0.07) + lock
    ridge = np.interp(y, [-0.70, -0.52, -0.30, 0.06, 0.40], [0.830, 0.905, 0.940, 0.925, 0.830])
    crest = within(p[..., 0] - 0.014 - 0.22 * np.clip(ridge - z, 0, 0.2), (z - ridge - 0.022 * rough(np.stack([across, y - z * 0.4, z * 0.1], -1), 0.020, 162)) * 0.6, 0.70 - z, np.abs(y + 0.15) - 0.54)
    head = blend([
        ellipsoid(p, (0, -0.760, 0.690), (0.105, 0.130, 0.115)), limb(p, (0, -0.810, 0.680), (0, -1.115, 0.528), 0.090, 0.050), limb(p, (0.036, -0.790, 0.605), (0.016, -1.040, 0.500), 0.062, 0.028),
        ellipsoid(p, (0.055, -0.780, 0.620), (0.045, 0.070, 0.060))], 0.04)
    head = lips(head, p, mouth_line(j), -0.850, 0.010) + lock * 0.5 * np.clip((y + 1.0) * 4, 0, 1)
    # Ears that tip forward over the eyes.
    ear = blend([limb(p, (0.070, -0.700, 0.785), (0.120, -0.765, 0.850), 0.042, 0.030), limb(p, (0.120, -0.765, 0.850), (0.138, -0.880, 0.815), 0.030, 0.010)], 0.02)
    ear = carve(ear, limb(p, (0.098, -0.765, 0.795), (0.132, -0.860, 0.795), 0.028, 0.010), 0.010)
    tail = tube(p, [j["dock"], j["tail"], j["tip"]], [0.020, 0.012, 0.009], 0.01)
    coat = blend([blend([body, crest], 0.025), legs(p, j, 0.078, 0.027, 0.030) + lock * 0.3], 0.045)
    coat = np.maximum(blend([blend([coat, head], 0.045), ear, tail], 0.016), 0.060 - z)
    snout = carve(ellipsoid(p, (0, -1.148, 0.508), (0.046, 0.018, 0.043)), ellipsoid(p, (0.016, -1.168, 0.508), (0.009, 0.012, 0.012)), 0.005)
    tusk = tube(p, [V(0.036, -0.985, 0.515), V(0.054, -1.000, 0.535), V(0.058, -0.995, 0.560)], [0.009, 0.007, 0.002])
    return {"coat": coat, "eye": ellipsoid(p, PIG_EYE, (0.0110, 0.0145, 0.0110)), "snout": snout, "hoof": cloven(p, j, 1.0), "tusk": tusk}


def sty_coat(p, n, c, grain):
    """Rust and black bristles over grey skin, caked with mud to the belly."""
    strand, lock = noise(p * (1, 0.25, 0.5), 0.0045, 163), clouds(p * (1, 0.5, 0.7), 0.030, 164)
    dark = step(0.02, 0.34, clouds(p, 0.22, 165) + 0.10 * lock)[:, None] * 0.80
    tone = (c * (1 - dark) + np.array([0.022, 0.019, 0.017]) * dark) * (1 + 0.38 * strand + 0.25 * lock)[:, None]
    mud = step(0.46, 0.30, p[:, 2] + 0.16 * clouds(p, 0.09, 166))[:, None] * 0.8
    return tone * (1 - mud) + np.array([0.115, 0.080, 0.050]) * (1 + 0.2 * lock)[:, None] * mud, 0.0014 * strand + 0.0008 * lock, 0.84, -0.10, 1.0


def ox_coat(p, n, c, grain):
    return pied((0.56, 0.50, 0.41), 143, 0.04)(p, n, c, grain)


PAINTS.update(sty_coat=sty_coat, ox_coat=ox_coat)

HOOF = {"hoof": (0.050, 0.040, 0.032), "eye": (0, 0, 0)}
HIDES = {"hoof": "horn", "eye": "dark_eye", "horn": "horn", "muzzle": "leather"}
HELD = {"horn": ("head",), "eye": ("head",)}
OX_BOX = ((-0.46, 0.46), (-1.24, 0.90), (-0.02, 1.32))
EWE_BOX = ((-0.28, 0.28), (-0.90, 0.68), (-0.02, 1.10))


def head_detail(front):
    return lambda p: np.clip((front - p[:, 1]) * 8, 0, 1)


def root(t):
    """A pig noses through the dirt."""
    pose = graze(PIG, 0.03)(t)
    pose["head"] = pose["head"] @ turn(Z, 9 * math.sin(3 * t * math.tau))
    return pose


FARM = {
    "cow": Beast(cattle, frame(OX, 1.1), hoofed(OX), OX_BOX, {"coat": (0.128, 0.044, 0.021), "muzzle": (0.200, 0.130, 0.105), "udder": (0.420, 0.270, 0.210), "horn": (0.340, 0.290, 0.200), **HOOF},
                 {**HIDES, "coat": "ox_coat", "udder": "hide"}, triangles=9000, fix=sound(OX, mouth_line(OX), 0.36), detail=head_detail(-0.78), voxel=0.009, held=HELD, loose=0.05),
    "kyloe": Beast(kyloe, frame(OX, 1.1), hoofed(OX), OX_BOX, {"coat": (0.022, 0.018, 0.016), "muzzle": (0.030, 0.026, 0.025), "udder": (0.060, 0.046, 0.042), "horn": (0.360, 0.310, 0.220), **HOOF},
                   {**HIDES, "coat": "pelt", "udder": "hide"}, triangles=9000, fix=sound(OX, mouth_line(OX), 0.36), detail=head_detail(-0.78), voxel=0.009, held=HELD, loose=0.05),
    "sheep": Beast(sheep, frame(EWE), hoofed(EWE), EWE_BOX, {"wool": (0.440, 0.390, 0.300), "bare": (0.430, 0.370, 0.300), "muzzle": (0.170, 0.110, 0.095), **HOOF},
                   {**HIDES, "wool": "fleece", "bare": "hide"}, triangles=6000, fix=sound(EWE, mouth_line(EWE), 0.33), detail=head_detail(-0.52), voxel=0.007, held=HELD, soft=("bare",)),
    "heath_sheep": Beast(lambda p, across: sheep(p, across, True), frame(EWE), hoofed(EWE), EWE_BOX,
                         {"wool": (0.330, 0.290, 0.225), "bare": (0.050, 0.038, 0.030), "muzzle": (0.030, 0.025, 0.024), "horn": (0.300, 0.245, 0.160), **HOOF},
                         {**HIDES, "wool": "fleece", "bare": "hide"}, triangles=6500, fix=sound(EWE, mouth_line(EWE), 0.33), detail=head_detail(-0.52), voxel=0.007, held=HELD, soft=("bare",)),
    "pig": Beast(pig, frame(PIG), hoofed(PIG, **{"graze-loop": (4.0, root)}), ((-0.26, 0.26), (-1.22, 0.78), (-0.02, 1.02)),
                 {"coat": (0.190, 0.085, 0.040), "snout": (0.200, 0.115, 0.095), "tusk": (0.50, 0.43, 0.30), **HOOF}, {**HIDES, "coat": "sty_coat", "snout": "leather", "tusk": "fang"},
                 triangles=6500, fix=sound(PIG, mouth_line(PIG), 0.36), detail=head_detail(-0.70), voxel=0.007, held={"eye": ("head",), "tusk": ("head", "jaw")}),
}

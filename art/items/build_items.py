"""Builds the picture of every item in Blender.

    python art/items/build_items.py                      # all of them
    python art/items/build_items.py tyrfing buff_coat    # only these

Each function below is named after an item in game/scripts/rules/items.gd.
"""
import sys
import tempfile
from math import cos, pi, sin
from pathlib import Path

import numpy as np

import studio  # Brings in Blender, which mathutils comes with.
from mathutils import Vector
from studio import (arc, ball, blend, blob, box, carve, curve, front_of, glass, hoop, lathe, limb, mesh, on_surface,
                    paint, placed, plate, sculpt, tube)

OUT = Path(__file__).resolve().parents[2] / "game/interface/items"


# --- What things are made of -------------------------------------------------------

def steel(colour="b4bcc4", rough=0.30): return paint(colour, metal=0.85, rough=rough, mottle=0.14, grain=5, bump=0.04)
def iron(colour="6c6a69"): return paint(colour, metal=0.75, rough=0.45, mottle=0.30, grain=9, bump=0.25)
def silver(): return paint("dfe4ea", metal=0.9, rough=0.22, mottle=0.10, bump=0.03)
def gold(colour="e2a838"): return paint(colour, metal=0.85, rough=0.28, mottle=0.16, bump=0.08)
def brass(): return paint("c09040", metal=0.8, rough=0.33, mottle=0.22, bump=0.10)
def hide(colour="7a4a28", rough=0.55): return paint(colour, rough=rough, mottle=0.32, grain=7, bump=0.30, wear=0.5)
def wood(colour="8a5c34"): return paint(colour, rough=0.65, mottle=0.45, grain=9, stretch=(3, 0.45, 3), bump=0.35)
def cloth(colour): return paint(colour, rough=0.9, mottle=0.22, grain=8, bump=0.15, wear=0.4)
def light(colour, strength=2.5): return paint(colour, mottle=0, bump=0, dirt=0, glow=strength)
def gem(colour): return paint(colour, rough=0.08, mottle=0.35, grain=3, bump=0, dirt=0.2, glow=0.35, coat=1.0)


# --- Blades --------------------------------------------------------------------------
# Built upright with the hand at the origin, then laid across the square.

def aslant(at=(-0.50, -0.50, 0), turn=-45): return placed(at, (0, 0, turn))


def blade(length, wide, metal, start=0.0, thick=0.05, fuller=0.0, taper=0.72, tip=0.22, bend=0.0, single=False):
    """`fuller` is how far along it the groove runs."""
    points, faces, rows = [], [], 40
    for i in range(rows + 1):
        t = i / rows
        y = start + length * t
        near_tip = min(1.0, (1 - t) * length / tip)
        w = wide * (1 - (1 - taper) * t) * near_tip ** 0.75 + 1e-4
        deep = thick * (1 - 0.4 * t) * near_tip ** 0.5
        groove = deep * (0.35 if t < fuller else 1.0)
        x = bend * t * t
        ridge = [(-1, 0), (-0.42, deep * 0.9), (-0.30, groove), (0.30, groove), (0.42, deep * 0.9), (1, 0)] if fuller else \
            [(-1, deep * 0.6), (-0.9, deep), (-0.2, deep * 1.7), (-0.1, deep * 1.7), (0.35, deep * 0.9), (1, 0)] if single else \
            [(-1, 0), (-0.5, deep * 0.5), (-0.03, deep), (0.03, deep), (0.5, deep * 0.5), (1, 0)]
        points += [(x + a * w, y, z) for a, z in ridge] + [(x + a * w, y, -z) for a, z in ridge[::-1]]
    for i in range(rows):
        faces += [(i * 12 + k, i * 12 + (k + 1) % 12, i * 12 + 12 + (k + 1) % 12, i * 12 + 12 + k) for k in range(12)]
    faces.append(tuple(range(12))[::-1])
    return mesh(points, faces, metal, smooth=False)


def grip(bottom, top, radius, paint_, wire=None, turns=7):
    lathe([(0, bottom), (radius * 0.85, bottom), (radius * 1.08, (bottom + top) / 2), (radius * 0.9, top), (0, top)], paint_)
    if wire:
        n = turns * 20
        tube([(radius * 1.05 * cos(a), bottom + (top - bottom) * i / n, radius * 1.05 * sin(a)) for i, a in enumerate(np.linspace(0, turns * 2 * pi, n + 1))], radius * 0.16, wire, sides=8)


def wheel(at, radius, thick, metal, middle=None):
    """A round pommel, seen face on."""
    with placed(at, (90, 0, 0)):
        lathe([(0, -thick), (radius * 0.8, -thick), (radius, -thick * 0.5), (radius, thick * 0.5), (radius * 0.8, thick), (radius * 0.55, thick), (radius * 0.5, thick * 1.3), (0, thick * 1.3)], metal)
    if middle:
        ball((*at[:2], thick * 1.2), radius * 0.42, middle, (1, 1, 0.5))


RUNES = {
    "f": [[(0, 0), (0, 1)], [(0, .55), (.5, .85)], [(0, .25), (.5, .55)]], "th": [[(0, 0), (0, 1)], [(0, .75), (.4, .5), (0, .25)]],
    "a": [[(0, 0), (0, 1)], [(0, 1), (.5, .7)], [(0, .65), (.5, .35)]], "r": [[(0, 0), (0, 1), (.45, .75), (0, .5), (.45, 0)]],
    "s": [[(.4, 1), (0, .65), (.4, .4), (0, 0)]], "t": [[(.25, 0), (.25, 1)], [(0, .7), (.25, 1), (.5, .7)]],
    "o": [[(0, 0), (.45, .6), (.22, 1), (0, .6), (.45, 0)]], "m": [[(0, 0), (0, 1), (.5, .6)], [(.5, 0), (.5, 1), (0, .6)]],
    "z": [[(.25, 0), (.25, 1)], [(0, 1), (.25, .6), (.5, 1)]], "g": [[(0, 0), (.5, 1)], [(.5, 0), (0, 1)]],
}


def rune(name, at, tall, paint_, thick):
    for stroke in RUNES[name]:
        tube([(at[0] + (x - 0.25) * tall, at[1] + (y - 0.5) * tall, at[2]) for x, y in stroke], thick, paint_, sides=8)


def longsword():
    with aslant():
        blade(1.62, 0.115, steel(), 0.0, fuller=0.62)
        tube([(-0.36, 0.0), (-0.2, 0.0), (0.2, 0.0), (0.36, 0.0)], [0.058, 0.040, 0.045, 0.040, 0.058], steel("8f959b"))
        grip(-0.38, -0.02, 0.055, hide("6b3a20"), steel("8f959b"))
        wheel((0, -0.46, 0), 0.105, 0.05, steel("8f959b"))


def runed_sword():
    with aslant():
        blade(1.62, 0.135, steel("5f7088"), 0.0, fuller=0.80, taper=0.85)
        for i, name in enumerate(["t", "a", "r", "m", "o", "z"]):
            rune(name, (0, 0.24 + i * 0.185, 0.045), 0.135, light("8fe6ff", 2.2), 0.014)
        tube(curve([(-0.34, 0.12), (-0.2, 0.02), (0, -0.01), (0.2, 0.02), (0.34, 0.12)]), [0.045, 0.045, 0.06, 0.045, 0.045], steel("c3c9d2"))
        grip(-0.38, -0.02, 0.058, hide("27364a"), silver())
        wheel((0, -0.46, 0), 0.11, 0.05, steel("c3c9d2"), gem("3fb0e0"))


def tyrfing():
    with aslant():
        blade(1.62, 0.150, steel("4a4f6e", 0.25), 0.0, fuller=0.78, taper=0.80)
        # The groove runs with the blood of everyone it has killed.
        tube([(0, 0.05, 0.012), (0, 0.6, 0.012), (0, 1.25, 0.008)], [0.034, 0.030, 0.008], paint("c01818", rough=0.10, mottle=0.4, dirt=0.2, glow=0.5, coat=1), flat=0.7, face=(0, 0, 1))
        box((0.56, 0.115, 0.15), (0, 0, 0), gold(), 0.045)
        for x in (-0.2, -0.1, 0, 0.1, 0.2):
            tube([(x, -0.05, 0.078), (x, 0.05, 0.078)], 0.012, gold("8a5c18"), sides=8)
        grip(-0.34, -0.05, 0.058, hide("1f1a22"), gold(), 6)
        box((0.32, 0.075, 0.14), (0, -0.36, 0), gold(), 0.03)
        for x, r in ((-0.10, 0.075), (0, 0.105), (0.10, 0.075)):
            ball((x, -0.44, 0), r, gold())


def dyrnwyn():
    with aslant():
        blade(1.60, 0.110, paint("ffd98a", rough=0.4, mottle=0.1, bump=0, dirt=0, glow=1.0), 0.0)
        fire, heart = paint("f2571a", rough=1, mottle=0.35, grain=4, bump=0, dirt=0, glow=0.9), paint("ffa726", rough=1, mottle=0.2, grain=4, bump=0, dirt=0, glow=0.9)
        for i in range(13):
            side, y = (-1) ** i, 0.10 + i * 0.108
            reach = 0.20 + 0.055 * sin(i * 2.3)
            line = curve([(side * 0.05, y - 0.05), (side * (0.06 + reach * 0.7), y + 0.08), (side * reach * 0.85, y + 0.24), (side * (0.02 + reach), y + 0.38)])
            tube(line, [0.075, 0.065, 0.035, 0.002], fire if i % 3 else heart, flat=0.35, face=(0, 0, 1))
        white = paint("f2ead6", rough=0.35, mottle=0.10, coat=0.4)
        tube(curve([(-0.32, 0.03), (0, -0.01), (0.32, 0.03)]), [0.062, 0.045, 0.05, 0.045, 0.062], white)
        grip(-0.38, -0.03, 0.062, white, gold(), 5)
        ball((0, -0.45, 0), 0.10, white)
        hoop((0, -0.45, 0), 0.10, 0.018, gold())


def swept_hilt(metal, bars):
    lathe([(0, -0.02), (0.05, -0.02), (0.20, 0.03), (0.215, 0.06), (0.19, 0.06), (0.05, 0.02), (0, 0.02)], metal)
    tube(curve([(-0.32, 0.03), (0, 0, 0.02), (0.30, -0.01)]), [0.042, 0.026, 0.028, 0.026, 0.042], bars)
    tube(curve([(0.14, 0.0, 0.04), (0.30, -0.12, 0.05), (0.26, -0.32, 0.03), (0.02, -0.46, 0)]), 0.024, bars)
    tube(curve([(-0.18, 0.02, 0.05), (-0.02, 0.17, 0.20), (0.18, 0.02, 0.10), (0.27, -0.16, 0.06)]), 0.021, bars)
    tube(curve([(-0.16, 0.0, 0.02), (-0.22, -0.13, 0.06), (-0.05, -0.17, 0.12), (0.20, -0.04, 0.10)]), 0.019, bars)


def rapier():
    with aslant():
        blade(1.66, 0.056, steel(), 0.0, thick=0.045, taper=0.55, tip=0.35)
        swept_hilt(steel("8f959b"), brass())
        grip(-0.38, -0.02, 0.050, hide("3a2620"), brass())
        ball((0, -0.46, 0), 0.085, brass(), (1, 1.2, 1))


def moonlit_rapier():
    with aslant():
        blade(1.66, 0.060, paint("cfe2ff", metal=0.5, rough=0.2, mottle=0.1, bump=0, dirt=0.2, glow=0.45), 0.0, thick=0.045, taper=0.55, tip=0.35)
        # The moon it was quenched in, for a guard.
        outer, inner = arc(0.36, 200, 340, (0, 0.20, 0)), arc(0.335, 335, 205, (0, 0.285, 0))
        plate([(p.x, p.y) for p in outer + inner], -0.035, 0.035, silver(), 0.02)
        tube(curve([(0.16, -0.10, 0.02), (0.27, -0.22, 0.03), (0.20, -0.38, 0.02), (0.02, -0.46, 0)]), 0.022, silver())
        grip(-0.38, -0.10, 0.052, hide("26305a"), silver())
        ball((0, -0.47, 0), 0.095, paint("e8f0ff", rough=0.15, mottle=0.12, dirt=0.2, glow=0.5, coat=1))


def poniard():
    with aslant((-0.36, -0.36, 0)):
        blade(1.20, 0.125, steel("a9b0b6"), 0.0, thick=0.07, taper=0.55, tip=0.5)
        tube([(-0.29, 0.0), (0.29, 0.0)], [0.058, 0.044, 0.05, 0.044, 0.058], iron("56524e"))
        grip(-0.40, -0.03, 0.070, wood("5a3520"), None)
        for y in (-0.31, -0.22, -0.13):
            hoop((0, y, 0), 0.074, 0.014, iron("56524e"), (90, 0, 0))
        lathe([(0, -0.52), (0.07, -0.51), (0.11, -0.45), (0.08, -0.39), (0, -0.38)], iron("56524e"))


def stiletto():
    # Nothing but a point: three-sided, with no edge at all.
    with aslant((-0.36, -0.36, 0)):
        blade(1.36, 0.070, steel("b4bbc0"), 0.0, thick=0.085, taper=0.35, tip=0.25)
        tube([(-0.22, 0.0), (0.22, 0.0)], [0.050, 0.030, 0.042, 0.030, 0.050], steel("8f959b"))
        for side in (-1, 1):
            ball((side * 0.23, 0, 0), 0.050, steel("8f959b"))
        grip(-0.38, -0.03, 0.054, hide("26406e"), silver())
        ball((0, -0.45, 0), 0.075, silver())


def penknife():
    # A handle of horn as long as the blade, and a quill it has just cut.
    with placed((0.20, -0.08, -0.06), (0, 0, 18)):
        white = paint("ece6d6", rough=0.6, mottle=0.15, bump=0.1)
        tube(curve([(-0.10, -0.86, 0), (0.0, -0.40, 0), (0.06, 0.10, 0), (0.02, 0.82, 0)]), [0.016, 0.030, 0.026, 0.008], white)
        plate([(0.05, -0.28), (0.20, -0.06), (0.24, 0.30), (0.16, 0.66), (0.02, 0.86), (-0.02, 0.60), (-0.10, 0.30), (-0.06, -0.02)], -0.012, 0.012, white, 0.01)
        ball((-0.10, -0.88, 0), 0.030, paint("17131c", rough=0.2, coat=1))
    with placed((-0.20, 0.02, 0.10)), aslant((-0.02, -0.10, 0)):
        blade(0.62, 0.115, steel("b4bbc0"), 0.0, thick=0.045, taper=0.95, tip=0.6, bend=0.05, single=True)
        lathe([(0, -0.07), (0.080, -0.06), (0.084, 0.02), (0, 0.03)], brass())
        lathe([(0, -0.72), (0.070, -0.70), (0.088, -0.52), (0.076, -0.28), (0.080, -0.06), (0, -0.05)], paint("c9ab72", rough=0.35, mottle=0.35, grain=6, stretch=(4, 0.6, 4), coat=0.5))


def billhook():
    with aslant((-0.42, -0.42, 0)):
        lathe([(0, -0.58), (0.095, -0.57), (0.105, -0.48), (0.078, -0.34), (0.088, -0.12), (0.080, 0.05), (0, 0.06)], wood("9a6c3c"))
        lathe([(0.082, -0.02), (0.100, -0.02), (0.100, 0.11), (0.05, 0.14)], iron("6a6866"))
        edge = curve([(0.10, 0.14), (0.17, 0.42), (0.19, 0.74), (0.27, 0.96), (0.44, 1.04), (0.60, 0.95)])
        back = curve([(0.62, 1.02), (0.50, 1.22), (0.24, 1.30), (0.00, 1.18), (-0.10, 0.86), (-0.09, 0.50), (-0.06, 0.14)])
        plate([(p.x, p.y) for p in list(edge) + list(back)], -0.030, 0.030, iron("8b9196"), 0.018)
        bright = curve([(0.62, 1.00), (0.44, 1.10), (0.22, 1.02), (0.135, 0.76), (0.115, 0.42), (0.065, 0.16)])
        plate([(p.x, p.y) for p in list(edge) + list(bright)], -0.036, 0.036, steel("c3c9cd"), 0.008)


def silver_knife():
    with aslant((-0.38, -0.38, 0)):
        blade(1.32, 0.165, silver(), 0.0, thick=0.045, taper=0.9, tip=0.75, bend=-0.10, single=True)
        lathe([(0, -0.05), (0.085, -0.05), (0.105, 0.0), (0.085, 0.05), (0, 0.05)], silver())
        bone = paint("ece0c4", rough=0.4, mottle=0.18, grain=5, stretch=(4, 0.6, 4), coat=0.3)
        lathe([(0, -0.44), (0.085, -0.43), (0.082, -0.32), (0.066, -0.20), (0.074, -0.05), (0, -0.05)], bone)
        lathe([(0, -0.55), (0.06, -0.54), (0.10, -0.48), (0.092, -0.42), (0, -0.41)], silver())
        for i, y in enumerate((-0.33, -0.22, -0.11)):
            ball((0, y, 0.072), 0.022, gem("4f86c6"))


# --- Sticks --------------------------------------------------------------------------

def shillelagh():
    def shape(p):
        bark = limb(p, (-0.80, -0.82, 0), (-0.1, -0.06, 0.02), 0.070, 0.090)
        bark = blend(bark, limb(p, (-0.1, -0.06, 0.02), (0.44, 0.46, 0), 0.090, 0.115), 0.05)
        for x, y, z, r in ((0.58, 0.60, 0, 0.23), (0.72, 0.50, 0.08, 0.14), (0.50, 0.76, 0.06, 0.14), (0.68, 0.74, -0.02, 0.15)):
            bark = blend(bark, blob(p, (x, y, z), (r, r, r)), 0.06)
        for t, side in ((0.12, 1), (0.28, -1), (0.42, 1), (0.55, -1), (0.70, 1)):
            x = -0.8 + 1.35 * t
            bark = blend(bark, limb(p, (x, x, 0.05), (x - side * 0.09, x + side * 0.09, 0.08), 0.045, 0.026), 0.05)
        return bark
    sculpt(shape, paint("5a3322", rough=0.42, mottle=0.5, grain=7, bump=0.5, wear=0.9, coat=0.3))
    with aslant((-0.52, -0.53, 0)):
        lathe([(0.095, -0.13), (0.102, -0.13), (0.108, 0.13), (0.09, 0.13)], hide("a06a38"))
        for y in (-0.10, 0.10):
            hoop((0, y, 0), 0.10, 0.018, hide("6b3a20"), (90, 0, 0))


def boathook():
    with aslant((0, 0, 0)):
        lathe([(0, -1.30), (0.068, -1.29), (0.072, 0.35), (0, 0.36)], wood("a57a48"))
        dark = iron("77787a")
        lathe([(0.075, 0.12), (0.092, 0.12), (0.092, 0.42), (0.060, 0.52), (0, 0.52)], dark)
        lathe([(0.055, 0.45), (0.050, 0.90), (0.03, 1.05), (0, 1.20)], dark)
        tube(curve([(0, 0.52), (0.12, 0.70), (0.31, 0.76), (0.44, 0.62), (0.43, 0.40), (0.36, 0.27)]), [0.055, 0.058, 0.055, 0.050, 0.035, 0.006], dark)
        for y in (0.19, 0.32):
            ball((0.0, y, 0.09), 0.022, steel())


def charcoal_rake():
    with aslant((-0.10, -0.10, 0)):
        lathe([(0, -1.25), (0.066, -1.24), (0.070, 0.42), (0, 0.43)], wood("9a7448"))
        black = paint("2c2320", rough=0.85, mottle=0.5, grain=7, bump=0.5)
        lathe([(0.071, 0.30), (0.073, 0.36), (0.070, 1.02), (0, 1.03)], black)
        box((1.24, 0.15, 0.15), (0, 1.00, 0), black, 0.03)
        for side in (-1, 1):
            tube([(0, 0.52, 0.02), (side * 0.36, 0.96, 0.02)], 0.030, black)
        for i in range(6):
            x = -0.53 + i * 0.212
            tube(curve([(x, 0.96, 0.05), (x, 0.80, 0.16), (x, 0.62, 0.16), (x, 0.50, 0.10)]), [0.046, 0.044, 0.034, 0.012], black)
        # Something in the grain hasn't noticed that the fire is over.
        for x, y in ((-0.30, 1.03), (0.12, 0.99), (0.42, 1.03)):
            ball((x, y, 0.070), 0.030, light("ff7a26", 1.6))


def eel_spear():
    """After one of the 15th century in the London Museum: seven flat blades and a riveted band."""
    with placed((0.02, 0.02, 0), (0, 0, -45), 0.86):
        lathe([(0, -1.40), (0.060, -1.39), (0.064, -0.42), (0, -0.41)], wood("a57a48"))
        dark, worn = iron("6f6c69"), iron("8b8a88")
        lathe([(0.066, -0.56), (0.088, -0.56), (0.060, -0.10), (0, -0.09)], dark)
        plate([(-0.055, -0.14), (0.055, -0.14), (0.055, 0.32), (-0.055, 0.32)], -0.03, 0.045, dark)
        for i, (x, y, root) in enumerate(((0, 0.93, 0), (0.185, 1.00, 0.155), (0.375, 0.99, 0.310), (0.565, 0.94, 0.460))):
            for side in (-1, 1) if i else (1,):
                point, foot = Vector((x * side, y, 0)), Vector((root * side, 0.28, 0))
                along = (point - foot).normalized()
                over = Vector((along.y, -along.x, 0)) * 0.066
                shoulder = point.lerp(foot, 0.17)
                plate([tuple(q)[:2] for q in (foot - over * 0.9, foot + over * 0.9, shoulder + over, point, shoulder - over)], -0.02, 0.02, worn)
                if i:
                    low = (0.10, -0.02, -0.14)[i - 1]
                    turns = np.linspace(0, pi / 2, 14)
                    line = [(side * root * cos(t), 0.28 - (0.28 - low) * sin(t)) for t in turns]
                    rim = [(side * cos(t) * 0.044, -sin(t) * 0.044) for t in turns]
                    outline = [(a + c, b + d) for (a, b), (c, d) in zip(line, rim)] + [(a - c, b - d) for (a, b), (c, d) in reversed(list(zip(line, rim)))]
                    plate(outline[::side], -0.018, 0.018, dark, 0.006)
        plate([(-0.54, 0.22), (0.54, 0.22), (0.56, 0.35), (-0.56, 0.35)], -0.04, 0.055, dark)
        for x in (-0.46, -0.31, -0.155, 0, 0.155, 0.31, 0.46):
            ball((x, 0.285, 0.055), 0.027, steel())
        for y in (0.13, 0.0, -0.10):
            ball((0, y, 0.048), 0.024, steel())


def leaf(at, turn, long, green):
    outline = [(0, 0), (0.16, 0.22), (0.20, 0.5), (0.13, 0.8), (0, 1), (-0.13, 0.8), (-0.20, 0.5), (-0.16, 0.22)]
    with placed(at, (0, 0, turn), long):
        points = [(0, y, 0.10 * sin(y * pi) - 0.03) for y in (0, 0.25, 0.5, 0.75, 1.0)]
        rim = [(x, y, 0.16 * sin(y * pi)) for x, y in outline]
        mesh(points + rim, [(0, 6, 1), (1, 6, 7, 2), (2, 7, 8, 3), (3, 8, 9, 4), (0, 1, 12), (1, 2, 11, 12), (2, 3, 10, 11), (3, 4, 9, 10)], green)


def rowan_staff():
    with placed((-0.09, -0.09, 0), size=0.86):
        bark = wood("8f7a60")
        tube(curve([(-0.86, -0.88), (-0.45, -0.42, 0.02), (-0.08, -0.08), (0.24, 0.26, 0.02), (0.52, 0.50)]), [0.075, 0.07, 0.068, 0.055, 0.035], bark)
        greens = [paint(c, rough=0.55, mottle=0.25, dirt=0.6, bump=0.1) for c in ("6f9a3c", "8bb04a", "557f34")]
        for n, (x, y, turn, long) in enumerate([(0.10, 0.12, 48, 0.62), (0.20, 0.18, -112, 0.60), (0.42, 0.42, 22, 0.52), (0.44, 0.42, -78, 0.50), (0.50, 0.50, -34, 0.50)]):
            a = (turn + 90) * pi / 180
            way = Vector((cos(a), sin(a), 0))
            root = Vector((x, y, 0.03))
            tube([root, root + way * long * 0.8], 0.014, bark, sides=8)
            for k in range(4):
                at = root + way * long * (0.22 + 0.2 * k)
                for side in (-1, 1):
                    leaf(at, turn + side * 58, 0.25 - 0.018 * k, greens[(n + k + (side > 0)) % 3])
            leaf(root + way * long * 0.78, turn, 0.24, greens[n % 3])
        red = paint("d8361c", rough=0.22, mottle=0.2, dirt=0.5, bump=0, coat=0.8)
        for x, y, z in ((0.30, 0.26, 0.20), (0.41, 0.24, 0.17), (0.35, 0.15, 0.19), (0.24, 0.16, 0.18), (0.46, 0.34, 0.17), (0.32, 0.36, 0.17), (0.20, 0.27, 0.15), (0.45, 0.14, 0.14)):
            ball((x, y, z), 0.070, red)


def seeing_staff():
    with aslant((0, 0, 0)):
        lathe([(0, -1.30), (0.066, -1.29), (0.070, 0.12), (0, 0.13)], wood("5b3c28"))
        for y, r in ((0.08, 0.10), (-0.62, 0.085)):
            lathe([(0.06, y - 0.06), (r, y - 0.05), (r * 1.15, y), (r, y + 0.05), (0.05, y + 0.06)], brass())
        for i in range(6):
            a = i * pi / 3 + 0.3
            tube(curve([(0.05 * cos(a), 0.12, 0.05 * sin(a)), (0.21 * cos(a), 0.33, 0.21 * sin(a)), (0.05 * cos(a), 0.55, 0.05 * sin(a))]), 0.026, iron("55504c"))
        ball((0, 0.33, 0), 0.135, gem("2f9c8c"))
        lathe([(0.05, 0.50), (0.12, 0.52), (0.12, 0.58), (0.06, 0.60)], brass())
        ball((0, 0.75, 0), 0.205, brass())
        for x, y, stone in ((0, 0.75, "c23a2a"), (-0.13, 0.80, "3c78b8"), (0.13, 0.80, "3c78b8"), (0.0, 0.89, "5a9c4a"), (0, 0.60, "5a9c4a")):
            z = (0.205 ** 2 - x ** 2 - (y - 0.75) ** 2) ** 0.5
            hoop((x, y, z), 0.045, 0.012, gold(), sides=8)
            ball((x, y, z), 0.042, gem(stone))


def black_mirror():
    with placed((-0.02, 0.0, 0), (0, 0, -38)):
        frame = silver()
        with placed((0, 0.28, 0), (90, 0, 0)):
            lathe([(0, -0.05), (0.50, -0.05), (0.56, 0), (0.55, 0.05), (0.50, 0.08), (0.46, 0.06), (0.45, 0.02), (0, 0.02)], frame)
            lathe([(0.452, 0.02), (0.43, 0.035), (0, 0.045)], paint("0b0912", rough=0.05, mottle=0.3, dirt=0, bump=0, coat=1))
        for i in range(24):
            a = i * pi / 12
            ball((0.505 * cos(a), 0.28 + 0.505 * sin(a), 0.075), 0.027, frame)
        grip(-0.88, -0.28, 0.062, frame, steel("7d838a"), 6)
        ball((0, -0.92, 0), 0.085, frame)
    # Something looks back.
    for x in (0.05, 0.31):
        with placed((x, 0.24, 0.07), (0, 0, 8 if x < 0.1 else -8)):
            plate([(0.095 * cos(a), 0.034 * sin(a) + 0.018 * cos(a) ** 2) for a in np.linspace(0, 2 * pi, 24, endpoint=False)], 0, 0.004, light("b69cf0", 1.0), 0)
            plate([(0.015 * cos(a), 0.034 * sin(a) + 0.006) for a in np.linspace(0, 2 * pi, 16, endpoint=False)], 0.004, 0.008, paint("0b0912", bump=0), 0)


# --- For the other hand ------------------------------------------------------------------

def buckler():
    with placed((0, 0, 0), (0, 0, 0)), placed(turn=(76, 0, 0)), placed(turn=(0, 0, -16)):
        lathe([(0, -0.02), (0.78, -0.10), (0.84, -0.08), (0.84, -0.02), (0.78, 0.0), (0.74, -0.03), (0.40, 0.04), (0.34, 0.05)], steel("9aa1a8", 0.38))
        lathe([(0.36, 0.03), (0.35, 0.09), (0.31, 0.11), (0.29, 0.20), (0.20, 0.32), (0.08, 0.38), (0.04, 0.45), (0, 0.47)], steel("b4bcc4"))
        hoop((0, 0.02, 0), 0.56, 0.024, brass(), (90, 0, 0), steps=64)
        for i in range(12):
            a = i * pi / 6
            ball((0.80 * cos(a), -0.01, 0.80 * sin(a)), 0.042, brass())
            if i % 2:
                ball((0.33 * cos(a), 0.10, 0.33 * sin(a)), 0.026, brass())


def chain(points, metal, size=0.075, thick=0.021):
    """Links laid along a line, every other one on edge."""
    line = [Vector(p) for p in points]
    along = np.concatenate([[0], np.cumsum([(b - a).length for a, b in zip(line, line[1:])])])
    for i in range(int(along[-1] / (size * 1.35)) + 1):
        d = i * size * 1.35
        at = Vector([np.interp(d, along, [p[k] for p in line]) for k in range(3)])
        ahead = Vector([np.interp(d + 0.02, along, [p[k] for p in line]) for k in range(3)]) - Vector([np.interp(d - 0.02, along, [p[k] for p in line]) for k in range(3)])
        with placed(at, (0, 0, 180 / pi * np.arctan2(ahead.y, ahead.x))), placed(turn=(70 if i % 2 else 12, 0, 0)):
            tube([(x * 1.35, y, 0) for x, y, _ in arc(size * 0.72, 0, 345, steps=24)], thick, metal, closed=True, sides=10)


def chained_book():
    with placed((0.0, 0.0, 0), (-24, 28, 7)):
        red = paint("8a2f26", rough=0.5, mottle=0.3, grain=6, bump=0.35, wear=0.3)
        box((1.12, 1.42, 0.06), (0, 0, 0.19), red, 0.025)
        box((1.12, 1.42, 0.06), (0, 0, -0.19), red, 0.025)
        with placed((-0.55, 0, 0)):
            tube([(0, -0.71), (0, 0.71)], 0.20, red, flat=1.0)
        box((1.06, 1.32, 0.33), (0, 0, 0), paint("e6d5a8", rough=0.85, mottle=0.2, grain=5, stretch=(0.5, 0.5, 40), bump=0.4), 0.01)
        for y in (-0.42, 0, 0.42):
            hoop((-0.55, y, 0), 0.205, 0.028, red, (90, 0, 0))
        for x in (-0.36, 0.50):
            for y in (-0.65, 0.65):
                sx, sy = np.sign(x - 0.07), np.sign(y)
                plate([(x + sx * 0.07, y + sy * 0.07), (x - sx * 0.20, y + sy * 0.07), (x + sx * 0.07, y - sy * 0.20)][::int(sx * sy)], 0.215, 0.245, brass(), 0.01)
        hoop((0.07, 0.0, 0.225), 0.24, 0.024, brass())
        # An eye, shut for now.
        tube(curve([(-0.08, 0.02, 0.23), (0.07, -0.06, 0.24), (0.22, 0.02, 0.23)]), 0.022, brass())
        for x, dx in ((-0.02, -0.03), (0.07, 0), (0.16, 0.03)):
            tube([(x, -0.05, 0.235), (x + dx, -0.13, 0.235)], 0.015, brass(), sides=8)
        chain(curve([(-0.72, 0.44, 0.24), (-0.2, 0.30, 0.31), (0.25, 0.33, 0.31), (0.60, 0.42, 0.25)]), iron("8a8c90"), 0.095, 0.027)
        chain(curve([(-0.72, -0.30, 0.24), (-0.2, -0.40, 0.31), (0.25, -0.38, 0.31), (0.60, -0.28, 0.25)]), iron("8a8c90"), 0.095, 0.027)


def unchained_book():
    """The novice's book, fallen open. The chain still has a piece of the library desk on it."""
    with placed((0.0, 0.10, 0), (-38, 0, -8)):
        black, vellum, letters = paint("4a231c", rough=0.5, mottle=0.35, grain=6, bump=0.35, wear=0.4), paint("e2d2a6", rough=0.85, mottle=0.25, bump=0.2), paint("2a1c24", bump=0)
        for side in (-1, 1):
            with placed((0, 0, 0), (0, side * -11, 0)):
                box((0.84, 1.16, 0.06), (side * 0.44, 0, 0), black, 0.02)
                box((0.77, 1.06, 0.15), (side * 0.405, 0, 0.10), vellum, 0.03)
                for row in range(8):
                    if side == 1 and row in (2, 3, 4):
                        continue
                    box((0.56, 0.030, 0.006), (side * 0.42, 0.40 - 0.112 * row, 0.180), letters, 0.002)
                for y in (-0.55, 0.55):
                    box((0.17, 0.15, 0.09), (side * 0.80, y, 0.0), brass(), 0.02)
                if side == 1:
                    # The page nobody wants, looking up.
                    plate([(0.42 + 0.21 * cos(a), 0.06 + 0.12 * sin(a)) for a in np.linspace(0, 2 * pi, 28, endpoint=False)], 0.178, 0.186, light("8d5fd0", 0.9), 0)
                    plate([(0.42 + 0.045 * cos(a), 0.06 + 0.115 * sin(a)) for a in np.linspace(0, 2 * pi, 20, endpoint=False)], 0.186, 0.194, letters, 0)
        tube(curve([(0.02, 0.56, 0.16), (0.01, 0.0, 0.17), (0.0, -0.56, 0.16), (0.05, -0.80, 0.02)]), 0.024, paint("7a4aa8", rough=0.5))
    chain(curve([(-0.76, -0.34, 0.10), (-0.70, -0.62, 0.16), (-0.36, -0.80, 0.18), (0.10, -0.84, 0.18), (0.46, -0.78, 0.18)]), iron("8a8c90"), 0.10, 0.029)
    with placed((0.62, -0.76, 0.12), (0, 0, 14)):
        plate([(-0.14, -0.12), (0.10, -0.11), (0.30, -0.02), (0.16, 0.00), (0.26, 0.08), (0.05, 0.12), (-0.14, 0.11)], -0.06, 0.06, wood("8a6038"), 0.012)


def twrch_comb():
    """A king's comb, worn between a boar's ears for so long that bristles have stuck in it."""
    metal = gold("e8b03c")
    with aslant((0, 0, 0), -14):
        box((1.30, 0.20, 0.13), (0, 0.10, 0), metal)
        for i in range(15):
            x = -0.60 + i * 0.0857
            thick = 0.052 if i in (0, 14) else 0.030
            tube([(x, 0.02, 0), (x, -0.45, 0), (x, -0.74, 0)], [thick, thick, 0.008], metal, sides=10)
        # Two boars' tusks meet over the back of it, round a garnet.
        for side in (-1, 1):
            tube(curve([(side * 0.62, 0.18, 0), (side * 0.60, 0.46, 0.03), (side * 0.36, 0.66, 0.04), (side * 0.12, 0.62, 0.05)]), [0.085, 0.075, 0.055, 0.012], paint("e6d8b4", rough=0.35, mottle=0.25, bump=0.08))
            hoop((side * 0.615, 0.25, 0), 0.090, 0.024, gold("a8741c"), (90, 0, 0))
        ball((0, 0.40, 0.04), 0.15, gem("a01424"), (1, 1, 0.7))
        hoop((0, 0.40, 0.03), 0.155, 0.032, metal)
        for x in (-0.42, -0.21, 0, 0.21, 0.42):
            ball((x, 0.10, 0.075), 0.045, gem("2a6a58") if x else gem("a01424"))
        for x, lean in ((-0.31, 0.10), (0.12, -0.08), (0.38, 0.07)):
            tube(curve([(x, 0.04, 0.06), (x + lean, -0.40, 0.10), (x + lean * 0.4, -0.92, 0.04)]), [0.012, 0.010, 0.003], paint("2c221c", rough=0.7), sides=6)


def kelpie_bridle():
    wet = paint("1f4a48", rough=0.25, mottle=0.4, grain=6, bump=0.2, wear=0.6, coat=0.8)
    strap = dict(flat=0.28, face=(0, 0, 1))
    tube(curve([(-0.42, -0.10, 0.02), (-0.50, 0.35, 0), (-0.32, 0.76, -0.06), (0, 0.90, -0.1), (0.32, 0.76, -0.06), (0.50, 0.35, 0), (0.42, -0.10, 0.02)]), 0.070, wet, **strap)
    tube(curve([(-0.49, 0.42, 0.03), (0, 0.32, 0.20), (0.49, 0.42, 0.03)]), 0.066, wet, **strap)
    tube(curve([(-0.45, 0.02, 0.03), (0, -0.08, 0.22), (0.45, 0.02, 0.03)]), 0.066, wet, **strap)
    tube(curve([(0, 0.32, 0.21), (0, 0.10, 0.26), (0, -0.08, 0.23)]), 0.050, wet, **strap)
    tube(curve([(-0.45, -0.34, 0.0), (-0.40, -0.66, 0.05), (0, -0.90, 0.06), (0.40, -0.66, 0.05), (0.45, -0.34, 0.0)]), 0.050, wet, **strap)
    for x in (-0.44, 0.44):
        hoop((x, -0.22, 0.05), 0.135, 0.034, silver())
        wheel((x * 1.1, 0.41, 0.06), 0.085, 0.03, silver())
        ball((x * 1.1, 0.41, 0.10), 0.04, gem("38b0a0"))
    tube(curve([(-0.34, -0.22, 0.05), (-0.12, -0.26, 0.10), (0, -0.23, 0.12), (0.12, -0.26, 0.10), (0.34, -0.22, 0.05)]), [0.04, 0.05, 0.03, 0.05, 0.04], silver())
    wheel((0, 0.31, 0.24), 0.10, 0.03, silver())
    ball((0, 0.31, 0.28), 0.05, gem("38b0a0"))


# --- Worn on the body -----------------------------------------------------------------------

def garment(sleeve=0.62, hem=-0.86, flare=0.50, open_=0.0, waist=0.36):
    """Laid out as a tailor would hang it. `open_` parts the front below the neck."""
    def shape(p):
        q = p.copy()
        q[..., 0] = np.abs(p[..., 0])
        body = limb(q, (0.16, 0.50, 0), (0.12, 0.05, 0), 0.30, waist - 0.12, 0.62)
        body = blend(body, limb(q, (0.06, 0.02, 0), (flare - 0.36, hem + 0.06, 0), waist - 0.06, 0.36, 0.55), 0.10)
        elbow = (0.42 + 0.34 * sleeve, 0.52 - 0.62 * sleeve, 0.04)
        arm = limb(q, (0.38, 0.56, 0), elbow, 0.205, 0.165, 0.85)
        body = blend(body, arm, 0.05)
        # Folds hang from the waist.
        fold = 0.020 * np.sin(q[..., 0] * 26) * np.clip((-q[..., 1] - 0.0) * 2, 0, 1)
        body = body - fold
        body = np.maximum(body, hem - p[..., 1])
        # The cuff is cut square, and the sleeve is hollow.
        way = np.array(elbow) - np.array((0.38, 0.56, 0))
        way = way / np.linalg.norm(way)
        cut = (q - np.array(elbow)) @ way
        body = np.where(q[..., 0] > 0.42, np.maximum(body, cut), body)
        neck = blob(p, (0, 0.90, 0.10), (0.20, 0.24, 0.40))
        body = carve(body, neck, 0.03)
        if open_:
            gap = np.abs(p[..., 0]) - open_ * np.clip((0.55 - p[..., 1]) * 1.1, 0.0, 1.0)
            body = np.maximum(body, -np.maximum(gap, 0.06 - p[..., 2]))
        return body
    return shape


def along(shape, spots, radius, paint_, lift=0.0, **more):
    found = [f for f in front_of(shape, spots) if f]
    if len(found) > 2:
        tube([p + n * lift for p, n in found], radius, paint_, **more)


def neckline(shape, radius, paint_, lift=0.0):
    along(shape, [(0.215 * cos(a), 0.86 + 0.265 * sin(a)) for a in np.linspace(pi * 1.08, pi * 1.92, 40)], radius, paint_, lift)


def buff_coat():
    shape = garment(0.80, -0.88, 0.62)
    sculpt(shape, paint("cf9445", rough=0.62, mottle=0.28, grain=5, bump=0.25, wear=0.5))
    dark, line = hide("7a4a24"), [(0.0, y) for y in np.linspace(0.60, -0.85, 60)]
    along(shape, line, 0.022, dark)
    for y in np.linspace(0.50, -0.02, 6):
        for x in (-0.075, 0.075):
            for p, n in filter(None, front_of(shape, [(x, y)])):
                ball(p, 0.030, brass())
        along(shape, [(x, y) for x in np.linspace(-0.075, 0.075, 8)], 0.012, dark)
    along(shape, [(x, -0.06 - 0.02 * cos(x * 4)) for x in np.linspace(-0.40, 0.40, 50)], 0.060, dark, flat=0.45, face=(0, 0, 1))
    for p, n in filter(None, front_of(shape, [(0.0, -0.08)])):
        with placed(p + n * 0.04):
            box((0.15, 0.15, 0.03), (0, 0, 0), brass(), 0.012)
            box((0.08, 0.08, 0.035), (0, 0, 0), dark, 0.005)
    neckline(shape, 0.045, dark)


def warded_coat():
    shape = garment(0.86, -0.90, 0.70, open_=0.30)
    sculpt(shape, cloth("2f3a66"))
    # Behind the opening, the lining and the names in it.
    lining = [(-0.30, -0.86), (0.30, -0.86), (0.20, 0.10), (0.08, 0.62), (-0.08, 0.62), (-0.20, 0.10)]
    plate(lining, 0.05, 0.075, cloth("8a2b30"), 0.005)
    thread = paint("f0c860", rough=0.35, metal=0.3, mottle=0.1, bump=0, dirt=0.3, glow=0.5)
    for i, (left, right) in enumerate([("a", "s"), ("th", "o"), ("r", "z"), ("m", "f")]):
        y, x = 0.10 - i * 0.225, 0.045 + i * 0.030
        rune(left, (-x - 0.03, y, 0.09), 0.16, thread, 0.013)
        rune(right, (x + 0.03, y, 0.09), 0.16, thread, 0.013)
    for side in (-1, 1):
        edge = [(side * (0.012 + 0.30 * np.clip((0.55 - y) * 1.1, 0, 1)), y) for y in np.linspace(0.56, -0.88, 50)]
        along(shape, edge, 0.026, thread)
        along(shape, [(side * x, -0.86) for x in np.linspace(0.34, 0.66, 24)], 0.024, thread)
        for y in (0.40, 0.22):
            for p, n in filter(None, front_of(shape, [(side * (0.09 + 0.33 * (0.55 - y)), y)])):
                ball(p, 0.030, thread)
    neckline(shape, 0.055, cloth("4a5690"))


def rings(shape, metal_at, across=0.092, size=0.050, thick=0.0145):
    """Mail big enough to see: each row leans the other way."""
    spots = [((i + 0.5 * (row % 2)) * across, 0.95 - row * across * 0.70) for row in range(32) for i in range(-11, 12)]
    for (x, y), found in zip(spots, front_of(shape, spots)):
        if found and found[1].z > 0.12:
            row = round((0.95 - y) / (across * 0.70))
            with on_surface(*found), placed(turn=(0, 24 if row % 2 else -24, 0)):
                hoop((0, 0, 0.012), size, thick, metal_at(x, y), sides=6, steps=14)


def mail_shirt():
    shape = garment(0.52, -0.78, 0.50)
    sculpt(shape, paint("3d3b3c", rough=0.8, mottle=0.2))
    metal = steel("c0c6cc", 0.28)
    rings(shape, lambda x, y: metal)
    neckline(shape, 0.050, hide("7a4a28"))


def warded_mail():
    shape = garment(0.52, -0.78, 0.50)
    sculpt(shape, paint("262c40", rough=0.8, mottle=0.2))
    metal, word, trim = steel("93a5c4", 0.28), light("7fe0ff", 1.6), gold()
    rng = np.random.default_rng(4)
    rings(shape, lambda x, y: trim if y < -0.66 else word if rng.random() < 0.09 else metal)
    neckline(shape, 0.055, gold())


def lindworm_coat():
    shape = garment(0.52, -0.80, 0.54)
    sculpt(shape, paint("16201a", rough=0.3, mottle=0.3, coat=0.5))
    greens = [paint(c, rough=0.22, mottle=0.35, grain=4, bump=0.2, dirt=0.7, coat=0.9) for c in ("3c6b45", "4c7f4a", "2f5a48")]
    belly = paint("b5a45c", rough=0.3, mottle=0.3, grain=4, dirt=0.7, coat=0.7)
    across, rng = 0.135, np.random.default_rng(2)
    spots = [((i + 0.5 * (row % 2)) * across, 0.86 - row * across * 0.62) for row in range(24) for i in range(-8, 9)]
    outline = [(-0.5, 0.45), (0.5, 0.45), (0.52, 0.0), (0.32, -0.42), (0, -0.68), (-0.32, -0.42), (-0.52, 0.0)]
    for (x, y), found in zip(spots, front_of(shape, spots)):
        if found and found[1].z > 0.10:
            with on_surface(*found), placed((0, 0, 0.022), (-16, 0, 0), across * 1.12):
                points = [(0, 0, 0.18)] + [(a, b, 0.0) for a, b in outline]
                mesh(points, [(0, 1 + (k + 1) % 7, 1 + k) for k in range(7)], belly if abs(x) < 0.09 and y < 0.62 else greens[rng.integers(3)], smooth=False)
    neckline(shape, 0.055, paint("2a1d18", rough=0.4, coat=0.5), 0.03)


# --- Boots -----------------------------------------------------------------------------------

def boot(tall, wide=0.17, toe=0.40):
    """Seen from the side, with the toe to the right."""
    def shape(p):
        leg = limb(p, (0, -0.52, 0), (-0.03, tall, 0), wide * 0.92, wide * 1.22, 0.95)
        foot = limb(p, (0.0, -0.66, 0), (toe, -0.72, 0), 0.165, 0.125, 0.95)
        whole = blend(leg, foot, 0.12)
        for y, side in ((-0.42, 1), (-0.30, -1), (-0.18, 1)):
            whole = whole + 0.016 * np.exp(-(((p[..., 1] - y - side * p[..., 0] * 0.4) / 0.022) ** 2)) * (p[..., 1] > -0.55)
        whole = np.maximum(whole, -0.80 - p[..., 1])
        whole = np.maximum(whole, p[..., 1] - tall)
        return carve(whole, limb(p, (-0.03, tall - 0.25, 0), (-0.03, tall + 0.3, 0), wide * 0.95, wide * 1.12, 0.95), 0.015)
    return shape


def sole(paint_, toe=0.40, heel=0.10):
    plate([(-0.17, -0.90), (0.02, -0.90), (0.05, -0.845), (toe + 0.12, -0.845), (toe + 0.15, -0.79), (toe + 0.10, -0.765), (-0.17, -0.765)], -0.15, 0.15, paint_, 0.02)


def pair(make):
    """The far one is behind, to the left."""
    with placed((-0.36, 0.10, -0.45), (6, -14, 0), 0.95):
        make()
    with placed((0.16, -0.02, 0.20), (8, -20, 0)):
        make()


def riding_boots():
    def one():
        shape = boot(0.62)
        sculpt(shape, hide("8a5228", 0.42), (-0.4, -0.95, -0.35), (0.7, 1.0, 0.35))
        lathe([(0.205, 0.42), (0.245, 0.40), (0.262, 0.62), (0.235, 0.80), (0.215, 0.80), (0.21, 0.6)], hide("c08a50"))
        sole(hide("3c2417"))
        tube(curve([(-0.17, -0.55, 0.05), (0.0, -0.56, 0.19), (0.17, -0.52, 0.10)]), 0.036, hide("4a2c1a"), flat=0.5, face=(0, 0, 1))
        ball((0.02, -0.56, 0.20), 0.045, brass())
        tube([(-0.17, -0.58, 0), (-0.30, -0.56, 0)], 0.022, brass())
        for a in range(0, 180, 45):
            with placed((-0.33, -0.555, 0), (0, 0, a)):
                tube([(-0.075, 0), (0, 0), (0.075, 0)], [0.002, 0.022, 0.002], brass(), sides=8)
    pair(one)


def redcap_boots():
    metal = iron("6f6d70")
    def one():
        shape = boot(0.36, 0.195, 0.42)
        sculpt(shape, paint("8c1a16", rough=0.25, mottle=0.5, grain=4, bump=0.3, wear=0.4, coat=0.9), (-0.4, -0.95, -0.35), (0.75, 0.6, 0.35))
        # Iron over the toe, up the shin and underneath.
        sculpt(lambda p: np.maximum(shape(p) - 0.028, 0.27 - p[..., 0] - 0.25 * (p[..., 1] + 0.7)), metal, (0.1, -0.95, -0.35), (0.75, -0.4, 0.35))
        sole(metal, 0.44)
        for y in (0.28, 0.02, -0.24):
            loop = [((0.262 - 0.03 * (0.28 - y)) * cos(a), y + 0.02 * sin(a), (0.25 - 0.03 * (0.28 - y)) * sin(a)) for a in np.linspace(0, 2 * pi, 40, endpoint=False)]
            tube(loop, 0.040, metal, closed=True, flat=0.5, face=[(p[0], 0, p[2]) for p in loop])
            ball((0.05, y + 0.02, 0.27), 0.034, steel())
        for x in (0.10, 0.26, 0.42):
            tube([(x, -0.89), (x, -0.97)], [0.035, 0.012], metal, sides=8)
    with placed((-0.02, 0.24, 0), size=1.18):
        pair(one)


# --- Rings and what hangs from the neck ------------------------------------------------------------

def band(radius, wide, thick, metal, steps=96):
    lathe([(radius - thick, -wide), (radius + thick * 0.6, -wide), (radius + thick, 0), (radius + thick * 0.6, wide), (radius - thick, wide), (radius - thick, -wide)], metal, steps)


def silver_ring():
    with placed((0, -0.16, 0), (62, 0, 0)), placed(turn=(0, 0, 0)):
        band(0.60, 0.12, 0.055, silver())
        for i in range(-7, 8):
            a = (90 + i * 13) * pi / 180
            ball((0.655 * cos(a), 0, 0.655 * sin(a)), 0.030, steel("7d838a"))
    lathe_at = (0, 0.42, 0.42)
    with placed(lathe_at, (62, 0, 0)):
        lathe([(0.10, -0.24), (0.26, -0.08), (0.30, 0.04), (0.26, 0.08), (0, 0.08)], silver())
    ball((0, 0.46, 0.50), 0.235, gem("3f7fc4"), (1, 0.85, 0.7))
    for a in range(45, 405, 90):
        ball((0.23 * cos(a * pi / 180), 0.45 + 0.20 * sin(a * pi / 180), 0.62), 0.045, silver())


def andvaranaut():
    """A dragon biting its own tail, with somebody's fortune in its mouth."""
    metal = gold("efac2e")
    line = arc(0.60, 118, 422, (0, -0.10, 0), 120)
    tube(line, [0.05, 0.085, 0.115, 0.125, 0.130, 0.130, 0.125, 0.125, 0.13], metal)
    for i, p in enumerate(line[6:-6:5]):
        out = (p - Vector((0, -0.10, 0))).normalized()
        turn = 180 / pi * np.arctan2(out.y, out.x)
        with placed(p, (0, 0, turn)):
            tube(arc(0.128, -78, 78, steps=12), 0.020, gold("a8741c"), sides=8)
            with placed(turn=(90, 0, 0)):
                tube(arc(0.130, 0, 180, steps=14), 0.018, gold("a8741c"), sides=8)
    def head(p):
        h = blob(p, (0.28, 0.46, 0.05), (0.19, 0.17, 0.16))
        h = blend(h, limb(p, (0.24, 0.48, 0.05), (0.02, 0.60, 0.05), 0.13, 0.075), 0.06)
        return blend(h, limb(p, (0.33, 0.55, 0.05), (0.52, 0.72, 0.0), 0.06, 0.015), 0.04)
    sculpt(head, metal, (-0.2, 0.2, -0.3), (0.7, 0.95, 0.4))
    ball((0.20, 0.53, 0.18), 0.040, gem("c21a1a"))
    ball((-0.16, 0.58, 0.08), 0.20, gem("d01c22"), (1, 1, 0.8))
    for a in (40, 130, 220, 310):
        tube(curve([(-0.16 + 0.20 * cos(a * pi / 180), 0.58 + 0.20 * sin(a * pi / 180), 0.02), (-0.16 + 0.15 * cos(a * pi / 180), 0.58 + 0.15 * sin(a * pi / 180), 0.20)]), [0.04, 0.02], metal)


def cord(points, colour="6b4428", radius=0.030):
    tube(curve(points), radius, hide(colour))


def hagstone():
    cord([(-0.62, 0.95, -0.1), (-0.40, 0.60, -0.05), (-0.10, 0.28, 0.24), (0.02, 0.10, 0.10)])
    cord([(0.58, 0.95, -0.1), (0.36, 0.60, -0.05), (0.10, 0.30, 0.24), (0.0, 0.10, 0.10)])
    def shape(p):
        stone = blend(blob(p, (-0.06, -0.24, 0), (0.62, 0.56, 0.26)), blob(p, (0.18, -0.08, 0), (0.50, 0.46, 0.24)), 0.2)
        stone = carve(stone, limb(p, (0.02, -0.04, -1), (-0.02, -0.02, 1), 0.17, 0.19), 0.10)
        return carve(stone, blob(p, (-0.38, -0.44, 0.26), (0.08, 0.07, 0.08)), 0.05)
    sculpt(shape, paint("a7a294", rough=0.7, mottle=0.35, grain=5, bump=0.45, wear=0.3))
    band_ = paint("e4dfd0", rough=0.7, mottle=0.2)
    along(shape, [(x, -0.52 + 0.10 * sin(x * 3)) for x in np.linspace(-0.58, 0.60, 60)], 0.026, band_, flat=0.4, face=(0, 0, 1))


def cage(metal, radius, thick, bars=8):
    for i in range(bars // 2):
        with placed(turn=(0, i * 360 / bars + 12, 0)):
            tube(arc(radius, 0, 356, steps=72), thick, metal, closed=True)
    hoop((0, 0, 0), radius * 1.01, thick * 1.5, metal, (90, 0, 0), steps=72)


def ember_pomander():
    metal = gold()
    with placed((0, -0.20, 0), (14, 0, 0)):
        rng = np.random.default_rng(3)
        lumps = [(rng.normal(size=3), rng.uniform(0.17, 0.23)) for _ in range(26)]
        def coals(p):
            whole = blob(p, (0, 0, 0), (0.44, 0.44, 0.44))
            for way, r in lumps:
                whole = np.minimum(whole, np.linalg.norm(p - way / np.linalg.norm(way) * 0.34, axis=-1) - r)
            return whole
        sculpt(coals, paint("6a2210", rough=0.9, mottle=0.4, dirt=0.3, glow=0.6, cracks="ff7a18"), (-0.62,) * 3, (0.62,) * 3, 0.02)
        cage(metal, 0.62, 0.032)
        for y in (-0.62, 0.62):
            lathe([(0, y - 0.05), (0.15, y - 0.04), (0.17, y), (0.12, y + 0.05), (0, y + 0.07)], metal)
        for i in range(12):
            a = i * pi / 6
            ball((0.64 * cos(a), 0, 0.64 * sin(a)), 0.045, metal)
        ball((0, -0.71, 0), 0.05, metal)
    hoop((0, 0.56, 0), 0.10, 0.030, metal)
    chain(curve([(-0.60, 0.94, 0), (-0.30, 0.80, 0), (0, 0.62, 0.02)]), metal, 0.085, 0.024)
    chain(curve([(0.60, 0.94, 0), (0.30, 0.80, 0), (0.06, 0.66, 0.02)]), metal, 0.085, 0.024)


def nuckelavee_gall():
    cord([(-0.60, 0.96, -0.1), (-0.34, 0.70, 0), (0, 0.46, 0.02)], "8a3a34", 0.036)
    cord([(0.60, 0.96, -0.1), (0.34, 0.70, 0), (0, 0.46, 0.02)], "8a3a34", 0.036)
    ball((0, -0.16, 0), 0.50, paint("1a1a22", rough=0.10, mottle=0.5, grain=3, bump=0.05, dirt=0, coat=1))
    # Four claws hold it, and something leaks out.
    claw = paint("d8c8a0", rough=0.45, mottle=0.3, bump=0.2)
    for x, z in ((-0.42, 0.22), (0.42, 0.22), (-0.16, 0.44), (0.16, 0.44)):
        tube(curve([(x * 0.25, 0.42, z * 0.3), (x * 0.85, 0.24, z * 0.95), (x * 1.18, -0.08, z * 1.12), (x * 0.95, -0.36, z * 1.05)]), [0.07, 0.065, 0.045, 0.004], claw)
    lathe([(0, 0.34), (0.15, 0.36), (0.17, 0.42), (0.10, 0.50), (0, 0.52)], iron("5a5450"))
    ooze = paint("a3c42c", rough=0.08, mottle=0.25, dirt=0.3, glow=0.35, coat=1)
    def drips(p):
        w = np.minimum(limb(p, (-0.26, -0.44, 0.28), (-0.26, -0.72, 0.28), 0.075, 0.035), limb(p, (0.05, -0.50, 0.33), (0.05, -0.86, 0.33), 0.085, 0.040))
        w = blend(w, limb(p, (0.28, -0.44, 0.25), (0.28, -0.62, 0.25), 0.07, 0.035), 0.02)
        w = blend(w, blob(p, (0.05, -0.86, 0.33), (0.065, 0.08, 0.065)), 0.05)
        w = blend(w, blob(p, (-0.26, -0.72, 0.28), (0.055, 0.06, 0.055)), 0.05)
        return blend(w, np.maximum(np.linalg.norm(p - np.array((0, -0.16, 0)), axis=-1) - 0.515, p[..., 1] + 0.42), 0.07)
    sculpt(drips, ooze, (-0.6, -1.0, -0.6), (0.6, -0.3, 0.6))


def cauldron_shard():
    """A piece of the rim and side of a great bronze bowl."""
    metal = paint("8a7440", metal=0.55, rough=0.42, mottle=0.35, grain=4, bump=0.3, wear=0.6)
    edge = [(-0.80, 0.52), (-0.72, 0.62), (0.70, 0.66), (0.80, 0.52), (0.62, 0.22), (0.70, 0.02), (0.40, -0.20), (0.44, -0.46), (0.12, -0.60), (-0.02, -0.88), (-0.24, -0.56), (-0.46, -0.50), (-0.48, -0.16), (-0.74, 0.10)]
    from matplotlib.path import Path as Outline
    deep = lambda x, y: 0.34 - 0.42 * x * x - 0.30 * (y - 0.1) ** 2
    def shape(p):
        x, y = p[..., 0], p[..., 1]
        flat = np.stack([x[:, :, 0], y[:, :, 0]], -1)
        near = np.full(flat.shape[:2], 9.0)
        for (ax, ay), (bx, by) in zip(edge, edge[1:] + edge[:1]):
            a, d = np.array((ax, ay)), np.array((bx - ax, by - ay))
            t = np.clip(((flat - a) @ d) / (d @ d), 0, 1)
            near = np.minimum(near, np.linalg.norm(flat - a - t[..., None] * d, axis=-1))
        inside = Outline(edge).contains_points(flat.reshape(-1, 2)).reshape(near.shape)
        side = np.where(inside, -near, near)[:, :, None]
        return -blend(-side, -(np.abs(p[..., 2] - deep(x, y)) - 0.065), 0.03)
    with placed((0, 0.08, -0.15), (0, 0, -9)):
        sculpt(shape, metal, (-0.95, -1.0, -0.3), (0.95, 0.8, 0.5))
        lift = lambda pts: [(x, y, deep(x, y) + 0.065) for x, y in pts]
        bright = paint("4fa088", metal=0.3, rough=0.5, mottle=0.4, grain=6, bump=0.3)
        tube(lift([(x, 0.60 + 0.03 * x) for x in np.linspace(-0.74, 0.73, 40)]), 0.075, metal)
        tube(lift([(x, 0.42 + 0.03 * x) for x in np.linspace(-0.76, 0.70, 40)]), 0.022, bright)
        # Three spirals running into one another.
        for turn in (90, 210, 330):
            a = turn * pi / 180
            cx, cy = 0.215 * cos(a), 0.0 + 0.215 * sin(a)
            tube(lift([(cx + (0.02 + 0.155 * t) * cos(a + pi + 9.4 * (1 - t)), cy + (0.02 + 0.155 * t) * sin(a + pi + 9.4 * (1 - t))) for t in np.linspace(0, 1, 60)]), 0.030, bright)
        for x in (-0.62, -0.31, 0, 0.31, 0.60):
            ball(lift([(x, 0.60 + 0.03 * x)])[0][:2] + (deep(x, 0.6) + 0.13,), 0.045, metal)


def hound_collar():
    with placed((0, 0.02, 0), (58, 0, 0)):
        strap = paint("3f5f36", rough=0.5, mottle=0.35, grain=6, bump=0.35, wear=0.5)
        band(0.72, 0.19, 0.045, strap)
        for y in (-0.17, 0.17):
            hoop((0, y, 0), 0.765, 0.022, paint("253a22", rough=0.6), (90, 0, 0), steps=80)
        for i in range(14):
            a = i * 2 * pi / 14 + pi / 14
            if abs(cos(a)) < 0.25 and sin(a) > 0:
                continue
            with placed((0.75 * cos(a), 0, 0.75 * sin(a)), (0, -a * 180 / pi, 0)), placed(turn=(0, 0, -90)):
                lathe([(0.085, 0), (0.075, 0.03), (0.04, 0.10), (0, 0.24)], steel("aab0b6"))
        with placed((0, 0, 0.78)):
            tube([(x, y, 0) for x, y in ((-0.17, -0.20), (0.17, -0.20), (0.17, 0.20), (-0.17, 0.20))], 0.036, gold(), closed=True)
            tube([(-0.15, 0, 0.02), (0.18, 0, 0.03)], 0.026, gold())
    hoop((0, -0.62, 0.40), 0.10, 0.026, gold())
    with placed((0, -0.78, 0.42), (90, 0, 0)):
        lathe([(0, -0.03), (0.17, -0.03), (0.18, 0), (0.17, 0.03), (0, 0.03)], gold())
    # A paw print, much too large to be a dog's.
    dark = paint("4a2f10", bump=0)
    ball((0, -0.81, 0.45), 0.055, dark, (1.1, 0.8, 0.3))
    for x, y in ((-0.075, -0.74), (-0.027, -0.70), (0.027, -0.70), (0.075, -0.74)):
        ball((x, y, 0.45), 0.024, dark, (0.9, 1.2, 0.4))


def troll_heart():
    def shape(p):
        h = blend(blob(p, (-0.24, 0.18, 0), (0.42, 0.40, 0.34)), blob(p, (0.26, 0.16, 0), (0.40, 0.38, 0.34)), 0.10)
        h = blend(h, limb(p, (0.0, 0.05, 0), (0.06, -0.62, 0), 0.48, 0.10, 0.75), 0.12)
        for a, b, r in (((-0.10, 0.42, 0), (-0.20, 0.86, 0), 0.13), ((0.16, 0.42, 0), (0.24, 0.80, -0.02), 0.115), ((0.42, 0.36, 0), (0.62, 0.62, 0), 0.085)):
            h = blend(h, limb(p, a, b, r * 1.15, r), 0.07)
            h = carve(h, limb(p, np.array(b) - 0.06 * (np.array(b) - a), np.array(b) + (np.array(b) - a), r * 0.6, r * 0.7), 0.02)
        # Rough-hewn: flat faces, as if knapped.
        rng = np.random.default_rng(8)
        for _ in range(26):
            way = rng.normal(size=3) * (1, 1, 1.4)
            way /= np.linalg.norm(way)
            reach = np.linalg.norm(way * (0.60, 0.62, 0.36)) * rng.uniform(0.93, 1.05)
            cut = p @ way - reach
            h = np.maximum(h, np.minimum(cut, 0.05) - 0.8 * np.clip(p[..., 1] - 0.22, 0, 1))
        return h
    with placed((0, -0.06, 0), (0, 0, 6), 1.08):
        sculpt(shape, paint("7d6f69", rough=0.75, mottle=0.35, grain=5, bump=0.6, wear=0.5, cracks="ff3a10"), step=0.014)


def barrow_torc():
    metal, line = gold(), arc(0.64, -62, 242, (0, 0.10, 0), 260)
    for k in range(3):
        twisted = []
        for i, p in enumerate(line):
            a = i / len(line) * 2 * pi * 11 + k * 2 * pi / 3
            out = (p - Vector((0, 0.10, 0))).normalized()
            twisted.append(p + out * 0.062 * cos(a) + Vector((0, 0, 0.062 * sin(a))))
        tube(twisted, 0.070, metal if k else gold("c98a26"))
    for p, side in ((line[0], 1), (line[-1], -1)):
        with placed(p, (0, 0, side * 28)):
            lathe([(0, 0.10), (0.13, 0.09), (0.15, 0.04), (0.12, 0.0), (0, 0)], metal)
            lathe([(0.10, 0.02), (0.185, -0.03), (0.21, -0.12), (0.17, -0.21), (0.07, -0.25), (0, -0.25)], metal)
            hoop((0, -0.12, 0), 0.208, 0.020, gold("8a5c18"), (90, 0, 0))
        ball(p + Vector((-side * 0.055, -0.11, 0.20)), 0.055, gem("b3261e"))


def wolf_fetter():
    """Silk, as thin as anything, and still nobody but the wolf ever broke it."""
    silk = paint("c9cfe8", rough=0.25, mottle=0.12, grain=4, bump=0.05, dirt=0.7, glow=0.10, coat=0.5)
    def ribbon(points, twist, wide=0.115):
        line = curve(points, 24)
        face = [(sin(a), 0.25, cos(a)) for a in np.interp(np.linspace(0, 1, len(line)), np.linspace(0, 1, len(twist)), np.array(twist) * pi / 180)]
        tube(line, [wide] * 12 + [wide * 0.9], silk, flat=0.10, face=face)
        return line, face
    a, _ = ribbon([(-0.05, 0.30, 0.16), (-0.45, 0.52, 0.10), (-0.74, 0.18, 0.0), (-0.55, -0.30, 0.0), (-0.05, -0.50, 0.12), (0.42, -0.34, 0.02), (0.66, 0.0, 0.0), (0.60, 0.40, 0.05), (0.30, 0.66, 0.10)], [0, 25, 60, 35, 0, -35, -60, -30, 10])
    b, _ = ribbon([(-0.10, -0.46, 0.22), (0.05, -0.62, 0.25), (0.34, -0.72, 0.2), (0.62, -0.90, 0.1)], [0, 30, -20, 20], 0.10)
    c, _ = ribbon([(-0.02, -0.46, 0.22), (-0.14, -0.66, 0.24), (-0.42, -0.74, 0.2), (-0.60, -0.92, 0.1)], [0, -30, 25, -15], 0.10)
    ball((-0.03, -0.49, 0.26), 0.13, silk, (1.1, 0.85, 0.7))
    # Where it broke, threads still stand out from both ends.
    rng = np.random.default_rng(5)
    for end, before in ((a[0], a[6]), (a[-1], a[-7])):
        way = (end - before).normalized()
        side = Vector((-way.y, way.x, 0))
        for i in range(9):
            root = end + side * (i - 4) * 0.026
            tip = root + way * rng.uniform(0.10, 0.24) + side * (i - 4) * 0.022 + Vector((0, 0, rng.uniform(-0.05, 0.05)))
            tube(curve([root - way * 0.03, (root + tip) / 2 + side * rng.uniform(-0.02, 0.02), tip]), [0.015, 0.012, 0.003], silk, sides=6)


# --- Draughts ----------------------------------------------------------------------------------------
# Each has a shape of its own, so that colour isn't the only way to tell them apart.

def liquid(colour): return paint(colour, rough=0.15, mottle=0.30, grain=2.5, bump=0, dirt=0.15, glow=0.55)


def bottle(profile, level, colour, sides=64, smooth=True):
    """Glass with a drink in it, up to `level`."""
    lathe(profile, glass(), sides, smooth)
    radii, heights = zip(*profile)
    inside = [(max(np.interp(y, heights, radii) - 0.045, 0), y) for y in np.linspace(heights[0] + 0.05, level, 30)]
    lathe([(0, inside[0][1])] + inside + [(0, level)], liquid(colour), sides, smooth)


def cork(y, radius):
    lathe([(0, y - 0.08), (radius * 0.9, y - 0.08), (radius * 1.1, y + 0.13), (radius * 0.95, y + 0.16), (0, y + 0.16)], paint("b98a56", rough=0.9, mottle=0.4, grain=14, bump=0.5))


def healing_draught():
    with placed((0, 0, 0), (12, 0, 9)):
        body = [(0.62 * cos(a), -0.28 + 0.60 * sin(a)) for a in np.linspace(-pi / 2 + 0.35, pi / 2 - 0.30, 30)]
        bottle(body + [(0.155, 0.40), (0.15, 0.62), (0.21, 0.66), (0.21, 0.72), (0.14, 0.73)], -0.02, "d02418")
        cork(0.74, 0.135)
        tube([(0.165 * cos(a), 0.42 + 0.012 * a / pi, 0.165 * sin(a)) for a in np.linspace(0, 6 * pi, 90)], 0.022, hide("a87a44"))
        tube(curve([(0.05, 0.42, 0.17), (0.13, 0.30, 0.32), (0.16, 0.12, 0.52)]), 0.016, hide("a87a44"))
        with placed((0.17, -0.03, 0.60), (-12, 14, -10)):
            plate([(-0.12, 0.15), (0, 0.22), (0.12, 0.15), (0.12, -0.17), (-0.12, -0.17)][::-1], 0, 0.02, paint("efe0b8", rough=0.9, mottle=0.15), 0.004)
            red = paint("b5261c", bump=0)
            plate([(0.0045 * 16 * sin(t) ** 3, 0.0045 * (13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))) for t in np.linspace(2 * pi, 0, 28, endpoint=False)], 0.02, 0.03, red, 0)


def cordial():
    with placed((0, 0, 0), (12, 22, -7)):
        bottle([(0.0, -0.90), (0.34, -0.90), (0.42, -0.84), (0.46, -0.30), (0.40, 0.12), (0.16, 0.34), (0.13, 0.62), (0.20, 0.66), (0.20, 0.72), (0.12, 0.73)], 0.05, "f0a010", 8, False)
        lathe([(0, 0.70), (0.10, 0.72), (0.13, 0.78), (0, 0.78)], gold())
        ball((0, 0.86, 0), 0.115, gold())
        for y, r in ((0.36, 0.165), (0.60, 0.145)):
            hoop((0, y, 0), r, 0.026, gold(), (90, 0, 0))
        # The sun, in brass.
    wheel((0.02, -0.36, 0.44), 0.13, 0.03, gold())
    for i in range(8):
        a = i * pi / 4
        tube([(0.02 + 0.15 * cos(a), -0.36 + 0.15 * sin(a), 0.45), (0.02 + 0.25 * cos(a), -0.36 + 0.25 * sin(a), 0.45)], [0.030, 0.004], gold(), sides=8)


def aqua_vitae():
    """A squat travelling flask in a leather harness."""
    with placed((0, -0.06, 0), (8, -10, -10)):
        def flask(p): return blend(blob(p, (0, -0.18, 0), (0.66, 0.60, 0.30)), limb(p, (0, 0.3, 0), (0, 0.62, 0), 0.13, 0.125), 0.10)
        sculpt(lambda p: np.maximum(flask(p) + 0.05, p[..., 1] - 0.08), liquid("2f86d8"))
        sculpt(flask, glass("bcd6ea"))
        lathe([(0.13, 0.64), (0.19, 0.66), (0.19, 0.73), (0.13, 0.74)], steel())
        cork(0.76, 0.12)
        strap = hide("7a4a28")
        for x in (-0.30, 0.30):
            tube([p + n * 0.012 for p, n in filter(None, front_of(flask, [(x * (1 - 0.35 * abs(t)), -0.18 + 0.58 * t) for t in np.linspace(-0.95, 0.95, 40)], low=-0.05))], 0.055, strap, flat=0.35, face=(0, 0, 1))
        tube([p + n * 0.02 for p, n in filter(None, front_of(flask, [(x, -0.34) for x in np.linspace(-0.60, 0.60, 50)], low=-0.05))], 0.050, strap, flat=0.4, face=(0, 0, 1))
        for x in (-0.29, 0.29):
            ball((x, -0.34, 0.30), 0.045, brass())
        for side in (-1, 1):
            hoop((side * 0.52, 0.22, 0.05), 0.075, 0.022, brass())
        tube(curve([(-0.52, 0.28, 0.04), (-0.62, 0.62, -0.05), (-0.36, 0.94, -0.1), (0.10, 0.98, -0.12), (0.50, 0.80, -0.1), (0.52, 0.28, 0.04)]), 0.034, strap)


ITEMS = [longsword, rapier, poniard, stiletto, penknife, billhook, shillelagh, boathook, eel_spear, charcoal_rake, rowan_staff, seeing_staff, black_mirror, silver_knife, moonlit_rapier, runed_sword,
         buckler, chained_book, unchained_book, buff_coat, mail_shirt, warded_coat, warded_mail, riding_boots, silver_ring, hagstone, ember_pomander,
         healing_draught, cordial, aqua_vitae,
         tyrfing, dyrnwyn, andvaranaut, cauldron_shard, hound_collar, kelpie_bridle, twrch_comb, nuckelavee_gall, lindworm_coat, troll_heart, redcap_boots, barrow_torc, wolf_fetter]


if __name__ == "__main__":
    wanted = sys.argv[1:] or [item.__name__ for item in ITEMS]
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as scratch:
        for item in ITEMS:
            if item.__name__ in wanted:
                studio.clear()
                item()
                studio.picture(f"{scratch}/item.png").save(OUT / f"{item.__name__}.webp", quality=92, method=6)
                print("made", item.__name__, flush=True)

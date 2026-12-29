"""The picture on the opening screen, and the woodcuts in the history of the war.

The picture is Hunters in the Snow with other hunters: a few of the college's
wizards come over a hill at dusk, and see what is waiting beyond the river. The
left of it is kept quiet, because the menu goes there.

The woodcuts are painted in the same way, and then cut: the edges of things are
drawn, and the shadows are filled with lines that swell as it gets darker.
"""

import os
import sys
import time
from PIL import Image
from scipy import ndimage as ndi
import easel
import strongholds
from easel import Scene, crag, curve, fbm, fill, math, mix, noise, np, pen, ridged, skia, smooth
from scenes import AUTUMN, DUSK, SUMMER, WINTER, far, river, roll, trunk, village

GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'game', 'interface')


def canvas(w, h, f):
    """Sets the size to paint at, which is twice what is kept, and the focal length."""
    easel.W, easel.H, easel.F = w, h, f


def brow(s, x, dy=0):
    return x * easel.W, s.edge[int(x * easel.W)] + dy


def near(s, name, x, d, scale, **k):
    """Stands something on the hill in front, and remembers its outline for a woodcut."""
    s.layer(lambda c: s.stamp(c, name, *brow(s, x, d), scale, **k))
    alone = np.zeros((easel.H, easel.W, 4), np.uint8)
    surface = skia.Surface(alone)
    s.stamp(surface.getCanvas(), name, *brow(s, x, d), scale, shadow=False, **k)
    surface.flushAndSubmit()
    shape = ndi.gaussian_filter((alone[..., 3] > 128).astype(np.float32), 1.6)
    before = getattr(s, 'outline', np.zeros_like(shape)), getattr(s, 'halo', np.zeros_like(shape))
    # Whoever is in front hides the lines of those behind.
    s.outline = np.maximum(before[0] * (1 - shape), smooth(0.08, 0.22, shape) * smooth(0.80, 0.55, shape))
    s.halo = np.maximum(before[1], smooth(0.01, 0.10, ndi.gaussian_filter(shape, 4)) * (1 - shape))


def crows(s, places, colour='#14110f'):
    def draw(c):
        for x, y, w, tilt in places:
            s.bird(c, x * easel.W, y * easel.H, w, tilt, colour)

    s.layer(draw)


# --- The opening screen ---------------------------------------------------


def wisp(s, c, x, z):
    """Smoke from a chimney."""
    px, py = s.at(x, z, 9.5)
    q = easel.F / z
    for i in range(16):
        t = i / 15
        c.drawCircle(px + t * 11 * q, py - t * 9 * q, (0.5 + t * 2.2) * q, fill(s.air('#b9b5aa', z), 0.22 * (1 - t), q * 0.6 + 0.5))


PALACE = 182.0  # How high the palace's rock is.


def opening():
    canvas(3840, 2160, 3300.0)

    def land(x, z):
        h = river(roll(x, z, 9, 300), x, z, 26 + 0.05 * z + 70 * np.sin(z / 330), 13 + z * 0.02)
        # The lake that the college stands in.
        h = h - 16 * smooth(1.25, 0.8, np.hypot((x - 48) / 92, (z - 470) / 120))
        # An uneven shelf of ground under its walls.
        shelf = np.hypot((x - 48) / 34, (z - 468) / 21) + (fbm(x / 11, z / 11, 4) - 0.5) * 0.9
        h = np.maximum(h, 1.5 * smooth(1.12, 0.80, shelf) - 0.4)
        h = h + crag(x, z, 560, 1350, 260, 260, 215, 0.45, 2.6) + crag(x, z, 905, 1900, 300, 300, 260, 0.6)
        # The rock is worn down where the palace was built, though not flat.
        built = smooth(1.45, 0.65, np.hypot((x - 560) / 115, (z - 1350) / 74))
        h = h + (PALACE + (h - PALACE) * 0.30 - h) * built
        return h + crag(x, z, -1500, 3600, 900, 700, 330) + far(x, z, 1000, 4600)

    s = Scene(
        77,
        land=land,
        horizon=0.40,
        eye=46.0,
        woods=0.62,
        **{
            **WINTER,
            'sky': ['#2a3138', '#6a6460', '#d08a55', '#efc27a'],
            'cloud': ['#26262c', '#a8705a'],
            'cover': 0.60,
            'haze': '#a48f80',
            'sun': [-0.8, 0.42, 0.25],
            'sea': ['#a99a86', '#3f5356'],
        },
    )
    s.paths = [([(0.93, 60), (0.80, 105), (0.66, 150), (0.69, 230), (0.78, 330), (0.84, 520), (0.86, 800)], 4.5)]
    s.paint_sky()
    s.paint_land()
    W, H = easel.W, easel.H
    # The dark that comes out of Blackwold.
    bx, by = s.at(560, 1350)
    s.smoke(bx, by - 60, 420, 1050, -0.50, ('#0d0b10', '#3a2f38'), 0.96, 0.0, mask=s.depth > 1300)
    s.smoke(bx + 260, by - 40, 380, 900, -0.15, ('#0d0b10', '#33303c'), 0.9, 0.0, mask=s.depth > 1300)
    # The town, and its church over the river. They are kept clear of trees.
    places = [(0.60, 262), (0.635, 285), (0.665, 270), (0.70, 300), (0.62, 325), (0.74, 285), (0.68, 340), (0.40, 360), (0.43, 385), (0.36, 400)]
    houses = []
    for i, (u, z) in enumerate(places):
        u = s.dry(u, z)
        s.kept.append((u, z, 7))
        houses.append((s.x_at(u, z), z, (0.35, -0.5, 0.8, -0.25, 1.2)[i % 5]))
        if i % 3 == 0:
            s.add(z, lambda c, x=houses[-1][0], z=z: wisp(s, c, x, z))
    u = s.dry(0.688, 372) + 0.024  # So that its tower is on land too.
    s.kept.append((u, 372, 12))
    church = s.x_at(u, 372), 372, 0.3
    s.crowd(30, (0.58, 0.76), (190, 300))
    # Those who are coming down the road from there.
    for i in range(90):
        z = 480 + i * 7.0 + s.rng.uniform(-3, 3)
        x = float(np.interp(z, [330, 520, 800, 1200], [0.78, 0.84, 0.86, 0.885])) + s.rng.normal(0, 0.003)
        s.put(x, z, ['soldier1', 'soldier2', 'soldier3'][i % 3], 2.3, flip=True, hold='torch' if i % 3 == 0 else 'pike', dim=0.5)
    s.plant(5200, 150, 5200, ['bare', 'fir', 'bare'], tall=(7, 14))
    s.plant(2600, 700, 2400, 'fir', where=lambda x, z, h: x > 230 + z * 0.1, tall=(11, 20))
    # Bare trees on the college's shelf, and on the shore behind it.
    for x, z, tall in ((14, 462, 9), (19, 455, 7), (83, 458, 8), (88, 466, 10), (76, 452, 5)):
        s.add(z, lambda c, x=x, z=z, tall=tall: s.tree(c, *s.at(x, z), tall * easel.F / z, 'bare', z, x))
    eye = dict(w=W, h=H, f=easel.F, eye=s.eye, horizon=s.hy, sun=s.sun)
    dark = strongholds.palace(560, 1350, 0.22, PALACE).see(sky='#83827f', warm='#ece3d6', power=3.4, **eye)
    home = strongholds.college(48, 470, -0.42)
    college = home.see(sky='#b0a79f', warm='#e0a87c', power=2.0, **eye)
    ground = [(*h, float(s.height(np.array([h[0]]), np.array([h[1]]))[0]) - 0.3) for h in (*houses, church)]
    town = strongholds.town(ground[:-1], ground[-1]).see(sky='#b2aca4', warm='#e8d2b8', power=5.0, **eye)
    s.paint_things(1350)
    s.shadow(560, 1350, 95, 48, 180, 0.45)
    s.stand(dark, light=('#7f9440', 11))
    # Firs along the foot of its walls, where they meet the rock.
    shown = (dark[1] > 0.5) & (dark[2] <= s.depth + 1)
    r = np.random.default_rng(12)

    def firs(c):
        for x in np.flatnonzero(shown.any(0))[6:-6:3]:
            if noise(x / 26, 3.0) + r.uniform(-0.2, 0.2) < 0.56:
                continue
            y = int(np.flatnonzero(shown[:, x])[-1]) + int(r.integers(2, 9))
            z = float(s.depth[y, x])
            s.tree(c, float(x), y, r.uniform(6, 17) * easel.F / z, 'fir', z, int(x))

    s.layer(firs)
    s.paint_things(470)
    s.shadow(48, 470, 26, 16, 60, 0.42)
    s.stand(college, mirror=458)
    for x, z, _, _ in ground:
        s.shadow(x, z, *((14, 7, 34, 0.4) if z == 372 else (6.5, 5, 13, 0.4)))
    # The trees among the houses are painted in turn with them, from far to near.
    cuts = [470, *range(410, 240, -12)]
    for far_end, near_end in zip(cuts[:-1], cuts[1:]):
        s.paint_things(near_end)
        s.stand(town, between=(near_end, far_end), light=('#c98a3e', 12))
    s.paint_things()
    s.kindle()
    s.dusk('#d9c6c0', 0.86, 0.88)
    s.foreground(
        [(0, 0.70), (0.18, 0.735), (0.42, 0.80), (0.62, 0.845), (0.82, 0.90), (1, 0.955)],
        snow=['#d8d3c6', '#8d9094'],
        grass=('#4d4630', '#a5966a'),
        light=0.86,
        tufts=1.5,
        stones=14,
        rough=22,
    )
    for x, d, tall, lean in ((0.035, 170, 1750, 0.03), (0.155, 110, 1430, -0.02), (0.268, 60, 1180, 0.04), (0.345, 40, 900, -0.03)):
        trunk(s, x * W, brow(s, x)[1] + d, tall, lean, 0.92, '#1c1512', birds=2)
    # The hunters.
    lit = dict(dim=0.86)
    near(s, 'wolf', 0.365, 150, 180, **lit)
    near(s, 'hillwoman', 0.415, 120, 218, hold='staff', **lit)
    near(s, 'masker3', 0.475, 172, 214, **lit)
    near(s, 'redhat', 0.535, 118, 222, **lit)
    near(s, 'fishwife', 0.592, 176, 212, hold='staff', **lit)
    near(s, 'duellist', 0.655, 128, 222, hold='torch', **lit)
    crows(s, [(0.52, 0.17, 62, 0.1), (0.565, 0.225, 44, -0.2), (0.70, 0.13, 52, 0.15), (0.745, 0.19, 36, 0.0), (0.48, 0.255, 34, 0.2), (0.93, 0.1, 40, -0.1)])
    # The college's lamp is lit.
    lx, lz, up = home.lamp
    lamp = W / 2 + lx * easel.F / lz, s.hy + easel.F * (s.eye - up) / lz
    s.lights += [(*lamp, 28, '#d9a050'), (*lamp, 80, '#6b4a24')]
    s.shine(0.95)
    return s.finish(warm='#f6e6cc', mute=0.08)


# --- Woodcuts -------------------------------------------------------------

INK = (43, 29, 18)


def cut(s):
    """Turns a painting into a woodcut: ink, on nothing."""
    H, W = s.img.shape[:2]
    tone = np.clip(s.img, 0, 255) @ np.array([0.3, 0.55, 0.15], np.float32) / 255
    # Even out the light, so that near and far both have their blacks.
    mid = ndi.gaussian_filter(tone, 90)
    wide = np.sqrt(ndi.gaussian_filter((tone - mid) ** 2, 90)) + 0.055
    tone = np.clip(0.60 + (tone - mid) / wide * 0.20 + (mid - mid.mean()) * 0.55, 0, 1)
    soft = ndi.gaussian_filter(tone, 2.4)
    edge = ndi.gaussian_filter(tone, 1.5) - ndi.gaussian_filter(tone, 5.0)
    line = smooth(-0.020, -0.055, edge)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    # The lines follow the lie of the land, and waver as a hand does.
    waver = (fbm(xx / 170, yy / 170, 3) - 0.5) * 60 + (soft - 0.5) * 9
    ink = line

    def lines(angle, gap, start, end):
        a = (xx * math.sin(angle) + yy * math.cos(angle) + waver) / gap
        wave = np.abs((a % 1.0) - 0.5) * 2
        dark = smooth(start, end, soft) * 1.02
        return np.clip((dark - wave) * gap * 0.55 + 0.5, 0, 1) * (dark > 0.10)

    ink = np.maximum(ink, lines(0.10, 9.0, 0.66, 0.16))
    ink = np.maximum(ink, lines(-0.85, 9.5, 0.42, 0.06))
    ink = np.maximum(ink, smooth(0.20, 0.13, soft))
    if hasattr(s, 'outline'):
        ink = np.maximum(ink * (1 - s.halo), s.outline)
    # A worn block leaves gaps, and a border.
    ink = ink * (1 - 0.75 * smooth(0.70, 0.80, fbm(xx / 7, yy / 7, 3)))
    d = np.minimum.reduce([xx, yy, W - 1 - xx, H - 1 - yy])
    ink = np.where(d < 22, 0, ink)
    ink = np.maximum(ink, smooth(3, 6, d) * smooth(17, 14, d) * (1 - 0.6 * smooth(0.62, 0.76, fbm(xx / 12, yy / 12, 3))))
    ink = ink.reshape(H // 2, 2, W // 2, 2).mean((1, 3))
    out = np.zeros((H // 2, W // 2, 4), np.uint8)
    out[..., :3] = INK
    out[..., 3] = np.clip(ink * 235, 0, 255)
    return out


def block():
    canvas(2160, 1080, 1700.0)


def stones():  # The old country: stones on a headland, and the raiders coming in.
    block()

    def land(x, z):
        shore = smooth(-30, 60, -x + 40 * np.sin(z / 90) + z * 0.10)
        return -4 + 26 * shore * smooth(40, 120, z) + crag(x, z, -260, 700, 210, 260, 150, 0.6) + crag(x, z, 380, 1500, 160, 200, 120, 0.6)

    s = Scene(301, land=land, horizon=0.42, farmland=0.0, woods=0.2, **{**SUMMER, 'cover': 0.55})
    s.paint_sky()
    s.paint_land()
    for u, z, k in ((0.60, 210, 1.5), (0.72, 290, 1.5), (0.86, 250, 1.5), (0.67, 420, 1.6)):
        s.put(u, z, 'ship', k * 1.0, wading=True, shadow=False, sink=0.6, flip=True)
    s.paint_things()
    s.foreground([(0, 0.66), (0.30, 0.72), (0.55, 0.84), (1, 0.97)], tufts=1.0, stones=6)
    for i, (x, d, k) in enumerate(((0.07, 60, 130), (0.17, 20, 118), (0.27, 24, 124), (0.36, 60, 112), (0.215, 150, 150))):
        near(s, f'stone{i % 4 + 1}', x, d, k)
    near(s, 'hillwoman', 0.43, 80, 118, hold='staff')
    near(s, 'husbandman3', 0.315, 120, 118)
    crows(s, [(0.45, 0.14, 30, 0.1), (0.52, 0.20, 22, -0.1), (0.40, 0.23, 20, 0.2)])
    return cut(s)


def city():  # Oldminster, the night a third of it burned.
    block()
    s = Scene(302, land=lambda x, z: roll(x, z, 5, 260), horizon=0.34, eye=30.0, farmland=0.3, **{**AUTUMN, **DUSK})
    s.paint_sky()
    s.paint_land()
    r = np.random.default_rng(4)
    places = [(float(u), float(z)) for z in (150, 185, 225, 275, 335) for u in np.linspace(0.05, 0.95, 9) + r.uniform(-0.02, 0.02, 9) if abs(u - 0.47) > 0.07]
    village(s, places, tiles='tile', lit=False, high=6.5, smoke=False, chimney=True)
    s.church(0.70, 300, 1.7)
    s.tower(0.25, 330, 9, 30, 13)
    W, H = easel.W, easel.H
    for u, z, w, h in ((0.60, 262, 170, 260), (0.80, 262, 210, 300), (0.90, 210, 190, 260), (0.72, 205, 160, 210)):
        x, y = s.at(s.x_at(u, z), z)
        s.smoke(x, y - 40, 60, 520, -0.45, ('#0f0c0c', '#5a4a40'), 0.9, 0.3, mask=s.depth > z)
        s.add(z - 2, lambda c, x=x, y=y, w=w, h=h: s.flames(c, x, y, w, h, int(x)))
    s.crowd(60, (0.36, 0.60), (85, 200), big=1.7)
    s.paint_things()
    s.foreground([(0, 0.80), (0.4, 0.86), (1, 0.84)], tufts=0.5, stones=3)
    near(s, 'soldier4', 0.16, 70, 132)
    near(s, 'soldier4', 0.235, 96, 134, flip=True)
    near(s, 'goodwife4', 0.82, 60, 120)
    near(s, 'child4', 0.87, 66, 82)
    near(s, 'husbandman0', 0.755, 76, 124, hold='torch')
    s.shine(0.9)
    return cut(s)


def lamp():  # The college in its lake.
    block()

    def land(x, z):
        h = roll(x, z, 8, 260) + 3 - 22 * smooth(1.2, 0.75, np.hypot(x / 95, (z - 250) / 125))
        return h + crag(x, z, -420, 900, 260, 260, 210, 0.6) + crag(x, z, 470, 1100, 300, 300, 260, 0.6) + far(x, z, 700, 2600, 1800)

    s = Scene(303, land=land, horizon=0.36, eye=34.0, **{**SUMMER, 'cover': 0.4, 'farmland': 0.5})
    s.paint_sky()
    s.paint_land()
    # The rays of the lamp, as a woodcutter does them.
    x, y = s.at(-4, 250, 49)

    def rays(c):
        for i in range(34):
            a = i / 34 * 2 * math.pi
            c.drawLine(x + math.cos(a) * 62, y + math.sin(a) * 62, x + math.cos(a) * (150 if i % 2 else 230), y + math.sin(a) * (150 if i % 2 else 230), pen('#fff6d8', 7))
        c.drawCircle(x, y, 30, fill('#fffbe8'))

    s.layer(rays)
    s.castle(0.50, 250, 1.55, '#b5795c', '#4f6f62', lit=True)
    s.put(0.30, 170, 'rowboat', 1.5, wading=True, shadow=False)
    s.plant(1400, 200, 2500, ['leafy', 'fir'], tall=(8, 14))
    s.paint_things()
    s.foreground([(0, 0.80), (0.5, 0.90), (1, 0.82)], tufts=0.9)
    trunk(s, 120, 960, 900, 0.06)
    near(s, 'monk1', 0.80, 60, 124)
    near(s, 'books', 0.885, 66, 110)
    return cut(s)


def palace():  # Blackwold, and what grew there.
    block()

    def land(x, z):
        return roll(x, z, 12, 300) + crag(x, z, 40, 420, 120, 110, 62, 0.4, 2.8) + far(x, z, 900, 2600, 2000)

    s = Scene(304, land=land, horizon=0.47, eye=30.0, farmland=0.0, woods=0.95, **{**AUTUMN, **DUSK})
    s.paint_sky()
    s.paint_land()
    s.castle(0.5 + 40 * easel.F / 415 / easel.W, 415, 2.2, '#6a6068', '#1c1820', dark=True)
    s.plant(5200, 90, 2600, 'fir', where=lambda x, z, h: np.hypot(x - 40, z - 420) > 70, tall=(11, 21))
    s.paint_things()
    s.foreground([(0, 0.86), (0.5, 0.92), (1, 0.84)], tufts=0.6)
    trunk(s, 170, 1010, 860, 0.05, 1.1, birds=3)
    near(s, 'gallows', 0.84, 40, 120)
    r = np.random.default_rng(8)
    crows(s, [(float(r.uniform(0.3, 0.95)), float(r.uniform(0.06, 0.34)), float(r.uniform(16, 34)), float(r.normal(0, 0.2))) for _ in range(26)])
    return cut(s)


def march():  # The Foe's people on the road.
    block()
    s = Scene(305, land=lambda x, z: roll(x, z, 10, 300) + far(x, z, 900, 2600, 2000), horizon=0.36, eye=34.0, woods=0.8, farmland=0.2, **{**WINTER, 'cover': 0.6})
    s.paths = [([(0.05, 60), (0.30, 100), (0.55, 150), (0.62, 240), (0.45, 360), (0.50, 600)], 6)]
    s.paint_sky()
    s.paint_land()
    r = s.rng
    for i in range(150):
        z = 108 + i * 2.6 + r.uniform(-2, 2)
        u = float(np.interp(z, [100, 150, 240, 360, 600], [0.30, 0.55, 0.62, 0.45, 0.50])) + r.normal(0, 0.012) * 150 / z
        s.put(u, z, ['soldier1', 'soldier2', 'soldier3', 'monk2'][i % 4], 1.9, flip=True, hold='banner' if i % 23 == 5 else 'pike', colour='#1c1220')
    s.plant(2600, 130, 3000, ['fir', 'bare'], tall=(9, 17))
    village(s, [(0.84, 190), (0.91, 215), (0.78, 235), (0.88, 260)])
    s.church(0.93, 300, 1.0)
    s.paint_things()
    s.foreground([(0, 0.88), (0.5, 0.90), (1, 0.80)], snow=['#efeadb', '#b9bfbc'], tufts=0.7)
    trunk(s, 1960, 960, 840, -0.05, birds=2)
    near(s, 'rider', 0.115, 60, 118)
    near(s, 'monk1', 0.225, 66, 116)
    return cut(s)


WOODCUTS = {'stones': stones, 'city': city, 'lamp': lamp, 'palace': palace, 'march': march}

if __name__ == '__main__':
    for name in sys.argv[1:] or ['opening', *WOODCUTS]:
        began = time.time()
        if name == 'opening':
            Image.fromarray(opening()).save(f'{GAME}/opening.webp', quality=88, method=6)
        else:
            os.makedirs(f'{GAME}/woodcuts', exist_ok=True)
            Image.fromarray(WOODCUTS[name]()).save(f'{GAME}/woodcuts/{name}.webp', quality=85, method=6)
        print(name, round(time.time() - began), 's', flush=True)

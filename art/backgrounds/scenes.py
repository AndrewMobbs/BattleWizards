"""One picture for each wizard, from their own story in `Wizard.PEOPLE`."""

import os
import sys
import time
from PIL import Image
from easel import F, H, W, Scene, crag, curve, fbm, fill, ink, math, mix, np, pen, poly, ridged, skia, smooth

SPRING = dict(grass=['#8a8a45', '#5e6433'], fields=['#8f8f48', '#6d7a3c', '#a89a58', '#5c6c3a', '#93824c'], leaf=['#2f3b20', '#8c9550'])
SUMMER = dict(grass=['#8a7f3e', '#5d5a2e'], fields=['#c09a45', '#b08d40', '#7f7d3e', '#c9a758', '#8d7a3c'], leaf=['#272f1a', '#6f7538'])
AUTUMN = dict(
    grass=['#8d7438', '#5c4c28'], fields=['#a57a38', '#8a6a35', '#7a6a38', '#b58a48', '#6b5a30'], leaf=['#3a2413', '#a86a2c'], haze='#93a5a0'
)
WINTER = dict(
    snow=1.0,
    grass=['#8d8763', '#5d583f'],
    fields=['#a09a7a', '#8d8767'],
    leaf=['#2c2f25', '#74765c'],
    haze='#b3bfb2',
    rock=['#8b8574', '#3f3c36'],
    sky=['#6f8f88', '#9db0a0', '#d3cfae'],
    cloud=['#7d9088', '#c9cdb6'],
    cover=0.3,
    sea=['#8fa79a', '#5f7f78'],
)
DUSK = dict(sky=['#39434a', '#8a7a68', '#e6b777'], cloud=['#3f3a3c', '#d79a62'], cover=0.62, haze='#a08a72', sun=[-0.8, 0.4, 0.2])


def roll(x, z, high=9, wide=270):
    return 6 + high * (fbm(x / wide, z / wide, 5) - 0.38) * smooth(50, 260, z)


def river(h, x, z, mid, wide, seed=0.0):
    d = np.abs(x - mid + (fbm(x / 60 + seed, z / 60, 4) - 0.5) * wide * 2.4)
    return h * smooth(wide, wide * 4 + z * 0.03, d) - 3.5 * smooth(wide * 1.25, wide * 0.55, d)


def far(x, z, high=1000, start=5000, wide=4200, seed=0.0):
    return smooth(start, start * 2.4, z) * high * ridged(x / wide + seed, z / wide)


def village(s, places, **k):
    walls = ['#b59c72', '#a5835a', '#9a6248', '#bfae8a']
    roofs = ['#7d6037', '#6a5234', '#8c4a30', '#85683e']
    for i, (u, z) in enumerate(places):
        q = dict(
            wall=walls[i % 4],
            roof=roofs[(i * 3 + 1) % 4],
            turn=[0.35, -0.5, 0.8, -0.25, 1.2][i % 5],
            long=9 + i * 3 % 6,
            wide=6 + i % 3,
            marks=['', 'timber', 'brick', ''][i % 4],
            tiles='tile' if i % 4 in (2,) else 'thatch',
            smoke=i % 3 == 0,
        )
        q.update(k)
        s.house(u, z, **q)


def trunk(s, x, y, tall, lean=0.0, spread=1.0, bark=None, birds=0, leaves=None):
    """A tree on the near hill, at the side of the picture."""

    def draw(c):
        r = s.rng
        tips = s.branches(c, r, x, y, tall, bark or s.bark, 1, lean, spread)
        s.tips = tips
        if leaves:
            for tx, ty in tips:
                for _ in range(leaves[2] if len(leaves) > 2 else 3):
                    a, b = r.normal(0, 13, 2)
                    k = r.uniform(3, 6)
                    c.drawOval(skia.Rect.MakeXYWH(tx + a, ty + b, k * 1.5, k), fill(mix(leaves[0], leaves[1], r.random()), 0.95))
        for i in range(birds):
            t = tips[int(r.integers(len(tips)))]
            s.stamp(c, ['raven', 'raven2', 'raven3'][i % 3], t[0], t[1], r.uniform(95, 130), shadow=False)

    s.layer(draw)


def on_hill(s, x, dy=0):
    return x * W, s.edge[int(x * W)] + dy


def ship(s, u, z, name='ship', big=1.0, lean=0.0, flip=False, dim=1.0, sink=0.5):
    def draw(c):
        x, y = u * W, s.hy + F * s.eye / z
        q = F / z * big
        s.stamp(c, name, x, y, q, flip, z, dim, lean=lean, shadow=False, sink=sink)
        c.drawOval(skia.Rect(x - 13 * q, y - 0.5 * q, x + 13 * q, y + 1.6 * q), fill(s.air('#1c2a2a', z), 0.5, q * 0.4))
        c.drawPath(
            curve([(x - 13 * q, y - 0.2 * q), (x - 4 * q, y + 0.3 * q), (x + 6 * q, y + 0.1 * q), (x + 14 * q, y - 0.5 * q)], False),
            pen(s.air('#d5d8c8', z), max(1, 0.35 * q), 0.7),
        )

    s.add(z, draw)


# --- Magi: fire, and what it has done -------------------------------------


def isolde():  # Left a great house by night, and it burned the same evening.
    def land(x, z):
        h = river(roll(x, z), x, z, -8 - 0.10 * z + 60 * np.sin(z / 300), 9 + z * 0.012)
        return h + crag(x, z, 172, 460, 120, 130, 66, 0.4) + far(x, z, 700, 4500)

    s = Scene(11, land=land, **{**AUTUMN, **DUSK})
    s.paths = [([(0.62, 55), (0.72, 130), (0.70, 200), (0.80, 300), (0.84, 420)], 4)]
    s.paint_sky()
    s.paint_land()
    gx, gy = s.at(s.x_at(0.845, 440), 440)
    s.smoke(gx, gy - 150, 105, 560, -0.62, ('#1b1718', '#7a5c48'), 0.93, 0.9, mask=s.depth > 435)
    s.add(452, lambda c: s.flames(c, gx, gy - 70, 200, 230, 4))
    s.castle(0.845, 440, 1.7, '#8d7050', '#4a2c22', lit=True)
    s.add(430, lambda c: [s.flames(c, gx + a, gy - b, w, h, a) for a, b, w, h in ((-34, 142, 44, 96), (26, 118, 52, 120), (74, 92, 40, 74))])
    village(s, [(0.04, 128), (0.13, 150), (0.23, 175), (0.06, 200), (0.17, 235), (0.27, 270)], lit=True)
    s.church(0.10, 330, 1.0)
    s.crowd(26, (0.62, 0.82), (105, 230))
    s.crowd(16, (0.02, 0.30), (100, 150))
    s.fence([(0.0, 108), (0.10, 112), (0.22, 122), (0.30, 135)])
    s.plant(2600, 115, 3500, ['autumn', 'autumn', 'bare'], tall=(6, 12))
    s.paint_things()
    s.dusk('#e2c4b4', 0.84, 0.9)
    s.foreground([(0, 0.74), (0.3, 0.79), (0.62, 0.80), (1, 0.73)], leaves=60, light=0.78)
    s.near('mare', 0.80, 40, 88, flip=True, dim=0.8)
    s.near('goodwife4', 0.885, 34, 88, flip=True, dim=0.85)
    s.near('husbandman0', 0.95, 40, 92, flip=True, hold='torch', dim=0.9)
    s.near('child4', 0.73, 44, 56, flip=True, dim=0.85)
    trunk(s, 90, 1290, 1180, 0.10)
    s.shine(0.85)
    return s.finish(depth=1.0)


def ruy():  # A captain of mercenaries: the enemy's powder always caught.
    def land(x, z):
        h = river(roll(x, z, 14, 300), x, z, 20 + 0.10 * z + 110 * np.sin(z / 500), 9 + z * 0.014)
        return h + crag(x, z, -560, 1250, 270, 300, 230, 0.5) + crag(x, z, 1500, 3000, 700, 600, 380) + far(x, z, 900)

    s = Scene(
        22, land=land, **{**SUMMER, 'sky': ['#6d7f78', '#c0b083', '#ecd09a'], 'cloud': ['#7a705c', '#efd9a8'], 'cover': 0.58, 'haze': '#a7ab8c'}
    )
    s.paint_sky()
    s.paint_land()
    s.castle(0.115, 1180, 2.0)
    village(s, [(0.70, 330), (0.76, 360), (0.95, 340), (0.06, 330), (0.13, 360)])
    ours = ['soldier1', 'soldier2', 'soldier3', 'redhat', 'husbandman0', 'husbandman8']
    theirs = ['soldier2', 'soldier3', 'husbandman2', 'husbandman5']
    s.crowd(170, (0.00, 0.32), (108, 190), ours, 1.35, 'pike', both=False)
    s.crowd(110, (0.70, 1.0), (125, 210), theirs, 1.35, 'pike', both=False, flip=True)
    for u, z, k in ((0.05, 112, '#b43a28'), (0.18, 130, '#c9a548'), (0.28, 160, '#b43a28')):
        s.put(u, z, 'soldier1', 1.5, hold='banner', colour=k)
    for u, z, k in ((0.76, 140, '#4f7078'), (0.93, 165, '#cdc6a8')):
        s.put(u, z, 'soldier2', 1.5, flip=True, hold='banner', colour=k)
    for u, z in ((0.10, 104), (0.22, 118)):
        s.put(u, z, 'rider', 1.35)
    bx, by = s.at(s.x_at(0.955, 235), 235)
    s.add(236, lambda c: s.flames(c, bx, by, 190, 230, 3))
    s.plant(2600, 230, 4500, ['leafy', 'bush'], tall=(6, 12))
    s.paint_things()
    s.smoke(bx, by - 90, 85, 520, -0.25, ('#2c2622', '#a08a6a'), 0.92, 0.9, mask=s.depth > 240)
    s.foreground([(0, 0.77), (0.3, 0.80), (0.65, 0.79), (1, 0.75)], light=0.9)
    s.near('cannon', 0.155, 125, 165)
    s.near('keg', 0.80, 150, 120)
    s.near('keg', 0.875, 90, 112)
    s.near('keg', 0.925, 175, 125)
    s.shine(0.8)
    return s.finish()


def hob():  # Sat up with a charcoal burner's heaps, and they never broke into flame if he asked them not to.
    def land(x, z):
        return roll(x, z, 13, 260) + 3 + crag(x, z, -1500, 2700, 800, 600, 330, 0.5) + far(x, z, 700, 5200, seed=8.4)

    misty = dict(sky=['#6b7672', '#a5a893', '#dfcf9f'], cloud=['#69706c', '#d4c8a4'], cover=0.60, haze='#a7aa98')
    s = Scene(141, land=land, horizon=0.29, woods=0.85, **{**AUTUMN, **misty, 'farmland': 0.0, 'grass': ['#7c6b3c', '#4c4128']})
    s.paint_sky()
    s.paint_land()
    # The burners' hut, no more than a turf roof on the ground, and the wood they have still to burn.
    s.house(0.285, 128, 9, 7, 1.0, 0.5, '#5c4c34', '#6b6636', '', 'thatch', False, False, pitch=1.6)
    for u, z in ((0.70, 150), (0.76, 154), (0.35, 138)):
        s.haycock(u, z, 2.3, '#8a6f4c')
    far_heaps = [(0.11, 138, 5.0), (0.665, 122, 4.6), (0.885, 146, 5.4), (0.54, 176, 4.8)]
    for u, z, k, f in ((0.155, 118, 'husbandman3', False), (0.72, 112, 'husbandman0', True), (0.33, 118, 'goodwife3', True), (0.86, 124, 'husbandman8', False)):
        s.put(u, z, k, 1.5, flip=f, hold='staff' if k == 'husbandman3' else None)
    s.plant(8000, 178, 4200, ['autumn', 'autumn', 'bare', 'leafy'], tall=(8, 17))
    s.paint_things()
    r = s.rng

    def heap(c, x, y, wide, high):
        """A stack of wood under turf and earth, with small holes round it to let in as much air as it needs."""
        dome = curve([(x - wide, y), (x - wide * 0.80, y - high * 0.52), (x - wide * 0.36, y - high * 0.93), (x, y - high), (x + wide * 0.38, y - high * 0.92),
                      (x + wide * 0.82, y - high * 0.50), (x + wide, y), (x, y + high * 0.16)])
        c.drawOval(skia.Rect(x - wide * 0.9, y - high * 0.14, x + wide * 1.7, y + high * 0.26), fill('#17130d', 0.45, wide * 0.05))
        c.drawPath(dome, fill('#57472f'))
        c.save()
        c.clipPath(dome, True)
        c.drawOval(skia.Rect(x - wide * 1.25, y - high * 1.15, x + wide * 0.35, y + high * 0.1), fill('#9a8252', 0.55, wide * 0.18))
        c.drawOval(skia.Rect(x + wide * 0.25, y - high * 0.9, x + wide * 1.5, y + high * 0.5), fill('#1f1911', 0.62, wide * 0.18))
        for _ in range(int(wide * 7)):
            a, b = r.uniform(-1, 1) * wide, r.uniform(0, 1.05) * high
            k = r.uniform(0.012, 0.040) * wide
            c.drawOval(skia.Rect.MakeXYWH(x + a, y - b, k * 1.7, k), fill(mix('#2c2417', '#93804f', r.random() * (1 - 0.35 * a / wide)), 0.5))
        c.restore()
        for i in range(5):
            a = -0.70 + i * 0.33
            hx, hy = x + a * wide, y - high * (0.16 + 0.05 * (i % 2))
            c.drawOval(skia.Rect(hx - wide * 0.040, hy - high * 0.040, hx + wide * 0.040, hy + high * 0.040), fill('#0f0b08'))
            c.drawOval(skia.Rect(hx - wide * 0.024, hy - high * 0.010, hx + wide * 0.024, hy + high * 0.034), fill('#e0641c', 0.9, wide * 0.008))

    for u, z, tall in far_heaps:
        x, y = s.at(s.x_at(u, z), z)
        k = F / z * tall
        s.layer(lambda c, x=x, y=y, k=k: heap(c, x, y, k * 0.95, k))
        s.smoke(x, y - k * 0.95, k * 0.25, 330, 0.45, ('#6f757a', '#c3c4b6'), 0.42)
    s.foreground([(0, 0.76), (0.3, 0.80), (0.65, 0.81), (1, 0.755)], near='#2c2418', far='#6e5b38', grass=('#40361f', '#8c7746'), tufts=0.7, leaves=170)
    bx, by = on_hill(s, 0.875, 150)
    s.layer(lambda c: heap(c, bx, by, 215, 245))
    s.smoke(bx, by - 236, 46, 640, 0.30, ('#666d73', '#cfcec0'), 0.55)
    # Cordwood, cut to length and stacked.
    wx, wy = on_hill(s, 0.105, 130)

    def cordwood(c):
        for row in range(6):
            for i in range(9 - row // 2):
                x, y, k = wx - 128 + i * 31 + 15 * (row % 2) + r.normal(0, 2), wy - row * 27 + r.normal(0, 2), r.uniform(13, 17)
                c.drawOval(skia.Rect(x - k, y - k, x + k, y + k), fill('#2a1d12'))
                c.drawOval(skia.Rect(x - k * 0.84, y - k * 0.84, x + k * 0.84, y + k * 0.84), fill(mix('#8f6c40', '#c7a368', r.random())))
                for q in (0.55, 0.28):
                    c.drawOval(skia.Rect(x - k * q, y - k * q, x + k * q, y + k * q), pen('#6b4a2a', 1.6, 0.6))

    s.layer(cordwood)
    trunk(s, 20, 1290, 800, 0.0, bark='#2a2018', leaves=('#6a3b1c', '#b87c34', 4))
    s.near('raven', 0.235, 60, 130)
    s.lights.append((bx - 40, by - 30, 170, '#a8541c'))
    s.shine(0.5)
    return s.finish(mute=0.14)


def leonor():  # Fought eleven duels, and lost the last one on purpose.
    def land(x, z):
        return (
            river(roll(x, z, 8), x, z, 62 + 0.02 * z + 60 * np.sin(z / 260), 22 + z * 0.02) + crag(x, z, -1500, 3600, 800, 700, 420) + far(x, z, 900)
        )

    s = Scene(
        33, land=land, **{**WINTER, 'sky': ['#9a9474', '#c9b98c', '#ead3a2'], 'cloud': ['#a89c7c', '#dfcda0'], 'haze': '#c9bd98', 'cover': 0.25}
    )
    s.paint_sky()
    s.paint_land()
    village(s, [(0.93, 165), (0.97, 215), (0.88, 255), (0.78, 300), (0.95, 290)])
    s.church(0.82, 380, 1.3)
    village(s, [(0.03, 190), (0.12, 215), (0.05, 265), (0.18, 280), (0.10, 330)])
    s.tower(0.24, 330, 7, 16, 7, '#8d7660', '#4a4640')
    s.fence([(0.0, 130), (0.12, 140), (0.25, 165)])
    s.crowd(34, (0.56, 0.84), (110, 330), big=1.3)
    s.crowd(8, (0.02, 0.3), (120, 190))
    s.plant(2400, 115, 4000, ['bare', 'bare', 'bush'], tall=(6, 13))
    s.paint_things()
    s.foreground([(0, 0.70), (0.3, 0.765), (0.66, 0.79), (1, 0.75)], snow=('#e9e3d0', '#8f978c'), tufts=0.35)
    s.near('duellist', 0.115, 62, 104, hold='sword')
    s.near('redhat', 0.235, 60, 104, flip=True, hold='sword')
    s.near('husbandman6', 0.315, 30, 90, flip=True)
    trunk(s, 1500, 1330, 1250, -0.08, birds=5)
    trunk(s, 1395, 1290, 760, 0.05)
    trunk(s, 15, 1200, 900, -0.08)
    return s.finish()


def anselm():  # Tended the bell furnace of an abbey, and heard something answer.
    def land(x, z):
        return (
            river(roll(x, z, 12), x, z, -5 - 0.10 * z + 60 * np.sin(z / 350), 9 + z * 0.014)
            + crag(x, z, 900, 2300, 420, 400, 330)
            + far(x, z, 1100, seed=2.0)
        )

    s = Scene(44, land=land, **{**AUTUMN, 'sky': ['#3f4c50', '#7f8576', '#e0c48c'], 'cloud': ['#353b3e', '#b7a27a'], 'cover': 0.60})
    s.paths = [([(0.66, 55), (0.70, 120), (0.78, 160)], 3.5)]
    s.paint_sky()
    s.paint_land()
    s.house(0.82, 205, 34, 12, 11, 0.25, '#a8977a', '#5d5a58', '', 'tile', True, False, pitch=1.2)
    s.tower(0.72, 190, 9, 27, 13, '#a8977a', '#4b525a', 0.25, lit=True, cross=True)
    s.house(0.95, 165, 16, 9, 6, 1.4, '#9a8a6e', '#6a5040', '', 'tile', chimney=False)
    s.house(0.13, 132, 11, 8, 4.5, -0.35, '#8a5a40', '#6a4a30', 'brick', 'tile', True, False)
    fx, fy = s.at(s.x_at(0.14, 128), 128)
    village(s, [(0.03, 210), (0.24, 240), (0.30, 300)])
    s.tower(0.215, 134, 3.4, 9, 0, '#7d4c36', turn=-0.35)
    for i in range(7):
        s.put(0.70 + i * 0.025, 118 + i * 4, ['monk1', 'monk2'][i % 2], 1.35, flip=False)
    for u, z in ((0.05, 112), (0.08, 116), (0.19, 112), (0.25, 122)):
        s.put(u, z, 'husbandman3', 1.35, flip=u > 0.1)
    s.fence([(0.62, 100), (0.72, 104), (0.86, 112), (1.0, 118)])
    s.plant(3200, 140, 4500, ['autumn', 'autumn', 'leafy'], tall=(6, 13))
    s.paint_things()
    tx, ty = s.at(s.x_at(0.215, 134), 134)
    s.smoke(tx, ty - 104, 28, 480, 0.35, ('#2a2422', '#8d7a66'), 0.8, 1.0)
    s.layer(lambda c: s.flames(c, tx, ty - 100, 36, 70, 2))
    s.lights.append((fx - 20, fy - 20, 120, '#ff8a30'))
    s.dusk('#ecd8c0', 0.97, 0.95)
    s.foreground([(0, 0.75), (0.3, 0.80), (0.6, 0.80), (1, 0.74)], leaves=130)
    s.near('bell', 0.865, 140, 150)
    s.near('monk2', 0.745, 45, 92)
    s.near('husbandman3', 0.08, 42, 96, hold='staff')
    s.shine(0.9)
    return s.finish()


def miles():  # Carried live coals from door to door, and has not had to fill the basket since the winter before last.
    def land(x, z):  # A village street that climbs a white hill, with open downs behind.
        return roll(x, z, 7, 240) + 34 * smooth(120, 430, z) * smooth(-40, 90, x + 0.10 * z) + far(x, z, 520, 4800, seed=3.3)

    evening = dict(sky=['#33425a', '#7d8291', '#e0a878'], cloud=['#454c60', '#d8a284'], cover=0.36, haze='#8f95a4', sun=[-0.75, 0.42, 0.1])
    s = Scene(263, land=land, horizon=0.27, **{**WINTER, **evening, 'farmland': 0.5})
    s.paths = [([(0.36, 55), (0.30, 105), (0.22, 140), (0.13, 185)], 3.0), ([(0.66, 55), (0.72, 110), (0.80, 160), (0.76, 230), (0.83, 320)], 3.0)]
    s.paint_sky()
    s.paint_land()
    homes = [(0.045, 104), (0.17, 128), (0.265, 160), (0.71, 118), (0.90, 110), (0.72, 165), (0.86, 172), (0.735, 225), (0.84, 240), (0.785, 300)]
    village(s, homes, lit=True, smoke=True, high=4.4, long=14, wide=9)
    # The one house that is still dark, and those who have come out of it to wait.
    s.house(0.335, 108, 12, 8, 3.8, -0.3, '#8b7a5e', '#6a5234', 'timber', 'thatch', False, True)
    for u, z, k, f, big in ((0.300, 93, 'goodwife3', False, 1.6), (0.322, 94, 'child2', False, 1.05), (0.272, 92, 'husbandman5', False, 1.65)):
        s.put(u, z, k, big, flip=f)
    s.crowd(14, ((0.02, 0.22), (0.68, 0.92)), (92, 160), None, 1.6)
    s.plant(700, 260, 3600, ['bare'], tall=(6, 12))
    s.paint_things()
    s.dusk('#aebad6', 0.88, 0.8)
    s.foreground([(0, 0.76), (0.3, 0.80), (0.65, 0.80), (1, 0.75)], snow=('#cfd4da', '#66718a'), tufts=0.35, light=0.88)
    r = s.rng

    def trail(c):  # Where a coal or two fell out, and is still alight.
        for i in range(9):
            t = i / 8
            x, y = (0.03 + 0.27 * t) * W + r.normal(0, 8), (0.955 - 0.135 * t) * H + r.normal(0, 5)
            k = 15 - 7 * t
            c.drawOval(skia.Rect(x - k * 2.1, y - k * 0.8, x + k * 2.1, y + k), fill('#3d3c42', 0.75, k * 0.4))
            c.drawPath(poly([(x - k, y), (x - k * 0.5, y - k * 0.75), (x + k * 0.6, y - k * 0.7), (x + k, y + k * 0.1), (x + k * 0.2, y + k * 0.6)]), fill('#2a1713'))
            c.drawOval(skia.Rect(x - k * 0.65, y - k * 0.45, x + k * 0.6, y + k * 0.3), fill('#ff8a2e', 0.95, k * 0.16))
            s.lights.append((x, y, k * 5, '#d8641f'))

    s.layer(trail)
    trunk(s, 1590, 1300, 760, 0.02, 0.6, birds=2)
    s.near('hound', 0.80, 62, 112, flip=True, dim=0.85)
    s.shine(0.9)
    return s.finish(mute=0.12)


# --- Druids: beasts, woods and old stones ---------------------------------


def bran():  # Once carried a bull calf off the hill in a blizzard.
    def land(x, z):
        return (
            river(roll(x, z, 22, 330), x, z, 0 + 0.06 * z + 60 * np.sin(z / 260), 8 + z * 0.012)
            + crag(x, z, 620, 1300, 330, 330, 340, 0.6)
            + crag(x, z, -900, 1900, 520, 500, 470, 0.6)
            + far(x, z, 1500, 4000)
        )

    s = Scene(55, land=land, **{**WINTER, 'sky': ['#4c5c5e', '#7f8f8a', '#b9bda9'], 'cloud': ['#4a5558', '#aab3a6'], 'cover': 0.62, 'farmland': 0.6})
    s.paint_sky()
    s.paint_land()
    r = s.rng
    village(s, [(0.80, 160), (0.92, 175), (0.73, 230)], marks='', wall='#8f8570', long=13, high=2.6)
    s.fence([(0.87, 122), (0.94, 128), (1.02, 124)])
    for i in range(12):
        s.put(r.uniform(0.68, 0.98), r.uniform(100, 148), ['kyloe_walk', 'cow_walk', 'kyloe_graze', 'kyloe_back', 'cow_idle'][i % 5], 1.8, flip=True)
    s.put(0.66, 106, 'drover', 1.4, flip=True, hold='staff')
    s.plant(2200, 130, 3500, ['bare', 'fir', 'bush'], tall=(5, 11))
    s.paint_things()
    s.foreground([(0, 0.70), (0.32, 0.775), (0.65, 0.795), (1, 0.76)], snow=('#e2e2d6', '#7f8a86'), tufts=0.4)
    s.near('kyloe_idle', 0.06, 50, 105)
    s.near('cow_graze', 0.30, 30, 96, flip=True)
    s.near('kyloe_walk', 0.175, 100, 122)
    trunk(s, 1490, 1310, 1200, -0.10, birds=3)
    trunk(s, 40, 1150, 950, 0.08)

    def flakes(c):
        for _ in range(2400):
            x, y, k = r.uniform(0, W), r.uniform(0, H), r.uniform(1, 3.2)
            c.drawLine(x, y, x - k * 2.2, y + k * 1.5, pen('#eeeade', k, 0.55))

    s.layer(flakes)
    return s.finish()


def wilkin():  # The hazel he cut for a verderer took root again: in the yard, in the cart, and in the bed.
    def land(x, z):
        return roll(x, z, 14, 300) + 2 + crag(x, z, 700, 1700, 420, 380, 150, 0.4) + far(x, z, 420, 4200, seed=5.1)

    s = Scene(77, land=land, horizon=0.30, woods=0.75, **{**SPRING, 'sky': ['#6d97a6', '#b4cbbb', '#eee2b8'], 'cover': 0.42, 'farmland': 0.55})
    s.paths = [([(0.52, 55), (0.40, 105), (0.27, 128), (0.20, 150)], 3.0)]
    s.paint_sky()
    s.paint_land()
    # The verderer's house, with a hazel up through the thatch, and the others keeping their distance.
    s.house(0.155, 134, 15, 9, 5.2, 0.35, '#c2ab80', '#7a6238', 'timber', 'thatch', False, True)
    village(s, [(0.80, 250), (0.88, 275), (0.73, 290)])
    s.church(0.94, 330, 0.9)
    s.fence([(0.02, 112), (0.12, 110), (0.24, 114), (0.31, 122)])
    for u, z, k, f in ((0.285, 114, 'husbandman5', True), (0.315, 116, 'goodwife3', True), (0.34, 122, 'child2', True), (0.70, 118, 'husbandman0', False), (0.665, 128, 'husbandman8', False)):
        s.put(u, z, k, 1.45, flip=f)
    s.plant(5200, 165, 3800, ['leafy', 'leafy', 'bush', 'leafy'], tall=(7, 15))
    s.paint_things()
    hx, hy = s.at(s.x_at(0.155, 134), 134)
    r = s.rng

    def shoots(c, x, y, count, tall, spread, thick):
        """Hazel as it grows from a cut stool: straight rods from one place, in new leaf."""
        for i in range(count):
            a = (i / max(1, count - 1) - 0.5) * spread + r.normal(0, 0.04)
            long = tall * r.uniform(0.65, 1.0)
            tip = (x + math.sin(a) * long, y - math.cos(a) * long)
            mid = ((x + tip[0]) / 2 - math.sin(a) * long * 0.08, (y + tip[1]) / 2)
            c.drawPath(curve([(x + a * thick * 4, y), mid, tip], False), pen(mix('#4a3a26', '#8d7a54', r.random()), thick * r.uniform(0.7, 1.1)))
            for k in range(int(9 + long / 16)):
                f = r.uniform(0.25, 1.04)
                px, py = x + (tip[0] - x) * f + r.normal(0, 3 + long * 0.035), y + (tip[1] - y) * f + r.normal(0, 3 + long * 0.02)
                w = r.uniform(0.8, 1.5) * (3 + long * 0.020)
                c.save()
                c.translate(px, py)
                c.rotate(r.uniform(-70, 70))
                c.drawOval(skia.Rect(-w, -w * 0.62, w, w * 0.62), fill(mix('#5f7a2c', '#b3c25e', r.random()), 0.96))
                c.restore()

    s.layer(lambda c: shoots(c, hx + 8, hy - 78, 9, 125, 1.3, 3))
    s.layer(lambda c: shoots(c, hx - 62, hy - 14, 6, 70, 1.2, 2))
    s.foreground([(0, 0.75), (0.3, 0.80), (0.65, 0.80), (1, 0.74)], near='#38351c', far='#767a3c', grass=('#44521f', '#98a052'), tufts=1.3)
    # The cart that he was asked to take away, and stools that have been cut and come again.
    s.near('cart', 0.835, 95, 92, flip=True)
    cx, cy = on_hill(s, 0.835, 95)
    s.layer(lambda c: shoots(c, cx - 10, cy - 98, 15, 330, 1.25, 6))
    for u, d, n, tall in ((0.055, 110, 13, 470), (0.985, 170, 11, 420), (0.215, 175, 9, 210)):
        x, y = on_hill(s, u, d)
        s.layer(lambda c, x=x, y=y, n=n, tall=tall: (c.drawOval(skia.Rect(x - 46, y - 24, x + 46, y + 20), fill('#4b3a25')), shoots(c, x, y - 8, n, tall, 0.95, 8)))
    s.near('hind', 0.30, 45, 92)
    return s.finish()


def oonagh():  # Has never owned shoes, and has never been caught.
    def land(x, z):
        return (
            river(roll(x, z, 26, 260), x, z, 0 + 0.10 * z + 45 * np.sin(z / 130), 6 + z * 0.012)
            + crag(x, z, -520, 900, 260, 260, 190, 0.5)
            + far(x, z, 900, 4000)
        )

    s = Scene(66, land=land, woods=0.80, farmland=0.35, **{**SPRING, 'leaf': ['#2b351d', '#80864a']})
    s.paths = [([(0.36, 55), (0.30, 130), (0.38, 190), (0.31, 280)], 2.5)]
    s.paint_sky()
    s.paint_land()
    for u, z, k in ((0.70, 108, 'hind'), (0.74, 112, 'hind_graze'), (0.67, 125, 'stag'), (0.28, 118, 'hind'), (0.24, 122, 'hind_graze')):
        s.put(u, z, k, 1.6, flip=u < 0.5)
    s.plant(7000, 135, 4500, ['leafy', 'leafy', 'fir', 'bush'], tall=(8, 17))
    s.paint_things()
    s.foreground([(0, 0.72), (0.3, 0.79), (0.65, 0.80), (1, 0.74)], near='#33301a', far='#6d6a36', grass=('#3a4420', '#8a8c4e'), tufts=1.5)
    trunk(s, 40, 1330, 1150, -0.05, bark='#33281c', leaves=('#2c381c', '#838846', 5))
    trunk(s, 1560, 1330, 1150, 0.04, bark='#33281c', leaves=('#2f3a1c', '#787f42', 5))
    s.near('stag', 0.815, 58, 128, flip=True)
    s.near('hind_graze', 0.925, 95, 120, flip=True)
    s.near('fox', 0.245, 120, 88)
    s.brambles(175, 1345, 190, '#5d3a20', 20, '#a5301e')
    return s.finish()


def cormac():  # Drove stolen cattle over three counties; every ford in the dark.
    def land(x, z):
        return (
            river(roll(x, z, 20, 300), x, z, 14 + 0.16 * z * np.sin(z / 230 + 0.3), 13 + z * 0.012)
            + crag(x, z, 800, 1700, 420, 420, 330, 0.6)
            + crag(x, z, -1300, 2300, 620, 600, 430, 0.6)
            + far(x, z, 1100, 4200)
        )

    s = Scene(77, land=land, **{**AUTUMN, 'farmland': 0.4, 'sky': ['#3c4e58', '#7d8a84', '#d8bd88'], 'cloud': ['#38434a', '#a89a80'], 'cover': 0.5})
    s.paths = [([(1.02, 100), (0.86, 122), (0.70, 150)], 4), ([(0.50, 170), (0.36, 200), (0.22, 220), (0.10, 300)], 4)]
    s.paint_sky()
    s.paint_land()
    r = s.rng
    for i in range(24):
        f = i / 23
        s.put(
            0.97 - 0.72 * f + r.normal(0, 0.008),
            108 + 95 * f + r.normal(0, 3),
            ['kyloe_walk', 'cow_walk', 'kyloe_walk', 'kyloe_back', 'cow_walk'][i % 5],
            2.0,
            flip=True,
            wading=True,
            shadow=not 0.3 < f < 0.75,
        )
    s.put(0.985, 100, 'drover', 1.5, flip=True, hold='torch')
    s.put(0.66, 142, 'rider', 1.7, flip=True, wading=True)
    s.house(0.12, 330, 12, 7, 2.6, 0.5, '#8a8068', '#6d6238', lit=True)
    s.plant(1700, 150, 3800, ['autumn', 'bare', 'bush'], tall=(5, 10))
    s.paint_things()
    s.dusk('#cdd3d6', 0.92, 0.85)
    s.foreground([(0, 0.74), (0.3, 0.79), (0.65, 0.795), (1, 0.745)], light=0.85, leaves=40)
    s.near('kyloe_graze', 0.08, 60, 112)
    s.near('cow_walk', 0.215, 74, 114)
    s.near('hillwoman', 0.32, 34, 92, flip=True, hold='torch')
    trunk(s, 1510, 1300, 1150, -0.08)
    s.moon(1210, 170, 40, t=0.4)
    s.shine(0.8)
    return s.finish()


def maeve():  # Slept a night on a fairy hill, and woke up seven years later.
    def land(x, z):
        mound = 24 * np.exp(-((((x - 52) / 36) ** 2 + ((z - 190) / 40) ** 2) ** 1.6))
        return (
            river(roll(x, z, 9, 300), x, z, -48 - 0.08 * z + 50 * np.sin(z / 300), 9 + z * 0.014)
            + mound
            + crag(x, z, -1200, 2700, 620, 600, 400)
            + far(x, z, 800)
        )

    s = Scene(88, land=land, **{**SPRING, 'farmland': 0.7, 'sky': ['#33485a', '#7a8f94', '#e2d0a4'], 'cloud': ['#445560', '#d8c8a4'], 'cover': 0.42})
    s.paths = [([(0.62, 55), (0.66, 110), (0.745, 140), (0.765, 158)], 2.2)]
    s.paint_sky()
    s.paint_land()
    x0 = s.x_at(0.775, 156)
    dx, dy = s.at(x0, 156)
    q = F / 156

    def door(c):
        c.drawPath(
            curve([(dx - 2.1 * q, dy + 2), (dx - 2.0 * q, dy - 3.4 * q), (dx, dy - 4.4 * q), (dx + 2.0 * q, dy - 3.4 * q), (dx + 2.1 * q, dy + 2)]),
            fill('#f0bd66'),
        )
        c.drawPath(
            curve([(dx - 1.2 * q, dy), (dx - 1.1 * q, dy - 2.6 * q), (dx, dy - 3.5 * q), (dx + 1.1 * q, dy - 2.6 * q), (dx + 1.2 * q, dy)]),
            fill('#ffeeb8'),
        )
        s.stamp(c, 'stone4', dx - 2.7 * q, dy + 0.3 * q, q * 2.3, shadow=False, z=156)
        s.stamp(c, 'stone2', dx + 2.8 * q, dy + 0.3 * q, q * 1.75, shadow=False, z=156)
        s.stamp(c, 'stone4', dx + 3.7 * q, dy - 4.6 * q, q * 3.9, lean=-math.pi / 2, shadow=False, z=156)

    s.add(155, door)
    s.lights += [(dx, dy - 25, 120, '#ffcf6a'), (dx, dy + 18, 70, '#ffe09a')]
    s.kept.append((0.775, 156, 14))
    for i in range(10):
        a = i / 10 * 6.28
        s.put(0.725 + 0.072 * math.cos(a), 118 + 9 * math.sin(a), ['fairy1', 'fairy2', 'fairy3', 'fairy2'][i % 4], 2.0, flip=math.sin(a) > 0)
    x = 52
    s.add(190, lambda c: s.tree(c, *s.at(x, 190), 110, 'bare', 190, 5))
    village(s, [(0.05, 260), (0.12, 290)], lit=True)
    s.plant(2200, 200, 4200, ['leafy', 'bush'], tall=(6, 12))
    s.paint_things()
    s.dusk('#cbd6e2', 0.88, 0.88)
    s.foreground(
        [(0, 0.73), (0.3, 0.79), (0.65, 0.80), (1, 0.75)], near='#2f2f1e', far='#676a3e', grass=('#3a4424', '#8f935a'), tufts=1.4, light=0.85
    )
    for n, u, d, k in (('stone3', 0.06, 110, 118), ('stone1', 0.165, 62, 100), ('stone4', 0.25, 36, 96), ('stone2', 0.925, 90, 112)):
        s.near(n, u, d, k)
    s.shine(1.0)
    return s.finish()


def hugh():  # Hedged in a common for a landlord. By morning the hedge was round the landlord's house instead.
    def land(x, z):
        return roll(x, z, 11, 310) + 3 + 17 * np.exp(-(((x - 44) / 44) ** 2) - ((z - 150) / 50) ** 2) + far(x, z, 260, 5200, wide=5200, seed=6.2)

    s = Scene(294, land=land, horizon=0.33, woods=0.35, **{**SUMMER, 'sky': ['#5d8ea6', '#b3cbc6', '#f0e6c0'], 'cloud': ['#8fa0a0', '#f6efd8'], 'cover': 0.5, 'grass': ['#98953f', '#66702f'], 'farmland': 0.35})
    s.paths = [([(0.66, 55), (0.70, 95), (0.755, 115), (0.78, 128)], 2.6)]
    s.paint_sky()
    s.paint_land()
    # What can still be seen of the house.
    s.house(0.785, 150, 28, 12, 13, 0.18, '#b27a58', '#7a4a38', 'brick', 'tile', False, True, stepped=True, pitch=1.4)
    s.tower(0.672, 147, 5, 20, 8, '#b27a58', '#5c5a60', 0.18)
    s.kept.append((0.785, 150, 40))
    # The common, with the whole village's beasts on it.
    r = s.rng
    for i in range(26):
        s.put(r.uniform(0.02, 0.40), r.uniform(108, 210), ['sheep_graze', 'sheep_idle', 'cow_graze', 'sheep_graze'][i % 4], 1.6 if i % 4 == 2 else 1.25, flip=bool(i % 3))
    s.crowd(16, ((0.05, 0.36), (0.64, 0.74)), (92, 118), None, 1.6)
    village(s, [(0.07, 290), (0.15, 310), (0.24, 285), (0.33, 320)])
    s.church(0.19, 370, 1.1)
    s.plant(1800, 260, 3800, ['leafy', 'bush'], tall=(7, 13))
    s.paint_things()

    def hedge(c):
        """Grown in one night, as high as the upper windows, and still going up the chimneys."""
        gx, gy = s.at(s.x_at(0.785, 134), 134)
        k = F / 134
        for layer in range(5):
            for _ in range(2300):
                a = r.uniform(-1, 1)
                wild = float(fbm(np.array([a * 4.5 + layer * 7]), np.array([layer * 3.0]), 4)[0])
                top = (12.5 - layer * 2.1) * (0.35 + 1.3 * wild) * (1 - 0.7 * abs(a) ** 5)
                x = gx + (a * 22 + 1.6 * wild * a) * k + r.normal(0, 6)
                y = gy + (layer * 0.6 - r.random() ** 0.8 * top) * k
                w = r.uniform(3, 9)
                high = (gy - y) / (12 * k)
                c.save()
                c.translate(x, y)
                c.rotate(r.uniform(-60, 60))
                c.drawOval(skia.Rect(-w, -w * 0.6, w, w * 0.6), fill(mix('#1f2c15', '#7f9440', np.clip(0.7 * high + 0.35 * r.random() - 0.12 * a, 0, 1)), 0.95))
                c.restore()
        for _ in range(80):  # Long shoots, up the walls and over the roof.
            a = r.uniform(-0.75, 0.75)
            x, y = gx + a * 22 * k, gy - 5 * k
            long, lean = r.uniform(5, 16) * k, r.normal(0, 26)
            c.drawPath(curve([(x, y), (x + lean * 0.2, y - long * 0.6), (x + lean, y - long)], False), pen(mix('#3b4a20', '#7a8a3c', r.random()), r.uniform(1.4, 2.8)))
            for q in range(9):
                f = r.uniform(0.35, 1.0)
                c.drawOval(skia.Rect.MakeXYWH(x + lean * f**2 + r.normal(0, 4), y - long * f + r.normal(0, 3), r.uniform(5, 9), r.uniform(3, 6)), fill(mix('#55702a', '#a9bb58', r.random()), 0.95))
        for _ in range(130):  # In flower, as if nothing were wrong.
            a, b = r.normal(0, 0.45), r.random()
            c.drawCircle(gx + np.clip(a, -0.9, 0.9) * 22 * k, gy - b * 5.5 * k, r.uniform(1.4, 3.2), fill('#f1ead6', 0.9))

    s.layer(hedge)
    s.foreground([(0, 0.76), (0.3, 0.80), (0.65, 0.80), (1, 0.745)], near='#3f3b1c', far='#868440', grass=('#4c5a22', '#a5a654'), tufts=1.3)

    def stakes(c):
        """The stakes that were left where the hedge should have been, with nothing on them."""
        last = None
        for i in range(6):
            u = 0.015 + i * 0.058
            x, y = u * W, s.edge[int(u * W)] + 120 - i * 9
            tall = 190 - i * 13 + r.normal(0, 7)
            lean = r.normal(0, 9)
            c.drawPath(poly([(x - 9, y), (x - 7 + lean, y - tall), (x + lean, y - tall - 18), (x + 7 + lean, y - tall), (x + 9, y)]), fill(mix('#57432b', '#7d6542', r.random())))
            c.drawLine(x - 5, y, x - 4 + lean, y - tall, pen('#a88d60', 2.5, 0.7))
            if last and i < 3:
                for h in (0.35, 0.62):
                    c.drawPath(curve([(last[0], last[1] - tall * h), ((x + last[0]) / 2, (y + last[1]) / 2 - tall * h + 10), (x, y - tall * h)], False), pen('#6d5435', 7))
            last = (x, y)

    s.layer(stakes)
    s.near('sheep_idle', 0.875, 70, 92, flip=True)
    s.near('sheep_graze', 0.955, 115, 98, flip=True)
    s.near('sheep_graze', 0.265, 70, 84)
    return s.finish()


# --- Sea witches ----------------------------------------------------------

SEA = dict(sea=['#93a79c', '#3f5a58'], farmland=0.5, rock=['#8f8570', '#3a352c'], swell=0.45)


def coast(x, z, side=1, near=120, seed=0.0):
    """Land on one side only, falling to the sea in cliffs."""
    d = side * x - (near * 0.15 + 0.20 * z + 60 * (fbm(z / 160 + seed, x * 0 + seed, 4) - 0.5) + 70 * (fbm(x / 60, z / 60 + seed, 4) - 0.5))
    return -4 + 34 * smooth(0, 26, d) * (0.7 + 0.6 * fbm(x / 90, z / 90, 4)) + 46 * smooth(30, 420, d) * fbm(x / 300 + seed, z / 300, 4)


def muirne():  # Has buried three husbands at sea, and still talks to them.
    def land(x, z):
        return np.maximum(coast(x, z, -1, 60, 3), -4) + crag(x, z, 900, 2600, 240, 300, 260, 0.5)

    s = Scene(99, land=land, **SEA, sky=['#5b6a6c', '#98a096', '#d9cfae'], cloud=['#525e60', '#cfc8ac'], cover=0.55, haze='#a9b1a2')
    s.paint_sky()
    s.paint_land()
    ship(s, 0.79, 175, 'ship', 1.05, -0.03, dim=0.72)
    ship(s, 0.915, 270, 'ship2', 1.05, 0.03, dim=0.72)
    ship(s, 0.69, 420, 'ship3', 1.05, 0.02, dim=0.72)  # Pale, and they never come in.
    village(s, [(0.05, 230), (0.13, 260), (0.03, 300), (0.17, 330)], marks='', wall='#9a927c', high=2.7)
    s.crowd(6, (0.02, 0.16), (180, 230))
    s.paint_things()
    r = s.rng
    s.foreground([(0, 0.73), (0.3, 0.79), (0.65, 0.80), (1, 0.77)], near='#4a402c', far='#8f8258', grass=('#4c5030', '#9a9560'), stones=16)
    for u, d, k in ((0.085, 105, 125), (0.18, 70, 112), (0.265, 42, 100)):
        s.near('cross', u, d, k, lean=r.normal(0, 0.05))
    s.layer(
        lambda c: [
            s.bird(c, r.uniform(0.60, 0.98) * W, r.uniform(0.08, 0.30) * H, r.uniform(14, 30), r.normal(0, 0.3), '#dcd8c6', 0.45) for _ in range(8)
        ]
    )
    s.near('fishwife', 0.90, 60, 92)
    return s.finish()


def ronat():  # Came ashore to dance. The man who hid her sealskin has not been found.
    def land(x, z):  # A low strand on one side, and skerries and stacks out in the bay.
        d = -x - 6 - 0.10 * z + 34 * (fbm(z / 110 + 2, x * 0 + 4, 3) - 0.5) + 30 * (fbm(x / 22, z / 22 + 9, 3) - 0.5)
        d = np.minimum(d, 0.8 * (430 - z) + 0.9 * (-x - 40) + 90 * (fbm(x / 60, z / 90, 3) - 0.5))
        shore = 5.5 * smooth(-4, 16, d) + 15 * smooth(38, 150, d) * (0.6 + 0.8 * fbm(x / 50, z / 50, 4))
        rocks = crag(x, z, 118, 330, 34, 26, 11, 0.7) + crag(x, z, 60, 520, 40, 26, 9, 0.7) + crag(x, z, 250, 520, 60, 40, 16, 0.7)
        stacks = crag(x, z, 620, 1500, 60, 70, 150, 0.4, 5) + crag(x, z, 800, 1650, 110, 90, 190, 0.4, 5) + crag(x, z, 470, 1420, 28, 30, 70, 0.4, 5)
        return -4 + shore + rocks + stacks + far(x, z, 260, 3800, 3000, seed=5.1)

    s = Scene(
        154,
        land=land,
        **{**SEA, 'sea': ['#c3b49c', '#3d5c68'], 'swell': 0.22, 'farmland': 0.0},
        horizon=0.37,
        grass=['#b3a67c', '#7d7a50'],
        sky=['#48627a', '#a9a7a4', '#f2c796'],
        cloud=['#6d7486', '#eec09a'],
        cover=0.36,
        haze='#b9aaa0',
    )
    s.paint_sky()
    s.paint_land()
    s.house(0.055, 232, long=12, wide=6, turn=0.35, wall='#a09a88', roof='#6a5e3c', marks='', tiles='thatch', smoke=False)
    fx, fz = s.x_at(0.165, 158), 158
    bx, by = s.at(fx, fz)
    for i in range(11):  # The seal people come up to dance on midsummer night, and leave their skins on the rocks.
        a = i / 11 * 6.28
        s.put(0.165 + 0.072 * math.cos(a), fz + 13 * math.sin(a), ['goodwife5', 'husbandman5', 'fairy1', 'goodwife0', 'husbandman2'][i % 5], 1.9, flip=math.sin(a) > 0)
    s.add(fz, lambda c: s.flames(c, bx, by, 52, 84, 5))
    s.lights += [(bx, by - 24, 130, '#ffb860')]
    s.paint_things()
    s.layer(lambda c: s.stamp(c, 'rowboat', 0.70 * W, s.hy + 118, 20, shadow=False))  # His neighbours are still looking for him.
    s.dusk('#ccd2dc', 0.93, 0.85)
    r = s.rng
    s.foreground(
        [(0, 0.76), (0.3, 0.81), (0.65, 0.80), (1, 0.735)], near='#3a3a36', far='#7c7462', grass=('#3d4430', '#7d7a50'), stones=52, tufts=0.4, light=0.88
    )
    s.near('seal', 0.745, 40, 92)
    s.near('seal', 0.90, 66, 124, flip=True)
    s.near('seal', 0.20, 150, 118)
    s.layer(lambda c: [s.bird(c, r.uniform(0.45, 0.98) * W, r.uniform(90, 420), r.uniform(12, 24), r.normal(0, 0.3), '#e6dcd0', 0.45) for _ in range(9)])
    s.shine(0.9)
    return s.finish()


def eyvind():  # Raised a fog to hide his boat from the tax collector, and it followed him home.
    def land(x, z):  # A fjord, with walls that go straight up out of the water.
        left = 620 * smooth(-60 - 0.16 * z, -420 - 0.34 * z, x) * ridged(x / 900 + 3, z / 1100)
        right = 760 * smooth(130 + 0.13 * z, 560 + 0.30 * z, x) * ridged(x / 1000 + 7, z / 1300)
        shore = 5 * smooth(-20, -34, x + 0.06 * z + 10 * (fbm(z / 40, x * 0, 3) - 0.5)) * smooth(330, 250, z)
        return -4 + shore + (left + right) * smooth(180, 700, z) + far(x, z, 1500, 3600, seed=2.3)

    s = Scene(
        143,
        land=land,
        **{**SEA, 'sea': ['#9db4b4', '#2f4d55'], 'swell': 0.25, 'farmland': 0.0},
        horizon=0.36,
        grass=['#77794c', '#4c5236'],
        sky=['#6f8b98', '#b3c1ba', '#f0dcb4'],
        cloud=['#8b9a9e', '#f2e2c4'],
        cover=0.40,
        haze='#b3c2c2',
    )
    s.paint_sky()
    s.paint_land()
    village(s, [(0.04, 185), (0.13, 215), (0.21, 235), (0.08, 262)], wall='#7d3f2c', marks='', tiles='thatch', roof='#6f7440')
    s.crowd(7, (0.02, 0.14), (140, 170))
    s.paint_things()
    r = s.rng

    def fog(c, thick):
        # One bank of it, low on the water and nowhere else, with a tail back down the fjord.
        for _ in range(thick):
            t = r.random() ** 0.7
            x, y = (0.60 + 0.42 * t + 0.03 * math.sin(9 * t)) * W, s.hy + 40 + 250 * t + r.normal(0, 10 + 34 * t)
            k = r.uniform(25, 60) * (0.5 + 1.3 * t)
            c.drawOval(skia.Rect(x - k * 2.4, y - k * 0.45, x + k * 2.4, y + k * 0.45), fill(mix('#a9b8ba', '#e6e6dc', r.random()), 0.075, 8 + 12 * t))

    s.layer(lambda c: fog(c, 190))
    s.layer(lambda c: s.stamp(c, 'rowboat', 0.80 * W, s.hy + 400, 62, shadow=False))
    s.layer(lambda c: fog(c, 28))
    s.layer(lambda c: s.stamp(c, 'rack', 0.165 * W, s.hy + 440, 62))
    s.foreground(
        [(0, 0.74), (0.3, 0.80), (0.65, 0.80), (1, 0.75)], near='#33342c', far='#747458', grass=('#3f4630', '#888a5c'), stones=46, tufts=0.6, light=0.9
    )
    s.near('husbandman7', 0.90, 60, 92, flip=True)
    s.near('goodwife9', 0.83, 50, 88, flip=True)
    s.layer(lambda c: [s.bird(c, r.uniform(0.02, 0.98) * W, r.uniform(70, 430), r.uniform(12, 28), r.normal(0, 0.3), '#ece8da', 0.45) for _ in range(12)])
    return s.finish()


def gunnar():  # Rowed out for the drowned when nobody else would.
    def land(x, z):
        return np.maximum(coast(x, z, 1, 200, 8), -4) + crag(x, z, -900, 2400, 300, 300, 240)

    s = Scene(
        110,
        land=land,
        **{**SEA, 'sea': ['#7a8c82', '#2c4442'], 'swell': 1.0},
        sky=['#2b3236', '#5c6664', '#c2b592'],
        cloud=['#23292d', '#95917e'],
        cover=0.72,
        haze='#7a847c',
    )
    s.paint_sky()
    s.paint_land()
    r = s.rng
    ship(s, 0.74, 215, 'wreck', 1.05, 0.40, dim=0.8, sink=1.6)
    s.paint_things()

    def out(c):
        x, y = 0.165 * W, 985
        s.stamp(c, 'rowboat', x, y, 92, lean=-0.10, shadow=False)
        c.drawOval(skia.Rect(x - 200, y - 4, x + 190, y + 26), fill('#1d302f', 0.45, 8))
        for a, b, l in ((0.30, 905, -0.1), (0.055, 870, 0.2), (0.27, 800, 0.1)):
            s.stamp(c, 'drowned', a * W, b + 78, 84, lean=l, shadow=False, sink=0.98, flip=a > 0.2)
        for _ in range(9):
            s.bird(c, r.uniform(0.03, 0.97) * W, r.uniform(60, 420), r.uniform(14, 28), r.normal(0, 0.4), '#cfcdbd', 0.5)

    s.layer(out)
    s.foreground(
        [(0, 0.79), (0.3, 0.80), (0.65, 0.795), (1, 0.73)],
        near='#2f2a22',
        far='#6a6450',
        grass=('#3a3c28', '#7a7850'),
        stones=40,
        light=0.88,
        tufts=0.5,
    )
    s.near('husbandman7', 0.90, 50, 92, flip=True, hold='torch')
    s.near('goodwife9', 0.83, 44, 88, flip=True)

    def rain(c):
        for _ in range(1300):
            x, y, k = r.uniform(0, W * 1.1), r.uniform(0, H), r.uniform(20, 60)
            c.drawLine(x, y, x - k * 0.5, y + k, pen('#c5cbbf', 1.2, 0.20))

    s.layer(rain)
    s.shine(0.8)
    return s.finish(depth=1.0)


def senara():  # Came ashore in a barrel as a child, wrapped in a sealskin.
    def land(x, z):
        return np.maximum(np.maximum(coast(x, z, -1, 50, 5), coast(x, z, 1, 420, 11)), -4) + crag(x, z, 500, 1700, 90, 110, 130, 0.5)

    s = Scene(
        121,
        land=land,
        **{**SPRING, **SEA, 'sea': ['#a3b8a6', '#4d776f'], 'swell': 0.3, 'farmland': 0.6},
        sky=['#5f8790', '#a9bfae', '#f0dfb2'],
        cloud=['#9aa89c', '#f4e8c8'],
        cover=0.42,
        haze='#b5c6b4',
    )
    s.paint_sky()
    s.paint_land()
    s.castle(0.777, 1700, 2.6)
    village(s, [(0.04, 160), (0.12, 185), (0.03, 215), (0.16, 240), (0.09, 265)], wall='#b0a488', marks='')
    ship(s, 0.70, 330, 'ship2', 1.05)
    ship(s, 0.29, 620, 'ship', 1.1)
    s.crowd(9, (0.02, 0.2), (125, 180))
    s.plant(1200, 150, 2500, ['bush', 'leafy'], tall=(4, 8))
    s.paint_things()
    r = s.rng
    s.foreground(
        [(0, 0.74), (0.3, 0.80), (0.65, 0.78), (1, 0.735)], near='#8a7448', far='#c4ae78', grass=('#6d6a3c', '#a89c60'), tufts=0.45, stones=22
    )
    s.near('seal', 0.77, 44, 88)
    s.near('seal', 0.915, 78, 112, flip=False)
    s.near('barrel', 0.155, 150, 190)
    s.layer(lambda c: [s.bird(c, r.uniform(0, 1) * W, r.uniform(50, 420), r.uniform(12, 26), r.normal(0, 0.3), '#ece6d2', 0.45) for _ in range(11)])
    return s.finish()


def nell():  # Sold winds to sailors, tied up in a knotted cord.
    def land(x, z):
        return (
            np.maximum(
                -4 + 40 * smooth(-30, 90, z - (1050 + 0.12 * x + 130 * (fbm(x / 160, z / 200, 4) - 0.5))) * (0.5 + fbm(x / 200, z / 200, 4)), -4
            )
            + crag(x, z, 900, 2600, 560, 500, 300)
            + far(x, z, 800, 4000)
        )

    s = Scene(
        132,
        land=land,
        **{**SEA, 'sea': ['#8a9686', '#33504c'], 'swell': 0.8},
        sky=['#4e4a44', '#a08a6c', '#efcf9c'],
        cloud=['#544a45', '#e8c698'],
        cover=0.62,
        haze='#b09f80',
    )
    s.paint_sky()
    s.paint_land()
    r = s.rng
    for i in range(34):
        s.house(
            r.uniform(0.02, 0.98),
            r.uniform(1150, 1330),
            r.uniform(12, 24),
            12,
            r.uniform(8, 16),
            r.uniform(-0.6, 0.8),
            ['#a5835a', '#9a6248', '#b9a47c'][i % 3],
            ['#8c4a30', '#5d5048'][i % 2],
            '',
            'tile',
        )
    s.church(0.22, 1290, 2.4)
    s.church(0.75, 1300, 2.0)
    s.tower(0.93, 1130, 22, 34, 0, battle=True)
    s.tower(0.04, 1130, 20, 30, 0, battle=True)
    for u, z, n, b, l in (
        (0.125, 128, 'ship', 1.05, 0.07),
        (0.875, 150, 'ship2', 1.05, 0.08),
        (0.72, 240, 'ship3', 1.1, 0.06),
        (0.285, 250, 'ship2', 1.1, 0.05),
        (0.06, 300, 'ship3', 1.1, 0.06),
        (0.18, 420, 'ship', 1.1, 0.05),
        (0.84, 380, 'ship', 1.1, 0.07),
        (0.66, 560, 'ship', 1.2, 0.05),
        (0.94, 330, 'ship3', 1.1, 0.05),
    ):
        ship(s, u, z, n, b, l)
    s.paint_things()
    s.foreground([(0, 0.79), (0.3, 0.81), (0.65, 0.80), (1, 0.775)], near='#4a3a26', far='#8f7d56', stones=12, tufts=0.8)

    def quay(c):
        x, y = 0.87 * W, 1500
        sh = skia.GradientShader.MakeLinear(
            [skia.Point(x - 24, 0), skia.Point(x + 26, 0)], [ink(k) for k in ('#6a5030', '#94754a', '#5a4228', '#241a10')], [0, 0.25, 0.6, 1]
        )
        c.drawOval(skia.Rect(x - 40, y - 2, x + 90, y + 36), fill('#120d08', 0.5, 7))
        c.drawPath(
            curve(
                [
                    (x - 24, y + 20),
                    (x - 22, y - 100),
                    (x - 20, y - 212),
                    (x + 4, y - 224),
                    (x + 26, y - 212),
                    (x + 25, y - 100),
                    (x + 27, y + 20),
                    (x, y + 28),
                ]
            ),
            skia.Paint(AntiAlias=True, Shader=sh),
        )
        for _ in range(90):
            a, b = r.uniform(-20, 22), r.uniform(0, 195)
            c.drawLine(x + a, y - b, x + a + r.normal(0, 1), y - b - r.uniform(8, 32), pen(['#3a2a18', '#a5865a'][int(r.integers(2))], 1.3, 0.5))

        def cord(p):
            c.drawPath(curve([(a + 3, b + 5) for a, b in p], False), pen('#1a120a', 13, 0.5))
            c.drawPath(curve(p, False), pen('#6d5630', 13))
            c.drawPath(curve([(a - 2, b - 2) for a, b in p], False), pen('#b89f6c', 6))
            m = skia.PathMeasure(curve(p, False), False)
            q = 0
            while q < m.getLength():
                pt, tn = m.getPosTan(q)[:2] if len(m.getPosTan(q)) > 1 else (None, None)
                c.drawLine(pt.x() - 5, pt.y() - 4, pt.x() + 4, pt.y() + 5, pen('#4a3820', 1.8, 0.8))
                q += 8

        for i in range(4):
            cord([(x - 27, y - 130 + i * 14), (x, y - 118 + i * 14), (x + 31, y - 132 + i * 14)])
        cord([(x + 25, y - 85), (x + 60, y - 40), (x + 75, y + 20), (x + 45, y + 55), (x - 20, y + 62), (x - 90, y + 50)])
        for a, b in ((x + 66, y - 18), (x + 50, y + 50), (x - 30, y + 61)):
            cord([(a - 9, b - 8), (a + 10, b - 5), (a + 8, b + 10), (a - 10, b + 8), (a - 7, b - 9), (a + 11, b + 6)])  # Three knots.
        for _ in range(9):
            s.bird(c, r.uniform(0.02, 0.98) * W, r.uniform(40, 380), r.uniform(12, 26), 0.3, '#d8d0b8', 0.5)

    s.layer(quay)
    s.near('keg', 0.085, 120, 125)
    s.near('keg', 0.15, 80, 118)
    s.near('husbandman6', 0.235, 40, 92)
    return s.finish()


# --- Augurs: high places and birds ----------------------------------------


def faolan():  # Raised by a falconer, and by the falcons. Sees best from above.
    def land(x, z):
        return (
            river(roll(x, z, 30, 420), x, z, 60 + 0.10 * z + 260 * np.sin(z / 800), 24 + z * 0.012)
            + crag(x, z, -430, 800, 210, 220, 330, 0.6, 2.6)
            + crag(x, z, 640, 1300, 260, 300, 420, 0.65, 2.6)
            + crag(x, z, 1500, 2600, 600, 500, 700, 0.6)
            + far(x, z, 2300, 4200, 3600)
        )

    s = Scene(
        143,
        land=land,
        eye=150.0,
        reach=6500.0,
        **{
            **AUTUMN,
            'fields': ['#94743c', '#83693a', '#77693c', '#9d7c44', '#6d6036'],
            'hedges': 0.3,
            'sky': ['#3f6f82', '#8fb0ae', '#efe0b8'],
            'cloud': ['#7d9498', '#f2e6c8'],
            'cover': 0.42,
            'haze': '#9db8b8',
        },
    )
    s.paths = [([(0.60, 300), (0.68, 420), (0.72, 600), (0.74, 800), (0.70, 1200)], 7)]
    s.paint_sky()
    s.paint_land()
    s.castle(0.875, 1270, 1.7)
    village(s, [(0.70, 520), (0.76, 560), (0.82, 540), (0.74, 620), (0.80, 660), (0.70, 700), (0.27, 900), (0.31, 950)], long=16, wide=10, high=6)
    s.church(0.77, 740, 1.6)
    s.plant(6000, 330, 6500, ['autumn', 'fir', 'fir', 'leafy'], tall=(12, 24))
    s.paint_things()
    s.foreground([(0, 0.66), (0.18, 0.74), (0.34, 0.80), (0.7, 0.81), (0.88, 0.77), (1, 0.70)], near='#4a3a26', far='#93805a', stones=26, tufts=0.7)
    s.layer(
        lambda c: [
            s.stamp(c, 'falcon', x * W, y, k, flip=f, shadow=False, lean=l)
            for x, y, k, f, l in (
                (0.21, 400, 170, False, 0),
                (0.80, 235, 105, True, 0.3),
                (0.93, 480, 70, False, 0.5),
                (0.09, 170, 58, True, -0.2),
                (0.34, 90, 45, False, 0),
            )
        ]
    )

    def perch(c):
        x, y = 1420, 1440
        c.drawLine(x + 5, y + 20, x + 5, y - 130, pen('#241a10', 20))
        c.drawLine(x, y + 20, x, y - 130, pen('#5a4228', 13))
        c.drawLine(x - 62, y - 128, x + 62, y - 134, pen('#241a10', 21))
        c.drawLine(x - 62, y - 131, x + 62, y - 137, pen('#6d5232', 13))
        s.stamp(c, 'hawk', x, y - 138, 250, flip=True, shadow=False)

    s.layer(perch)
    return s.finish()


def delia():  # Played Diana in a masque, and walked out into the forest. The Reeve's hounds went too.
    def land(x, z):
        h = river(roll(x, z, 10, 280), x, z, -6 - 0.15 * z, 9 + z * 0.02)
        return h + crag(x, z, 420, 1100, 330, 300, 120, 0.4) + far(x, z, 700, 4600, seed=1.7)

    def deep(x, z, h):  # The forest is all on one side, and the Reeve's house on the other.
        return x > -0.03 * z

    s = Scene(
        232,
        land=land,
        horizon=0.34,
        woods=0.95,
        farmland=0.3,
        **{**SUMMER, 'sky': ['#2f5060', '#7f9c94', '#eccf94'], 'cloud': ['#4d6468', '#e0b888'], 'cover': 0.34, 'haze': '#8fa59c', 'sun': [-0.8, 0.45, 0.1]},
    )
    s.paths = [([(0.10, 55), (0.13, 110), (0.10, 150), (0.12, 200)], 3)]
    s.paint_sky()
    s.paint_land()
    s.house(0.10, 215, 44, 13, 13, 0.12, '#b8a07c', '#5a5458', '', 'tile', True, True, pitch=1.1)
    s.tower(0.005, 212, 9, 27, 11, '#b09874', '#50565a', 0.12, lit=True)
    s.tower(0.205, 222, 9, 27, 11, '#b09874', '#50565a', 0.12, lit=True)
    s.crowd(26, (0.02, 0.25), (135, 190), ['redhat', 'duellist', 'fairy1', 'goodwife4', 'goodwife7'], 1.6)
    for i in range(7):  # They have come out with torches to look.
        s.put(0.05 + i * 0.03, 150 - i * 6, ['husbandman1', 'husbandman5', 'husbandman8'][i % 3], 1.6, hold='torch')
    for u, z, k in ((0.68, 122, 'hind'), (0.75, 128, 'hind_graze')):
        s.put(u, z, k, 1.6)
    s.plant(9000, 140, 3500, ['leafy', 'leafy', 'fir'], where=deep, tall=(11, 21))
    s.plant(900, 150, 3500, ['leafy', 'bush'], tall=(6, 12))
    s.paint_things()
    s.dusk('#b4c8d4', 0.90, 0.75)

    def new_moon(c):
        x, y, r = 400, 190, 46
        c.drawCircle(x, y, r * 2.6, fill('#dfe2c4', 0.16, 40))
        whole, bite = skia.Path(), skia.Path()
        whole.addCircle(x, y, r)
        bite.addCircle(x + 17, y - 13, r * 0.93)
        c.drawPath(skia.Op(whole, bite, skia.kDifference_PathOp), fill('#f1e9c6'))

    s.layer(new_moon, s.depth > 1e8)
    s.foreground([(0, 0.76), (0.3, 0.80), (0.65, 0.80), (1, 0.73)], near='#26291c', far='#5d6238', grass=('#2c3a20', '#76804a'), light=0.85, tufts=1.4)
    trunk(s, 1545, 1330, 1250, -0.04, bark='#241d17', leaves=('#1f2c1a', '#66733c', 5))
    s.near('hound', 0.745, 80, 140, dim=0.92, flip=True)
    s.near('hound2', 0.90, 185, 155, dim=0.88, flip=True)
    s.near('hound', 0.20, 130, 150, dim=0.92)
    s.shine(0.85)
    return s.finish(warm='#eee8d4', mute=0.12)


def sibyl():  # Blind from birth, and has read every book in the college.
    def land(x, z):
        return (
            river(roll(x, z, 16, 300), x, z, 22 + 0.10 * z + 60 * np.sin(z / 250), 13 + z * 0.016)
            + crag(x, z, -118, 330, 78, 80, 36, 0.3)
            + crag(x, z, 1200, 2300, 460, 460, 560, 0.65)
            + far(x, z, 1900, 4000)
        )

    s = Scene(154, land=land, **WINTER)
    s.paths = [([(0.30, 55), (0.27, 130), (0.32, 190), (0.22, 250), (0.18, 290)], 3)]
    s.paint_sky()
    s.paint_land()
    s.house(0.155, 318, 34, 13, 13, 0.3, '#a3917a', '#6a5a50', '', 'tile', True, True, pitch=1.2)
    s.tower(0.075, 305, 10, 34, 16, '#a3917a', '#50565a', 0.3, lit=True)
    s.tower(0.245, 312, 8, 24, 11, '#98876f', '#50565a', 0.3, lit=True)
    s.house(0.20, 285, 16, 9, 8, 1.2, '#a58468', '#6a5a50', 'timber', 'tile', True)
    village(s, [(0.06, 135), (0.16, 160), (0.03, 190), (0.68, 180), (0.76, 205), (0.70, 250), (0.86, 240), (0.93, 280)])
    s.church(0.80, 330)
    s.fence([(0.0, 105), (0.10, 110), (0.20, 122), (0.25, 140)])
    s.crowd(26, (0.50, 0.72), (130, 330))
    s.crowd(9, (0.05, 0.34), (100, 150))
    s.plant(2600, 110, 4500, ['bare', 'bush', 'fir'], tall=(6, 13))
    s.paint_things()
    s.foreground([(0, 0.74), (0.3, 0.795), (0.62, 0.79), (1, 0.70)], snow=('#e9e4d2', '#87918b'), tufts=0.3)
    trunk(s, 1455, 1230, 1230, -0.05, birds=9)
    trunk(s, 1300, 1290, 820, 0.02, birds=3)
    s.near('books', 0.165, 190, 235)
    return s.finish()


def rafe():  # Spied on two feuding Reeves, each for the other, until the rooks told them both.
    def land(x, z):
        return (
            river(roll(x, z, 14, 300), x, z, 0 + 50 * np.sin(z / 230), 11 + z * 0.018)
            + crag(x, z, -152, 500, 95, 105, 72, 0.45)
            + crag(x, z, 156, 500, 95, 105, 78, 0.45)
            + far(x, z, 900, 4500)
        )

    s = Scene(165, land=land, **{**AUTUMN, 'sky': ['#55656a', '#9c9c86', '#ead09a'], 'cloud': ['#4c5458', '#d8bf92'], 'cover': 0.52})
    s.paths = [
        ([(0.30, 55), (0.22, 120), (0.24, 190), (0.18, 300), (0.20, 420)], 3.5),
        ([(0.68, 55), (0.76, 120), (0.75, 190), (0.78, 300), (0.80, 420)], 3.5),
    ]
    s.paint_sky()
    s.paint_land()
    r = s.rng
    s.castle(0.205, 480, 1.4, '#a5907a', '#8a3a28')
    s.castle(0.80, 480, 1.4, '#8f948c', '#35505e')
    village(s, [(0.07, 170), (0.16, 195), (0.05, 230), (0.30, 260), (0.84, 165), (0.93, 190), (0.87, 235), (0.70, 255)])
    for i in range(16):
        s.put(0.23 + r.normal(0, 0.02), 108 + i * 4, ['soldier1', 'redhat'][i % 2], 1.4, hold='pike' if i else 'banner', colour='#a03826')
        s.put(
            0.765 + r.normal(0, 0.02), 108 + i * 4, ['soldier2', 'soldier3'][i % 2], 1.4, flip=True, hold='pike' if i else 'banner', colour='#3f6470'
        )
    s.plant(2600, 130, 4200, ['autumn', 'bare', 'bush'], tall=(6, 12))
    s.paint_things()
    s.foreground([(0, 0.72), (0.3, 0.79), (0.65, 0.795), (1, 0.725)], leaves=110)
    trunk(s, 25, 1290, 1000, -0.05, 0.8, birds=9)
    trunk(s, 1575, 1290, 1050, 0.06, 0.8, birds=9)
    s.layer(
        lambda c: [
            s.bird(c, x * W + r.normal(0, 60), y * H + r.normal(0, 40), r.uniform(18, 38), r.normal(0, 0.5), flap=r.uniform(0.25, 0.7))
            for x, y in [
                (0.30, 0.10),
                (0.36, 0.07),
                (0.24, 0.2),
                (0.70, 0.08),
                (0.64, 0.13),
                (0.75, 0.2),
                (0.5, 0.05),
                (0.43, 0.1),
                (0.58, 0.06),
                (0.80, 0.3),
                (0.2, 0.31),
            ]
            for _ in range(2)
        ]
    )
    for n, u, d, k, f in (('raven', 0.19, 130, 150, False), ('raven2', 0.28, 190, 155, False), ('raven', 0.79, 150, 150, True)):
        s.near(n, u, d, k, flip=f)
    return s.finish()


def tamsin():  # Foretold a hanging, and was asked how. Left the day before it.
    def land(x, z):
        return (
            river(roll(x, z, 14, 280), x, z, 18 + 0.12 * z + 40 * np.sin(z / 200), 9 + z * 0.016)
            + crag(x, z, -1050, 2300, 420, 420, 330)
            + crag(x, z, 760, 1500, 330, 330, 210, 0.5)
            + far(x, z, 800, 4500)
        )

    s = Scene(176, land=land, **{**SUMMER, 'sky': ['#6a8a8c', '#a9b8a0', '#f0dcaa'], 'cloud': ['#7d8a84', '#efe0ba'], 'cover': 0.46, 'woods': 0.55})
    s.paths = [([(0.30, 55), (0.22, 115), (0.27, 150), (0.17, 190), (0.20, 260)], 3.5)]
    s.paint_sky()
    s.paint_land()
    village(s, [(0.05, 125), (0.14, 145), (0.34, 175), (0.06, 180), (0.19, 205), (0.29, 225), (0.10, 250)])
    s.church(0.13, 300, 1.2)
    s.castle(0.87, 1450, 2.0)
    s.crowd(30, (0.02, 0.34), (98, 170))
    s.fence([(0.0, 98), (0.09, 102), (0.17, 112)])
    for i in range(9):
        s.haycock(0.60 + (i % 3) * 0.035 + i * 0.004, 125 + i * 9)
    s.crowd(6, (0.58, 0.70), (115, 180))
    s.plant(3800, 120, 4500, ['leafy', 'leafy', 'bush'], tall=(7, 14))
    s.paint_things()
    s.foreground([(0, 0.75), (0.3, 0.80), (0.62, 0.79), (1, 0.69)], tufts=1.1)
    s.near('gallows', 0.855, 95, 128)
    for n, u, d, f in (
        ('husbandman5', 0.055, 40, False),
        ('goodwife5', 0.115, 34, True),
        ('husbandman7', 0.185, 40, False),
        ('goodwife9', 0.25, 30, True),
        ('child4', 0.305, 48, False),
    ):
        s.near(n, u, d, 86 if n[0] != 'c' else 56, flip=f)
    return s.finish()


def phoebe():  # Woke on the plinth of a ruined temple. The village below is still looking for its statue.
    def land(x, z):  # The temple is on a green shelf to the right, and the village in the valley to the left.
        shelf = 20 * smooth(-25, 75, x) * smooth(60, 135, z) * smooth(420, 200, z)
        return roll(x, z, 7, 300) + shelf + crag(x, z, -900, 2100, 380, 420, 300, 0.45) + far(x, z, 620, 5000, seed=9.1)

    s = Scene(305, land=land, horizon=0.32, woods=0.5, **{**SPRING, 'sky': ['#5a93b4', '#a9cbd0', '#f2e3bd'], 'cloud': ['#8ba0a8', '#fbf0d8'], 'cover': 0.30, 'haze': '#a9c0bf', 'sun': [-0.6, 0.6, -0.35]})
    s.paths = [([(0.40, 55), (0.33, 110), (0.24, 160), (0.17, 230)], 3.0)]
    s.paint_sky()
    s.paint_land()
    village(s, [(0.05, 210), (0.14, 235), (0.24, 220), (0.09, 275), (0.19, 300), (0.29, 290)])
    s.church(0.12, 350, 1.1)
    s.crowd(22, (0.02, 0.38), (108, 190), None, 1.5)
    s.kept.append((0.80, 150, 34))
    s.plant(3600, 230, 4200, ['leafy', 'fir', 'bush'], tall=(7, 14))
    s.paint_things()
    r = s.rng

    def column(c, x, y, wide, tall, whole):
        """A fluted column of old marble, with its capital if it is still up."""
        half = wide / 2
        top = y - tall
        jag = [(x - half * 0.88, top)] + ([(x - half * 0.3, top - wide * 0.22), (x + half * 0.15, top + wide * 0.16)] if not whole else []) + [(x + half * 0.88, top + (0 if whole else wide * 0.35))]
        c.drawPath(poly([(x - half, y), *jag, (x + half, y)]), fill('#cfc4a4'))
        for i in range(7):
            a = (i + 0.5) / 7 * 2 - 1
            c.drawLine(x + a * half * 0.97, y - 3, x + a * half * 0.86, top + (wide * 0.35 if not whole else 4), pen(mix('#e8dfc2', '#6f6a58', smooth(-0.7, 0.9, a)), wide * 0.085, 0.75))
        c.drawRect(skia.Rect(x - half * 1.3, y - wide * 0.20, x + half * 1.3, y + wide * 0.10), fill('#b9ae90'))
        if whole:
            c.drawPath(poly([(x - half * 0.9, top), (x - half * 1.35, top - wide * 0.30), (x + half * 1.35, top - wide * 0.30), (x + half * 0.9, top)]), fill('#bfb494'))
            c.drawRect(skia.Rect(x - half * 1.5, top - wide * 0.52, x + half * 1.5, top - wide * 0.28), fill('#d8cdac'))
        for _ in range(int(tall / 9)):  # Ivy, from the ground up.
            f = r.random() ** 2
            k = r.uniform(0.06, 0.13) * wide
            c.drawOval(skia.Rect.MakeXYWH(x + r.uniform(-1.1, 0.7) * half, y - f * tall * 0.8, k * 1.6, k), fill(mix('#34461f', '#7d9344', r.random()), 0.95))

    z = 150
    gx, gy = s.at(s.x_at(0.80, z), z)
    k = F / z

    def temple(c):
        c.drawPath(poly([(gx - 21 * k, gy + 1.6 * k), (gx - 19.5 * k, gy - 0.6 * k), (gx + 19.5 * k, gy - 0.6 * k), (gx + 21 * k, gy + 1.6 * k)]), fill('#a99f82'))
        for i in range(3):
            c.drawLine(gx - (21 - i * 0.6) * k, gy + (1.6 - i * 0.7) * k, gx + (21 - i * 0.6) * k, gy + (1.6 - i * 0.7) * k, pen('#6c6652', 2, 0.7))
        for i, (at, tall, whole) in enumerate(((-17, 14, True), (-11.5, 14, True), (-6, 14, True), (6, 5, False), (11.5, 9, False), (17, 3, False))):
            column(c, gx + at * k, gy - 0.6 * k, 2.2 * k, tall * k, whole)
        # What is left of the roof lies over the three that stand.
        y = gy - 0.6 * k - 14 * k - 1.15 * k
        c.drawPath(poly([(gx - 19 * k, y), (gx - 19 * k, y - 1.8 * k), (gx - 5.2 * k, y - 1.8 * k), (gx - 3.6 * k, y - 0.7 * k), (gx - 4.4 * k, y)]), fill('#cbbf9d'))
        c.drawPath(poly([(gx - 19.6 * k, y - 1.8 * k), (gx - 9.5 * k, y - 5.6 * k), (gx - 7.6 * k, y - 4.0 * k), (gx - 6.0 * k, y - 1.8 * k)]), fill('#b8ac8b'))
        c.drawLine(gx - 19 * k, y - 1.8 * k, gx - 5.2 * k, y - 1.8 * k, pen('#746c55', 3, 0.8))

    s.layer(temple)
    for u, dy, n, big, f in ((0.695, 12, 'husbandman3', 1.6, False), (0.735, 16, 'goodwife6', 1.55, True), (0.905, 14, 'husbandman7', 1.6, True)):
        s.layer(lambda c, u=u, dy=dy, n=n, big=big, f=f: s.stamp(c, n, u * W, gy + 1.6 * k + dy, big * k, f, z))
    s.foreground([(0, 0.75), (0.3, 0.80), (0.65, 0.80), (1, 0.75)], near='#3a3d1e', far='#7f8a44', grass=('#46581f', '#a3ae58'), tufts=1.3, stones=9)

    def plinth(c):
        """Two clean footprints in the moss, and nobody on it."""
        x, y = on_hill(s, 0.115, 175)
        w, h = 125, 190
        c.drawOval(skia.Rect(x - w * 1.25, y - 22, x + w * 1.7, y + 34), fill('#14160c', 0.5, 14))
        c.drawRect(skia.Rect(x - w, y - 34, x + w, y + 12), fill('#a89d80'))
        c.drawRect(skia.Rect(x - w * 0.84, y - h, x + w * 0.84, y - 34), fill('#c2b797'))
        c.drawRect(skia.Rect(x + w * 0.30, y - h, x + w * 0.84, y - 34), fill('#7d7660', 0.45, 12))
        c.drawRect(skia.Rect(x - w * 0.62, y - h + 34, x + w * 0.62, y - 58), pen('#857c62', 4, 0.8))
        c.drawPath(poly([(x - w, y - h), (x - w * 0.86, y - h - 46), (x + w * 0.86, y - h - 46), (x + w, y - h)]), fill('#d9cfb0'))
        c.drawRect(skia.Rect(x - w, y - h, x + w, y - h + 20), fill('#b4a98a'))
        for _ in range(520):
            a, b = r.uniform(-0.95, 0.95), r.uniform(0, 1)
            px, py = x + a * w * (0.88 + 0.1 * (1 - b)), y - h - 46 * b
            if any(((px - x - o) / 24) ** 2 + ((py - (y - h - 23)) / 12) ** 2 < 1 for o in (-34, 32)):
                continue
            q = r.uniform(3, 8)
            c.drawOval(skia.Rect.MakeXYWH(px, py, q * 1.7, q * 0.8), fill(mix('#4b5f25', '#93a450', r.random()), 0.9))
        for _ in range(150):
            a = r.uniform(-1, 1)
            q = r.uniform(3, 7)
            c.drawOval(skia.Rect.MakeXYWH(x + a * w * 0.95, y - h + r.random() ** 2.2 * h * 0.8, q * 1.4, q), fill(mix('#3f5220', '#8b9c49', r.random()), 0.85))

    s.layer(plinth)
    s.near('hen', 0.27, 62, 78)
    return s.finish()


# --- Warlocks: the dark, and those at home in it --------------------------

NIGHT = dict(sky=['#4a5564', '#7f8790', '#c2bba2'], cloud=['#4a5058', '#c9c4ae'], haze='#8d949a', sun=[-0.55, 0.55, -0.1])


def vane():  # Finished the college's last course. Has not cast a shadow since.
    # Low, wooded country under a wide sky, so that nothing in it looks like Faolan's.
    def land(x, z):
        return (
            roll(x, z, 12, 330)
            + 5
            + river(np.full_like(x, 8.0), x, z, 34 + 0.24 * z + 40 * np.sin(z / 240), 12 + z * 0.02)
            - 8
            + crag(x, z, -150, 400, 74, 90, 34, 0.35, 3.2)
            + smooth(2500, 9000, z) * 120 * fbm(x / 3000, z / 3000, 3)
        )

    s = Scene(187, land=land, horizon=0.36, woods=0.7, **{**AUTUMN, **NIGHT, 'cover': 0.5, 'farmland': 0.4})
    s.paths = [([(0.30, 55), (0.33, 110), (0.27, 170), (0.30, 250), (0.17, 330)], 3.5)]
    s.paint_sky()
    s.paint_land()
    s.castle(0.155, 385, 2.5, '#6a6068', '#2e2a34', lit=True, dark=True)
    village(s, [(0.93, 230), (0.86, 260)], lit=True)
    for i in range(7):
        s.put(0.325 - i * 0.008, 105 + i * 11, 'monk1' if i % 2 else 'monk2', 1.7, hold='torch' if i % 3 == 0 else None)
    s.plant(5500, 130, 3800, ['fir', 'bare', 'fir'], tall=(8, 17))
    s.paint_things()
    s.dusk('#a8b4ce', 0.92, 0.5)
    s.moon(1300, 250, 74)
    s.foreground(
        [(0, 0.76), (0.3, 0.80), (0.65, 0.79), (1, 0.73)], near='#262630', far='#5f6068', grass=('#2c3032', '#70766c'), light=0.78, tufts=0.8
    )

    def shadows(c):  # Everything else here has one, and it is too long.
        for u, d, h in ((0.075, 95, 0.85), (0.80, 60, 0.85), (0.93, 110, 1)):
            x, y = on_hill(s, u, d)
            c.drawPath(
                curve(
                    [
                        (x + 42 * h, y),
                        (x - 120 * h, y + 80 * h),
                        (x - 330 * h, y + 215 * h),
                        (x - 400 * h, y + 205 * h),
                        (x - 180 * h, y + 60 * h),
                        (x - 42 * h, y - 6),
                    ]
                ),
                fill('#06060b', 0.66, 6),
            )

    s.layer(shadows)
    s.near('stone4', 0.075, 100, 112, dim=0.62, shadow=False, flip=True)
    s.near('stone2', 0.80, 66, 104, dim=0.62, shadow=False, flip=True)
    s.near('stone1', 0.93, 118, 108, dim=0.62, shadow=False, flip=True)
    s.shine(0.8)
    return s.finish(warm='#ece6d4', mute=0.1)


def sidony():  # Left a convent by the window, with the one book she had been told not to open.
    def land(x, z):  # A fen, with the convent on the only dry ground in it, and a causeway out.
        isle = 13 * np.exp(-(((x - 58) / 62) ** 2) - ((z - 235) / 48) ** 2)
        bank = 3.6 * smooth(9, 4, np.abs(x - (40 - 0.62 * (235 - z)) - 5 * np.sin(z / 18))) * smooth(245, 215, z)
        islets = 3.4 * smooth(0.50, 0.62, fbm(x / 46 + 4, z / 30, 4)) * smooth(80, 110, z)
        shore = 9 * smooth(700, 1500, z + 160 * (fbm(x / 300, z / 200, 3) - 0.5))
        return -2.2 + isle + np.maximum(bank, islets) + shore + smooth(3000, 9000, z) * 60 * fbm(x / 3000, z / 3000, 3)

    dawn = dict(sky=['#4d5a72', '#93919b', '#e2b98e'], cloud=['#565b6c', '#d9b29a'], cover=0.46, haze='#a39ca0', sun=[0.7, 0.35, 0.3])
    s = Scene(211, land=land, horizon=0.38, **{**dawn, 'grass': ['#7d7650', '#4f4f36'], 'sea': ['#b3a3a0', '#4b5364'], 'farmland': 0.0, 'woods': 0.3, 'leaf': ['#343626', '#7a7650']})
    s.paint_sky()
    s.paint_land()
    # The church, the long range beside it with every window lit, and the gate.
    s.house(0.775, 232, 34, 10, 9, 0.12, '#a59a86', '#5a5560', '', 'tile', True, True, pitch=1.2)
    s.church(0.665, 240, 1.5, 0.2, '#a79c88', '#55525e', lit=True)
    s.house(0.865, 226, 12, 8, 6, 1.2, '#9a8d76', '#6a5648', '', 'tile', True, True)
    # They have found the window open.
    for i in range(11):
        z = 206 - i * 9.5
        x = 40 - 0.62 * (235 - z) + 5 * math.sin(z / 18)
        s.put(0.5 + x * F / (z * W), z, ['monk1', 'monk2'][i % 2], 1.75, hold='torch' if i % 2 == 0 else None, flip=True)
    s.plant(900, 140, 3500, ['bush', 'bare', 'bush', 'leafy'], tall=(3, 8))
    s.paint_things()
    r = s.rng

    def mist(c):
        for _ in range(130):
            x, y = r.uniform(-0.05, 1.05) * W, s.hy + r.uniform(8, 250) ** 1.0
            k = r.uniform(30, 90)
            c.drawOval(skia.Rect(x - k * 3, y - k * 0.22, x + k * 3, y + k * 0.22), fill(mix('#b9aeb2', '#ecd9c4', r.random()), 0.06, 9))

    s.layer(mist)
    s.dusk('#d6cbd8', 0.92, 0.8)
    s.foreground([(0, 0.76), (0.3, 0.80), (0.65, 0.81), (1, 0.76)], near='#2b2a26', far='#6b664c', grass=('#3a3b28', '#8a8258'), tufts=1.1, light=0.85)

    def reeds(c):  # Taller than a person, which is why she isn't caught.
        for u0, u1, n in ((-0.02, 0.20, 150), (0.86, 1.02, 110)):
            for _ in range(n):
                u = r.uniform(u0, u1)
                x, y = float(np.clip(u, 0, 0.999)) * W, s.edge[int(np.clip(u, 0, 0.999) * W)] + r.uniform(40, 190)
                tall, lean = r.uniform(230, 480), r.normal(30, 26)
                shade = mix('#3b3a24', '#a4925c', r.random())
                c.drawPath(curve([(x, y), (x + lean * 0.3, y - tall * 0.55), (x + lean, y - tall)], False), pen(shade, r.uniform(2, 4.5)))
                if r.random() < 0.45:
                    c.save()
                    c.translate(x + lean, y - tall)
                    c.rotate(math.degrees(math.atan2(lean * 0.7, tall * 0.45)))
                    c.drawOval(skia.Rect(-6, -34, 6, 34), fill(mix('#3a2416', '#6f4a2a', r.random())))
                    c.restore()

    s.layer(reeds)
    s.near('raven', 0.245, 70, 150, shadow=False)
    s.shine(0.8)
    return s.finish(warm='#f2e2d2', mute=0.12)


def hester():  # Nobody has seen what is under the mask, and one of them asked.
    def land(x, z):
        return roll(x, z, 4, 300) + far(x, z, 700, 4000)

    s = Scene(198, land=land, horizon=0.24, **{**AUTUMN, **NIGHT, 'cover': 0.52, 'farmland': 0, 'grass': ['#8a7450', '#6a583c']})
    s.paint_sky()
    s.paint_land()
    for i, (u, z) in enumerate(
        (
            (0.02, 104),
            (0.09, 128),
            (0.17, 152),
            (0.24, 182),
            (0.30, 218),
            (0.355, 260),
            (0.98, 104),
            (0.915, 128),
            (0.84, 152),
            (0.765, 182),
            (0.71, 218),
            (0.655, 260),
            (0.42, 290),
            (0.62, 290),
        )
    ):
        s.house(
            u,
            z,
            10,
            11,
            11 + i % 3 * 2,
            (-0.25 if u < 0.5 else 0.25) + math.pi / 2,
            ['#a5835a', '#9a5a44', '#b9a47c', '#8a6a4a'][i % 4],
            ['#7a4030', '#5a4a40'][i % 2],
            ['timber', 'brick'][i % 2],
            'tile',
            True,
            stepped=i % 2 == 1,
            pitch=1.5,
        )
    s.church(0.53, 360, 2.0, lit=True)
    bx, by = s.at(s.x_at(0.73, 112), 112)
    s.add(112, lambda c: s.flames(c, bx, by, 115, 180, 6))
    folk = [a + str(i) for a in ('husbandman', 'goodwife') for i in range(10)] + ['beak', 'masker2', 'masker3', 'redhat', 'fairy1'] * 2
    s.crowd(150, ((0.0, 0.37), (0.62, 1)), (86, 215), folk, 1.35)
    s.crowd(9, ((0.05, 0.3), (0.66, 0.95)), (90, 160), ['husbandman5', 'husbandman0'], 1.4, 'torch')
    s.paint_things()
    s.dusk('#c0b0be', 0.86, 0.85)
    s.moon(1130, 130, 38)
    s.foreground(
        [(0, 0.79), (0.3, 0.81), (0.65, 0.81), (1, 0.79)],
        near='#2c2620',
        far='#75624c',
        grass=('#4a3d2c', '#7a6849'),
        tufts=0.05,
        stones=22,
        light=0.95,
    )
    for n, u, d, k, f in (
        ('beak', 0.085, 85, 128, False),
        ('redhat', 0.225, 58, 118, True),
        ('masker2', 0.92, 85, 130, False),
        ('fairy1', 0.79, 52, 118, False),
        ('child4', 0.30, 70, 74, True),
    ):
        s.near(n, u, d, k, flip=f, dim=0.85)
    s.lights.append((bx, by + 20, 300, '#b8642a'))
    s.shine(0.8)
    return s.finish(mute=0.1)


def crispin():  # Cheated at cards with a stranger at a crossroads, and won.
    def land(x, z):
        return roll(x, z, 14, 300) + crag(x, z, -700, 1700, 330, 330, 210) + far(x, z, 900, 4200, seed=3.0)

    s = Scene(
        209,
        land=land,
        **{
            **AUTUMN,
            'sky': ['#3a3c42', '#7d6660', '#dc9058'],
            'cloud': ['#2e2c32', '#c0745a'],
            'cover': 0.58,
            'haze': '#8a7468',
            'sun': [-0.8, 0.45, 0.1],
        },
    )
    s.paths = [
        ([(-0.05, 106), (0.20, 112), (0.42, 118), (0.66, 126), (0.84, 150), (1.05, 190)], 4),
        ([(0.55, 76), (0.50, 96), (0.42, 118), (0.36, 150), (0.40, 210), (0.32, 330), (0.36, 600)], 4),
    ]
    s.paint_sky()
    s.paint_land()
    s.house(0.86, 128, 14, 9, 6.5, -0.4, '#a58a62', '#6a4a30', 'timber', 'thatch', True, smoke=True)
    s.house(0.965, 150, 10, 7, 3.2, 0.5, '#8a6a4a', '#6a4a30')
    village(s, [(0.08, 230), (0.15, 260), (0.05, 290)], lit=True)
    s.put(0.72, 122, 'cart', 1.5)
    s.put(0.80, 112, 'draught', 1.3)
    s.crowd(9, (0.70, 0.95), (100, 122))
    s.fence([(0.0, 125), (0.12, 130), (0.26, 140), (0.33, 170)])
    s.plant(2000, 150, 3800, ['bare', 'autumn', 'bush'], tall=(6, 12))
    s.paint_things()
    s.dusk('#dcc0b6', 1.0, 0.95)
    s.foreground([(0, 0.745), (0.3, 0.80), (0.65, 0.80), (1, 0.755)], leaves=60, light=0.82, tufts=0.8)
    s.near('rider', 0.175, 75, 120, dim=0.72)
    s.near('post', 0.87, 115, 150)

    def cards(c):
        for a, b, t, k in ((1210, 1500, 24, '#a8321e'), (1262, 1530, -15, '#1a1614'), (1318, 1492, 50, '#a8321e'), (330, 1520, -30, '#1a1614')):
            c.save()
            c.translate(a, b)
            c.scale(1, 0.62)
            c.rotate(t)
            c.drawRect(skia.Rect(-19, -26, 24, 32), fill('#0f0a06', 0.5, 3))
            c.drawRoundRect(skia.Rect(-20, -28, 20, 28), 3, 3, fill('#d8cba6'))
            [c.drawPath(poly([(-5, q), (0, q - 7), (5, q), (0, q + 7)]), fill(k)) for q in (-14, 0, 14)]
            c.restore()

    s.layer(cards)
    trunk(s, 10, 1240, 900, -0.02)
    s.shine(0.9)
    return s.finish()


def shade():  # Ran a foundling hospital. The children never feared the dark.
    def land(x, z):
        return (
            river(roll(x, z, 8, 300), x, z, 10 + 0.16 * z + 40 * np.sin(z / 200), 9 + z * 0.014)
            + crag(x, z, 1000, 2400, 460, 420, 300)
            + far(x, z, 800, 4000)
        )

    s = Scene(220, land=land, **{**AUTUMN, **NIGHT, 'cover': 0.38})
    s.paths = [([(0.36, 55), (0.30, 115), (0.20, 135)], 4)]
    s.paint_sky()
    s.paint_land()
    s.house(0.14, 152, 27, 12, 12, 0.22, '#a58a6a', '#6a4a3c', 'brick', 'tile', True, True, stepped=True, pitch=1.4)
    s.tower(0.285, 165, 6, 19, 8, '#a58a6a', '#4c4a50', 0.22, lit=True, cross=True)
    village(s, [(0.74, 200), (0.83, 220), (0.92, 190), (0.70, 260)], lit=True)
    s.church(0.82, 330, 1.2)
    kids = [f'child{i}' for i in range(10)]
    s.crowd(64, ((0.0, 0.36), (0.62, 1)), (90, 150), kids, 0.98)
    for i in range(11):
        a = i / 11 * 6.28
        s.put(0.79 + 0.085 * math.cos(a), 112 + 11 * math.sin(a), ['child5', 'child7', 'child9'][i % 3], 1.0, flip=math.sin(a) > 0)
    s.fence([(0.62, 170), (0.74, 160), (0.88, 156), (1.0, 150)])
    s.plant(2200, 170, 3500, ['bare', 'autumn', 'bush'], tall=(6, 12))
    s.paint_things()
    s.dusk('#afb8d0', 0.98, 0.65)
    s.moon(1330, 205, 56)
    s.foreground(
        [(0, 0.755), (0.3, 0.80), (0.65, 0.80), (1, 0.755)], near='#2c2a2e', far='#63605c', grass=('#2f3230', '#777a68'), light=0.82, tufts=0.6
    )
    playing = (
        ('child5', 0.055, 62, 78, False),
        ('child7', 0.135, 58, 72, True),
        ('child4', 0.245, 50, 74, False),
        ('child9', 0.79, 50, 76, False),
        ('child5', 0.865, 62, 76, True),
        ('child3', 0.945, 72, 80, True),
    )

    def dark(c):  # Their shadows are bigger than they are, and play their own game.
        for i, (n, u, d, k, f) in enumerate(playing):
            x, y = on_hill(s, u, d)
            c.saveLayerAlpha(None, 165)
            c.translate(x, y - 6)
            c.skew(-0.35 if u > 0.5 else 0.35, 0)
            c.scale(1.25, -1.35)
            s.stamp(c, 'child%d' % ((i * 3 + 3) % 10), 0, 0, k, not f, dim=0.03, shadow=False)
            c.restore()

    s.layer(dark)
    for n, u, d, k, f in playing:
        s.near(n, u, d, k, flip=f, dim=0.85)
    trunk(s, 1560, 1290, 1000, -0.05, bark='#19171b', birds=2)
    s.shine(0.85)
    return s.finish(warm='#efe6d0', mute=0.1)


def perpetua():  # Kept a convent's book of the dead, and wrote in a name by mistake.
    def land(x, z):  # The burial ground lies on a bare hill beside the convent, above a wide plain.
        hill = 25 * np.exp(-(((x + 58) / 74) ** 2) - ((z - 200) / 95) ** 2)
        return roll(x, z, 6, 340) + hill + smooth(2500, 9000, z) * 150 * fbm(x / 2600, z / 2600, 4)

    grey = dict(sky=['#59605f', '#8f9186', '#cfc4a2'], cloud=['#50565a', '#bdb59c'], cover=0.72, haze='#9a9d94', sun=[0.55, 0.5, -0.3])
    s = Scene(327, land=land, horizon=0.28, woods=0.4, **{**AUTUMN, **grey, 'grass': ['#7c7549', '#50502f'], 'farmland': 0.7})
    s.paths = [([(0.62, 55), (0.52, 100), (0.40, 135), (0.30, 165)], 3.0)]
    s.paint_sky()
    s.paint_land()
    s.house(0.10, 212, 30, 11, 10, -0.10, '#9b937f', '#565660', '', 'tile', False, True, pitch=1.3)
    s.tower(0.225, 214, 6, 21, 9, '#9b937f', '#50525a', -0.10, cross=True)
    s.kept.append((0.14, 212, 34))
    r = s.rng
    for i in range(34):  # Rows of them, all in the book.
        row, along = divmod(i, 9)
        s.put(0.035 + along * 0.037 + r.normal(0, 0.003), 118 + row * 17, ['stone4', 'cross', 'stone2'][i % 3], [1.3, 2.6, 1.0][i % 3])
    # The one that was dug this evening.
    for i in range(12):
        s.put(0.375 + 0.030 * i + r.normal(0, 0.003), 146 - i * 3.4, ['monk1', 'monk2'][i % 2], 1.7, hold='torch' if i % 3 == 0 else None, flip=True)
    village(s, [(0.74, 260), (0.83, 285), (0.92, 250), (0.78, 330)])
    s.church(0.88, 380, 1.0)
    s.crowd(14, (0.68, 0.96), (120, 190), None, 1.45)
    s.plant(2600, 230, 4200, ['bare', 'autumn', 'bush'], tall=(6, 12))
    s.paint_things()
    s.dusk('#c2c4c8', 0.93, 0.72)
    s.foreground([(0, 0.76), (0.3, 0.80), (0.65, 0.80), (1, 0.74)], near='#2b2a22', far='#66623f', grass=('#3b3e24', '#838052'), tufts=0.9, light=0.88, leaves=90)

    def grave(c):
        """An open one on the near hill, with the spade still in the earth beside it."""
        x, y = on_hill(s, 0.875, 175)
        for _ in range(420):
            a = r.normal(0, 0.45)
            k = r.uniform(6, 17)
            px, py = x + 60 + a * 150, y - 62 - r.random() * 95 * math.exp(-((a / 0.55) ** 2))
            c.drawOval(skia.Rect.MakeXYWH(px, py, k * 1.5, k), fill(mix('#33261a', '#8a6d49', r.random() * 0.8), 0.95))
        for _ in range(700):
            a, k = r.uniform(0, 6.283), r.uniform(4, 13)
            out = r.uniform(0.72, 1.0) + abs(r.normal(0, 0.10))
            c.drawOval(skia.Rect.MakeXYWH(x + math.cos(a) * 178 * out, y + 2 + math.sin(a) * 60 * out, k * 1.6, k), fill(mix('#2f2418', '#6d5437', r.random()), 0.9))
        c.drawPath(poly([(x - 160, y + 34), (x - 122, y - 34), (x + 112, y - 38), (x + 156, y + 28)]), fill('#0c0906'))
        c.drawPath(poly([(x - 122, y - 34), (x + 112, y - 38), (x + 118, y - 18), (x - 128, y - 12)]), fill('#3a2c1d'))
        c.drawLine(x + 92, y - 88, x + 128, y - 300, pen('#6f5636', 11))
        c.drawLine(x + 104, y - 303, x + 153, y - 295, pen('#7d6340', 12))

    s.layer(grave)
    s.near('stone4', 0.055, 120, 118, dim=0.8)
    s.near('stone2', 0.155, 85, 96, dim=0.8, flip=True)
    s.near('cross', 0.255, 80, 150, dim=0.8)
    s.near('raven', 0.055, -78, 125, shadow=False)
    s.shine(0.7)
    return s.finish(warm='#efe8d6', mute=0.14)


EVERYONE = {
    'isolde': isolde,
    'ruy': ruy,
    'hob': hob,
    'leonor': leonor,
    'anselm': anselm,
    'miles': miles,
    'bran': bran,
    'wilkin': wilkin,
    'oonagh': oonagh,
    'cormac': cormac,
    'maeve': maeve,
    'hugh': hugh,
    'muirne': muirne,
    'ronat': ronat,
    'eyvind': eyvind,
    'gunnar': gunnar,
    'senara': senara,
    'old_nell': nell,
    'faolan': faolan,
    'delia': delia,
    'sibyl': sibyl,
    'rafe': rafe,
    'tamsin': tamsin,
    'phoebe': phoebe,
    'doctor_vane': vane,
    'sidony': sidony,
    'hester': hester,
    'crispin': crispin,
    'mother_shade': shade,
    'perpetua': perpetua,
}

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'game', 'interface', 'backgrounds')

if __name__ == '__main__':
    for name in sys.argv[1:] or EVERYONE:
        began = time.time()
        Image.fromarray(EVERYONE[name]()).save(f'{OUT}/{name}.webp', quality=90, method=6)
        print(name, round(time.time() - began), 's', flush=True)

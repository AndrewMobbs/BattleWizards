"""Paints wide countries in the manner of the 16th-century Netherlands.

The land is a height field seen from a hilltop, so rivers, crags and distance
all agree. Trees, houses and people are painted onto it from far to near, and
the whole is finished with brushwork, varnish and cracks.
"""

import json
import math
import os
import numpy as np
from PIL import Image
import skia
from scipy import ndimage as ndi
from scipy.spatial import cKDTree

W, H = 1600, 1620  # Painted at twice the size it is kept at.
F = 1500.0  # Focal length, in pixels.

# --- Noise ---------------------------------------------------------------

_t = np.random.default_rng(5).random((512, 512)).astype(np.float32)


def noise(x, y):
    """Smooth noise from 0 to 1, one cell to a unit."""
    x = np.asarray(x, np.float32)
    y = np.asarray(y, np.float32)
    xi = np.floor(x)
    yi = np.floor(y)
    u = x - xi
    v = y - yi
    u = u * u * (3 - 2 * u)
    v = v * v * (3 - 2 * v)
    a = xi.astype(np.int64) & 511
    b = yi.astype(np.int64) & 511
    c = (a + 1) & 511
    d = (b + 1) & 511
    return (_t[b, a] * (1 - u) + _t[b, c] * u) * (1 - v) + (_t[d, a] * (1 - u) + _t[d, c] * u) * v


def fbm(x, y, octaves=5, gain=0.5):
    total, amp, most = 0.0, 1.0, 0.0
    for i in range(octaves):
        s = 2.03**i
        total = total + amp * noise(x * s + 17.3 * i, y * s + 9.1 * i)
        most += amp
        amp *= gain
    return total / most


def ridged(x, y, octaves=6):
    total, amp, most, prev = 0.0, 1.0, 0.0, 1.0
    for i in range(octaves):
        s = 2.07**i
        n = 1 - np.abs(2 * noise(x * s + 31.7 * i, y * s + 5.3 * i) - 1)
        n = n * n
        total = total + amp * n * prev
        most += amp
        prev = 0.35 + 0.65 * n
        amp *= 0.52
    return total / most


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def col(c):
    if isinstance(c, str):
        c = c.lstrip('#')
        return np.array([int(c[i : i + 2], 16) for i in (0, 2, 4)], np.float32)
    return np.asarray(c, np.float32)


def mix(a, b, t):
    a, b = col(a), col(b)
    t = np.asarray(t, np.float32)
    return a + (b - a) * (t[..., None] if t.ndim else t)


def crag(x, z, x0, z0, rx, rz, high, rough=0.5, steep=2.2):
    """A rock that stands up out of the country."""
    warp = (fbm(x / rx * 2.2 + x0, z / rz * 2.2 + z0, 4) - 0.5) * 1.1
    d = np.sqrt(((x - x0) / rx) ** 2 + ((z - z0) / rz) ** 2) + warp
    up = np.clip(1.15 - d, 0, 1)
    up = smooth(0, 1, up) ** (1 / steep) * (d < 1.15)
    return high * up * (1 - rough + rough * ridged(x / rx * 1.7 + 3, z / rz * 1.7 + x0, 6) * 1.5)


# --- Drawing -------------------------------------------------------------


def ink(c, a=1.0):
    c = np.clip(col(c), 0, 255)
    return skia.Color(int(c[0]), int(c[1]), int(c[2]), int(np.clip(a, 0, 1) * 255))


def fill(c, a=1.0, blur=0):
    p = skia.Paint(AntiAlias=True, Color=ink(c, a))
    if blur:
        p.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, blur))
    return p


def pen(c, w, a=1.0):
    return skia.Paint(
        AntiAlias=True,
        Color=ink(c, a),
        Style=skia.Paint.kStroke_Style,
        StrokeWidth=w,
        StrokeCap=skia.Paint.kRound_Cap,
        StrokeJoin=skia.Paint.kRound_Join,
    )


def poly(points, closed=True):
    path = skia.Path()
    path.moveTo(float(points[0][0]), float(points[0][1]))
    for p in points[1:]:
        path.lineTo(float(p[0]), float(p[1]))
    if closed:
        path.close()
    return path


def curve(points, closed=True):
    """A smooth line through the points."""
    pts = [np.asarray(p, float) for p in points]
    n = len(pts)
    path = skia.Path()
    path.moveTo(*pts[0])
    for i in range(n if closed else n - 1):
        if closed:
            a, b, c, d = (pts[(i + k) % n] for k in (-1, 0, 1, 2))
        else:
            a, b, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, n - 1)]
        path.cubicTo(*(b + (c - a) / 6), *(c - (d - b) / 6), *c)
    if closed:
        path.close()
    return path


HERE = os.path.dirname(os.path.abspath(__file__))
CUTOUTS = os.path.join(HERE, 'cutouts')
_cut = {}


def cutout(name):
    if name not in _cut:
        a = np.array(Image.open(f'{CUTOUTS}/{name}.png').convert('RGBA'))
        _cut[name] = (
            skia.Image.fromarray(a, colorType=skia.kRGBA_8888_ColorType).withDefaultMipmaps(),
            json.load(open(f'{CUTOUTS}/{name}.json')),
            a.shape[1],
            a.shape[0],
        )
    return _cut[name]


class Scene:
    def __init__(s, seed, **k):
        s.rng = np.random.default_rng(seed)
        s.seed = seed
        s.horizon = 0.31
        s.eye = 38.0
        s.water = 0.0
        s.sun = np.array([-0.62, 0.62, -0.30])
        s.sky = ['#5f8a93', '#a9bfae', '#e8dcb4']
        s.cloud = ['#6f7f82', '#eee3c6']
        s.cover = 0.5
        s.haze = '#9fb9b4'
        s.reach = 5200.0
        s.snow = 0.0
        s.grass = ['#7d7a3c', '#55562c']
        s.fields = ['#a08a3c', '#7d8440', '#b59a4c', '#5f6f38', '#8a7436']
        s.rock = ['#a08d6c', '#4c4032']
        s.earth = '#75603c'
        s.sea = ['#98a892', '#5b6c5e']
        s.leaf = ['#2f3a1c', '#7f8840']
        s.bark = '#2b2119'
        s.farmland = 1.0
        s.land = lambda x, z: 8 * fbm(x / 300, z / 300)
        s.woods = 0.5
        s.lights = []
        s.panes = []
        s.things = []
        s.kept = []
        s.paths = []
        s.swell = 0.0
        s.hedges = 0.5
        s.shade = 0.12
        s.__dict__.update(k)
        s.hy = s.horizon * H
        s.sun = np.array(s.sun, float)
        s.sun /= np.linalg.norm(s.sun)

    # - The country -
    def height(s, x, z):
        return np.maximum(s.land(np.asarray(x, np.float32), np.asarray(z, np.float32)), s.water)

    def at(s, x, z, up=0.0):
        g = float(s.height(np.array([x]), np.array([z]))[0])
        return (W / 2 + x * F / z, s.hy + F * (s.eye - g - up) / z)

    def x_at(s, u, z):
        return (u - 0.5) * W * z / F

    def dry(s, u, z):
        """The nearest place to here that isn't in the water."""
        side = -1 if u < 0.5 else 1
        for i in range(60):
            for v in (u + side * i * 0.006, u - side * i * 0.006):
                if (-0.02 < v < 1.02 or not i) and float(s.land(np.array([s.x_at(v, z)], np.float32), np.array([z], np.float32))[0]) > s.water + 0.8:
                    return v
        return u

    def paint_sky(s):
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
        t = np.clip(yy / s.hy, 0, 1)
        n = len(s.sky) - 1
        img = np.zeros((H, W, 3), np.float32) + col(s.sky[-1])
        for i in range(n):
            m = (t >= i / n) & (t <= (i + 1) / n)
            f = t * n - i
            img[m] = mix(s.sky[i], s.sky[i + 1], np.clip(f, 0, 1))[m]
        q = 1 / (1.18 - t)
        u = (xx / W - 0.5) * q * 3.0 + s.seed
        v = q * 2.1 + s.seed * 1.7
        warp = fbm(u * 1.3, v * 1.3, 3) * 0.35
        a = fbm(u * 0.8 + warp, v * 1.25 + warp, 7, 0.52)
        b = fbm(u * 0.8 + warp - 0.07, v * 1.25 + warp - 0.13, 7, 0.52)
        thick = smooth(1 - s.cover - 0.12, 1 - s.cover + 0.16, a * 1.25 - 0.12)
        lit = np.clip(0.5 + (a - b) * 4.2, 0, 1) * (1 - 0.35 * thick)
        img = img + (mix(s.cloud[0], s.cloud[1], lit) - img) * (thick * (0.95 - 0.45 * t**3))[..., None]
        streak = fbm(xx / 260 + 3 * t, yy / 9, 4)
        s.img = img * (0.985 + 0.03 * streak)[..., None]

    def paint_land(s):
        n = 1500
        zs = np.geomspace(14, 32000, n).astype(np.float32)
        xs = ((np.arange(W) - W / 2) / F).astype(np.float32)
        X = xs[None] * zs[:, None]
        Z = np.repeat(zs[:, None], W, 1)
        raw = s.land(X, Z).astype(np.float32)
        h = np.maximum(raw, s.water)
        y = s.hy + F * (s.eye - h) / Z
        low = np.minimum.accumulate(y, 0)
        rows = np.arange(H, dtype=np.float32)
        K = np.empty((H, W), np.int32)
        for c in range(W):
            K[:, c] = n - np.searchsorted(low[::-1, c], rows, 'right')
        land = K < n
        K = np.clip(K, 1, n - 1)
        C = np.arange(W)[None].repeat(H, 0)
        y0, y1 = low[K - 1, C], y[K, C]
        f = np.clip((y0 - rows[:, None]) / np.maximum(y0 - y1, 1e-3), 0, 1)
        z = zs[K - 1] * (1 - f) + zs[K] * f
        x = xs[None] * z
        s.depth = np.where(land, z, 1e9).astype(np.float32)
        e = np.maximum(z * 0.0022, 0.5)
        here = s.land(x, z)
        dx = (s.land(x + e, z) - here) / e
        dz = (s.land(x, z + e) - here) / e
        wet = land & (here <= s.water + 0.02)
        k = 1 / np.sqrt(dx * dx + dz * dz + 1)
        slope = 1 - k
        light = (-dx * s.sun[0] + s.sun[1] - dz * s.sun[2]) * k
        light = np.clip(light, 0, 1) / max(s.sun[1], 0.3)
        # What grows there: a patchwork of fields on the flat, rough grass, then rock.
        grain = fbm(x / z * 420, np.log(z) * 260, 4)
        mottle = fbm(x / 60, z / 60, 5)
        c = mix(s.grass[1], s.grass[0], smooth(0.3, 0.7, mottle))
        if s.farmland > 0:
            r = np.random.default_rng(s.seed + 1)
            far = 5200
            m = 5000
            pz = 60 + far * r.random(m) ** 1.9
            px = r.uniform(-0.62, 0.62, m) * (pz + 60)
            keep = r.random(m) < np.clip((pz / 900) ** 1.0 * 0.55, 0.03, 1)
            tree = cKDTree(np.c_[px[keep] * 1.0, pz[keep] * 0.62])
            wob = (fbm(x / 70, z / 70, 3) - 0.5) * 40
            d, which = tree.query(np.c_[(x + wob).ravel(), ((z + wob) * 0.62).ravel()], k=2, workers=-1)
            d = d.reshape(H, W, 2)
            which = which[:, 0].reshape(H, W)
            tint = np.stack([col(q) for q in s.fields])[r.integers(0, len(s.fields), keep.sum())]
            tint = tint * r.uniform(0.86, 1.12, (len(tint), 1))
            furrow = 0.93 + 0.12 * noise((x * np.cos(which * 1.7) + z * np.sin(which * 1.7)) / 3.2, which * 3.1)
            fc = tint[which] * furrow[..., None]
            edge = np.exp(-(((d[..., 1] - d[..., 0]) / np.maximum(2.4, z * 0.004)) ** 2))
            fc = fc + (col(s.leaf[0]) * 1.2 - fc) * (edge * 0.75 * (z < 5000))[..., None]
            tame = s.farmland * smooth(0.10, 0.03, slope) * smooth(0.28, 0.42, fbm(x / 420 + 7, z / 420, 3)) * (here > s.water + 1.0)
            c = c + (fc.astype(np.float32) - c) * tame[..., None]
            s.hedge_at = ((d[..., 1] - d[..., 0]) < 2.2 + z * 0.002) & (tame > 0.5) & (z < 1100) & (z > 95)
        bank = smooth(3.0, 0.2, here - s.water) * (~wet)
        c = c + (col(s.earth) * 1.25 - c) * (bank * 0.55)[..., None]
        strata = fbm(x / 26 + here / 60, here / 7 + z / 90, 5)
        rc = mix(s.rock[1], s.rock[0], smooth(0.3, 0.68, strata))
        bare = smooth(0.16, 0.34, slope + (mottle - 0.5) * 0.16)
        c = c + (rc - c) * bare[..., None]
        for points, wide in s.paths:
            d = np.full(z.shape, 1e9, np.float32)
            q = [(s.x_at(u, pz), pz) for u, pz in points]
            wx = x + (fbm(x / 9, z / 9, 3) - 0.5) * wide * 1.6
            near = land & (z < 1400)
            for (ax, az), (bx, bz) in zip(q[:-1], q[1:]):
                k = np.clip(((wx - ax) * (bx - ax) + (z - az) * (bz - az)) / ((bx - ax) ** 2 + (bz - az) ** 2), 0, 1)
                d = np.minimum(d, np.hypot(wx - ax - k * (bx - ax), z - az - k * (bz - az)))
            rut = 0.80 + 0.4 * noise(d * 1.6, z / 9)
            way = col(s.earth)[None, None] * 1.45 * rut[..., None]
            pathy = smooth(wide * 1.25, wide * 0.6, d) * near * 0.85
            c = c + (way - c) * pathy[..., None]
        if s.snow > 0:
            sn = np.clip(s.snow * smooth(0.55, 0.22, slope + (mottle - 0.5) * 0.35) * (1 - 0.55 * smooth(0.56, 0.74, fbm(x / 22, z / 22, 5))), 0, 1)
            white = mix('#aeb9b6', '#efeadb', np.clip(light * 1.5 - 0.75 + (grain - 0.5) * 0.7 + (mottle - 0.5) * 0.8, 0, 1))
            c = c + (white - c) * (sn * (0.90 + 0.1 * grain))[..., None]
        c = c * (0.80 + 0.40 * grain)[..., None]
        c = c * np.clip(0.52 + 0.54 * light, 0.3, 1.25)[..., None]
        shadow = smooth(0.42, 0.62, fbm(x / 1500 + s.seed, z / 1100, 3))  # Clouds pass over.
        c = c * (1 - s.shade * shadow)[..., None]
        # Water takes the sky's colour far off, and darkens near.
        wc = mix(s.sea[1], s.sea[0], smooth(60, 2200, z))
        rip = fbm(x / np.maximum(z * 0.028, 0.6), np.log(z) * 95, 5)
        wc = wc * (0.86 + 0.30 * rip)[..., None] + (np.clip(rip - 0.66, 0, 1) * 90)[..., None]
        if s.swell:

            def wave(a, b):
                return ridged(a / 17 + fbm(b / 40, a / 60, 3) * 1.6, b / 8.5, 5) * smooth(0, 1, fbm(a / 90, b / 60, 3) * 1.5)

            near = np.clip(np.nan_to_num(x), -4000, 4000), np.clip(z, 1, 6000)
            top = wave(*near)
            back = wave(near[0] + 1.6, near[1] + 1.9)
            fade = np.exp(-z / 900)
            lit = np.clip(0.5 + (top - back) * 3.4, 0, 1)
            body = mix(col(s.sea[1]) * 0.62, col(s.sea[0]) * 1.02, np.clip(top * 0.75 + lit * 0.5 - 0.15, 0, 1))
            foam = smooth(0.55, 0.70, top + (fbm(near[0] / 1.4, near[1] / 1.1, 4) - 0.5) * 0.42) * lit
            body = body + (col('#d9dac8') - body) * (foam * 0.85)[..., None]
            wc = wc + (body - wc) * (fade * s.swell)[..., None]
        c = np.where(wet[..., None], wc, c)
        fog = 1 - np.exp(-((z / s.reach) ** 0.9))
        c = c + (col(s.haze) - c) * np.clip(fog, 0, 0.93)[..., None]
        s.img = np.where(land[..., None], c, s.img)
        s.wet = wet
        s.img = s.img.astype(np.float32)
        s.dab()
        s.lay_hedges()

    def lay_hedges(s):
        if s.farmland <= 0 or not s.hedges:
            return
        ys, xs = np.nonzero(s.hedge_at)
        r = s.rng
        pick = r.random(len(ys)) < np.clip(5.5 * s.hedges * s.depth[ys, xs] / 900 / 60, 0, 1)
        for x, y in zip(xs[pick], ys[pick]):
            z = float(s.depth[y, x])
            t = r.uniform(1.4, 3.6) * F / z
            seed = int(r.integers(1 << 30))
            s.add(
                z,
                lambda c, x=float(x), y=float(y), t=t, z=z, seed=seed: s.tree(c, x, y + 1, t, 'bush' if not s.snow or seed % 3 else 'bare', z, seed),
            )

    def dab(s, n=52000):
        """Goes over the land with small strokes of nearly the same colour."""
        r = s.rng
        first = s.hy * 0.4
        xs = r.uniform(0, W, n)
        ys = first + (H * 0.82 - first) * r.random(n) ** 0.8
        xi, yi = xs.astype(int), ys.astype(int)
        d = s.depth[yi, xi]
        wet = s.wet[yi, xi]
        under = s.img[yi, xi]
        size = np.clip(15 * (260 / d) ** 0.45, 2.2, 15) * r.uniform(0.4, 1.3, n)
        shade = r.normal(1, 0.055 if s.snow else 0.115, n).clip(0.6, 1.5)
        warm = r.normal(0, 3 if s.snow else 6, n)

        def draw(c):
            for i in np.argsort(-d):
                if d[i] > 1e8 or wet[i]:
                    continue
                k = float(size[i])
                q = under[i] * shade[i] + [warm[i], warm[i] * 0.3, -warm[i] * 0.4]
                up = r.random() < 0.45 and d[i] < 700 and not s.snow
                a = r.normal(-1.45, 0.3) if up else r.normal(0, 0.3)
                l = k * (0.5 if up else 1)
                x, y = float(xs[i]), float(ys[i])
                far_end = s.depth[int(np.clip(y + math.sin(a) * l, 0, H - 1)), int(np.clip(x + math.cos(a) * l, 0, W - 1))]
                if not 0.8 < far_end / d[i] < 1.25 or s.wet[int(np.clip(y + math.sin(a) * l, 0, H - 1)), int(np.clip(x + math.cos(a) * l, 0, W - 1))]:
                    continue
                c.drawLine(x, y, x + math.cos(a) * l, y + math.sin(a) * l, pen(q, max(1.0, k * (0.09 if up else 0.16)), 0.62))

        s.layer(draw)

    def air(s, c, z):
        return mix(c, s.haze, min(0.93, 1 - math.exp(-((z / s.reach) ** 0.9))))

    # - Things on it, drawn from far to near -
    def add(s, z, draw):
        s.things.append((z, draw))

    def plant(s, count, near, far, kind, where=None, tall=(7, 14), top=0.5):
        r = s.rng
        z = np.exp(r.uniform(math.log(near), math.log(far), count))
        u = r.uniform(-0.04, 1.04, count)
        x = (u - 0.5) * W * z / F
        h = s.land(x.astype(np.float32), z.astype(np.float32))
        thick = fbm(x / 170 + s.seed, z / 170, 4)
        ok = (h > s.water + 0.6) & (thick > 1 - s.woods * r.uniform(0.75, 1.1, count))
        if where is not None:
            ok &= where(x, z, h)
        for ku, kz, kr in s.kept:
            ok &= ~((np.abs(u - ku) * W < (kr + tall[1] * 0.45) * F / kz) & (z < kz) & (z > kz * 0.62)) & ~(np.hypot(x - s.x_at(ku, kz), z - kz) < kr)
        for i in np.flatnonzero(ok):
            t = r.uniform(*tall)
            px = t * F / z[i]
            if px < 2.2:
                continue
            seed = int(r.integers(1 << 30))
            xi, zi = float(x[i]), float(z[i])
            gy = s.hy + F * (s.eye - h[i]) / z[i]
            gx = W / 2 + xi * F / zi
            s.add(
                zi,
                lambda c, gx=gx, gy=gy, px=px, seed=seed, zi=zi, kd=kind if isinstance(kind, str) else kind[int(r.integers(len(kind)))]: s.tree(
                    c, gx, gy, px, kd, zi, seed
                ),
            )

    def paint_things(s, beyond=0.0):
        """Paints whatever is farther than `beyond`, and leaves the rest for later."""
        later = [t for t in s.things if t[0] <= beyond]
        s.things = [t for t in s.things if t[0] > beyond]
        s.things.sort(key=lambda t: -t[0])
        n = len(s.things)
        if not n:
            s.things = later
            return
        zs = np.array([t[0] for t in s.things])
        i = 0
        while i < n:
            j = i + 1
            while j < n and zs[j] > zs[i] * 0.93:
                j += 1
            buf = np.zeros((H, W, 4), np.uint8)
            surf = skia.Surface(buf)
            c = surf.getCanvas()
            for z, d in s.things[i:j]:
                d(c)
            surf.flushAndSubmit()
            s.lay(buf, s.depth >= zs[j - 1] * 0.985)
            i = j
        s.things = later

    def lay(s, buf, mask=None):
        a = buf[..., 3]
        r = np.flatnonzero(a.any(1))
        if not len(r):
            return
        q = slice(r[0], r[-1] + 1)
        al = a[q].astype(np.float32) / 255
        if mask is not None:
            al = al * mask[q]
        s.img[q] += (buf[q][..., :3].astype(np.float32) - s.img[q]) * al[..., None]

    def layer(s, draw, mask=None):
        buf = np.zeros((H, W, 4), np.uint8)
        surf = skia.Surface(buf)
        draw(surf.getCanvas())
        surf.flushAndSubmit()
        s.lay(buf, mask)

    # - Trees -
    def tree(s, c, x, y, tall, kind, z=1.0, seed=0, leaf=None, bark=None):
        r = np.random.default_rng(seed)
        leaf = leaf or s.leaf
        if kind == 'autumn':
            leaf = [('#4a2a14', '#b06a28'), ('#3d3016', '#a3803a'), ('#4b2112', '#9a4a22')][seed % 3]
            kind = 'leafy'
        dark, lite = s.air(leaf[0], z), s.air(leaf[1], z)
        bk = s.air(bark or s.bark, z)
        if kind == 'bare':
            if tall < 16:
                c.drawLine(x, y, x, y - tall * 0.7, pen(bk, max(0.8, tall * 0.07), 0.85))
                c.drawOval(skia.Rect(x - tall * 0.3, y - tall, x + tall * 0.3, y - tall * 0.3), fill(bk, 0.33))
                return
            s.branches(c, r, x, y, tall, bk, z)
            return
        if kind == 'fir':
            tiers = int(np.clip(tall / 5, 4, 26))
            c.drawLine(x, y, x, y - tall, pen(bk, max(0.8, tall * 0.035)))
            for i in range(tiers):
                f = i / tiers
                w = tall * 0.24 * (1 - f) ** 0.85 * r.uniform(0.8, 1.15)
                yy = y - tall * (0.1 + 0.88 * f)
                for side in (-1, 1):
                    shade = mix(dark, lite, (0.55 if side < 0 else 0.12) * r.uniform(0.6, 1.2))
                    if s.snow and r.random() < 0.55 and side < 0:
                        shade = s.air('#d9dbd2', z)
                    c.drawPath(
                        poly(
                            [
                                (x, yy - tall * 0.07),
                                (x + side * w, yy + tall * 0.035 * r.uniform(0.5, 1.6)),
                                (x + side * w * 0.45, yy + tall * 0.02),
                                (x, yy + tall * 0.035),
                            ]
                        ),
                        fill(shade, 0.96),
                    )
            return
        # Leafy: lobes, dark below and to the right, dabbed light at the upper left.
        c.drawLine(x, y + 1, x + tall * 0.02, y - tall * 0.5, pen(bk, max(0.8, tall * 0.055)))
        bush = kind == 'bush'
        wide = tall * (0.55 if bush else 0.33)
        mid = y - tall * (0.45 if bush else 0.62)
        c.drawOval(skia.Rect(x - wide * 0.8, y - tall * 0.05, x + wide * 1.5, y + tall * 0.05), fill('#120e08', 0.28))
        lobes = 3 if tall < 20 else 7 if tall < 70 else 16
        if tall < 9:
            c.drawOval(skia.Rect(x - wide, mid - tall * 0.33, x + wide, mid + tall * 0.33), fill(dark))
            c.drawOval(skia.Rect(x - wide * 0.8, mid - tall * 0.33, x + wide * 0.25, mid - tall * 0.02), fill(mix(dark, lite, 0.6)))
            return
        if tall > 60:
            for i in range(7):
                a = r.uniform(-1.2, 1.2)
                c.drawLine(x, y - tall * 0.35, x + math.sin(a) * wide * 0.9, mid - math.cos(a) * tall * 0.26, pen(bk, tall * 0.016))
        where = [(x + r.normal(0, 0.42) * wide, mid + r.normal(0, 0.42) * tall * 0.33, wide * r.uniform(0.34, 0.6)) for _ in range(lobes)]
        where.sort(key=lambda q: -q[1])
        for lx, ly, lr in where:
            dabs = int(np.clip(lr * lr * 0.16, 9, 420))
            size = float(np.clip(lr * 0.13, 1.0, 3.6))
            c.drawOval(skia.Rect(lx - lr * 0.8, ly - lr * 0.62, lx + lr * 0.8, ly + lr * 0.62), fill(dark, 0.80 if tall < 60 else 0.6))
            a = r.uniform(0, 2 * math.pi, dabs)
            q = np.sqrt(r.random(dabs)) * lr
            dx = np.cos(a) * q
            dy = np.sin(a) * q * 0.82
            lit = np.clip(0.42 - dx / lr * 0.35 - dy / lr * 0.55 + r.normal(0, 0.17, dabs), 0, 1)
            for lo in range(5):
                m = (lit * 4.99).astype(int) == lo
                if not m.any():
                    continue
                p = pen(mix(dark, lite, lo / 4 * 1.05), size, 0.92)
                path = skia.Path()
                for px, py in zip(lx + dx[m], ly + dy[m]):
                    path.moveTo(float(px), float(py))
                    path.lineTo(float(px + size * 0.9), float(py + size * 0.3))
                c.drawPath(path, p)
            if s.snow > 0.5:
                c.drawPath(
                    curve([(lx - lr * 0.7, ly - lr * 0.3), (lx, ly - lr * 0.75), (lx + lr * 0.5, ly - lr * 0.4), (lx, ly - lr * 0.35)]),
                    fill(s.air('#e4e3d8', z), 0.85),
                )

    def branches(s, c, r, x, y, tall, bark, z, lean=0.0, spread=1.0, perch=None):
        """A bare winter tree, down to the twigs."""
        paths = {}
        hot = skia.Path()
        tips = []
        depth = 5 if tall < 40 else 7 if tall < 120 else 8 if tall < 400 else 10

        def grow(px, py, a, long, w, d):
            steps = 4 if d > 3 else 2
            pts = [(px, py)]
            for i in range(steps):
                a += r.normal(0, 0.10) * spread + (0.03 if d < 3 else 0) * -math.sin(a)
                px += math.sin(a) * long / steps
                py -= math.cos(a) * long / steps
                pts.append((px, py))
            ww = max(0.7, w)
            key = round(math.log(ww) * 5)
            path = paths.setdefault(key, [ww, skia.Path()])[1]
            path.addPath(curve(pts, False))
            if ww > 5:
                hot.addPath(curve([(q[0] - ww * 0.28, q[1]) for q in pts], False))
            if d <= 0:
                tips.append((px, py))
                return
            kids = 2 if r.random() < 0.62 else 3
            for i in range(kids):
                off = r.uniform(0.18, 0.62) * (1 if i % 2 else -1) * spread if i else r.normal(0, 0.13)
                grow(px, py, a + off, long * r.uniform(0.68, 0.86), w * (0.76 if i == 0 else 0.55), d - 1)
            if d > 2 and r.random() < 0.8:
                q = pts[len(pts) // 2]
                grow(q[0], q[1], a + r.choice([-1, 1]) * r.uniform(0.6, 1.1), long * 0.55, w * 0.34, d - 2)

        w0 = tall * 0.034
        grow(x, y, lean, tall * 0.27, w0, depth)
        for w, path in paths.values():
            c.drawPath(path, pen(bark, w * 1.12, 0.97 if w > 1 else 0.8))
        if w0 > 5:
            c.drawPath(hot, pen(mix(bark, '#a58a5e', 0.42), max(1.2, w0 * 0.09), 0.5))

            for a in np.linspace(-1.1, 1.1, 5):
                c.drawPath(
                    curve(
                        [
                            (x + a * w0 * 0.25 - w0 * 0.16, y - w0 * 1.5),
                            (x + a * w0 * 0.55 - w0 * 0.14, y - w0 * 0.35),
                            (x + a * w0 * 1.5, y + w0 * (0.42 - abs(a) * 0.22)),
                            (x + a * w0 * 0.6 + w0 * 0.16, y - w0 * 0.1),
                            (x + a * w0 * 0.25 + w0 * 0.18, y - w0 * 1.4),
                        ]
                    ),
                    fill(bark),
                )
            for _ in range(int(w0 * 5)):  # Bark, up the lower trunk.
                a, b = r.uniform(-0.46, 0.42), r.random() * tall * 0.09
                k = r.uniform(5, 20)
                c.drawLine(
                    x + a * w0 + math.sin(lean) * b,
                    y - b,
                    x + a * w0 + math.sin(lean) * (b + k),
                    y - b - k,
                    pen(mix(bark, '#a58a5e', r.random() * (0.62 if a < 0 else 0.22)), r.uniform(1, 2.6), 0.6),
                )
        return tips

    # - Buildings: flat faces in the round, so they sit properly on the land -
    def corner(s, o, turn, base):
        ca, sa = math.cos(turn), math.sin(turn)

        def go(a, b, up):
            x = o[0] + a * ca - b * sa
            z = o[1] + a * sa + b * ca
            return (W / 2 + x * F / z, s.hy + F * (s.eye - base - up) / z)

        return go

    def face(s, c, pts, colour, z, marks='', light=1.0, r=None):
        """One face. Its corners go round from the lower left."""
        cc = s.air(col(colour) * light, z)
        path = poly(pts)
        c.drawPath(path, fill(cc))
        c.save()
        c.clipPath(path, doAntiAlias=True)
        p = [np.array(q, float) for q in pts]
        a, b, cc2, d = p[0], p[1], p[2], p[-1]
        size = max(np.linalg.norm(b - a), np.linalg.norm(d - a))
        tallish = np.linalg.norm(d - a)
        r = r or s.rng

        def q(u, v):
            return tuple((a * (1 - u) + b * u) * (1 - v) + (d * (1 - u) + (cc2 if len(p) == 4 else b + d - a) * u) * v)

        if size > 14:
            for _ in range(int(min(size, 160))):
                u, v = r.random(2)
                k = r.uniform(0.02, 0.12)
                m = r.uniform(0.78, 1.2)
                c.drawLine(
                    *q(u, v), *q(u + (0 if marks == 'thatch' else k), v + (k if marks == 'thatch' else 0)), pen(cc * m, max(1, size * 0.008), 0.5)
                )
        if marks in ('tile', 'brick') and tallish > 12:
            for i in range(1, int(min(tallish / 4.5, 26))):
                v = i / min(tallish / 4.5, 26)
                c.drawLine(*q(0, v), *q(1, v), pen(cc * 0.72, 0.9, 0.45))
        if marks == 'timber' and tallish > 10:
            t = pen(s.air(col('#3a281a') * light, z), max(1.0, tallish * 0.045))
            n = 5
            for i in range(n + 1):
                c.drawLine(*q(i / n, 0), *q(i / n, 1), t)
            for v in (0.02, 0.5, 0.98):
                c.drawLine(*q(0, v), *q(1, v), t)
            c.drawLine(*q(0, 0), *q(0.2, 0.5), t)
            c.drawLine(*q(1, 0), *q(0.8, 0.5), t)
        c.drawPath(path, pen(cc * 0.55, max(0.8, size * 0.006), 0.6))
        c.restore()
        return q

    def house(
        s,
        u,
        z,
        long=11,
        wide=7,
        high=3.6,
        turn=0.4,
        wall='#b79a6b',
        roof='#7a5a34',
        marks='',
        tiles='thatch',
        lit=False,
        chimney=True,
        x=None,
        stepped=False,
        pitch=1.0,
        smoke=False,
    ):
        u = s.dry(u, z)
        x = s.x_at(u, z) if x is None else x
        base = float(s.height(np.array([x]), np.array([z]))[0]) - 0.4
        r = np.random.default_rng(int(abs(x * 7 + z * 13)) + s.seed)

        def draw(c):
            go = s.corner((x, z), turn, base)
            L, D = long / 2, wide / 2
            top = high + wide * 0.62 * pitch
            snowy = s.snow > 0.4
            rf = '#e2e1d6' if snowy else roof
            view = np.array([x, z]) / math.hypot(x, z)

            def lightness(nx, nz):
                gx = nx * math.cos(turn) - nz * math.sin(turn)
                gz = nx * math.sin(turn) + nz * math.cos(turn)
                return gx * view[0] + gz * view[1] < 0, 0.62 + 0.55 * max(0, gx * s.sun[0] + gz * s.sun[2])

            pen_dark = s.air('#171210', z)
            glow = '#f2b64a'
            sides = []
            for nx, nz, pts in ((0, -1, [(-L, -D), (L, -D)]), (0, 1, [(L, D), (-L, D)]), (1, 0, [(L, -D), (L, D)]), (-1, 0, [(-L, D), (-L, -D)])):
                seen, k = lightness(nx, nz)
                if seen:
                    sides.append((nx, nz, pts, k))
            back = [(n, k) for n in (-1, 1) for seen, k in [lightness(0, n)] if not seen]
            for n, k in back:  # The far slope of the roof, where it shows.
                s.face(
                    c,
                    [go(-L - 0.4, n * (D + 0.5), high - 0.3), go(L + 0.4, n * (D + 0.5), high - 0.3), go(L + 0.4, 0, top), go(-L - 0.4, 0, top)],
                    rf,
                    z,
                    tiles,
                    0.6,
                    r,
                )
            for nx, nz, (p, q), k in sorted(sides, key=lambda t: abs(t[0])):
                f = s.face(c, [go(*p, 0), go(*q, 0), go(*q, high), go(*p, high)], wall, z, marks, k, r)
                if nx:
                    g = [go(*p, high - 0.05), go(*q, high - 0.05), go(nx * L, 0, top)]
                    if stepped:
                        n = 5
                        g = [go(*p, high)]
                        for i in range(n):
                            b = p[1] * (1 - i / n)
                            hh = high + (top - high) * (i + 1.15) / n
                            g += [go(nx * L, b, hh), go(nx * L, p[1] * (1 - (i + 1) / n), hh)]
                        for i in range(n)[::-1]:
                            b = q[1] * (1 - i / n)
                            hh = high + (top - high) * (i + 1.15) / n
                            g += [go(nx * L, q[1] * (1 - (i + 1) / n), hh), go(nx * L, b, hh)]
                        g.append(go(*q, high))
                    s.face(c, g, wall, z, 'brick' if marks == 'brick' else '', k, r)
                    wy = high + (top - high) * 0.3
                    w = [go(nx * L, b, wy + v) for b, v in ((-0.5, 0), (0.5, 0), (0.5, 1.1), (-0.5, 1.1))]
                    c.drawPath(poly(w), fill(glow if lit else pen_dark, 0.92))
                    if lit:
                        s.lights.append((w[0][0], w[0][1], 26 * 100 / z, glow))
                n = max(3, int(long / 3.2) | 1) if not nx else 2
                for i, row in [(i, row) for row in range(2 if high > 8 else 1) for i in range(n)]:
                    door = i == n // 2 and not nx and not row
                    a0 = (i + 0.5) / n
                    dw = 0.165 / n if not nx else 0.09
                    v0, v1 = (0, 0.62 if high < 8 else 0.34) if door else (0.38, 0.72) if high <= 8 else (0.18 + row * 0.42, 0.38 + row * 0.42)
                    on = lit and not door and r.random() < 0.75
                    c.drawPath(poly([f(a0 - dw, v0), f(a0 + dw, v0), f(a0 + dw, v1), f(a0 - dw, v1)]), fill(glow if on else pen_dark, 0.92))
                    if on:
                        s.lights.append((*f(a0, 0.55), 24 * 100 / z, glow))
            for n in (-1, 1):
                seen, k = lightness(0, n)
                if seen:
                    k2 = 0.72 + 0.5 * max(0, s.sun[1] * 0.6 + (k - 0.62))
                    s.face(
                        c,
                        [go(-L - 0.4, n * (D + 0.5), high - 0.3), go(L + 0.4, n * (D + 0.5), high - 0.3), go(L + 0.4, 0, top), go(-L - 0.4, 0, top)],
                        rf,
                        z,
                        tiles if not snowy else '',
                        k2,
                        r,
                    )
            if chimney:
                a = L * 0.45
                pts = [go(a, -0.5, top - 1.2), go(a + 1, -0.5, top - 1.2), go(a + 1, -0.5, top + 1.5), go(a, -0.5, top + 1.5)]
                s.face(c, pts, '#7d4a34', z, 'brick', 0.9, r)
                if smoke:
                    px, py = go(a + 0.5, -0.5, top + 1.6)
                    q = F / z
                    for i in range(16):
                        t = i / 15
                        c.drawCircle(
                            px + t * 14 * q * 0.8 + r.normal(0, 0.3) * q,
                            py - t * 9 * q,
                            (0.5 + t * 2.2) * q,
                            fill(s.air('#b9b5aa', z), 0.30 * (1 - t), q * 0.6 + 0.5),
                        )

        s.kept.append((u, z, long * 0.6))
        s.add(z, draw)

    def tower(
        s, u, z, wide=6, high=18, cap=8, wall='#9b8d74', roof='#4c5560', turn=0.5, x=None, lit=False, battle=False, up=0.0, bell=False, cross=False
    ):
        """A square tower with a spire, or battlements."""
        x = s.x_at(u, z) if x is None else x
        base = float(s.height(np.array([x]), np.array([z]))[0]) - 0.5 + up
        r = np.random.default_rng(int(abs(x * 3 + z * 11)))

        def draw(c):
            go = s.corner((x, z), turn, base)
            D = wide / 2
            q = F / z
            for (a, b), k in ((((-D, -D), (D, -D)), 0.80), (((-D, D), (-D, -D)), 1.08), (((D, -D), (D, D)), 0.58)):
                ca = math.cos(turn)
                sa = math.sin(turn)
                n = (b[1] - a[1], -(b[0] - a[0]))
                gx = n[0] * ca - n[1] * sa
                gz = n[0] * sa + n[1] * ca
                if gx * x + gz * z > 0:
                    continue
                f = s.face(c, [go(*a, 0), go(*b, 0), go(*b, high), go(*a, high)], wall, z, 'brick' if wide * q > 30 else '', k, r)
                for v in ((0.35, 0.8) if high > 12 else (0.6,)):
                    p = poly([f(0.42, v), f(0.58, v), f(0.58, v + 0.09), f(0.5, v + 0.12), f(0.42, v + 0.09)])
                    c.drawPath(p, fill('#f2b64a' if lit else s.air('#15100e', z)))
                    if lit:
                        s.lights.append((*f(0.5, v + 0.05), 30 * 100 / z, '#f2b64a'))
                if battle:
                    for i in range(4):
                        c.drawPath(
                            poly([f(i / 3.5, 0.99), f((i + 0.5) / 3.5, 0.99), f((i + 0.5) / 3.5, 1.06), f(i / 3.5, 1.06)]),
                            fill(s.air(col(wall) * k, z)),
                        )
            if cap:
                top = go(0, 0, high + cap)
                e = D + 0.5
                for a, b, k in (((-e, e), (-e, -e), 1.15), ((-e, -e), (e, -e), 0.85), ((e, -e), (e, e), 0.6)):
                    c.drawPath(poly([go(*a, high), go(*b, high), top]), fill(s.air(col('#dfe0d6' if s.snow > 0.4 and k > 1 else roof) * k, z)))
                if cross:
                    l = 1.8 * q
                    p = pen(s.air('#1c1714', z), max(1, 0.18 * q))
                    c.drawLine(top[0], top[1], top[0], top[1] - l, p)
                    c.drawLine(top[0] - l * 0.3, top[1] - l * 0.65, top[0] + l * 0.3, top[1] - l * 0.65, p)

        s.add(z, draw)

    def church(s, u, z, scale=1.0, turn=0.3, wall='#a3977d', roof='#59606a', lit=False):
        u = s.dry(u, z)
        x = s.x_at(u, z)
        ca = math.cos(turn)
        s.house(u, z, 20 * scale, 9 * scale, 7 * scale, turn, wall, roof, '', 'tile', lit, False, pitch=1.3)
        s.tower(u, z, 6 * scale, 15 * scale, 13 * scale, wall, roof, turn, x=x - 12 * scale * ca, lit=lit, cross=True)

    def turret(s, c, x, y, w, h, z, wall, roof=None, cap=1.5, lit=False, r=None):
        """A round tower, drawn flat."""
        sh = skia.GradientShader.MakeLinear(
            [skia.Point(x - w / 2, 0), skia.Point(x + w / 2, 0)], [ink(s.air(col(wall) * k, z)) for k in (0.95, 1.12, 0.78, 0.45)], [0, 0.25, 0.65, 1]
        )
        p = skia.Paint(AntiAlias=True, Shader=sh)
        c.drawPath(poly([(x - w / 2 * 1.06, y), (x + w / 2 * 1.06, y), (x + w / 2, y - h), (x - w / 2, y - h)]), p)
        c.drawRect(skia.Rect(x - w * 0.58, y - h - w * 0.10, x + w * 0.58, y - h + w * 0.06), p)
        r = r or s.rng
        if w > 9:
            for _ in range(int(w * h / 60)):
                a, b = r.uniform(-0.46, 0.4), r.random()
                c.drawLine(x + a * w, y - b * h, x + (a + 0.09) * w, y - b * h, pen(s.air(col(wall) * r.uniform(0.4, 0.9), z), 1, 0.4))
        if roof:
            tip = (x + w * 0.02, y - h - w * cap)
            for a, b, k in ((-0.66, -0.1, 1.2), (-0.1, 0.3, 0.85), (0.3, 0.66, 0.5)):
                c.drawPath(
                    poly([(x + a * w, y - h - w * 0.05), (x + b * w + 0.5, y - h - w * 0.05 + (0.05 * w if b < 0.5 else 0)), tip]),
                    fill(s.air(col(roof) * k, z)),
                )
            c.drawLine(*tip, tip[0], tip[1] - w * 0.25, pen(s.air('#1a1512', z), max(0.8, w * 0.03)))
        else:
            for i in range(4):
                c.drawRect(skia.Rect.MakeXYWH(x - w * 0.58 + i * w * 0.32, y - h - w * 0.26, w * 0.19, w * 0.18), p)
        for k in range(1 + int(h > w * 3)):
            yy = y - h * (0.72 - k * 0.32)
            rc = skia.Rect(x - w * 0.14, yy - w * 0.13, x - w * 0.02, yy + w * 0.13)
            c.drawRoundRect(rc, w * 0.05, w * 0.05, fill('#f4b545' if lit else s.air('#120d0c', z)))
            if lit:
                s.lights.append((x - w * 0.08, yy, max(7, w * 0.5), '#f0a63c'))

    def castle(s, u, z, size=1.0, wall='#a2927a', roof='#5a4a48', lit=False, dark=False):
        """A stronghold. `size` is about thirty metres across."""
        x = s.x_at(u, z)
        r = np.random.default_rng(int(u * 1000 + z))

        def draw(c):
            gx, gy = s.at(x, z)
            q = F / z * size
            gy += 2.5 * q
            t = 1.25 if dark else 1.0
            parts = [
                (-3, 5.5, 25 * t, 1.9 * t, 0),
                (6, 4.6, 21 * t, 2.3 * t, 0),
                (1.5, 7.5, 18, 1.2, 0),
                (-12, 5, 14 * t, 1.8 * t, 1),
                (13, 5.4, 15 * t, 1.7 * t, 1),
                (-7, 4, 11, 1.6 * t, 1),
                (4, 6.5, 9, 0, 1),
            ]
            for px, w, h, cap, front in parts:
                if front and px == -12:
                    s.turret(c, gx, gy, 25 * q, 7.5 * q, z, col(wall) * 0.85, None, r=r)
                s.turret(c, gx + px * q, gy + front * q, w * q, h * q, z, wall, roof if cap else None, cap, lit, r)
            c.drawPath(
                curve(
                    [
                        (gx + 2.6 * q, gy + 2 * q),
                        (gx + 2.8 * q, gy - 3 * q),
                        (gx + 4 * q, gy - 4.6 * q),
                        (gx + 5.2 * q, gy - 3 * q),
                        (gx + 5.4 * q, gy + 2 * q),
                    ]
                ),
                fill(s.air('#0e0a0a', z)),
            )

        s.add(z, draw)

    def ground(s):
        """How far to the side the ground is, at every point of the picture. `depth` is how far away."""
        return (np.arange(W, dtype=np.float32)[None] - W / 2) * np.minimum(s.depth, 1e6) / F

    def shadow(s, x, z, wide, deep, long, dark=0.5):
        """Darkens the ground about something large, and on the side away from the sun."""
        gx, gz = s.ground() - x, np.minimum(s.depth, 1e6) - z
        away = -s.sun[[0, 2]] / np.hypot(*s.sun[[0, 2]])
        along = np.clip(gx * away[0] + gz * away[1], 0, long)
        near = np.hypot(gx / wide, gz / deep)
        cast = np.hypot((gx - along * away[0]) / wide, (gz - along * away[1]) / deep)
        t = np.maximum(smooth(1.7, 0.8, near), smooth(1.5, 0.7, cast) * (1 - 0.75 * along / long))
        s.img *= (1 - dark * t * (s.depth < 1e8))[..., None]

    def stand(s, seen, mirror=0.0, between=(0.0, 1e8), light=('#c98a3e', 13)):
        """Stands a stronghold from strongholds.py in the country. The ground hides
        whatever is behind it, and still water at the distance `mirror` shows it.
        `between` leaves out what is nearer or farther. `light` is what shines from its
        windows: the colour, and how wide."""
        colour, alpha, away, panes = seen
        near = ndi.minimum_filter(away, 3)
        fog = np.clip(1 - np.exp(-((np.minimum(near, 1e5) / s.reach) ** 0.9)), 0, 0.93)
        colour = colour + (col(s.haze) - colour) * fog[..., None]
        if mirror:
            yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
            line = s.hy + F * (s.eye - s.water) / mirror
            down = (yy - line) / H
            # Ripples break it up, and more so nearer to us.
            sway = (fbm(xx / 60, yy / 5, 3) - 0.5) * (6 + 260 * np.clip(down, 0, 1))
            p = [2 * line - yy + (fbm(xx / 40, yy / 3, 2) - 0.5) * 16, xx + sway]
            a = ndi.gaussian_filter(ndi.map_coordinates(alpha * (away > mirror - 25), p, order=1), (3, 1))
            a = a * s.wet * smooth(0.13, 0.0, down) * (down > 0) * 0.62
            c = np.stack([ndi.map_coordinates(colour[..., i], p, order=1) for i in range(3)], -1)
            s.img += (c * 0.62 - s.img) * a[..., None]
        s.img += (colour - s.img) * (alpha * (near <= s.depth + 1.0) * (near > between[0]) * (near <= between[1]))[..., None]
        for x, y in panes:
            if between[0] < near[int(y), int(x)] <= between[1]:
                s.panes.append((x, y, *light, s.img[int(y), int(x)].copy()))

    def kindle(s):
        """Lets the windows shine that nothing has been painted over since."""
        s.lights += [(x, y, wide, c) for x, y, c, wide, was in s.panes if np.abs(s.img[int(y), int(x)] - was).max() < 12]

    # - People, beasts and things, from cutouts.py -
    def stamp(s, c, name, x, y, scale, flip=False, z=1.0, dim=1.0, hold=None, lean=0.0, shadow=True, colour='#b43a28', sink=0.0):
        """Puts a cut-out with its feet at (x, y), at `scale` pixels to the metre."""
        img, meta, w, h = cutout(name)
        q = scale * meta['span'] / h
        wide, tall = w * q, h * q
        ground = tall - meta['up'] * scale
        c.save()
        c.translate(x, y)
        c.rotate(math.degrees(lean))
        if shadow:
            c.drawOval(skia.Rect(-scale * 0.32, -scale * 0.08, scale * 0.62, scale * 0.10), fill('#120d08', 0.42, max(0.6, scale * 0.05)))
        if flip:
            c.scale(-1, 1)
        if sink:
            c.clipRect(skia.Rect(-wide, -tall, wide, -sink * scale))
        fog = min(0.93, 1 - math.exp(-((z / s.reach) ** 0.9)))
        d = min(1, dim) * (1 - fog)
        h = col(s.haze) / 255 * fog
        f = skia.ColorFilters.Matrix([d, 0, 0, 0, float(h[0]), 0, d, 0, 0, float(h[1]), 0, 0, d, 0, float(h[2]), 0, 0, 0, 1, 0])
        c.drawImageRect(
            img,
            skia.Rect.MakeXYWH(-wide / 2, -ground, wide, tall),
            skia.SamplingOptions(skia.FilterMode.kLinear, skia.MipmapMode.kLinear),
            skia.Paint(AntiAlias=True, ColorFilter=f),
        )
        if hold and meta.get('hands'):
            a, b = max(meta['hands'], key=lambda v: v[0])
            a *= scale
            b *= -scale
            m = scale
            wood = s.air(col('#4a3520') * dim, z)
            if hold == 'pike':
                c.drawLine(a - m * 0.10, 0, a + m * 0.30, -4.6 * m, pen(wood, max(0.9, m * 0.035)))
                c.drawLine(a + m * 0.30, -4.6 * m, a + m * 0.33, -4.9 * m, pen(s.air('#b9bab0', z), max(1, m * 0.06)))
            if hold == 'staff':
                c.drawLine(a + m * 0.08, 0, a - m * 0.06, -1.75 * m, pen(wood, max(1, m * 0.04)))
            if hold == 'sword':
                c.drawLine(a - m * 0.1, b, a + m * 0.95, b - m * 0.22, pen('#6a6c68', max(1, m * 0.034)))
                c.drawLine(a, b - m * 0.03, a + m * 0.95, b - m * 0.225, pen('#e2e2d6', max(0.8, m * 0.012)))
                c.drawLine(a + m * 0.02, b - m * 0.11, a + m * 0.06, b + m * 0.09, pen('#8a7440', max(1, m * 0.03)))
            if hold == 'banner':
                c.drawLine(a, 0.3 * m, a + m * 0.1, -3.6 * m, pen(wood, max(1, m * 0.045)))
                c.drawPath(
                    curve(
                        [
                            (a + 0.1 * m, -3.6 * m),
                            (a - 0.7 * m, -3.75 * m),
                            (a - 1.5 * m, -3.45 * m),
                            (a - 1.55 * m, -2.55 * m),
                            (a - 0.75 * m, -2.7 * m),
                            (a + 0.07 * m, -2.5 * m),
                        ]
                    ),
                    fill(s.air(col(colour) * dim, z)),
                )
                c.drawPath(
                    curve([(a - 0.5 * m, -3.7 * m), (a - 0.9 * m, -3.6 * m), (a - 0.95 * m, -2.65 * m), (a - 0.55 * m, -2.7 * m)]),
                    fill(s.air(col(colour) * dim * 0.65, z), 0.7),
                )
            if hold == 'torch':
                c.drawLine(a - m * 0.03, b + m * 0.2, a + m * 0.06, b - m * 0.35, pen(wood, max(1, m * 0.05)))
                t = c.getTotalMatrix().mapXY(a + m * 0.07, b - m * 0.45)
                s.lights.append((t.x(), t.y(), m * 1.0, '#ffb14a'))
                for k, r in (('#c9501a', 0.13), ('#f6a83a', 0.09), ('#ffe7a8', 0.045)):
                    c.drawPath(
                        curve(
                            [
                                (a + m * (0.07 - r), b - m * 0.36),
                                (a + m * 0.07, b - m * (0.36 + r * 3)),
                                (a + m * (0.07 + r), b - m * 0.36),
                                (a + m * 0.07, b - m * 0.31),
                            ]
                        ),
                        fill(k),
                    )
        c.restore()

    def put(s, u, z, name, big=1.0, **k):
        """Stands something on the land."""
        u = u if k.pop('wading', False) else s.dry(u, z)
        x = s.x_at(u, z)
        s.kept.append((u, z, 1.2 * big))
        s.add(z, lambda c: s.stamp(c, name, *s.at(x, z), big * F / z, z=z, **k))

    def crowd(s, n, us, zs, names=None, big=1.6, hold=None, child=0.18, both=True, **k):
        r = s.rng
        names = names or [a + str(i) for a in ('husbandman', 'husbandman', 'goodwife') for i in range(10)]
        for _ in range(n):
            u = r.uniform(*(us if not isinstance(us[0], tuple) else us[int(r.integers(len(us)))]))
            z = r.uniform(*zs)
            name = names[int(r.integers(len(names)))]
            size = big * r.uniform(0.94, 1.06)
            if names[0].startswith('husb') and r.random() < child:
                name = f'child{r.integers(10)}'
                size *= 0.66
            s.put(
                u,
                z,
                name,
                size,
                flip=k.get('flip', False) ^ bool(both and r.random() < 0.5),
                hold=hold if hold != 'pike' or r.random() < 0.75 else None,
                **{a: b for a, b in k.items() if a != 'flip'},
            )

    def haycock(s, u, z, high=2.6, colour='#a98d4e'):
        x = s.x_at(u, z)
        seed = int(z * 10 + u * 100)

        def draw(c):
            gx, gy = s.at(x, z)
            q = F / z * high
            r = np.random.default_rng(seed)
            path = curve(
                [
                    (gx - q * 0.5, gy),
                    (gx - q * 0.42, gy - q * 0.5),
                    (gx - q * 0.05, gy - q),
                    (gx + q * 0.38, gy - q * 0.55),
                    (gx + q * 0.5, gy),
                    (gx, gy + q * 0.06),
                ]
            )
            c.drawOval(skia.Rect(gx - q * 0.5, gy - q * 0.06, gx + q * 0.95, gy + q * 0.1), fill('#120d08', 0.4))
            c.drawPath(path, fill(s.air(colour, z)))
            c.save()
            c.clipPath(path, doAntiAlias=True)
            c.drawRect(skia.Rect(gx + q * 0.12, gy - q, gx + q, gy + q), fill(s.air(col(colour) * 0.5, z), 0.7, q * 0.08))
            for _ in range(int(min(260, q * 5))):
                a, b = r.uniform(-0.5, 0.5), r.random()
                c.drawLine(
                    gx + a * q * (1.05 - b),
                    gy - b * q,
                    gx + a * q * (1.05 - b) + a * q * 0.1,
                    gy - b * q + q * 0.09,
                    pen(s.air(col(colour) * r.uniform(0.55, 1.35), z), max(1, q * 0.012), 0.7),
                )
            c.restore()

        s.kept.append((u, z, high))
        s.add(z, draw)

    def fence(s, points, gap=2.6, high=1.25):
        """Posts and rails, or wattle further off."""
        pts = [np.array([s.x_at(u, z), z]) for u, z in points]
        r = s.rng
        last = None
        for a, b in zip(pts[:-1], pts[1:]):
            n = max(1, int(np.linalg.norm(b - a) / gap))
            for i in range(n):
                p = a + (b - a) * i / n + r.normal(0, 0.08, 2)
                h = high * r.uniform(0.85, 1.12)

                def draw(c, p=p, h=h, last=last):
                    w = pen(s.air('#5d4a32', p[1]), max(1, 0.13 * F / p[1]))
                    c.drawLine(*s.at(*p), *s.at(*p, h), w)
                    if last is not None and abs(p[1] - last[1]) < 40:
                        for k in (0.45, 0.85):
                            c.drawLine(*s.at(*last, high * k), *s.at(*p, high * k), pen(s.air('#75603f', p[1]), max(0.9, 0.09 * F / p[1])))

                s.add(float(p[1]), draw)
                last = p

    def near(s, name, x, d, scale, **k):
        """Stands something on the hill in front, `d` pixels below its brow."""
        s.layer(lambda c: s.stamp(c, name, x * W, s.edge[int(np.clip(x, 0, 0.999) * W)] + d, scale, **k))

    def bird(s, c, x, y, w, tilt=0.0, colour='#171310', flap=0.4, tail=True):
        c.save()
        c.translate(x, y)
        c.rotate(math.degrees(tilt))
        f = flap
        c.drawPath(
            curve(
                [
                    (-w * 0.10, 0),
                    (-w * 0.42, -w * f * 0.75),
                    (-w, -w * f * 0.45),
                    (-w * 0.62, -w * f * 0.28),
                    (-w * 0.5, -w * f * 0.12),
                    (-w * 0.2, w * 0.12),
                ]
            ),
            fill(colour),
        )
        c.drawPath(
            curve(
                [(w * 0.10, 0), (w * 0.40, -w * f), (w * 0.95, -w * f * 0.9), (w * 0.62, -w * f * 0.5), (w * 0.48, -w * f * 0.28), (w * 0.2, w * 0.1)]
            ),
            fill(colour),
        )
        c.drawPath(
            curve(
                [
                    (-w * 0.13, -w * 0.05),
                    (w * 0.0, -w * 0.24),
                    (w * 0.09, -w * 0.1),
                    (w * 0.11, w * 0.2),
                    (w * 0.13, w * 0.48),
                    (-w * 0.1, w * 0.48),
                    (-w * 0.12, w * 0.2),
                ]
            ),
            fill(colour),
        )
        c.restore()

    def flames(s, c, x, y0, w, h, seed=0, glow=1.0):
        y = y0
        r = np.random.default_rng(abs(seed))
        c.drawOval(skia.Rect(x - w * 0.8, y - h * 0.8, x + w * 0.8, y + h * 0.15), fill('#e0681c', 0.5 * glow, w * 0.22))
        for n, cc, k in ((22, '#a92f12', 1.0), (20, '#e2661d', 0.8), (18, '#f6a635', 0.58), (12, '#ffe49a', 0.34)):
            for _ in range(n):
                a = float(np.clip(r.normal(0, 0.22), -0.40, 0.40)) * w
                y = y0 + r.normal(0, 0.035) * h
                t = h * k * r.uniform(0.35, 1) * math.exp(-((a / (w * 0.5)) ** 2))
                b = w * 0.07 * r.uniform(0.6, 1.5)
                l = r.normal(0.06, 0.1) * h
                c.drawPath(
                    curve(
                        [
                            (x + a - b, y),
                            (x + a - b * 0.7, y - t * 0.4),
                            (x + a + l * 0.5, y - t * 0.72),
                            (x + a + l, y - t),
                            (x + a + l * 0.4 + b * 0.4, y - t * 0.6),
                            (x + a + b, y - t * 0.2),
                            (x + a + b * 0.8, y),
                        ]
                    ),
                    fill(cc, 0.72),
                )
        s.lights.append((x, y0 - h * 0.4, max(w, h) * 1.15, '#f08a34'))

    def smoke(s, x0, y0, wide, high, drift=0.5, colour=('#1d1816', '#6e5b4c'), thick=0.9, hot=0.0, mask=None):
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
        t = (y0 - yy) / high
        mid = x0 + drift * high * np.clip(t, 0, 2) ** 1.4
        w = wide * (0.5 + 2.1 * np.clip(t, 0, 2) ** 0.8)
        u = (xx - mid) / w
        n = fbm(u * 1.1 + 5, t * 4 + s.seed, 7, 0.52)
        m = fbm(u * 1.1 + 5.10, t * 4 + s.seed + 0.14, 7, 0.52)
        a = smooth(0.0, 0.55, 1.0 - np.abs(u) + (n - 0.5) * 1.25) * smooth(0, 0.06, t) * smooth(1.6, 0.55, t) * thick
        cc = mix(colour[0], colour[1], np.clip(0.35 + (n - m) * 6, 0, 1))
        if hot:
            cc = cc + (col('#c2561f') - cc) * (np.clip(1 - t * 3.2, 0, 1) * hot * n)[..., None]
        if mask is not None:
            a = a * mask
        s.img += (cc - s.img) * a[..., None]

    # - The hill they stand on -
    def foreground(
        s, edge, near='#40301c', far='#85703f', grass=('#3d3f1c', '#8a8440'), tufts=1.0, rough=10, stones=5, light=1.0, leaves=0, snow=None
    ):
        """`edge` is a list of (across, down), as shares of the picture."""
        xs = np.arange(W)
        e = np.interp(xs / W, [p[0] for p in edge], [p[1] for p in edge])
        e = ndi.gaussian_filter1d(e, 45) * H
        e = e + (fbm(xs / 60, xs * 0 + s.seed, 5) - 0.5) * rough * 2.4
        s.edge = e
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
        d = yy - e[None]
        m = np.clip(d + 0.5, 0, 1)
        t = np.clip(d / (H - e.min()), 0, 1)
        persp = 1 / (yy / H - 0.46).clip(0.05)
        lump = fbm(xx / W * persp * 8 + s.seed, persp * 10, 7, 0.6)
        lump2 = fbm(xx / W * persp * 8 + s.seed - 0.07, persp * 10 + 0.10, 7, 0.6)
        fine = fbm(xx / 9, yy / 5.5, 4)
        c = mix(far, near, np.clip(t * 1.15 + (lump - 0.5) * 0.9, 0, 1))
        green = smooth(0.42, 0.66, fbm(xx / W * persp * 3 + 9, persp * 5, 4))
        if snow:
            c = mix(snow[0], snow[1], np.clip(t * 0.75 + (lump - 0.5) * 1.1, 0, 1))
            green = green * 0.10
        c = c + (mix(grass[0], grass[1], np.clip(1 - t * 1.3, 0, 1)) - c) * (green * 0.8)[..., None]
        c = c * np.clip(1 + (lump - lump2) * (3.4 if not snow else 1.6), 0.55, 1.45)[..., None] * (0.86 + 0.28 * fine)[..., None] * light
        # A pool of light where the wizard stands, and dark corners.
        pool = np.exp(-(((xx / W - 0.5) / 0.34) ** 2 + ((yy / H - 0.90) / 0.13) ** 2))
        c = c * (0.80 + 0.36 * pool)[..., None]
        s.img += (c - s.img) * m[..., None]
        s.ground = m > 0.5
        r = s.rng

        def draw(q):
            for _ in range(stones):
                x = r.uniform(0, W)
                y = r.uniform(e[int(x)] + 12, H)
                k = (y / H - 0.45) * r.uniform(18, 60)
                b = col(s.rock[0]) * r.uniform(0.5, 0.85)
                pts = [
                    (x + math.cos(a) * k * r.uniform(0.8, 1.1), y + math.sin(a) * k * 0.55 * r.uniform(0.8, 1.1))
                    for a in np.sort(r.uniform(0, 6.28, 7))
                ]
                q.drawOval(skia.Rect(x - k, y + k * 0.1, x + k * 1.5, y + k * 0.75), fill('#0f0a06', 0.45, 3))
                q.drawPath(poly(pts), fill(b))
                q.save()
                q.clipPath(poly(pts), doAntiAlias=True)
                q.drawOval(skia.Rect(x - k * 1.1, y - k * 0.9, x + k * 0.45, y + k * 0.1), fill(snow[0] if snow else b * 1.45, 0.85, k * 0.12))
                q.restore()
            for _ in range(int(620 * tufts)):
                x = r.uniform(-10, W + 10)
                y = r.uniform(e[int(np.clip(x, 0, W - 1))] - 1, H + 25)
                k = (y / H - 0.42) * 95 * r.uniform(0.5, 1.2)
                g = mix(grass[0], grass[1], r.uniform(0.05, 0.95)) * (0.95 if y / H < 0.9 else 0.72)
                if abs(x / W - 0.5) < 0.2 and y / H > 0.8:
                    k *= 0.5
                for _ in range(int(r.integers(5, 13))):
                    a = r.normal(0, 0.38)
                    l = k * r.uniform(0.45, 1)
                    bx = x + r.normal(0, k * 0.16)
                    q.drawPath(
                        curve([(bx, y), (bx + math.sin(a) * l * 0.4, y - l * 0.6), (bx + math.sin(a) * l, y - math.cos(a) * l)], False),
                        pen(g * r.uniform(0.7, 1.25), max(1.0, k * 0.035), 0.88),
                    )
            for _ in range(leaves):
                x = r.uniform(0, W)
                y = r.uniform(e[int(x)] + 6, H)
                k = (y / H - 0.42) * 17
                q.save()
                q.translate(x, y)
                q.rotate(r.uniform(0, 180))
                q.drawOval(skia.Rect(-k, -k * 0.45, k, k * 0.45), fill(['#a5521f', '#8a3a18', '#b98434', '#6a4a20'][int(r.integers(4))], 0.9))
                q.restore()

        s.layer(draw)

    def brambles(s, x, y, t, colour='#6d3a1c', n=26, berries=None, snow=False):
        r = s.rng

        def draw(c):
            for _ in range(n):
                a = r.normal(0, 0.75)
                l = t * r.uniform(0.5, 1)
                b = x + r.normal(0, t * 0.18)
                p = [(b, y)]
                for i in range(1, 6):
                    f = i / 5
                    p.append((b + math.sin(a) * l * f * 1.1, y - l * (f - f * f * 0.55 * abs(a)) + r.normal(0, t * 0.015)))
                c.drawPath(curve(p, False), pen(col(colour) * r.uniform(0.55, 1.25), max(1.2, t * 0.011), 0.95))
                for q in p[1:]:
                    if r.random() < 0.8:
                        c.drawLine(*q, q[0] + r.normal(0, 0.07) * t, q[1] - r.uniform(0, 0.09) * t, pen(colour, 1.2, 0.9))
                    if berries and r.random() < 0.7:
                        c.drawCircle(q[0], q[1], t * 0.017, fill(berries))
                    elif not berries and r.random() < 0.5:
                        c.drawOval(skia.Rect.MakeXYWH(q[0], q[1], t * 0.05, t * 0.022), fill(col(colour) * 1.3))

        s.layer(draw)

    # - Finishing -
    def dusk(s, tint, dark=1.0, sat=0.6):
        """Turns the day into night, leaving lights to be put in after."""
        g = s.img.mean(2, keepdims=True)
        s.img = (g + (s.img - g) * sat) / 255 * col(tint) * dark
        s.img = np.clip(s.img, 0, 255)

    def moon(s, x, y, r, colour='#efe3b6', glow='#b9b48c', t=1.0):
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
        d = np.hypot(xx - x, yy - y)
        sky = s.depth > 1e8
        s.img += (col(glow) * 1.0)[None, None] * (np.exp(-d / (r * 3.0)) * 0.55 * sky * t)[..., None]
        face = mix('#b9a878', colour, smooth(0.35, 0.6, fbm(xx / r * 1.6, yy / r * 1.6, 4)))
        veil = smooth(0.72, 0.5, fbm(xx / 190 + s.seed, yy / 34, 5)) * 0.45 + 0.55
        s.img += (face - s.img) * (np.clip(r - d, 0, 1) * sky * veil)[..., None]

    def shine(s, power=1.0):
        small = np.zeros((H // 4, W // 4, 3), np.float32)
        yy, xx = np.mgrid[0 : H // 4, 0 : W // 4].astype(np.float32) * 4
        for x, y, r, c in s.lights:
            if r < 30:
                r0 = r * 3
                x0, x1 = int(max(0, (x - r0) // 4)), int(min(W // 4, (x + r0) // 4 + 1))
                y0, y1 = int(max(0, (y - r0) // 4)), int(min(H // 4, (y + r0) // 4 + 1))
                if x1 <= x0 or y1 <= y0:
                    continue
                q = np.s_[y0:y1, x0:x1]
            else:
                q = np.s_[:, :]
            small[q] += col(c) * np.exp(-((xx[q] - x) ** 2 + (yy[q] - y) ** 2) / (r * r))[..., None] * 0.55
        big = np.stack([ndi.zoom(small[..., i], 4, order=1) for i in range(3)], -1)[:H, :W]
        s.img = s.img + big * power * (0.25 + s.img / 255 * 1.5)

    def finish(s, warm='#f8ebd0', depth=1.0, brush=1.0, mute=0.20):
        img = np.clip(s.img, 0, 255).astype(np.float32)
        img = img + (img @ np.array([0.3, 0.55, 0.15], np.float32)[:, None] - img) * mute
        # Drag the paint along the forms, so that nothing looks drawn by rule.
        g = ndi.gaussian_filter(img.mean(2), 1.6)
        gx, gy = ndi.sobel(g, 1), ndi.sobel(g, 0)
        a, b, d = (ndi.gaussian_filter(q, 5) for q in (gx * gx, gx * gy, gy * gy))
        th = 0.5 * np.arctan2(2 * b, a - d) + math.pi / 2
        th = th + (fbm(*np.meshgrid(np.arange(W) / 90, np.arange(H) / 90), 3) - 0.5) * 0.8
        vx, vy = np.cos(th).astype(np.float32), np.sin(th).astype(np.float32)
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
        grit = np.random.default_rng(1).random((H, W)).astype(np.float32)
        acc = img * 0
        bristle = grit * 0
        tot = 0
        for k in range(-7, 8):
            p = [yy + vy * k * 1.3, xx + vx * k * 1.3]
            bristle += ndi.map_coordinates(grit, p, order=1, mode='reflect')
            if abs(k) <= 2:
                w = math.exp(-((k / 1.6) ** 2))
                tot += w
                for i in range(3):
                    acc[..., i] += w * ndi.map_coordinates(img[..., i], p, order=1, mode='nearest')
        img = img + (acc / tot - img) * min(1, 0.75 * brush)
        bristle = bristle / 15 - 0.5
        img = img * (1 + bristle * 0.26 * brush)[..., None]
        blur = np.stack([ndi.gaussian_filter(img[..., i], 14) for i in range(3)], -1)
        img = img + (img - blur) * 0.22
        # Old varnish, a deeper shadow, and dark edges.
        n = np.clip(img / 255, 0, 1)
        n = n + (n * n * (3 - 2 * n) - n) * 0.45 * depth
        n = n * (col(warm) / 255) * 1.05 + np.array([0.018, 0.012, 0.004])
        r = np.hypot((xx / W - 0.5) * 1.05, (yy / H - 0.5))
        n = n * (1 - 0.36 * smooth(0.44, 0.80, r))[..., None]
        img = n * 255
        small = np.stack([img[..., i].reshape(H // 2, 2, W // 2, 2).mean((1, 3)) for i in range(3)], -1)
        # Fine cracks, more across the picture than down it.
        h, w = small.shape[:2]
        q = np.random.default_rng(s.seed + 9)
        pts = q.uniform(0, 1, (5200, 2)) * [w, h * 1.25]
        Y, X = np.mgrid[0:h, 0:w]
        wob = (fbm(X / 14, Y / 14, 3) - 0.5) * 9
        d, _ = cKDTree(pts).query(np.c_[(X + wob).ravel(), (Y * 1.25 + wob).ravel()], k=2, workers=-1)
        d = (d[:, 1] - d[:, 0]).reshape(h, w)
        small *= (1 - 0.11 * np.clip(1 - d / 0.75, 0, 1) * smooth(0.40, 0.62, fbm(X / 130, Y / 130, 3)))[..., None]
        return np.clip(small, 0, 255).astype(np.uint8)

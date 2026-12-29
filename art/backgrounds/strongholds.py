"""Builds the college, the palace and a town in Blender, to stand in a painted country.

They are built where they stand in the scene, and seen through the same eye and
lit by the same sun. Each comes with how far away every part of it is, so the
ground can cover its feet.
"""

import math
import bpy  # Before the next two, which come with it.
import bmesh
import numpy as np
from mathutils import Vector


def plain(colour):
    """The light that a colour like #a2573c stands for."""
    q = np.array([int(colour[i : i + 2], 16) for i in (1, 3, 5)]) / 255
    return (*np.where(q <= 0.04045, q / 12.92, ((q + 0.055) / 1.055) ** 2.4), 1.0)


class Stronghold:
    def __init__(s, x, z, turn, ground, size=1.0):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        s.scene = bpy.context.scene
        s.move(x, z, turn, ground, size)
        s.stuff = {}
        s.panes = []

    def move(s, x, z, turn, ground, size=1.0):
        """Where the next parts go, and which way they face."""
        s.x, s.z, s.ground, s.size = x, z, ground, size
        s.ca, s.sa = math.cos(turn), math.sin(turn)

    # - What it is made of -
    def stone(s, name, dark, light, snow=0.0, grain=0.5):
        """Weathered stuff, with streaks down it. Snow lies on whatever faces up."""
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        t = m.node_tree
        t.nodes.clear()

        def node(kind, **k):
            n = t.nodes.new('ShaderNode' + kind)
            for key, v in k.items():
                setattr(n, key, v)
            return n

        def sums(operation, a, b, c=None):
            n = node('Math', operation=operation, use_clamp=operation == 'MULTIPLY_ADD')
            for i, v in enumerate((a, b, c)):
                if v is None:
                    continue
                if isinstance(v, (int, float)):
                    n.inputs[i].default_value = v
                else:
                    t.links.new(v, n.inputs[i])
            return n.outputs[0]

        def blotch(across, up, detail=5):
            place = node('Mapping')
            place.inputs['Scale'].default_value = (across, across, up)
            t.links.new(node('NewGeometry').outputs['Position'], place.inputs['Vector'])
            n = node('TexNoise')
            n.inputs['Scale'].default_value = 1.0
            n.inputs['Detail'].default_value = detail
            t.links.new(place.outputs[0], n.inputs['Vector'])
            return n.outputs[0]

        def blend(f, a, b):
            n = node('Mix', data_type='RGBA')
            t.links.new(f, n.inputs[0])
            for i, v in ((6, a), (7, b)):
                if isinstance(v, tuple):
                    n.inputs[i].default_value = v
                else:
                    t.links.new(v, n.inputs[i])
            return n.outputs[2]

        worn = sums('ADD', sums('MULTIPLY', blotch(grain, grain * 0.22), 0.6), sums('MULTIPLY', blotch(grain * 3, grain * 6), 0.4))
        c = blend(sums('MULTIPLY_ADD', worn, 3.4, -1.2), plain(dark), plain(light))
        if snow:
            parts = node('SeparateXYZ')
            t.links.new(node('NewGeometry').outputs['Normal'], parts.inputs[0])
            lies = sums('ADD', parts.outputs[2], sums('MULTIPLY', blotch(grain * 0.8, grain * 0.5), 0.9))
            c = blend(sums('MULTIPLY_ADD', lies, 4.0, -4.0 * (1.35 - snow)), c, blend(sums('MULTIPLY_ADD', blotch(grain * 0.5, grain * 1.6), 3.0, -1.0), plain('#b9b6ac'), plain('#e6e2d6')))
        body = node('BsdfDiffuse')
        t.links.new(c, body.inputs[0])
        t.links.new(body.outputs[0], node('OutputMaterial').inputs[0])
        s.stuff[name] = m

    def glow(s, name, colour, power):
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        t = m.node_tree
        t.nodes.clear()
        light = t.nodes.new('ShaderNodeEmission')
        light.inputs[0].default_value = plain(colour)
        light.inputs[1].default_value = power
        t.links.new(light.outputs[0], t.nodes.new('ShaderNodeOutputMaterial').inputs[0])
        s.stuff[name] = m

    # - Its parts: `a` is along the front, `b` is away from us, `up` is above its ground -
    def place(s, a, b, up):
        a, b, up = a * s.size, b * s.size, up * s.size
        return (s.x + a * s.ca - b * s.sa, s.z + a * s.sa + b * s.ca, s.ground + up)

    def mesh(s, points, faces, stuff):
        m = bpy.data.meshes.new('part')
        m.from_pydata([s.place(*p) for p in points], [], faces)
        m.materials.append(s.stuff[stuff])
        o = bpy.data.objects.new('part', m)
        s.scene.collection.objects.link(o)
        # The faces are given in any order, so turn them all outwards.
        b = bmesh.new()
        b.from_mesh(m)
        bmesh.ops.recalc_face_normals(b, faces=b.faces)
        b.to_mesh(m)
        b.free()

    def box(s, a0, a1, b0, b1, low, high, stuff):
        q = [(a, b, u) for u in (low, high) for a, b in ((a0, b0), (a1, b0), (a1, b1), (a0, b1))]
        s.mesh(q, [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], stuff)

    def drum(s, a, b, low, high, r0, r1, stuff, sides=28):
        """A round wall, or a cone when its top is narrow."""
        q = []
        for up, r in ((low, r0), (high, r1)):
            q += [(a + r * math.cos(i / sides * 2 * math.pi), b + r * math.sin(i / sides * 2 * math.pi), up) for i in range(sides)]
        f = [(i, (i + 1) % sides, sides + (i + 1) % sides, sides + i) for i in range(sides)]
        s.mesh(q, [*f, tuple(range(sides)), tuple(range(sides, 2 * sides))], stuff)

    def gabled(s, a0, a1, b0, b1, low, eaves, ridge, wall, roof):
        """A house with its ridge along the front, and its gables at the ends."""
        mid = (b0 + b1) / 2
        q = [(a, b, u) for a in (a0, a1) for b, u in ((b0, low), (b1, low), (b1, eaves), (mid, ridge), (b0, eaves))]
        s.mesh(q, [(0, 1, 2, 3, 4), (5, 6, 7, 8, 9), (0, 5, 9, 4), (1, 6, 7, 2)], wall)
        out = 0.35
        drop = out * (ridge - eaves) / (mid - b0)
        for b, side in ((b0, -1), (b1, 1)):
            e, k = b + side * out, eaves - drop
            q = [(a, y, u + t) for t in (0.05, 0.55) for a in (a0 + 0.3, a1 - 0.3) for y, u in ((e, k), (mid, ridge))]
            s.mesh(q, [(0, 1, 3, 2), (4, 5, 7, 6), (0, 2, 6, 4), (0, 1, 5, 4), (2, 3, 7, 6), (1, 3, 7, 5)], roof)

    def spire(s, a, b, wide, deep, low, high, stuff, keep=0.0):
        """A roof with four slopes. `keep` is how much of its width the ridge has."""
        w, d = wide / 2, deep / 2
        q = [(a - w, b - d, low), (a + w, b - d, low), (a + w, b + d, low), (a - w, b + d, low), (a - w * keep, b, high), (a + w * keep, b, high)]
        s.mesh(q, [(0, 1, 5, 4), (1, 2, 5), (2, 3, 4, 5), (3, 0, 4), (0, 1, 2, 3)], stuff)

    def window(s, a, b, up, face, wide, tall, stuff, radius=0.0):
        """A pane on a wall that looks along `face`, or on a round one."""
        n = (math.sin(face), -math.cos(face))
        a, b = a + n[0] * (radius + 0.12), b + n[1] * (radius + 0.12)
        w = wide / 2
        q = [(a + n[1] * k * w, b - n[0] * k * w, up + v) for k, v in ((-1, 0), (1, 0), (1, tall * 0.8), (0, tall), (-1, tall * 0.8))]
        s.mesh(q, [(0, 1, 2, 3, 4)], stuff)
        if stuff == 'lit':
            s.panes.append(s.place(a + n[0] * 0.3, b + n[1] * 0.3, up + tall / 2))

    def casement(s, a, b, up, face, wide, tall, stuff):
        """A square window in a frame, with bars across it, so that a light in it is seen to be a window."""
        n = (math.sin(face), -math.cos(face))

        def slab(k0, k1, u0, u1, out, what):
            q = [(a + n[0] * out + n[1] * k, b + n[1] * out - n[0] * k, up + u) for k, u in ((k0, u0), (k1, u0), (k1, u1), (k0, u1))]
            s.mesh(q, [(0, 1, 2, 3)], what)

        w = wide / 2
        slab(-w - 0.2, w + 0.2, -0.2, tall + 0.2, 0.10, 'beam')
        slab(-w, w, 0, tall, 0.14, stuff)
        slab(-0.08, 0.08, 0, tall, 0.18, 'beam')
        slab(-w, w, tall * 0.55 - 0.07, tall * 0.55 + 0.07, 0.18, 'beam')
        if stuff == 'lit':
            s.panes.append(s.place(a + n[0] * 0.3, b + n[1] * 0.3, up + tall / 2))

    def tower(s, a, b, r, low, high, cap, wall='wall', roof='roof', lit=(), dark=()):
        s.drum(a, b, low, high, r * 1.04, r, wall)
        s.drum(a, b, high - r * 0.30, high, r * 1.02, r * 1.13, wall)
        s.drum(a, b, high, high + cap * 0.16, r * 1.30, r * 0.98, roof)
        s.drum(a, b, high + cap * 0.16, high + cap, r * 0.98, 0.05, roof)
        s.drum(a, b, high + cap * 0.97, high + cap * 1.12, r * 0.03, r * 0.02, 'iron', 6)
        for places, stuff in ((dark, 'dark'), (lit, 'lit')):
            for face, up in places:
                s.window(a, b, up, face, r * 0.20, r * 0.42, stuff, r * 1.02)

    def battlements(s, a0, a1, b, low, high, thick, tooth):
        s.box(a0, a1, b, b + thick, low, high, 'wall')
        for i in range(int((a1 - a0) / tooth / 2) + 1):
            a = a0 + i * tooth * 2
            s.box(a, min(a + tooth, a1), b - 0.2, b + thick * 0.4, high, high + tooth * 0.9, 'wall')

    # - Seeing it -
    def see(s, w, h, f, eye, horizon, sun, sky, warm, power, samples=48):
        """Its picture, its distance, and where its lit windows show, for a whole canvas."""
        scene = s.scene
        points = np.array([v.co for o in scene.objects for v in o.data.vertices])
        u, v = w / 2 + points[:, 0] * f / points[:, 1], horizon + f * (eye - points[:, 2]) / points[:, 1]
        x0, x1 = (int(np.clip(q, 0, w)) for q in (u.min() - 8, u.max() + 8))
        y0, y1 = (int(np.clip(q, 0, h)) for q in (v.min() - 8, v.max() + 8))
        lens = bpy.data.cameras.new('eye')
        lens.sensor_width = 36
        lens.sensor_fit = 'HORIZONTAL'
        lens.lens = 36 * f / w
        lens.shift_y = (horizon - h / 2) / w
        lens.clip_end = 9000
        camera = bpy.data.objects.new('eye', lens)
        camera.location = (0, 0, eye)
        camera.rotation_euler = (math.pi / 2, 0, 0)
        scene.collection.objects.link(camera)
        scene.camera = camera
        light = bpy.data.lights.new('sun', 'SUN')
        light.energy = power
        light.color = plain(warm)[:3]
        light.angle = 0.12
        lamp = bpy.data.objects.new('sun', light)
        # Blender counts depth as its second axis, and height as its third.
        lamp.rotation_euler = Vector((sun[0], sun[2], sun[1])).to_track_quat('Z', 'Y').to_euler()
        scene.collection.objects.link(lamp)
        scene.world = bpy.data.worlds.new('sky')
        scene.world.use_nodes = True
        scene.world.node_tree.nodes['Background'].inputs[0].default_value = plain(sky)
        r = scene.render
        r.engine = 'CYCLES'
        scene.cycles.samples = samples
        scene.cycles.use_denoising = False
        scene.cycles.max_bounces = 3
        scene.view_settings.view_transform = 'Standard'
        r.resolution_x, r.resolution_y, r.resolution_percentage = w, h, 100
        r.film_transparent = True
        r.use_border = r.use_crop_to_border = True
        r.border_min_x, r.border_max_x = x0 / w, x1 / w
        r.border_min_y, r.border_max_y = 1 - y1 / h, 1 - y0 / h
        r.image_settings.file_format = 'OPEN_EXR'
        r.image_settings.color_mode = 'RGBA'
        r.image_settings.color_depth = '32'

        def shot():
            r.filepath = bpy.app.tempdir + 'shot.exr'
            bpy.ops.render.render(write_still=True)
            q = bpy.data.images.load(r.filepath, check_existing=False)
            a = np.array(q.pixels[:], np.float32).reshape(q.size[1], q.size[0], 4)[::-1]
            bpy.data.images.remove(q)
            return a

        a = shot()
        alpha = np.clip(a[..., 3], 0, 1)
        c = np.clip(a[..., :3] / np.maximum(alpha, 1e-4)[..., None], 0, 1)
        c = np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055) * 255
        # Again, with every part the colour of its distance.
        m = bpy.data.materials.new('distance')
        m.use_nodes = True
        t = m.node_tree
        t.nodes.clear()
        parts, light = t.nodes.new('ShaderNodeSeparateXYZ'), t.nodes.new('ShaderNodeEmission')
        t.links.new(t.nodes.new('ShaderNodeNewGeometry').outputs['Position'], parts.inputs[0])
        t.links.new(parts.outputs[1], light.inputs[0])
        t.links.new(light.outputs[0], t.nodes.new('ShaderNodeOutputMaterial').inputs[0])
        bpy.context.view_layer.material_override = m
        scene.cycles.samples = 1
        d = shot()
        far = np.where(d[..., 3] > 0.5, d[..., 0], 1e9)
        whole = np.zeros((h, w, 3), np.float32), np.zeros((h, w), np.float32), np.full((h, w), 1e9, np.float32)
        q = np.s_[y0 : y0 + a.shape[0], x0 : x0 + a.shape[1]]
        whole[0][q], whole[1][q], whole[2][q] = c, alpha, far
        shown = []
        for x, z, up in s.panes:
            px, py = w / 2 + x * f / z, horizon + f * (eye - up) / z
            if 0 <= px < w and 0 <= py < h and whole[2][int(py), int(px)] > z - 0.8:
                shown.append((px, py))
        return *whole, shown


def college(x, z, turn):
    """Caer Luan, as it is in the game: two long houses side by side in a lake,
    a round tower at each end of the front, and a belfry with the lamp in it."""
    s = Stronghold(x, z, turn, 0.0)
    s.stone('wall', '#54433a', '#8d7365', grain=0.55)
    s.stone('foot', '#5c564b', '#8d8574', snow=0.30, grain=0.9)
    s.stone('trim', '#857b69', '#a59a85', snow=0.45)
    s.stone('roof', '#46403a', '#6b5b4f', snow=0.90, grain=0.35)
    s.stone('copper', '#404a44', '#68746c', snow=0.50, grain=0.5)
    s.stone('iron', '#1d1a18', '#2b2622')
    s.stone('dark', '#14110f', '#201b18')
    s.glow('lit', '#e0a04c', 1.0)
    L = 19.0
    for b0, b1, ridge in ((-10.0, 0.0, 22.5), (0.0, 10.0, 22.5)):
        s.gabled(-L, L, b0, b1, -2, 14.0, ridge, 'wall', 'roof')
    s.box(-L - 0.4, L + 0.4, -10.4, 10.4, -2, 1.7, 'foot')
    for up in (6.0, 10.4):
        s.box(-L - 0.12, L + 0.12, -10.12, 10.12, up, up + 0.3, 'trim')
    for end in (-1, 1):
        for k, side in enumerate((-1, 1)):
            for i in range(3):
                s.window(end * L, side * 5 + (i - 1) * 2.6, 11.2 if i != 1 else 15.6, end * math.pi / 2, 1.0, 1.9, 'lit' if (i + k) % 3 == 1 and end < 0 else 'dark')
                s.window(end * L, side * 5 + (i - 1) * 2.6, 7.0, end * math.pi / 2, 1.0, 1.9, 'dark')
    for i in range(7):
        for row, up in enumerate((2.4, 7.0, 11.2)):
            if i == 3 and not row:
                continue
            s.window(-10.8 + i * 3.6, -10.0, up, 0.0, 1.15, 2.0, 'lit' if (i * 5 + row * 3) % 7 in (1, 4) else 'dark')
    s.box(-2.0, 2.0, -10.7, -10.0, 0, 5.2, 'trim')
    s.window(0, -10.7, 1.4, 0.0, 2.2, 3.2, 'dark')
    for a, b in ((-9, -5), (6, -5), (-4, 5), (13, 5)):
        s.box(a - 0.9, a + 0.9, b - 0.7, b + 0.7, 18, 26.0, 'wall')
        s.box(a - 1.1, a + 1.1, b - 0.9, b + 0.9, 25.4, 26.1, 'trim')
    for side in (-1, 1):
        a = side * L
        s.drum(a, -10, -2, 1.7, 6.3, 6.1, 'foot')
        s.tower(a, -10, 5.7, 0, 17.0, 13.5, 'wall', 'copper', lit=[(0.35, 12.0), (-0.6, 7.2)] if side < 0 else [(-0.5, 12.0), (0.2, 2.8)],
                dark=[(-0.6, 12.0), (0.35, 7.2), (-0.1, 2.8), (-1.2, 9.5)] if side < 0 else [(0.4, 12.0), (-0.5, 7.2), (0.5, 7.2)])
    # The belfry, and the lamp.
    a, b = 4.0, 11.5
    s.box(a - 3.6, a + 3.6, b - 3.6, b + 3.6, -2, 30.0, 'wall')
    s.box(a - 3.8, a + 3.8, b - 3.8, b + 3.8, 29.4, 30.0, 'trim')
    for i in (-1, 1):
        s.window(a + i * 1.5, b - 3.6, 25.4, 0.0, 1.5, 3.2, 'dark')
        s.window(a - 3.6, b + i * 1.5, 25.4, -math.pi / 2, 1.5, 3.2, 'dark')
    s.spire(a, b, 8.4, 8.4, 30.0, 35.0, 'copper')
    s.box(a - 1.7, a + 1.7, b - 1.7, b + 1.7, 32.5, 33.6, 'trim')
    s.drum(a, b, 33.6, 36.4, 0.9, 0.9, 'lit', 10)
    for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        s.box(a + i * 1.4 - 0.22, a + i * 1.4 + 0.22, b + j * 1.4 - 0.22, b + j * 1.4 + 0.22, 33.6, 36.6, 'iron')
    s.spire(a, b, 4.6, 4.6, 36.4, 38.6, 'copper')
    s.drum(a, b, 37.4, 48.0, 1.0, 0.05, 'copper', 10)
    s.lamp = s.place(a, b, 35.0)
    # The bridge, on its arches, to the near shore.
    end = -104.0
    s.box(-2.4, 2.4, end, -10.4, 0.9, 2.0, 'foot')
    for side in (-1, 1):
        s.box(side * 2.4 - 0.3, side * 2.4 + 0.3, end, -10.4, 1.8, 3.0, 'trim')
    for i in range(12):
        b = -17 - i * 7.6
        s.box(-2.7, 2.7, b - 1.2, b + 1.2, -2, 1.5, 'foot')
    return s


def palace(x, z, turn, ground):
    """The Foe's palace: towers crowded on a rock, no two alike, about a gatehouse and a tall hall."""
    s = Stronghold(x, z, turn, ground, 1.22)
    s.stone('wall', '#33322f', '#7e7a71', snow=0.34, grain=0.11)
    s.stone('roof', '#262427', '#484549', snow=0.66, grain=0.12)
    s.stone('iron', '#15110f', '#1f1a18')
    s.stone('dark', '#0c0a0a', '#120f0f')
    s.glow('lit', '#9cb35a', 0.8)
    low = -90
    # The curtain wall steps down with the rock.
    for a0, a1, b, high in ((-66, -40, -14, 13), (-40, -14, -26, 20), (22, 48, -22, 18), (48, 74, -8, 9)):
        s.battlements(a0, a1, b, low, high, 5, 2.4)
    s.tower(-68, -10, 7.0, low, 28, 21, dark=[(0.2, 18), (-0.5, 8)])
    s.tower(-40, -22, 8.0, low, 46, 27, dark=[(0.3, 36), (-0.4, 24), (0.2, 12)], lit=[(-0.2, 36)])
    s.tower(-21, -28, 4.6, low, 33, 17, dark=[(0.0, 24)])
    s.tower(24, -26, 9.0, low, 38, 27, dark=[(-0.5, 28), (0.4, 16)], lit=[(0.3, 28)])
    s.tower(49, -14, 6.4, low, 52, 25, dark=[(0.2, 42), (-0.3, 24)], lit=[(-0.4, 33)])
    s.tower(76, -2, 6.0, low, 19, 17, dark=[(-0.2, 10)])
    # The gatehouse, with its steep roof.
    s.box(-15, 17, -32, -10, low, 34, 'wall')
    s.box(-15.8, 17.8, -32.8, -9.2, 31, 34, 'wall')
    s.spire(1, -21, 36, 26, 34, 62, 'roof', 0.42)
    s.window(1, -32, 0, 0.0, 8, 13, 'dark')
    for a, stuff in ((-8, 'lit'), (-4.5, 'lit'), (5.5, 'dark'), (9, 'lit')):
        s.window(a, -32, 20, 0.0, 2.0, 5.0, stuff)
    # The hall, end on to the weather.
    s.gabled(-34, 40, 6, 32, low, 44, 78, 'wall', 'roof')
    for i in range(7):
        s.window(-28 + i * 10, 6, 28, 0.0, 2.6, 12, 'lit' if i in (4,) else 'dark')
    # The high towers behind.
    s.tower(-12, 22, 10.5, low, 100, 40, dark=[(0.3, 86), (-0.4, 70), (0.2, 54)], lit=[(-0.1, 87)])
    s.tower(-23.5, 17, 4.0, low, 84, 20, dark=[(0.0, 76)])
    s.tower(30, 34, 8.0, low, 80, 36, dark=[(-0.3, 68), (0.3, 56)], lit=[(0.1, 69)])
    s.tower(-52, 24, 6.5, low, 60, 28, dark=[(0.2, 50)])
    s.tower(60, 28, 6.0, low, 36, 22, dark=[(-0.2, 28)])
    return s


def town(houses, church):
    """The houses by the river, and the church on its other bank. Each of `houses` is
    where it stands: its x, distance, turn and ground. So is `church`."""
    s = Stronghold(0, 0, 0, 0)
    s.stone('lime', '#6f675a', '#a0957f', snow=0.1, grain=0.8)
    s.stone('daub', '#5f5344', '#8d7c63', snow=0.1, grain=0.8)
    s.stone('brick', '#4f3e35', '#80685a', snow=0.1, grain=0.9)
    s.stone('stone', '#4b4841', '#8a8375', snow=0.30, grain=0.5)
    s.stone('thatch', '#4a3f30', '#75664d', snow=0.60, grain=0.55)
    s.stone('slate', '#33373a', '#6a6d6b', snow=0.56, grain=0.4)
    s.stone('beam', '#2a211a', '#43362a')
    s.stone('iron', '#1d1a18', '#2b2622')
    s.stone('dark', '#14110f', '#201b18')
    s.glow('lit', '#e0a04c', 0.9)
    for i, (x, z, turn, ground) in enumerate(houses):
        s.move(x, z, turn, ground)
        L, D, high = 4.8 + i * 3 % 5 * 0.5, 3.2 + i % 3 * 0.45, 3.5
        ridge = high + D * 1.25
        wall = ('lime', 'daub', 'brick', 'lime')[i % 4]
        s.gabled(-L, L, -D, D, -2.5, high, ridge, wall, 'thatch')
        if wall != 'brick':
            for a in np.linspace(-L, L, 6):
                s.box(a - 0.11, a + 0.11, -D - 0.07, -D, 0, high, 'beam')
            for up in (0.1, 1.0, high - 0.35):
                s.box(-L, L, -D - 0.07, -D, up, up + 0.2, 'beam')
            for end in (-1, 1):
                a0, a1 = sorted((end * L, end * (L + 0.07)))
                for b in (-D + 0.1, 0, D - 0.1):
                    s.box(a0, a1, b - 0.11, b + 0.11, 0, high, 'beam')
                s.box(a0, a1, -D, D, high - 0.1, high + 0.12, 'beam')
        s.box(-0.55, 0.55, -D - 0.12, -D, 0, 2.1, 'dark')
        for k, a in enumerate((-L * 0.62, L * 0.62)):
            s.casement(a, -D, 1.25, 0.0, 1.2, 1.2, 'dark' if (i + k) % 3 == 0 else 'lit')
        for end in (-1, 1):
            face = end * math.pi / 2
            s.casement(end * L, -D * 0.45, 1.25, face, 1.1, 1.2, 'lit' if i % 2 else 'dark')
            s.casement(end * L, 0, high + 0.6, face, 0.8, 0.9, 'dark' if i % 2 else 'lit')
        a = L * (0.5 if i % 2 else -0.45)
        s.box(a - 0.5, a + 0.5, -0.45, 0.45, high, ridge + 1.3, 'brick')
        s.box(a - 0.62, a + 0.62, -0.57, 0.57, ridge + 1.0, ridge + 1.3, 'stone')
    s.move(*church)
    s.gabled(-9, 11, -4.5, 4.5, -4, 7.0, 14.2, 'stone', 'slate')
    s.gabled(11, 16, -3.2, 3.2, -4, 5.6, 10.6, 'stone', 'slate')
    s.box(-9.3, 11.3, -4.8, 4.8, -4, 0.8, 'stone')
    for i in range(5):
        a = -7.6 + i * 4.4
        s.box(a - 0.45, a + 0.45, -5.7, -4.5, -4, 4.6, 'stone')
        s.box(a - 0.45, a + 0.45, -5.1, -4.5, 4.6, 6.2, 'stone')
        if i < 4:
            s.window(a + 2.2, -4.5, 2.0, 0.0, 1.3, 3.6, 'lit' if i in (0, 2) else 'dark')
    s.window(13.5, -3.2, 2.0, 0.0, 1.0, 2.6, 'dark')
    s.box(-15.2, -9.0, -3.1, 3.1, -4, 16.5, 'stone')
    for up in (5.4, 11.0, 16.0):
        s.box(-15.4, -8.8, -3.3, 3.3, up, up + 0.45, 'stone')
    for a in (-15.2, -9.0):
        s.box(a - 0.6, a + 0.6, -3.9, -2.4, -4, 9.5, 'stone')
    s.window(-12.1, -3.1, 0, 0.0, 1.9, 3.4, 'dark')
    s.window(-12.1, -3.1, 7.2, 0.0, 0.9, 2.0, 'lit')
    for i in (-1, 1):
        s.window(-12.1 + i * 1.1, -3.1, 12.2, 0.0, 1.0, 2.6, 'dark')
        s.window(-15.2, i * 1.1, 12.2, -math.pi / 2, 1.0, 2.6, 'dark')
    s.spire(-12.1, 0, 7.0, 7.0, 16.45, 30.0, 'slate')
    s.box(-12.22, -11.98, -0.12, 0.12, 29.5, 32.4, 'iron')
    s.box(-12.8, -11.4, -0.12, 0.12, 31.2, 31.45, 'iron')
    return s

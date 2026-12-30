"""Renders the game's own people and animals, and some things built here, as
cut-outs for the paintings: see README.md.

Everything is lit from the upper left, like the country it is put into.
"""

import json
import math
import os
import sys
import traceback
import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
GAME, OUT = os.path.join(HERE, '..', '..', 'game'), os.path.join(HERE, 'cutouts')
D = bpy.data
WOOLS = ['7d4a38', '8a7a4c', '4f5d68', '8f2f24', '6b6a4a', '6a5644', 'a08a5c', '3c4a50', 'b8a988', '47382e']


def lin(h, k=1.0):
    return tuple((((int(h[i : i + 2], 16) / 255) * k) ** 2.2) for i in (0, 2, 4)) + (1,)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.cycles.samples = 20
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 3
    s.render.film_transparent = True
    s.view_settings.view_transform = 'Standard'
    s.render.threads_mode = 'FIXED'
    s.render.threads = 1
    w = D.worlds.new('w')
    s.world = w
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (0.62, 0.66, 0.66, 1)
    w.node_tree.nodes['Background'].inputs[1].default_value = 0.55
    for rot, e, c, size in (((math.radians(48), 0, math.radians(-42)), 3.6, (1, 0.86, 0.66), 0.12),):
        l = D.lights.new('sun', 'SUN')
        l.energy = e
        l.color = c
        l.angle = size
        o = D.objects.new('sun', l)
        o.rotation_euler = rot
        s.collection.objects.link(o)


def shot(name, span, up, wide=1.0, px=420, raised=9, hands=None):
    """`span` metres from top to bottom, with the ground `up` metres from the bottom."""
    s = bpy.context.scene
    cam = D.cameras.new('c')
    cam.type = 'ORTHO'
    cam.ortho_scale = span * max(wide, 1)
    o = D.objects.new('c', cam)
    s.collection.objects.link(o)
    s.camera = o
    a = math.radians(raised)
    mid = (span / 2 - up) / math.cos(a)
    o.location = (0, -40 * math.cos(a), mid + 40 * math.sin(a))
    o.rotation_euler = (math.pi / 2 - a, 0, 0)
    s.render.resolution_x = int(px * wide)
    s.render.resolution_y = px
    s.render.filepath = f'{OUT}/{name}.png'
    s.render.image_settings.color_mode = 'RGBA'
    bpy.ops.render.render(write_still=True)
    meta = {'span': span, 'up': up}
    if hands:
        meta['hands'] = [[v.x, v.z * math.cos(a) + v.y * math.sin(a)] for v in hands]
    json.dump(meta, open(f'{OUT}/{name}.json', 'w'))


def painted(model, dyes=None):
    m = D.materials.new(model)
    m.use_nodes = True
    t = m.node_tree
    b = t.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value = 0.85
    b.inputs['Specular IOR Level'].default_value = 0.2

    def image(path, data=False):
        n = t.nodes.new('ShaderNodeTexImage')
        n.image = D.images.load(path)
        n.interpolation = 'Linear'
        if data:
            n.image.colorspace_settings.name = 'Non-Color'
        return n

    base = f'{GAME}/models/{model}'
    c = image(base + '_colour.webp')
    out = c.outputs[0]
    if dyes:
        d = image(base + '_dyes.webp', True)
        sep = t.nodes.new('ShaderNodeSeparateColor')
        t.links.new(d.outputs[0], sep.inputs[0])
        for i, dye in enumerate(dyes):
            x = t.nodes.new('ShaderNodeMix')
            x.data_type = 'RGBA'
            x.blend_type = 'MULTIPLY'
            x.clamp_result = False
            t.links.new(sep.outputs[i], x.inputs[0])
            t.links.new(out, x.inputs[6])
            x.inputs[7].default_value = tuple((v * 0.72 + sum(lin(dye)[:3]) / 3 * 0.28) * 0.8 / 0.4 for v in lin(dye)[:3]) + (1,)
            out = x.outputs[2]
    g = t.nodes.new('ShaderNodeGamma')
    g.inputs[1].default_value = 0.92
    t.links.new(out, g.inputs[0])
    t.links.new(g.outputs[0], b.inputs['Base Color'])
    t.links.new(c.outputs[1], b.inputs['Alpha'])
    return m


def plain(name, colour, rough=0.9, grain=0.0, along=(1, 1, 1), metal=0.0, scale=6.0, dark=0.45):
    m = D.materials.new(name)
    m.use_nodes = True
    t = m.node_tree
    b = t.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metal
    b.inputs['Base Color'].default_value = lin(colour)
    b.inputs['Specular IOR Level'].default_value = 0.25
    if grain:
        co = t.nodes.new('ShaderNodeTexCoord')
        mp = t.nodes.new('ShaderNodeMapping')
        mp.inputs['Scale'].default_value = along
        n = t.nodes.new('ShaderNodeTexNoise')
        n.inputs['Scale'].default_value = scale
        n.inputs['Detail'].default_value = 8
        r = t.nodes.new('ShaderNodeValToRGB')
        r.color_ramp.elements[0].position = 0.33
        r.color_ramp.elements[1].position = 0.68
        r.color_ramp.elements[0].color = lin(colour, dark)
        r.color_ramp.elements[1].color = lin(colour, 1.15)
        t.links.new(co.outputs['Object'], mp.inputs[0])
        t.links.new(mp.outputs[0], n.inputs[0])
        t.links.new(n.outputs[0], r.inputs[0])
        t.links.new(r.outputs[0], b.inputs['Base Color'])
        bp = t.nodes.new('ShaderNodeBump')
        bp.inputs['Strength'].default_value = grain
        bp.inputs['Distance'].default_value = 0.05
        t.links.new(n.outputs[0], bp.inputs['Height'])
        t.links.new(bp.outputs[0], b.inputs['Normal'])
    return m


def bring(model, file, turn, action, frame, tall=1.0, dyes=None, lay=None, at=(0, 0, 0), pose=None):
    before = set(D.objects)
    bpy.ops.import_scene.gltf(filepath=f'{GAME}/models/{file}.glb')
    new = [o for o in D.objects if o not in before]
    body = arm = None
    for o in new:
        if o.name.startswith('Icosphere'):
            D.objects.remove(o)
        elif o.type == 'ARMATURE':
            arm = o
        elif o.type == 'MESH':
            body = o
    body.data.materials.clear()
    body.data.materials.append(painted(model, dyes))
    acts = [a for a in D.actions if a.name.split('.')[0] == action]
    act = acts[-1]
    arm.animation_data_create()
    for tr in arm.animation_data.nla_tracks:
        tr.mute = True
    arm.animation_data.action = act
    if getattr(act, 'slots', None):
        arm.animation_data.action_slot = act.slots[0]
    bpy.context.scene.frame_set(int(frame * act.frame_range[1]))
    if pose:
        arm.animation_data.action = None
        bpy.context.view_layer.update()
        pose(arm)
    root = D.objects.new('root', None)
    bpy.context.scene.collection.objects.link(root)
    top = arm
    while top.parent:
        top = top.parent
    top.parent = root
    root.scale = (tall,) * 3
    root.rotation_euler = (math.radians(lay) if lay else 0, 0, math.radians(turn))
    root.location = at
    bpy.context.view_layer.update()
    return arm, body


def hands(arm):
    return [
        arm.matrix_world @ b.tail for b in arm.pose.bones if 'hand' in b.name.lower() and not any(k in b.name.lower() for k in ('finger', 'thumb'))
    ]


def wear(arm, item, colour, k=1.0):
    before = set(D.objects)
    bpy.ops.import_scene.gltf(filepath=f'{GAME}/models/human/headgear.glb')
    for o in [o for o in D.objects if o not in before]:
        if o.name.split('.')[0] != item:
            D.objects.remove(o, do_unlink=True)
            continue
        o.data.materials.clear()
        o.data.materials.append(plain('hat', colour, grain=0.2))
        head = next(b for b in arm.pose.bones if b.name.lower() == 'head')
        rest = arm.data.bones[head.name].matrix_local
        neck = Vector((0, 0.012, 1.47))
        big = Matrix.Translation(neck) @ Matrix.Scale(k, 4) @ Matrix.Translation(-neck)
        o.parent = None
        o.matrix_world = arm.matrix_world @ head.matrix @ rest.inverted() @ big


FACES = {'right': 90, 'left': -90, 'front': 0, 'back': 180}  # Which way they look, seen from here.
PEOPLE = {}  # name: (model, action, frame, turn, headgear)
for i, (act, fr) in enumerate(
    (
        ('walk-loop', 0.1),
        ('idle-loop', 0.3),
        ('walk-loop', 0.6),
        ('strike', 0.45),
        ('run-loop', 0.3),
        ('cast', 0.55),
        ('idle-loop', 0.8),
        ('shoot', 0.5),
        ('walk-loop', 0.35),
        ('fire', 0.5),
    )
):
    for m, gear in (
        ('husbandman', ['felt_hat', 'cap', 'straw_hat', 'hood', 'cap'][i % 5]),
        ('goodwife', ['coif', 'kerchief', 'coif', 'straw_hat', 'kerchief'][i % 5]),
        ('child', ['cap', 'coif', 'hood', '', 'cap'][i % 5]),
    ):
        PEOPLE[f'{m}{i}'] = (m, act, fr, [70, 150, 110, 60, 95, 40, 200, 80, 135, 100][i], gear, i)


def person(name):
    m, act, fr, turn, gear, i = PEOPLE[name]
    q = {'husbandman': 0, 'goodwife': 3, 'child': 6}[m]
    arm, _ = bring(
        'human/' + m,
        f'human/{m}_8k',
        turn,
        act,
        fr,
        1.0,
        [
            WOOLS[(i + q) % 10],
            WOOLS[(i * 3 + q + 1) % 10] if m != 'goodwife' else ['b5ab94', '8f8672', '7a7f80'][i % 3],
            ['3a2a1e', '6b4a2c', '8a8378'][i % 3],
        ],
    )
    if gear:
        wear(
            arm,
            gear,
            {'coif': 'd6cdb8', 'kerchief': 'cdc3ac', 'straw_hat': 'a98d55'}.get(gear, ['3b2f28', '7a2f26', '4a4a3a'][i % 3]),
            1.24 if m == 'child' else 1.0,
        )
    shot(name, 2.5, 0.25, 1.0, 380, hands=hands(arm))


CAST = {  # Those with a face of their own: (folder/model, file, action, frame, turn)
    'beak': ('masker', 'cast', 0.5, 60),
    'masker2': ('masker', 'idle-loop', 0.4, -40),
    'masker3': ('masker', 'walk-loop', 0.3, 100),
    'redhat': ('mercenary', 'strike', 0.45, 80),
    'duellist': ('lady', 'strike', 0.5, 75),
    'duellist2': ('falconer', 'strike', 0.6, -80),
    'soldier1': ('mercenary', 'walk-loop', 0.2, 90),
    'soldier2': ('zealot', 'walk-loop', 0.55, 90),
    'soldier3': ('gunner', 'fire', 0.4, 85),
    'soldier4': ('witchfinder', 'idle-loop', 0.3, 60),
    'monk1': ('scholar', 'walk-loop', 0.3, 80),
    'monk2': ('acolyte', 'idle-loop', 0.4, -60),
    'drover': ('herdsman', 'walk-loop', 0.3, 80),
    'hillwoman': ('hillwoman', 'walk-loop', 0.5, 100),
    'fairy1': ('huldra', 'cast', 0.4, 60),
    'fairy2': ('huldra', 'walk-loop', 0.3, -70),
    'fairy3': ('gardener', 'cast', 0.6, 130),
    'fishwife': ('fishwife', 'idle-loop', 0.5, 120),
    'drowned': ('draugr', 'cast', 0.5, 20),
}


def cast(name):
    m, act, fr, turn = CAST[name]
    arm, _ = bring('human/' + m, f'human/{m}_20k', turn, act, fr)
    shot(name, 2.6, 0.25, 1.0, 420, hands=hands(arm))


BEASTS = {
    'cow_walk': ('animals', 'cow', 'walk-loop', 0.2, 90),
    'cow_graze': ('animals', 'cow', 'graze-loop', 0.5, 75),
    'cow_back': ('animals', 'cow', 'walk-loop', 0.6, 140),
    'cow_idle': ('animals', 'cow', 'idle-loop', 0.4, 60),
    'kyloe_walk': ('animals', 'kyloe', 'walk-loop', 0.2, 90),
    'kyloe_graze': ('animals', 'kyloe', 'graze-loop', 0.5, 65),
    'kyloe_back': ('animals', 'kyloe', 'walk-loop', 0.7, 145),
    'kyloe_idle': ('animals', 'kyloe', 'idle-loop', 0.3, 40),
    'sheep_graze': ('animals', 'sheep', 'graze-loop', 0.4, 80),
    'sheep_idle': ('animals', 'sheep', 'idle-loop', 0.4, 50),
    'stag': ('animals', 'stag', 'idle-loop', 0.3, 65),
    'hind_graze': ('animals', 'hind', 'graze-loop', 0.5, 95),
    'hind': ('animals', 'hind', 'walk-loop', 0.3, 80),
    'fox': ('animals', 'fox', 'walk-loop', 0.3, 85),
    'wolf': ('animals', 'wolf', 'walk-loop', 0.3, 90),
    'pig': ('animals', 'pig', 'graze-loop', 0.3, 85),
    'hen': ('animals', 'hen', 'graze-loop', 0.3, 80),
    'mare': ('horse', 'mare', 'walk-loop', 0.3, 90),
    'draught': ('horse', 'draught', 'walk-loop', 0.2, 90),
}


def beast(name):
    f, m, act, fr, turn = BEASTS[name]
    bring(f'{f}/{m}', f'{f}/{m}', turn, act, fr)
    shot(name, 2.6 if f == 'horse' else 2.1, 0.25, 1.2, 420)


def hound(name):
    """The game has no dogs, so this is a wolf in a white coat with liver patches."""
    from PIL import Image

    BEASTS['wolf_' + name] = ('animals', 'wolf', *{'hound': ('walk-loop', 0.3, 80), 'hound2': ('idle-loop', 0.4, 50)}[name])
    beast('wolf_' + name)
    whole = np.array(Image.open(f'{OUT}/wolf_{name}.png').convert('RGBA')).astype(float)
    grey = whole[..., :3].mean(2) / max(whole[..., :3][whole[..., 3] > 200].mean(), 1)
    y, x = np.mgrid[0 : grey.shape[0], 0 : grey.shape[1]]
    patch = np.clip((np.sin(x / 31.0 + 1) + np.sin(y / 23.0 + x / 47.0)) * 2.5 - 1.2, 0, 1)[..., None]
    coat = np.array([205, 194, 172]) * (1 - patch) + np.array([88, 66, 50]) * patch
    whole[..., :3] = np.clip(coat * (0.45 + 0.55 * grey[..., None]), 0, 255)
    Image.fromarray(whole.astype(np.uint8)).save(f'{OUT}/{name}.png')
    os.replace(f'{OUT}/wolf_{name}.json', f'{OUT}/{name}.json')
    os.remove(f'{OUT}/wolf_{name}.png')


def rider(name):
    bring('horse/riding', 'horse/riding', 80, 'idle-loop', 0.3)

    def sit(arm):
        for b in arm.pose.bones:
            n = b.name.lower()
            side = -1 if n.endswith(('.l', '_l', 'left')) else 1
            if 'thigh' in n or 'upper_leg' in n or 'upperleg' in n:
                m = b.matrix.copy()
                p = m.translation.copy()
                b.matrix = (
                    Matrix.Translation(p)
                    @ Matrix.Rotation(math.radians(62), 4, 'X')
                    @ Matrix.Rotation(math.radians(24 * side), 4, 'Y')
                    @ Matrix.Translation(-p)
                    @ m
                )
                bpy.context.view_layer.update()
            if 'shin' in n or 'lower_leg' in n or 'lowerleg' in n or 'calf' in n:
                m = b.matrix.copy()
                p = m.translation.copy()
                b.matrix = Matrix.Translation(p) @ Matrix.Rotation(math.radians(-55), 4, 'X') @ Matrix.Translation(-p) @ m
                bpy.context.view_layer.update()

    bring('human/witchfinder', 'human/witchfinder_20k', 80, 'idle-loop', 0.2, 1.0, at=(-0.05, 0, 0.52), pose=sit)
    shot(name, 3.1, 0.25, 1.0, 560)


# --- Things built here ---


def mesh(name, verts, faces, mat, smooth=False):
    m = D.meshes.new(name)
    m.from_pydata([tuple(v) for v in verts], [], faces)
    m.update()
    o = D.objects.new(name, m)
    bpy.context.scene.collection.objects.link(o)
    m.materials.append(mat)
    for p in m.polygons:
        p.use_smooth = smooth
    return o


def sheet(name, grid, mat, thick=0.03, smooth=True):
    """A surface through a grid of points."""
    n, k = len(grid), len(grid[0])
    o = mesh(
        name,
        [v for row in grid for v in row],
        [(i * k + j, i * k + j + 1, (i + 1) * k + j + 1, (i + 1) * k + j) for i in range(n - 1) for j in range(k - 1)],
        mat,
        smooth,
    )
    if thick:
        s = o.modifiers.new('s', 'SOLIDIFY')
        s.thickness = thick
        s.offset = 0
    return o


def beam(a, b, w, mat, d=None, rough=0.0):
    a, b = Vector(a), Vector(b)
    bpy.ops.mesh.primitive_cube_add(size=1, location=(a + b) / 2)
    o = bpy.context.object
    o.scale = (w, d or w, (b - a).length)
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = (b - a).to_track_quat('Z', 'Y')
    o.data.materials.append(mat)
    bv = o.modifiers.new('b', 'BEVEL')
    bv.width = 0.012
    if rough:
        s = o.modifiers.new('u', 'SUBSURF')
        s.subdivision_type = 'SIMPLE'
        s.levels = s.render_levels = 5
        t = D.textures.new('n', 'CLOUDS')
        t.noise_scale = 0.25
        dd = o.modifiers.new('d', 'DISPLACE')
        dd.texture = t
        dd.strength = rough
    return o


def rope(points, r, mat, closed=False):
    c = D.curves.new('r', 'CURVE')
    c.dimensions = '3D'
    c.bevel_depth = r
    sp = c.splines.new('NURBS')
    sp.points.add(len(points) - 1)
    sp.use_endpoint_u = not closed
    sp.use_cyclic_u = closed
    sp.order_u = 3
    for p, q in zip(sp.points, points):
        p.co = (*q, 1)
    o = D.objects.new('r', c)
    bpy.context.scene.collection.objects.link(o)
    c.materials.append(mat)
    return o


def lathe(profile, mat, at=(0, 0, 0), rot=(0, 0, 0), n=40):
    o = mesh(
        'l',
        [(r * math.cos(a), r * math.sin(a), z) for r, z in profile for a in np.linspace(0, 2 * math.pi, n, endpoint=False)],
        [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(len(profile) - 1) for j in range(n)],
        mat,
        True,
    )
    o.location = at
    o.rotation_euler = rot
    return o


WOOD = dict(grain=0.7, along=(1, 1, 0.12), scale=9)


def hull(length, wide, deep, sheer, mat, castles=False, n=40, k=14):
    """Bow towards +x."""
    grid = []
    for i in range(n):
        t = i / (n - 1) * 2 - 1
        w = wide / 2 * (1 - abs(t) ** (2.6 if t > 0 else 4)) ** 0.8 * (1 if t > 0 else 0.9) + 0.02
        top = deep * 0.5 + sheer * abs(t) ** 2.2
        if castles:
            top += deep * 0.55 / (1 + math.exp((t + 0.52) * 60)) + deep * 0.42 / (1 + math.exp(-(t - 0.62) * 60))
        keel = -deep * 0.5 + deep * 0.75 * max(0, abs(t) - 0.55) ** 1.4 * 2
        row = []
        for j in range(k):
            a = j / (k - 1) * math.pi
            c = math.cos(a)
            s_ = math.sin(a)
            row.append((t * length / 2, w * np.sign(c) * abs(c) ** 0.55, top - (top - keel) * s_**0.7))
        grid.append(row)
    return sheet('hull', grid, mat, length * 0.008)


def ship(name, sails=True, turn=-48):
    wood = plain('w', '7a5636', grain=0.6, along=(0.25, 0.25, 2.2), scale=2.2)
    dark = plain('d', '3f2c1e', grain=0.3)
    sail = plain('s', 'd8c8a2', grain=0.25, along=(1.5, 1.5, 0.35), scale=1.2, dark=0.78)
    red = plain('f', 'a33524')
    line = plain('l', '2a1f16')
    L = 26
    hull(L, 7.5, 5, 1.8, wood, True)
    mesh('deck', [(-L * 0.45, -2.6, 1.7), (L * 0.42, -1.6, 1.7), (L * 0.42, 1.6, 1.7), (-L * 0.45, 2.6, 1.7)], [(0, 1, 2, 3)], wood)
    for z in (0.4, 1.3, 2.2):
        for s in (-1, 1):
            rope(
                [(t * L / 2, s * (7.5 / 2 * (1 - abs(t) ** 3) ** 0.8 + 0.10), z + 1.8 * abs(t) ** 2.2 - 0.4) for t in np.linspace(-0.92, 0.92, 20)],
                0.10,
                dark,
            )
    for x, y, h, sets in (
        (-8.2, 0, 17, [(6, 6.5, 6.5, 5)]),
        (0, 0, 26, [(4.6, 10.5, 9.5, 8), (16.2, 5.4, 6.8, 4.6)]),
        (8.6, 0, 18, [(5.4, 7.2, 7, 5.6)]),
    ):
        beam((x, 0, 0), (x + 0.1, 0, h), 0.42, dark)
        lathe([(0.3, 0), (0.95, 0.9), (1.0, 1.0)], dark, (x, 0, h * 0.60))
        for z, hh, w0, w1 in sets:
            rope([(x + 0.3, -w1 * 0.62, z + hh), (x + 0.3, w1 * 0.62, z + hh)], 0.16, dark)
            if sails:
                sheet(
                    'sail',
                    [
                        [
                            (
                                x + 0.5 + 2.3 * math.sin(v * math.pi * 0.85) * math.cos(u * math.pi / 2 * 0.95),
                                u * (w0 * (1 - v) + w1 * v) * 0.6,
                                z + hh * v + 0.5 * (1 - v) * u * u - 0.6 * (1 - v) * (1 - u * u) * -1,
                            )
                            for u in np.linspace(-1, 1, 15)
                        ]
                        for v in np.linspace(0, 1, 12)
                    ],
                    sail,
                    0.04,
                )
        for s in (-1, 1):
            for a in (-1.6, 0, 1.4):
                rope([(x + a, s * 3.2, 2.0), (x, 0, h * 0.72)], 0.05, line)
        sheet(
            'flag',
            [
                [(x - u * 4.2, 0.3 * math.sin(u * 7), h + 0.2 - v * (1.1 - u * 0.8) + 0.3 * math.sin(u * 5)) for v in (0, 0.5, 1)]
                for u in np.linspace(0, 1, 14)
            ],
            red,
            0,
        )
    beam((L * 0.43, 0, 4.2), (L * 0.66, 0, 8.6), 0.35, dark)
    [
        rope([(L * 0.64, 0, 8.2), (8.6, 0, 16)], 0.05, line),
        rope([(8.6, 0, 16.5), (0, 0, 23)], 0.05, line),
        rope([(0, 0, 23), (-8.2, 0, 15.5)], 0.05, line),
    ]
    for o in list(D.objects):
        if o.type in ('MESH', 'CURVE') and o.parent is None:
            r = D.objects.get('pivot') or D.objects.new('pivot', None)
            (r.name in bpy.context.scene.collection.objects) or bpy.context.scene.collection.objects.link(r)
            o.parent = r
    D.objects['pivot'].rotation_euler = (0, 0, math.radians(turn))
    shot(name, 34, 3.6 - 1.2, 1.05, 720, 7)


def rowboat(name):
    wood = plain('w', '7d5c3a', grain=0.6, along=(0.3, 2, 2), scale=5)
    D.objects.new('x', None)
    hull(5.2, 1.8, 0.85, 0.45, wood)
    [beam((x, -0.7, 0.28), (x, 0.7, 0.28), 0.28, wood, 0.05) for x in (-1.3, 0, 1.3)]
    pivot = D.objects.new('pivot', None)
    bpy.context.scene.collection.objects.link(pivot)
    for o in list(D.objects):
        if o.type == 'MESH':
            o.parent = pivot
    pivot.rotation_euler = (0, math.radians(-9), math.radians(-24))
    bpy.context.view_layer.update()
    for i, (x, m) in enumerate(((-1.25, 'husbandman'), (0, 'husbandman'), (1.25, 'goodwife'))):
        arm, _ = bring(
            'human/' + m,
            f'human/{m}_8k',
            66,
            'cast' if i < 2 else 'idle-loop',
            0.35,
            1,
            [WOOLS[[0, 6, 2][i]], WOOLS[[5, 7, 8][i]], '4d3724'],
            at=(x * 0.91, -x * -0.4 * -1, -0.30 + x * 0.15),
        )
        wear(arm, ['hood', 'cap', 'kerchief'][i], ['4a3a2c', '8a3428', 'cdc3ac'][i])
        for s in (-1, 1):
            if i < 2:
                beam((x * 0.9 + s * 0.3, s * 0.8 - x * 0.4, 0.55), (x * 0.9 - 0.5 + s * 0.8, s * 2.3 - x * 0.4, -0.5), 0.07, wood)
    mesh('water', [(-9, -9, -0.12), (9, -9, -0.12), (9, 9, -0.12), (-9, 9, -0.12)], [(0, 1, 2, 3)], plain('q', '000000')).is_holdout = True
    shot(name, 3.6, 0.75, 1.9, 420, 12)


def barrel(name, lying=True, open_=True):
    wood = plain('w', '8a6238', grain=0.8, along=(3, 3, 0.25), scale=5)
    iron = plain('i', '4a4540', 0.6, metal=0.6)
    n = 14
    prof = [(0.36 + 0.11 * math.sin(math.pi * i / n), i / n * 1.15 - 0.575) for i in range(n + 1)]
    rot = (math.radians(84), math.radians(8), math.radians(-62)) if lying else (0, 0, 0)
    at = (0, 0, 0.42 if lying else 0.575)
    o = lathe(prof, wood, at, rot, 26)
    [setattr(p, 'use_smooth', False) for p in o.data.polygons]
    s = o.modifiers.new('s', 'SOLIDIFY')
    s.thickness = 0.035
    for z in (-0.5, -0.27, 0.27, 0.5):
        r = 0.36 + 0.11 * math.sin(math.pi * (z + 0.575) / 1.15)
        lathe([(r + 0.012, z - 0.03), (r + 0.016, z), (r + 0.012, z + 0.03)], iron, at, rot)
    lathe([(0.36, -0.52), (0.001, -0.52)], wood, at, rot)
    if not open_:
        lathe([(0.36, 0.53), (0.001, 0.53)], wood, at, rot)
    shot(name, 1.5, 0.2, 1.1, 460, 16)


def bell(name):
    bronze = plain('b', 'a8864a', 0.45, 0.25, scale=5, metal=0.55, dark=0.5)
    rot = (math.radians(-13), math.radians(9), 0.4)
    lathe(
        [(0.80, 0), (0.82, 0.05), (0.74, 0.18), (0.63, 0.36), (0.55, 0.60), (0.50, 0.88), (0.44, 1.02), (0.30, 1.12), (0.001, 1.15)],
        bronze,
        (0, 0, 0.1),
        rot,
        64,
    )
    for z, r in ((0.17, 0.765), (0.24, 0.725), (0.84, 0.525), (0.90, 0.51)):
        lathe([(r, z - 0.015), (r + 0.018, z), (r, z + 0.015)], bronze, (0, 0, 0.1), rot, 64)
    b = rope([(-0.16, 0, 1.2), (-0.17, 0, 1.42), (0, 0, 1.5), (0.17, 0, 1.42), (0.16, 0, 1.2)], 0.055, bronze)
    b.rotation_euler = rot
    b.location = (0, 0, 0.1)
    shot(name, 2.1, 0.25, 1.1, 480, 14)


def books(name):
    paper = plain('p', 'd9caa0', grain=0.3, along=(0.3, 0.3, 14), scale=6, dark=0.8)
    z = 0

    def book(w, d, h, c, z, a):
        m = plain('c' + c, c, 0.7, 0.2, scale=9)
        q = [beam((0, 0, z + k), (0, 0, z + k + 0.025), w, m, d) for k in (0, h - 0.025)] + [
            beam((0, 0, z + 0.025), (0, 0, z + h - 0.025), w - 0.05, paper, d - 0.05),
            beam((-w / 2 + 0.012, 0, z), (-w / 2 + 0.012, 0, z + h), 0.035, m, d),
        ]
        [setattr(o, 'rotation_mode', 'XYZ') or setattr(o, 'rotation_euler', (0, 0, a)) for o in q[:3]]
        o = q[3]
        o.rotation_mode = 'XYZ'
        o.rotation_euler = (0, 0, a)
        o.location = (math.cos(a) * (-w / 2 + 0.012), math.sin(a) * (-w / 2 + 0.012), z + h / 2)

    for w, d, h, c, a in ((0.78, 0.56, 0.15, '6a2f22', 0.10), (0.70, 0.52, 0.12, '3e4a3c', -0.16), (0.74, 0.50, 0.14, '5a4230', 0.22)):
        book(w, d, h, c, z, a)
        z += h
    lea = plain('l', '4a2c1e', 0.7, 0.2)
    mesh('cv', [(-0.46, -0.3, z), (0.46, -0.3, z), (0.46, 0.3, z), (-0.46, 0.3, z)], [(0, 1, 2, 3)], lea)
    ink_ = plain('ik', '3a2a1c')
    for s in (-1, 1):
        sheet(
            'pg',
            [
                [(s * u * 0.43, v * 0.28, z + 0.02 + 0.12 * math.sin(min(u * 1.25, 1) * math.pi) ** 0.8 * (1 - u * 0.4)) for v in (-1, 0, 1)]
                for u in np.linspace(0, 1, 16)
            ],
            paper,
            0.012,
        )
        [
            mesh(
                'ln',
                [
                    (
                        s * (0.09 + 0.27 * a),
                        y,
                        z + 0.036 + 0.12 * math.sin(min((0.21 + 0.63 * a) * 1.25, 1) * math.pi) ** 0.8 * (1 - (0.21 + 0.63 * a) * 0.4),
                    )
                    for y in (0.22 - i * 0.05, 0.235 - i * 0.05)
                    for a in np.linspace(0, 1, 9)
                ],
                [(j, j + 1, j + 10, j + 9) for j in range(8)],
                ink_,
            )
            for i in range(9)
        ]
    sheet(
        'turning',
        [[(0.02 + 0.26 * u * u, v * 0.28, z + 0.05 + 0.34 * u - 0.10 * u**3 + 0.03 * v * u) for v in (-1, 0, 1)] for u in np.linspace(0, 1, 14)],
        paper,
        0.004,
    )
    raven_at((0.52, -0.02, z + 0.06), 1.05, -112)
    shot(name, 1.5, 0.15, 1.25, 520, 24)


def raven_at(at, k=1.0, turn=0, colour='1c1a1c', breast=None, beak='2b2624', wings=None):
    """Looks along -y before it is turned."""
    m = plain('rv' + colour, colour, 0.55, 0.5, along=(4, 1, 4), scale=7, dark=0.35)
    p = D.objects.new('p', None)
    bpy.context.scene.collection.objects.link(p)
    kids = []
    n = 16
    body = []
    for t in np.linspace(0, 1, n):
        y = -0.17 + 0.50 * t
        c = 0.30 - 0.20 * t
        r = (0.085 * math.sin(math.pi * min(1, t * 1.25 + 0.10)) ** 0.7 + 0.012) * min(1, t * 14) if t < 0.78 else 0.045 * (1.35 - t) + 0.012
        body.append(
            [
                (math.cos(a) * r * (1.0 if t < 0.7 else 1.3), y + math.sin(a) * r * 0.45, c + math.sin(a) * r * (1.15 if t < 0.7 else 0.4))
                for a in np.linspace(0, 2 * math.pi, 18)
            ]
        )
    kids.append(sheet('b', body, m, 0))
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.066, location=(0, -0.172, 0.368))
    h = bpy.context.object
    h.scale = (0.86, 1.22, 0.94)
    h.data.materials.append(m)
    [setattr(q, 'use_smooth', True) for q in h.data.polygons]
    kids.append(h)
    kids.append(
        mesh(
            'bk',
            [(-0.022, -0.232, 0.386), (0.022, -0.232, 0.386), (0.022, -0.232, 0.345), (-0.022, -0.232, 0.345), (0, -0.335, 0.345)],
            [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)],
            plain('bk', beak, 0.4),
        )
    )
    for s in (-1, 1):
        kids.append(
            sheet(
                'w',
                [
                    [
                        (
                            s * (0.080 + 0.022 * math.sin(v * math.pi)) * (1 - 0.35 * u),
                            -0.10 + 0.50 * u,
                            0.345 - 0.235 * u - v * 0.15 * (1 - u * 0.72),
                        )
                        for v in np.linspace(0, 1, 7)
                    ]
                    for u in np.linspace(0, 1, 12)
                ],
                m,
                0.014,
            )
        )
        kids.append(beam((s * 0.035, 0.0, 0.16), (s * 0.035, -0.02, 0), 0.012, plain('lg', '1a1614')))
    if breast:
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.08, location=(0, -0.125, 0.25))
        h = bpy.context.object
        h.scale = (0.96, 0.85, 1.35)
        h.data.materials.append(plain('br', breast, grain=0.4, along=(1, 1, 3), scale=20, dark=0.5))
        kids.append(h)
    for o in kids:
        o.parent = p
    p.scale = (k,) * 3
    p.location = at
    p.rotation_euler = (0, 0, math.radians(turn))


def bird(name, **q):
    t = q.pop('turn', 70)
    raven_at((0, 0, 0), 1, t, **q)
    shot(name, 0.62, 0.08, 1.3, 380, 8)


def falcon(name):
    m = plain('f', '6a5442', 0.8, 0.5, along=(1, 6, 1), scale=5, dark=0.45)
    pale = plain('p', '8a7256', 0.8, 0.5, along=(1, 8, 1), scale=6, dark=0.5)
    body = []
    for t in np.linspace(0, 1, 18):
        r = 0.075 * math.sin(math.pi * min(1, t * 1.15 + 0.06)) ** 0.75 if t < 0.7 else 0.05 + 0.10 * (t - 0.7)
        body.append([(math.cos(a) * r, 0.30 - 0.66 * t, math.sin(a) * r * (0.8 if t < 0.7 else 0.2)) for a in np.linspace(0, 2 * math.pi, 16)])
    sheet('b', body, m, 0)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.06, location=(0, 0.30, 0.01))
    bpy.context.object.data.materials.append(plain('h', '3a2e28'))
    mesh(
        'bk',
        [(-0.015, 0.35, 0.01), (0.015, 0.35, 0.01), (0, 0.35, -0.02), (0, 0.395, -0.012)],
        [(0, 1, 3), (1, 2, 3), (2, 0, 3)],
        plain('k', 'b59a4a'),
    )
    for s in (-1, 1):
        for i in range(17):  # Feathers, longest at the tip.
            u = i / 16
            root = Vector((s * (0.05 + 0.44 * u**0.9), 0.20 + 0.10 * math.sin(u * math.pi * 0.8) - 0.05 * u, 0.015 + 0.05 * u))
            out = math.radians(8 + 66 * u**1.6)
            L = 0.20 + 0.10 * u + 0.24 * u**3
            d = Vector((s * math.sin(out), -math.cos(out), 0.05 * u))
            side = Vector((math.cos(out), s * math.sin(out), 0)) * 0.040
            sheet(
                'q', [[root + d * L * v + side * w * (1 - 0.6 * v**3) for w in (-1, 0, 1)] for v in np.linspace(0, 1, 6)], m if i % 2 else pale, 0.004
            )
        sheet(
            'c',
            [
                [
                    (s * (0.03 + 0.46 * u), 0.235 + 0.10 * math.sin(u * math.pi * 0.8) - 0.06 * u - v * 0.11, 0.035 + 0.05 * u - 0.01 * v)
                    for v in (0, 0.5, 1)
                ]
                for u in np.linspace(0, 1, 12)
            ],
            m,
            0.02,
        )
    for o in D.objects:
        if o.type == 'MESH' and not o.parent:
            o.rotation_euler = (math.radians(62), math.radians(-24), math.radians(-28))
            o.location = Matrix.Rotation(0, 4, 'Z') @ o.location if o.location.length < 0.001 else (o.rotation_euler.to_matrix() @ o.location)
    shot(name, 1.5, 0.75, 1.15, 460, 0)


def cannon(name):
    bronze = plain('b', '7d6c44', 0.5, 0.2, metal=0.5, scale=5)
    wood = plain('w', '6d5030', **WOOD)
    iron = plain('i', '3a3530', 0.6, metal=0.5)
    rot = (0, math.radians(82), math.radians(18))
    lathe(
        [
            (0.001, -0.95),
            (0.10, -0.93),
            (0.05, -0.86),
            (0.19, -0.80),
            (0.20, -0.55),
            (0.17, -0.5),
            (0.165, 0.1),
            (0.15, 0.15),
            (0.13, 0.95),
            (0.17, 1.0),
            (0.17, 1.07),
            (0.09, 1.08),
            (0.085, 0.7),
        ],
        bronze,
        (0, 0, 0.82),
        rot,
    )
    for s in (-1, 1):
        c = Vector((-0.12 - s * 0.13, s * 0.42, 0.55))
        ax = math.radians(18)
        spokes = Matrix.Rotation(ax, 3, 'Z')
        for i in range(10):
            a = i / 10 * 2 * math.pi
            beam(c, c + spokes @ Vector((math.cos(a) * 0.5, 0, math.sin(a) * 0.5)), 0.055, wood)
        for r, w, m in ((0.5, 0.055, wood), (0.55, 0.02, iron)):
            rope([c + spokes @ Vector((math.cos(a) * r, 0, math.sin(a) * r)) for a in np.linspace(0, 2 * math.pi, 30, endpoint=False)], w, m, True)
        lathe([(0.10, -0.12), (0.12, 0), (0.10, 0.12)], wood, c, (math.pi / 2, 0, ax))
        beam((-0.1 - s * 0.05, s * 0.2, 0.75), (-1.9 - s * 0.02, s * 0.2 - 0.55, 0.10), 0.13, wood, 0.2)
    shot(name, 1.9, 0.2, 2.5, 460, 12)


def wreck(name):
    ship(name, False, 24)


def cross(name):
    w = plain('w', '7d6a50', **WOOD)
    beam((0, 0, -0.2), (0.06, 0, 1.75), 0.13, w, 0.09, 0.05)
    beam((-0.42, -0.03, 1.20), (0.50, -0.03, 1.28), 0.12, w, 0.08, 0.05)
    r = plain('r', 'b39c6c', grain=0.5, scale=30)
    rope([(0.04 + 0.15 * math.cos(a), -0.12, 1.24 + 0.15 * math.sin(a)) for a in np.linspace(0, 6.28, 14, endpoint=False)], 0.022, r, True)
    shot(name, 2.1, 0.15, 0.7, 520, 8)


def rack(name):
    """Poles set up by the shore, with split cod hung over them in pairs to dry in the wind."""
    r = np.random.default_rng(4)
    w = plain('w', '85725a', **WOOD)
    fish = [plain(f'f{i}', c, 0.8, 0.5, scale=14) for i, c in enumerate(('c9bd9c', 'b5a682', 'd6ccb0'))]
    for x in (-2.3, 0, 2.3):
        for side in (-1, 1):
            beam((x, side * 1.0, -0.2), (x, -side * 0.12, 2.75), 0.10, w)
    bars = [(0, 2.55), (-0.42, 1.80), (0.42, 1.80)]
    for y, z in bars:
        beam((-2.7, y, z), (2.7, y, z), 0.08, w)
        for i in range(25):
            x = -2.45 + i * 0.204
            for side in (-1, 1):
                long = r.uniform(0.50, 0.68)
                beam((x, y + side * 0.05, z + 0.03), (x + r.uniform(-0.04, 0.04), y + side * 0.13, z - long), 0.13, fish[r.integers(3)], 0.04)
    for o in [o for o in D.objects if o.type == 'MESH']:
        o.matrix_world = Matrix.Rotation(math.radians(28), 4, 'Z') @ o.matrix_world
    shot(name, 6.4, 0.3, 1.3, 760)


def stone(name, seed, w, d, h):
    m = plain('s', '9a917c', 0.95, 1.0, scale=3.2, dark=0.42)
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, h / 2 - 0.15))
    o = bpy.context.object
    o.scale = (w, d, h)
    o.rotation_euler = (0.03, 0.05 * (seed % 3 - 1), 0.5 + seed)
    o.data.materials.append(m)
    for v in o.data.vertices:
        if v.co.z > 0:
            v.co.x *= 0.62
            v.co.y *= 0.7
            v.co.z += 0.10 * (1 if v.co.x > 0 else -1) * 0.8
    s = o.modifiers.new('bv', 'BEVEL')
    s.width = 0.22
    s.segments = 4
    s = o.modifiers.new('u2', 'SUBSURF')
    s.subdivision_type = 'SIMPLE'
    s.levels = s.render_levels = 4
    for sc, st in ((0.7, 0.30), (0.16, 0.07)):
        t = D.textures.new('n', 'CLOUDS')
        t.noise_scale = sc
        t.noise_depth = 4
        q = o.modifiers.new('d', 'DISPLACE')
        q.texture = t
        q.strength = st
        q.texture_coords = 'GLOBAL'
    shot(name, h * 1.25, 0.15, 0.75, 560, 8)


def gallows(name):
    w = plain('w', '7d6344', **WOOD)
    r = plain('r', 'b59c68', grain=0.4, scale=30)
    for a, b in (((-1.35, 0.5, -0.3), (-1.3, 0.5, 4.1)), ((1.35, -0.5, -0.3), (1.38, -0.5, 4.35))):
        beam(a, b, 0.24, w, 0.24, 0.06)
    beam((-1.85, 0.68, 4.08), (1.9, -0.70, 4.42), 0.24, w, 0.24, 0.06)
    beam((-1.3, 0.5, 3.2), (-0.62, 0.24, 4.12), 0.14, w)
    beam((1.37, -0.5, 3.4), (0.70, -0.26, 4.3), 0.14, w)
    rope([(0.05, 0, 4.2), (0.05, 0, 3.2)], 0.032, r)
    rope([(0.05 + 0.15 * math.cos(a), 0.02, 2.98 + 0.23 * math.sin(a)) for a in np.linspace(0, 6.28, 16, endpoint=False)], 0.032, r, True)
    raven_at((-1.62, 0.6, 4.2), 1.15, 60, breast='e6dfcc')
    shot(name, 5.4, 0.3, 0.95, 800, 6)


def post(name):
    w = plain('w', '7d6344', **WOOD)
    beam((0, 0, -0.2), (0.05, 0, 3.1), 0.17, w, 0.17, 0.05)
    k = plain('k', '8f7450', grain=0.5, along=(0.15, 1, 1), scale=9)
    for z, a, L in ((2.72, -165, 1.15), (2.38, -18, 1.1), (2.05, -205, 0.95), (1.75, 24, 0.9)):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        beam((-c * 0.2, -s * 0.2 - 0.06, z), (c * L, s * L - 0.06, z + 0.03), 0.05, k, 0.21)
    raven_at((0.02, 0, 3.12), 1.1, 75)
    shot(name, 3.9, 0.2, 0.85, 700, 7)


def cart(name):
    w = plain('w', '7a5a36', **WOOD)
    cl = plain('c', 'cdbd98', grain=0.3, scale=3, dark=0.7)
    piv = D.objects.new('piv', None)
    bpy.context.scene.collection.objects.link(piv)
    sheet(
        'tilt',
        [
            [(x, math.cos(a) * 0.85 * (1 + 0.03 * math.sin(x * 9)), 1.15 + math.sin(a) * 1.0) for a in np.linspace(0, math.pi, 16)]
            for x in np.linspace(-1.3, 1.3, 24)
        ],
        cl,
        0.03,
    )
    beam((-1.5, 0, 0.95), (1.5, 0, 0.95), 0.22, w, 1.6)
    for s in (-1, 1):
        beam((1.3, s * 0.5, 0.85), (3.1, s * 0.45, 0.55), 0.09, w)
        c = Vector((0, s * 0.98, 0.72))
        for i in range(12):
            a = i / 12 * 6.283
            beam(c, c + Vector((math.cos(a) * 0.66, 0, math.sin(a) * 0.66)), 0.06, w)
        rope([c + Vector((math.cos(a) * 0.68, 0, math.sin(a) * 0.68)) for a in np.linspace(0, 6.283, 30, endpoint=False)], 0.055, w, True)
    for o in D.objects:
        if o.type in ('MESH', 'CURVE'):
            o.parent = piv
    piv.rotation_euler = (0, 0, math.radians(-24))
    shot(name, 2.7, 0.3, 1.9, 480, 10)


def seal(name):
    """Hauled out, with its head up."""
    m = plain('s', '6d675c', 0.4, 0.3, scale=5, dark=0.55)
    body = []
    spine = [
        (-0.62, 0.74, 0.125),
        (-0.60, 0.60, 0.17),
        (-0.52, 0.44, 0.225),
        (-0.36, 0.31, 0.28),
        (-0.08, 0.27, 0.30),
        (0.25, 0.24, 0.27),
        (0.58, 0.18, 0.20),
        (0.86, 0.12, 0.12),
        (1.06, 0.09, 0.06),
    ]
    for t in np.linspace(0, 1, 40):
        f = t * (len(spine) - 1)
        x, z, r = (np.interp(f, range(len(spine)), [q[i] for q in spine]) for i in range(3))
        tilt = 1.1 * math.exp(-f * 0.75)
        body.append(
            [(x + math.sin(a) * r * math.sin(tilt), math.cos(a) * r, z + math.sin(a) * r * math.cos(tilt)) for a in np.linspace(0, 6.283, 28)]
        )
    sheet('b', body, m, 0)
    for at, size in (((-0.68, 0, 0.82), (0.19, 0.155, 0.15)), ((-0.83, 0, 0.785), (0.09, 0.085, 0.07))):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=1, location=at)
        h = bpy.context.object
        h.scale = size
        h.data.materials.append(m)
        [setattr(q, 'use_smooth', True) for q in h.data.polygons]
    for at, r, c in (((-0.79, -0.115, 0.865), 0.026, '0c0a08'), ((-0.915, 0, 0.80), 0.03, '1a1512')):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=at)
        bpy.context.object.data.materials.append(plain('e' + c, c, 0.2))
    sheet(
        'fl',
        [
            [(-0.42 + 0.26 * u + 0.05 * v, -0.20 - 0.20 * u, 0.22 - 0.20 * u + 0.015 * v) for v in np.linspace(-1.5, 1.5, 5)]
            for u in np.linspace(0, 1, 6)
        ],
        m,
        0.05,
    )
    sheet('tl', [[(1.0 + 0.24 * u, v * (0.05 + 0.15 * u), 0.09 + 0.05 * u) for v in np.linspace(-1, 1, 7)] for u in np.linspace(0, 1, 5)], m, 0.04)
    shot(name, 1.4, 0.12, 1.8, 420, 14)


THINGS = {
    'ship': ship,
    'ship2': lambda n: ship(n, True, -132),
    'ship3': lambda n: ship(n, True, 42),
    'wreck': wreck,
    'rowboat': rowboat,
    'barrel': barrel,
    'keg': lambda n: barrel(n, False, False),
    'bell': bell,
    'books': books,
    'raven': bird,
    'raven2': lambda n: bird(n, turn=130),
    'raven3': lambda n: bird(n, turn=-50),
    'magpie': lambda n: bird(n, breast='e6dfcc'),
    'hawk': lambda n: bird(n, turn=40, colour='5a4636', breast='c9b48e', beak='a98f4a'),
    'falcon': falcon,
    'cannon': cannon,
    'cross': cross,
    'rack': rack,
    'stone1': lambda n: stone(n, 1, 1.0, 0.6, 3.0),
    'stone2': lambda n: stone(n, 2, 0.8, 0.7, 2.4),
    'stone3': lambda n: stone(n, 3, 1.3, 0.6, 2.6),
    'stone4': lambda n: stone(n, 5, 0.7, 0.6, 1.8),
    'gallows': gallows,
    'post': post,
    'cart': cart,
    'seal': seal,
    'rider': rider,
    'hound': hound,
    'hound2': hound,
}


def wizard(name):
    m = name[3:]
    bring('human/' + m, f'human/{m}_20k', 20, 'idle-loop', 0.2)
    shot(name, 2.3, 0.16, 1.0, 1000, 3)


WIZARDS = {'as_' + m: wizard for m in ('lady', 'mercenary', 'burner', 'herdsman', 'forester', 'hillwoman', 'fishwife', 'fisherman', 'selkie', 'falconer', 'seeress', 'huntress', 'scholar', 'novice', 'masker')}
ALL = {**WIZARDS, **{n: person for n in PEOPLE}, **{n: cast for n in CAST}, **{n: beast for n in BEASTS}, **THINGS}
if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for name in sys.argv[1:] or ALL:
        reset()
        try:
            ALL[name](name)
        except Exception:
            print('FAILED', name, traceback.format_exc()[-500:], file=sys.stderr)

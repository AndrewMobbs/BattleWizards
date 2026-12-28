"""Shapes, paints, light and camera for the pictures of items.

Everything is modelled in the plane of the picture: x to the right, y up and z
towards the camera, in a square from -1 to 1.
"""
from contextlib import contextmanager
from math import cos, pi, sin

import bpy
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image, ImageFilter
from skimage.measure import marching_cubes

SIZE = 256
INK = (58, 42, 28)

_place = [Matrix()]
_paints = {}


# --- Where things go -----------------------------------------------------------

@contextmanager
def placed(at=(0, 0, 0), turn=(0, 0, 0), size=1.0):
    """Whatever is made inside is moved, turned (in degrees, x then y then z) and sized."""
    x, y, z = (a * pi / 180 for a in turn)
    turned = Matrix.Rotation(z, 4, "Z") @ Matrix.Rotation(y, 4, "Y") @ Matrix.Rotation(x, 4, "X")
    _place.append(_place[-1] @ Matrix.Translation(at) @ turned @ Matrix.Scale(size, 4))
    try:
        yield
    finally:
        _place.pop()


# --- Shapes --------------------------------------------------------------------

def mesh(points, faces, paint, smooth=True, bevel=0.0):
    data = bpy.data.meshes.new("part")
    data.from_pydata([tuple(map(float, p)) for p in points], [], [tuple(map(int, f)) for f in faces])
    data.validate()
    data.polygons.foreach_set("use_smooth", [smooth] * len(data.polygons))
    part = bpy.data.objects.new("part", data)
    part.matrix_world = _place[-1].copy()
    data.materials.append(paint)
    bpy.context.collection.objects.link(part)
    if bevel:
        rounded = part.modifiers.new("bevel", "BEVEL")
        rounded.width = bevel
        rounded.segments = 3
        rounded.limit_method = "ANGLE"
    return part


def curve(points, steps=12, closed=False):
    """A smooth line through a few points."""
    p = [Vector(q if len(q) == 3 else (*q, 0)) for q in points]
    n, line = len(p), []
    for i in range(n if closed else n - 1):
        if closed:
            a, b, c, d = p[i - 1], p[i], p[(i + 1) % n], p[(i + 2) % n]
        else:
            a, b, c, d = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, n - 1)]
        for k in range(steps):
            t = k / steps
            line.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return line if closed else line + [p[-1]]


def arc(radius, start, end, at=(0, 0, 0), steps=48, tall=1.0):
    return [Vector((at[0] + radius * cos(a), at[1] + radius * tall * sin(a), at[2])) for a in np.linspace(start * pi / 180, end * pi / 180, steps)]


def tube(points, radius, paint, closed=False, sides=14, flat=1.0, face=None, smooth=True):
    """A rod along a line. `radius` can change along it. `flat` squashes it into a
    strap, whose broad side looks towards `face` (one direction, or one for each point)."""
    p = [Vector(q if len(q) == 3 else (*q, 0)) for q in points]
    n = len(p)
    radii = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(radius)), radius) if hasattr(radius, "__len__") else [radius] * n
    rings, last = [], None
    for i in range(n):
        ahead = (p[(i + 1) % n] - p[i - 1]) if closed else (p[min(i + 1, n - 1)] - p[max(i - 1, 0)])
        ahead.normalize()
        towards = Vector(face[i] if face is not None and hasattr(face[0], "__len__") else face) if face is not None else last
        if towards is None:
            towards = Vector((0, 0, 1)) if abs(ahead.z) < 0.9 else Vector((1, 0, 0))
        up = (towards - ahead * towards.dot(ahead)).normalized()
        last, side = up, ahead.cross(up)
        rings += [p[i] + (side * cos(a) + up * sin(a) * flat) * radii[i] for a in np.arange(sides) * 2 * pi / sides]
    faces = []
    for i in range(n if closed else n - 1):
        j = (i + 1) % n
        faces += [(i * sides + k, i * sides + (k + 1) % sides, j * sides + (k + 1) % sides, j * sides + k) for k in range(sides)]
    if not closed:
        faces += [tuple(range(sides))[::-1], tuple(range((n - 1) * sides, n * sides))]
    return mesh(rings, faces, paint, smooth)


def lathe(profile, paint, sides=64, smooth=True):
    """Turned on a lathe round the y axis, from (radius, height) pairs."""
    points = [(max(r, 1e-4) * cos(a), y, max(r, 1e-4) * sin(a)) for r, y in profile for a in np.arange(sides) * 2 * pi / sides]
    faces = [(i * sides + k, (i + 1) * sides + k, (i + 1) * sides + (k + 1) % sides, i * sides + (k + 1) % sides)
             for i in range(len(profile) - 1) for k in range(sides)]
    return mesh(points, faces, paint, smooth)


def ball(at, radius, paint, stretch=(1, 1, 1)):
    a = np.linspace(-pi / 2, pi / 2, 24)
    with placed(at):
        _place[-1] = _place[-1] @ Matrix.Diagonal((*stretch, 1))
        return lathe([(radius * cos(t), radius * sin(t)) for t in a], paint, 40)


def hoop(at, radius, thick, paint, turn=(0, 0, 0), sides=12, steps=40):
    with placed(at, turn):
        return tube(arc(radius, 0, 360 * (1 - 1 / steps), steps=steps), thick, paint, closed=True, sides=sides)


def box(size, at, paint, bevel=0.02, turn=(0, 0, 0)):
    x, y, z = (s / 2 for s in size)
    points = [(a * x, b * y, c * z) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
    with placed(at, turn):
        return mesh(points, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], paint, False, bevel)


def plate(outline, back, front, paint, bevel=0.015):
    """A flat piece cut to an outline."""
    n = len(outline)
    points = [(x, y, back) for x, y in outline] + [(x, y, front) for x, y in outline]
    faces = [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return mesh(points, faces, paint, False, bevel)


# --- Rounded shapes blended together, as for the people --------------------------

def blend(a, b, k=0.08):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def carve(a, b, k=0.04):
    return -blend(-a, b, k)


def limb(p, a, b, ra, rb, flat=1.0):
    """A rounded cone from a to b, `flat` times as deep as it is wide."""
    q = p * (1, 1, 1 / flat)
    a, b = np.array(a) * (1, 1, 1 / flat), np.array(b) * (1, 1, 1 / flat)
    t = np.clip(((q - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
    return (np.linalg.norm(q - a - t[..., None] * (b - a), axis=-1) - (ra + (rb - ra) * t)) * min(flat, 1.0)


def blob(p, at, size):
    size = np.array(size)
    return (np.linalg.norm((p - np.array(at)) / size, axis=-1) - 1) * size.min()


def sculpt(shape, paint, low=(-1, -1, -0.5), high=(1, 1, 0.5), step=0.0125):
    axes = [np.arange(l, h + step, step) for l, h in zip(low, high)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    points, faces, _, _ = marching_cubes(shape(grid), 0.0, spacing=(step,) * 3)
    return mesh(points + np.array(low), faces[:, ::-1], paint)


def front_of(shape, spots, high=0.6, low=-0.2):
    """How near the camera the shape is at each (x, y), and which way it faces there. Misses give None."""
    spots = np.asarray(spots, float)
    z = np.full(len(spots), high)
    for _ in range(90):
        z -= 0.6 * np.clip(shape(np.column_stack([spots, z])), -0.02, 0.1)
    p = np.column_stack([spots, z])
    hit = (np.abs(shape(p)) < 0.012) & (z > low)
    e = 0.01
    normal = np.stack([shape(p + np.eye(3)[i] * e) - shape(p - np.eye(3)[i] * e) for i in range(3)], -1)
    normal /= np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-6)
    return [(Vector(q), Vector(n)) if ok else None for q, n, ok in zip(p, normal, hit)]


def facing(at, normal, spin=0.0):
    """A place on a surface, with z pointing out of it and y as near upwards as can be."""
    z = normal.normalized()
    x = Vector((0, 1, 0)).cross(z).normalized()
    return Matrix.Translation(at) @ Matrix((x, z.cross(x), z)).transposed().to_4x4() @ Matrix.Rotation(spin * pi / 180, 4, "Z")


@contextmanager
def on_surface(at, normal, spin=0.0):
    _place.append(_place[-1] @ facing(at, normal, spin))
    try:
        yield
    finally:
        _place.pop()


# --- Paint ---------------------------------------------------------------------

def linear(text):
    c = np.array([int(text[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return (*np.where(c < 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4), 1.0)


def paint(colour, metal=0.0, rough=0.6, mottle=0.25, grain=6.0, stretch=(1, 1, 1), bump=0.15, dirt=0.75, wear=0.0, glow=0.0, cracks=None, coat=0.0):
    """Brushed on by hand: uneven colour, dark in the hollows and worn pale along the edges.
    `cracks` is a colour that glows out of fissures."""
    key = (colour, metal, rough, mottle, grain, stretch, bump, dirt, wear, glow, cracks, coat)
    if key in _paints:
        return _paints[key]
    m = _paints[key] = bpy.data.materials.new("paint")
    m.use_nodes = True
    nodes, links = m.node_tree.nodes, m.node_tree.links
    shader = nodes["Principled BSDF"]
    base = linear(colour)

    def node(kind, **values):
        made = nodes.new("ShaderNode" + kind)
        for name, value in values.items():
            made.inputs[name].default_value = value
        return made

    def ramp(source, stops):
        made = nodes.new("ShaderNodeValToRGB")
        while len(made.color_ramp.elements) < len(stops):
            made.color_ramp.elements.new(0.5)
        for element, (where, tone) in zip(made.color_ramp.elements, stops):
            element.position, element.color = where, (*tone, 1) if hasattr(tone, "__len__") else (tone, tone, tone, 1)
        links.new(source, made.inputs[0])
        return made.outputs[0]

    def times(a, b):
        made = nodes.new("ShaderNodeMix")
        made.data_type, made.blend_type = "RGBA", "MULTIPLY"
        made.inputs[0].default_value = 1.0
        links.new(a, made.inputs[6])
        links.new(b, made.inputs[7])
        return made.outputs[2]

    where = nodes.new("ShaderNodeTexCoord")
    spread = node("Mapping", Scale=stretch)
    links.new(where.outputs["Object"], spread.inputs[0])
    noise = node("TexNoise", Scale=grain, Detail=5.0, Roughness=0.6)
    links.new(spread.outputs[0], noise.inputs["Vector"])
    # Paint shifts warm where it is light and cool where it is dark.
    low, high = 1 - mottle, 1 + mottle
    tone = ramp(noise.outputs[0], [(0.32, (low * 0.95, low * 0.97, low * 1.06)), (0.5, 1.0), (0.68, (high * 1.05, high, high * 0.92))])
    flat = node("RGB")
    flat.outputs[0].default_value = base
    colouring = times(flat.outputs[0], tone)
    if dirt:
        shade = node("AmbientOcclusion", Distance=0.16)
        shade.samples = 8
        colouring = times(colouring, ramp(shade.outputs[1], [(0.25, (1 - dirt, (1 - dirt) * 0.9, (1 - dirt) * 0.85)), (0.85, 1.0)]))
    if wear:
        edges = nodes.new("ShaderNodeNewGeometry")
        colouring = times(colouring, ramp(edges.outputs["Pointiness"], [(0.49, 1.0), (0.56, 1 + wear)]))
    links.new(colouring, shader.inputs["Base Color"])
    if bump:
        raised = node("Bump", Strength=bump, Distance=0.03)
        links.new(noise.outputs[0], raised.inputs["Height"])
        links.new(raised.outputs[0], shader.inputs["Normal"])
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = rough
    shader.inputs["Coat Weight"].default_value = coat
    shader.inputs["Coat Roughness"].default_value = 0.12
    if glow:
        shader.inputs["Emission Color"].default_value = base
        shader.inputs["Emission Strength"].default_value = glow
    if cracks:
        cells = node("TexVoronoi", Scale=2.6)
        cells.feature = "DISTANCE_TO_EDGE"
        bent = node("TexNoise", Scale=3.0)
        links.new(where.outputs["Object"], bent.inputs["Vector"])
        shift = nodes.new("ShaderNodeMix")
        shift.data_type = "RGBA"
        shift.inputs[0].default_value = 0.22
        links.new(where.outputs["Object"], shift.inputs[6])
        links.new(bent.outputs[1], shift.inputs[7])
        links.new(shift.outputs[2], cells.inputs["Vector"])
        hot = np.array(linear(cracks)[:3])
        links.new(ramp(cells.outputs["Distance"], [(0.0, tuple(hot)), (0.035, tuple(hot * 0.6)), (0.10, 0.0)]), shader.inputs["Emission Color"])
        shader.inputs["Emission Strength"].default_value = 3.0
    return m


def glass(colour="cfe0d6"):
    """Mostly clear, and bright where it turns away or catches the light."""
    if ("glass", colour) in _paints:
        return _paints["glass", colour]
    m = _paints["glass", colour] = bpy.data.materials.new("glass")
    m.use_nodes = True
    nodes, links = m.node_tree.nodes, m.node_tree.links
    clear, shine, tint = nodes.new("ShaderNodeBsdfTransparent"), nodes.new("ShaderNodeBsdfGlossy"), nodes.new("ShaderNodeBsdfDiffuse")
    shine.inputs["Roughness"].default_value = 0.06
    tint.inputs[0].default_value = linear(colour)
    edge = nodes.new("ShaderNodeLayerWeight")
    edge.inputs[0].default_value = 0.35
    body, both = nodes.new("ShaderNodeMixShader"), nodes.new("ShaderNodeMixShader")
    more = nodes.new("ShaderNodeMapRange")
    more.inputs["To Min"].default_value, more.inputs["To Max"].default_value = 0.03, 0.85
    links.new(edge.outputs["Facing"], more.inputs[0])
    links.new(more.outputs[0], body.inputs[0])
    links.new(clear.outputs[0], body.inputs[1])
    links.new(tint.outputs[0], body.inputs[2])
    both.inputs[0].default_value = 0.10
    links.new(body.outputs[0], both.inputs[1])
    links.new(shine.outputs[0], both.inputs[2])
    links.new(both.outputs[0], nodes["Material Output"].inputs[0])
    return m


# --- The studio ------------------------------------------------------------------

def clear():
    """An empty studio: a warm window up on the left, a cool one low on the right, and a dim room for metal to reflect."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _paints.clear()
    del _place[1:]
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 64
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 6
    scene.cycles.transparent_max_bounces = 12
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = SIZE
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"

    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 2.1  # Leaves room for the shadow.
    camera.location = (0, 0, 6)
    scene.collection.objects.link(camera)
    scene.camera = camera

    for at, size, power, colour in [((-2.4, 3.0, 3.2), 2.2, 210, (1, 0.93, 0.80)), ((3.2, -1.6, 2.2), 2.5, 55, (0.70, 0.82, 1.0)), ((1.5, 3.4, -1.5), 1.5, 90, (1, 0.95, 0.88))]:
        light = bpy.data.objects.new("light", bpy.data.lights.new("light", "AREA"))
        light.data.size, light.data.energy, light.data.color = size, power, colour
        light.location = at
        light.rotation_euler = (-Vector(at)).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(light)

    world = scene.world = bpy.data.worlds.new("room")
    world.use_nodes = True
    nodes, links = world.node_tree.nodes, world.node_tree.links
    where, split, tone = nodes.new("ShaderNodeTexCoord"), nodes.new("ShaderNodeSeparateXYZ"), nodes.new("ShaderNodeValToRGB")
    height = nodes.new("ShaderNodeMapRange")
    height.inputs["From Min"].default_value = -1
    links.new(where.outputs["Generated"], split.inputs[0])
    links.new(split.outputs["Y"], height.inputs[0])
    links.new(height.outputs[0], tone.inputs[0])
    tone.color_ramp.elements[0].color = (0.10, 0.08, 0.07, 1)
    tone.color_ramp.elements[1].color = (0.95, 0.90, 0.80, 1)
    tone.color_ramp.elements.new(0.5).color = (0.34, 0.31, 0.29, 1)
    links.new(tone.outputs[0], nodes["Background"].inputs[0])
    nodes["Background"].inputs[1].default_value = 0.8


def picture(scratch):
    """Renders what is in the studio, then adds a shadow and a thin line of ink round it."""
    scene = bpy.context.scene
    scene.render.filepath = scratch
    bpy.ops.render.render(write_still=True)
    item = Image.open(scratch).convert("RGBA")
    solid = item.getchannel("A")

    def layer(alpha):
        made = Image.new("RGBA", item.size, INK + (0,))
        made.putalpha(alpha)
        return made

    shadow = Image.new("L", item.size)
    shadow.paste(solid, (4, 7))
    shadow = shadow.filter(ImageFilter.GaussianBlur(5)).point(lambda a: int(a * 0.50))
    line = solid.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(0.9))
    return Image.alpha_composite(Image.alpha_composite(layer(shadow), layer(line)), item)

"""Builds the rigged, animated human in Blender and exports it for Godot.

The body is described as blended rounded shapes, turned into one dense surface,
then reduced to each triangle count. Everyone shares one skeleton and one set of
animations. The wizard and bandit are built at every count, to compare them. The
squad, described in squad.py, is built only at the count the game uses.

    pip install bpy scikit-image scipy pillow        (or use Blender's own Python)
    python art/human/build_human.py [name ...]
"""

import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes

from body import (ANKLE, ARM, BALL, ELBOW, FINGERTIPS, HIP, KNEE, KNUCKLES, REGIONS, SHOULDER, TOE, WRIST,
                  blend, body, ellipsoid, limb, skirt, unbuild)
from paint import paint
from darkfolk import DARKFOLK
from newcomers import NEWCOMERS
from otherfolk import OTHERFOLK
from squad import SQUAD
from witchfinders import WITCHFINDERS

OUT = Path(__file__).resolve().parents[2] / "game" / "models" / "human"
DETAIL = {"1k": 1000, "3k": 3000, "8k": 8000, "20k": 20000, "50k": 50000}
SQUAD_DETAIL = "20k"
SQUAD.update(NEWCOMERS, **WITCHFINDERS, **OTHERFOLK, **DARKFOLK)
OUTFITS = ("wizard", "bandit", *SQUAD)
VOXEL = 0.006
FPS = 30


# --- Shapes ------------------------------------------------------------------

def plain_shapes(p, outfit):
    """The robed wizard and hooded bandit used for the polygon-count tests."""
    b = body(p)
    belt = skirt(p, 1.045, 0.995, 0.134, 0.136, 0.0)
    if outfit == "bandit":
        b.legs = np.maximum(b.legs, p[..., 2] - 0.80)
    region = {"skin": np.minimum(b.head, b.hand), "eye": b.eye, "hair": b.hair, "trousers": b.legs, "leather": b.boot}
    if outfit == "wizard":
        robe = blend([b.torso, skirt(p, 1.04, 0.035, 0.118, 0.265, 0.045)], 0.03)
        sleeve = limb(p, ELBOW, WRIST - ARM * 0.01, 0.050, 0.088)
        sleeve = np.maximum(sleeve, (p - (WRIST - ARM * 0.015)) @ ARM)
        region["cloth"] = blend([robe, b.upper_arm - 0.012, sleeve], 0.03)
        region["cloth"] = np.maximum(region["cloth"], p[..., 2] - 1.485)
        hat = blend([
            limb(p, (0, 0.012, 1.735), (0, 0.03, 1.91), 0.094, 0.058),
            limb(p, (0, 0.03, 1.91), (0, 0.095, 2.06), 0.056, 0.014),
        ], 0.02)
        hat = np.maximum(hat, 1.722 - p[..., 2])
        brim = ellipsoid(p, (0, 0.012, 1.728), (0.205, 0.215, 0.016))
        region["trim"] = np.minimum(blend([hat, brim], 0.015), belt - 0.004)
        region["beard"] = blend([
            ellipsoid(p, (0, -0.068, 1.525), (0.050, 0.036, 0.040)),
            limb(p, (0, -0.075, 1.52), (0, -0.105, 1.40), 0.036, 0.012),
            limb(p, (0.055, -0.03, 1.60), (0.030, -0.066, 1.545), 0.012, 0.020),
        ], 0.02)
        del region["trousers"]
    else:
        tunic = blend([b.torso, skirt(p, 1.04, 0.70, 0.122, 0.182, 0.03)], 0.03)
        region["cloth"] = np.minimum(tunic, blend([b.torso, b.upper_arm - 0.008, b.forearm - 0.006], 0.03))
        region["cloth"] = np.maximum(region["cloth"], p[..., 2] - 1.485)
        hood = blend([
            ellipsoid(p, (0, 0.024, 1.668), (0.104, 0.122, 0.122)),
            ellipsoid(p, (0, 0.016, 1.468), (0.140, 0.112, 0.062)),
            limb(p, (0, 0.03, 1.48), (0, 0.03, 1.6), 0.088, 0.09),
        ], 0.03)
        opening = ellipsoid(p, (0, -0.105, 1.618), (0.064, 0.105, 0.092))
        region["trim"] = -blend([-hood, opening], 0.015)
        region["leather"] = np.minimum.reduce([b.boot, belt - 0.004, limb(p, WRIST - ARM * 0.10, WRIST - ARM * 0.004, 0.049, 0.043)])
    return region


def shapes(p, outfit):
    """Signed distance to each region. Bodies mirror; clothes need not."""
    across = p[..., 0]
    p = np.concatenate([np.abs(across)[..., None], p[..., 1:]], -1)
    if outfit in SQUAD:
        look = SQUAD[outfit]
        q = unbuild(np.concatenate([across[..., None], p[..., 1:]], -1), look.man, look.woman, look.grown)
        region = look.shapes(np.concatenate([np.abs(q[..., :1]), q[..., 1:]], -1), q[..., 0])
        if not SQUAD[outfit].two_eyes:
            return region
        q, bigger = SQUAD[outfit].face(p), SQUAD[outfit].head
        region["iris"] = ellipsoid(q, (0.0305, -0.0868, 1.6415), (0.0062, 0.0040, 0.0062)) * bigger
        lid = np.maximum(ellipsoid(q, (0.031, -0.076, 1.643), (0.0153, 0.0153, 0.0148)), 1.6465 - q[..., 2])
        region["skin"] = np.minimum(region["skin"], lid * bigger)
        return region
    return plain_shapes(unbuild(p, man=1.0) if outfit == "bandit" else p, outfit)


def surface(outfit):
    """The outfit as one dense triangle mesh."""
    reach = np.arange(0, 0.80, VOXEL, np.float32)
    xs = np.concatenate([-reach[:0:-1], reach]) if outfit in SQUAD else reach
    ys = np.arange(-0.39, 0.39 + (SQUAD[outfit].behind if outfit in SQUAD else 0), VOXEL, np.float32)
    zs = np.arange(-0.03, 2.12 + (SQUAD[outfit].above if outfit in SQUAD else 0), VOXEL, np.float32)
    field = np.empty((len(xs), len(ys), len(zs)), np.float32)
    for i in range(0, len(xs), 16):
        p = np.stack(np.meshgrid(xs[i:i + 16], ys, zs, indexing="ij"), -1)
        field[i:i + 16] = np.minimum.reduce(list(shapes(p, outfit).values()))
    if outfit not in SQUAD:
        field = np.concatenate([field[:0:-1], field])
    vertices, faces, _, _ = marching_cubes(field, 0.0, spacing=(VOXEL,) * 3)
    vertices += (-reach[-1], ys[0], zs[0])
    return vertices, faces


def outward(points, outfit):
    """Shading directions from the original shape, not the reduced triangles."""
    def value(q):
        return np.minimum.reduce(list(shapes(q, outfit).values()))
    step = 0.004
    slope = [value(points + step * axis) - value(points - step * axis) for axis in np.eye(3, dtype=np.float32)]
    normals = np.stack(slope, -1)
    return normals / np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-6)


def region_of(points, outfit):
    distances = shapes(points.astype(np.float32), outfit)
    names = list(distances)
    return [names[i] for i in np.argmin(np.stack([distances[n] for n in names]), 0)]


# --- Skeleton ----------------------------------------------------------------

def sided(v, side):
    return (v[0] * side, v[1], v[2])


def bones():
    """name: (parent, head, tail, line the skin follows, looseness)"""
    table = {
        "hips": (None, (0, 0.01, 0.95), (0, 0.008, 1.06), ((-0.09, 0.02, 0.98), (0.09, 0.02, 0.98)), 0.030),
        "spine": ("hips", (0, 0.008, 1.06), (0, 0.012, 1.21), ((0, 0.01, 1.09), (0, 0.01, 1.18)), 0.035),
        "chest": ("spine", (0, 0.012, 1.21), (0, 0.02, 1.45), ((-0.09, 0.012, 1.31), (0.09, 0.012, 1.31)), 0.035),
        "neck": ("chest", (0, 0.02, 1.45), (0, 0.004, 1.56), ((0, 0.016, 1.49), (0, 0.006, 1.545)), 0.018),
        "head": ("neck", (0, 0.004, 1.56), (0, 0.004, 1.77), ((0, 0.0, 1.61), (0, 0.03, 2.0)), 0.014),
    }
    for side, tag in ((1, "_l"), (-1, "_r")):
        def add(name, parent, a, b, skin=None, loose=0.022):
            a, b = sided(a, side), sided(b, side)
            line = tuple(sided(v, side) for v in skin) if skin else (a, b)
            table[name + tag] = (parent, a, b, line, loose)
        add("clavicle", "chest", (0.02, 0.015, 1.43), SHOULDER, ((0.09, 0.015, 1.43), (0.14, 0.013, 1.425)), 0.03)
        add("upper_arm", "clavicle" + tag, SHOULDER, ELBOW)
        add("forearm", "upper_arm" + tag, ELBOW, WRIST)
        add("hand", "forearm" + tag, WRIST, KNUCKLES, None, 0.010)
        add("fingers", "hand" + tag, KNUCKLES, FINGERTIPS, None, 0.008)
        add("thigh", "hips", HIP, KNEE, (HIP - (0, 0, 0.05), KNEE), 0.035)
        add("shin", "thigh" + tag, KNEE, ANKLE, None, 0.03)
        add("foot", "shin" + tag, ANKLE, BALL, ((0.108, 0.04, 0.05), BALL), 0.014)
        add("toe", "foot" + tag, BALL, TOE, None, 0.012)
    return table


def build_armature():
    armature = bpy.data.armatures.new("Human")
    rig = bpy.data.objects.new("Human", armature)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (parent, head, tail, _, _) in bones().items():
        bone = armature.edit_bones.new(name)
        bone.head, bone.tail = head, tail
        if parent:
            bone.parent = armature.edit_bones[parent]
    bpy.ops.object.mode_set(mode="POSE")
    for bone in rig.pose.bones:
        bone.rotation_mode = "QUATERNION"
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def skin_weights(vertices, outfit, regions):
    """At most four bones for each vertex, by distance to the bones."""
    table = bones()
    names = list(table)
    distance = np.empty((len(vertices), len(names)))
    for i, name in enumerate(names):
        a, b = (np.array(v) for v in table[name][3])
        t = np.clip((vertices - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
        distance[:, i] = np.linalg.norm(vertices - a - t[:, None] * (b - a), axis=1)
        if name == "chest" or name == "hips":
            distance[:, i] -= 0.03
    loose = np.array([table[n][4] for n in names])
    is_robe = np.zeros(len(vertices), bool)
    hanging = SQUAD[outfit].hanging if outfit in SQUAD else ("cloth",) if outfit == "wizard" else ()
    if hanging:
        cloth = np.isin(regions, hanging)
        is_robe = cloth & (vertices[:, 2] < 0.98) & (np.abs(vertices[:, 0]) < 0.36)
        # Long clothes hang from the legs but never follow the feet.
        for i, name in enumerate(names):
            if name.startswith(("foot", "toe", "hand", "fingers", "forearm")):
                distance[is_robe, i] = 9.0
    for i, name in enumerate(names):
        # Hats, hoods and beards belong to the head.
        if name != "head":
            distance[vertices[:, 2] > 1.58, i] = 9.0
    if "beard" in regions:
        beard = np.asarray(regions) == "beard"
        for i, name in enumerate(names):
            if name not in ("head", "neck"):
                distance[beard, i] = 9.0
    for region, holder in (SQUAD[outfit].held if outfit in SQUAD else {}).items():
        distance[np.asarray(regions) == region] = np.where(np.array(names) == holder, 0.0, 99.0)
    spread = np.where(is_robe[:, None], np.maximum(loose, 0.07), loose)
    weights = np.exp(-(distance - distance.min(1, keepdims=True)) / spread)
    order = np.argsort(-weights, axis=1)[:, 4:]
    np.put_along_axis(weights, order, 0.0, axis=1)
    weights[weights < 0.02] = 0.0
    return names, weights / weights.sum(1, keepdims=True)


# --- Meshes ------------------------------------------------------------------

def make_mesh(name, vertices, faces):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices.tolist(), [], faces.tolist())
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def drop_pockets(obj):
    """Drops pockets sealed inside the body, whose faces point inwards. Loose parts such as beads stay."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    count = len(obj.data.vertices)
    faces = np.empty(len(obj.data.polygons) * 3, np.int32)
    obj.data.polygons.foreach_get("vertices", faces)
    faces = faces.reshape(-1, 3)
    edges = np.concatenate([faces[:, :2], faces[:, 1:]])
    _, part = connected_components(coo_matrix((np.ones(len(edges)), edges.T), (count, count)), False)
    a, b, c = (positions(obj.data)[faces[:, i]] for i in range(3))
    volume = np.bincount(part[faces[:, 0]], (np.cross(a, b) * c).sum(1) / 6)
    # Whichever way round the triangles go, the body itself is the largest.
    volume *= np.sign(volume[np.argmax(np.abs(volume))])
    lost = volume[part] < 1e-7
    if lost.any():
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bm.verts.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[bm.verts[i] for i in np.flatnonzero(lost)], context="VERTS")
        bm.to_mesh(obj.data)
        bm.free()


def positions(mesh):
    co = np.empty(len(mesh.vertices) * 3, np.float32)
    mesh.vertices.foreach_get("co", co)
    return co.reshape(-1, 3)


def reduce_to(dense, name, target):
    obj = dense.copy()
    obj.data = dense.data.copy()
    obj.name = obj.data.name = name
    bpy.context.collection.objects.link(obj)
    p = positions(obj.data)
    # Spend more triangles on faces and hands than on plain cloth.
    detail = 0.25 * np.ones(len(p))
    detail[(p[:, 2] > 1.53) & (p[:, 2] < 1.70) & (p[:, 1] < -0.02)] = 1.0
    detail[np.linalg.norm(p * (np.sign(p[:, :1]) * (1, 0, 0) + (0, 1, 1)) - KNUCKLES, axis=1) < 0.13] = 0.8
    group = obj.vertex_groups.new(name="detail")
    for value in (0.25, 0.8, 1.0):
        group.add(np.flatnonzero(np.isclose(detail, value)).tolist(), 1.15 - value, "REPLACE")
    modifier = obj.modifiers.new("reduce", "DECIMATE")
    modifier.ratio = target / len(obj.data.polygons)
    modifier.vertex_group = "detail"
    modifier.vertex_group_factor = 2.0
    modifier.use_collapse_triangulate = True
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier="reduce")
    obj.vertex_groups.clear()
    return obj


def wrap(obj):
    """Flattens the surface on to a texture. Wide gaps stop one patch bleeding into the next at a distance."""
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    chosen = np.ones(len(obj.data.polygons), bool)
    for attempt in range(4):
        obj.data.polygons.foreach_set("select", chosen)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_mode(type="FACE")
        bpy.ops.uv.smart_project(angle_limit=math.radians(75 if attempt == 0 else 40), island_margin=0.005, scale_to_bounds=False)
        if attempt:
            bpy.ops.mesh.select_all(action="SELECT")
            bpy.ops.uv.average_islands_scale()
            bpy.ops.uv.pack_islands(margin=0.005)
        bpy.ops.object.mode_set(mode="OBJECT")
        # Hanging hair and cloth can fold over itself and land on the same spot. Lay those parts out again.
        chosen = doubled(obj.data)
        if not chosen.any():
            break


def doubled(mesh, size=1024):
    """The triangles that share a spot on the texture with an earlier one."""
    uv = np.empty(len(mesh.loops) * 2, np.float32)
    mesh.uv_layers.active.data.foreach_get("uv", uv)
    owner = np.zeros((size + 1, size + 1), bool)
    late = np.zeros(len(mesh.polygons), bool)
    for i, (a, b, c) in enumerate(uv.reshape(-1, 3, 2) * size):
        area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(area) < 1e-6:
            continue
        (x0, y0), (x1, y1) = np.floor(np.minimum(np.minimum(a, b), c)).astype(int), np.ceil(np.maximum(np.maximum(a, b), c)).astype(int)
        y, x = np.mgrid[max(y0, 0):min(y1, size) + 1, max(x0, 0):min(x1, size) + 1]
        px, py = x + 0.5, y + 0.5
        u = ((b[0] - px) * (c[1] - py) - (b[1] - py) * (c[0] - px)) / area
        v = ((c[0] - px) * (a[1] - py) - (c[1] - py) * (a[0] - px)) / area
        inside = (u > 0.02) & (v > 0.02) & (u + v < 0.98)
        spot = owner[y[inside], x[inside]]
        late[i] = spot.any()
        owner[y[inside], x[inside]] = True
    return late


def paint_squad(obj, outfit):
    mesh, look = obj.data, SQUAD[outfit]
    corners = np.empty(len(mesh.loops), np.int32)
    mesh.loops.foreach_get("vertex_index", corners)
    uv = np.empty(len(mesh.loops) * 2, np.float32)
    mesh.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 3, 2) * (1, -1) + (0, 1)
    palette = {name: colour for name, (colour, _) in REGIONS.items()}
    palette.update(look.colours, iris=(0, 0, 0))
    paint(uv, positions(mesh)[corners].reshape(-1, 3, 3), lambda q: shapes(q, outfit), palette, look,
          (SHOULDER, WRIST), OUT / outfit)


def dress(obj, outfit, rig, dense_tree, dense_weights, names, material):
    mesh = obj.data
    p = positions(mesh)
    _, nearest = dense_tree.query(p)
    weights = dense_weights[nearest]
    for i, name in enumerate(names):
        used = np.flatnonzero(weights[:, i] > 0)
        if len(used):
            group = obj.vertex_groups.new(name=name)
            for v in used:
                group.add([int(v)], float(weights[v, i]), "REPLACE")

    if outfit in SQUAD:
        if SQUAD[outfit].painted:
            wrap(obj)
        elif SQUAD[outfit].marks:
            layer = mesh.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
            layer.data.foreach_set("color", SQUAD[outfit].marks(p).astype(np.float32).ravel())
            mesh.color_attributes.active_color = layer
    else:
        centres = np.empty(len(mesh.polygons) * 3, np.float32)
        mesh.polygons.foreach_get("center", centres)
        face_regions = region_of(centres.reshape(-1, 3), outfit)
        colours = np.array([(*REGIONS[r][0], REGIONS[r][1]) for r in face_regions], np.float32)
        layer = mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
        layer.data.foreach_set("color", np.repeat(colours, 3, axis=0).ravel())
        mesh.color_attributes.active_color = layer
    mesh.polygons.foreach_set("use_smooth", np.ones(len(mesh.polygons), bool))
    mesh.normals_split_custom_set_from_vertices(outward(p, outfit).tolist())
    mesh.materials.append(material)
    obj.parent = rig
    obj.modifiers.new("Armature", "ARMATURE").object = rig


# --- Animation ---------------------------------------------------------------

X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))


def turn(axis, degrees):
    return Matrix.Rotation(math.radians(degrees), 3, axis)


def forward(degrees):
    """Swings something that hangs down towards the front."""
    return turn(X, -degrees)


def elbow(side, degrees):
    return turn(Vector((-0.707 * side, 0, -0.707 * side)) * side, degrees) if side > 0 \
        else turn(Vector((-0.707, 0, 0.707)), degrees)


def rest_pose():
    pose = {"hips_at": Vector((0, 0, 0))}
    for side, tag in ((1, "_l"), (-1, "_r")):
        pose["upper_arm" + tag] = turn(Y, 34 * side)
        pose["forearm" + tag] = elbow(side, 14)
    return pose


def key_pose(rig, pose, frame):
    for bone in rig.pose.bones:
        rest = bone.bone.matrix_local.to_3x3()
        rotation = pose.get(bone.name, Matrix.Identity(3))
        bone.rotation_quaternion = (rest.inverted() @ rotation @ rest).to_quaternion()
        bone.keyframe_insert("rotation_quaternion", frame=frame)
    hips = rig.pose.bones["hips"]
    hips.location = hips.bone.matrix_local.to_3x3().inverted() @ pose["hips_at"]
    hips.keyframe_insert("location", frame=frame)


def grip(pose, side, tag, amount=62):
    pose["fingers" + tag] = turn(Y, amount * side)


def idle(t):
    pose = rest_pose()
    breath = math.sin(t * math.tau)
    pose["hips_at"] = Vector((0.006 * math.sin(t * math.tau), 0, -0.012 + 0.003 * breath))
    pose["chest"] = forward(-1.0 - 1.2 * breath)
    pose["head"] = turn(Z, 5 * math.sin(t * math.tau))
    for side, tag in ((1, "_l"), (-1, "_r")):
        pose["thigh" + tag] = forward(6) @ turn(Y, -3 * side)
        pose["shin" + tag] = forward(-11)
        pose["foot" + tag] = forward(5) @ turn(Y, 3 * side)
        pose["upper_arm" + tag] = forward(4 + 1.5 * breath) @ turn(Y, 33 * side)
    pose["forearm_r"] = elbow(-1, 55)
    grip(pose, -1, "_r")
    grip(pose, 1, "_l", 22)
    return pose


def gait(t, stride, lift, bounce, lean, arms, bend):
    pose = rest_pose()
    phase = t * math.tau
    pose["hips_at"] = Vector((0, 0, -0.03 - bounce * math.cos(2 * phase)))
    pose["hips"] = turn(X, lean) @ turn(Z, 6 * math.sin(phase))
    pose["chest"] = turn(X, lean * 0.4) @ turn(Z, -11 * math.sin(phase))
    pose["head"] = turn(X, -lean * 1.1) @ turn(Z, 5 * math.sin(phase))
    for side, tag, offset in ((1, "_l", 0.0), (-1, "_r", math.pi)):
        a = phase + offset
        swing = stride * math.sin(a) + stride * 0.15
        knee = 10 + lift * max(0.0, math.cos(a + 0.35)) ** 1.5
        pose["thigh" + tag] = forward(swing)
        pose["shin" + tag] = forward(-knee)
        pose["foot" + tag] = forward(knee * 0.35 - swing * 0.45)
        pose["toe" + tag] = forward(18 * max(0.0, -math.sin(a)))
        pose["upper_arm" + tag] = forward(-arms * math.sin(a)) @ turn(Y, 31 * side)
        pose["forearm" + tag] = elbow(side, bend + 8 * math.sin(a + math.pi))
        grip(pose, side, tag, 62 if side < 0 else 35)
    return pose


def mix(a, b, t):
    t = t * t * (3 - 2 * t)
    out = {"hips_at": a["hips_at"].lerp(b["hips_at"], t)}
    for name in (set(a) | set(b)) - {"hips_at"}:
        qa = a.get(name, Matrix.Identity(3)).to_quaternion()
        qb = b.get(name, Matrix.Identity(3)).to_quaternion()
        out[name] = qa.slerp(qb, t).to_matrix()
    return out


def stance(**changes):
    pose = idle(0)
    pose.update(changes)
    return pose


def sequence(*keys):
    """keys: (seconds, pose)"""
    def at(t):
        for (t0, a), (t1, b) in zip(keys, keys[1:]):
            if t <= t1:
                return mix(a, b, (t - t0) / (t1 - t0))
        return keys[-1][1]
    return at


def reach_for(side, chest, wrist, elbow_towards):
    """Arm rotations that put a wrist somewhere, in metres, with the chest already turned."""
    tag = "_l" if side > 0 else "_r"
    pivot = Vector((0, 0.012, 1.21))
    shoulder, elbow_at, wrist_at = (Vector(sided(v, side)) for v in (SHOULDER, ELBOW, WRIST))
    upper, fore = elbow_at - shoulder, wrist_at - elbow_at
    root = pivot + chest @ (shoulder - pivot)
    line = Vector(wrist) - root
    far = min(line.length, (upper.length + fore.length) * 0.995)
    line.normalize()
    along = (far * far + upper.length_squared - fore.length_squared) / (2 * far)
    out = Vector(elbow_towards)
    out = (out - line * out.dot(line)).normalized()
    bend = root + line * along + out * math.sqrt(max(0.0, upper.length_squared - along * along))
    whole = (chest @ upper).rotation_difference(bend - root).to_matrix() @ chest
    lower = (whole @ fore).rotation_difference(root + line * far - bend).to_matrix() @ whole
    return {"upper_arm" + tag: chest.inverted() @ whole, "forearm" + tag: whole.inverted() @ lower}


def animations():
    ready = idle(0)
    raise_staff = stance(
        chest=turn(X, -8) @ turn(Z, -14), upper_arm_r=forward(95) @ turn(Y, -24), forearm_r=elbow(-1, 78),
        upper_arm_l=forward(35) @ turn(Y, 22), forearm_l=elbow(1, 50))
    release = stance(
        hips_at=Vector((0, -0.10, -0.06)), chest=turn(X, 12) @ turn(Z, 18), head=turn(X, -6) @ turn(Z, -14),
        upper_arm_r=forward(82) @ turn(Y, -34), forearm_r=elbow(-1, 12),
        upper_arm_l=forward(-28) @ turn(Y, 24), forearm_l=elbow(1, 35),
        thigh_l=forward(34), shin_l=forward(-38), thigh_r=forward(-20), shin_r=forward(-14))
    wind_up = stance(
        chest=turn(X, -10) @ turn(Z, -26), upper_arm_r=forward(150) @ turn(Y, -30), forearm_r=elbow(-1, 85),
        upper_arm_l=forward(30) @ turn(Y, 20), forearm_l=elbow(1, 60))
    follow = stance(
        hips_at=Vector((0, -0.14, -0.09)), chest=turn(X, 22) @ turn(Z, 30), head=turn(X, -12) @ turn(Z, -20),
        upper_arm_r=forward(38) @ turn(Y, -40), forearm_r=elbow(-1, 18),
        upper_arm_l=forward(-30) @ turn(Y, 20), forearm_l=elbow(1, 40),
        thigh_l=forward(42), shin_l=forward(-46), thigh_r=forward(-24), shin_r=forward(-16))
    draw = stance(
        chest=turn(Z, -50), head=turn(Z, 46), upper_arm_l=forward(80) @ turn(Z, 44) @ turn(Y, 34), forearm_l=elbow(1, 4),
        upper_arm_r=forward(80) @ turn(Y, -10), forearm_r=elbow(-1, 125))
    blade = turn(Z, -34)
    level = stance(chest=blade, head=turn(Z, 30) @ turn(Y, -9) @ turn(X, 6), thigh_l=forward(20), shin_l=forward(-22), thigh_r=forward(-10), shin_r=forward(-10),
                   **reach_for(1, blade, (-0.085, -0.50, 1.395), (0.5, 0, -1)), **reach_for(-1, blade, (-0.150, -0.150, 1.385), (-1, 0.2, -0.7)))
    grip(level, 1, "_l", 50)
    kick = turn(X, -9) @ turn(Z, -40)
    recoil = dict(level, chest=kick, hips_at=Vector((0, 0.03, -0.02)))
    loose = dict(draw, upper_arm_r=forward(70) @ turn(Y, 14), forearm_r=elbow(-1, 100))
    flinch = stance(
        hips_at=Vector((0, 0.07, -0.07)), chest=turn(X, 20) @ turn(Z, 16), head=turn(X, 14),
        upper_arm_l=forward(42) @ turn(Y, 26), forearm_l=elbow(1, 95), upper_arm_r=forward(24) @ turn(Y, -28),
        thigh_l=forward(24), shin_l=forward(-34), thigh_r=forward(4), shin_r=forward(-24))
    buckle = stance(
        hips_at=Vector((0, 0.10, -0.34)), hips=turn(X, -14), chest=turn(X, 18), head=turn(X, 18),
        thigh_l=forward(62), shin_l=forward(-98), thigh_r=forward(52), shin_r=forward(-92),
        upper_arm_l=forward(20) @ turn(Y, 8), upper_arm_r=forward(10) @ turn(Y, -4))
    lying = stance(
        hips_at=Vector((0, 0.42, -0.83)), hips=turn(X, -88), chest=turn(X, -2), head=turn(Z, 24),
        thigh_l=forward(14) @ turn(Y, -12), shin_l=forward(-26), thigh_r=forward(3) @ turn(Y, 9), shin_r=forward(-6),
        upper_arm_l=turn(Y, -14), forearm_l=elbow(1, 20), upper_arm_r=turn(Y, 2), forearm_r=elbow(-1, 30))
    lying.pop("foot_l"), lying.pop("foot_r")
    return {
        "idle-loop": (2.4, idle),
        "walk-loop": (1.0, lambda t: gait(t, 25, 50, 0.018, 3, 22, 24)),
        "run-loop": (0.64, lambda t: gait(t, 42, 82, 0.035, 11, 38, 72)),
        "cast": (0.9, sequence((0, ready), (0.38, raise_staff), (0.52, release), (0.66, release), (1, ready))),
        "strike": (0.8, sequence((0, ready), (0.35, wind_up), (0.52, follow), (0.66, follow), (1, ready))),
        "shoot": (1.1, sequence((0, ready), (0.35, draw), (0.55, draw), (0.6, loose), (0.75, loose), (1, ready))),
        "fire": (1.3, sequence((0, ready), (0.30, level), (0.52, level), (0.56, recoil), (0.72, level), (1, ready))),
        "hit": (0.5, sequence((0, ready), (0.25, flinch), (1, ready))),
        "fall": (1.0, sequence((0, ready), (0.4, buckle), (0.85, lying), (1, lying))),
    }


def animate(rig, moves):
    rig.animation_data_create()
    for name, (seconds, pose_at) in moves.items():
        action = bpy.data.actions.new(name)
        action.use_fake_user = True
        rig.animation_data.action = action
        last = round(seconds * FPS)
        for frame in range(0, last + 1, 2 if last % 2 == 0 else 1):
            key_pose(rig, pose_at(frame / last), frame)
    rig.animation_data.action = bpy.data.actions["idle-loop"]


# --- Export ------------------------------------------------------------------

def build(outfits, squad_detail=SQUAD_DETAIL, others={}, usual=True):
    """`others` are movements that only these people have, as in animations(). Without the
    `usual` ones, they have no others."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    OUT.mkdir(parents=True, exist_ok=True)
    material = bpy.data.materials.new("Human")
    rig = build_armature()
    animate(rig, {**(animations() if usual else {}), **others})
    for outfit in outfits:
        dense = make_mesh(outfit, *surface(outfit))
        drop_pockets(dense)
        p = positions(dense.data)
        names, weights = skin_weights(p, outfit, region_of(p, outfit))
        tree = cKDTree(p)
        print(f"{outfit}: {len(dense.data.polygons)} triangles before reduction, {p[:, 2].max():.2f} m tall")
        labels = [squad_detail] if outfit in SQUAD else list(DETAIL)
        for label in labels:
            target = DETAIL[label]
            obj = reduce_to(dense, "Body", target)
            dress(obj, outfit, rig, tree, weights, names, material)
            bpy.ops.object.select_all(action="DESELECT")
            obj.select_set(True)
            rig.select_set(True)
            if outfit in SQUAD and SQUAD[outfit].painted:
                paint_squad(obj, outfit)
            path = OUT / f"{outfit}_{label}.glb"
            bpy.ops.export_scene.gltf(
                filepath=str(path), export_format="GLB", use_selection=True, export_yup=True,
                export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=True,
                export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_materials="EXPORT", export_texcoords=True,
                export_optimize_animation_size=True)
            print(f"  {path.name}: {len(obj.data.polygons)} triangles, {path.stat().st_size // 1024} KB")
            bpy.data.objects.remove(obj, do_unlink=True)
        bpy.data.objects.remove(dense, do_unlink=True)


if __name__ == "__main__":
    build([o for o in sys.argv[1:] if o in OUTFITS] or OUTFITS)

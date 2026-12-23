"""Builds the rigged, animated human in Blender and exports it for Godot.

The body is described as blended rounded shapes, turned into one dense surface,
then reduced to each triangle count. Every version shares one skeleton, one set
of animations and the same outfits, so they can be compared fairly.

    pip install bpy scikit-image scipy        (or use Blender's own Python)
    python art/human/build_human.py [wizard] [bandit]
"""

import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes

OUT = Path(__file__).resolve().parents[2] / "game" / "models" / "human"
DETAIL = {"1k": 1000, "3k": 3000, "8k": 8000, "20k": 20000, "50k": 50000}
OUTFITS = ("wizard", "bandit")
VOXEL = 0.006
FPS = 30

# Metres, Z up, facing -Y. Only the +X side is listed; the other is mirrored.
SHOULDER = np.array([0.18, 0.012, 1.42])
ELBOW = np.array([0.385, 0.018, 1.215])
WRIST = np.array([0.565, 0.0, 1.035])
ARM = (WRIST - ELBOW) / np.linalg.norm(WRIST - ELBOW)
PALM = np.array([-0.707, 0.0, -0.707])
KNUCKLES = WRIST + ARM * 0.095
FINGERTIPS = KNUCKLES + ARM * 0.085
HIP = np.array([0.092, 0.0, 0.93])
KNEE = np.array([0.103, -0.012, 0.50])
ANKLE = np.array([0.108, 0.022, 0.09])
BALL = np.array([0.114, -0.115, 0.035])
TOE = np.array([0.118, -0.185, 0.03])

# Colour, and how much the class colour tints it.
REGIONS = {
    "skin": ((0.56, 0.33, 0.22), 0.0),
    "eye": ((0.13, 0.10, 0.085), 0.0),
    "hair": ((0.12, 0.075, 0.045), 0.0),
    "beard": ((0.42, 0.40, 0.37), 0.0),
    "cloth": ((1.0, 1.0, 1.0), 1.0),
    "trim": ((0.55, 0.55, 0.55), 1.0),
    "trousers": ((0.085, 0.065, 0.05), 0.0),
    "leather": ((0.10, 0.052, 0.028), 0.0),
}


# --- Shapes ------------------------------------------------------------------

def ellipsoid(p, centre, radii):
    q = (p - np.asarray(centre, np.float32)) / np.asarray(radii, np.float32)
    k0 = np.sqrt((q * q).sum(-1))
    q /= np.asarray(radii, np.float32)
    k1 = np.sqrt((q * q).sum(-1)) + 1e-6
    return k0 * (k0 - 1.0) / k1


def limb(p, a, b, ra, rb):
    a = np.asarray(a, np.float32)
    ab = np.asarray(b, np.float32) - a
    t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    d = p - a - t[..., None] * ab
    return np.sqrt((d * d).sum(-1)) - (ra + (rb - ra) * t)


def blend(shapes, k):
    result = shapes[0]
    for d in shapes[1:]:
        h = np.clip(0.5 + 0.5 * (d - result) / k, 0, 1)
        result = d + (result - d) * h - k * h * (1 - h)
    return result


def skirt(p, top, bottom, r_top, r_bottom, folds):
    t = np.clip((top - p[..., 2]) / (top - bottom), 0, 1)
    x, y = p[..., 0] / 1.2, p[..., 1] - 0.005
    angle = np.arctan2(y, x)
    r = (r_top + (r_bottom - r_top) * t ** 0.8) * (1 + folds * t * np.cos(10 * angle))
    side = (np.hypot(x, y) - r) * 0.85
    return np.maximum(side, np.maximum(p[..., 2] - top, bottom - p[..., 2]))


def shapes(p, outfit):
    """Signed distance to each region, for points with x >= 0."""
    def grow(v):
        return np.asarray(v) + 0.006

    torso = blend([
        ellipsoid(p, (0, 0.01, 0.97), grow((0.158, 0.112, 0.12))),
        ellipsoid(p, (0, 0.005, 1.10), grow((0.136, 0.096, 0.15))),
        ellipsoid(p, (0, 0.012, 1.26), grow((0.158, 0.112, 0.18))),
        ellipsoid(p, (0.072, -0.052, 1.325), grow((0.088, 0.055, 0.065))),
        ellipsoid(p, (0.09, 0.055, 1.29), grow((0.08, 0.055, 0.14))),
        ellipsoid(p, (0.075, 0.065, 0.935), grow((0.085, 0.078, 0.09))),
        limb(p, (0, 0.022, 1.415), (0.16, 0.015, 1.42), 0.066, 0.056),
        limb(p, (0.03, 0.03, 1.49), (0.14, 0.022, 1.44), 0.034, 0.034),
        ellipsoid(p, SHOULDER + (0.012, 0, -0.022), grow((0.062, 0.062, 0.075))),
    ], 0.035)
    upper_arm = blend([
        limb(p, SHOULDER, ELBOW, 0.053, 0.044),
        ellipsoid(p, SHOULDER * 0.5 + ELBOW * 0.5 + (0, -0.014, 0), (0.05, 0.044, 0.05)),
    ], 0.03)
    forearm = limb(p, ELBOW, WRIST, 0.045, 0.031)

    fingers = []
    for i, length in enumerate((0.074, 0.084, 0.079, 0.062)):
        y = np.array([0, -0.030 + i * 0.0205, 0])
        a = WRIST + ARM * 0.088 + y
        b = a + ARM * length * 0.55 + PALM * 0.008
        c = b + ARM * length * 0.42 + PALM * 0.022
        fingers += [limb(p, a, b, 0.0108, 0.0098), limb(p, b, c, 0.0098, 0.0082)]
    hand = blend([
        limb(p, WRIST - ARM * 0.02, WRIST + ARM * 0.02, 0.029, 0.029),
        ellipsoid(p, WRIST + ARM * 0.055, (0.040, 0.042, 0.040)),
        limb(p, WRIST + ARM * 0.085 - (0, 0.026, 0), WRIST + ARM * 0.085 + (0, 0.026, 0), 0.015, 0.014),
        limb(p, WRIST + ARM * 0.03 + (0, -0.026, 0), WRIST + ARM * 0.075 + (0, -0.058, 0), 0.015, 0.0125),
        limb(p, WRIST + ARM * 0.075 + (0, -0.058, 0), WRIST + ARM * 0.108 + (0, -0.066, 0) + PALM * 0.006, 0.0125, 0.0095),
    ], 0.012)
    hand = np.minimum(hand, blend([hand, np.minimum.reduce(fingers)], 0.006))

    legs = blend([
        limb(p, HIP, KNEE, 0.088, 0.057),
        limb(p, KNEE, ANKLE + (0, 0, 0.06), 0.054, 0.041),
        ellipsoid(p, (0.106, 0.036, 0.355), (0.050, 0.054, 0.115)),
        ellipsoid(p, KNEE + (0, -0.018, 0), (0.044, 0.042, 0.05)),
    ], 0.03)
    boot = blend([
        limb(p, (0.108, 0.03, 0.31), ANKLE, 0.064, 0.046),
        limb(p, (0.108, 0.048, 0.048), BALL, 0.046, 0.041),
        limb(p, BALL, TOE, 0.041, 0.031),
    ], 0.03)
    boot = np.maximum(boot, -p[..., 2])

    head = blend([
        ellipsoid(p, (0, 0.014, 1.668), (0.078, 0.097, 0.098)),
        ellipsoid(p, (0, -0.028, 1.615), (0.062, 0.066, 0.082)),
        ellipsoid(p, (0.028, -0.038, 1.572), (0.032, 0.046, 0.030)),
        ellipsoid(p, (0, -0.078, 1.548), (0.022, 0.018, 0.017)),
        ellipsoid(p, (0.040, -0.058, 1.612), (0.024, 0.026, 0.024)),
        limb(p, (0, 0.018, 1.45), (0, 0.004, 1.57), 0.056, 0.053),
    ], 0.022)
    socket = ellipsoid(p, (0.031, -0.102, 1.643), (0.021, 0.024, 0.014))
    head = -blend([-head, socket], 0.010)
    head = blend([
        head,
        limb(p, (0.010, -0.092, 1.664), (0.044, -0.076, 1.664), 0.009, 0.007),
        limb(p, (0, -0.094, 1.652), (0, -0.114, 1.612), 0.0075, 0.0125),
        ellipsoid(p, (0.010, -0.098, 1.607), (0.009, 0.012, 0.008)),
        ellipsoid(p, (0, -0.092, 1.583), (0.024, 0.010, 0.0065)),
        ellipsoid(p, (0, -0.090, 1.572), (0.020, 0.010, 0.007)),
    ], 0.008)
    head = blend([head, ellipsoid(p, (0.080, 0.008, 1.632), (0.010, 0.021, 0.032))], 0.008)
    eye = ellipsoid(p, (0.031, -0.076, 1.643), (0.0135, 0.0135, 0.0135))

    hair = ellipsoid(p, (0, 0.022, 1.676), (0.087, 0.101, 0.102))
    hair = np.maximum(hair, -((p[..., 1] + 0.05) * 0.85 + (p[..., 2] - 1.70) * 0.55))

    belt = skirt(p, 1.045, 0.995, 0.134, 0.136, 0.0)
    if outfit == "bandit":
        legs = np.maximum(legs, p[..., 2] - 0.80)
    region = {"skin": np.minimum(head, hand), "eye": eye, "hair": hair, "trousers": legs, "leather": boot}
    if outfit == "wizard":
        robe = blend([torso, skirt(p, 1.04, 0.035, 0.118, 0.265, 0.045)], 0.03)
        sleeve = limb(p, ELBOW, WRIST - ARM * 0.01, 0.050, 0.088)
        sleeve = np.maximum(sleeve, (p - (WRIST - ARM * 0.015)) @ ARM)
        region["cloth"] = blend([robe, upper_arm - 0.012, sleeve], 0.03)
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
        tunic = blend([torso, skirt(p, 1.04, 0.70, 0.122, 0.182, 0.03)], 0.03)
        region["cloth"] = np.minimum(tunic, blend([torso, upper_arm - 0.008, forearm - 0.006], 0.03))
        region["cloth"] = np.maximum(region["cloth"], p[..., 2] - 1.485)
        hood = blend([
            ellipsoid(p, (0, 0.024, 1.668), (0.104, 0.122, 0.122)),
            ellipsoid(p, (0, 0.016, 1.468), (0.140, 0.112, 0.062)),
            limb(p, (0, 0.03, 1.48), (0, 0.03, 1.6), 0.088, 0.09),
        ], 0.03)
        opening = ellipsoid(p, (0, -0.105, 1.618), (0.064, 0.105, 0.092))
        region["trim"] = -blend([-hood, opening], 0.015)
        region["leather"] = np.minimum.reduce([boot, belt - 0.004, limb(p, WRIST - ARM * 0.10, WRIST - ARM * 0.004, 0.049, 0.043)])
    return region


def surface(outfit):
    """The outfit as one dense triangle mesh."""
    xs = np.arange(0, 0.80, VOXEL, np.float32)
    ys = np.arange(-0.36, 0.36, VOXEL, np.float32)
    zs = np.arange(-0.03, 2.12, VOXEL, np.float32)
    half = np.empty((len(xs), len(ys), len(zs)), np.float32)
    for i in range(0, len(xs), 16):
        p = np.stack(np.meshgrid(xs[i:i + 16], ys, zs, indexing="ij"), -1)
        half[i:i + 16] = np.minimum.reduce(list(shapes(p, outfit).values()))
    whole = np.concatenate([half[:0:-1], half])
    vertices, faces, _, _ = marching_cubes(whole, 0.0, spacing=(VOXEL,) * 3)
    vertices += (-xs[-1], ys[0], zs[0])
    return vertices, faces


def outward(points, outfit):
    """Shading directions from the original shape, not the reduced triangles."""
    def value(q):
        q = q.copy()
        q[:, 0] = np.abs(q[:, 0])
        return np.minimum.reduce(list(shapes(q, outfit).values()))
    step = 0.004
    slope = [value(points + step * axis) - value(points - step * axis) for axis in np.eye(3, dtype=np.float32)]
    normals = np.stack(slope, -1)
    return normals / np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-6)


def region_of(points, outfit):
    p = np.abs(points * (1, 0, 0)) + points * (0, 1, 1)
    distances = shapes(p.astype(np.float32), outfit)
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
    if outfit == "wizard":
        cloth = np.isin(regions, ["cloth"])
        is_robe = cloth & (vertices[:, 2] < 0.98) & (np.abs(vertices[:, 0]) < 0.36)
        # A robe hangs from the legs but never follows the feet.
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


def largest_part(obj):
    """Drops pockets sealed inside the body."""
    count = len(obj.data.vertices)
    edges = np.empty(len(obj.data.edges) * 2, np.int32)
    obj.data.edges.foreach_get("vertices", edges)
    edges = edges.reshape(-1, 2)
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    graph = coo_matrix((np.ones(len(edges)), edges.T), (count, count))
    _, part = connected_components(graph, False)
    keep = np.argmax(np.bincount(part))
    if (part != keep).any():
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bm.verts.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[bm.verts[i] for i in np.flatnonzero(part != keep)], context="VERTS")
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
        "hit": (0.5, sequence((0, ready), (0.25, flinch), (1, ready))),
        "fall": (1.0, sequence((0, ready), (0.4, buckle), (0.85, lying), (1, lying))),
    }


def animate(rig):
    rig.animation_data_create()
    for name, (seconds, pose_at) in animations().items():
        action = bpy.data.actions.new(name)
        action.use_fake_user = True
        rig.animation_data.action = action
        last = round(seconds * FPS)
        for frame in range(0, last + 1, 2 if last % 2 == 0 else 1):
            key_pose(rig, pose_at(frame / last), frame)
    rig.animation_data.action = bpy.data.actions["idle-loop"]


# --- Export ------------------------------------------------------------------

def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    OUT.mkdir(parents=True, exist_ok=True)
    material = bpy.data.materials.new("Human")
    rig = build_armature()
    animate(rig)
    for outfit in [o for o in sys.argv[1:] if o in OUTFITS] or OUTFITS:
        dense = make_mesh(outfit, *surface(outfit))
        largest_part(dense)
        p = positions(dense.data)
        names, weights = skin_weights(p, outfit, region_of(p, outfit))
        tree = cKDTree(p)
        print(f"{outfit}: {len(dense.data.polygons)} triangles before reduction, {p[:, 2].max():.2f} m tall")
        for label, target in DETAIL.items():
            obj = reduce_to(dense, "Body", target)
            dress(obj, outfit, rig, tree, weights, names, material)
            bpy.ops.object.select_all(action="DESELECT")
            obj.select_set(True)
            rig.select_set(True)
            path = OUT / f"{outfit}_{label}.glb"
            bpy.ops.export_scene.gltf(
                filepath=str(path), export_format="GLB", use_selection=True, export_yup=True,
                export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=True,
                export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_materials="EXPORT",
                export_optimize_animation_size=True)
            print(f"  {path.name}: {len(obj.data.polygons)} triangles, {path.stat().st_size // 1024} KB")
            bpy.data.objects.remove(obj, do_unlink=True)
        bpy.data.objects.remove(dense, do_unlink=True)


if __name__ == "__main__":
    main()

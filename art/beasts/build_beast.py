"""Builds the rigged, animated and painted beasts in Blender.

It works like art/human/build_human.py, and borrows its tools. Beasts of a kind
share a skeleton: two legs, four legs or a serpent's spine.

    python art/beasts/build_beast.py [troll | kelpie | varg ...]
"""

import os
import sys
from pathlib import Path

os.environ.setdefault("PAINT_SIZE", "2048")

from kit import rough  # noqa: F401  (first, because it finds the other folders)
from bipeds import BIPEDS
from quadrupeds import QUADRUPEDS
from serpents import SERPENTS

import bpy
import numpy as np
from mathutils import Vector
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes

from build_human import FPS, drop_pockets, key_pose, make_mesh, positions, wrap
from paint import paint

OUT = Path(__file__).resolve().parents[2] / "game" / "models" / "beasts"
BEASTS = {**BIPEDS, **QUADRUPEDS, **SERPENTS}


def shapes(p, beast):
    across = p[..., 0]
    return beast.shapes(np.concatenate([np.abs(across)[..., None], p[..., 1:]], -1), across)


def nearest(p, beast):
    return np.minimum.reduce(list(shapes(p, beast).values()))


def surface(beast):
    v = beast.voxel
    xs, ys, zs = (np.arange(low, high, v, np.float32) for low, high in beast.bounds)
    field = np.empty((len(xs), len(ys), len(zs)), np.float32)
    for i in range(0, len(xs), 8):
        p = np.stack(np.meshgrid(xs[i:i + 8], ys, zs, indexing="ij"), -1)
        field[i:i + 8] = nearest(p, beast)
    vertices, faces, _, _ = marching_cubes(field, 0.0, spacing=(v,) * 3)
    return vertices + (xs[0], ys[0], zs[0]), faces


def outward(points, beast):
    e = beast.voxel * 1.2
    slope = [nearest(points + e * a, beast) - nearest(points - e * a, beast) for a in np.eye(3, dtype=np.float32)]
    normals = np.stack(slope, -1)
    return normals / np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-6)


def build_armature(name, bones):
    armature = bpy.data.armatures.new(name)
    rig = bpy.data.objects.new(name, armature)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for bone_name, (parent, head, tail, _) in bones.items():
        bone = armature.edit_bones.new(bone_name)
        bone.head, bone.tail = Vector(head), Vector(tail)
        if parent:
            bone.parent = armature.edit_bones[parent]
    bpy.ops.object.mode_set(mode="POSE")
    for bone in rig.pose.bones:
        bone.rotation_mode = "QUATERNION"
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def animate(rig, animations):
    rig.animation_data_create()
    for name, (seconds, pose_at) in animations.items():
        action = bpy.data.actions.new(name)
        action.use_fake_user = True
        rig.animation_data.action = action
        last = round(seconds * FPS)
        for frame in range(0, last + 1, 2 if last % 2 == 0 else 1):
            key_pose(rig, pose_at(frame / last), frame)
    rig.animation_data.action = bpy.data.actions["idle-loop"]


def skin_weights(p, regions, beast):
    """At most four bones for each vertex, by distance to the flesh round each bone."""
    names = list(beast.bones)
    distance = np.empty((len(p), len(names)))
    for i, name in enumerate(names):
        _, a, b, thick = beast.bones[name]
        a, b = np.array(a, float), np.array(b, float)
        t = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
        distance[:, i] = np.linalg.norm(p - a - t[:, None] * (b - a), axis=1) - thick
        side = 1 if name.endswith("_l") else -1 if name.endswith("_r") else 0
        if side:
            # Limbs never pull on the skin of the other side.
            distance[p[:, 0] * side < -0.01, i] = 9.0
    if beast.fix:
        beast.fix(p, regions, names, distance)
    for region, holders in beast.held.items():
        here = regions == region
        for i, name in enumerate(names):
            if name not in holders:
                distance[here, i] = 99.0
    weights = np.exp(-(distance - distance.min(1, keepdims=True)) / beast.loose)
    np.put_along_axis(weights, np.argsort(-weights, axis=1)[:, 4:], 0.0, axis=1)
    weights[weights < 0.02] = 0.0
    return names, weights / weights.sum(1, keepdims=True)


def relax(mesh, only, rounds=4, shrink=False):
    """Smooths part of a mesh, so that thinning it leaves no folded triangles. Keeps its size unless told to shrink."""
    p = positions(mesh).astype(float)
    edges = np.empty(len(mesh.edges) * 2, np.int32)
    mesh.edges.foreach_get("vertices", edges)
    edges = edges.reshape(-1, 2)
    count = np.maximum(np.bincount(edges.ravel(), minlength=len(p)), 1)[:, None]
    for amount in (0.5, -0.52) * rounds:
        total = np.stack([np.bincount(edges[:, 0], p[edges[:, 1], k], len(p)) + np.bincount(edges[:, 1], p[edges[:, 0], k], len(p)) for k in range(3)], 1)
        move = (total / count - p) * amount
        p += np.where(only[:, None], np.abs(move) * np.sign(total / count - p) if shrink else move, 0)
    mesh.vertices.foreach_set("co", p.astype(np.float32).ravel())
    mesh.update()


def unfold(mesh, beast):
    """Eases out triangles that thinning has turned to face the wrong way."""
    faces = np.empty(len(mesh.polygons) * 3, np.int32)
    mesh.polygons.foreach_get("vertices", faces)
    faces = faces.reshape(-1, 3)
    for _ in range(4):
        p = positions(mesh)
        a, b, c = (p[faces[:, i]] for i in range(3))
        wrong = (np.cross(b - a, c - a) * outward(p, beast)[faces].sum(1)).sum(1) < 0
        if not wrong.any():
            return
        only = np.zeros(len(p), bool)
        only[faces[wrong].ravel()] = True
        relax(mesh, only, 1, shrink=True)


def reduce_to(dense, beast):
    obj = dense.copy()
    obj.data = dense.data.copy()
    obj.name = obj.data.name = "Body"
    bpy.context.collection.objects.link(obj)
    modifier = obj.modifiers.new("reduce", "DECIMATE")
    modifier.ratio = min(1.0, beast.triangles / len(obj.data.polygons))
    modifier.use_collapse_triangulate = True
    if beast.detail:
        wanted = np.round(np.clip(beast.detail(positions(obj.data)), 0, 1) * 4) / 4
        group = obj.vertex_groups.new(name="detail")
        for value in np.unique(wanted):
            group.add(np.flatnonzero(wanted == value).tolist(), 1.0 - 0.85 * float(value), "REPLACE")
        modifier.vertex_group = "detail"
        modifier.vertex_group_factor = 2.0
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier="reduce")
    obj.vertex_groups.clear()
    unfold(obj.data, beast)
    return obj


def part(obj, beast, tree, weights):
    """Cuts the skin wherever its two sides follow different bones, such as teeth that touch the other jaw."""
    import bmesh
    mesh = obj.data
    p = positions(mesh)
    w = weights[tree.query(p)[1]]
    distances = shapes(p, beast)
    joined = np.isin(np.array(list(distances))[np.argmin(np.stack(list(distances.values())), 0)], beast.joined)
    faces = np.empty(len(mesh.polygons) * 3, np.int32)
    mesh.polygons.foreach_get("vertices", faces)
    faces = faces.reshape(-1, 3)
    a, b, c = (w[faces[:, i]] for i in range(3))
    shared = np.minimum.reduce([np.minimum(i, j).sum(1) for i, j in ((a, b), (b, c), (c, a))])
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.faces[i] for i in np.flatnonzero((shared < 0.10) & ~joined[faces].any(1))], context="FACES")
    bm.to_mesh(mesh)
    bm.free()


def dress(obj, beast, rig, tree, weights, names, material):
    part(obj, beast, tree, weights)
    mesh = obj.data
    p = positions(mesh)
    _, near = tree.query(p)
    for i, bone in enumerate(names):
        used = np.flatnonzero(weights[near, i] > 0)
        if len(used):
            group = obj.vertex_groups.new(name=bone)
            for v in used:
                group.add([int(v)], float(weights[near[v], i]), "REPLACE")
    wrap(obj)
    mesh.polygons.foreach_set("use_smooth", np.ones(len(mesh.polygons), bool))
    mesh.normals_split_custom_set_from_vertices(outward(p, beast).tolist())
    mesh.materials.append(material)
    obj.parent = rig
    obj.modifiers.new("Armature", "ARMATURE").object = rig


def build(name):
    beast = BEASTS[name]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    rig = build_armature(name.capitalize(), beast.bones)
    animate(rig, beast.animations)
    dense = make_mesh(name, *surface(beast))
    drop_pockets(dense)
    p = positions(dense.data)
    distances = shapes(p, beast)
    regions = np.array(list(distances))[np.argmin(np.stack(list(distances.values())), 0)]
    # The first region is the hide. Teeth, rings and the like are usually too thin to smooth.
    relax(dense.data, np.isin(regions, (next(iter(distances)), *beast.soft)))
    p = positions(dense.data)
    names, weights = skin_weights(p, regions, beast)
    obj = reduce_to(dense, beast)
    dress(obj, beast, rig, cKDTree(p), weights, names, bpy.data.materials.new("Beast"))
    mesh = obj.data
    corners = np.empty(len(mesh.loops), np.int32)
    mesh.loops.foreach_get("vertex_index", corners)
    uv = np.empty(len(mesh.loops) * 2, np.float32)
    mesh.uv_layers.active.data.foreach_get("uv", uv)
    nowhere = (np.array([9.0, 9.0, 9.0]), np.array([10.0, 9.0, 9.0]))
    paint(uv.reshape(-1, 3, 2) * (1, -1) + (0, 1), positions(mesh)[corners].reshape(-1, 3, 3),
          lambda q: shapes(q, beast), beast.colours, beast, nowhere, OUT / name)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    rig.select_set(True)
    path = OUT / f"{name}.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(path), export_format="GLB", use_selection=True, export_yup=True, export_animations=True,
        export_animation_mode="ACTIONS", export_force_sampling=True, export_materials="EXPORT", export_texcoords=True,
        export_optimize_animation_size=True)
    print(f"{path.name}: {len(dense.data.polygons)} triangles cut to {len(mesh.polygons)}, {p[:, 2].max():.2f} m tall, "
          f"{path.stat().st_size // 1024} KB")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for wanted in [a for a in sys.argv[1:] if a in BEASTS] or BEASTS:
        build(wanted)

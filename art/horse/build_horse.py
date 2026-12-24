"""Builds the rigged, animated and painted horses in Blender.

It works like art/human/build_human.py, and borrows its tools. All horses share
one skeleton and one set of animations.

    python art/horse/build_horse.py [riding | draught | mare ...]
"""

import math
import os
import sys
from pathlib import Path

# Horses are seen from further off than faces, so they need less than people do.
os.environ.setdefault("PAINT_SIZE", "1024")

from horse import (DOCK, ELBOW, FETLOCK, HIND_FETLOCK, HIND_TOE, HIP, HOCK, KNEE, MUZZLE, NECK_BASE, NECK_MIDDLE, POLL,
                   SHOULDER, STABLE, STIFLE, TOE, shapes)

import bpy
import numpy as np
from mathutils import Vector
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes

from build_human import (FPS, X, Z, forward, key_pose, drop_pockets, make_mesh, mix, positions, reduce_to, sequence, sided,
                         turn, wrap)
from paint import paint

OUT = Path(__file__).resolve().parents[2] / "game" / "models" / "horse"
TRIANGLES = 15000
VOXEL = 0.008


def surface(name):
    xs = np.arange(-0.47, 0.47, VOXEL, np.float32)
    ys = np.arange(-1.46, 1.08, VOXEL, np.float32)
    zs = np.arange(-0.03, 2.04, VOXEL, np.float32)
    field = np.empty((len(xs), len(ys), len(zs)), np.float32)
    for i in range(0, len(xs), 12):
        p = np.stack(np.meshgrid(xs[i:i + 12], ys, zs, indexing="ij"), -1)
        field[i:i + 12] = np.minimum.reduce(list(shapes(p, name).values()))
    vertices, faces, _, _ = marching_cubes(field, 0.0, spacing=(VOXEL,) * 3)
    return vertices + (xs[0], ys[0], zs[0]), faces


def outward(points, name):
    def value(q):
        return np.minimum.reduce(list(shapes(q, name).values()))
    slope = [value(points + 0.005 * a) - value(points - 0.005 * a) for a in np.eye(3, dtype=np.float32)]
    normals = np.stack(slope, -1)
    return normals / np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-6)


# --- Skeleton ----------------------------------------------------------------

def bones():
    """name: (parent, head, tail, thickness of the flesh round it)"""
    table = {
        "hips": (None, (0, 0.50, 1.20), (0, 0.12, 1.18), 0.26),
        "chest": ("hips", (0, 0.12, 1.18), (0, -0.38, 1.16), 0.27),
        "neck": ("chest", NECK_BASE + (0, 0.06, 0), NECK_MIDDLE, 0.17),
        "neck_top": ("neck", NECK_MIDDLE, POLL, 0.12),
        "head": ("neck_top", POLL, MUZZLE, 0.08),
        "tail": ("hips", DOCK, (0, 0.92, 0.98), 0.05),
        "tail_end": ("tail", (0, 0.92, 0.98), (0, 0.90, 0.50), 0.05),
    }
    for side, tag in ((1, "_l"), (-1, "_r")):
        for name, parent, a, b, thick in (
                ("shoulder", "chest", SHOULDER, ELBOW, 0.11), ("forearm", "shoulder" + tag, ELBOW, KNEE, 0.07),
                ("cannon", "forearm" + tag, KNEE, FETLOCK, 0.04), ("hoof", "cannon" + tag, FETLOCK, TOE, 0.05),
                ("thigh", "hips", HIP, STIFLE, 0.13), ("gaskin", "thigh" + tag, STIFLE, HOCK, 0.08),
                ("shank", "gaskin" + tag, HOCK, HIND_FETLOCK, 0.04), ("hind_hoof", "shank" + tag, HIND_FETLOCK, HIND_TOE, 0.05)):
            table[name + tag] = (parent, sided(a, side), sided(b, side), thick)
    return table


def build_armature():
    armature = bpy.data.armatures.new("Horse")
    rig = bpy.data.objects.new("Horse", armature)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (parent, head, tail, _) in bones().items():
        bone = armature.edit_bones.new(name)
        bone.head, bone.tail = Vector(head), Vector(tail)
        if parent:
            bone.parent = armature.edit_bones[parent]
    bpy.ops.object.mode_set(mode="POSE")
    for bone in rig.pose.bones:
        bone.rotation_mode = "QUATERNION"
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def skin_weights(p, regions):
    table = bones()
    names = list(table)
    distance = np.empty((len(p), len(names)))
    for i, name in enumerate(names):
        _, a, b, thick = table[name]
        a, b = np.array(a, float), np.array(b, float)
        t = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
        distance[:, i] = np.linalg.norm(p - a - t[:, None] * (b - a), axis=1) - thick
        side = 1 if name.endswith("_l") else -1 if name.endswith("_r") else 0
        if side:
            # Legs never pull on the skin of the other side.
            distance[p[:, 0] * side < -0.01, i] = 9.0
        if name.startswith("tail"):
            distance[(np.asarray(regions) != "hair") | (p[:, 1] < 0.76), i] = 9.0
        elif name in ("hips", "chest"):
            distance[p[:, 2] < 0.70, i] = 9.0
    tail = (np.asarray(regions) == "hair") & (p[:, 1] > 0.80) & (np.abs(p[:, 0]) < 0.10)
    for i, name in enumerate(names):
        if not name.startswith("tail"):
            distance[tail, i] = 9.0
    loose = np.where(p[:, 2] > 0.75, 0.045, 0.014)[:, None]
    # The saddle and collar are stiff, so they follow the trunk alone.
    stiff = np.isin(regions, ("saddle", "cloth", "trim", "collar", "wood"))
    for i, name in enumerate(names):
        if name not in ("hips", "chest"):
            distance[stiff, i] = 9.0
    weights = np.exp(-(distance - distance.min(1, keepdims=True)) / loose)
    np.put_along_axis(weights, np.argsort(-weights, axis=1)[:, 4:], 0.0, axis=1)
    weights[weights < 0.02] = 0.0
    return names, weights / weights.sum(1, keepdims=True)


# --- Animation ---------------------------------------------------------------

def stand():
    return {"hips_at": Vector((0, 0, 0))}


def idle(t):
    a = t * math.tau
    pose = stand()
    breath = math.sin(2 * a)
    pose["hips_at"] = Vector((0.008 * math.sin(a), 0, -0.004 + 0.002 * breath))
    pose["neck"] = turn(X, 5 + 2.5 * math.sin(a)) @ turn(Z, 3 * math.sin(a + 1))
    pose["neck_top"] = turn(X, 2 * math.sin(a + 0.6)) @ turn(Z, 4 * math.sin(a + 0.8))
    pose["head"] = turn(X, -4 + 3 * math.sin(a + 1.2))
    swish = math.sin(3 * a) * max(0.0, math.sin(a)) ** 2
    pose["tail"] = turn(Vector((0, 1, 0)), 16 * swish)
    pose["tail_end"] = turn(Vector((0, 1, 0)), 24 * math.sin(3 * a - 0.9) * max(0.0, math.sin(a)) ** 2)
    # One hind leg rests on its toe.
    pose["thigh_l"], pose["gaskin_l"] = forward(13), forward(-24)
    pose["shank_l"], pose["hind_hoof_l"] = forward(12), forward(-34)
    pose["hips"] = turn(Vector((0, 1, 0)), 1.5)
    return pose


def graze(t):
    a = t * math.tau
    pose = stand()
    pull = 2.5 * math.sin(4 * a)
    pose["chest"] = turn(X, 9)
    pose["neck"] = turn(X, 74 + 1.5 * math.sin(a)) @ turn(Z, 6 * math.sin(a))
    pose["neck_top"] = turn(X, 36)
    pose["head"] = turn(X, -34 + pull)
    pose["hips_at"] = Vector((0, 0.02, -0.03))
    for tag, step in (("_l", 14), ("_r", -9)):
        pose["shoulder" + tag] = forward(step * 0.5 + 9)
        pose["forearm" + tag] = forward(step * 0.5)
    pose["tail"] = turn(Vector((0, 1, 0)), 12 * math.sin(2 * a))
    pose["tail_end"] = turn(Vector((0, 1, 0)), 16 * math.sin(2 * a - 0.9))
    return pose


def gait(t, beats, reach, lift, bounce, nod):
    """beats: when in the stride each foot leaves the ground."""
    pose = stand()
    a = t * math.tau
    pose["hips_at"] = Vector((0, 0, -0.02 + bounce * math.cos(2 * a)))
    pose["hips"] = turn(Z, 2.5 * math.sin(a)) @ turn(Vector((0, 1, 0)), 1.8 * math.sin(a))
    pose["chest"] = turn(Z, -3.0 * math.sin(a))
    pose["neck"] = turn(X, 7 + nod * math.sin(2 * a))
    pose["head"] = turn(X, -3 - nod * 0.7 * math.sin(2 * a))
    pose["tail"] = turn(X, 10) @ turn(Vector((0, 1, 0)), 5 * math.sin(a))
    pose["tail_end"] = turn(X, -6) @ turn(Vector((0, 1, 0)), 8 * math.sin(a - 0.8))
    for leg, start in beats.items():
        phase = (t - start) % 1.0
        air = 0.40
        if phase < air:
            s = phase / air
            swing = -reach + 2 * reach * (s * s * (3 - 2 * s))
            fold = lift * math.sin(math.pi * s) ** 1.3
        else:
            swing, fold = reach - 2 * reach * (phase - air) / (1 - air), 0.0
        side = "_" + leg[1]
        if leg[0] == "f":
            pose["shoulder" + side] = forward(swing * 0.45)
            pose["forearm" + side] = forward(swing * 0.55 + fold * 0.45)
            pose["cannon" + side] = forward(-fold * 1.25)
            pose["hoof" + side] = forward(-fold * 0.8 - swing * 0.5)
        else:
            pose["thigh" + side] = forward(swing * 0.95 + fold * 0.25)
            pose["gaskin" + side] = forward(-fold * 0.75)
            pose["shank" + side] = forward(fold * 0.65 - swing * 0.15)
            pose["hind_hoof" + side] = forward(-fold * 0.9 - swing * 0.3)
    return pose


def rear():
    ready = idle(0)
    crouch = dict(ready, hips_at=Vector((0, 0.04, -0.06)), hips=turn(X, -5), neck=turn(X, -8), head=turn(X, 14))
    up = dict(stand(), hips_at=Vector((0, 0.10, -0.10)), hips=turn(X, -42), chest=turn(X, -6), neck=turn(X, 6), head=turn(X, 16),
              tail=turn(X, 34))
    for tag, more in (("_l", 0), ("_r", 14)):
        up["thigh" + tag], up["gaskin" + tag] = forward(-34), forward(-8)
        up["shank" + tag], up["hind_hoof" + tag] = forward(2), forward(-2)
        up["shoulder" + tag], up["forearm" + tag] = forward(22 + more), forward(38 + more)
        up["cannon" + tag], up["hoof" + tag] = forward(-86 + more), forward(-32)
    paw = dict(up, cannon_l=forward(-48), forearm_l=forward(52), cannon_r=forward(-96), head=turn(X, 8))
    return sequence((0, ready), (0.18, crouch), (0.42, up), (0.56, paw), (0.68, up), (0.88, crouch), (1, ready))


def animations():
    walk = {"hl": 0.0, "fl": 0.25, "hr": 0.5, "fr": 0.75}
    trot = {"hl": 0.0, "fr": 0.0, "hr": 0.5, "fl": 0.5}
    return {
        "idle-loop": (4.0, idle),
        "graze-loop": (4.0, graze),
        "walk-loop": (1.2, lambda t: gait(t, walk, 17, 38, 0.008, 3.5)),
        "trot-loop": (0.72, lambda t: gait(t, trot, 23, 62, 0.030, 1.5)),
        "rear": (2.0, rear()),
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

def dress(obj, name, rig, tree, weights, names, material):
    mesh = obj.data
    p = positions(mesh)
    _, nearest = tree.query(p)
    for i, bone in enumerate(names):
        used = np.flatnonzero(weights[nearest, i] > 0)
        if len(used):
            group = obj.vertex_groups.new(name=bone)
            for v in used:
                group.add([int(v)], float(weights[nearest[v], i]), "REPLACE")
    wrap(obj)
    mesh.polygons.foreach_set("use_smooth", np.ones(len(mesh.polygons), bool))
    mesh.normals_split_custom_set_from_vertices(outward(p, name).tolist())
    mesh.materials.append(material)
    obj.parent = rig
    obj.modifiers.new("Armature", "ARMATURE").object = rig


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    OUT.mkdir(parents=True, exist_ok=True)
    material = bpy.data.materials.new("Horse")
    rig = build_armature()
    animate(rig)
    for name in [a for a in sys.argv[1:] if a in STABLE] or STABLE:
        dense = make_mesh(name, *surface(name))
        drop_pockets(dense)
        p = positions(dense.data)
        distances = shapes(p, name)
        kinds = list(distances)
        regions = np.array(kinds)[np.argmin(np.stack(list(distances.values())), 0)]
        names, weights = skin_weights(p, regions)
        obj = reduce_to(dense, "Body", TRIANGLES)
        dress(obj, name, rig, cKDTree(p), weights, names, material)
        mesh = obj.data
        corners = np.empty(len(mesh.loops), np.int32)
        mesh.loops.foreach_get("vertex_index", corners)
        uv = np.empty(len(mesh.loops) * 2, np.float32)
        mesh.uv_layers.active.data.foreach_get("uv", uv)
        nowhere = (np.array([9.0, 9.0, 9.0]), np.array([10.0, 9.0, 9.0]))
        paint(uv.reshape(-1, 3, 2) * (1, -1) + (0, 1), positions(mesh)[corners].reshape(-1, 3, 3),
              lambda q: shapes(q, name), STABLE[name].colours, STABLE[name], nowhere, OUT / name)
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        rig.select_set(True)
        path = OUT / f"{name}.glb"
        bpy.ops.export_scene.gltf(
            filepath=str(path), export_format="GLB", use_selection=True, export_yup=True, export_animations=True,
            export_animation_mode="ACTIONS", export_force_sampling=True, export_materials="EXPORT", export_texcoords=True,
            export_optimize_animation_size=True)
        print(f"{path.name}: {len(mesh.polygons)} triangles, {p[:, 2].max():.2f} m to the ears, {path.stat().st_size // 1024} KB")
        bpy.data.objects.remove(obj, do_unlink=True)
        bpy.data.objects.remove(dense, do_unlink=True)


if __name__ == "__main__":
    main()

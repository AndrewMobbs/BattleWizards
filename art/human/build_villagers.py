"""Builds the ordinary people described in villagers.py, and what they wear on their heads.

There can be a dozen of them on the screen, so they have fewer triangles and
smaller textures than the squad.

    python art/human/build_villagers.py [name ...]
"""

import math
import os
import sys

os.environ.setdefault("PAINT_SIZE", "1024")

import bpy
import numpy as np
from mathutils import Vector
from skimage.measure import marching_cubes

import build_human
from build_human import OUT, SQUAD, drop_pockets, elbow, forward, grip, make_mesh, reach_for, sequence, stance, turn, X, Y, Z
from villagers import HEADGEAR, VILLAGERS

SQUAD.update(VILLAGERS)
GEAR_TRIANGLES = 900
GEAR_VOXEL = 0.004


def idle(t):
    """The squad stand with a weapon in the right hand. These have nothing to hold."""
    pose = build_human.idle(t)
    breath = math.sin(t * math.tau)
    pose["forearm_r"], pose["forearm_l"] = elbow(-1, 24), elbow(1, 20)
    pose["upper_arm_r"] = forward(5 + 1.5 * breath) @ turn(Y, -36)
    return pose


def cower(t):
    """Down on the heels with both arms over the head, shivering."""
    breath = math.sin(t * math.tau)
    shiver = 0.6 * math.sin(t * math.tau * 9)
    chest = turn(X, 30 + 1.5 * breath) @ turn(Z, shiver)
    pose = stance(hips_at=Vector((0, 0.12, -0.50 + 0.004 * breath)), hips=turn(X, 12), chest=chest, head=turn(X, 24) @ turn(Z, 4 * breath),
                  thigh_l=forward(98) @ turn(Y, -9), shin_l=forward(-122), thigh_r=forward(84) @ turn(Y, 9), shin_r=forward(-126),
                  foot_l=forward(12), foot_r=forward(20))
    for side, tag in ((1, "_l"), (-1, "_r")):
        pose.update(reach_for(side, chest, (0.080, -0.225, 1.610), (0.75, -0.75, 0.05)))
        grip(pose, side, tag, 30)
    return pose


def headgear():
    """Each thing as a mesh of its own, placed as if worn by the model at rest."""
    material = bpy.data.materials.new("Headgear")
    made = []
    for name, (shape, colour) in HEADGEAR.items():
        xs, ys, zs = np.arange(-0.29, 0.29, GEAR_VOXEL, np.float32), np.arange(-0.29, 0.31, GEAR_VOXEL, np.float32), np.arange(1.40, 1.88, GEAR_VOXEL, np.float32)

        def value(q):
            across = q[..., 0]
            return shape(np.concatenate([np.abs(across)[..., None], q[..., 1:]], -1), across)

        vertices, faces, _, _ = marching_cubes(value(np.stack(np.meshgrid(xs, ys, zs, indexing="ij"), -1)), 0.0, spacing=(GEAR_VOXEL,) * 3)
        obj = make_mesh(name, vertices + (xs[0], ys[0], zs[0]), faces)
        drop_pockets(obj)
        bpy.context.view_layer.objects.active = obj
        modifier = obj.modifiers.new("reduce", "DECIMATE")
        modifier.ratio = GEAR_TRIANGLES / len(obj.data.polygons)
        modifier.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier="reduce")
        p = build_human.positions(obj.data)
        slope = np.stack([value(p + 0.004 * axis) - value(p - 0.004 * axis) for axis in np.eye(3, dtype=np.float32)], -1)
        # Darker underneath, and a little uneven, because it has no texture.
        shade = np.clip(0.86 + 1.1 * slope[:, 2] / 0.008 * 0.12, 0.6, 1.0) * (1 + 0.07 * np.sin(p @ (91.0, 73.0, 57.0)))
        colours = np.concatenate([np.asarray(colour) * shade[:, None], np.zeros((len(p), 1))], 1).astype(np.float32)
        layer = obj.data.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
        layer.data.foreach_set("color", colours.ravel())
        obj.data.color_attributes.active_color = layer
        obj.data.polygons.foreach_set("use_smooth", np.ones(len(obj.data.polygons), bool))
        obj.data.materials.append(material)
        made.append(obj)
        print(f"{name}: {len(obj.data.polygons)} triangles")
    bpy.ops.object.select_all(action="DESELECT")
    for obj in made:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUT / "headgear.glb"), export_format="GLB", use_selection=True, export_yup=True,
                              export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)


if __name__ == "__main__":
    wanted = sys.argv[1:] or [*VILLAGERS, "headgear"]
    if "headgear" in wanted:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        headgear()
    people = [name for name in wanted if name in VILLAGERS]
    if people:
        build_human.build(people, "8k", {"idle-loop": (3.2, idle), "cower-loop": (2.8, cower)})

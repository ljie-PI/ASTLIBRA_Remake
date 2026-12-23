"""Reproducible Blender 5.3 script to build a minimal M1/M2 pipeline debug hero rig.

Generates:
  - art_src/models/debug_hero/debug_hero.blend  (editable source, excluded from Godot import via art_src/.gdignore)
  - assets/models/debug_hero/debug_hero.glb     (glTF 2.0 export imported by Godot 4.8)

Conventions (aligned with docs/ENGINEERING.md and src/core/coordinate_space.gd):
  - Origin (0, 0, 0) sits strictly at the foot baseline center.
  - Hero faces +X in Godot 3D (so facing +X in Blender as well, since glTF +X -> Godot +X).
  - Total height = 1.62 m (matching DebugTuning.DEBUG_PLAYER_HEIGHT / DEBUG_PIXELS_PER_METER).
  - Named sockets: WeaponSocket (child of Hand_R), ShieldSocket (child of Hand_L).
  - Five named animation clips pushed to NLA tracks: idle, run, jump, attack, guard.
"""

import math
import os
import sys
import bpy
from mathutils import Euler, Vector


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def create_material(name, rgba):
    mat = bpy.data.materials.new(name=name)
    if mat.node_tree is not None:
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf is not None:
            bsdf.inputs["Base Color"].default_value = rgba
            bsdf.inputs["Roughness"].default_value = 0.85
    return mat


def create_box_mesh(name, size_xyz, center_xyz, mat):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=center_xyz)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size_xyz
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    return obj


def build_armature():
    arm_data = bpy.data.armatures.new("HeroRigData")
    arm_obj = bpy.data.objects.new("HeroRig", arm_data)
    bpy.context.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    arm_obj.select_set(True)

    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_data.edit_bones

    def add_bone(name, head, tail, parent=None):
        b = eb.new(name)
        b.head = Vector(head)
        b.tail = Vector(tail)
        if parent is not None:
            b.parent = parent
        return b

    # Blender Z-up -> glTF/Godot Y-up; Blender +X -> Godot +X; Blender -Y -> Godot +Z (near camera).
    root = add_bone("Root", (0.0, 0.0, 0.0), (0.0, 0.0, 0.20))
    pelvis = add_bone("Pelvis", (0.0, 0.0, 0.72), (0.0, 0.0, 0.90), root)
    spine = add_bone("Spine", (0.0, 0.0, 0.90), (0.0, 0.0, 1.32), pelvis)
    add_bone("Head", (0.0, 0.0, 1.32), (0.0, 0.0, 1.62), spine)

    # Far-side weapon arm (+Y in Blender -> -Z in Godot, away from camera)
    arm_r = add_bone("Arm_R", (0.0, 0.22, 1.24), (0.18, 0.24, 0.96), spine)
    hand_r = add_bone("Hand_R", (0.18, 0.24, 0.96), (0.30, 0.24, 0.88), arm_r)
    add_bone("WeaponSocket", (0.30, 0.24, 0.88), (0.45, 0.24, 0.88), hand_r)

    # Near-side shield arm (-Y in Blender -> +Z in Godot, toward camera)
    arm_l = add_bone("Arm_L", (0.0, -0.22, 1.24), (0.16, -0.26, 0.94), spine)
    hand_l = add_bone("Hand_L", (0.16, -0.26, 0.94), (0.26, -0.28, 0.84), arm_l)
    add_bone("ShieldSocket", (0.26, -0.28, 0.84), (0.36, -0.28, 0.84), hand_l)

    add_bone("Leg_L", (0.0, -0.10, 0.72), (0.0, -0.10, 0.02), pelvis)
    add_bone("Leg_R", (0.0, 0.10, 0.72), (0.0, 0.10, 0.02), pelvis)

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


def build_blockout_meshes(arm_obj):
    mat_tunic = create_material("HeroTunicDebug", (0.45, 0.28, 0.18, 1.0))
    mat_head = create_material("HeroHairDebug", (0.88, 0.76, 0.42, 1.0))
    mat_legs = create_material("HeroLegsDebug", (0.28, 0.10, 0.14, 1.0))

    torso = create_box_mesh("Hero_Torso", (0.40, 0.34, 0.62), (0.0, 0.0, 1.02), mat_tunic)
    head = create_box_mesh("Hero_Head", (0.30, 0.30, 0.30), (0.0, 0.0, 1.47), mat_head)
    leg_l = create_box_mesh("Hero_Legs_L", (0.20, 0.16, 0.72), (0.0, -0.10, 0.36), mat_legs)
    leg_r = create_box_mesh("Hero_Legs_R", (0.20, 0.16, 0.72), (0.0, 0.10, 0.36), mat_legs)

    # Use vertex-group Armature deform so glTF exports clean skinned meshes without bone-parent offsets.
    for obj, bone_name in [
        (torso, "Spine"),
        (head, "Head"),
        (leg_l, "Leg_L"),
        (leg_r, "Leg_R"),
    ]:
        vg = obj.vertex_groups.new(name=bone_name)
        all_verts = [v.index for v in obj.data.vertices]
        vg.add(all_verts, 1.0, "REPLACE")
        mod = obj.modifiers.new(name="Armature", type="ARMATURE")
        mod.object = arm_obj
        obj.parent = arm_obj


def add_pose_action(arm_obj, action_name, keyframes):
    """Create a named action with Euler rotation keyframes and push it onto an NLA track."""
    action = bpy.data.actions.new(name=action_name)
    if arm_obj.animation_data is None:
        arm_obj.animation_data_create()
    arm_obj.animation_data.action = action

    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="POSE")

    for pb in arm_obj.pose.bones:
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
        pb.location = Vector((0.0, 0.0, 0.0))

    max_frame = 1
    for frame, bone_poses in keyframes:
        max_frame = max(max_frame, frame)
        bpy.context.scene.frame_set(frame)
        for bone_name, rot_deg in bone_poses.items():
            pb = arm_obj.pose.bones[bone_name]
            pb.rotation_euler = Euler([math.radians(a) for a in rot_deg], "XYZ")
            pb.keyframe_insert(data_path="rotation_euler", frame=frame)

    bpy.ops.object.mode_set(mode="OBJECT")

    track = arm_obj.animation_data.nla_tracks.new()
    track.name = action_name
    strip = track.strips.new(name=action_name, start=1, action=action)
    strip.frame_end = max_frame
    arm_obj.animation_data.action = None


def build_animations(arm_obj):
    # Note: Root bone never translates; all locomotion displacement belongs to 2D gameplay logic.
    add_pose_action(
        arm_obj,
        "idle",
        [
            (1, {"Spine": (0.0, 0.0, 0.0), "Arm_R": (0.0, 0.0, 0.0), "Arm_L": (0.0, 0.0, 0.0)}),
            (15, {"Spine": (0.0, 3.0, 0.0), "Arm_R": (0.0, -4.0, 0.0), "Arm_L": (0.0, 3.0, 0.0)}),
            (30, {"Spine": (0.0, 0.0, 0.0), "Arm_R": (0.0, 0.0, 0.0), "Arm_L": (0.0, 0.0, 0.0)}),
        ],
    )
    add_pose_action(
        arm_obj,
        "run",
        [
            (1, {"Spine": (0.0, 10.0, 0.0), "Leg_L": (0.0, 28.0, 0.0), "Leg_R": (0.0, -28.0, 0.0)}),
            (10, {"Spine": (0.0, 12.0, 0.0), "Leg_L": (0.0, -28.0, 0.0), "Leg_R": (0.0, 28.0, 0.0)}),
            (20, {"Spine": (0.0, 10.0, 0.0), "Leg_L": (0.0, 28.0, 0.0), "Leg_R": (0.0, -28.0, 0.0)}),
        ],
    )
    add_pose_action(
        arm_obj,
        "jump",
        [
            (1, {"Spine": (0.0, -6.0, 0.0), "Leg_L": (0.0, 24.0, 0.0), "Leg_R": (0.0, -14.0, 0.0)}),
            (16, {"Spine": (0.0, 4.0, 0.0), "Leg_L": (0.0, -10.0, 0.0), "Leg_R": (0.0, 14.0, 0.0)}),
        ],
    )
    add_pose_action(
        arm_obj,
        "attack",
        [
            (1, {"Spine": (0.0, -12.0, 0.0), "Arm_R": (0.0, -55.0, 0.0)}),
            (8, {"Spine": (0.0, 18.0, 0.0), "Arm_R": (0.0, 65.0, 0.0)}),
            (20, {"Spine": (0.0, 0.0, 0.0), "Arm_R": (0.0, 0.0, 0.0)}),
        ],
    )
    add_pose_action(
        arm_obj,
        "guard",
        [
            (1, {"Spine": (0.0, -6.0, 0.0), "Arm_L": (0.0, 35.0, 0.0), "Arm_R": (0.0, -25.0, 0.0)}),
            (16, {"Spine": (0.0, -6.0, 0.0), "Arm_L": (0.0, 35.0, 0.0), "Arm_R": (0.0, -25.0, 0.0)}),
        ],
    )


def main():
    repo_root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    blend_dir = os.path.join(repo_root, "art_src", "models", "debug_hero")
    glb_dir = os.path.join(repo_root, "assets", "models", "debug_hero")
    os.makedirs(blend_dir, exist_ok=True)
    os.makedirs(glb_dir, exist_ok=True)
    blend_path = os.path.join(blend_dir, "debug_hero.blend")
    glb_path = os.path.join(glb_dir, "debug_hero.glb")

    clear_scene()
    bpy.context.scene.render.fps = 60

    arm_obj = build_armature()
    build_blockout_meshes(arm_obj)
    build_animations(arm_obj)

    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    bpy.ops.export_scene.gltf(
        filepath=glb_path,
        export_format="GLB",
        export_yup=True,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_skins=True,
    )
    print(f"Exported debug hero rig:\n  BLEND: {blend_path}\n  GLB:   {glb_path}")


if __name__ == "__main__":
    main()

"""Reproducible Blender 5.3 script to build the M1/M2 Option A 45-degree hero blockout rig.

Generates:
  - art_src/models/debug_hero/debug_hero.blend  (editable source, excluded from Godot import via art_src/.gdignore)
  - assets/models/debug_hero/debug_hero.glb     (glTF 2.0 export imported by Godot 4.8)

Conventions (aligned with docs/ENGINEERING.md, docs/art/PRODUCTION.md, and src/core/coordinate_space.gd):
  - Origin (0, 0, 0) sits strictly at the foot baseline center (both boot soles touch Z = 0 in Blender -> Y = 0 in Godot).
  - Hero faces +X in Godot 3D (+X in Blender). Up is +Y in Godot (+Z in Blender).
  - True right-handed 3D anatomy:
      * Right side (weapon hand): +Z in Godot -> -Y in Blender (Arm_R, Hand_R, WeaponSocket, Leg_R)
      * Left side  (shield hand): -Z in Godot -> +Y in Blender (Arm_L, Hand_L, ShieldSocket, Leg_L)
  - Total height = 1.62 m (matching DebugTuning.DEBUG_PLAYER_HEIGHT).
  - Named sockets: WeaponSocket (child of Hand_R), ShieldSocket (child of Hand_L).
  - Auxiliary secondary bones: Ribbon_L, Ribbon_R (twin white headband ribbons rooted behind Head).
  - Five named animation clips pushed to NLA tracks: idle, run, jump, attack, guard.
  - Root bone never translates; all locomotion displacement belongs to deterministic 3D simulation.

Optional CLI flag after '--':
  --reimport-probe   Adds a small Hero_ReimportProbe mesh on the torso to verify Blender->Godot reimport preservation.
"""

import math
import os
import sys
import bpy
from mathutils import Euler, Vector


def parse_args():
    argv = sys.argv
    extra = argv[argv.index("--") + 1 :] if "--" in argv else []
    return {
        "reimport_probe": "--reimport-probe" in extra,
    }


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def create_material(name, rgba, roughness=0.85, metallic=0.0):
    mat = bpy.data.materials.new(name=name)
    if mat.node_tree is not None:
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf is not None:
            bsdf.inputs["Base Color"].default_value = rgba
            bsdf.inputs["Roughness"].default_value = roughness
            bsdf.inputs["Metallic"].default_value = metallic
    return mat


def add_bevel(obj, width=0.015, segments=2):
    mod = obj.modifiers.new(name="Bevel", type="BEVEL")
    mod.width = width
    mod.segments = segments
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)


def create_box_mesh(name, size_xyz, center_xyz, mat, rot_deg=(0.0, 0.0, 0.0), bevel=0.014):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=center_xyz)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size_xyz
    obj.rotation_euler = Euler([math.radians(a) for a in rot_deg], "XYZ")
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if bevel > 0.0:
        add_bevel(obj, width=bevel, segments=2)
    obj.data.materials.append(mat)
    return obj


def create_cylinder_mesh(name, radius, depth, center_xyz, mat, vertices=12, rot_deg=(0.0, 0.0, 0.0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=center_xyz)
    obj = bpy.context.active_object
    obj.name = name
    obj.rotation_euler = Euler([math.radians(a) for a in rot_deg], "XYZ")
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    return obj


def create_uv_sphere(name, radius_xyz, center_xyz, mat, segments=14, rings=10):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, radius=1.0, location=center_xyz)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = radius_xyz
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    return obj


def join_meshes(objects, final_name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    if len(objects) > 1:
        bpy.ops.object.join()
    result = bpy.context.active_object
    result.name = final_name
    return result


def build_armature():
    arm_data = bpy.data.armatures.new("HeroRigData")
    arm_obj = bpy.data.objects.new("HeroRig", arm_data)
    bpy.context.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    arm_obj.select_set(True)

    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_data.edit_bones

    def add_bone(name, head, tail, parent=None, roll=0.0):
        b = eb.new(name)
        b.head = Vector(head)
        b.tail = Vector(tail)
        b.roll = roll
        if parent is not None:
            b.parent = parent
        return b

    # Blender Z-up -> glTF/Godot Y-up; Blender +X -> Godot +X;
    # Blender -Y -> Godot +Z (anatomical Right / Weapon side);
    # Blender +Y -> Godot -Z (anatomical Left / Shield side).
    root = add_bone("Root", (0.0, 0.0, 0.0), (0.0, 0.0, 0.20))
    pelvis = add_bone("Pelvis", (0.0, 0.0, 0.76), (0.0, 0.0, 0.92), root)
    spine = add_bone("Spine", (0.0, 0.0, 0.92), (0.0, 0.0, 1.32), pelvis)
    head = add_bone("Head", (0.0, 0.0, 1.32), (0.0, 0.0, 1.62), spine)

    # Twin white headband ribbons rooted behind Head (-X) per docs/art/PRODUCTION.md.
    add_bone("Ribbon_L", (-0.12, 0.05, 1.40), (-0.26, 0.08, 0.88), head)
    add_bone("Ribbon_R", (-0.12, -0.05, 1.40), (-0.26, -0.08, 0.88), head)

    # Right weapon arm (-Y in Blender -> +Z in Godot).
    arm_r = add_bone("Arm_R", (0.0, -0.22, 1.26), (0.14, -0.28, 0.98), spine)
    hand_r = add_bone("Hand_R", (0.14, -0.28, 0.98), (0.28, -0.28, 0.90), arm_r)
    # Socket tail points straight up (+Z Blender -> +Y Godot) so attached weapon +X aligns with character forward.
    add_bone("WeaponSocket", (0.28, -0.28, 0.90), (0.28, -0.28, 1.05), hand_r)

    # Left shield arm (+Y in Blender -> -Z in Godot).
    arm_l = add_bone("Arm_L", (0.0, 0.22, 1.26), (0.16, 0.28, 0.96), spine)
    hand_l = add_bone("Hand_L", (0.16, 0.28, 0.96), (0.28, 0.30, 0.88), arm_l)
    add_bone("ShieldSocket", (0.28, 0.30, 0.88), (0.28, 0.30, 1.03), hand_l)

    # Legs (Left at +Y Blender / -Z Godot; Right at -Y Blender / +Z Godot).
    add_bone("Leg_L", (0.0, 0.11, 0.76), (0.0, 0.11, 0.02), pelvis)
    add_bone("Leg_R", (0.0, -0.11, 0.76), (0.0, -0.11, 0.02), pelvis)

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


def skin_mesh_to_bone(obj, arm_obj, bone_name):
    vg = obj.vertex_groups.new(name=bone_name)
    all_verts = [v.index for v in obj.data.vertices]
    vg.add(all_verts, 1.0, "REPLACE")
    mod = obj.modifiers.new(name="Armature", type="ARMATURE")
    mod.object = arm_obj
    obj.parent = arm_obj


def build_blockout_meshes(arm_obj, reimport_probe=False):
    mat_tunic = create_material("HeroTunicMat", (0.46, 0.28, 0.18, 1.0), roughness=0.88)
    mat_trim = create_material("HeroTrimMat", (0.13, 0.13, 0.16, 1.0), roughness=0.80)
    mat_skin = create_material("HeroSkinMat", (0.94, 0.80, 0.68, 1.0), roughness=0.82)
    mat_hair = create_material("HeroHairMat", (0.92, 0.78, 0.38, 1.0), roughness=0.72)
    mat_ribbon = create_material("HeroRibbonMat", (0.95, 0.94, 0.88, 1.0), roughness=0.85)
    mat_pants = create_material("HeroPantsMat", (0.34, 0.10, 0.15, 1.0), roughness=0.90)
    mat_boots = create_material("HeroBootsMat", (0.11, 0.11, 0.13, 1.0), roughness=0.78)

    # Torso: fitted brown tunic + dark standing collar + belt + split skirt panels.
    torso_parts = [
        create_box_mesh("T_Chest", (0.30, 0.38, 0.44), (0.0, 0.0, 1.08), mat_tunic, bevel=0.025),
        create_box_mesh("T_Collar", (0.20, 0.24, 0.10), (0.0, 0.0, 1.31), mat_trim, bevel=0.012),
        create_box_mesh("T_Belt", (0.33, 0.40, 0.08), (0.0, 0.0, 0.85), mat_trim, bevel=0.010),
        create_box_mesh("T_SkirtF", (0.08, 0.34, 0.22), (0.14, 0.0, 0.72), mat_tunic, rot_deg=(0.0, -10.0, 0.0), bevel=0.012),
        create_box_mesh("T_SkirtB", (0.08, 0.34, 0.24), (-0.14, 0.0, 0.71), mat_tunic, rot_deg=(0.0, 12.0, 0.0), bevel=0.012),
    ]
    torso = join_meshes(torso_parts, "Hero_Torso")
    skin_mesh_to_bone(torso, arm_obj, "Spine")

    # Head & swept golden hair silhouette (reads cleanly from 45 deg above).
    head_mesh = create_uv_sphere("Hero_Head", (0.135, 0.13, 0.145), (0.01, 0.0, 1.45), mat_skin)
    skin_mesh_to_bone(head_mesh, arm_obj, "Head")

    hair_parts = [
        create_uv_sphere("H_Crown", (0.155, 0.15, 0.14), (-0.01, 0.0, 1.49), mat_hair),
        create_box_mesh("H_Bangs", (0.10, 0.22, 0.09), (0.11, 0.0, 1.48), mat_hair, rot_deg=(0.0, 18.0, 0.0), bevel=0.016),
        create_box_mesh("H_TuftTop", (0.20, 0.16, 0.09), (-0.08, 0.0, 1.56), mat_hair, rot_deg=(0.0, -16.0, 0.0), bevel=0.018),
        create_box_mesh("H_TuftBackL", (0.18, 0.11, 0.10), (-0.12, 0.07, 1.48), mat_hair, rot_deg=(0.0, -24.0, 12.0), bevel=0.016),
        create_box_mesh("H_TuftBackR", (0.18, 0.11, 0.10), (-0.12, -0.07, 1.48), mat_hair, rot_deg=(0.0, -24.0, -12.0), bevel=0.016),
    ]
    hair = join_meshes(hair_parts, "Hero_Hair")
    skin_mesh_to_bone(hair, arm_obj, "Head")

    # Twin white headband ribbons behind head (skinned to Ribbon_L and Ribbon_R).
    ribbon_l = create_box_mesh("Hero_Ribbon_L", (0.04, 0.065, 0.56), (-0.19, 0.065, 1.14), mat_ribbon, rot_deg=(0.0, 16.0, 4.0), bevel=0.008)
    skin_mesh_to_bone(ribbon_l, arm_obj, "Ribbon_L")
    ribbon_r = create_box_mesh("Hero_Ribbon_R", (0.04, 0.065, 0.56), (-0.19, -0.065, 1.14), mat_ribbon, rot_deg=(0.0, 16.0, -4.0), bevel=0.008)
    skin_mesh_to_bone(ribbon_r, arm_obj, "Ribbon_R")

    # Right arm (-Y Blender -> +Z Godot, sword hand) with tunic sleeve & black bracer.
    arm_r_parts = [
        create_cylinder_mesh("AR_Sleeve", 0.072, 0.24, (0.04, -0.24, 1.16), mat_tunic, rot_deg=(12.0, -22.0, 0.0)),
        create_cylinder_mesh("AR_Bracer", 0.058, 0.26, (0.18, -0.28, 0.96), mat_trim, rot_deg=(4.0, -56.0, 0.0)),
    ]
    arm_r_mesh = join_meshes(arm_r_parts, "Hero_Arm_R")
    skin_mesh_to_bone(arm_r_mesh, arm_obj, "Arm_R")

    # Left arm (+Y Blender -> -Z Godot, shield hand) with tunic sleeve & black bracer.
    arm_l_parts = [
        create_cylinder_mesh("AL_Sleeve", 0.072, 0.24, (0.04, 0.24, 1.16), mat_tunic, rot_deg=(-12.0, -24.0, 0.0)),
        create_cylinder_mesh("AL_Bracer", 0.058, 0.26, (0.18, 0.29, 0.94), mat_trim, rot_deg=(-4.0, -58.0, 0.0)),
    ]
    arm_l_mesh = join_meshes(arm_l_parts, "Hero_Arm_L")
    skin_mesh_to_bone(arm_l_mesh, arm_obj, "Arm_L")

    # Left leg (+Y Blender -> -Z Godot): baggy dark-red trousers + black short boot touching Z = 0.0.
    leg_l_parts = [
        create_box_mesh("LL_Pant", (0.18, 0.16, 0.46), (0.0, 0.11, 0.53), mat_pants, bevel=0.022),
        create_box_mesh("LL_Boot", (0.21, 0.13, 0.30), (0.02, 0.11, 0.15), mat_boots, bevel=0.016),
    ]
    leg_l = join_meshes(leg_l_parts, "Hero_Legs_L")
    skin_mesh_to_bone(leg_l, arm_obj, "Leg_L")

    # Right leg (-Y Blender -> +Z Godot): baggy dark-red trousers + black short boot touching Z = 0.0.
    leg_r_parts = [
        create_box_mesh("LR_Pant", (0.18, 0.16, 0.46), (0.0, -0.11, 0.53), mat_pants, bevel=0.022),
        create_box_mesh("LR_Boot", (0.21, 0.13, 0.30), (0.02, -0.11, 0.15), mat_boots, bevel=0.016),
    ]
    leg_r = join_meshes(leg_r_parts, "Hero_Legs_R")
    skin_mesh_to_bone(leg_r, arm_obj, "Leg_R")

    if reimport_probe:
        probe_mat = create_material("HeroReimportProbeMat", (0.20, 0.92, 0.85, 1.0), roughness=0.5)
        probe = create_box_mesh("Hero_ReimportProbe", (0.12, 0.12, 0.12), (0.0, 0.0, 1.72), probe_mat, bevel=0.01)
        skin_mesh_to_bone(probe, arm_obj, "Head")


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
    # Note: Root bone never translates; all locomotion displacement belongs to deterministic 3D simulation.
    add_pose_action(
        arm_obj,
        "idle",
        [
            (1, {"Spine": (0.0, 0.0, 0.0), "Arm_R": (0.0, 0.0, 0.0), "Arm_L": (0.0, 0.0, 0.0), "Ribbon_L": (0.0, 0.0, 0.0), "Ribbon_R": (0.0, 0.0, 0.0)}),
            (18, {"Spine": (0.0, 3.0, 0.0), "Arm_R": (0.0, -4.0, 0.0), "Arm_L": (0.0, 3.0, 0.0), "Ribbon_L": (0.0, 6.0, 3.0), "Ribbon_R": (0.0, 4.0, -3.0)}),
            (36, {"Spine": (0.0, 0.0, 0.0), "Arm_R": (0.0, 0.0, 0.0), "Arm_L": (0.0, 0.0, 0.0), "Ribbon_L": (0.0, 0.0, 0.0), "Ribbon_R": (0.0, 0.0, 0.0)}),
        ],
    )
    add_pose_action(
        arm_obj,
        "run",
        [
            (1, {"Spine": (0.0, 11.0, 0.0), "Leg_L": (0.0, 30.0, 0.0), "Leg_R": (0.0, -30.0, 0.0), "Arm_R": (0.0, -18.0, 0.0), "Arm_L": (0.0, 18.0, 0.0), "Ribbon_L": (0.0, 28.0, 6.0), "Ribbon_R": (0.0, 22.0, -6.0)}),
            (10, {"Spine": (0.0, 13.0, 0.0), "Leg_L": (0.0, -30.0, 0.0), "Leg_R": (0.0, 30.0, 0.0), "Arm_R": (0.0, 18.0, 0.0), "Arm_L": (0.0, -14.0, 0.0), "Ribbon_L": (0.0, 20.0, -4.0), "Ribbon_R": (0.0, 30.0, 4.0)}),
            (20, {"Spine": (0.0, 11.0, 0.0), "Leg_L": (0.0, 30.0, 0.0), "Leg_R": (0.0, -30.0, 0.0), "Arm_R": (0.0, -18.0, 0.0), "Arm_L": (0.0, 18.0, 0.0), "Ribbon_L": (0.0, 28.0, 6.0), "Ribbon_R": (0.0, 22.0, -6.0)}),
        ],
    )
    add_pose_action(
        arm_obj,
        "jump",
        [
            (1, {"Spine": (0.0, -6.0, 0.0), "Leg_L": (0.0, 26.0, 0.0), "Leg_R": (0.0, -16.0, 0.0), "Arm_R": (0.0, -24.0, 0.0), "Ribbon_L": (0.0, 34.0, 5.0), "Ribbon_R": (0.0, 34.0, -5.0)}),
            (16, {"Spine": (0.0, 5.0, 0.0), "Leg_L": (0.0, -12.0, 0.0), "Leg_R": (0.0, 18.0, 0.0), "Arm_R": (0.0, 10.0, 0.0), "Ribbon_L": (0.0, -12.0, 3.0), "Ribbon_R": (0.0, -12.0, -3.0)}),
        ],
    )
    add_pose_action(
        arm_obj,
        "attack",
        [
            (1, {"Spine": (0.0, -10.0, -14.0), "Arm_R": (-18.0, -55.0, -20.0), "Arm_L": (0.0, -12.0, 10.0), "Ribbon_L": (0.0, 12.0, -10.0), "Ribbon_R": (0.0, 12.0, -10.0)}),
            (8, {"Spine": (0.0, 16.0, 18.0), "Arm_R": (16.0, 68.0, 26.0), "Arm_L": (0.0, -18.0, -12.0), "Ribbon_L": (0.0, 30.0, 16.0), "Ribbon_R": (0.0, 26.0, 12.0)}),
            (22, {"Spine": (0.0, 0.0, 0.0), "Arm_R": (0.0, 0.0, 0.0), "Arm_L": (0.0, 0.0, 0.0), "Ribbon_L": (0.0, 0.0, 0.0), "Ribbon_R": (0.0, 0.0, 0.0)}),
        ],
    )
    add_pose_action(
        arm_obj,
        "guard",
        [
            (1, {"Spine": (0.0, -6.0, 12.0), "Arm_L": (12.0, 38.0, -22.0), "Arm_R": (0.0, -26.0, 10.0), "Ribbon_L": (0.0, 8.0, 4.0), "Ribbon_R": (0.0, 6.0, -4.0)}),
            (20, {"Spine": (0.0, -5.0, 12.0), "Arm_L": (12.0, 38.0, -22.0), "Arm_R": (0.0, -26.0, 10.0), "Ribbon_L": (0.0, 11.0, 6.0), "Ribbon_R": (0.0, 9.0, -2.0)}),
            (40, {"Spine": (0.0, -6.0, 12.0), "Arm_L": (12.0, 38.0, -22.0), "Arm_R": (0.0, -26.0, 10.0), "Ribbon_L": (0.0, 8.0, 4.0), "Ribbon_R": (0.0, 6.0, -4.0)}),
        ],
    )


def main():
    args = parse_args()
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
    build_blockout_meshes(arm_obj, reimport_probe=args["reimport_probe"])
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
    print(f"Exported debug hero rig (reimport_probe={args['reimport_probe']}):\n  BLEND: {blend_path}\n  GLB:   {glb_path}")


if __name__ == "__main__":
    main()

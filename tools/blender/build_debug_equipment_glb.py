"""Reproducible Blender 5.3 script to build independent weapon & shield .glb attachments.

Generates editable sources under art_src/models/debug_equipment/ and glTF 2.0 exports under
assets/models/debug_equipment/ for hot-swapping on WeaponSocket and ShieldSocket:
  - debug_sword_v1.glb   : Steel straight sword (purple grip, gold guard, silver blade)
  - debug_sword_v2.glb   : Jagged ivory bone blade (distinct M2 equipment-swap test silhouette)
  - debug_shield_v1.glb  : Crimson & gold-rimmed round buckler shield
  - debug_shield_v2.glb  : Dark-tan stitched leather heater shield with iron rim

Attachment origin convention:
  - Origin (0, 0, 0) sits strictly at the hand grip point.
  - Swords extend forward along +X (blade length ~1.05m).
  - Shields face outward along +X (so holding ShieldSocket forward guards incoming frontal arcs).
"""

import math
import os
import bpy
from mathutils import Euler


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def create_material(name, rgba, roughness=0.75, metallic=0.0):
    mat = bpy.data.materials.new(name=name)
    if mat.node_tree is not None:
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf is not None:
            bsdf.inputs["Base Color"].default_value = rgba
            bsdf.inputs["Roughness"].default_value = roughness
            bsdf.inputs["Metallic"].default_value = metallic
    return mat


def add_box(name, size_xyz, center_xyz, mat, rot_deg=(0.0, 0.0, 0.0)):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=center_xyz)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size_xyz
    obj.rotation_euler = Euler([math.radians(a) for a in rot_deg], "XYZ")
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    return obj


def add_cyl(name, radius, depth, center_xyz, mat, vertices=16, rot_deg=(0.0, 0.0, 0.0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=center_xyz)
    obj = bpy.context.active_object
    obj.name = name
    obj.rotation_euler = Euler([math.radians(a) for a in rot_deg], "XYZ")
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    return obj


def export_asset(name, blend_dir, glb_dir):
    blend_path = os.path.join(blend_dir, f"{name}.blend")
    glb_path = os.path.join(glb_dir, f"{name}.glb")
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    bpy.ops.export_scene.gltf(
        filepath=glb_path,
        export_format="GLB",
        export_yup=True,
        export_animations=False,
    )
    print(f"Exported equipment asset: {glb_path}")


def build_sword_v1(blend_dir, glb_dir):
    clear_scene()
    mat_grip = create_material("SwordV1_Grip", (0.34, 0.16, 0.44, 1.0), roughness=0.85)
    mat_guard = create_material("SwordV1_Guard", (0.86, 0.68, 0.24, 1.0), roughness=0.45, metallic=0.6)
    mat_blade = create_material("SwordV1_Blade", (0.86, 0.90, 0.96, 1.0), roughness=0.35, metallic=0.7)

    add_cyl("Pommel", 0.042, 0.06, (-0.16, 0.0, 0.0), mat_guard, rot_deg=(0.0, 90.0, 0.0))
    add_cyl("Grip", 0.028, 0.22, (-0.04, 0.0, 0.0), mat_grip, rot_deg=(0.0, 90.0, 0.0))
    add_box("Crossguard", (0.055, 0.06, 0.28), (0.09, 0.0, 0.0), mat_guard)
    add_box("BladeBody", (0.84, 0.036, 0.11), (0.52, 0.0, 0.0), mat_blade)
    add_box("BladeTip", (0.18, 0.030, 0.08), (0.98, 0.0, 0.0), mat_blade, rot_deg=(0.0, 45.0, 0.0))
    export_asset("debug_sword_v1", blend_dir, glb_dir)


def build_sword_v2(blend_dir, glb_dir):
    clear_scene()
    mat_wrap = create_material("SwordV2_Wrap", (0.24, 0.14, 0.10, 1.0), roughness=0.90)
    mat_bone = create_material("SwordV2_Bone", (0.90, 0.86, 0.74, 1.0), roughness=0.78)
    mat_accent = create_material("SwordV2_Accent", (0.52, 0.22, 0.18, 1.0), roughness=0.75)

    add_cyl("Grip", 0.032, 0.24, (-0.04, 0.0, 0.0), mat_wrap, rot_deg=(0.0, 90.0, 0.0))
    add_box("BoneGuard", (0.09, 0.09, 0.30), (0.10, 0.0, 0.0), mat_accent)
    add_box("BoneSpine", (0.86, 0.055, 0.16), (0.55, 0.0, 0.02), mat_bone)
    # Distinct serrated dorsal bone teeth for unmistakable swap silhouette.
    add_box("Tooth1", (0.12, 0.045, 0.12), (0.34, 0.0, 0.12), mat_bone, rot_deg=(0.0, 28.0, 0.0))
    add_box("Tooth2", (0.12, 0.045, 0.13), (0.58, 0.0, 0.13), mat_bone, rot_deg=(0.0, 28.0, 0.0))
    add_box("Tooth3", (0.14, 0.040, 0.11), (0.84, 0.0, 0.10), mat_bone, rot_deg=(0.0, 38.0, 0.0))
    export_asset("debug_sword_v2", blend_dir, glb_dir)


def build_shield_v1(blend_dir, glb_dir):
    clear_scene()
    mat_face = create_material("ShieldV1_Face", (0.58, 0.18, 0.14, 1.0), roughness=0.80)
    mat_rim = create_material("ShieldV1_Rim", (0.88, 0.72, 0.28, 1.0), roughness=0.45, metallic=0.6)
    mat_handle = create_material("ShieldV1_Handle", (0.20, 0.14, 0.10, 1.0), roughness=0.90)

    # Round buckler facing +X with grip at origin.
    add_box("Handle", (0.06, 0.04, 0.18), (0.0, 0.0, 0.0), mat_handle)
    add_cyl("ShieldBody", 0.30, 0.05, (0.05, 0.0, 0.0), mat_face, vertices=20, rot_deg=(0.0, 90.0, 0.0))
    add_cyl("ShieldRim", 0.32, 0.036, (0.055, 0.0, 0.0), mat_rim, vertices=20, rot_deg=(0.0, 90.0, 0.0))
    add_cyl("CenterBoss", 0.09, 0.06, (0.08, 0.0, 0.0), mat_rim, vertices=14, rot_deg=(0.0, 90.0, 0.0))
    export_asset("debug_shield_v1", blend_dir, glb_dir)


def build_shield_v2(blend_dir, glb_dir):
    clear_scene()
    mat_leather = create_material("ShieldV2_Leather", (0.48, 0.32, 0.18, 1.0), roughness=0.88)
    mat_iron = create_material("ShieldV2_Iron", (0.55, 0.58, 0.64, 1.0), roughness=0.50, metallic=0.65)
    mat_strap = create_material("ShieldV2_Strap", (0.22, 0.14, 0.09, 1.0), roughness=0.90)

    # Taller kite / heater leather shield facing +X.
    add_box("Handle", (0.06, 0.04, 0.20), (0.0, 0.0, 0.0), mat_strap)
    add_box("UpperPlate", (0.055, 0.44, 0.36), (0.06, 0.0, 0.08), mat_leather)
    add_box("LowerPlate", (0.052, 0.32, 0.30), (0.06, 0.0, -0.18), mat_leather, rot_deg=(45.0, 0.0, 0.0))
    add_box("IronCrossH", (0.070, 0.46, 0.06), (0.07, 0.0, 0.08), mat_iron)
    add_box("IronCrossV", (0.070, 0.07, 0.56), (0.07, 0.0, -0.02), mat_iron)
    export_asset("debug_shield_v2", blend_dir, glb_dir)


def main():
    repo_root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    blend_dir = os.path.join(repo_root, "art_src", "models", "debug_equipment")
    glb_dir = os.path.join(repo_root, "assets", "models", "debug_equipment")
    os.makedirs(blend_dir, exist_ok=True)
    os.makedirs(glb_dir, exist_ok=True)

    build_sword_v1(blend_dir, glb_dir)
    build_sword_v2(blend_dir, glb_dir)
    build_shield_v1(blend_dir, glb_dir)
    build_shield_v2(blend_dir, glb_dir)


if __name__ == "__main__":
    main()

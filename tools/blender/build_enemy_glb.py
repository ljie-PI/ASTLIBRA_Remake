"""Reproducible Blender 5.3 script that builds the two base enemy rigs for ASTLIBRA Revision 2.5D remake.

Generates (both, or one with -- --only skeleton|flier):
  - art_src/models/enemy_skeleton_swordsman/enemy_skeleton_swordsman.blend
  - assets/models/enemy_skeleton_swordsman/enemy_skeleton_swordsman.glb
  - art_src/models/enemy_flier/enemy_flier.blend
  - assets/models/enemy_flier/enemy_flier.glb

Optional CLI flags after '--':
  --only skeleton|flier   Build only one asset (default: both).
  --previews              Render contact-sheet previews into docs/art/models/.
  --anim-strips           Render pose strips of every action into videos/_ref_enemy/ (self-check aid).
  --samples N             Cycles CPU samples for preview renders (default 48).

Conventions (same as tools/blender/build_debug_hero_glb.py):
  - Scene FPS = 60.
  - Character faces +X, up is +Z, anatomical right is -Y (Blender) -> +Z (Godot).
  - enemy_skeleton_swordsman origin = foot-sole center on Z = 0.
  - enemy_flier origin = lowest point of the body (belly bottom), center of belly.
  - Named bones: Root, WeaponSocket (child of Hand_R, tail straight up).
  - Root bone never translates; actions live on NLA tracks.
  - Materials: Principled BSDF Base Color only (roughness ~0.8), prefixed Skeleton_ / Flier_.
"""

import hashlib
import math
import os
import struct
import sys

import bpy
from mathutils import Euler, Matrix, Vector

FPS = 60
SMOOTH_ANGLE_DEG = 38.0


# ---------------------------------------------------------------------------
# CLI / scene helpers
# ---------------------------------------------------------------------------

def parse_args():
    argv = sys.argv
    extra = argv[argv.index("--") + 1 :] if "--" in argv else []
    args = {"only": None, "previews": False, "anim_strips": False, "samples": 48}
    i = 0
    while i < len(extra):
        a = extra[i]
        if a == "--only" and i + 1 < len(extra):
            args["only"] = extra[i + 1].lower()
            i += 1
        elif a == "--previews":
            args["previews"] = True
        elif a == "--anim-strips":
            args["anim_strips"] = True
        elif a == "--samples" and i + 1 < len(extra):
            args["samples"] = int(extra[i + 1])
            i += 1
        i += 1
    return args


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def create_material(name, rgba, roughness=0.8):
    mat = bpy.data.materials.new(name=name)
    if mat.node_tree is None:
        mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf is not None:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = 0.0
    mat.diffuse_color = rgba
    return mat


def build_materials(palette):
    return {name: create_material(name, rgba, rough) for name, (rgba, rough) in palette.items()}


# ---------------------------------------------------------------------------
# Geometry helpers
# ---------------------------------------------------------------------------

def _activate(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def apply_modifier(obj, mod_name):
    _activate(obj)
    bpy.ops.object.modifier_apply(modifier=mod_name)


def apply_transforms(obj, location=False, rotation=True, scale=True):
    _activate(obj)
    bpy.ops.object.transform_apply(location=location, rotation=rotation, scale=scale)


def add_box(name, size, center, mat, rot_deg=(0.0, 0.0, 0.0), bevel=0.0, bevel_segments=1):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=center)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    obj.rotation_euler = Euler([math.radians(a) for a in rot_deg], "XYZ")
    apply_transforms(obj)
    if bevel > 0.0:
        mod = obj.modifiers.new(name="Bevel", type="BEVEL")
        mod.width = bevel
        mod.segments = bevel_segments
        apply_modifier(obj, mod.name)
    obj.data.materials.append(mat)
    return obj


def add_sphere(name, radii, center, mat, segments=12, rings=8):
    """Deterministic UV sphere. (bpy.ops.mesh.primitive_uv_sphere_add produces a run-varying
    polygon loop order in Blender 5.3, which would make exported GLBs non byte-reproducible.)"""
    rx, ry, rz = radii
    cx, cy, cz = center
    verts = [(cx, cy, cz + rz)]
    for r in range(1, rings):
        theta = math.pi * r / rings
        st, ct = math.sin(theta), math.cos(theta)
        for s in range(segments):
            phi = 2.0 * math.pi * s / segments
            verts.append((cx + rx * st * math.cos(phi), cy + ry * st * math.sin(phi), cz + rz * ct))
    verts.append((cx, cy, cz - rz))
    bottom = len(verts) - 1
    faces = []
    for s in range(segments):
        faces.append((0, 1 + s, 1 + (s + 1) % segments))
    for r in range(rings - 2):
        a = 1 + r * segments
        b = a + segments
        for s in range(segments):
            s1 = (s + 1) % segments
            faces.append((a + s, b + s, b + s1, a + s1))
    a = 1 + (rings - 2) * segments
    for s in range(segments):
        s1 = (s + 1) % segments
        faces.append((bottom, a + s1, a + s))
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def add_cyl_between(name, p0, p1, r0, r1, mat, vertices=10):
    """Cylinder / tapered cone from p0 (radius r0) to p1 (radius r1)."""
    p0 = Vector(p0)
    p1 = Vector(p1)
    d = p1 - p0
    bpy.ops.mesh.primitive_cone_add(
        vertices=vertices, radius1=r0, radius2=r1, depth=d.length, location=(p0 + p1) * 0.5
    )
    obj = bpy.context.active_object
    obj.name = name
    obj.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    apply_transforms(obj)
    obj.data.materials.append(mat)
    return obj


def add_torus_ring(name, rx, ry, r_tube, center, mat, tilt_deg=0.0, major_seg=14, minor_seg=6):
    """Elliptical rib ring in the XY plane with tube radius ~r_tube."""
    mean_r = (rx + ry) * 0.5
    minor = r_tube / mean_r
    bpy.ops.mesh.primitive_torus_add(
        major_radius=1.0, minor_radius=minor, major_segments=major_seg, minor_segments=minor_seg, location=center
    )
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = (rx, ry, mean_r)
    obj.rotation_euler = Euler((0.0, math.radians(tilt_deg), 0.0), "XYZ")
    apply_transforms(obj)
    obj.data.materials.append(mat)
    return obj


def join_meshes(objects, final_name):
    """Deterministic join: concatenates vertices / polygons / material indices in the exact order
    given (bpy.ops.object.join is not order-stable across runs, which breaks byte-reproducible GLBs)."""
    base = objects[0]
    base_mw = base.matrix_world.copy()
    inv = base_mw.inverted()
    verts = []
    faces = []
    face_mats = []
    mat_list = []
    for obj in objects:
        me = obj.data
        mw = inv @ obj.matrix_world
        offset = len(verts)
        for v in me.vertices:
            co = mw @ v.co
            verts.append((co.x, co.y, co.z))
        slot_map = []
        for m in me.materials:
            if m not in mat_list:
                mat_list.append(m)
            slot_map.append(mat_list.index(m))
        for p in me.polygons:
            faces.append([offset + i for i in p.vertices])
            face_mats.append(slot_map[p.material_index] if slot_map else 0)
    old_meshes = [o.data for o in objects]
    new_me = bpy.data.meshes.new(final_name)
    new_me.from_pydata(verts, [], faces)
    new_me.update()
    for m in mat_list:
        new_me.materials.append(m)
    for p, mi in zip(new_me.polygons, face_mats):
        p.material_index = mi
    base.name = final_name
    base.data = new_me
    for obj in objects[1:]:
        bpy.data.objects.remove(obj, do_unlink=True)
    for me in old_meshes:
        if me.users == 0:
            bpy.data.meshes.remove(me)
    return base


def recalc_normals_outward(obj):
    """Deterministic outward-normal guarantee: flip all faces when a closed shell has negative
    signed volume (all primitives are built with consistent winding, so one global flip suffices)."""
    me = obj.data
    me.calc_loop_triangles()
    vol = 0.0
    for tri in me.loop_triangles:
        a = me.vertices[tri.vertices[0]].co
        b = me.vertices[tri.vertices[1]].co
        c = me.vertices[tri.vertices[2]].co
        vol += a.dot(b.cross(c))
    if vol < 0.0:
        me.flip_normals()
        print("flipped inward-facing mesh:", obj.name)


def finalize_shading(obj, angle_deg=SMOOTH_ANGLE_DEG):
    me = obj.data
    for poly in me.polygons:
        poly.use_smooth = True
    try:
        me.set_sharp_from_angle(angle=math.radians(angle_deg))
    except Exception as exc:  # pragma: no cover - older API fallback
        print("set_sharp_from_angle unavailable:", exc)


def skin_to_bone(obj, arm_obj, bone_name):
    recalc_normals_outward(obj)
    vg = obj.vertex_groups.new(name=bone_name)
    vg.add([v.index for v in obj.data.vertices], 1.0, "REPLACE")
    mod = obj.modifiers.new(name="Armature", type="ARMATURE")
    mod.object = arm_obj
    obj.parent = arm_obj
    finalize_shading(obj)


# ---------------------------------------------------------------------------
# Armature helpers
# ---------------------------------------------------------------------------

def new_armature(arm_name, data_name, bones):
    """bones: list of (name, head, tail, parent_name_or_None)."""
    arm_data = bpy.data.armatures.new(data_name)
    arm_obj = bpy.data.objects.new(arm_name, arm_data)
    bpy.context.collection.objects.link(arm_obj)
    _activate(arm_obj)
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_data.edit_bones
    for name, head, tail, parent in bones:
        b = eb.new(name)
        b.head = Vector(head)
        b.tail = Vector(tail)
        b.roll = 0.0
        if parent is not None:
            b.parent = eb[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


def reset_pose(arm_obj):
    for pb in arm_obj.pose.bones:
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
        pb.location = Vector((0.0, 0.0, 0.0))
        pb.scale = Vector((1.0, 1.0, 1.0))


def aim(dx, dy, dz, twist=0.0):
    """Pose spec: point the bone's axis along (dx, dy, dz) in armature space (shortest arc)."""
    return {"kind": "aim", "dir": (dx, dy, dz), "twist": twist}


def blade(dx, dy, dz, twist=0.0):
    """Pose spec (sword hand only): orient the hand so the rest +Z blade axis points along dir.

    The hand delta is solved against the accumulated parent chain, so the blade direction is
    exact in armature space no matter how spine / upper arm / forearm are posed.
    """
    return {"kind": "blade", "dir": (dx, dy, dz), "twist": twist}


def apply_pose_dict(arm_obj, pose):
    """Apply a pose dict. Values are either (rx, ry, rz) Euler degrees in armature axes
    (X=roll, Y=pitch: + tips a vertical bone toward +X, Z=yaw: + turns toward +Y), or
    aim()/blade() specs for direct limb / sword-blade direction control."""
    reset_pose(arm_obj)
    if "Root" in pose:
        raise ValueError("Root must never be posed")
    acc = {}
    for b in arm_obj.data.bones:
        name = b.name
        spec = pose.get(name)
        parent_acc = acc[b.parent.name] if b.parent else Matrix.Identity(3)
        rest = b.matrix_local.to_3x3()
        if isinstance(spec, dict) and spec.get("kind") == "blade":
            dt = Vector(spec["dir"]).normalized()
            r_want = Vector((0.0, 0.0, 1.0)).rotation_difference(dt).to_matrix()
            tw = spec.get("twist", 0.0)
            if tw:
                r_want = Matrix.Rotation(math.radians(tw), 3, dt) @ r_want
            rot = parent_acc.inverted() @ r_want
        elif isinstance(spec, dict) and spec.get("kind") == "aim":
            d0 = (b.tail_local - b.head_local).normalized()
            dt = Vector(spec["dir"]).normalized()
            rot = d0.rotation_difference(dt).to_matrix()
            tw = spec.get("twist", 0.0)
            if tw:
                rot = Matrix.Rotation(math.radians(tw), 3, dt) @ rot
        elif spec is not None:
            rx, ry, rz = spec
            rot = Euler((math.radians(rx), math.radians(ry), math.radians(rz)), "XYZ").to_matrix()
        else:
            rot = Matrix.Identity(3)
        arm_obj.pose.bones[name].rotation_euler = (rest.inverted() @ rot @ rest).to_euler("XYZ")
        acc[name] = parent_acc @ rot


def action_fcurves(action):
    try:
        fcs = list(action.fcurves)
        if fcs:
            return fcs
    except Exception:
        pass
    out = []
    for layer in getattr(action, "layers", []):
        for strip in layer.strips:
            for cb in getattr(strip, "channelbags", []):
                out.extend(cb.fcurves)
    return out


def add_pose_action(arm_obj, action_name, keyframes):
    """Create a named action from (frame, pose_dict) keys and push it to its own NLA track.

    Every bone used anywhere in the action is keyed on every key frame; Root location is
    keyed at (0, 0, 0) on every key frame so the zero-displacement contract is explicit.
    """
    action = bpy.data.actions.new(name=action_name)
    action.use_fake_user = True
    if arm_obj.animation_data is None:
        arm_obj.animation_data_create()
    arm_obj.animation_data.action = action

    _activate(arm_obj)
    reset_pose(arm_obj)
    bones_used = sorted({b for _, pose in keyframes for b in pose.keys()})
    root_pb = arm_obj.pose.bones["Root"]

    bpy.ops.object.mode_set(mode="POSE")
    max_frame = 1
    for frame, pose in keyframes:
        max_frame = max(max_frame, frame)
        bpy.context.scene.frame_set(frame)
        apply_pose_dict(arm_obj, {b: pose.get(b, (0.0, 0.0, 0.0)) for b in bones_used})
        for bone_name in bones_used:
            arm_obj.pose.bones[bone_name].keyframe_insert(data_path="rotation_euler", frame=frame)
        root_pb.location = Vector((0.0, 0.0, 0.0))
        root_pb.keyframe_insert(data_path="location", frame=frame)
    bpy.ops.object.mode_set(mode="OBJECT")

    track = arm_obj.animation_data.nla_tracks.new()
    track.name = action_name
    strip = track.strips.new(name=action_name, start=1, action=action)
    strip.frame_start = 1
    strip.frame_end = max_frame
    arm_obj.animation_data.action = None
    reset_pose(arm_obj)
    bpy.context.scene.frame_set(1)
    return action, max_frame


# ---------------------------------------------------------------------------
# enemy_skeleton_swordsman
# ---------------------------------------------------------------------------

SKELETON_PALETTE = {
    "Skeleton_Bone": ((0.80, 0.77, 0.70, 1.0), 0.80),
    "Skeleton_Cavity": ((0.032, 0.032, 0.042, 1.0), 0.90),
    "Skeleton_Rust": ((0.17, 0.085, 0.06, 1.0), 0.85),
    "Skeleton_Steel": ((0.40, 0.45, 0.54, 1.0), 0.80),
    "Skeleton_Iron": ((0.12, 0.11, 0.12, 1.0), 0.80),
}

SKELETON_BONES = [
    ("Root", (0.0, 0.0, 0.0), (0.0, 0.0, 0.18), None),
    ("Pelvis", (0.0, 0.0, 0.86), (0.0, 0.0, 0.98), "Root"),
    ("Spine", (0.0, 0.0, 0.98), (0.0, 0.0, 1.36), "Pelvis"),
    ("Head", (0.0, 0.0, 1.36), (0.0, 0.0, 1.62), "Spine"),
    # Right weapon arm (-Y in Blender -> +Z in Godot).
    ("Arm_R", (0.0, -0.195, 1.315), (0.035, -0.245, 1.045), "Spine"),
    ("Forearm_R", (0.035, -0.245, 1.045), (0.165, -0.235, 0.845), "Arm_R"),
    ("Hand_R", (0.165, -0.235, 0.845), (0.215, -0.235, 0.735), "Forearm_R"),
    # Grip head, tail straight up (+Z Blender -> +Y Godot).
    ("WeaponSocket", (0.205, -0.235, 0.765), (0.205, -0.235, 0.925), "Hand_R"),
    # Left arm (+Y in Blender -> -Z in Godot).
    ("Arm_L", (0.0, 0.195, 1.315), (0.02, 0.255, 1.045), "Spine"),
    ("Forearm_L", (0.02, 0.255, 1.045), (0.12, 0.24, 0.845), "Arm_L"),
    ("Hand_L", (0.12, 0.24, 0.845), (0.165, 0.24, 0.735), "Forearm_L"),
    # Legs (Left +Y Blender / -Z Godot; Right -Y Blender / +Z Godot).
    ("Leg_R", (0.0, -0.105, 0.86), (0.02, -0.105, 0.47), "Pelvis"),
    ("Shin_R", (0.02, -0.105, 0.47), (0.0, -0.105, 0.07), "Leg_R"),
    ("Foot_R", (0.0, -0.105, 0.07), (0.15, -0.105, 0.02), "Shin_R"),
    ("Leg_L", (0.0, 0.105, 0.86), (0.02, 0.105, 0.47), "Pelvis"),
    ("Shin_L", (0.02, 0.105, 0.47), (0.0, 0.105, 0.07), "Leg_L"),
    ("Foot_L", (0.0, 0.105, 0.07), (0.15, 0.105, 0.02), "Shin_L"),
]


def build_skeleton_armature():
    return new_armature("EnemySkeletonRig", "EnemySkeletonRigData", SKELETON_BONES)


def build_skeleton_meshes(arm_obj, M):
    bone = M["Skeleton_Bone"]
    cavity = M["Skeleton_Cavity"]
    rust = M["Skeleton_Rust"]
    steel = M["Skeleton_Steel"]
    iron = M["Skeleton_Iron"]

    # ---- Pelvis (+ belt & tattered cloth flaps) ---------------------------
    parts = [
        add_box("P_HipBlock", (0.125, 0.235, 0.085), (-0.005, 0.0, 0.885), bone, bevel=0.02, bevel_segments=2),
        add_sphere("P_HipSocketR", (0.055, 0.05, 0.055), (0.0, -0.105, 0.865), bone, 10, 6),
        add_sphere("P_HipSocketL", (0.055, 0.05, 0.055), (0.0, 0.105, 0.865), bone, 10, 6),
        add_sphere("P_WaistKnob", (0.05, 0.06, 0.045), (0.0, 0.0, 0.975), bone, 10, 6),
        add_box("P_Belt", (0.15, 0.27, 0.05), (0.0, 0.0, 0.935), rust, bevel=0.012),
        add_box("P_ClothFront", (0.018, 0.105, 0.23), (0.072, -0.005, 0.80), rust, rot_deg=(0.0, 5.0, 0.0), bevel=0.007),
        add_box("P_ClothBack", (0.018, 0.115, 0.26), (-0.072, 0.0, 0.785), rust, rot_deg=(0.0, -6.0, 0.0), bevel=0.007),
        add_box("P_Buckle", (0.03, 0.055, 0.045), (0.082, 0.0, 0.935), iron, bevel=0.008),
    ]
    skin_to_bone(join_meshes(parts, "Skel_Pelvis"), arm_obj, "Pelvis")

    # ---- Spine: vertebral column, dorsal spines, ribcage, sternum, scapulae, collar, neck ----
    parts = [
        add_cyl_between("S_Column", (-0.012, 0.0, 0.98), (-0.012, 0.0, 1.36), 0.03, 0.028, bone, 10),
        add_cyl_between("S_Neck", (-0.008, 0.0, 1.36), (0.008, 0.0, 1.45), 0.024, 0.024, bone, 10),
        add_sphere("S_NeckKnob", (0.036, 0.034, 0.03), (0.0, 0.0, 1.405), bone, 10, 6),
    ]
    # Vertebrae knobs + dorsal spinous processes (spiky back silhouette echoing the bone-armoured reference).
    for z in (1.0, 1.07, 1.14, 1.21, 1.28, 1.34):
        parts.append(add_sphere("S_Vertebra", (0.042, 0.046, 0.026), (-0.012, 0.0, z), bone, 10, 6))
        parts.append(add_cyl_between("S_SpineSpike", (-0.045, 0.0, z), (-0.098, 0.0, z + 0.032), 0.014, 0.002, bone, 6))
    # Six rib rings + sternum.
    rib_specs = [
        (1.06, 0.102, 0.130),
        (1.125, 0.124, 0.158),
        (1.19, 0.134, 0.172),
        (1.255, 0.130, 0.166),
        (1.32, 0.112, 0.144),
    ]
    for z, rx, ry in rib_specs:
        parts.append(add_torus_ring("S_Rib", rx, ry, 0.012, (0.012, 0.0, z), bone, tilt_deg=8.0))
    parts.append(add_box("S_Sternum", (0.032, 0.06, 0.235), (0.133, 0.0, 1.195), bone, bevel=0.012))
    # Scapulae + collarbones + shoulder balls.
    for sy in (-1.0, 1.0):
        parts.append(add_box("S_Scapula", (0.03, 0.09, 0.125), (-0.088, sy * 0.105, 1.27), bone, rot_deg=(0.0, 10.0, 0.0), bevel=0.01))
        parts.append(add_cyl_between("S_Clavicle", (0.06, sy * 0.025, 1.345), (0.0, sy * 0.185, 1.325), 0.017, 0.017, bone, 8))
        parts.append(add_sphere("S_ShoulderBall", (0.05, 0.046, 0.046), (0.0, sy * 0.195, 1.315), bone, 10, 6))
    skin_to_bone(join_meshes(parts, "Skel_Spine"), arm_obj, "Spine")

    # ---- Head: cranium (top at Z=1.62), face, brow, dark sockets, nasal cavity, jaw, teeth ----
    parts = [
        add_sphere("HD_Cranium", (0.105, 0.092, 0.10), (0.0, 0.0, 1.52), bone, 14, 9),
        add_box("HD_Face", (0.075, 0.118, 0.082), (0.082, 0.0, 1.474), bone, bevel=0.02, bevel_segments=2),
        add_box("HD_Brow", (0.032, 0.162, 0.03), (0.086, 0.0, 1.553), bone, bevel=0.008),
        add_box("HD_CheekR", (0.052, 0.022, 0.022), (0.082, -0.062, 1.478), bone, bevel=0.005),
        add_box("HD_CheekL", (0.052, 0.022, 0.022), (0.082, 0.062, 1.478), bone, bevel=0.005),
        add_sphere("HD_SocketR", (0.021, 0.028, 0.03), (0.104, -0.040, 1.514), cavity, 10, 6),
        add_sphere("HD_SocketL", (0.021, 0.028, 0.03), (0.104, 0.040, 1.514), cavity, 10, 6),
        add_box("HD_Nasal", (0.022, 0.024, 0.042), (0.112, 0.0, 1.462), cavity, bevel=0.004),
        add_box("HD_Teeth", (0.022, 0.098, 0.02), (0.10, 0.0, 1.426), bone, bevel=0.004),
        add_box("HD_MouthGap", (0.016, 0.086, 0.008), (0.094, 0.0, 1.414), cavity),
        add_box("HD_Jaw", (0.032, 0.102, 0.034), (0.095, 0.0, 1.395), bone, bevel=0.008),
        add_box("HD_JawR", (0.088, 0.024, 0.034), (0.055, -0.052, 1.412), bone, bevel=0.006),
        add_box("HD_JawL", (0.088, 0.024, 0.034), (0.055, 0.052, 1.412), bone, bevel=0.006),
        add_sphere("HD_NeckBall", (0.04, 0.038, 0.036), (0.0, 0.0, 1.375), bone, 10, 6),
    ]
    skin_to_bone(join_meshes(parts, "Skel_Head"), arm_obj, "Head")

    # ---- Arms ----
    for side, sgn, tag in ((-1.0, -1.0, "R"), (1.0, 1.0, "L")):
        y = sgn * 0.195
        elbow = (0.035 if sgn < 0 else 0.02, sgn * 0.245 if sgn < 0 else sgn * 0.255, 1.045)
        wrist = (0.165 if sgn < 0 else 0.12, sgn * 0.235 if sgn < 0 else sgn * 0.24, 0.845)
        parts = [
            add_sphere("A_ShoulderCap", (0.046, 0.042, 0.042), (0.0, y, 1.31), bone, 10, 6),
            add_cyl_between("A_Humerus", (0.0, y, 1.305), (elbow[0], elbow[1], elbow[2] + 0.01), 0.027, 0.023, bone, 10),
            add_sphere("A_Elbow", (0.038, 0.036, 0.038), elbow, bone, 10, 6),
        ]
        skin_to_bone(join_meshes(parts, "Skel_Arm_" + tag), arm_obj, "Arm_" + tag)

        parts = [
            add_cyl_between("F_Ulna", elbow, wrist, 0.023, 0.02, bone, 10),
            add_cyl_between("F_Radius", (elbow[0] + 0.012, elbow[1] - sgn * 0.02, elbow[2] - 0.02),
                            (wrist[0] + 0.008, wrist[1] - sgn * 0.02, wrist[2] + 0.02), 0.013, 0.012, bone, 8),
            add_sphere("F_Wrist", (0.029, 0.027, 0.029), wrist, bone, 10, 6),
        ]
        skin_to_bone(join_meshes(parts, "Skel_Forearm_" + tag), arm_obj, "Forearm_" + tag)

    # Right hand: fist closed around the vertical sword grip.
    parts = [
        add_box("HR_Palm", (0.062, 0.048, 0.08), (0.192, -0.243, 0.792), bone, rot_deg=(0.0, 38.0, 0.0), bevel=0.014),
        add_cyl_between("HR_Finger1", (0.16, -0.262, 0.792), (0.245, -0.262, 0.792), 0.014, 0.014, bone, 8),
        add_cyl_between("HR_Finger2", (0.16, -0.264, 0.766), (0.245, -0.264, 0.766), 0.014, 0.014, bone, 8),
        add_cyl_between("HR_Finger3", (0.16, -0.262, 0.740), (0.245, -0.262, 0.740), 0.013, 0.013, bone, 8),
        add_cyl_between("HR_Thumb", (0.19, -0.213, 0.802), (0.222, -0.226, 0.752), 0.015, 0.012, bone, 8),
    ]
    skin_to_bone(join_meshes(parts, "Skel_Hand_R"), arm_obj, "Hand_R")

    # Left hand: open claw hanging down.
    parts = [
        add_box("HL_Palm", (0.056, 0.03, 0.07), (0.135, 0.24, 0.798), bone, rot_deg=(0.0, 38.0, 0.0), bevel=0.012),
        add_box("HL_Finger1", (0.085, 0.017, 0.02), (0.18, 0.24, 0.722), bone, rot_deg=(0.0, 58.0, 0.0), bevel=0.005),
        add_box("HL_Finger2", (0.085, 0.017, 0.02), (0.168, 0.254, 0.716), bone, rot_deg=(0.0, 62.0, -8.0), bevel=0.005),
        add_box("HL_Finger3", (0.08, 0.016, 0.02), (0.168, 0.226, 0.716), bone, rot_deg=(0.0, 62.0, 8.0), bevel=0.005),
        add_box("HL_Thumb", (0.06, 0.018, 0.02), (0.135, 0.214, 0.762), bone, rot_deg=(0.0, 30.0, -25.0), bevel=0.005),
    ]
    skin_to_bone(join_meshes(parts, "Skel_Hand_L"), arm_obj, "Hand_L")

    # ---- Short sword skinned to WeaponSocket (grip center = socket head, blade rises along +Z) ----
    gx, gy = 0.205, -0.235
    parts = [
        add_cyl_between("SW_Grip", (gx, gy, 0.655), (gx, gy, 0.848), 0.017, 0.017, rust, 10),
        add_sphere("SW_Pommel", (0.027, 0.027, 0.027), (gx, gy, 0.645), iron, 10, 6),
        add_box("SW_Guard", (0.04, 0.175, 0.03), (gx, gy, 0.858), iron, bevel=0.007),
        add_box("SW_Blade", (0.017, 0.062, 0.30), (gx, gy, 1.02), steel, bevel=0.005),
    ]
    # Tapered tip (4-sided pyramid).
    bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=1.0, radius2=0.0, depth=1.0, location=(gx, gy, 1.21))
    tip = bpy.context.active_object
    tip.name = "SW_Tip"
    tip.rotation_euler = Euler((0.0, 0.0, math.radians(45.0)), "XYZ")
    tip.scale = (0.0156, 0.0438, 0.08)
    apply_transforms(tip)
    tip.data.materials.append(steel)
    parts.append(tip)
    skin_to_bone(join_meshes(parts, "Skel_Sword"), arm_obj, "WeaponSocket")

    # ---- Legs ----
    for sgn, tag in ((-1.0, "R"), (1.0, "L")):
        y = sgn * 0.105
        parts = [
            add_sphere("L_HipBall", (0.048, 0.046, 0.048), (0.0, y, 0.858), bone, 10, 6),
            add_cyl_between("L_Femur", (0.0, y, 0.85), (0.02, y, 0.48), 0.03, 0.025, bone, 10),
            add_sphere("L_Knee", (0.04, 0.038, 0.04), (0.02, y, 0.47), bone, 10, 6),
        ]
        skin_to_bone(join_meshes(parts, "Skel_Leg_" + tag), arm_obj, "Leg_" + tag)

        parts = [
            add_cyl_between("S_Tibia", (0.02, y, 0.46), (0.0, y, 0.085), 0.026, 0.021, bone, 10),
            add_cyl_between("S_Fibula", (0.02, y - sgn * 0.024, 0.44), (0.0, y - sgn * 0.022, 0.10), 0.012, 0.011, bone, 8),
            add_sphere("S_Ankle", (0.031, 0.03, 0.03), (0.0, y, 0.072), bone, 10, 6),
        ]
        skin_to_bone(join_meshes(parts, "Skel_Shin_" + tag), arm_obj, "Shin_" + tag)

        parts = [
            add_box("F_Tarsus", (0.105, 0.078, 0.064), (0.032, y, 0.032), bone, bevel=0.012),
            add_sphere("F_Heel", (0.034, 0.032, 0.032), (-0.032, y, 0.045), bone, 10, 6),
            add_box("F_ToeMid", (0.08, 0.022, 0.032), (0.125, y, 0.016), bone, bevel=0.006),
            add_box("F_ToeR", (0.072, 0.02, 0.03), (0.118, y - 0.03, 0.015), bone, rot_deg=(0.0, 0.0, 12.0), bevel=0.006),
            add_box("F_ToeL", (0.072, 0.02, 0.03), (0.118, y + 0.03, 0.015), bone, rot_deg=(0.0, 0.0, -12.0), bevel=0.006),
        ]
        skin_to_bone(join_meshes(parts, "Skel_Foot_" + tag), arm_obj, "Foot_" + tag)


def skeleton_animations():
    e_idle = blade(0.32, -0.10, 0.94)
    idle = [
        (1, {"Spine": (0, 3, 0), "Head": (0, -2, 0), "Arm_R": (-4, -8, 0), "Forearm_R": (0, -12, 0),
             "Hand_R": e_idle, "Arm_L": (4, 4, 0), "Forearm_L": (0, -8, 0)}),
        (16, {"Spine": (1, 5, 2), "Head": (0, 1, 3), "Arm_R": (-6, -11, 2), "Forearm_R": (0, -15, 0),
              "Hand_R": blade(0.27, -0.10, 0.955), "Arm_L": (6, 7, -2), "Forearm_L": (0, -11, 0)}),
        (31, {"Spine": (0, 2, 0), "Head": (0, -3, -1), "Arm_R": (-3, -7, -1), "Forearm_R": (0, -11, 0),
              "Hand_R": blade(0.35, -0.11, 0.93), "Arm_L": (3, 3, 1), "Forearm_L": (0, -7, 0)}),
        (46, {"Spine": (-1, 5, -2), "Head": (0, 1, -2), "Arm_R": (-6, -11, -2), "Forearm_R": (0, -15, 0),
              "Hand_R": blade(0.29, -0.09, 0.95), "Arm_L": (6, 7, 2), "Forearm_L": (0, -11, 0)}),
    ]
    idle.append((61, idle[0][1]))

    walk_f1 = {
        "Pelvis": (0, 2, 5), "Spine": (0, 5, -6), "Head": (0, -3, 1),
        "Leg_R": (0, -26, 0), "Shin_R": (0, 8, 0), "Foot_R": (0, 14, 0),
        "Leg_L": (0, 24, 0), "Shin_L": (0, 24, 0), "Foot_L": (0, -18, 0),
        "Arm_R": (-3, 4, 0), "Forearm_R": (0, -16, 0), "Hand_R": blade(0.36, -0.08, 0.93),
        "Arm_L": (3, -22, 0), "Forearm_L": (0, -14, 0),
    }
    walk = [
        (1, walk_f1),
        (13, {
            "Pelvis": (0, 1, 0), "Spine": (0, 4, 0), "Head": (0, -2, 0),
            "Leg_R": (0, 2, 0), "Shin_R": (0, 5, 0), "Foot_R": (0, -2, 0),
            "Leg_L": (0, -8, 0), "Shin_L": (0, 44, 0), "Foot_L": (0, -16, 0),
            "Arm_R": (-3, -2, 0), "Forearm_R": (0, -12, 0), "Hand_R": blade(0.30, -0.10, 0.95),
            "Arm_L": (3, -4, 0), "Forearm_L": (0, -10, 0),
        }),
        (25, {
            "Pelvis": (0, 2, -5), "Spine": (0, 5, 6), "Head": (0, -3, -1),
            "Leg_L": (0, -26, 0), "Shin_L": (0, 8, 0), "Foot_L": (0, 14, 0),
            "Leg_R": (0, 24, 0), "Shin_R": (0, 24, 0), "Foot_R": (0, -18, 0),
            "Arm_L": (3, 20, 0), "Forearm_L": (0, -10, 0),
            "Arm_R": (-3, -10, 0), "Forearm_R": (0, -22, 0), "Hand_R": blade(0.30, -0.12, 0.94),
        }),
        (37, {
            "Pelvis": (0, 1, 0), "Spine": (0, 4, 0), "Head": (0, -2, 0),
            "Leg_L": (0, 2, 0), "Shin_L": (0, 5, 0), "Foot_L": (0, -2, 0),
            "Leg_R": (0, -8, 0), "Shin_R": (0, 44, 0), "Foot_R": (0, -16, 0),
            "Arm_L": (3, 2, 0), "Forearm_L": (0, -8, 0),
            "Arm_R": (-3, -2, 0), "Forearm_R": (0, -12, 0), "Hand_R": blade(0.33, -0.08, 0.94),
        }),
        (49, walk_f1),
    ]

    atk_f1 = {
        "Spine": (0, 4, -8), "Head": (0, -2, 5), "Pelvis": (0, 0, -3),
        "Arm_R": (-8, -16, -4), "Forearm_R": (0, -30, 0), "Hand_R": blade(0.42, -0.10, 0.90),
        "Arm_L": (8, -14, 4), "Forearm_L": (0, -34, 0),
        "Leg_R": (0, -10, 0), "Shin_R": (0, 10, 0), "Foot_R": (0, 0, 0),
        "Leg_L": (0, 10, 0), "Shin_L": (0, 6, 0), "Foot_L": (0, -6, 0),
    }
    attack = [
        (1, atk_f1),
        # Windup: torso twists back-right, sword arm raised high behind the head, blade up-back.
        (9, {
            "Spine": (0, -6, -24), "Head": (0, 2, 20), "Pelvis": (0, -2, -8),
            "Arm_R": aim(-0.30, -0.72, 0.62), "Forearm_R": aim(-0.10, -0.42, 0.90),
            "Hand_R": blade(-0.42, -0.10, 0.90),
            "Arm_L": aim(0.55, 0.50, -0.62), "Forearm_L": aim(0.78, 0.30, -0.50),
            "Leg_R": (0, -14, 0), "Shin_R": (0, 14, 0), "Foot_R": (0, 2, 0),
            "Leg_L": (0, 14, 0), "Shin_L": (0, 8, 0), "Foot_L": (0, -8, 0),
        }),
        # Strike: torso whips forward-left, sword arm slashes down through the front.
        (15, {
            "Spine": (0, 18, 22), "Head": (0, -8, -16), "Pelvis": (0, 3, 8),
            "Arm_R": aim(0.72, -0.42, -0.55), "Forearm_R": aim(0.85, -0.28, -0.45),
            "Hand_R": blade(0.72, -0.12, -0.68),
            "Arm_L": aim(-0.25, 0.65, -0.72), "Forearm_L": aim(-0.05, 0.60, -0.80),
            "Leg_R": (0, -24, 0), "Shin_R": (0, 18, 0), "Foot_R": (0, 8, 0),
            "Leg_L": (0, 18, 0), "Shin_L": (0, 10, 0), "Foot_L": (0, -10, 0),
        }),
        # Follow-through: blade low in front, torso bent into the swing.
        (21, {
            "Spine": (0, 25, 24), "Head": (0, -6, -18), "Pelvis": (0, 4, 10),
            "Arm_R": aim(0.55, -0.35, -0.76), "Forearm_R": aim(0.72, -0.22, -0.66),
            "Hand_R": blade(0.50, -0.30, -0.81),
            "Arm_L": aim(-0.35, 0.62, -0.70), "Forearm_L": aim(-0.15, 0.55, -0.82),
            "Leg_R": (0, -26, 0), "Shin_R": (0, 20, 0), "Foot_R": (0, 10, 0),
            "Leg_L": (0, 20, 0), "Shin_L": (0, 12, 0), "Foot_L": (0, -12, 0),
        }),
        (37, atk_f1),
    ]

    hit_f1 = {"Spine": (0, 4, 0), "Head": (0, -2, 0), "Arm_R": (-4, -8, 0), "Forearm_R": (0, -12, 0),
              "Hand_R": blade(0.32, -0.10, 0.94), "Arm_L": (4, 4, 0), "Forearm_L": (0, -8, 0)}
    hit = [
        (1, hit_f1),
        # Recoil: torso and head snap back, sword arm and free arm fling up-out, legs stagger.
        (5, {
            "Spine": (0, -18, -10), "Head": (0, -16, -8), "Pelvis": (0, -5, -5),
            "Arm_R": (-16, 16, -8), "Forearm_R": (0, -26, 0), "Hand_R": blade(-0.22, -0.42, 0.88),
            "Arm_L": (-18, 20, 10), "Forearm_L": (0, -32, 0),
            "Leg_R": (0, 12, 0), "Shin_R": (0, 12, 0), "Foot_R": (0, -8, 0),
            "Leg_L": (0, -16, 0), "Shin_L": (0, 22, 0), "Foot_L": (0, 8, 0),
        }),
        (11, {
            "Spine": (0, 10, 3), "Head": (0, 4, 3), "Pelvis": (0, 2, 1),
            "Arm_R": (-6, -12, 0), "Forearm_R": (0, -16, 0), "Hand_R": blade(0.18, -0.16, 0.97),
            "Arm_L": (6, 8, 0), "Forearm_L": (0, -12, 0),
            "Leg_R": (0, 4, 0), "Shin_R": (0, 6, 0), "Leg_L": (0, -4, 0), "Shin_L": (0, 8, 0),
        }),
        (17, hit_f1),
        (25, hit_f1),
    ]
    return [("idle", idle, True), ("walk", walk, True), ("attack", attack, False), ("hit", hit, False)]


# ---------------------------------------------------------------------------
# enemy_flier
# ---------------------------------------------------------------------------

FLIER_PALETTE = {
    "Flier_Body": ((0.085, 0.10, 0.125, 1.0), 0.85),
    "Flier_Wing": ((0.29, 0.33, 0.39, 1.0), 0.80),
    "Flier_FeatherDark": ((0.065, 0.075, 0.095, 1.0), 0.80),
    "Flier_Beak": ((0.38, 0.42, 0.46, 1.0), 0.80),
}

FLIER_BONES = [
    ("Root", (0.0, 0.0, 0.0), (0.0, 0.0, 0.06), None),
    ("Body", (-0.02, 0.0, 0.085), (0.10, 0.0, 0.10), "Root"),
    ("Head", (0.112, 0.0, 0.140), (0.24, 0.0, 0.166), "Body"),
    ("Tail", (-0.10, 0.0, 0.10), (-0.25, 0.0, 0.105), "Body"),
    ("Wing_L_1", (0.03, 0.045, 0.148), (0.055, 0.165, 0.168), "Body"),
    ("Wing_L_2", (0.055, 0.165, 0.168), (0.025, 0.255, 0.188), "Wing_L_1"),
    ("Wing_L_3", (0.025, 0.255, 0.188), (-0.056, 0.335, 0.210), "Wing_L_2"),
    ("Wing_R_1", (0.03, -0.045, 0.148), (0.055, -0.165, 0.168), "Body"),
    ("Wing_R_2", (0.055, -0.165, 0.168), (0.025, -0.255, 0.188), "Wing_R_1"),
    ("Wing_R_3", (0.025, -0.255, 0.188), (-0.056, -0.335, 0.210), "Wing_R_2"),
]

# Wing planform rows: (y_abs, x_leading, x_mid, x_trailing, z)
WING_PROFILE = [
    (0.045, 0.082, -0.020, -0.115, 0.148),
    (0.095, 0.094, -0.022, -0.140, 0.155),
    (0.145, 0.094, -0.024, -0.156, 0.163),
    (0.165, 0.090, -0.026, -0.158, 0.166),
    (0.195, 0.078, -0.028, -0.156, 0.172),
    (0.225, 0.060, -0.028, -0.150, 0.179),
    (0.255, 0.038, -0.026, -0.140, 0.186),
    (0.285, 0.010, -0.024, -0.124, 0.194),
    (0.310, -0.022, -0.022, -0.106, 0.202),
    (0.335, -0.056, -0.066, -0.086, 0.210),
]
WING_SEGMENTS = [(0, 3), (3, 6), (6, 9)]


def build_flier_armature():
    return new_armature("EnemyFlierRig", "EnemyFlierRigData", FLIER_BONES)


def _lerp(a, b, t):
    return a + (b - a) * t


def build_wing_segment(name, side, row_indices, mat, thickness=0.013):
    rows = []
    for k in range(len(row_indices) - 1):
        a = WING_PROFILE[row_indices[k]]
        b = WING_PROFILE[row_indices[k + 1]]
        rows.append(a)
        ym = (a[0] + b[0]) * 0.5
        notch = 0.034 if ym > 0.14 else 0.014
        rows.append((
            ym,
            _lerp(a[1], b[1], 0.5),
            _lerp(a[2], b[2], 0.5) + notch * 0.45,
            _lerp(a[3], b[3], 0.5) + notch,
            _lerp(a[4], b[4], 0.5),
        ))
    rows.append(WING_PROFILE[row_indices[-1]])

    verts = []
    for (y, xl, xm, xt, z) in rows:
        verts.extend([(xl, side * y, z), (xm, side * y, z), (xt, side * y, z)])
    faces = []
    for r in range(len(rows) - 1):
        a = r * 3
        b = (r + 1) * 3
        if side > 0:
            faces.append((a, b, b + 1, a + 1))
            faces.append((a + 1, b + 1, b + 2, a + 2))
        else:
            faces.append((a, a + 1, b + 1, b))
            faces.append((a + 1, a + 2, b + 2, b + 1))
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    mod = obj.modifiers.new(name="Solidify", type="SOLIDIFY")
    mod.thickness = thickness
    mod.offset = 0.0
    apply_modifier(obj, mod.name)
    recalc_normals_outward(obj)
    return obj


def build_flier_meshes(arm_obj, M):
    body = M["Flier_Body"]
    wing = M["Flier_Wing"]
    dark = M["Flier_FeatherDark"]
    beak = M["Flier_Beak"]

    # ---- Body: torso (belly bottom at Z=0), lighter breast, neck, tucked talons ----
    parts = [
        add_sphere("FL_Torso", (0.105, 0.066, 0.082), (-0.005, 0.0, 0.082), body, 14, 10),
        add_sphere("FL_Breast", (0.070, 0.058, 0.066), (0.052, 0.0, 0.098), wing, 12, 8),
        add_sphere("FL_Neck", (0.044, 0.042, 0.048), (0.106, 0.0, 0.138), body, 12, 8),
    ]
    for sgn in (-1.0, 1.0):
        y = sgn * 0.038
        parts.append(add_sphere("FL_Thigh", (0.034, 0.02, 0.028), (0.012, y, 0.046), body, 10, 6))
        for k, dy in enumerate((-0.012, 0.0, 0.012)):
            parts.append(add_cyl_between("FL_Claw", (0.03, y + dy * 0.6, 0.032), (0.05, y + dy, 0.001), 0.0065, 0.0015, dark, 6))
    skin_to_bone(join_meshes(parts, "Flier_Body"), arm_obj, "Body")

    # ---- Head: skull sphere, upper + lower beak, small pale eyes ----
    parts = [
        add_sphere("FH_Skull", (0.052, 0.048, 0.05), (0.160, 0.0, 0.172), body, 12, 8),
        add_cyl_between("FH_BeakUpper", (0.196, 0.0, 0.176), (0.288, 0.0, 0.158), 0.022, 0.004, beak, 8),
        add_cyl_between("FH_BeakLower", (0.194, 0.0, 0.158), (0.258, 0.0, 0.145), 0.015, 0.003, beak, 8),
        add_sphere("FH_EyeR", (0.0065, 0.0065, 0.0065), (0.191, -0.031, 0.185), beak, 8, 6),
        add_sphere("FH_EyeL", (0.0065, 0.0065, 0.0065), (0.191, 0.031, 0.185), beak, 8, 6),
    ]
    skin_to_bone(join_meshes(parts, "Flier_Head"), arm_obj, "Head")

    # ---- Tail: 5 drooping feather blades fanned behind the body ----
    parts = []
    for yaw, yoff, droop in ((0.0, 0.0, -8.0), (11.0, 0.026, -11.0), (-11.0, -0.026, -11.0), (22.0, 0.05, -15.0), (-22.0, -0.05, -15.0)):
        parts.append(add_box("FT_Feather", (0.17, 0.038, 0.021), (-0.178, yoff, 0.118), dark,
                             rot_deg=(0.0, droop, yaw), bevel=0.006))
    skin_to_bone(join_meshes(parts, "Flier_Tail"), arm_obj, "Tail")

    # ---- Wings: three skinned segments per side ----
    for side, tag in ((1.0, "L"), (-1.0, "R")):
        mats = (wing, wing, dark)
        names = ("Flier_Wing_%s_1", "Flier_Wing_%s_2", "Flier_Wing_%s_3")
        objs = []
        for k, (i0, i1) in enumerate(WING_SEGMENTS):
            seg = build_wing_segment(names[k] % tag, side, list(range(i0, i1 + 1)), mats[k])
            objs.append(seg)
        joined = join_meshes(objs, "Flier_Wing_" + tag)
        recalc_normals_outward(joined)
        # Rigid per-segment weights. Verts on a joint line (y = 0.165 / 0.255) stay with the
        # parent segment, so the next segment bends seamlessly out of the shared joint.
        groups = {k: joined.vertex_groups.new(name="Wing_%s_%d" % (tag, k)) for k in (1, 2, 3)}
        buckets = {1: [], 2: [], 3: []}
        for v in joined.data.vertices:
            ay = abs(v.co.y)
            seg = 1 if ay <= 0.165 + 1e-5 else (2 if ay <= 0.255 + 1e-5 else 3)
            buckets[seg].append(v.index)
        for k, idx in buckets.items():
            groups[k].add(idx, 1.0, "REPLACE")
        mod = joined.modifiers.new(name="Armature", type="ARMATURE")
        mod.object = arm_obj
        joined.parent = arm_obj
        finalize_shading(joined)
    return


def wing_pose(l1, l2, l3, s1=0.0, s2=0.0, s3=0.0):
    """Flap angles (+ = wing raised) and sweep (+ = swept backward); mirrored L/R."""
    return {
        "Wing_L_1": (l1, 0.0, s1), "Wing_L_2": (l2, 0.0, s2), "Wing_L_3": (l3, 0.0, s3),
        "Wing_R_1": (-l1, 0.0, -s1), "Wing_R_2": (-l2, 0.0, -s2), "Wing_R_3": (-l3, 0.0, -s3),
    }


def flier_animations():
    idle_f1 = {**wing_pose(50, 20, 10, 4, 2, 0), "Body": (0, -6, 0), "Head": (0, 5, 0), "Tail": (0, -7, 0)}
    idle = [
        (1, idle_f1),
        (11, {**wing_pose(8, -10, -12, -4, -3, -2), "Body": (0, 2, 0), "Head": (0, 0, 0), "Tail": (0, 2, 0)}),
        (21, {**wing_pose(-38, -22, -16, -8, -5, -3), "Body": (0, 7, 0), "Head": (0, -3, 0), "Tail": (0, 7, 0)}),
        (31, {**wing_pose(6, 14, 14, 2, 2, 2), "Body": (0, -1, 0), "Head": (0, 2, 0), "Tail": (0, -2, 0)}),
        (41, idle_f1),
    ]

    atk_f1 = {**wing_pose(42, 16, 8, 2, 0, 0), "Body": (0, -3, 0), "Head": (0, 3, 0), "Tail": (0, -3, 0)}
    attack = [
        (1, atk_f1),
        # Windup: rears up, wings raised high and wide.
        (8, {**wing_pose(64, 24, 12, 10, 6, 3), "Body": (0, -24, 0), "Head": (0, -4, 0), "Tail": (0, 16, 0)}),
        # Dive: wings swept back, body pitched nose-down.
        (14, {**wing_pose(-16, -10, -8, 34, 24, 16), "Body": (0, 28, 0), "Head": (0, 6, 0), "Tail": (0, -10, 0)}),
        # Strike hold: steepest dive, wings tucked back along the body.
        (21, {**wing_pose(-24, -14, -10, 44, 30, 20), "Body": (0, 36, 0), "Head": (0, 10, 0), "Tail": (0, -14, 0)}),
        # Pull-up recovery.
        (29, {**wing_pose(30, 12, 6, 8, 4, 2), "Body": (0, -10, 0), "Head": (0, 2, 0), "Tail": (0, 8, 0)}),
        (37, atk_f1),
    ]
    return [("idle", idle, True), ("attack", attack, False)]


# ---------------------------------------------------------------------------
# Validation / reporting
# ---------------------------------------------------------------------------

def asset_meshes(arm_obj):
    return [o for o in bpy.data.objects if o.type == "MESH" and o.parent == arm_obj]


def triangle_count(meshes):
    total = 0
    for m in meshes:
        m.data.calc_loop_triangles()
        total += len(m.data.loop_triangles)
    return total


def world_bbox(meshes):
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    for m in meshes:
        mw = m.matrix_world
        for v in m.data.vertices:
            w = mw @ v.co
            lo.x = min(lo.x, w.x); lo.y = min(lo.y, w.y); lo.z = min(lo.z, w.z)
            hi.x = max(hi.x, w.x); hi.y = max(hi.y, w.y); hi.z = max(hi.z, w.z)
    return lo, hi


def validate_asset(asset_name, arm_obj, actions_meta, tri_budget):
    meshes = asset_meshes(arm_obj)
    print("\n=== %s ===" % asset_name)
    print("scene fps=%d  frame_range=%d..%d" % (bpy.context.scene.render.fps, bpy.context.scene.frame_start, bpy.context.scene.frame_end))
    print("meshes (%d): %s" % (len(meshes), ", ".join(sorted(m.name for m in meshes))))
    bones = arm_obj.data.bones
    print("bones (%d):" % len(bones))
    for b in bones:
        print("  %-14s parent=%-14s head=%s tail=%s" % (
            b.name, b.parent.name if b.parent else "-",
            tuple(round(c, 3) for c in b.head_local), tuple(round(c, 3) for c in b.tail_local)))

    problems = []
    for action_name, loop, max_frame in actions_meta:
        act = bpy.data.actions.get(action_name)
        if act is None:
            problems.append("missing action " + action_name)
            continue
        fcs = action_fcurves(act)
        root_fcs = [fc for fc in fcs if '"Root"' in fc.data_path]
        root_loc = [fc for fc in root_fcs if fc.data_path.endswith(".location")]
        max_disp = 0.0
        for fc in root_loc:
            for kp in fc.keyframe_points:
                max_disp = max(max_disp, abs(kp.co[1]))
        root_rot = [fc for fc in root_fcs if fc.data_path.endswith(".rotation_euler")]
        rot_max = 0.0
        for fc in root_rot:
            for kp in fc.keyframe_points:
                rot_max = max(rot_max, abs(kp.co[1]))
        obj_loc_fcs = [fc for fc in fcs if fc.data_path == "location"]
        # Loop seam check: first and last key values must match on every fcurve.
        seam = 0.0
        for fc in fcs:
            kps = fc.keyframe_points
            if len(kps) >= 2:
                seam = max(seam, abs(kps[0].co[1] - kps[-1].co[1]))
        print("action %-7s frames 1..%-3d loop=%-5s root_loc_fcurves=%d root_max|loc|=%.6f root_max|rot|=%.6f obj_loc_fcurves=%d loop_seam=%.6f" % (
            action_name, max_frame, loop, len(root_loc), max_disp, rot_max, len(obj_loc_fcs), seam))
        if max_disp > 1e-6:
            problems.append("%s: Root translates (%.6f)" % (action_name, max_disp))
        if rot_max > 1e-6:
            problems.append("%s: Root rotates" % action_name)
        if obj_loc_fcs:
            problems.append("%s: object-level location fcurves present" % action_name)
        if loop and seam > 1e-5:
            problems.append("%s: loop seam mismatch %.6f" % (action_name, seam))

    # Deterministic geometry checksum (vertex coords + polygon loop indices per mesh).
    geom_hash = hashlib.sha256()
    per_mesh = []
    for m in sorted(meshes, key=lambda o: o.name):
        vh = hashlib.sha256()
        th = hashlib.sha256()
        for v in m.data.vertices:
            vh.update(struct.pack("<3f", v.co.x, v.co.y, v.co.z))
        for p in m.data.polygons:
            for li in p.vertices:
                th.update(struct.pack("<I", li))
        mh = hashlib.sha256()
        mh.update(m.name.encode("utf-8"))
        mh.update(vh.digest())
        mh.update(th.digest())
        geom_hash.update(mh.digest())
        per_mesh.append("%s=%s/%s/%s" % (m.name, mh.hexdigest()[:8], vh.hexdigest()[:6], th.hexdigest()[:6]))
    print("geometry checksum: %s" % geom_hash.hexdigest()[:24])
    print("per-mesh: " + " ".join(per_mesh))

    tris = triangle_count(meshes)
    lo, hi = world_bbox(meshes)
    size = hi - lo
    print("triangles: %d (budget %d) -> %s" % (tris, tri_budget, "OK" if tris <= tri_budget else "OVER BUDGET"))
    print("bbox min=(%.3f, %.3f, %.3f) max=(%.3f, %.3f, %.3f)" % (lo.x, lo.y, lo.z, hi.x, hi.y, hi.z))
    print("size  X(depth)=%.3f  Y(width)=%.3f  Z(height)=%.3f" % (size.x, size.y, size.z))
    if tris > tri_budget:
        problems.append("triangle budget exceeded: %d > %d" % (tris, tri_budget))
    if abs(lo.z) > 1e-4 and asset_name == "enemy_skeleton_swordsman":
        problems.append("foot baseline not at Z=0: min z = %.4f" % lo.z)
    for m in meshes:
        mods = [mod.type for mod in m.modifiers]
        if mods != ["ARMATURE"]:
            problems.append("%s has unexpected modifiers: %s" % (m.name, mods))
    mats = sorted(bpy.data.materials.keys())
    print("materials (%d):" % len(mats))
    for name in mats:
        mat = bpy.data.materials[name]
        bsdf = mat.node_tree.nodes.get("Principled BSDF") if mat.node_tree else None
        col = tuple(round(c, 3) for c in bsdf.inputs["Base Color"].default_value) if bsdf else None
        rough = round(bsdf.inputs["Roughness"].default_value, 2) if bsdf else None
        print("  %-20s base=%s roughness=%s" % (name, col, rough))
    print("problems:", problems if problems else "none")
    return {"tris": tris, "bbox_min": tuple(lo), "bbox_max": tuple(hi), "problems": problems}


def verify_glb(glb_path, expected_bones, expected_actions):
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=glb_path)
    arms = [o for o in bpy.data.objects if o.type == "ARMATURE"]
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    print("--- GLB re-import check: %s ---" % os.path.basename(glb_path))
    ok = True
    if len(arms) != 1:
        ok = False
        print("  expected 1 armature, found", len(arms))
    else:
        names = [b.name for b in arms[0].data.bones]
        missing = [b for b in expected_bones if b not in names]
        print("  bones=%d missing=%s" % (len(names), missing))
        if missing:
            ok = False
    acts = sorted(bpy.data.actions.keys())
    missing_actions = [a for a in expected_actions if not any(x == a or x.endswith("|" + a) or x.endswith("_" + a) for x in acts)]
    print("  actions=%s missing=%s" % (acts, missing_actions))
    if missing_actions:
        ok = False
    total_tris = 0
    for m in meshes:
        m.data.calc_loop_triangles()
        total_tris += len(m.data.loop_triangles)
    print("  meshes=%d triangles=%d materials=%s" % (len(meshes), total_tris, sorted(bpy.data.materials.keys())))
    print("  GLB check:", "OK" if ok else "FAILED")
    return ok


# ---------------------------------------------------------------------------
# Preview rendering (Cycles CPU)
# ---------------------------------------------------------------------------

def _prv_mat(name, rgba, rough=0.9):
    mat = bpy.data.materials.get(name)
    if mat is None:
        mat = create_material(name, rgba, rough)
    return mat


def _prv_emission(name, rgba, strength=2.0):
    mat = bpy.data.materials.get(name)
    if mat is not None:
        return mat
    mat = bpy.data.materials.new(name=name)
    if mat.node_tree is None:
        mat.use_nodes = True
    nodes = mat.node_tree.nodes
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    em = nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = rgba
    em.inputs["Strength"].default_value = strength
    mat.node_tree.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def _remove_obj(obj, data=None):
    try:
        bpy.data.objects.remove(obj, do_unlink=True)
    except Exception:
        pass
    if data is not None and getattr(data, "users", 0) == 0:
        try:
            if isinstance(data, bpy.types.Mesh):
                bpy.data.meshes.remove(data)
            elif isinstance(data, bpy.types.Armature):
                bpy.data.armatures.remove(data)
            elif isinstance(data, bpy.types.Camera):
                bpy.data.cameras.remove(data)
            elif isinstance(data, bpy.types.Light):
                bpy.data.lights.remove(data)
            elif isinstance(data, bpy.types.Curve):
                bpy.data.curves.remove(data)
        except Exception:
            pass


def _duplicate_rig(arm_obj, loc, rot):
    arm2 = arm_obj.copy()
    arm2.data = arm_obj.data.copy()
    arm2.name = arm_obj.name + "_" + str(round(loc[0], 3))
    if arm2.animation_data is not None:
        arm2.animation_data_clear()
    bpy.context.scene.collection.objects.link(arm2)
    arm2.location = Vector(loc)
    # ZYX: yaw first, then tilt about the camera-horizontal axis -> true isometric top-down view.
    arm2.rotation_mode = "ZYX"
    arm2.rotation_euler = Euler(rot, "ZYX")
    arm2.hide_render = False
    copies = []
    for m in asset_meshes(arm_obj):
        m2 = m.copy()
        m2.name = m.name + "_" + str(round(loc[0], 3))
        bpy.context.scene.collection.objects.link(m2)
        m2.parent = arm2
        m2.matrix_parent_inverse = m.matrix_parent_inverse.copy()
        for mod in m2.modifiers:
            if mod.type == "ARMATURE":
                mod.object = arm2
        m2.hide_render = False
        copies.append(m2)
    reset_pose(arm2)
    return arm2, copies


def _add_label(text, x, y, z, size, mat):
    curve = bpy.data.curves.new(name="Prev_Label", type="FONT")
    curve.body = text
    curve.size = size
    curve.align_x = "CENTER"
    curve.align_y = "CENTER"
    obj = bpy.data.objects.new("Prev_Label", curve)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = Vector((x, y, z))
    obj.rotation_euler = Euler((math.radians(90.0), 0.0, 0.0), "XYZ")
    obj.data.materials.append(mat)
    return obj


def _add_area_light(name, loc, target, energy, size, color):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.size = size
    data.color = color
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = Vector(loc)
    obj.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    return obj, data


def render_panel_sheet(arm_obj, panels, out_path, *, res_x, res_y, spacing, view_width, cam_z,
                       base_z=0.0, label_z=0.06, label_size=0.085, target_z=0.9, light_scale=1.0,
                       ground_color=(0.11, 0.125, 0.15, 1.0), samples=48):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    try:
        scene.cycles.use_denoising = True
    except Exception:
        pass
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = out_path
    scene.view_settings.view_transform = "Standard"
    try:
        scene.view_settings.look = "None"
    except Exception:
        pass

    world = bpy.data.worlds.get("PrevWorld")
    if world is None:
        world = bpy.data.worlds.new("PrevWorld")
    scene.world = world
    if world.node_tree is None:
        world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (0.055, 0.068, 0.095, 1.0)
    bg.inputs[1].default_value = 1.0

    created = []
    originals = [arm_obj] + asset_meshes(arm_obj)
    orig_hide = [(o, o.hide_render) for o in originals]
    for o in originals:
        o.hide_render = True

    # Ground plane.
    bpy.ops.mesh.primitive_plane_add(size=1.0, location=(0.0, 0.0, 0.0))
    ground = bpy.context.active_object
    ground.name = "Prev_Ground"
    ground.scale = (view_width + 6.0, 14.0, 1.0)
    apply_transforms(ground)
    ground.location = (0.0, 0.0, -0.003)
    ground.data.materials.append(_prv_mat("Prev_GroundMat", ground_color, 0.95))
    created.append((ground, ground.data))

    half_w = view_width * 0.5
    # Panels.
    for i, p in enumerate(panels):
        px = (i - (len(panels) - 1) * 0.5) * spacing
        arm2, copies = _duplicate_rig(arm_obj, (px, 0.0, base_z), (math.radians(p.get("rx", 0.0)), 0.0, math.radians(p.get("rz", 0.0))))
        created.append((arm2, arm2.data))
        for m2 in copies:
            created.append((m2, None))
        if p.get("pose"):
            apply_pose_dict(arm2, p["pose"])
        if p.get("label"):
            txt = _add_label(p["label"], px, -1.5, label_z, label_size, _prv_emission("Prev_LabelMat", (0.95, 0.90, 0.74, 1.0), 2.2))
            created.append((txt, txt.data))

    # Camera (orthographic, looking along +Y).
    cam_data = bpy.data.cameras.new("Prev_Cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = view_width
    cam_data.clip_start = 0.05
    cam_data.clip_end = 100.0
    cam = bpy.data.objects.new("Prev_Cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = Vector((0.0, -8.0, cam_z))
    cam.rotation_euler = Euler((math.radians(90.0), 0.0, 0.0), "XYZ")
    scene.camera = cam
    created.append((cam, cam_data))

    # Lights.
    light_specs = [
        ("Prev_Key", (half_w * 0.55 + 1.2, -4.5, cam_z + 3.0), (0.0, 0.0, target_z), 1500.0 * light_scale, 4.0, (1.0, 0.96, 0.90)),
        ("Prev_Fill", (-half_w * 0.6 - 1.2, -4.0, cam_z + 1.2), (0.0, 0.0, target_z), 550.0 * light_scale, 4.5, (0.72, 0.82, 1.0)),
        ("Prev_Rim", (-half_w * 0.3, 3.2, cam_z + 2.6), (0.0, 0.0, target_z), 1100.0 * light_scale, 3.0, (0.78, 0.86, 1.0)),
    ]
    for name, loc, tgt, energy, size, color in light_specs:
        obj, data = _add_area_light(name, loc, tgt, energy, size, color)
        created.append((obj, data))

    bpy.ops.render.render(write_still=True)
    print("rendered preview:", out_path)

    for obj, data in reversed(created):
        _remove_obj(obj, data)
    for o, h in orig_hide:
        o.hide_render = h


def render_asset_previews(asset, arm_obj, repo_root, anim_strips, samples):
    models_dir = os.path.join(repo_root, "docs", "art", "models")
    os.makedirs(models_dir, exist_ok=True)

    if asset == "skeleton":
        atk = skeleton_animations()
        windup = dict(atk[2][1][1][1])
        common = dict(res_x=1920, res_y=720, spacing=1.95, view_width=6.1, cam_z=0.98, base_z=0.0,
                      label_z=1.94, label_size=0.082, target_z=0.95, light_scale=0.31, samples=samples)
        panels = [
            {"label": "FRONT (camera on +X)", "rx": 0.0, "rz": -90.0},
            {"label": "SIDE (faces +X, sword side -Y)", "rx": 0.0, "rz": 0.0},
            {"label": "45-DEG TOP-DOWN (game camera, attack windup)", "rx": 45.0, "rz": -45.0, "pose": windup},
        ]
        render_panel_sheet(arm_obj, panels, os.path.join(models_dir, "enemy_skeleton_swordsman_preview.png"), **common)

        if anim_strips:
            out_dir = os.path.join(repo_root, "videos", "_ref_enemy")
            os.makedirs(out_dir, exist_ok=True)
            for action_name, keys, loop in skeleton_animations():
                frames = keys if len(keys) <= 5 else [keys[0], keys[1], keys[2], keys[3], keys[-1]]
                strip_panels = [
                    {"label": "%s f%d" % (action_name, f), "pose": pose} for f, pose in frames
                ]
                render_panel_sheet(arm_obj, strip_panels, os.path.join(out_dir, "strip_%s_%s.png" % (asset, action_name)),
                                   res_x=420 * len(strip_panels), res_y=720, spacing=1.36, view_width=1.36 * len(strip_panels) + 0.18,
                                   cam_z=1.02, base_z=0.0, label_z=2.06, label_size=0.09, target_z=0.95, light_scale=0.32, samples=samples)

    elif asset == "flier":
        common = dict(res_x=1800, res_y=600, spacing=0.86, view_width=2.68, cam_z=0.36, base_z=0.30,
                      label_z=0.72, label_size=0.050, target_z=0.36, light_scale=0.22, samples=samples)
        panels = [
            {"label": "FRONT (camera on +X)", "rx": 0.0, "rz": -90.0},
            {"label": "SIDE (faces +X, span 0.67 m)", "rx": 0.0, "rz": 0.0},
            {"label": "45-DEG TOP-DOWN (game camera)", "rx": 45.0, "rz": -45.0},
        ]
        render_panel_sheet(arm_obj, panels, os.path.join(models_dir, "enemy_flier_preview.png"), **common)

        idle_keys = flier_animations()[0][1]
        flap_pose = idle_keys[0][1]
        flap_panels = [
            {"label": "FLAP TOP - FRONT", "rx": 0.0, "rz": -90.0, "pose": flap_pose},
            {"label": "FLAP TOP - SIDE", "rx": 0.0, "rz": 0.0, "pose": flap_pose},
            {"label": "FLAP TOP - 45-DEG", "rx": 45.0, "rz": -45.0, "pose": flap_pose},
        ]
        render_panel_sheet(arm_obj, flap_panels, os.path.join(models_dir, "enemy_flier_flap_preview.png"),
                           res_x=1800, res_y=640, spacing=0.92, view_width=2.86, cam_z=0.44, base_z=0.30,
                           label_z=0.87, label_size=0.050, target_z=0.44, light_scale=0.24, samples=samples)

        if anim_strips:
            out_dir = os.path.join(repo_root, "videos", "_ref_enemy")
            os.makedirs(out_dir, exist_ok=True)
            for action_name, keys, loop in flier_animations():
                strip_panels = [{"label": "%s f%d" % (action_name, f), "pose": pose} for f, pose in keys]
                render_panel_sheet(arm_obj, strip_panels, os.path.join(out_dir, "strip_%s_%s.png" % (asset, action_name)),
                                   res_x=420 * len(strip_panels), res_y=560, spacing=0.80, view_width=0.80 * len(strip_panels) + 0.1,
                                   cam_z=0.40, base_z=0.34, label_z=0.84, label_size=0.050, target_z=0.40, light_scale=0.20, samples=samples)


# ---------------------------------------------------------------------------
# Entry points
# ---------------------------------------------------------------------------

def build_skeleton(repo_root, previews, anim_strips, samples):
    clear_scene()
    bpy.context.scene.render.fps = FPS
    mats = build_materials(SKELETON_PALETTE)
    arm_obj = build_skeleton_armature()
    build_skeleton_meshes(arm_obj, mats)
    meta = skeleton_animations()
    add_meta = []
    for name, keys, loop in meta:
        _, max_frame = add_pose_action(arm_obj, name, keys)
        add_meta.append((name, loop, max_frame))
    report = validate_asset("enemy_skeleton_swordsman", arm_obj, add_meta, 12000)

    blend_dir = os.path.join(repo_root, "art_src", "models", "enemy_skeleton_swordsman")
    glb_dir = os.path.join(repo_root, "assets", "models", "enemy_skeleton_swordsman")
    os.makedirs(blend_dir, exist_ok=True)
    os.makedirs(glb_dir, exist_ok=True)
    blend_path = os.path.join(blend_dir, "enemy_skeleton_swordsman.blend")
    glb_path = os.path.join(glb_dir, "enemy_skeleton_swordsman.glb")

    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    bpy.ops.export_scene.gltf(
        filepath=glb_path,
        export_format="GLB",
        export_yup=True,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_skins=True,
    )
    print("saved: %s\nsaved: %s" % (blend_path, glb_path))

    if previews or anim_strips:
        render_asset_previews("skeleton", arm_obj, repo_root, anim_strips, samples)

    verify_glb(glb_path, [b[0] for b in SKELETON_BONES], [m[0] for m in meta])
    return report


def build_flier(repo_root, previews, anim_strips, samples):
    clear_scene()
    bpy.context.scene.render.fps = FPS
    mats = build_materials(FLIER_PALETTE)
    arm_obj = build_flier_armature()
    build_flier_meshes(arm_obj, mats)
    meta = flier_animations()
    add_meta = []
    for name, keys, loop in meta:
        _, max_frame = add_pose_action(arm_obj, name, keys)
        add_meta.append((name, loop, max_frame))
    report = validate_asset("enemy_flier", arm_obj, add_meta, 8000)

    blend_dir = os.path.join(repo_root, "art_src", "models", "enemy_flier")
    glb_dir = os.path.join(repo_root, "assets", "models", "enemy_flier")
    os.makedirs(blend_dir, exist_ok=True)
    os.makedirs(glb_dir, exist_ok=True)
    blend_path = os.path.join(blend_dir, "enemy_flier.blend")
    glb_path = os.path.join(glb_dir, "enemy_flier.glb")

    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    bpy.ops.export_scene.gltf(
        filepath=glb_path,
        export_format="GLB",
        export_yup=True,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_skins=True,
    )
    print("saved: %s\nsaved: %s" % (blend_path, glb_path))

    if previews or anim_strips:
        render_asset_previews("flier", arm_obj, repo_root, anim_strips, samples)

    verify_glb(glb_path, [b[0] for b in FLIER_BONES], [m[0] for m in meta])
    return report


def main():
    args = parse_args()
    repo_root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    only = args["only"]
    if only in (None, "skeleton", "enemy_skeleton_swordsman"):
        build_skeleton(repo_root, args["previews"], args["anim_strips"], args["samples"])
    if only in (None, "flier", "enemy_flier"):
        build_flier(repo_root, args["previews"], args["anim_strips"], args["samples"])


if __name__ == "__main__":
    main()

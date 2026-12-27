"""Reproducible Blender 5.3 script to build the hero_basic character model.

Generates:
  - art_src/models/hero_basic/hero_basic.blend   (editable source, excluded from Godot import via art_src/.gdignore)
  - assets/models/hero_basic/hero_basic.glb      (glTF 2.0 export, animated + skinned)
  - docs/art/models/hero_basic_preview.png       (front / side / back / iso 45-degree preview sheet)

Conventions (identical to tools/blender/build_debug_hero_glb.py):
  - Origin (0, 0, 0) sits strictly at the foot baseline center (both boot soles touch Z = 0).
  - Hero faces +X. Up is +Z. Right (weapon) side = -Y, Left (shield) side = +Y.
  - Total height = 1.62 m. No sword / shield in the mesh (equipment is attached by the engine).
  - Bones: Root / Pelvis / Spine / Head / Ribbon_L / Ribbon_R / Arm_R / Hand_R / WeaponSocket /
    Arm_L / Hand_L / ShieldSocket / Leg_L / Leg_R (same names, parents and rest positions as debug rig).
  - Five actions pushed to NLA tracks: idle, run, jump, attack, guard. Root bone never translates.
  - Materials: Principled BSDF base color only (roughness 0.8), names prefixed HeroBasic_.

Optional CLI flags after '--':
  --no-preview   Skip the Cycles preview render.
  --samples N    Cycles CPU sample count for the preview (default 48).
"""

import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
HERO_HEIGHT = 1.62

REQUIRED_BONES = [
    ("Root", None),
    ("Pelvis", "Root"),
    ("Spine", "Pelvis"),
    ("Head", "Spine"),
    ("Ribbon_L", "Head"),
    ("Ribbon_R", "Head"),
    ("Arm_R", "Spine"),
    ("Hand_R", "Arm_R"),
    ("WeaponSocket", "Hand_R"),
    ("Arm_L", "Spine"),
    ("Hand_L", "Arm_L"),
    ("ShieldSocket", "Hand_L"),
    ("Leg_L", "Pelvis"),
    ("Leg_R", "Pelvis"),
]

ACTION_ORDER = ["idle", "run", "jump", "attack", "guard"]
LOOP_ACTIONS = {"idle", "run", "guard"}


# --------------------------------------------------------------------------------------
# CLI
# --------------------------------------------------------------------------------------

def parse_args():
    argv = sys.argv
    extra = argv[argv.index("--") + 1:] if "--" in argv else []
    samples = 48
    if "--samples" in extra:
        samples = int(extra[extra.index("--samples") + 1])
    return {"preview": "--no-preview" not in extra, "samples": samples, "pose_check": "--pose-check" in extra}


# --------------------------------------------------------------------------------------
# Scene / materials
# --------------------------------------------------------------------------------------

def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def srgb(r, g, b, a=1.0):
    """Convert 8-bit sRGB to linear RGBA for Principled Base Color."""
    def c(v):
        v = v / 255.0
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    return (c(r), c(g), c(b), a)


HERO_PALETTE = {
    # name: (sRGB 0-255, roughness, comment)
    "HeroBasic_Tunic": ((148, 87, 48), 0.80),      # fitted brown short-sleeve tunic + split skirt panels
    "HeroBasic_Trim": ((48, 48, 56), 0.80),        # dark charcoal standing collar / sleeve edges / trouser cuff bands
    "HeroBasic_Belt": ((30, 30, 33), 0.80),        # narrow black belt
    "HeroBasic_Bracer": ((40, 40, 46), 0.80),      # black fingerless leather bracers / glove backs
    "HeroBasic_Pants": ((107, 33, 38), 0.80),      # dark wine-red baggy trousers
    "HeroBasic_Boots": ((43, 40, 36), 0.80),       # black short boots
    "HeroBasic_BootSole": ((69, 61, 54), 0.80),    # boot sole slab
    "HeroBasic_Skin": ((245, 209, 176), 0.80),     # skin
    "HeroBasic_Hair": ((246, 206, 112), 0.80),     # short golden blond hair
    "HeroBasic_Ribbon": ((245, 237, 219), 0.80),   # ivory white hair ribbons
    "HeroBasic_Feature": ((36, 28, 26), 0.80),     # eyes, brows shadow line, mouth
    "HeroBasic_Buckle": ((158, 122, 71), 0.80),    # belt buckle + tunic buttons
}


def create_material(name, rgba, roughness=0.8):
    mat = bpy.data.materials.new(name=name)
    if mat.node_tree is not None:
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf is not None:
            bsdf.inputs["Base Color"].default_value = rgba
            bsdf.inputs["Roughness"].default_value = roughness
            bsdf.inputs["Metallic"].default_value = 0.0
    return mat


# --------------------------------------------------------------------------------------
# Procedural mesh builders (pure python -> single mesh per object, deterministic)
# --------------------------------------------------------------------------------------

def _sp(theta, p):
    """Superellipse point on the unit circle (p=2 is a plain ellipse, higher = boxier)."""
    c = math.cos(theta)
    s = math.sin(theta)
    return (math.copysign(abs(c) ** (2.0 / p), c), math.copysign(abs(s) ** (2.0 / p), s))


class MeshBuilder:
    def __init__(self, name):
        self.name = name
        self.verts = []
        self.faces = []
        self.face_mat = []
        self.face_smooth = []
        self.mat_names = []

    def _mat_index(self, mat_name):
        if mat_name not in self.mat_names:
            self.mat_names.append(mat_name)
        return self.mat_names.index(mat_name)

    def add(self, geo, mat_name, smooth=True):
        verts, faces = geo
        base = len(self.verts)
        mi = self._mat_index(mat_name)
        self.verts.extend(tuple(v) for v in verts)
        for f in faces:
            self.faces.append(tuple(base + i for i in f))
            self.face_mat.append(mi)
            self.face_smooth.append(smooth)


def ellipsoid(center, radii, rot=None, segs=14, rings=9):
    cx, cy, cz = center
    rx, ry, rz = radii
    verts = []
    faces = []

    def tf(p):
        v = Vector(p)
        if rot is not None:
            v = rot @ v
        return (cx + v.x, cy + v.y, cz + v.z)

    verts.append(tf((0.0, 0.0, rz)))
    for r in range(1, rings):
        phi = math.pi * r / rings
        z = rz * math.cos(phi)
        rr = math.sin(phi)
        for s in range(segs):
            th = 2.0 * math.pi * s / segs
            verts.append(tf((rx * rr * math.cos(th), ry * rr * math.sin(th), z)))
    verts.append(tf((0.0, 0.0, -rz)))
    top = 0
    bot = len(verts) - 1

    def ridx(r, s):
        return 1 + (r - 1) * segs + (s % segs)

    for s in range(segs):
        faces.append((top, ridx(1, s), ridx(1, s + 1)))
    for r in range(1, rings - 1):
        for s in range(segs):
            faces.append((ridx(r, s), ridx(r + 1, s), ridx(r + 1, s + 1), ridx(r, s + 1)))
    for s in range(segs):
        faces.append((bot, ridx(rings - 1, s + 1), ridx(rings - 1, s)))
    return verts, faces


def loft_z(rings, segs=16, cap=True):
    """Stack elliptical/superelliptical rings along Z. rings: (z, cx, cy, rx, ry[, power])."""
    verts = []
    faces = []
    for rg in rings:
        z, cx, cy, rx, ry = rg[:5]
        p = rg[5] if len(rg) > 5 else 2.0
        for s in range(segs):
            th = 2.0 * math.pi * s / segs
            cc, ss = _sp(th, p)
            verts.append((cx + rx * cc, cy + ry * ss, z))
    n = len(rings)
    for k in range(n - 1):
        for s in range(segs):
            a = k * segs + s
            b = k * segs + (s + 1) % segs
            c = (k + 1) * segs + (s + 1) % segs
            d = (k + 1) * segs + s
            faces.append((a, b, c, d))
    if cap:
        c0 = len(verts)
        verts.append((rings[0][1], rings[0][2], rings[0][0]))
        c1 = len(verts)
        verts.append((rings[-1][1], rings[-1][2], rings[-1][0]))
        for s in range(segs):
            faces.append((c0, (s + 1) % segs, s))
            faces.append((c1, (n - 1) * segs + s, (n - 1) * segs + (s + 1) % segs))
    return verts, faces


def tube(points, ab, ref_up=(0, 0, 1), segs=10, power=2.0, caps=True):
    """Sweep an elliptical cross-section along a 3D polyline.
    ab = list of (half_width_along_side, half_width_along_up) per point."""
    pts = [Vector(p) for p in points]
    n = len(pts)
    ref = Vector(ref_up).normalized()
    verts = []
    for i in range(n):
        if i == 0:
            t = pts[1] - pts[0]
        elif i == n - 1:
            t = pts[-1] - pts[-2]
        else:
            t = pts[i + 1] - pts[i - 1]
        t.normalize()
        side = ref.cross(t)
        if side.length < 1e-6:
            side = Vector((1.0, 0.0, 0.0)).cross(t)
        side.normalize()
        up = t.cross(side).normalized()
        a, b = ab[i]
        for s in range(segs):
            th = 2.0 * math.pi * s / segs
            cc, ss = _sp(th, power)
            p = pts[i] + side * (a * cc) + up * (b * ss)
            verts.append((p.x, p.y, p.z))
    faces = []
    for i in range(n - 1):
        for s in range(segs):
            A = i * segs + s
            B = i * segs + (s + 1) % segs
            C = (i + 1) * segs + (s + 1) % segs
            D = (i + 1) * segs + s
            faces.append((A, B, C, D))
    if caps:
        c0 = len(verts)
        verts.append(tuple(pts[0]))
        c1 = len(verts)
        verts.append(tuple(pts[-1]))
        for s in range(segs):
            faces.append((c0, (s + 1) % segs, s))
            faces.append((c1, (n - 1) * segs + s, (n - 1) * segs + (s + 1) % segs))
    return verts, faces


def ring_tube(cx, cy, rx, ry, z_base, thick, height, segs=24, cs_segs=8, z_mod=None, power=2.0):
    """Closed ring (belt / collar / cuff band) following an ellipse in XY with an elliptical cross-section."""
    verts = []
    faces = []
    for i in range(segs):
        th = 2.0 * math.pi * i / segs
        px = cx + rx * math.cos(th)
        py = cy + ry * math.sin(th)
        nx = math.cos(th) / rx
        ny = math.sin(th) / ry
        nl = math.hypot(nx, ny)
        nx /= nl
        ny /= nl
        zc = z_base + (z_mod(th) if z_mod is not None else 0.0)
        for j in range(cs_segs):
            ph = 2.0 * math.pi * j / cs_segs
            cc, ss = _sp(ph, power)
            r_off = thick * cc
            verts.append((px + nx * r_off, py + ny * r_off, zc + height * ss))
    for i in range(segs):
        i2 = (i + 1) % segs
        for j in range(cs_segs):
            j2 = (j + 1) % cs_segs
            faces.append((i * cs_segs + j, i2 * cs_segs + j, i2 * cs_segs + j2, i * cs_segs + j2))
    return verts, faces


def arc_panel(ang_c, half_ang, levels, seg=6):
    """Curved thick panel (skirt pleat piece) spanning an angular slice of an ellipse.
    levels: list of (z, rx_outer, ry_outer, rx_inner, ry_inner)."""
    verts = []
    faces = []
    n = 2 * (seg + 1)
    for (z, rxo, ryo, rxi, ryi) in levels:
        for k in range(seg + 1):
            th = ang_c - half_ang + 2.0 * half_ang * k / seg
            verts.append((rxo * math.cos(th), ryo * math.sin(th), z))
        for k in range(seg + 1):
            th = ang_c + half_ang - 2.0 * half_ang * k / seg
            verts.append((rxi * math.cos(th), ryi * math.sin(th), z))
    L = len(levels)

    def idx(l, j):
        return l * n + (j % n)

    for l in range(L - 1):
        for j in range(n):
            faces.append((idx(l, j), idx(l, j + 1), idx(l + 1, j + 1), idx(l + 1, j)))
    faces.append(tuple(idx(0, j) for j in range(n)))
    faces.append(tuple(idx(L - 1, n - 1 - j) for j in range(n)))
    return verts, faces


def box(center, size, rot_z_deg=0.0):
    cx, cy, cz = center
    hx, hy, hz = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5
    ca = math.cos(math.radians(rot_z_deg))
    sa = math.sin(math.radians(rot_z_deg))
    verts = []
    for dz in (-hz, hz):
        for dy, dx in ((-hy, -hx), (-hy, hx), (hy, hx), (hy, -hx)):
            rx = dx * ca - dy * sa
            ry = dx * sa + dy * ca
            verts.append((cx + rx, cy + ry, cz + dz))
    faces = [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
    return verts, faces


def finalize_mesh(builder, arm_obj, bone_name, materials, collection, flat_names=()):
    mesh = bpy.data.meshes.new(builder.name)
    mesh.from_pydata(builder.verts, [], builder.faces)
    for mname in builder.mat_names:
        mesh.materials.append(materials[mname])
    for poly, mi, sm in zip(mesh.polygons, builder.face_mat, builder.face_smooth):
        poly.material_index = mi
        poly.use_smooth = sm
    mesh.update()

    # Guarantee outward-facing normals on every closed shell.
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()

    obj = bpy.data.objects.new(builder.name, mesh)
    collection.objects.link(obj)

    vg = obj.vertex_groups.new(name=bone_name)
    vg.add([v.index for v in mesh.vertices], 1.0, "REPLACE")
    mod = obj.modifiers.new(name="Armature", type="ARMATURE")
    mod.object = arm_obj
    obj.parent = arm_obj
    return obj


# --------------------------------------------------------------------------------------
# Armature (identical names / parents / rest positions as the debug hero rig)
# --------------------------------------------------------------------------------------

def build_armature():
    arm_data = bpy.data.armatures.new("HeroBasicRigData")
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

    root = add_bone("Root", (0.0, 0.0, 0.0), (0.0, 0.0, 0.20))
    pelvis = add_bone("Pelvis", (0.0, 0.0, 0.76), (0.0, 0.0, 0.92), root)
    spine = add_bone("Spine", (0.0, 0.0, 0.92), (0.0, 0.0, 1.32), pelvis)
    head = add_bone("Head", (0.0, 0.0, 1.32), (0.0, 0.0, 1.62), spine)

    add_bone("Ribbon_L", (-0.12, 0.05, 1.40), (-0.26, 0.08, 0.88), head)
    add_bone("Ribbon_R", (-0.12, -0.05, 1.40), (-0.26, -0.08, 0.88), head)

    # Right weapon arm (-Y in Blender -> +Z in Godot).
    arm_r = add_bone("Arm_R", (0.0, -0.22, 1.26), (0.14, -0.28, 0.98), spine)
    hand_r = add_bone("Hand_R", (0.14, -0.28, 0.98), (0.28, -0.28, 0.90), arm_r)
    # Socket tail points straight up (+Z Blender -> +Y Godot) so attached weapon +X aligns with forward.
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


# --------------------------------------------------------------------------------------
# Hero geometry
# --------------------------------------------------------------------------------------

ARM_JOINTS = {
    # side: (shoulder S, elbow E, hand/base of fingers H) -- must match bone heads/tails above.
    "R": {"S": Vector((0.0, -0.22, 1.26)), "E": Vector((0.14, -0.28, 0.98)), "H": Vector((0.28, -0.28, 0.90)), "inward": 1.0, "thumb": 1.0},
    "L": {"S": Vector((0.0, 0.22, 1.26)), "E": Vector((0.16, 0.28, 0.96)), "H": Vector((0.28, 0.30, 0.88)), "inward": -1.0, "thumb": -1.0},
}


def build_torso(materials, arm_obj, coll):
    b = MeshBuilder("HeroBasic_Torso")

    # Fitted tunic body: flared hips -> narrow waist -> chest -> sloped shoulders -> neck base.
    body_rings = [
        (0.890, 0.000, 0.0, 0.102, 0.148, 2.0),
        (0.950, 0.000, 0.0, 0.094, 0.136, 2.0),
        (1.000, 0.000, 0.0, 0.090, 0.128, 2.0),
        (1.080, 0.004, 0.0, 0.101, 0.150, 2.0),
        (1.170, 0.008, 0.0, 0.112, 0.172, 2.0),
        (1.250, 0.008, 0.0, 0.111, 0.178, 2.0),
        (1.300, 0.004, 0.0, 0.100, 0.182, 2.0),
        (1.338, 0.000, 0.0, 0.090, 0.164, 2.0),
        (1.372, 0.000, 0.0, 0.062, 0.078, 2.0),
    ]
    b.add(loft_z(body_rings, segs=20), "HeroBasic_Tunic")

    # Standing collar (dark charcoal): thick flared band with a small dip at the front.
    collar_mod = lambda th: -0.014 * (max(0.0, math.cos(th)) ** 3)
    b.add(ring_tube(0.0, 0.0, 0.074, 0.080, 1.400, 0.009, 0.045, segs=26, cs_segs=8, z_mod=collar_mod), "HeroBasic_Trim")

    # Narrow black belt + bronze buckle.
    b.add(ring_tube(0.0, 0.0, 0.097, 0.139, 0.966, 0.009, 0.022, segs=28, cs_segs=8, power=2.6), "HeroBasic_Belt")
    b.add(ellipsoid((0.107, 0.0, 0.966), (0.012, 0.026, 0.026), segs=12, rings=6), "HeroBasic_Buckle")

    # Split skirt hem: 8 pleat panels hanging from under the belt, flaring out over the hips.
    span = math.radians(21.5)
    levels = [
        (0.990, 0.098, 0.142, 0.090, 0.134),
        (0.900, 0.112, 0.167, 0.104, 0.159),
        (0.870, 0.119, 0.177, 0.111, 0.169),
        (0.830, 0.126, 0.186, 0.118, 0.178),
        (0.778, 0.133, 0.195, 0.125, 0.187),
    ]
    for k in range(8):
        ang = k * math.pi / 4.0
        # Back and front panels hang slightly longer/shorter for a hand-cut hem.
        drop = 0.010 * (1.0 if k in (0, 4) else 0.0) + 0.006 * math.sin(k * 1.7 + 0.4)
        lv = [(z - (drop if i == len(levels) - 1 else 0.0), a, bb, c, d) for i, (z, a, bb, c, d) in enumerate(levels)]
        b.add(arc_panel(ang, span, lv, seg=6), "HeroBasic_Tunic")

    # Raised back yoke seam over the shoulders (subtle tailoring cue from the back view).
    yoke_ring = [
        (1.276, 0.1150, 0.1795, 0.1030, 0.1665),
        (1.280, 0.1195, 0.1835, 0.1030, 0.1665),
        (1.250, 0.1200, 0.1840, 0.1030, 0.1665),
    ]
    for ang_c in (math.radians(90.0), math.radians(270.0)):
        b.add(arc_panel(ang_c, math.radians(61.0), yoke_ring, seg=10), "HeroBasic_Tunic")

    # Front placket strip + three small buttons.
    placket_pts = [(0.101, 0.0, 1.318), (0.112, 0.0, 1.292), (0.118, 0.0, 1.250), (0.122, 0.0, 1.170),
                   (0.112, 0.0, 1.080), (0.098, 0.0, 0.995)]
    placket_ab = [(0.010, 0.004), (0.013, 0.005), (0.014, 0.005), (0.014, 0.005), (0.013, 0.005), (0.011, 0.004)]
    b.add(tube(placket_pts, placket_ab, ref_up=(0, 1, 0), segs=8), "HeroBasic_Tunic")
    for (bx, bz) in ((0.124, 1.268), (0.129, 1.170), (0.119, 1.075)):
        b.add(ellipsoid((bx, 0.0, bz), (0.008, 0.011, 0.011), segs=10, rings=6), "HeroBasic_Buckle")

    return finalize_mesh(b, arm_obj, "Spine", materials, coll)


def build_head(materials, arm_obj, coll):
    b = MeshBuilder("HeroBasic_Head")
    # Neck (skinned to Head so head turns carry it; overlaps into the collar and skull).
    b.add(loft_z([
        (1.310, -0.006, 0.0, 0.052, 0.054),
        (1.360, -0.006, 0.0, 0.050, 0.052),
        (1.440, -0.002, 0.0, 0.049, 0.051),
    ], segs=14), "HeroBasic_Skin")
    # Skull + jaw + chin.
    b.add(ellipsoid((0.012, 0.0, 1.478), (0.104, 0.093, 0.112), segs=20, rings=12), "HeroBasic_Skin")
    b.add(ellipsoid((0.031, 0.0, 1.410), (0.072, 0.075, 0.060), segs=18, rings=10), "HeroBasic_Skin")
    # Ears.
    for sgn in (1.0, -1.0):
        b.add(ellipsoid((-0.004, sgn * 0.092, 1.466), (0.021, 0.012, 0.032), segs=10, rings=7), "HeroBasic_Skin")
    # Nose bump.
    b.add(ellipsoid((0.108, 0.0, 1.447), (0.013, 0.011, 0.017), segs=10, rings=7), "HeroBasic_Skin")
    # Eyes, brows, mouth.
    for sgn in (1.0, -1.0):
        b.add(ellipsoid((0.098, sgn * 0.040, 1.468), (0.012, 0.016, 0.016), segs=12, rings=8), "HeroBasic_Feature")
        b.add(ellipsoid((0.100, sgn * 0.044, 1.490), (0.010, 0.022, 0.006), segs=10, rings=6), "HeroBasic_Feature")
    b.add(ellipsoid((0.100, 0.0, 1.404), (0.007, 0.017, 0.0035), segs=10, rings=6), "HeroBasic_Feature")
    return finalize_mesh(b, arm_obj, "Head", materials, coll)


def build_hair(materials, arm_obj, coll):
    b = MeshBuilder("HeroBasic_Hair")
    # Scalp cap + back volume (under-layer so no skin shows through the locks).
    b.add(ellipsoid((0.000, 0.0, 1.504), (0.112, 0.105, 0.104), segs=20, rings=12), "HeroBasic_Hair")
    b.add(ellipsoid((-0.040, 0.0, 1.470), (0.084, 0.098, 0.102), segs=18, rings=11), "HeroBasic_Hair")

    # Locks lying in / near the XZ plane (ref_up = +Y): ab = (in-plane thickness, Y width).
    y_up = (0.0, 1.0, 0.0)
    locks_xz = [
        # (1) center bang pressing down over the eyes (flat, wide, pointed tip)
        ([(0.038, 0.008, 1.568), (0.078, 0.008, 1.550), (0.102, 0.006, 1.518), (0.117, 0.004, 1.484), (0.126, 0.002, 1.452)],
         [(0.018, 0.034), (0.018, 0.039), (0.014, 0.034), (0.009, 0.023), (0.003, 0.006)]),
        # (2) inner bangs (left / right) at slightly different lengths for a hand-cut fringe
        ([(0.036, 0.046, 1.566), (0.074, 0.052, 1.548), (0.098, 0.055, 1.516), (0.111, 0.057, 1.483), (0.117, 0.059, 1.448)],
         [(0.016, 0.030), (0.017, 0.035), (0.013, 0.030), (0.008, 0.021), (0.003, 0.005)]),
        ([(0.036, -0.040, 1.566), (0.074, -0.046, 1.548), (0.099, -0.049, 1.517), (0.113, -0.051, 1.486), (0.119, -0.054, 1.455)],
         [(0.016, 0.030), (0.017, 0.035), (0.013, 0.030), (0.008, 0.021), (0.003, 0.005)]),
        # (3) outer bangs sweeping toward the temples
        ([(0.022, 0.078, 1.558), (0.054, 0.090, 1.540), (0.079, 0.098, 1.510), (0.096, 0.103, 1.478)],
         [(0.015, 0.026), (0.016, 0.031), (0.011, 0.025), (0.003, 0.006)]),
        ([(0.022, -0.074, 1.558), (0.054, -0.086, 1.540), (0.079, -0.094, 1.510), (0.097, -0.099, 1.476)],
         [(0.015, 0.026), (0.016, 0.031), (0.011, 0.025), (0.003, 0.006)]),
        # (4) crown lock sweeping up and back (sets the 1.62 m top silhouette)
        ([(0.030, 0.000, 1.572), (0.000, 0.002, 1.592), (-0.048, 0.005, 1.585), (-0.100, 0.008, 1.548)],
         [(0.027, 0.032), (0.026, 0.032), (0.018, 0.025), (0.004, 0.006)]),
        # (5) crown side spikes (pair): give the top a layered, tufted silhouette from the front
        ([(0.022, 0.028, 1.578), (0.008, 0.046, 1.598), (-0.028, 0.060, 1.600), (-0.070, 0.074, 1.580)],
         [(0.022, 0.028), (0.021, 0.028), (0.016, 0.022), (0.004, 0.006)]),
        ([(0.022, -0.026, 1.578), (0.008, -0.044, 1.598), (-0.028, -0.058, 1.600), (-0.070, -0.072, 1.580)],
         [(0.022, 0.028), (0.021, 0.028), (0.016, 0.022), (0.004, 0.006)]),
        # (6) upper-back swept spikes (pair)
        ([(-0.015, 0.036, 1.556), (-0.058, 0.054, 1.566), (-0.106, 0.068, 1.545), (-0.150, 0.080, 1.506)],
         [(0.025, 0.029), (0.024, 0.030), (0.016, 0.022), (0.004, 0.005)]),
        ([(-0.015, -0.032, 1.556), (-0.058, -0.048, 1.566), (-0.106, -0.062, 1.545), (-0.150, -0.074, 1.504)],
         [(0.025, 0.029), (0.024, 0.030), (0.016, 0.022), (0.004, 0.005)]),
        # (7) side-back spikes (pair) flaring past the ears
        ([(-0.045, 0.070, 1.528), (-0.085, 0.094, 1.520), (-0.115, 0.108, 1.490), (-0.138, 0.118, 1.452)],
         [(0.023, 0.027), (0.022, 0.028), (0.015, 0.020), (0.004, 0.005)]),
        ([(-0.045, -0.066, 1.528), (-0.085, -0.090, 1.520), (-0.115, -0.104, 1.490), (-0.138, -0.114, 1.452)],
         [(0.023, 0.027), (0.022, 0.028), (0.015, 0.020), (0.004, 0.005)]),
        # (8) back center lock falling to the nape
        ([(-0.060, 0.000, 1.535), (-0.100, 0.004, 1.500), (-0.125, 0.006, 1.455), (-0.130, 0.008, 1.405)],
         [(0.026, 0.034), (0.024, 0.034), (0.016, 0.024), (0.004, 0.006)]),
        # (9) nape pair falling toward the collar
        ([(-0.068, 0.042, 1.500), (-0.102, 0.050, 1.466), (-0.112, 0.056, 1.426), (-0.106, 0.060, 1.392)],
         [(0.022, 0.026), (0.020, 0.026), (0.013, 0.019), (0.004, 0.005)]),
        ([(-0.068, -0.040, 1.500), (-0.102, -0.048, 1.466), (-0.112, -0.054, 1.426), (-0.106, -0.058, 1.392)],
         [(0.022, 0.026), (0.020, 0.026), (0.013, 0.019), (0.004, 0.005)]),
        # (10) top-front corner tufts sweeping out to the temples (layered hairline seen from the front)
        ([(0.050, 0.034, 1.560), (0.058, 0.056, 1.578), (0.040, 0.076, 1.586), (0.012, 0.090, 1.574)],
         [(0.018, 0.026), (0.018, 0.028), (0.014, 0.022), (0.004, 0.006)]),
        ([(0.050, -0.034, 1.560), (0.058, -0.056, 1.578), (0.040, -0.076, 1.586), (0.012, -0.090, 1.574)],
         [(0.018, 0.026), (0.018, 0.028), (0.014, 0.022), (0.004, 0.006)]),
        # (11) temple tufts flaring outward above the ears
        ([(0.010, 0.086, 1.540), (0.012, 0.102, 1.520), (-0.008, 0.116, 1.496), (-0.036, 0.124, 1.468)],
         [(0.020, 0.022), (0.019, 0.022), (0.014, 0.017), (0.004, 0.005)]),
        ([(0.010, -0.086, 1.540), (0.012, -0.102, 1.520), (-0.008, -0.116, 1.496), (-0.036, -0.124, 1.468)],
         [(0.020, 0.022), (0.019, 0.022), (0.014, 0.017), (0.004, 0.005)]),
    ]
    for pts, ab in locks_xz:
        b.add(tube(pts, ab, ref_up=y_up, segs=8), "HeroBasic_Hair")

    # Sideburn locks in front of the ears (ref_up = +X): ab = (Y thickness, X width).
    for sgn in (1.0, -1.0):
        pts = [(0.022, sgn * 0.090, 1.535), (0.036, sgn * 0.103, 1.500), (0.040, sgn * 0.106, 1.462), (0.036, sgn * 0.100, 1.424)]
        ab = [(0.015, 0.026), (0.015, 0.026), (0.011, 0.019), (0.004, 0.006)]
        b.add(tube(pts, ab, ref_up=(1.0, 0.0, 0.0), segs=8), "HeroBasic_Hair")

    return finalize_mesh(b, arm_obj, "Head", materials, coll)


def build_ribbon(side, materials, arm_obj, coll):
    """Twin ivory ribbon hanging from under the back hair down to the calf (rigid to Ribbon_L / Ribbon_R)."""
    b = MeshBuilder("HeroBasic_Ribbon_" + side)
    sgn = 1.0 if side == "L" else -1.0
    if side == "L":
        pts = [(-0.098, 0.036, 1.452), (-0.130, 0.046, 1.380), (-0.162, 0.054, 1.260), (-0.198, 0.062, 1.120),
               (-0.230, 0.070, 0.960), (-0.256, 0.078, 0.800), (-0.266, 0.086, 0.640), (-0.256, 0.094, 0.520),
               (-0.268, 0.100, 0.420), (-0.278, 0.104, 0.362)]
    else:
        pts = [(-0.098, -0.036, 1.452), (-0.132, -0.048, 1.380), (-0.166, -0.058, 1.260), (-0.204, -0.066, 1.120),
               (-0.236, -0.074, 0.960), (-0.260, -0.080, 0.800), (-0.268, -0.084, 0.640), (-0.258, -0.088, 0.520),
               (-0.268, -0.092, 0.420), (-0.276, -0.094, 0.358)]
    ab = [(0.013, 0.010), (0.018, 0.007), (0.022, 0.006), (0.025, 0.006), (0.026, 0.006),
          (0.026, 0.006), (0.025, 0.006), (0.022, 0.006), (0.016, 0.005), (0.005, 0.004)]
    # ref_up = +X: a = width along Y, b = thickness along X.
    b.add(tube(pts, ab, ref_up=(1.0, 0.0, 0.0), segs=10), "HeroBasic_Ribbon")
    # Small ivory knot where the ribbon is tied under the back hair.
    b.add(ellipsoid((-0.098, sgn * 0.036, 1.456), (0.022, 0.024, 0.030), segs=12, rings=8), "HeroBasic_Ribbon")
    return finalize_mesh(b, arm_obj, "Ribbon_" + side, materials, coll)


def arm_frame(side):
    j = ARM_JOINTS[side]
    S, E, H = j["S"], j["E"], j["H"]
    u = (E - S)
    ul = u.length
    u.normalize()
    f = (H - E)
    fl = f.length
    f.normalize()
    return S, E, H, u, ul, f, fl, j["inward"], j["thumb"]


def build_arm_upper(side, materials, arm_obj, coll):
    """Shoulder cap + short sleeve with charcoal cuff + bare upper arm + elbow ball. Skinned to Arm_*."""
    b = MeshBuilder("HeroBasic_Arm_%s_Upper" % side)
    S, E, H, u, ul, f, fl, inward, thumb = arm_frame(side)
    up = Vector((0.0, 0.0, 1.0))

    # Deltoid / shoulder cap (tunic) bridging the torso and the sleeve.
    cap_c = S + Vector((0.0, inward * 0.032, -0.020))
    b.add(ellipsoid(tuple(cap_c), (0.063, 0.064, 0.059), segs=16, rings=10), "HeroBasic_Tunic")

    # Short sleeve.
    sl_pts = [S + u * (ul * t) for t in (0.03, 0.20, 0.38, 0.54)]
    sl_ab = [(0.061, 0.061), (0.062, 0.062), (0.059, 0.059), (0.056, 0.056)]
    b.add(tube(sl_pts, sl_ab, ref_up=(0, 1, 0), segs=14), "HeroBasic_Tunic")

    # Charcoal sleeve edge band.
    bd_pts = [S + u * (ul * t) for t in (0.47, 0.56, 0.63)]
    bd_ab = [(0.0605, 0.0605), (0.0635, 0.0635), (0.060, 0.060)]
    b.add(tube(bd_pts, bd_ab, ref_up=(0, 1, 0), segs=14), "HeroBasic_Trim")

    # Bare upper arm down to the elbow.
    sk_pts = [S + u * (ul * t) for t in (0.56, 0.68, 0.80, 0.92, 1.0)]
    sk_ab = [(0.052, 0.052), (0.050, 0.050), (0.047, 0.047), (0.045, 0.045), (0.044, 0.044)]
    b.add(tube(sk_pts, sk_ab, ref_up=(0, 1, 0), segs=14), "HeroBasic_Skin")
    # Elbow ball (covers the joint when Hand_* bends).
    b.add(ellipsoid(tuple(E), (0.046, 0.046, 0.046), segs=14, rings=9), "HeroBasic_Skin")

    return finalize_mesh(b, arm_obj, "Arm_" + side, materials, coll)


def build_arm_hand(side, materials, arm_obj, coll):
    """Black fingerless bracer + gloved palm + bare fingers. Skinned to Hand_*."""
    b = MeshBuilder("HeroBasic_Arm_%s_Hand" % side)
    S, E, H, u, ul, f, fl, inward, thumb = arm_frame(side)
    ez_ref = Vector((0.0, 0.0, 1.0))
    ey = ez_ref.cross(f).normalized()        # across the hand
    ez = f.cross(ey).normalized()            # back of the hand (outward/up)
    rot = Matrix((f, ey, ez)).transposed()   # columns = ex, ey, ez

    # Bracer (black leather) from just below the elbow to the wrist, flared cuff at the elbow side.
    br_pts = [E + f * (fl * t) for t in (0.06, 0.14, 0.34, 0.62, 0.86, 0.99)]
    br_ab = [(0.050, 0.050), (0.055, 0.055), (0.050, 0.050), (0.046, 0.046), (0.044, 0.044), (0.047, 0.044)]
    b.add(tube(br_pts, br_ab, ref_up=(0, 0, 1), segs=14), "HeroBasic_Bracer")

    # Gloved palm / back of hand.
    palm_c = H + f * 0.004
    b.add(ellipsoid(tuple(palm_c), (0.046, 0.037, 0.022), rot=rot, segs=14, rings=9), "HeroBasic_Bracer")

    # Four bare fingers (slightly curled).
    finger_y = (-0.027, -0.009, 0.009, 0.027)
    finger_len = (0.038, 0.045, 0.043, 0.036)
    for off, L in zip(finger_y, finger_len):
        base = palm_c + f * 0.036 + ey * off - ez * 0.002
        p1 = base + f * (L * 0.45) - ez * 0.006
        p2 = base + f * (L * 0.86) - ez * 0.020
        b.add(tube([base, p1, p2], [(0.0092, 0.0092), (0.0090, 0.0090), (0.0072, 0.0072)], ref_up=(0, 0, 1), segs=8), "HeroBasic_Skin")

    # Thumb on the inner side of the hand.
    tb = palm_c + f * 0.006 + ey * (0.030 * thumb) + ez * 0.006
    t1 = tb + f * 0.016 + ey * (0.015 * thumb) + ez * 0.005
    t2 = tb + f * 0.032 + ey * (0.022 * thumb) + ez * 0.003
    b.add(tube([tb, t1, t2], [(0.0115, 0.0115), (0.0105, 0.0105), (0.0082, 0.0082)], ref_up=(0, 0, 1), segs=8), "HeroBasic_Skin")

    return finalize_mesh(b, arm_obj, "Hand_" + side, materials, coll)


def build_pelvis_fill(materials, arm_obj, coll):
    b = MeshBuilder("HeroBasic_Legs_Pelvis")
    b.add(ellipsoid((0.0, 0.0, 0.862), (0.092, 0.146, 0.074), segs=18, rings=10), "HeroBasic_Pants")
    return finalize_mesh(b, arm_obj, "Pelvis", materials, coll)


def build_leg(side, materials, arm_obj, coll):
    """Baggy dark-red trousers gathered at the ankle + charcoal cuff band + black short boot with sole."""
    sgn = 1.0 if side == "L" else -1.0
    b = MeshBuilder("HeroBasic_Legs_" + side)
    cy = sgn * 0.110

    # Trousers: hidden at the hip under the skirt, ballooning through the thigh and gathered at the ankle.
    pant_rings = [
        (0.868, -0.004, sgn * 0.104, 0.092, 0.078),
        (0.800, -0.004, sgn * 0.106, 0.104, 0.092),
        (0.700, 0.000, sgn * 0.108, 0.115, 0.108),
        (0.600, 0.006, sgn * 0.110, 0.119, 0.112),
        (0.500, 0.008, sgn * 0.110, 0.109, 0.102),
        (0.400, 0.004, sgn * 0.110, 0.090, 0.084),
        (0.315, 0.000, sgn * 0.110, 0.064, 0.061),
        (0.262, 0.000, sgn * 0.110, 0.054, 0.052),
    ]
    b.add(loft_z(pant_rings, segs=18), "HeroBasic_Pants")

    # Charcoal gathered cuff band.
    b.add(loft_z([
        (0.212, 0.000, cy, 0.060, 0.058),
        (0.226, 0.000, cy, 0.066, 0.064),
        (0.252, 0.000, cy, 0.067, 0.065),
        (0.276, 0.000, cy, 0.064, 0.062),
        (0.286, 0.000, cy, 0.058, 0.056),
    ], segs=16), "HeroBasic_Trim")

    # Boot shaft.
    b.add(loft_z([
        (0.242, 0.000, cy, 0.056, 0.054),
        (0.190, 0.002, cy, 0.059, 0.056),
        (0.130, 0.004, cy, 0.064, 0.060),
        (0.080, 0.010, cy, 0.072, 0.062),
    ], segs=16), "HeroBasic_Boots")

    # Boot foot (heel -> toe) along +X, ref_up = +Z so ab = (half width Y, half height Z).
    foot_pts = [(-0.078, cy, 0.068), (-0.040, cy, 0.070), (0.020, cy, 0.066), (0.070, cy, 0.058), (0.115, cy, 0.052), (0.152, cy, 0.046), (0.168, cy, 0.044)]
    foot_ab = [(0.048, 0.040), (0.056, 0.046), (0.058, 0.040), (0.057, 0.030), (0.053, 0.024), (0.043, 0.018), (0.020, 0.012)]
    b.add(tube(foot_pts, foot_ab, ref_up=(0, 0, 1), segs=14), "HeroBasic_Boots")

    # Sole slab: superellipse footprint, bottom face strictly at Z = 0.
    b.add(loft_z([
        (0.000, 0.040, cy, 0.126, 0.061, 3.0),
        (0.008, 0.041, cy, 0.130, 0.064, 3.0),
        (0.030, 0.040, cy, 0.128, 0.062, 3.0),
    ], segs=20), "HeroBasic_BootSole")

    return finalize_mesh(b, arm_obj, "Leg_" + side, materials, coll)


def build_hero_meshes(arm_obj):
    coll = bpy.context.collection
    materials = {name: create_material(name, srgb(*rgb), roughness) for name, (rgb, roughness) in HERO_PALETTE.items()}
    objs = []
    objs.append(build_torso(materials, arm_obj, coll))
    objs.append(build_head(materials, arm_obj, coll))
    objs.append(build_hair(materials, arm_obj, coll))
    objs.append(build_ribbon("L", materials, arm_obj, coll))
    objs.append(build_ribbon("R", materials, arm_obj, coll))
    for side in ("R", "L"):
        objs.append(build_arm_upper(side, materials, arm_obj, coll))
        objs.append(build_arm_hand(side, materials, arm_obj, coll))
    objs.append(build_pelvis_fill(materials, arm_obj, coll))
    for side in ("L", "R"):
        objs.append(build_leg(side, materials, arm_obj, coll))
    return objs


# --------------------------------------------------------------------------------------
# Animations (5 actions on NLA tracks; Root bone never translates)
# --------------------------------------------------------------------------------------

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
    return action


def build_animations(arm_obj):
    # Root bone never translates in any clip; locomotion displacement belongs to the gameplay layer.
    idle_start = {"Spine": (0.0, 0.0, 0.0), "Head": (0.0, 0.0, 0.0), "Arm_R": (0.0, 0.0, 0.0), "Arm_L": (0.0, 0.0, 0.0),
                  "Ribbon_L": (0.0, 0.0, 0.0), "Ribbon_R": (0.0, 0.0, 0.0)}
    idle_mid = {"Spine": (0.0, 3.0, 0.0), "Head": (2.0, -2.0, 0.0), "Arm_R": (0.0, -4.0, 0.0), "Arm_L": (0.0, 3.0, 0.0),
                "Ribbon_L": (0.0, 6.0, 3.0), "Ribbon_R": (0.0, 4.0, -3.0)}
    add_pose_action(arm_obj, "idle", [(1, idle_start), (18, idle_mid), (36, idle_start)])

    run_a = {"Spine": (0.0, 11.0, 0.0), "Head": (5.0, -4.0, 0.0), "Leg_L": (0.0, 30.0, 0.0), "Leg_R": (0.0, -30.0, 0.0),
             "Arm_R": (0.0, -18.0, 0.0), "Arm_L": (0.0, 18.0, 0.0), "Ribbon_L": (0.0, 28.0, 6.0), "Ribbon_R": (0.0, 22.0, -6.0)}
    run_b = {"Spine": (0.0, 13.0, 0.0), "Head": (6.0, -4.0, 0.0), "Leg_L": (0.0, -30.0, 0.0), "Leg_R": (0.0, 30.0, 0.0),
             "Arm_R": (0.0, 18.0, 0.0), "Arm_L": (0.0, -14.0, 0.0), "Ribbon_L": (0.0, 20.0, -4.0), "Ribbon_R": (0.0, 30.0, 4.0)}
    add_pose_action(arm_obj, "run", [(1, run_a), (10, run_b), (20, run_a)])

    add_pose_action(arm_obj, "jump", [
        (1, {"Spine": (0.0, -6.0, 0.0), "Head": (-4.0, 4.0, 0.0), "Leg_L": (0.0, 26.0, 0.0), "Leg_R": (0.0, -16.0, 0.0),
             "Arm_R": (0.0, -24.0, 0.0), "Ribbon_L": (0.0, 34.0, 5.0), "Ribbon_R": (0.0, 34.0, -5.0)}),
        (16, {"Spine": (0.0, 5.0, 0.0), "Head": (3.0, -3.0, 0.0), "Leg_L": (0.0, -12.0, 0.0), "Leg_R": (0.0, 18.0, 0.0),
              "Arm_R": (0.0, 10.0, 0.0), "Ribbon_L": (0.0, -12.0, 3.0), "Ribbon_R": (0.0, -12.0, -3.0)}),
    ])

    add_pose_action(arm_obj, "attack", [
        (1, {"Spine": (0.0, -10.0, -14.0), "Head": (0.0, 4.0, 8.0), "Arm_R": (-18.0, -55.0, -20.0), "Arm_L": (0.0, -12.0, 10.0),
             "Ribbon_L": (0.0, 12.0, -10.0), "Ribbon_R": (0.0, 12.0, -10.0)}),
        (8, {"Spine": (0.0, 16.0, 18.0), "Head": (0.0, -6.0, -8.0), "Arm_R": (16.0, 68.0, 26.0), "Arm_L": (0.0, -18.0, -12.0),
             "Ribbon_L": (0.0, 30.0, 16.0), "Ribbon_R": (0.0, 26.0, 12.0)}),
        (22, {"Spine": (0.0, 0.0, 0.0), "Head": (0.0, 0.0, 0.0), "Arm_R": (0.0, 0.0, 0.0), "Arm_L": (0.0, 0.0, 0.0),
              "Ribbon_L": (0.0, 0.0, 0.0), "Ribbon_R": (0.0, 0.0, 0.0)}),
    ])

    guard_start = {"Spine": (0.0, -6.0, 12.0), "Head": (0.0, 4.0, -6.0), "Arm_L": (12.0, 38.0, -22.0), "Arm_R": (0.0, -26.0, 10.0),
                   "Ribbon_L": (0.0, 8.0, 4.0), "Ribbon_R": (0.0, 6.0, -4.0)}
    guard_mid = {"Spine": (0.0, -5.0, 12.0), "Head": (0.0, 4.0, -6.0), "Arm_L": (12.0, 38.0, -22.0), "Arm_R": (0.0, -26.0, 10.0),
                 "Ribbon_L": (0.0, 11.0, 6.0), "Ribbon_R": (0.0, 9.0, -2.0)}
    add_pose_action(arm_obj, "guard", [(1, guard_start), (20, guard_mid), (40, guard_start)])


# --------------------------------------------------------------------------------------
# Verification report
# --------------------------------------------------------------------------------------

def action_fcurves(action):
    fcs = []
    try:
        fcs = list(action.fcurves)
    except Exception:
        fcs = []
    if not fcs:
        for layer in getattr(action, "layers", []):
            for strip in layer.strips:
                for cb in strip.channelbags:
                    fcs.extend(cb.fcurves)
    return fcs


def verify_hero(arm_obj, mesh_objs):
    print("=" * 72)
    print("HERO_BASIC SELF-CHECK")
    ok = True

    # 1) Bones and parenting.
    bones = arm_obj.data.bones
    for name, parent in REQUIRED_BONES:
        b = bones.get(name)
        if b is None:
            print("  [FAIL] missing bone: %s" % name)
            ok = False
            continue
        actual = b.parent.name if b.parent else None
        if actual != parent:
            print("  [FAIL] bone %s parent=%s expected=%s" % (name, actual, parent))
            ok = False
    print("  bones (%d): %s" % (len(bones), ", ".join("%s<-%s" % (b.name, b.parent.name if b.parent else "-") for b in bones)))
    for s in ("WeaponSocket", "ShieldSocket"):
        b = bones[s]
        hv, tv = b.head_local, b.tail_local
        print("  socket %-13s head=(%.3f, %.3f, %.3f) tail=(%.3f, %.3f, %.3f) dir=(%.2f, %.2f, %.2f)" % (
            s, hv.x, hv.y, hv.z, tv.x, tv.y, tv.z, tv.x - hv.x, tv.y - hv.y, tv.z - hv.z))
        if abs(tv.x - hv.x) > 1e-4 or abs(tv.y - hv.y) > 1e-4 or tv.z <= hv.z:
            print("  [FAIL] %s must point straight up" % s)
            ok = False
    rootb = bones["Root"]
    print("  Root rest head=(%.4f, %.4f, %.4f)" % (rootb.head_local.x, rootb.head_local.y, rootb.head_local.z))
    if rootb.head_local.length > 1e-5:
        print("  [FAIL] Root bone rest origin is not at (0,0,0)")
        ok = False

    # 2) Bounding box + triangle count + mesh names.
    mn = Vector((1e9, 1e9, 1e9))
    mx = Vector((-1e9, -1e9, -1e9))
    tris = 0
    print("  meshes:")
    for o in mesh_objs:
        me = o.data
        me.calc_loop_triangles()
        t = len(me.loop_triangles)
        tris += t
        zs = [v.co.z for v in me.vertices]
        ys = [v.co.y for v in me.vertices]
        xs = [v.co.x for v in me.vertices]
        for v in me.vertices:
            mn.x = min(mn.x, v.co.x); mn.y = min(mn.y, v.co.y); mn.z = min(mn.z, v.co.z)
            mx.x = max(mx.x, v.co.x); mx.y = max(mx.y, v.co.y); mx.z = max(mx.z, v.co.z)
        grp = [g.name for g in o.vertex_groups]
        mods = [m.type for m in o.modifiers]
        print("    %-26s tris=%5d bone=%-8s z=[%.3f, %.3f] mats=%d mods=%s" % (o.name, t, ",".join(grp), min(zs), max(zs), len(me.materials), mods))
        if not (o.name.startswith(("HeroBasic_Head", "HeroBasic_Hair", "HeroBasic_Ribbon_", "HeroBasic_Torso", "HeroBasic_Arm_", "HeroBasic_Legs_"))):
            print("  [FAIL] mesh name prefix: %s" % o.name)
            ok = False
    print("  bbox: X=[%.3f, %.3f] depth=%.3f m | Y=[%.3f, %.3f] width=%.3f m | Z=[%.3f, %.3f] height=%.3f m" % (
        mn.x, mx.x, mx.x - mn.x, mn.y, mx.y, mx.y - mn.y, mn.z, mx.z, mx.z - mn.z))
    print("  triangles: %d (budget 20000)  %s" % (tris, "OK" if tris <= 20000 else "OVER BUDGET"))
    if tris > 20000:
        ok = False
    if abs(mn.z) > 0.001:
        print("  [FAIL] lowest vertex not on Z=0 (min z=%.4f)" % mn.z)
        ok = False
    if abs(mx.z - HERO_HEIGHT) > 0.012:
        print("  [WARN] top of model %.3f differs from %.2f" % (mx.z, HERO_HEIGHT))

    # 3) Actions: names, frame ranges, loop seams, zero Root translation.
    scene = bpy.context.scene
    print("  fps: %d" % scene.render.fps)
    nla_names = [t.name for t in arm_obj.animation_data.nla_tracks]
    print("  nla tracks: %s" % nla_names)
    for name in ACTION_ORDER:
        act = bpy.data.actions.get(name)
        if act is None:
            print("  [FAIL] missing action %s" % name)
            ok = False
            continue
        fcs = action_fcurves(act)
        frames = sorted({round(kp.co[0]) for fc in fcs for kp in fc.keyframe_points})
        root_fcs = [fc for fc in fcs if 'pose.bones["Root"]' in fc.data_path]
        root_loc_fcs = [fc for fc in root_fcs if fc.data_path.endswith(".location")]
        root_max_abs = 0.0
        for fc in root_fcs:
            for kp in fc.keyframe_points:
                root_max_abs = max(root_max_abs, abs(kp.co[1]) if fc.data_path.endswith(".location") else 0.0)
        loop_ok = True
        if name in LOOP_ACTIONS:
            for fc in fcs:
                kps = sorted(fc.keyframe_points, key=lambda k: k.co[0])
                if abs(kps[0].co[1] - kps[-1].co[1]) > 1e-5:
                    loop_ok = False
        track = next((t for t in arm_obj.animation_data.nla_tracks if t.name == name), None)
        strip = track.strips[0] if track and len(track.strips) else None
        print("  action %-6s frames=%d..%d (%.3fs) fcurves=%d root_loc_fcurves=%d root_loc_max=%.4f loop_first_last_equal=%s strip=%s" % (
            name, frames[0], frames[-1], (frames[-1] - frames[0]) / 60.0, len(fcs), len(root_loc_fcs), root_max_abs, loop_ok,
            ("%g..%g" % (strip.frame_start, strip.frame_end)) if strip else "MISSING"))
        if root_loc_fcs or root_max_abs > 1e-6:
            print("  [FAIL] Root translates in action %s" % name)
            ok = False
        if name in LOOP_ACTIONS and not loop_ok:
            print("  [FAIL] loop action %s first/last keys differ" % name)
            ok = False
        if strip is None:
            ok = False

    # 4) Materials.
    names = sorted(m.name for m in bpy.data.materials if m.users > 0)
    print("  materials (%d): %s" % (len(names), ", ".join(names)))
    for m in bpy.data.materials:
        if m.users == 0:
            continue
        if not m.name.startswith("HeroBasic_"):
            print("  [FAIL] material prefix: %s" % m.name)
            ok = False
        if m.node_tree is not None:
            bsdf = m.node_tree.nodes.get("Principled BSDF")
            col = bsdf.inputs["Base Color"].default_value
            print("    %-24s base=(%.3f, %.3f, %.3f) rough=%.2f" % (m.name, col[0], col[1], col[2], bsdf.inputs["Roughness"].default_value))
    print("  RESULT: %s" % ("ALL CHECKS PASSED" if ok else "CHECKS FAILED"))
    print("=" * 72)
    return ok


# --------------------------------------------------------------------------------------
# Preview rendering (Cycles CPU): 4 tiles composited into a 2x2 labelled sheet
# --------------------------------------------------------------------------------------

def find_cjk_font():
    for fname in ("msyhbd.ttc", "msyh.ttc", "simhei.ttf", "simsun.ttc"):
        p = os.path.join("C:/Windows/Fonts", fname)
        if os.path.exists(p):
            try:
                return bpy.data.fonts.load(p)
            except Exception:
                pass
    return None


def look_at(obj, target):
    d = Vector(target) - obj.location
    obj.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()


def add_sun(collection, name, direction, strength, color=(1.0, 1.0, 1.0), angle_deg=6.0):
    data = bpy.data.lights.new(name, type="SUN")
    data.energy = strength
    data.color = color
    data.angle = math.radians(angle_deg)
    obj = bpy.data.objects.new(name, data)
    collection.objects.link(obj)
    obj.rotation_euler = Vector(direction).normalized().to_track_quat("-Z", "Y").to_euler()
    return obj


def compose_tiles(tile_paths, cols, rows, out_path):
    tiles = []
    for p in tile_paths:
        im = bpy.data.images.load(p, check_existing=False)
        im.colorspace_settings.name = "Non-Color"
        w, h = im.size
        buf = np.empty(w * h * 4, dtype=np.float32)
        im.pixels.foreach_get(buf)
        tiles.append(buf.reshape(h, w, 4))
        bpy.data.images.remove(im)
    th, tw = tiles[0].shape[0], tiles[0].shape[1]
    sheet = np.ones((rows * th, cols * tw, 4), dtype=np.float32)
    for idx, arr in enumerate(tiles):
        r = idx // cols
        c = idx % cols
        y0 = (rows - 1 - r) * th
        x0 = c * tw
        sheet[y0:y0 + th, x0:x0 + tw, :] = arr
    img = bpy.data.images.new("__sheet", width=cols * tw, height=rows * th, alpha=False, float_buffer=False)
    img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(sheet.ravel())
    img.filepath_raw = out_path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def render_hero_preview(hero_arm, mesh_objs, repo_root, samples):
    scene = bpy.context.scene
    tile_dir = os.path.join(repo_root, "videos", "_ref_hero")
    out_dir = os.path.join(repo_root, "docs", "art", "models")
    os.makedirs(tile_dir, exist_ok=True)
    os.makedirs(out_dir, exist_ok=True)

    studio = bpy.data.collections.new("PreviewStudio")
    scene.collection.children.link(studio)

    # Preview always shows the neutral bind pose: silence NLA evaluation (assets are already saved/exported).
    if hero_arm.animation_data is not None:
        for t in hero_arm.animation_data.nla_tracks:
            t.mute = True
    for pb in hero_arm.pose.bones:
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
        pb.location = Vector((0.0, 0.0, 0.0))
        pb.scale = Vector((1.0, 1.0, 1.0))
    bpy.context.view_layer.update()

    # Render settings.
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 800
    scene.render.resolution_y = 1000
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0

    # World backdrop.
    world = bpy.data.worlds.new("PreviewWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = srgb(196, 190, 182)
    bg.inputs["Strength"].default_value = 0.55
    scene.world = world

    # Floor (shows contact shadow in the iso tile).
    floor_mat = create_material("PreviewFloorMat", srgb(219, 214, 207), 0.9)
    floor_mesh = bpy.data.meshes.new("PreviewFloor")
    s = 40.0
    floor_mesh.from_pydata([(-s, -s, -0.002), (s, -s, -0.002), (s, s, -0.002), (-s, s, -0.002)], [], [(0, 1, 2, 3)])
    floor_mesh.materials.append(floor_mat)
    floor = bpy.data.objects.new("PreviewFloor", floor_mesh)
    studio.objects.link(floor)

    add_sun(studio, "PreviewKey", (-0.42, 0.55, -0.72), 2.1, color=(1.0, 0.97, 0.93), angle_deg=8.0)
    add_sun(studio, "PreviewFill", (0.55, -0.45, -0.55), 0.75, color=(0.88, 0.92, 1.0), angle_deg=20.0)
    add_sun(studio, "PreviewTop", (0.0, 0.05, -1.0), 0.45)

    # Camera + labels.
    cam_data = bpy.data.cameras.new("PreviewCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 2.0
    cam_data.clip_start = 0.05
    cam_data.clip_end = 60.0
    cam = bpy.data.objects.new("PreviewCam", cam_data)
    studio.objects.link(cam)
    scene.camera = cam

    font = find_cjk_font()
    label_mat = create_material("PreviewLabelMat", (0.01, 0.01, 0.012, 1.0), 1.0)
    nt = label_mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    if bsdf is not None:
        bsdf.inputs["Emission Color"].default_value = (0.035, 0.035, 0.040, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 1.0

    def add_label(text, loc, size=0.058):
        cu = bpy.data.curves.new("PreviewLabel", "FONT")
        cu.body = text
        if font is not None:
            cu.font = font
        cu.size = size
        cu.align_x = "LEFT"
        cu.align_y = "BOTTOM"
        cu.materials.append(label_mat)
        ob = bpy.data.objects.new("PreviewLabel", cu)
        studio.objects.link(ob)
        ob.parent = cam
        ob.location = loc
        return ob

    if font is not None:
        labels = ["正面 FRONT (+X)", "侧面 SIDE (武器手 -Y)", "背面 BACK (-X)", "斜 45° 俯视 ISO"]
    else:
        labels = ["FRONT (+X)", "SIDE (weapon hand -Y)", "BACK (-X)", "ISO 45 DEG TOP-DOWN"]
    label_objs = [add_label(t, (-0.765, -0.972, -2.0)) for t in labels]

    target = Vector((0.03, 0.0, 0.84))
    specs = [
        (Vector((4.2, 0.0, 0.84)), target, 2.0),
        (Vector((0.03, -4.2, 0.84)), target, 2.0),
        (Vector((-4.2, 0.0, 0.84)), target, 2.0),
        (Vector((0.03, 0.0, 0.82)) + Vector((0.5, -0.5, 0.70710678)) * 4.2, Vector((0.03, 0.0, 0.80)), 2.05),
    ]
    tile_paths = []
    for i, (pos, tgt, oscale) in enumerate(specs):
        cam.location = pos
        look_at(cam, tgt)
        cam_data.ortho_scale = oscale
        for j, lo in enumerate(label_objs):
            lo.hide_render = (j != i)
        tile = os.path.join(tile_dir, "hero_basic_tile_%d.png" % i)
        scene.render.filepath = tile
        bpy.ops.render.render(write_still=True)
        tile_paths.append(tile)
        print("  rendered %s" % tile)

    out_path = os.path.join(out_dir, "hero_basic_preview.png")
    compose_tiles(tile_paths, 2, 2, out_path)
    print("  preview sheet: %s" % out_path)


def render_pose_check(hero_arm, repo_root, samples):
    """Render key frames of all five actions into videos/_ref_hero/hero_basic_pose_check.png (not a deliverable)."""
    scene = bpy.context.scene
    tile_dir = os.path.join(repo_root, "videos", "_ref_hero")
    os.makedirs(tile_dir, exist_ok=True)
    cam = bpy.data.objects["PreviewCam"]
    cam_data = cam.data
    cam_data.ortho_scale = 2.15
    target = Vector((0.03, 0.0, 0.82))
    specs = [("idle", 18), ("run", 1), ("run", 10), ("jump", 16), ("attack", 1), ("attack", 8), ("guard", 20), ("guard", 1), ("idle", 1)]
    scene.render.resolution_x = 600
    scene.render.resolution_y = 760
    scene.cycles.samples = max(16, samples // 2)
    for j, lo in enumerate([o for o in bpy.data.objects if o.name.startswith("PreviewLabel")]):
        lo.hide_render = True
    anim = hero_arm.animation_data
    for t in anim.nla_tracks:
        t.mute = True
    paths = []
    for idx, (act_name, frame) in enumerate(specs):
        act = bpy.data.actions[act_name]
        anim.action = act
        if hasattr(anim, "action_slot") and len(getattr(act, "slots", [])) > 0:
            anim.action_slot = act.slots[0]
        scene.frame_set(frame)
        cam.location = target + Vector((0.5, -0.5, 0.70710678)) * 4.2
        look_at(cam, target)
        tile = os.path.join(tile_dir, "hero_basic_pose_%d.png" % idx)
        scene.render.filepath = tile
        bpy.ops.render.render(write_still=True)
        paths.append(tile)
    compose_tiles(paths, 3, 3, os.path.join(tile_dir, "hero_basic_pose_check.png"))
    anim.action = None
    for t in anim.nla_tracks:
        t.mute = False
    scene.frame_set(1)


# --------------------------------------------------------------------------------------
# Main
# --------------------------------------------------------------------------------------

def main():
    args = parse_args()
    blend_dir = os.path.join(REPO_ROOT, "art_src", "models", "hero_basic")
    glb_dir = os.path.join(REPO_ROOT, "assets", "models", "hero_basic")
    os.makedirs(blend_dir, exist_ok=True)
    os.makedirs(glb_dir, exist_ok=True)
    blend_path = os.path.join(blend_dir, "hero_basic.blend")
    glb_path = os.path.join(glb_dir, "hero_basic.glb")

    clear_scene()
    scene = bpy.context.scene
    scene.render.fps = 60
    scene.frame_start = 1
    scene.frame_end = 40

    arm_obj = build_armature()
    mesh_objs = build_hero_meshes(arm_obj)
    build_animations(arm_obj)
    scene.frame_set(1)

    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    bpy.ops.export_scene.gltf(
        filepath=glb_path,
        export_format="GLB",
        export_yup=True,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_skins=True,
    )
    print("Exported hero_basic:\n  BLEND: %s\n  GLB:   %s" % (blend_path, glb_path))

    ok = verify_hero(arm_obj, mesh_objs)

    if args["preview"]:
        render_hero_preview(arm_obj, mesh_objs, REPO_ROOT, args["samples"])
        if args["pose_check"]:
            render_pose_check(arm_obj, REPO_ROOT, args["samples"])

    if not ok:
        sys.exit(1)


if __name__ == "__main__":
    main()

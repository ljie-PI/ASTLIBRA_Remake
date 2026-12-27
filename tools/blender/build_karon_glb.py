"""Reproducible Blender 5.3 script to build the karon crow companion model.

Generates:
  - art_src/models/karon/karon.blend      (editable source, excluded from Godot import via art_src/.gdignore)
  - assets/models/karon/karon.glb         (glTF 2.0 export, animated + skinned)
  - docs/art/models/karon_preview.png     (idle standing + fly poses, front / side / iso 45-degree sheet)

Conventions:
  - Standing height ~0.44 m (27% of the 1.62 m hero). Origin (0, 0, 0) at the claw baseline center.
  - Faces +X. Up is +Z. Left wing = +Y, right wing = -Y (same handedness as the hero).
  - Rest / bind pose = standing crow with folded wings (natural idle silhouette).
  - Independent bird rig: Root / Body / Head / Tail / Leg_L / Leg_R /
    Wing_L -> Wing_L_Mid -> Wing_L_Tip, Wing_R -> Wing_R_Mid -> Wing_R_Tip (segments used for folding).
  - Actions on NLA tracks: idle (folded standing, loop 1..48), fly (in-place wing flap, loop 1..25).
    Root bone never translates; the model root node never moves.
  - Materials: Principled BSDF base color only (roughness 0.8), names prefixed Karon_.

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
from mathutils import Matrix, Quaternion, Vector

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

REQUIRED_BONES = [
    ("Root", None),
    ("Body", "Root"),
    ("Head", "Body"),
    ("Tail", "Body"),
    ("Wing_L", "Body"),
    ("Wing_L_Mid", "Wing_L"),
    ("Wing_L_Tip", "Wing_L_Mid"),
    ("Wing_R", "Body"),
    ("Wing_R_Mid", "Wing_R"),
    ("Wing_R_Tip", "Wing_R_Mid"),
    ("Leg_L", "Root"),
    ("Leg_R", "Root"),
]
ACTION_ORDER = ["idle", "fly"]
LOOP_ACTIONS = {"idle", "fly"}

# Spread wing chain target directions (world space, from the shoulder outward) used by the fly pose.
SPREAD_DIRS = {
    ("L", ""): Vector((-0.054, 0.985, 0.161)),
    ("L", "_Mid"): Vector((-0.342, 0.937, 0.033)),
    ("L", "_Tip"): Vector((-0.404, 0.909, -0.121)),
    ("R", ""): Vector((-0.054, -0.985, 0.161)),
    ("R", "_Mid"): Vector((-0.342, -0.937, 0.033)),
    ("R", "_Tip"): Vector((-0.404, -0.909, -0.121)),
}


def parse_args():
    argv = sys.argv
    extra = argv[argv.index("--") + 1:] if "--" in argv else []
    samples = 48
    if "--samples" in extra:
        samples = int(extra[extra.index("--samples") + 1])
    return {"preview": "--no-preview" not in extra, "samples": samples}


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def srgb(r, g, b, a=1.0):
    def c(v):
        v = v / 255.0
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    return (c(r), c(g), c(b), a)


KARON_PALETTE = {
    # name: (sRGB 0-255, roughness, comment)
    "Karon_Body": ((33, 34, 42), 0.80),        # near-black body / head / neck feathers
    "Karon_Wing": ((52, 52, 63), 0.80),        # charcoal wing coverts and flight feathers
    "Karon_Belly": ((74, 78, 106), 0.80),      # muted blue-violet grey breast / belly / throat
    "Karon_Tail": ((41, 42, 55), 0.80),        # dark blue-charcoal tail fan
    "Karon_Beak": ((62, 67, 78), 0.80),        # dark slate beak
    "Karon_Leg": ((40, 39, 44), 0.80),         # legs, toes and claws
    "Karon_Eye": ((10, 10, 13), 0.80),         # eyes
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
# Procedural mesh builders (same toolkit as build_hero_basic_glb.py)
# --------------------------------------------------------------------------------------

def _sp(theta, p):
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


def tube(points, ab, ref_up=(0, 0, 1), segs=10, power=2.0, caps=True):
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


def feather(root, tip, half_w, half_t=0.007, sag=-0.008, segs=8):
    """A single layered feather: root -> tip, half_w = half width across the vane, half_t = half thickness.
    ref_up = +Y so a (side) lies in the feather's XZ bending plane and b (up) spans the vane width."""
    root = Vector(root)
    tip = Vector(tip)
    p1 = root.lerp(tip, 0.34) + Vector((0.0, 0.0, sag * 0.45))
    p2 = root.lerp(tip, 0.70) + Vector((0.0, 0.0, sag))
    pts = [root, p1, p2, tip]
    ab = [(half_t, half_w * 0.42), (half_t, half_w * 0.92), (half_t * 0.9, half_w), (half_t * 0.35, half_w * 0.10)]
    return tube(pts, ab, ref_up=(0, 1, 0), segs=segs)


def finalize_mesh(builder, arm_obj, bone_name, materials, collection):
    mesh = bpy.data.meshes.new(builder.name)
    mesh.from_pydata(builder.verts, [], builder.faces)
    for mname in builder.mat_names:
        mesh.materials.append(materials[mname])
    for poly, mi, sm in zip(mesh.polygons, builder.face_mat, builder.face_smooth):
        poly.material_index = mi
        poly.use_smooth = sm
    mesh.update()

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
# Armature: independent bird rig (rest pose = folded wings standing)
# --------------------------------------------------------------------------------------

WING_REST = {
    # side/segment: (head, tail) -- must match build_armature()
    # Folded wing is a closed fan hugging the body flank: humerus -> forearm -> hand all sweep back and down.
    ("L", ""): ((0.018, 0.042, 0.302), (-0.062, 0.064, 0.290)),
    ("L", "_Mid"): ((-0.062, 0.064, 0.290), (-0.128, 0.072, 0.246)),
    ("L", "_Tip"): ((-0.128, 0.072, 0.246), (-0.244, 0.078, 0.145)),
}


def build_armature():
    arm_data = bpy.data.armatures.new("KaronRigData")
    arm_obj = bpy.data.objects.new("KaronRig", arm_data)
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

    root = add_bone("Root", (0.0, 0.0, 0.0), (0.0, 0.0, 0.06))
    body = add_bone("Body", (-0.020, 0.0, 0.150), (0.040, 0.0, 0.300), root)
    add_bone("Head", (0.052, 0.0, 0.330), (0.105, 0.0, 0.400), body)
    add_bone("Tail", (-0.085, 0.0, 0.185), (-0.265, 0.0, 0.070), body)

    for side, sgn in (("L", 1.0), ("R", -1.0)):
        parent = body
        for seg in ("", "_Mid", "_Tip"):
            h, t = WING_REST[("L", seg)]
            h = (h[0], h[1] * sgn, h[2])
            t = (t[0], t[1] * sgn, t[2])
            b = add_bone("Wing_%s%s" % (side, seg), h, t, parent)
            parent = b

    add_bone("Leg_L", (-0.008, 0.030, 0.132), (-0.009, 0.032, 0.012), root)
    add_bone("Leg_R", (-0.008, -0.030, 0.132), (-0.009, -0.032, 0.012), root)

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


# --------------------------------------------------------------------------------------
# Karon geometry
# --------------------------------------------------------------------------------------

BODY_C = Vector((-0.015, 0.0, 0.240))
BODY_D = Vector((0.60, 0.0, 0.80))            # long axis of the body (tail base -> chest)
BODY_FRONT = Vector((0.80, 0.0, -0.60))       # belly normal
BODY_ROT = Matrix((BODY_D, Vector((0.0, -1.0, 0.0)), BODY_FRONT)).transposed()


def body_local(x, y, z):
    """Point in body-ellipsoid local coordinates -> world."""
    return tuple(BODY_C + BODY_D * x + Vector((0.0, -y, 0.0)) + BODY_FRONT * z)


def build_body(materials, arm_obj, coll):
    b = MeshBuilder("Karon_Body")
    b.add(ellipsoid(tuple(BODY_C), (0.118, 0.062, 0.070), rot=BODY_ROT, segs=20, rings=12), "Karon_Body")
    # Blue-violet grey breast, throat ruff and lower belly layers proud of the near-black body.
    b.add(ellipsoid(body_local(0.026, 0.0, 0.040), (0.084, 0.046, 0.037), rot=BODY_ROT, segs=18, rings=10), "Karon_Belly")
    b.add(ellipsoid(body_local(0.062, 0.0, 0.032), (0.036, 0.035, 0.029), rot=BODY_ROT, segs=16, rings=9), "Karon_Belly")
    b.add(ellipsoid(body_local(-0.032, 0.0, 0.042), (0.060, 0.042, 0.031), rot=BODY_ROT, segs=16, rings=9), "Karon_Belly")
    return finalize_mesh(b, arm_obj, "Body", materials, coll)


def build_head(materials, arm_obj, coll):
    b = MeshBuilder("Karon_Head")
    # Feathered neck rising from the body.
    b.add(tube([(0.045, 0.0, 0.312), (0.062, 0.0, 0.346), (0.080, 0.0, 0.376)],
               [(0.040, 0.040), (0.038, 0.038), (0.036, 0.036)], ref_up=(0, 1, 0), segs=14), "Karon_Body")
    # Head + sleek crown feather layer (sets the ~0.44 m standing height, narrower than the skull).
    b.add(ellipsoid((0.084, 0.0, 0.385), (0.052, 0.041, 0.044), segs=18, rings=11), "Karon_Body")
    crown_rot = Matrix.Rotation(math.radians(-12.0), 3, "Y")
    b.add(ellipsoid((0.062, 0.0, 0.4135), (0.046, 0.032, 0.022), rot=crown_rot, segs=16, rings=9), "Karon_Body")
    # Nape feathers sweeping back and down (short pointed locks).
    b.add(feather((0.058, 0.018, 0.402), (0.014, 0.026, 0.388), half_w=0.024, half_t=0.010, sag=-0.002, segs=8), "Karon_Body")
    b.add(feather((0.058, -0.018, 0.402), (0.014, -0.026, 0.388), half_w=0.024, half_t=0.010, sag=-0.002, segs=8), "Karon_Body")
    b.add(feather((0.054, 0.0, 0.408), (0.002, 0.0, 0.398), half_w=0.028, half_t=0.011, sag=-0.002, segs=8), "Karon_Body")
    # Eyes.
    for sgn in (1.0, -1.0):
        b.add(ellipsoid((0.110, sgn * 0.033, 0.394), (0.0085, 0.0060, 0.0085), segs=10, rings=7), "Karon_Eye")
    # Beak: upper mandible with a slight hook, shorter lower mandible.
    b.add(tube([(0.114, 0.0, 0.390), (0.147, 0.0, 0.395), (0.174, 0.0, 0.394), (0.195, 0.0, 0.388), (0.206, 0.0, 0.378)],
               [(0.022, 0.020), (0.018, 0.016), (0.013, 0.012), (0.008, 0.007), (0.002, 0.002)], ref_up=(0, 0, 1), segs=12), "Karon_Beak")
    b.add(tube([(0.114, 0.0, 0.378), (0.144, 0.0, 0.380), (0.170, 0.0, 0.379), (0.190, 0.0, 0.376), (0.198, 0.0, 0.372)],
               [(0.016, 0.009), (0.012, 0.007), (0.008, 0.005), (0.005, 0.0035), (0.0015, 0.0015)], ref_up=(0, 0, 1), segs=10), "Karon_Beak")
    return finalize_mesh(b, arm_obj, "Head", materials, coll)


def build_tail(materials, arm_obj, coll):
    b = MeshBuilder("Karon_Tail")
    feathers = [
        ((-0.080, 0.000, 0.196), (-0.296, 0.000, 0.040), 0.036, -0.012),
        ((-0.076, 0.020, 0.198), (-0.290, 0.024, 0.046), 0.032, -0.011),
        ((-0.076, -0.020, 0.198), (-0.290, -0.024, 0.046), 0.032, -0.011),
        ((-0.070, 0.040, 0.200), (-0.272, 0.044, 0.058), 0.028, -0.010),
        ((-0.070, -0.040, 0.200), (-0.272, -0.044, 0.058), 0.028, -0.010),
    ]
    for root, tip, hw, sag in feathers:
        b.add(feather(root, tip, half_w=hw, half_t=0.010, sag=sag, segs=8), "Karon_Tail")
    return finalize_mesh(b, arm_obj, "Tail", materials, coll)


WING_DATA = {
    # Left wing (+Y). Right wing mirrors Y. Coordinates are for the folded rest pose (closed fan hugging the flank).
    "Inner": {
        "pad": ([(0.020, 0.036, 0.306), (-0.006, 0.048, 0.302), (-0.036, 0.058, 0.296), (-0.064, 0.065, 0.290)],
                [(0.024, 0.022), (0.026, 0.023), (0.023, 0.019), (0.016, 0.014)]),
        "feathers": [
            ((0.006, 0.050, 0.306), (-0.132, 0.068, 0.240), 0.026, -0.007),
            ((-0.014, 0.056, 0.301), (-0.146, 0.072, 0.226), 0.027, -0.007),
            ((-0.036, 0.061, 0.295), (-0.158, 0.075, 0.212), 0.026, -0.006),
            ((-0.058, 0.066, 0.288), (-0.168, 0.077, 0.198), 0.024, -0.006),
            # upper covert layer near the shoulder
            ((0.010, 0.042, 0.316), (-0.082, 0.064, 0.288), 0.022, -0.004),
            ((-0.010, 0.048, 0.314), (-0.104, 0.068, 0.272), 0.022, -0.004),
            ((-0.032, 0.055, 0.308), (-0.120, 0.071, 0.254), 0.021, -0.004),
        ],
    },
    "Mid": {
        "pad": ([(-0.064, 0.065, 0.291), (-0.086, 0.068, 0.278), (-0.108, 0.070, 0.261), (-0.128, 0.072, 0.247)],
                [(0.015, 0.012), (0.015, 0.012), (0.013, 0.011), (0.011, 0.009)]),
        "feathers": [
            ((-0.066, 0.066, 0.288), (-0.180, 0.077, 0.190), 0.027, -0.007),
            ((-0.086, 0.069, 0.276), (-0.194, 0.079, 0.176), 0.028, -0.007),
            ((-0.106, 0.071, 0.262), (-0.206, 0.080, 0.163), 0.027, -0.006),
            ((-0.124, 0.073, 0.249), (-0.214, 0.081, 0.152), 0.025, -0.006),
        ],
    },
    "Tip": {
        "pad": ([(-0.128, 0.072, 0.247), (-0.150, 0.074, 0.228), (-0.170, 0.076, 0.210)],
                [(0.012, 0.010), (0.011, 0.009), (0.009, 0.007)]),
        "feathers": [
            ((-0.130, 0.073, 0.246), (-0.214, 0.079, 0.158), 0.022, -0.007),
            ((-0.146, 0.074, 0.232), (-0.230, 0.081, 0.143), 0.023, -0.007),
            ((-0.158, 0.075, 0.220), (-0.242, 0.082, 0.131), 0.023, -0.007),
            ((-0.168, 0.076, 0.210), (-0.250, 0.081, 0.119), 0.021, -0.006),
            ((-0.176, 0.076, 0.202), (-0.234, 0.079, 0.112), 0.019, -0.006),
        ],
    },
}


def build_wing(side, part, materials, arm_obj, coll):
    b = MeshBuilder("Karon_Wing_%s_%s" % (side, part))
    sgn = 1.0 if side == "L" else -1.0

    def m(p):
        return (p[0], p[1] * sgn, p[2])

    data = WING_DATA[part]
    pts, ab = data["pad"]
    b.add(tube([m(p) for p in pts], ab, ref_up=(0, 0, 1), segs=10), "Karon_Wing")
    for root, tip, hw, sag in data["feathers"]:
        b.add(feather(m(root), m(tip), half_w=hw, half_t=0.007, sag=sag, segs=8), "Karon_Wing")
    bone = "Wing_%s%s" % (side, {"Inner": "", "Mid": "_Mid", "Tip": "_Tip"}[part])
    return finalize_mesh(b, arm_obj, bone, materials, coll)


def build_leg(side, materials, arm_obj, coll):
    sgn = 1.0 if side == "L" else -1.0
    b = MeshBuilder("Karon_Leg_" + side)
    # Tarsus from inside the body down to the foot; feathered thigh hidden in the body plumage.
    b.add(tube([(-0.014, sgn * 0.028, 0.175), (-0.008, sgn * 0.030, 0.130), (-0.006, sgn * 0.031, 0.085),
                (-0.008, sgn * 0.032, 0.045), (-0.009, sgn * 0.032, 0.014)],
               [(0.012, 0.012), (0.0095, 0.0095), (0.007, 0.007), (0.0065, 0.0065), (0.007, 0.007)],
               ref_up=(0, 1, 0), segs=10), "Karon_Leg")
    # Ankle joint ball.
    b.add(ellipsoid((-0.009, sgn * 0.032, 0.010), (0.0075, 0.0085, 0.0075), segs=10, rings=6), "Karon_Leg")
    # Three front toes + one back toe, resting on Z = 0.
    origin = Vector((-0.009, sgn * 0.032, 0.0089))
    toe_specs = [
        (0.0, 0.052),       # middle front toe
        (32.0 * sgn, 0.044),  # inner-front toe
        (-32.0 * sgn, 0.044),  # outer-front toe
    ]
    for ang_deg, length in toe_specs:
        a = math.radians(ang_deg)
        d = Vector((math.cos(a), math.sin(a), 0.0))
        p0 = origin + d * 0.004 + Vector((0.0, 0.0, 0.0012))
        p1 = origin + d * (length * 0.55) + Vector((0.0, 0.0, -0.0042))
        p2 = origin + d * length + Vector((0.0, 0.0, -0.0064))
        b.add(tube([p0, p1, p2], [(0.0062, 0.0058), (0.0048, 0.0044), (0.0018, 0.0018)], ref_up=(0, 0, 1), segs=8), "Karon_Leg")
    # Back toe.
    d = Vector((-1.0, 0.0, 0.0))
    p0 = origin + d * 0.003 + Vector((0.0, 0.0, 0.0012))
    p1 = origin + d * 0.017 + Vector((0.0, 0.0, -0.0042))
    p2 = origin + d * 0.030 + Vector((0.0, 0.0, -0.0064))
    b.add(tube([p0, p1, p2], [(0.0058, 0.0056), (0.0045, 0.0042), (0.0018, 0.0018)], ref_up=(0, 0, 1), segs=8), "Karon_Leg")
    return finalize_mesh(b, arm_obj, "Leg_" + side, materials, coll)


def build_karon_meshes(arm_obj):
    coll = bpy.context.collection
    materials = {name: create_material(name, srgb(*rgb), roughness) for name, (rgb, roughness) in KARON_PALETTE.items()}
    objs = [build_body(materials, arm_obj, coll), build_head(materials, arm_obj, coll), build_tail(materials, arm_obj, coll)]
    for side in ("L", "R"):
        for part in ("Inner", "Mid", "Tip"):
            objs.append(build_wing(side, part, materials, arm_obj, coll))
    for side in ("L", "R"):
        objs.append(build_leg(side, materials, arm_obj, coll))
    return objs


# --------------------------------------------------------------------------------------
# Pose helpers + animations
# --------------------------------------------------------------------------------------

def reset_pose(arm_obj):
    for pb in arm_obj.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = Quaternion((1.0, 0.0, 0.0, 0.0))
        pb.location = Vector((0.0, 0.0, 0.0))
        pb.scale = Vector((1.0, 1.0, 1.0))
    bpy.context.view_layer.update()


def set_world_delta(arm_obj, bone_name, quat_world):
    """Orient a pose bone so its armature-space orientation = quat_world @ rest orientation, pivoting at its head."""
    bpy.context.view_layer.update()
    pb = arm_obj.pose.bones[bone_name]
    rest_rot = arm_obj.data.bones[bone_name].matrix_local.to_3x3()
    head = pb.matrix.translation.copy()
    m = (quat_world.to_matrix() @ rest_rot).to_4x4()
    m.translation = head
    pb.matrix = m
    bpy.context.view_layer.update()


def apply_pose_items(arm_obj, items):
    """items: ordered list of (bone_name, world_delta_quaternion), parents before children."""
    reset_pose(arm_obj)
    for bone_name, q in items:
        set_world_delta(arm_obj, bone_name, q)


def qx(deg):
    return Quaternion((1.0, 0.0, 0.0), math.radians(deg))


def qy(deg):
    return Quaternion((0.0, 1.0, 0.0), math.radians(deg))


def qz(deg):
    return Quaternion((0.0, 0.0, 1.0), math.radians(deg))


def wing_spread_items(arm_obj, flap_deg):
    """World-delta rotations that open both wings from the folded rest pose and flap them by flap_deg (+ = up)."""
    items = []
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        for seg in ("", "_Mid", "_Tip"):
            bname = "Wing_%s%s" % (side, seg)
            b = arm_obj.data.bones[bname]
            rest_dir = (b.tail_local - b.head_local).normalized()
            q_spread = rest_dir.rotation_difference(SPREAD_DIRS[(side, seg)])
            items.append((bname, qx(sgn * flap_deg) @ q_spread))
    return items


def fly_pose(arm_obj, flap_deg):
    """Full fly pose: body pitch, head/tail balance, spread wings at the given flap angle."""
    items = [
        ("Body", qy(-4.0)),                 # slight nose-up attitude
        ("Head", qy(-5.0)),                 # look ahead/up
        ("Tail", qy(10.0)),                 # tail lifted for balance
    ]
    items.extend(wing_spread_items(arm_obj, flap_deg))
    return items


def add_karon_action(arm_obj, action_name, keyframes):
    """keyframes: list of (frame, pose_items). Keyframes rotation_quaternion of every posed bone; pushes NLA track."""
    action = bpy.data.actions.new(name=action_name)
    if arm_obj.animation_data is None:
        arm_obj.animation_data_create()
    arm_obj.animation_data.action = action

    bpy.context.view_layer.objects.active = arm_obj
    max_frame = 1
    for frame, items in keyframes:
        max_frame = max(max_frame, frame)
        bpy.context.scene.frame_set(frame)
        apply_pose_items(arm_obj, items)
        for bone_name, _ in items:
            pb = arm_obj.pose.bones[bone_name]
            pb.keyframe_insert(data_path="rotation_quaternion", frame=frame)
    reset_pose(arm_obj)

    track = arm_obj.animation_data.nla_tracks.new()
    track.name = action_name
    strip = track.strips.new(name=action_name, start=1, action=action)
    strip.frame_end = max_frame
    arm_obj.animation_data.action = None
    return action


def build_animations(arm_obj):
    # ---- idle: folded standing, breathing bob + curious head turns + tail sway (loop 1..48) ----
    idle_rest = [("Body", Quaternion()), ("Head", Quaternion()), ("Tail", Quaternion())]
    idle_a = [("Body", qy(-2.0)), ("Head", qy(-4.0) @ qz(14.0)), ("Tail", qz(5.0))]
    idle_b = [("Body", qy(-3.0)), ("Head", qy(-10.0)), ("Tail", qz(0.0))]
    idle_c = [("Body", qy(-1.0)), ("Head", qy(2.0) @ qz(-12.0)), ("Tail", qz(-5.0))]
    add_karon_action(arm_obj, "idle", [(1, idle_rest), (12, idle_a), (24, idle_b), (36, idle_c), (48, idle_rest)])

    # ---- fly: in-place wing flap, loop 1..25 (24 frames @ 60 fps = 0.4 s per beat) ----
    def fly(f):
        return fly_pose(arm_obj, f)

    fly_keys = [
        (1, fly(38.0)),
        (4, fly(24.0)),
        (7, fly(4.0)),
        (10, fly(-18.0)),
        (13, fly(-34.0)),
        (16, fly(-18.0)),
        (19, fly(4.0)),
        (22, fly(24.0)),
        (25, fly(38.0)),
    ]
    add_karon_action(arm_obj, "fly", fly_keys)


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


def verify_karon(arm_obj, mesh_objs):
    print("=" * 72)
    print("KARON SELF-CHECK")
    ok = True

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
        for v in me.vertices:
            mn.x = min(mn.x, v.co.x); mn.y = min(mn.y, v.co.y); mn.z = min(mn.z, v.co.z)
            mx.x = max(mx.x, v.co.x); mx.y = max(mx.y, v.co.y); mx.z = max(mx.z, v.co.z)
        grp = [g.name for g in o.vertex_groups]
        print("    %-24s tris=%5d bone=%-11s y=[%.3f, %.3f] z=[%.3f, %.3f] mats=%d mods=%s" % (
            o.name, t, ",".join(grp), min(ys), max(ys), min(zs), max(zs), len(me.materials), [m.type for m in o.modifiers]))
    print("  rest bbox: X=[%.3f, %.3f] length=%.3f m | Y=[%.3f, %.3f] width=%.3f m | Z=[%.3f, %.3f] height=%.3f m" % (
        mn.x, mx.x, mx.x - mn.x, mn.y, mx.y, mx.y - mn.y, mn.z, mx.z, mx.z - mn.z))
    print("  triangles: %d (budget 8000)  %s" % (tris, "OK" if tris <= 8000 else "OVER BUDGET"))
    if tris > 8000:
        ok = False
    if abs(mn.z) > 0.0015:
        print("  [FAIL] claws not on Z=0 (min z=%.4f)" % mn.z)
        ok = False

    # Actions.
    nla_names = [t.name for t in arm_obj.animation_data.nla_tracks]
    print("  fps: %d" % bpy.context.scene.render.fps)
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
        loop_ok = True
        for fc in fcs:
            if fc.data_path.endswith(".location"):
                for kp in fc.keyframe_points:
                    if abs(kp.co[1]) > 1e-6:
                        loop_ok = False
            kps = sorted(fc.keyframe_points, key=lambda k: k.co[0])
            if abs(kps[0].co[1] - kps[-1].co[1]) > 1e-5:
                loop_ok = False
        track = next((t for t in arm_obj.animation_data.nla_tracks if t.name == name), None)
        strip = track.strips[0] if track and len(track.strips) else None
        print("  action %-5s frames=%d..%d (%.3fs) fcurves=%d root_fcurves=%d loop_first_last_equal=%s strip=%s" % (
            name, frames[0], frames[-1], (frames[-1] - frames[0]) / 60.0, len(fcs), len(root_fcs), loop_ok,
            ("%g..%g" % (strip.frame_start, strip.frame_end)) if strip else "MISSING"))
        if root_fcs:
            print("  [FAIL] Root is animated in action %s" % name)
            ok = False
        if not loop_ok:
            print("  [FAIL] action %s is not a clean loop (first/last key mismatch or non-zero location)" % name)
            ok = False
        if strip is None:
            ok = False

    # Pose sanity: print wing-tip reach for fly pose (wings up) and folded rest.
    scene = bpy.context.scene
    for t in arm_obj.animation_data.nla_tracks:
        t.mute = True
    for flap in (38.0, 0.0, -34.0):
        apply_pose_items(arm_obj, fly_pose(arm_obj, flap))
        tip_l = arm_obj.pose.bones["Wing_L_Tip"].tail
        tip_r = arm_obj.pose.bones["Wing_R_Tip"].tail
        print("  fly pose (flap %+5.1f deg): Wing_L_Tip tail=(%.3f, %.3f, %.3f)  Wing_R_Tip tail=(%.3f, %.3f, %.3f)  wingspan=%.3f m" % (
            flap, tip_l.x, tip_l.y, tip_l.z, tip_r.x, tip_r.y, tip_r.z, tip_l.y - tip_r.y))
    apply_pose_items(arm_obj, [])
    for t in arm_obj.animation_data.nla_tracks:
        t.mute = False
    scene.frame_set(1)

    names = sorted(m.name for m in bpy.data.materials if m.users > 0 and m.name.startswith("Karon_"))
    print("  materials (%d): %s" % (len(names), ", ".join(names)))
    for m in bpy.data.materials:
        if m.users == 0:
            continue
        if not m.name.startswith("Karon_"):
            print("  [FAIL] material prefix: %s" % m.name)
            ok = False
        bsdf = m.node_tree.nodes.get("Principled BSDF") if m.node_tree is not None else None
        if bsdf is not None:
            col = bsdf.inputs["Base Color"].default_value
            print("    %-16s base=(%.3f, %.3f, %.3f) rough=%.2f" % (m.name, col[0], col[1], col[2], bsdf.inputs["Roughness"].default_value))
    print("  RESULT: %s" % ("ALL CHECKS PASSED" if ok else "CHECKS FAILED"))
    print("=" * 72)
    return ok


# --------------------------------------------------------------------------------------
# Preview rendering (Cycles CPU): idle + fly poses, 3 views each -> 2x3 labelled sheet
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


def render_karon_preview(arm_obj, repo_root, samples):
    scene = bpy.context.scene
    tile_dir = os.path.join(repo_root, "videos", "_ref_hero")
    out_dir = os.path.join(repo_root, "docs", "art", "models")
    os.makedirs(tile_dir, exist_ok=True)
    os.makedirs(out_dir, exist_ok=True)

    studio = bpy.data.collections.new("PreviewStudio")
    scene.collection.children.link(studio)

    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 760
    scene.render.resolution_y = 760
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0

    world = bpy.data.worlds.new("PreviewWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = srgb(198, 193, 186)
    bg.inputs["Strength"].default_value = 0.70
    scene.world = world

    floor_mat = create_material("PreviewFloorMat", srgb(222, 218, 212), 0.9)
    floor_mesh = bpy.data.meshes.new("PreviewFloor")
    s = 20.0
    floor_mesh.from_pydata([(-s, -s, -0.0008), (s, -s, -0.0008), (s, s, -0.0008), (-s, s, -0.0008)], [], [(0, 1, 2, 3)])
    floor_mesh.materials.append(floor_mat)
    floor = bpy.data.objects.new("PreviewFloor", floor_mesh)
    studio.objects.link(floor)

    add_sun(studio, "PreviewKey", (-0.45, 0.58, -0.68), 2.6, color=(1.0, 0.97, 0.93), angle_deg=8.0)
    add_sun(studio, "PreviewFill", (0.55, -0.50, -0.50), 1.1, color=(0.88, 0.92, 1.0), angle_deg=20.0)
    add_sun(studio, "PreviewTop", (0.0, 0.05, -1.0), 0.7)

    cam_data = bpy.data.cameras.new("PreviewCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 0.70
    cam_data.clip_start = 0.05
    cam_data.clip_end = 60.0
    cam = bpy.data.objects.new("PreviewCam", cam_data)
    studio.objects.link(cam)
    scene.camera = cam

    font = find_cjk_font()
    label_mat = create_material("PreviewLabelMat", (0.01, 0.01, 0.012, 1.0), 1.0)
    bsdf = label_mat.node_tree.nodes.get("Principled BSDF")
    if bsdf is not None:
        bsdf.inputs["Emission Color"].default_value = (0.035, 0.035, 0.040, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 1.0

    def add_label(text, loc, size=0.040):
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
        labels = ["待机 IDLE · 正面", "待机 IDLE · 侧面", "待机 IDLE · 斜 45° 俯视",
                  "飞行 FLY · 正面", "飞行 FLY · 侧面", "飞行 FLY · 斜 45° 俯视"]
    else:
        labels = ["IDLE - FRONT", "IDLE - SIDE", "IDLE - ISO 45",
                  "FLY - FRONT", "FLY - SIDE", "FLY - ISO 45"]
    label_objs = [add_label(t, (-0.335, -0.357, -1.5)) for t in labels]

    # 6 tiles: idle (rest) front/side/iso, then fly (wings raised) front/side/iso.
    for t in arm_obj.animation_data.nla_tracks:
        t.mute = True

    views = [
        ("front", Vector((1.5, 0.0, 1.0))),
        ("side", Vector((1.5, -1.5, 1.0))),
        ("iso", None),
    ]
    tile_paths = []
    tile_index = 0
    for row, (pose_name, items, target, oscale) in enumerate([
        ("idle", [], Vector((0.0, 0.0, 0.215)), 0.70),
        ("fly", None, Vector((-0.03, 0.0, 0.26)), 1.02),
    ]):
        if pose_name == "fly":
            items = fly_pose(arm_obj, 34.0)
        apply_pose_items(arm_obj, items)
        for vname, _ in views:
            if vname == "front":
                pos = target + Vector((1.3, 0.0, 0.02))
            elif vname == "side":
                pos = target + Vector((0.0, -1.3, 0.02))
            else:
                pos = target + Vector((0.5, -0.5, 0.70710678)) * 1.3
            cam.location = pos
            look_at(cam, target)
            cam_data.ortho_scale = oscale
            lwidth = oscale * 760.0 / 760.0
            for j, lo in enumerate(label_objs):
                lo.hide_render = (j != tile_index)
                lo.location = (-lwidth * 0.48, -lwidth * 0.485, -1.0)
            tile = os.path.join(tile_dir, "karon_tile_%d.png" % tile_index)
            scene.render.filepath = tile
            bpy.ops.render.render(write_still=True)
            tile_paths.append(tile)
            tile_index += 1
            print("  rendered %s" % tile)

    apply_pose_items(arm_obj, [])
    for t in arm_obj.animation_data.nla_tracks:
        t.mute = False
    out_path = os.path.join(out_dir, "karon_preview.png")
    compose_tiles(tile_paths, 3, 2, out_path)
    print("  preview sheet: %s" % out_path)


# --------------------------------------------------------------------------------------
# Main
# --------------------------------------------------------------------------------------

def main():
    args = parse_args()
    blend_dir = os.path.join(REPO_ROOT, "art_src", "models", "karon")
    glb_dir = os.path.join(REPO_ROOT, "assets", "models", "karon")
    os.makedirs(blend_dir, exist_ok=True)
    os.makedirs(glb_dir, exist_ok=True)
    blend_path = os.path.join(blend_dir, "karon.blend")
    glb_path = os.path.join(glb_dir, "karon.glb")

    clear_scene()
    scene = bpy.context.scene
    scene.render.fps = 60
    scene.frame_start = 1
    scene.frame_end = 48

    arm_obj = build_armature()
    mesh_objs = build_karon_meshes(arm_obj)
    build_animations(arm_obj)
    reset_pose(arm_obj)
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
    print("Exported karon:\n  BLEND: %s\n  GLB:   %s" % (blend_path, glb_path))

    ok = verify_karon(arm_obj, mesh_objs)

    if args["preview"]:
        render_karon_preview(arm_obj, REPO_ROOT, args["samples"])

    if not ok:
        sys.exit(1)


if __name__ == "__main__":
    main()

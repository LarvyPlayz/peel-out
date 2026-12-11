"""WindmillRotor (5B canon): four striped lattice sails on two continuous stocks through a round hub.
Origin = hub centre on the axle. Sails lie in the Roblox XY plane; spin axis is Roblox Z (iron cap faces +Z)."""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector, Matrix
import common as C

NAME = "WindmillRotor"
S = C.s
R0, R1 = 3.0, 12.4   # design radii in studs; the whole rotor is then scaled so the swept diameter = DIAM
DIAM = 34.0          # Fable gate: ~1.4 x the 24-wide tower, ceiling 36


def slab(bm, quad, y0, y1, mat):
    """Prism from a quad in the sail (XZ) plane, between depths y0..y1 (studs, -Y = front)."""
    f = [bm.verts.new((S(p.x), S(y0), S(p.y))) for p in quad]
    b = [bm.verts.new((S(p.x), S(y1), S(p.y))) for p in quad]
    faces = [bm.faces.new(f), bm.faces.new(b[::-1])] + [bm.faces.new((f[i], f[i - 1], b[i - 1], b[i])) for i in range(4)]
    for fc in faces:
        fc.material_index = mat


def rect(c, u, v, lu, lv):
    return [c + u * (su * lu / 2) + v * (sv * lv / 2) for su, sv in ((-1, -1), (1, -1), (1, 1), (-1, 1))]


def half_w(r):
    return 1.7 + 0.9 * (r - R0) / (R1 - R0)


def build():
    wood = C.material("Mat_RotorHub", "#5A3E28", rough=0.8)
    iron = C.material("Mat_RotorIron", "#3C3D42", rough=0.45, metal=0.7)
    lat_m = C.material("Mat_RotorLattice", "#7A5434", rough=0.8)
    red = C.material("Mat_RotorCanvasRed", "#D94B3D", rough=0.85)
    cream = C.material("Mat_RotorCanvasCream", "#F7ECD6", rough=0.85)

    # Hub: built around +Z, then turned so its front (+Z) faces Blender -Y (= Roblox +Z)
    bm = bmesh.new()
    to_front = Matrix.Rotation(math.radians(90), 4, "X")
    w = lambda p, k, i: to_front @ p
    C.lathe(bm, [(S(r), S(z)) for r, z in [(0, -1.1), (1.0, -1.1), (1.2, -0.75), (2.25, -0.65), (2.45, -0.42),
                                            (2.45, 0.42), (2.25, 0.62), (0, 0.62)]], 20, warp=w)
    C.lathe(bm, [(S(r), S(z)) for r, z in [(0, 1.25), (0.5, 1.2), (0.8, 1.0), (0.85, 0.55), (0, 0.55)]], 16, mat=1, warp=w)
    for k in range(6):  # bolts on the hub face
        a = 2 * math.pi * k / 6 + math.pi / 6
        C.add(bm, "cone", C.trs((S(1.6 * math.cos(a)), S(-0.7), S(1.6 * math.sin(a))), (math.pi / 2, 0, 0)), mat=1,
              cap_ends=True, cap_tris=False, segments=6, radius1=S(0.2), radius2=S(0.2), depth=S(0.25))
    C.obj_from_bm(NAME + "_Hub", bm, [wood, iron])

    lat, red_bm, cream_bm = bmesh.new(), bmesh.new(), bmesh.new()
    O = Vector((0, 0))
    for a_deg in (45, 135):  # two continuous stocks straight through the hub, one per opposite sail pair
        a = math.radians(a_deg)
        u = Vector((math.cos(a), math.sin(a)))
        slab(lat, rect(O, u, u.orthogonal(), 2 * R1 + 0.3, 0.85), -0.42, 0.42, 0)
    for q in range(4):
        a = math.radians(45 + 90 * q)
        u = Vector((math.cos(a), math.sin(a)))
        v = u.orthogonal()
        for side in (-1, 1):  # edge rails, tapering wider toward the tip
            p0, p1 = u * R0 + v * side * half_w(R0), u * R1 + v * side * half_w(R1)
            d = (p1 - p0).normalized()
            n = d.orthogonal()
            slab(lat, [p0 - n * 0.3, p1 - n * 0.3, p1 + n * 0.3, p0 + n * 0.3], -0.3, 0.2, 0)
        bar = lambda t: R0 + 0.3 + (R1 - R0 - 0.5) * t
        for i in range(4):  # crossbars on the front face
            r = bar(i / 3)
            slab(lat, rect(u * r, u, v, 0.55, 2 * half_w(r) + 0.6), -0.8, -0.38, 0)
        for i in range(9):  # canvas bands just behind the frame, three per crossbar cell, alternating red/cream
            ra, rb = bar(i / 9), bar((i + 1) / 9)
            quad = [u * ra - v * half_w(ra), u * rb - v * half_w(rb), u * rb + v * half_w(rb), u * ra + v * half_w(ra)]
            slab(red_bm if i % 2 == 0 else cream_bm, quad, 0.2, 0.3, 0)
    ob = C.obj_from_bm(NAME + "_Lattice", lat, [lat_m], smooth=False)
    C.obj_from_bm(NAME + "_CanvasRed", red_bm, [red], smooth=False)
    C.obj_from_bm(NAME + "_CanvasCream", cream_bm, [cream], smooth=False)

    # uniform scale about the hub so the farthest sail corner sweeps a DIAM-stud circle (spin plane = Blender XZ)
    k = S(DIAM / 2) / max(math.hypot(v.co.x, v.co.z) for o in C.BUILT for v in o.data.vertices)
    for o in C.BUILT:
        o.data.transform(Matrix.Scale(k, 4))
    C.bevel(ob, S(0.07) * k, segments=1)


C.run(NAME, build, budget=3000,
      feature="Iron hub cap faces +Z (Roblox front); sails in an X pattern in the XY plane.",
      pivot="origin at the hub centre on the axle; spin about the Roblox Z axis (CFrame.Angles(0, 0, theta))",
      az=8, el=8, views=[("_Side", 62, 14)])

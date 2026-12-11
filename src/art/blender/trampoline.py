"""Trampoline (2B canon, rebuilt after Fable gate): backyard trampoline on an open steel frame.
11-stud royal-blue pad, bed top at y=+2.75 (0.25 x diameter), open air under the mat between 4 splayed U-legs.
Origin = bottom centre of the feet (y=0), so it sits flush on any deck."""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C

NAME = "Trampoline"
S = C.s
TOP = 2.75                 # bed / pad top
RING_R, RING_Z, RING_T = 5.3, 2.30, 0.26
LEG_T, FOOT_R = 0.30, 6.1  # leg tube radius; ground-bar corner radius (bar chord sits ~5.8, splayed past the 5.5 pad)


def polar(r, a, z):
    return Vector((S(r) * math.cos(a), S(r) * math.sin(a), S(z)))


def bend(p0, c, p1, n=3):
    """Quadratic fillet points between p0 and p1 around corner c."""
    return [(1 - t) ** 2 * p0 + 2 * (1 - t) * t * c + t ** 2 * p1 for t in (i / (n + 1) for i in range(1, n + 1))]


def build():
    steel = C.material("Mat_TrampFrame", "#A4ACB6", rough=0.35, metal=0.7)
    spring = C.material("Mat_TrampSpring", "#D3D7DE", rough=0.3, metal=0.6)
    vinyl = C.material("Mat_TrampPad", "#2B6BE6", rough=0.5)
    mat_m = C.material("Mat_TrampMat", "#262930", rough=0.9, spec=0.2)
    ring_m = C.material("Mat_TrampMatRing", "#E8E2D2", rough=0.9, spec=0.2)

    # Frame: open tube ring under the pad + 4 U-legs (two splayed posts joined by a ground bar)
    bm = bmesh.new()
    n = 36
    C.sweep(bm, [polar(RING_R, 2 * math.pi * i / n, RING_Z) for i in range(n)], [S(RING_T)] * n, sides=8, closed=True)
    d = math.radians(18)
    for q in range(4):
        a = math.radians(45 + 90 * q)
        tops = [polar(RING_R - 0.05, a + sd, RING_Z) for sd in (-d, d)]
        feet = [polar(FOOT_R, a + sd, LEG_T) for sd in (-d, d)]
        toward = lambda p, q: p + (q - p).normalized() * S(0.9)  # fillet reach 0.9 stud from each foot corner
        path = [tops[0]] + bend(toward(feet[0], tops[0]), feet[0], toward(feet[0], feet[1])) + \
               bend(toward(feet[1], feet[0]), feet[1], toward(feet[1], tops[1])) + [tops[1]]
        C.sweep(bm, path, [S(LEG_T)] * len(path), sides=8, caps=False)
    # octagon tubes don't touch y=0 exactly: drop the foot section (all leg verts below 1.7 studs) flush onto the ground
    lift = min(v.co.z for v in bm.verts)
    for v in bm.verts:
        if v.co.z < S(1.7):
            v.co.z -= lift
    C.obj_from_bm(NAME + "_Frame", bm, [steel], sharp=40)

    # Springs: 20 radial bars bridging mat edge -> pad inner wall, open air between them
    bm = bmesh.new()
    for k in range(20):
        a = 2 * math.pi * (k + 0.5) / 20
        C.sweep(bm, [polar(3.78, a, 2.63), polar(4.05, a, 2.62), polar(4.45, a, 2.58)], [S(0.08), S(0.12), S(0.09)], sides=6)
    C.obj_from_bm(NAME + "_Springs", bm, [spring], sharp=40)

    # Pad: even, rounded royal-blue vinyl collar r 4.30..5.50, flat top at TOP (no seam warps, exact symmetry)
    bm = bmesh.new()
    prof = [(4.30, 2.46), (4.30, 2.66), (4.38, TOP), (5.42, TOP), (5.50, 2.66), (5.50, 2.46), (5.42, 2.39), (4.38, 2.39)]
    C.lathe(bm, [(S(r), S(z)) for r, z in prof], 48, closed=True)
    C.obj_from_bm(NAME + "_Pad", bm, [vinyl], sharp=50)

    # Mat: thin charcoal slab, edge just inside the springs, pale stitched centre ring on top
    bm = bmesh.new()
    C.lathe(bm, [(0, S(2.71)), (S(1.65), S(2.71)), (S(1.85), S(2.71)), (S(3.90), S(2.71)), (S(3.90), S(2.59)), (0, S(2.59))],
            48, mat=[0, 1, 0, 0, 0])
    C.obj_from_bm(NAME + "_Mat", bm, [mat_m, ring_m], sharp=40)


C.run(NAME, build, budget=3000,
      feature="Radially symmetric; the 4 U legs sit on the diagonals, so any yaw works.",
      pivot="origin at the bottom centre of the feet (y=0); bed/pad top at y=+2.75",
      el=18, views=[("_Top", 35, 42)])

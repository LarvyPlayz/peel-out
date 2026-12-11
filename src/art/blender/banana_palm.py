"""BananaPalm: ringed, gently bent trunk, six arching V-folded fronds, green banana bunch on the +X side (ref 05, mid-left).
Pivot bottom centre."""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector, Matrix
import common as C

S = C.s
NAME = "BananaPalm"
TOP = 12.6   # crown height, studs
BEND = 0.9   # trunk lean toward +X at the crown, studs


def bend(z):
    return BEND * (z / TOP) ** 2


def build():
    trunk_m = C.material(NAME + "_Trunk", "#AB663B", rough=0.9)
    frond_m = C.material(NAME + "_Fronds", "#A8C843", rough=0.8)
    bunch_m = C.material(NAME + "_Bunch", "#6E9C44", rough=0.8)

    # trunk: stacked tapering rings with a lip at each joint
    prof = [(0, 0)]
    for k in range(6):
        z0, rb = k * 2.1, 1.55 - 0.13 * k
        prof += [(rb, z0), (rb * 0.8, z0 + 1.95)]
    prof += [(0.75, TOP), (0, TOP + 0.4)]
    bm = bmesh.new()
    C.lathe(bm, [(S(r), S(z)) for r, z in prof], seg=8, phase=0.2,
            warp=lambda p, k, i: Vector((p.x + S(bend(p.z / C.STUD)), p.y, p.z)))
    C.obj_from_bm(NAME + "_Trunk", bm, [trunk_m], smooth=False)

    # fronds
    crown = Vector((S(bend(TOP)), 0, S(TOP)))
    bm = bmesh.new()
    for i, (az, reach, lift) in enumerate([(15, 6.6, 4.4), (75, 6.0, 5.2), (135, 6.8, 4.0), (195, 6.4, 4.8), (255, 6.9, 3.8), (315, 6.2, 5.0)]):
        a = math.radians(az)
        out, side, up = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0)), Vector((0, 0, 1))
        rows = []
        for j in range(8):
            t = j / 7
            p = crown + out * S(reach * t) + up * S(lift * math.sin(math.pi * t * 0.85) - 3.4 * t * t)
            w = S(max(1.7 * math.sin(math.pi * min(t * 1.08, 1.0)) ** 0.7, 0.06))
            rows.append([bm.verts.new(p + side * w - up * w * 0.35), bm.verts.new(p + up * S(0.08)),
                         bm.verts.new(p - side * w - up * w * 0.35), bm.verts.new(p - up * S(0.16))])
        for r0, r1 in zip(rows, rows[1:]):
            for k in range(4):
                bm.faces.new((r0[k], r0[(k + 1) % 4], r1[(k + 1) % 4], r1[k]))
        bm.faces.new(rows[0][::-1])
        bm.faces.new(rows[-1])
    C.obj_from_bm(NAME + "_Fronds", bm, [frond_m], smooth=False)

    # bunch: stalk + two tiers of upturned fingers hanging under the crown on +X
    bm = bmesh.new()
    hub = crown + Vector((S(1.5), S(-0.3), S(-2.0)))
    C.sweep(bm, [crown + Vector((S(0.5), 0, S(-0.4))), hub + Vector((0, 0, S(0.8))), hub - Vector((0, 0, S(1.6)))],
            [S(0.3), S(0.32), S(0.22)], sides=5)
    for tier, (dz, n) in enumerate([(0.0, 6), (-1.2, 5)]):
        for f in range(n):
            a = 2 * math.pi * (f + 0.5 * tier) / n
            faces = C.lathe(bm, [(0, 0), (S(0.34), S(0.35)), (S(0.3), S(1.3)), (0, S(1.8))], seg=5)
            vs = list({v for fc in faces for v in fc.verts})
            M = Matrix.Translation(hub + Vector((0, 0, S(dz)))) @ Matrix.Rotation(a, 4, "Z") @ \
                Matrix.Translation((S(0.35), 0, S(-0.6))) @ Matrix.Rotation(math.radians(30), 4, "Y")
            bmesh.ops.transform(bm, matrix=M, verts=vs)
    C.obj_from_bm(NAME + "_Bunch", bm, [bunch_m], smooth=False)
    C.fit(14, 18, 14)


C.run(NAME, build, budget=900, feature="Banana bunch hangs under the crown on the +X side; trunk leans toward +X.",
      pivot="origin at bottom centre of the bounding box (trunk foot within ~0.5 stud)")

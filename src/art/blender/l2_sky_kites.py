"""L2 kites (S08 row 1): diamond kite with raised quarter panels (two-tone), timber cross spar, long waving ribbon
tail ending in a peel curl, wide and thick at the root, tapering to the curl. 5 x 14 x 2 studs, <= 300 tris.
Material pass (l2_mat): panels + ribbon __Peel (plain cloth: the canvas maps are striped, S08_r1 kites are solid),
spars __Planks. Pivot bottom centre; face = -Y."""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C
import l2_skyprops_util as U
import l2_mat as M

CORAL = ("#F58A6E", "#E0605A", "#9A4468")
CREAM = ("#FFF4E0", "#F1DCC0", "#BDA9BE")
TEAL = ("#3FA59C", "#2E8F8A", "#25636E")
TIMBER = ("#A8683F", "#864F36", "#5B3640")
CX, CZ = 0.0, 11.0  # spar crossing


def kite(name, main, other, seed):
    def build():
        bm = bmesh.new()
        S = C.s
        corners = [(0, 14.0), (2.5, CZ), (0, 6.6), (-2.5, CZ)]  # top, right, bottom, left
        out = []
        for i, (x, z) in enumerate(corners):  # chamfer every corner (soft tips)
            a, b = Vector(corners[i - 1]), Vector(corners[(i + 1) % 4])
            p = Vector((x, z))
            out += [p + (a - p).normalized() * 0.45, p + (b - p).normalized() * 0.45]
        rings = []
        for y, k in ((-0.3, 1.0), (-0.48, 0.82), (0.3, 1.0), (0.42, 0.82)):
            rings.append([bm.verts.new((S(CX + (q.x - CX) * k), S(y), S(CZ + (q.y - CZ) * k))) for q in out])
        cf, cb = bm.verts.new((S(CX), S(-0.62), S(CZ))), bm.verts.new((S(CX), S(0.5), S(CZ)))
        n = len(out)
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((rings[0][j], rings[0][i], rings[1][i], rings[1][j]))   # front bevel
            bm.faces.new((rings[1][j], rings[1][i], cf))                         # front panel fan
            bm.faces.new((rings[2][i], rings[2][j], rings[3][j], rings[3][i]))   # back bevel
            bm.faces.new((rings[3][i], rings[3][j], cb))
            bm.faces.new((rings[0][i], rings[0][j], rings[2][j], rings[2][i]))   # rim
        for f in bm.faces:  # quarter panels: top-left + bottom-right main colour, the other two the second colour
            c = f.calc_center_median() / C.STUD
            f.material_index = 0 if (c.x - CX) * (c.z - CZ) < 0 else 1
        # timber cross spar, proud of the front panels
        for a, b in (((CX, -0.6, 13.75), (CX, -0.6, 6.85)), ((-2.15, -0.6, CZ), (2.15, -0.6, CZ))):
            U.tube(bm, [a, b], [0.3, 0.3], sides=4, twist=math.pi / 4, mat=2)
        # ribbon tail: waves down, then rolls into a curl
        lead = []
        for i in range(13):
            t = i / 12
            lead.append((0.8 * math.sin(t * 2.4 * math.pi) * (0.3 + 0.7 * t), 0.55 * math.sin(t * 1.7 * math.pi + 0.6),
                         6.7 - t * 4.8))
        last = Vector(lead[-1])
        pts = U.spiral(last + Vector((0.25, 0, -0.35)), (1, 0, -1.1), (0, 0, 1), 0.9, 0.9, tighten=0.5, n=8,
                       lead=lead)
        U.tube(bm, pts, U.taper(len(pts), 1.05, 0.42, 0.6), sides=4, twist=math.pi / 4,   # thick root -> thin curl
               sx=1.0, sy=0.42, mat=3)
        ob = C.obj_from_bm(name, bm, [], sharp=40)
        C.fit(5, 14, 2)
        U.finish(ob, {0: (*main, dict(z0=-7, z1=14, ao=0.2)), 3: (*main, dict(z0=-7, z1=14, ao=0.2)),
                      1: (*other, dict(z0=-7, z1=14, ao=0.2)), 2: (*TIMBER, dict(z0=4, z1=14, ao=0.15))},
                 {0: "Peel", 1: "Peel", 3: "Peel", 2: "Planks"}, wear=[(TIMBER[0], lambda p: p.material_index == 2)],
                 soften=lambda p: p.material_index == 3)
    M.run(name, build, 300, feature="Diamond on top, tail curls toward +X at the foot; spars on the -Y face.",
          pivot="bottom centre", sheet=((30, 10), (210, 10)), char=True)


ALL = {"L2_Kite_A": lambda: kite("L2_Kite_A", CORAL, CREAM, 1),
       "L2_Kite_B": lambda: kite("L2_Kite_B", TEAL, CREAM, 2)}
want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(ALL)
for w in want:
    ALL[w]()

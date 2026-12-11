"""L2_Tree_A / L2_Tree_B: round trees (S06 top row, right two). Twisted double trunk that forks into the crown,
splayed root feet with curled ends, a crown of big overlapping leaf-shaped lobes over a deep-green heart,
B with pink blossoms. 13 x 17 x 13 studs, <= 1000 tris, pivot bottom centre, front -Y.
Run: blender -b --factory-startup --python-exit-code 1 -P l2_nature_tree.py [-- L2_Tree_A]"""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C
import l2_mat as M
import l2_nature_util as U

TOP = 8.2  # fork height


def make(name, seed, blossoms, nroots, nlow, lobe_n):
    rng = random.Random(seed)

    def build():
        bm = bmesh.new()
        # twisted double trunk
        for i in range(2):
            ph = i * math.pi + rng.uniform(-0.2, 0.2)
            pts, rad = [], []
            for j in range(7):
                t = j / 6
                z = 0.2 + t * TOP
                rr = 1.15 - 0.55 * math.sin(math.pi * min(t * 1.25, 1.0)) + (1.6 * (t - 0.75) / 0.25 if t > 0.75 else 0)
                a = ph + 1.25 * math.pi * t
                pts.append(Vector((rr * math.cos(a), rr * math.sin(a), z)))
                rad.append(1.35 - 0.55 * t)
            pts[-1] += Vector((0, 0, 0.6))
            U.tube(bm, pts, rad, sides=6, mat=U.BARK)
        # root feet with small upturned curls
        y0 = rng.uniform(0, 360)
        for k in range(nroots):
            a = math.radians(y0 + k * 360 / nroots + rng.uniform(-15, 15))
            d = Vector((math.cos(a), math.sin(a), 0))
            U.root(bm, [d * 0.5 + Vector((0, 0, 2.2)), d * 2.6 + Vector((0, 0, 0.5))], 1.0, 0.3, 1.0,
                   curl_turns=0.75, curl_n=5, up=(0, 0, 1), sides=5, mat=U.BARK, tighten=0.5)
        # deep heart of the crown (fills the gaps between lobes)
        hz = TOP + 3.2
        hb = U.lobes_bm([((0, 0, hz), 3.4, (1.2, 1.15, 0.8)), ((0.5, -0.4, hz + 1.4), 2.6, (1, 1, 0.9))], seed, 60)
        # leaf lobes as shingles on a dome: crown tip, upper ring, lower ring (staggered)
        y0c = rng.uniform(0, 360)
        specs = [(y0c, 0.3, hz + 3.4, 50, 1.9, 4.4, 5.0)]
        for k in range(4):
            specs.append((y0c + 45 + k * 90 + rng.uniform(-12, 12), 2.0, hz + 2.4, 30, 1.7, 4.6, 5.4))
        for k in range(nlow):
            specs.append((y0c + k * 360 / nlow + rng.uniform(-10, 10), 3.2, hz + 0.4, 18, 1.75, 4.8, 5.6))
        spines = []
        for yaw, r, z, pitch, bend, L, W in specs:
            a = math.radians(yaw)
            base = Vector((r * math.cos(a), r * math.sin(a), z))
            _, P = U.leaf(bm, base, yaw, L, W, 0.95, pitch=math.radians(pitch), bend=bend, curl=0, n=lobe_n, fold=-0.42,
                   roll=rng.uniform(-0.2, 0.2), wprof=U.wprof_round, mat=U.LEAF, tipthick=0.55, round_tip=0.3)
            spines.append(P)
        # rock at the foot
        ra = math.radians(y0 + 180 / nroots)
        U.rock_band(bm, 2.7 * math.cos(ra), 2.7 * math.sin(ra), 0, 1.4, 1.5, 1.0, seg=6, seed=seed,
                    mat=U.ROCK_BANDS[1], sx=1.25, top_in=0.7)
        for k, li in enumerate((6, 8, 7, 9)[:blossoms]):  # sit on lobe backs
            P = spines[li]
            p, q = P[len(P) // 2 - 1], P[len(P) // 2]
            out = Vector((p.x, p.y, 0)).normalized()
            nrm = (q - p).cross(out.cross(Vector((0, 0, 1)))).normalized()
            if nrm.z < 0:
                nrm = -nrm
            U.blossom(bm, p + nrm * 0.75, 2.4, normal=nrm + out * 0.3, spin=k)   # large tree accent
        U.merge(bm, hb, U.DEEP)
        ob = C.obj_from_bm(name, bm, [], sharp=40)
        lo, hi = C.bounds()
        print("natural size (studs)", [(hi[i] - lo[i]) / U.ST for i in range(3)])
        C.fit(13, 17, 13)
        tree = U.build_tree()
        U.paint(ob, U.BARK, uw=0.2, z0=-2, tree=tree)
        U.paint(ob, U.DEEP, ao=0.2, tree=tree)
        U.paint(ob, U.LEAF, uw=0.35, ao=0.3, z0=7, rim=0.65, tree=tree)
        U.paint_strata(ob, [U.ROCK_BANDS[1]])
        U.paint(ob, U.PINK, ao=0.1, z0=6, cool=0.2, tree=tree)
        U.paint(ob, U.CREAM, ao=0.0, tree=tree)
        U.finish(ob)
        M.foot_stain(ob, height=2.5, amount=0.25, faces=lambda p: p.material_index == U.BARK)
        U.edge_soft(ob, lambda p: p.material_index in (U.LEAF, U.DEEP, U.BARK, U.PINK, U.CREAM), 55)
        U.edge_soft(ob, lambda p: p.material_index in U.ROCK_BANDS, 50)
        U.tag(ob)
    return build


for name, args in [("L2_Tree_A", (5, 0, 3, 5, 5)), ("L2_Tree_B", (17, 3, 3, 5, 4))]:
    if U.want(name):
        M.run(name, make(name, *args), budget=2000, feature="rock sits at the foot between two root feet",
              pivot="bottom centre", sheet=((35, 18), (215, 18)))

"""L2_Palm_A / L2_Palm_B: banana palms (S06 top row, left two). Ringed leaning trunk with collar steps, 6-7 broad
thick leaves with a rib crease that arch over and roll their tips into big downward scrolls, green banana bunch,
mauve rock and grass tuft at the foot. 14 x 20 x 14 studs, <= 1200 tris, pivot bottom centre, front -Y.
Run: blender -b --factory-startup --python-exit-code 1 -P l2_nature_palm.py [-- L2_Palm_A]"""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C
import l2_mat as M
import l2_nature_util as U

H = 15.5  # crown height before fit


def make(name, lean, lean_dir, nleaves, seed, bunch_yaw, rock_yaw, blossom):
    rng = random.Random(seed)
    ld = Vector((math.cos(math.radians(lean_dir)), math.sin(math.radians(lean_dir)), 0))

    def off(z):
        return ld * lean * (z / H) ** 2.0

    def build():
        bm = bmesh.new()
        # trunk: flared foot, then stacked collars (each segment narrows upward, next one starts wider = ring step)
        prof = [(0, 0), (2.3, 0), (1.8, 0.7)]
        nseg = 6
        for k in range(nseg):
            z0 = 1.0 + k * (H - 1.0) / nseg
            z1 = z0 + (H - 1.0) / nseg
            rb = 1.5 - 0.09 * k
            prof += [(rb * 1.12, z0 + 0.05), (rb * 0.86, z1 - 0.05)]
        prof += [(0.95, H + 0.3), (0, H + 0.7)]
        C.lathe(bm, [(r * U.ST, z * U.ST) for r, z in prof], 7, mat=U.BARK, phase=0.3,
                warp=lambda p, k, i: p + U.V(off(p.z / U.ST)))
        crown = Vector((0, 0, H + 0.3)) + off(H)
        # leaves
        y0 = rng.uniform(0, 360)
        for i in range(nleaves):
            yaw = y0 + i * 360 / nleaves + rng.uniform(-14, 14)
            up_leaf = i % 2 == 0
            U.leaf(bm, crown, yaw, length=rng.uniform(10.4, 11.4), width=rng.uniform(3.9, 4.3), thick=0.65,
                   pitch=math.radians(rng.uniform(46, 58) if up_leaf else rng.uniform(26, 36)),
                   bend=rng.uniform(0.95, 1.25), curl=math.radians(rng.uniform(300, 330)), curl_frac=0.42, n=12,
                   fold=-0.16, roll=rng.uniform(-0.25, 0.25), side_bend=rng.uniform(-0.25, 0.25),
                   wprof=lambda u: U.wprof_banana(u, tip=0.34, a=0.17, p=1.2), tipthick=0.8, dense=0.5)
        # banana bunch under the crown
        a = math.radians(bunch_yaw)
        hd = Vector((math.cos(a), math.sin(a), 0))
        hub = crown + hd * 2.2 + Vector((0, 0, -3.4))
        U.tube(bm, [crown + hd * 0.6 + Vector((0, 0, -0.3)), hub + Vector((0, 0, 0.9)), hub + Vector((0, 0, -1.9))],
               [0.45, 0.5, 0.4], sides=5, mat=U.BANANA)
        for tier, (dz, n, r) in enumerate([(0.6, 4, 0.55), (-0.9, 3, 0.45)]):
            for j in range(n):
                b = a + math.radians(j * 360 / n + tier * 45)
                d = Vector((math.cos(b), math.sin(b), 0))
                U.banana(bm, hub + Vector((0, 0, dz)) + d * r, d * 0.55 + Vector((0, 0, 1.0)), length=2.0, r=0.55, n=2, up=-d)
        # foot: mauve rock, grass tuft, blossom
        ra = math.radians(rock_yaw)
        rp = Vector((math.cos(ra), math.sin(ra), 0)) * 2.6
        U.rock_band(bm, rp.x * 1.1, rp.y * 1.1, 0, 1.9, 1.9, 1.3, seg=6, seed=seed, mat=U.ROCK_BANDS[0], sx=1.3, top_in=0.7)
        ta = ra - math.radians(75)
        U.tuft(bm, Vector((math.cos(ta), math.sin(ta), 0)) * 2.2, n=5, h=2.6, w=1.2, seed=seed)
        if blossom:
            ba = ra + math.radians(55)
            U.blossom(bm, Vector((math.cos(ba), math.sin(ba), 0.55)) * 1.0 + Vector((math.cos(ba), math.sin(ba), 0)) * 2.4,
                      normal=(math.cos(ba) * 0.4, math.sin(ba) * 0.4, 1))
        ob = C.obj_from_bm(name, bm, [], sharp=38)
        lo, hi = C.bounds()
        print("natural size (studs)", [(hi[i] - lo[i]) / U.ST for i in range(3)])
        C.fit(14, 20, 14)
        tree = U.build_tree()
        U.paint(ob, U.BARK, z0=-3, tree=tree)
        U.paint(ob, U.LEAF, uw=0.55, ao=0.25, z0=8, rim=0.65, tree=tree)
        U.paint(ob, U.BANANA, tree=tree)
        U.paint_strata(ob, [U.ROCK_BANDS[0]])
        U.paint(ob, U.GRASS, uw=0.5, z0=-1, rim=0.6, tree=tree)
        U.paint(ob, U.PINK, ao=0.1, z0=-1, cool=0.2, tree=tree)
        U.paint(ob, U.CREAM, ao=0.0, tree=tree)
        U.finish(ob)
        M.wear(ob, U.PAL[U.BARK][0], faces=lambda p: p.material_index == U.BARK)   # lighter collar rims
        M.foot_stain(ob, height=2.5, amount=0.25, faces=lambda p: p.material_index == U.BARK)
        U.edge_soft(ob, lambda p: p.material_index in (U.LEAF, U.BANANA, U.GRASS, U.PINK, U.CREAM), 55)
        U.edge_soft(ob, lambda p: p.material_index in U.ROCK_BANDS, 50)
        U.tag(ob)
    return build


for name, args in [("L2_Palm_A", (3.0, 0, 6, 11, -100, 230, True)),
                   ("L2_Palm_B", (3.4, 160, 7, 23, 80, -30, False))]:
    if U.want(name):
        M.run(name, make(name, *args), budget=2000, feature="trunk leans toward the banana bunch side",
              pivot="bottom centre", sheet=((35, 18), (215, 18)))

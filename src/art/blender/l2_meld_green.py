"""Meld kit, living pieces (S15 rows 1-4, assets.md §E): MossPatch_A/B/C, RootOver_A/B, GrassSkirt, VineDrape_A/B.
Material system v3 (l2_mat): moss pads __Moss, grass tongues __Grass, roots / vine stems __Bark, leaves __Leaf.
Flush rules in l2_meld_util (bottom Z 0.02, back Y -0.02; wall on +Y, front -Y).
Run one: L2_ONLY=MossPatch_A blender ... -P l2_meld_green.py"""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C
import l2_stone_util as SU
import l2_skyprops_util as U
import l2_meld_util as MU
import l2_mat as M

MOSSM, GRASSM, BARKM, LEAFM = 0, 1, 2, 3
MATS = {MOSSM: "Moss", GRASSM: "Grass", BARKM: "Bark", LEAFM: "Leaf"}
SHEET = ((35, 26), (215, 26))
S = C.s


def finish(ob, z=None, stain=None):
    zz = {} if z is None else dict(z0=z[0], z1=z[1])
    U.finish(ob, {MOSSM: (*MU.MOSS, dict(ao=0.2, **zz)), GRASSM: (*MU.MOSS, dict(ao=0.25, **zz)),
                  BARKM: (*MU.BARK, dict(ao=0.35, **zz)), LEAFM: (*MU.LEAF, dict(ao=0.3, **zz))}, MATS,
             wear=[(MU.BARK[0], lambda p: p.material_index == BARKM)], stain=stain,
             soften=lambda p: p.material_index in (MOSSM, GRASSM, BARKM))


# ---------------------------------------------------------------- moss pads (54 tris: 14-point outline of 3 rounded lobes)
def moss_patch(name, w, d, h, seed):
    def build():
        rng = random.Random(seed)
        n, lobes = 14, 3
        ph = rng.uniform(0, 1)
        # pass 8 (was a pointed star): full rounded lobes (sqrt of a sine bump) pinched at shallow notches
        rad = [0.74 + 0.3 * math.sqrt(math.sin(math.pi * ((k * lobes / n + ph) % 1))) + rng.uniform(-0.03, 0.03)
               for k in range(n)]
        ring = lambda k_r, z: [(w / 2 * rad[k] * k_r * math.cos(2 * math.pi * k / n),
                                d / 2 * rad[k] * k_r * math.sin(2 * math.pi * k / n), z) for k in range(n)]
        bm = bmesh.new()
        R = [[bm.verts.new(Vector(p) * C.STUD) for p in ring(k, z)] for k, z in ((1.0, MU.Z0), (0.84, h * 0.72))]
        top = bm.verts.new(Vector((0, 0, h)) * C.STUD)
        for k in range(n):
            bm.faces.new((R[0][k], R[0][(k + 1) % n], R[1][(k + 1) % n], R[1][k]))
        for k in range(n):
            bm.faces.new((R[1][k], R[1][(k + 1) % n], top))
        bot = bm.faces.new(R[0][::-1])
        bmesh.ops.triangulate(bm, faces=[bot])
        for f in bm.faces:
            f.material_index = MOSSM
        ob = C.obj_from_bm(name, bm, [], smooth=True)
        C.fit(w, h - MU.Z0, d)   # lobes change the extent: fit the outline to w x d, then lift to the flush height
        for v in ob.data.vertices:
            v.co.z += S(MU.Z0)
        MU.check_flush(ob, bottom=True)
        finish(ob, z=(-1.0, h + 0.4))
    M.run(name, build, 60, feature="Lobed pad, flat bottom; lay it over slab joints and stone edges.",
          pivot="bottom centre (floor Z 0)", sheet=SHEET)


# ---------------------------------------------------------------- root-over (10 x 3 x 4)
def root_over(name, path, radii, curl, sprigs, seed):
    """path: root centreline (studs) from its buried foot; curl: (start, dir, radius, turns, r0, r1) ends it."""
    def build():
        rng = random.Random(seed)
        bm = bmesh.new()
        U.tube(bm, path, radii, sides=7, mat=BARKM)
        st, d, R, turns, r0, r1 = curl
        SU.horn(bm, st, d, (0, 0, 1), R, turns=turns, r0=r0, r1=r1, sx=1.0, sy=1.0, sides=7, n=10, mat=BARKM, tag=False)
        for a, b, r in ((path[1], Vector(path[1]) + Vector((0.4, -1.5, -1.2)), 0.38),
                        (path[3], Vector(path[3]) + Vector((0.6, 1.4, -1.6)), 0.34)):   # two rootlets into the ground
            U.tube(bm, [a, Vector(a).lerp(Vector(b), 0.5) + Vector((0, 0, 0.2)), b], [r, r * 0.7, r * 0.35], sides=5,
                   mat=BARKM)
        for p, dd in sprigs:   # leaf sprigs on the root's back
            for k in range(3):
                a = 2 * math.pi * k / 3 + rng.uniform(-0.3, 0.3)
                MU.leaf(bm, p, (math.cos(a) * 0.8 + dd[0], math.sin(a) * 0.8 + dd[1], 0.55), size=1.5, mat=LEAFM)
        U.clip_below(bm, S(MU.Z0))
        ob = C.obj_from_bm(name, bm, [], sharp=50)
        MU.check_flush(ob, bottom=True)
        finish(ob, z=(-1.0, 4.5), stain=(0.8, 0.3))
    M.run(name, build, 400, feature="Root arches over a kerb (clearance under the arch) and ends in an upturned curl.",
          pivot="bottom centre (floor Z 0)", sheet=SHEET)


# ---------------------------------------------------------------- grass skirt (10 x 1.5 x 2)
def grass_skirt():
    NAME = "L2_GrassSkirt"

    def build():
        # pivot = the rock's top front edge: pad on the top (Z >= 0.02, Y 0..1.6), tongues down the front (Y <= -0.02)
        # pass 8 (was triangular teeth): five rounded U-lobes, two rings low across each lobe, shallow notches
        # between them; 6-point profile so 16 rings stay inside the 200-tri budget
        rng = random.Random(61)
        xs = [-5 + 10 * k / 15 for k in range(16)]
        L = [0.35 if k % 3 == 0 else rng.uniform(1.3, 1.5) for k in range(16)]
        L[0] = L[-1] = 0.3
        rings = []
        for x, l in zip(xs, L):
            tip = 0.36 - l
            rings.append([(x, 1.6, MU.Z0), (x, 1.6, 0.16), (x, -0.05, 0.36), (x, -0.38, tip + 0.2),
                          (x, MU.Y0, tip + 0.05), (x, MU.Y0, MU.Z0)])
        bm = bmesh.new()
        SU.loft(bm, rings, bevel=0, mat=GRASSM, tag=False)
        ob = C.obj_from_bm(NAME, bm, [], sharp=60)
        me = ob.data
        assert abs(min(v.co.z for v in me.vertices if v.co.y > 0) - S(MU.Z0)) < 1e-5   # pad flush on the top
        assert abs(max(v.co.y for v in me.vertices if v.co.z < 0) - S(MU.Y0)) < 1e-5   # tongues flush on the face
        finish(ob, z=(-1.6, 0.6))
    M.run(NAME, build, 200, feature="Pad lies on the top (+Y side of the edge), five rounded tongues hang down the -Y face.",
          pivot="the top front edge of the rock / wall, centred on X (top Z 0, face Y 0; mesh 0.02 off both)",
          sheet=((35, 24), (215, 24)))


# ---------------------------------------------------------------- vine drape (6 x 8 x 1)
def vine_drape(name, swags, strands, seed):
    def build():
        rng = random.Random(seed)
        bm = bmesh.new()
        top = 8.0
        r_st = 0.3
        for x0, x1, sag in swags:   # woody swags pinned at the wall top
            pts = [Vector((x0 + (x1 - x0) * t / 4, -0.34, top - 0.45 - sag * 4 * (t / 4) * (1 - t / 4))) for t in range(5)]
            U.tube(bm, pts, [r_st + 0.06] + [r_st] * 3 + [r_st + 0.06], sides=4, mat=BARKM)
            for t in (1, 3):
                p = pts[t]
                MU.leaf(bm, p + Vector((0, -0.25, 0)), (rng.uniform(-0.6, 0.6), -0.12, rng.choice((-1, 1)) * 0.5),
                        size=1.4, mat=LEAFM)
        for x, z0, length in strands:   # hanging tendrils with leaf pairs
            pts = [Vector((x, -0.3, z0)), Vector((x + 0.25, -0.32, z0 - length * 0.5)), Vector((x - 0.1, -0.3, z0 - length))]
            U.tube(bm, pts, [0.22, 0.18, 0.12], sides=3, mat=BARKM)
            for k in range(2):
                p = Vector(pts[0]).lerp(pts[2], (k + 0.7) / 2.2)
                for sd in (-1, 1):
                    MU.leaf(bm, p + Vector((0, -0.15, 0)), (sd * 0.8, -0.08, -0.45), size=1.2, mat=LEAFM)
        MU.clip_back(bm)
        lo = min(v.co.z for v in bm.verts)
        for v in bm.verts:   # bottom of the lowest leaf at Z 0 (so `top` = 8 is the wall-top line)
            v.co.z -= lo - S(MU.Z0)
        ob = C.obj_from_bm(name, bm, [], sharp=50)
        MU.check_flush(ob, bottom=False, back=True)
        finish(ob, z=(-1.0, 9.0))
    M.run(name, build, 300, feature="Flat back on the wall face (+Y); swags pinned along the top, tendrils hang to -Z.",
          pivot="bottom of the back plane, centred on X (wall face Y 0); the swag tops sit 0.45 below the top: put the "
                "top at the wall's top edge", sheet=((30, 14), (210, 14)))


ALL = (("MossPatch_A", lambda: moss_patch("L2_MossPatch_A", 4.0, 3.0, 0.42, 1)),
       ("MossPatch_B", lambda: moss_patch("L2_MossPatch_B", 6.0, 4.4, 0.48, 2)),
       ("MossPatch_C", lambda: moss_patch("L2_MossPatch_C", 8.0, 5.5, 0.55, 3)),
       ("RootOver_A", lambda: root_over(
           "L2_RootOver_A",
           [(-5.0, 1.2, -0.6), (-3.8, 0.9, 0.6), (-2.0, 0.2, 1.7), (0.0, -0.4, 1.95), (1.8, -0.8, 1.5), (2.8, -0.9, 0.8)],
           [0.95, 0.9, 0.82, 0.72, 0.65, 0.6], ((2.8, -0.9, 0.8), (0.7, -0.2, -0.7), 1.3, 1.0, 0.6, 0.2),
           [((-2.0, 0.2, 2.4), (0.2, 0)), ((0.4, -0.4, 2.55), (0, 0.2))], 71)),
       ("RootOver_B", lambda: root_over(
           "L2_RootOver_B",
           [(-5.0, -1.2, -0.6), (-3.6, -0.6, 0.8), (-1.8, 0.3, 1.7), (0.2, 0.8, 1.95), (2.0, 0.6, 1.5), (3.2, 0.0, 0.7)],
           [0.95, 0.9, 0.8, 0.72, 0.64, 0.58], ((3.2, 0.0, 0.8), (0.6, -0.4, -0.5), 1.0, 1.05, 0.56, 0.18),
           [((-1.6, 0.3, 2.35), (0, 0.2)), ((1.4, 0.7, 2.35), (0.2, 0))], 72)),
       ("GrassSkirt", grass_skirt),
       ("VineDrape_A", lambda: vine_drape("L2_VineDrape_A", [(-3.0, 0.0, 1.1), (0.0, 3.0, 0.8)],
                                          [(-1.6, 6.9, 4.5), (0.6, 7.1, 6.8), (2.2, 7.0, 3.6)], 81)),
       ("VineDrape_B", lambda: vine_drape("L2_VineDrape_B", [(-3.0, 3.0, 1.5)],
                                          [(-2.0, 7.1, 6.0), (-0.3, 6.6, 3.8), (1.3, 6.8, 6.9), (2.3, 7.2, 3.0)], 82)))
if __name__ == "__main__":
    only = os.environ.get("L2_ONLY", "")
    for nm, fn in ALL:
        if not only or only == nm:
            fn()

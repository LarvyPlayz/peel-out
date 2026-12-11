"""L2_Boulder_A/B/C (S07 row 4, left): faceted mauve strata stacks with a mossy grass cap draping in rounded tongues.
L2_FloatRock: small floating step, flat grass top radius 6 exactly at Z 0 (pivot top centre; collision cylinder r 6,
layout.md final), tapering three-band strata body ~13 deep, three curled hanging roots. Front -Y.
Run: blender -b --factory-startup --python-exit-code 1 -P l2_nature_rock.py [-- L2_Boulder_A]"""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C
import l2_mat as M
import l2_nature_util as U

SHEET = ((35, 18), (215, 18))
B0, B1, B2, B3 = U.ROCK_BANDS


def ellipse_r(r, sx, sy):
    return lambda th: r / math.sqrt((math.cos(th) / sx) ** 2 + (math.sin(th) / sy) ** 2)


def paint_rock(ob, z0, z1, ground="auto", foot=0.0):
    """Rock: each stratum its own ramp (lit top edge, shade undercut, S07); grass, Bark roots, leaves, blossoms."""
    U.paint_strata(ob, ground=ground)
    U.paint_rest(ob, ground=ground)
    U.seal(ob, foot=foot)


# ---------------------------------------------------------------- boulders
def boulder(name, size, bands, cap, extras, seed, seg=9):
    """bands: [(cx, cy, z0, z1, r0, r1, sx, sy, mat)], cap: (cx, cy, z, r, sx, sy, tongue spec)."""
    def build():
        bm = bmesh.new()
        for i, (cx, cy, z0, z1, r0, r1, sx, sy, mat) in enumerate(bands):
            U.rock_band(bm, cx, cy, z0, z1, r0, r1, seg=seg, seed=seed + i, mat=mat, sx=sx, sy=sy, phase=0.4 * i,
                        jr=0.1, jz=0.3, top_in=0.84)
        cx, cy, z, r, sx, sy, spec = cap
        U.grass_cap(bm, ellipse_r(r + 0.15, sx, sy), z + 0.3, seg=30, drop=U.tongues([(a, w, d * 1.7) for a, w, d in spec], 0.8),
                    out=0.85, lip=0.5, thick=1.5, dome=0.3, cx=cx, cy=cy)
        extras(bm)
        ob = C.obj_from_bm(name, bm, [], sharp=32)
        lo, hi = C.bounds()
        print("natural size (studs)", [(hi[i] - lo[i]) / U.ST for i in range(3)])
        C.fit(*size)
        paint_rock(ob, 0, size[1], foot=1.5)
    return build


def extras_a(bm):
    U.blossom(bm, (-1.2, -1.6, 6.3), normal=(-0.1, -0.2, 1))
    U.tuft(bm, (3.9, -2.2, 0), n=2, h=2.0, w=0.9, seed=2, rings=1, sec=3)


def extras_b(bm):
    U.blossom(bm, (0.6, -1.2, 7.75), normal=(0.1, -0.25, 1))


def extras_c(bm):
    U.tuft(bm, (0.3, -0.2, 3.95), n=3, h=1.4, w=0.7, seed=5, rings=2, spread=0.8)


BOULDERS = [
    ("L2_Boulder_A", (10, 6, 8),
     [(0, 0, 0, 3.0, 4.6, 4.4, 1.15, 0.85, B2), (-0.3, 0.1, 2.7, 5.5, 4.0, 3.5, 1.1, 0.9, B0),
      (3.6, -1.6, 0, 2.2, 1.9, 1.5, 1.0, 1.0, B3)], 
     (-0.3, 0.1, 5.55, 3.15, 1.1, 0.9, [(-80, 34, 1.6), (20, 28, 1.1), (150, 36, 1.5), (230, 22, 0.9)]), extras_a, 11),
    ("L2_Boulder_B", (8, 7.5, 7),
     [(0, 0, 0, 3.6, 3.8, 3.6, 1.0, 0.95, B1), (-0.2, 0.2, 3.3, 7.0, 3.3, 2.8, 1.0, 0.9, B0),
      (2.8, -1.4, 0, 2.6, 2.0, 1.6, 1.0, 1.0, B3)],
     (-0.2, 0.2, 7.0, 2.55, 1.0, 0.9, [(-95, 30, 1.8), (0, 30, 1.0), (120, 40, 1.6), (210, 25, 1.2)]), extras_b, 23),
    ("L2_Boulder_C", (6, 4, 5),
     [(0, 0, 0, 2.2, 2.9, 2.7, 1.05, 0.9, B1), (0.1, 0, 2.0, 3.6, 2.6, 2.2, 1.0, 0.92, B0)],
     (0.1, 0, 3.6, 2.0, 1.0, 0.92, [(-70, 40, 1.2), (60, 35, 0.9), (180, 45, 1.4)]), extras_c, 37),
]


# ---------------------------------------------------------------- float rock
def floatrock(name):
    def build():
        bm = bmesh.new()
        R = 6.0   # layout.md final: FloatRock_1..3 colliders are r 6
        k = R / 5.0
        U.grass_cap(bm, lambda th: R, 0.0, seg=40, drop=U.tongues([(-95, 26, 2.2), (-20, 20, 1.3), (60, 30, 2.6),
                                                                   (150, 24, 1.6), (215, 22, 2.0)], 0.9),
                    out=0.8, lip=0.5, thick=1.4, dome=0.0, inner=0.5)
        bands = [(0, 0, -4.8, -0.4, 4.1 * k, 4.9 * k, B0), (0.3, -0.2, -8.8, -4.3, 2.9 * k, 4.0 * k, B1),
                 (-0.2, 0.3, -12.6, -8.3, 0.7 * k, 2.7 * k, B2)]
        for i, (cx, cy, z0, z1, r0, r1, mat) in enumerate(bands):
            U.rock_band(bm, cx, cy, z0, z1, r0, r1, seg=11, seed=40 + i, mat=mat, phase=0.5 * i, jr=0.13, jz=0.5,
                        top_in=0.88, bulge=1.08)
        for yaw, zr, drop, R0, curlR in ((-70, -6.5, 5.0, 1.0, 1.7), (55, -4.0, 6.0, 0.95, 1.5), (170, -8.0, 3.8, 0.85, 1.3)):
            a = math.radians(yaw)
            d = Vector((math.cos(a), math.sin(a), 0))
            r_here = (4.0 if zr > -6 else 3.1) * k
            p0 = d * (r_here - 0.6) + Vector((0, 0, zr))
            pts = [p0, p0 + d * 1.0 + Vector((0, 0, -drop * 0.35)), p0 + d * 1.2 + Vector((0, 0, -drop * 0.75)),
                   p0 + d * 0.9 + Vector((0, 0, -drop))]
            U.root(bm, pts, R0, 0.32, curlR, curl_turns=0.95, curl_n=10, up=d, sides=7, tighten=0.5)
        ob = C.obj_from_bm(name, bm, [], sharp=32)
        lo, hi = C.bounds()
        print("size (studs)", [(hi[i] - lo[i]) / U.ST for i in range(3)], "top", hi.z / U.ST)
        paint_rock(ob, -13, 0, ground=None)
    return build


for name, size, bands, cap, extras, seed in BOULDERS:
    if U.want(name):
        M.run(name, boulder(name, size, bands, cap, extras, seed), budget=800, feature="mossiest tongue faces -Y",
              pivot="bottom centre", sheet=SHEET)
if U.want("L2_FloatRock"):
    M.run("L2_FloatRock", floatrock("L2_FloatRock"), budget=2000,
          feature="flat grass top r6 at Z0; longest root hangs on the +X+Y side", pivot="top centre (grass top)", sheet=SHEET)

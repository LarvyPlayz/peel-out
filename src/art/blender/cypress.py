"""Cypress: slim faceted spire on a short trunk (ref 05, top-right). Pivot bottom centre."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
import common as C

S = C.s
NAME = "Cypress"


def build():
    rng = random.Random(7)
    trunk_m = C.material(NAME + "_Trunk", "#AB663B", rough=0.9)
    spire_m = C.material(NAME + "_Spire", "#3F7436", rough=0.85)

    bm = bmesh.new()
    C.lathe(bm, [(0, 0), (S(0.85), 0), (S(0.6), S(0.6)), (S(0.5), S(3.2))], seg=6)
    C.obj_from_bm(NAME + "_Trunk", bm, [trunk_m], smooth=False)

    prof = [(0, 1.8), (1.5, 2.3), (2.3, 4.5), (2.5, 7.5), (2.3, 11), (1.85, 14.5), (1.3, 18), (0.7, 21.2), (0, 24)]
    jit = {}
    def warp(p, k, i):  # facet the spindle: per-vertex radial jitter, slight lean toward +X near the tip
        f = jit.setdefault((k, i), rng.uniform(0.88, 1.1))
        z = p.z / S(24)
        return p.__class__((p.x * f + S(0.35) * z * z, p.y * f, p.z))
    bm = bmesh.new()
    C.lathe(bm, [(S(r), S(z)) for r, z in prof], seg=9, phase=0.3, warp=warp)
    C.obj_from_bm(NAME + "_Spire", bm, [spire_m], smooth=False)
    C.fit(5, 24, 5)


C.run(NAME, build, budget=300, feature="Spire tip leans slightly toward +X.", pivot="origin at bottom centre (trunk foot)")

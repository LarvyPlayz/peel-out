import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C

NAME = "GoldenBanana"
GOLD = "#FFC83D"
STEM = "#C98A2E"  # darker gold-brown, stem/tip only


def build():
    gold = C.material("Mat_BananaGold", GOLD, rough=0.35, spec=0.5)
    stem = C.material("Mat_BananaStem", STEM, rough=0.7)
    H = C.s(2.2)  # body; stem brings total to ~2.5 studs
    a = math.radians(52)                  # half-angle of the crescent arc
    R = H / (2 * math.sin(a))
    n = 18
    pts, radii, tang = [], [], []
    for i in range(n):
        t = i / (n - 1)
        th = -a + 2 * a * t
        # arc bows toward -X, ends curl to +X; z = height
        pts.append(Vector((R * (1 - math.cos(th)) - R * (1 - math.cos(a)) / 2, 0, R * math.sin(th))))
        tang.append(Vector((math.sin(th), 0, math.cos(th))))
        radii.append(C.s(0.55) * (math.sin(math.pi * t) ** 0.55) + 0.012)
    bm = bmesh.new()
    C.sweep(bm, pts, radii, sides=5)
    body = C.obj_from_bm(NAME + "_Body", bm, [gold])
    C.subsurf(body, 1)

    # stem: short tapered stalk continuing past the top tip, slight extra bend toward +X
    top, tt = pts[-1], tang[-1]
    bend = (tt + Vector((0.5, 0, 0))).normalized()
    spts = [top - tt * 0.03, top + tt * 0.03, top + tt * 0.06 + bend * 0.03, top + tt * 0.06 + bend * 0.07]
    bm = bmesh.new()
    C.sweep(bm, spts, [0.03, 0.028, 0.024, 0.026], sides=6)
    # little dark nub at the bottom tip
    C.add(bm, "uvsphere", C.trs(pts[0] - tang[0] * 0.01, scale=(1, 1, 1)), u_segments=8, v_segments=6, radius=0.018)
    st = C.obj_from_bm(NAME + "_Stem", bm, [stem])
    C.subsurf(st, 1)


C.run(NAME, build, budget=1500,
      feature="Stem sits on the TOP end and hooks toward +X; the banana's belly bows toward -X (ends curl to +X).",
      pivot="origin at banana centre (half height)")

"""SkylineIsle: distant floating island silhouette (ref 02): stepped strata rock cone, grass cap with drips, a village of
stucco houses + bell tower with terracotta hip roofs. Pivot bottom centre (rock tip)."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C

S = C.s
NAME = "SkylineIsle"
TOP = 80.0
# houses: (x, y, w, d, h); the tall one is the bell tower (toward -Z in Roblox = Blender +Y)
HOUSES = [(-18, -10, 14, 10, 10), (-2, -17, 12, 10, 8), (15, -8, 12, 12, 12), (-21, 12, 12, 12, 9), (3, 6, 14, 12, 14),
          (21, 15, 10, 10, 8), (-6, 22, 7, 7, 22)]


def build():
    rng = random.Random(11)
    rock_m = C.material(NAME + "_Rock", "#A67461", rough=0.95)
    grass_m = C.material(NAME + "_Grass", "#6E9C44", rough=0.9)
    house_m = C.material(NAME + "_Houses", "#F6E3C2", rough=0.9)
    roof_m = C.material(NAME + "_Roofs", "#DB7542", rough=0.85)

    prof = [(0, 0), (5, 6), (11, 16), (15, 27), (21, 29), (25, 42), (31, 45), (34, 58), (40, 61), (43, 72), (44.5, TOP - 1), (0, TOP - 1)]
    jit = {}
    bm = bmesh.new()
    C.lathe(bm, [(S(r), S(z)) for r, z in prof], seg=11, phase=0.3,
            warp=lambda p, k, i: Vector((p.x * jit.setdefault((k, i), rng.uniform(0.88, 1.08)),
                                          p.y * jit[(k, i)], p.z)))
    C.obj_from_bm(NAME + "_Rock", bm, [rock_m], smooth=False)

    # grass cap: flat top, lip with alternating drips
    gp = [(0, TOP + 1.5), (44.5, TOP + 1.5), (45.5, TOP + 0.5), (45.6, TOP - 2.0), (44.6, TOP - 3.0), (0, TOP - 3.0)]
    bm = bmesh.new()
    C.lathe(bm, [(S(r), S(z)) for r, z in gp], seg=22,
            warp=lambda p, k, i: Vector((p.x, p.y, p.z - (S(2.5) if (i == 3 and k % 2) else 0))))
    C.obj_from_bm(NAME + "_Grass", bm, [grass_m], smooth=False)

    houses, roofs = bmesh.new(), bmesh.new()
    base = TOP + 1.5
    for x, y, w, d, h in HOUSES:
        C.add(houses, "cube", C.trs((S(x), S(y), S(base + h / 2 - 0.5)), scale=(S(w), S(d), S(h + 1))), size=1.0)
        o = 0.8
        c = [roofs.verts.new((S(x + sx * (w / 2 + o)), S(y + sy * (d / 2 + o)), S(base + h - 0.5)))
             for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        apex = roofs.verts.new((S(x), S(y), S(base + h - 0.5 + 0.45 * min(w, d) + (2 if h > 20 else 0))))
        roofs.faces.new(c[::-1])
        for i in range(4):
            roofs.faces.new((c[i], c[(i + 1) % 4], apex))
    C.obj_from_bm(NAME + "_Houses", houses, [house_m], smooth=False)
    C.obj_from_bm(NAME + "_Roofs", roofs, [roof_m], smooth=False)
    C.fit(90, 110, 90)


C.run(NAME, build, budget=1500, feature="Bell tower stands on the Blender +Y side (Roblox -Z) of the village.",
      pivot="origin at bottom centre (rock tip)", el=15)

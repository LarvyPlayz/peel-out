"""IslandUnderside_A/B/C: craggy inverted cones, open flat top at z=0 for the grass deck."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C

R = C.s(19.2)   # rim radius (~40 studs across incl. vines)
SIDES, RINGS = 32, 18


def rock(bm, rng, H, pw, bulge, ledge, tip_off):
    harm = [(k, rng.uniform(0.025, 0.06), rng.uniform(0, 2 * math.pi)) for k in (2, 3, 5, 7)]
    outline = lambda th: 1 + sum(a * math.sin(k * th + p) for k, a, p in harm)
    base = lambda t: R * (1 - t) ** pw * (1 + bulge * math.sin(math.pi * t))
    # irregular strata bands: each band = lip ring (bulges out), belly ring, tuck ring (pulls in)
    nb = RINGS // 3
    w = [rng.uniform(0.7, 1.3) for _ in range(nb)]
    edges = [0.93 * sum(w[:b]) / sum(w) for b in range(nb + 1)]
    mats = [b % 2 for b in range(nb)]  # alternate light/dark strata; band thickness is random
    rings, ring_mat = [], []
    for b in range(nb):
        t0, t1 = edges[b], edges[b + 1]
        lumps = [(k, rng.uniform(0.05, 0.12), rng.uniform(0, 6.28)) for k in (3, 5, 7)]
        tilt, tdir = rng.uniform(0.002, 0.008) * H, rng.uniform(0, 6.28)
        for t, f in ((t0, 1 + ledge), (t0 + 0.5 * (t1 - t0), 1 + ledge * 0.5), (t1 - 0.012, 1 - ledge)):
            rim = b == 0 and t == t0
            c = Vector(tip_off) * t * t
            ring = []
            for k in range(SIDES):
                th = 2 * math.pi * k / SIDES
                lump = 1 if rim else (1 + sum(a * math.sin(kk * th + p) for kk, a, p in lumps)) * rng.uniform(0.95, 1.05)
                rr = min(base(t) * (1 if rim else f) * outline(th + t * 0.6) * lump, R * outline(th) * 0.99)  # rim stays widest
                dz = 0 if rim else tilt * math.cos(th - tdir)
                ring.append(bm.verts.new((c.x + rr * math.cos(th), c.y + rr * math.sin(th), -H * t + dz)))
            rings.append(ring)
            ring_mat.append(mats[b])
    tip = bm.verts.new((tip_off[0], tip_off[1], -H))
    for i in range(len(rings) - 1):
        for k in range(SIDES):
            j = (k + 1) % SIDES
            f = bm.faces.new((rings[i][k], rings[i + 1][k], rings[i + 1][j], rings[i][j]))  # outward winding
            f.material_index = ring_mat[i + 1]
    for k in range(SIDES):
        bm.faces.new((rings[-1][k], tip, rings[-1][(k + 1) % SIDES]))

    def surface(th, t):  # approx point on the rock surface (for stalactites/vines)
        r = R * (1 - t) ** pw * (1 + bulge * math.sin(math.pi * t)) * outline(th + t * 0.6)
        c = Vector(tip_off) * t * t
        return Vector((c.x + r * math.cos(th), c.y + r * math.sin(th), -H * t))
    return surface


def build_variant(name, seed, H, pw, bulge, ledge, tip_off, stal, vines):
    rng = random.Random(seed)
    rock_m = C.material(f"Mat_{name}_Rock", "#C9B8E8", rough=0.85)
    strata_m = C.material(f"Mat_{name}_Strata", "#A897CC", rough=0.85)
    vine_m = C.material(f"Mat_{name}_Vine", "#BFE8C8", rough=0.7)

    bm = bmesh.new()
    surface = rock(bm, rng, H, pw, bulge, ledge, tip_off)
    for th_deg, t, L, rad in stal:   # little hanging rock spikes, darker strata colour
        th = math.radians(th_deg)
        p = surface(th, t)
        inward = Vector((p.x, p.y, 0)) * 0.12
        C.add(bm, "cone", C.trs(p - inward - Vector((0, 0, L / 2 - 0.3))), mat=1, cap_ends=True, cap_tris=False,
              segments=6, radius1=0.08, radius2=rad, depth=L)
    ob = C.obj_from_bm(name + "_Rock", bm, [rock_m, strata_m], smooth=True)
    C.subsurf(ob, 1)

    bm = bmesh.new()
    for th_deg, L in vines:   # roots hang from just under the rim, swaying, with a leaf bud at the end
        th = math.radians(th_deg)
        top = surface(th, 0.02)
        out = Vector((math.cos(th), math.sin(th), 0))
        side = Vector((-math.sin(th), math.cos(th), 0))
        ph = rng.uniform(0, 6.28)
        n = 8
        pts = [top + out * 0.05 - Vector((0, 0, 0.6)) + out * (0.35 * math.sin(math.pi * j / n * 0.7)) +
               side * (0.3 * math.sin(j * 0.9 + ph) * j / n) - Vector((0, 0, L * j / n)) for j in range(n + 1)]
        C.sweep(bm, pts, [0.24 - 0.1 * j / n for j in range(n + 1)], sides=6)
        C.add(bm, "uvsphere", C.trs(pts[-1] - Vector((0, 0, 0.3)), (0, 0, th), (0.7, 1.2, 1.0)),
              u_segments=8, v_segments=6, radius=0.42)
    C.obj_from_bm(name + "_Vines", bm, [vine_m], smooth=True)


VARIANTS = [
    ("IslandUnderside_A", dict(seed=11, H=C.s(30), pw=0.85, bulge=0.12, ledge=0.12, tip_off=(0, 0),
                               stal=[(60, 0.55, 2.2, 0.7), (230, 0.6, 1.8, 0.6)],
                               vines=[(0, 4.2), (75, 2.4), (150, 3.0), (215, 2.0), (290, 2.7)]),
     "Longest vine hangs on the +X side; tip is centred."),
    ("IslandUnderside_B", dict(seed=22, H=C.s(26), pw=0.6, bulge=0.2, ledge=0.1, tip_off=(C.s(5), 0),
                               stal=[(20, 0.5, 2.0, 0.7), (140, 0.55, 2.4, 0.8), (260, 0.45, 1.6, 0.6)],
                               vines=[(100, 3.2), (190, 2.4), (300, 2.8)]),
     "Fat rounded underside whose bottom tip drifts toward +X."),
    ("IslandUnderside_C", dict(seed=33, H=C.s(30), pw=1.25, bulge=0.28, ledge=0.14, tip_off=(0, -C.s(5)),
                               stal=[(200, 0.5, 2.0, 0.6)],
                               vines=[(30, 3.5), (95, 2.2), (160, 2.8), (220, 1.8), (275, 3.0), (330, 2.4)]),
     "Skinny spike whose bottom tip leans toward +Z (Roblox front)."),
]

for name, kw, feature in VARIANTS:
    C.run(name, lambda: build_variant(name, **kw), budget=8000, feature=feature,
          pivot="origin at the centre of the flat open top rim (y=0); the rock hangs below", el=4)

"""Small foliage set (S06 middle + bottom rows): L2_LeafPlant_A/B (5-6 broad blades that arch out and end in a full
curl), L2_Bush_A/B (dome of many small overlapping leaves + blossoms), L2_FlowerBed, L2_PottedPlant, L2_GrassTuft,
L2_Vine (curled woody stem with hanging leaf strings, pivot top centre), L2_Blossom. Pivot bottom centre, front -Y.
Every leaf is the thick vein-section leaf (U.leaf sec=8): rim band painted lighter, carved centre vein, rounded tip.
Material system v3: Leaf / Bark / Peel (blossoms) / StoneFace (trough, clay pot), split by l2_mat.run.
Run: blender -b --factory-startup --python-exit-code 1 -P l2_nature_plants.py [-- L2_Bush]"""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C
import l2_mat as M
import l2_nature_util as U

SHEET = ((35, 18), (215, 18))
SOFT = (U.LEAF, U.DEEP, U.GRASS, U.PINK, U.CREAM, U.BARK)


def paint_all(ob, uw_leaf=0.5, pin=0.4):
    """pin: leaves/blossoms ramp from `pin` x height below the foot, so the plant sits mid -> lit (S06 is bright
    yellow-green down to the base; only the deep heart goes dark)."""
    lo, hi = C.bounds()
    z0, z1 = lo.z / U.ST, hi.z / U.ST
    zp = z0 - pin * (z1 - z0)
    tree = U.build_tree()
    U.paint(ob, U.DEEP, ao=0.2, tree=tree)
    U.paint(ob, U.LEAF, uw=uw_leaf, ao=0.25, z0=zp, z1=z1, rim=0.65, tree=tree)
    U.paint(ob, U.GRASS, uw=0.4, z0=zp, z1=z1, rim=0.6, tree=tree)
    U.paint(ob, U.BARK, uw=0.3, tree=tree)
    U.paint(ob, U.STUCCO, tree=tree)
    U.paint(ob, U.CLAY, tree=tree)
    U.paint(ob, U.PINK, ao=0.1, z0=zp, z1=z1, cool=0.2, tree=tree)
    U.paint(ob, U.CREAM, ao=0.0, tree=tree)
    U.finish(ob)
    U.edge_soft(ob, lambda p: p.material_index in SOFT, 55)
    M.wear(ob, U.PAL[U.STUCCO][0], faces=lambda p: p.material_index == U.STUCCO)
    M.wear(ob, U.PAL[U.CLAY][0], faces=lambda p: p.material_index == U.CLAY)
    U.tag(ob)


def natural(tag=""):
    lo, hi = C.bounds()
    print("natural size (studs)", tag, [round((hi[i] - lo[i]) / U.ST, 2) for i in range(3)])


# ---------------------------------------------------------------- leaf plant
CURLY = lambda u: U.wprof_banana(u, tip=0.32, a=0.16, p=1.15)


def leafplant(name, size, outer, inner, n, seed, blossom, L, W, pitch_o, pitch_i, bend_o, Li):
    rng = random.Random(seed)

    def build():
        bm = bmesh.new()
        y0 = -90 + rng.uniform(-8, 8)   # one blade toward the viewer (-Y), the others fanned symmetric
        for k in range(outer):  # broad blades arch out, then roll the tip down and under into a full scroll
            yaw = y0 + k * 360 / outer + rng.uniform(-10, 10)
            U.leaf(bm, (0, 0, 0.3), yaw, L * rng.uniform(0.95, 1.05), W * rng.uniform(0.95, 1.05), 0.95,
                   pitch=math.radians(pitch_o + rng.uniform(-3, 3)), bend=bend_o * rng.uniform(0.95, 1.05),
                   curl=math.radians(rng.uniform(340, 360)), curl_frac=0.45, n=n, fold=-0.1,
                   roll=rng.uniform(-0.15, 0.15), side_bend=rng.uniform(-0.25, 0.25), wprof=CURLY, tipthick=0.8,
                   dense=0.55)
        for k in range(inner):  # taller centre blades, tips curl out the other way
            yaw = y0 + 180 / outer + k * 360 / max(inner, 1) + rng.uniform(-15, 15)
            U.leaf(bm, (0, 0, 0.3), yaw, Li * rng.uniform(0.96, 1.04), W * 0.78, 0.9,
                   pitch=math.radians(pitch_i + rng.uniform(-2, 2)), bend=rng.uniform(0.7, 0.8),
                   curl=math.radians(rng.uniform(320, 340)), curl_frac=0.38, n=n, fold=-0.1,
                   roll=rng.uniform(-0.15, 0.15), wprof=CURLY, tipthick=0.8, u0=0.15, dense=0.55)
        # deep heart where the blades meet
        U.rock_band(bm, 0, 0, 0, 0.9, 1.1, 0.7, seg=5, seed=seed, mat=U.DEEP, top_in=0.6, jr=0.05, jz=0.05)
        if blossom:
            a = math.radians(-90 + 25)
            U.blossom(bm, (2.0 * math.cos(a), 2.0 * math.sin(a), 0.9), normal=(0.35 * math.cos(a), 0.35 * math.sin(a), 1))
        ob = C.obj_from_bm(name, bm, [], sharp=60)
        natural(name)
        C.fit(*size)
        paint_all(ob, 0.6)
    return build


# ---------------------------------------------------------------- bush
def bush(name, seed, tiers, nblossom):
    rng = random.Random(seed)

    def build():
        bm = bmesh.new()
        core = U.lobes_bm([((0, 0, 1.2), 1.7, (1.3, 1.05, 0.75)), ((0.7, 0.3, 1.6), 1.3, (1, 1, 0.85)),
                           ((-0.8, -0.2, 1.4), 1.2, (1, 1, 0.85))], seed, 40)
        U.merge(bm, core, U.DEEP)
        y0 = rng.uniform(0, 360)
        # dome of overlapping leaves lying on an ellipsoid (Rh x Rh x Rv over z0) like shingles, tips lifted:
        # (count, polar angle of the leaf base from the top deg, length, width)
        Rh, Rv, zc = 3.0, 2.9, 0.2
        for tier, (n, phi, L, W, lift, bk) in enumerate(tiers):
            for k in range(n):
                yaw = y0 + tier * 360 / n / 2 + k * 360 / n + rng.uniform(-9, 9)
                a, ph = math.radians(yaw), math.radians(phi + rng.uniform(-4, 4))
                base = Vector((math.cos(a) * Rh * 0.9 * math.sin(ph) * 1.15, math.sin(a) * Rh * 0.9 * math.sin(ph),
                               zc + Rv * 0.9 * math.cos(ph)))
                span = L / Rh
                U.leaf(bm, base, yaw, L * rng.uniform(0.92, 1.08), W * rng.uniform(0.92, 1.08), 0.6,
                       pitch=-ph * bk + math.radians(lift), bend=span * 0.8 * bk, n=3, fold=-0.2,
                       roll=rng.uniform(-0.25, 0.25), wprof=U.wprof_round, tipthick=0.6, round_tip=0.3)
        tops = [(0.3, -0.9, 3.15), (1.6, -0.4, 2.6), (-1.5, -0.6, 2.7), (0.2, 1.0, 3.0), (-0.6, -1.7, 1.95)]
        for k in range(nblossom):
            x, y, z = tops[k]
            nrm = Vector((x * 0.25, y * 0.35, 1)).normalized()
            U.blossom(bm, (x, y, z + 0.6), normal=nrm, spin=k * 0.7)   # sits on top of the leaves (S06)
        ob = C.obj_from_bm(name, bm, [], sharp=60)
        natural(name)
        C.fit(6, 4, 5)
        paint_all(ob, 0.45)
    return build


# ---------------------------------------------------------------- flower bed
def chamfer_block(bm, poly_bottom, h, ch, mat):
    """Block from a 4-point footprint (studs, CCW): straight sides, chamfered top rim. 20 tris."""
    cx = sum(p[0] for p in poly_bottom) / 4
    cy = sum(p[1] for p in poly_bottom) / 4
    b = [bm.verts.new(U.V(x, y, 0)) for x, y in poly_bottom]
    m = [bm.verts.new(U.V(x, y, h - ch)) for x, y in poly_bottom]
    t = [bm.verts.new(U.V(cx + (x - cx) * (1 - ch / 1.2), cy + (y - cy) * (1 - ch / 1.2), h)) for x, y in poly_bottom]
    fs = [bm.faces.new(b[::-1]), bm.faces.new(t)]
    for i in range(4):
        j = (i + 1) % 4
        fs.append(bm.faces.new((b[i], b[j], m[j], m[i])))
        fs.append(bm.faces.new((m[i], m[j], t[j], t[i])))
    for f in fs:
        f.material_index = mat
    return fs


def flowerbed(name):
    rng = random.Random(4)

    def build():
        bm = bmesh.new()
        A, B = 4.0, 2.0  # outer semi-axes; wall 0.9 thick
        nb = 8
        for k in range(nb):
            a0 = 2 * math.pi * k / nb + 0.04
            a1 = 2 * math.pi * (k + 1) / nb - 0.04
            pts = []
            for a, rr in ((a0, 1.0), (a1, 1.0), (a1, 0.62), (a0, 0.62)):
                pts.append((A * rr * math.cos(a) + (0.35 * math.cos(a) if rr < 1 else 0), B * rr * math.sin(a)))
            h = 1.6 + rng.uniform(-0.12, 0.12)
            chamfer_block(bm, pts, h, 0.3, U.STUCCO)
        # leaf mound inside
        U.lens(bm, [(2.7 * math.cos(2 * math.pi * k / 8), 1.2 * math.sin(2 * math.pi * k / 8), 1.2) for k in range(8)],
               (0, 0, 1.7), (0, 0, 0.3), U.DEEP)
        for k in range(7):
            yaw = 20 + k * 360 / 7 + rng.uniform(-10, 10)
            a = math.radians(yaw)
            U.leaf(bm, (math.cos(a) * 1.3, math.sin(a) * 0.55, 1.3), yaw, rng.uniform(2.3, 2.7), 1.7, 0.5,
                   pitch=math.radians(rng.uniform(30, 45)), bend=1.0, n=4, fold=-0.25, wprof=U.wprof_round,
                   tipthick=0.6, round_tip=0.3)
        for x, y, z in ((-1.9, -0.4, 2.0), (-0.7, -0.6, 2.25), (0.5, -0.55, 2.2), (1.7, -0.3, 2.05), (-0.1, 0.5, 2.15)):
            U.blossom(bm, (x, y, z), normal=(x * 0.1, -0.35, 1), spin=x)
        ob = C.obj_from_bm(name, bm, [], sharp=60)
        C.fit(8, 2.5, 4)
        paint_all(ob)
        M.cavity(ob, faces=lambda p: p.material_index == U.STUCCO)
    return build


# ---------------------------------------------------------------- potted plant
def potted(name):
    rng = random.Random(9)

    def build():
        bm = bmesh.new()
        prof = [(0, 0), (0.95, 0), (1.4, 0.45), (1.6, 1.1), (1.4, 1.75), (1.15, 1.95), (1.4, 2.1), (1.35, 2.4),
                (1.1, 2.35), (0, 2.2)]
        C.lathe(bm, [(r * U.ST, z * U.ST) for r, z in prof], 8, mat=U.CLAY, phase=0.2)
        for k in range(5):
            yaw = k * 72 + rng.uniform(-12, 12)
            U.leaf(bm, (0, 0, 2.1), yaw, rng.uniform(4.8, 5.4), 1.8, 0.6, pitch=math.radians(rng.uniform(66, 78)),
                   bend=0.7, curl=math.radians(260), curl_frac=0.3, n=8, fold=-0.12,
                   wprof=lambda u: U.wprof_banana(u, tip=0.35, a=0.22, p=1.2), tipthick=0.75, dense=0.5)
        ob = C.obj_from_bm(name, bm, [], sharp=60)
        C.fit(3, 5, 3)
        paint_all(ob)
    return build


# ---------------------------------------------------------------- grass tuft
def grasstuft(name):
    def build():
        bm = bmesh.new()
        U.tuft(bm, (0, 0, 0), n=5, h=1.9, w=1.05, seed=3, rings=3, spread=1.6, sec=5)
        for f in bm.faces:
            f.material_index = U.GRASS
        ob = C.obj_from_bm(name, bm, [], sharp=60)
        C.fit(2, 1.5, 2)
        paint_all(ob)
    return build


# ---------------------------------------------------------------- vine garland
def vine(name):
    def build():
        bm = bmesh.new()
        sag = 2.0
        main = [Vector((x, 0.12 * math.sin(x), -sag * (1 - (x / 4.0) ** 2))) for x in [-4.0 + 8.0 * i / 8 for i in range(9)]]
        # both ends rise and roll inward into a full woody curl (>= 300 deg)
        left = list(reversed(U.spiral_pts(main[0] + Vector((-0.4, 0, 0.6)), (-0.5, 0, 1), (1, 0, 0), 0.75, 0.9, 7, 0.6)))
        right = U.spiral_pts(main[-1] + Vector((0.4, 0, 0.6)), (0.5, 0, 1), (-1, 0, 0), 0.75, 0.9, 7, 0.6)
        pts = left + [main[0] + Vector((-0.4, 0, 0.6))] + main + [main[-1] + Vector((0.4, 0, 0.6))] + right
        m = len(pts)
        rad = [0.2 + 0.32 * math.sin(math.pi * min(1.0, 0.08 + 0.92 * i / (m - 1))) ** 0.6 for i in range(m)]
        U.tube(bm, pts, rad, sides=6, mat=U.BARK, u=(0.0, 1.0))
        # strings of small leaves hanging from the stem
        for x, L, nl in ((-2.9, 2.6, 4), (-1.0, 3.1, 5), (1.1, 2.9, 5), (2.9, 2.4, 4)):
            z = -sag * (1 - (x / 4.0) ** 2) - 0.3
            top = Vector((x, 0, z))
            bot = top + Vector((0.15, 0, -L))
            U.tube(bm, [top, (top + bot) / 2 + Vector((0.12, 0, 0)), bot], [0.2, 0.18, 0.16], sides=4, mat=U.LEAF)
            for j in range(nl):
                t = (j + 0.6) / (nl + 0.2)
                p = top.lerp(bot, t)
                sgn = 1 if (j + int(x)) % 2 else -1
                U.leaflet(bm, p, (sgn * 0.85, -0.15, -0.55), 1.05, 0.72, 0.42, mat=U.LEAF)
        # two leaves sitting on the stem
        for x, d in ((-1.9, (-0.4, -0.3, 0.7)), (2.0, (0.4, -0.3, 0.7))):
            z = -sag * (1 - (x / 4.0) ** 2) + 0.25
            U.leaflet(bm, (x, -0.1, z), d, 1.3, 0.85, 0.42, mat=U.LEAF)
        ob = C.obj_from_bm(name, bm, [], sharp=60)
        natural(name)
        C.fit(10, 5, 1, anchor=("c", "c", "min"))
        U.top_pivot(5)
        paint_all(ob, 0.3)
    return build


# ---------------------------------------------------------------- blossom
def blossom(name):
    def build():
        bm = bmesh.new()
        import l2_blossom as B   # pass 9: the shared large blossom with its two leaves, true size (2.4 across)
        U.blossom(bm, (0, 0, 0.45), B.LARGE, spin=-0.98, leaves=U.LEAF)   # leaves along +-X (x 25 deg)
        ob = C.obj_from_bm(name, bm, [], sharp=60)
        lo, _ = C.bounds()
        for v in ob.data.vertices:   # pivot: bottom centre on Z 0
            v.co.z -= lo.z
        paint_all(ob, 0.3)
    return build


# (count, base polar angle deg, length, width, tip lift deg, dome-follow 0..1): the low ring flares out over the ground
A_TIERS = ((7, 70, 2.7, 2.2, 30, 0.86), (6, 42, 2.8, 2.2, 24, 0.92), (4, 12, 2.6, 2.1, 24, 1.0))
B_TIERS = ((8, 72, 2.6, 2.1, 30, 0.85), (6, 46, 2.7, 2.1, 24, 0.92), (4, 16, 2.5, 2.0, 24, 1.0))
ASSETS = [
    # name, build, budget (placed many times: <= 1200; GrassTuft <= 150; Blossom <= 200)
    ("L2_LeafPlant_A", leafplant("L2_LeafPlant_A", (9, 8, 9), 3, 2, 13, 7, True, 11.0, 4.0, 76, 86, 0.95, 10.2), 1200),
    ("L2_LeafPlant_B", leafplant("L2_LeafPlant_B", (5, 4, 5), 3, 2, 12, 12, False, 6.0, 2.5, 74, 85, 0.85, 6.0), 1200),
    ("L2_Bush_A", bush("L2_Bush_A", 3, A_TIERS, 5), 1200),
    ("L2_Bush_B", bush("L2_Bush_B", 8, B_TIERS, 4), 1200),
    ("L2_FlowerBed", flowerbed("L2_FlowerBed"), 2000),
    ("L2_PottedPlant", potted("L2_PottedPlant"), 2000),
    ("L2_GrassTuft", grasstuft("L2_GrassTuft"), 150),
    ("L2_Vine", vine("L2_Vine"), 1200),
    ("L2_Blossom", blossom("L2_Blossom"), 200),
]
for name, build, budget in ASSETS:
    if U.want(name):
        M.run(name, build, budget=budget, feature="see l2_nature_plants.py docstring",
              pivot="top centre" if name == "L2_Vine" else "bottom centre", sheet=SHEET)

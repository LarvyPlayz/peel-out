"""L2 container props (S09_r1): Crate, CrateStack, Barrel, Pot_A, Pot_B, Sack, Basket.
Chunky, bevelled, three-tone vertex colour. Material pass (l2_mat, one MaterialVariant per part):
Crate/Stack __Planks + __Bronze corner studs; Barrel __Bark staves (vertical timber) + __Planks lid + __Bronze bands;
Pots __StoneFace (clay); Sack __Peel (plain cloth: burlap body, coral cord); Basket __Bark wicker rows + handle,
__Peel green bananas. Pivot bottom centre; front = -Y.
Run one: blender ... -P l2_prop_containers.py -- L2_Crate"""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector, Matrix
import common as C
import l2_skyprops_util as U
import l2_mat as M

TIMBER = ("#A8683F", "#864F36", "#5B3640")
HOOP = ("#864F36", "#5B3640", "#74486A")       # dark timber hoops (no metal)
CLAY = ("#E8A68A", "#C47E70", "#8E5A78")       # terracotta-rose clay (S09_r1), less pink than before
BURLAP = ("#E6C49A", "#C99E76", "#93708A")
WICKER = ("#E8C690", "#C99A6A", "#8E6A6E")
HONEY = ("#E0BC8C", "#C99A72", "#9A7474")
CORAL = ("#F58A6E", "#E0605A", "#9A4468")
LEAF = ("#C2DE5C", "#6DB85C", "#2F7F66")
SHEET = ((35, 18), (215, 18))
S = C.s


def lathe_studs(bm, prof, seg, mat=0, phase=0.0, warp=None, closed=False):
    return C.lathe(bm, [(S(r), S(z)) for r, z in prof], seg, mat=mat, phase=phase, warp=warp, closed=closed)


# ---------------------------------------------------------------- crate
def stud(bm, at, n, r=0.17, mat=2):
    """Domed bronze nail head (4 facets) at `at` (studs) facing n."""
    sub = bmesh.new()
    C.lathe(sub, [(0, 0), (S(r), 0), (S(r * 0.75), S(0.09)), (0, S(0.13))], 4, phase=math.pi / 4, mat=mat)
    q = Vector((0, 0, 1)).rotation_difference(Vector(n).normalized())
    for v in sub.verts:
        v.co = q @ v.co + Vector(at) * C.STUD - Vector(n).normalized() * S(0.03)
    U.append(bm, sub)
    sub.free()


def crate(bm, size=3.0, center=(0, 0, 0), yaw=0.0, seed=0):
    """Framed crate: bevelled body, recessed slat panels on 4 sides (mat 1, cut into 3 slats), diagonal brace on each
    side panel (mat 0). Returns its new verts."""
    before = set(bm.verts)
    h = size / 2
    C.chunky_box(bm, (size, size, size), 0.22, center=(0, 0, h), wonk=0.025, seed=seed, segments=1, cuts=0, mat=0)
    side = [f for f in bm.faces if f.verts[0] not in before and abs(f.normal.z) < 0.2 and f.calc_area() > S(size * 0.6) ** 2]
    res = bmesh.ops.inset_individual(bm, faces=side, thickness=S(0.34), depth=-S(0.14))
    for f in side:
        f.material_index = 1
    for z in (size / 3, 2 * size / 3):  # slat joints
        new_faces = [f for f in bm.faces if f.verts[0] not in before]
        bmesh.ops.bisect_plane(bm, geom=list({x for f in new_faces for x in (*f.verts, *f.edges)}) + new_faces,
                               plane_co=(0, 0, S(z)), plane_no=(0, 0, 1))
    a = h - 0.2
    for n in ((0, -1), (1, 0), (0, 1), (-1, 0)):  # brace from bottom corner to opposite top corner, flush with frame
        nx, ny = n
        tx, ty = -ny, nx
        p0 = Vector((nx * (h - 0.12) + tx * a, ny * (h - 0.12) + ty * a, 0.2))
        p1 = Vector((nx * (h - 0.12) - tx * a, ny * (h - 0.12) - ty * a, size - 0.2))
        U.tube(bm, [p0, p1], [0.3, 0.3], sides=4, twist=math.pi / 4, sx=1.0, sy=0.6, mat=0, caps=False)  # ends buried in the frame
        for u in (-1, 1):   # bronze corner studs on the frame, top and bottom
            for z in (0.24, size - 0.24):
                stud(bm, Vector((nx * h, ny * h, z)) + Vector((tx, ty, 0)) * u * (h - 0.24), Vector((nx, ny, 0)))
    vs = [v for v in bm.verts if v not in before]
    bmesh.ops.rotate(bm, verts=vs, cent=(0, 0, 0), matrix=Matrix.Rotation(yaw, 3, "Z"))
    bmesh.ops.translate(bm, verts=vs, vec=Vector(center) * C.STUD)
    return vs


def paint_crate(ob, z0=-1.8, z1=3.0):
    U.finish(ob, {0: (*TIMBER, dict(z0=z0, z1=z1, ao=0.35)), 1: (*TIMBER, dict(z0=z0, z1=z1, ao=0.45)),
                  2: (*M.BRONZE, dict(z0=z0, z1=z1, ao=0.2))},
             {0: "Planks", 1: "Planks", 2: "Bronze"}, wear=[(TIMBER[0], lambda p: p.material_index == 0)],
             cavity=lambda p: p.material_index == 1)
    # slats: neighbouring boards differ slightly in value
    U.tint(ob, lambda p: p.material_index == 1, lambda p: (1.1, 0.9, 1.04, 0.94)[int(p.center.z / C.s(1.0)) % 4])


def build_crate():
    def build():
        bm = bmesh.new()
        crate(bm, 3.0, seed=1)
        ob = C.obj_from_bm("L2_Crate", bm, [], smooth=False)
        C.fit(3, 3, 3)
        paint_crate(ob)
    M.run("L2_Crate", build, 600, feature="Diagonal braces rise left-to-right on the front (-Y) panel.",
          pivot="bottom centre", sheet=SHEET, char=True)


def build_stack():
    def build():
        bm = bmesh.new()
        crate(bm, 3.0, seed=2)
        crate(bm, 3.0, center=(0.25, 0.15, 3.0), yaw=math.radians(22), seed=3)
        ob = C.obj_from_bm("L2_CrateStack", bm, [], smooth=False)
        paint_crate(ob, -2.5, 6)
    M.run("L2_CrateStack", build, 1100, feature="Top crate yawed +22 deg.", pivot="bottom centre (lower crate)",
          sheet=SHEET, char=True)


# ---------------------------------------------------------------- barrel
def build_barrel():
    seg = 24   # 12 staves, each two facets with a V-groove at every stave seam

    def build():
        bm = bmesh.new()
        prof = [(0, 0), (1.12, 0), (1.24, 0.1), (1.36, 0.7), (1.46, 1.4), (1.5, 2.0), (1.46, 2.6), (1.36, 3.3),
                (1.24, 3.9), (1.1, 4.0), (0.98, 3.8), (0, 3.8)]

        def r_at(z):
            for (r0, z0), (r1, z1) in zip(prof[1:9], prof[2:10]):
                if z0 <= z <= z1:
                    return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
            return prof[5][0]

        def warp(p, k, i):   # seams (even k) sink 0.07 studs: modelled stave grooves
            f = 1.0 - (C.s(0.07) / max(p.length, 1e-6) if k % 2 == 0 and 1 <= i <= 9 else 0.0)
            return Vector((p.x * f, p.y * f, p.z))
        lathe_studs(bm, prof, seg, mat=[2 if i >= 9 else 0 for i in range(len(prof) - 1)], warp=warp)
        for z0, z1 in ((0.55, 1.0), (3.0, 3.45)):   # two raised bronze bands
            r0, r1 = r_at(z0) - 0.06, r_at(z1) - 0.06
            band = [(r0 - 0.1, z0), (r0 + 0.08, z0), (r0 + 0.13, z0 + 0.08), (r1 + 0.13, z1 - 0.08), (r1 + 0.08, z1),
                    (r1 - 0.1, z1)]
            lathe_studs(bm, band, 12, mat=1, closed=True, phase=0.13)
        ob = C.obj_from_bm("L2_Barrel", bm, [], sharp=30)
        C.fit(3, 4, 3)
        U.finish(ob, {0: (*TIMBER, dict(z0=-1.8, z1=4, ao=0.35)), 2: (*TIMBER, dict(z0=-1.8, z1=4, ao=0.35)),
                      1: (*M.BRONZE, dict(z0=-2.5, z1=6.5, ao=0.25))},
                 {0: "Bark", 1: "Bronze", 2: "Planks"}, stain=1.2)   # no wear: lathe strips all count as edges
        U.tint(ob, lambda p: p.material_index == 0,  # staves alternate
               lambda p: (1.06, 0.95, 1.0, 0.92)[int((math.atan2(p.center.y, p.center.x) + math.pi) / (2 * math.pi) * 12) % 4])
        U.tint(ob, lambda p: p.material_index == 2, 0.85)  # lid sits in shadow of the rim
    M.run("L2_Barrel", build, 800, feature="Symmetric; 12 staves, seams at k*30 deg; bronze bands low and high.",
          pivot="bottom centre", sheet=SHEET, char=True)


# ---------------------------------------------------------------- pots
def pot(name, size, prof, chip_at, seed):
    """Clay pot: lathe (thick rolled lip), 3 deg lean, one chipped notch in the rim at angle chip_at (deg)."""
    lean = math.radians(3)

    def build():
        bm = bmesh.new()
        lathe_studs(bm, prof, 14, warp=lambda p, k, i: Vector((p.x + p.z * math.tan(lean), p.y, p.z)))
        top = max(z for _, z in prof)
        rim_r = max(r for r, z in prof if z > top - 0.6)
        a = math.radians(chip_at)
        n = Vector((math.cos(a), math.sin(a), 1.1)).normalized()
        tip = Vector((rim_r * math.cos(a) + top * math.tan(lean), rim_r * math.sin(a), top))
        before = set(bm.faces)
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(tip - n * 0.6) * C.STUD, plane_no=n, clear_outer=True)
        fill = bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
        bmesh.ops.triangulate(bm, faces=fill["faces"])
        for f in bm.faces:
            c = f.calc_center_median()
            inner = c.z > S(top - 0.75) and Vector((c.x - c.z * math.tan(lean), c.y)).length < S(rim_r - 0.42)
            f.material_index = 1 if inner else 0
        chip = [f for f in bm.faces if f not in before]
        for f in chip:
            f.material_index = 2
        ob = C.obj_from_bm(name, bm, [], sharp=40)
        C.fit(*size)
        U.finish(ob, {0: (*CLAY, dict(ao=0.4)), 1: (*CLAY, dict(ao=0.4)), 2: (*CLAY, dict(ao=0.1))},
                 {0: "StoneFace", 1: "StoneFace", 2: "StoneFace"}, stain=1.0)
        U.tint(ob, lambda p: p.material_index == 1, 0.62)   # dark mouth
        U.tint(ob, lambda p: p.material_index == 2, 1.16)   # fresh clay in the chip
    M.run(name, build, 500, feature="Leans 3 deg toward +X; chipped notch in the rim.", pivot="bottom centre",
          sheet=SHEET, char=True)


def build_pot_a():
    pot("L2_Pot_A", (2.9, 4.2, 2.9),
        [(0, 0), (0.82, 0), (0.98, 0.18), (1.32, 1.15), (1.42, 1.9), (1.26, 2.75), (0.82, 3.3), (0.76, 3.48),
         (1.08, 3.6), (1.2, 3.86), (1.12, 4.12), (0.88, 4.2), (0.62, 4.06), (0.58, 3.72), (0, 3.6)], -100, 1)


def build_pot_b():
    pot("L2_Pot_B", (3.2, 2.8, 3.2),
        [(0, 0), (1.0, 0), (1.2, 0.2), (1.55, 0.9), (1.6, 1.4), (1.4, 2.0), (1.1, 2.22), (1.3, 2.36),
         (1.4, 2.6), (1.26, 2.8), (0.98, 2.78), (0.82, 2.56), (0.8, 2.3), (0, 2.22)], 210, 2)


# ---------------------------------------------------------------- sack
def build_sack():
    rng = random.Random(7)
    seg = 14

    def build():
        bm = bmesh.new()
        prof = [(0, 0), (1.0, 0), (1.26, 0.2), (1.38, 0.7), (1.36, 1.3), (1.18, 1.85), (0.8, 2.25), (0.5, 2.45),
                (0.5, 2.62), (0.74, 2.86), (1.0, 3.12), (0.84, 3.18), (0.58, 2.98), (0, 2.88)]
        lump = [1 + rng.uniform(-0.05, 0.05) for _ in range(seg)]

        def warp(p, k, i):
            a = 2 * math.pi * k / seg
            f = 1.0
            if 1 <= i <= 4:   # slumped belly with two soft feet at +-X, a little lumpy
                f = lump[k] * (1 + (0.12 if i <= 3 else 0.05) * math.cos(2 * a))
            if i in (9, 10, 11):   # ruffled mouth
                f = 1 + (0.16 if k % 2 else -0.12)
            dz = S(0.14) if i in (10, 11) and k % 2 else 0.0
            return Vector((p.x * f, p.y * f * 0.92, p.z + dz))
        lathe_studs(bm, prof, seg, warp=warp)
        # coral cord round the neck, knot + two short tails on the front
        C.torus(bm, S(0.6), S(0.19), seg=12, sides=5, center=(0, 0, S(2.54)), mat=1)
        bmesh.ops.rotate(bm, verts=list({v for f in bm.faces if f.material_index == 1 for v in f.verts}), cent=(0, 0, S(2.54)),
                         matrix=Matrix.Rotation(math.pi / 2, 3, "X"))
        U.tube(bm, [(0, -0.62, 2.52), (0.25, -0.78, 2.1), (0.4, -0.8, 1.72)], [0.2, 0.17, 0.14], sides=4, mat=1)
        U.tube(bm, [(0, -0.62, 2.52), (-0.2, -0.8, 2.15), (-0.28, -0.84, 1.85)], [0.2, 0.17, 0.14], sides=4, mat=1)
        lathe_studs(bm, [(0, -0.22), (0.26, -0.1), (0.26, 0.1), (0, 0.22)], 5, mat=1,
                    warp=lambda p, k, i: Vector((p.x, p.z + S(-0.68), p.y + S(2.52))))
        # stitched seam down the front (-Y): a raised welt with cross stitches
        def surf(z):
            for (r0, z0), (r1, z1) in zip(prof[1:7], prof[2:8]):
                if z0 <= z <= z1:
                    return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
            return 1.0
        zs = [0.25, 0.7, 1.15, 1.6, 2.0]
        U.tube(bm, [(0, -surf(z) * 0.92 * 1.0 - 0.02, z) for z in zs], [0.1] * len(zs), sides=4, sx=1.3, sy=0.6, mat=2)
        for z in (0.45, 0.9, 1.35, 1.8):
            y = -surf(z) * 0.92 - 0.06
            U.tube(bm, [(-0.2, y + 0.04, z - 0.08), (0.2, y + 0.04, z + 0.08)], [0.06, 0.06], sides=4, mat=2)
        ob = C.obj_from_bm("L2_Sack", bm, [], sharp=60)
        C.fit(2.6, 3.2, 2.4)
        U.finish(ob, {0: (*BURLAP, dict(ao=0.4)), 1: (*CORAL, dict(ao=0.2)), 2: (*BURLAP, dict(ao=0.3))},
                 {0: "Peel", 1: "Peel", 2: "Peel"}, soften=lambda p: p.material_index in (0, 1), stain=0.8)
        U.tint(ob, lambda p: p.material_index == 2, 0.72)
    M.run("L2_Sack", build, 700, feature="Tied neck with coral cord, knot and stitched seam on the front (-Y); feet bulge +-X.",
          pivot="bottom centre", sheet=SHEET, char=True)


# ---------------------------------------------------------------- basket of green bananas
def banana(bm, base, d, length, mat):
    """One finger: leaves `base` along d, curving upward (tip rises); round (6 sides, softened) and plump."""
    d = Vector(d).normalized()
    pts = [Vector(base) + d * length * tt + Vector((0, 0, length * 0.42 * tt * tt)) for tt in (0, 0.22, 0.5, 0.78, 1.0)]
    U.tube(bm, pts, [0.24, 0.4, 0.44, 0.38, 0.16], sides=6, mat=mat)


def build_basket():
    seg = 12

    def build():
        bm = bmesh.new()
        # woven body: four rows, each a rounded ring (bulge out, pinch in at the row joint), thick timber rim on top
        prof = [(0, 0), (1.05, 0), (1.2, 0.08)]
        z, r = 0.08, 1.2
        for k in range(4):
            prof += [(r + 0.2, z + 0.25)]
            z += 0.5
            r += 0.12
            prof.append((r, z))
        rows = len(prof)
        prof += [(1.92, 2.15), (2.0, 2.32), (1.88, 2.46), (1.64, 2.44), (1.52, 2.2), (1.42, 1.4), (0, 1.3)]
        lathe_studs(bm, prof, seg, mat=[1 if rows - 1 <= i < rows + 4 else 0 for i in range(len(prof) - 1)],
                    warp=lambda p, k, i: Vector((p.x, p.y * 0.88, p.z)))
        # handle arch across X
        arch = [Vector((1.66 * math.cos(a), 0, 2.2 + 2.2 * math.sin(a))) for a in [math.pi * t / 8 for t in range(9)]]
        U.tube(bm, arch, [0.3] * len(arch), sides=6, mat=1)
        # two bunches of green bananas, fingers fanned from a crown at the middle
        for sx in (-1, 1):
            for j, dy in enumerate((-0.6, 0.0, 0.6)):
                banana(bm, (sx * -0.25, dy * 0.8 + sx * 0.12, 1.75 + 0.2 * (j == 1)), (sx, dy * 0.35, 0.15), 1.8, 2)
            U.tube(bm, [(sx * -0.2, sx * 0.12, 1.6), (sx * -0.45, sx * 0.12, 2.15)], [0.26, 0.2], sides=5, mat=2)
        ob = C.obj_from_bm("L2_Basket", bm, [], sharp=40)
        C.fit(3.8, 4.4, 3.3)
        U.finish(ob, {0: (*WICKER, dict(ao=0.4)), 1: (*TIMBER, dict(ao=0.3)), 2: (*LEAF, dict(ao=0.35))},
                 {0: "Bark", 1: "Bark", 2: "Peel"}, soften=lambda p: p.material_index in (0, 2), stain=0.8)
        U.tint(ob, lambda p: p.material_index == 0,   # alternate rows a touch lighter
               lambda p: 1.08 if int(p.center.z / C.s(0.5)) % 2 else 0.94)
    M.run("L2_Basket", build, 1000, feature="Handle arches over X; bananas fan out toward +-X.",
          pivot="bottom centre", sheet=((35, 24), (215, 24)), char=True)


# Pot_B and Sack: cut by the "belongs" audit (docs/art-revamp2/purpose.md), code kept, out of the run list.
ALL = {"L2_Crate": build_crate, "L2_CrateStack": build_stack, "L2_Barrel": build_barrel, "L2_Pot_A": build_pot_a,
       # "L2_Pot_B": build_pot_b, "L2_Sack": build_sack,
       "L2_Basket": build_basket}
want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(ALL)
for w in want:
    ALL[w]()

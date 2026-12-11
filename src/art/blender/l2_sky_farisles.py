"""L2 far isles (S08_r1 row 2): distant floating-island silhouettes, 90 x 110 x 90 studs, <= 1000 tris (style.md §6).
Material pass 8 (l2_mat.run): __Rock keel, __Grass moss cap, __Leaf garden clumps + hanging moss vines, __Petal
blossoms (cream centre as vertex colour: a distance asset, no extra part), __Cloud puffs, __Water fall.
Strata keel (lathe: four stepped bands, each band turned and jittered on its own so the facets read as stacked blocks,
undercut ledges between bands), overhanging moss cap, a lumpy garden of 7 leaf clumps (creased lobes, the outer ones
lapping over the lip) with five flat five-petal blossoms, moss vines hanging off the lip, a skywater fall
(<Name>_Water: a bowed ribbon that tapers as it falls, three foam ribs, flaring into the misty cloud foot like
L2_FallSheet) and cloud puffs at the fall's foot and under the keel.
Pivot: bottom centre (keel tip). Front = -Y (the fall faces it)."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector
import common as C
import l2_skyprops_util as U
import l2_mat as M

ROCK = ("#C99AA0", "#A47AA6", "#74588E")
MOSS = ("#B9D65A", "#7DB85A", "#3F8A66")
LEAF = ("#C2DE5C", "#6DB85C", "#2F7F66")
PINK = ("#FFC2D8", "#FF8FB8", "#C9628E")
CLOUD = ("#FFF1EA", "#F7BFC8", "#B49CE0")
GLOW = "#7FF0E0"
BUDGET = 1000
ROCKM, MOSSM, LEAFM, PINKM, CLOUDM, VINEM, CREAMM = range(7)
MATS = {ROCKM: "Rock", MOSSM: "Grass", LEAFM: "Leaf", VINEM: "Leaf", PINKM: "Petal", CLOUDM: "Cloud", CREAMM: "Peel"}


def add_bm(bm, sub, mat):
    for f in sub.faces:
        f.material_index = mat
    U.append(bm, sub)
    sub.free()


def isle(name, prof, bands, tip, trees, fall_x, fall_ang, seed):
    """prof [(r, z)] keel outline (studs, tip first); bands: profile indices where a new stratum starts (own turn)."""
    rng = random.Random(seed)

    def build():
        bm = bmesh.new()
        seg = 9
        band_of = [sum(1 for b in bands if i >= b) for i in range(len(prof) + 1)]
        turn = {b: rng.uniform(-0.3, 0.3) for b in range(len(bands) + 1)}
        jit = {(k, b): 1 + rng.uniform(-0.11, 0.11) for k in range(seg) for b in range(len(bands) + 1)}
        top = prof[-1][1]

        def warp(p, k, i):  # per-stratum turn + jitter (blocky facets), keel tip pulled off-centre (lean)
            b = band_of[min(i, len(prof) - 1)]
            a = turn[b]
            f = jit[(k, b)]
            x, y = p.x * math.cos(a) - p.y * math.sin(a), p.x * math.sin(a) + p.y * math.cos(a)
            lean = (1 - p.z / C.s(top)) ** 1.5
            return Vector((x * f + C.s(tip[0]) * lean, y * f + C.s(tip[1]) * lean, p.z))
        U.set_mat(C.lathe(bm, [(C.s(r), C.s(z)) for r, z in prof] + [(0, C.s(top))], seg, warp=warp, phase=0.3), ROCKM)
        # moss cap: overhanging lip, softly domed top
        r0 = prof[-1][0]
        cap = [(r0 + 3.5, top - 3.5), (r0 + 4.5, top - 1.2), (r0 + 3.0, top + 1.2), (r0 * 0.6, top + 2.6), (0, top + 3.2)]
        cj = {k: (1 + rng.uniform(-0.08, 0.08), C.s(rng.uniform(-0.9, 0.9))) for k in range(12)}
        capf = C.lathe(bm, [(C.s(r0 - 2), C.s(top - 2.5))] + [(C.s(r), C.s(z)) for r, z in cap], 12,
                       warp=lambda p, k, i: Vector((p.x * cj[k][0], p.y * cj[k][0], p.z + (cj[k][1] if 0 < i < 4 else 0))))
        U.set_mat(capf, MOSSM)
        ring = [e for e in bm.edges if e.is_boundary]
        if ring:
            bmesh.ops.holes_fill(bm, edges=ring, sides=0)
        # hanging moss vines off the lip (thin tapering strands, a kink halfway)
        a_fall = math.radians(fall_ang)
        for j in range(5):
            a = a_fall + math.radians(50 + j * 62 + rng.uniform(-12, 12))
            out = Vector((math.sin(a), -math.cos(a), 0))
            r = r0 + 4.0
            L = rng.uniform(9, 17)
            pts = [out * r + Vector((0, 0, top - 1.5)), out * (r + 0.6) + Vector((0, 0, top - 1.5 - L * 0.5)),
                   out * (r - 0.2) + Vector((0, 0, top - 1.5 - L))]
            U.tube(bm, pts, [1.4, 1.0, 0.5], sides=3, mat=VINEM)
        # garden (pass 8, was sparse): 7 leaf clumps covering the top, creased lobes (low threshold keeps the crease
        # between clumps), the outer ones lapping over the lip; the fall's lip stays clear
        crowns = [trees[0]]   # the first given bush stays (inner clump); six more ring the top, lapping to the lip
        for j in range(6):
            a = a_fall + math.radians(30 + j * 60 + rng.uniform(-10, 10))
            rr = r0 * rng.uniform(0.62, 0.72)
            crowns.append((rr * math.sin(a), -rr * math.cos(a), rng.uniform(1.0, 2.5), rng.uniform(10.0, 13.0)))
        clumps = []
        for j, (x, y, z, r) in enumerate(crowns):
            clumps.append(((x, y, top + z), r, (1, 1, 0.8)))
            for k in range(2):   # two side lobes per clump: lumpy, not one ball
                a = rng.uniform(0, 2 * math.pi)
                clumps.append(((x + math.cos(a) * r * 0.6, y + math.sin(a) * r * 0.6, top + z - r * 0.15), r * 0.6, (1, 1, 0.85)))
        rest = BUDGET - U.ntris(bm) - 4 * 60 - 150 - 112 - 12
        tb = U.decimate(U.meta_bm(clumps, res=2.2, thresh=0.04), rest)
        add_bm(bm, tb, LEAFM)
        # blossoms (pass 9): the shared l2_blossom, small topology at isle scale (8 studs across, read from afar),
        # on the four biggest clump flanks, tilted out toward the view
        import l2_blossom as LB   # (B is a local list here)
        for k, (x, y, z, r) in enumerate(sorted(crowns, key=lambda t: -t[3])[:4]):
            o = Vector((x, y, 0)).normalized() if Vector((x, y, 0)).length > 1 else Vector((0, -1, 0))
            fb = bmesh.new()
            LB.blossom(fb, Vector((x, y, top + z)) + o * r * 0.55 + Vector((0, 0, r * 0.55)), 8.0,
                      (o * 0.7 + Vector((0, 0, 1))), spin=k * 1.1, petal=0, centre=1, large=False)
            for f in fb.faces:
                f.material_index = PINKM if f.material_index == 0 else CREAMM
            U.append(bm, fb)
            fb.free()
        # cloud puffs: misty foot of the fall + one hugging the keel on the far side
        out = Vector((math.sin(a_fall), -math.cos(a_fall), 0))
        side = Vector((math.cos(a_fall), math.sin(a_fall), 0))
        foot = side * fall_x + out * (r0 + 3) + Vector((0, 0, top - 60))
        for elems, n in (([(foot, 10, (1.6, 1.0, 0.7)), (foot + side * 11 + Vector((0, 0, -2)), 7, (1.3, 1, 0.75)),
                           (foot - side * 10 - out * 2 + Vector((0, 0, -3)), 6, (1.3, 1, 0.75))], 95),
                         ([(-out * 16 + side * 6 + Vector((0, 0, 30)), 7, (1.6, 1.1, 0.7)),
                           (-out * 14 - side * 6 + Vector((0, 0, 28)), 5, (1.4, 1, 0.7))], 55)):
            pb = U.decimate(U.meta_bm([(tuple(c), r, sc) for c, r, sc in elems], res=1.6, thresh=0.12), n)
            add_bm(bm, pb, CLOUDM)
        ob = C.obj_from_bm(name, bm, [], sharp=35)
        # skywater fall (pass 8, was a hard slab): a bowed ribbon that curls over the lip, tapers as it falls and
        # flares into the misty foot (L2_FallSheet's language); three raised foam ribs on the front
        r_top = r0 + 4.8
        base = side * fall_x
        rows = [(top + 1.0, -6.0, 23.0), (top + 0.4, -1.0, 23.0), (top - 1.8, 1.2, 22.0), (top - 16, 1.7, 19.0),
                (top - 34, 1.9, 16.5), (top - 50, 2.0, 15.5), (top - 57, 2.1, 18.0), (top - 61, 2.2, 22.0)]
        wb = bmesh.new()
        rings = []
        for z, o, w in rows:
            ring = []
            for k in range(5):   # front, bowed toward the viewer, ribs at k 1 and 3 and the middle
                tt = k / 4
                bow = 0.9 * (1 - (2 * tt - 1) ** 2) + (0.5 if k in (1, 3) else 0.0)
                ring.append(wb.verts.new(C.s(1) * (base + side * (tt - 0.5) * w + out * (r_top + o + bow) + Vector((0, 0, z)))))
            for tt in (0.85, 0.15):   # back, flat against the keel
                ring.append(wb.verts.new(C.s(1) * (base + side * (tt - 0.5) * w * 0.8 + out * (r_top + o - 1.2) + Vector((0, 0, z)))))
            rings.append(ring)
        for A, B in zip(rings, rings[1:]):
            for k in range(7):
                wb.faces.new((A[k], B[k], B[(k + 1) % 7], A[(k + 1) % 7]))
        for cap in (wb.faces.new(rings[0][::-1]), wb.faces.new(rings[-1])):
            bmesh.ops.triangulate(wb, faces=[cap])
        gl = C.obj_from_bm(name + "_Water", wb, [], sharp=40)

        C.fit(90, 110, 90)
        C.paint(ob, *ROCK, faces=lambda p: p.material_index == ROCKM, ao=0.3)
        C.paint(ob, *MOSS, faces=lambda p: p.material_index in (MOSSM, VINEM), ao=0.25)
        C.paint(ob, *LEAF, faces=lambda p: p.material_index == LEAFM, ao=0.3)
        C.paint(ob, *PINK, faces=lambda p: p.material_index == PINKM, ao=0.1)
        C.paint(ob, *CLOUD, faces=lambda p: p.material_index == CLOUDM, ao=0.1)
        import l2_mat as M
        M.soften(ob, lambda p: p.material_index in (LEAFM, CLOUDM))   # round bushes and puffs, no extra tris
        U.tint(ob, lambda p: p.material_index == ROCKM, lambda p: (1.06, 0.95, 1.0, 0.92, 1.04)[int(p.center.z / C.s(9)) % 5])
        LB.paint(ob, PINKM, CREAMM)
        C.paint(gl, "#9FF5EA", GLOW, "#2FB7C4", ao=0.0, warm=0.0, cool=0.0, ground=None)   # aqua, foam only on ribs
        foam = Vector(C._srgb("#F2FFFA"))   # foam ribs (K7)
        gcol = gl.data.color_attributes[C.VC_ATTR]
        for li, lp in enumerate(gl.data.loops):
            if lp.vertex_index % 7 in (1, 2, 3):   # verts are created ring by ring, 7 per ring: the front ribs
                c = Vector(gcol.data[li].color[:3])
                gcol.data[li].color = (*c.lerp(foam, 0.6), 1.0)
        M.assign_map(ob, MATS)
    M.run(name, build, BUDGET, feature="Waterfall (_Water) hangs on the front (-Y) face into a cloud-puff foot.",
          pivot="bottom centre (keel tip)", sheet=((35, 12), (215, 12)), char=True)


def build_A():
    isle("L2_FarIsle_A",
         [(0, 0), (7, 8), (15, 18), (24, 30), (31, 40), (27, 41), (36, 50), (38, 62), (33, 63), (40, 72),
          (41, 82), (37, 83), (42, 91)],
         (5, 8, 11), (3, -2), [(-14, 6, 4, 11), (4, 14, 5, 13), (18, -4, 3, 9), (-4, -10, 2, 8), (-26, -8, 1, 7), (22, 16, 1, 8)],
         -6, 0, 1)


def build_B():
    isle("L2_FarIsle_B",
         [(0, 0), (9, 10), (18, 22), (27, 34), (22, 35), (33, 46), (37, 58), (32, 59), (39, 70), (41, 80),
          (36, 81), (42, 91)],
         (4, 7, 10), (-4, 3), [(10, 8, 5, 13), (-12, 14, 3, 10), (-20, -6, 2, 9), (24, -12, 1, 8), (-2, -16, 1, 7),
                   (8, 24, 1, 7)],
         8, 24, 2)


ALL = {"L2_FarIsle_A": build_A, "L2_FarIsle_B": build_B}
want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(ALL)
for w in want:
    ALL[w]()

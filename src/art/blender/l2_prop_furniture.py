"""L2 market furniture props (S09_r1): Bench, Cart, Windsock, Bunting. Material pass (l2_mat):
Bench __StoneFace swept scroll ends (tapering peel-curl sweeps on chamfered stone legs) + __Planks seat;
Cart __Planks tray/handles + __Bark wheels/legs (round, vertical timber) + __Peel rounded produce crates;
Windsock __Bark pole + __StoneFace crescent finial + __Peel sock with modelled coral/cream rings;
Bunting __Peel (plain cloth: canvas maps are striped, flags are solid).
Pivot bottom centre (Bunting: midpoint between its two cord ends, both at Z 0); front = -Y.
Run one: blender ... -P l2_prop_furniture.py -- L2_Bench"""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector, Matrix
import common as C
import l2_skyprops_util as U
import l2_stone_util as SU
import l2_mat as M
import l2_stone_rails as RL

TIMBER = ("#A8683F", "#864F36", "#5B3640")
STUCCO = ("#F9E4CC", "#EBC4B0", "#B893B4")
PEEL = ("#FFEFCF", "#F6CFA4", "#C9A2C0")
CORAL = ("#F58A6E", "#E0605A", "#9A4468")
CANVAS = ("#FFF4E0", "#F1DCC0", "#BDA9BE")
TEAL = ("#3FA59C", "#2E8F8A", "#25636E")
LEAF = ("#C2DE5C", "#6DB85C", "#2F7F66")
PINK = ("#FF8FB8", "#E0605A", "#9A4468")   # blossom-pink fruit, coral/roof-shade shadow
S = C.s


def prism_y(bm, poly, y0, y1, mat, chamfer=0.0):
    """C.prism (outline in XZ studs, extruded along Y) with an optional chamfer on the front/back outline edges."""
    faces = C.prism(bm, poly, y0, y1, mat=mat)
    if chamfer:
        caps = faces[:2]
        edges = list({e for f in caps for e in f.edges})
        res = bmesh.ops.bevel(bm, geom=edges, offset=S(chamfer), segments=1, affect="EDGES", profile=0.5)
        for f in res["faces"]:
            f.material_index = mat
    return faces


# ---------------------------------------------------------------- bench
def scroll_outline(x0, x1, z_top, R, turns, outward):
    """Leg block (x0..x1, 0..z_top) rising into a thick armrest that rolls outward into a peel curl (XZ studs)."""
    w = x1 - x0
    xc = (x0 + x1) / 2
    cl = U.spiral((xc, 0, z_top + 0.2), (0, 0, 1), (outward, 0, 0), R, turns, tighten=0.5, n=7,
                  lead=((xc, 0, z_top - 0.4),))
    cl = [Vector((p.x, p.z)) for p in cl]
    widths = [w] + U.taper(len(cl) - 1, w * 0.78, w * 0.36, 0.8)
    left, right = [], []
    for i, p in enumerate(cl):
        a = cl[min(i + 1, len(cl) - 1)] - cl[max(i - 1, 0)]
        n = Vector((-a.y, a.x)).normalized()
        left.append(p + n * widths[i] / 2)
        right.append(p - n * widths[i] / 2)
    if outward > 0:
        side_a, side_b = right, left  # right side of an upward path is +X
    else:
        side_a, side_b = left, right
    poly = [(x0 if outward > 0 else x1, 0.0), (x1 if outward > 0 else x0, 0.0)]
    poly += [(p.x, p.y) for p in side_a] + [(p.x, p.y) for p in reversed(side_b)]
    if outward < 0:
        poly = poly[::-1]
    return poly


def build_bench():
    def build():
        bm = bmesh.new()
        rng = random.Random(6)
        for sgn in (-1, 1):
            x0, x1 = (2.45, 3.45) if sgn > 0 else (-3.45, -2.45)
            xc = (x0 + x1) / 2
            SU.box(bm, x0, x1, -1.75, 1.75, 0, 0.45, bevel=0.16, seg=1, mat=0, chips=1, rng=rng)      # foot
            SU.box(bm, x0 + 0.08, x1 - 0.08, -1.6, 1.6, 0.45, 1.45, bevel=0.18, seg=1, mat=0, rng=rng)  # leg
            # swept scroll (S09_r1): rises from the front of the leg and rolls back over the top into a tapering
            # volute, spiral seen from the side (curl plane YZ), slab-thick across X
            SU.horn(bm, (xc, -1.05, 1.25), (0, 0, 1), (0, 1, 0), 0.62, turns=1.12, r0=0.42, r1=0.14, sx=1.0,
                    sy=1.08, sides=8, n=12, mat=1, swell=0.08, lead=0.1, tighten=0.5)
        for k, (y, sd) in enumerate(((-1.08, 3), (0.0, 4), (1.08, 6))):  # three thick seat planks
            C.chunky_box(bm, (5.2, 1.04, 0.42), 0.14, center=(0, y, 1.22), wonk=0.03, seed=sd, segments=1, cuts=0,
                         mat=2 + k % 2)
        C.chunky_box(bm, (5.0, 0.5, 0.5), 0.14, center=(0, 0, 0.6), wonk=0.03, seed=5, segments=1, cuts=0, mat=2)
        ob = C.obj_from_bm("L2_Bench", bm, [], sharp=35)
        v = [x.co for x in ob.data.vertices]
        print('bench design studs', [round((max(c[i] for c in v) - min(c[i] for c in v)) / C.STUD, 2) for i in range(3)])
        C.fit(7, 2.5, 3.5)
        U.finish(ob, {0: (*STUCCO, dict(z0=-0.6, z1=3.6, ao=0.35)), 1: (*STUCCO, dict(z0=-0.6, z1=3.6, ao=0.25)),
                      2: (*TIMBER, dict(z0=-1, z1=2.3, ao=0.35)), 3: (*TIMBER, dict(z0=-1, z1=2.3, ao=0.35))},
                 {0: "StoneFace", 1: "StoneFace", 2: "Planks", 3: "Planks"},
                 wear=[(STUCCO[0], lambda p: p.material_index == 0), (TIMBER[0], lambda p: p.material_index in (2, 3))],
                 soften=lambda p: p.material_index == 1, stain=0.5)
        SU.tint(ob, 0.04, seed=6)
        U.tint(ob, lambda p: p.material_index == 3, 1.07)
    M.run("L2_Bench", build, 1000, feature="Symmetric; stone scroll ends roll outward at both ends.",
          pivot="bottom centre", sheet=SHEET, char=True)


# ---------------------------------------------------------------- cart
def produce(bm, c, size, mat, seed):
    """Rounded produce crate-cube (S09_r1 cart): chunky bevelled cube, tilted a little."""
    rng = random.Random(seed)
    before = set(bm.verts)
    C.chunky_box(bm, (size, size, size), size * 0.24, center=(0, 0, 0), wonk=0.04, seed=seed, segments=1, cuts=0, mat=mat)
    vs = [v for v in bm.verts if v not in before]
    bmesh.ops.rotate(bm, verts=vs, cent=(0, 0, 0), matrix=Matrix.Rotation(rng.uniform(-0.35, 0.35), 3, "Z")
                     @ Matrix.Rotation(rng.uniform(-0.2, 0.2), 3, "X"))
    bmesh.ops.translate(bm, verts=vs, vec=Vector(c) * C.STUD)


def wheel(bm, cx, cy, cz, R, mat):
    C.torus(bm, S(R - 0.1), S(0.42), seg=12, sides=5, center=(S(cx), S(cy), S(cz)), sx=1.0, sy=1.25, mat=mat)
    before = set(bm.verts)
    C.lathe(bm, [(0, S(-0.55)), (S(0.45), S(-0.55)), (S(0.58), S(-0.15)), (S(0.58), S(0.15)), (S(0.45), S(0.55)),
                 (0, S(0.55))], 6, mat=mat)
    vs = [v for v in bm.verts if v not in before]
    bmesh.ops.rotate(bm, verts=vs, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, "X"))
    bmesh.ops.translate(bm, verts=vs, vec=Vector((S(cx), S(cy), S(cz))))
    for k in range(6):
        a = k * math.pi / 3 + 0.3
        d = Vector((math.cos(a), 0, math.sin(a)))
        U.tube(bm, [Vector((cx, cy, cz)) + d * 0.45, Vector((cx, cy, cz)) + d * (R - 0.35)], [0.24, 0.2], sides=4,
               caps=False, mat=mat)


def build_cart():
    def build():
        bm = bmesh.new()
        # flared plank tray: chamfered-octagon frustum, hollow, plank band ring
        prof = [(0, 3.0), (1.5, 3.0), (1.72, 3.9), (1.98, 4.9), (2.0, 5.05), (1.74, 5.08), (1.55, 3.7), (0, 3.6)]
        before = set(bm.verts)
        C.lathe(bm, [(S(a), S(b)) for a, b in prof], 8, mat=[0, 1, 0, 0, 0, 0, 0], phase=math.pi / 8,
                warp=lambda p, k, i: Vector((p.x * 1.5, p.y * 0.95, p.z)))
        bmesh.ops.translate(bm, verts=[v for v in bm.verts if v not in before], vec=Vector((S(-0.6), 0, 0)))
        for y in (-2.1, 2.1):
            wheel(bm, -0.7, y, 1.95, 1.95, 5)
        U.tube(bm, [(-0.7, -2.0, 1.95), (-0.7, 2.0, 1.95)], [0.3, 0.3], sides=4, caps=False, mat=5)  # axle
        for y in (-1.0, 1.0):
            # handles leave the tray and end in a small peel curl; a rear leg props the cart level
            pts = U.spiral((4.25, y, 3.5), (1, 0, -0.1), (0, 0, 1), 0.38, 0.75, tighten=0.4, n=5,
                           lead=((1.6, y, 3.75), (2.8, y, 3.65)))
            U.tube(bm, pts, U.taper(len(pts), 0.3, 0.2), sides=4, twist=math.pi / 4, mat=2)
            U.tube(bm, [(-3.0, y, 3.2), (-3.15, y, 0.15)], [0.32, 0.28], sides=4, twist=math.pi / 4, mat=5)
        # produce heap: rounded crate-cubes, pink at the back (-X), green at the front, piled into a dome
        rng = random.Random(4)
        spots = [(-2.0, -0.6), (-2.0, 0.6), (-0.8, -0.75), (-0.8, 0.6), (0.4, -0.6), (0.4, 0.7), (1.4, 0.0),
                 (-1.4, 0.0), (-0.1, 0.05)]
        for i, (x, y) in enumerate(spots):
            sz = rng.uniform(1.0, 1.15)
            top = 4.9 + 0.7 * (1 - min(1, (abs(x + 0.3) / 2.2) ** 2 + (abs(y) / 1.4) ** 2) ** 0.5)
            produce(bm, (x, y, top + sz * 0.3 + (0.75 if i >= 7 else 0)), sz, 3 if x < -0.6 else 4, i)
        ob = C.obj_from_bm("L2_Cart", bm, [], sharp=40)
        C.fit(9, 7, 5)
        U.finish(ob, {k: (*TIMBER, dict(z0=-1.5, z1=6, ao=0.35)) for k in (0, 1, 2, 5)} |
                 {3: (*PINK, dict(z0=4.5, z1=7.5, ao=0.3)), 4: (*LEAF, dict(z0=4.5, z1=7.5, ao=0.3))},
                 {0: "Planks", 1: "Planks", 2: "Planks", 5: "Bark", 3: "Peel", 4: "Peel"},
                 soften=lambda p: p.material_index in (3, 4), stain=1.0)
        U.tint(ob, lambda p: p.material_index == 1, 0.9)
    M.run("L2_Cart", build, 1600, feature="Handles point +X; pink produce at -X end, green at +X.",
          pivot="bottom centre", sheet=SHEET, char=True)


# ---------------------------------------------------------------- windsock
def build_windsock():
    def build():
        bm = bmesh.new()
        C.lathe(bm, [(0, 0), (S(0.75), 0), (S(0.75), S(0.35)), (S(0.45), S(0.6)), (S(0.34), S(0.8)),
                     (S(0.3), S(10.4)), (S(0.4), S(10.6)), (S(0.36), S(10.95)), (0, S(11.0))], 6, mat=0)
        # crescent finial: the Balustrade moon (cream StoneFace, tips up), on the pole cap
        RL.moon(bm, (0, 0, 10.85), scale=0.72, mat=1, depth=0.7)
        U.tube(bm, [(0, 0, 10.9), (0, 0, 11.0)], [0.3, 0.3], sides=4, mat=0)
        # sock: striped tapering tube streaming toward +Y and sagging slightly, ending in a small upturn
        n, sides = 7, 12
        path = [Vector((0, 0.65 + 1.0 * i, 10.0 - 0.06 * i * i + (0.25 if i == n else 0))) for i in range(n + 1)]
        radii = [1.2 - 0.09 * i for i in range(n + 1)]
        rings = []
        for i, (p, r) in enumerate(zip(path, radii)):
            ring = [bm.verts.new(S(1) * (p + Vector((r * math.cos(2 * math.pi * k / sides), 0,
                                                       r * math.sin(2 * math.pi * k / sides) * 0.95)))) for k in range(sides)]
            rings.append(ring)
        for i in range(n):
            for k in range(sides):
                f = bm.faces.new((rings[i][k], rings[i][(k + 1) % sides], rings[i + 1][(k + 1) % sides], rings[i + 1][k]))
                f.material_index = 2 if i % 2 == 0 else 3
        # open mouth: thick lip turning inward, then a deep inner cone
        inner = [bm.verts.new(v.co + (Vector((0, 0, S(10.0))) - v.co) * 0.25 + Vector((0, S(0.5), 0))) for v in rings[0]]
        deep = bm.verts.new(S(1) * Vector((0, 3.0, 9.8)))
        for k in range(sides):
            f = bm.faces.new((rings[0][(k + 1) % sides], rings[0][k], inner[k], inner[(k + 1) % sides]))
            f.material_index = 2
            f = bm.faces.new((inner[(k + 1) % sides], inner[k], deep))
            f.material_index = 4
        tip = bm.verts.new(S(1) * (path[-1] + Vector((0, 0.45, 0.05))))
        for k in range(sides):
            f = bm.faces.new((rings[-1][k], rings[-1][(k + 1) % sides], tip))
            f.material_index = 3
        U.tube(bm, [(0, 0.1, 11.0), (0, 0.65, 11.15)], [0.22, 0.22], sides=4, twist=math.pi / 4, mat=0)   # bracket
        ob = C.obj_from_bm("L2_Windsock", bm, [], sharp=40)
        C.fit(3, 12, 8)
        U.finish(ob, {0: (*TIMBER, dict(z0=-2, z1=12, ao=0.3)), 1: (*M.CREAM_STONE, dict(z0=9, z1=13, ao=0.15)),
                      2: (*CORAL, dict(ao=0.3)), 3: (*CANVAS, dict(ao=0.3)), 4: (*CORAL, dict(ao=0.0))},
                 # CanvasCoral's stripes box-project as rings on the side faces but lengthwise on the top/bottom
                 # faces of a sock lying along Y (a checker): the rings stay modelled, on plain cloth (Peel)
                 {0: "Bark", 1: "StoneFace", 2: "Peel", 3: "Peel", 4: "Peel"},
                 soften=lambda p: p.material_index == 1 and len(p.vertices) == 4)
        SU.drop_tags(ob)
        U.tint(ob, lambda p: p.material_index == 4, 0.5)  # dark inside the mouth
    M.run("L2_Windsock", build, 700, feature="Sock streams toward +Y (mouth at the pole, -Y side).",
          pivot="bottom centre of bounds (pole base sits at Y -3.4 studs)", sheet=((60, 14), (240, 14)), char=True)


# ---------------------------------------------------------------- bunting
def build_bunting():
    def build():
        bm = bmesh.new()
        sag = 1.0
        cord = [Vector((-4.88 + 9.76 * t / 10, 0, -sag * (1 - (2 * t / 10 - 1) ** 2))) for t in range(11)]
        U.tube(bm, cord, [0.22] * len(cord), sides=4, twist=math.pi / 4, mat=3)
        mats = [0, 1, 2, 0, 1, 2, 0]
        for i in range(7):
            x = -3.9 + 7.8 * i / 6
            z = -sag * (1 - (x / 4.88) ** 2)
            slope = 2 * sag * x / 4.88 ** 2
            t = Vector((1, 0, slope)).normalized()
            top = Vector((x, 0, z - 0.1))
            a, b = top - t * 0.55, top + t * 0.55
            tipp = top + Vector((0.08 * x / 4, 0, -1.35))
            th = (0.28, 0.08)  # thick wedge: thick at the cord, thin at the tip
            vs = [bm.verts.new(S(1) * (p + Vector((0, dy, 0)))) for p, w in ((a, th[0]), (b, th[0]), (tipp, th[1]))
                  for dy in (-w, w)]
            fa, fb, ta, tb, pa, pb = vs
            for f in ((fa, ta, pa), (fb, pb, tb), (fa, fb, tb, ta), (ta, tb, pb, pa), (pa, pb, fb, fa)):
                bm.faces.new(f).material_index = mats[i]
        ob = C.obj_from_bm("L2_Bunting", bm, [], smooth=False)
        U.finish(ob, {0: (*CORAL, dict(z0=-3, z1=0, ao=0.15)), 1: (*TEAL, dict(z0=-3, z1=0, ao=0.15)),
                      2: (*CANVAS, dict(z0=-3, z1=0, ao=0.15)), 3: (*TIMBER, dict(z0=-3, z1=0, ao=0.1))},
                 {0: "Peel", 1: "Peel", 2: "Peel", 3: "Peel"})
    M.run("L2_Bunting", build, 160, feature="Flags coral/teal/cream left to right; cord ends at X +-5, Z 0.",
          pivot="midpoint between the two cord ends (both at Z 0)", sheet=((20, 10), (200, 10)), char=True)


SHEET = ((35, 18), (215, 18))
# Bench: cut by the "belongs" audit (docs/art-revamp2/purpose.md), code kept, out of the run list.
ALL = {  # "L2_Bench": build_bench,
       "L2_Cart": build_cart, "L2_Windsock": build_windsock, "L2_Bunting": build_bunting}
want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(ALL)
for w in want:
    ALL[w]()

"""Pass 11a (agent A): Sprout Garden ring -- L2_GardenTerrace (30-deg sector, x10), L2_GardenBowl (pit floor, the
porch-side keyhole walls + tops, the ramp), L2_GardenPorch (porch block + the outer skirt in the keyhole gap).
Sizes: lobby2-collision.json SproutGarden: GardenFloor cylinder r 34, top -5, bottom -11; Terrace blocks (top 2) form a
12-gon annulus, apothem 11 -> 34, sector centres at bearings 7.6 + 30k, the two at -52.4 / -22.4 missing (the keyhole
toward the porch, bearing -37.4); BowlRamp wedge 6 x 7 x 14.5 (r 10 -> 24.5); PorchLanding 36 x 10 at r 29; Porch
12 x 6.5 at r 36.75. All three share ONE origin: the GardenFloor centre at its collision bottom (lobby Y -11), so the
pit floor is Z 6 and the terrace top Z 13 (lobby -5 / 2). Local frame: keyhole / porch bearing = Blender -Y."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C
import l2_stone_util as U
import l2_new_a_util as A
from l2_new_a_util import STONE, HSTONE, LAV, CREAM, MOSS

FLOOR, TOP, BASE = 6.0, 13.0, 0.0
T15, T30 = math.tan(math.radians(15)), math.tan(math.radians(30))
OUT = 0.1          # visual faces sit this far outside the collision faces


def d(phi):
    a = math.radians(phi)
    return Vector((math.sin(a), -math.cos(a)))


def t(phi):
    a = math.radians(phi)
    return Vector((math.cos(a), math.sin(a)))


def wall(bm, A_, B_, n, depth, zs, rng, mats, endA=None, endB=None, lens=(3.2, 4.8), bevel=0.24, proud=0.06,
         chips=0.35, start=0.0):
    """Coursed block wall along A_->B_ (2D studs), visible side n (unit 2D), `depth` deep behind the face line.
    zs = course boundaries; mats(course) -> material. endA / endB: 2D directions of mitre lines through A_ / B_ (the
    back corners slide along them), default square. Joints stagger by half a block per course."""
    A_, B_, n = Vector(A_), Vector(B_), Vector(n).normalized()
    L = (B_ - A_).length
    u = (B_ - A_) / L

    def corner(p, end, back):
        if not back:
            return p
        if end is None:
            return p - n * depth
        e = Vector(end).normalized()
        k = -depth / e.dot(n)
        return p + e * k
    for ci in range(len(zs) - 1):
        z0, z1 = zs[ci], zs[ci + 1]
        cuts = [0.0]
        x = (start + (0.5 if ci % 2 else 0.0)) * rng.uniform(lens[0], lens[1])
        while x < L - lens[0] * 0.6:
            if x > lens[0] * 0.6:
                cuts.append(x)
            x += rng.uniform(*lens)
        cuts.append(L)
        for a, b in zip(cuts, cuts[1:]):
            pr = rng.uniform(-proud, proud) + 0.03
            fa, fb = A_ + u * a + n * pr, A_ + u * b + n * pr
            ba = corner(fa, endA if a == 0.0 else None, True)
            bb = corner(fb, endB if b == L else None, True)
            if a == 0.0 and endA is not None:
                ba = corner(A_ + n * pr, endA, True)
            quad = [fa, fb, bb, ba]
            bot = [(p.x, p.y, z0 + 0.04) for p in quad]
            top = [(p.x, p.y, z1 - 0.04) for p in quad]
            U.block(bm, bot, top, bevel=bevel, mat=mats(ci), chips=1 if rng.random() < chips else 0, rng=rng,
                    chip=(0.25, 0.45))


def ring_walls(bm, rng, phi0, phi1, apo, n_sign, depth, zs, mats, **kw):
    """Straight 12-gon face at apothem `apo` (+OUT outward of the solid) between rays phi0..phi1 (mitred on the rays).
    n_sign = +1: visible side faces away from the centre (outer rim); -1: toward the centre (pit wall)."""
    c = (phi0 + phi1) / 2
    off = apo + n_sign * OUT
    A_ = d(c) * off + t(c) * (off * math.tan(math.radians(phi0 - c)))
    B_ = d(c) * off + t(c) * (off * math.tan(math.radians(phi1 - c)))
    wall(bm, A_, B_, d(c) * n_sign, depth, zs, rng, mats, endA=d(phi0), endB=d(phi1), **kw)


def sector_poly(r0, r1, phi0=-15, phi1=15):
    """CCW polygon between apothems r0 < r1 of the 12-gon face centred on -Y, clipped to rays phi0 / phi1."""
    pts = [d(0) * r0 + t(0) * (r0 * math.tan(math.radians(phi0))), d(0) * r1 + t(0) * (r1 * math.tan(math.radians(phi0))),
           d(0) * r1 + t(0) * (r1 * math.tan(math.radians(phi1))), d(0) * r0 + t(0) * (r0 * math.tan(math.radians(phi1)))]
    p = [(v.x, v.y) for v in pts]
    return p if A._area(p) > 0 else p[::-1]


def ccw(p):
    return p if A._area(p) > 0 else p[::-1]


ZS_OUT = [BASE, 2.3, 4.7, 7.1, 9.6, TOP - 0.9]
ZS_IN = [FLOOR, 8.05, 10.1, TOP - 0.9]
MAT_OUT = lambda ci: LAV if ci < 1 else STONE
MAT_IN = lambda ci: LAV if ci == 0 else STONE
Z_PAINT = {HSTONE: dict(z0=-4, z1=TOP + 5), LAV: dict(z0=-1, z1=TOP + 2), STONE: dict(z0=-6, z1=TOP + 3),
           CREAM: dict(z0=FLOOR, z1=TOP + 6, ao=0.25), MOSS: dict(z0=FLOOR - 2, z1=TOP + 2)}


def sector_body(bm, rng):
    """One 30-deg sector centred on -Y: pit wall (3 courses + cream coping), paving, outer rim (5 courses on a
    lavender plinth) with a kerb under the hedge line."""
    ring_walls(bm, rng, -15, 15, 11.0, -1, 1.1, ZS_IN, MAT_IN, lens=(2.4, 3.6))
    ring_walls(bm, rng, -15, 15, 34.0, 1, 1.2, ZS_OUT, MAT_OUT, lens=(3.6, 5.2))
    ring_walls(bm, rng, -15, 15, 34.45, 1, 0.9, [BASE, 1.5], lambda ci: LAV, lens=(4.5, 6.5), bevel=0.3)  # plinth
    # coping (pit edge, overhangs the wall face) and kerb (outer edge, under the hedge), tops flush with Z 13
    ring_walls(bm, rng, -15, 15, 11.0 - 0.15, -1, 1.55, [TOP - 0.9, TOP], lambda ci: CREAM, lens=(2.6, 3.4),
               bevel=0.28, chips=0.0)
    ring_walls(bm, rng, -15, 15, 34.0 + 0.05, 1, 1.75, [TOP - 0.9, TOP], lambda ci: STONE, lens=(4.0, 5.5),
               bevel=0.28, chips=0.0)
    cells = A.poly_cells(rng, sector_poly(12.45, 32.3), 3.6)
    A.paving(bm, cells, TOP, depth=0.9, mat=STONE, moss=0.18, seed=rng.randint(0, 999))


def garden_terrace():
    NAME = "L2_GardenTerrace"

    def build():
        rng = random.Random(111)
        bm = bmesh.new()
        sector_body(bm, rng)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        print('[fix_up]', A.fix_up(ob, (FLOOR, TOP)))
        A.finish(ob, z=Z_PAINT, seed=11, foot=2.5)
        A.check_top(ob, -9, 9, -33.9, -11.1, TOP, what="terrace top")
    A.run(NAME, build, budget=6000,
          feature="30-deg sector of the ring terrace centred on Blender -Y; pit side toward the origin.",
          pivot="the GardenFloor centre at its collision bottom (lobby Y -11; terrace top at +13). Place 10 copies at "
                "the bowl centre, each yawed so its -Y axis points at one of the 10 terrace bearings 7.6 + 30k "
                "(all except -52.4 / -22.4).", sheet=((20, 30), (200, 30)), close=((20, 26), (-10, 10, -35, -10, 0, 14)))


# ---------------------------------------------------------------- keyhole geometry (right half, mirrored for left)
def key_pts():
    Pa = d(45) * 11 - t(45) * 5.475            # inner block 45 inner-face corner (gap side)
    Pb = d(45) * 20 - t(45) * 5.475            # inner block side, outer end
    Pc = d(45) * 20 - t(45) * 9.1              # outer block inner corner
    Pd = Pc + d(45) * ((-24 - Pc.y) / d(45).y)      # outer block side meets the landing face line
    V0 = d(30) * (11 / math.cos(math.radians(15)))   # 12-gon vertex on ray 30
    Pe = d(30) * (34 / math.cos(math.radians(15)))   # outer 12-gon vertex on ray 30
    X = Vector((24 * T30, -24.0))                   # ray 30 at the landing face line
    Y1 = Vector((18.0, -18.0 / T30))                # landing side x 18 meets ray 30
    return dict(Pa=Pa, Pb=Pb, Pc=Pc, Pd=Pd, V0=V0, Pe=Pe, X=X, Y1=Y1)


def mir(v):
    return Vector((-v.x, v.y))


def garden_bowl():
    NAME = "L2_GardenBowl"

    def build():
        rng = random.Random(222)
        bm = bmesh.new()
        K = key_pts()
        # ---- pit floor (paving to just under the walls; the hull also runs under the ramp)
        gon = [d(15 + 30 * k) * 11.25 / math.cos(math.radians(15)) for k in range(12)]   # 12-gon vertices
        hull = [(v.x, v.y) for v in gon] + [(K["Pb"].x, K["Pb"].y), (K["Pd"].x + 0.2, -24.2),
                                            (-K["Pd"].x - 0.2, -24.2), (-K["Pb"].x, K["Pb"].y)]
        hull = convex_hull(hull)
        A.paving(bm, A.poly_cells(rng, hull, 4.6), FLOOR, depth=0.8, mat=STONE, moss=0.22, seed=5)
        for sg in (1, -1):
            f = (lambda v: v) if sg > 0 else mir
            Pa, Pb, Pc, Pd, V0, X = (f(K[k]) for k in ("Pa", "Pb", "Pc", "Pd", "V0", "X"))
            # pit walls facing the gap: inner-face stub V0->Pa, inner side Pa->Pb, step Pb->Pc, outer side Pc->Pd
            for a, b, n in ((V0, Pa, f(-d(45))), (Pa, Pb, f(-t(45))), (Pb, Pc, f(-d(45))), (Pc, Pd, f(-t(45)))):
                wall(bm, a + n * OUT, b + n * OUT, n, 1.1, ZS_IN, rng, MAT_IN, lens=(2.4, 3.6))
                wall(bm, a + n * (OUT + 0.15), b + n * (OUT + 0.15), n, 1.55, [TOP - 0.9, TOP], rng,
                     lambda ci: CREAM, lens=(2.6, 3.4), bevel=0.28, chips=0.0)
            # landing face, ramp side to the keyhole corner
            a, b = Vector((sg * 3.0, -24.0)), Pd
            n = Vector((0, 1))
            wall(bm, a + n * OUT, b + n * OUT, n, 1.1, ZS_IN, rng, MAT_IN, lens=(2.4, 3.6))
            wall(bm, a + n * (OUT + 0.15), b + n * (OUT + 0.15), n, 1.55, [TOP - 0.9, TOP], rng, lambda ci: CREAM,
                 lens=(2.6, 3.4), bevel=0.28, chips=0.0)
            # top paving beside the gap (the parts of terrace blocks 45 / -45 beyond ray 30)
            for poly in ((V0, Pa, Pb), (Pb, X, Pd, Pc)):
                pp = ccw([(v.x, v.y) for v in poly])
                A.paving(bm, A.poly_cells(rng, pp, 3.4), TOP, depth=0.9, mat=STONE, moss=0.15, seed=rng.randint(0, 99))
        # landing top (within the gap)
        land = ccw([(-24 * T30, -24.0), (24 * T30, -24.0), (18.0, -18.0 / T30), (18.0, -33.95), (-18.0, -33.95),
                    (-18.0, -18.0 / T30)])
        land_cells = A.poly_cells(rng, land, 3.6)
        A.paving(bm, [c for c in land_cells if min(p[1] for p in c[1]) > -25.6 or True], TOP, depth=0.9, mat=STONE,
                 moss=0.15, seed=7)
        # ---- the ramp: 6 wide, r 10 (Z 6) -> r 24.5 (Z 13), slabbed, ashlar cheeks
        y0, y1 = -10.0, -24.5
        slope = lambda y: FLOOR + (TOP - FLOOR) * (y0 - y) / (y0 - y1)
        sub = bmesh.new()
        cells = A.poly_cells(rng, ccw([(-2.95, y0), (2.95, y0), (2.95, -24.0), (-2.95, -24.0)]), 2.6)
        A.paving(sub, cells, 0.0, depth=0.7, mat=STONE, moss=0.1, seed=9)
        for v in sub.verts:
            v.co.z += C.s(slope(v.co.y / C.STUD))
        A.merge_keep(bm, sub)
        for sg in (1, -1):
            xs = sg * (3.0 + OUT)
            cuts = [y0, -14.6, -19.4, -24.0]
            for a, b in zip(cuts, cuts[1:]):
                za, zb = slope(a) - 0.72, slope(b) - 0.72
                x0, x1 = (xs - 1.2, xs) if sg > 0 else (xs, xs + 1.2)
                if sg < 0:
                    x0, x1 = xs, xs + 1.2
                    x0, x1 = -3.0 - OUT, -3.0 - OUT + 1.2
                else:
                    x0, x1 = 3.0 + OUT - 1.2, 3.0 + OUT
                U.block(bm, [(x0, a, FLOOR - 0.3), (x1, a, FLOOR - 0.3), (x1, b, FLOOR - 0.3), (x0, b, FLOOR - 0.3)],
                        [(x0, a, za), (x1, a, za), (x1, b, zb), (x0, b, zb)], bevel=0.22, mat=HSTONE)
            # cream curb on the cheek top edge (flush with the ramp plane: never above it)
            U.block(bm, [(sg * 3.1 - 0.45, y0, slope(y0) - 0.75), (sg * 3.1 + 0.45, y0, slope(y0) - 0.75),
                         (sg * 3.1 + 0.45, -24.0, slope(-24.0) - 0.75), (sg * 3.1 - 0.45, -24.0, slope(-24.0) - 0.75)],
                    [(sg * 3.1 - 0.45, y0, slope(y0) - 0.02), (sg * 3.1 + 0.45, y0, slope(y0) - 0.02),
                     (sg * 3.1 + 0.45, -24.0, slope(-24.0) - 0.02), (sg * 3.1 - 0.45, -24.0, slope(-24.0) - 0.02)],
                    bevel=0.2, mat=CREAM)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        print('[fix_up]', A.fix_up(ob, (FLOOR, TOP)))
        A.finish(ob, z=Z_PAINT, seed=22, foot=1.5)
        for v in ob.data.vertices:   # the ramp is never above its collision slope
            x, y, z = v.co / C.STUD
            if abs(x) < 2.9 and -24.0 < y < y0:
                assert z <= slope(y) + 0.15, (x, y, z, slope(y))
    A.run(NAME, build, budget=9000,
          feature="Keyhole / ramp toward Blender -Y (the porch bearing -37.4 in the lobby); ramp rises toward -Y.",
          pivot="the GardenFloor centre at its collision bottom (lobby Y -11; pit floor at +6, terrace top at +13); "
                "yaw so -Y points at bearing -37.4", sheet=((10, 38), (190, 38)), close=((15, 30), (-16, 16, -34, -6, 5, 14)))


def convex_hull(pts):
    pts = sorted(set((round(x, 4), round(y, 4)) for x, y in pts))

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, hi = [], []
    for p in pts:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(hi) >= 2 and cross(hi[-2], hi[-1], p) <= 0:
            hi.pop()
        hi.append(p)
    return lo[:-1] + hi[:-1]


def garden_porch():
    NAME = "L2_GardenPorch"

    def build():
        rng = random.Random(333)
        bm = bmesh.new()
        K = key_pts()
        # outer skirt of the keyhole gap: the landing's outer face (lobby -11..2) either side of the porch, the
        # landing ends at x +-18 and the little return to the 12-gon corner on ray 30
        for sg in (1, -1):
            f = (lambda v: v) if sg > 0 else mir
            Y1, Pe = f(K["Y1"]), f(K["Pe"])
            segs = [(Vector((sg * 6.0, -34.0)), Vector((sg * 18.0, -34.0)), Vector((0, -1))),
                    (Vector((sg * 18.0, -34.0)), Y1, Vector((sg, 0))),
                    (Y1, Pe, (lambda v: Vector((v.y, -v.x)).normalized() * sg)(Pe - Y1))]
            for a, b, n in segs:
                if n.dot(Vector((a.x + b.x, a.y + b.y)) / 2) < 0:
                    n = -n
                wall(bm, a + n * OUT, b + n * OUT, n, 1.2, ZS_OUT, rng, MAT_OUT, lens=(3.4, 5.0))
                wall(bm, a + n * (OUT + 0.05), b + n * (OUT + 0.05), n, 1.6, [TOP - 0.9, TOP], rng, lambda ci: STONE,
                     lens=(4.0, 5.5), bevel=0.28, chips=0.0)
                wall(bm, a + n * (OUT + 0.45), b + n * (OUT + 0.45), n, 0.9, [BASE, 1.5], rng, lambda ci: LAV,
                     lens=(4.5, 6.5), bevel=0.3)
        # porch block: 12 wide, r 33.5 -> 40, top Z 13, bottom Z 6 (it overhangs the floor cylinder)
        for sg in (1, -1):
            a, b = Vector((sg * 6.0, -34.0)), Vector((sg * 6.0, -40.0))
            n = Vector((sg, 0))
            wall(bm, a + n * OUT, b + n * OUT, n, 1.1, [FLOOR - 1.0, 8.4, 10.3, TOP - 0.9], rng, MAT_IN, lens=(2.4, 3.4))
        a, b = Vector((-6.0, -40.0)), Vector((6.0, -40.0))
        n = Vector((0, -1))
        wall(bm, a + n * OUT, b + n * OUT, n, 1.1, [FLOOR - 1.0, 8.4, 10.3, TOP - 0.9], rng, MAT_IN, lens=(2.4, 3.4),
             endA=Vector((-1, -1)), endB=Vector((1, -1)))
        # porch rim: cream coping all round, the front one a broad tread
        for (a, b, n) in ((Vector((-6.0, -40.0)), Vector((6.0, -40.0)), Vector((0, -1))),
                          (Vector((6.0, -33.9)), Vector((6.0, -40.0)), Vector((1, 0))),
                          (Vector((-6.0, -33.9)), Vector((-6.0, -40.0)), Vector((-1, 0)))):
            wall(bm, a + n * 0.25, b + n * 0.25, n, 1.5, [TOP - 0.9, TOP], rng, lambda ci: CREAM, lens=(2.6, 3.4),
                 bevel=0.28, chips=0.0)
        U.box(bm, -6.4, 6.4, -40.3, -33.6, FLOOR - 1.6, FLOOR - 0.9, bevel=0.3, mat=LAV)       # corbel under the porch
        A.paving(bm, A.poly_cells(rng, ccw([(-4.75, -33.95), (4.75, -33.95), (4.75, -38.75), (-4.75, -38.75)]), 3.0),
                 TOP, depth=0.9, mat=STONE, moss=0.1, seed=4)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        print('[fix_up]', A.fix_up(ob, (FLOOR, TOP)))
        A.finish(ob, z=Z_PAINT, seed=33, foot=2.0)
        A.check_top(ob, -6, 6, -40, -33.9, TOP, what="porch top")
    A.run(NAME, build, budget=6000,
          feature="Porch sticks out toward Blender -Y (bearing -37.4); bridge (Bridge_Practice) meets its -Y face.",
          pivot="the GardenFloor centre at its collision bottom (lobby Y -11; porch top at +13); same yaw as "
                "L2_GardenBowl", sheet=((25, 25), (205, 25)))


if __name__ == "__main__":
    for nm, fn in (("GardenTerrace", garden_terrace), ("GardenBowl", garden_bowl), ("GardenPorch", garden_porch)):
        if A.want(nm):
            fn()

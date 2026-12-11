"""L2_HR_Cascade: the skywater terraces south of the tree (<= 5,000 tris incl. water), decision D8 / K3_grand_gate_r1 /
K1_hero_spawn_r2: on each side of a dry 14-wide flagstone causeway (|x| <= 7, rising gently y 0 -> 3.2 -> 0) two
RECTANGULAR stone-kerbed pools: the upper pool (slab tops 3, water 2.6, floor 2.0) fed by a spout falling from a rock
head under the root above it, a short 1.5 fall over its lip into the lower pool (slab tops 1.5, water 1.1, floor 0.5),
whose kerb steps down to the plaza (0). Flat rectangular cream flagstone slabs stand in aqua water, 3-4 stud gaps.
Main mesh: kerbs, slabs, floors, causeway, spout heads. L2_HR_Cascade_Water: sheets and falls. Every number here is
exported as collision by l2_hra_collision.py. Origin = tree centre on the plaza (shared). Front (+z) = Blender -Y."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import math, random
import bmesh
from mathutils import Vector
import common as C
import l2_hra_util as U
import l2_hra_strands as S
import l2_mat as M

NAME = "L2_HR_Cascade"
# pools (rectangles per side): (z0, z1, x_out east, x_out west, slab top); water = top - 0.4, floor = top - 1.0
POOLS = [(25.0, 38.0, 22.0, 19.5, 3.0), (38.0, 52.0, 30.0, 21.0, 1.5)]
X_IN = 7.0
KERB_W = 1.2
KERB_UP = 0.8            # kerb top above the water
# slabs: (side, x0, x1, pool, z0, z1) (|x|); gaps 3-4 to the kerbs / each other / the next pool's slabs
SLABS = [(1, 11.2, 18.6, 0, 28.0, 34.6), (-1, 11.2, 18.0, 0, 28.0, 34.6),
         (1, 11.2, 18.6, 1, 38.6, 45.0), (1, 22.0, 28.4, 1, 38.6, 45.0), (-1, 11.2, 18.0, 1, 38.6, 45.0)]
SPRINGS = [(1, 9.5, 19.0, 21.0, 25.2, 5.4), (-1, 9.5, 17.5, 21.0, 25.2, 5.4)]   # spout heads (side, x0, x1, z0, z1, top)
M_CAP, M_ROCK, M_FLOOR, M_CAUSE, M_MOSS = 10, 11, 12, 13, 14
MOSS = ("#B9D65A", "#7DB85A", "#3F8A66")
KERB_ART = 1.55          # pass5: kerb blocks drawn 1.55 wide (collision 1.2): the extra 0.35 overhangs the water side
RIM = 0.32               # lighter rim line on the water round every stone
M_WATER, M_FOAM = 0, 1
WATER = ("#7FF0E0", "#57D4D2", "#2FB7C4")
FOAM = ("#F2FFFA", "#DDF8F2", "#A9E8E6")
FLOOR = ("#9FC4CC", "#7E9DBA", "#5E6EA0")


def water_y(i):
    return POOLS[i][4] - 0.4


def floor_y(i):
    return POOLS[i][4] - 1.0


def kerb_y(i):
    return water_y(i) + KERB_UP


def x_out(i, side):
    return POOLS[i][2] if side > 0 else POOLS[i][3]


def sx(side, x0, x1):
    return (x0, x1) if side > 0 else (-x1, -x0)


def round_rect(x0, x1, z0, z1, rad=0.9, seg=2):
    """Convex rounded-rectangle outline (lobby x, z)."""
    out = []
    for cx, cz, a0 in ((x1 - rad, z0 + rad, -90), (x1 - rad, z1 - rad, 0), (x0 + rad, z1 - rad, 90), (x0 + rad, z0 + rad, 180)):
        for k in range(seg + 1):
            a = math.radians(a0 + 90 * k / seg)
            out.append((cx + rad * math.cos(a), cz + rad * math.sin(a)))
    return out


def flag_slab(bm, side, x0, x1, z0, z1, top, seed):
    """Stepping slab (K3_r1): rock plinth from the pool floor, two thick cream flagstones with rounded corners and a
    deep chamfer, a moss tuft in the joint between them on every other slab."""
    a, b = sx(side, x0, x1)
    U.slab_poly(bm, round_rect(a, b, z0, z1, 1.1), top - 2.4, top - 0.7, chamfer=0.2, mat=M_ROCK)
    zm = (z0 + z1) / 2 + random.Random(seed).uniform(-0.8, 0.8)
    for za, zb in ((z0, zm - 0.1), (zm + 0.1, z1)):
        U.slab_poly(bm, round_rect(a + 0.1, b - 0.1, za + 0.1, zb - 0.1, 0.9), top - 1.1, top, chamfer=0.4, mat=M_CAP,
                    rings=(top - 0.55,))
    if seed % 2:
        U.slab_poly(bm, [(a + 0.8, zm - 0.22), (b - 0.8, zm - 0.22), (b - 0.8, zm + 0.22), (a + 0.8, zm + 0.22)],
                    top - 1.0, top - 0.22, chamfer=0.12, mat=M_MOSS)


def kerb_run(bm, pts_a, pts_b, y0, y1, seed, step=3.2, water=None):
    """Straight kerb from a to b ((x, z) centre-line of the KERB_W collision): thick chamfered blocks ~step long
    (K3_r1), widened to KERB_ART toward `water` ((x, z) point on the pool side, None = symmetric); moss packs every
    third joint. Block tops never exceed the collision top y1 by more than 0.06."""
    a, b = Vector((pts_a[0], 0, pts_a[1])), Vector((pts_b[0], 0, pts_b[1]))
    L = (b - a).length
    d = (b - a) / L
    n = max(1, int(round(L / step)))
    side = Vector((-d.z, 0, d.x))
    lo, hi = -KERB_W / 2, KERB_W / 2
    if water is not None:
        w = Vector((water[0], 0, water[1])) - a
        if w.dot(side) > 0:
            hi += KERB_ART - KERB_W
        else:
            lo -= KERB_ART - KERB_W
    for k in range(n):
        p0 = a + d * (L * k / n + 0.1)
        p1 = a + d * (L * (k + 1) / n - 0.1)
        out = [p0 + side * hi, p1 + side * hi, p1 + side * lo, p0 + side * lo]
        top = y1 + 0.06 * math.sin(seed * 3.1 + k * 2.3)
        U.slab_poly(bm, [(q.x, q.z) for q in out], y0, top, chamfer=0.38, mat=M_CAP, rings=(top - 0.9,))
        if 0 < k and (k + seed) % 3 == 0:     # moss in the joint before this block
            j = a + d * (L * k / n)
            U.slab_poly(bm, [(q.x, q.z) for q in (j - d * 0.14 + side * hi, j + d * 0.14 + side * hi,
                                                  j + d * 0.14 + side * lo, j - d * 0.14 + side * lo)],
                        y0, top - 0.3, chamfer=0.1, mat=M_MOSS)


def boulder(bm, c, r, h, seed):
    rng = random.Random(seed)
    n = 7
    pts = []
    for k in range(n):
        a = 2 * math.pi * (k + rng.uniform(-0.2, 0.2)) / n
        rr = r * rng.uniform(0.82, 1.08)
        pts.append((c[0] + math.cos(a) * rr, c[1] + math.sin(a) * rr * 0.8))
    U.slab_poly(bm, pts, -1.2, h, chamfer=min(0.9, r * 0.3), mat=M_ROCK, rings=(h * 0.5,))


def causeway(bm):
    """Flagstone causeway |x| <= 7 following S.CAUSE, cut into 3-stud flagstone strips with stone sides."""
    zs = [S.CAUSE[0][0]]
    while zs[-1] < S.CAUSE[-1][0] - 0.1:
        zs.append(min(zs[-1] + 3.0, S.CAUSE[-1][0]))
    for k, (z0, z1) in enumerate(zip(zs, zs[1:])):
        y0, y1 = S.causeway_y(z0), S.causeway_y(z1)
        bot = -1.2
        V = [bm.verts.new(U.bl(q)) for q in (
            (-X_IN, bot, z0 + 0.05), (X_IN, bot, z0 + 0.05), (X_IN, bot, z1 - 0.05), (-X_IN, bot, z1 - 0.05),
            (-X_IN, y0 - 0.3, z0 + 0.05), (X_IN, y0 - 0.3, z0 + 0.05), (X_IN, y1 - 0.3, z1 - 0.05), (-X_IN, y1 - 0.3, z1 - 0.05),
            (-X_IN + 0.3, y0, z0 + 0.1), (X_IN - 0.3, y0, z0 + 0.1), (X_IN - 0.3, y1, z1 - 0.1), (-X_IN + 0.3, y1, z1 - 0.1))]
        quads = [(0, 3, 2, 1), (8, 9, 10, 11), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7),
                 (4, 5, 9, 8), (5, 6, 10, 9), (6, 7, 11, 10), (7, 4, 8, 11)]
        for q in quads:
            f = bm.faces.new([V[i] for i in q])
            f.material_index = M_CAUSE
        if (k % 2 == 0):  # a centre joint: two flagstones across on alternate rows
            pass


def build_main():
    bm = bmesh.new()
    hk = KERB_W / 2
    for i, (z0, z1, _, _, top) in enumerate(POOLS):
        for side in (1, -1):
            xo = x_out(i, side)
            a, b = sx(side, X_IN, xo)
            U.slab_poly(bm, [(a, z0), (b, z0), (b, z1), (a, z1)], -1.0, floor_y(i), chamfer=0.1, mat=M_FLOOR)
            ky = kerb_y(i)
            X = lambda x: side * x
            # inner (causeway side) and outer kerbs, the north kerb of the upper pool, the south kerb of the lower
            wc = (X((X_IN + xo) / 2), (z0 + z1) / 2)          # a point in this pool's water
            kerb_run(bm, (X(X_IN + hk), z0 + hk), (X(X_IN + hk), z1 - hk), -1.0, ky, i * 10 + 1, water=wc)
            kerb_run(bm, (X(xo - hk), z0 + hk), (X(xo - hk), z1 - hk), -1.0, ky, i * 10 + 2, water=wc)
            if i == 0:
                kerb_run(bm, (X(X_IN), z0 + hk), (X(xo), z0 + hk), -1.0, ky, i * 10 + 3, water=wc)
                # lip between the pools: water spills over it (top = upper water) into the lower pool
                kerb_run(bm, (X(X_IN + KERB_W), z1), (X(xo - KERB_W), z1), -1.0, water_y(0) - 0.02, 7)
                if x_out(1, side) > xo:     # lower pool is wider: close its north side beyond the lip
                    kerb_run(bm, (X(xo), z1 + hk), (X(x_out(1, side)), z1 + hk), -1.0, kerb_y(1), 8,
                             water=(X(xo + 2), z1 + 4))
            else:
                kerb_run(bm, (X(X_IN), z1 - hk), (X(xo), z1 - hk), -1.0, ky, i * 10 + 4, water=wc)
    for n, (side, x0, x1, pi, z0, z1) in enumerate(SLABS):
        flag_slab(bm, side, x0, x1, z0, z1, POOLS[pi][4], seed=n * 11 + 3)
    for n, (side, x0, x1, z0, z1, top) in enumerate(SPRINGS):
        a, b = sx(side, x0, x1)
        U.slab_poly(bm, U.rough_rect(a, b, z0, z1, cut=1.6, jit=0.6, seed=70 + n), -1.0, top, chamfer=0.8,
                    mat=M_ROCK, rings=(1.5, 3.5))
        boulder(bm, ((a + b) / 2 + side * 3.5, z0 - 0.5), 2.4, top + 1.2, seed=80 + n)
    causeway(bm)
    return bm


def sheet(bm, quad, mat, thick=0.15):
    """Closed thin water slab from 4 top corners (lobby)."""
    top = [bm.verts.new(U.bl(q)) for q in quad]
    bot = [bm.verts.new(U.bl(Vector(q) - Vector((0, thick, 0)))) for q in quad]
    fs = [bm.faces.new(top), bm.faces.new(bot[::-1])]
    for i in range(4):
        fs.append(bm.faces.new((top[i], bot[i], bot[(i + 1) % 4], top[(i + 1) % 4])))
    for f in fs:
        f.material_index = mat
    return fs


def fall(bm, x0, x1, z, y_top, y_bot, out=0.8, mat=M_WATER, thick=0.25):
    """Curved fall ribbon from (z, y_top) bulging out to (z + out, y_bot)."""
    rows = []
    for k in range(5):
        t = k / 4
        y = y_top + (y_bot - y_top) * t
        zz = z + out * math.sin(t * math.pi / 2)
        rows.append(((x0, y, zz), (x1, y, zz)))
    vs = []
    for (l, r) in rows:
        vs.append([bm.verts.new(U.bl(l)), bm.verts.new(U.bl(r)),
                   bm.verts.new(U.bl((r[0], r[1], r[2] - thick))), bm.verts.new(U.bl((l[0], l[1], l[2] - thick)))])
    fs = []
    for A, B in zip(vs, vs[1:]):
        for i in range(4):
            fs.append(bm.faces.new((A[i], A[(i + 1) % 4], B[(i + 1) % 4], B[i])))
    fs += [bm.faces.new(vs[0][::-1]), bm.faces.new(vs[-1])]
    for f in fs:
        f.material_index = mat
    return fs


def rim_loop(bm, outer, inner, y, thick=0.06):
    """Closed flat ring (foam rim line) between two outlines with the same vertex count, at height y."""
    n = len(outer)
    ot = [bm.verts.new(U.bl((x, y, z))) for x, z in outer]
    it = [bm.verts.new(U.bl((x, y, z))) for x, z in inner]
    ob = [bm.verts.new(U.bl((x, y - thick, z))) for x, z in outer]
    ib = [bm.verts.new(U.bl((x, y - thick, z))) for x, z in inner]
    fs = []
    for k in range(n):
        k1 = (k + 1) % n
        fs += [bm.faces.new((ot[k], ot[k1], it[k1], it[k])), bm.faces.new((ob[k], ib[k], ib[k1], ob[k1])),
               bm.faces.new((ot[k], ob[k], ob[k1], ot[k1])), bm.faces.new((it[k], it[k1], ib[k1], ib[k]))]
    for f in fs:
        f.material_index = M_FOAM
    bmesh.ops.recalc_face_normals(bm, faces=fs)
    return fs


def build_water():
    bm = bmesh.new()
    for i, (z0, z1, _, _, top) in enumerate(POOLS):
        y = water_y(i)
        for side in (1, -1):
            a, b = sx(side, X_IN + KERB_W - 0.1, x_out(i, side) - KERB_W + 0.1)
            za = z0 + (KERB_W - 0.1 if i == 0 else 0.6)
            zb = z1 - (0.5 if i == 0 else KERB_W - 0.1)
            sheet(bm, [(a, y, za), (b, y, za), (b, y, zb), (a, y, zb)], M_WATER)
            if i == 0:
                c, d = sx(side, X_IN + KERB_W + 0.2, x_out(0, side) - KERB_W - 0.2)
                fall(bm, c, d, z1 + 0.62, y, water_y(1), out=0.9)
                sheet(bm, [(c, water_y(1) + 0.03, z1 + 1.3), (d, water_y(1) + 0.03, z1 + 1.3),
                           (d, water_y(1) + 0.03, z1 + 2.8), (c, water_y(1) + 0.03, z1 + 2.8)], M_FOAM, thick=0.05)
    for n, (side, x0, x1, pi, z0, z1) in enumerate(SLABS):    # lighter rim line round every stepping slab
        a, b = sx(side, x0, x1)
        rim_loop(bm, round_rect(a - RIM, b + RIM, z0 - RIM, z1 + RIM, 1.1 + RIM), round_rect(a, b, z0, z1, 1.1),
                 water_y(pi) + 0.04)
    for i, (z0, z1, _, _, top) in enumerate(POOLS):          # and along the kerbs' water faces
        for side in (1, -1):
            a, b = sx(side, X_IN + KERB_W - 0.1, x_out(i, side) - KERB_W + 0.1)
            a, b = (a + (KERB_ART - KERB_W), b - (KERB_ART - KERB_W))
            za = z0 + (KERB_ART - 0.1 if i == 0 else 0.6)
            zb = z1 - (0.5 if i == 0 else KERB_ART - 0.1)
            rim_loop(bm, [(a, za), (b, za), (b, zb), (a, zb)],
                     [(a + RIM, za + RIM), (b - RIM, za + RIM), (b - RIM, zb - RIM), (a + RIM, zb - RIM)], water_y(i) + 0.04)
    for side, x0, x1, z0, z1, top in SPRINGS:
        a, b = sx(side, x0 + 2.5, x1 - 2.5)
        fall(bm, a, b, z1 + 0.05, top - 0.3, water_y(0), out=1.4)
        sheet(bm, [(a, water_y(0) + 0.03, z1 + 1.3), (b, water_y(0) + 0.03, z1 + 1.3),
                   (b, water_y(0) + 0.03, z1 + 2.6), (a, water_y(0) + 0.03, z1 + 2.6)], M_FOAM, thick=0.05)
    return bm


def build():
    bm = build_main()
    U.clip_keep(bm, -0.999, keep_above=True)
    U.layers(bm)
    U.box_uv_rest(bm)
    U.tri_report(bm, "cascade")
    ob = C.obj_from_bm(NAME, bm, [], smooth=False)
    U.paint_family(ob, U.STONE, lambda p: p.material_index in (M_CAP, M_CAUSE), z0=-1.0, z1=4.0, ao=0.35)
    U.paint_family(ob, U.ROCK, lambda p: p.material_index == M_ROCK, z0=-1.5, z1=6.5, ao=0.4)
    U.paint_family(ob, FLOOR, lambda p: p.material_index == M_FLOOR, z0=-2.0, z1=2.0, ao=0.3)
    U.paint_family(ob, MOSS, lambda p: p.material_index == M_MOSS, z0=-1.0, z1=4.0, ao=0.2)
    U.tint_corners(ob, tint_stones(ob))
    stone = lambda p: p.material_index in (M_CAP, M_CAUSE)
    M.wear(ob, U.STONE[0], faces=stone)
    M.cavity(ob, faces=lambda p: p.material_index in (M_CAP, M_ROCK), amount=0.3)
    M.assign_map(ob, {M_CAP: "StoneFace", M_CAUSE: "StoneFace", M_ROCK: "Rock", M_FLOOR: "Rock", M_MOSS: "Moss"})
    wm = build_water()
    U.layers(wm)
    U.box_uv_rest(wm)
    U.tri_report(wm, "water")
    w = C.obj_from_bm(NAME + "_Water", wm, [], smooth=False)
    U.paint_family(w, WATER, lambda p: p.material_index == M_WATER, z0=-0.5, z1=5.5, ao=0.0)
    U.paint_family(w, FOAM, lambda p: p.material_index == M_FOAM, ao=0.0)
    for o in (ob, w):
        for nm in ("band", "uvok", "groove"):
            if nm in o.data.attributes:
                o.data.attributes.remove(o.data.attributes[nm])


def tint_stones(ob):
    """+-4% value per stone island so neighbouring slabs differ."""
    me = ob.data
    import bmesh as _b
    tmp = _b.new()
    tmp.from_mesh(me)
    tmp.verts.ensure_lookup_table()
    isl, k = {}, 0
    for v in tmp.verts:
        if v.index in isl:
            continue
        stack = [v]
        while stack:
            q = stack.pop()
            if q.index in isl:
                continue
            isl[q.index] = k
            stack += [e.other_vert(q) for e in q.link_edges]
        k += 1
    tmp.free()

    def fn(q, vi, c):
        f = 1.0 + 0.04 * math.sin(isl[vi] * 2.399)
        return c * f
    return fn


M.run(NAME, build, budget=5000,
      feature="South of the tree (+z = spawn side = Blender -Y); causeway along the lobby N-S axis.",
      pivot="tree centre on the plaza surface (lobby local 0,0,0), shared with L2_HR_RootHall_A/B/Trunk/Stair",
      sheet=((25, 30), (205, 30)))

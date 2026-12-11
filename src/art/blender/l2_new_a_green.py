"""Pass 11a (agent A): Sprout Garden green pieces -- L2_Hedge (+ _Short, _Leaf), L2_Planter, L2_Sprout, L2_Trampoline.
Every piece is authored in its collision part's local frame (Blender X = part X, Blender Z = part Y up, Blender -Y =
part Z), origin at the footprint centre, Z 0 = collision bottom, so the part's CFrame places it.
Sizes (lobby2-collision.json): Hedge 18.46 x 7 x 1.5 (x10) / 10.92 x 7 x 1.5 (x2, porch) / LeafWall 8.81 x 6 x 1.5
(x3, Sky Loop); LookoutPlanter 10 x 13.5 x 10 (bottom -5, the terrace top 2 = Z 7); Landmark_Sprout cylinder 30 x 3
(stem, Z 0 = lobby 8.5 = planter top) + SproutLeaf 16 x 3 x 9 at the stem top; BouncePad 10 x 1.4 x 10 (top -4.8,
bowl floor -5 = Z 1.2)."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector, Matrix
import common as C
import l2_stone_util as U
import l2_blossom as B
import l2_nature_util as N
import l2_new_a_util as A
import l2_mat as M
_FLOWER = (M.NAMES.index('Petal') + 1, M.NAMES.index('Peel') + 1)
from l2_new_a_util import (STONE, WOOD, ROPE, BRZ, POST, CREAM, LAV, LEAF, GRASS, PETAL, BUD, CTEAL, DEEP, STEM,
                           MOSS)

S = C.s


def lensleaf(bm, base, d, nrm, L, W, T, mat=LEAF, round_=False):
    """Closed leaf: outline (heel, shoulders[, rounded tip pair], tip) fanned to a top and a bottom apex. 4-point
    outline = 8 tris; round_ = 6-point rounded outline (12 tris)."""
    d, nrm = Vector(d).normalized(), Vector(nrm).normalized()
    s = nrm.cross(d).normalized()
    b = Vector(base)
    if round_:
        o = [(0, 0), (0.3, 0.46), (0.75, 0.4), (1.0, 0), (0.75, -0.4), (0.3, -0.46)]
    else:
        o = [(0, 0), (0.45, 0.5), (1.0, 0), (0.45, -0.5)]
    cup = lambda u, w: -nrm * T * 0.5 * abs(w) * 2          # edges curl back toward the surface
    pts = [b + d * L * u + s * W * w + cup(u, w) for u, w in o]
    mid = b + d * L * 0.45
    N.lens(bm, pts, mid + nrm * T * 0.6, mid - nrm * T * 0.4, mat)


# ---------------------------------------------------------------- hedge
def hedge(name, L, H, seed, flowers):
    def build():
        rng = random.Random(seed)
        bm = bmesh.new()
        hw = 0.5                                          # core half-thickness (collision half 0.75)
        sub = bmesh.new()
        bmesh.ops.create_cube(sub, size=1.0)
        bmesh.ops.scale(sub, vec=(S(L + 0.1), S(2 * hw), S(H - 0.35)), verts=sub.verts[:])
        bmesh.ops.translate(sub, vec=(0, 0, S((H - 0.35) / 2)), verts=sub.verts[:])
        bmesh.ops.bevel(sub, geom=sub.edges[:], offset=S(0.45), segments=2, profile=0.6, affect="EDGES",
                        clamp_overlap=True)
        for f in sub.faces:
            f.material_index = DEEP
        A.merge_keep(bm, sub)
        # overlapping rounded leaves, tips fanning around "down", staggered rows on both faces + a crown + the ends
        nx = max(4, int(round(L / 1.95)))
        step = (L - 0.6) / nx
        rows = max(3, int(round((H - 1.6) / 1.5)))
        lo = 2.05                                          # lowest leaf base: its tip stays above the ground
        for side in (-1, 1):
            for r in range(rows + 1):
                z = H - 0.45 - r * (H - 0.45 - lo) / rows
                for i in range(nx + (r % 2 == 0)):
                    x = -L / 2 + 0.3 + (i + (0.5 if r % 2 else 0.0)) * step + rng.uniform(-0.2, 0.2)
                    if abs(x) > L / 2 - 0.9:
                        continue
                    a = math.radians(rng.uniform(-50, 50) * (1 - 0.6 * (abs(x) > L / 2 - 2.2)))
                    tilt = rng.uniform(0.1, 0.2)
                    d = Vector((math.sin(a), side * tilt, -math.cos(a))).normalized()
                    nrm = Vector((0, side, 0.25)).normalized()
                    lensleaf(bm, (x, side * (hw - 0.02), z), d, nrm, rng.uniform(1.9, 2.2), rng.uniform(1.7, 2.0), 0.36,
                             round_=True)
        for i in range(nx + 1):                            # crown: leaves lying over the top, pointing outward
            x = -L / 2 + 0.3 + i * step + rng.uniform(-0.15, 0.15)
            if abs(x) > L / 2 - 0.1:
                continue
            for side in (-1, 1):
                d = Vector((rng.uniform(-0.4, 0.4), side * 0.8, -0.35)).normalized()
                lensleaf(bm, (x, side * 0.05, H - 0.1), d, Vector((0, side * 0.25, 1)), rng.uniform(1.0, 1.1),
                         rng.uniform(1.5, 1.8), 0.34, round_=True)
        for side in (-1, 1):                               # ends: a column of leaves wrapping each end
            for r in range(rows):
                z = H - 0.8 - r * (H - 0.8 - lo) / max(rows - 1, 1)
                for sx in (-1, 1):
                    d = Vector((sx * 0.15, side * 0.1, -1)).normalized()
                    lensleaf(bm, (sx * (L / 2 - 0.35), side * 0.3, z), d, Vector((sx, side * 0.6, 0.2)),
                             1.8, 1.5, 0.36, round_=True)
        # blossoms (the shared pass-9 blossom, front-only) on both long faces
        for side in (-1, 1):
            for k in range(flowers):
                x = -L / 2 + L * (k + 0.5) / flowers + rng.uniform(-0.6, 0.6)
                z = rng.uniform(H * 0.4, H * 0.8)
                B.blossom(bm, (x, side * 0.58, z), 1.6, (0, side, 0.25), rng.uniform(0, 6.28), PETAL, BUD, back=False)
        ob = C.obj_from_bm(name, bm, [], sharp=None)
        A.finish(ob, z={LEAF: dict(z0=-2.5, z1=H + 0.3, ao=0.3), DEEP: dict(z0=-4, z1=H + 3, ao=0.2)}, seed=seed)
        me = ob.data                          # leaf wall within 0.3 of the collision faces; blossoms within 0.6
        for p in me.polygons:
            lim = 0.75 + (0.65 if M.SPEC and me.attributes["l2mat"].data[p.index].value in _FLOWER else 0.33)
            for vi in p.vertices:
                x, y, z = me.vertices[vi].co / C.STUD
                assert abs(y) <= lim and z <= H + 0.15, (x, y, z)
    return build


def hedges():
    for nm, L, H, seed, fl, budget in (("L2_Hedge", 18.46, 7.0, 41, 5, 2000), ("L2_Hedge_Short", 10.92, 7.0, 42, 3, 2000),
                                       ("L2_Hedge_Leaf", 8.81, 6.0, 43, 2, 2000)):
        if A.want(nm[3:]):
            A.run(nm, hedge(nm, L, H, seed, fl), budget, feature="Long axis X; both long faces (+-Y) dressed alike.",
                  pivot=f"collision footprint centre, Z 0 = collision bottom (size {L} x {H} x 1.5)",
                  sheet=((25, 15), (205, 15)))


# ---------------------------------------------------------------- planter
def planter():
    NAME = "L2_Planter"
    HT, Z0 = 13.5, 6.5          # collision top; visible from the terrace top (Z 7) down to Z 6.5

    def build():
        rng = random.Random(51)
        bm = bmesh.new()
        h = 5.0
        for course, (z0, z1, mat, out) in enumerate(((Z0, 8.6, LAV, 0.3), (8.6, 12.6, STONE, 0.14))):
            for k in range(4):                        # four faces, blocks mitred at the corners
                cuts = [-h - out]
                x = -h - out + rng.uniform(3.2, 4.2) * (0.5 if (course + k) % 2 else 1.0)
                while x < h + out - 2.0:
                    cuts.append(x)
                    x += rng.uniform(3.4, 4.6)
                cuts.append(h + out)
                for a, b in zip(cuts, cuts[1:]):
                    pr = out + rng.uniform(-0.04, 0.06)
                    dep = 1.2
                    fa, fb = (a, -h - pr), (b, -h - pr)
                    ba = (a + (dep if a == cuts[0] else 0), -h - pr + dep)
                    bb = (b - (dep if b == cuts[-1] else 0), -h - pr + dep)
                    quad = [_rot(p, 90 * k) for p in (fa, fb, bb, ba)]
                    U.block(bm, [(p[0], p[1], z0 + 0.04) for p in quad], [(p[0], p[1], z1 - 0.04) for p in quad],
                            bevel=0.24, mat=mat, chips=1 if rng.random() < 0.3 else 0, rng=rng, chip=(0.25, 0.45))
        # cream coping: four long slabs, mitred, overhanging 0.3, top flush with the collision top
        for k in range(4):
            o, i_ = h + 0.3, h - 1.5
            quad = [_rot(p, 90 * k) for p in ((-o, -o), (o, -o), (i_, -i_), (-i_, -i_))]
            U.block(bm, [(p[0], p[1], 12.6) for p in quad], [(p[0], p[1], HT) for p in quad], bevel=0.3, seg=2,
                    mat=CREAM)
        # grass top flush with the rim: a pillowed sod with a scalloped lip lapping onto the coping
        g = h - 1.5
        sub = bmesh.new()
        n = 5
        grid = {}
        for i in range(n + 1):
            for j in range(n + 1):
                x, y = -g + 2 * g * i / n, -g + 2 * g * j / n
                edge = i in (0, n) or j in (0, n)
                z = HT - (0.06 if edge else rng.uniform(0.0, 0.08))
                grid[i, j] = sub.verts.new((S(x), S(y), S(z)))
        for i in range(n):
            for j in range(n):
                sub.faces.new((grid[i, j], grid[i + 1, j], grid[i + 1, j + 1], grid[i, j + 1]))
        bnd = [e for e in sub.edges if e.is_boundary]
        ext = bmesh.ops.extrude_edge_only(sub, edges=bnd)
        for v in [v for v in ext["geom"] if isinstance(v, bmesh.types.BMVert)]:
            v.co.z = S(HT - 1.2)
        bmesh.ops.holes_fill(sub, edges=[e for e in sub.edges if e.is_boundary], sides=0)
        for f in sub.faces:
            f.material_index = GRASS
        A.merge_keep(bm, sub)
        for k in range(4):                         # grass tongues lapping over the coping's inner edge
            for t_ in range(4):
                x = -g + 0.8 + t_ * (2 * g - 1.6) / 3 + rng.uniform(-0.2, 0.2)
                p = _rot((x, -g + 0.25), 90 * k)
                dvec = _rot((0, -1), 90 * k)
                lensleaf(bm, (p[0], p[1], HT - 0.02), (dvec[0], dvec[1], -0.08), (0, 0, 1), rng.uniform(0.9, 1.2),
                         rng.uniform(1.0, 1.3), 0.12, mat=GRASS)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        A.finish(ob, z={STONE: dict(z0=Z0 - 4, z1=HT + 2), LAV: dict(z0=Z0 - 1, z1=HT), CREAM: dict(z0=8, z1=HT + 4, ao=0.2),
                        GRASS: dict(z0=HT - 3, z1=HT + 0.6, ao=0.15)}, seed=51, foot=1.6)
        A.check_top(ob, -5, 5, -5, 5, HT, what="planter top")
    A.run(NAME, build, budget=2000, feature="Square; no front. Grass top = landing surface; the sprout stands at its centre.",
          pivot="collision footprint centre, Z 0 = collision bottom (lobby -5); mesh starts at Z 6.5 (terrace top Z 7)",
          sheet=((35, 25), (215, 25)))


def _rot(p, deg):
    a = math.radians(deg)
    return (p[0] * math.cos(a) - p[1] * math.sin(a), p[0] * math.sin(a) + p[1] * math.cos(a))


# ---------------------------------------------------------------- sprout
def sprout():
    NAME = "L2_Sprout"
    TOPZ = 30.0

    def build():
        rng = random.Random(61)
        bm = bmesh.new()
        # stem: a gently S-curved, tapering, twisted lathe with five spiral ribs and a flared foot
        prof = []
        nz = 22
        for i in range(nz + 1):
            u = i / nz
            z = -0.4 + (TOPZ + 0.6) * u
            r = 1.8 + 0.5 * (1 - u) ** 1.5 + 1.4 * max(0.0, 1 - u / 0.09) ** 2 - 0.2 * u
            if u > 0.93:
                r *= 1 + 0.9 * (u - 0.93) / 0.07          # swell into the leaf collar
            prof.append((r, z))
        seg = 15

        def warp(p, k, i):
            u = i / nz
            a = math.atan2(p.y, p.x)
            r = math.hypot(p.x, p.y) * (1 + 0.11 * math.cos(5 * (a - 2.4 * u * math.pi)))
            a2 = a + 0.0
            bend = Vector((S(0.55) * math.sin(u * math.pi * 1.2), S(0.3) * math.sin(u * math.pi), 0))
            return Vector((r * math.cos(a2), r * math.sin(a2), p.z)) + bend
        sub = bmesh.new()
        C.lathe(sub, [(S(r), S(z)) for r, z in prof], seg, warp=warp)
        cap = sub.verts.new((0, 0, S(TOPZ + 0.25)))
        top = [v for v in sub.verts if abs(v.co.z - S(TOPZ + 0.2)) < 1e-4]
        top.sort(key=lambda v: math.atan2(v.co.y, v.co.x))
        for j in range(len(top)):
            sub.faces.new((top[j], top[(j + 1) % len(top)], cap))
        bot = [v for v in sub.verts if abs(v.co.z - S(-0.4)) < 1e-4]
        bot.sort(key=lambda v: -math.atan2(v.co.y, v.co.x))
        sub.faces.new(bot)
        for f in sub.faces:
            f.material_index = STEM
        A.merge_keep(bm, sub)
        # twin leaves: thick veined blades along +-X, rising, then rolling down into tight curls
        for sg, yaw in ((1, 0.0), (-1, 180.0)):
            N.leaf(bm, Vector((sg * 0.6, 0.0, TOPZ - 1.4)), yaw + sg * 4, 15.5, 9.0, 1.6, pitch=0.95, bend=1.35,
                   curl=5.6, curl_frac=0.34, n=28, fold=0.14, roll=0.0, wprof=N.wprof_round, sec=8, mat=LEAF,
                   tipthick=0.55, round_tip=0.1, vein=0.5, dense=0.35)
            # a sheath leaflet wrapping the stem where the leaf springs
            N.leaf(bm, Vector((sg * 0.4, 0.0, TOPZ - 3.2)), yaw + 90 * sg, 2.6, 2.2, 0.5, pitch=1.25, bend=0.5,
                   n=5, wprof=N.wprof_round, sec=6, mat=STEM, tipthick=0.5)
        # the cream bud: five closed peel petals round a core, on green sepals
        zb = TOPZ + 0.1
        sub = bmesh.new()
        C.lathe(sub, [(0, S(zb)), (S(0.9), S(zb + 0.2)), (S(1.35), S(zb + 1.3)), (S(1.25), S(zb + 2.6)),
                      (S(0.7), S(zb + 3.7)), (S(0.2), S(zb + 4.25)), (0, S(zb + 4.35))], 10,
                warp=lambda p, k, i: Vector((p.x * (1 + 0.1 * math.cos(k * math.pi * 2 / 5 * 5 / 2)),
                                             p.y * (1 + 0.1 * math.cos(k * math.pi * 2 / 5 * 5 / 2)), p.z)))
        for f in sub.faces:
            f.material_index = BUD
        A.merge_keep(bm, sub)
        for k in range(5):                                   # petal ridges: five cream lobes hugging the bud
            a = 2 * math.pi * k / 5 + 0.3
            dvec = Vector((math.cos(a), math.sin(a), 0))
            pts = [Vector((0, 0, zb + 0.3)) + dvec * 1.1, Vector((0, 0, zb + 1.6)) + dvec * 1.45,
                   Vector((0, 0, zb + 2.9)) + dvec * 1.2, Vector((0, 0, zb + 3.9)) + dvec * 0.45]
            sub = bmesh.new()
            C.sweep(sub, [p * C.STUD for p in pts], [S(0.42), S(0.55), S(0.42), S(0.18)], sides=6, sx=1.0, sy=1.7)
            for f in sub.faces:
                f.material_index = BUD
            A.merge_keep(bm, sub)
        for k in range(4):                                   # green sepals cupping the bud's foot
            a = 2 * math.pi * k / 4 + 0.7
            N.leaf(bm, Vector((0.5 * math.cos(a), 0.5 * math.sin(a), zb - 0.3)), math.degrees(a), 2.3, 1.5, 0.45,
                   pitch=1.0, bend=0.3, curl=-0.6, n=4, wprof=N.wprof_round, sec=6, mat=STEM, tipthick=0.5)
        # root flare: four short root curls gripping the grass
        for k in range(4):
            a = 2 * math.pi * k / 4 + 0.4
            dvec = Vector((math.cos(a), math.sin(a), 0))
            N.root(bm, [Vector((0, 0, 1.4)) + dvec * 1.2, Vector((0, 0, 0.45)) + dvec * 2.3,
                        Vector((0, 0, 0.25)) + dvec * 3.0], 0.7, 0.22, 0.55, curl_turns=0.75, curl_n=6,
                   up=(0, 0, 1), sides=6, mat=STEM)
        ob = C.obj_from_bm(NAME, bm, [], sharp=None)
        A.finish(ob, z={STEM: dict(z0=-6, z1=TOPZ + 4, ao=0.2), LEAF: dict(z0=TOPZ - 9, z1=TOPZ + 7, ao=0.25),
                        BUD: dict(z0=TOPZ - 1, z1=TOPZ + 5, ao=0.15)}, seed=61)
    A.run(NAME, build, budget=4000, feature="Leaves span Blender X (yaw so X runs along the SproutLeaf block's 16-long axis).",
          pivot="stem foot centre = Landmark_Sprout cylinder bottom (lobby 8.5 = planter top)",
          sheet=((25, 12), (115, 20)))


# ---------------------------------------------------------------- trampoline
def trampoline():
    NAME = "L2_Trampoline"
    TOPZ, FLOOR = 1.4, 1.2        # pad collision top; bowl floor (lobby -5) in pad coordinates

    def build():
        rng = random.Random(71)
        bm = bmesh.new()
        seg = 24
        # teal canvas drum, flush with the pad top, closed underneath
        U.lathe(bm, [(0, TOPZ - 0.02), (4.7, TOPZ), (4.8, TOPZ - 0.12), (4.8, 0.5), (0, 0.5)], seg, mat=CTEAL, tag=True)
        # chunky timber ring (rounded section), top 0.12 above the pad top
        U.lathe(bm, [(4.72, 0.55), (4.62, 1.05), (4.75, TOPZ + 0.05), (5.15, TOPZ + 0.1), (5.6, TOPZ + 0.04),
                     (5.78, 1.0), (5.7, 0.55)], seg, mat=WOOD, closed=True, phase=math.pi / seg)
        # cream rope lacing: a loop through the canvas hem and round the ring's inner lip every 30 deg
        for k in range(12):
            a = 2 * math.pi * (k + 0.5) / 12
            cdir = Vector((math.cos(a), math.sin(a), 0))
            sdir = Vector((-math.sin(a), math.cos(a), 0))
            pts = [cdir * 4.25 + Vector((0, 0, TOPZ - 0.06)) + sdir * 0.22, cdir * 4.7 + Vector((0, 0, TOPZ - 0.04)),
                   cdir * 5.05 + Vector((0, 0, TOPZ - 0.03)), cdir * 5.15 + Vector((0, 0, 1.05)),
                   cdir * 4.7 + Vector((0, 0, 1.0)), cdir * 4.25 + Vector((0, 0, TOPZ - 0.06)) - sdir * 0.22]
            A.rope(bm, pts, 0.13, sides=4)
        # lavender kerb ring of eight blocks bedded in the bowl floor (a lip 0.15 above it), bronze corner cleats
        for k in range(8):
            a0, a1 = 360 * k / 8 + 1.2, 360 * (k + 1) / 8 - 1.2
            U.annular(bm, 5.75, 6.9, a0, a1, 0.6, FLOOR + 0.15, n=2, mat=LAV, bevel=0.2)
            am = math.radians(360 * k / 8)
            p = Vector((math.cos(am), math.sin(am), 0))
            U.box(bm, p.x * 5.95 - 0.28, p.x * 5.95 + 0.28, p.y * 5.95 - 0.28, p.y * 5.95 + 0.28, 0.9, TOPZ + 0.1,
                  bevel=0.1, mat=BRZ)
        ob = C.obj_from_bm(NAME, bm, [], sharp=40)
        A.finish(ob, z={WOOD: dict(z0=-1.5, z1=2.2), LAV: dict(z0=-0.5, z1=2.5), ROPE: dict(z0=0, z1=2.4, ao=0.1),
                        CTEAL: dict(z0=-1, z1=2.2, ao=0.1), BRZ: dict(z0=0, z1=2.2)}, seed=71)
        A.check_top(ob, -5, 5, -5, 5, TOPZ, what="bounce surface")
    A.run(NAME, build, budget=2000, feature="Round; no front.",
          pivot="collision footprint centre, Z 0 = BouncePad bottom (lobby -6.2); drum top Z 1.4 = pad top, bowl floor Z 1.2",
          sheet=((35, 30), (215, 30)))


if __name__ == "__main__":
    hedges()
    for nm, fn in (("Planter", planter), ("Sprout", sprout), ("Trampoline", trampoline)):
        if A.want(nm):
            fn()

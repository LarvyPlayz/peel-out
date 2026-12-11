"""Stone-family timber/stone gameplay dress (agent B2), sheets S05 / S10 / K5, material system v3 (l2_mat):
L2_BridgeSpan (+L2_BridgePost), L2_ChuteTrough (+__Water), L2_ChuteTrestle, L2_ChuteEnd, L2_ChuteHead, L2_CraneArm,
L2_MonkeyBarFrame (+L2_MonkeyBarRail).
Parts: __StoneFace (modelled stone, cream curls, modelled roof tiles), __Planks (horizontal timber), __Bark (vertical
posts), __Peel (rope), __Bronze (straps, bands, chain eye), __Water (Neon skywater bed).
Footprints (lobby2-collision.json, layout sign-off 2026-12-10): Kit.bridge deck 8 wide, top on the a->b line (2 thick);
IceChute width 10 (deck 2 thick, non-colliding walls at +-5.05..6.55); chute head annex x -66..-58, z -50..-34, roof 22,
parapets W (x -66..-65) + N (z -50..-49) 3.5 above the roof, slide mouth (-58, 22, -45); Kit.grapple crane: post base
(-42, 0, -30), ring (-36, 40, -22), RING_R 2.1 -> jib axis Y 44.5, post top 45.1, horizontal reach 10.0; monkey bars
x 25 / 32 / 39, Y 35.5 -> 34.5, z -1, Kit width 7 (lane 8), run-up (17, 26, 0.5), landing E2 roof (x 50..68, Y 24)."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, Matrix
import common as C
import l2_stone_util as U
import l2_mat as M
from l2_stone_rails import crescent_outline

STONE, WOOD, ROPE, BRZ, POST, CREAM, HSTONE, ROOF, LIP = range(9)
MATS = {STONE: "StoneFace", HSTONE: "StoneFace", CREAM: "StoneFace", ROOF: "StoneFace", LIP: "StoneFace",
        WOOD: "Planks", POST: "Bark", ROPE: "Peel", BRZ: "Bronze"}
ROPE_C = ("#F6DDB8", "#DDB78C", "#A88C9C")      # S05 rope: tan cream, darker than canvas
RAMP = {STONE: U.STUCCO, HSTONE: U.HONEY, WOOD: U.TIMBER, POST: U.TIMBER, ROPE: ROPE_C, BRZ: M.BRONZE,
        CREAM: M.CREAM_STONE, ROOF: ("#F58A6E", "#E0605A", "#9A4468"), LIP: ("#FFB09A", "#F58A6E", "#B85A70")}
DECK_W, SPAN_L = 8.0, 16.0
CHUTE_W = 10.0
CRANE_BASE, RING, RING_R = (-42.0, -30.0), (-36.0, -22.0), 2.1        # Lobby2.luau Kit.grapple(ringPos, YARD, L(-42, 0, -30))
CRANE_REACH = math.hypot(RING[0] - CRANE_BASE[0], RING[1] - CRANE_BASE[1])   # 10.0
CRANE_JIB_Z = 40 + RING_R + 2.4                                        # Kit.grapple armY 44.5
EYE_Z = CRANE_JIB_Z - 1.35                                             # chain eye centre (unchanged)
BAR_W, RAIL_X, RAIL_Z, BAY = 7.0, 3.5, 10.0, 7.0                       # Kit.monkeyBarRow width 7; rails at +-3.5


def finish(ob, z=None, seed=1, soft=(CREAM, ROPE), joints=(STONE, HSTONE), extra=None):
    """Paint every family present (ramp + optional per-family z range), tint, worn edges, joint cavity, soften, tags."""
    z = z or {}
    fams = {}
    for k, ramp in RAMP.items():
        if k in (extra or {}):
            ramp = extra[k]
        fams[k] = (*ramp[:3], dict(z[k] if k in z else {}))
    U.paint_families(ob, fams)
    U.tint(ob, 0.05, seed=seed)
    for k, ramp in RAMP.items():
        if k not in (ROPE, CREAM):
            M.wear(ob, ramp[0], faces=lambda p, k=k: p.material_index == k)
    # no wear on CREAM: crescents / scrolls are lofted without chamfers, so every side strip would read as a lit edge
    M.cavity(ob, faces=lambda p: p.material_index in joints)
    # flat crescent / roof faces stay flat (the pilot moon rule): only the quad rims and tubes are softened
    M.soften(ob, lambda p: p.material_index in soft and (p.material_index != CREAM or len(p.vertices) == 4))
    M.assign_map(ob, {k: v for k, v in MATS.items() if any(p.material_index == k for p in ob.data.polygons)})


def oct_post(bm, x, y, z0, z1, w0, w1=None, ch=0.28, mat=POST, rot=0.0):
    """Chamfered square timber post (octagonal section), centre (x, y), half-width w0 at z0 -> w1 at z1."""
    w1 = w0 if w1 is None else w1
    c, s_ = math.cos(rot), math.sin(rot)
    sec = lambda w: [(w, w - ch), (w - ch, w), (ch - w, w), (-w, w - ch), (-w, ch - w), (ch - w, -w), (w - ch, -w), (w, ch - w)]
    P = lambda w, z: [(x + u * c - v * s_, y + u * s_ + v * c, z) for u, v in sec(w)]
    U.loft(bm, [P(w0, z0), P(w1, z1)], bevel=0.1, sharp=50, mat=mat)


def band(bm, x, y, z0, z1, w, mat=BRZ):
    U.box(bm, x - w, x + w, y - w, y + w, z0, z1, bevel=0.06, mat=mat)


def rivet(bm, p, n, r=0.16):
    """Bronze dome rivet at p (studs) facing axis n = '+x'|'-x'|'+y'|'-y'."""
    def warp(q, k, i):
        a, b, h = q.x, q.y, q.z
        m = {"+x": (h, a, b), "-x": (-h, a, b), "+y": (a, h, b), "-y": (a, -h, b)}[n]
        return Vector(m) + Vector(p) * C.STUD
    U.lathe(bm, [(0, 0), (r, 0), (r * 0.75, r * 0.7), (0, r)], 5, mat=BRZ, warp=warp)


def scallop_roof(bm, L, half, zr, ze, rows=2, tiles=4, th=0.55, ext=0.9, ridge_x=True):
    """Gable roof of `rows` rows of big modelled scallop tongues per side (style: roofs < 14 wide), ridge along X
    (|x| <= L/2) at height zr over y = 0, eaves at y = +-half, height ze; lower rims in LIP. ridge_x=False: ridge along Y."""
    U._tag_layer(bm)              # layer first: adding it later reallocates the faces we stamp
    per = 4
    N = tiles * per
    S = C.STUD
    sw = (lambda v: v) if ridge_x else (lambda v: Vector((v.y, v.x, v.z)))

    def surf(u, v, s):
        return Vector((u * L / 2, s * half * v, ze + (zr - ze) * (1 - min(v, 1)) ** 1.35 + 0.35 * abs(u) ** 3 * v * v))
    for s in (-1, 1):
        for r in range(rows):
            v0, v1 = r / rows - (0.0 if r == 0 else 0.06), (r + 1) / rows
            dz = Vector((0, 0, (rows - 1 - r) * 0.3))
            e = ext / half * (1.0 if r == rows - 1 else 0.75)
            T, B = [], []
            for k in range(N + 1):
                u = k / N * 2 - 1
                q = (k / per + 0.5 * (r % 2)) % 1.0
                tg = math.sin(math.pi * q) ** 0.6
                bump = Vector((0, 0, 0.42 * math.sin(math.pi * q)))
                a = surf(u, v0, s) + dz + bump
                b = surf(u, v1 + e * tg, s) + dz + bump - Vector((0, 0, 0.38 * tg))
                T.append((bm.verts.new(sw(a) * S), bm.verts.new(sw(b) * S)))
                B.append((bm.verts.new(sw(a - Vector((0, 0, th))) * S), bm.verts.new(sw(b - Vector((0, 0, th))) * S)))
            fs, lip = [], []
            for k in range(N):
                (a0, b0), (a1, b1) = T[k], T[k + 1]
                (c0, d0), (c1, d1) = B[k], B[k + 1]
                fs += [bm.faces.new((a0, a1, b1, b0)), bm.faces.new((c0, d0, d1, c1)), bm.faces.new((a1, a0, c0, c1))]
                lip.append(bm.faces.new((b0, b1, d1, d0)))
            fs.append(bm.faces.new((T[0][0], T[0][1], B[0][1], B[0][0])))
            fs.append(bm.faces.new((T[N][0], B[N][0], B[N][1], T[N][1])))
            U.stamp(bm, fs, ROOF, U.new_tag())
            U.stamp(bm, lip, LIP, U.new_tag())
    return [sw(surf(u, 0, 1) + Vector((0, 0, 0.3 * (rows - 1) + 0.24))) for u in (-1, 1)]


# ---------------------------------------------------------------- bridge
def bridge_post(bm, x, y, out, z0=-1.6, foot=1.1, top=2.9, rng=None):
    """S05_r1 row 2 post: chamfered stone foot, Bark post, timber collar with a bronze band, cream crescent cap whose
    tips point `out` (+1 / -1 along Y, away from the span)."""
    U.box(bm, x - 1.15, x + 1.15, y - 1.15, y + 1.15, z0, z0 + foot, bevel=0.3, mat=STONE, chips=1, rng=rng)
    oct_post(bm, x, y, z0 + foot, top, 0.78, 0.72, ch=0.24)
    U.box(bm, x - 0.98, x + 0.98, y - 0.98, y + 0.98, top - 0.15, top + 0.45, bevel=0.15, mat=WOOD)
    band(bm, x, y, top - 0.55, top - 0.3, 0.8)
    crescent(bm, (x, y, top + 0.3), 0.78, 1.3, 90 * out)


def crescent(bm, base, scale, depth, yaw):
    """The balustrade's cream crescent moon (l2_stone_rails.moon) with a lighter outline for a 2k bridge."""
    poly = crescent_outline(n_out=9, n_in=4)
    lo = min(z for _, z in poly)
    c, s_ = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    bx, by, bz = base
    rings = [[(bx + x * scale * c - y * s_, by + x * scale * s_ + y * c, bz + (z - lo) * scale) for x, z in poly]
             for y in (-depth / 2, depth / 2)]
    U.loft(bm, rings, bevel=0.0, mat=CREAM)   # rounded by soften (2k bridge)


def rope(bm, pts, r, sides=6):
    sub = bmesh.new()
    C.sweep(sub, [p * C.STUD for p in pts], [C.s(r)] * len(pts), sides=sides)
    U.merge(bm, sub, ROPE, True)


def knot(bm, c, R, r=0.24, z_rot=0.0):
    """Rope wrapped twice round a post at c: two slightly tilted torus turns."""
    for k, tilt in enumerate((0.1,)):
        sub = bmesh.new()
        C.torus(sub, C.s(R), C.s(r * 1.25), seg=8, sides=4)
        bmesh.ops.transform(sub, matrix=C.trs((C.s(c[0]), C.s(c[1]), C.s(c[2])),
                                               rot=(math.pi / 2 + tilt, 0, z_rot + math.pi / 8)), verts=sub.verts[:])
        U.merge(bm, sub, ROPE, True)


def bridge_span():
    NAME = "L2_BridgeSpan"

    def build():
        rng = random.Random(3)
        bm = bmesh.new()
        # planks across the deck: widths 1.5..2.1, a slight yaw and roll each; tops within 0 .. -0.05 (collision deck top 0)
        ws = []
        while sum(ws) < SPAN_L - 2.1:
            ws.append(rng.uniform(1.5, 2.1))
        ws.append(SPAN_L - sum(ws))
        y = -SPAN_L / 2
        for w in ws:
            y0, y1 = y + 0.08, y + w - 0.08
            y += w
            a = math.radians(rng.uniform(-2.4, 2.4))
            ra, rb = rng.uniform(0, 0.05), rng.uniform(0, 0.05)
            hw = DECK_W / 2 + 0.3 + rng.uniform(-0.25, 0.25)
            ym = (y0 + y1) / 2
            sec = [(y0, -0.5), (y1, -0.5), (y1, -0.14 - rb), (y1 - 0.14, -rb), (y0 + 0.14, -ra), (y0, -0.14 - ra)]
            rings = [[(x * math.cos(a) - (yy - ym) * math.sin(a), ym + x * math.sin(a) + (yy - ym) * math.cos(a), z)
                      for yy, z in sec] for x in (-hw, hw)]
            U.loft(bm, rings, bevel=0.0, mat=WOOD)
        for sg in (-1, 1):                       # side stringers (just outside the 8-wide collision deck)
            U.box(bm, sg * 4.05 - 0.4, sg * 4.05 + 0.4, -SPAN_L / 2, SPAN_L / 2, -1.5, -0.5, bevel=0.18, mat=WOOD)
        yp = SPAN_L / 2 - 0.9
        for sg in (-1, 1):
            for sy in (-1, 1):
                bridge_post(bm, sg * 4.85, sy * yp, sy, rng=rng)
        za, sag = 2.25, 1.15                     # thick sagging rope rails, knotted round each post, four hangers each
        for sg in (-1, 1):
            x = sg * 4.85
            f = lambda t: Vector((x, -yp + 2 * yp * t, za - sag * 4 * t * (1 - t)))
            rope(bm, [f(i / 10) for i in range(11)], 0.36, sides=5)
            for sy in (-1, 1):
                knot(bm, (x, sy * yp, za + 0.05), 0.95)
            for t in (0.27, 0.5, 0.73):
                top = f(t)
                rope(bm, [top, Vector((x * 0.97, top.y, -0.45))], 0.16, sides=4)
                U.lathe(bm, [(0, -0.3), (0.36, 0.0), (0, 0.3)], 5, mat=ROPE,
                        warp=lambda p, k, i, top=top: p + top * C.STUD)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        finish(ob, z={WOOD: dict(z0=-2.2, z1=0.5), POST: dict(z0=-3, z1=3.2), STONE: dict(z0=-3, z1=4),
                      CREAM: dict(z0=-1.0, z1=10.0, ao=0.2), ROPE: dict(z0=-2, z1=4, ao=0.15), BRZ: dict(z0=-2, z1=4)},
               seed=5)
        zs = [v.co.z / C.STUD for v in ob.data.vertices if abs(v.co.x / C.STUD) < 4.6 and C.s(-0.3) < v.co.z < C.s(0.6)
              and abs(v.co.y / C.STUD) < yp - 1.3]
        assert max(zs) <= 0.001, f"plank top above the deck: {max(zs):.3f}"
    M.run(NAME, build, budget=2000, feature="Deck runs along Y; ropes on both sides; crescent tips point away from the span.",
          pivot="origin at the plank-top centre (Z 0 = collision deck top)", sheet=((35, 22), (215, 22)))


def bridge_post_only():
    NAME = "L2_BridgePost"

    def build():
        bm = bmesh.new()
        bridge_post(bm, 0, 0, 1, z0=0.0, foot=1.2, top=4.4, rng=random.Random(6))
        knot(bm, (0, 0, 3.1), 0.95)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        finish(ob, z={POST: dict(z0=-1, z1=4.8), STONE: dict(z0=-1.5, z1=5), CREAM: dict(z0=0.5, z1=11.5, ao=0.2),
                      ROPE: dict(z0=0, z1=6, ao=0.15), WOOD: dict(z0=0, z1=5.0)}, seed=6)
    M.run(NAME, build, budget=700, feature="Crescent tips point +Y.", pivot="origin at bottom centre",
          sheet=((35, 18), (215, 18)))


# ---------------------------------------------------------------- slide chute
def wall_block(bm, x_in, x_out, y0, y1, side, z0=-2.3, z1=1.5, end=0.22, mat=STONE):
    """Trough side-wall block (stone): rounded top section lofted along Y with chamfered ends."""
    w = x_out - x_in
    sec = [(0, z0), (w, z0), (w, z1 - 0.55), (w - 0.25, z1 - 0.12), (w * 0.5, z1), (0.25, z1 - 0.12), (0, z1 - 0.55)]
    X = lambda u: x_in + u if side > 0 else -(x_in + u)

    def ring(y, k):
        cx, cz = w / 2, (z0 + z1) / 2
        r = [(X(cx + (u - cx) * k), y, cz + (z - cz) * (1 if z == z0 else k)) for u, z in sec]
        return r if side > 0 else r[::-1]
    U.loft(bm, [ring(y0, 0.86), ring(y0 + end, 1.0), ring(y1 - end, 1.0), ring(y1, 0.86)], bevel=0.0, mat=mat)


def water_bed(gb, y0, y1, n_along, z_top=0.05, half=CHUTE_W / 2):
    """Neon skywater bed: 4 x n tiles (top z_top) over a darker joint slab (top z_top - 0.03) with a light centre line."""
    U.box(gb, -half, -0.15, y0, y1, -0.25, z_top - 0.03, bevel=0.0, tag=False)
    U.box(gb, -0.15, 0.15, y0, y1, -0.25, z_top - 0.01, bevel=0.0, tag=False)
    U.box(gb, 0.15, half, y0, y1, -0.25, z_top - 0.03, bevel=0.0, tag=False)
    L = (y1 - y0) / n_along
    for i in range(4):
        xa = -half + i * half / 2
        for j in range(n_along):
            U.box(gb, xa + 0.07 + (0.08 if i == 2 else 0), xa + half / 2 - 0.07 - (0.08 if i == 1 else 0),
                  y0 + j * L + 0.07, y0 + (j + 1) * L - 0.07, -0.2, z_top, bevel=0.0, tag=False)


def paint_water(water, z_top=0.05, seed=2):
    """Tiles aqua (+-6% per tile), joints deep water, the centre line foam (style.md §4 skywater)."""
    C.paint(water, "#7FF0E0", "#7FF0E0", "#7FF0E0", ao=0.0, warm=0, cool=0)
    me = water.data
    col = me.color_attributes[C.VC_ATTR]
    rng = random.Random(seed)
    for p in me.polygons:
        c = p.center / C.STUD
        if abs(c.x) < 0.16 and p.normal.z > 0.5:
            h = C._srgb("#E6FFF8")
        elif p.normal.z > 0.5 and c.z < z_top - 0.02:
            h = C._srgb("#2FB7C4")
        else:
            h = C._srgb("#7FF0E0") * rng.uniform(0.93, 1.05)
            if p.normal.z > 0.5 and abs(c.x) < CHUTE_W / 4:
                h = h.lerp(C._srgb("#B8FBF0"), 0.35)     # the two centre tile columns lighter
        for li in p.loop_indices:
            col.data[li].color = (min(h.x, 1), min(h.y, 1), min(h.z, 1), 1)
    U.drop_tags(water)


def chute_trough():
    NAME = "L2_ChuteTrough"

    def build():
        rng = random.Random(2)
        bm, wb = bmesh.new(), bmesh.new()
        xi, xo = CHUTE_W / 2 + 0.05, CHUTE_W / 2 + 1.55
        for sg in (-1, 1):                        # side walls: separate rounded stone blocks
            cuts = [-8.0]
            while cuts[-1] < 8.0 - 4.4:
                cuts.append(cuts[-1] + rng.uniform(3.4, 4.6))
            cuts[-1] = 8.0
            for k in range(len(cuts) - 1):
                wall_block(bm, xi, xo, cuts[k] + 0.07, cuts[k + 1] - 0.07, sg, z0=-2.3)
        # timber cradle under the deck: two cross bearers with bronze straps, two long stringers
        for y in (-4.6, 4.6):
            U.box(bm, -xo - 0.35, xo + 0.35, y - 0.75, y + 0.75, -3.55, -2.3, bevel=0.22, mat=WOOD)
            for sg in (-1, 1):
                U.box(bm, sg * (xo - 0.25) - 0.3, sg * (xo - 0.25) + 0.3, y - 0.85, y + 0.85, -3.65, -2.2, bevel=0.06,
                      mat=BRZ)
                rivet(bm, (sg * (xo - 0.25), y - 0.85, -2.9), "-y", 0.14)
        for x in (-3.4, 3.4):
            U.box(bm, x - 0.55, x + 0.55, -8.0, 8.0, -2.3, -2.05, bevel=0.08, mat=WOOD)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        water_bed(wb, -8.0, 8.0, 4)
        water = C.obj_from_bm(NAME + "_Water", wb, [], smooth=False)
        finish(ob, z={STONE: dict(z0=-7, z1=8), WOOD: dict(z0=-5, z1=-1.0), BRZ: dict(z0=-5, z1=-1.5)}, seed=7,
               soft=(STONE,))
        paint_water(water)
    M.run(NAME, build, budget=1600, feature="Flow runs along -Y; walls at X +-5.05..6.55; bed top Z 0.05 over the deck.",
          pivot="origin at the deck-top centre line (Z 0 = collision deck top); align Y with the ramp direction",
          sheet=((35, 25), (215, 25)))


def chute_trestle():
    NAME = "L2_ChuteTrestle"

    def build():
        rng = random.Random(8)
        bm = bmesh.new()
        H = 12.0
        for sg in (-1, 1):
            x = sg * 5.6
            U.box(bm, x - 1.25, x + 1.25, -1.25, 1.25, 0, 0.75, bevel=0.3, seg=2, mat=STONE, chips=1, rng=rng)   # stone feet
            U.box(bm, x - 1.0, x + 1.0, -1.0, 1.0, 0.75, 1.35, bevel=0.22, seg=2, mat=STONE)
            oct_post(bm, x, 0, 1.35, H - 1.3, 0.85, 0.66, ch=0.26)
            for z0 in (1.75, H - 2.35):                                          # bronze straps + rivets
                band(bm, x, 0, z0, z0 + 0.45, 0.9 - 0.15 * (z0 > 5))
                rivet(bm, (x, -0.92 + 0.15 * (z0 > 5), z0 + 0.22), "-y", 0.13)
            U.horn(bm, (sg * 7.0, 0, H - 0.65), (sg, 0, 0.1), (0, 0, 1), 0.85, turns=0.8, r0=0.62, r1=0.2,
                   sides=8, n=9, mat=WOOD, swell=0.1)
        U.box(bm, -7.2, 7.2, -0.8, 0.8, H - 1.3, H, bevel=0.25, mat=WOOD)                    # cap beam, top flat
        U.block(bm, [(-4.95, -0.42, 2.5), (-4.95, 0.42, 2.5), (-4.95, 0.42, 3.4), (-4.95, -0.42, 3.4)],
                [(4.95, -0.42, H - 2.3), (4.95, 0.42, H - 2.3), (4.95, 0.42, H - 1.3), (4.95, -0.42, H - 1.3)],
                bevel=0.15, mat=WOOD)                                                         # diagonal brace
        for x, z in ((-4.6, 3.2), (4.6, H - 1.75)):                                         # brace strap plates
            U.box(bm, x - 0.45, x + 0.45, -0.5, 0.5, z - 0.55, z + 0.55, bevel=0.05, mat=BRZ)
            rivet(bm, (x, -0.5, z), "-y", 0.13)
        for sg in (-1, 1):                                                                   # beam-to-post plates
            U.box(bm, sg * 5.6 - 0.55, sg * 5.6 + 0.55, -0.88, -0.8, H - 1.55, H - 0.25, bevel=0.03, mat=BRZ)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        finish(ob, z={POST: dict(z0=-1, z1=H), WOOD: dict(z0=4, z1=H + 0.5), STONE: dict(z0=-2, z1=7),
                      BRZ: dict(z0=-2, z1=H)}, seed=8)
    M.run(NAME, build, budget=1600, feature="Spans X (across the chute); cap-beam top flat at Z 12.",
          pivot="origin at bottom centre", sheet=((35, 18), (215, 18)))


def chute_end():
    """S05_r1 row 1 end: the two wall tops roll forward over the lip and down into ONE curled stone lip that runs across
    under the deck (a sill joining them), so the chute end reads as one piece. Nothing above the deck between the walls."""
    NAME = "L2_ChuteEnd"

    def build():
        bm = bmesh.new()
        xi, xo = CHUTE_W / 2 + 0.05, CHUTE_W / 2 + 1.55
        xm = (xi + xo) / 2
        for sg in (-1, 1):
            wall_block(bm, xi, xo, 0.0, 2.2, sg)
        U.box(bm, -xo, xo, -0.2, 2.2, -3.4, -2.05, bevel=0.35, seg=2, mat=STONE)                 # sill under the deck
        # ONE cream lip: a scroll rising off each wall front, rolled down the wall end and joined under the deck by the
        # sill roll (S05_r1 end piece: block + big forward curl)
        side = [Vector((xm - 1.6, -0.55, -2.75)), Vector((xm - 0.55, -0.5, -2.4)), Vector((xm, -0.45, -1.3)),
                Vector((xm, -0.4, 0.1)), Vector((xm, -0.25, 1.1))]
        curl = U.curl_path(side[-1], (0, 0.5, 1), (0, -1, 0), 1.7, turns=0.85, tighten=0.5, n=12)[1:]
        across = [Vector((xm - 1.6 - (2 * xm - 3.2) * t, -0.55, -2.75)) for t in (0.25, 0.5, 0.75)]
        mir = lambda q: Vector((-q.x, q.y, q.z))
        right = side + curl
        pts = [mir(q) for q in right[::-1]] + across[::-1] + right
        nc = len(curl)
        rr = [0.22 + (0.8 - 0.22) * (i / nc) ** 0.8 for i in range(nc)] + [0.8] * (len(pts) - 2 * nc)
        rr += rr[:nc][::-1]
        sub = bmesh.new()
        C.sweep(sub, [q * C.STUD for q in pts], [C.s(v) for v in rr], sides=10, sx=1.0, sy=1.15)
        U.merge(bm, sub, CREAM, True)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        finish(ob, z={STONE: dict(z0=-7, z1=8), CREAM: dict(z0=-6, z1=9, ao=0.2)}, seed=9, soft=(STONE, CREAM))
    M.run(NAME, build, budget=1600, feature="Lip rolls toward -Y (the flow / lip direction); nothing above the deck "
                                           "between the walls.",
          pivot="origin at the deck-top centre of the lip end (Z 0 = deck top); body extends +Y up the chute",
          sheet=((35, 20), (215, 20)))


def chute_head():
    """L2_ChuteHead (layout sign-off: the slide needs a visible start; no invisible walls): dress for the tower's chute
    annex. Local frame: X = lobby x + 58 (east), Y = -(lobby z + 45), Z = lobby y - 22, so the origin is the slide mouth
    top centre (-58, 22, -45). Annex roof X -8..0, Y -11..5. Covers parapet W (X -8..-7, Y -11..5) and N (X -7..0,
    Y 4..5), both to Z 3.5; S trough wall at Y -5.05..-6.55; Neon bed on the roof lane (Y -5..3.85) to the mouth; a
    curled-roof timber gateway over the slide mouth (posts outside the lane, lintel bottom Z 10.5 > a jump's head)."""
    NAME = "L2_ChuteHead"

    def build():
        rng = random.Random(14)
        bm, wb = bmesh.new(), bmesh.new()
        B = dict(bevel=0.35, seg=2, mat=STONE)
        # W wall over parapet W (X -8..-7): three blocks + coping, corner pier at the north end
        ys = [-11.2, -6.0 + rng.uniform(-0.8, 0.8), -0.6 + rng.uniform(-0.8, 0.8), 3.6]
        for a, b in zip(ys, ys[1:]):
            U.box(bm, -8.25, -6.75, a + 0.05, b - 0.05, -0.3, 3.3, wonk=0.05, rng=rng, **B)
        U.box(bm, -8.45, -6.6, -11.45, 3.6, 3.3, 3.95, bevel=0.25, seg=2, mat=STONE)
        # N wall over parapet N (X -7..0, Y 4..5)
        xs = [-6.75, -3.6 + rng.uniform(-0.6, 0.6), 0.25]
        for a, b in zip(xs, xs[1:]):
            U.box(bm, a + 0.05, b - 0.05, 3.85, 5.25, -0.3, 3.3, wonk=0.05, rng=rng, **B)
        U.box(bm, -6.6, 0.45, 3.75, 5.45, 3.3, 3.95, bevel=0.25, seg=2, mat=STONE)
        U.box(bm, -8.6, -6.4, 3.3, 5.6, -0.3, 4.6, bevel=0.4, seg=2, mat=HSTONE, chips=1, rng=rng)     # corner pier
        U.horn(bm, (-7.5, 4.45, 4.5), (-0.3, 0.3, 1), (0.6, -0.6, 0), 1.1, turns=0.8, r0=0.85, r1=0.22, sides=10, n=10,
               mat=CREAM, swell=0.15, tighten=0.45)
        # S trough wall (lane edge Y -5.05..-6.55) from the gateway to the mouth; it rolls on into the chute's walls
        wall_block(bm, 5.05, 6.55, -3.2, 0.3, -1, z0=-0.3, z1=1.5)
        # gateway: honey stone posts (outside the lane) on plinths, timber lintel, curled coral scallop roof
        for yc, (y0, y1) in ((4.55, (3.85, 5.6)), (-5.85, (-7.0, -5.1))):
            U.box(bm, -3.2, -0.5, y0 - 0.25, y1 + 0.25, -0.3, 1.1, **B)
            for z0, z1 in ((1.1, 4.2), (4.2, 7.3), (7.3, 10.4)):
                U.box(bm, -3.0, -0.7, y0, y1, z0 + 0.04, z1 - 0.04, wonk=0.05, rng=rng, bevel=0.35, seg=2, mat=HSTONE)
        U.box(bm, -3.15, -0.55, -7.3, 6.0, 10.4, 11.55, bevel=0.3, seg=2, mat=WOOD)                    # lintel
        for yb in (-6.0, 4.7):
            U.box(bm, -3.25, -0.45, yb - 0.25, yb + 0.25, 10.25, 11.7, bevel=0.05, mat=BRZ)
        U.box(bm, -2.5, -1.2, -7.8, 6.5, 11.55, 12.2, bevel=0.2, mat=WOOD)                            # ridge purlin
        sub = bmesh.new()
        ends = scallop_roof(sub, 15.2, 3.4, 14.6, 11.8, rows=2, tiles=3, th=0.75, ext=1.35, ridge_x=False)
        bmesh.ops.translate(sub, vec=(C.s(-1.85), C.s(-0.65), 0), verts=sub.verts[:])
        me = bpy.data.meshes.new("_roof")
        sub.to_mesh(me)
        sub.free()
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
        for e in ends:                                                                                # ridge curls
            p = e + Vector((-1.85, -0.65, -0.1))
            sy = 1 if p.y > 0 else -1
            U.horn(bm, tuple(p), (0, sy, 0.55), (0, 0, 1), 1.6, turns=0.78, r0=0.8, r1=0.24, sides=10, n=11,
                   mat=CREAM, swell=0.25, tighten=0.45)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        water_bed(wb, -3.2, 3.85, 2, half=4.95)
        bmesh.ops.rotate(wb, verts=wb.verts[:], cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, "Z"))
        bmesh.ops.translate(wb, vec=(C.s(-1.6), C.s(-0.6), 0), verts=wb.verts[:])
        water = C.obj_from_bm(NAME + "_Water", wb, [], smooth=False)
        finish(ob, z={STONE: dict(z0=-6, z1=10), HSTONE: dict(z0=-4, z1=11), WOOD: dict(z0=6, z1=13),
                      BRZ: dict(z0=6, z1=13), CREAM: dict(z0=6, z1=26, ao=0.2), ROOF: dict(z0=9, z1=15.5, ao=0.25),
                      LIP: dict(z0=9, z1=15.5, ao=0.2)}, seed=14)
        paint_water(water)
    M.run(NAME, build, budget=5000,
          feature="Slide mouth at the origin, chute leaves toward +X; walls cover parapets W (X -8..-7) and N (Y 4..5).",
          pivot="origin = slide mouth top centre: place at lobby (-58, 22, -45), yaw 0", sheet=((215, 22), (125, 22)))


# ---------------------------------------------------------------- crane
def crane_arm():
    NAME = "L2_CraneArm"

    def build():
        rng = random.Random(10)
        bm = bmesh.new()
        top = CRANE_JIB_Z + 0.6                      # Kit post top 45.1
        jz0, jz1 = EYE_Z + 0.55, EYE_Z + 2.65        # jib 2.1 thick, belly just over the chain eye
        U.box(bm, -2.9, 2.9, -2.9, 2.9, 0, 1.2, bevel=0.4, seg=2, mat=STONE, chips=1, rng=rng)       # stone foot
        U.box(bm, -2.3, 2.3, -2.3, 2.3, 1.2, 2.4, bevel=0.35, seg=2, mat=STONE, chips=1, rng=rng)
        oct_post(bm, 0, 0, 2.4, jz0, 1.4, 1.15, ch=0.4)                                              # stout post
        for z in (3.0, 12.0, 21.0, 30.0, jz0 - 3.2):                                                 # bronze bands
            w = 1.4 - 0.25 * (z - 2.4) / (jz0 - 2.4) + 0.1
            band(bm, 0, 0, z, z + 0.7, w)
            rivet(bm, (0, -w, z + 0.35), "-y", 0.15)
        U.box(bm, -1.6, 1.6, -1.6, 1.6, jz0 - 1.4, top + 1.0, bevel=0.3, seg=2, mat=POST)          # post head
        U.box(bm, -1.85, 1.85, -1.85, 1.85, top + 1.0, top + 1.5, bevel=0.2, mat=BRZ)               # head cap
        U.box(bm, -2.0, CRANE_REACH + 1.3, -1.0, 1.0, jz0, jz1, bevel=0.35, seg=2, mat=WOOD)       # thick jib
        U.horn(bm, (CRANE_REACH + 1.1, 0, jz1 - 0.7), (1, 0, 0.4), (0, 0, 1), 2.1, turns=0.82, r0=1.05, r1=0.28,
               sides=10, n=12, mat=WOOD, swell=0.12, tighten=0.5)
        U.horn(bm, (-1.8, 0, jz1 - 0.6), (-1, 0, 0.35), (0, 0, 1), 1.2, turns=0.8, r0=0.85, r1=0.24,
               sides=10, n=10, mat=WOOD, swell=0.12)
        U.block(bm, [(1.0, -0.6, jz0 - 8.0), (1.0, 0.6, jz0 - 8.0), (1.0, 0.6, jz0 - 6.6), (1.0, -0.6, jz0 - 6.6)],
                [(6.2, -0.6, jz0 - 0.1), (6.2, 0.6, jz0 - 0.1), (6.2, 0.6, jz0 + 0.4), (6.2, -0.6, jz0 + 0.4)],
                bevel=0.2, mat=WOOD)                                                                 # diagonal brace
        for x, z in ((1.6, jz0 - 7.0), (5.6, jz0 - 0.4)):
            U.box(bm, x - 0.55, x + 0.55, -0.72, 0.72, z - 0.5, z + 0.5, bevel=0.05, mat=BRZ)
        U.box(bm, -1.75, 1.75, -1.08, -1.0, jz0 - 1.2, jz1 + 0.2, bevel=0.03, mat=BRZ)              # strap plate
        for rx, rz in ((-1.0, jz0 - 0.7), (1.0, jz0 - 0.7), (-1.0, jz1 - 0.3), (1.0, jz1 - 0.3)):
            rivet(bm, (rx, -1.08, rz), "-y", 0.15)
        U.box(bm, CRANE_REACH - 0.75, CRANE_REACH + 0.75, -1.12, 1.12, jz0 - 0.15, jz1 + 0.15, bevel=0.1, mat=BRZ)
        sub = bmesh.new()                                                                            # chain eye
        C.torus(sub, C.s(0.42), C.s(0.15), seg=10, sides=5)
        bmesh.ops.transform(sub, matrix=C.trs((C.s(CRANE_REACH), 0, C.s(EYE_Z)), rot=(0, 0, math.pi / 2)), verts=sub.verts[:])
        U.merge(bm, sub, BRZ, True)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        finish(ob, z={STONE: dict(z0=-3, z1=8), POST: dict(z0=-14, z1=top + 2), WOOD: dict(z0=jz0 - 12, z1=jz1 + 2),
                      BRZ: dict(z0=-10, z1=top + 2, ao=0.15)}, seed=10)
    M.run(NAME, build, budget=2000,
          feature=f"Jib points +X; chain eye at X {CRANE_REACH:.2f}, Z {EYE_Z:.2f} (yaw so +X faces the ring).",
          pivot=f"origin at the post base centre: lobby {CRANE_BASE[0], 0, CRANE_BASE[1]}, +X toward the ring {RING}",
          sheet=((30, 10), (210, 10)))


# ---------------------------------------------------------------- monkey bars
def monkey_frame():
    """L2_MonkeyBarFrame (S05_r1 row 4): two stout Bark posts on stone feet outside the 8-wide lane (post faces at
    |x| >= 4.0), a timber cross beam at the rail line (rail axis Z 10, rails leave the beam faces toward +-Y at x +-3.5),
    short knee braces above head height, bronze bands and bolt plates, a curled cream cap on each post."""
    NAME = "L2_MonkeyBarFrame"

    def build():
        rng = random.Random(21)
        bm = bmesh.new()
        px = 5.45                        # feet inner face 4.1: outside the 8-wide lane
        for sg in (-1, 1):
            x = sg * px
            U.box(bm, x - 1.35, x + 1.35, -1.35, 1.35, 0, 0.7, bevel=0.3, mat=STONE, chips=1, rng=rng)
            U.box(bm, x - 1.1, x + 1.1, -1.1, 1.1, 0.7, 1.25, bevel=0.22, mat=STONE)
            oct_post(bm, x, 0, 1.25, 11.3, 0.85, 0.78, ch=0.26)
            for z in (2.0, 8.35):
                band(bm, x, 0, z, z + 0.45, 0.93)
            U.box(bm, x - 1.05, x + 1.05, -1.05, 1.05, 11.3, 11.85, bevel=0.2, seg=2, mat=CREAM)   # cream cap
            crescent(bm, (x, 0, 11.75), 1.0, 1.5, 0 if sg > 0 else 180)          # cream C, tips outward
            U.block(bm, [(sg * 4.6, -0.32, 7.9), (sg * 4.6, 0.32, 7.9), (sg * 4.6, 0.32, 8.65), (sg * 4.6, -0.32, 8.65)],
                    [(sg * 2.75, -0.32, RAIL_Z - 0.9), (sg * 2.75, 0.32, RAIL_Z - 0.9), (sg * 2.75, 0.32, RAIL_Z - 0.4),
                     (sg * 2.75, -0.32, RAIL_Z - 0.4)], bevel=0.1, mat=WOOD)                         # knee brace
            for sy in (-1, 1):                                                                       # bolt plates
                U.box(bm, x - 0.75, x + 0.75, sy * 0.86 - 0.05, sy * 0.86 + 0.05, RAIL_Z - 0.9, RAIL_Z + 0.9,
                      bevel=0.02, mat=BRZ)
                rivet(bm, (x, sy * 0.91, RAIL_Z), "+y" if sy > 0 else "-y", 0.15)
        U.box(bm, -6.9, 6.9, -0.8, 0.8, RAIL_Z - 0.6, RAIL_Z + 0.6, bevel=0.25, seg=2, mat=WOOD)          # cross beam
        for sg in (-1, 1):                                                                           # beam end curls
            U.horn(bm, (sg * 6.8, 0, RAIL_Z + 0.1), (sg, 0, 0.25), (0, 0, 1), 0.6, turns=0.75, r0=0.5, r1=0.18,
                   sides=8, n=8, mat=WOOD, swell=0.1)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        finish(ob, z={STONE: dict(z0=-2, z1=7), POST: dict(z0=-2, z1=11), WOOD: dict(z0=6, z1=11.5),
                      BRZ: dict(z0=0, z1=12), CREAM: dict(z0=6, z1=20, ao=0.2)}, seed=21)
        for v in ob.data.vertices:   # posts, feet, braces: nothing inside the 8-wide lane below the beam
            x, y, z = v.co / C.STUD
            assert abs(x) >= 2.7 or z >= RAIL_Z - 0.65, f"frame in the lane at {x:.2f},{z:.2f}"
            if z < 8.0:
                assert abs(x) >= 3.95, f"post/foot in the lane at {x:.2f},{z:.2f}"
    M.run(NAME, build, budget=2000,
          feature=f"Frame plane XZ, lane along Y between the posts (|x| < 4); rail axes at x +-{RAIL_X}, Z {RAIL_Z} on "
                  "both beam faces.",
          pivot="origin at the bottom centre between the feet", sheet=((35, 15), (215, 15)))


def monkey_rail():
    NAME = "L2_MonkeyBarRail"

    def build():
        bm = bmesh.new()
        sec = lambda w, ch: [(w, w - ch), (w - ch, w), (ch - w, w), (-w, w - ch), (-w, ch - w), (ch - w, -w), (w - ch, -w), (w, ch - w)]
        U.loft(bm, [[(u, y, v) for u, v in sec(0.4, 0.13)] for y in (0.0, BAY)], bevel=0.0, mat=WOOD)
        U.loft(bm, [[(u, y, v) for u, v in sec(0.52, 0.15)] for y in (BAY - 0.45, BAY)], bevel=0.0, mat=BRZ)   # collar
        ob = C.obj_from_bm(NAME, bm, [], sharp=50)
        finish(ob, z={WOOD: dict(z0=-1, z1=0.6, ao=0.1), BRZ: dict(z0=-1, z1=0.6, ao=0.1)}, seed=22)
    M.run(NAME, build, budget=200, feature=f"One {BAY:.0f}-stud bay along +Y; bronze collar at the +Y end covers the joint.",
          pivot="origin on the rail axis at the -Y end (Kit BarRail line)", sheet=((35, 25), (215, 25)), char=True)


if __name__ == "__main__":
    only = os.environ.get("L2_ONLY", "")
    for nm, fn in (("BridgeSpan", bridge_span), ("BridgePost", bridge_post_only), ("ChuteTrough", chute_trough),
                   ("ChuteTrestle", chute_trestle), ("ChuteEnd", chute_end), ("ChuteHead", chute_head),
                   ("CraneArm", crane_arm), ("MonkeyBarFrame", monkey_frame), ("MonkeyBarRail", monkey_rail)):
        if not only or only in nm:
            fn()

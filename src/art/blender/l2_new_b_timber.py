"""Pass 11b (agent B): timber-family helpers for the masts, deck kit and rest platform (stone/timber kit language:
l2_stone_util loft/box/horn + l2_stone_timber oct_post/band). Material indices + v3 finish shared by those scripts."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, Matrix
import common as C
import l2_mat as M
import l2_stone_util as SU
import l2_stone_timber as T

STONE, WOOD, ROPE, BRZ, POST, CREAM, HSTONE, CCOR, CTEAL = range(9)
MATS = {STONE: "StoneFace", HSTONE: "StoneFace", WOOD: "Planks", POST: "Bark", ROPE: "Peel", CREAM: "Peel",
        BRZ: "Bronze", CCOR: "CanvasCoral", CTEAL: "CanvasTeal"}
RAMP = {STONE: SU.STUCCO, HSTONE: SU.HONEY, WOOD: SU.TIMBER, POST: SU.TIMBER, ROPE: T.ROPE_C, BRZ: M.BRONZE,
        CREAM: SU.PEEL, CCOR: M.NEUTRAL, CTEAL: M.NEUTRAL}
S = C.s


def finish(ob, H, seed=1, glow=None, zr=None):
    """Paint every family (pinned ramps: the mast stays warm to the top), tint, wear, joint cavity, soften, tags."""
    z = {STONE: (-0.5, 3.0), HSTONE: (-0.5, 3.0), POST: (-H * 0.35, H + 2), WOOD: (-H * 0.3, H + 2), BRZ: (-H * 0.3, H + 3),
         CREAM: (H - 4, H + 6), ROPE: (H * 0.3, H + 4), CCOR: (H * 0.2, H + 6), CTEAL: (H * 0.2, H + 6)}
    z.update(zr or {})
    fams = {k: (*RAMP[k][:3], dict(z0=z[k][0], z1=z[k][1], ao=0.2)) for k in RAMP}
    SU.paint_families(ob, fams)
    SU.tint(ob, 0.05, seed=seed)
    for k in (STONE, HSTONE, WOOD, POST, BRZ):
        M.wear(ob, RAMP[k][0], faces=lambda p, k=k: p.material_index == k)
    M.cavity(ob, faces=lambda p: p.material_index in (STONE, HSTONE))
    M.foot_stain(ob, height=1.6, amount=0.3, faces=lambda p: p.material_index in (STONE, HSTONE))
    M.soften(ob, lambda p: p.material_index in (CREAM, ROPE, CCOR, CTEAL))
    M.assign_map(ob, {k: v for k, v in MATS.items() if any(p.material_index == k for p in ob.data.polygons)})
    if glow is not None:
        C.paint(glow, *M.POD_GLASS, ao=0.0, warm=0, cool=0)
        SU.drop_tags(glow)


def frame(a, b, up=(0, 0, 1)):
    a, b = Vector(a), Vector(b)
    t = (b - a).normalized()
    u = Vector(up)
    if abs(u.dot(t)) > 0.95:
        u = Vector((1, 0, 0))
    u = (u - t * u.dot(t)).normalized()
    return t, u, t.cross(u)


def bar(bm, a, b, w, h=None, mat=WOOD, bevel=0.12, up=(0, 0, 1), k=1.0):
    """Chamfered square-section beam a -> b (studs), w x h, far end scaled k."""
    h = h or w
    t, u, r = frame(a, b, up)
    ring = lambda c, s: [tuple(Vector(c) + (r * x + u * y) * s) for x, y in ((w / 2, h / 2), (-w / 2, h / 2), (-w / 2, -h / 2), (w / 2, -h / 2))]
    SU.loft(bm, [ring(a, 1.0), ring(b, k)], bevel=bevel, mat=mat, sharp=50)


def ribbon(bm, pts, widths, th, mat, up=(0, 0, 1)):
    """Flat ribbon (pennant, kite tail) along pts: width across `up`, thickness th; closed, ends capped."""
    rings = []
    for i, p in enumerate(pts):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
        t, u, r = frame(a, b, up)
        p = Vector(p)
        w = widths[i] / 2
        rings.append([tuple(p + u * w + r * th / 2), tuple(p - u * w + r * th / 2), tuple(p - u * w - r * th / 2),
                      tuple(p + u * w - r * th / 2)])
    SU.loft(bm, rings, bevel=0.0, mat=mat)


def tube(bm, pts, radii, mat, sides=6):
    sub = bmesh.new()
    C.sweep(sub, [Vector(p) * C.STUD for p in pts], [S(r) for r in radii], sides=sides)
    SU.merge(bm, sub, mat, True)


def plinth(bm, rng, w=3.6, h=1.3):
    """Low two-tier stone foot (too small and low to read as a step-up: the mast is never touched)."""
    SU.box(bm, -w / 2, w / 2, -w / 2, w / 2, 0, h * 0.55, bevel=0.32, seg=2, mat=STONE, chips=1, rng=rng)
    SU.box(bm, -w / 2 + 0.45, w / 2 - 0.45, -w / 2 + 0.45, w / 2 - 0.45, h * 0.55, h, bevel=0.25, mat=HSTONE, chips=1, rng=rng)


def lantern(bm, gb, top, r=1.0, h=2.0):
    """Compact bronze-capped lantern pod hanging from `top` (studs): flared cap, ribbed glass (into gb), drop finial."""
    x, y, z = top
    off = lambda p, k, i: p + Vector((S(x), S(y), 0))
    zc = z - 0.2
    SU.lathe(bm, [(0, zc + 0.3), (0.3, zc + 0.26), (r * 1.05, zc - 0.45), (r * 0.85, zc - 0.66), (0, zc - 0.58)], 6, mat=BRZ,
             phase=math.pi / 6, warp=off)
    pc = zc - 0.5 - 0.5 * h
    SU.pod_shell(gb, (x, y, pc), r, h, seg=6, tag=False)
    bot = pc - 0.5 * h
    SU.lathe(bm, [(0, bot + 0.3), (0.5 * r, bot + 0.12), (0.22, bot - 0.45), (0, bot - 0.6)], 6, mat=BRZ,
             phase=math.pi / 6, warp=off)


def bands(bm, H, zs, w0, w1, x=0.0, y=0.0):
    for z in zs:
        w = w0 + (w1 - w0) * z / H + 0.12
        T.band(bm, x, y, z, z + 0.5, w)


def kite(bm, c, d, h=3.6, w=2.8, mats=(CCOR, CTEAL), tail_len=6.0, seed=0):
    """Diamond kite centred near c, its face toward d (studs, horizontal), canvas halves + spars + ribbon tail.
    Returns the bridle point (where its line ties on)."""
    rng = random.Random(seed)
    c, d = Vector(c), Vector(d).normalized()
    r = Vector((0, 0, 1)).cross(d).normalized()
    up = Vector((0, 0, 1))
    tilt = Matrix.Rotation(math.radians(rng.uniform(-14, 14)), 3, d)
    up, r = tilt @ up, tilt @ r
    top, bot = c + up * h * 0.62, c - up * h * 0.38
    L, R = c - r * w / 2 + up * h * 0.12, c + r * w / 2 + up * h * 0.12
    for (p, q), m in (((L, top), mats[0]), ((top, R), mats[1]), ((R, bot), mats[0]), ((bot, L), mats[1])):
        ring = lambda o: [tuple(c + d * o), tuple(p + d * o), tuple(q + d * o)]
        SU.loft(bm, [ring(-0.14), ring(0.14)], bevel=0.0, mat=m)
    bar(bm, bot + up * 0.15 - d * 0.25, top - up * 0.15 - d * 0.25, 0.32, mat=WOOD, bevel=0.0)
    bar(bm, L + r * 0.15 - d * 0.25, R - r * 0.15 - d * 0.25, 0.32, mat=WOOD, bevel=0.0)
    pts = [bot - up * 0.2 + Vector((0, 0, -tail_len * i / 5)) + r * math.sin(i * 1.4) * 0.7 for i in range(6)]
    ribbon(bm, pts, [0.5, 0.46, 0.4, 0.34, 0.26, 0.16], 0.12, mats[0] if seed % 2 else mats[1], up=r)
    for i in (2, 4):     # cloth bows on the tail
        for sx in (-1, 1):
            q = Vector(pts[i])
            SU.loft(bm, [[tuple(q - d * 0.08), tuple(q + r * sx * 0.9 + up * 0.35 - d * 0.08), tuple(q + r * sx * 0.9 - up * 0.35 - d * 0.08)],
                         [tuple(q + d * 0.08), tuple(q + r * sx * 0.9 + up * 0.35 + d * 0.08), tuple(q + r * sx * 0.9 - up * 0.35 + d * 0.08)]],
                    bevel=0.0, mat=mats[1] if sx > 0 else mats[0])
    return c + up * h * 0.1 - d * 0.6



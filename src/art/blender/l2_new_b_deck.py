"""Plank deck kit + rest platform (S18 pier / S19 dock and rest platform; timber family: Planks, Bark, Bronze, stone feet).
Slots (lobby2-collision.json): PierDeck 12 x 2 x 54 (KitePier, flat), Boardwalk 10 x 2 x 32.97 (LanternWharf, 8.6 deg
slope), WharfDock 16 x 2 x 26 (LanternWharf, flat), RestPlatform 12 x 2 x 12 (x3, mid-bridge).
  L2_DeckStraight      12 x 9 bay: plank slab (top flush with the collision top), three stringers, one trestle bent
                       (cap beam, two Bark legs with bronze straps, X brace, lavender stone feet 6 below the deck).
  L2_DeckStraight_W10  10 x 8.2425 bay (Boardwalk: 4 bays along its slope; legs lean with it).
  L2_DeckStraight_W16  16 x 8.667 bay (WharfDock: 3 bays), three legs.
  L2_DeckEdgeBeam      9-long fascia beam on the deck edge (outside the walk), bronze straps + pegs; top flush.
  L2_DeckRail          9-long timber rail: two posts (4.5 apart), rounded narrow top rail 3.5 above the deck, mid rail.
  L2_DeckRailEnd       the last post of a rail run, cream crescent finial.
  L2_RestPlatform      12 x 12 plank platform on two bents, fascia all round, rails on the open +-X sides (the bridges
                       land on +-Y), one lantern post on the +X/+Y corner (glass __Glow).
Pivots: deck bays and the platform at the collision footprint centre, Z 0 = collision bottom (deck top Z 2); trestles
hang below Z 0. EdgeBeam: X 0 = the deck edge (beam outside, +X), Z 0 = collision bottom. Rail / RailEnd: rail-line
centre (1.5-wide rail footprint just outside the deck edge), Z 0 = deck top. L2_ONLY=<name suffix> builds one."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, Matrix
import common as C
import l2_mat as M
import l2_stone_util as SU
import l2_stone_timber as T
import l2_new_b_util as NB
from l2_new_b_timber import *

ZR = {WOOD: (-7, 3.5), POST: (-7.5, 2.5), STONE: (-7, -3.5), BRZ: (-7, 4), CREAM: (1, 8), HSTONE: (-7, -3.5)}
ZR_RAIL = {WOOD: (-2.5, 4.5), POST: (-3, 4.2), BRZ: (-2, 5), CREAM: (2, 6.5)}


def band(bm, x, y, z0, z1, w):
    """Bronze strap round a post: plain box (the T.band bevel costs 32 tris per strap)."""
    SU.box(bm, x - w, x + w, y - w, y + w, z0, z1, bevel=0.0, mat=BRZ)


def post(bm, x, y, z0, z1, w0, w1, ch=0.18):
    """Chamfered Bark post (octagon section, no extra bevel: 28 tris)."""
    sec = lambda w: [(w, w - ch), (w - ch, w), (ch - w, w), (-w, w - ch), (-w, ch - w), (ch - w, -w), (w - ch, -w), (w, ch - w)]
    SU.loft(bm, [[(x + u, y + v, z0) for u, v in sec(w0)], [(x + u, y + v, z1) for u, v in sec(w1)]], bevel=0.0, mat=POST)


def slab(bm, x0, x1, y0, y1, top=2.0):
    SU.box(bm, x0, x1, y0, y1, top - 1.0, top, bevel=0.14, mat=WOOD)


def bent(bm, W, y, xs, rng, leg=6.0):
    """Trestle bent across the deck at y: cap beam under the stringers, Bark legs at xs down `leg` below Z 0 with
    bronze straps, lavender stone feet, an X brace between the outer legs (just in front of them)."""
    SU.box(bm, -W / 2 + 0.2, W / 2 - 0.2, y - 0.6, y + 0.6, -0.95, 0.0, bevel=0.14, mat=WOOD)
    for x in xs:
        post(bm, x, y, -leg + 1.05, -0.9, 0.55, 0.5)
        SU.box(bm, x - 0.95, x + 0.95, y - 0.95, y + 0.95, -leg, -leg + 1.1, bevel=0.28, mat=STONE)
        band(bm, x, y, -1.75, -1.3, 0.62)
    a, b = xs[0], xs[-1]
    for (p, q) in (((a, -leg + 1.6), (b, -1.4)), ((b, -leg + 1.6), (a, -1.4))):
        bar(bm, (p[0], y - 0.72, p[1]), (q[0], y - 0.72, q[1]), 0.42, 0.55, mat=WOOD, bevel=0.0, up=(0, -1, 0))
    band(bm, (a + b) / 2, y - 0.72, (-leg + 1.6 - 1.4) / 2 - 0.3, (-leg + 1.6 - 1.4) / 2 + 0.3, 0.42)


def deck_bay(W, L, legs=2):
    def build():
        rng = random.Random(int(W * 10 + L))
        bm = bmesh.new()
        slab(bm, -W / 2, W / 2, -L / 2, L / 2)
        for x in [-W / 2 + 0.9, 0.0, W / 2 - 0.9] + ([-W / 4, W / 4] if W > 14 else []):
            SU.box(bm, x - 0.45, x + 0.45, -L / 2 + 0.05, L / 2 - 0.05, 0.0, 1.0, bevel=0.1, mat=WOOD)
        xs = [-W / 2 + 1.3, W / 2 - 1.3] if legs == 2 else [-W / 2 + 1.3, 0.0, W / 2 - 1.3]
        bent(bm, W, 0.0, xs, rng)
        return bm
    return build


def edge_beam(bm, L, y0=None, y1=None, x=0.0, out=1, straps=3.0, top=2.0, rivets=True):
    """Fascia beam outside a deck edge at x (outward `out` = +1 / -1) from y0 to y1, top flush at `top`."""
    y0 = -L / 2 if y0 is None else y0
    y1 = L / 2 if y1 is None else y1
    xa, xb = sorted((x, x + out * 0.95))
    SU.box(bm, xa, xb, y0 + 0.03, y1 - 0.03, top - 2.25, top, bevel=0.18, mat=WOOD)
    n = max(1, round((y1 - y0) / straps))
    for i in range(n):
        y = y0 + (y1 - y0) * (i + 0.5) / n
        xa2, xb2 = sorted((x - out * 0.05, x + out * 1.1))
        SU.box(bm, xa2, xb2, y - 0.28, y + 0.28, top - 2.45, top - 0.35, bevel=0.0, mat=BRZ)
        if rivets:
            T.rivet(bm, (x + out * 1.1, y, top - 0.95), "+x" if out > 0 else "-x", r=0.2)


def rail_run(bm, y0, y1, posts, top=3.5, x=0.0, finial_posts=(), yaw=0.0):
    """Timber rail along y (x const): Bark posts at `posts`, rounded narrow top rail (top at `top`), mid rail,
    bronze straps at the joints; posts in `finial_posts` rise into a cream crescent finial."""
    for y in posts:
        hi = top + (0.35 if y in finial_posts else -0.4)
        post(bm, x, y, -0.25, hi, 0.55, 0.5)
        if y in finial_posts:
            SU.box(bm, x - 0.72, x + 0.72, y - 0.72, y + 0.72, hi - 0.1, hi + 0.35, bevel=0.12, mat=WOOD)
            T.crescent(bm, (x, y, hi + 0.25), 0.62, 0.9, yaw)
        band(bm, x, y, top - 1.25, top - 0.95, 0.6)
        band(bm, x, y, 1.45, 1.75, 0.6)
    # top rail: chamfered octagon 0.8 x 0.75, bevelled round so nobody reads it as a walk
    sec = lambda w, h, ch: [(w, h - ch), (w - ch, h), (ch - w, h), (-w, h - ch), (-w, ch - h), (ch - w, -h), (w - ch, -h), (w, ch - h)]
    for (zc, w, h) in ((top - 0.38, 0.42, 0.38), (1.6, 0.34, 0.36)):
        ring = lambda y: [(x + u, y, zc + v) for u, v in sec(w, h, 0.16)]
        SU.loft(bm, [ring(y0), ring(y1)], bevel=0.0, mat=WOOD)


def edge_only():
    bm = bmesh.new()
    edge_beam(bm, 9.0)
    return bm


def rail_only():
    bm = bmesh.new()
    rail_run(bm, -4.5, 4.5, [-3.9, 0.6])
    return bm


def rail_end():
    bm = bmesh.new()
    rail_run(bm, -0.5, 0.5, [0.0], finial_posts=(0.0,), yaw=90)
    return bm


def rest_platform():
    def build():
        rng = random.Random(12)
        bm, gb = bmesh.new(), bmesh.new()
        slab(bm, -6, 6, -6, 6)
        for x in (-5.1, 0.0, 5.1):
            SU.box(bm, x - 0.45, x + 0.45, -5.9, 5.9, 0.0, 1.0, bevel=0.1, mat=WOOD)
        for y in (-3.6, 3.6):
            bent(bm, 12.0, y, [-4.7, 4.7], rng, leg=5.0)
        for sx in (-1, 1):                         # fascia: full height on the open sides, lower under the bridge ends
            edge_beam(bm, 12.0, x=sx * 6.0, out=sx, y0=-6.9, y1=6.9, straps=4.6, rivets=False)
        for sy in (-1, 1):
            SU.box(bm, -6.0, 6.0, *sorted((sy * 6.0, sy * 6.85)), -0.4, 1.85, bevel=0.16, mat=WOOD)
        for sx in (-1, 1):                         # rails on the open sides, just outside the walk (x 6..7.5)
            fin = (-6.3,) if sx > 0 else (-6.3, 6.3)
            with_lamp = sx > 0
            posts = [-6.3, 0.0] + ([] if with_lamp else [6.3])
            sub_y1 = 5.6 if with_lamp else 6.9
            rail_run(bm, -6.9, sub_y1, posts, x=sx * 6.75, finial_posts=fin, yaw=90)
        # lantern post on the +X / +Y corner: stone foot, tall Bark post, bronze cup, seated lantern, curled cap
        x, y = 7.1, 6.3
        SU.box(bm, x - 0.75, x + 0.75, y - 0.75, y + 0.75, 0.0, 2.6, bevel=0.24, mat=HSTONE, chips=1, rng=rng)
        post(bm, x, y, 2.5, 7.4, 0.6, 0.52, ch=0.2)
        band(bm, x, y, 3.0, 3.35, 0.68)
        band(bm, x, y, 5.2, 5.5, 0.68)       # the rail ties in here
        SU.lathe(bm, [(0, 7.3), (0.65, 7.3), (0.85, 7.75), (0.75, 7.95), (0, 7.95)], 6, mat=BRZ, phase=math.pi / 6,
                 warp=lambda p, k, i: p + Vector((S(x), S(y), 0)))
        SU.pod_shell(gb, (x, y, 9.15), 0.85, 2.4, seg=6, tag=False)
        SU.lathe(bm, [(0, 11.45), (0.25, 11.4), (0.92, 10.55), (0.82, 10.3), (0, 10.35)], 6, mat=BRZ, phase=math.pi / 6,
                 warp=lambda p, k, i: p + Vector((S(x), S(y), 0)))
        for k in range(2):                       # bronze cage ribs
            a = 2 * math.pi * k / 3 + 0.5
            pts = [(x + 0.9 * u * math.cos(a), y + 0.9 * u * math.sin(a), 9.15 + v * 2.4) for u, v in
                   ((.45, -.44), (.82, -.22), (.92, .05), (.78, .3), (.42, .47))]
            tube(bm, pts, [0.12] * 5, BRZ, sides=4)
        SU.horn(bm, (x, y, 11.4), (0, 0, 1), (-1, 0, 0), 0.8, turns=0.85, r0=0.36, r1=0.14, sides=6, n=8, mat=CREAM)
        return bm, gb
    return build


def make(name, fn, budget, feature, pivot, zr=ZR, H=6.0, check=None):
    def build():
        r = fn()
        bm, gb = r if isinstance(r, tuple) else (r, None)
        ob = C.obj_from_bm(name, bm, [], sharp=40)
        glow = C.obj_from_bm(name + "_Glow", gb, [], sharp=50) if gb is not None else None
        finish(ob, H, seed=len(name), glow=glow, zr=zr)
        if check:
            NB.check_clear(check, name)
    NB.run(name, build, budget=NB.budget(budget), feature=feature, pivot=pivot, sheet=((35, 22), (215, 22)))


PIV = "collision footprint centre, Z 0 = collision bottom (deck top Z 2); trestles hang below"
ONLY = os.environ.get("L2_ONLY", "")
JOBS = [
    ("L2_DeckStraight", deck_bay(12.0, 9.0), 2000, "12 x 9 bay, length along Y (Roblox Z); PierDeck = 6 bays.", PIV,
     ZR, [(-6.0, 6.0, -4.5, 4.5, 2.15, 9.5)]),
    ("L2_DeckStraight_W10", deck_bay(10.0, 32.97 / 4), 2000, "10 x 8.2425 bay along Y; Boardwalk = 4 bays on its slope.",
     PIV, ZR, [(-5.0, 5.0, -4.2, 4.2, 2.15, 9.5)]),
    ("L2_DeckStraight_W16", deck_bay(16.0, 26.0 / 3, legs=3), 2000, "16 x 8.667 bay along Y; WharfDock = 3 bays.", PIV,
     ZR, [(-8.0, 8.0, -4.4, 4.4, 2.15, 9.5)]),
    ("L2_DeckEdgeBeam", edge_only, 1200, "9-long fascia along Y on the +X side of a deck edge; scale Y to the bay.",
     "X 0 = deck edge (beam toward +X), Y centre of the 9-long run, Z 0 = collision bottom (top flush at Z 2)", ZR, None),
    ("L2_DeckRail", rail_only, 1200, "9-long rail along Y; posts at Y -3.9 / +0.6 (4.5 apart, so runs continue).",
     "rail-line centre (1.5-wide footprint just outside the deck edge), Z 0 = deck top", ZR_RAIL, None),
    ("L2_DeckRailEnd", rail_end, 600, "Last post of a rail run with a cream crescent finial (tips along Y).",
     "post axis, Z 0 = deck top", ZR_RAIL, None),
    ("L2_RestPlatform", rest_platform(), 2000, "Bridges land on +-Y; rails on +-X just outside the walk; lantern post on "
     "the +X/+Y corner.", PIV, ZR, [(-6.0, 6.0, -6.0, 6.0, 2.15, 9.5)]),
]
for name, fn, budget, feature, pivot, zr, chk in JOBS:
    if ONLY and ONLY != name.replace("L2_", ""):
        continue
    make(name, fn, budget, feature, pivot, zr=zr, check=chk)

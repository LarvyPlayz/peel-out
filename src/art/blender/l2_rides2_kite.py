"""Pass 16: Glide Kite (tag GlideKite) + perch -- asset card docs/art-revamp2/assets/KiteRunRides2.md, look ref
refs/kit/S22b_kite_kit_r1.png (sizes from the card: the bar is 3.2, not the sheet's double width).
  L2_GlideKite   MOVING, one instance. Pivot = bar centre. Bar 3.2 along X (timber dia 0.5, teal tape, bronze caps); two
                 cream ropes up to the kite's lower edges; diamond kite 9 wide x 10 tall, lower tip 6.5 above the bar,
                 tilted 20 deg back (top toward Roblox +Z); faces Roblox -Z (Blender +Y). Four bellied canvas panels
                 (coral / cream in opposite quarters), one diagonal teal stripe, spine + cross spar with a cream lashing
                 on the BACK, bronze ball caps; two tail ribbons (coral, cream, 7 long, two waves, taper, end curl)
                 trailing toward Roblox +Z; a 2-stud cream tether stub under the lower tip.
  L2_KitePerch   static mast dia 1.6, 6 tall, stone foot, bronze ring on a bracket, crescent, rope coil beside the foot.
L2_ONLY=GlideKite|KitePerch builds one."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector
import common as C
import l2_stone_util as SU
import l2_stone_timber as T
import l2_rides_util as R
import l2_rides2_util as R2
from l2_rides_util import STONE, WOOD, ROPE, BRZ, POST, CREAM, HSTONE, CORAL, TEALC, bar, tube, frame

BAR_L, BAR_R = 3.2, 0.3                      # pass 17: grip dia 0.6, solid teal
KW, KH, TIP_Z, TILT, CROSS_V = 9.0, 10.0, 6.5, 20.0, 6.2     # kite size, lower tip height, tilt back, cross spar height
BELLY = 0.4
TIP = Vector((0, 0, TIP_Z))
UP = Vector((0, -math.sin(math.radians(TILT)), math.cos(math.radians(TILT))))      # up the kite face (top leans to -Y)
NRM = Vector((0, math.cos(math.radians(TILT)), math.sin(math.radians(TILT))))       # the face: Blender +Y = Roblox -Z
CORN = {"B": (0.0, 0.0), "L": (-KW / 2, CROSS_V), "R": (KW / 2, CROSS_V), "T": (0.0, KH)}
CEN = (0.0, CROSS_V)
PANELS = (("L", "T", CORAL), ("T", "R", CREAM), ("R", "B", CORAL), ("B", "L", CREAM))   # coral / cream opposite quarters


def kp(u, v, w=0.0):
    """Kite-plane point (u across, v up the face from the lower tip, w out of the face) -> Blender studs."""
    return TIP + Vector((u, 0, 0)) + UP * v + NRM * w


def bary(p, a, b, c):
    (x, y), (ax, ay), (bx, by), (cx, cy) = p, a, b, c
    d = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
    l0 = ((by - cy) * (x - cx) + (cx - bx) * (y - cy)) / d
    l1 = ((cy - ay) * (x - cx) + (ax - cx) * (y - cy)) / d
    return l0, l1, 1 - l0 - l1


def belly(u, v):
    """Forward pillow of the panel under (u, v): 0 on every spar and hem, BELLY at each panel's centroid."""
    for a, b, _ in PANELS:
        l = bary((u, v), CEN, CORN[a], CORN[b])
        if min(l) >= -1e-6:
            return BELLY * 27 * max(l[0], 0) * max(l[1], 0) * max(l[2], 0)
    return 0.0


def panel(bm, a, b, mat, ni=6, nj=5):
    A, B = Vector(CORN[a]), Vector(CORN[b])
    Cn = Vector(CEN)
    G = []
    for i in range(ni + 1):
        s = 0.03 + 0.97 * i / ni
        row = []
        for j in range(nj + 1):
            t = j / nj
            p = Cn + s * ((1 - t) * (A - Cn) + t * (B - Cn))
            row.append(kp(p.x, p.y, belly(p.x, p.y)))
        G.append(row)
    R2.slab(bm, G, 0.15, mat)


def stripe(bm, w=1.5, n=12):
    """Diagonal teal stripe from 0.55 up the lower-left edge to halfway up the upper-right edge, ends cut along the
    edges, laid 0.09 over the bellied panels."""
    def on(e0, e1, f):
        a, b = Vector(CORN[e0]), Vector(CORN[e1])
        return a.lerp(b, f), (b - a).normalized()
    A, ea = on("B", "L", 0.55)
    B, eb = on("R", "T", 0.5)
    d = (B - A).normalized()
    ends = []
    for P, e in ((A, ea), (B, eb)):
        h = w / 2 / abs(d.x * e.y - d.y * e.x)
        ends.append((P - e * h, P + e * h))
    G = []
    for i in range(n + 1):
        f = i / n
        row = []
        for j in range(3):
            g = j / 2
            p = (ends[0][0].lerp(ends[1][0], f)).lerp(ends[0][1].lerp(ends[1][1], f), g)
            row.append(kp(p.x, p.y, belly(p.x, p.y) + 0.11))
        G.append(row)
    R2.slab(bm, G, 0.07, TEALC)


def ribbon2(bm, pts, widths, ups, th, mat):
    """Flat ribbon along pts with a per-point width direction (ups) -> twists; closed, capped."""
    rings = []
    for i, p in enumerate(pts):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
        t, u, r = frame(a, b, ups[i])
        p = Vector(p)
        w = widths[i] / 2
        rings.append([tuple(p + u * w + r * th / 2), tuple(p - u * w + r * th / 2), tuple(p - u * w - r * th / 2),
                      tuple(p + u * w - r * th / 2)])
    SU.loft(bm, rings, bevel=0.0, mat=mat)


def tail(bm, x0, ph, mat, L=7.0, n=24):
    """Pass 17 ribbon: from the lower tip it streams down-back-and-sideways (+X), so the front view sees its length and
    the side view its trail toward -Y (Roblox +Z); the FACE turns between front and side (normal ~ (0.6, 0.8, 0)) so both
    read it. Two gentle flutter waves along the face normal, taper 1.0 -> 0.34, a small end curl in its own plane. The two
    ribbons run parallel (x0 apart), so the top view shows two clean strands, no crossing. Arc length = L (asserted)."""
    d = Vector((0.5, -0.62, -0.6)).normalized()                  # stream direction
    w = Vector((0.6, 0.8, 0)).cross(d).normalized()              # width direction (face normal ~ (0.6, 0.8, 0))
    nv = d.cross(w).normalized()                                 # flutter direction (the face normal)
    start = kp(x0, -0.1, -0.15)
    main, rc = 0.86, 0.45
    pts, wid = [], []
    for i in range(n + 1):
        f = i / n
        if f <= main:
            t = f / main
            p = start + d * (L - 1.0) * t + nv * 0.45 * math.sin(4 * math.pi * t + ph) * t + Vector((0, 0, -0.5 * t * t))
            end = p
        else:
            a = (f - main) / (1 - main) * 0.9 * math.pi
            p = end + d * rc * math.sin(a) + nv * rc * (1 - math.cos(a))
        pts.append(tuple(p))
        wid.append(1.0 + (0.34 - 1.0) * f)
    arc = sum((Vector(pts[i + 1]) - Vector(pts[i])).length for i in range(n))
    scale = L / arc                                              # rescale about the start so the arc is exactly L
    pts = [tuple(start + (Vector(p) - start) * scale) for p in pts]
    print(f"[kite] tail arc {arc * scale:.3f} (L {L})")
    ribbon2(bm, pts, wid, [tuple(w)] * len(pts), 0.1, mat)


def glide_kite():
    bm = bmesh.new()
    # --- bar: the grip between the bronze end caps is ALL solid teal, dia 0.6 (tape wraps as shallow ridges)
    tape = []
    for i in range(11):
        x = -(BAR_L / 2 - 0.16) + (BAR_L - 0.32) * i / 10
        r = BAR_R + (0.025 if i % 2 else 0.0)
        tape.append([(x, r * math.sin(a), r * math.cos(a)) for a in [math.pi / 4 * k + math.pi / 8 for k in range(8)]])
    SU.loft(bm, tape, bevel=0.0, mat=TEALC)
    for sx in (-1, 1):                                         # bronze end caps: grip + caps = 3.2
        R.lathe_at(bm, [(0, 0), (0.4, 0), (0.4, 0.1 * sx), (0.28, 0.15 * sx), (0, 0.16 * sx)], 8, BRZ,
                   centre=(sx * (BAR_L / 2 - 0.16), 0, 0), axis="x")
    # --- ropes: tied round the bar beside each cap, up to the lower edges (0.4 up from the tip)
    for sx in (-1, 1):
        R.ring(bm, (sx * 1.3, 0, 0), 0.38, 0.09, ROPE, axis="x", seg=8, sides=4)
        top = kp(sx * KW / 2 * 0.4, CROSS_V * 0.4, -0.05)
        R.rope(bm, (sx * 1.3, 0, 0.42), tuple(top), r=0.11, step=0.6, sides=5)
        R.ring(bm, tuple(top), 0.2, 0.08, ROPE, axis="x", seg=6, sides=4)
    # --- kite: panels, stripe, spars + lashing on the back, ball caps
    for a, b, m in PANELS:
        panel(bm, a, b, m)
    stripe(bm)
    bar(bm, kp(0, 0.25, -0.26), kp(0, KH - 0.25, -0.26), 0.32, mat=WOOD, bevel=0.05, up=tuple(NRM))
    bar(bm, kp(-KW / 2 + 0.25, CROSS_V, -0.56), kp(KW / 2 - 0.25, CROSS_V, -0.56), 0.32, mat=WOOD, bevel=0.05, up=tuple(NRM))
    for s in (-1, 1):                                          # cream X lashing where the spars cross
        bar(bm, kp(-0.5, CROSS_V - 0.5 * s, -0.42), kp(0.5, CROSS_V + 0.5 * s, -0.42), 0.2, 0.62, mat=CREAM, bevel=0.0,
            up=tuple(NRM))
    for c in CORN.values():
        p = kp(c[0], c[1], -0.2)
        R.lathe_at(bm, [(0, -0.4), (0.28, -0.3), (0.4, 0.0), (0.28, 0.3), (0, 0.4)], 8, BRZ, centre=tuple(p), axis="z")
    # --- tail ribbons + tether stub
    tail(bm, 0.35, 0.0, CORAL)
    tail(bm, -0.35, 1.2, CREAM)
    R.rope(bm, tuple(kp(0, -0.25, -0.1)), tuple(kp(0, -0.25, -0.1) - Vector((0, 0, 2.0))), r=0.11, step=0.4, sides=5)
    R.ring(bm, tuple(kp(0, -0.25, -0.1) - Vector((0, 0, 2.05))), 0.16, 0.08, ROPE, axis="z", seg=6, sides=4)
    z = (-2, 18)
    R.obj("L2_GlideKite", bm, {WOOD: z, BRZ: z, ROPE: z, CREAM: z, CORAL: z, TEALC: (-3, 0.3)}, seed=41)   # bar sits near the lit teal stop: reads backlit


def kite_perch():
    rng = random.Random(6)
    bm = bmesh.new()
    H = 6.0
    R2.foot(bm, rng, 3.8, 3.0, 0.5, 1.2, seg=12)
    r0, r1 = 0.8, 0.72
    rad = lambda z: r0 + (r1 - r0) * (z - 1.1) / (H - 1.1)
    SU.lathe(bm, [(r0, 1.1), (r1, H - 0.45)], 10, mat=POST, phase=math.pi / 10)
    for z in (1.35, 3.4):
        r = rad(z) + 0.1
        SU.lathe(bm, [(r - 0.1, z), (r, z + 0.04), (r, z + 0.45), (r - 0.1, z + 0.49)], 10, mat=BRZ, phase=math.pi / 10)
        for n, p in (("+x", (r, 0, z + 0.25)), ("-x", (-r, 0, z + 0.25)), ("+y", (0, r, z + 0.25)), ("-y", (0, -r, z + 0.25))):
            T.rivet(bm, p, n, r=0.14)
    SU.lathe(bm, [(0, H - 0.5), (r1 + 0.1, H - 0.5), (r1 + 0.16, H - 0.15), (r1 - 0.08, H), (0, H)], 10, mat=BRZ,
             phase=math.pi / 10)
    R.crescent(bm, (0, 0, H - 0.05), 0.66, 0.8, plane="xz")
    # bronze bracket out along Roblox +Z (Blender -Y) at the top, a bronze ring hanging on it (hole along X)
    SU.box(bm, -0.2, 0.2, -1.55, -0.55, H - 1.35, H - 0.95, bevel=0.05, mat=BRZ)
    SU.box(bm, -0.45, 0.45, -0.95, -0.6, H - 1.55, H - 0.75, bevel=0.04, mat=BRZ)
    R.ring(bm, (0, -1.85, H - 1.55), 0.42, 0.12, BRZ, axis="x", seg=12, sides=5)
    # coiled cream rope on the ground beside the foot: a flat spiral, one loose turn on top, a short tail
    cx, cy = 2.75, -0.9
    pts = []
    for i in range(29):
        a = 2.3 * 2 * math.pi * i / 28
        r = 0.3 + 0.8 * i / 28
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a), 0.17 + (0.28 if i > 21 else 0.28 * max(0, i - 17) / 4)))
    pts.append((cx + 0.6, cy - 1.15, 0.17))
    pts.append((cx + 0.1, cy - 1.75, 0.17))
    tube(bm, pts, [0.17] * len(pts), ROPE, sides=5)
    R.obj("L2_KitePerch", bm, {STONE: (-0.5, 3), HSTONE: (-0.5, 3), POST: (-H * 0.35, H + 2), BRZ: (-H * 0.3, H + 3),
                               CREAM: (H - 4, H + 6), ROPE: (-1, 4)}, seed=6)


if R.want("L2_GlideKite"):
    R.run("L2_GlideKite", glide_kite, R.budget(2500),
          "MOVING part: diamond kite 9 x 10 (lower tip 6.5 above the bar, tilted 20 deg back) on two ropes to a teal-taped "
          "3.2 bar; faces -Z; tail ribbons trail toward +Z.", "centre of the bar (hands hold here)",
          sheet=((150, 10), (330, 10)),
          notes="bar along local X, 3.2 long (dia 0.5); kite lower tip (0, 6.5, 0); kite faces local -Z; hang hands at the pivot")
if R.want("L2_KitePerch"):
    R.run("L2_KitePerch", kite_perch, R.budget(2000),
          "Kite perch mast dia 1.6, 6 tall on the pier end: bronze ring on a bracket toward +Z, crescent, rope coil.",
          "ground centre of the foot", sheet=((35, 14), (215, 14)),
          notes="ring centre (0, 4.45, 1.85) Roblox local studs; no rope joins kite and mast")

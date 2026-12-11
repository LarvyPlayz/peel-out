"""Pass 16: Pinwheel (tag SwingWheel) -- asset card docs/art-revamp2/assets/KiteRunRides2.md, look ref
refs/kit/S22a_pinwheel_turnaround_r1.png (sizes from the card, never the sheet).
  L2_PinwheelPost      carved post dia 2.2, 20.5 tall (bronze cap top), stone foot dia 4.4 x 1.6 on a lavender plinth,
                       three bronze strap bands, upright cream crescent; axle 6.0 along +X at height 17.3 with a bronze
                       collar. Pivot ground centre. Anchor: hub point (6, 17.3, 0).
  L2_PinwheelWheel_9 / _12   MOVING: wheel in the local YZ plane (axis = X), pivot = hub centre. One quarter (spar,
                       curled vane, teal cross-bar at radius R) built once and turned 4 x 90 deg about X. Pass 20 (rider
                       envelope): the spar stops 3.6 short of the circle in a bronze yoke 3.2 wide; two timber prongs run to
                       the bar's ends (clear >= 2.9 between them for the head). Pass 21: the vanes are a complete compact
                       swirl inside the grab circle (disc radius R - 4.5; no cloth within 4.0 of a bar centre): broad lobes
                       that widen outward and overlap the next spar (pass-18 shape), coral / cream / coral / cream, curling
                       toward +X = away from the post (3.0 on R 12, 2.0 on R 9); the timber arms run on past the swirl.
                       Pass 22 (FINAL): the riding plane x = 0 carries only hub, arms, forks and bars; the swirl is full size
                       again (pass-18 broad lobes, rim R - 1) on its own plane x = +2.6 (the side AWAY from the post, = the
                       axle-end side), carried by a bronze hub spacer, curling further toward +X (2.0 on R 9, 2.4 on R 12).
L2_ONLY=PinwheelPost|PinwheelWheel_9|PinwheelWheel_12 builds one."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, Matrix
import common as C
import l2_stone_util as SU
import l2_stone_timber as T
import l2_rides_util as R
import l2_rides2_util as R2
R.PASS = R2.PASS = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "pass22")   # pass 22: full swirl on its own plane
from l2_rides_util import STONE, WOOD, BRZ, POST, CREAM, HSTONE, CORAL, TEALC, bar, tube

H, AXLE_Z, AXLE_L = 20.5, 17.3, 6.0          # post top (bronze cap), axle centre line, axle reach along +X
R_POST = (1.1, 0.98)                         # post radius at the foot / at the top (dia 2.2)
CURL = {9: 2.0, 12: 2.4}                     # pass 22: curl beyond the swirl plane toward +X (slab + hem included)
SWIRL_X = 2.6                                # pass 22: the swirl's plane, 2.6 beyond the riding plane (away from the post)
CLOTH_MIN_X = 1.9                            # no cloth nearer the riding plane than this (and none on the post side)
HEM = 0.15                                   # rolled hem radius along the curled free edge (inside the curl total)
VANE_IN = 1.0                                # pass 22: vane disc radius = R - 1 (pass-18 full size; it is off the riding plane)
VANE_W0, VANE_W1 = math.radians(40), math.radians(108)   # vane width at the hub / at the rim: the rim overlaps the next spar
FORK_L, YOKE_W, PRONG_W = 3.6, 3.2, 0.26     # spar stops FORK_L short of the circle; yoke width; prong section along X
PRONG_X = 1.75                               # prong centre at the bar end (just outside the 3.2 grip + caps)
HUB_R = 1.3                                  # bronze hub cap dia 2.6


def pinwheel_post():
    rng = random.Random(22)
    bm = bmesh.new()
    R2.foot(bm, rng, 5.4, 4.4, 0.6, 1.6, seg=12)
    r0, r1 = R_POST
    rad = lambda z: r0 + (r1 - r0) * (z - 1.5) / (H - 1.5)
    SU.lathe(bm, [(r0, 1.5), (rad(9.0), 9.0), (r1, H - 0.5)], 12, mat=POST, phase=math.pi / 12)
    for z in (2.0, 8.6, 13.6):                                    # three bronze strap bands, four rivets each
        r = rad(z) + 0.1
        SU.lathe(bm, [(r - 0.1, z), (r, z + 0.05), (r, z + 0.55), (r - 0.1, z + 0.6)], 12, mat=BRZ, phase=math.pi / 12)
        for n, p in (("+x", (r, 0, z + 0.3)), ("-x", (-r, 0, z + 0.3)), ("+y", (0, r, z + 0.3)), ("-y", (0, -r, z + 0.3))):
            T.rivet(bm, p, n, r=0.17)
    # bronze cap (top = 20.5) + the kit crescent, horns up, face along X (the wheel side reads it face-on)
    SU.lathe(bm, [(0, H - 0.6), (r1 + 0.12, H - 0.6), (r1 + 0.18, H - 0.2), (r1 - 0.1, H), (0, H)], 12, mat=BRZ,
             phase=math.pi / 12)
    R.crescent(bm, (0, 0, H - 0.05), 0.9, 1.0, plane="yz")
    # axle along +X: bronze collar on the post, timber axle (dia 1.0), a strap, bronze end cap ending at x = 6.0
    R.lathe_at(bm, [(0, 0.55), (1.05, 0.55), (1.15, 0.8), (1.15, 1.45), (0.75, 1.85), (0, 1.85)], 12, BRZ,
               centre=(0, 0, AXLE_Z), axis="x")
    for a in range(4):
        q = math.pi / 2 * a + math.pi / 4
        T.rivet(bm, (1.6, 1.0 * math.cos(q), AXLE_Z + 1.0 * math.sin(q)), "+x", r=0.14)
    sec = [(0.5 * math.cos(math.pi / 4 * k + math.pi / 8), 0.5 * math.sin(math.pi / 4 * k + math.pi / 8)) for k in range(8)]
    SU.loft(bm, [[(x, u, AXLE_Z + v) for u, v in sec] for x in (1.7, AXLE_L - 0.5)], bevel=0.0, mat=WOOD)
    R.lathe_at(bm, [(0, 3.3), (0.6, 3.3), (0.62, 3.75), (0, 3.75)], 10, BRZ, centre=(0, 0, AXLE_Z), axis="x")
    R.lathe_at(bm, [(0, AXLE_L - 0.65), (0.66, AXLE_L - 0.65), (0.68, AXLE_L - 0.2), (0.5, AXLE_L), (0, AXLE_L)], 10, BRZ,
               centre=(0, 0, AXLE_Z), axis="x")
    ob = R.obj("L2_PinwheelPost", bm, {STONE: (-0.5, 3), HSTONE: (-0.5, 3), POST: (-H * 0.35, H + 2), WOOD: (-H * 0.3, H + 2),
                                       BRZ: (-H * 0.3, H + 3), CREAM: (H - 4, H + 6)}, seed=22)
    xs = [v.co.x / C.STUD for v in ob.data.vertices]
    print(f"[post] max x {max(xs):.4f} (axle end = hub anchor x {AXLE_L})")
    assert abs(max(xs) - AXLE_L) < 1e-3, max(xs)


def bar_centres(Rw):
    return [Vector((0, Rw * math.cos(a), Rw * math.sin(a))) for a in (0, math.pi / 2, math.pi, 1.5 * math.pi)]


def vane_point(r, t, Rw, rmax):
    """Pass 21: point on the vane of the +Z quarter (pass-18 lobe in a disc of R - 4.5, pass-20 curl). Fan from the spar
    (phi 90) toward -Y; narrow at the hub, wide at the rim (the trailing edge spirals out past the next spar: the swirl).
    The trailing side curls out of the plane toward +X (away from the post): flat along the spar and at the hub."""
    rv = Rw - VANE_IN
    s = min(max((r - 1.05) / (rv - 1.05), 0.0), 1.0)
    phi = math.pi / 2 + t * (VANE_W0 + (VANE_W1 - VANE_W0) * s ** 0.8)
    sc = min(max((r - 1.05) / (rmax - 1.05), 0.0), 1.0)          # along this column: the corner gets the full curl
    h = (CURL[Rw] - 0.07) * t ** 2.0 * sc ** 0.8 + 0.25 * math.sin(math.pi * t) * sc   # rolled corner + shallow cup
    return Vector((SWIRL_X + h, r * math.cos(phi), r * math.sin(phi)))


def vane_grid(Rw, ns=8, nt=6):
    """Columns t out to the vane disc; the trailing columns start off the hub (pass-18 hooked lobe) and the outer rim rounds
    off toward the trailing corner."""
    r0, rv = 1.05, Rw - VANE_IN
    G = [[None] * (nt + 1) for _ in range(ns + 1)]
    for j in range(nt + 1):
        t = j / nt
        rmax = rv * (1 - 0.10 * t ** 2.5)
        rin = r0 + 0.42 * (rv - r0) * t ** 1.6                    # trailing side lifts off the hub: the hook / open eye
        for i in range(ns + 1):
            G[i][j] = tuple(vane_point(rin + (rmax - rin) * i / ns, t, Rw, rmax))
    return G


def quarter(Rw, mat):
    q = bmesh.new()
    G = vane_grid(Rw)
    R2.slab(q, G, 0.14, mat)
    edge = [row[-1] for row in G][::2]                                             # rolled hem along the curled free edge (pass 22: every other point, budget)
    tube(q, edge, [0.08] + [0.15] * (len(edge) - 2) + [0.08], mat, sides=4)
    # pass 20 fork: spar stops 3.6 short of the circle in a bronze cross-yoke 3.2 wide (along the axle); two timber prongs
    # run out to the bar's ends (bronze sockets). Between the prongs only air (>= 2.9): the rider's head and chest.
    ys = Rw - FORK_L
    bar(q, (0, 0, 0.9), (0, 0, ys), 0.5, 0.55, mat=WOOD, bevel=0.08)
    SU.box(q, -YOKE_W / 2, YOKE_W / 2, -0.3, 0.3, ys - 0.3, ys + 0.3, bevel=0.06, mat=BRZ)
    for sx in (-1, 1):
        bar(q, (sx * YOKE_W / 2, 0, ys + 0.2), (sx * PRONG_X, 0, Rw), 0.4, PRONG_W, mat=WOOD, bevel=0.05, up=(1, 0, 0))
        R.lathe_at(q, [(0, 0), (0.42, 0), (0.44, 0.3 * sx), (0, 0.32 * sx)], 6, BRZ,
                   centre=(sx * (R2.GRAB_L / 2 - 0.02), 0, Rw), axis="x")              # socket on the bar's end cap
    R2.grab_bar(q, (0, 0, Rw), "x", ties=None, ridges=False)                       # teal cross-bar along the axle
    return q


def pinwheel_wheel(Rw):
    def build():
        bm = bmesh.new()
        # four quarters: identical geometry turned 90 deg; vanes alternate coral / cream (two built, each used twice)
        for mat, ks in ((CORAL, (0, 2)), (CREAM, (1, 3))):
            R2.copy_into(bm, quarter(Rw, mat), [Matrix.Rotation(math.pi / 2 * k, 4, "X") for k in ks])
        # bronze hub: drum behind (the axle end goes in), domed cap dia 2.6 in front, four rivets, small cream crescent
        X = SWIRL_X                                              # pass 22: drum on the riding plane, spacer, cap on the swirl
        R.lathe_at(bm, [(0, -0.7), (0.95, -0.7), (1.0, -0.15), (HUB_R, -0.05), (HUB_R, 0.55), (0.85, 0.75), (0.85, X - 0.25),
                        (HUB_R, X - 0.1), (HUB_R, X + 0.35), (1.1, X + 0.7), (0.6, X + 0.85), (0, X + 0.88)], 14, BRZ,
                   centre=(0, 0, 0), axis="x")
        for a in range(4):
            q = math.pi / 2 * a + math.pi / 4
            T.rivet(bm, (X + 0.62, 0.95 * math.cos(q), 0.95 * math.sin(q)), "+x", r=0.13)
        R.crescent(bm, (X + 0.86, 0, -0.5), 0.36, 0.26, plane="yz")
        name = f"L2_PinwheelWheel_{Rw:g}"
        ob = R.obj(name, bm, {WOOD: (-Rw * 1.6, Rw * 1.3), BRZ: (-Rw * 1.6, Rw * 1.3), TEALC: (-Rw * 6.0, Rw * 1.05),
                              CORAL: (-Rw * 3.0, Rw * 1.0), CREAM: (-Rw * 1.6, Rw * 1.3)}, seed=int(Rw))
        check_bars(ob, Rw)
        check_cloth(ob, Rw)
        check_fork(ob, Rw)
        check_fourfold(ob)
    return build


def check_cloth(ob, Rw):
    """Pass 22: every cloth vertex on the far side of the riding plane, x >= 1.9 (none on the post side); swirl rim ~R - 1;
    curl CURL beyond the swirl plane (+-0.15)."""
    me = ob.data
    vi = {i for p in me.polygons if p.material_index in (CORAL, CREAM) for i in p.vertices}
    pts = [me.vertices[i].co / C.STUD for i in vi]
    pts = [p for p in pts if p.yz.length > 1.6 or p.x < SWIRL_X + 0.5]   # the cap's cream crescent (x > 3.1) is not cloth
    xs = [p.x for p in pts]
    rmax = max(p.yz.length for p in pts)
    print(f"[cloth] x {min(xs):+.3f} .. {max(xs):+.3f} (>= {CLOTH_MIN_X}; plane {SWIRL_X}, curl {CURL[Rw]}); "
          f"rim radius {rmax:.3f} (R - 1 = {Rw - VANE_IN})")
    assert min(xs) >= CLOTH_MIN_X, min(xs)
    assert abs(max(xs) - SWIRL_X - CURL[Rw]) <= 0.15, max(xs)
    assert abs(rmax - (Rw - VANE_IN)) <= 0.25, rmax


def check_fourfold(ob, tol=0.05):
    """Four-fold symmetry: every vertex outside the hub (r > 1.6; the hub is a 14-segment lathe + crescent) turned 90 deg
    about X lands on a vertex (studs, tol grid)."""
    key = lambda x, y, z: (round(x / tol), round(y / tol), round(z / tol))
    pts = {key(*(v.co / C.STUD)) for v in ob.data.vertices if v.co.yz.length / C.STUD > 1.6}
    miss = [p for p in pts if not any((p[0] + dx, -p[2] + dy, p[1] + dz) in pts
                                      for dx in (-1, 0, 1) for dy in (-1, 0, 1) for dz in (-1, 0, 1))]
    print(f"[sym] four-fold: {len(miss)} of {len(pts)} vertices without a 90-deg partner")
    assert not miss, miss[:5]


def check_fork(ob, Rw):
    """W1: between each bar and its yoke nothing solid within |x| < 1.45 (clear width >= 2.9 round the head)."""
    me = ob.data
    clear = 99.0
    for c in bar_centres(Rw):
        u = c / Rw
        for e in me.edges:                                         # sample along edges: the prongs are 2-ring lofts
            a, b = (me.vertices[k].co / C.STUD for k in e.vertices)
            for k in range(21):
                p = a.lerp(b, k / 20)
                rad = p.yz.dot(u.yz)
                lat = abs(p.y * u.z - p.z * u.y)
                if Rw - FORK_L + 0.35 <= rad <= Rw - 0.5 and lat < 1.0:
                    clear = min(clear, abs(p.x))
    print(f"[fork] clear width between the prongs {2 * clear:.3f} (>= 2.9)")
    assert 2 * clear >= 2.9, clear


def check_bars(ob, Rw):
    """The four teal cross-bar centres: on the circle of radius Rw in the YZ plane, 90 deg apart, each bar along X
    (bbox centre + extent per bar)."""
    me = ob.data
    idx = {i for p in me.polygons if p.material_index == TEALC for i in p.vertices}
    groups = {}
    for i in idx:
        c = me.vertices[i].co / C.STUD
        k = (round(c.y / Rw), round(c.z / Rw))
        groups.setdefault(k, []).append(c)
    assert len(groups) == 4, groups.keys()
    angs = []
    for k, pts in sorted(groups.items()):
        lo = Vector([min(p[a] for p in pts) for a in range(3)])
        hi = Vector([max(p[a] for p in pts) for a in range(3)])
        c = (lo + hi) / 2
        r = math.hypot(c.y, c.z)
        angs.append(math.degrees(math.atan2(c.z, c.y)) % 360)
        ext = hi - lo
        print(f"[bar] centre ({c.x:+.4f}, {c.y:+.4f}, {c.z:+.4f}) radius {r:.4f} angle {angs[-1]:.3f} "
              f"teal extent x {ext.x:.3f} (along the axle)")
        assert abs(c.x) < 1e-3 and abs(r - Rw) < 1e-3, (c, r)
        assert ext.x > 2.8 and max(ext.y, ext.z) < 0.7, ext
    angs.sort()
    gaps = [(angs[(i + 1) % 4] - angs[i]) % 360 for i in range(4)]
    print(f"[bar] angular gaps {', '.join(f'{g:.3f}' for g in gaps)}")
    assert all(abs(g - 90) < 0.05 for g in gaps), gaps


if R.want("L2_PinwheelPost"):
    R.run("L2_PinwheelPost", pinwheel_post, R.budget(2000),
          "Pinwheel post: dia 2.2, 20.5 tall, crescent finial; 6.0 axle along +X at height 17.3 (bronze collar + end cap).",
          "ground centre of the post (post axis, y 0)", sheet=((35, 12), (215, 12)),
          notes="hub anchor (6.0, 17.3, 0) Roblox local studs = where L2_PinwheelWheel_*'s pivot goes (axis along X); "
                "nothing of the post crosses x = 6")
for Rw in (9, 12):
    nm = f"L2_PinwheelWheel_{Rw}"
    if R.want(nm):
        R.run(nm, pinwheel_wheel(Rw), R.budget(3000),
              f"MOVING part: pinwheel R {Rw} riding plane = local YZ (axis X): hub, four timber arms, forks (yoke + two prongs, "
              f"air between for the rider's head) and rigid teal cross-bars (3.2, along the axle). The full coral / cream "
              f"swirl (rim R - 1) sits on its own plane x = +{SWIRL_X:g} on a hub spacer, curling {CURL[Rw]:g} further to +X.",
              "hub centre; rotate about local X", sheet=((60, 12), (240, 12)),
              notes=f"bar centres (0, +-{Rw}, 0) and (0, 0, +-{Rw}) Roblox local studs (radius {Rw}, 90 deg apart, "
                    f"asserted); bars along local X, 3.2 long, dia 0.6, bronze caps 0.8; hub cap dia 2.6; place pivot on "
                    f"L2_PinwheelPost's hub anchor (Studio: wheel pivot 0.28 above the hub part). SWIRL SIDE: all cloth at local "
                    f"+X (x {CLOTH_MIN_X} .. {SWIRL_X + CURL[Rw]:g}), the same side the post's axle points (post's axle runs +X "
                    f"to the hub), i.e. AWAY from the post; local x = 0 carries only hub, arms, forks, bars")

"""W4_Star: Starlight Pipeway as the Star Works, a sleeping crescent moon with brass plumbing threaded through it.
Moon space (M_Moon, M_LoopPipes, M_MoonPipes, M_MoonFace): origin = centre of the crescent's INNER circle, x right, y up, the cylinder's axis = z.
Loop space (hurdle, track gear): y up off the track, -z = the way you run. Stage space (M_Stage*): the 2D section's own cf, camera on the -z side."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from star import gearmesh, star5, island, rockcol

CREAM, BUTTER, LAV, DEEP = "#FFF3D0", "#FFE39A", "#C3ADE6", "#8577C4"
BRASS, BRASSL, BRASSD, COPPER, RUST = "#CF983F", "#F2C768", "#8F6230", "#C0703F", "#8A5238"
TEAL, TEALD, CORAL, PLUM, PLUML, INK = "#2FA79B", "#1E7A78", "#EE7B5E", "#3A2A55", "#5B4580", "#4A3A78"
WOOD, WOODL, WOODD, STONE = "#B9794A", "#DDA86C", "#7A4B2C", "#E9DCC6"
STARL, STARW = "#FFE07A", "#FFF6CE"

RI, RO, D = 80.0, 122.0, 48.0
XT = (RI * RI - RO * RO + D * D) / (2 * D)
TH = math.asin(XT / RI)                                     # tip angle on the inner circle (0 = down, 90 = right)
PH = math.atan2(XT - D, math.sqrt(RI * RI - XT * XT))       # and on the outer circle


def lerp(a, b, t): return a + (b - a) * t
def smooth(a, b, x):
    t = max(0, min(1, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)
def ring(r, y, n=36, cx=0, cz=0): return [(cx + r * math.cos(2 * math.pi * k / n), y, cz + r * math.sin(2 * math.pi * k / n)) for k in range(n)]
def ringz(r, z=0, n=36, cx=0, cy=0): return [(cx + r * math.cos(2 * math.pi * k / n), cy + r * math.sin(2 * math.pi * k / n), z) for k in range(n)]
def along(d): return V((0, 1, 0)).rotation_difference(V(d).normalized()).to_matrix().to_4x4()
def inner(t):
    a = lerp(TH, math.pi - TH, t)
    return RI * math.sin(a), -RI * math.cos(a)
def outer(t):
    a = lerp(PH, math.pi - PH, t)
    return D + RO * math.sin(a), -RO * math.cos(a)


WINDOW = (110.0, -40.0, 45.0, 35.0, 22.0)                   # the boiler is sunk into the front flank: centre, half size, depth left
CRATERS = [(70, 78, 15), (112, 66, 9), (136, 44, 14), (150, 4, 12), (30, 98, 9), (-6, 92, 6), (20, -92, 7), (48, -102, 8), (150, -20, 6), (96, 96, 7), (2, -84, 4.5)]
BACKCR = [(110, 40, 20), (132, -10, 14), (70, 84, 13), (60, -88, 10), (120, -66, 12), (24, 98, 8), (150, 24, 8)]


def flank(t, s, side):
    (x0, y0), (x1, y1) = inner(t), outer(t)
    x, y = lerp(x0, x1, s), lerp(y0, y1, s)
    T_ = math.hypot(x1 - x0, y1 - y0)
    w = 2.2 + 13.8 * smooth(0, .15, min(t, 1 - t))
    H = w + 18 * (T_ / 90) ** .8
    z = lerp(w, H, math.sin(math.pi / 2 * min(1, s / .42))) if s < .42 else H * math.sqrt(max(0, 1 - ((s - .42) / .58) ** 2.3))
    edge = smooth(0, .1, s) * smooth(1, .8, s)
    z += edge * 1.1 * noise.noise(V((x * .035, y * .035, side * 5)))
    for cx, cy, r in (CRATERS if side > 0 else BACKCR):
        d = math.hypot(x - cx, y - cy) / r
        if d < 1.6:
            z += edge * r * (-.24 * max(0, 1 - d * d) + .085 * math.exp(-((d - 1.06) / .17) ** 2))
    if side > 0:
        cx, cy, hx, hy, dep = WINDOW
        if abs(x - cx) < hx and abs(y - cy) < hy:
            z = min(z, dep)
    return V((x, y, z * side))


_S = [(t / 360, s / 60) for t in range(361) for s in range(61)]
_P = {sd: np.array([flank(t, s, sd)[:] for t, s in _S]) for sd in (1, -1)}
def fz(x, y, side=1):
    """z of the moon's flank over (x, y)."""
    P = _P[side]
    d = (P[:, 0] - x) ** 2 + (P[:, 1] - y) ** 2
    i = np.argsort(d)[:4]
    w = 1 / (d[i] + .05)
    return float((P[i, 2] * w).sum() / w.sum())


def facing(bm, out):
    """Open sheets: turn every face toward out(centre) and freeze the smooth normals (the kit's recalc only suits closed shapes)."""
    bmesh.ops.reverse_faces(bm, faces=[f for f in bm.faces if f.normal.dot(out(f.calc_center_median())) < 0])
    bm.normal_update()
    d = {tuple(round(c, 3) for c in v.co): v.normal.copy() for v in bm.verts}
    return lambda co: d.get(tuple(round(c, 3) for c in co), V((0, 1, 0)))


def sheet3(a, bm, mat, col, out, **kw):
    bm.normal_update()
    a.add(bm, mat, col, normals=facing(bm, out), sharp=180, **kw)


def rivets(a, pts, r=.45, col=BRASSL, mat="Bronze"):
    for p in pts:
        a.ball(p, r, mat, col, sub=1)


def coupling(a, p, d, r, col=COPPER, h=1.0, mat="Bronze"):
    a.add(lathe([(r - .2, -h), (r + .9, -h), (r + 1.2, -h * .6), (r + 1.2, h * .6), (r + .9, h), (r - .2, h), (r - .2, -h)], 22), mat, col, Matrix.Translation(V(p)) @ along(d), sharp=35)


def pipe(a, pts, r, n, col=BRASS, every=14, mat="Bronze", ccol=COPPER, sides=16, sleeve=True):
    """Fat plumbing: spline tube with couplings every few studs and teal enamel sleeves."""
    P = spline(pts, n)
    a.tube(P, r, mat, col, sides=sides, sharp=70)
    dist, k = every * .5, 0
    for i in range(1, n - 1):
        dist += (P[i] - P[i - 1]).length
        if dist >= every:
            dist, k = 0, k + 1
            coupling(a, P[i], P[i + 1] - P[i - 1], r, ccol, 1.0 + r * .12)
            if sleeve and k % 3 == 1 and i + 3 < n:
                a.tube([P[i + 1], P[i + 2], P[i + 3]], r + .35, "Plain", TEAL, sides=sides, sharp=70)
    return P


def arch(w, h, n=10):
    return [(-w, 0), (w, 0), (w, h)] + [(w * math.cos(q), h + w * math.sin(q)) for q in [math.pi * i / n for i in range(1, n)]] + [(-w, h)]


def circ(r, n=20): return [(r * math.cos(2 * math.pi * k / n), r * math.sin(2 * math.pi * k / n)) for k in range(n)]


def slab(pts, z, m, a, mat, col, glow=False):
    """Flat face at z, front = +z of m."""
    bm = bmesh.new()
    f = bm.faces.new([bm.verts.new((x, y, z)) for x, y in pts])
    bm.normal_update()
    if f.normal.z < 0:
        bmesh.ops.reverse_faces(bm, faces=[f])
    n = m.to_3x3() @ V((0, 0, 1))
    a.add(bm, mat, col, m, glow=glow, normals=lambda co: n)


def window(a, m, r, col=BRASS):
    """Round warm window, front = +z."""
    slab(circ(r), .25, m, a, "Glow", "#FFD98A", True)
    a.add(tube(ringz(r * 1.08, .2, 24), r * .2, 8, closed=True), "Bronze", col, m)
    a.add(box((r * .16, r * 2, .4), .05), "Bronze", col, m @ T((0, 0, .3)))
    a.add(box((r * 2, r * .16, .4), .05), "Bronze", col, m @ T((0, 0, .3)))


def door(a, m, w, h, col=TEAL):
    """Little plumber's door, front = +z, foot at y = 0."""
    slab(arch(w, h), .35, m, a, "Planks", col)
    a.add(tube([(x * 1.12, y * 1.04, .3) for x, y in arch(w, h)], w * .16, 7, closed=True), "Bronze", BRASS, m)
    a.ball(m @ V((w * .55, h * .62, .8)), w * .13, "Bronze", BRASSL, sub=2)
    slab([(x, h * 1.02 + y) for x, y in circ(w * .34, 14)], .5, m, a, "Glow", "#FFD98A", True)
    a.add(box((w * 2.8, .8, 2.4), .2), "StoneFace", STONE, m @ T((0, -.3, .9)))


def mooncol(side):
    c, b, l, d = rgb(CREAM), rgb(BUTTER), rgb(LAV), rgb(DEEP)
    def f(co, n):
        k = .5 + .5 * noise.noise(co * .03 + V((3, 1, 0)))
        q = c + (b - c) * (.25 + .6 * k)
        dark = smooth(.75, 0, abs(n.z)) * smooth(.45, -.9, n.y) * .9 + (.35 if side < 0 else 0)
        for cx, cy, r in (CRATERS if side > 0 else BACKCR):
            e = math.hypot(co.x - cx, co.y - cy) / r
            if e < 1:
                dark += .42 * (1 - e ** 3)
        dark = min(1, max(0, dark + .12 * noise.noise(co * .07)))
        q = q + (l - q) * min(1, dark * 1.15)
        return q + (d - q) * max(0, dark - .62) * .9
    return f


def moon(a):
    """The crescent: 244 tall, inner radius 80, running track 32 wide up its inside."""
    a.ground, a.ao, a.ao_amt = False, 16, .4
    nt, ns = 210, 36
    sv = [math.sin(math.pi / 2 * j / ns) ** 1.15 for j in range(ns + 1)]
    for side in (1, -1):
        bm = grid(lambda u, v: flank(u, sv[round(v * ns)], side), nt, ns)
        sheet3(a, bm, "Plain", mooncol(side), lambda p, side=side: V((0, 0, side)) + (p - V((D, 0, 0))) * .004, grad=0)
    def track(u, v):
        x, y = inner(u)
        w = flank(u, 0, 1).z
        return (x, y, lerp(-w, w, v))
    c1, c2, l = rgb("#FFF6DC"), rgb("#FFE9B4"), rgb(LAV)
    def tcol(co, n):
        th = (math.degrees(math.atan2(co.x, -co.y)) + 90) % 360 - 90
        q = c1 if int((th + 360) // 7.5) % 2 else c2
        return q + (l - q) * (.5 * smooth(9, 16, abs(co.z)) + .25 * smooth(60, 190, th))
    sheet3(a, grid(track, 240, 12), "Plain", tcol, lambda p: V((-p.x, -p.y, 0)), grad=0)


def loop_pt(th, h, z): return V(((RI - h) * math.sin(math.radians(th)), -(RI - h) * math.cos(math.radians(th)), z))


def looppipes(a):
    """The track's two kerbs are the moon's water mains; star studs down the middle show the way up."""
    a.ground = False
    for s in (-1, 1):
        for th0, th1 in ((-12, 60), (60, 132), (132, 206)):
            a.tube([loop_pt(lerp(th0, th1, i / 40), 1.5, s * 17.6) for i in range(41)], 2.1, "Bronze", BRASS, sides=12, sharp=70)
        for k in range(15):
            th = -10 + k * 15.3
            p, q = loop_pt(th, 1.5, s * 17.6), loop_pt(th + 1, 1.5, s * 17.6)
            coupling(a, p, q - p, 2.1, [COPPER, TEAL][k % 2], 1.6, ["Bronze", "Plain"][k % 2])
        for th, e in ((-12, -1), (206, 1)):                  # each main dives into the moon
            a.tube(spline([loop_pt(th, 1.5, s * 17.6), loop_pt(th + 4 * e, 1, s * 17.4), loop_pt(th + 7 * e, -6, s * 15)], 8), 2.1, "Bronze", BRASS, sides=12, sharp=70)
    for k in range(25):
        th = 8 + k * 7.5
        m = Matrix.Translation(loop_pt(th, .12, 0)) @ Matrix.Rotation(math.radians(th), 4, "Z") @ Matrix.Rotation(-math.pi / 2, 4, "Y") @ Matrix.Rotation(-math.pi / 2, 4, "X")
        a.add(star5(1.5, 0, .28), "Glow", STARL, m, glow=True, sharp=20)


def moonpipes(a):
    """What the works is for: furnace -> boiler -> up the moon -> out along the jib to the great star. Doors, windows and ladders beside it."""
    a.ground = False
    def on(x, y, up=2.6): return (x, y, fz(x, y) + up)
    pipe(a, [(-22, -69, 13), (-16, -75, 17), on(0, -87, 4), on(20, -93, 3.4), on(44, -94, 3), on(62, -82, 3), (70, -66, 34)], 3.2, 60)
    pipe(a, [(126, -19, 29), (127, -10, 30), on(128, 2, 3), on(129, 16, 3), on(140, 34, 3), on(128, 64, 3), on(100, 82, 3), on(66, 94, 3), on(30, 101, 3), on(2, 98, 3), (-22, 92, 10), (-36, 87, 3)], 3.2, 110)
    pipe(a, [on(159, -40, 2), on(161, -14, 2), on(160, 12, 2), on(152, 34, 2), on(140, 36, -3)], 2, 50, col=TEALD, mat="Plain", ccol=BRASSL, sleeve=False)
    for x, y, r in ((62, 108, 3.2), (150, 58, 3), (30, -98, 2), (140, -90, 2.4), (44, 88, 2.2), (164, 30, 2.4), (90, 106, 2.4)):
        window(a, T((x, y, fz(x, y) + .5)), r)
    for x, y, c in ((140, 3, CORAL), (88, 60, TEAL), (14, 88, CORAL)):
        door(a, T((x, y, fz(x, y) + .9)), 2.4, 3.6, c)
    for x, y, h in ((148, -2, 24), (80, 60, 22)):            # ladders between them
        z = max(fz(x, y + h * k / 4) for k in range(5)) + .9
        for s in (-1.3, 1.3):
            a.cyl((x + s, y, z), (x + s, y + h, z), .28, "Bronze", BRASSL, seg=7, bev=.05)
        for k in range(int(h / 2)):
            a.cyl((x - 1.3, y + 1 + k * 2, z), (x + 1.3, y + 1 + k * 2, z), .2, "Bronze", BRASSL, seg=6, bev=.03)
    # back flank: one long main, the side nobody looks at
    P = [(-20, -74, -22), (20, -92, fz(20, -92, -1) - 3), (70, -84, fz(70, -84, -1) - 3), (124, -40, fz(124, -40, -1) - 3), (140, 20, fz(140, 20, -1) - 3), (104, 70, fz(104, 70, -1) - 3), (60, 88, fz(60, 88, -1) + 4)]
    pipe(a, P, 3, 90, sleeve=False)


def moonface(a):
    """Fast asleep: two closed eyes, a small smile and rosy cheeks on the front flank."""
    a.ground = False
    cx, cy = 102, 25
    def line(f, r, n=18, up=.5):
        P = [f(i / (n - 1)) for i in range(n)]
        a.tube([(x, y, fz(x, y) + up) for x, y in P], [r * .55, r, r, r, r * .55], "Plain", INK, sides=8, sharp=80)
    for s in (-1, 1):
        ex = cx + s * 15
        line(lambda t: (ex - 7 + 14 * t, cy + 1.5 - 5.2 * math.sin(math.pi * t)), 1.15)
        for k in (-1, 0, 1):
            x0, y0 = ex + k * 4.6, cy + 1.5 - 5.2 * math.cos(k * 4.6 / 7 * math.pi / 2) - .4
            line(lambda t: (x0 + k * 2.2 * t, y0 - 3.4 * t), .75, 6)
        bx, by = cx + s * 21, cy - 12
        bm = bmesh.new()
        c = bm.verts.new((bx, by, fz(bx, by) + .9))
        rr = [bm.verts.new((bx + 5.6 * math.cos(q), by + 3.8 * math.sin(q), fz(bx + 5.6 * math.cos(q), by + 3.8 * math.sin(q)) + .6)) for q in [2 * math.pi * k / 24 for k in range(24)]]
        for i in range(24):
            bm.faces.new((c, rr[i], rr[(i + 1) % 24]))
        sheet3(a, bm, "Plain", "#FFB9A0", lambda p: V((0, 0, 1)), grad=0)
    line(lambda t: (cx - 5 + 10 * t, cy - 10 - 3.4 * math.sin(math.pi * t)), 1)


# ------------------------------------------------------------------ the dock
def dockisle(a):
    t, b = island(38, 46, 5, None, None, .09)
    g1, g2 = rgb("#8FCFA6"), rgb("#C2E7A8")
    a.ground = False
    sheet3(a, t, "Grass", lambda co, n: g1 + (g2 - g1) * (.5 + .5 * noise.noise(co * .09)), lambda p: V((0, 1, 0)), grad=0)
    sheet3(a, b, "Rock", rockcol("#C9B4DA", "#E6D6E6", "#6F62A4"), lambda p: V((p.x, -6, p.z)), grad=0)
    rng = random.Random(3)
    for i in range(11):                                      # stepping flagstones from the home pipe to the jetty
        a.add(lathe([(0, -.4), (2.9, -.4), (3.1, 0), (2.8, .35), (0, .4)], 9), "Flagstone", STONE, T((2.2 * math.sin(i * .9), 0, 24 - i * 4.6), (0, rng.uniform(0, 90), 0), (1.25, 1, .72)), jitter=.12, sharp=30)


def plank(a, lo, hi, col, seed=0): a.span(lo, hi, "Wood", col, bev=.16, jitter=.12, seed=seed)


def jetty(a):
    """Pier 13 wide from z = 0 to z = -40, deck top y = 1, hanging off the isle on braced posts."""
    a.ground = False
    for i in range(16):
        z = -i * 2.5
        plank(a, (-6.5 + (i % 3) * .15, .2, z - 2.36), (6.5 - (i % 2) * .2, 1, z), [WOOD, WOODL, WOOD][i % 3], i)
    for s in (-1, 1):
        a.span((s * 5 - .7, -1.2, -40), (s * 5 + .7, .2, 2), "Wood", WOODD, bev=.2, cuts=8)
        for i, z in enumerate((-2, -14, -26, -39)):
            a.cyl((s * 6.6, -7 if i else -3, z), (s * 6.6, 4.8, z), .85, "Wood", WOODD, r2=.75, seg=12)
            a.lathe([(0, 0), (1.15, 0), (1.15, .6), (.5, 1.2), (0, 1.3)], "Bronze", BRASSL, p=(s * 6.6, 4.7, z), seg=12)
            if i:
                a.cyl((s * 6.2, -6, z), (0, -1, z + 7), .5, "Wood", WOODD, seg=8)
                p, q = V((s * 6.6, 4.2, z + (12 if i < 3 else 13))), V((s * 6.6, 4.2, z))
                a.tube([p.lerp(q, k / 8) - V((0, 1.5 * math.sin(math.pi * k / 8), 0)) for k in range(9)], .22, "Weave", "#E9D3A6", sides=6)


def cabin(a):
    """Plumber's cabin, 20 x 16, walls 10 high, flat roof deck with an open hatch at (4, 2). Front = +z. Colliders come from the builder."""
    W = "#F3E2C4"
    for x0, x1, z0, z1 in ((-10, 10, -8, -7), (-10, 10, 7, 8), (-10, -9, -7, 7), (9, 10, -7, 7)):
        a.span((x0, 0, z0), (x1, 10, z1), "Planks", W, bev=.15, cuts=4)
    for x in (-10, 10):
        for z in (-8, 8):
            a.box((x * .99, 5.2, z * .99), (1.6, 10.6, 1.6), "Wood", WOODD, bev=.3, cuts=4)
    a.span((-9, 0, -7), (9, .4, 7), "Wood", WOOD, bev=.1, cuts=5)
    for lo, hi in (((-11.4, 10, -9.4), (1, 11.2, 9.4)), ((7, 10, -9.4), (11.4, 11.2, 9.4)), ((1, 10, -9.4), (7, 11.2, -1)), ((1, 10, 5), (7, 11.2, 9.4))):
        a.span(lo, hi, "Plain", TEAL, bev=.3, cuts=5)
    a.add(tube([(1, 11.3, -1), (7, 11.3, -1), (7, 11.3, 5), (1, 11.3, 5)], .45, 6, closed=True), "Bronze", BRASS)
    a.add(box((6.4, .5, 6.2), .15), "Wood", WOODL, T((4, 13.6, -2.4), (-62, 0, 0)))          # the hatch, thrown open
    door(a, T((-4, .3, 8)), 2.3, 4.4, CORAL)
    window(a, T((4.6, 5.6, 8)), 1.9)
    window(a, T((-10, 5.6, 0), (0, -90, 0)), 1.9)
    pipe(a, [(-7, 9, -4), (-7, 15, -4), (-6.4, 18, -3.4), (-4, 19, -2), (-2, 18.4, -1)], 1.3, 18, every=5, sleeve=False)
    a.cyl((8.6, 11, -6.6), (8.6, 19, -6.6), .25, "Bronze", BRASSD, seg=8)                    # weathervane: a golden banana, the clue
    a.tube([(8.6 + 2.6 * math.cos(q), 20.4 + 2.2 * math.sin(q), -6.6) for q in [math.pi * (1.08 + .84 * k / 9) for k in range(10)]], [.15, .6, .75, .6, .15], "Plain", "#FFD43F", sides=8, sharp=70)
    a.box((-5.6, 2.6, -4.4), (6, 1, 4.4), "Weave", "#5E93B4", bev=.4)                         # bunk, shelf and stores inside
    a.box((-5.6, 1.2, -4.4), (6.4, 1.8, 4.8), "Wood", WOODD, bev=.2)
    for i in range(3):
        a.lathe([(0, 0), (.9, 0), (1.1, 1.2), (.7, 2.2), (0, 2.2)], "Plain", [CORAL, TEAL, "#E9B44C"][i], p=(-8 + i * 2.2, 6.2, -6.2), seg=14)
    a.span((-9, 5.6, -7), (-2, 6.2, -5.2), "Wood", WOODL, bev=.1)


def telescope(a):
    """Giant telescope you walk up: foot at (0, 0, 0), barrel climbs toward -z at 20 degrees, 41 long. The tread's top = the pivot line."""
    a.ground = False
    m = T((0, 0, 0), (20, 0, 0))
    q = m @ T((0, -4.6, 0), (-90, 0, 0))
    a.add(lathe([(0, -2), (1.8, -2), (2.2, 2), (3, 2.4), (3, 17), (3.6, 17), (3.6, 29), (4.3, 29.4), (4.3, 41), (4.8, 41), (4.8, 43), (4.1, 43), (4, 34), (0, 34)], 30), "Bronze", BRASS, q, sharp=35)
    for y, r, c in ((2.4, 3.2, COPPER), (17, 3.8, COPPER), (29.2, 4.5, COPPER), (42, 4.9, BRASSL)):
        a.add(tube(ring(r, y, 30), .5, 8, closed=True), "Bronze", c, q)
    a.add(lathe([(3, 6), (3.25, 6), (3.25, 13), (3, 13), (3, 6)], 30), "Plain", TEAL, q, sharp=40)
    a.add(lathe([(0, 39), (3.8, 38.6), (0, 40.6)], 28), "Glow", "#CDEFFF", q, glow=True)
    for i in range(20):
        a.add(box((5.4, .5, 1.5), .14), "Wood", [WOODL, WOOD][i % 2], m @ T((0, -.25, -1.2 - i * 2.05)), jitter=.1, seed=i)
    for s in (-1, 1):
        a.add(tube([(s * 3, .1, -.4), (s * 3, .1, -41)], .35, 7), "Bronze", BRASSL, m)
        a.cyl((s * 6, -.2, -15), (s * 2.6, 3, -18), .7, "Wood", WOODD, seg=10)               # trestle legs
        a.cyl((s * 5.6, -7, -20), (s * 3, 6, -28), .7, "Wood", WOODD, seg=10)
    a.add(gearmesh(3.4, 12, 1), "Bronze", BRASSL, T((4.4, 3.4, -18), (0, 0, 90)), sharp=30)


def netrack(a):
    """Star-catcher nets drying on a rack, one with a catch in it. 16 wide."""
    for s in (-1, 1):
        a.cyl((s * 7, 0, 0), (s * 6.4, 10, 0), .5, "Wood", WOODD, seg=10)
    a.cyl((-7.6, 9.6, 0), (7.6, 9.6, 0), .45, "Wood", WOOD, seg=10)
    for i, x in enumerate((-4.6, 0, 4.6)):
        a.cyl((x, .2, 2.4), (x, 9.4, .6), .22, "Wood", WOODL, seg=8)
        c = V((x, 12, 0))
        a.add(tube(ringz(2.1, .4, 22, c.x, c.y), .2, 6, closed=True), "Bronze", BRASSL)
        for k in range(8):
            q = math.pi * k / 4
            a.tube([(c.x + 2.1 * math.cos(q), c.y + 2.1 * math.sin(q), .4), (c.x + 1.5 * math.cos(q), c.y - .5 + 1.5 * math.sin(q), -1.6), (c.x, c.y - 1.2, -3)], .08, "Weave", "#F4E9D0", sides=5)
        if i == 1:
            a.add(star5(1.3, 0, .7), "Glow", STARL, T((c.x, c.y - .6, -1.4)), glow=True, sharp=20)


def barrel(a):
    """Barrel of starlight, 4.2 high, lid off."""
    a.lathe([(0, 0), (1.7, 0), (2.15, 1.2), (2.25, 2.1), (2.15, 3), (1.8, 4.2), (1.5, 4.2), (1.5, 3.7), (0, 3.7)], "Wood", lambda co, n: rgb([WOOD, WOODL][int((math.atan2(co.z, co.x) + 4) * 3) % 2]), seg=24, sharp=40)
    for y, r in ((.8, 2.05), (3.3, 2.1)):
        a.add(tube(ring(r, y, 24), .2, 6, closed=True), "Bronze", TEALD)
    a.lathe([(0, 3.8), (1.45, 3.8), (0, 4.3)], "Glow", STARL, seg=16, glow=True)


def crate(a):
    """4.4 cube."""
    a.span((-2, .2, -2), (2, 4.2, 2), "Planks", WOOD, bev=.1)
    for x in (-1.95, 1.95):
        for z in (-1.95, 1.95):
            a.box((x, 2.2, z), (.7, 4.4, .7), "Wood", WOODD, bev=.12)
    for y in (.35, 4.05):
        for s in (-1.95, 1.95):
            a.box((0, y, s), (4.4, .7, .7), "Wood", WOODD, bev=.12)
            a.box((s, y, 0), (.7, .7, 4.4), "Wood", WOODD, bev=.12)
    for s in (-1, 1):
        a.add(star5(1.1, 0, .25), "Bronze", BRASSL, T((0, 2.2, s * 2.05)), sharp=20)


def homegate(a):
    """The pipe you came in by: an elbow out of the ground, mouth r 6 facing -z, centre 7.6 high."""
    P = spline([(0, -4, 9), (0, 3, 9), (0, 7, 6.4), (0, 7.6, 2), (0, 7.6, 0)], 18)
    a.add(tube(P, 6, 24), "Bronze", BRASS, sharp=60)
    for i in (5, 10):
        coupling(a, P[i], P[i + 1] - P[i - 1], 6, COPPER, 1.3)
    m = T((0, 7.6, 0), (90, 0, 0))
    a.add(lathe([(5.2, -3.4), (7, -3.4), (7.4, -2.8), (7.4, -.6), (7, 0), (5.2, 0), (5.2, -3.4)], 32), "Bronze", BRASSL, m, sharp=35)
    a.add(tube(ring(7.45, -1.7, 32), .45, 7, closed=True), "Plain", TEAL, m)
    rivets(a, [(7 * math.cos(q), 7.6 + 7 * math.sin(q), -3.5) for q in [math.pi * k / 6 for k in range(12)]])
    a.lathe([(0, 0), (8.6, 0), (8.2, 1.2), (6.6, 1.6), (0, 1.6)], "StoneFace", STONE, p=(0, -.2, 9), seg=24)


# ------------------------------------------------------------------ planets (ghost meshes over ball colliders)
def bmball(r, sub=1, bump=None):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    for v in bm.verts:
        v.co = v.co * (r + (bump(v.co) if bump else 0))
    return bm


def garden(a):
    """Radius 15: a lawn rolled into a ball, with a path right round it."""
    a.ground, a.ao = False, 3
    g1, g2, g3, e = rgb("#7FC25C"), rgb("#B9E07A"), rgb("#4E9A58"), rgb("#E9CF9C")
    def col(co, n):
        u = co.normalized()
        pd = abs(u.x * .94 + u.z * .34 + .06 * math.sin(math.atan2(u.y, u.z) * 3))
        k = .5 + .5 * noise.noise(u * 3.2)
        q = g1 + (g2 - g1) * k
        q = q + (g3 - q) * .5 * smooth(.2, .6, noise.noise(u * 5 + V((4, 0, 0))))
        return e * (1 - .12 * k) if pd < .085 else (q * .86 if pd < .11 else q)
    a.add(bmball(15, 5, lambda u: .22 * noise.noise(u * 4)), "Grass", col, sharp=80, grad=0)
    rng = random.Random(8)
    for i in range(46):                                      # flowers and tufts all round
        u = V((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
        if abs(u.x * .94 + u.z * .34) < .16:
            continue
        m = Matrix.Translation(u * 15.05) @ along(u)
        if i % 2:
            for k in range(5):
                q = k * 1.256
                a.add(bmball(.34), "Plain", [CORAL, "#FFF6E0", "#C79BEA"][i % 3], m @ T((.4 * math.cos(q), .7, .4 * math.sin(q)), (0, 0, 0), (1, .45, 1)), sharp=80)
            a.add(bmball(.28), "Plain", "#FFD43F", m @ T((0, .82, 0)), sharp=80)
        else:
            for k in range(4):
                q = k * 1.6 + i
                a.add(lathe([(.26, 0), (.16, .8), (0, 1.5)], 5), "Plain", "#5DAE57", m @ T((.35 * math.cos(q), 0, .35 * math.sin(q)), (16 * math.sin(q), 0, -16 * math.cos(q))), sharp=60)


def candy(a):
    """Radius 13: a swirled boiled sweet with an icing cap that drips."""
    a.ground, a.ao = False, 3
    c = ["#FF8F86", "#FFF2E4", "#8ADBCB", "#FFF2E4"]
    for k in range(8):                                       # eight swirled stripes, each its own crisp-edged strip
        def strip(u, v, k=k):
            t, p = 2 * math.pi * ((k + u) / 8 + .3 * math.cos(math.pi * v)), math.pi * v
            return (13 * math.sin(p) * math.cos(t), 13 * math.cos(p), 13 * math.sin(p) * math.sin(t))
        sheet3(a, grid(strip, 6, 40), "Plain", c[k % 4], lambda p: p, grad=0)
    def ice(u, v):
        t = 2 * math.pi * u
        p = v * (.62 + .16 * math.sin(t * 5) + .07 * math.sin(t * 8 + 1))
        r = 13.05 + .75 * (1 - v ** 6)
        return (r * math.sin(p) * math.cos(t), r * math.cos(p), r * math.sin(p) * math.sin(t))
    sheet3(a, grid(ice, 60, 10, closed_u=True), "Plain", lambda co, n: rgb("#FFFBF2") * (1 - .05 * noise.noise(co * .5)), lambda p: p, grad=0)
    rng = random.Random(5)
    for i in range(40):                                      # sprinkles on the icing
        t, p = rng.uniform(0, 6.28), rng.uniform(.05, .5)
        u = V((math.sin(p) * math.cos(t), math.cos(p), math.sin(p) * math.sin(t)))
        a.add(tube([(-.5, 0, 0), (.5, 0, 0)], .17, 6), "Plain", [CORAL, TEAL, "#E9B44C", "#A77BEA"][i % 4], Matrix.Translation(u * 13.9) @ along(u) @ Matrix.Rotation(i * 1.3, 4, "Y"))


def ringplanet(a):
    """Radius 12: banded lavender giant with one storm."""
    a.ground = False
    rows = [(.0, "#8E7BE0"), (.16, "#B7A4F2"), (.3, "#6FB9D8"), (.4, "#CDBDF7"), (.53, "#7F6CD0"), (.64, "#F3C9B4"), (.7, "#9C88E6"), (.84, "#A9D9E8"), (1, "")]
    for (v0, c), (v1, _) in zip(rows, rows[1:]):              # latitude bands, each bulging a little
        def band(u, v, v0=v0, v1=v1):
            t, p = 2 * math.pi * u, math.pi * lerp(v0, v1, v)
            r = 11.85 + .35 * math.sin(math.pi * v)
            p += .035 * math.sin(p) * math.sin(t * 3)
            return (r * math.sin(p) * math.cos(t), r * math.cos(p), r * math.sin(p) * math.sin(t))
        sheet3(a, grid(band, 48, 5, closed_u=True), "Plain", c, lambda p: p, grad=0)
    m = along((.6, .3, .74))
    for r, h, c in ((3.6, 11.75, "#FFE3CC"), (2.5, 11.95, "#F2A98A"), (1.3, 12.05, "#FFE3CC")):                       # one storm
        a.add(lathe([(0, 0), (r, 0), (r * .8, .35), (0, .5)], 24), "Plain", c, m @ T((0, h - r * r / 25, 0), (0, 0, 0), (1.5, 1, 1)), sharp=80)


def ringseg(a):
    """15 degrees of the planet's ring, radius 28.5 to 38.5, centred on -z; origin = the ring's centre, running surface y = 0."""
    a.ground = False
    h = math.radians(7.5) - .006
    def seg(r0, r1, y0, y1, mat, col):
        bm = bmesh.new()
        L = [[bm.verts.new((r * math.sin(-h + h * i / 3), y, -r * math.cos(-h + h * i / 3))) for r, y in ((r0, y1), (r1, y1), (r1, y0), (r0, y0))] for i in range(7)]
        for A, C in zip(L, L[1:]):
            for k in range(4):
                bm.faces.new((A[k], A[(k + 1) % 4], C[(k + 1) % 4], C[k]))
        bm.faces.new(L[0][::-1])
        bm.faces.new(L[-1])
        a.add(bm, mat, col, sharp=30)
    seg(29.4, 33.3, -1.3, 0, "Plain", "#F1E6FF")
    seg(33.5, 37.6, -1.3, 0, "Plain", "#CDBDF7")
    seg(28.5, 29.4, -1.6, .55, "Bronze", BRASS)
    seg(37.6, 38.5, -1.6, .55, "Bronze", BRASS)
    a.add(star5(1.2, 0, .2), "Glow", STARL, T((0, .04, -33.4), (90, 0, 0)), glow=True, sharp=20)


def tinyhouse(a):
    """Doll-sized plumber's cottage, 7 wide, 9 high."""
    a.span((-3, -1, -2.6), (3, 4, 2.6), "Stucco", "#FFF2DC", bev=.4)
    for s in (-1, 1):
        a.add(box((4.9, .7, 6.6), .25), "Plain", CORAL, T((s * 1.9, 5.3, 0), (0, 0, -s * 38)))
    a.cyl((1.8, 5.2, -1), (1.8, 8.4, -1), .5, "Bronze", BRASS, seg=12)
    a.lathe([(.4, 0), (.8, 0), (.8, .5), (.4, .5), (.4, 0)], "Bronze", COPPER, p=(1.8, 8.2, -1), seg=12)
    door(a, T((-1, 0, 2.6)), .85, 1.7, TEAL)
    window(a, T((1.5, 2, 2.6)), .75)
    window(a, T((0, 2.2, -2.6), (0, 180, 0)), .75)


def tinytree(a):
    a.tube([(0, -1, 0), (.3, 1.6, 0), (0, 3.4, 0)], [.6, .4], "Bark", "#9A6B4A", sides=8)
    a.ao = 0
    foliage(a, [(V((0, 4.8, 0)), (2.4, 2, 2.4)), (V((.5, 6.6, .2)), (1.6, 1.4, 1.6))], "#D2EE8C", "#8CCB62", "#4C9255", leaf=.8, seed=2)


def candycane(a):
    P = spline([(0, -1, 0), (0, 4, 0), (0, 6.6, 0), (1, 8.1, 0), (2.5, 8, 0), (3.1, 6.6, 0)], 40)
    r, w = rgb("#EE5B5B"), rgb("#FFF8EC")
    a.tube(P, .62, "Plain", lambda co, n: r if (co.y * .9 + math.atan2(n.z, n.x) / math.pi) % 2 < 1 else w, sides=14, sharp=80)


# ------------------------------------------------------------------ the yard on the lower horn
def yarddeck(a):
    """34 (x) by 72 (z) timber yard, top y = 0, on posts; origin = centre."""
    a.ground = False
    for i in range(24):
        z, c = -36 + i * 3, -1 + (i % 3) * 2
        plank(a, (-16.95, -1, z + .06), (c - .05, 0, z + 2.94), [WOOD, WOODL, "#C88A55"][i % 3], i * 2)
        plank(a, (c + .05, -1, z + .06), (16.95, 0, z + 2.94), [WOOD, WOODL, "#C88A55"][(i + 1) % 3], i * 2 + 1)
    for x in (-14, 0, 14):
        a.span((x - .8, -2.6, -36), (x + .8, -1, 36), "Wood", WOODD, bev=.25, cuts=10)
    for x in (-14, 14):
        for z in (-31, -15, 15, 31):
            far = abs(z) > 20
            a.cyl((x, -7 if far else -14, z), (x, -2.4, z), 1.1, "Wood", WOODD, seg=12)
            if far:
                a.cyl((x, -6.4, z), (x, -13, math.copysign(15, z)), .9, "Wood", WOODD, seg=10)
    for s in (-1, 1):                                        # end rails
        for x in (-16.4, -5.5, 5.5, 16.4):
            a.cyl((x, -1, s * 35.3), (x, 4, s * 35.3), .5, "Bronze", BRASS, seg=10)
        for y in (2, 3.8):
            a.cyl((-16.6, y, s * 35.3), (16.6, y, s * 35.3), .32, "Bronze", BRASSL, seg=8)


def ramp(a):
    """Plank chute from the yard's edge (0, 0, 0) down to (-z) 18, 11 lower, 14 wide."""
    a.ground = False
    m = T((0, 0, 0), (-math.degrees(math.atan2(11, 18)), 0, 0))
    L = math.hypot(11, 18)
    for i in range(9):
        a.add(box((14, .9, L / 9 - .1), .15), "Wood", [WOOD, WOODL][i % 2], m @ T((0, -.45, -(i + .5) * L / 9)), jitter=.1, seed=i)
    for s in (-1, 1):
        a.add(box((.9, 2, L), .25), "Wood", WOODD, m @ T((s * 7.1, -.2, -L / 2)))


def furnace(a):
    """Where fallen stars are melted: pot-bellied, glowing grate toward +z, hopper on top. Ledge at y = 13, r 7.4."""
    a.lathe([(0, 0), (8.4, 0), (8.4, 2), (7.6, 2.8), (0, 2.8)], "StoneFace", "#B9A0B4", seg=28)
    a.lathe([(0, 2.6), (6, 2.6), (7.6, 4.6), (8.1, 7), (7.5, 10), (6, 12), (0, 12)], "Bronze", lambda co, n: rgb(COPPER) * (1 + .1 * noise.noise(co * .4)), seg=40, sharp=60)
    for y, r in ((4, 7.3), (10.4, 7.4)):
        a.add(tube(ring(r, y, 40), .5, 8, closed=True), "Bronze", BRASSL)
    a.lathe([(0, 11.8), (7.4, 11.8), (7.6, 12.4), (7.4, 13), (0, 13)], "Bronze", BRASS, seg=36, sharp=35)
    m = T((0, 3.4, 7.4))
    slab(arch(3, 2.6), .7, m, a, "Glow", "#FFC24A", True)
    a.add(tube([(x * 1.14, y * 1.06, .7) for x, y in arch(3, 2.6)], .6, 8, closed=True), "Bronze", BRASSL, m)
    for x in (-1.8, -.6, .6, 1.8):
        a.cyl((x, 3.5, 8.5), (x, 8.2, 8.5), .24, "Bronze", "#5B3B2A", seg=7, bev=.04)
    pipe(a, [(-4.4, 12.6, -3), (-4.4, 19, -3), (-5, 23, -3), (-8, 25, -3), (-10, 24, -3)], 1.7, 24, every=6, sleeve=False)
    a.lathe([(2, 0), (3.6, 3.4), (4, 3.4), (4, 4), (3.4, 4), (1.6, .2), (2, 0)], "Plain", TEAL, p=(3.6, 12.8, -3.2), seg=24, sharp=40)
    for i in range(5):
        q = i * 1.26
        a.add(star5(1.3, 0, .7), "Glow", STARL, T((3.6 + 1.5 * math.cos(q), 16.9 + (i % 2) * .7, -3.2 + 1.5 * math.sin(q)), (30 * math.cos(q), i * 50, 30)), glow=True, sharp=20)
    for s in (-1, 1):                                        # gauges
        g = T((s * 5.6, 7.6, 6), (0, s * 42, 0))
        slab(circ(1.2, 18), .3, g, a, "Plain", "#FFF8EA")
        a.add(tube(ringz(1.3, .25, 20), .26, 7, closed=True), "Bronze", BRASSL, g)
        a.add(box((.18, 1.1, .1), .02), "Plain", CORAL, g @ T((.25, .3, .4), (0, 0, -35)))


def workshop(a):
    """Pipe workshop, 14 x 11, 12 high, racks of pipe on its side. Front = +z."""
    a.span((-7, 0, -5.5), (7, 8, 5.5), "Planks", "#F3E2C4", bev=.2, cuts=4)
    for x in (-7, 7):
        for z in (-5.5, 5.5):
            a.box((x, 4.2, z), (1.2, 8.6, 1.2), "Wood", WOODD, bev=.25)
    n = 16
    P = [(8.2 * math.cos(math.pi * k / n), 7.6 + 4.6 * math.sin(math.pi * k / n)) for k in range(n + 1)]
    for j in range(5):                                       # striped barrel roof
        bm = bmesh.new()
        L = [[bm.verts.new((x, y, z)) for x, y in P] for z in (-6.8 + j * 2.72, -6.8 + (j + 1) * 2.72 - .02)]
        bm.faces.new(L[0])
        bm.faces.new(L[1][::-1])
        for k in range(n + 1):
            q = (k + 1) % (n + 1)
            bm.faces.new((L[0][k], L[1][k], L[1][q], L[0][q]))
        a.add(bm, "Plain", [TEAL, "#FFF2DC"][j % 2], sharp=40)
    for z in (-6.8, 6.8):
        a.add(tube([(x, y, z) for x, y in P], .4, 7), "Bronze", BRASS)
    door(a, T((-2.6, 0, 5.6)), 2, 3.8, CORAL)
    window(a, T((3.4, 4.6, 5.6)), 1.6)
    for i in range(6):
        x, y = 8.4 + (i % 2) * 1.4, 1.2 + (i // 2) * 1.6
        a.cyl((x, y, -5), (x, y, 5), .7, ["Bronze", "Plain"][i % 2], [BRASS, TEAL][i % 2], seg=14)
    a.box((9.1, .3, 0), (4, .6, 8), "Wood", WOODD, bev=.15)


def mouth(col, rim, sleeve):
    def f(a):
        """Upright warp pipe: rim top y = 0 so it can be set by its mouth, inner r 4.8, body down to y = -9."""
        a.ground = False
        dark, c1, c2 = rgb("#2C1D33"), rgb(col), rgb(rim)
        a.lathe([(5.2, -9), (5.2, -3.2), (6.4, -2.9), (6.7, -2.4), (6.7, -.5), (6.2, 0), (5.1, 0), (4.8, -.4), (4.8, -3), (4.8, -6), (4.8, -9)], "Bronze",
                lambda co, n: (c2 if co.y > -3.1 else c1) if math.hypot(co.x, co.z) > 4.95 else dark + (c2 - dark) * max(0, 1 + co.y / 3) * .6, seg=36, sharp=35)
        a.add(tube(ring(6.75, -1.45, 36), .42, 7, closed=True), "Plain", sleeve)
        rivets(a, [(5.7 * math.cos(q), -.02, 5.7 * math.sin(q)) for q in [math.pi * k / 6 for k in range(12)]], .34, rim)
    return f


# ------------------------------------------------------------------ balcony and boiler
def balcony(a):
    """30 (x) by 30 (z), top y = 0, bracketed off the moon's edge (toward -x); origin = centre."""
    a.ground = False
    a.box((0, -1.1, 0), (30, 2, 30), "StoneFace", STONE, bev=.5, cuts=5)
    a.box((0, -1.2, 0), (31, 1, 31), "Bronze", BRASS, bev=.3, cuts=5)
    for i in range(5):
        for j in range(5):
            a.box((-12 + i * 6, -.15, -12 + j * 6), (5.6, .3, 5.6), "Flagstone", ["#FFF1D6", "#E2D2EC"][(i + j) % 2], bev=.12)
    for s in (-1, 1):
        a.tube(spline([(-16, -12, s * 10), (-10, -9, s * 10), (0, -5, s * 10), (11, -2, s * 10)], 14), 1.4, "Bronze", BRASS, sides=10, sharp=70)
    pipe(a, [(-7.5, -4, 1), (-7.5, -8, 1), (-9, -11, 1), (-13, -12, 1), (-18, -12, 1)], 5, 14, every=9, sleeve=False)    # from the second mouth into the boiler
    for x, z in [(14.4, z) for z in range(-14, 15, 4)] + [(x, 14.4) for x in range(-2, 15, 4)]:
        a.lathe([(0, 0), (.7, 0), (.4, .7), (.6, 2), (.35, 3.4), (.65, 4), (0, 4)], "StoneFace", "#FFF1D6", p=(x, 0, z), seg=10)
    a.tube([(14.4, 4.3, -15), (14.4, 4.3, 14.4), (-3, 4.3, 14.4)], .6, "Bronze", BRASSL, sides=8)


def valve(a):
    """Big stop valve: pipe post 7.2 high with a coral hand wheel on its front (+z)."""
    a.lathe([(0, 0), (2.6, 0), (2.6, .8), (1.7, 1.2), (1.7, 6), (2.4, 6.4), (2.4, 7.2), (0, 7.2)], "Bronze", BRASS, seg=22, sharp=40)
    a.cyl((0, 4, 1), (0, 4, 3.6), .6, "Bronze", BRASSD, seg=12)
    a.add(tube(ringz(2.6, 3.4, 28, 0, 4), .42, 8, closed=True), "Plain", CORAL)
    for k in range(5):
        q = 2 * math.pi * k / 5
        a.cyl((0, 4, 3.4), (2.6 * math.cos(q), 4 + 2.6 * math.sin(q), 3.4), .26, "Plain", CORAL, seg=8, bev=.04)


def rrect(w, h, r, n=7):
    out = []
    for cx, cy, q0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        out += [(cx + r * math.cos(math.radians(q0 + 90 * k / n)), cy + r * math.sin(math.radians(q0 + 90 * k / n))) for k in range(n + 1)]
    return out


def stage(a):
    """The boiler: a cutaway window 76 x 46 in a brass casing 88 x 58, with the works inside. Camera side = -z, play plane z = -3."""
    a.ground, a.ao, a.ao_amt = False, 9, .6
    F, BK = -9.5, 13                                          # casing front, back plate
    def frame(w0, h0, r0, w1, h1, r1, z0, z1, mat, col):     # hollow rounded frame
        I, O = rrect(w0, h0, r0), rrect(w1, h1, r1)
        n = len(I)
        bm = bmesh.new()
        R = [[bm.verts.new((x, y, z)) for x, y in P] for P, z in ((I, z1), (I, z0), (O, z0), (O, z1))]
        for A, C in zip(R, R[1:] + R[:1]):
            for k in range(n):
                bm.faces.new((A[k], A[(k + 1) % n], C[(k + 1) % n], C[k]))
        a.add(bm, mat, col, sharp=32)
    frame(77, 47, 7, 88, 58, 12, F + 1.2, BK, "Bronze", BRASS)
    frame(76, 46, 6.5, 80, 50, 8.5, F, F + 1.6, "Bronze", BRASSL)
    frame(84, 54, 10, 89.4, 59.4, 12.6, F + .6, F + 3, "Plain", TEAL)
    P = rrect(82.2, 52.2, 9.6, 5)
    for (x0, y0), (x1, y1) in zip(P, P[1:] + P[:1]):
        m = max(1, round(math.hypot(x1 - x0, y1 - y0) / 5))
        rivets(a, [(lerp(x0, x1, i / m), lerp(y0, y1, i / m), F + 1.2) for i in range(m)], .55)
    # back plates, lit from the molten starlight below
    p1, p2, g = rgb("#33265E"), rgb("#7A5AAB"), rgb("#FFB35A")
    def wall(co, n):
        q = p2 + (p1 - p2) * smooth(-23, 20, co.y)
        return q + (g - q) * .55 * math.exp(-(co.y + 23) / 9)
    for i in range(6):
        for j in range(4):
            x, y, z = -32.5 + i * 13, -17.8 + j * 11.8, BK - 1 - ((i + j) % 2) * .5
            a.box((x, y, z), (12.7, 11.5, 1.6), "Plain", wall, bev=.35, cuts=6, grad=0)
            rivets(a, [(x + sx * 5.4, y + sy * 4.8, z - 1) for sx in (-1, 1) for sy in (-1, 1)], .32, "#A58AD0", "Plain")
    # mid layer: tanks of starlight, pipes, gauges
    for x, h, r in ((-27, 25, 5), (12, 18, 4.2), (27, 14, 4.4)):
        y0 = -24
        a.lathe([(0, 0), (r, 0), (r, h * .3), (r * 1.08, h * .31), (r * 1.08, h * .36), (r * .9, h * .37), (0, h * .37)], "Bronze", BRASSD, p=(x, y0, 8.4), seg=26, sharp=35)
        a.lathe([(0, h * .36), (r * .88, h * .37), (r * .88, h * .8), (0, h * .8)], "Glow", "#FFD777", p=(x, y0, 8.4), seg=24, glow=True)
        for k in range(6):
            q = math.pi * k / 3
            X, Z = x + r * .96 * math.cos(q), 8.4 + r * .96 * math.sin(q)
            a.cyl((X, y0 + h * .36, Z), (X, y0 + h * .82, Z), .3, "Bronze", BRASS, seg=7, bev=.05)
        a.lathe([(0, h * 1.02), (r * .5, h), (r * 1.02, h * .88), (r * 1.06, h * .8), (0, h * .8)], "Bronze", BRASS, p=(x, y0, 8.4), seg=26, sharp=50)
    pipe(a, [(-27, 1, 8.4), (-27, 10, 8.4), (-24, 15, 8.6), (-14, 16, 8.8), (6, 16, 8.8), (12, 12, 8.6), (12, -5, 8.4)], 1.5, 46, every=8)
    pipe(a, [(27, -9, 8.4), (27, 2, 9), (24, 6, 9.4), (16, 6, 9.6), (-6, 6, 9.6), (-12, 2, 9.6), (-12, -24, 9.6)], 1.2, 50, every=7, col=COPPER, ccol=BRASSL, sleeve=False)
    pipe(a, [(-40, 20, 7), (-20, 20.4, 7), (0, 19.6, 7), (18, 20.6, 7), (40, 20, 7)], 1.8, 40, every=10)
    for x, y, r in ((-4, 12, 2.6), (20, 13, 2), (-18, 8, 2)):
        m = T((x, y, 7), (0, 180, 0))
        slab(circ(r, 22), .4, m, a, "Plain", "#FFF8EA")
        a.add(tube(ringz(r * 1.06, .4, 24), r * .16, 7, closed=True), "Bronze", BRASSL, m)
        a.add(box((.3, r * .95, .2), .04), "Plain", CORAL, m @ T((r * .2, r * .26, .6), (0, 0, -38)))
    # what you stand on (the numbers are the 2D section's items)
    for x, y, w, h in ((-31, -19, 14, 3), (18, -6, 9, 2), (31, 7, 14, 2)):     # riveted girders
        a.box((x, y, -3), (w, h, 8), "Bronze", BRASSD, bev=.35, cuts=4)
        a.box((x, y + h / 2 - .22, -3), (w + .5, .5, 8.5), "Plain", TEAL, bev=.18)
        k = round(w / 2.4)
        rivets(a, [(x - w / 2 + .9 + i * (w - 1.8) / k, y - .25, -7.1) for i in range(k + 1)], .32)
        a.cyl((x, y - h / 2, 1), (x, y - h / 2, 12), 1.1, "Bronze", BRASS, seg=14)
    for x, y in ((-5, -9), (2, 5)):                           # gears lying flat: 8 wide, 2 thick
        a.add(gearmesh(3.95, 12, 2), "Bronze", BRASSL, T((x, y, -3)), sharp=30)
        a.add(lathe([(0, .9), (2.4, .9), (2.2, 1.05), (0, 1.05)], 20), "Plain", TEAL, T((x, y, -3)))
        a.tube(spline([(x, y - .9, -3), (x, y - 4, -3), (x, y - 6, -1.6), (x, y - 6.4, 4), (x, y - 6.4, 12)], 14), .9, "Bronze", COPPER, sides=12, sharp=70)
    a.box((-10, 9, -3), (7, 1.6, 7), "Planks", WOODL, bev=.2)  # hanging cradle (one-way)
    for s in (-1, 1):
        a.cyl((-10 + s * 3, 9.6, -3), (-10 + s * 3, 24, -3), .2, "Bronze", BRASSL, seg=6, bev=.02)
    a.lathe([(0, -10), (2.6, -10), (2.6, -1.6), (3.5, -1.2), (3.5, .6), (2.7, 1), (2.5, .6), (0, .4)], "Plain", CORAL, p=(6, -14, -3), seg=26, sharp=35)   # steam vent
    a.add(tube(ring(3.4, -.3, 26), .3, 7, closed=True), "Bronze", BRASSL, T((6, -14, -3)))
    for k in range(5):
        a.box((6, -13.3, -4.6 + k * .8), (4.4, .2, .4), "Bronze", BRASSD, bev=.05)
    # pipes in and out: small-bore stubs the runner uses
    a.add(lathe([(2.2, 0), (2.2, 5), (3.1, 5.2), (3.1, 7), (2.1, 7), (2.1, 0), (2.2, 0)], 24), "Bronze", BRASSL, T((-40, -15, -3), (0, 0, -90)), sharp=35)
    a.add(lathe([(2.6, 0), (3.5, 0), (3.5, 1.8), (2.7, 2.2), (2.7, 14), (2.5, 14), (2.5, 0), (2.6, 0)], 24), "Bronze", BRASSL, T((32, 14.6, -3)), sharp=35)
    # roof walk: the casing's own top; straps hold the boiler to the moon
    for i in range(16):
        a.box((-40 + i * 6, 29.2, 1.5), (5.7, .5, 23), "Planks", [WOOD, WOODL][i % 2], bev=.15, jitter=.1, seed=i)
    a.box((47.5, 27.6, 1.5), (9, 2.6, 23), "Bronze", BRASS, bev=.5, cuts=4)
    for x in (-34, 0, 34):
        a.box((x, 0, BK - .5), (4, 64, 2), "Bronze", COPPER, bev=.5, cuts=8)


def molten(a):
    """Molten starlight slopping about in the bottom of the boiler; wider than the window so it can drift."""
    a.ground = False
    def h(x, z): return .9 * math.sin(x * .42 + z * .5) + .5 * math.sin(x * .9 - z * .7)
    def top(u, v):
        x, z = -44 + 88 * u, -8 + 18 * v
        return (x, h(x, z), z)
    sheet3(a, grid(top, 90, 10), "Glow", lambda co, n: rgb("#FFB52E") + (rgb("#FFF0A8") - rgb("#FFB52E")) * (.5 + .3 * co.y), lambda p: V((0, 1, 0)), glow=True)
    def front(u, v):
        x = -44 + 88 * u
        return (x, lerp(h(x, -8), -6, v), -8)
    sheet3(a, grid(front, 90, 3), "Glow", lambda co, n: rgb("#FFA51E") + (rgb("#FFE38A") - rgb("#FFA51E")) * smooth(-4, 1, co.y), lambda p: V((0, 0, -1)), glow=True)
    for i in range(9):
        a.add(star5(1.5, 0, .7), "Glow", STARW, T((-38 + i * 9.6, 1 + (i % 3) * .3, -6 + (i * 5) % 12), (25 * (i % 3 - 1), i * 40, i * 27)), glow=True, sharp=20)


def stpiston(a):
    """Item 8 x 2, centre at the origin, on a rod that reaches down into the melt."""
    a.ground = False
    a.box((0, 0, 0), (8, 2, 8), "Bronze", BRASSL, bev=.4)
    a.box((0, .8, 0), (8.4, .5, 8.4), "Plain", CORAL, bev=.18)
    a.cyl((0, -16, 0), (0, -1, 0), 1.5, "Bronze", "#D9D3E6", seg=18)
    coupling(a, (0, -2, 0), (0, 1, 0), 1.5, COPPER, .8)


def sttrolley(a):
    """Item 7 x 1.6, centre at the origin: a hanging maintenance cradle on the overhead rail."""
    a.ground = False
    a.box((0, 0, 0), (7, 1.6, 7), "Planks", WOODL, bev=.2)
    for s in (-1, 1):
        a.box((s * 3.4, 0, 0), (.6, 2, 7.3), "Bronze", BRASS, bev=.15)
        a.tube([(s * 3, .8, 3), (s * 1.4, 12, 8), (0, 18, 10)], .2, "Bronze", BRASSL, sides=6)
    a.add(gearmesh(1.6, 10, .8), "Bronze", COPPER, T((0, 18.6, 10), (90, 0, 0)), sharp=30)


# ------------------------------------------------------------------ on the track
def hurdle(a):
    """Pipe laid across the track: 32 long, top at y = 2.6."""
    a.ground = False
    a.cyl((-16, 1.3, 0), (16, 1.3, 0), 1.3, "Bronze", BRASS, seg=18)
    for i, x in enumerate((-15, -5, 5, 15)):
        coupling(a, (x, 1.3, 0), (1, 0, 0), 1.3, [COPPER, TEAL][i % 2], .8, ["Bronze", "Plain"][i % 2])


def trackgear(a):
    """Gear standing in a slot, r 9, origin = its hub. Turns about x."""
    a.ground = False
    m = T((0, 0, 0), (0, 0, 90))
    a.add(gearmesh(9, 14, 2.6), "Bronze", BRASSL, m, sharp=30)
    for s in (-1, 1):
        a.add(tube([(s * 1.35, 6.4 * math.cos(q), 6.4 * math.sin(q)) for q in [2 * math.pi * k / 30 for k in range(30)]], .45, 7, closed=True), "Plain", CORAL)


def gearslot(a):
    """Brass-edged slot the gear comes up through: 4.4 wide, 17 long, flush with the track."""
    a.ground = False
    a.box((0, .06, 0), (4.4, .3, 17), "Plain", INK, bev=.1)
    for s in (-1, 1):
        a.box((s * 2.5, .25, 0), (.9, .7, 18.4), "Bronze", BRASS, bev=.2)
        a.box((0, .25, s * 8.9), (5.8, .7, .9), "Bronze", BRASS, bev=.2)


# ------------------------------------------------------------------ upper horn
def chain(a):
    """12 studs of chain, hanging from y = 0."""
    a.ground = False
    for k in range(8):
        a.add(tube([(.5 * math.cos(q), -.75 - k * 1.5 + 1.02 * math.sin(q), 0) for q in [2 * math.pi * i / 14 for i in range(14)]], .17, 6, closed=True), "Bronze", BRASSL, T((0, 0, 0), (0, 90 * (k % 2), 0)))


def puff_z(r, d, x, y):
    """Half thickness of the puffy star at (x, y)."""
    c = .5 + .5 * math.cos(5 * (math.atan2(y, x) - math.pi / 2))
    v = min(1, math.hypot(x, y) / (r * (.52 + .48 * c ** 1.35)))
    return d * (1 - v ** 2.2) ** .55


def puffy(r, d):
    """Fat soft five-pointed star in the XY plane, r to the tips, d half thick."""
    bm = bmesh.new()
    nu, nv = 60, 10
    for s in (1, -1):
        c0 = bm.verts.new((0, 0, s * d))
        R = []
        for j in range(1, nv + 1):
            v = math.sin(math.pi / 2 * j / nv)
            row = []
            for i in range(nu):
                q = 2 * math.pi * i / nu + math.pi / 2
                e = r * (.52 + .48 * (.5 + .5 * math.cos(5 * (q - math.pi / 2))) ** 1.35) * v
                x, y = e * math.cos(q), e * math.sin(q)
                row.append(bm.verts.new((x, y, s * (puff_z(r, d, x, y) if j < nv else 0))))
            R.append(row)
        for i in range(nu):
            k = (i + 1) % nu
            bm.faces.new((c0, R[0][i], R[0][k]))
            for A, C in zip(R, R[1:]):
                bm.faces.new((A[i], C[i], C[k], A[k]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-3)
    return bm


def hangstar(a):
    """Star on the end of a chain: 9 across, hook at (0, 6.4, 0)."""
    a.ground = False
    a.add(puffy(4.8, 2), "Glow", STARL, sharp=120, glow=True)
    a.add(tube(ringz(1.1, 0, 18, 0, 5.4), .3, 7, closed=True), "Bronze", BRASSL)
    a.lathe([(0, 3.4), (1.2, 3.4), (.9, 4.4), (0, 4.6)], "Bronze", BRASS, seg=14)
    a.lathe([(0, -5), (.5, -4.8), (.9, -3.6), (0, -3.4)], "Bronze", BRASS, seg=14)


def gondola(a):
    """Lamplighters' gondola, 50 (x) by 26 (z), top y = 0, slung from the horn on four chains."""
    a.ground = False
    w = 50 / 17
    for i in range(17):
        plank(a, (-25 + i * w + .06, -1, -12.4), (-25 + (i + 1) * w - .06, 0, 12.4), [WOOD, WOODL, "#C88A55"][i % 3], i)
    for s in (-1, 1):
        a.span((-25.4, -1.8, s * 12.4 - .8), (25.4, .7, s * 12.4 + .8), "Plain", TEAL, bev=.35, cuts=8)
        a.tube(spline([(-25, -1.4, s * 12.6), (-12, -4.6, s * 12), (0, -5.6, s * 11.6), (12, -4.6, s * 12), (25, -1.4, s * 12.6)], 26), .8, "Bronze", BRASS, sides=10, sharp=70)
        for x in (-20, -7, 7, 20):
            a.cyl((x, -.5, s * 12.4), (x, 4, s * 12.4), .4, "Bronze", BRASSL, seg=9, bev=.08)
        a.cyl((-20, 4, s * 12.4), (20, 4, s * 12.4), .34, "Bronze", BRASSL, seg=8, bev=.08)
    for x in (-17, 0, 17):
        a.tube(spline([(x, -4.4, -11.8), (x, -6, 0), (x, -4.4, 11.8)], 12), .7, "Bronze", BRASSD, sides=9, sharp=70)


def jib(a):
    """Brass arm carrying the stars, map space minus (0, 160, -215): clamped on the horn at x = 0, scroll at x = -206."""
    a.ground = False
    P = spline([(16, -22, 0), (2, -8, 0), (-24, 1, 0), (-60, 6, 1), (-110, 9, 3), (-160, 8, 6), (-196, 3, 9), (-208, -5, 10), (-205, -13, 10), (-197, -13.4, 10), (-194, -8, 10)], 130)
    a.tube(P, [3.4, 3, 2.8, 2.6, 2.4, 2, 1.5, 1], "Bronze", BRASS, sides=14, sharp=70)
    for k, i in enumerate(range(8, 112, 9)):
        coupling(a, P[i], P[i + 1] - P[i - 1], lerp(3.1, 2.1, i / 120), [COPPER, TEAL][k % 2], 1.5, ["Bronze", "Plain"][k % 2])
    Q = spline([(10, -14, 0), (-20, 16, 0), (-70, 26, 1), (-130, 24, 4), (-186, 8, 8)], 60)
    a.tube(Q, [1.3, .9], "Bronze", BRASSL, sides=9, sharp=70)
    for i in range(8, 56, 5):                                # trellis between arch and arm
        for j in (i, min(59, i + 3)):
            p = min(P[:100], key=lambda w: abs(w.x - Q[j].x))
            a.cyl(Q[i], p, .4, "Bronze", BRASSD, seg=8, bev=.05)
    a.tube([(-134, 7.6, -20), (-134, 8.6, 0), (-134, 8.4, 24)], 1.1, "Bronze", BRASS, sides=10)     # cross spar: basket behind, a star in front
    for z in (-20, 24):
        a.ball((-134, 7.8, z), 1.7, "Bronze", BRASSL, sub=2)


def basket(a):
    """Lamplighter's basket, r 7.4, floor y = 0, three chains to (0, 14, 0)."""
    a.ground = False
    a.lathe([(0, -1.6), (6, -1.6), (7.4, -.4), (7.6, 1.2), (7, 1.2), (6.8, 0), (0, 0)], "Weave", lambda co, n: rgb("#D9A866") if int(co.y * 3 + math.atan2(co.z, co.x) * 6) % 2 else rgb("#B9834A"), seg=32, sharp=40)
    a.add(tube(ring(7.4, 1.2, 32), .5, 8, closed=True), "Bronze", BRASS)
    for k in range(3):
        q = 2 * math.pi * k / 3 + .5
        a.tube([(7.2 * math.cos(q), 1.2, 7.2 * math.sin(q)), (0, 14, 0)], .2, "Bronze", BRASSL, sides=6)
    a.add(tube(ringz(.9, 0, 16, 0, 14.4), .26, 6, closed=True), "Bronze", BRASSL)


def greatstar(a):
    """The great star itself, 35 across, beaming. Front = +z."""
    a.ground = False
    R, D_ = 17.5, 7.5
    a.add(puffy(R, D_), "Glow", "#FFE887", sharp=120, glow=True)
    for s in (-1, 1):
        a.ball((s * 3, 1.4, puff_z(R, D_, 3, 1.4)), (.85, 1.7, .6), "Plain", INK, sub=2)
        a.ball((s * 3 + .3, 2.2, puff_z(R, D_, 3, 2) + .5), .34, "Plain", "#FFFFFF", sub=1)
        a.ball((s * 5.4, -1.2, puff_z(R, D_, 5.4, -1.2) - .1), (1.2, .75, .5), "Plain", "#FF9E86", sub=2)
    P = [(-1.7 + 3.4 * t / 10, -1.3 - 1.4 * math.sin(math.pi * t / 10)) for t in range(11)]
    a.tube([(x, y, puff_z(R, D_, x, y) + .1) for x, y in P], [.25, .42, .25], "Plain", INK, sides=8, sharp=80)


def starcage(a):
    """Lantern round the great star: floor y = 0 r 18, ribs to a crown at y = 46. Open toward +x."""
    a.ground = False
    a.lathe([(0, -5), (3, -4.6), (9, -3), (17, -1.4), (18, -.6), (18, 0), (0, 0)], "Bronze", BRASS, seg=48, sharp=35)
    a.lathe([(0, .02), (15.6, .02), (15.6, .22), (0, .22)], "Plain", "#FFF1D6", seg=48, sharp=35)
    a.add(star5(13, 0, .3), "Glow", STARL, T((0, .22, 0), (90, 0, 0)), glow=True, sharp=20)
    a.lathe([(0, -9), (1, -8), (1.6, -6), (.8, -5), (0, -4.8)], "Bronze", BRASSL, seg=16)
    for k in range(7):
        q = 2 * math.pi * k / 8 + math.pi / 4
        c, s = math.cos(q), math.sin(q)
        a.tube(spline([(17.4 * c, 0, 17.4 * s), (22 * c, 12, 22 * s), (22.4 * c, 24, 22.4 * s), (15 * c, 38, 15 * s), (3 * c, 45, 3 * s)], 22), [1.1, .8, .7], "Bronze", BRASSL, sides=9, sharp=70)
        a.ball((17.4 * c, .6, 17.4 * s), 1.5, "Bronze", COPPER, sub=2)
    for y, r in ((12, 22), (30, 20.4)):
        a.tube([(r * math.cos(q), y, r * math.sin(q)) for q in [lerp(math.pi / 4, 2 * math.pi - math.pi / 4, i / 48) for i in range(49)]], .5, "Bronze", BRASS, sides=8, sharp=70)
    a.lathe([(0, 44), (4.6, 44), (4, 46), (1.6, 47.4), (1, 50), (0, 50.4)], "Bronze", BRASS, seg=24, sharp=45)


def nook(a):
    """The dark side: a plumber's hideaway. Ledge 30 (x) by 17 (z) toward -z, top y = 0; a door, a deckchair, paper stars on a string."""
    a.ground = False
    a.add(rock((34, 9, 24), 4, 4, .2, 1), "Rock", lambda co, n: rgb("#B9A6DE") * (1 + .12 * noise.noise(co * .2)), T((0, -4.1, 1)), sharp=32, grad=.25)
    a.box((0, -.5, -3), (28, 1, 13), "Planks", WOOD, bev=.2, cuts=4)
    door(a, T((-8.5, 0, 4.4), (0, 180, 0)), 2.4, 4, TEAL)
    for s in (-1, 1):                                        # deckchair
        a.cyl((-2 + s * 1.5, 0, -6), (-2 + s * 1.5, 3.8, -1.4), .22, "Wood", WOODD, seg=7, bev=.03)
        a.cyl((-2 + s * 1.5, 0, -1.8), (-2 + s * 1.5, 2.1, -5.4), .22, "Wood", WOODD, seg=7, bev=.03)
    a.add(grid(lambda u, v: (-3.4 + 2.8 * u, 1.9 + 1.8 * v - 1.1 * math.sin(math.pi * v), -5.3 + 3.8 * v), 4, 10, .2), "Weave", lambda co, n: rgb(CORAL) if int((co.x + 3.4) * 1.8) % 2 else rgb("#FFF6E4"), sharp=80)
    a.tube([(-12, 8.6, -8), (-6, 7.4, -8.4), (0, 7, -8.6), (6, 7.6, -8.4), (12, 9, -8)], .12, "Weave", "#E9D3A6", sides=5)
    for i in range(5):
        a.add(star5(.9, 0, .3), "Glow", STARL, T((-9 + i * 4.5, 6.4 + abs(i - 2) * .35, -8.4), (0, i * 30, 0)), glow=True, sharp=20)
    for x in (-12, 12):
        a.cyl((x, 0, -8), (x, 9, -8), .3, "Wood", WOODD, seg=8, bev=.05)


def drips(a):
    """Spilt starlight leading round the back of the furnace: 18 long toward -z."""
    a.ground = False
    for i in range(7):
        r = .5 + .35 * ((i * 3) % 4)
        a.add(lathe([(0, 0), (r, 0), (r * .8, .12), (0, .16)], 14), "Glow", STARL, T((2.2 * math.sin(i * 1.1), .02, -i * 3)), glow=True)


B = {
    "M_Moon": moon, "M_LoopPipes": looppipes, "M_MoonPipes": moonpipes, "M_MoonFace": moonface,
    "M_DockIsle": dockisle, "M_Jetty": jetty, "M_Cabin": cabin, "M_Telescope": telescope, "M_NetRack": netrack, "M_Barrel": barrel, "M_Crate": crate, "M_HomeGate": homegate,
    "M_PlanetGarden": garden, "M_PlanetCandy": candy, "M_PlanetRing": ringplanet, "M_RingSeg": ringseg, "M_TinyHouse": tinyhouse, "M_TinyTree": tinytree, "M_CandyCane": candycane,
    "M_YardDeck": yarddeck, "M_Ramp": ramp, "M_Furnace": furnace, "M_Workshop": workshop, "M_Mouth": mouth(BRASS, BRASSL, TEAL), "M_MouthRusty": mouth(RUST, "#A8674A", "#6E4636"),
    "M_Balcony": balcony, "M_Valve": valve, "M_Stage": stage, "M_StMolten": molten, "M_StPiston": stpiston, "M_StTrolley": sttrolley,
    "M_Hurdle": hurdle, "M_TrackGear": trackgear, "M_GearSlot": gearslot,
    "M_Chain": chain, "M_HangStar": hangstar, "M_Gondola": gondola, "M_Jib": jib, "M_Basket": basket, "M_GreatStar": greatstar, "M_StarCage": starcage,
    "M_Nook": nook, "M_Drips": drips,
}
if __name__ == "__main__":
    pack("W4_Star", B, cols=8)

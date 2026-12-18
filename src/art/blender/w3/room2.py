"""W3_Room2: the rest of the Giant Room's furniture and toys (1 stud = 1 cm). Big pieces fill the walls, toys fill the floor."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

OAK, OAKL, OAKD = "#C68A52", "#DDA86C", "#8F5A33"
CREAM, WHITE, TEAL, CORAL, NAVY, MUST, BRASS, PINK = "#F3E4C8", "#FBF6EC", "#3FA79B", "#E8745A", "#34557E", "#E9B44C", "#C9973F", "#EFA7A0"


def ring(r, y, n=36, cx=0, cz=0, rz=None):
    return [(cx + r * math.cos(2 * math.pi * k / n), y, cz + (rz or r) * math.sin(2 * math.pi * k / n)) for k in range(n)]


def wardrobe(a):
    """110 wide, 58 deep, 198 high; left door stands open 100 degrees, jumpers on shelves inside."""
    for x in (-54, 54):
        a.span((x - 1.5, 6, -28), (x + 1.5, 192, 28), "Wood", CREAM, bev=.5, cuts=18)
    a.span((-52, 6, -28), (52, 190, -26.4), "Wood", "#E2CFAC", bev=.2, cuts=18)
    for y in (6, 46, 86, 126, 166):
        a.span((-52, y, -26), (52, y + 2.6, 25), "Wood", OAKL, bev=.3, cuts=16)
    a.span((-58, 190, -30), (58, 198, 32), "Wood", OAK, bev=2, cuts=14)
    a.span((-55.5, 0, -28), (55.5, 6, 29), "Wood", OAKD, bev=.6, cuts=14)
    a.span((.5, 9, 26), (52, 188, 29), "Wood", CREAM, bev=.8, cuts=18)
    a.add(tube([(7, 18, 29), (46, 18, 29), (46, 180, 29), (7, 180, 29)], 1.2, 6, closed=True), "Wood", TEAL)
    a.ball((5, 98, 31), 2.4, "Bronze", BRASS, sub=2)
    m = T((-52, 0, 27.5), (0, 100, 0))
    a.add(box((51.5, 179, 3), .8, 18), "Wood", CREAM, m @ T((26, 98.5, 0)))
    a.add(tube([(7, 18, 1.6), (46, 18, 1.6), (46, 180, 1.6), (7, 180, 1.6)], 1.2, 6, closed=True), "Wood", TEAL, m)
    a.add(tube([(7, 18, -1.6), (46, 18, -1.6), (46, 180, -1.6), (7, 180, -1.6)], 1.2, 6, closed=True), "Wood", TEAL, m)
    cols = ["#D9775F", "#5E93B4", "#E5BE6C", "#8DB58A", "#F1E6D2", "#B48AC7"]
    rng = random.Random(2)
    for y in (48.6, 88.6, 128.6):
        for x in (-38, -14, 30):
            for k in range(rng.randint(2, 4)):
                def f(u, v, k=k):
                    p, q = u * 2 - 1, v * 2 - 1
                    e = max((1 - abs(p) ** 6) * (1 - abs(q) ** 6), 0) ** .3
                    return (p * 10, k * 4.6 + e * 4.8, q * 13)
                a.add(grid(f, 12, 10), "Weave", cols[rng.randrange(6)], T((x, y, 0)), sharp=80)


def teepee(a):
    """Canvas play tent: 5 poles, 64 radius footprint, 150 high, door toward +z with the flaps tied back."""
    R, HT = 60, 128
    n = 5
    P = [math.pi / 2 + math.pi / 5 + 2 * math.pi * k / n for k in range(n)]
    for t in P:
        a.cyl((R * math.cos(t), 0, R * math.sin(t)), (-9 * math.cos(t), 150, -9 * math.sin(t)), 1.8, "Wood", OAKL, seg=12)
    c1, c2 = rgb("#F4E7CD"), rgb(CORAL)
    def col(co, n_):
        if 8 < co.y < 13 or 17 < co.y < 20:
            return rgb(TEAL) if co.y < 14 else rgb(MUST)
        k = (math.atan2(co.z, co.x) * 14) % 2 < 1
        if 22 < co.y < 34 and k and co.y < 34:
            return c2
        return c1
    for k in range(n):
        t0, t1 = P[k], P[k] + 2 * math.pi / n
        front = k == n - 1
        def wall(u, v, t0=t0, t1=t1):
            r = (R - 1) * (1 - v * .93)
            p = V((math.cos(t0), 0, math.sin(t0))).lerp(V((math.cos(t1), 0, math.sin(t1))), u) * r
            sag = 3.2 * math.sin(math.pi * u) * math.sin(math.pi * v)
            d = V((math.cos((t0 + t1) / 2), 0, math.sin((t0 + t1) / 2)))
            return (p.x - d.x * sag, v * HT, p.z - d.z * sag)
        if not front:
            a.add(grid(wall, 16, 26, .6), "Weave", col, sharp=80)
        else:
            for s in (0, 1):
                def flap(u, v, s=s):
                    open_ = .42 * (1 - max(0, v - .12) / .88) ** 1.3 if v > .12 else .42
                    w = .5 - open_ if open_ < .5 else 0
                    q = u * max(w, .06)
                    x = wall(q if s == 0 else 1 - q, v)
                    return (x[0], x[1], x[2] + 1.5 * math.sin(u * 9) * (1 - v))
                a.add(grid(flap, 10, 26, .6), "Weave", col, sharp=80)
    a.add(tube(ring(5.5, 131, 20), 1.6, 8, closed=True), "Weave", "#CBAE7B")
    for i in range(3):
        a.add(tube([(0, 0, 0), (0, 14, 0)], .2, 5), "Weave", "#CBAE7B", T((10 * math.cos(i * 2), 134, 10 * math.sin(i * 2)), (0, 0, 150 + i * 40)))


def dollhouse(a):
    """Open-front doll's house 92 wide, 40 deep: floors at 4, 32, 60, roof ridge 112. Stairs inside join the floors."""
    W = "#F6E3D0"
    a.span((-46, 0, -20), (46, 4, 20), "Wood", OAK, bev=.6, cuts=12)
    for x in (-45, 45):
        a.span((x - 1.2, 4, -19), (x + 1.2, 86, 19), "Wood", PINK, bev=.3, cuts=12)
    a.span((-44, 4, -19), (44, 86, -17), "Wood", W, bev=.2, cuts=10)
    for y, gap in ((32, (20, 44)), (60, (-44, -20))):
        x0, x1 = (-44, gap[0]) if gap[0] > 0 else (gap[1], 44)
        a.span((x0, y - 2, -17), (x1, y, 19), "Wood", OAKL, bev=.3, cuts=10)
        a.span((gap[0], y - 2, -3), (gap[1], y, 19), "Wood", OAKL, bev=.3, cuts=10)   # only the stairwell itself is open
    a.span((-44, 86, -19), (44, 88, 19), "Wood", OAKL, bev=.3, cuts=12)
    for y0, y1, x in ((4, 30, -2), (32, 58, 4)):
        a.span((x - 1, y0, -17), (x + 1, y1, 2), "Wood", W, bev=.2, cuts=10)
    for i in range(7):     # stair flights through the gaps, 4 a step
        a.span((19.5 + i * 3.4, 4, -15), (23 + i * 3.4, 4 + 4 * (i + 1) - .2 if i < 6 else 31.8, -4), "Wood", [OAKL, OAK][i % 2], bev=.25)
        a.span((-19.5 - i * 3.4, 32, -15), (-23 - i * 3.4, 32 + 4 * (i + 1) - .2 if i < 6 else 59.8, -4), "Wood", [OAKL, OAK][i % 2], bev=.25)
    for s in (-1, 1):
        for r in range(5):
            x0, y0 = s * (52 - r * 10.4), 84 + r * 5.6
            a.add(box((12.4, 2, 46), .6, 8), "Wood", [CORAL, "#D3614A"][r % 2], T((x0 - s * 5, y0 + 3, 0), (0, 0, -s * 28.3)))
    a.cyl((0, 112.4, -23), (0, 112.4, 23), 2, "Wood", OAKD, seg=14)
    for x, y in ((-24, 14), (-24, 42), (22, 42), (0, 68), (24, 68)):   # windows in the back wall
        a.box((x, y + 4, -16.8), (11, 12, .6), "Glow", "#BFE6F2", bev=.2, glow=True)
        for dx, dy, w, h in ((0, 6.4, 13, 1.2), (0, -6.4, 13, 1.2), (6, 0, 1.2, 13), (-6, 0, 1.2, 13), (0, 0, .7, 12), (0, 0, 11, .7)):
            a.box((x + dx, y + 4 + dy, -16.4), (w, h, 1), "Wood", WHITE, bev=.2)
    a.box((-30, 8, 4), (14, 8, 9), "Weave", TEAL, bev=2, cuts=5)          # sofa, bed, table: dolls' size furniture
    a.box((-30, 13, -1), (14, 8, 3), "Weave", TEAL, bev=1.2, cuts=5)
    a.box((-22, 36, 2), (20, 6, 12), "Weave", MUST, bev=1.4, cuts=5)
    a.cyl((26, 60, 4), (26, 67, 4), 1, "Wood", OAKD, seg=10)
    a.cyl((26, 67, 4), (26, 68.4, 4), 7.4, "Wood", OAKL, seg=24)
    a.box((30, 98, 0), (7, 18, 7), "Wood", "#B4553F", bev=.5)


def toychest(a):
    """76 wide, 42 deep box, rim at 38, lid propped open, plush and balls heaped to 33 (soft: bounce)."""
    for z in (-20, 20):
        a.span((-38, 3, z - 1.4), (38, 38, z + 1.4), "Wood", TEAL, bev=.6, cuts=12)
    for x in (-37, 37):
        a.span((x - 1.4, 3, -19), (x + 1.4, 38, 19), "Wood", TEAL, bev=.6, cuts=12)
    a.span((-38, 0, -21), (38, 4, 21), "Wood", OAK, bev=.8, cuts=12)
    a.add(box((80, 44, 2.6), .8, 12), "Wood", OAKL, T((0, 38, -22), (-12, 0, 0)) @ T((0, 22, 0)))
    a.add(text("TOYS", 17, 1), "Wood", MUST, T((0, 20, 21.8)))
    rng = random.Random(12)
    cols = [CORAL, MUST, "#7FB6D9", "#B48AC7", "#8DB58A", PINK, WHITE]
    for k in range(26):
        x, z, r = -30 + (k % 7) * 10 + rng.uniform(-2, 2), -11 + (k // 7) * 7.5 + rng.uniform(-1.5, 1.5), rng.uniform(5, 7)
        a.ball((x, 33.5 - r + rng.uniform(-1.4, 0), z), r, "Weave" if k % 3 else "Plain", cols[k % 7], sub=3)


def fishtank(a):
    """Cabinet 70 x 34 x 62 with a 66 x 30 x 38 tank on top. Glass is a separate Glass part built in Studio."""
    a.span((-35, 4, -17), (35, 62, 17), "Wood", OAK, bev=1, cuts=12)
    for x in (-17.2, 17.2):
        a.span((x - 15.4, 9, 17), (x + 15.4, 57, 18.8), "Wood", CREAM, bev=.6, cuts=10)
        a.ball((x + (12 if x < 0 else -12), 34, 20), 1.5, "Bronze", BRASS, sub=2)
    for x in (-31, 31):
        for z in (-13, 13):
            a.cyl((x, 0, z), (x, 5, z), 2, "Wood", OAKD, seg=12)
    a.span((-34, 62, -16), (34, 64, 16), "Plain", "#33404A", bev=.4)
    a.span((-34, 100, -16), (34, 103, 16), "Plain", "#33404A", bev=.6)
    a.add(grid(lambda u, v: (-32 + 64 * u, 66 + 2.6 * noise.noise(V((u * 5, v * 3, 1))) + 1.6 * math.sin(u * 7), -14.4 + 28.8 * v), 24, 12), "Sand", "#EBD6A6", sharp=80)
    rng = random.Random(3)
    for k in range(9):
        x, z = -27 + k * 6.6, rng.uniform(-10, 8)
        h = rng.uniform(12, 27)
        for s in range(3):
            a.tube([(x + s, 65, z), (x + s + 1.8 * math.sin(s + 1), 65 + h * .5, z), (x + s - 1.4 * math.sin(s), 65 + h * (1 - .2 * s), z + 1)], [.8, .2], "Leaf", ["#5FA35A", "#86B86A", "#B5577A"][(k + s) % 3], sides=6)
    a.add(rock((15, 13, 11), 4, 3, .25), "Rock", "#9B93A8", T((14, 69, -2)))
    for x, y, z, c, s in ((-16, 84, 4, CORAL, 1), (4, 90, -5, MUST, -1), (20, 82, 6, "#5AA6C9", -1), (-5, 76, 7, "#F3F0E4", 1)):
        a.ball((x, y, z), (3.6, 2.3, 1.1), "Plain", c, sub=3)
        a.add(box((2.6, 3.4, .4), .15), "Plain", c, T((x - s * 4.4, y, z), (0, 0, 45)))
        a.ball((x + s * 2.4, y + .5, z + 1), .4, "Plain", "#222222", sub=1)


def dino(a):
    """Plastic T-rex, 46 long, 36 high, facing -z, back = a run-up ramp."""
    def skin(co, n):
        k = math.sin(co.z * .55 + 1.3 * noise.noise(co * .2)) > .55 and n.y > .1
        return rgb("#3E7F59") if k else rgb("#F0E2A8") if n.y < -.35 else rgb("#66B07A")
    a.tube(spline([(0, 30, -13), (0, 27, -7), (0, 21, 0), (0, 17, 9), (0, 12, 19), (0, 7, 29), (0, 5.4, 37)], 30), [4, 5.4, 7.4, 6.6, 4.2, 2.2, .6], "Plain", skin, sides=18, sharp=80, grad=0)
    a.ball((0, 33, -16), (5, 5, 6.6), "Plain", skin, sub=3, grad=0)
    a.ball((0, 32.6, -22), (3.9, 3, 5.6), "Plain", skin, sub=3, grad=0)
    a.ball((0, 29.4, -20.6), (3.2, 1.4, 5), "Plain", "#E8746A", sub=3)
    for i in range(6):
        for s in (-1, 1):
            a.add(lathe([(.5, 0), (0, -1.5)], 6), "Plain", WHITE, T((s * 2.9, 30.9, -25 + i * 1.5)))
    for s in (-1, 1):
        a.ball((s * 3.9, 35.6, -17.4), (1, 1.2, 1.2), "Plain", "#FFFFFF", sub=2)
        a.ball((s * 4.5, 35.7, -17.9), .6, "Plain", "#1D1D1D", sub=1)
        a.tube(spline([(s * 6, 17, 2), (s * 8, 12, -1), (s * 7.6, 7, 4), (s * 7.6, 1.6, 1)], 14), [5.2, 3.6, 2, 2], "Plain", skin, sides=12, sharp=80, grad=0)
        a.box((s * 7.6, 1.2, -2), (5.6, 2.4, 9), "Plain", skin, bev=1, grad=0)
        a.tube([(s * 5, 22, -7), (s * 7, 19.4, -10), (s * 6, 18.6, -12.6)], [1.2, .7], "Plain", skin, sides=8, grad=0)
    for i in range(9):
        z = -10 + i * 4.4
        y = float(np.interp(z, [-13, -7, 0, 9, 19, 29], [34, 32, 28, 23, 16, 9]))
        a.add(lathe([(1.5, -1), (0, 2.6)], 5), "Plain", MUST, T((0, y, z)))


def brick(w, d, h, col):
    """Toy building brick w x d studs-of-the-toy (8 each), h high, with round knobs."""
    def f(a):
        a.box((0, h / 2, 0), (w * 8 - .3, h, d * 8 - .3), "Plain", col, bev=.35)
        for i in range(w):
            for j in range(d):
                a.lathe([(2.4, 0), (2.4, 1.3), (2.1, 1.6), (0, 1.6)], "Plain", col, p=((i - (w - 1) / 2) * 8, h, (j - (d - 1) / 2) * 8), seg=18, sharp=40)
    return f


def wallshelf(a):
    """Floating shelf 80 x 20, top at y = 0, wall at z = 0, two iron brackets under it."""
    a.ground = False
    a.span((-40, -2.6, 0), (40, 0, 20), "Wood", OAKL, bev=.6, cuts=12)
    for x in (-28, 28):
        a.span((x - 1, -16, 0), (x + 1, -2.6, 1), "Bronze", "#4A4C52", bev=.2)
        a.tube(spline([(x, -15, 1), (x, -8, 4), (x, -3.6, 15)], 10), .8, "Bronze", "#4A4C52", sides=8)
        a.span((x - 1, -3.4, 0), (x + 1, -2.6, 17), "Bronze", "#4A4C52", bev=.2)


def trophy(a):
    a.lathe([(0, 0), (5, 0), (5, 3), (4, 4), (0, 4)], "Wood", OAKD, seg=8, sharp=20)
    a.lathe([(0, 4), (2.6, 4), (1, 6), (1, 9), (3.4, 11), (6, 17), (6.4, 22), (5.8, 22), (5, 17), (0, 12.5)], "Bronze", "#E5B64A", seg=32, sharp=60)
    for s in (-1, 1):
        a.tube(spline([(s * 5.4, 20, 0), (s * 9.4, 20, 0), (s * 8.6, 14, 0), (s * 4.4, 12.6, 0)], 12), .7, "Bronze", "#E5B64A", sides=8)


def frame(kind):
    """Framed print 44 x 56, back at z = 0, centre at the origin."""
    def f(a):
        a.ground = False
        for x, y, w, h in ((0, 27.4, 46, 3.4), (0, -27.4, 46, 3.4), (21.4, 0, 3.4, 55), (-21.4, 0, 3.4, 55)):
            a.box((x, y, 1.4), (w, h, 2.8), "Wood", [OAKD, WHITE][kind], bev=.6, cuts=14)
        a.box((0, 0, .5), (42, 54, .8), "Plain", ["#BFE0E6", "#2E4468"][kind], bev=0)
        if kind == 0:
            for i, (y, c) in enumerate(((-14, "#7FB56D"), (-19, "#5E9A5B"), (-24, "#427B52"))):
                a.add(grid(lambda u, v: (-20 + 40 * u, (y + 5 * math.sin(u * 5 + i * 2) + 12) * v - 26.6 * (1 - v) - 8 * v, 1 + i * .25), 20, 2), "Plain", c, sharp=80)
            a.ball((9, 12, .8), (6, 6, .5), "Plain", "#F8D36B", sub=3)
        else:
            a.ball((0, 4, .8), (9, 9, .7), "Plain", "#E7A15A", sub=3)
            a.add(tube([(15 * math.cos(t), 4 + 4 * math.sin(t), 1.5) for t in [2 * math.pi * k / 40 for k in range(40)]], .7, 6, closed=True), "Plain", "#F6D9A4", T((0, 0, 0), (0, 0, 14)))
            rng = random.Random(1)
            for _ in range(26):
                a.ball((rng.uniform(-18, 18), rng.uniform(-24, 24), 1), (.45, .45, .2), "Plain", "#FFF3C9", sub=1)
    return f


def wallclock(a):
    a.ground = False
    a.add(lathe([(0, 0), (17, 0), (17.6, 1), (17, 3.4), (15.4, 3.6), (15, 2.2), (0, 2.2)], 48), "Plain", lambda co, n: rgb(WHITE) if math.hypot(co.x, co.y) < 15.2 else rgb(CORAL), T((0, 0, 0), (90, 0, 0)), sharp=40)
    for k in range(12):
        t = math.pi * k / 6
        a.add(box((.9, 3 if k % 3 == 0 else 1.6, .4), .1), "Plain", NAVY, T((12.6 * math.sin(t), 12.6 * math.cos(t), 2.5), (0, 0, -30 * k)))


def radiator(a):
    """112 wide, 46 high, 11 deep; fins make a comb you can wall-kick. Back at z = 0."""
    for i in range(14):
        a.span((-54 + i * 8, 6, 1.5), (-48 + i * 8, 46, 10.5), "Plain", WHITE, bev=2)
    for y in (11, 41):
        a.cyl((-56, y, 6), (60, y, 6), 1.7, "Plain", "#E9E2D4", seg=12)
    for x in (-44, 44):
        a.cyl((x, 0, 6), (x, 7, 6), 1.6, "Plain", "#E9E2D4", seg=12)
    a.cyl((60, 0, 6), (60, 13, 6), 1.4, "Bronze", BRASS, seg=12)
    a.cyl((58, 11, 6), (65, 11, 6), 2.6, "Plain", "#E9E2D4", seg=16)


def guitar(a):
    """Acoustic guitar, 98 tall, standing upright; body face toward +z, neck along +y."""
    def outline(y):
        return float(np.interp(y, [0, 3, 10, 18, 26, 34, 42, 46], [2, 12, 18.4, 18, 12.6, 14.4, 11, 2]))
    ys = [46 * i / 34 for i in range(35)]
    bm = bmesh.new()
    rows = []
    for y in ys:
        w = outline(y)
        rows.append([bm.verts.new(p) for p in ((-w, y, 0), (w, y, 0), (w, y, 9), (-w, y, 9))])
    for A, B in zip(rows, rows[1:]):
        for k in range(4):
            bm.faces.new((A[k], A[(k + 1) % 4], B[(k + 1) % 4], B[k]))
    bm.faces.new(rows[0])
    bm.faces.new(rows[-1][::-1])
    a.add(bm, "Wood", lambda co, n: rgb("#E0A55E") if co.z > 8 else rgb("#9A5A33"), sharp=40)
    a.add(tube([(5.4 * math.cos(t), 27 + 5.4 * math.sin(t), 9.1) for t in [2 * math.pi * k / 28 for k in range(28)]], .5, 6, closed=True), "Wood", OAKD)
    a.add(lathe([(0, 0), (5, 0), (0, .3)], 28), "Plain", "#2A1B14", T((0, 27, 9.05), (90, 0, 0)))
    a.span((-2.6, 33, 8.2), (2.6, 86, 11), "Wood", "#6B432B", bev=.5, cuts=14)
    a.span((-3.8, 85, 7.4), (3.8, 98, 10), "Wood", "#8A5633", bev=.7)
    a.span((-6.4, 10, 9), (6.4, 12.4, 10.6), "Wood", OAKD, bev=.3)
    for i in range(6):
        x = -1.9 + i * .76
        a.tube([(x * 1.6, 11.4, 10.8), (x, 86, 11.5)], .11, "Bronze", "#E6E2D8", sides=4)
    for s in (-1, 1):
        for i in range(3):
            a.cyl((s * 3.4, 88 + i * 3.6, 8.8), (s * 6, 88 + i * 3.6, 8.8), .7, "Bronze", BRASS, seg=10)


def bin_(a):
    a.lathe([(0, 0), (11, 0), (11.4, .6), (14, 30), (14.6, 30.6), (13.6, 31), (13, 30), (10.6, 1.4), (0, 1.4)], "Plain", NAVY, seg=36, sharp=45)
    rng = random.Random(4)
    for k, (x, y, z) in enumerate(((0, 27, 0), (6, 25, 3), (-6, 25, -3), (2, 26, -7), (-3, 25, 7))):
        a.add(rock((11, 10, 11), k + 3, 2, .6), "Plain", WHITE, T((x, y, z)), sharp=12)


def hamper(a):
    """Wicker laundry basket 44 across, rim at 46, washing heaped to 44 (soft: bounce)."""
    for k in range(14):
        y = 2 + k * 3.2
        r = 17 + k * .36
        a.add(tube(ring(r, y, 44), 1.75, 8, closed=True, wob=lambda s, q: 1 + .22 * math.sin(s * 2 * math.pi * 22 + k * math.pi)), "Weave", ["#D9B57C", "#C79F63"][k % 2], sharp=70)
    a.add(tube(ring(22, 46, 44), 2, 8, closed=True), "Weave", "#B98C50")
    a.add(lathe([(0, 0), (17, 0), (17, 1.4), (0, 1.4)], 36), "Weave", "#B98C50")
    cols = [rgb(c) for c in ("#D9775F", "#F1E6D2", "#5E93B4", "#E5BE6C")]
    a.add(grid(lambda u, v: (20 * v * math.cos(2 * math.pi * u), 44 - 5 * v * v + 1.6 * noise.noise(V((v * 3 * math.cos(6.28 * u), v * 3 * math.sin(6.28 * u), 0))), 20 * v * math.sin(2 * math.pi * u)), 40, 12, 0),
          "Weave", lambda co, n: cols[int((noise.noise(V((co.x * .09, 3, co.z * .09))) + 1) * 4) % 4], sharp=80)


def pendant(a):
    """Ceiling lamp, hook at y = 0: cord 34, paper globe r 20."""
    a.ground = False
    a.cyl((0, 0, 0), (0, -1.6, 0), 5, "Plain", WHITE, seg=24)
    a.tube([(0, 0, 0), (0, -34, 0)], .4, "Plain", "#4A4C52", sides=6)
    a.add(lathe([(p.x, p.y) for p in [V((20 * math.sin(t), -54 + 19 * math.cos(t), 0)) for t in [math.pi * (.06 + .88 * k / 22) for k in range(23)]]], 40), "Glow", "#FFE9BC", glow=True)
    for k in range(1, 12):
        t = math.pi * (.06 + .88 * k / 12)
        a.add(tube(ring(20.2 * math.sin(t), -54 + 19.2 * math.cos(t), 40), .28, 5, closed=True), "Wood", "#D9BE8C")


def robot(a):
    """Tin wind-up robot, 34 high, facing +z."""
    a.box((0, 14, 0), (14, 15, 10), "Plain", "#7FB6C4", bev=1.2, cuts=5)
    a.box((0, 27, 0), (12, 9, 9), "Plain", "#9CCBD6", bev=1.6, cuts=5)
    a.box((0, 14.6, 5), (9, 8, .8), "Plain", CREAM, bev=.4)
    for i, c in enumerate((CORAL, MUST, TEAL)):
        a.ball((-2.8 + i * 2.8, 16.4, 5.6), .9, "Plain", c, sub=2)
    a.cyl((-3.2, 12.4, 5.2), (3.2, 12.4, 5.2), .5, "Bronze", BRASS, seg=8)
    for s in (-1, 1):
        a.ball((s * 2.8, 28, 4.6), (1.8, 1.8, .9), "Glow", "#FFE58A", sub=2, glow=True)
        a.cyl((s * 6, 27, 0), (s * 8, 27, 0), 1.8, "Bronze", BRASS, seg=14)
        a.cyl((s * 7, 18, 0), (s * 10, 18, 0), 2, "Bronze", BRASS, seg=14)
        a.tube([(s * 9.6, 18, 0), (s * 10.4, 12, 1), (s * 10, 8, 4)], 1.5, "Plain", "#7FB6C4", sides=10)
        a.box((s * 3.8, 3.4, .6), (5, 6.8, 8), "Plain", CORAL, bev=1)
    a.cyl((0, 31, 0), (0, 34, 0), .5, "Bronze", BRASS, seg=8)
    a.ball((0, 34.4, 0), 1.2, "Glow", "#FF8E6B", sub=2, glow=True)
    a.box((0, 15, -7.4), (1, 7, 3.4), "Bronze", BRASS, bev=.3)


def gameboxes(a):
    """Three board-game boxes, tops at 5, 10, 15, each a little askew."""
    for i, (w, d, c, t, yaw) in enumerate(((40, 30, NAVY, "SKY HOP", 3), (36, 27, CORAL, "PEEL!", -5), (30, 24, MUST, "SNAP", 8))):
        m = T((0, i * 5, 0), (0, yaw, 0))
        a.add(box((w, 4.9, d), .35, 8), "Plain", c, m @ T((0, 2.5, 0)))
        a.add(box((w - 4, .2, d - 4), 0), "Plain", WHITE, m @ T((0, 4.95, 0)))
        a.add(text(t, 5.4, .3), "Plain", c, m @ T((0, 5.1, 0), (-90, 0, 0)))
        a.add(text(t, 3, .3), "Plain", WHITE, m @ T((0, 2.4, d / 2)))


def whale(a):
    """Plush whale 64 long, back at 26: floor-level bounce. Faces -z."""
    def c(co, n):
        return rgb("#F4EAD6") if n.y < -.25 and co.y < 12 else rgb("#5E93B4")
    a.add(grid(lambda u, v: (14.5 * math.sin(math.pi * v) ** .8 * (1 - .62 * max(0, v - .5) * 2) * math.cos(2 * math.pi * u) * 1.1,
                             13 + 4 * v * v + 13 * math.sin(math.pi * v) ** .7 * (1 - .66 * max(0, v - .5) * 2) * math.sin(2 * math.pi * u), -30 + 54 * v), 32, 26, closed_u=True), "Weave", c, sharp=110)
    for s in (-1, 1):
        a.ball((s * 6, 18.6, 24), (9, 2.4, 5.4), "Weave", "#5E93B4", sub=3, rot=(0, s * 24, s * 16))
        a.ball((s * 17, 8, -4), (8, 1.8, 4.6), "Weave", "#4C7C9C", sub=3, rot=(0, s * 20, -s * 24))
        a.ball((s * 11.4, 15.6, -20), 1.4, "Plain", "#1D1D1D", sub=2)


def car(col):
    def f(a):
        """Die-cast racer 30 long, facing -z, roof at 11."""
        def sec(z):
            return np.interp(z, [-15, -13, -6, 6, 12, 15], [2, 4, 5.6, 6, 6, 5])
        a.add(grid(lambda u, v: (6.6 * math.copysign(abs(math.cos(2 * math.pi * u)) ** .55, math.cos(2 * math.pi * u)) * (.82 + .18 * math.sin(math.pi * min(1, v * 1.1))),
                                 2.2 + (sec(-15 + 30 * v)) * (.5 + .5 * math.copysign(abs(math.sin(2 * math.pi * u)) ** .5, math.sin(2 * math.pi * u))), -15 + 30 * v), 28, 18, closed_u=True), "Plain", col, sharp=60)
        a.ball((0, 7.6, 2), (4.8, 4, 8), "Plain", "#CFE7EE", sub=3)
        a.box((0, 10.6, 13), (13, .9, 4), "Plain", col, bev=.3)
        for s in (-1, 1):
            a.box((s * 4.6, 9, 13.4), (.7, 3, 2.6), "Plain", col, bev=.2)
            for z in (-9, 9):
                a.cyl((s * 5.2, 3, z), (s * 7.6, 3, z), 3, "Plain", "#2B2D31", seg=22, bev=.5)
                a.cyl((s * 7.4, 3, z), (s * 7.9, 3, z), 1.7, "Bronze", "#D8DCE0", seg=16)
        a.add(text("7", 6, .3), "Plain", WHITE, T((0, 6.9, -9), (-78, 180, 0)))
    return f


def stepstool(a):
    """Two-step child's stool, treads at 14 and 28, 40 wide."""
    for x in (-18, 18):
        a.span((x - 1.2, 0, -14), (x + 1.2, 26, 0), "Wood", OAK, bev=.5, cuts=8)
        a.span((x - 1.2, 0, 0), (x + 1.2, 12, 14), "Wood", OAK, bev=.5, cuts=8)
    a.span((-21, 25.6, -15), (21, 28, 1), "Wood", OAKL, bev=.7, cuts=8)
    a.span((-21, 11.6, -1), (21, 14, 15), "Wood", OAKL, bev=.7, cuts=8)
    a.span((-17, 3, -13), (17, 6, -11), "Wood", OAK, bev=.4, cuts=8)


def xylophone(a):
    """Rainbow xylophone, 8 bars climbing 2.2 each (4 -> 19.4), 76 long along x: a musical stair."""
    cols = ["#D9574B", "#E58A4B", "#E9B44C", "#8DBF5A", "#3FA79B", "#4C86C8", "#6B5FB5", "#B45A9E"]
    for z0, z1 in ((-13, -8), (13, 8)):
        a.add(box((80, 3, 3), .6, 10), "Wood", OAK, T((0, 9, (z0 + z1) / 2), (0, 0, 14)))
        for x, y in ((-36, 0), (36, 0)):
            h = 9 + x * math.tan(math.radians(14)) - 1
            a.span((x - 1.8, 0, (z0 + z1) / 2 - 1.6), (x + 1.8, max(h, .6), (z0 + z1) / 2 + 1.6), "Wood", OAKD, bev=.4)
    for i in range(8):
        x = -34 + i * 9.7
        y = 9 + x * math.tan(math.radians(14)) + 2.6
        a.box((x, y, 0), (8.6, 1.4, 36 - i * 1.7), "Plain", cols[i], bev=.45, cuts=8)
        for s in (-1, 1):
            a.ball((x, y + .8, s * 11), .9, "Bronze", "#D8DCE0", sub=2)


def fairylights(a):
    """100 stud swag of fairy lights between two hooks at y = 0, sag 9."""
    a.ground = False
    f = lambda x: -9 * (1 - (x / 50) ** 2)
    a.tube([(x, f(x), 0) for x in range(-50, 51, 4)], .3, "Plain", "#3E5B46", sides=5)
    for i in range(13):
        x = -46 + i * 7.6
        a.lathe([(0, 0), (.6, -.1), (.6, -1), (0, -1)], "Plain", "#3E5B46", p=(x, f(x), 0), seg=8)
        a.lathe([(.5, -1), (1.2, -2), (1, -3.2), (0, -4.2)], "Glow", ["#FFD98A", "#FF9E7A", "#9FE3D6"][i % 3], p=(x, f(x), 0), seg=10, glow=True)


def rocketlamp(a):
    """Sock: crumpled striped sock, 22 long (floor clutter)."""
    def f(u, v):
        t = 2 * math.pi * u
        c = spline([(0, 3, 10), (0, 3.2, 3), (0, 3, -3), (3, 2.4, -8), (8, 2, -10)], 21)
        p = c[int(round(v * 20))]
        return (p.x + 3.4 * math.cos(t) * (1 if v < .7 else .85), max(0, p.y + (2.6 + .4 * math.sin(v * 30)) * math.sin(t)), p.z + (1.2 * math.cos(t) if v > .6 else 0))
    a.add(grid(f, 18, 20, 0, closed_u=True), "Weave", lambda co, n: rgb(CORAL) if int((co.z + co.x * .4 + 30) / 2.2) % 2 else rgb(WHITE), sharp=90)


B = {
    "R_Wardrobe": wardrobe, "R_Teepee": teepee, "R_Dollhouse": dollhouse, "R_ToyChest": toychest, "R_FishTank": fishtank, "R_Dino": dino,
    "R_Brick_A": brick(4, 2, 9.6, "#D9574B"), "R_Brick_B": brick(2, 2, 9.6, "#4C86C8"), "R_Brick_C": brick(4, 2, 4.2, "#E9B44C"), "R_Brick_D": brick(2, 2, 4.2, "#5FAE6C"), "R_Brick_E": brick(6, 2, 4.2, "#F1ECDF"),
    "R_WallShelf": wallshelf, "R_Trophy": trophy, "R_Frame_A": frame(0), "R_Frame_B": frame(1), "R_WallClock": wallclock, "R_Radiator": radiator,
    "R_Guitar": guitar, "R_Bin": bin_, "R_Hamper": hamper, "R_Pendant": pendant, "R_Robot": robot, "R_GameBoxes": gameboxes, "R_Whale": whale,
    "R_Car_A": car("#D9574B"), "R_Car_B": car("#3FA79B"), "R_StepStool": stepstool, "R_Xylophone": xylophone, "R_FairyLights": fairylights, "R_Sock": rocketlamp,
}
pack("W3_Room2", B, cols=8)

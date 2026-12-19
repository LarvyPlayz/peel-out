"""W3_Room: the Giant Room. One rule: 1 stud = 1 cm of a real bedroom, so every size below is a real-life size."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

OAK, OAKL, OAKD, WAL = "#C68A52", "#DDA86C", "#8F5A33", "#7A4A2C"
CREAM, WHITE, TEAL, CORAL, NAVY, MUST, BRASS, PINK = "#F3E4C8", "#FBF6EC", "#3FA79B", "#E8745A", "#34557E", "#E9B44C", "#C9973F", "#EFA7A0"
BOOKS = ["#B8483C", "#2F6C8F", "#3F8A62", "#D99A3A", "#7C5296", "#E0D2B4", "#2B4A5E", "#C9674B", "#5C9AA0", "#A33F56"]


def circle(r, y, n=36, cx=0, cz=0, rz=None):
    return [(cx + r * math.cos(2 * math.pi * k / n), y, cz + (rz or r) * math.sin(2 * math.pi * k / n)) for k in range(n)]


def flatbook(a, c, size, col, yaw=0, spine=-1):
    """Closed book lying flat: two covers, page block, rounded spine, brass bands."""
    w, h, d = size
    m = T(c, (0, yaw, 0))
    ct = .45
    for y in (ct / 2, h - ct / 2):
        a.add(box((w, ct, d), .12), "Weave", col, m @ T((0, y, 0)), jitter=.04)
    a.add(box((w - 1.2, h - 2 * ct, d - 1.4), .1), "Plain", "#EFE3C8", m @ T((0, h / 2, 0)), jitter=.05)
    a.add(tube([(-w / 2, h / 2, spine * d / 2), (w / 2, h / 2, spine * d / 2)], h * .52, 12, flat=.55), "Weave", col, m)
    for x in (-w * .32, w * .32):
        a.add(tube([(x - .4, h / 2, spine * d / 2), (x + .4, h / 2, spine * d / 2)], h * .56, 12, flat=.58), "Bronze", BRASS, m)


def book(a, c, size, col):
    """Standing book: size (thickness, height, depth), spine toward +z."""
    w, h, d = size
    m = T(c)
    ct = .4
    for x in (-w / 2 + ct / 2, w / 2 - ct / 2):
        a.add(box((ct, h, d), .12), "Weave", col, m @ T((x, h / 2, 0)), jitter=.04)
    a.add(box((w - 2 * ct, h - .5, d - 1.0), .1), "Plain", "#EFE3C8", m @ T((0, h / 2, -.2)), jitter=.05)
    a.add(tube([(0, 0, d / 2), (0, h, d / 2)], w * .5, 12), "Weave", col, m)
    for y in (h * .16, h * .84):
        a.add(tube([(0, y - .3, d / 2), (0, y + .3, d / 2)], w * .54, 12), "Bronze", BRASS, m)


def rowA(a, seed, length):
    rng = random.Random(seed)
    x = -length / 2
    while x < length / 2 - 2.5:
        w = rng.uniform(2.6, 5.2)
        h, d = rng.uniform(17, 25), rng.uniform(14, 18)
        book(a, (x + w / 2, 0, 8 - d / 2), (w, h, d), rng.choice(BOOKS))
        x += w + .08


def bookstairs(a, flip):
    """Books sorted by size: tops climb 3.75 at a time (a jump is 4.9). The last three are pulled out 8 past
    the shelf lip: under the next board there is no headroom to jump, so that is where you climb."""
    for i in range(7):
        h = 3.75 * (i + 1)
        book(a, ((-21.6 + 7.2 * i) * flip, 0, 0 if i < 4 else 12.5), (7, h, 21), BOOKS[(i * 3 + (1 if flip < 0 else 0)) % 10])


def stackstairs(a, flip):
    rng = random.Random(5 + flip)
    for i in range(7):
        for k in range(i + 1):
            flatbook(a, ((-24.6 + 8.2 * i) * flip + rng.uniform(-.2, .2), 3.75 * k, (12.5 if i >= 4 else 0) + rng.uniform(-.4, .4)),
                     (8.2, 3.75, 20), BOOKS[(i * 2 + k * 3) % 10], rng.uniform(-3, 3), 1)


def bookshelf(a):
    for x in (-46.5, 46.5):
        a.span((x - 1.6, 0, -15), (x + 1.6, 186, 15), "Wood", OAK, bev=.4, cuts=14)
    for y in (10, 40, 70, 100, 130, 160):
        a.span((-45, y - 2.4, -14.5), (45, y, 15), "Wood", OAKL, bev=.35, cuts=12)
    a.span((-50, 186, -15), (50, 189, 18), "Wood", OAK, bev=.8, cuts=12)
    a.span((-49, 183.6, -15), (49, 186, 16.8), "Wood", OAKD, bev=.6, cuts=14)
    a.span((-45, 0, 10), (45, 7.6, 12), "Wood", OAKD, bev=.3, cuts=12)
    for i in range(9):
        a.span((-45 + 10 * i + .1, 7, -15), (-35 + 10 * i - .1, 184, -13.8), "Wood", OAKD, bev=.2, cuts=20, jitter=.07)


def bed(a):
    for x in (-74, 74):
        for z, h in ((-101, 108), (101, 66)):
            a.cyl((x, 0, z), (x, h, z), 4.2, "Wood", OAK, r2=3.6, seg=18)
            a.ball((x, h + 4.4, z), 5.2, "Wood", OAKL)
            a.cyl((x, h, z), (x, h + 1.4, z), 5, "Wood", OAKD, seg=18)
    for x in (-74, 74):
        a.span((x - 2, 24, -98), (x + 2, 40, 98), "Wood", OAK, bev=.8, cuts=14)
    for z, top in ((-101, 98), (101, 58)):
        a.span((-72, top - 8, z - 2), (72, top, z + 2), "Wood", OAK, bev=1, cuts=14)
        a.span((-72, 26, z - 2), (72, 36, z + 2), "Wood", OAK, bev=1, cuts=14)
        for i in range(11):
            x = -60 + 12 * i
            a.cyl((x, 34, z), (x, top - 7, z), 1.7, "Wood", OAKL, seg=12)
    a.box((0, 41, 0), (142, 18, 194), "Weave", WHITE, bev=6, cuts=16)
    for y in (33.5, 48.5):
        a.add(tube([(-71, y, -97), (71, y, -97), (71, y, 97), (-71, y, 97)], .7, 6, closed=True), "Weave", TEAL)


def quilt(co, n):
    u, v = (co.x + 408) / 17, (co.z + 408) / 17
    i, j = int(u), int(v)
    base = rgb(["#4C86A8", "#E9DCC0", "#D9775F", "#6FAE9F", "#E3B45C"][(i * 2 + j * 3 + (i * j) % 3) % 5])
    e = min(u - i, 1 - u + i, v - j, 1 - v + j)
    return base * (.80 if e < .06 else 1)


def duvet(a):
    """Quilt over the mattress, tucked to hang 28 down each side."""
    def top(u, v):
        x, z = -80 + 160 * u, -46 + 150 * v
        y = 50.6 + .9 * abs(math.sin((x + 408) / 17 * math.pi) * math.sin((z + 408) / 17 * math.pi)) ** .5 + .5 * noise.noise(V((x * .03, z * .03, 3)))
        for o in (abs(x) - 72, z - 97):
            if o > 0:
                y -= o * 3.1 + .6 * math.sin((z if abs(x) > 72 else x) * .28)
        return (max(-74.5, min(74.5, x)), max(y, 22), min(z, 100.5))
    a.add(grid(top, 56, 52, .9), "Weave", quilt, sharp=70)


def pillow(a, w=52, d=34, h=13, col=WHITE, trim=TEAL, button=False):
    def f(s):
        def g(u, v):
            x, z = u * 2 - 1, v * 2 - 1
            e = (1 - abs(x) ** 3.2) * (1 - abs(z) ** 3.2)
            px, pz = x * (1 - .05 * (1 - z * z)), z * (1 - .06 * (1 - x * x))
            y = max(e, 0) ** .42
            if button:
                y -= .34 * math.exp(-(x * x + z * z) * 16)
            y += .05 * noise.noise(V((x * 3, z * 3, s))) * e
            return (px * w / 2, h / 2 + s * y * h / 2, pz * d / 2)
        return g
    both = grid(f(1), 28, 22)
    lower = grid(f(-1), 28, 22)
    me = bpy.data.meshes.new("p")
    lower.to_mesh(me)
    both.from_mesh(me)
    bmesh.ops.remove_doubles(both, verts=both.verts[:], dist=.01)
    a.add(both, "Weave", col, sharp=120)
    rim = []
    for k in range(48):
        t = 2 * math.pi * k / 48
        c, s = math.cos(t), math.sin(t)
        q = max(abs(c), abs(s))
        x, z = c / q, s / q
        rim.append((x * (1 - .05 * (1 - z * z)) * w / 2, h / 2, z * (1 - .06 * (1 - x * x)) * d / 2))
    a.add(tube(rim, .7, 6, closed=True), "Weave", trim)
    if button:
        a.ball((0, h * .83, 0), (2.8, 1.2, 2.8), "Weave", trim, sub=2)


def beanbag(a):
    def w(co):
        t = math.atan2(co.z, co.x)
        k = 1 + .035 * math.sin(t * 8) * (1 if co.y > 2 else .4)
        return V((co.x * k, co.y + .8 * noise.noise(co * .12), co.z * k))
    P = spline([(r, y, 0) for r, y in [(0, 0), (22, 0), (28, 3), (30.5, 9), (28, 16), (22, 20.5), (14, 20.5), (6, 18.6), (0, 18)]], 34)
    P = [V((0 if i in (0, 33) else max(p.x, .4), p.y, 0)) for i, p in enumerate(P)]
    a.add(lathe([(p.x, p.y) for p in P], 48, w), "Weave", CORAL, sharp=120)
    for k in range(8):
        t = math.pi * 2 * k / 8 + .2
        a.add(tube([w(V((p.x * math.cos(t), p.y, p.x * math.sin(t)))) for p in P[8:]], .35, 5), "Weave", "#F7D9B8")


def nightstand(a):
    a.span((-22, 50, -20), (22, 54, 21), "Wood", OAKL, bev=.8, cuts=12)
    for x in (-19, 19):
        for z in (-17, 17):
            a.cyl((x, 0, z), (x, 12, z), 1.6, "Wood", OAKD, r2=2.4, seg=14)
        a.span((x - 1.5, 11, -18), (x + 1.5, 50, 18), "Wood", OAK, bev=.4, cuts=12)
    a.span((-19, 11, -18), (19, 14, 18), "Wood", OAK, bev=.4, cuts=12)
    a.span((-19, 30, -18), (19, 32, 18), "Wood", OAK, bev=.4, cuts=12)
    a.span((-19, 12, -18.5), (19, 50, -17), "Wood", OAKD, bev=.2, cuts=12)
    a.span((-17.5, 33, 12), (17.5, 49, 26), "Wood", TEAL, bev=.6, cuts=10)
    a.ball((0, 41, 27.4), 1.9, "Bronze", BRASS, sub=2)


def tablelamp(a):
    a.lathe([(0, 0), (9, 0), (9.4, 1.2), (4, 2.6), (3, 4), (6.5, 9), (8, 14), (6.5, 19), (2.4, 23), (1.4, 25), (1.2, 36), (0, 36)], "Plain", "#6FB0A6", seg=32, sharp=60)
    a.lathe([(17, 27), (16.6, 27), (16.2, 28.6), (10.9, 48.6), (10.6, 50), (11, 50.4), (11.4, 50), (11.78, 48.6), (14.4, 38.5), (17, 28.6), (17.4, 27), (17, 27)], "Glow", "#F2CE8E", seg=36, sharp=60, glow=True)
    for r, y in ((17.3, 27.3), (11.2, 50)):
        a.add(tube(circle(r, y), .5, 6, closed=True), "Bronze", BRASS)
    a.ball((0, 40, 0), 4.2, "Glow", "#FFE7A8", sub=2, glow=True)


def desklamp(a):
    a.lathe([(0, 0), (10, 0), (10.6, 1), (9.6, 2.2), (2, 3), (0, 3)], "Plain", CORAL, seg=32, sharp=50)
    for x in (-1, 1):
        a.cyl((x, 2, 0), (x, 24, 9), .55, "Bronze", BRASS, seg=10)
        a.cyl((x, 24, 9), (x, 43, -8), .55, "Bronze", BRASS, seg=10)
    a.cyl((-2, 24, 9), (2, 24, 9), 1.8, "Plain", CORAL, seg=16)
    a.cyl((-2, 43, -8), (2, 43, -8), 1.8, "Plain", CORAL, seg=16)
    m = T((0, 41, -13), (28, 0, 0))
    a.add(lathe([(0, 5), (3, 5), (4, 3.6), (4.6, 1), (9.6, -8), (9.2, -8), (4, 0), (0, 0)], 32), "Plain", CORAL, m, sharp=50)
    a.add(lathe([(0, 0), (3.4, -3), (3.6, -5), (2, -7.4), (0, -8)], 18), "Glow", "#FFF0BE", m, glow=True)


def desk(a):
    a.span((-70, 70, -33), (70, 74, 33), "Wood", OAKL, bev=.9, cuts=14)
    a.span((-67, 58, -30), (67, 70, -28), "Wood", OAK, bev=.3, cuts=14)
    for x in (-66, 66):
        for z in (-29, 29):
            a.span((x - 2.4, 0, z - 2.4), (x + 2.4, 70, z + 2.4), "Wood", OAK, bev=.7, cuts=14)
    a.span((26, 8, -28), (64, 70, 29), "Wood", OAK, bev=.5, cuts=14)
    for i, (y0, y1) in enumerate(((10, 28), (30, 48), (50, 68))):
        a.span((28, y0, 28), (62, y1, 31), "Wood", [TEAL, CREAM, CORAL][i], bev=.7, cuts=10)
        ym = (y0 + y1) / 2
        a.add(tube([(40, ym + 2, 31), (40, ym, 33.4), (50, ym, 33.4), (50, ym + 2, 31)], .7, 8), "Bronze", BRASS)


def chair(a):
    a.box((0, 43, 0), (42, 4, 40), "Wood", OAKL, bev=1.6, cuts=8)
    a.box((0, 46.2, 0), (36, 3.4, 34), "Weave", MUST, bev=1.6, cuts=8)
    for x in (-18, 18):
        a.cyl((x * 1.08, 0, 18), (x, 41, 16), 1.5, "Wood", OAK, r2=2.2, seg=14)
        a.cyl((x * 1.08, 0, -19), (x, 46, -17), 1.5, "Wood", OAK, r2=2.2, seg=14)
        a.cyl((x, 44, -17), (x * .94, 94, -21), 2.1, "Wood", OAK, r2=1.7, seg=14)
        a.cyl((x, 18, -18), (x, 18, 17), 1, "Wood", OAKD, seg=10)
    a.add(grid(lambda u, v: (-19 + 38 * u, 82 + 13 * v + 2.5 * math.sin(u * math.pi), -20 - 2.6 * math.sin(u * math.pi) - v), 16, 6, 2.6), "Wood", OAKL, sharp=50)
    for x in (-9, 0, 9):
        a.cyl((x, 45, -17), (x, 84, -22), 1.1, "Wood", OAK, seg=10)
    a.cyl((-18, 26, 17), (18, 26, 17), 1, "Wood", OAKD, seg=10)


def dresser(a):
    a.span((-55, 80, -24), (55, 84, 26), "Wood", OAKL, bev=.9, cuts=14)
    for x in (-53, 53):
        a.span((x - 1.5, 4, -23), (x + 1.5, 80, 23), "Wood", OAK, bev=.4, cuts=14)
        for z in (-19, 19):
            a.cyl((x * .94, 0, z), (x * .94, 6, z), 2.2, "Wood", OAKD, r2=3, seg=14)
    a.span((-52, 4, -23), (52, 80, -21.5), "Wood", OAKD, bev=.2, cuts=16)
    for y in (5, 30, 55):
        a.span((-52, y - 1.4, -22), (52, y, 22), "Wood", OAK, bev=.2, cuts=16)
    for (y0, y1), out, col in (((6, 28), 44, TEAL), ((31, 53), 28, CREAM), ((56, 78), 14, CORAL)):
        z0, z1 = -18 + out, 21 + out
        a.span((-51, y0, z1), (51, y1, z1 + 2.8), "Wood", col, bev=.8, cuts=12)
        for x in (-49, 49):
            a.span((x - .9, y0 + 1, z0), (x + .9, y1 - 2, z1), "Wood", OAKL, bev=.2, cuts=12)
        a.span((-49, y0 + 1, z0), (49, y0 + 2.4, z1), "Wood", OAKL, bev=.2, cuts=16)
        a.span((-49, y0 + 1, z0), (49, y1 - 2, z0 + 1.4), "Wood", OAKL, bev=.2, cuts=16)
        ym = (y0 + y1) / 2
        for x in (-25, 25):
            a.add(tube([(x - 6, ym + 2, z1 + 2.6), (x - 6, ym, z1 + 5), (x + 6, ym, z1 + 5), (x + 6, ym + 2, z1 + 2.6)], .75, 8), "Bronze", BRASS)


def clothes(a):
    """Folded jumpers heaped in a drawer: the soft thing you bounce on."""
    for i, (x, col) in enumerate(((-32, "#D9775F"), (-2, "#5E93B4"), (30, "#E5BE6C"))):
        for k in range(3):
            def f(u, v, k=k, i=i):
                p, q = u * 2 - 1, v * 2 - 1
                e = max((1 - abs(p) ** 6) * (1 - abs(q) ** 6), 0) ** .3
                return (p * 14.4, k * 5.4 + e * 5.6 + .5 * noise.noise(V((p * 2, q * 2, k + i * 9))), q * 15)
            a.add(grid(f, 18, 16), "Weave", [col, "#F1E6D2", col][k], T((x, 0, 0), (0, (i - 1) * 4, 0)), sharp=80)


def blocks(letter, col):
    def f(a):
        a.box((0, 7, 0), (13, 13, 13), "Wood", "#EBC894", bev=.5, cuts=1.5)
        for (dx, dy, dz), yaw, pit in (((0, 0, 1), 0, 0), ((0, 0, -1), 180, 0), ((1, 0, 0), 90, 0), ((-1, 0, 0), -90, 0), ((0, 1, 0), 0, -90)):
            m = T((dx * 6.5, 7 + dy * 6.5, dz * 6.5), (pit, yaw, 0))
            for x, y, w, h in ((0, 6.2, 14, 1.6), (0, -6.2, 14, 1.6), (6.2, 0, 1.6, 14), (-6.2, 0, 1.6, 14)):
                a.add(box((w, h, 1), .3), "Wood", col, m @ T((x, y, 0)))
            a.text(letter, 10.5, .9, "Wood", col, m @ T((0, -.3, .2)))
    return f


TRACK = [(-84, 0, -20), (-58, 0, -52), (-14, 0, -46), (16, 0, -10), (43, 0, -20), (50, 0, -70), (95, 0, -126), (148, 0, -104), (164, 0, -44), (163, 0, 18),
         (122, 0, 42), (56, 0, 46), (-8, 0, 54), (-60, 0, 50), (-88, 0, 20)]


def loop(pts, n):
    P = [V(p) for p in pts]
    m, out = len(P), []
    for i in range(n):
        t = i / n * m
        k, u = int(t), t - int(t)
        q0, q1, q2, q3 = (P[(k + j - 1) % m] for j in range(4))
        out.append(0.5 * ((2 * q1) + (q2 - q0) * u + (2 * q0 - 5 * q1 + 4 * q2 - q3) * u * u + (3 * q1 - q0 - 3 * q2 + q3) * u ** 3))
    return out


def track(a):
    """Wooden train loop in room space (the train runs on the same TRACK points, see GiantRoom.luau)."""
    P = loop(TRACK, 260)
    n = len(P)
    prof = [(-8, 0), (-8, 1.5), (-5.6, 1.5), (-5.3, .8), (-3.9, .8), (-3.6, 1.5), (3.6, 1.5), (3.9, .8), (5.3, .8), (5.6, 1.5), (8, 1.5), (8, 0)]
    for s in range(13):
        bm = bmesh.new()
        rows = []
        for i in range(s * 20, s * 20 + 21):
            p, t = P[i % n], (P[(i + 1) % n] - P[(i - 1) % n]).normalized()
            r = V((-t.z, 0, t.x))
            sh = t * (.25 if i == s * 20 else -.25 if i == s * 20 + 20 else 0)
            rows.append([bm.verts.new(p + sh + r * x + V((0, y, 0))) for x, y in prof])
        for A, B in zip(rows, rows[1:]):
            for k in range(len(prof)):
                bm.faces.new((A[k], A[(k + 1) % len(prof)], B[(k + 1) % len(prof)], B[k]))
        bm.faces.new(rows[0][::-1])
        bm.faces.new(rows[-1])
        a.add(bm, "Wood", OAKL if s % 2 else "#E6BB82", sharp=30)


def wheels(a, zs, r=2.8):
    for z in zs:
        for x in (-6.6, 6.6):
            a.cyl((x - .9, r + 1, z), (x + .9, r + 1, z), r, "Wood", CORAL, seg=20)
            a.cyl((x - 1.2, r + 1, z), (x + 1.2, r + 1, z), .9, "Bronze", BRASS, seg=10)


def engine(a):
    a.box((0, 5, 0), (12, 2.4, 34), "Wood", OAKD, bev=.6, cuts=8)
    a.cyl((0, 11.4, -15), (0, 11.4, 4), 5.6, "Plain", TEAL, seg=28, bev=.8)
    for z in (-13, -6, 1):
        a.cyl((0, 11.4, z - .5), (0, 11.4, z + .5), 5.9, "Bronze", BRASS, seg=28)
    a.lathe([(0, 0), (2, 0), (1.7, 4.6), (2.6, 6), (2.9, 7), (2.2, 7.2), (0, 7.2)], "Plain", CORAL, p=(0, 16.4, -11))
    a.ball((0, 17, -3), 2.3, "Bronze", BRASS, sub=2)
    a.box((0, 13, 10), (12.4, 14, 11.6), "Plain", CORAL, bev=1.2, cuts=5)
    a.box((0, 21, 10), (15, 2, 14.6), "Wood", OAKL, bev=.9)
    for x in (-6.3, 6.3):
        a.box((x, 15, 10), (.5, 5.6, 6), "Plain", "#FFE9B8", bev=.2)
    a.cyl((0, 11.4, -15.6), (0, 11.4, -15), 4.4, "Wood", OAKL, seg=24)
    for x in (-1.6, 1.6):
        a.ball((x, 12.6, -15.8), (.8, 1.1, .5), "Plain", "#33261F", sub=2)
    a.add(tube([(-2, 10.4, -15.8), (0, 9.2, -16), (2, 10.4, -15.8)], .3, 6), "Plain", "#33261F")
    a.ball((0, 5, -18), 1.8, "Plain", "#5A5F66", sub=2)
    wheels(a, (-12, -4, 11))


def wagon(a):
    a.box((0, 4.9, 0), (13, 2.2, 27), "Wood", OAKL, bev=.6, cuts=8)
    for i in range(5):
        a.box((0, 6.2, -10.8 + 5.4 * i), (12.6, .7, 5), "Wood", "#EBC894", bev=.2, jitter=.06)
    for z in (-14.4, 14.4):
        a.ball((0, 4.9, z), 1.2, "Plain", "#5A5F66", sub=2)
    wheels(a, (-8, 8), 2.5)


def teddy(a):
    F, FL = "#B97F4E", "#E3BE8F"
    def fur(co, n):
        return rgb(F) * (1 + .10 * noise.noise(co * .9) + .05 * noise.noise(co * 3))
    a.ball((0, 21, 0), (20, 22, 17), "Weave", fur, sub=4)
    a.ball((0, 20, 7), (14, 16, 12), "Weave", FL, sub=4)
    a.ball((0, 53, 1), (17, 15.5, 15), "Weave", fur, sub=4)
    a.ball((0, 49, 13), (8, 6.4, 6), "Weave", FL, sub=3)
    a.ball((0, 51.6, 18.4), (2.8, 2, 1.6), "Plain", "#33241C", sub=2)
    a.add(tube([(0, 50, 19), (0, 46.4, 18.8), (-1.8, 45, 18.4), (-4, 45.8, 17.2)], .35, 6), "Plain", "#33241C")
    a.add(tube([(0, 46.4, 18.8), (1.8, 45, 18.4), (4, 45.8, 17.2)], .35, 6), "Plain", "#33241C")
    for s in (-1, 1):
        a.ball((s * 6.4, 56, 14.2), (1.9, 2.1, 1.2), "Plain", "#2A1D17", sub=2)
        a.ball((s * 5.9, 56.8, 15.2), (.6, .6, .4), "Plain", "#FFFFFF", sub=1)
        a.ball((s * 13.6, 66, 0), (6.4, 6.4, 3.4), "Weave", fur, sub=3)
        a.ball((s * 13.2, 65.6, 2), (4, 4, 2.4), "Weave", FL, sub=3)
        a.ball((s * 20, 29, 5), (7, 14, 7), "Weave", fur, sub=3, rot=(-28, 0, s * 22))
        a.ball((s * 15, 8.4, 20), (8.6, 8.4, 17), "Weave", fur, sub=3, rot=(0, s * 14, 0))
        a.ball((s * 18.6, 10, 35), (7.2, 8.4, 3), "Weave", FL, sub=3, rot=(0, s * 14, 0))
        a.ball((s * 6, 39.6, 14), (6.4, 4, 2.6), "Weave", CORAL, sub=3, rot=(0, 0, s * 12))
    a.ball((0, 39.6, 15), 2.4, "Weave", CORAL, sub=2)
    a.box((11, 17, 13.4), (8, 8, .8), "Weave", TEAL, r=(0, 38, 8), bev=.3)


def ball(a):
    cols = [rgb(c) for c in ("#E8745A", "#FBF6EC", "#3FA79B", "#FBF6EC", "#E9B44C", "#FBF6EC")]
    def c(co, n):
        return cols[int((math.atan2(co.z, co.x) + math.pi) / (2 * math.pi) * 6 + 1e-6) % 6] if abs(co.y - 15) < 13.6 else rgb(NAVY)
    a.ball((0, 15, 0), 15, "Plain", c, sub=5, sharp=90)


def globe(a):
    def land(co, n):
        d = (co - V((0, 22, 0))).normalized()
        k = noise.fractal(d * 1.7 + V((5, 2, 9)), 1, 2, 4)
        return rgb("#7DB36B") if k > .12 else rgb("#E6D7A2") if k > .06 else rgb("#4C9BC0")
    a.ball((0, 22, 0), 12, "Plain", land, sub=5, sharp=90)
    a.add(tube([(0, 22 + 13.6 * math.cos(t), 13.6 * math.sin(t)) for t in [math.radians(d) for d in range(-10, 195, 12)]], .7, 8), "Bronze", BRASS)
    a.lathe([(0, 0), (9, 0), (9.4, 1.2), (6, 2.6), (1.6, 4), (1.2, 8.6), (0, 8.6)], "Wood", WAL, seg=28, sharp=50)


def rocket(a):
    body = [(p.x, p.y) for p in spline([(5, 10, 0), (8.6, 20, 0), (9, 34, 0), (6.6, 46, 0), (.2, 58, 0)], 26)]
    a.lathe([(0, 10)] + body + [(0, 58.2)], "Plain", lambda co, n: rgb(CORAL) if co.y > 43 or co.y < 14 else rgb(WHITE), seg=36, sharp=60)
    for k in range(4):
        fin = grid(lambda u, v: (6 + 9 * u * (1 - .35 * v), 2 + 8 * (1 - u) * .9 + 16 * v * (1 - u * .55), 0), 8, 8, 1.4)
        a.add(fin, "Plain", TEAL, T((0, 0, 0), (0, 90 * k + 45, 0)) @ T((0, 0, .7)), sharp=50)
    a.lathe([(0, 4), (5, 4), (3.8, 10), (0, 10)], "Bronze", BRASS, seg=24)
    for y in (34, 24):
        a.add(tube([(3.1 * math.cos(t), y + 3.1 * math.sin(t), 8.6) for t in [2 * math.pi * k / 24 for k in range(24)]], .6, 6, closed=True), "Bronze", BRASS)
        a.ball((0, y, 7.4), (2.9, 2.9, 1.9), "Glow", "#BDEBFF", sub=2, glow=True)


def leafblade(a, c, L, yaw, pitch, col="#5FA35A"):
    def f(u, v):
        s = v * 2 - 1
        w = .46 * math.sin(math.pi * min(1, u * .96 + .04) ** .62) * (1 - .25 * u)
        return (s * w * L, -.07 * L * (1 - s * s) + .05 * L * abs(s) - .16 * L * u * u, -u * L)
    c1, c2 = rgb(col), rgb("#CFE39A")
    a.add(grid(f, 12, 8, .22), "Leaf", lambda co, n: c1 if noise.noise(co * .55) < .22 else c1 * .45 + c2 * .55, T(c, (pitch, yaw, 0)), sharp=80)


def pothos(a):
    a.lathe([(0, 0), (9, 0), (9.6, .6), (12.4, 17), (13.4, 17.4), (13.4, 20), (11.8, 20), (11.4, 17.6), (0, 17.6)], "Plain", "#E9E0CF", seg=36, sharp=45)
    rng = random.Random(8)
    for k in range(22):
        t = 2.4 * k
        r = 4 + 8 * ((k * 7) % 10) / 10
        leafblade(a, (math.cos(t) * r, 22 + rng.uniform(0, 7), math.sin(t) * r), 8 + rng.uniform(-1, 3), math.degrees(-t) - 90, rng.uniform(-25, 25))


def leafpad(a):
    """One big pothos leaf, origin = the middle of its flat walkable top. 15 long, 13 wide, stem toward +z."""
    def f(u, v):
        s = v * 2 - 1
        w = 6.8 * max(0, math.sin(math.pi * min(1, u * .97 + .03) ** .6)) ** .8 * (1 - .18 * u)
        return (s * w, -.12 + .5 * abs(s) ** 2.5 - 3.2 * max(0, u - .8), 7.5 - 15 * u)
    c1, c2, c3 = rgb("#5FA35A"), rgb("#D6E8A4"), rgb("#3F7D46")
    def colr(co, n):
        if abs(co.x) < .5:
            return c2
        if noise.noise(co * .35 + V((3, 0, 1))) > .22:
            return c2 * .5 + c1 * .5
        return c1 if abs(math.sin(co.x * .5 + abs(co.z) * .9)) > .12 else c3
    a.add(grid(f, 20, 14, .6), "Leaf", colr, sharp=80)
    a.tube(spline([(0, -.2, 7), (0, 1.2, 11), (0, 5, 14)], 8), .45, "Leaf", "#86B86A", sides=7)


def vine(a):
    """Stem the leaf pads hang from: a 30 stud segment, stackable."""
    a.tube([(math.sin(i / 20 * 2 * math.pi) * 1.1, -i * 1.5, math.cos(i / 20 * 2 * math.pi) * .8) for i in range(21)], .75, "Leaf", "#6F9E57", sides=8)
    for i in range(5):
        leafblade(a, (0, -3 - i * 6, 0), 6.5, 70 + i * 139, 20)


def backpack(a):
    def soft(c, s, col, b=4):
        a.box(c, s, "Weave", col, bev=b, cuts=5)
    soft((0, 23, 0), (34, 46, 18), NAVY, 7)
    soft((0, 14, 11), (27, 22, 9), "#3E6796", 3.5)
    a.box((0, 24.4, 11), (28, 1.6, 10), "Weave", MUST, bev=.6)
    for s in (-1, 1):
        soft((s * 18, 13, 0), (6, 20, 12), "#3E6796", 2.4)
        a.tube(spline([(s * 9, 42, -8), (s * 11, 38, -15), (s * 12, 20, -15), (s * 11, 5, -9)], 14), 1.9, "Weave", "#2A4465", sides=8, flat=.45)
    a.tube(spline([(-5, 45, -5), (-4, 50, -5), (4, 50, -5), (5, 45, -5)], 14), 1, "Weave", MUST, sides=8)
    a.add(tube([(14 * math.cos(t), 33 + 10 * math.sin(t), 9.2) for t in [math.radians(d) for d in range(0, 181, 10)]], .4, 6), "Bronze", BRASS)


def pencil(a, L=36, r=2.1, col=MUST):
    a.lathe([(0, 0), (r * .86, 0), (r * .9, 3), (r * .98, 3)], "Plain", PINK, seg=18)
    a.lathe([(r * 1.02, 3), (r * 1.02, 6)], "Bronze", "#C8CCD0", seg=18)
    a.lathe([(r, 6), (r, L - 7), (r * .98, L - 7)], "Wood", col, seg=6, sharp=20)
    a.lathe([(r * .98, L - 7), (r * .3, L - 1.8)], "Wood", "#EED2A2", seg=18)
    a.lathe([(r * .3, L - 1.8), (0, L)], "Plain", "#2E2A2C", seg=18)


def pencilcup(a):
    a.lathe([(0, 0), (9, 0), (9.4, .5), (9.4, 21.5), (9, 22), (8.4, 21.6), (8.4, 1), (0, 1)], "Plain", TEAL, seg=36, sharp=45)
    a.lathe([(9.6, 14), (9.6, 17)], "Plain", CREAM, seg=36)
    for x, z, rx, rz, c in ((3, 2, 6, -9, MUST), (-4, 1, -4, 10, CORAL), (0, -4, -11, 2, "#5C9AA0"), (4, -3, -7, -8, "#7C5296")):
        for prof, mat, col, seg in (([(1.5, 2), (1.5, 30)], "Wood", c, 6), ([(1.5, 30), (.4, 34)], "Wood", "#EED2A2", 14), ([(.4, 34), (0, 35.4)], "Plain", "#2E2A2C", 14)):
            a.add(lathe(prof, seg), mat, col, T((x, 0, z), (rx, 0, rz)), sharp=25)


def ruler(a):
    a.box((0, .6, 0), (84, 1.2, 9), "Wood", "#EBC77E", bev=.25, cuts=8)
    for i in range(41):
        d = 4 if i % 5 == 0 else 2
        a.add(box((.26, .12, d), 0), "Plain", "#4A3426", T((-40 + 2 * i, 1.22, 4.3 - d / 2)))
    for i in range(0, 41, 5):
        a.text(str(i // 5), 2.8, .12, "Plain", "#4A3426", T((-40 + 2 * i, 1.24, -1.6), (-90, 0, 0)))


def mug(a):
    a.lathe([(0, 0), (6.4, 0), (7.2, 1), (7.4, 15.6), (7, 16.2), (6.5, 15.6), (6.3, 13), (0, 13)], "Plain", CORAL, seg=36, sharp=45)
    a.tube([(7 + 4.6 * math.sin(t), 8.2 + 4.4 * math.cos(t), 0) for t in [math.radians(d) for d in range(8, 176, 14)]], 1.1, "Plain", CORAL, sides=10)
    a.lathe([(7.55, 5), (7.55, 7)], "Plain", WHITE, seg=36)


def laptop(a):
    a.box((0, .9, 0), (40, 1.8, 27), "Plain", "#C9CDD3", bev=.6, cuts=8)
    for r in range(5):
        for c in range(13):
            a.add(box((2.3, .4, 2.3), .15), "Plain", "#3B4048", T((-16.2 + c * 2.7, 1.95, -8.6 + r * 2.8)))
    a.add(box((11, .1, 7), .04), "Plain", "#AEB3BA", T((0, 1.85, 9)))
    m = T((0, 1.4, -13), (-14, 0, 0))
    a.add(box((40, 27, 1.3), .5, 8), "Plain", "#C9CDD3", m @ T((0, 13.5, -.7)))
    a.add(box((37, 23.6, .2), .08), "Glow", "#8FD3DE", m @ T((0, 14, .05)), glow=True)
    a.add(text("PEEL OUT", 5.6, .12), "Glow", "#FFF3C2", m @ T((0, 14.4, .2)), glow=True)


def clock(a):
    a.add(lathe([(0, -4), (8.4, -4), (9, -3.2), (9, 3.4), (8.4, 4), (0, 4)], 40), "Plain", TEAL, T((0, 11.6, 0), (90, 0, 0)), sharp=45)
    a.add(lathe([(0, 3.9), (7.6, 4.1), (0, 4.2)], 40), "Plain", WHITE, T((0, 11.6, 0), (90, 0, 0)))
    for k in range(12):
        t = math.pi * k / 6
        a.add(box((.5, 1.8 if k % 3 == 0 else 1, .3), 0), "Plain", "#33261F", T((6.4 * math.sin(t), 11.6 + 6.4 * math.cos(t), 4.2), (0, 0, -30 * k)))
    a.add(box((.7, 4.4, .3), .1), "Plain", "#33261F", T((1.5, 12.8, 4.4), (0, 0, -50)))
    a.add(box((.5, 6, .3), .1), "Plain", CORAL, T((-1.5, 13.8, 4.6), (0, 0, 34)))
    for s in (-1, 1):
        a.ball((s * 5.4, 21.4, 0), (4.2, 3, 4.2), "Bronze", BRASS, sub=3, rot=(0, 0, -s * 24))
        a.cyl((s * 5, 0, 0), (s * 4, 4, 0), 1, "Bronze", BRASS, seg=12)
    a.tube(spline([(-3, 22, 0), (0, 27, 0), (3, 22, 0)], 12), .6, "Bronze", BRASS, sides=8)


def door(a):
    """Door slab hinged at x = 0, 84 wide, 204 high."""
    a.span((0, 1, -2), (84, 204, 2), "Wood", "#F4ECDD", bev=.5, cuts=20)
    for x0, x1 in ((9, 38), (46, 75)):
        for y0, y1 in ((14, 88), (104, 192)):
            for z in (2, -2):
                a.add(tube([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], 1.5, 6, closed=True), "Wood", "#E5D8C0")
    for s in (1, -1):
        a.lathe([(0, 0), (3.4, 0), (3.2, .8), (1.2, 1.2), (1.1, 4), (2.9, 5.2), (3.6, 7.4), (2.6, 9.4), (0, 10)], "Bronze", BRASS, p=(78, 96, 2 * s), r=(90 * s, 0, 0), seg=28, sharp=50)


def doorframe(a):
    for x in (-5, 89):
        a.span((x - 5, 0, -5), (x + 5, 212, 5), "Wood", "#EADBC2", bev=1, cuts=20)
    a.span((-12, 206, -6), (96, 218, 6), "Wood", "#EADBC2", bev=1.2, cuts=20)


def window(a):
    """Frame for a 150 x 112 opening; origin = middle of the opening, room side = +z."""
    W = "#F7EEDD"
    for x in (-77, 77):
        a.span((x - 4, -60, -6), (x + 4, 60, 5), "Wood", W, bev=1, cuts=16)
    a.span((-84, 56, -6), (84, 66, 7), "Wood", W, bev=1.4, cuts=16)
    a.span((-88, -62, -6), (88, -56, 16), "Wood", W, bev=1.6, cuts=16)
    a.span((-80, -70, 0), (80, -62, 6), "Wood", "#EADBC2", bev=1, cuts=16)
    a.span((-2.4, -57, -4), (2.4, 57, 1), "Wood", W, bev=.8, cuts=16)
    for y in (-18, 20):
        a.span((-74, y - 1.5, -3.4), (74, y + 1.5, .4), "Wood", W, bev=.5, cuts=16)
    for s in (-1, 1):
        a.span((s * 38 - 1.2, -57, -3.2), (s * 38 + 1.2, 57, .2), "Wood", W, bev=.4, cuts=16)


def curtain(a):
    """Origin = top middle (the rod). 44 wide, 168 long, gathered by a tieback."""
    def f(u, v):
        tie = math.exp(-((v - .62) / .13) ** 2)
        w = 22 * (1 - .52 * tie)
        s = u * 2 - 1
        return (s * w - 9 * tie, -168 * v, (3.4 - 1.6 * tie) * math.sin(u * math.pi * 11) + .6 * math.sin(v * 9 + u * 5))
    c1, c2 = rgb("#E98C6C"), rgb("#F7D9B0")
    a.add(grid(f, 90, 44, .5), "Weave", lambda co, n: c2 if co.y < -158 or (-153 > co.y > -155) else c1, sharp=100)
    a.add(tube(circle(12.4, -104, 28, -9, 0, 4.6), 1.5, 8, closed=True, flat=1.6), "Weave", "#F7D9B0")


def rug(a):
    cols = ["#D9775F", "#F3E4C8", "#3FA79B", "#F3E4C8", "#E3B45C", "#F3E4C8", "#34557E"]
    for i in range(16):
        r0 = 1 - i / 16
        a.add(tube(circle(100 * r0, .55, 84, rz=68 * r0), 3.1, 8, closed=True, flat=.3), "Weave", cols[i % 7], sharp=80)
    a.add(lathe([(0, 0), (1, 0), (.98, .9), (0, .9)], 48), "Weave", "#E8D8BA", T((0, 0, 0), (0, 0, 0), (99, 1, 67)))


def plane(a):
    """Balsa glider, nose toward -z, origin = its middle. 72 wingspan."""
    a.lathe([(0, 0), (2.6, 2), (4.6, 12), (4.4, 24), (2.4, 46), (1, 52), (0, 52)], "Wood", "#F0CF96", p=(0, 0, -20), r=(90, 0, 0), seg=20, sharp=50)
    def wing(sp, ch, sweep, di, y, z):
        def f(u, v):
            s = u * 2 - 1
            c = ch * (1 - .45 * s * s)
            return (s * sp / 2, y + abs(s) * di + .13 * ch * math.sin(math.pi * v) * (1 - v), z + sweep * abs(s) + (v - .5) * c)
        return grid(f, 24, 10, .8)
    a.add(wing(72, 17, 5, 4, 3.6, -3), "Wood", lambda co, n: rgb(CORAL) if 24 < abs(co.x) < 30 else rgb("#F6DDB0"), sharp=60)
    a.add(wing(28, 9, 3, 1, 1, 27), "Wood", "#F6DDB0", sharp=60)
    a.add(grid(lambda u, v: (0, 1 + 12 * u, 22 + 4 * u + v * 9 * (1 - .4 * u)), 6, 6, .8), "Wood", CORAL, T((.4, 0, 0)))
    a.ball((0, 0, -22), (2, 2, 2.4), "Plain", CORAL, sub=2)
    for s in (0, 90):
        a.add(box((18, 1.8, .6), .25), "Wood", OAKD, T((0, 0, -24), (0, 0, s + 20)))


def planet(i):
    def f(a):
        c1, c2 = rgb(["#E7A15A", "#5AA6C9", "#D8745E", "#8FC08A", "#B59AD6"][i]), rgb(["#F6D9A4", "#CFEAF2", "#F3B79B", "#DCEFC2", "#E6DAF6"][i])
        def band(co, n):
            k = math.sin(co.y * (1.1 if i % 2 == 0 else .5) + 2.2 * noise.noise(co * .25 + V((i, 0, 0))))
            return c1 + (c2 - c1) * (.5 + .5 * k)
        a.ball((0, 0, 0), 9, "Plain", band, sub=5, sharp=90)
        if i in (0, 4):
            for r, w, c in ((13.4, 1.5, "#F1D9AE"), (16.2, .9, "#D9A66A")):
                a.add(tube(circle(r, 0, 56), w, 8, closed=True, flat=.22), "Plain", c, T((0, 0, 0), (18, 0, 14)))
    return f


def skateboard(a):
    def f(u, v):
        s = u * 2 - 1
        w = 10 * math.sqrt(max(.12, 1 - max(0, abs(s) - .78) ** 2 * 18))
        return ((v * 2 - 1) * w, 8.6 + 15 * max(0, abs(s) - .72) ** 1.4, s * 40)
    a.add(grid(f, 44, 10, 1.1), "Wood", lambda co, n: rgb("#3B4048") if n.y > .4 else rgb(CORAL), sharp=50)
    for z in (-24, 24):
        a.cyl((-8, 3.6, z), (8, 3.6, z), .8, "Bronze", "#C8CCD0", seg=12)
        a.box((0, 5.6, z), (5, 4, 6), "Bronze", "#C8CCD0", bev=.8)
        for x in (-7.6, 7.6):
            a.cyl((x - 2, 3.2, z), (x + 2, 3.2, z), 3.2, "Plain", CREAM, seg=22, bev=.7)


def shoebox(a):
    a.box((0, 7, 0), (34, 14, 21), "Plain", "#D7A06A", bev=.4, cuts=6)
    a.box((0, 13.4, 0), (35.4, 5, 22.4), "Plain", TEAL, bev=.5, cuts=6)
    a.text("KICKS", 7, .3, "Plain", WHITE, T((0, 6.4, 10.5)))


def sneaker(a):
    """Canvas high-top standing on its sole, toe toward -z."""
    def sole(u, v):
        t = 2 * math.pi * u
        z = math.cos(t) * 15
        return (math.sin(t) * (4.8 + 1.1 * math.sin((z + 15) / 30 * math.pi * 1.6 + 2.6)), v * 3, -z)
    b = grid(sole, 48, 2, 0, closed_u=True)
    bmesh.ops.holes_fill(b, edges=[e for e in b.edges if e.is_boundary])
    a.add(b, "Plain", WHITE, sharp=50)
    h = [0, .25, .5, .75, 1]
    def up(u, v):
        t = 2 * math.pi * u
        zc, ln = np.interp(v, h, [0, .5, 3.4, 6.2, 7]), np.interp(v, h, [14.2, 13.2, 9.6, 6.2, 6])
        wd, y = np.interp(v, h, [4.9, 4.9, 4.3, 3.8, 3.9]), np.interp(v, h, [3, 6, 10, 14.4, 19])
        return (math.sin(t) * wd * (1 - .12 * max(0, -math.cos(t))), y - 1.4 * max(0, math.cos(t)) * v, -math.cos(t) * ln + zc)
    a.add(grid(up, 44, 14, .6, closed_u=True), "Weave", CORAL, sharp=70)
    a.ball((0, 4.4, -10.4), (4.4, 3.6, 4.4), "Plain", WHITE, sub=3)
    for i in range(6):
        y, z = 8 + i * 1.9, -5.4 + i * 1.25
        a.tube([(-2.6, y - .4, z + .8), (0, y + .7, z - .9), (2.6, y - .4, z + .8)], .45, "Weave", WHITE, sides=6)


def floor(a):
    """Bedroom floor 460 x 380: boards 15 wide, like real 15 cm boards. Top at y = 0."""
    a.ground = False
    rng = random.Random(1)
    for i in range(26):
        z0, x = -195 + 15 * i, -230 - rng.uniform(0, 80)
        while x < 230:
            L = rng.uniform(90, 150)
            lo, hi = max(x, -230), min(x + L, 230)
            if hi - lo > 4:
                a.span((lo + .15, -3, z0 + .15), (hi - .15, 0, z0 + 14.85), "Wood", ["#C08E5C", "#B5814F", "#CB9A66", "#BD8854"][rng.randrange(4)], bev=.35, cuts=40, jitter=.05)
            x += L


def skirting(a):
    """100 stud run of skirting board along x, wall at z = 0, room toward +z. 13 high."""
    a.ground = False
    prof = [(0, 0), (2, 0), (2, 9), (1.6, 9.6), (1.6, 10.6), (1, 11.6), (.8, 13), (0, 13)]
    bm = bmesh.new()
    rows = [[bm.verts.new((x, y, z)) for z, y in prof] for x in (-50, -25, 0, 25, 50)]
    for A, B in zip(rows, rows[1:]):
        for k in range(len(prof)):
            bm.faces.new((A[k], A[(k + 1) % len(prof)], B[(k + 1) % len(prof)], B[k]))
    a.add(bm, "Wood", "#F7EEDD", sharp=25)


def crown(a):
    a.ground = False
    prof = [(0, 0), (1, 0), (2.4, 3), (5, 5.4), (8, 6.6), (8, 8), (0, 8)]
    bm = bmesh.new()
    rows = [[bm.verts.new((x, y - 8, z)) for z, y in prof] for x in (-50, 50)]
    for k in range(len(prof)):
        bm.faces.new((rows[0][k], rows[0][(k + 1) % len(prof)], rows[1][(k + 1) % len(prof)], rows[1][k]))
    a.add(bm, "Wood", "#F7EEDD", sharp=25)


def wallstar(a):
    """Padded star for the wallpaper pattern, back at z = 0."""
    a.ground = False
    bm = bmesh.new()
    c = bm.verts.new((0, 0, .9))
    v = [bm.verts.new(((4 if k % 2 == 0 else 1.9) * math.sin(k * math.pi / 5), (4 if k % 2 == 0 else 1.9) * math.cos(k * math.pi / 5), .05)) for k in range(10)]
    for k in range(10):
        bm.faces.new((c, v[(k + 1) % 10], v[k]))
    a.add(bm, "Plain", "#FFFFFF", sharp=20, normals=None)


def notebook(a):
    a.box((0, 1.4, 0), (22, 2.8, 30), "Weave", "#5C9AA0", bev=.4, cuts=6)
    a.box((.8, 1.4, 0), (21, 2.2, 29), "Plain", "#EFE3C8", bev=.1)
    for i in range(14):
        a.tube([(-11 + 1.5 * math.cos(t), 1.6 + 1.7 * math.sin(t), -13 + i * 2) for t in [math.radians(d) for d in range(0, 360, 40)]], .22, "Bronze", "#C8CCD0", sides=5, closed=True)


def crayon(a):
    a.lathe([(0, 0), (2, 0), (2.1, .3), (2.1, 21), (1.7, 21.6), (.9, 25.6), (.7, 26), (0, 26)], "Plain", WHITE, seg=22, sharp=40)
    a.lathe([(2.2, 2.6), (2.2, 19)], "Plain", "#D8D8D8", seg=22)


B = {
    "G_Bookshelf": bookshelf, "G_Bed": bed, "G_Duvet": duvet, "G_Pillow": pillow,
    "G_Cushion": lambda a: pillow(a, 30, 30, 11, "#F2A25C", WHITE, True), "G_Beanbag": beanbag,
    "G_Nightstand": nightstand, "G_TableLamp": tablelamp, "G_DeskLamp": desklamp, "G_Desk": desk, "G_Chair": chair,
    "G_Dresser": dresser, "G_Clothes": clothes,
    "G_BookRow_A": lambda a: rowA(a, 1, 34), "G_BookRow_B": lambda a: rowA(a, 2, 24), "G_BookRow_C": lambda a: rowA(a, 9, 16),
    "G_BookStairs_L": lambda a: bookstairs(a, 1), "G_BookStairs_R": lambda a: bookstairs(a, -1),
    "G_StackStairs_L": lambda a: stackstairs(a, 1), "G_StackStairs_R": lambda a: stackstairs(a, -1),
    "G_BookFlat_A": lambda a: flatbook(a, (0, 0, 0), (26, 4.2, 19), BOOKS[0]), "G_BookFlat_B": lambda a: flatbook(a, (0, 0, 0), (26, 4.2, 19), BOOKS[1]),
    "G_BookFlat_C": lambda a: flatbook(a, (0, 0, 0), (26, 4.2, 19), BOOKS[3]),
    "G_Block_A": blocks("A", CORAL), "G_Block_B": blocks("B", TEAL), "G_Block_P": blocks("P", MUST), "G_Block_E": blocks("E", NAVY), "G_Block_L": blocks("L", "#7C5296"),
    "G_Track": track, "G_Engine": engine, "G_Wagon": wagon, "G_Teddy": teddy, "G_Ball": ball, "G_Globe": globe, "G_Rocket": rocket,
    "G_Pothos": pothos, "G_LeafPad": leafpad, "G_Vine": vine, "G_Backpack": backpack, "G_Pencil": pencil, "G_PencilCup": pencilcup,
    "G_Ruler": ruler, "G_Mug": mug, "G_Laptop": laptop, "G_Clock": clock, "G_Door": door, "G_DoorFrame": doorframe, "G_Window": window,
    "G_Curtain": curtain, "G_Rug": rug, "G_Plane": plane, "G_Planet_A": planet(0), "G_Planet_B": planet(1), "G_Planet_C": planet(2),
    "G_Planet_D": planet(3), "G_Planet_E": planet(4), "G_Skateboard": skateboard, "G_Shoebox": shoebox, "G_Sneaker": sneaker,
    "G_Floor": floor, "G_Skirting": skirting, "G_Crown": crown, "G_Star": wallstar, "G_Notebook": notebook, "G_Crayon": crayon,
}
pack("W3_Room", B, cols=9)

"""W3_Forest: Emerald Canopy. One idea: the map IS a giant hollow tree standing in a river glade. Everything you climb grows out of it."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

BARK, BARKL, BARKD = "#8A6248", "#A87C5A", "#5E4033"
MOSS, LIT, MID, DEEP = "#86B84E", "#A9D45F", "#5EA64C", "#2C6B4A"
CREAM, LILAC, ORANGE, PINK = "#FFF1D8", "#B98BE0", "#E58A4B", "#F49AB0"

DOOR, KNOT = math.pi / 2, math.pi      # angles (x = cos, z = sin): door faces +z, knot-hole faces -x
H = 152


def trunkR(y, t):
    """Outer radius of the Mother Tree at height y, angle t. GiantRoom-style shared truth: EmeraldCanopy.luau repeats it as trunkR."""
    base = 25 - 11 * (y / H) ** .8
    flare = 15 * math.exp(-y / 11)
    lobes = 5.5 * max(0, math.cos(3.5 * (t - .5 - y * .004))) ** 2 * math.exp(-y / 30)
    return base + flare + lobes


def bark(co, n):
    k = noise.noise(V((co.x * .16, co.y * .035, co.z * .16))) + .5 * noise.noise(V((co.x * .5, co.y * .09, co.z * .5)))
    c = rgb(BARK) + (rgb(BARKL) - rgb(BARK)) * max(0, k) * 1.2 + (rgb(BARKD) - rgb(BARK)) * max(0, -k) * 1.1
    m = max(0, min(1, (n.y - .35) * 2.2)) * (1 if noise.noise(co * .12) > -.25 else .25)
    return c + (rgb(MOSS) - c) * m


def trunkbark(co, n):
    k = noise.noise(V((co.x * .16, co.y * .03, co.z * .16))) + .5 * noise.noise(V((co.x * .5, co.y * .08, co.z * .5)))
    c = rgb(BARK) + (rgb(BARKL) - rgb(BARK)) * max(0, k) * 1.2 + (rgb(BARKD) - rgb(BARK)) * max(0, -k) * 1.1
    s = .55 * noise.noise(V((co.x * .09, co.y * .018, co.z * .09))) + .5 * math.exp(-co.y / 16) - .012 * co.z - .22
    if math.hypot(co.x, co.z) < trunkR(co.y, 0) * .72:
        s = -1
    return c + (rgb(MOSS) * .92 - c) * max(0, min(.85, s * 2.6))


def adiff(a, b):
    return abs((a - b + math.pi) % (2 * math.pi) - math.pi)


def trunk(a):
    """Shell of bark staves (each a convex-ish block, so the collision is exact) around a hollow you can climb inside."""
    N, levels = 24, [0, 7, 14, 24, 34, 44, 54, 68, 84, 100, 118, 136, H]
    rng = random.Random(4)
    ridge = [[rng.choice([.3, .6, 1.0, 1.5, 2.3]) for _ in range(N)] for _ in range(1)][0]
    for i in range(N):
        t0, t1 = 2 * math.pi * i / N, 2 * math.pi * (i + 1) / N
        tm = (t0 + t1) / 2
        for k in range(len(levels) - 1):
            y0, y1 = levels[k], levels[k + 1]
            ym = (y0 + y1) / 2
            if adiff(tm, DOOR) < .42 and y1 <= 24:
                continue
            if adiff(tm, KNOT) < .42 and 54 <= y0 and y1 <= 68:
                continue
            bm = bmesh.new()
            rows = []
            ny = 4
            for j in range(ny + 1):
                y = y0 + (y1 - y0) * j / ny + (0.15 if j == ny else 0)
                row = []
                for c in range(5):
                    u = c / 4
                    t = t0 + (t1 - t0) * u + .0022 * y
                    R = trunkR(y, t) + ridge[i] * math.sin(math.pi * u) ** .7 + .7 * noise.noise(V((i * 3.1, y * .11, u)))
                    row.append(bm.verts.new((R * math.cos(t), y, R * math.sin(t))))
                inner = []
                for c in range(3):
                    t = t0 + (t1 - t0) * c / 2 + .0022 * y
                    ri = max(15.2, 3) if y < 72 else max(trunkR(y, t) - 9, 3)
                    ri += .6 * math.sin(i * 2.4 + y * .2)
                    inner.append(bm.verts.new((ri * math.cos(t), y, ri * math.sin(t))))
                rows.append(row + inner[::-1])
            m = len(rows[0])
            for A, B in zip(rows, rows[1:]):
                for c in range(m):
                    bm.faces.new((A[c], A[(c + 1) % m], B[(c + 1) % m], B[c]))
            bm.faces.new(rows[0])
            bm.faces.new(rows[-1][::-1])
            a.add(bm, "Bark", trunkbark, sharp=52, grad=0)
    # swollen lips round the door and the knot-hole
    def lip(tc, yc, ry, rt, r, n=26, full=True):
        pts = []
        for j in range(n if full else n + 1):
            q = 2 * math.pi * j / n if full else math.pi * j / n
            y = yc + ry * math.sin(q)
            t = tc + rt * math.cos(q)
            R = trunkR(max(y, 0), t) + 1.2
            pts.append((R * math.cos(t), y, R * math.sin(t)))
        a.tube(pts, r, "Bark", bark, sides=10, closed=full, sharp=70, grad=0, wob=lambda s, q: 1 + .16 * math.sin(s * 40))
    lip(DOOR, 0, 25, .47, [4.4, 3.6, 4.4], full=False)
    lip(KNOT, 61, 8.4, .47, 2.6)


def root(a, pts, r, moss=True):
    P = spline(pts, 30)
    a.tube(P, r, "Bark", bark, sides=14, sharp=70, grad=0, wob=lambda s, q: 1 + .10 * math.sin(q * 5 + s * 5) + .05 * math.sin(q * 9 - s * 11))


ROOTS = [  # angle, reach, hump height, bend
    (.95, 92, 10, .28), (2.05, 84, 13, -.22), (2.75, 96, 9, .25), (3.75, 80, 12, -.2), (4.7, 88, 10, .24), (5.55, 90, 14, -.25), (6.15, 78, 9, .2)]


def rootmesh(i):
    def f(a):
        t, L, h, b = ROOTS[i]
        pts = []
        for s, y in ((0, 22), (.18, 15), (.36, h * .75), (.55, h), (.76, h * .55), (1, -4)):
            r = 20 + (L - 20) * s
            q = t + b * math.sin(s * math.pi * 1.1)
            pts.append((r * math.cos(q), y, r * math.sin(q)))
        root(a, pts, [10, 8.5, 7.5, 6.8, 5.2, 2.4])
    return f


LIMBS = {  # name: (angle, start y, [(radius, dy)], bend, r0, r1)
    "W": (math.pi, 52, [(17, 0), (38, 1), (62, 4), (86, 5), (104, 12)], .10, 9, 4.5),
    "N": (-math.pi / 2 - .25, 78, [(14, 0), (34, 3), (58, 5), (80, 5), (98, 12)], -.16, 8.5, 4),
    "E": (.12, 98, [(12, 0), (32, 2), (56, 4), (78, 5), (94, 12)], .14, 8, 4),
    "S": (math.pi / 2 + .5, 116, [(12, 0), (28, 3), (48, 6), (68, 12)], -.1, 7, 3.4),
}


def limbline(k):
    (t, y0, prof, b, r0, r1), n = LIMBS[k], len(LIMBS[k][2])
    pts = [((r * math.cos(t + b * i / (n - 1) * 2), y0 + dy, r * math.sin(t + b * i / (n - 1) * 2))) for i, (r, dy) in enumerate(prof)]
    if k != "W":   # the west limb leaves from the wall itself: the hollow behind it is the climb
        pts = [(pts[0][0] * .5, y0 - 5, pts[0][2] * .5)] + pts
    return spline(pts, 34)


def limb(k):
    """One limb per mesh, nothing branching off it, so its collision hugs the bark you run on."""
    def f(a):
        r0, r1 = LIMBS[k][4:]
        a.tube(limbline(k), [r0 * (1 if k == "W" else 1.5), r0, r0 * .95, (r0 + r1) / 2, r1], "Bark", bark, sides=14, sharp=70, grad=0,
               wob=lambda s, q: (1 - .28 * max(0, math.cos(q)) ** 3) * (1 + .05 * math.sin(q * 6 + s * 9)))
    return f


def boughs(a):
    """What carries the foliage: side boughs off the four limbs and the crown's forks. Looks only, no collision."""
    for k, (t, y0, *_) in LIMBS.items():
        P = limbline(k)
        rng = random.Random(len(k) + y0)
        for j in (14, 20, 25, 30):
            p, d = P[j], (P[j + 1] - P[j - 1]).normalized()
            s = 1 if j % 4 < 2 else -1
            if s == {"W": 1, "N": 1, "E": -1}.get(k):   # the side the vine rings hang on stays open, so you see the next swing
                continue
            side = d.cross(V((0, 1, 0))).normalized() * s
            L = rng.uniform(18, 26)
            a.tube(spline([p, p + side * L * .4 + V((0, 4, 0)), p + side * L * .8 + d * 6 + V((0, 12, 0)), p + side * L + d * 10 + V((0, 18, 0))], 12), [3, 1.0], "Bark", bark, sides=8, sharp=70, grad=0)
    for i in range(6):
        t = i * math.pi / 3 + .3
        a.tube(spline([(5 * math.cos(t), 138, 5 * math.sin(t)), (12 * math.cos(t), 152, 12 * math.sin(t)), (27 * math.cos(t + .2), 166, 27 * math.sin(t + .2)), (40 * math.cos(t + .3), 184, 40 * math.sin(t + .3))], 16), [7, 4.6, 2], "Bark", bark, sides=10, sharp=70, grad=0)


def clump(seed, r, leaf, dens=1.0, pal=(LIT, MID, DEEP)):
    def f(a):
        rng = random.Random(seed)
        cl = [((0, 0, 0), (r, r * .62, r))]
        for i in range(5):
            t = i * 2 * math.pi / 5 + rng.uniform(-.3, .3)
            q = r * rng.uniform(.5, .64)
            cl.append(((math.cos(t) * r * .72, rng.uniform(-.22, .16) * r, math.sin(t) * r * .72), (q, q * .72, q)))
        cl.append(((r * .1, r * .42, -r * .1), (r * .62, r * .42, r * .62)))
        a.ground = False
        a.ao = 0
        foliage(a, cl, *pal, leaf=leaf, seed=seed, dens=dens)
    return f


def shelf(a):
    """Bracket fungus: origin = where its flat top meets the bark; it sticks out 13 toward +z, 19 wide, top at y = 0."""
    c1, c2, c3, rim = rgb("#C9683A"), rgb("#E99A55"), rgb("#B65A3A"), rgb(CREAM)
    def top(u, v):
        t = math.pi * u
        r = v
        w = 1 + .05 * math.sin(t * 7)
        return (math.cos(t) * 9.6 * r * w, -.15 + .25 * math.sin(r * 12) * (1 if r < .95 else 0) - .7 * max(0, r - .9) * 8, math.sin(t) * 13 * r * w - 2.5)
    def col(co, n):
        d = math.hypot(co.x / 9.6, (co.z + 2.5) / 13)
        if n.y < -.2:
            return rgb("#F2DDB6") * (1 - .18 * (math.sin(math.atan2(co.x, co.z + 2.5) * 46) > 0))
        return rim if d > .93 else c2 if d > .74 else c1 if d > .5 else c2 * .9 if d > .3 else c3
    bm = grid(top, 40, 14)
    low = grid(lambda u, v: (math.cos(math.pi * u) * 9.6 * v * (1 + .05 * math.sin(math.pi * u * 7)), -.15 - .7 * max(0, v - .9) * 8 - 5.2 * (1 - v ** 2.2) - .01, math.sin(math.pi * u) * 13 * v * (1 + .05 * math.sin(math.pi * u * 7)) - 2.5), 40, 14)
    me = bpy.data.meshes.new("s")
    low.to_mesh(me)
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=.03)
    a.ground = False
    a.add(bm, "Plain", col, sharp=60, grad=0)


def toadcap(col, col2):
    """Bouncy cap: origin = centre of the top. 18 wide."""
    def f(a):
        a.ground = False
        P = spline([(0.001, 0, 0), (3.6, -.5, 0), (7, -2.6, 0), (9.2, -6, 0), (9, -7.6, 0), (7, -7.2, 0), (3, -6, 0), (1.6, -5.6, 0)], 34)
        c, c2 = rgb(col), rgb(col2)
        a.lathe([(max(p.x, 0) if i else 0, p.y) for i, p in enumerate(P)] + [(0, -5.6)], "Plain",
                lambda co, n: rgb(CREAM) * (1 - .14 * (math.sin(math.atan2(co.x, co.z) * 34) > 0)) if n.y < -.15 else c2 + (c - c2) * min(1, -co.y / 6), seg=44, sharp=70)
        rng = random.Random(5)
        for i in range(13):
            t = i * 2.4
            r = [0.4, 4.4, 4.6, 7.3, 7.2][i % 5] if i else 0
            y = float(np.interp(r, [p.x for p in P[:14]], [p.y for p in P[:14]])) - .12
            s = rng.uniform(1.0, 1.7) if r else 1.9
            a.ball((math.cos(t) * r, y, math.sin(t) * r), (s, s * .36, s), "Plain", CREAM, sub=2, rot=(0, 0, 0))
    return f


def toadstem(a):
    """Stem for a cap: 10 tall, top at y = 0 (stretch Y to reach the ground)."""
    a.lathe([(0, -10), (3.8, -10), (3.4, -8.6), (2.4, -6), (2.1, -2), (2.4, 0), (0, 0)], "Plain", lambda co, n: rgb(CREAM) * (.9 + .1 * math.sin(math.atan2(co.x, co.z) * 9)), seg=24, sharp=60)
    a.lathe([(2.1, -2.6), (3.2, -3.6), (3.3, -4), (2.1, -3.2)], "Plain", "#F6E2BE", seg=24, sharp=60)


def shrooms(glow):
    def f(a):
        rng = random.Random(3)
        for i in range(7):
            t, r = i * 2.4, 1.2 + i * .75
            x, z, h, w = math.cos(t) * r, math.sin(t) * r, rng.uniform(2.4, 6.5) * (1.3 - i * .1), rng.uniform(1.3, 2.4)
            lean = V((math.cos(t), 0, math.sin(t))) * h * .16
            a.tube([(x, 0, z), (x + lean.x * .3, h * .5, z + lean.z * .3), (x + lean.x, h, z + lean.z)], [.6, .4, .36], "Plain", CREAM, sides=8)
            a.lathe([(0, w * .55), (w * .5, w * .42), (w * .9, .1), (w, -.35), (w * .6, -.25), (0, -.1)], "Glow" if glow else "Plain", "#7FF2DC" if glow else [ORANGE, LILAC, "#D9574B"][i % 3], p=(x + lean.x, h, z + lean.z), seg=18, sharp=60, glow=glow)
    return f


def lily(a):
    """Lily pad 17 across, top at y = 0, rim turned up, notch toward +x."""
    def f(u, v):
        t = .16 + (2 * math.pi - .32) * u
        r = v * 8.6
        return (math.cos(t) * r, -.12 + .9 * max(0, v - .86) * 7 + .10 * math.sin(t * 9) * v, math.sin(t) * r)
    g, g2, rimc = rgb("#5FB36A"), rgb("#A8DA7A"), rgb("#D98BA0")
    def col(co, n):
        d = math.hypot(co.x, co.z) / 8.6
        t = math.atan2(co.z, co.x)
        return rimc if d > .95 else g2 if abs(math.sin(t * 8)) < .12 or d < .08 else g * (.9 + .16 * d)
    a.ground = False
    a.add(grid(f, 60, 10, .7), "Leaf", col, sharp=60, grad=0)


def lotus(a):
    for ring, (n, L, tilt, c) in enumerate(((10, 4.4, 24, PINK), (8, 4.0, 48, "#F8B7C6"), (6, 3.2, 68, "#FDDCE2"))):
        for k in range(n):
            yaw = 360 * k / n + ring * 20
            def f(u, v, L=L):
                s = v * 2 - 1
                w = 1.25 * math.sin(math.pi * min(1, u * .92 + .08) ** .75)
                return (s * w, .7 * s * s * w - .1 + u * u * .5, -u * L)
            a.add(grid(f, 7, 4, .12), "Petal", c, T((0, .8, 0), (tilt, yaw, 0)), sharp=80)
    a.ball((0, 1.8, 0), (1.1, .8, 1.1), "Plain", "#F6C64F", sub=2)


def fern(a):
    rng = random.Random(7)
    for k in range(9):
        yaw, L = k * 40 + rng.uniform(-10, 10), rng.uniform(8, 12)
        m = T((0, 0, 0), (0, yaw, 0))
        P = spline([(0, 0, 0), (0, L * .45, -L * .3), (0, L * .62, -L * .7), (0, L * .42, -L * 1.1)], 13)
        a.add(tube(P, [.28, .08], 5), "Leaf", "#6F9E4A", m)
        for i in range(2, 13):
            s = math.sin(math.pi * (i / 13) ** .8) * L * .3 + .4
            for d in (-1, 1):
                p = P[i]
                bm = bmesh.new()
                q = [bm.verts.new(v) for v in (p, p + V((d * s * .45, .15, -.75)), p + V((d * s, -.35 * s * .4, -.35 * s)), p + V((d * s * .4, .1, .3)))]
                bm.faces.new(q)
                a.add(bm, "Leaf", lambda co, n: rgb("#5C9A45") + (rgb("#A6CF62") - rgb("#5C9A45")) * min(1, co.y / L), m, normals=lambda co: V((co.x * .06, 1, co.z * .06)), grad=0)


def grassclump(a):
    rng = random.Random(11)
    for k in range(34):
        t, r = rng.uniform(0, 6.28), rng.uniform(0, 2.8)
        x, z, h, b = math.cos(t) * r, math.sin(t) * r, rng.uniform(2.2, 5.2), rng.uniform(.4, 1.8)
        dx, dz = math.cos(t) * b, math.sin(t) * b
        s = V((-math.sin(t), 0, math.cos(t))) * .28
        bm = bmesh.new()
        p = [V((x, 0, z)), V((x + dx * .35, h * .55, z + dz * .35)), V((x + dx, h, z + dz))]
        v = [bm.verts.new(q) for q in (p[0] - s, p[0] + s, p[1] + s * .8, p[2], p[1] - s * .8)]
        bm.faces.new(v)
        a.add(bm, "Leaf", lambda co, n: rgb("#4E9247") + (rgb("#B7DB6B") - rgb("#4E9247")) * min(1, co.y / 4.5), normals=lambda co: V((co.x * .1, 1, co.z * .1)), grad=0)


def flowers(a):
    grassclump(a)
    rng = random.Random(2)
    for k in range(8):
        t, r, h = k * 2.4, 1 + k * .32, rng.uniform(3.4, 6)
        x, z = math.cos(t) * r, math.sin(t) * r
        a.tube([(x, 0, z), (x * 1.1, h, z * 1.1)], .12, "Leaf", "#6F9E4A", sides=5)
        c = ["#FFFFFF", PINK, "#F7D15A"][k % 3]
        for j in range(6):
            a.ball((x * 1.1 + math.cos(j * 1.047) * .62, h, z * 1.1 + math.sin(j * 1.047) * .62), (.52, .16, .52), "Petal", c, sub=1)
        a.ball((x * 1.1, h + .1, z * 1.1), .36, "Plain", "#E8A33A", sub=1)


def reeds(a):
    rng = random.Random(6)
    for k in range(16):
        t, r, h = k * 2.4, .6 + k * .24, rng.uniform(9, 16)
        x, z = math.cos(t) * r, math.sin(t) * r
        a.tube([(x, -2, z), (x * 1.15, h * .6, z * 1.15), (x * 1.5, h, z * 1.5)], [.24, .12], "Leaf", "#7FA64F", sides=5)
        if k % 3 == 0:
            a.cyl((x * 1.5, h, z * 1.5), (x * 1.55, h + 3, z * 1.55), .55, "Bark", "#6E4630", seg=10)


def log(a):
    """Fallen hollow log along x: 64 long, outer r 9.5, tunnel r 6.8 (slide or run through), axis at y = 7."""
    def shell(u, v):
        t = 2 * math.pi * u
        x = -32 + 64 * v
        r = 9.5 + .9 * math.sin(t * 6) * .6 + .9 * noise.noise(V((x * .07, math.cos(t) * 2, math.sin(t) * 2)))
        j = (2.6 * math.sin(t * 5) + 1.4 * math.sin(t * 11)) * (1 if v in (0, 1) else 0)
        return (x + (j if v == 1 else -j if v == 0 else 0), 7 + math.cos(t) * r, math.sin(t) * r)
    N = 16
    for i in range(N):  # staves again: exact collision, open tunnel
        for s in range(4):
            bm = bmesh.new()
            rows = []
            for j in range(4):
                v = (s + j / 3) / 4
                row = [bm.verts.new(shell((i + c / 3) / N, v)) for c in range(4)]
                for c in (3, 0):
                    t = 2 * math.pi * (i + c / 3) / N
                    row.append(bm.verts.new((shell((i + c / 3) / N, v)[0], 7 + math.cos(t) * 6.8, math.sin(t) * 6.8)))
                rows.append(row)
            for A, B in zip(rows, rows[1:]):
                for c in range(6):
                    bm.faces.new((A[c], A[(c + 1) % 6], B[(c + 1) % 6], B[c]))
            bm.faces.new(rows[0])
            bm.faces.new(rows[-1][::-1])
            def col(co, n):
                d = math.hypot(co.y - 7, co.z)
                return rgb("#C79A6A") * (.92 + .1 * math.sin(d * 9)) if d < 8.2 and abs(n.x) > .6 else rgb("#7A553C") if d < 7.4 else bark(co, n)
            a.add(bm, "Bark", col, sharp=50, grad=0)


def stump(a):
    a.add(lathe([(0, 0), (14, 0), (10.5, 2.6), (9.2, 6), (9, 9.4), (8.2, 10), (0, 10)], 36, lambda co: V((co.x * (1 + .10 * math.sin(math.atan2(co.z, co.x) * 7) * (1 if co.y < 9 else .4)), co.y, co.z * (1 + .10 * math.sin(math.atan2(co.z, co.x) * 7) * (1 if co.y < 9 else .4))))), "Bark",
          lambda co, n: rgb("#D8AE78") * (.9 + .1 * math.sin(math.hypot(co.x, co.z) * 4.2)) if n.y > .8 and co.y > 9 else bark(co, n), sharp=55, grad=0)


def mossrock(seed, size, flat):
    def f(a):
        s1, s2, s3 = rgb("#8F8A86"), rgb("#B3ADA2"), rgb("#6C6670")
        def col(co, n):
            k = .5 + .5 * noise.noise(co * .22)
            c = s3 + (s2 - s3) * k * .8 + (s1 - s3) * .3
            m = max(0, min(1, (n.y - .62) * 4)) * (1 if noise.noise(co * .16 + V((seed, 0, 0))) > -.18 else 0)
            return c + (rgb(MOSS) - c) * m
        bm = rock(size, seed, 4, .26, flat)
        a.add(bm, "Rock", col, T((0, size[1] * .36, 0)), sharp=28, grad=.12)
    return f


def fartree(seed, h, pal):
    """Whole tree for the forest wall and the glade edge; h = trunk height."""
    def f(a):
        rng = random.Random(seed)
        P = spline([(0, -3, 0), (rng.uniform(-2, 2), h * .35, rng.uniform(-2, 2)), (rng.uniform(-5, 5), h * .7, rng.uniform(-4, 4)), (rng.uniform(-3, 3), h, 0)], 18)
        a.tube(P, [7.4, 5, 4.2, 3.4], "Bark", bark, sides=12, sharp=70, grad=0, wob=lambda s, q: 1 + .13 * math.sin(q * 5 + s * 3) + .5 * math.exp(-s * 11) * max(0, math.cos(q * 3)))
        cl = []
        for i in range(5):
            t = i * 2.4 + seed
            p = P[10 + i]
            e = p + V((math.cos(t) * h * .3, h * .16 + i * 1.5, math.sin(t) * h * .3))
            a.tube(spline([p, p + (e - p) * .5 + V((0, -1.5, 0)), e], 8), [2.4, 1], "Bark", bark, sides=8, sharp=70, grad=0)
            q = h * rng.uniform(.24, .3)
            cl.append((e + V((0, q * .25, 0)), (q, q * .66, q)))
        cl.append((P[-1] + V((0, h * .16, 0)), (h * .33, h * .24, h * .33)))
        a.ao = 0
        foliage(a, cl, *pal, leaf=h * .052, seed=seed, dens=.85)
    return f


def elder(a):
    """Second climbable tree: straight trunk 96 high, r 13 -> 9, knuckled roots; the treehouse sits at y = 60."""
    def w(s, q):
        return 1 + .09 * math.sin(q * 6 + s * 2) + .6 * math.exp(-s * 15) * max(0, math.cos(q * 2.5 + .6)) ** 2
    a.tube(spline([(0, -4, 0), (1, 30, 1), (0, 60, 0), (-2, 96, 2)], 30), [13, 11, 10.4, 9], "Bark", bark, sides=20, sharp=70, grad=0, wob=w)
    for i in range(6):
        t = i * math.pi / 3 + .5
        y = 74 + i * 3
        a.tube(spline([(6 * math.cos(t), y, 6 * math.sin(t)), (20 * math.cos(t), y + 7, 20 * math.sin(t)), (36 * math.cos(t + .2), y + 20, 36 * math.sin(t + .2))], 14), [5, 1.6], "Bark", bark, sides=10, sharp=70, grad=0)


def deck(r, hole):
    """Round plank deck, top at y = 0, ring round a trunk of radius `hole`; rope rail posts on the rim."""
    def f(a):
        a.ground = False
        n = int(2 * math.pi * r / 4.2)
        rng = random.Random(1)
        for i in range(n):
            t = 360 * i / n
            L = r - hole
            bm = box((2 * math.pi * r / n - .25, 1.1, L + rng.uniform(-.5, .5)), .22)
            k = 2 * math.pi * hole / n / (2 * math.pi * r / n)
            for v in bm.verts:   # wedge the plank toward the trunk
                v.co.x *= k + (1 - k) * (v.co.z + L / 2) / L
            a.add(bm, "Planks", "#B98556", T((0, 0, 0), (0, t, 0)) @ T((0, -.55, hole + L / 2)), jitter=.14)
        for q in (hole + 2, r - 2.5):
            a.tube([(q * math.cos(2 * math.pi * k / 40), -1.9, q * math.sin(2 * math.pi * k / 40)) for k in range(40)], .95, "Bark", BARKD, sides=8, closed=True)
        for i in range(8):
            t = i * math.pi / 4 + .39
            a.cyl((math.cos(t) * hole * .96, -13, math.sin(t) * hole * .96), (math.cos(t) * (r - 2), -2, math.sin(t) * (r - 2)), 1, "Bark", BARK, seg=10)
    return f


def rail(a):
    """One 45 degree arc of rope rail for a deck of radius 21 (centre = deck centre, arc centred on +z)."""
    a.ground = False
    P = []
    for k in range(3):
        t = math.radians(67.5 + 22.5 * k)
        x, z = 20 * math.cos(t), 20 * math.sin(t)
        a.cyl((x, -1, z), (x, 5.2, z), .6, "Bark", BARKL, seg=10)
        a.ball((x, 5.4, z), .9, "Bark", BARKL, sub=2)
        P.append(V((x, 0, z)))
    for y in (2.4, 4.6):
        for p, q in ((P[0], P[1]), (P[1], P[2])):
            a.tube([p + (q - p) * s + V((0, y - 1.1 * math.sin(math.pi * s), 0)) for s in [i / 8 for i in range(9)]], .28, "Weave", "#D9BE8C", sides=6)


def hut(a):
    """Treehouse cabin: round plank wall r 9.5, thatched leaf roof, door toward +z."""
    n = 22
    for i in range(n):
        t = 2 * math.pi * i / n
        if adiff(t, math.pi / 2) < .4:
            continue
        win = adiff(t, 0) < .24 or adiff(t, math.pi) < .24
        for y0, y1 in (((0, 3.4), (8.2, 11)) if win else ((0, 11),)):
            a.box((9.5 * math.cos(t), (y0 + y1) / 2, 9.5 * math.sin(t)), (1.1, y1 - y0, 2.75), "Planks", "#C08F5E", r=(0, -math.degrees(t), 0), bev=.25, jitter=.13)
    for y in (.5, 10.6):
        a.tube([(10 * math.cos(q), y, 10 * math.sin(q)) for q in [math.radians(114 + 312 * k / 40) for k in range(41)]], .6, "Bark", BARKD, sides=8)
    for s in (-1, 1):
        a.box((s * 3.9, 5, 9.2), (1.3, 10, 1.3), "Planks", BARKD, bev=.3)
    a.box((0, 10.4, 9.2), (9.6, 1.5, 1.6), "Planks", BARKD, bev=.3)
    for ring in range(6):
        r0, y0 = 14.2 - ring * 2.35, 9.2 + ring * 3.1
        m = max(7, int(r0 * 2.1))
        for k in range(m):
            t = 360 * (k + ring * .5) / m
            def f(u, v):
                s = v * 2 - 1
                return (s * 1.7 * math.sin(math.pi * min(1, u * .8 + .2)) ** .7, 4.6 * (1 - u) - .4 * s * s, r0 - 3.6 + u * 4.4)
            a.add(grid(f, 5, 4, .35), "Leaf", ["#7DA64B", "#93B957", "#6B9645"][(k + ring) % 3], T((0, y0 - 1, 0), (0, t, 0)), sharp=70, jitter=.1)
    a.ball((0, 27.4, 0), (1.5, 2.2, 1.5), "Bark", BARKL, sub=2)


def nest(a):
    """Crown nest: woven twig bowl, r 17, floor top at y = 0."""
    rng = random.Random(9)
    a.ground = False
    a.lathe([(0, -3), (12, -3), (15, -1), (14, 0), (0, 0)], "Bark", "#9B7350", seg=32)
    for k in range(64):
        t, y = rng.uniform(0, 6.28), rng.uniform(-2, 5)
        r = 14.6 + (y + 2) * .4
        L = rng.uniform(.5, 1.0)
        pts = [((r + rng.uniform(-.5, .5) + .8 * math.sin(s * 5)) * math.cos(t + s * L), y + (s - .5) * rng.uniform(-2.4, 2.4), (r + .8 * math.sin(s * 5)) * math.sin(t + s * L)) for s in [i / 7 for i in range(8)]]
        a.tube(pts, [.3, .8, .7, .25], "Bark", ["#A97F57", "#8A6243", "#C39A6C"][k % 3], sides=6, sharp=70)
    for k in range(16):
        leafy = k * 24
        def f(u, v):
            s = v * 2 - 1
            return (s * 2 * math.sin(math.pi * min(1, u * .9 + .1)), .12 + .3 * s * s, 4 + u * 7)
        a.add(grid(f, 5, 3, .15), "Leaf", ["#93C154", "#79AF4C"][k % 2], T((0, 0, 0), (0, leafy, 0)), sharp=80)


def bloom(a):
    """Golden crown bloom on the goal: open flower 16 across with a glowing heart."""
    for ring, (n, L, W, tilt, c) in enumerate(((8, 9, 3.4, 14, "#F7B84B"), (8, 7.6, 3, 38, "#FBD06E"), (6, 5.4, 2.4, 62, "#FFE7A6"))):
        for k in range(n):
            def f(u, v):
                s = v * 2 - 1
                w = W * math.sin(math.pi * min(1, u * .9 + .1) ** .7)
                return (s * w, .5 * s * s * w * .6 + u * u * 1.4, -u * L)
            a.add(grid(f, 10, 6, .25), "Petal", c, T((0, 1, 0), (tilt, 360 * k / n + ring * 22, 0)), sharp=80)
    a.ball((0, 3.4, 0), (2.4, 2, 2.4), "Glow", "#FFF0A8", sub=3, glow=True)


def ropebridge(a):
    """60 long bridge along x with a 5 stud sag, 8 wide, plank tops; ends at y = 0."""
    a.ground = False
    rng = random.Random(3)
    def y(x):
        return -5 * (1 - (x / 30) ** 2)
    n = 25
    for i in range(n):
        x = -30 + 60 * (i + .5) / n
        sl = math.degrees(math.atan(10 * x / 900))
        a.box((x, y(x) - .4, rng.uniform(-.2, .2)), (2.05, .8, 8 + rng.uniform(-.5, .5)), "Planks", "#B98556", r=(0, rng.uniform(-2, 2), sl), bev=.18, jitter=.16)
    for z in (-3.8, 3.8):
        a.tube([(x, y(x) - .9, z * .8) for x in range(-31, 32, 3)], .4, "Weave", "#CBAE7B", sides=6)
        a.tube([(x, y(x) + 4.4 - .8 * math.cos(x * .42) * .4, z) for x in range(-31, 32, 2)], .36, "Weave", "#D9BE8C", sides=6)
        for x in range(-28, 29, 7):
            a.tube([(x, y(x) - .6, z), (x, y(x) + 4.2, z)], .2, "Weave", "#CBAE7B", sides=5)


def vinehang(a):
    """Hanging vine curtain strand, top at y = 0, 26 long."""
    a.ground = False
    rng = random.Random(4)
    for j in range(4):
        x, L = (j - 1.5) * 2.2, [26, 17, 22, 13][j]
        P = [(x + math.sin(i * .5 + j) * .5, -L * i / 12, math.cos(i * .6 + j) * .5) for i in range(13)]
        a.tube(P, .28, "Leaf", "#5F8F45", sides=5)
        for i in range(1, 13):
            for s in (-1, 1):
                p = V(P[i])
                def f(u, v):
                    q = v * 2 - 1
                    return (q * .8 * math.sin(math.pi * min(1, u * .85 + .15)), -.3 * u * u, -u * 2.3)
                a.add(grid(f, 3, 2), "Leaf", ["#78AE4A", "#9CCB5A", "#5E9A44"][(i + j) % 3], T(p, (-40, s * 90 + rng.uniform(-40, 40), 0)), sharp=80, grad=0)


def lantern(a):
    """Acorn lantern: hook at y = 0, hangs 6 down."""
    a.ground = False
    a.tube([(0, 0, 0), (0, -2.2, 0)], .16, "Weave", "#CBAE7B", sides=6)
    a.lathe([(0, -2), (1, -2.1), (2.2, -2.9), (2.4, -3.6), (1.9, -3.7), (0, -3.6)], "Bark", "#7A5238", seg=20, sharp=60)
    a.lathe([(0, -3.5), (1.8, -3.6), (1.9, -4.6), (1.3, -6), (.3, -6.9), (0, -7)], "Glow", "#FFD98A", seg=20, glow=True)


PAL = (LIT, MID, DEEP)
PAL2 = ("#C4DB62", "#7FB44E", "#39764A")
B = {
    "T_Trunk": trunk, "T_Boughs": boughs, **{"T_Limb_" + k: limb(k) for k in LIMBS}, **{f"T_Root_{i + 1}": rootmesh(i) for i in range(len(ROOTS))},
    "T_Clump_A": clump(1, 24, 3.4), "T_Clump_B": clump(2, 18, 2.9, 1, PAL2), "T_Clump_C": clump(3, 12, 2.2),
    "T_Shelf": shelf, "T_ToadCap": toadcap("#8E5FC0", "#C9A0EE"), "T_ToadStem": toadstem, "T_Shrooms": shrooms(False), "T_GlowShrooms": shrooms(True),
    "T_Lily": lily, "T_Lotus": lotus, "T_Fern": fern, "T_Grass": grassclump, "T_Flowers": flowers, "T_Reeds": reeds, "T_Log": log, "T_Stump": stump,
    "T_Rock_A": mossrock(1, (22, 16, 18), .9), "T_Rock_B": mossrock(5, (13, 9, 12), .6), "T_Rock_C": mossrock(9, (34, 30, 28), .5),
    "T_Tree_A": fartree(3, 62, PAL), "T_Tree_B": fartree(8, 50, PAL2), "T_Tree_C": fartree(12, 74, PAL),
    "T_Elder": elder, "T_Deck": deck(21, 10), "T_Rail": rail, "T_Hut": hut, "T_Nest": nest, "T_Bloom": bloom, "T_RopeBridge": ropebridge,
    "T_Vine": vinehang, "T_Lantern": lantern,
}
if __name__ == "__main__":
    pack("W3_Forest", B, cols=8)

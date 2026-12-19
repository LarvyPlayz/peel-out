"""W3_Star: Starlight Pipeway as a clockwork observatory. A tower island in the middle, three moons round it, everything brass and cream stone."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

STONE, STONEL, STONED = "#EBDCC0", "#FBF1DC", "#BFA98C"
BRASS, BRASSL, BRASSD, COPPER = "#C9933F", "#EBC06A", "#8F6230", "#B8693F"
NAVY, TEAL, LAV, MOON = "#2F4677", "#3FA79B", "#B9A6E8", "#E9E2F2"


def ring(r, y, n=48, cx=0, cz=0):
    return [(cx + r * math.cos(2 * math.pi * k / n), y, cz + r * math.sin(2 * math.pi * k / n)) for k in range(n)]


def island(R, depth, seed, top, under, lumps=.07):
    """Floating rock: flat walkable top at y = 0, broken rim, ragged cone underneath. Returns (top bm, body bm)."""
    n = 72
    def rim(t):
        return R * (1 + lumps * noise.noise(V((math.cos(t) * 1.6 + seed, math.sin(t) * 1.6, 1))) + lumps * .5 * noise.noise(V((math.cos(t) * 5 + seed, math.sin(t) * 5, 4))))
    def t(u, v):
        a = 2 * math.pi * u
        r = rim(a) * v
        return (r * math.cos(a), .0 - 2.2 * max(0, v - .93) / .07 * (v > .93), r * math.sin(a))
    def b(u, v):
        a = 2 * math.pi * u
        k = (1 - v) ** .62 if v < 1 else 0
        strata = 1 + .05 * math.sin(v * 34) * (1 - v) + .16 * noise.noise(V((math.cos(a) * 2.4, math.sin(a) * 2.4, v * 5 + seed)))
        r = rim(a) * 1.0 * k * strata
        return (r * math.cos(a), -2.2 - depth * v - 3 * noise.noise(V((math.cos(a) * 3, math.sin(a) * 3, v * 3))) * v, r * math.sin(a))
    return grid(t, n, 14, closed_u=True), grid(b, n, 18, closed_u=True)


def rockcol(c1, c2, c3):
    a, b, c = rgb(c1), rgb(c2), rgb(c3)
    def f(co, n):
        k = .5 + .5 * math.sin(co.y * .34 + 2.4 * noise.noise(co * .05))
        q = a + (b - a) * k
        return q + (c - q) * max(0, -co.y - 14) / 70 * (co.y < -14)
    return f


def isle(a):
    """Observatory island, radius 64."""
    t, b = island(64, 74, 2, None, None)
    g1, g2 = rgb("#8CC66A"), rgb("#B7DC7C")
    a.ground = False
    a.add(t, "Grass", lambda co, n: g1 + (g2 - g1) * (.5 + .5 * noise.noise(co * .08)), sharp=60, grad=0)
    a.add(b, "Rock", rockcol("#B7A3C9", "#D8C7DB", "#6F6699"), sharp=38, grad=0)


def paving(a):
    """Round stone court r 34 with a brass star inlay, top at y = .5, and four paths out to r 60."""
    a.ground = False
    rng = random.Random(1)
    for r0, r1, n in ((5, 13, 10), (13.4, 21, 18), (21.4, 28, 26), (28.4, 34, 34)):
        for k in range(n):
            t0, t1 = 2 * math.pi * k / n + .012, 2 * math.pi * (k + 1) / n - .012
            def f(u, v):
                t, r = t0 + (t1 - t0) * u, r0 + .15 + (r1 - r0 - .3) * v
                return (r * math.cos(t), .5, r * math.sin(t))
            a.add(grid(f, 4, 1, 1.1), "Flagstone", STONEL if (k + n) % 3 else STONE, sharp=40, jitter=.09)
    for k in range(16):
        L = 33 if k % 4 == 0 else 20 if k % 2 == 0 else 12
        t = math.pi * k / 8
        bm = bmesh.new()
        d, s = V((math.cos(t), 0, math.sin(t))), V((-math.sin(t), 0, math.cos(t)))
        v = [bm.verts.new(p + V((0, y, 0))) for y in (.45, .72) for p in (d * 3, d * 9 + s * 1.7, d * L, d * 9 - s * 1.7)]
        bm.faces.new(v[:4][::-1])
        bm.faces.new(v[4:])
        for i in range(4):
            bm.faces.new((v[i], v[(i + 1) % 4], v[4 + (i + 1) % 4], v[4 + i]))
        a.add(bm, "Bronze", BRASSL if k % 4 == 0 else BRASS, sharp=20)
    for q in range(4):
        for i in range(5):
            m = T((0, 0, 0), (0, 90 * q, 0))
            a.add(box((13 - (i % 2) * 1.4, 1.1, 5.2), .3), "Flagstone", STONE, m @ T((0, -.05, 37.4 + i * 5.5)), jitter=.1)


def tower(a):
    """Observatory tower: r 17 at the foot, balcony floor at y = 104 (r 27). Door toward +z."""
    P = [(0, 0), (21, 0), (21, 3), (19, 4.4), (18.4, 9), (16.4, 11), (16.2, 13.5), (15.6, 24), (15.1, 36), (15, 40), (14.9, 44), (14.6, 56), (14.45, 66), (14.4, 70), (14.4, 74), (14.5, 82), (14.6, 89), (14.6, 92), (17, 97), (22, 100), (27, 101.5), (27.4, 103), (27, 104), (0, 104)]
    a.lathe(P, "StoneFace", lambda co, n: rgb(STONEL) if co.y > 96 or co.y < 10 else rgb(STONE) * (1 + .05 * noise.noise(co * .2)), seg=48, sharp=32, grad=.05)
    for y, r in ((11, 17), (40, 15.6), (70, 15), (92, 15.2)):
        a.add(tube(ring(r, y), 1.1, 8, closed=True), "Bronze", BRASS)
    for k in range(8):   # buttress ribs
        t = math.pi * k / 4 + .39
        c, s = math.cos(t), math.sin(t)
        a.tube([(17.2 * c, 10, 17.2 * s), (16 * c, 40, 16 * s), (15.4 * c, 70, 15.4 * s), (16.2 * c, 92, 16.2 * s), (24 * c, 100.6, 24 * s)], [1.8, 1.4, 1.4, 2], "StoneFace", STONEL, sides=8)
    for j, y in enumerate((22, 50, 78)):      # arched windows
        for k in range(4):
            t = math.pi * k / 2 + (j % 2) * math.pi / 4
            r = 15.5 - j * .4
            m = T((0, 0, 0), (0, math.degrees(-t) + 90, 0)) @ T((0, y, r))
            arch = [(-2.6, 0), (2.6, 0), (2.6, 5)] + [(2.6 * math.cos(q), 5 + 2.6 * math.sin(q)) for q in [math.pi * i / 8 for i in range(1, 8)]] + [(-2.6, 5)]
            bm = bmesh.new()
            bm.faces.new([bm.verts.new((x, yy, .35)) for x, yy in arch])
            a.add(bm, "Glow", "#FFE3A0", m, glow=True, normals=lambda co, m=m: m.to_3x3() @ V((0, 0, 1)))
            a.add(tube([(x * 1.16, yy * 1.04 - .2, .3) for x, yy in arch], .6, 6, closed=True), "Bronze", BRASS, m)
            a.add(box((.35, 7.6, .4), .1), "Bronze", BRASS, m @ T((0, 3.8, .5)))
    # door
    m = T((0, 0, 19.2))
    arch = [(-4.6, 0), (4.6, 0), (4.6, 8)] + [(4.6 * math.cos(q), 8 + 4.6 * math.sin(q)) for q in [math.pi * i / 10 for i in range(1, 10)]] + [(-4.6, 8)]
    bm = bmesh.new()
    bm.faces.new([bm.verts.new((x, y, .9)) for x, y in arch])
    a.add(bm, "Planks", NAVY, m, normals=lambda co: V((0, 0, 1)))
    a.add(tube([(x * 1.1, y * 1.03, .6) for x, y in arch], 1.1, 8, closed=True), "StoneFace", STONEL, m)
    a.ball((2.8, 6, 20.6), .8, "Bronze", BRASSL, sub=2)
    # balcony rail
    for k in range(28):
        t = 2 * math.pi * k / 28
        if 1.2 < t < 1.95 or 2.6 < t < 3.25:     # gaps: pipe slide (south) and star landing (west)
            continue
        a.lathe([(0, 0), (.8, 0), (.5, .6), (.75, 2), (.45, 3.4), (.8, 4), (0, 4)], "StoneFace", STONEL, p=(25.6 * math.cos(t), 104, 25.6 * math.sin(t)), seg=10)
    for t0, t1 in ((3.28, 2 * math.pi + 1.18), (1.97, 2.58)):
        a.tube([(25.6 * math.cos(t), 108.2, 25.6 * math.sin(t)) for t in [t0 + (t1 - t0) * i / 40 for i in range(41)]], .75, "Bronze", BRASS, sides=8)


def dome(a):
    """Dome r 15, base at y = 0, open slit toward +z."""
    n = 40
    def cap(u, v):
        t = math.pi / 2 + .24 + (2 * math.pi - .48) * u
        p = math.pi / 2 * v * .995
        r = 15 * (1 + .012 * math.cos(u * 16 * math.pi))
        return (r * math.cos(p) * math.cos(t), 6 + r * math.sin(p), r * math.cos(p) * math.sin(t))
    a.add(grid(cap, 64, 14, .8), "Bronze", lambda co, n_: rgb("#4FA596") * (1 + .08 * noise.noise(co * .4)), sharp=50)
    a.lathe([(0, 0), (16.4, 0), (16.4, 2), (15.4, 3), (15.4, 6.4), (14.2, 6.4), (14.2, 1), (0, 1)], "StoneFace", STONEL, seg=48, sharp=40)
    a.add(tube(ring(15.7, 6.2), .7, 8, closed=True), "Bronze", BRASS)
    for s in (-1, 1):
        a.tube([(s * 3.5 * math.cos(p) ** .3, 6 + 15.5 * math.sin(p), 15.3 * math.cos(p)) for p in [math.pi / 2 * i / 14 for i in range(15)]], .7, "Bronze", BRASSL, sides=8)
    a.lathe([(0, 0), (2.4, 0), (1.4, 1.6), (.7, 2), (.5, 6), (0, 7)], "Bronze", BRASSL, p=(0, 21, 0), seg=16)


def telescope(a):
    """Telescope, pivot at the mount (0, 0, 0), pointing up toward +z at 35 degrees, 34 long."""
    m = T((0, 0, 0), (-35, 0, 0))
    a.add(lathe([(0, -12), (2, -12), (2.2, -9), (3, -9), (3, 2), (3.8, 2), (3.8, 14), (4.8, 14), (4.8, 24), (4.4, 24), (4.2, 15), (0, 15)], 32), "Bronze", BRASSL, m @ T((0, 0, 0), (90, 0, 0)), sharp=40)
    for y in (-9, 2, 14, 23.6):
        r = {-9: 3.2, 2: 4, 14: 5, 23.6: 5}[y]
        a.add(tube(ring(r, y, 28), .5, 8, closed=True), "Bronze", COPPER, m @ T((0, 0, 0), (90, 0, 0)))
    a.add(lathe([(0, 23.4), (4.3, 23.2), (0, 24.2)], 28), "Glow", "#BDEBFF", m @ T((0, 0, 0), (90, 0, 0)), glow=True)
    a.lathe([(0, -9), (5, -9), (4.6, -8), (1.6, -6), (1.4, -1), (2.4, 0), (0, 1)], "Bronze", BRASSD, seg=20)


def orring(r, thick, marks):
    """Orrery ring in the XZ plane with engraved bosses."""
    def f(a):
        a.ground = False
        a.add(tube(ring(r, 0, 96), thick, 8, closed=True, flat=.42), "Bronze", BRASSL)
        for s in (-1, 1):
            a.add(tube(ring(r + s * thick * .95, 0, 96), thick * .22, 6, closed=True), "Bronze", BRASSD)
        for k in range(marks):
            t = 2 * math.pi * k / marks
            a.ball((r * math.cos(t), 0, r * math.sin(t)), (thick * .7, thick * .6, thick * .7), "Bronze", COPPER, sub=2)
    return f


def moon(seed, R):
    """Moon islet: cratered flat top at y = 0, round belly."""
    def f(a):
        rng = random.Random(seed)
        craters = [(rng.uniform(.1, .75) * R, rng.uniform(0, 6.28), rng.uniform(.1, .2) * R) for _ in range(7)]
        def h(x, z):
            y = 0
            for r, t, c in craters:
                d = math.hypot(x - r * math.cos(t), z - r * math.sin(t)) / c
                y += -1.1 * max(0, 1 - d * d) + .5 * math.exp(-((d - 1.05) / .18) ** 2)
            return y
        def surf(u, v):
            a_, p = 2 * math.pi * u, v
            if p < .55:
                r = R * p / .55
                x, z = r * math.cos(a_), r * math.sin(a_)
                return (x, h(x, z) - 1.6 * max(0, p / .55 - .9) * 4, z)
            q = (p - .55) / .45 * math.pi * .5
            r = R * math.cos(q) * (1 + .05 * noise.noise(V((math.cos(a_) * 3, math.sin(a_) * 3, q * 3 + seed))))
            return (r * math.cos(a_), -.7 - R * .82 * math.sin(q), r * math.sin(a_))
        c1, c2, c3 = rgb(MOON), rgb("#CFC3E4"), rgb("#7E78B4")
        def col(co, n):
            k = .5 + .5 * noise.noise(co * .12 + V((seed, 0, 0)))
            c = c1 + (c2 - c1) * k
            if co.y < -.2:
                c = c + (rgb("#B9AEDB") - c) * .4
            return c + (c3 - c) * min(1, max(0, -co.y) / R) * .85
        a.ground = False
        a.add(grid(surf, 64, 40, closed_u=True), "Rock", col, sharp=48, grad=0)
    return f


def asteroid(seed, w):
    def f(a):
        a.ground = False
        bm = rock((w * 2, w * 1.25, w * 1.9), seed, 4, .3, 0)
        for v in bm.verts:
            if v.co.y > w * .2:
                v.co.y = w * .2 + (v.co.y - w * .2) * .06
        c1, c2 = rgb("#CDBFE2"), rgb("#7B72AC")
        a.add(bm, "Rock", lambda co, n: c2 + (c1 - c2) * min(1, max(0, .5 + co.y / w * .8 + .3 * noise.noise(co * .25))), T((0, -w * .22, 0)), sharp=30, grad=0)
        for k in range(3):
            t = k * 2.1 + seed
            a.add(lathe([(0, -1), (.9, -.8), (.7, 2.2), (0, 3.4 + k)], 6), "Glow", "#A9E9FF", T((math.cos(t) * w * .86, -.4, math.sin(t) * w * .8), (0, 0, -22 * math.cos(t))), glow=True, sharp=10)
    return f


def chart(a):
    """Star-chart tablet frame round a 96 x 56 opening (the 2D section draws itself inside). Front = +z, back plate at z = -5..-1."""
    a.ground = False
    a.span((-53, -33, -6), (53, 33, -.9), "StoneFace", STONED, bev=3, cuts=10)
    for x, y, w, h in ((0, 30.8, 106, 6.4), (0, -30.8, 106, 6.4), (50.8, 0, 6.4, 62), (-50.8, 0, 6.4, 62)):
        a.box((x, y, 0), (w, h, 4), "StoneFace", STONEL, bev=1.2, cuts=8)
        a.box((x * .985, y * .985, 2.2), (w - 5 if w > h else 1.3, 1.3 if w > h else h - 5, .9), "Bronze", BRASS, bev=.3)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m = T((sx * 51, sy * 31, 1.6), (90, 0, 0))
            a.add(gearmesh(7.4, 12, 2.2), "Bronze", BRASSL, m, sharp=30)
            a.add(lathe([(0, 1), (2.6, 1), (2, 2.6), (0, 3)], 20), "Bronze", COPPER, m)
    for i in range(7):
        x = -36 + i * 12
        a.add(star5(2.2, 1, .8), "Bronze", BRASSL, T((x, 31, 2.4)), sharp=20)


def gearmesh(r, n, h):
    bm = bmesh.new()
    pts = []
    for k in range(n):
        for da, rr in ((-.26, .86), (-.16, 1.06), (.16, 1.06), (.26, .86)):
            t = 2 * math.pi * (k + da * 1.0) / n + 0
            pts.append((r * rr * math.cos(t), r * rr * math.sin(t)))
    lo = [bm.verts.new((x, -h / 2, z)) for x, z in pts]
    hi = [bm.verts.new((x, h / 2, z)) for x, z in pts]
    c0, c1 = bm.verts.new((0, -h / 2, 0)), bm.verts.new((0, h / 2, 0))
    m = len(pts)
    for i in range(m):
        j = (i + 1) % m
        bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
        bm.faces.new((hi[i], hi[j], c1))
        bm.faces.new((lo[j], lo[i], c0))
    return bm


def gear(a):
    """Gear r 10 lying in the XY plane (spins about z)."""
    a.ground = False
    m = T((0, 0, 0), (90, 0, 0))
    a.add(gearmesh(10, 14, 2), "Bronze", BRASS, m, sharp=30)
    a.add(tube(ring(6.6, 0, 40), .6, 6, closed=True), "Bronze", BRASSD, m @ T((0, 1, 0)))
    a.add(lathe([(0, -2), (2.6, -2), (2.6, 1.4), (1.6, 2), (0, 2)], 20), "Bronze", COPPER, m)


def star5(r, r2, d):
    bm = bmesh.new()
    P = [bm.verts.new(((r if k % 2 == 0 else r * .52) * math.sin(math.pi * k / 5), (r if k % 2 == 0 else r * .52) * math.cos(math.pi * k / 5), 0)) for k in range(10)]
    f, b = bm.verts.new((0, 0, d)), bm.verts.new((0, 0, -d))
    for k in range(10):
        bm.faces.new((f, P[(k + 1) % 10], P[k]))
        bm.faces.new((b, P[k], P[(k + 1) % 10]))
    return bm


def star(a):
    """The thing you pull to: chubby glowing star, 7 across, in a brass ring."""
    a.ground = False
    bm = star5(3.4, 0, 1.5)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=2, use_grid_fill=True)
    for _ in range(3):
        bmesh.ops.smooth_vert(bm, verts=bm.verts[:], factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bmesh.ops.scale(bm, vec=(1.5, 1.5, 1.5), verts=bm.verts[:])
    a.add(bm, "Glow", "#FFE59A", sharp=120, glow=True)
    a.add(tube([(5 * math.cos(t), 5 * math.sin(t), 0) for t in [2 * math.pi * k / 40 for k in range(40)]], .42, 8, closed=True), "Bronze", BRASSL)


def pipering(a):
    """Coupling ring of the ride pipe: inner r 5, axis z."""
    a.ground = False
    m = T((0, 0, 0), (90, 0, 0))
    a.add(lathe([(5, -1.1), (6.3, -1.1), (6.7, -.6), (6.7, .6), (6.3, 1.1), (5, 1.1), (5, -1.1)], 32), "Bronze", BRASS, m, sharp=35)
    for k in range(8):
        t = math.pi * k / 4
        a.ball((6.6 * math.cos(t), 6.6 * math.sin(t), 0), .55, "Bronze", BRASSL, sub=2)


def pipemouth(a):
    """Upright pipe mouth: rim r 8.4 at y = 9, inner r 6, dark throat; stands on y = 0."""
    a.lathe([(7, 0), (7, 4.6), (8.6, 5), (8.8, 5.6), (8.8, 8.6), (8.2, 9), (6.2, 9), (6, 8.4), (6, 2), (0, 2)], "Bronze", lambda co, n: rgb(BRASSL) if co.y > 4.7 and math.hypot(co.x, co.z) > 6.1 else rgb(BRASS) if math.hypot(co.x, co.z) > 6.1 else rgb("#3B2B20"), seg=40, sharp=35)
    a.add(tube(ring(7.2, 1, 40), .6, 8, closed=True), "Bronze", COPPER)


def pipeloop(a):
    """Set-dressing plumbing: a fat pipe rising out of the ground, looping once and diving back, 44 across, 38 high."""
    P = spline([(-18, -6, 0), (-18, 14, 0), (-12, 28, 2), (0, 33, 5), (11, 24, 7), (8, 12, 5), (-2, 11, 1), (-5, 21, -4), (4, 31, -7), (16, 26, -6), (20, 10, -3), (20, -6, 0)], 90)
    a.tube(P, 3.4, "Bronze", lambda co, n: rgb(BRASS) * (1 + .12 * noise.noise(co * .2)), sides=16, sharp=70)
    for i in range(6, 86, 9):
        d = (P[i + 1] - P[i - 1]).normalized()
        q = V((0, 1, 0)).rotation_difference(d).to_matrix().to_4x4()
        a.add(lathe([(3.2, -.9), (4.4, -.9), (4.4, .9), (3.2, .9), (3.2, -.9)], 20), "Bronze", COPPER, Matrix.Translation(P[i]) @ q, sharp=30)


def fliparch(a):
    """Gravity gate: ring of amethyst crystals 18 wide, 17 high, axis z, floor at y = 0."""
    for k in range(17):
        t = math.radians(-28 + 236 * k / 16)
        x, y = 10.4 * math.cos(t), 7.4 + 9.6 * math.sin(t)
        L = 3.4 + 1.8 * ((k * 5) % 3)
        a.add(lathe([(0, -L * .4), (1.5, -L * .25), (1.3, L * .5), (0, L)], 6), "Glow" if k % 4 == 0 else "Plain", "#C9A2FF" if k % 4 == 0 else ["#8E62D6", "#A77BEA", "#7A50C4"][k % 3], T((x, y, 0), (0, 0, math.degrees(t) - 90)), sharp=12, glow=k % 4 == 0)
    for s in (-1, 1):
        a.box((s * 10.2, 1.2, 0), (6, 2.6, 6), "StoneFace", STONEL, bev=.6, cuts=4)


def flipseg(a):
    """24 long piece of the upside-down road: you run on its underside (y = 0). 18 wide, along z."""
    a.ground = False
    a.box((0, 1, 0), (17.6, 2, 23.8), "Plain", "#8A66D2", bev=.4, cuts=6)
    for x in (-9.4, 9.4):
        a.box((x, 1.2, 0), (1.8, 3.6, 24), "Bronze", BRASS, bev=.5, cuts=6)
    for z in (-8, 0, 8):
        a.tube([(-10.4, 2, z), (-6, 6, z), (0, 7.4, z), (6, 6, z), (10.4, 2, z)], .8, "Bronze", BRASSL, sides=8)
        for s in (-1, 1):
            a.add(box((.9, .3, 4.6), .1), "Glow", "#8BF4FF", T((s * 1.5, -.1, z), (0, s * 38, 0)), glow=True)
    a.tube([(0, 7.4, -12), (0, 7.4, 12)], .7, "Bronze", BRASSD, sides=8)


def startree(seed, pal):
    def f(a):
        rng = random.Random(seed)
        P = spline([(0, -1, 0), (1.5, 6, 0), (-1, 12, 1), (.5, 18, 0)], 14)
        a.tube(P, [2.6, 1.6, 1.3, 1], "Bark", lambda co, n: rgb("#B99CA8") * (1 + .1 * noise.noise(co * .5)), sides=10, sharp=70)
        cl = []
        for i in range(4):
            t = i * 1.57 + seed
            e = V((math.cos(t) * 6.4, 18 + (i % 2) * 3, math.sin(t) * 6.4))
            a.tube(spline([P[9], (P[9] + e) / 2 + V((0, -.6, 0)), e], 8), [.9, .4], "Bark", "#B99CA8", sides=7)
            cl.append((e + V((0, 1, 0)), (6, 4.4, 6)))
        cl.append((V((0, 24, 0)), (7.4, 5.4, 7.4)))
        a.ao = 0
        foliage(a, cl, *pal, leaf=1.5, seed=seed, dens=1.2)
        for i in range(9):
            c, r = cl[i % 5]
            t = i * 2.4
            a.add(star5(.9, 0, .45), "Glow", "#FFF0AC", T(c + V((math.cos(t) * r[0], -r[1] * .5, math.sin(t) * r[0]))), glow=True, sharp=20)
    return f


def lamp(a):
    """Star lamp, 13 high."""
    a.lathe([(0, 0), (2.2, 0), (2, .8), (.9, 1.6), (.6, 2.4), (.5, 9), (1, 9.6), (0, 10)], "Bronze", BRASS, seg=18, sharp=50)
    a.add(tube([(2.2 * math.cos(t), 12.2 + 2.2 * math.sin(t), 0) for t in [2 * math.pi * k / 24 for k in range(24)]], .28, 6, closed=True), "Bronze", BRASSL)
    a.add(star5(1.7, 0, .9), "Glow", "#FFE59A", T((0, 12.2, 0)), glow=True, sharp=20)


def crystals(a):
    rng = random.Random(4)
    for k in range(9):
        t, r, h = k * 2.4, .4 + k * .5, rng.uniform(4, 11) * (1.1 - k * .07)
        a.add(lathe([(0, -1), (1.3, -.6), (1.15, h * .72), (0, h)], 6), "Glow" if k % 3 == 0 else "Plain", ["#A9E9FF", "#8E7BE0", "#B7A4F2"][k % 3],
              T((math.cos(t) * r, 0, math.sin(t) * r), (10 * math.sin(t) * r * .5, 0, -10 * math.cos(t) * r * .5)), sharp=12, glow=k % 3 == 0)


def ledge(a):
    """Half-round landing on top of the star chart: 60 wide, 22 deep toward -z, top at y = 0."""
    a.ground = False
    n = 40
    P = [(30 * math.cos(math.pi * k / n), -22 * math.sin(math.pi * k / n)) for k in range(n + 1)]
    bm = bmesh.new()
    top = [bm.verts.new((x, 0, z)) for x, z in P]
    mid = [bm.verts.new((x, -2.4, z)) for x, z in P]
    low = [bm.verts.new((x * .82, -6, z * .82)) for x, z in P]
    bm.faces.new(top)
    bm.faces.new(low[::-1])
    for A, B in ((mid, top), (low, mid)):
        for i in range(n + 1):
            j = (i + 1) % (n + 1)
            bm.faces.new((A[i], A[j], B[j], B[i]))
    a.add(bm, "StoneFace", STONEL, sharp=30)
    a.add(tube([(x * 1.0, -1.2, z * 1.0) for x, z in P], .9, 8), "Bronze", BRASS)


LAVT = ("#F2D8FF", "#C79BEA", "#7C5FB0")
BLUT = ("#D4F4FF", "#8CC9EE", "#4B78B8")
B = {
    "S_Isle": isle, "S_Paving": paving, "S_Tower": tower, "S_Dome": dome, "S_Telescope": telescope, "S_Ring_A": orring(46, 1.5, 12), "S_Ring_B": orring(62, 1.7, 16), "S_Ring_C": orring(80, 1.9, 20),
    "S_Moon_A": moon(3, 28), "S_Moon_B": moon(8, 34), "S_Moon_C": moon(15, 26), "S_Asteroid_A": asteroid(2, 10), "S_Asteroid_B": asteroid(7, 7.5), "S_Asteroid_C": asteroid(11, 8.6),
    "S_Chart": chart, "S_Ledge": ledge, "S_Gear": gear, "S_Star": star, "S_PipeRing": pipering, "S_PipeMouth": pipemouth, "S_PipeLoop": pipeloop, "S_FlipArch": fliparch, "S_FlipSeg": flipseg,
    "S_Tree_A": startree(1, LAVT), "S_Tree_B": startree(4, BLUT), "S_Lamp": lamp, "S_Crystals": crystals,
}
if __name__ == "__main__":
    pack("W3_Star", B, cols=7)

"""W7_Core: the Peelway (our warp pipe: a giant banana bud), the geyser kit, what you throw, the new enemies, the breakable wall and the frames
that turn you flat. Helpers come from core6.py, the test camera from hands7.py."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from core6 import *
from hands7 import stage
from life import rays
import kit

AQUA, AQUAD, FOAM = "#3FD0D6", "#1597AE", "#F6FEFF"
clamp = lambda x: max(0.0, min(1.0, x))
pol = lambda az, r, y=0.0: V((r * sin(rad(az)), y, -r * cos(rad(az))))          # az from the front (-z) toward +x


def basis(x, y, z, p=(0, 0, 0)):
    return Matrix.Translation(p) @ Matrix((V(x), V(y), V(z))).transposed().to_4x4()


# ------------------------------------------------------------------ the Peelway
HINGE_R = 4.6
OUTER = spline([(x, y, 0) for x, y in ((4.6, 0), (5.35, 1.6), (5.8, 4.33), (5.6, 6.5), (4.8, 8.5), (3.5, 10.1), (2.25, 11.15), (1.45, 11.9), (1.14, 12.35), (1.12, 12.72), (.98, 12.95), (0, 13))], 45)
INNER = spline([(x, y, 0) for x, y in ((4.28, 0), (4.72, 1.5), (5.1, 4.33), (4.9, 6.35), (4.14, 8.15), (2.95, 9.65), (1.75, 10.6), (.85, 11.15), (0, 11.35))], 45)


def octa(q):
    """Soft eight-sided section: 1 in the middle of a petal and on its seams, two ridges between."""
    p = (q + pi / 8) % (pi / 4) - pi / 8
    return 1 + .85 * (1 / cos(p) - 1)


def petal(a):
    """Origin = the hinge. A quarter of the bud round the axis z = +4.6, cut exactly on its 45 degree planes."""
    air(a, 2.2, .3)
    NQ, M = 24, len(OUTER)
    bm = bmesh.new()
    G = []
    for C in (OUTER, INNER):
        X, Y = [c.x for c in C], [c.y for c in C]
        rows = []
        for q in [pi / 2 * (i / NQ - .5) for i in range(NQ + 1)]:
            up = 1.0 * abs(q / (pi / 4)) ** 2.5                                                  # the root is cut round; the ring of the base hides that
            rows.append([bm.verts.new((np.interp(y, Y, X) * octa(q) * sin(q), y, HINGE_R - np.interp(y, Y, X) * octa(q) * cos(q))) if c.y < 3 else
                         bm.verts.new((c.x * octa(q) * sin(q), c.y, HINGE_R - c.x * octa(q) * cos(q))) for c in C for y in [up + c.y * (1 - up / 3)]])
        G.append(rows)
    O, I = G
    for i in range(NQ):
        for k in range(M - 1):
            bm.faces.new((O[i][k], O[i][k + 1], O[i + 1][k + 1], O[i + 1][k]))
            bm.faces.new((I[i][k], I[i + 1][k], I[i + 1][k + 1], I[i][k + 1]))
        bm.faces.new((O[i][0], O[i + 1][0], I[i + 1][0], I[i][0]))
    for i in (0, NQ):
        for k in range(M - 1):
            q = (O[i][k], I[i][k], I[i][k + 1], O[i][k + 1])
            bm.faces.new(q if i == 0 else q[::-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-4)
    yo, ro = [c.y for c in OUTER], [c.x for c in OUTER]
    yi, ri = [c.y for c in INNER], [c.x for c in INNER]
    def col(co, n):
        x, z = co.x, HINGE_R - co.z
        q = math.atan2(x, z) if abs(x) + abs(z) > 1e-3 else 0
        r = math.hypot(x, z) / octa(q)
        e = min(1, abs(q) / (pi / 4))
        wav = co.y + .28 * sin(q * 9 + 1) + .16 * sin(q * 23)
        if co.y > 11.62 or r > (np.interp(co.y, yo, ro) + np.interp(co.y, yi, ri)) / 2:          # outside
            ridge = 1 - min(1, abs(abs(q) - pi / 8) / .1)
            c = mixc(BAN, "#F0A010", .12 + .75 * e ** 3 + .25 * clamp((2.2 - co.y) / 2.2)) * (1 + .05 * ridge)
            c = c + (rgb("#A8641C") - c) * clamp((wav - 9.0) / 1.4)
            return c + (rgb("#4A2C18") - c) * clamp((wav - 9.95) / .7)
        fib = max(0, sin(q * 34 + .5 * sin(co.y * .6))) ** 3                                       # strings of the peel
        c = mixc("#FFF4D2", "#F3D99A", .55 * fib * clamp((co.y + 1) / 3) + .25 * e ** 4)
        return c + (rgb("#D9A868") - c) * clamp((co.y - 9.6) / 2.2)
    a.add(bm, "Plain", col, sharp=60, grad=0)
    for d, y, s in ((-27, 6.6, .2), (-21, 7.3, .12), (9, 7.9, .17), (30, 5.2, .15), (14, 3.5, .21), (19, 4.1, .11), (-10, 4.7, .13), (-33, 3.3, .13)):          # ripe
        q, R = rad(d), np.interp(y, yo, ro)
        sl = (np.interp(y + .2, yo, ro) - np.interp(y - .2, yo, ro)) / .4
        spot(a, (R * octa(q) * sin(q), y, HINGE_R - R * octa(q) * cos(q)), (sin(q), -sl, -cos(q)), s, "#9A5A1C", th=.05, stretch=1.7)


def peelbase(a):
    """Rim y 2.4, throat radius 4.4. The throat floor sits just above the ground plane, so no floor ever shows through it."""
    a.ao, a.ao_amt = 2.2, .45
    prof = [(0, 0), (5.9, 0), (6.14, .1), (6.2, .34), (6.1, .62), (5.84, .95), (5.7, 1.3), (5.68, 1.65), (5.76, 1.95), (5.7, 2.2), (5.5, 2.36), (5.25, 2.4), (4.85, 2.4), (4.58, 2.32), (4.43, 2.15), (4.4, 1.9), (4.4, 1.5), (4.4, 1.0), (4.36, .5), (4.2, .18), (3.8, .1), (2, .1), (0, .1)]
    def w(c):
        r = math.hypot(c.x, c.z)
        if r < 4.5:
            return c
        q = math.atan2(c.z, c.x)
        p = (q + pi / 12) % (pi / 6) - pi / 12                                                   # twelve soft facets
        k = (cos(pi / 12) / cos(p) - 1) * .6 * clamp((r - 4.5) / .8)
        return V((c.x * (1 + k), c.y, c.z * (1 + k)))
    def col(co, n):
        r = math.hypot(co.x, co.z)
        q = math.atan2(co.z, co.x)
        if r < 4.5 and co.y < 2.2:
            return mixc("#08050A", "#4A2A1A", (co.y - .9) / 1.4)
        c = mixc("#5B3319", "#9A6231", (co.y - .1) / 2.0) * (1 + .07 * sin(q * 48 + 3 * sin(q * 5)))
        return c + (rgb("#E3BC82") - c) * clamp((n.y - .6) / .3) * clamp((co.y - 1.9) / .3)      # the pale cut of the stem
    a.add(lathe(prof, 96, w), "Plain", col, sharp=50, grad=0)
    a.add(tube([V((4.3 * cos(t), 1.72, 4.3 * sin(t))) for t in [2 * pi * k / 64 for k in range(64)]], .16, 8, closed=True), "Glow", "#5CFFF0", sharp=80, glow=True)


def bud(deg, y=1.6):
    """The four petals on the base, opened by deg (test pictures)."""
    I = Matrix.Identity(4)
    return [("K7_PeelBase", I)] + [("K7_Petal", T(r=(0, 90 * k, 0)) @ T((0, y, -HINGE_R)) @ T(r=(-deg, 0, 0))) for k in range(4)]


# ------------------------------------------------------------------ the geyser
def lobes(q, n, ph=0.0, e=.7):
    """n fat bumps round the circle, sharp valleys: 0 .. 1."""
    return abs(cos(n * q / 2 + ph)) ** e


def geyserrim(a):
    """Vent radius 3.6. Three storeys of scalloped sinter basins with warm water standing in them."""
    a.ao, a.ao_amt = 1.8, .5
    N = 96
    Q = [2 * pi * k / N for k in range(N)]
    rng = random.Random(5)
    def col(co, n):
        r = math.hypot(co.x, co.z)
        c = mixc("#8FE0D8", "#FFF1D8", (r - 4.0) / 2.0 + .3 * noise.noise(co * .8))
        return c + (rgb("#3FAFB6") - c) * .55 * clamp(.5 - n.y - co.y * .06)
    for i, (R, y0, y1, n, ph) in enumerate(((6.62, 0, .86, 11, .3), (5.62, .5, 1.66, 9, 1.1), (4.62, 1.2, 2.4, 8, .2))):
        h = y1 - y0
        edge = [R - .42 + .5 * lobes(t, n, ph, .75) + .12 * sin(2 * t + 2 * i) for t in Q]          # round basins side by side
        prof = [(.16, 0), (.2, .16), (.1, .42), (.12, .62), (.1, .84), (0, .97), (-.16, 1), (-.3, .95), (-.4, .82), (-.46, .6)] if i < 2 else [(.16, 0), (.2, .16), (.1, .42), (.12, .62), (.1, .84), (0, .97), (-.16, 1), (-.36, .97)]
        rings = [[V(((e + o) * cos(t), y0 + h * y, (e + o) * sin(t))) for e, t in zip(edge, Q)] for o, y in prof]
        for j, ring in enumerate(rings):
            if 0 < j < 7:
                for k, p in enumerate(ring):                                                          # knobbly, never smooth
                    d = V((cos(Q[k]), .25, sin(Q[k])))
                    ring[k] = p + d * .22 * noise.noise(V((p.x * 1.5, p.y * 2.2, p.z * 1.5)))
        rings.insert(0, [V((p.x, 0, p.z)) for p in rings[0]])                                         # down to the ground, or the throat outweighs the rim and kit turns it inside out
        rings += [[V((3.95 * cos(t), y0 + h * prof[-1][1], 3.95 * sin(t))) for t in Q]] if i < 2 else [[V((r * cos(t), y, r * sin(t))) for t in Q] for r, y in ((3.72, 2.28), (3.6, 1.95), (3.6, 1.0), (3.6, .1))]
        a.add(loft(rings), "Rock", (lambda co, nn: mixc("#0B4F66", "#58C9CF", (co.y - .2) / 2.0) if math.hypot(co.x, co.z) < 3.66 and co.y < 2.2 else col(co, nn)) if i == 2 else col, sharp=70, grad=.04)
        if i < 2:
            a.add(loft([[V((r_ * cos(t), y, r_ * sin(t))) for t, r_ in zip(Q, [(e - .2) * k for e in edge])] for k, y in ((1, y1 - .22), (1, y1 - .13), (.7, y1 - .13))]), "Rock", "#6FE6E2", sharp=60, grad=0)
        for k in range((7, 6, 4)[i]):                                                              # lumps grown on the lips
            t = 2 * pi * (k + rng.uniform(-.3, .3)) / (7, 6, 4)[i] + i
            r_, e = rng.uniform(.26, .42), edge[int(t / (2 * pi) * N) % N]
            a.add(ell((e * cos(t), y1 - .12, e * sin(t)), (r_ * 1.15, r_ * .62, r_ * 1.15), sub=2), "Rock", col, sharp=80, grad=0)
    a.lathe([(0, .1), (2, .12), (3.64, .12), (3.64, .02), (0, .02)], "Rock", lambda co, n: mixc("#2FB4C4", "#0E5C74", math.hypot(co.x, co.z) / 3.6), seg=40, grad=0)
    fit(a, (14, 2.4, 14), True)


TWIST = rad(720 / 7)                                                                              # two flutes over 10 studs: columns stack without a seam


def geysercolumn(a):
    """Open tube, real wall. Seven white foam ropes with aqua water between them, twisting up."""
    air(a, 1.2, .28)
    SEG, N = 14, 98
    def ring(v, inner):
        out = []
        for k in range(N):
            p = (k % SEG) / SEG                                                                  # 0 .. 9/14 foam, the rest water
            r = 2.96 + .44 * sin(pi * p / (9 / 14)) ** .6 if p < 9 / 14 else 2.96 + .12 * sin(pi * (p - 9 / 14) / (5 / 14))
            t = 2 * pi * k / N + TWIST * v
            r -= .3 if inner else 0
            out.append(V((r * cos(t), 10 * v, r * sin(t))))
        return out
    M = 16
    def col(co, n):
        u = ((math.atan2(co.z, co.x) - TWIST * co.y / 10) / (2 * pi) * 7) % 1
        foam = clamp(min(u, 9 / 14 - u) / .05 + .5) if u < .8 else 0
        out = co.x * n.x + co.z * n.z > 0
        return mixc("#35C3D4", FOAM, foam) * (1 if out else .86)
    a.add(loft([ring(k / M, False) for k in range(M + 1)] + [ring(k / M, True) for k in range(M, -1, -1)], closed=True), "Plain", col, sharp=75, grad=0)


def geysercrown(a):
    """y 0 = the middle of the dish you stand on. Three storeys of whipped foam, each rolled over the one below."""
    air(a, 2.4, .42)
    def storey(R, y0, n, ph, prof, amp):
        N = n * 10
        rows = []
        for k, y, hang in prof:
            row = []
            for i in range(N):
                t = 2 * pi * i / N
                L = lobes(t, n, ph + .09 * y)
                r = R * k * (1 - amp * (1 - L) * clamp((k - .55) / .3))
                row.append(V((r * cos(t), y0 + y * (1 - hang * (1 - L)), r * sin(t))))
            rows.append(row)
        def col(co, nn):
            L = lobes(math.atan2(co.z, co.x), n, ph + .09 * (co.y - y0), 1)
            k = clamp((math.hypot(co.x, co.z) / R - .5) / .35)
            c = mixc("#6FDDE4", FOAM, 1 - k * clamp(1 - 2.6 * L))
            return c if nn.y > -.3 else c * np.array([.8, .95, .98])
        a.add(loft(rows), "Plain", col, sharp=75, grad=.05)
    def roll(H):
        h = H / 2.6
        return ((.3, 0, 0), (.5, .04, 0), (.68, .16, 0), (.8, .3, 0), (.9, .3, .3), (.965, .05, .5), (1, -.45 * h, .2), (1, -1.1 * h, .2), (.965, -1.75 * h, .28), (.9, -2.2 * h, .32), (.8, -2.45 * h, .34), (.7, -2.25 * h, .3), (.6, -1.6 * h, .2))
    storey(7.5, 0, 9, 0, roll(2.6), .13)
    storey(5.9, -1.75, 8, .6, roll(2.5), .13)
    storey(4.5, -3.2, 7, .2, roll(2.12), .13)
    P = [V(((.5 + 4.6 * u) * cos(8 * u), .015 + .15 * u ** 3, (.5 + 4.6 * u) * sin(8 * u))) for u in [k / 60 for k in range(61)]]                     # one lazy swirl on the dish
    a.add(tube(P, [.04, .15, .17, .15, .04], 7), "Plain", "#B9F2F2", sharp=80, grad=0)
    rng = random.Random(3)
    for k in range(11):                                                                           # loose bubbles caught in the folds
        t = 2 * pi * (k + rng.uniform(-.25, .25)) / 11
        R, y = ((6.1, -2.75), (4.8, -4.25))[k % 2]
        r = rng.uniform(.42, .72)
        a.add(orb(11, 7), "Plain", lambda co, n: mixc("#8FE6EC", FOAM, .6 + .6 * n.y), T((R * cos(t), y, R * sin(t))) @ scl(r, r, r), sharp=80, grad=0)


def geysersplash(a):
    a.ao, a.ao_amt = 1.5, .3
    N, n = 90, 9
    pk = lambda t: (.5 + .5 * cos(n * t)) ** 2.4
    R = curve((0, 4.5), (.08, 3.9), (.2, 3.72), (.45, 3.95), (.75, 4.6), (1, 5.4))
    def row(v, o):
        out = []
        for k in range(N):
            t = 2 * pi * k / N
            H = 1.25 + 1.95 * pk(t)
            r = R(v * H / 3.2) - o
            out.append(V((r * cos(t), .02 + H * v, r * sin(t))))
        return out
    VS = (0, .1, .25, .42, .6, .78, .92, 1)
    col = lambda co, nn: mixc("#2FBFD2", FOAM, clamp(co.y / 2.7) ** .8 + .15 * pk(math.atan2(co.z, co.x)))
    a.add(loft([row(v, 0) for v in VS] + [row(v, .42 - .2 * v) for v in VS[::-1]], closed=True), "Plain", col, sharp=70, grad=0)
    a.lathe([(0, .02), (3.9, .02), (3.9, .22), (2, .3), (0, .34)], "Plain", lambda co, n: mixc("#8DE9EC", "#35BFD0", math.hypot(co.x, co.z) / 3.8), seg=44, grad=0)
    for k in range(n):
        t = 2 * pi * k / n
        a.add(orb(12, 7), "Plain", lambda co, n: mixc("#7FE3EA", FOAM, .55 + .6 * n.y), T((5.5 * cos(t), 3.42, 5.5 * sin(t))) @ scl(.5, .56, .5), sharp=80, grad=0)
        q = 2 * pi * (k + .5) / n
        a.add(orb(10, 6), "Plain", "#BFF3F5", T((5.35 * cos(q), .16, 5.35 * sin(q))) @ scl(.36, .18, .36), sharp=80, grad=0)                        # crumbs of foam
    foot = lambda t: 4.75 + .16 * cos(n * t)
    a.add(tube([V((foot(t) * cos(t), .24, foot(t) * sin(t))) for t in [2 * pi * k / 72 for k in range(72)]], .24, 8, closed=True), "Plain", FOAM, sharp=80, grad=.1)


# ------------------------------------------------------------------ things to throw
def marble(a):
    """Cat's eye: the mesh itself is twisted, so the ribbons have crisp edges."""
    air(a, 1, 0)
    N, K, R = 60, 34, 1.4
    tw = lambda y: 2.3 * y / R
    def ring(j):
        y, r = R * cos(pi * j / K), R * sin(pi * j / K)
        return [V((r * cos(2 * pi * k / N + tw(y)), y, r * sin(2 * pi * k / N + tw(y)))) for k in range(N)]
    M = T(r=(18, 0, 28))
    inv = M.inverted()
    band = {}
    for c, k0, k1 in (("#17A79B", 0, 9), ("#FFF1D6", 9, 13), ("#EE4238", 13, 20), ("#FFF1D6", 30, 34), ("#17A79B", 34, 41), ("#EE4238", 45, 50)):
        band.update({k: c for k in range(k0, k1)})
    def col(co, n):
        p = inv @ co
        k = round(((math.atan2(p.z, p.x) - tw(p.y)) % (2 * pi)) / (2 * pi) * N) % N
        glass = mixc("#8FD3D6", "#E6FBF8", .5 + .5 * co.y / R)
        c = rgb(band[k]) if k in band else glass
        return c + (glass - c) * clamp((abs(p.y) / R - .86) / .1)                                 # the ribbon ends before the poles: clear glass there
    a.add(loft([ring(j) for j in range(1, K)]), "Plain", col, M, sharp=85, grad=0)
    for d, q in (((-.5, .62, -.62), 14), ((-.16, .36, -.9), 5)):                                   # window reflection, lying on the glass
        a.add(dome(rad(q), R * 1.008, 32, 4, .985), "Plain", WHITE, aim(d), sharp=60, grad=0, glow=True)


def shrimp(a):
    """Nose -z, curled like a comma."""
    air(a, .9, .35)
    n = 42
    P = spline([(0, .28, -.86), (0, .74, -.46), (0, .92, .1), (0, .62, .68), (0, -.02, .86), (0, -.56, .6), (0, -.76, .12), (0, -.64, -.26)], n)
    plate = lambda i: ((i - 13) / 4.6) % 1 if i > 13 else 0                                       # overlapping shell plates
    R = [r * (1 + (.09 * (1 - plate(i)) if i > 13 else 0)) for i, r in enumerate(lerpr([.4, .6, .62, .58, .5, .4, .3, .2], n))]
    def col(co, nn):
        i = min(range(n), key=lambda i: (P[i] - co).length_squared)
        t = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized()
        c = mixc("#FFC9BD", "#FF7D86", .5 + .62 * V((0, t.z, -t.y)).dot(nn))                      # dark back, pale belly, all the way round the curl
        return c * np.array([.95, .78, .8]) if plate(i) > .72 else c
    a.add(tube(P, R, 18), "Plain", col, sharp=70, grad=.06)
    a.add(ell((0, .3, -.84), (.44, .4, .36)), "Plain", "#FF9A98", sharp=80)
    fan = lambda co, nn: mixc("#FF7D86", "#FFD2C4", (-co.z - .3) / .5)
    for s in (-1, 1):
        eyeball(a, (s * .36, .6, -1.0), .37, (4, s * -16, 0), (-s * .12, .1), 40, None, None, flat=.8)
        a.add(ell((s * .47, .22, -1.06), (.12, .08, .05), (0, s * -30, 0), 2), "Plain", "#FF5C74", sharp=80, grad=0)
        a.add(tube(spline([(s * .16, .62, -1.06), (s * .3, 1.2, -1.1), (s * .5, 1.38, -.5), (s * .62, 1.22, .2)], 14), [.055, .045, .02], 7), "Plain", "#F0566A", sharp=80, grad=0)
        for k in range(4):                                                                       # stubby legs inside the curl
            z, y = -.34 + .24 * k, -.06 * k
            a.add(tube(spline([(s * .24, y + .28, z), (s * .34, y * .5 - .04, z - .06), (s * .27, -.26, z - .16)], 6), [.09, .075, .05], 7), "Plain", "#FF9E9C", sharp=80, grad=0)
        a.add(blade(spline([(s * .06, -.64, -.2), (s * .3, -.62, -.5), (s * .5, -.5, -.82)], 8), [.1, .26, .2, .03], [.07, .07, .03], (.6 * s, 0, .5), 0, 0, 10), "Plain", fan, sharp=70, grad=0)
    a.add(blade(spline([(0, -.64, -.2), (0, -.68, -.55), (0, -.6, -.9)], 8), [.12, .24, .2, .03], [.07, .07, .03], (1, 0, 0), 0, 0, 10), "Plain", fan, sharp=70, grad=0)
    a.add(tube([(x, .13 + .7 * x * x, -1.17 + .5 * x * x) for x in [-.15 + .3 * k / 8 for k in range(9)]], [.012, .03, .03, .012], 6), "Plain", "#A12A45", sharp=80, grad=0)
    fit(a, (1.75, 2.4, 2.4))


def coconut(a):
    air(a, 1, .3)
    bm = warp(orb(48, 28), lambda c: c * (1.36 + .035 * noise.noise(V((c.x * 2.5, c.y * .8, c.z * 2.5))) + .018 * sin(26 * math.atan2(c.z, c.x) + 3 * c.y)))
    a.add(bm, "Plain", lambda co, n: mixc("#5A341C", "#A06C3C", .45 + .4 * n.y + .55 * noise.noise(V((co.x * 5, co.y * 1.1, co.z * 5)))), sharp=80, grad=.1)
    for x, y, rx, ry in ((-.46, .34, .23, .27), (.46, .34, .23, .27), (0, -.36, .27, .37)):
        d = V((x, y, -math.sqrt(1.36 ** 2 - x * x - y * y))).normalized()
        u = (V((0, 1, 0)) - d * d.y).normalized()
        M = basis(u.cross(d), d, -u, d * 1.33)
        a.add(orb(22, 5), "Plain", "#C89660", M @ scl(rx * 1.34, .075, ry * 1.3), sharp=80, grad=0)
        a.add(orb(22, 5), "Plain", "#24120A", M @ T((0, .03, 0)) @ scl(rx, .075, ry), sharp=80, grad=0, glow=True)
        if y > 0:
            a.add(orb(8, 4), "Plain", WHITE, M @ T((-.07, .1, -.09)) @ scl(.06, .03, .06), sharp=80, grad=0, glow=True)
    for k in range(5):                                                                           # the tuft
        t = 2 * pi * k / 5
        a.add(tube(spline([(.08 * cos(t), 1.28, .08 * sin(t)), (.12 * cos(t), 1.5, .12 * sin(t)), (.36 * cos(t), 1.62 - .1 * (k % 2), .36 * sin(t))], 6), [.09, .07, .02], 6), "Plain", "#C08A50", sharp=70, grad=0)
    fit(a, (2.8, 2.8, 2.76))


def puffy(f, th, rings=9, n=80, R=3.0):
    """Cushion with the outline f (a distance field round the origin), th thick at its fattest."""
    rim = []
    for k in range(n):
        t, lo, hi = 2 * pi * k / n, 0, R
        for _ in range(24):
            m = (lo + hi) / 2
            lo, hi = (m, hi) if f(np.array(m * cos(t)), np.array(m * sin(t))) < 0 else (lo, m)
        rim.append(V((lo * cos(t), lo * sin(t), 0)))
    return loft([[V((p.x * k, p.y * k, z)) for p in rim] for k, z in [(sin(pi * j / (2 * rings)) ** .8, -th / 2 * cos(pi * j / (2 * rings))) for j in range(1, 2 * rings)]])


def starbit(a):
    air(a, .8, .25)
    a.add(puffy(star2(1.5, .6, .42), 1.25), "Plain", lambda co, n: mixc("#8FD8FF", "#FF9FD0", .5 + co.y / 2.1) * (.97 + .05 * n.y), sharp=85, grad=0)
    for s in (-1, 1):
        a.add(ell((s * .27, .12, -.59), (.085, .135, .06), sub=2), "Plain", "#3A2350", sharp=80, grad=0, glow=True)
        a.add(ell((s * .27 - .025, .17, -.645), (.03, .04, .02), sub=1), "Plain", WHITE, sharp=80, grad=0, glow=True)
        a.add(ell((s * .5, -.07, -.55), (.13, .085, .06), (0, s * -18, 0), 2), "Plain", "#FF7DB8", sharp=80, grad=0)
    a.add(tube([(x, -.17 + 2.6 * x * x, -.625) for x in [-.16 + .32 * k / 8 for k in range(9)]], [.015, .04, .04, .015], 6), "Plain", "#3A2350", sharp=80, grad=0)
    fit(a, (2.8, 2.8, 1.35))


# ------------------------------------------------------------------ enemies
def spike(a, p, d, r, h, col, tip=None, seg=7):
    """Fat thorn, a little waisted."""
    m = Matrix.Translation(p) @ aim(d)
    inv = m.inverted()
    a.add(lathe([(0, -r * .3), (r * 1.1, -r * .3), (r * .5, h * .45), (0, h)], seg), "Plain", lambda co, n: mixc(col, tip or col, (inv @ co).y / h), m, sharp=75, grad=0)


def sow(n, down=-1.0):
    """n even directions over the ball, down to y = down."""
    for i in range(n):
        y = 1 - (i + .5) * (1 - down) / n
        h = math.sqrt(max(0, 1 - y * y))
        yield V((h * cos(i * 2.39996), y, h * sin(i * 2.39996)))


DROPLET = [(0, -1), (.62, -.8), (.98, -.2), (.85, .35), (.4, 1.05), (0, 1.7)]
PUFF, PUFFD, BELLY, FIN = "#FF8552", "#D9512E", "#FFEBD2", ("#FFB48A", "#FFE2C6")


def puff(a):
    """Nose -z. Body 3.3 wide, fins out to 4.4."""
    air(a, 1.6, .4)
    S = V((1.68, 1.5, 2.05))
    a.add(warp(orb(44, 26), lambda c: V((c.x * S.x, c.y * S.y, c.z * S.z * (1 + .05 * c.z)))), "Plain",
          lambda co, n: mixc(BELLY, PUFF, (co.y + .2 + .16 * sin(co.z * 2.3)) / .4) if co.y < .9 else mixc(PUFF, PUFFD, (co.y - .9) / .7), sharp=85, grad=.08)
    for d in sow(74, -.5):
        p = V((d.x * S.x, d.y * S.y, d.z * S.z))
        if p.z < -1.15 and p.y < 1.1 or abs(p.x) < .16 and p.z > 1.6:
            continue
        nn = V((d.x / S.x, d.y / S.y, d.z / S.z)).normalized()
        spike(a, p, nn * .55 + V((0, 0, .85)), .12, .34, "#FFC59E" if p.y > 0 else "#F3CDA8", "#FFF3E2", 6)      # folded flat: nothing is wrong
    for x, z, r in ((.7, .2, .3), (-.8, .6, .34), (.15, .85, .24), (-.25, -.3, .25), (1.25, .9, .24), (-1.35, -.1, .22)):
        y = S.y * math.sqrt(1 - (x / S.x) ** 2 - (z / S.z) ** 2)
        spot(a, (x, y - .02, z), (x / S.x ** 2, y / S.y ** 2, z / S.z ** 2), r, "#B23A26", th=.06)
    for s in (-1, 1):
        eyeball(a, (s * .86, .52, -1.36), .62, (4, s * -24, 0), (-s * .1, -.12), 34, None, "#F0713F", .06, s * 3, .75)
        a.add(fin([(-.35, .28), (.35, .62), (1.0, .4), (.95, -.25), (.3, -.5), (-.3, -.25)], .12, n=5), "Plain", rays(*FIN, -.4, .6, 11), T((s * 1.55, -.1, -.25), (0, s * 52, s * -14)), sharp=60, grad=0)
        a.add(ell((s * 1.1, -.02, -1.45), (.26, .17, .1), (0, s * -38, 0), 2), "Plain", "#FF6F6A", sharp=80, grad=0)
        a.add(ell((0, -.06 + s * .115, -2.06), (.34, .13, .2), sub=2), "Plain", "#E0563F", sharp=80, grad=0)         # a small bored pout
    a.add(ell((0, -.06, -2.1), (.24, .04, .17), sub=2), "Plain", "#7A1F1F", sharp=80, grad=0)
    a.add(fin([(1.9, .2), (2.35, .75), (2.9, .72), (2.65, 0), (2.9, -.72), (2.35, -.75), (1.9, -.2)], .13, n=5), "Plain", rays(*FIN, -.6, .6, 9), sharp=60, grad=0)
    a.add(fin([(.5, 1.25), (1.0, 1.85), (1.55, 1.6), (1.5, .95)], .13, n=5), "Plain", FIN[0], sharp=60, grad=0)
    X = [v.co.x for _, bm, _, _ in a.parts for v in bm.verts]
    xform(a, scl(4.4 / (max(X) - min(X)), 1, 1))


def puffbig(a):
    """Ball radius 3.55, thorns to 4.5. Cheeks full, eyes popping: it is holding its breath."""
    air(a, 2.2, .4)
    R = 3.55
    def col(co, n):
        if co.y > 1.6:
            return mixc("#FF6A45", "#D13B28", (co.y - 1.6) / 1.9)
        return mixc(BELLY, "#FF6A45", (co.y + 1.0 + .25 * sin(math.atan2(co.x, co.z) * 5)) / .9)
    a.add(warp(orb(56, 34), lambda c: c * R), "Plain", col, sharp=85, grad=.08)
    for d in sow(86):
        if d.z < 0 and abs(d.x * R) < 2.45 and -1.75 < d.y * R < 2.35:
            continue
        spike(a, d * (R - .04), d, .3, .98, "#FFB08A" if d.y > -.25 else "#F4CDA6", "#FFF8EC", 7)
    for s in (-1, 1):
        eyeball(a, (s * 1.12, .98, -3.0), 1.1, (6, s * -12, 0), (s * .14, .1), 13, ("#6FD3D8", 25), None, flat=.95)
        a.add(tube(spline([(s * .42, 2.5, -3.02), (s * 1.1, 2.38, -2.98), (s * 1.95, 1.86, -2.75)], 10), [.1, .19, .17, .06], 9), "Plain", "#8E2318", sharp=80, grad=0)      # brows, worried
        a.add(ell((s * 1.42, -.78, -2.82), (1.05, .86, .92)), "Plain", lambda co, n: mixc("#FF8F7C", "#FF5F5C", .3 - .7 * n.z), sharp=85, grad=0)      # cheeks
        a.add(fin([(-.3, .25), (.3, .75), (1.0, .55), (1.0, -.35), (.3, -.65), (-.3, -.25)], .14, n=5), "Plain", rays(*FIN, -.5, .7, 11), T((s * 3.35, -.1, -.1), (0, s * 76, s * -8)), sharp=60, grad=0)
    a.add(tube([(.3 * cos(t), -.8 + .34 * sin(t), -3.66) for t in [2 * pi * k / 20 for k in range(20)]], .17, 9, closed=True), "Plain", "#E0463C", sharp=85, grad=0)           # lips shut tight round nothing
    a.add(ell((0, -.8, -3.6), (.24, .27, .1), sub=2), "Plain", "#5A1216", sharp=80, grad=0)
    for x, y, z, r in ((2.45, 2.15, -2.05, .3), (-2.75, 1.4, -2.35, .24)):                         # sweat
        a.add(lathe(DROPLET, 14), "Plain", "#8FE4FF", T((x, y, z), (0, 0, x * 5), r), sharp=85, grad=.1)
    a.add(fin([(3.3, .25), (3.85, .95), (4.5, .85), (4.2, 0), (4.5, -.85), (3.85, -.95), (3.3, -.25)], .16, n=5), "Plain", rays(*FIN, -.6, .6, 9), sharp=60, grad=0)
    xform(a, scl(1.016, 1.016, 1.016))


def boot(a, x, z, col, sole, r=1.0, yaw=0):
    """Round toy boot, toe toward -z."""
    m = T((x, 0, z), (0, yaw, 0), r)
    a.add(melt([ell((0, .36, -.28), (.5, .36, .62)), ell((0, .42, .12), (.42, .42, .4))], .085, 3, 420), "Plain", col, m, sharp=80, grad=.15)
    a.add(loft([[V((.52 * k * cos(t), y, -.14 + .82 * k * sin(t))) for t in [2 * pi * i / 24 for i in range(24)]] for k, y in ((.94, 0), (1, .06), (1, .17), (.94, .22))]), "Plain", sole, m, sharp=50, grad=0)


def alarm(a):
    """Dial centre y 3.05. The hands hang at 8:20, which makes them worried eyebrows."""
    a.ao, a.ao_amt = 1.8, .4
    C = T((0, 3.05, 0)) @ T(r=(-90, 0, 0))                                                        # lathe y -> -z
    STEEL, STEELD, CASE, DARKB = "#D5DDE8", "#8E9AAC", "#E8433A", "#3B3550"
    a.add(lathe([(0, -1.02), (1.5, -1.02), (2.0, -.86), (2.3, -.45), (2.36, 0), (2.36, .5), (2.3, .72), (2.1, .78), (0, .78)], 52), "Plain", CASE, C, sharp=50, grad=.1)
    a.add(lathe([(2.36, .56), (2.5, .64), (2.52, .86), (2.4, 1.04), (2.16, 1.06), (2.04, .94), (2.02, .74), (2.2, .6), (2.36, .56)], 52), "Bronze", STEEL, C, sharp=60, grad=.08)
    a.add(lathe([(0, .7), (2.1, .7), (2.1, .8), (0, .86)], 44), "Plain", "#FFF8E8", C, grad=0, glow=True)
    ticks(a, C @ T((0, .83, 0)), 1.5, 1.9, 12, .13, .08)
    F = lambda x, y, z: V((x, 3.05 + y, z))
    for s in (-1, 1):
        eyeball(a, F(s * .7, -.42, -.84), .56, (0, 0, 0), (-s * .05, .16), 27, None, None, flat=.5)
        L = 1.5 if s > 0 else 1.22
        e = V((s * cos(rad(20)), -sin(rad(20)), 0))
        a.add(tube([F(s * .02, .4, -1.06) + e * L * u for u in (0, .3, .62, .9, 1)], [.1, .16, .19, .15, .05], 9), "Plain", "#2B2533", sharp=80, grad=0)
    a.add(orb(16, 8), "Plain", CASE, T(F(0, .42, -1.08)) @ scl(.24, .24, .18), sharp=80, grad=0)
    m = line([(-.62, -1.16), (-.36, -.98), (-.1, -1.14), (.16, -.98), (.42, -1.14), (.62, -1.02)], [.05, .085, .085, .085, .085, .05], 30)
    a.add(decal(m, 1.6, .1, .05, h=.035, tol=.008), "Plain", "#2B2533", T((0, 3.05, -.82)) @ FRONT, sharp=50, grad=0)
    a.add(lathe(DROPLET, 14), "Plain", "#6FCBFF", T(F(1.32, .6, -.92), (0, 0, -8), (.17, .17, .1)), sharp=85, grad=0)
    for s in (-1, 1):
        m = T((s * 1.3, 4.98, 0), (0, 0, s * -30))
        a.add(tube([(0, -.6, 0), (0, .2, 0)], .17, 9), "Bronze", STEELD, m, sharp=70)
        a.add(lathe([(0, .12), (.96, .12), (1.02, .05), (1.1, .1), (1.08, .22), (1.0, .42), (.82, .68), (.5, .88), (0, .96)], 30), "Bronze", STEEL, m, sharp=60, grad=.15)
        a.add(orb(10, 6), "Bronze", CASE, m @ T((0, .98, 0)) @ scl(.17, .15, .17), sharp=80)
        a.add(tube([(s * 1.05, 1.3, 0), (s * 1.5, .5, -.05)], [.36, .27], 12), "Plain", STEELD, sharp=70)
        boot(a, s * 1.55, -.1, DARKB, "#FFF1D6", 1.12, s * -14)
    a.add(tube([(0, 5.2, 0), (0, 5.72, 0)], .1, 8), "Bronze", STEELD, sharp=70)                     # hammer
    a.add(tube([(-.36, 5.72, 0), (-.3, 5.72, 0), (.3, 5.72, 0), (.36, 5.72, 0)], [.17, .24, .24, .17], 14), "Plain", DARKB, sharp=45, grad=.1)
    bow = cut(melt2(.2, oval(-.36, 0, .4, .34), oval(.36, 0, .4, .34)), circ(-.38, 0, .16), circ(.38, 0, .16))      # key on the back
    a.add(tube([(0, 3.05, .9), (0, 3.05, 1.55)], .13, 9), "Bronze", STEELD, sharp=70)
    for f in (T(), FRONT):
        a.add(decal(bow, .9, .12, .05, h=.04, tol=.008), "Bronze", STEEL, T((0, 3.05, 1.62)) @ f, sharp=50)
    fit(a, (5, 6, 3.2), True)


def almond(w, h):
    r = (w * w / 4 + h * h / 4) / h
    return both(circ(0, h / 2 - r, r), circ(0, r - h / 2, r))


def chestnut(a):
    a.ao, a.ao_amt = 1.6, .45
    C, R, tilt = V((0, 2.62, 0)), 1.82, 10
    a.add(warp(orb(36, 22), lambda c: C + c * R), "Plain", lambda co, n: mixc("#4E8A2C", "#93C93C", .5 + .5 * n.y), sharp=85, grad=.05)
    slit = almond(2.9, 1.75)
    def on(r):                                                                                   # emblem space -> the front of the ball
        return lambda c: C + V((-(r + c.z) * sin(c.x / R) * cos(c.y / R), (r + c.z) * sin(c.y / R), -(r + c.z) * cos(c.x / R) * cos(c.y / R)))
    tip = Matrix.Translation(C) @ Matrix.Rotation(rad(tilt), 4, "Z") @ Matrix.Translation(-C)
    a.add(warp(decal(slit, 1.7, .1, .03, cuts=.4), on(R - .04)), "Plain", lambda co, n: mixc("#3A1608", "#8A4218", (co.y - 2) / 1.2), tip, sharp=60, grad=0)                        # the nut inside
    a.add(warp(decal(cut(grow(slit, .3), slit), 2.2, .34, .13, cuts=.4), on(R - .06)), "Plain", lambda co, n: mixc("#E9F0B4", "#FFFBE0", .5 + .5 * n.y), tip, sharp=60, grad=0)       # cream lips of the husk
    eyeball(a, C + V((0, -.02, -R + .22)), .84, (0, 0, 0), (.0, -.03), 20, ("#A8501C", 40), "#5C2A10", .3, 13, .62)
    for d in sow(150):
        p = Matrix.Rotation(rad(-tilt), 3, "Z") @ d
        if d.z < 0 and slit(np.array(math.atan2(-p.x, -p.z) * R), np.array(math.asin(max(-1, min(1, p.y))) * R)) < .42 or abs(d.y) > .92:
            continue
        spike(a, C + d * (R - .03), d + V((.12 * sin(d.x * 40), .12 * sin(d.z * 37), .1 * cos(d.y * 31))), .17, .68, "#7DB534", "#E4F59A", 5)
    for s in (-1, 1):
        a.add(tube([(s * .75, 1.2, 0), (s * .9, .45, 0)], [.3, .24], 10), "Plain", "#6B3A1C", sharp=70)
        boot(a, s * .95, -.1, "#7A431C", "#43230F", 1.0, s * -10)
    a.add(tube(spline([(0, 4.3, 0), (.04, 4.62, .06), (.2, 4.86, .1)], 7), [.2, .13, .11], 9), "Plain", "#6B4A22", sharp=70)
    P = spline([(.16, 4.8, .1), (.55, 5.12, .08), (1.0, 5.05, .02), (1.32, 4.78, -.04)], 11)
    a.add(blade(P, [.06, .3, .34, .22, .03], [.06, .07, .05], (0, .1, 1), .1, .03, 10), "Plain", lambda co, n: mixc("#8FB63A", "#5A2A12", (co.x - .45) / .55), sharp=70, grad=0)           # the leaf, burning down
    a.add(ell(P[-1], (.13, .12, .16), sub=2), "Glow", "#FF6A2A", sharp=80, glow=True)
    for x, y, r in ((1.5, 5.0, .17), (1.66, 5.26, .23), (1.5, 5.6, .28)):
        a.add(orb(12, 7), "Plain", lambda co, n: mixc("#B9B4C4", "#F4F1FA", .5 + .5 * n.y), T((x, y, -.04)) @ scl(r, r, r), sharp=80, grad=0)
    P = [v.co for _, bm, _, _ in a.parts for v in bm.verts]
    k = 5 / (2 * max(abs(p.x) for p in P))
    xform(a, scl(k, 5.5 / max(p.y for p in P), k))


def cracks(seeds, width, weight=None):
    """1 on the border between two cells, 0 inside them."""
    W = weight or [0] * len(seeds)
    def f(p):
        d = sorted((p - s).length - w for s, w in zip(seeds, W))
        return clamp(1 - (d[1] - d[0]) / width)
    return f


wander = lambda p, f, k: V((noise.noise(p * f), noise.noise(p * f + V((9, 0, 0))), noise.noise(p * f + V((0, 9, 0))))) * k


def comet(a):
    a.ao, a.ao_amt = 1.4, .4
    C, R = V((0, 2.35, 0)), 2.1
    S = [V((0, .05, -1)) * R] + [d * R for d in sow(19) if d.z > -.55 or abs(d.y) > .75]
    ck = cracks(S, .36, [1.0] + [0] * (len(S) - 1))
    bm = rock((2, 2, 2), 12, 5, .16)
    for v in bm.verts:
        d = v.co.normalized()
        face = clamp((-d.z - .55) / .25)                                                          # keep the face smooth
        k = ck(d * R + wander(d, 3, .22))
        v.co = C + d * (R * (max(.92, v.co.length * 1.12) * (1 - face) + face) - .52 * k * k * (3 - 2 * k))
    a.add(thin(bm, 7500), "Rock", lambda co, n: mixc("#221C2B", "#5F5468", .42 + .4 * n.y + .3 * noise.noise(co * 1.4)), sharp=38, grad=.08)
    a.add(ell(C, 1.7), "Glow", "#FF6B2C", sharp=80, glow=True)
    for s in (-1, 1):
        eyeball(a, C + V((s * .62, .12, -R + .12)), .56, (0, s * -14, 0), (-s * .12, -.12), 27, ("#FF7A3C", 44), None, flat=.62)
        a.add(box((1.15, .42, .5), .15, .4), "Rock", "#3A3244", T(C + V((s * .62, .62, -R - .12)), (0, s * -14, s * 17)), sharp=40, grad=.15)
        a.add(melt([ell((s * .85, .26, -.35), (.5, .27, .62)), ell((s * .85, .5, 0), (.36, .42, .38))], .1, 2, 420), "Rock", "#352D3E", sharp=70, grad=.15)
    M = [(x, C.y - .78 - .34 * (x / .62) ** 2, C.z - 1.96 + .1 * x * x) for x in [-.62 + 1.24 * k / 12 for k in range(13)]]
    a.add(tube(M, [.04, .09, .09, .04], 7), "Plain", "#120D16", sharp=80, grad=0)
    a.add(box((.22, .2, .12), .05), "Plain", "#FFF1D6", T((.3, C.y - .94, C.z - 2.02), (0, 0, -8)), grad=0)                                   # one tooth, he means it
    flame = lambda co, n: mixc("#E2321E", "#FFB27A", (co.y - 4.0) / 1.3) if co.y < 4.95 else mixc("#FFB27A", "#FFF0DC", (co.y - 4.95) / .5)
    Q = []
    for (x, z, h, bx, bz), r in zip(((0, -.25, 1.75, .62, -.1), (-.5, .05, 1.2, -.25, .25), (.5, .2, 1.05, .9, .35), (0, .55, 1.15, .15, .9)), (.5, .42, .4, .42)):
        P = spline([(x, 3.95, z), (x - .1, 4.25 + h * .25, z), (x + bx * .35, 4.05 + h * .68, z + bz * .4), (x + bx, 4.0 + h, z + bz)], 12)
        Q += [ell(p, rr, sub=2) for p, rr in zip(P, lerpr([r, r * 1.02, r * .62, .05], 12))]
    a.add(melt(Q, .085, 2, 1500), "Plain", flame, sharp=80, grad=0)
    P = [v.co for _, bm, _, _ in a.parts for v in bm.verts]
    k = 4.6 / (max(p.x for p in P) - min(p.x for p in P))
    xform(a, scl(k, 5.5 / max(p.y for p in P), k))


# ------------------------------------------------------------------ what you blow up
def chunk(size, seed):
    """Boulder cut to fit a wall: boxy, front nearly flat, split by deep cracks."""
    def f(a):
        a.ao, a.ao_amt = 2.2, .45
        rng = random.Random(seed)
        H = V(size) / 2
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=2)
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=40, use_grid_fill=True)
        chops = [(V((rng.choice((-1, 1)) * rng.uniform(.4, 1), rng.choice((-1, 1)) * rng.uniform(.4, 1), rng.uniform(-.25, 1))).normalized(), rng.uniform(.98, 1.16)) for _ in range(9)]
        field = cracks([V([rng.uniform(-.95, .95) * h for h in H]) for _ in range(9)], .5)
        ck = lambda q: field(q + wander(q, .55, .9))
        for v in bm.verts:
            p = v.co / sum(abs(c) ** 7 for c in v.co) ** (1 / 7)
            for n, d in chops:
                p = p - n * max(0, p.dot(n) - d) * .95
            q = V((p.x * H.x, p.y * H.y, p.z * H.z))
            nn = V((p.x ** 5 / H.x, p.y ** 5 / H.y, p.z ** 5 / H.z)).normalized()
            k = ck(q)
            v.co = q + nn * (.5 * noise.noise(q * .32 + V((seed, 0, 0))) * (.35 if nn.z < -.6 else 1) - .75 * k * k * (3 - 2 * k))
        def col(co, n):
            c = mixc("#8F8279", "#CBBBAA", .5 + .35 * n.y + .5 * noise.noise(co * .45) + .12 * noise.noise(co * 2.2))
            return c + (rgb("#2B211F") - c) * clamp(ck(co) * 1.5 - .25)
        a.add(thin(bm, 6000), "Rock", col, sharp=42, grad=.1)
        fit(a, size)
    return f


def burst2(r, n=9, k=.56, seed=2):
    """Comic-book bang: long and short points, not two the same."""
    rng = random.Random(seed)
    P = []
    for i in range(2 * n):
        q = pi * i / n + rng.uniform(-.06, .06)
        l = r * (rng.uniform(.86, 1.0) if i % 2 == 0 else k * rng.uniform(.9, 1.08))
        P.append((l * sin(q), l * cos(q)))
    return poly(P, .05)


def stencilboom(a):
    air(a, .6, .3)
    a.add(decal(circ(0, 0, 2.02), 2.2, .07, .02), "Plain", "#E5452F", T((0, 0, .06)) @ FRONT, sharp=40, grad=.05)
    a.add(decal(cut(circ(0, 0, 2.1), circ(0, 0, 1.8)), 2.2, .11, .03), "Plain", CREAM, T((0, 0, .05)) @ FRONT, sharp=40, grad=0)
    b = U(cut(burst2(1.62), burst2(1.0, 9, .62, 5)), burst2(.6, 7, .55, 3))
    a.add(decal(b, 1.95, .08, .025, h=.022, tol=.006), "Plain", CREAM, T((0, 0, .02)) @ FRONT, sharp=40, grad=0)


# ------------------------------------------------------------------ the frames that turn you flat
def kevin2():
    """Kevin as a hole: feet at v .6, top of the hair at 9.6, ear to ear 6, tail in a curl."""
    head = melt2(.35, circ(0, 6.3, 1.66), oval(0, 5.4, 1.72, 1.15))
    hair = melt2(.08, *[circ(x, y, r) for x, y, r in ((-1.2, 8.0, .58), (-.68, 8.68, .66), (.06, 8.94, .66), (.78, 8.62, .66), (1.24, 7.96, .58), (0, 8.0, 1.05))])
    ear = lambda s: U(circ(s * 2.24, 6.12, .76), rbox(s * 1.6, 6.1, .9, .7, .1))
    arm = lambda s: line([(s * .7, 3.95), (s * 1.65, 3.6), (s * 2.42, 3.2)], [.42, .38, .5], 12)
    leg = lambda s: U(line([(s * .62, 2.5), (s * .8, 1.2)], .43), rbox(s * 1.0, 1.0, 1.36, .8, .36))
    tail = line([(.8, 2.45), (1.7, 1.95), (2.5, 1.72), (2.78, 2.1), (2.6, 2.5)], [.3, .25, .22, .21, .2], 26)
    return U(melt2(.1, head, hair, ear(-1), ear(1)), melt2(.14, line([(0, 4.5), (0, 2.8)], [.85, 1.08]), arm(-1), arm(1), leg(-1), leg(1), tail))


KEV = kevin2()
wobble = lambda k: (lambda u, v: k * (np.sin(2.3 * u + 1.9 * v) + .7 * np.sin(4.9 * u - 4.1 * v + 1) + .45 * np.sin(9.7 * u + 8.3 * v + 2)))


def slab(a, f, depth, bev, mat, col, cuts=1.6, h=.08, tol=.025, bend=None, sharp=42, tris=1700):
    """The shape f as a sheet 2 * depth thick, bevelled on both faces."""
    for F, g in ((FRONT, f), (T(), lambda u, v: f(-u, v))):
        bm = thin(decal(g, (5.6, 12.7), depth, bev, h=h, tol=tol, cuts=cuts, round_=1), tris)
        a.add(thin(warp(bm, bend), 3600) if bend else bm, mat, col, F, sharp=sharp, grad=.06)


def cutpaper(a):
    a.ao, a.ao_amt = 1.4, .35
    sheet_ = rbox(0, 6, 9.85, 11.85, .12)
    n1, n2 = wobble(.035), wobble(.05)
    kraft = lambda u, v: np.maximum(sheet_(u, v) + .2 + n1(u, v), -(KEV(u, v) - .2 - n1(u, v)))
    slab(a, lambda u, v: np.maximum(sheet_(u, v) + n2(v, u), -KEV(u, v)), .33, .08, "Weave", lambda co, n: rgb("#FFFAF0") * (.95 + .05 * noise.noise(co * 3)))      # torn white edge
    def craft(co, n):
        c = mixc("#C08A56", "#DDAA74", .5 + .3 * noise.noise(co * .5) + .35 * noise.noise(co * 4))
        return c * (1 - .16 * max(0, 1 - abs(co.y - 6.4 - .05 * co.x) / .12) - .12 * max(0, 1 - abs(co.x + 3.4) / .1))                   # it has been folded
    slab(a, kraft, .4, .07, "Weave", craft, 1.2)
    for d, s in ((.52, 0), (.62, 1)):                                                             # pencil, gone round twice
        w = lambda u, v, d=d, s=s: KEV(u, v) - d - .05 * np.sin(1.7 * u + 2.3 * v + s * 2)
        pen = lambda u, v, w=w, s=s: np.maximum(np.abs(w(u, v)) - .055 + .016 * np.sin(5 * u - 3 * v + s), .16 - v)
        a.add(decal(pen, (5.2, 12.4), .05, .02, h=.05, tol=.02, round_=1), "Plain", "#4B4654", T((0, 0, -.385)) @ FRONT, sharp=40, grad=0)
    tape = poly([(-1.05 + (.12 if k % 2 else 0), -.48 + .96 * k / 6) for k in range(7)] + [(1.05 - (.12 if k % 2 else 0), .48 - .96 * k / 6) for k in range(7)])
    for s in (-1, 1):                                                                             # two strips of tape across the top corners
        for F, z, e in ((FRONT, -.38, s), (T(), .38, -s)):
            a.add(decal(tape, 1.4, .07, .02, h=.04, tol=.012, round_=1, cuts=.5), "Plain", lambda co, n: rgb("#BFE6DE") * (.97 + .05 * noise.noise(co * 2)), T((s * 3.95, 11.1, z)) @ F @ T(r=(0, 0, e * 40)), sharp=40, grad=0)


def cutbark(a):
    a.ao, a.ao_amt = 1.6, .45
    side = lambda u, v: np.maximum(np.abs(u) - 4.78 - .16 * np.sin(v * .9 + np.sign(u)) - .07 * np.sin(v * 2.7 + 2 * np.sign(u)), np.abs(v - 6) - 6 + .05 * np.sin(u * 2) + .06)
    grow_ = lambda co, n: mixc("#D79C5C", "#F2C687", .5 + .5 * noise.noise(V((co.x * 2.6, co.y * .25, 1))))
    slab(a, cut(side, KEV), .26, .1, "Wood", grow_)                                               # the carved edge: bare wood
    def ridge(x, y):
        x += .35 * noise.noise(V((x * .6, y * .22, 3))) + .12 * sin(y * .8)
        return abs((x * 1.15) % 1 - .5) * 2                                                       # 0 in the middle of a furrow
    def rough(c):
        r = ridge(c.x, c.y) * (.72 + .5 * noise.noise(V((c.x * .9, c.y * .45, 8))))
        return V((c.x, c.y, c.z - .16 * clamp(1 - r))) if c.z > .2 else c
    bark = lambda u, v: np.maximum(side(u, v) + .02, -(KEV(u, v) - .52 - .08 * np.sin(u * 3 + v * 2)))
    slab(a, bark, .48, .12, "Wood", lambda co, n: mixc("#4A2E1E", "#8F6240", .1 + .95 * ridge(co.x if co.z > 0 else -co.x, co.y) + .25 * noise.noise(co * .8)), .3, .1, .03, rough, 50, 9000)
    rng = random.Random(4)
    P = [ell((-4.6 + 9.2 * k / 15, 11.72 + rng.uniform(-.08, .1), rng.uniform(-.1, .1)), (.55, rng.uniform(.26, .36), .56), sub=2) for k in range(16)]
    for x, l in ((-4.2, 1.5), (-3.3, .8), (-2.2, 1.1), (2.3, .7), (3.2, 1.7), (4.3, 1.0)):
        for s in (-1, 1):
            P += [ell((x + rng.uniform(-.1, .1), 11.6 - l * u, s * .4), (.42 * (1 - .45 * u), .36, .2 * (1 - .3 * u)), sub=2) for u in (0, .35, .7, 1)]
    a.add(warp(melt(P, .12, 2, 3200), lambda c: V((c.x, min(c.y, 12.0), c.z))), "Leaf", lambda co, n: mixc("#3E7F33", "#A6D64F", .45 + .5 * n.y + .25 * noise.noise(co * 1.3)), sharp=75, grad=0)


def cutbrass(a):
    a.ao, a.ao_amt = 1.0, .22
    CU, CUL, CUD = "#B9744A", "#DB9A6C", "#7E4A30"                                                 # red brass: yellow is for bananas
    def metal(c):
        def f(co, n):
            b = rgb(c) * (.95 + .1 * noise.noise(co * .5))
            return b + (rgb("#5FB7A0") - b) * .5 * clamp(noise.noise(co * .55 + V((3, 1, 0))) * 2.2 - .55)          # a little verdigris
        return f
    slab(a, cut(rbox(0, 6, 9.9, 11.9, .9), KEV), .26, .06, "Bronze", metal(CU), 1.3, tris=2600)
    slab(a, cut(rbox(0, 6, 10, 12, .95), rbox(0, 6, 8.9, 10.9, .5)), .38, .12, "Bronze", metal(CUL))
    slab(a, cut(grow(KEV, .42), KEV), .4, .14, "Bronze", metal(CUL))
    for x, y in [(x, y) for x in (-4.72, 4.72) for y in (1.6, 3.35, 5.1, 6.9, 8.65, 10.4)] + [(x, y) for y in (.28, 11.72) for x in (-3.0, -1.0, 1.0, 3.0)]:
        for s in (-1, 1):
            a.add(lathe([(0, 0), (.2, 0), (.19, .07), (.11, .13), (0, .15)], 10), "Bronze", CUD, T((x, y, s * .36), (90 * s, 0, 0)), sharp=60, grad=0)
    for s in (-1, 1):                                                                             # a porthole in the corner
        m = T((3.42, 10.42, s * .24), (90 * s, 0, 0))
        a.add(lathe([(0, 0), (.74, 0), (.74, .07), (0, .1)], 28), "Plain", lambda co, n: mixc("#1B8FA0", "#9BEFE8", (co.y - 9.7) / 1.4), m, grad=0)
        a.add(lathe([(.98, 0), (.98, .12), (.9, .17), (.76, .17), (.68, .1), (.68, 0), (.98, 0)], 32), "Bronze", CUL, m, sharp=50)
        for k in range(6):
            a.add(lathe([(0, 0), (.08, 0), (.07, .05), (0, .07)], 7), "Bronze", CUD, m @ T(r=(0, 60 * k, 0)) @ T((.84, .16, 0)), sharp=60, grad=0)


B = {"K7_PeelBase": peelbase, "K7_Petal": petal, "K7_GeyserRim": geyserrim, "K7_GeyserColumn": geysercolumn, "K7_GeyserCrown": geysercrown, "K7_GeyserSplash": geysersplash,
     "T7_Marble": marble, "T7_Shrimp": shrimp, "T7_Coconut": coconut, "T7_StarBit": starbit, "E7_Puff": puff, "E7_PuffBig": puffbig, "E7_Alarm": alarm, "E7_Chestnut": chestnut, "E7_Comet": comet,
     "K7_ChunkA": chunk((8, 7, 5), 3), "K7_ChunkB": chunk((8.4, 6.6, 5.2), 11), "K7_ChunkC": chunk((7.4, 7.2, 4.8), 23), "K7_StencilBoom": stencilboom,
     "K7_CutPaper": cutpaper, "K7_CutBark": cutbark, "K7_CutBrass": cutbrass}

if __name__ == "__main__":
    kit.sheet, kit.Asset = sheet, Toy
    pack("W7_Core", B, cols=4 if ONLY else 8)
    if not ONLY or "K7_Petal" in ONLY:
        low, high = ((11, 9, -27), (0, 6, 0), 42), ((9, 27, -26), (0, 1, 0), 50)
        stage(os.path.join(SHOTS, "W7_Peelway.png"), [(bud(0), *low), (bud(0), (6, 24, -18), (0, 6, 0), 42), (bud(118), *high), (bud(118), (9, 7, -30), (0, 2, 0), 50), (bud(98), *high), (bud(98), (9, 7, -30), (0, 2, 0), 50)], None, (640, 640), True)

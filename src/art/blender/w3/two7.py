"""W7_Two: the 2D stages (bark of a giant tree, the star chart) and two fruit planets. Helpers come from core7.py / core6.py.
Everything cast in metal is rose brass: yellow is for bananas."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from core7 import *
import kit

MET, METL, METD = "#C98A58", "#EDBE92", "#7A4A30"
BKL, BKD, MOSS, MOSSL = "#B58A62", "#523728", "#4C8A38", "#A9D654"
PALE = "#FFF1C9"
key = lambda c: (round(c[0], 2), round(c[1], 2), round(c[2], 2))


def patch(S, R, seed=0, h=.07, n=10, wob=.12):
    """Small blot lying on a surface. S(x, y, h) -> point, x and y in studs along the skin."""
    ring = lambda k, z: [S(R * k * cos(t) * (1 + wob * sin(2 * t + seed) + wob / 2 * sin(3 * t)), R * k * sin(t) * (1 + wob * sin(2 * t + seed) + wob / 2 * sin(3 * t)), z) for t in [2 * pi * i / n for i in range(n)]]
    return loft([ring(.6, -.12), ring(1, -.02), ring(.72, h)])


def bend(R):
    """Wraps the x axis round a tree of radius R whose axis stands at z = +R; -z stays outside."""
    return lambda c: V(((R - c.z) * sin(c.x / R), c.y, R - (R - c.z) * cos(c.x / R)))


def unbend(R):
    return lambda c: V((math.atan2(c.x, R - c.z) * R, c.y, R - math.hypot(c.x, R - c.z)))


# ------------------------------------------------------------------ the banana planet
SLIT0 = rad(26)                                                                                   # where the peel has opened: from the top toward -z
banr = lambda a: 5.5 + 5.5 * cos(pi / 2 * min(1, abs(a) / 62) ** 1.6)                            # a in degrees
edge5 = lambda q: math.exp(-(((q % (2 * pi / 5)) - pi / 5) / .2) ** 2)
banp = lambda a: V((52 * sin(rad(a)), 52 * cos(rad(a)) - 52, 0))


def slit(a):
    t = (a + 31) / 60
    return 2.7 * sin(pi * t) ** .75 if 0 < t < 1 else 0


def section(P, hd, r, q, h):
    f = q + SLIT0
    return P + (V((sin(hd), cos(hd), 0)) * cos(f) + V((0, 0, -1)) * sin(f)) * (r + h)


def m7banana(a):
    """Runs along the arc; a fifth ridge lies opposite the slit. Nominal radius banr(a), skin -.09 .. +.25 off it."""
    air(a, 5, .3)
    S = [(banp(t), rad(t), banr(t), t) for t in [-62 + 124 * i / 66 for i in range(67)]]
    ends = ((1, curve((0, 0), (4, 5), (9, 2), (14.6, -12)), curve((0, 5.5), (2, 4.95), (4.4, 3.85), (6.6, 2.9), (9.4, 2.4), (12, 2.5), (13.6, 2.95), (14.3, 2.95), (14.6, 2.6)),
             (1, 2, 3, 4, 5, 6, 7, 8, 9, 10.2, 11.4, 12.6, 13.6, 14.3, 14.6)),
            (-1, curve((0, 0), (4, 5), (9, 9)), curve((0, 5.5), (2, 4.95), (3.8, 4.1), (5.2, 3.0), (6.2, 2.1), (6.9, 1.75), (8.0, 1.7), (8.7, 1.45), (9, .9)), (1, 2, 3, 3.9, 4.7, 5.4, 6, 6.5, 7, 8, 8.6, 9)))
    for sg, hd, rr_, steps in ends:
        p, s0, out = S[-1 if sg > 0 else 0][0], 0, []
        for s in steps:
            m = rad(sg * (62 + hd((s + s0) / 2)))
            p, s0 = p + V((cos(m), -sin(m), 0)) * sg * (s - s0), s
            out.append((p, rad(sg * (62 + hd(s))), rr_(s), sg * (100 + s)))
        S = S + out if sg > 0 else out[::-1] + S
    LIP = ((.35, -.6), (.05, -.2), (-.1, .22), (.06, .5), (.45, .62), (1.0, .46), (1.75, .16))     # the edge of the peel: studs from the slit, height
    tag, rings = {}, []
    for P, hd, r, pl in S:
        w = slit(pl) if abs(pl) < 63 else 0
        o, am = min(1, w / 1.2), min(1, r / 8)
        wr, wl = w * (1 + .1 * sin(pl * .45)), w * (1 + .1 * sin(pl * .38 + 2))
        row = [((wl if j < 2 else wr) * (j - 2) / 2.5 / r, (-.62 + .34 * (1 - ((j - 2) / 2.5) ** 2)) * o - .09 * am * (1 - o), "flesh") for j in range(5)]
        row += [((wr + s * o) / r, h * o - .09 * am * (1 - o), "lip%d" % k) for k, (s, h) in enumerate(LIP)]
        q0, q1 = (wr + 2.6 * o) / r, 2 * pi - (wl + 2.6 * o) / r
        row += [(q, am * (.34 * edge5(q) - .09) * (1 if o == 0 else clamp(min(q - q0, q1 - q) * r / 1.5)), "skin") for q in [q0 + (q1 - q0) * k / 46 for k in range(47)]]
        row += [(2 * pi - (wl + s * o) / r, h * o - .09 * am * (1 - o), "lip%d" % k) for k, (s, h) in reversed(list(enumerate(LIP)))]
        ring = []
        for q, h, kind in row:
            p = section(P, hd, r, q, h)
            tag.setdefault(key(p), (kind if o > 0 else "skin", pl, q))
            ring.append(p)
        rings.append(ring)
    bm = loft(rings)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=2e-3)                                    # where the slit is shut its columns coincide
    def col(co, n):
        kind, pl, q = tag.get(key(co), ("cut" if co.x > 0 else "skin", 200 if co.x > 0 else -109, 0))
        s = abs(pl) - 100
        if kind in ("flesh", "lip0", "lip1"):
            return (.8 if kind == "lip0" else 1) * mixc("#FFF6DA", "#F6DFA4", .5 + .9 * noise.noise(V((co.x * .1, q * 22, 0))))
        if kind == "cut" or pl > 114.2:
            return rgb("#E6C08A")
        c = mixc("#FFD829", "#F3A117", .06 + .42 * clamp(.45 - n.y) + .26 * edge5(q) + .3 * abs(min(pl, 62) / 62) ** 4 + .16 * noise.noise(co * .09))
        if kind == "lip2":
            return rgb("#FFEFB0")
        if kind in ("lip3", "lip4"):
            return rgb("#FFE04A")
        wav = .55 * sin(q * 5) + .35 * sin(q * 13 + 1)
        if pl > 50:
            g = clamp((pl - 50) / 12) * .55 if s < 0 else .55 + .3 * clamp(s / 4)
            c = c + (rgb("#B9C53A") - c) * g
            return c + (rgb("#6E4423") * (1 + .12 * sin(q * 9)) - c) * clamp((s + wav - 5.2) / 2.2)
        c = c + (rgb("#9C5E1C") - c) * clamp((s + wav - 3.6) / 1.4)
        return c + (rgb("#3F2614") - c) * clamp((s + .5 * wav - 5.0) / .8)
    assert all(len(e.link_faces) == 2 for e in bm.edges)
    a.add(bm, "Plain", lambda co, n: col(co, n) * (.93 + .07 * n.y), sharp=65, grad=0, glow=True)        # glow: no AO, freckles would smudge it
    rng = random.Random(12)
    def blot(a0, q0, R, c, seed):
        r = banr(a0)
        def on(x, y, h):
            a1, q1 = a0 + math.degrees(x / (52 + r * cos(q0 + SLIT0))), q0 + y / r
            return section(banp(a1), rad(a1), banr(a1), q1, min(1, banr(a1) / 8) * (.34 * edge5(q1) - .09) + h + .05)
        a.add(patch(on, R, seed, .07, 9), "Plain", c, sharp=70, grad=0)
    n = 0
    while n < 64:                                                                                 # freckles: a few big ones, each with company
        a0, q0 = rng.uniform(-57, 55), rng.uniform(0, 2 * pi)
        for k in range(rng.choice((1, 2, 3, 4))):
            a1, q1, R = a0 + rng.uniform(-4, 4) * (k > 0), (q0 + rng.uniform(-.3, .3) * (k > 0)) % (2 * pi), rng.uniform(.6, .95) if k == 0 else rng.uniform(.26, .48)
            if min(q1, 2 * pi - q1) * banr(a1) < slit(a1) + 3.2 + R and -38 < a1 < 36:
                continue
            blot(a1, q1, R, "#8E5219" if R > .3 else "#B2701E", n)
            n += 1
    for k, (q, r) in enumerate(((-.45, .13), (.1, .17), (.55, .12))):                              # strings of the peel on the fruit
        A = [-24 + 46 * i / 22 for i in range(23)]
        a.add(tube([section(banp(t), rad(t), banr(t), (q + .12 * sin(t * .3 + k * 2)) * slit(t) / banr(t), -.3 - .2 * q * q) for t in A], [.03, r, r, r, .03], 5), "Plain", "#FFFBEA" if k == 1 else "#EBCB85", sharp=80, grad=0)
    print("[asset] banana radii", {t: round(banr(t), 3) for t in (-62, -40, -20, 0, 20, 40, 62)})


# ------------------------------------------------------------------ the apple planet and who lives in it
def appler(d):
    """Distance of the skin from the centre along d: within 1.2 of 21, but for the dimple."""
    t, az = math.acos(max(-1, min(1, d.y))), math.atan2(d.z, d.x)
    r = 21 + .7 * math.exp(-((t - .62) / .4) ** 2) - .85 * math.exp(-(21 * sin(t) / 7) ** 2) * (d.y < 0) - .22 * clamp((t - 1.7) / 1.1) * (2 - clamp((t - 1.7) / 1.1))
    p = 21 * sin(t)
    return r - (3.7 * (.5 + .5 * cos(pi * p / 5)) ** .8 if d.y > 0 and p < 5 else 0)


def m7apple(a):
    """Worm hole along x, radius 4.6. The skin is gridded round x, finer at the top where the dimple is."""
    air(a, 5, .42)
    N, M = 84, 44
    F = [2 * pi * k / N - .5 * sin(2 * pi * k / N) for k in range(N)]
    tag = {}
    def put(p, t):
        tag.setdefault(key(p), t)
        return p
    def surf(al, f):
        d = V((cos(al), sin(al) * cos(f), sin(al) * sin(f)))
        return d * appler(d)
    def bite(f, s):
        return 6.0 + 1.25 * abs(sin(4.5 * f + s)) ** .6 + .35 * sin(2 * f + 2 * s)
    def lip(s):                                                                                   # from the tunnel out to the skin
        rows = []
        for j in range(7):
            row = []
            for f in F:
                b = bite(f, s)
                rho, deep = ((4.6, 2.6), (4.72, 1.6), (5.08, .98), (5.1 + (b - 5.1) * .55, .74), (b - .16, .62), (b - .02, .3), (b + .1, 0))[j]
                x = surf(math.asin(rho / 21), f).x if j == 6 else math.sqrt(21 ** 2 - rho ** 2) - deep
                row.append(put(V((s * x, rho * cos(f), rho * sin(f))), "flesh" if j < 5 else "edge"))
            rows.append(row)
        return rows
    ends = [(math.asin((bite(f, 1) + .1) / 21), math.asin((bite(f, -1) + .1) / 21)) for f in F]
    skin = []
    for i in range(1, M):
        v = i / M + .42 / (2 * pi) * sin(2 * pi * i / M)
        skin.append([put(surf(a0 + (pi - a1 - a0) * v, f), "skin") for f, (a0, a1) in zip(F, ends)])
    tun = [[put(V((x, r * cos(f), r * sin(f))), "tunnel") for f in F for r in [4.62 + .2 * (1 + sin(x * 1.1)) + .12 * (1 + sin(3 * f + x * .5))]] for x in [-16 + 32 * k / 13 for k in range(14)]]
    bm = loft(lip(1) + skin + lip(-1)[::-1] + tun, closed=True)
    def col(co, n):
        k, p = tag.get(key(co), "skin"), math.hypot(co.y, co.z)
        if k == "tunnel" or k == "flesh" and p < 4.65:
            return mixc("#6E3C1E", "#D9A066", clamp((abs(co.x) - 11) / 7) * .9)
        if k == "flesh":
            return mixc("#F3D9A4", "#FFF7DF", (p - 4.6) / 1.4)
        d = co.normalized()
        t, az = math.acos(d.y), math.atan2(d.z, d.x)
        s = noise.noise(V((cos(az) * 3.4, sin(az) * 3.4, t * .5)))                                     # streaks that run down from the stalk
        c = mixc("#B5121F", "#F2432F", .52 + .34 * d.y + .5 * s)
        c = c + (rgb("#FF8A5C") - c) * clamp(s * 1.6 - .25) * clamp((2.0 - t) / 1.2) * .7
        p = math.hypot(co.x, co.z)
        return c + (mixc("#7E9A36", "#C7D873", (p - 1) / 4) - c) * clamp((6.4 - p + 3 * s) / 2.6) * (d.y > 0)
    a.add(bm, "Plain", col, sharp=60, grad=0)
    worst = max(abs(v.co.length - 21) for v in bm.verts if math.hypot(v.co.x, v.co.z) > 5.1 and math.hypot(v.co.y, v.co.z) > 7.8)
    assert worst < 1.2, worst
    i = 0
    for d in sow(52):                                                                             # pale pores
        if d.y > .9 or math.hypot(d.y, d.z) < .42 or d.y < -.93:
            continue
        i += 1
        e1 = d.cross(V((0, 1, 0))).normalized()
        e2 = e1.cross(d)
        def on(x, y, h):
            e = (d + e1 * (x / 21) + e2 * (y / 21)).normalized()
            return e * (appler(e) + h)
        a.add(patch(on, (.3, .42, .36)[i % 3], 0, .04, 8, 0), "Plain", "#FF8468", sharp=80, grad=0)
    P = spline([(0, 16.6, 0), (.1, 19.4, 0), (.7, 22.2, -.2), (2.0, 24.8, -.5)], 14)
    a.add(tube(P, [1.15, .8, .72, .8, 1.25], 12), "Wood", lambda co, n: rgb("#C79A62") if n.dot(V((.5, .85, -.1))) > .9 and co.y > 24 else mixc("#5E3A1E", "#9A6636", (co.y - 17) / 8) * (1 + .08 * sin(8 * math.atan2(co.z, co.x))), sharp=60, grad=0)
    L = spline([(.5, 21.2, -.1), (3.0, 23.6, -1.0), (6.4, 24.2, -2.2), (9.6, 22.6, -3.4)], 18)
    a.add(blade(L, [.16, 1.5, 2.5, 2.3, 1.3, .05], [.16, .26, .24, .08], (.25, .25, 1), -.16, .07, 16), "Leaf", lambda co, n: mixc("#3C8F36", "#9FD94F", (co.x - .5) / 9 + .25 * n.y), sharp=70, grad=0)
    for k in range(5):                                                                            # what is left of the blossom, underneath
        t = 2 * pi * k / 5
        a.add(ell((1.1 * cos(t), -19.95, 1.1 * sin(t)), (1.0, .22, .42), (0, -math.degrees(t), 0), 2), "Leaf", "#6B5A2C", sharp=80, grad=0)


def front(c, r, x, y, o=0.0):
    """Point on the -z side of the ellipsoid (c, r)."""
    return V((x, y, c[2] - r[2] * math.sqrt(max(0, 1 - ((x - c[0]) / r[0]) ** 2 - ((y - c[1]) / r[1]) ** 2)) - o))


def m7worm(a):
    """Chin up, one eyebrow up, hat on one side."""
    air(a, 1.8, .42)
    n = 58
    P = spline([(0, -1.9, 0), (0, 0, 0), (.62, 2.0, .12), (.2, 4.2, .25), (0, 6.2, 0)], n)
    ph = lambda i: (i / (n - 1) * 6.4) % 1
    R = [1.72 * (.84 + .2 * sin(pi * ph(i)) ** .55) * (1 - .06 * i / n) for i in range(n)]
    def col(co, nn):
        i = min(range(n), key=lambda i: (P[i] - co).length_squared)
        c = mixc("#5FA62F", "#A8DE4E", .25 + .75 * sin(pi * ph(i)) ** .6)
        b = clamp((-nn.z - .52) / .12)
        return c + (mixc("#DDEBA0", "#FBFFD9", sin(pi * ph(i))) - c) * b
    a.add(tube(P, R, 26), "Plain", col, sharp=85, grad=0)
    C, S = V((0, 7.05, -.25)), V((2.42, 2.12, 2.1))
    a.add(warp(orb(40, 24), lambda c: V((C.x + S.x * c.x * (1 - .08 * c.y), C.y + S.y * c.y, C.z + S.z * c.z))), "Plain", lambda co, nn: mixc("#79BF38", "#BDEB62", .5 + .5 * nn.y), sharp=85, grad=0)
    for s in (-1, 1):
        eyeball(a, (s * .86, 7.62, -1.86), .84, (4, s * -10, 0), (-.28, .02), 29, None, "#8FD045", .1 if s > 0 else .34, s * 5, .72)
        a.add(ell(front(C, S, s * 1.62, 6.35) + V((0, 0, .12)), (.5, .34, .2), (0, s * -42, 0), 2), "Plain", "#FF8C8C", sharp=80, grad=0)
    for b in (((-1.75, 8.35), (-1.1, 8.72), (-.35, 8.5)), ((.35, 8.75), (1.05, 9.15), (1.7, 8.8))):
        a.add(tube(spline([front(C, S, x, min(y, 8.75), .42) + V((0, max(0, y - 8.75), 0)) for x, y in b], 9), [.06, .19, .2, .07], 9), "Plain", "#3E6B22", sharp=80, grad=0)
    M = [(x, 6.02 + .2 * x + .42 * x * x) for x in [-.8 + 1.85 * k / 18 for k in range(19)]]          # smirk, up on one side
    a.add(tube([front(C, S, x, y, .02) for x, y in M], [.03, .1, .11, .11, .04], 7), "Plain", "#3B2A18", sharp=80, grad=0)
    a.add(ell(front(C, S, 1.14, 6.82), (.13, .22, .1), (0, 0, 20), 2), "Plain", "#3B2A18", sharp=80, grad=0)
    a.add(box((.42, .36, .16), .06), "Plain", WHITE, T(front(C, S, .1, 5.86, .03), (12, 0, 4)), grad=0)
    H = T((.62, 8.78, .1), (6, 0, -15))
    a.add(lathe([(0, 0), (1.5, 0), (1.62, .1), (1.5, .22), (1.0, .24), (.93, .6), (.96, 1.6), (1.04, 1.96), (.95, 2.08), (0, 2.08)], 32), "Plain", lambda co, nn: mixc("#2A1D40", "#5A438A", .5 + .5 * nn.y), H, sharp=45, grad=.1)
    a.add(lathe([(.95, .25), (1.06, .25), (1.04, .72), (.94, .72), (.95, .25)], 32), "Plain", "#E5453C", H, sharp=50, grad=0)


# ------------------------------------------------------------------ bark
def barkc(k, co):
    """k 0 in a furrow .. 1 on a ridge."""
    return mixc(BKD, BKL, .08 + .8 * k + .3 * noise.noise(co * .45))


def furrow(p):
    return 1 - abs(noise.noise(p) + .5 * noise.noise(p * 2.1)) * 2.4                              # ridged noise: 1 = the line itself


mossc = lambda co, n: mixc(MOSS, MOSSL, .4 + .5 * n.y + .3 * noise.noise(co * 1.1))


def shroom(a, p, d, r, h, c):
    """Tiny toadstool with spots."""
    m = Matrix.Translation(p) @ aim(d)
    inv = m.inverted()
    a.add(tube([(0, -.25, 0), (0, h * .5, 0), (0, h, 0)], [r * .42, r * .3, r * .32], 9), "Plain", "#FFF1D8", m, sharp=80, grad=0)
    a.add(lathe([(0, h + r * .72), (r * .42, h + r * .64), (r * .8, h + r * .36), (r, h + r * .02), (r * .93, h - r * .14), (r * .6, h - r * .06), (0, h)], 16), "Plain", lambda co, n: rgb("#FFE7C6") if (inv.to_3x3() @ n).y < -.2 else rgb(c), m, sharp=60, grad=.1)
    for t, k in ((.6, .5), (2.9, .45), (4.6, .62)):
        q = V((sin(k) * cos(t), cos(k), sin(k) * sin(t)))
        a.add(orb(8, 4), "Plain", "#FFF6E6", m @ T(V((q.x * r, h + q.y * r * .74, q.z * r))) @ aim(q) @ scl(r * .2, r * .07, r * .2), sharp=80, grad=0)


TREE = 15                                                                                         # the ledges curve round an axis this far behind their origin


def ledge(W, seed):
    """Top flat at y 0. Built straight, then wrapped round the trunk."""
    def f(a):
        air(a, 2.4, .5)
        rng, H = random.Random(seed), W / 2
        full = lambda u: (1 - min(.9999, abs(u)) ** 5) ** .45
        edge = lambda x: 3.5 - 6.55 * full(x / H)
        rings = []
        for i in range(25):
            u = -cos(pi * i / 24) * .995
            e = full(u)
            z0 = 3.5 - 6.55 * e
            rings.append([V((u * H, y * e, z0 + (3.5 - z0) * z)) for z, y in ((1, -.07), (.6, -.07), (.2, -.07), (.03, -.2), (0, -.5), (.05, -.85), (.2, -1.15), (.45, -1.6), (.75, -2.4), (1, -3.5))])
        Q = [loft(rings),                                                                         # the slab and three roots that carry it
             tube(spline([(-H * .97, -2.6, 3.0), (-H * .84, -1.5, .4), (-H * .52, -.85, edge(-H * .52) + .35), (0, -.72, edge(0) + .3), (H * .5, -.8, edge(H * .5) + .35), (H * .84, -1.3, .6), (H * .95, -2.4, 3.0)], 40), [.5, .72, .8, .68, .82, .7, .5], 12),
             tube(spline([(-H * .66, -1.1, -2.2), (-H * .28, -1.75, -2.3), (H * .1, -2.35, -1.3), (H * .4, -3.0, .7), (H * .5, -3.5, 3)], 30), [.4, .7, .74, .66, .5], 12),
             tube(spline([(H * .62, -1.0, -2.3), (H * .3, -1.75, -1.9), (-H * .2, -2.6, -.3), (-H * .45, -3.45, 2.6)], 30), [.36, .58, .62, .5], 12)]
        bm = blend(Q, .12, 2)
        bm.normal_update()
        K = lambda co: furrow(V((co.x * .2 + seed, co.y * 1.5, co.z * 1.5)))
        for v in bm.verts:
            c = v.co + v.normal * (.05 - .17 * clamp(K(v.co) - .4) / .6)
            v.co = V((c.x, max(-4, min(-.06, c.y)), min(3.5, c.z)))
        on, off = bend(TREE), unbend(TREE)
        a.add(warp(thin(bm, int(W * 420)), on), "Wood", lambda co, n: barkc(1 - clamp(K(off(co)) - .3) / .5, co), sharp=70, grad=0)
        def walk(co, n):                                                                          # worn smooth where everybody goes, growth rings in it
            c = off(co)
            r = c.z - .25 * math.cos(c.x * 2 / H) + .35 * noise.noise(V((c.x * .25, c.z * .5, seed)))
            w = mixc("#A87A55", "#D2A97E", .55 + .45 * sin(r * 5.2))
            return w + (rgb(MOSS) - w) * clamp((-1.5 - c.z) / .9) * .85
        nx, nz = int(W * 2.6), 22
        top = [[V((u * H, y, z0 + (3.5 - z0) * j / nz)) for j in range(nz + 1) for z0 in [3.5 - 6.35 * full(u)]] for u in [sin(pi / 2 * (2 * i / nx - 1)) * .985 for i in range(nx + 1)] for y in [0]]
        a.add(warp(loft([r + [V((p.x, -.16, p.z)) for p in r[::-1]] for r in top]), on), "Wood", walk, sharp=50, grad=0)
        M, n = [], int(W * 1.9)
        for k in range(n):                                                                        # moss over the lip, dripping
            x = H * .9 * (2 * (k + .5) / n - 1) + rng.uniform(-.1, .1)
            z = edge(x) + .12
            M.append(ell((x, -.14, z + .25), (.52, rng.uniform(.26, .34), rng.uniform(.5, .95)), sub=2))
            if rng.random() < .55:
                l = rng.uniform(.5, 1.7)
                M += [ell((x, -.2 - l * t, z - .02 + .12 * t), (.36 * (1 - .35 * t), .34, .26), sub=2) for t in (0, .33, .67, 1)]
        a.add(warp(melt(M, .11, 2, int(W * 210)), lambda c: on(V((c.x, min(c.y, .12), c.z)))), "Leaf", mossc, sharp=75, grad=0)
        S = ((-.62, .42, .5, "#E8693F"), (-.5, .3, .34, "#B98BE0"), (-.71, .26, .3, "#E8693F"), (.28, .34, .42, "#D9473F"), (.38, .25, .28, "#E8693F"), (.74, .3, .4, "#B98BE0"))
        for x, r, h, c in S if W > 8 else S[1:5]:
            shroom(a, on(V((x * H, -.02, edge(x * H) + .12))), (.25 * x, 1, -.55), r, h, c)
    return f


def knot(a):
    """Back at z +1, frame to z -1."""
    air(a, 1.5, .42)
    C, n = V((0, 4.5, 0)), 72
    Q = [2 * pi * k / n for k in range(n)]
    def ring(k, z, i):
        out = []
        for t in Q:
            w = 1 + .035 * noise.noise(V((cos(t) * 1.6, sin(t) * 1.6, i * .9))) * clamp((k - .5) * 6) + .025 * clamp((k - .6) * 3) * sin(7 * t + i * 2)
            out.append(C + V((4 * k * w * cos(t), 4.5 * k * w * sin(t), z)))
        return out
    prof = ((.96, 1.0), (1.0, .7), (1.0, .2), (.965, -.12), (.92, -.2), (.885, .05), (.86, -.22), (.81, -.52), (.765, -.5), (.735, -.22), (.715, -.45), (.67, -.72), (.6, -.72), (.55, -.5), (.52, -.3), (.52, .9))
    def col(co, nn):
        k = math.hypot(co.x / 4, (co.y - 4.5) / 4.5)
        g = .5 + .5 * sin(26 * math.atan2(co.y - 4.5, co.x) + 5 * noise.noise(co))
        return barkc(.55 + .25 * g - .6 * (clamp((co.z + .16) / .3) if k < .95 else 0), co)
    a.add(loft([ring(k, z, i) for i, (k, z) in enumerate(prof)]), "Wood", col, sharp=60, grad=0)
    room = lambda co, nn: mixc("#FFC98C", "#A44A1C", math.hypot(co.x / 1.5, (co.y - 4.75) / 1.75) - .12) * (1 - .5 * clamp((.25 - co.z) / .5))        # lit by the lamp
    a.add(loft([ring(.5, .95, 0), ring(.54, .9, 0), ring(.54, -.3, 0)] + [ring(k, z, 0) for k, z in ((.5, -.25), (.49, 0), (.48, .25), (.46, .45), (.42, .6), (.36, .68), (.28, .72), (.2, .74), (.1, .75))]), "Wood", room, sharp=60, grad=0, glow=True)
    P = [C + V((4 * .565 * cos(t), 4.5 * .565 * sin(t), -.62)) for t in [2 * pi * k / 64 for k in range(64)]]        # the carved frame
    a.add(tube(P, .36, 12, closed=True), "Wood", lambda co, nn: mixc("#B97B45", "#EDBE86", .5 - .5 * nn.z + .2 * noise.noise(co * 2)), sharp=80, grad=0)
    for k in range(26):
        t = 2 * pi * k / 26
        a.add(box((.12, .5, .1), 0), "Wood", "#6B3F22", T(C + V((4 * .565 * cos(t), 4.5 * .565 * sin(t), -.965)), (0, 0, math.degrees(t) - 90 + 32 * (1 if k % 2 else -1))), grad=0)
    a.add(tube([(0, 6.75, -.1), (0, 5.4, -.1)], .05, 6), "Plain", "#3A2418", sharp=80, grad=0)         # the lamp
    a.add(lathe([(0, .62), (.16, .6), (.2, .44), (.52, .3), (.56, .16), (0, .16)], 18), "Bronze", METD, T((0, 5.0, -.1)), sharp=50)
    a.add(orb(18, 10), "Glow", "#FFB35C", T((0, 4.72, -.1)) @ scl(.46, .52, .42), sharp=85, glow=True)
    a.add(lathe([(0, -.1), (.3, -.1), (.34, .02), (0, .06)], 16), "Bronze", METD, T((0, 4.2, -.1)), sharp=50)
    rng = random.Random(2)
    M = [ell(C + V((4 * .93 * cos(t), 4.5 * .9 * sin(t), rng.uniform(-.3, .1))), (rng.uniform(.4, .6), rng.uniform(.28, .4), .42), (0, 0, math.degrees(t) - 90), 2) for t in [rad(52 + 78 * k / 10) for k in range(11)]]
    for x, l in ((-1.2, 1.0), (.3, .7), (1.3, 1.3)):
        M += [ell((x, 8.35 - l * t, -.42 - .16 * t), (.3 * (1 - .3 * t), .32, .22), sub=2) for t in (0, .5, 1)]
    a.add(warp(melt(M, .1, 2, 1400), lambda c: V((c.x, min(9, c.y), min(1, c.z)))), "Leaf", mossc, sharp=75, grad=0)
    for x, y, r, h, c in ((-2.5, 1.35, .42, .5, "#E8693F"), (-2.0, .95, .3, .34, "#E8693F"), (-3.0, 1.9, .26, .3, "#B98BE0")):
        shroom(a, (x, y, -.35), (-.15, 1, -.7), r, h, c)
    fit(a, (8, 9, 2), True)


# ------------------------------------------------------------------ line drawings
def glyphs():
    """Strokes (points, closed) in emblem space: monkey, banana, spiral, moon, inside 25 x 8."""
    ring = lambda x, y, rx, ry, q0=0, q1=360: [(x + rx * cos(rad(q0 + (q1 - q0) * k / 24)), y + ry * sin(rad(q0 + (q1 - q0) * k / 24))) for k in range(25 if q1 - q0 < 360 else 24)]
    soft = lambda P, cl=False: [(p.x, p.y) for p in spline([(u, v, 0) for u, v in (P + P[:1] if cl else P)], 8 * len(P))][:-1 if cl else None]
    monkey = [(ring(.1, 2.3, 1.8, 1.72), True), (ring(-2.15, 2.5, .72, .72, 58, 300), False), (ring(2.35, 2.5, .72, .72, -120, 122), False)]
    monkey += [(soft(P), False) for P in ([(-.75, 4.2), (-.95, 4.6), (-1.35, 4.85)], [(.1, 4.25), (.12, 4.7), (-.1, 5.1)], [(.95, 4.15), (1.2, 4.5), (1.15, 4.95)], [(-.75, 2.65), (-.1, 2.65)], [(.65, 2.7), (1.3, 2.7)], [(-.25, 1.4), (.45, 1.3), (1.1, 1.5)],
               [(.75, .05), (1.9, .15), (3.0, 1.0), (3.6, 2.0)], [(-1.05, -.1), (-2.2, -.1), (-2.75, .9)], [(.3, -1.3), (1.5, -1.6), (1.9, -3.1), (3.0, -2.8)], [(-1.35, -2.0), (-1.9, -3.15), (-3.3, -3.0), (-3.75, -2.1)], [(-1.6, -1.15), (-3.1, -1.2), (-4.5, -.5), (-4.85, .9), (-4.1, 1.7)])]
    monkey.append((soft([(-.75, .15), (.6, .15), (.45, -1.2), (-.3, -2.2), (-1.5, -2.0), (-1.5, -.9)], True), True))
    arc = lambda r, q0, q1: [(.05 + r * cos(rad(q)), .78 + r * sin(rad(q))) for q in range(q0, q1, 10)]
    ban = [(outline(melt2(.1, line(arc(1.4, 194, 345), [.12, .42, .6, .66, .66, .58, .42, .24]), line([(1.4, .5), (1.62, 1.12)], [.18, .22])), 2.2, .05, .02)[0], True), (arc(1.3, 222, 320), False)]
    moon = [(outline(cut(circ(0, 0, 2.95), circ(1.5, .55, 2.45)), 3.2, .07, .02)[0], True), (soft([(-2.2, .3), (-1.8, .0), (-1.4, .3)]), False), (outline(at(star2(1.0, .5, .12), 1.25, .75, rot=12), 3.2, .05, .015)[0], True)]
    spiral = [([((.2 + .98 * t / 2 / pi) * cos(t), (.2 + .98 * t / 2 / pi) * sin(t)) for t in [5.1 * pi * k / 60 for k in range(61)]], False)]
    return [([(x + k * u, y + k * v) for u, v in P], cl) for G, x, y, k in ((monkey, -8.3, -.6, .78), (ban, -1.35, .2, 1.72), (spiral, 4.75, .05, .88), (moon, 10.05, 0, .95)) for P, cl in G]


def strip(P, closed, w, z, h, on):
    """Half-round bead along the stroke P, w either side, standing h out of depth z."""
    P = [V((u, v, 0)) for u, v in P]
    L = [0]
    for p, q in zip(P, P[1:] + P[:1]):
        L.append(L[-1] + (q - p).length)
    n = max(5, int((L[-1] if closed else L[-2]) / .34))
    def pos(s):
        i = min(len(P) - 1, int(np.searchsorted(L, s, "right")) - 1)
        return P[i].lerp(P[(i + 1) % len(P)], (s - L[i]) / max(L[i + 1] - L[i], 1e-6))
    Q = [(pos(L[-1] * k / n), 1) for k in range(n)] if closed else [(pos(L[-2] * k / n), 1) for k in range(n + 1)]
    if not closed:
        tip = lambda a_, b_: (a_ + (a_ - b_).normalized() * w * .72, .62)                            # round ends
        Q = [tip(Q[0][0], Q[1][0])] + Q + [tip(Q[-1][0], Q[-2][0])]
    rings = []
    for i, (p, k) in enumerate(Q):
        a_, b_ = (Q[i - 1][0], Q[(i + 1) % len(Q)][0]) if closed else (Q[max(i - 1, 0)][0], Q[min(i + 1, len(Q) - 1)][0])
        t = (b_ - a_).normalized()
        rings.append([on(V((-(p.x - t.y * x * w * k), p.y + t.x * x * w * k, z - y * h))) for x, y in ((-1, -.3), (-.85, .6), (-.4, 1), (.4, 1), (.85, .6), (1, -.3))])
    return loft(rings, closed)


def carving(a):
    """Wrapped round radius 13.6: the worn field lies .3 proud of it, the light .44."""
    air(a, 1.2, .4)
    on, off = bend(13.6), unbend(13.6)
    def field(i):                                                                                 # worn wood, ragged where it runs out into the bark
        u = -1 + 2 * i / 52
        end = lambda y: u * (12.75 + .22 * sin(y * 1.7 + (2 if u > 0 else -2)) + .1 * sin(y * 4.3))
        return [on(V((end(y), y, z))) for y, z in [(-4 + 8 * k / 13, -.3) for k in range(14)] + [(4, .5), (-4, .5)]]
    def wood(co, n):
        p = off(co)
        return mixc("#8A5F41", "#C69A6E", .45 + .9 * noise.noise(V((p.x * .9, p.y * .12, 2))) + .25 * noise.noise(V((p.x * 3.2, p.y * .35, 7)))) * (1 - .22 * clamp((abs(p.x) - 11) / 2))
    a.add(loft([field(i) for i in range(53)]), "Wood", wood, sharp=50, grad=0)
    for P, closed in glyphs():
        a.add(strip(P, closed, .34, -.3, .03, on), "Wood", "#3E281B", sharp=80, grad=0)
        a.add(strip(P, closed, .175, -.31, .13, on), "Glow", "#B4F7B8", sharp=80, glow=True)
    rng = random.Random(9)
    for s in (-1, 1):                                                                             # rolls of bark above and below
        P = [(-12.9 + 25.8 * k / 44, s * (4.08 + .1 * noise.noise(V((k * .4, s, 0)))), -.12 + .08 * noise.noise(V((k * .5, s * 3, 4)))) for k in range(45)]
        bm = tube(P, [.3, .42, .4, .44, .4, .42, .3], 12, wob=lambda t, q: 1 + .1 * sin(3 * q + 30 * t))
        a.add(warp(bm, lambda c: on(V((c.x, max(-4.5, min(4.5, c.y)), c.z)))), "Wood", lambda co, n: barkc(.4 + .4 * noise.noise(V((off(co).x * .5, co.y * 4, 0))), co), sharp=70, grad=0)
        for k in range(26):                                                                       # old notches
            x = -12 + 24 * k / 25 + rng.uniform(-.06, .06)
            a.add(box((.14, .46, .14), 0), "Wood", "#3E281B", Matrix.Translation(on(V((x, s * 4.1, -.5)))) @ T(r=(0, -math.degrees(x / 13.6), s * 24 * (-1) ** k)), grad=0)


# ------------------------------------------------------------------ who lives on the bark
def beetle(a):
    """Walks toward +x."""
    a.ao, a.ao_amt = 1.3, .4
    shell = lambda lo, hi: (lambda co, n: mixc(lo, hi, clamp(.35 + .65 * n.y) ** 1.6))
    E, R = V((-.92, 1.72, 0)), V((1.62, 1.42, 1.42))
    def wing(s):                                                                                  # one wing case: half an egg, split down the back
        bm = warp(orb(36, 22), lambda c: V((E.x + R.x * c.x, E.y + R.y * c.y * (1 if c.y > 0 else .8), R.z * c.z)))
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 0), plane_no=(0, 0, -s), clear_outer=True)
        bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary])
        return warp(bm, lambda c: c + V((0, 0, s * .035)))
    for s in (-1, 1):
        a.add(wing(s), "Plain", shell("#1B1033", "#7B4FD6"), sharp=50, grad=0)
        a.add(ell((E.x - .25, 2.48, s * .86), (.62, .13, .24), (s * 46, 0, 8), 2), "Plain", "#CDB4FF", sharp=80, grad=0, glow=True)      # gloss
        a.add(ell((E.x + .62, 2.42, s * .82), (.14, .1, .14), (s * 46, 0, 0), 2), "Plain", "#CDB4FF", sharp=80, grad=0, glow=True)
    a.add(ell((-.85, 1.0, 0), (1.5, .62, 1.12)), "Plain", "#3B2352", sharp=80)
    a.add(ell((.62, 1.66, 0), (.66, 1.08, 1.2)), "Plain", shell("#1B1033", "#6A43BE"), sharp=80, grad=0)
    a.add(ell((1.32, 1.5, 0), (.62, .8, .92)), "Plain", shell("#22143F", "#8459DA"), sharp=80, grad=0)
    horn = lambda co, n: mixc("#3A1F63", "#E0A8F2", (co.y - 1.6) / 1.9)
    for s in (-1, 1):
        a.add(tube(spline([(1.5, 1.35, s * .42), (2.15, 1.45, s * .62), (2.5, 2.15, s * .66), (2.36, 2.95, s * .5), (1.86, 3.5, s * .26)], 22), [.34, .34, .3, .22, .07], 12), "Plain", horn, sharp=80, grad=0)
        a.add(tube(spline([(2.46, 2.1, s * .64), (2.08, 2.4, s * .5), (1.86, 2.78, s * .38)], 9), [.2, .16, .05], 10), "Plain", horn, sharp=80, grad=0)
        eyeball(a, (1.3, 1.9, s * .72), .5, (0, -38 if s < 0 else -142, 0), (.12 * -s, -.08), 30, None, "#5A35A8", .04, s * 20, .85)
        a.add(tube(spline([(1.0, 2.5, s * .92), (1.4, 2.28, s * 1.1), (1.82, 1.95, s * .86)], 8), [.07, .16, .07], 8), "Plain", "#140B26", sharp=80, grad=0)
        a.add(tube(spline([(1.6, .96, s * .66), (1.82, 1.1, s * .36), (1.88, 1.12, 0)], 8), [.03, .06, .06], 6), "Plain", "#0E0718", sharp=80, grad=0)
        for x, dx in ((-1.65, -.3), (-.6, 0), (.55, .3)):
            a.add(tube(spline([(x, 1.15, s * .95), (x + dx * .6, 1.25, s * 1.5), (x + dx, .62, s * 1.72), (x + dx * 1.1, .2, s * 1.62)], 12), [.24, .22, .17, .15], 9), "Plain", "#3B2352", sharp=80, grad=.1)
            a.add(ell((x + dx * 1.1 + .1, .16, s * 1.64), (.34, .17, .24), sub=2), "Plain", "#8459DA", sharp=80)
    fit(a, (5, 3.6, 3.7), True)


def pecker(a):
    """Holds on to bark at z 0 (the tree is at +z), his body in front of it, beak toward +x."""
    air(a, 1.5, .4)
    Z, NAVY, NAVYL, CRM = -1.65, "#27304F", "#4A5C92", "#FFF1D8"
    lean = T((-.95, -.25, Z), (0, 0, 10))
    inv = lean.inverted()
    def coat(co, n):
        p = inv @ co
        k = clamp((p.x + .22 + .1 * sin(p.y * 5)) / .14)
        return mixc(NAVY, NAVYL, .5 + .5 * n.y) * (1 - k) + mixc("#F2D9B4", CRM, .5 + .4 * n.y) * k
    a.add(warp(orb(34, 20), lambda c: V((1.42 * c.x * (1 - .12 * c.y), 2.05 * c.y, 1.3 * c.z))), "Plain", coat, lean, sharp=85, grad=.05)
    H = V((-.62, 2.0, Z))
    a.add(warp(orb(32, 18), lambda c: H + V((1.36 * c.x, 1.26 * c.y, 1.24 * c.z))), "Plain", lambda co, n: mixc("#C41E1E", "#FF5040", .5 + .5 * n.y), sharp=85, grad=0)
    Q = []
    for P, r in (([(-.1, 2.9, Z), (-.75, 3.5, Z), (-1.75, 3.75, Z), (-2.6, 3.5, Z)], (.5, .55, .34, .06)), ([(-.8, 2.7, Z), (-1.6, 3.0, Z), (-2.45, 2.95, Z), (-3.0, 2.6, Z)], (.5, .5, .3, .06)), ([(-1.1, 2.1, Z), (-1.9, 2.3, Z), (-2.6, 2.1, Z)], (.5, .42, .06))):
        Q += [ell(p, (q, q * .9, q * .8), sub=2) for p, q in zip(spline(P, 14), lerpr(r, 14))]
    a.add(melt(Q, .09, 3, 1500), "Plain", lambda co, n: mixc("#FF5040", "#B81818", (-co.x - .4) / 2.4), sharp=85, grad=0)
    def wing(inv_):
        def f(co, n):
            p = inv_ @ co
            bar = max(0, 1 - abs((p.y + .16 * p.x + .95) % .62 - .31) / .13) * (p.y < .55)
            c = mixc("#1C2340", "#3A4878", .5 + .5 * n.y)
            return c + (rgb("#FFF6E6") - c) * clamp(bar * 1.6)
        return f
    for s in (-1, 1):
        a.add(ell(H + V((.38, .0, s * .52)), (.86, .82, .78)), "Plain", CRM, sharp=85, grad=0)      # cream face round the eye
        eyeball(a, H + V((.42, .24, s * .86)), .66, (0, -24 if s < 0 else -156, 0), (.16 * -s, .02), 15, ("#58C4C9", 24), None, flat=.78)
        a.add(tube(spline([H + V((-.2, .98, s * .98)), H + V((.36, 1.24, s * .98)), H + V((.9, 1.02, s * .9))], 8), [.05, .13, .05], 8), "Plain", "#1B1428", sharp=80, grad=0)
        m = T((-1.12, -.2, Z + s * 1.12), (s * 6, 0, 12))
        a.add(warp(orb(24, 30), lambda c: V((.98 * c.x * (1 + .25 * c.y) - .14 * (1 - c.y), 1.72 * c.y, .32 * c.z))), "Plain", wing(m.inverted()), m, sharp=80, grad=0)
        for dx, dy in ((-.2, .42), (.12, .5), (.4, .34), (.08, -.46)):                             # claws flat on the bark
            o = V((s * .42, 0, -.17))
            a.add(tube(spline([o, o + V((dx * .6, dy * .6, -.1)), o + V((dx, dy, .13))], 8), [.15, .14, .05], 8), "Plain", "#F08A4A", sharp=80, grad=0)
        a.add(tube(spline([(-.35, -.9, Z + .45 + .25 * s), (.1 + s * .2, -.55, -.8), (s * .42, 0, -.18)], 10), [.34, .22, .17], 10), "Plain", "#F08A4A", sharp=80, grad=0)
    beak = lambda co, n: mixc("#F6E6C6", "#8E8AA4", (co.x - 2.2) / 1.9)
    for P, r in (([(.35, 2.06, Z), (1.6, 2.12, Z), (2.9, 1.98, Z), (4.0, 1.72, Z)], (.62, .46, .26, .03)), ([(.35, 1.72, Z), (1.5, 1.56, Z), (2.6, 1.46, Z), (3.5, 1.42, Z)], (.5, .33, .18, .03))):
        a.add(tube(spline(P, 18), r, 14), "Plain", beak, sharp=80, grad=0)
    a.add(ell((1.0, 1.82, Z), (.8, .12, .3), (0, 0, -4), 2), "Plain", "#C2434A", sharp=80, grad=0)
    for k in (-1, 0, 1):                                                                          # stiff tail, propped on the bark
        a.add(blade(spline([(-1.35, -1.7, Z + .1), (-1.6 + k * .16, -2.6, Z * .6), (-1.75 + k * .42, -3.45 + abs(k) * .22, -.16)], 10), [.34, .4, .34, .1], [.12, .12, .07], (1, 0, 0), 0, 0, 10), "Plain", lambda co, n: mixc("#1C2340", "#3A4878", .5 - .6 * n.z), sharp=70, grad=0)
    X = [v.co for _, bm, _, _ in a.parts for v in bm.verts]
    xform(a, scl(7 / (max(p.x for p in X) - min(p.x for p in X)), 7 / (max(p.y for p in X) - min(p.y for p in X)), 1))


def sap(a):
    """The banana and the gleam in front of it lie on the skin: it reads as glass without any transparency."""
    air(a, 1, .12)
    R = curve((-2.2, 0), (-2.1, .52), (-1.75, 1.08), (-1.2, 1.42), (-.6, 1.5), (0, 1.36), (.6, 1.02), (1.2, .62), (1.7, .34), (2.05, .2), (2.2, 0))
    Y = [-2.2 + 4.4 * (.5 - .5 * cos(pi * k / 30)) for k in range(31)]
    def col(co, n):
        c = mixc("#FFB25A", "#C4511A", (math.hypot(co.x, co.y + .62) - .35) / 1.5)                 # light gathers behind the fruit and at the bottom
        c = c + (rgb("#8E3110") - c) * clamp((co.y - .5) / 1.6) * .6
        return c + (rgb("#FFC98A") - c) * clamp((-1.35 - co.y) / .7) * .7
    a.add(lathe([(max(0, R(y)), y) for y in Y], 44), "Plain", col, sharp=85, grad=0)
    b = at(banana2(), 0, -.72, .64, 14)
    gleam, bubbles = U(line([(-1.0, -.1), (-.95, .35), (-.72, .85)], [.05, .12, .04], 14), circ(-1.02, -.42, .085)), U(circ(.75, .1, .12), circ(.5, .42, .075), circ(.72, -1.45, .09), circ(-.45, -1.6, .07))
    for F in (FRONT.to_3x3(), Matrix.Identity(3)):
        def skin(c):
            r = max(.02, R(c.y)) + c.z
            return F @ V((r * sin(c.x / 1.5), c.y, r * cos(c.x / 1.5)))
        for f, d, c, g in ((grow(b, .07), .05, "#A8480F", False), (b, .07, lambda co, n: mixc("#FFC21F", "#FFE258", .5 + .5 * n.y), False), (gleam, .05, WHITE, True), (bubbles, .05, "#FFD9A0", False)):
            a.add(warp(decal(f, (1.4, 2.2), d, .02, h=.03, tol=.006, cuts=.35, round_=1), skin), "Plain", c, sharp=50, grad=0, glow=g)


def snail(a):
    """Head toward +x. y 0 = the flat top of the shell; the shell is an open coil."""
    air(a, 1.4, .42)
    skin = lambda co, n: mixc("#D97F66", "#FFD3AE", .45 + .55 * n.y)
    X = [-3.0 + 5.3 * k / 29 for k in range(30)]
    W, HT = curve((-3.0, .06), (-2.3, .55), (-1.2, 1.15), (.2, 1.35), (1.4, 1.1), (2.0, .8), (2.3, .5)), curve((-3.0, .08), (-2.2, .42), (-1.0, .85), (.5, 1.0), (1.6, 1.0), (2.3, .8))
    a.add(loft([[V((x, -4 + (HT(x) * (.42 + .58 * sin(t)) if sin(t) > -.72 else 0), W(x) * cos(t) * (1.16 if sin(t) < -.3 else 1))) for t in [2 * pi * k / 22 for k in range(22)]] for x in X]), "Plain", skin, sharp=75, grad=0)
    a.add(melt([ell(p, r, sub=2) for p, r in zip(spline([(1.3, -3.35, 0), (1.95, -2.95, 0), (2.2, -2.3, 0)], 8), lerpr([.72, .68, .7], 8))] + [ell((2.28, -2.12, 0), (.74, .72, .8))], .1, 3, 1400), "Plain", skin, sharp=85, grad=0)
    for s in (-1, 1):
        a.add(tube(spline([(2.2, -1.75, s * .4), (2.3, -1.2, s * .52), (2.38, -.72, s * .58)], 9), [.17, .13, .14], 9), "Plain", "#F3B08E", sharp=80, grad=0)
        eyeball(a, (2.42, -.58, s * .6), .4, (0, -40 if s < 0 else -140, 0), (.12 * -s, .06), 30, None, "#E58F72", .2, 0, .9)
        a.add(tube(spline([(2.86, -2.15, s * .3), (3.05, -2.1, s * .42), (3.0, -1.86, s * .5)], 6), [.1, .08, .06], 7), "Plain", "#F3B08E", sharp=80, grad=0)
        a.add(tube(spline([(2.62, -2.42, s * .62), (2.86, -2.56, s * .34), (2.94, -2.55, 0)], 8), [.02, .05, .05], 6), "Plain", "#7A2F35", sharp=80, grad=0)
        a.add(ell((2.42, -2.28, s * .72), (.2, .14, .08), (0, s * 15, 0), 2), "Plain", "#FF7F7F", sharp=80, grad=0)
    P = [V(((1.5 - .1 * u) * cos(5.5 * pi * u), -3.02 + 2.35 * u, (1.5 - .1 * u) * sin(5.5 * pi * u))) for u in [k / 120 for k in range(121)]]          # the spring
    def coil(co, nn):
        k = min(range(0, 121, 2), key=lambda i: (P[i] - co).length_squared)
        return rgb("#FFF1D6") * (.86 + .14 * nn.y) if (k // 4) % 4 == 0 else mixc("#13837F", "#3CC9BA", .5 + .5 * nn.y)
    a.add(tube(P, [.34, .43, .43, .43, .4], 12), "Plain", coil, sharp=80, grad=0)
    a.add(lathe([(0, -3.2), (1.4, -3.2), (1.82, -3.12), (1.95, -2.95), (1.82, -2.8), (1.2, -2.74), (0, -2.72)], 36), "Plain", "#0F6F6D", sharp=60, grad=0)
    a.add(lathe([(0, -.72), (1.5, -.72), (1.8, -.62), (1.92, -.4), (1.87, -.16), (1.7, -.05), (0, -.05)], 48), "Plain", lambda co, nn: mixc("#C93B30", "#F2604A", .5 + .5 * nn.y), sharp=50, grad=0)
    S = line([((.1 + .55 * t / 2 / pi) * cos(t), (.1 + .55 * t / 2 / pi) * sin(t)) for t in [5.2 * pi * k / 90 for k in range(91)]], [.06, .13, .15, .13, .03])
    a.add(decal(S, 2.0, .06, .02, h=.035, tol=.008, round_=1), "Plain", "#FFF1D6", T((0, -.06, 0)) @ FLAT, sharp=50, grad=0)
    X = [v.co.x for _, bm, _, _ in a.parts for v in bm.verts]
    xform(a, scl(6 / (max(X) - min(X)), 1, 1))


# ------------------------------------------------------------------ the star chart
OPEN = (48.0, 29.0, 5.0)                                                                          # half the opening, its corner radius


def mixhex(a_, b_, k):
    return "#%02X%02X%02X" % tuple(int(round(c * 255)) for c in mixc(a_, b_, k))


def rr(d, z, arc=9, sx=26, sy=15):
    """The edge of the opening grown by d, at depth z, counterclockwise from the +x side."""
    hx, hy, r = OPEN[0] + d, OPEN[1] + d, OPEN[2] + d
    P = []
    for q, (cx, cy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        c = V((cx * (hx - r), cy * (hy - r), z))
        P += [c + V((r * cos(t), r * sin(t), 0)) for t in [pi / 2 * (q + k / arc) for k in range(arc + 1)]]
        nx, ny = ((-1, 1), (-1, -1), (1, -1), (1, 1))[q]
        e = V((nx * (hx - r), ny * (hy - r), z)) + V((r * cos(pi / 2 * (q + 1)), r * sin(pi / 2 * (q + 1)), 0))
        s, m = P[-1], sx if q % 2 == 0 else sy
        P += [s.lerp(e, k / m) for k in range(1, m)]
    return P


class Ink:
    """Flat drawing on the sky, in emblem space (u right, v up as you look at it). One mesh per colour and layer."""
    def __init__(self, z):
        self.z, self.bms = z, {}

    def _bm(self, col, up):
        if (col, up) not in self.bms:
            self.bms[col, up] = bmesh.new()
        return self.bms[col, up]

    def stroke(self, pts, w, col, closed=False, up=0, engrave=0.0):
        """engrave > 0: the line swells on its lower right side, like copperplate."""
        bm, n = self._bm(col, up), len(pts)
        P = [V((-u, v, 0)) for u, v in pts]
        W = lerpr(w, n)
        rows = []
        for i in range(n):
            p0, p1 = P[i - 1] if i or closed else P[i], P[(i + 1) % n] if i < n - 1 or closed else P[i]
            d0, d1 = (P[i] - p0).normalized(), (p1 - P[i]).normalized()
            t = (d0 + d1).normalized() if (d0 + d1).length > 1e-4 else d1
            m = V((-t.y, t.x, 0))
            k = 1 / max(.6, abs(m.dot(V((-d1.y, d1.x, 0))))) if d1.length else 1
            h = m * W[i] / 2 * k * (1 + engrave * m.dot(V((-.6, -.8, 0))))
            rows.append([bm.verts.new((P[i].x + s * h.x, P[i].y + s * h.y, self.z - .06 * up)) for s in (-1, 1)])
        for i in range(n if closed else n - 1):
            A, C = rows[i], rows[(i + 1) % n]
            bm.faces.new((A[0], A[1], C[1], C[0]))

    def blob(self, pts, col, up=1):
        bm, z = self._bm(col, up), self.z - .06 * up
        c = sum((V((-u, v, 0)) for u, v in pts), V((0, 0, 0))) / len(pts)
        mid, rim = bm.verts.new((c.x, c.y, z)), [bm.verts.new((-u, v, z)) for u, v in pts]
        for k in range(len(rim)):
            bm.faces.new((mid, rim[k], rim[(k + 1) % len(rim)]))

    def dot(self, u, v, r, col, up=1, n=14):
        self.blob([(u + r * cos(2 * pi * k / n), v + r * sin(2 * pi * k / n)) for k in range(n)], col, up)

    def spark(self, u, v, r, col, up=1):
        self.blob([(u + q * cos(t), v + q * sin(t)) for t, q in [(pi * k / 8, r * (1, .3, .17, .3)[k % 4]) for k in range(16)]], col, up)

    def contour(self, f, half, w, col, x, y, s, engrave=.5):
        for L in outline(f, half, half / 90, half / 900):
            self.stroke([(x + s * u, y + s * v) for u, v in L], w, col, True, engrave=engrave)

    def flush(self, a):
        for (col, up), bm in self.bms.items():
            bm.normal_update()
            bmesh.ops.reverse_faces(bm, faces=[f for f in bm.faces if f.normal.z > 0])
            a.add(bm, "Plain", col, normals=lambda co: V((0, 0, -1)), sharp=180, grad=0, glow=True)


def constellation(I, x, y, s, stars, links, big, lcol, scol):
    P = {k: (x + s * u, y + s * v) for k, (u, v) in stars.items()}
    for p, q in links:
        (ax, ay), (bx, by) = P[p], P[q]
        L = math.hypot(bx - ax, by - ay)
        if L > 3.2:                                                                               # stop short of the stars, as a chart does
            I.stroke([(ax + (bx - ax) * t, ay + (by - ay) * t) for t in (1.35 / L, 1 - 1.35 / L)], .2, lcol, up=1)
    for k, (u, v) in P.items():
        if k in big:
            I.spark(u, v, 1.7, scol, 2)
        else:
            I.dot(u, v, .5, scol, 2)


def monkey2():
    """Kevin at a run, reaching ahead (toward +u), about 10 x 9."""
    head = melt2(.3, circ(0, 2.5, 1.75), oval(.35, 1.75, 1.6, 1.15))
    hair = melt2(.08, *[circ(x, y, r) for x, y, r in ((-1.35, 3.85, .6), (-.8, 4.5, .68), (.05, 4.8, .72), (.9, 4.45, .66), (1.4, 3.75, .55), (0, 3.7, 1.1))])
    limbs = U(line([(.2, .35), (1.7, .35), (3.0, 1.1), (3.75, 2.1)], [.42, .38, .34, .5], 14), line([(-.8, .35), (-2.1, .1), (-2.75, 1.0)], [.42, .36, .48], 14),
              line([(-.8, -1.7), (.8, -1.75), (1.65, -2.95)], [.56, .48, .4], 14), line([(-1.35, -1.7), (-2.2, -2.9), (-3.4, -2.75)], [.56, .46, .4], 14),
              rbox(2.15, -3.3, 1.5, .85, .4, 18), rbox(-3.95, -2.35, .85, 1.5, .4, 18), line([(-1.9, -1.0), (-3.4, -1.1), (-4.7, -.4), (-5.2, 1.0), (-4.5, 1.95), (-3.8, 1.35), (-4.2, .75)], [.28, .24, .22, .2], 30))
    return U(melt2(.1, head, hair, circ(-2.05, 2.5, .75), circ(2.15, 2.65, .62)), melt2(.14, line([(-.2, .9), (-.85, -.7), (-1.15, -1.5)], [.85, .98, .95]), limbs))


def chart(a):
    """Picture at z +2, frame from z -2.5 to +2.5. Whole 108 x 70: the frame itself 105.2 x 67.2, then knobs, medal and feet."""
    air(a, 5, .42)
    def night(u, v):
        c = mixc("#0B1030", "#1E2B68", math.exp(-((u / 46) ** 2 + ((v + 2) / 27) ** 2) * .9))
        milk = clamp(1 - abs(v - .42 * u + 3 + 5 * noise.noise(V((u * .06, v * .06, 1)))) / 13) ** 2
        return c + (rgb("#3A3F8C") - rgb("#1E2B68")) * milk * (.5 + .5 * noise.noise(V((u * .11, v * .11, 5)))) * .75
    nu, nv = 50, 32
    bm = bmesh.new()
    g = [[bm.verts.new((-49 + 98 * i / nu, -30 + 60 * j / nv, 2)) for j in range(nv + 1)] for i in range(nu + 1)]
    for i in range(nu):
        for j in range(nv):
            bm.faces.new((g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j]))
    a.add(bm, "Plain", lambda co, n: night(-co.x, co.y), normals=lambda co: V((0, 0, -1)), sharp=180, grad=0, glow=True)
    I = Ink(1.94)
    tint = lambda k: mixhex("#1B2760", PALE, k)
    FAINT, FAINT2, FIG, FIGIN, LINK, STAR = tint(.11), tint(.17), tint(.46), tint(.33), tint(.4), tint(.96)
    inside = lambda p: abs(p[0]) < 46.8 and abs(p[1]) < 27.8
    for r, w in ((9, .16), (18, .16), (27, .24), (36, .16), (45, .16)):                             # the faint globe
        n, run = int(r * 5), []
        for k in range(n + 1):
            p = (r * sin(2 * pi * k / n), r * cos(2 * pi * k / n))
            if inside(p):
                run.append(p)
            if not inside(p) or k == n:
                if len(run) > 1:
                    I.stroke(run, w, FAINT2 if r == 27 else FAINT)
                run = []
    for k in range(72):
        t, L = 2 * pi * k / 72, 1.5 if k % 6 == 0 else .7
        I.stroke([((27 - L) * cos(t), (27 - L) * sin(t)), (27 * cos(t), 27 * sin(t))], .16, FAINT2)
    for k in range(12):
        t = 2 * pi * (k + .5) / 12
        P = [p for p in [(r * cos(t), r * sin(t)) for r in [9 + 47 * j / 60 for j in range(61)]] if inside(p)]
        I.stroke([P[0], P[-1]], .13, FAINT)
    for k in range(60):                                                                           # the path of the sun, dashed
        I.stroke([(5 + 22 * cos(q), -1 + 20.7 * sin(q)) for q in [2 * pi * (k + e) / 60 for e in (0, .3, .6)]], .22, FAINT2)
    rng = random.Random(21)
    n = 0
    while n < 170:                                                                                # star dust, thicker along the milky way
        u, v = rng.uniform(-46.5, 46.5), rng.uniform(-27.5, 27.5)
        if rng.random() > .25 + .75 * clamp(1 - abs(v - .42 * u + 3) / 13):
            continue
        r = rng.choice((.1, .12, .14, .14, .18, .26))
        I.dot(u, v, r, tint(.5 if r < .2 else .75), 1, 6 if r < .2 else 10)
        n += 1
    def figure(f, half, x, y, s, inner, stars, links, big):
        I.contour(f, half, .34, FIG, x, y, s)
        for P, w in inner:
            Q = [(p.x, p.y) for p in spline([(u, v, 0) for u, v in P], 14)] if P[0] != P[-1] and 2 < len(P) < 19 else P
            I.stroke([(x + s * u, y + s * v) for u, v in Q], w, FIGIN)
        constellation(I, x, y, s, stars, links, big, LINK, STAR)
    thin_, mid_ = [.1, .26, .26, .1], [.08, .22, .22, .22, .08]
    figure(monkey2(), 6.3, -26.5, -1.6, 2.5,                                                         # the monkey, after the banana
           (([(-1.5, 1.1), (-.8, .55), (.4, .5), (1.5, .85), (1.9, 1.5)], [.1, .3, .3, .1]), ([(-1.6, 3.25), (-1.15, 3.05), (-.75, 3.3), (-.25, 3.0), (.3, 3.25), (.8, 3.0), (1.25, 3.2), (1.6, 3.1)], thin_),      # chin, hairline
            ([(-1.0, 1.3), (-1.2, 2.2), (-.75, 2.8), (-.1, 2.75), (.3, 2.5), (.7, 2.8), (1.25, 2.75), (1.6, 2.1), (1.65, 1.4)], mid_), ([(-.85, 2.25), (-.1, 2.22)], [.3, .34]), ([(.55, 2.25), (1.3, 2.28)], [.3, .34]),
            ([(-.75, 2.15), (-.5, 1.88), (-.2, 2.15)], [.16, .22, .16]), ([(.65, 2.15), (.95, 1.9), (1.2, 2.18)], [.16, .22, .16]), ([(-.2, 1.15), (.5, 1.08), (1.15, 1.2)], [.1, .3, .12]),
            ([(-1.75, 2.15), (-2.15, 2.1), (-2.35, 2.5), (-2.05, 2.85)], thin_), ([(-1.75, -1.2), (-1.0, -1.05), (-.15, -1.25)], thin_)),
           {"top": (.05, 5.0), "el": (-2.1, 2.5), "er": (2.2, 2.65), "neck": (.1, .55), "hand": (3.85, 2.25), "elb": (1.7, .35), "hip": (-1.15, -1.6), "knee": (.8, -1.75), "foot": (2.35, -3.4), "heel": (-4.0, -2.4), "t1": (-4.7, -.4), "t2": (-4.6, 1.95)},
           (("el", "top"), ("top", "er"), ("el", "neck"), ("er", "neck"), ("neck", "elb"), ("elb", "hand"), ("neck", "hip"), ("hip", "knee"), ("knee", "foot"), ("hip", "heel"), ("hip", "t1"), ("t1", "t2")), ("hand", "top"))
    figure(banana2(), 2.2, -3.5, 13.6, 3.7, (), {"a": (-1.4, .42), "b": (-.95, -.45), "c": (.1, -.75), "d": (1.05, -.3), "e": (1.65, 1.15)}, (("a", "b"), ("b", "c"), ("c", "d"), ("d", "e")), ("e",))      # just out of reach
    gem = lambda x, w, h: ([(x - w, -.6), (x, -.6 + h), (x + w, -.6), (x, -.6 - h), (x - w, -.6)], [.2, .2])
    figure(U(poly([(-3.0, -1.9), (-3.8, 1.35), (-1.95, -.15), (0, 2.3), (1.95, -.15), (3.8, 1.35), (3.0, -1.9)], .12), circ(-3.85, 1.6, .42), circ(0, 2.62, .46), circ(3.85, 1.6, .42)), 4.8, 30, 13.2, 2.35,
           (([(-3.1, -1.4), (0, -1.5), (3.1, -1.4)], [.2, .26, .2]), gem(0, .4, .45), gem(-2.1, .26, .3), gem(2.1, .26, .3)),
           {"l": (-3, -1.9), "a": (-3.85, 1.6), "b": (-1.95, -.15), "c": (0, 2.62), "d": (1.95, -.15), "e": (3.85, 1.6), "r": (3, -1.9)}, (("l", "a"), ("a", "b"), ("b", "c"), ("c", "d"), ("d", "e"), ("e", "r"), ("r", "l")), ("c",))
    ring = lambda x, y, r, q0, q1, w: ([(x + r * cos(rad(q0 + (q1 - q0) * k / 18)), y + r * sin(rad(q0 + (q1 - q0) * k / 18))) for k in range(19)], w)
    fins = U(poly([(3.2, .1), (5.1, 1.75), (4.55, .1), (5.0, -1.6)], .22), poly([(-1.5, 1.8), (-.2, 2.95), (1.3, 2.5), (1.2, 1.4)], .18), poly([(-.6, -1.8), (.2, -2.75), (1.0, -2.4), (.8, -1.5)], .16))
    figure(melt2(.12, melt2(.35, oval(-.6, 0, 3.7, 2.05), line([(2.4, 0), (3.5, .05)], [.95, .6])), fins), 5.8, 22.5, -13.2, 2.35,                                                     # the fish is going the other way
           [([(-1.75, 1.75), (-1.2, .9), (-1.15, -.5), (-1.75, -1.65)], [.1, .3, .3, .1]), ([(-4.1, -.35), (-3.6, -.6), (-2.95, -.5)], [.14, .3, .08]), ([(-.2, .3), (.5, .0), (.35, -.65), (-.35, -.55)], thin_),
            ([(-2.97, .66), (-2.13, .66)], [.3, .3]), ring(-2.55, .6, .42, 0, 360, .26)]
           + [([p, q], [.06, .22]) for p, q in (((4.6, 1.1), (3.6, .25)), ((4.2, .1), (3.6, .08)), ((4.55, -1.0), (3.6, -.1)), ((-.6, 2.5), (-.35, 1.95)), ((.15, 2.65), (.3, 1.85)), ((.9, 2.45), (.9, 1.65)))]
           + [ring(x, y, .34, 100, 260, [.05, .2, .05]) for x, y in ((.6, 1.15), (1.5, .85), (1.1, .25), (2.1, .1), (1.2, -.75), (.5, -1.25), (2.0, -.55))],
           {"nose": (-4.2, .1), "back": (-.2, 2.95), "tail": (3.3, .05), "up": (5.1, 1.75), "dn": (5.0, -1.6), "bel": (.2, -2.75)}, (("nose", "back"), ("back", "tail"), ("tail", "up"), ("tail", "dn"), ("tail", "bel"), ("bel", "nose")), ("nose",))
    for u, v, r in ((-40, 20, 1.2), (-12, -20, 1.0), (43, -4, 1.1), (11, 2, .9), (-9, 24.5, .8), (43.5, 24, .9), (-43, -22, 1.0)):
        I.spark(u, v, r, tint(.7), 1)
    I.flush(a)
    # the frame
    prof = ((0, 2.3), (0, -.5), (.12, -.95), (.45, -1.25), (.85, -1.2), (1.05, -.9), (1.1, -.6), (1.85, -.6), (1.9, -.95), (2.05, -1.35), (2.2, -1.42), (2.8, -1.42), (3.35, -1.42), (3.5, -1.36), (3.6, -1.1), (3.68, -1.7), (3.85, -2.0), (4.12, -2.15), (4.42, -2.04), (4.6, -1.7), (4.6, 1.9), (4.4, 2.3))
    def brass(co, n):
        x, y = abs(co.x) - 43, abs(co.y) - 24
        d = math.hypot(x, y) - 5 if x > 0 and y > 0 else max(x, y) - 5
        if 1.07 < d < 1.88 and co.z > -.75:
            return rgb("#1C7C82") * (.96 + .08 * noise.noise(co * .4))
        if d < .05 and co.z > -.6:
            return rgb("#3A2430") if co.z > 0 else rgb(METD)
        c = mixc(MET, METL, .28 + .5 * clamp(n.y) + .3 * noise.noise(co * .13))
        return c * (.72 if co.z > -1.12 and 3.55 < d < 3.65 else 1)
    a.add(loft([rr(d, z) for d, z in prof], closed=True), "Bronze", brass, sharp=42, grad=0)
    L0, L1, A = rr(2.28, -1.42, 24, 1, 1), rr(3.4, -1.42, 24, 1, 1), [0]                              # the engraved scale
    for p, q in zip(L0, L0[1:] + L0[:1]):
        A.append(A[-1] + (q - p).length)
    for k in range(240):
        s = A[-1] * k / 240
        i = max(j for j in range(len(L0)) if A[j] <= s)
        t, j = (s - A[i]) / (A[i + 1] - A[i]), (i + 1) % len(L0)
        p, q = L0[i].lerp(L0[j], t), L1[i].lerp(L1[j], t)
        o, h = q - p, 1.0 if k % 10 == 0 else .72 if k % 5 == 0 else .46
        a.add(box((o.length * h, .3 if k % 10 == 0 else .17, .1), 0), "Bronze", "#5C3524", Matrix.Translation(p.lerp(q, h / 2)) @ Matrix.Rotation(math.atan2(o.y, o.x), 4, "Z"), grad=0)
    FZ, lit, enam = T(r=(-90, 0, 0)), lambda co, n: mixc(MET, METL, .38 + .5 * n.y), "#1C7C82"
    for sx in (-1, 1):
        for sy in (-1, 1):                                                                        # corner bosses
            m = T((sx * (43 + 7.8 * cos(pi / 4)), sy * (24 + 7.8 * sin(pi / 4)), -1.4)) @ FZ
            a.add(lathe([(0, 0), (1.25, 0), (1.25, .28), (1.05, .42), (.8, .42), (.74, .3), (0, .3)], 26), "Bronze", METL, m, sharp=45)
            a.add(lathe([(0, 0), (.72, 0), (.72, .22), (.62, .45), (.36, .59), (0, .62)], 22), "Plain", lambda co, n: mixc(enam, "#5FD0C8", .5 + .5 * n.y), m, sharp=50, grad=0)
        a.add(lathe([(0, 0), (2.0, 0), (2.15, .25), (1.9, .55), (1.45, .7), (1.3, 1.0), (1.0, 1.3), (0, 1.42)], 28), "Bronze", lit, T((sx * 52.58, 0, 0)) @ aim((sx, 0, 0)), sharp=45, grad=0)
    for x in (-40, -14, 14, 40):                                                                  # four little feet
        a.add(lathe([(0, 2.0), (1.5, 2.0), (1.6, 1.75), (1.2, 1.5), (1.0, 1.25), (1.5, 1.0), (1.72, .62), (1.5, .2), (.9, 0), (0, 0)], 26), "Bronze", lit, T((x, -35, 0)), sharp=50, grad=0)
    m = T((0, 32, -1.1)) @ FZ                                                                  # where an astrolabe has its ring: a medal
    a.add(lathe([(0, -3.2), (2.85, -3.2), (3.0, -2.9), (3.0, 1.05), (2.86, 1.3), (2.6, 1.4), (2.36, 1.32), (2.26, 1.15), (0, 1.15)], 52), "Bronze", lit, m, sharp=42, grad=0)
    a.add(lathe([(0, 1.1), (2.28, 1.1), (2.28, 1.16), (0, 1.19)], 44), "Plain", enam, m, grad=0)
    a.add(decal(star2(1.85, .46, .18), 2.6, .22, .09, h=.05, tol=.01), "Plain", PALE, T((0, 32, -2.26)) @ FRONT, sharp=50, grad=0)
    a.box((0, 0, 2.18), (99, 61, .28), "Bronze", METD, bev=.05)                                     # the back: plate, spokes, ring
    for L, q in ((97, 0), (59, 90), (70, 45), (70, -45)):
        a.box((0, 0, 2.38), (L, 2, .22), "Bronze", MET, (0, 0, q), bev=.05)
    a.add(loft([[V((r * cos(t), r * sin(t), z)) for t in [2 * pi * k / 72 for k in range(72)]] for r, z in ((21, 2.3), (21, 2.5), (23, 2.5), (23, 2.3))], closed=True), "Bronze", METL, sharp=40, grad=0)


# ------------------------------------------------------------------ the discs
def rel(a, f, z, depth, col, bev=.06, rnd=2, h=.045, **kw):
    """Relief on the front: from depth z toward the viewer."""
    a.add(decal(f, 4, depth, min(bev, depth * .8), h=h, tol=.011, round_=rnd), "Plain", col, T((0, 0, -z)) @ FRONT, sharp=50, grad=0, **kw)


def disc(lo, hi, paint):
    """Radius 5 exactly, 3 deep. 80 sides, every rim point on the circle; both faces are finished."""
    def f(a):
        air(a, .8, .3)
        P = [(4.02, 1.02), (4.06, 1.3), (4.2, 1.46), (4.4, 1.5), (4.66, 1.5), (4.86, 1.43), (4.97, 1.3), (5, 1.15), (5, .86), (5, .72), (5, 0)]
        rim = lathe([(0, 1.0)] + P + [(r, -y) for r, y in P[:-1][::-1]] + [(0, -1.0)], 80)
        assert abs(max(math.hypot(v.co.x, v.co.z) for v in rim.verts) - 5) < 1e-5
        def metal(co, n):
            r, az = math.hypot(co.x, co.y), math.atan2(co.y, co.x)
            return rgb(METD) if r > 4.98 and .7 < abs(co.z) < .9 else mixc(MET, METL, .4 + .27 * sin(2 * az + .8) + .25 * (abs(co.z) < .7 and r > 4.9))
        a.add(rim, "Bronze", metal, T(r=(-90, 0, 0)), sharp=45, grad=0)
        def guil(co, n):                                                                          # engine-turned rays under the enamel
            r = math.hypot(co.x, co.y)
            return mixc(hi, lo, (r / 4) ** 1.3) * (1 + .05 * (1 if round(math.atan2(co.y, co.x) / (2 * pi) * 80) % 2 else -1) * clamp(r))
        for s in (1, -1):
            m = T(r=(-90 * s, 0, 0))
            a.add(lathe([(0, .9), (4.05, .9), (4.05, 1.04), (2.8, 1.06), (1.4, 1.07), (0, 1.08)], 80), "Plain", guil, m, sharp=50, grad=0)
            for k in range(40):
                L = .34 if k % 5 == 0 else .2
                a.add(box((.16 if k % 5 == 0 else .1, .05, L), 0), "Bronze", "#5C3524", m @ T(r=(0, 9 * k, 0)) @ T((0, 1.475, 4.68 - L / 2)), grad=0)
        paint(a)
        back = U(*[at(oval(0, 2.0, .42, 1.25), rot=45 * k) for k in range(8)], cut(circ(0, 0, 3.75), circ(0, 0, 3.55)))
        a.add(decal(back, 4, .16, .05, h=.05, tol=.01), "Plain", mixhex(lo, PALE, .72), T((0, 0, 1.02)), sharp=50, grad=0)
        a.add(lathe([(0, 1.0), (.8, 1.0), (.8, 1.2), (.55, 1.36), (0, 1.42)], 28), "Bronze", METL, T(r=(90, 0, 0)), sharp=50)
    return f


def d_sun(a):
    rel(a, U(*[at(line([(0, 1.8), (.24, 2.45), (-.2, 3.05), (.12, 3.6)], [.36, .27, .17, .03], 14), rot=45 * k + 22.5) for k in range(8)]), 1.02, .2, "#FFC39A", .07)
    rel(a, U(*[at(poly([(-.52, 1.9), (.52, 1.9), (0, 3.72)], .07), rot=45 * k) for k in range(8)]), 1.02, .28, "#FFF1D6", .09)
    rel(a, circ(0, 0, 2.2), 1.02, .36, lambda co, n: mixc("#F79A6C", "#FFD2A8", .5 + co.y / 4), .16)
    for s in (-1, 1):
        x, y, r = s * .82, .32, .56
        white = circ(x, y, r)
        rel(a, white, 1.37, .05, WHITE, .02, 1)
        rel(a, both(circ(x - .05, y - .06, r * .5), grow(white, -.03)), 1.39, .05, INK, .02, 1)
        rel(a, both(grow(white, .05), lambda u, v, y=y, x=x, s=s: y + .03 - v + s * .12 * (u - x)), 1.39, .1, "#E86F4E", .04)
        rel(a, circ(s * 1.35, -.5, .34), 1.36, .05, "#F0625A", .02, 1)
    rel(a, line([(-.42, -.62), (-.1, -.84), (.3, -.8), (.55, -.58)], [.04, .1, .1, .04], 16), 1.36, .08, "#8A2F28", .03)
    rel(a, oval(0, -.16, .3, .2), 1.34, .14, "#F0855C", .07)


def d_moon(a):
    NIGHT = "#2B3466"
    rel(a, U(*[at(star2(r, .5, .06), x, y, rot=q) for x, y, r, q in ((1.9, .6, .62, 10), (2.75, -1.0, .42, -8), (1.35, -1.35, .34, 20), (.9, 2.75, .4, 0))]), 1.02, .2, "#FFFDF2", .06)
    horns = U(circ(.76, 1.86, .15), circ(2.18, -2.28, .15))                                         # the bevel needs something round to turn on
    rel(a, melt2(.18, U(cut(circ(-.1, -.75, 2.75), circ(1.65, -.15, 2.2)), horns), oval(-.42, -.72, .5, .34, 10)), 1.02, .34, lambda co, n: mixc("#E9DFF5", "#FFFBEC", .6 + co.y / 5), .15)
    cap = both(melt2(.2, line([(-1.1, 1.55), (-1.7, 2.45), (-2.55, 2.35), (-3.0, 1.45)], [1.02, .72, .42, .2], 22)), lambda u, v: 1.02 + .42 * (u + 1.1) - v)
    rel(a, cap, 1.1, .34, "#4A5BBA", .12)
    for q0, q1, r in (((-1.95, 1.75), (-1.1, 2.65), .13), ((-2.35, 1.95), (-2.15, 2.85), .12)):
        rel(a, both(line([q0, q1], r), grow(cap, -.04)), 1.4, .08, "#A9C6FF", .03)
    rel(a, line([(-2.12, .62), (-1.2, 1.12), (-.1, 1.42)], .27, 14), 1.12, .36, WHITE, .13)
    rel(a, circ(-3.02, 1.12, .42), 1.04, .4, WHITE, .18)
    rel(a, line([(-1.95, -.15), (-1.55, -.42), (-1.1, -.2)], [.06, .11, .05], 14), 1.35, .08, NIGHT, .03)        # fast asleep
    rel(a, U(line([(-1.85, -.28), (-2.02, -.48)], .045), line([(-1.55, -.42), (-1.58, -.66)], .045), line([(-1.25, -.34), (-1.14, -.55)], .045)), 1.35, .07, NIGHT, .02, 1, .025)
    rel(a, line([(-1.15, -1.62), (-.85, -1.78), (-.5, -1.62)], [.04, .09, .04], 12), 1.35, .08, NIGHT, .03)
    rel(a, circ(-1.55, -1.12, .3), 1.34, .06, "#FFB0B8", .02, 1)


def d_rose(a):
    for r in (3.0, 1.75):
        rel(a, cut(circ(0, 0, r), circ(0, 0, r - .17)), 1.02, .12, "#BFEFE6", .04)
    half = lambda L, w, s: poly([(0, 0), (s * w, w), (0, L)], .015)
    for L, w, z, d, r0, cs in ((2.75, .5, 1.04, .2, 45, ("#8FE0D4", "#0F6A6C")), (3.82, .72, 1.12, .24, 0, ("#FFF6E0", "#0B4E56"))):
        for s, c in zip((-1, 1), cs):
            for k in range(4):
                rel(a, at(half(L, w, s), rot=r0 + 90 * k), z, d, c if r0 or k else ("#FF8A72" if s < 0 else "#C93B33"), .05)                    # the one that points up is red: north
    a.add(lathe([(0, 1.2), (.62, 1.2), (.66, 1.36), (.5, 1.46), (0, 1.5)], 28), "Bronze", METL, T(r=(-90, 0, 0)), sharp=50, grad=0)


def d_eye(a):
    A, I = at(almond(6.7, 3.9), 0, -.15), circ(0, -.2, 1.62)
    rel(a, U(*[line([(x, y), (x * 1.28, y * 1.18 + .42)], [.2, .03]) for x, y in [(2.95 * sin(rad(q)), -.15 + 2.25 * cos(rad(q)) ** .9) for q in (-58, -39, -20, 0, 20, 39, 58)]],
             *[line([(x, y), (x * 1.2, y * 1.12 - .3)], [.14, .03]) for x, y in ((-1.6, -2.0), (0, -2.3), (1.6, -2.0))]), 1.02, .22, "#F3E4FF", .07)
    rel(a, cut(grow(A, .3), A), 1.02, .36, "#D9B8FF", .12)
    rel(a, A, 1.02, .16, lambda co, n: mixc("#D8C6EE", "#FFFDF6", .9 - .4 * clamp(co.y / 1.8)), .03)
    rel(a, I, 1.14, .14, "#2F1A5E", .05)
    rel(a, both(U(*[at(poly([(-.2, .5), (.2, .5), (.12, 1.46), (-.12, 1.46)], .03), 0, -.2, rot=24 * k) for k in range(15)]), I), 1.2, .14, lambda co, n: mixc("#7B4DE0", "#54D6D0", .5 - (co.y + .2) / 2.6), .03, 1)
    rel(a, circ(0, -.2, .78), 1.22, .16, "#140A2B", .05)
    rel(a, U(circ(.5, .42, .3), circ(-.42, -.72, .14)), 1.32, .1, WHITE, .04, glow=True)
    rel(a, both(A, lambda u, v: .78 - .06 * u * u - v), 1.2, .28, lambda co, n: mixc("#8A5FD8", "#B48CF2", .5 + .5 * n.y), .08)
    rel(a, line([(-2.1, 1.02), (0, 1.32), (2.1, 1.02)], [.02, .08, .02], 20), 1.46, .04, "#5C37A8", .01, 1)


# ------------------------------------------------------------------ what is in the way
def spiketooth(a):
    """Little black hole. Finished on both sides."""
    air(a, .8, .3)
    n = 9
    col = lambda co, nn: mixc("#150B30", "#8A62EA", (math.hypot(co.x, co.y) - .85) / .85)
    a.add(tube([(1.06 * cos(t), 1.06 * sin(t), 0) for t in [2 * pi * k / 48 for k in range(48)]], .34, 12, closed=True), "Plain", col, sharp=85, grad=0)
    a.add(orb(30, 16), "Plain", "#05030C", scl(.98, .98, .5), sharp=85, grad=0, glow=True)
    for s in (-1, 1):                                                                             # light on its way in
        for k in range(3):
            P = [((1.22 - .75 * t) * cos(3.1 * t + 2.094 * k), (1.22 - .75 * t) * sin(3.1 * t + 2.094 * k), s * (.5 + .05 * sin(pi * t))) for t in [i / 16 for i in range(17)]]
            a.add(tube(P, [.035, .07, .05, .015], 6), "Plain", "#C9B0FF", sharp=80, grad=0)
    for k in range(n):
        q = rad(-40 * k)
        e = lambda x, y: V((-(x * cos(q) - y * sin(q)), x * sin(q) + y * cos(q), 0))
        P = spline([e(-.1, .95), e(.16, 1.34), e(.6, 1.62), e(1.08, 1.7)], 12)
        a.add(tube(P, [.36, .34, .25, .13], 12), "Plain", col, sharp=85, grad=0)
        a.add(lathe([(0, -.1), (.14, -.05), (.13, .08), (0, .5)], 9), "Glow", "#FF9BE0", Matrix.Translation(P[-1]) @ aim(P[-1] - P[-2]), sharp=80, glow=True)
    k = 2.2 / max(math.hypot(v.co.x, v.co.y) for _, bm, _, _ in a.parts for v in bm.verts)
    xform(a, scl(k, k, k))


def starcomet(a):
    """Struck like a coin, both sides. Flies toward +x, the viewer's left."""
    air(a, .8, .3)
    head = at(star2(1.95, .58, .42), -2.15, 0, rot=14)
    tail = U(*[line(P, r, 26) for P, r in (([(-1.7, .95), (.1, 1.55), (1.9, 1.2), (3.75, 1.95)], [.5, .46, .34, .05]), ([(-1.4, 0), (.6, .3), (2.2, -.12), (4.05, .3)], [.62, .5, .36, .05]), ([(-1.7, -.95), (.2, -1.0), (1.7, -1.42), (3.45, -1.2)], [.5, .44, .3, .05]))])
    cuts_ = U(*[line([(x0 + .3, y0 + o), (x1, y1 + o * .8), (x2, y2 + o * .5)], [.035, .06, .02], 18) for (x0, y0), (x1, y1), (x2, y2) in (((-1.2, 1.12), (.4, 1.5), (2.0, 1.24)), ((-.9, .08), (.8, .27), (2.4, -.04)), ((-1.2, -.96), (.3, -1.02), (1.8, -1.36))) for o in (-.16, .14)])
    def two(f, dep, col, bev=.06, mat="Plain"):
        for F, g in ((FRONT, f), (T(), lambda u, v: f(-u, v))):
            a.add(decal(g, (5, 3), dep, bev, h=.045, tol=.009), mat, col, F, sharp=50, grad=0)
    two(grow(U(head, tail), .2), .34, lambda co, n: mixc(MET, METL, .5 + .4 * n.y), .12, "Bronze")
    two(cut(tail, grow(head, .12)), .46, lambda co, n: mixc("#3B9BDC", "#D9F4FF", (-co.x + 1.4) / 5), .09)
    two(cut(cuts_, grow(head, .12)), .5, "#23619E", .02)
    two(head, .62, lambda co, n: mixc("#FF9A7E", "#FFF1DC", .55 + co.y / 3.4 + .2 * n.y), .2)
    two(U(oval(-2.62, .12, .15, .25), oval(-1.95, .12, .15, .25), line([(-2.5, -.42), (-2.28, -.55), (-2.06, -.42)], [.03, .07, .03], 10)), .66, "#4A2440", .02)
    two(U(circ(-2.98, -.22, .17), circ(-1.6, -.22, .17)), .645, "#FF7A72", .01)
    fit(a, (8, 4, 1.32))


B = {"M7_Banana": m7banana, "M7_Apple": m7apple, "M7_Worm": m7worm, "B7_Ledge": ledge(10, 3), "B7_LedgeShort": ledge(5.5, 8), "B7_Knot": knot, "B7_Carving": carving, "B7_Beetle": beetle, "B7_Pecker": pecker,
     "B7_Sap": sap, "B7_Snail": snail, "S7_Chart": chart, "S7_DiscSun": disc("#B93A30", "#F2705A", d_sun), "S7_DiscMoon": disc("#4F86C9", "#A5D2F5", d_moon), "S7_DiscRose": disc("#0E6F72", "#2FB5A8", d_rose),
     "S7_DiscEye": disc("#4B2C92", "#8E66DE", d_eye), "S7_Spike": spiketooth, "S7_Comet": starcomet}
put = lambda n, x=0, y=0, z=0: (n, T((x, y, z)))
far = ((0, 0, -116), (0, 0, 0), 36)
HERO = {"chart": ((1500, 980), [([put("S7_Chart")], *far), ([put("S7_Chart"), put("S7_DiscSun", 30, -10), put("S7_DiscMoon", 8, 2), put("S7_DiscRose", -14, -8), put("S7_DiscEye", -32, 6), put("S7_Spike", -3, -14), put("S7_Comet", 18, 18), put("B7_Beetle", 30, -5)], *far)]),
        "discs": ((640, 640), [([put("S7_Disc" + n)], (0, 0, -20), (0, 0, 0), 32) for n in ("Sun", "Moon", "Rose", "Eye")]),
        "banana": ((1000, 760), [([put("M7_Banana")], eye, (0, -14, 0), 42) for eye in ((30, 40, -120), (0, -10, -130), (-50, 60, 90))]),
        "bark": ((1300, 900), [([put("B7_Carving", 0, 11, 1.4), put("B7_Knot", -9, 9, 3), put("B7_Pecker", 8.5, 5, 3), put("B7_Beetle", -2, 0), put("B7_Snail", 7.4, 4), put("B7_Sap", 2.6, 7, -2)]
                                + [(n, T((0, y, 15)) @ T(r=(0, q, 0)) @ T((0, 0, -15))) for n, y, q in (("B7_Ledge", 0, 0), ("B7_LedgeShort", 2, -36), ("B7_Ledge", 4, 42))], (0, 7, -44), (0, 7, 0), 34)]),
        "apple": ((1000, 760), [([put("M7_Apple")], (48, 34, -62), (0, 1, 0), 36), ([put("M7_Apple"), ("M7_Worm", T((-18.6, 0, 0), (0, -25, 60)))], (-70, 14, -42), (0, 1, 0), 36)])}

if __name__ == "__main__":
    kit.sheet, kit.Asset = sheet, Toy
    pack("W7_Two", B, cols=4 if ONLY else 8)
    for name, (size, shots) in HERO.items():
        if not ONLY or {n for s in shots for n, _ in s[0]} <= ONLY:
            stage(os.path.join(SHOTS, f"W7_Two_{name}.png"), shots, None, size)

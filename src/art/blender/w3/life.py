"""W5_Life: what moves, what breaks and what lives under water. Fish swim toward -z and are cut at the tail joint (the origin), so the tail is
its own asset and can beat. Breakable things come as single pieces; the world builders stack them and Smash throws them about."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

WHITE, INK = "#FFFFFF", "#1B1714"


def soft(a, ao=2.0):
    a.ao, a.ao_amt, a.ground = ao, .4, False


def mixc(a, b, k):
    k = max(0, min(1, k))
    return rgb(a) * (1 - k) + rgb(b) * k


def fishbody(L, prof, seg=34, n=44):
    """prof(s) -> (half height, half width, centre y), s = 0 nose .. 1 tail joint."""
    def f(u, v):
        s = v
        h, w, y = prof(s)
        k = min(1, (1 - s) / .07) ** .5 if s > .93 else 1          # rounded off at the tail joint
        h, w = h * k, w * k
        t = 2 * math.pi * u
        c, d = math.cos(t), math.sin(t)
        return (w * math.copysign(abs(c) ** .92, c), y + h * d, -L * (1 - s))
    return grid(f, seg, n, closed_u=True)


def fin(pts, thick=.07, cup=0.0, n=14):
    """Flat fin: pts = outline in (z, y); returns a thin two-sided sheet in the x = 0 plane, bowed sideways by `cup`."""
    P = [V((0, y, z)) for z, y in pts]
    c = sum(P, V((0, 0, 0))) / len(P)
    out = spline(P + [P[0]], n * 3 + 1)[:-1]
    bm = bmesh.new()
    for s in (-1, 1):
        mid = bm.verts.new(c + V((s * thick + cup, 0, 0)))
        inner = [bm.verts.new(c.lerp(p, .6) + V((s * thick * .9 + cup * .6, 0, 0))) for p in out]
        rim = [bm.verts.new(p + V((s * .012, 0, 0))) for p in out]
        for k in range(len(out)):
            j = (k + 1) % len(out)
            for q in ((mid, inner[k], inner[j]), (inner[k], rim[k], rim[j], inner[j])):
                bm.faces.new(q if s > 0 else q[::-1])
    return bm


def rays(base, edge, y0, y1, k=9):
    return lambda co, n: mixc(base, edge, (co.y - y0) / (y1 - y0)) * (.9 + .1 * math.cos(k * math.atan2(co.y, co.z + .3)))


def eyes(a, x, y, z, r, lid=None, look=-.1):
    """Side eyes with the family stare."""
    for s in (-1, 1):
        a.ball((s * x, y, z), (r * .55, r, r), "Plain", WHITE, sub=3, glow=True)
        a.ball((s * (x + r * .42), y - r * .06, z + look * r), (r * .22, r * .56, r * .56), "Plain", INK, sub=2, glow=True)
        a.ball((s * (x + r * .6), y + r * .2, z + look * r - r * .18), (r * .08, r * .16, r * .16), "Plain", WHITE, sub=2, glow=True)
        if lid:
            bm = bmesh.new()
            bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1)
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, .12, 0), plane_no=(0, 1, .12), clear_inner=True)
            bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary])
            a.add(bm, "Plain", lid, T((s * x, y, z), (0, 0, 0), (r * .64, r * 1.1, r * 1.1)), sharp=80)


def belly(p, h, w, y=0.0, k=.8):
    """A simple fish outline: fat in front of the middle, pinched at the tail."""
    def f(s):
        e = math.sin(math.pi * min(1, s ** p * .93 + .0)) ** k if s > 0 else 0
        return max(.02, h * e + (.2 * h if s > .9 else 0) * (s - .9) * 10 * .35), max(.02, w * e + .12 * w * s), y
    return f


def clown(a):
    soft(a)
    def col(co, n):
        z = co.z + .1 * math.sin(co.y * 2)
        for c, w in ((-3.05, .3), (-1.75, .36), (-.35, .16)):
            d = abs(z - c)
            if d < w: return rgb(WHITE)
            if d < w + .12: return rgb(INK)
        return mixc("#FF7A1C", "#FFA63D", .5 - co.y * .5)
    a.add(fishbody(4.2, belly(.62, 1.15, .74)), "Plain", col, sharp=80)
    edge = lambda co, n: rgb(INK) if co.y > 1.62 or co.y < -1.6 else rgb("#FF8A28")
    a.add(fin([(-3, .95), (-2.4, 1.75), (-1.6, 1.5), (-1, 1.8), (-.4, .8), (-1.6, .7)]), "Plain", edge, sharp=60)
    a.add(fin([(-1.8, -.9), (-1.2, -1.75), (-.5, -1.2), (-.5, -.6)]), "Plain", edge, sharp=60)
    for s in (-1, 1):
        a.add(fin([(0, 0), (.5, .5), (1.15, .2), (1, -.45), (.3, -.35)], .06), "Plain", "#FF9A38", T((s * .66, -.25, -2.5), (0, s * 34, 0)), sharp=60)
    eyes(a, .6, .28, -3.42, .34, "#FF8A28")


def tail(col, size=1.0, fork=.3):
    def f(a):
        soft(a)
        o = [(-.2, .28), (.6, .8), (1.5, 1.35), (1.5 - fork * 1.6, 0), (1.5, -1.35), (.6, -.8), (-.2, -.28)]
        a.add(fin([(z * size, y * size) for z, y in o], .08 * size), "Plain", lambda co, n: mixc(col[0], col[1], co.z / (1.5 * size)) * (.88 + .12 * math.cos(co.y * 9 / size)), sharp=60)
    return f


def tang(a):
    soft(a)
    col = lambda co, n: rgb("#0E1B4D") if abs(co.y - .25 - .3 * math.sin(co.z * 1.1)) < .3 and -3.1 < co.z < -.2 else mixc("#1E6BFF", "#49A4FF", .5 + co.y * .4)
    a.add(fishbody(4.4, belly(.7, 1.35, .48)), "Plain", col, sharp=80)
    a.add(fin([(-3.4, .95), (-2.2, 1.85), (-.8, 1.45), (-.1, .5), (-1.6, .8)]), "Plain", rays("#1E6BFF", "#0E1B4D", .9, 1.8), sharp=60)
    a.add(fin([(-3, -.95), (-1.9, -1.8), (-.6, -1.3), (-.1, -.45), (-1.6, -.8)]), "Plain", "#174FCB", sharp=60)
    for s in (-1, 1):
        a.add(fin([(0, 0), (.6, .4), (1.2, 0), (.6, -.4)], .05), "Plain", "#FFD43F", T((s * .44, -.1, -2.7), (0, s * 30, 0)), sharp=60)
    eyes(a, .36, .32, -3.55, .32, "#2C78FF")


def angel(a):
    soft(a)
    col = lambda co, n: rgb(INK) if min(abs(co.z + c) for c in (3.0, 1.75, .5)) < .17 else mixc("#FFE27A", "#FFF6D8", .5 + co.y * .3)
    a.add(fishbody(3.7, belly(.72, 1.75, .42)), "Plain", col, sharp=80)
    for s in (-1, 1):
        a.add(fin([(-2.4, s * 1.3), (-1.5, s * 2.6), (-.1, s * 4.1), (-.5, s * 2.2), (-.2, s * .7), (-1.4, s * 1.1)]), "Plain", rays("#FFE27A", "#F2B92E", 1, 4), sharp=60)
        a.tube(spline([(s * .2, -1.35, -2.3), (s * .28, -2.6, -2), (s * .2, -3.8, -1.2)], 8), [.07, .05, .02], "Plain", "#FFF0B8", sides=6)
        a.add(fin([(0, 0), (.5, .35), (1, 0), (.5, -.35)], .05), "Plain", "#FFF0B8", T((s * .38, -.1, -2.2), (0, s * 34, 0)), sharp=60)
    eyes(a, .3, .34, -2.95, .32, "#FFE27A")


def puffer(a):
    soft(a)
    R = 1.55
    col = lambda co, n: mixc("#F2EBD3", "#E0B04A", .55 + co.y * .6) * (.82 if math.sin(co.x * 7 + 1) * math.sin(co.z * 6) * math.sin(co.y * 5 + 2) > .28 and co.y > -.2 else 1)
    a.add(fishbody(3.4, lambda s: (max(.03, R * math.sin(math.pi * min(1, s * .9 + .02)) ** .55), max(.03, R * .98 * math.sin(math.pi * min(1, s * .9 + .02)) ** .55), 0)), "Plain", col, sharp=80)
    for i in range(46):
        y = 1 - (i + .5) * 2 / 46
        t = i * 2.39996
        h = math.sqrt(1 - y * y)
        d = V((h * math.cos(t), y, h * math.sin(t)))
        if d.z < -.8:
            continue
        c = V((0, 0, -1.72)) + d * (R * .95)
        a.cyl(c, c + d * .42, .1, "Plain", "#FFF6DC", r2=.01, seg=6, bev=0)
    for s in (-1, 1):
        a.add(fin([(0, 0), (.4, .5), (1.05, .35), (1.05, -.35), (.4, -.5)], .06), "Plain", "#F0C45A", T((s * 1.45, 0, -1.6), (0, s * 46, 0)), sharp=60)
    a.add(fin([(-.9, 1.1), (-.5, 1.75), (0, 1.5), (-.1, .7)]), "Plain", "#E0B04A", sharp=60)
    eyes(a, .92, .52, -2.72, .42, "#E0B04A", -.45)
    a.ball((0, -.18, -3.36), (.3, .16, .12), "Plain", "#C9836A", sub=2)
    a.ball((0, -.18, -3.46), (.17, .06, .06), "Plain", "#5B2A20", sub=2)


def piranha(a):
    """All jaw. The lower one sticks out."""
    soft(a)
    col = lambda co, n: mixc("#E8442E", "#2F7D6B", (co.y + .75) / .9) * (1 + .08 * math.sin(co.z * 8) * math.sin(co.y * 8))
    a.add(fishbody(4.4, belly(.55, 1.5, .82)), "Plain", col, sharp=80)
    jaw = bmesh.new()
    bmesh.ops.create_icosphere(jaw, subdivisions=3, radius=1)
    bmesh.ops.bisect_plane(jaw, geom=jaw.verts[:] + jaw.edges[:] + jaw.faces[:], plane_co=(0, .05, 0), plane_no=(0, 1, 0), clear_outer=True)
    bmesh.ops.holes_fill(jaw, edges=[e for e in jaw.edges if e.is_boundary])
    a.add(jaw, "Plain", lambda co, n: rgb("#8E1F22") if n.y > .6 else rgb("#E8442E"), T((0, -.55, -3.6), (14, 0, 0), (.86, .72, 1.12)), sharp=50)
    for k in range(9):
        t = math.pi * (k / 8)
        x, z = .74 * math.cos(t), -3.6 - .98 * math.sin(t)
        a.cyl((x, -.36 + .1 * math.sin(t), z), (x * .96, .12 + .12 * math.sin(t), z + .03), .13, "Plain", WHITE, r2=.015, seg=5, bev=0)
        if 0 < k < 8:
            a.cyl((x * .84, .18, z * .985), (x * .84, -.26, z * .99), .1, "Plain", WHITE, r2=.015, seg=5, bev=0)
    a.add(fin([(-2.6, 1.3), (-1.9, 2.3), (-1, 1.9), (-.4, .9), (-1.5, 1)]), "Plain", rays("#2F7D6B", "#163F37", 1.2, 2.3), sharp=60)
    a.add(fin([(-1.8, -1.2), (-1.1, -1.95), (-.3, -1), (-.8, -.8)]), "Plain", "#B8321F", sharp=60)
    for s in (-1, 1):
        a.add(fin([(0, 0), (.6, .45), (1.2, .1), (.7, -.5)], .06), "Plain", "#E8442E", T((s * .78, -.2, -2.3), (0, s * 32, 0)), sharp=60)
        a.add(box((.1, .16, .85), .04), "Plain", "#163F37", T((s * .83, .98, -3.3), (28, 0, s * 8)))       # furious brow
    eyes(a, .68, .56, -3.3, .36, None, -.3)


def bananafish(a):
    """It is a banana. It has fins. Nobody asks."""
    soft(a)
    L = 4.6
    P = [V((0, .55 - .95 * math.sin(math.pi * s) * .9, -L * s)) for s in [k / 22 for k in range(23)]]
    R = [.34, .62, .78, .84, .84, .78, .62, .36]
    a.add(tube(P, R, 14, wob=lambda u, t: 1 + .05 * math.cos(5 * t)), "Plain", lambda co, n: mixc("#FFD01F", "#FFE36B", .5 + co.y * .5), sharp=70)
    a.cyl((0, .5, -L + .05), (0, .78, -L - .42), .24, "Plain", "#5A3A1E", r2=.2, seg=10)
    a.add(fin([(-3.3, .35), (-2.4, 1.6), (-1.1, .9), (-1.3, .2)]), "Plain", rays("#FFC400", "#F08A1C", .4, 1.5), sharp=60)
    for s in (-1, 1):
        a.add(fin([(0, 0), (.6, .5), (1.3, .1), (.6, -.5)], .06), "Plain", "#FFB020", T((s * .72, -.5, -2.6), (0, s * 36, 0)), sharp=60)
    eyes(a, .56, .0, -3.85, .36, "#F2C21A")


def jelly(a):
    soft(a)
    a.add(lathe([(0, 1.7), (.7, 1.62), (1.3, 1.25), (1.62, .6), (1.66, .1), (1.5, -.12), (1.35, .05), (1.2, .6), (.7, 1.05), (0, 1.2)], 30,
                lambda c: V((c.x, c.y + (.12 * math.cos(8 * math.atan2(c.z, c.x)) if c.y < .2 else 0), c.z))), "Plain", lambda co, n: mixc("#FF8FC2", "#FFD6EC", co.y / 1.6), sharp=80)
    for k in range(8):
        t = 2 * math.pi * k / 8
        a.tube(spline([(1.25 * math.cos(t), 0, 1.25 * math.sin(t)), (1.05 * math.cos(t + .3), -1.5, 1.05 * math.sin(t + .3)), (1.3 * math.cos(t), -2.8, 1.3 * math.sin(t)), (.95 * math.cos(t - .3), -4.2 - (k % 3) * .5, .95 * math.sin(t - .3))], 14), [.1, .07, .02], "Plain", "#FFC2E2", sides=6)
    for k in range(4):
        t = 2 * math.pi * k / 4 + .4
        a.tube(spline([(.35 * math.cos(t), .9, .35 * math.sin(t)), (.5 * math.cos(t + .8), -.8, .5 * math.sin(t + .8)), (.3 * math.cos(t), -2.4, .3 * math.sin(t))], 12), [.26, .2, .05], "Plain", "#FFE9F5", sides=7)


# ------------------------------------------------------------------ the sea floor
def branchcoral(a):
    rng = random.Random(3)
    def grow(p, d, r, n):
        q = p + d * (3.2 * r / .8 + 1.4)
        a.tube(spline([p, p.lerp(q, .5) + V((rng.uniform(-.3, .3), 0, rng.uniform(-.3, .3))), q], 6), [r, r * .78], "Plain", lambda co, n_: mixc("#E8446A", "#FF9DB0", co.y / 12), sides=8)
        if n == 0:
            a.ball(q, r * .85, "Plain", "#FFE1DC", sub=2)
            return
        for k in range(2 if n < 3 else 3):
            t = rng.uniform(0, 6.28)
            e = (d + V((math.cos(t), .25, math.sin(t))) * rng.uniform(.55, .85)).normalized()
            grow(q, e, r * .74, n - 1)
    grow(V((0, -.5, 0)), V((.05, 1, 0)), .95, 3)
    a.add(rock((5.5, 2.4, 5), 5, 2), "Rock", "#8F86A8")


def fancoral(a):
    rng = random.Random(8)
    def grow(p, t, r, n):
        L = rng.uniform(1.8, 2.5) * (.8 + n * .1)
        q = p + V((math.sin(t) * L, math.cos(t) * L, rng.uniform(-.12, .12)))
        a.tube([p, q], [r, r * .8], "Plain", lambda co, n_: mixc("#7B3FD6", "#D59BFF", co.y / 13), sides=6)
        if n:
            for s in (-1, 1):
                grow(q, t + s * rng.uniform(.28, .5), r * .8, n - 1)
    grow(V((0, -.4, 0)), 0, .5, 5)
    a.add(rock((4, 2, 3.4), 9, 2), "Rock", "#8F86A8")


def tubesponge(a):
    for i, (x, z, h, r) in enumerate(((0, 0, 9, 1.5), (2.6, .8, 6.4, 1.25), (-2.3, 1.1, 5, 1.15), (.6, -2.3, 7, 1.2), (-1.5, -1.6, 3.6, 1))):
        c = ["#FFB02E", "#FF8A3D", "#FFC95C"][i % 3]
        a.lathe([(0, -.6), (r * .72, -.6), (r * .82, h * .4), (r, h * .86), (r * 1.06, h), (r * .8, h + .12), (r * .68, h * .9), (r * .6, h * .55), (0, h * .5)], "Plain", lambda co, n, c=c, h=h: rgb(c) * (.72 + .3 * co.y / h) * (.94 + .06 * math.cos(9 * math.atan2(co.z, co.x))), p=(x, 0, z), r=(z * 3, 0, -x * 3), seg=20)


def braincoral(a):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=5, radius=1)
    g = lambda p: math.sin(9 * noise.noise(p * 1.5 + V((4, 1, 2))) * 2.2)
    cols = {}
    for v in bm.verts:
        k = g(v.co)
        v.co = V((v.co.x * 4.2, v.co.y * 3.1 if v.co.y > 0 else v.co.y * .8, v.co.z * 4)) * (1 + .035 * k)
    a.add(bm, "Plain", lambda co, n: mixc("#3FA58C", "#B7F0C9", .5 + .5 * g(V((co.x / 4.2, co.y / 3.1, co.z / 4)))), sharp=80)


def kelp(a):
    rng = random.Random(21)
    for i in range(5):
        t = i * 1.3
        x, z, h = 1.8 * math.cos(t) * (i > 0), 1.8 * math.sin(t) * (i > 0), rng.uniform(15, 24)
        def stem(u, i=i, x=x, z=z, h=h):
            return V((x + 1.2 * math.sin(u * 5 + i), u * h, z + .9 * math.cos(u * 4 + i * 2)))
        a.tube([stem(k / 18) for k in range(19)], [.24, .12], "Plain", "#4C7A2E", sides=6)
        for k in range(2, 18):
            p, s = stem(k / 18), (-1) ** k
            L = rng.uniform(2.2, 3.2) * (1.15 - k / 26)
            d = V((s * math.cos(i + k * .4), .55, s * math.sin(i + k * .4))).normalized()
            side = d.cross(V((0, 1, 0))).normalized()
            a.add(grid(lambda u, v, p=p, d=d, side=side, L=L: p + d * (u * L) + side * ((v - .5) * .95 * math.sin(math.pi * min(1, u * .95 + .05)) ** .7) + V((0, .25 * math.sin(v * 12 + u * 5) * u - .4 * u * u, 0)), 6, 3, .05), "Plain",
                  lambda co, n, h=h: mixc("#4F8A34", "#B5D65A", co.y / 22), sharp=80)
            if k % 4 == 0:
                a.ball(p + d * .4, .28, "Plain", "#D6E07A", sub=2)


def anemone(a):
    a.lathe([(0, 0), (2, 0), (1.7, .8), (1.9, 1.7), (0, 1.6)], "Plain", "#A8406E", seg=20)
    for i in range(34):
        u = (i + .5) / 34
        t, r = i * 2.39996, 1.7 * math.sqrt(u)
        x, z = r * math.cos(t), r * math.sin(t)
        e = V((x * 1.75, 4.4 - 1.5 * u, z * 1.75))
        a.tube(spline([(x, 1.5, z), (x * 1.2, 2.9, z * 1.2), e], 7), [.2, .15], "Plain", lambda co, n: mixc("#F2679A", "#FFD3C2", (co.y - 1.6) / 3), sides=6)
        a.ball(e, .24, "Plain", "#FFF1D8", sub=2)


def castle(a):
    """Tank ornament: a little ruined keep with a gate big enough to swim through."""
    st = lambda co, n: rgb("#C9BCA6") * (.9 + .1 * (1 if (int(co.y / 1.5 + 99) + int((co.x + co.z) / 2.4 + 99 + .5 * (int(co.y / 1.5 + 99) % 2))) % 2 else 0))
    for s in (-1, 1):
        a.cyl((s * 7.4, -1, 0), (s * 7.4, 17, 0), 3.2, "Rock", st, r2=2.9, seg=20, bev=.3)
        a.lathe([(3.5, 0), (3.6, 1.6), (3.1, 1.6), (3, .6), (0, .6)], "Rock", st, p=(s * 7.4, 17, 0), seg=20)
        for k in range(8):
            t = 2 * math.pi * k / 8
            a.box((s * 7.4 + 3.3 * math.cos(t), 19.2, 3.3 * math.sin(t)), (1.3, 1.6, 1.3), "Rock", st, r=(0, -math.degrees(t), 0), bev=.25)
        a.box((s * 7.4, 10.5, 3), (1, 3, .5), "Plain", "#3A4560", bev=.3)
    def arch(u, v):
        t = math.pi * u
        r = 4.3 + 3.4 * v
        return (r * math.cos(t) * (1 if v < .5 else .98), 7.4 + r * math.sin(t) * .9, 0)
    a.add(grid(lambda u, v: V(arch(u, v)) + V((0, 0, 1.5)), 22, 3, 3), "Rock", st, sharp=50)
    for s in (-1, 1):
        a.box((s * 5.1, 3.4, 0), (1.5, 8.6, 3), "Rock", st, bev=.25)
    a.cyl((7.4, 18, 0), (7.4, 27, 0), .25, "Plain", "#7A5132", seg=8)
    a.add(grid(lambda u, v: (7.6 + 5 * u, 26.4 - 1.6 * u - (3.2 - 3.0 * u) * v, .5 * math.sin(u * 6)), 12, 4, .08), "Weave", "#FF5F57", sharp=80)


def chest(a):
    for z in (-2.6, 2.6):
        a.box((0, 2, z), (9, 4, .5), "Wood", "#A9713F", bev=.12, cuts=3)
    for x in (-4.3, 4.3):
        a.box((x, 2, 0), (.5, 4, 5.4), "Wood", "#A9713F", bev=.12, cuts=3)
    a.box((0, .3, 0), (9, .6, 5.4), "Wood", "#7A5132", bev=.1)
    for x in (-3.2, 0, 3.2):
        a.box((x, 2, 0), (.8, 4.2, 6), "Bronze", "#C9973F", bev=.12)
    rng = random.Random(4)
    for k in range(40):
        a.cyl((rng.uniform(-3.6, 3.6), 3.4 + rng.uniform(0, .9), rng.uniform(-2, 2)), (0, 0, 0), .01, "Plain", "#FFD43F", seg=3, bev=0) if False else None
        t = (rng.uniform(-60, 60), rng.uniform(0, 360), rng.uniform(-60, 60))
        a.add(lathe([(0, 0), (.62, 0), (.62, .18), (0, .18)], 14), "Plain", ["#FFD43F", "#FFC21C", "#FFE27A"][k % 3], T((rng.uniform(-3.6, 3.6), 3.2 + rng.uniform(0, 1.1), rng.uniform(-1.9, 1.9)), t), sharp=40)


def chestlid(a):
    """Hinged along its back edge (the origin)."""
    a.add(grid(lambda u, v: ((v - .5) * 9, 2.1 * math.sin(math.pi * u), -2.75 + 2.75 * math.cos(math.pi * u)), 12, 6, .45), "Wood", "#A9713F", sharp=50)
    for x in (-3.2, 0, 3.2):
        a.add(grid(lambda u, v, x=x: (x + (v - .5) * .9, 2.28 * math.sin(math.pi * u) - .05, -2.75 + 2.92 * math.cos(math.pi * u)), 12, 2, .2), "Bronze", "#C9973F", sharp=50)
    a.box((0, -.2, -5.7), (1.3, 1.7, .4), "Bronze", "#FFD26B", bev=.15)


# ------------------------------------------------------------------ things that break
def cup(stripe):
    def f(a):
        """Party cup, upside down. 8 high."""
        c = lambda co, n: rgb(WHITE) if co.y < 1.0 or 5.0 < co.y < 5.5 else rgb(stripe) * (1 + .05 * math.cos(22 * math.atan2(co.z, co.x)))
        a.lathe([(3.2, 0), (3.5, .05), (3.55, .35), (3.3, .55), (3.27, .98), (3.268, 1.02), (2.91, 4.98), (2.907, 5.02), (2.875, 5.48), (2.872, 5.52), (2.75, 7.6), (2.6, 8), (2.2, 8), (2.1, 7.6), (0, 7.6)], "Plain", c, seg=26, sharp=50)
    return f


def brick(col, n=4):
    def f(a):
        """Toy brick: n x 2 studs, 9 wide per four, 4.6 high."""
        w = n * 2.3
        a.box((0, 2, 0), (w - .12, 4, 4.5), "Plain", col, bev=.22)
        for i in range(n):
            for z in (-1.15, 1.15):
                a.cyl((-w / 2 + 1.15 + i * 2.3, 3.9, z), (-w / 2 + 1.15 + i * 2.3, 4.75, z), .72, "Plain", col, seg=16, bev=.12)
    return f


def pot(a):
    a.lathe([(0, 0), (1.6, 0), (2.6, 1.6), (2.78, 2.38), (2.785, 2.42), (2.89, 3.53), (2.885, 3.57), (2.3, 4.9), (1.6, 5.5), (1.65, 5.9), (2.1, 6.2), (2, 6.5), (1.4, 6.4), (1.2, 5.6), (0, 5)], "Plain",
            lambda co, n: rgb("#F3E0BE") if 2.4 < co.y < 3.55 else rgb("#C8683F"), seg=28, sharp=50)


def plank(a):
    """A rotten board, 17 x 3.6, split at one end, with two nails and a crack down it."""
    bm = box((17, 3.6, .9), .12, 1.4)
    for v in bm.verts:
        v.co.y += .18 * noise.noise(v.co * .4) + (.5 * math.sin(v.co.x * 2) * .3 if abs(v.co.x) > 7.6 else 0)
        v.co.x += (.7 * math.sin(v.co.y * 4) if abs(v.co.x) > 8 else 0)
        v.co.z += .12 * noise.noise(v.co * .8 + V((3, 0, 0)))
    a.add(bm, "Plain", lambda co, n: mixc("#8A6B4A", "#B79A6C", .5 + .5 * noise.noise(V((co.x * .25, co.y * 2.4, 1)))) * (.5 if abs(co.y - .5 * math.sin(co.x * .7)) < .14 and abs(co.x) < 6 else 1), sharp=40)
    for x in (-7, 7):
        a.ball((x, 0, .5), (.28, .28, .16), "Bronze", "#6B6258", sub=2)
    for k in range(3):
        a.ball((-4 + k * 3.6, 1.7, .2), (.9, .4, .5), "Moss", "#7FA34A", sub=2)


def boulderbit(seed, w):
    def f(a):
        a.add(rock((w, w * .86, w * .8), seed, 3, .25), "Rock", lambda co, n: mixc("#7E7690", "#B9B0C8", .5 + .5 * n.y) * (1 if abs(noise.noise(co * .55 + V((seed, 0, 0)))) > .05 else .42))
    return f


def spitter(a):
    """A pitcher plant, veined like the real ones. You hop in, it thinks about it, it disagrees. 11 high, mouth 4.4 wide, open side up and a little forward."""
    bulb = bmesh.new()
    bmesh.ops.create_icosphere(bulb, subdivisions=4, radius=1)
    def col(co, n):
        vein = abs(math.sin(4.5 * math.atan2(co.z, co.x) + .7 * math.sin(co.y * 1.1)))  # nine veins, wandering up to the lips
        return rgb("#8E2F5C") if vein < .13 + .03 * (co.y - 1) else mixc("#7FA83A", "#FFD257", (co.y - .5) / 6)
    bmesh.ops.bisect_plane(bulb, geom=bulb.verts[:] + bulb.edges[:] + bulb.faces[:], plane_co=(0, .8, 0), plane_no=(0, 1, 0), clear_outer=True)
    a.add(bulb, "Plain", col, T((0, 5, 0), (0, 0, 0), 4.2), sharp=80)
    a.add(lathe([(2.6, 8.3), (2.2, 6.4), (1.4, 5), (0, 4.6)], 30), "Plain", "#4A0F14", sharp=80)
    a.add(tube([(2.75 * math.cos(t), 8.5, 2.75 * math.sin(t)) for t in [2 * math.pi * k / 34 for k in range(34)]], .72, 12, closed=True), "Plain", "#C9486F", sharp=80)
    for k in range(7):
        t = 2 * math.pi * k / 7
        d, sd = V((math.cos(t), 0, math.sin(t))), V((-math.sin(t), 0, math.cos(t)))
        L = 8.5 if k % 2 else 7
        a.add(grid(lambda u, v, d=d, sd=sd, L=L: d * (1.4 + L * u) + sd * ((v - .5) * 4.2 * math.sin(math.pi * min(1, .12 + u * .88)) ** .8) + V((0, .5 + 3.4 * math.sin(math.pi * u * .86) - .7 * abs(v - .5) * 2 * u, 0)), 14, 6, .16), "Plain",
              lambda co, n: mixc("#2F7A35", "#9BD24F", math.hypot(co.x, co.z) / 9), sharp=80)
    for s in (-1, 1):
        a.ball((s * 1.5, 6.4, -3.6), (.85, .95, .5), "Plain", WHITE, sub=3, glow=True)
        a.ball((s * 1.5 + .15, 6.3, -4.02), (.36, .42, .16), "Plain", INK, sub=2, glow=True)


# ------------------------------------------------------------------ the computer
def laptop(a):
    """46 wide, 31 deep, screen 46 x 31 leaning back. The keys you jump on and the picture on the screen are Studio parts."""
    SH, DK = "#8C93A3", "#2B303B"
    a.add(box((46, 2, 31), .8, 6), "Plain", SH, T((0, 1, 0)), sharp=45)
    a.box((0, 1.95, -3.2), (43, .24, 18.6), "Plain", DK, bev=.1)                      # keyboard well
    for c in range(14):
        a.box((-18.9 + c * 2.9, 2.25, -11), (2.4, .5, 1.7), "Plain", "#3D4452", bev=.18)
    for x in (-21.6, 21.6):                                                        # speakers either side
        for k in range(6):
            a.box((x * .985, 2.05, -10 + k * 2.6), (.5, .2, 1.6), "Plain", DK, bev=.08)
    a.box((0, 2.0, 11), (14, .16, 6.6), "Plain", "#7A8192", bev=.06)
    m = T((0, 2.2, -14.6), (-13, 0, 0))
    a.add(box((46, 31, 1.5), .7, 6), "Plain", SH, m @ T((0, 15.6, -.8)), sharp=45)
    a.add(box((43.6, 28.4, .3), .1), "Plain", "#14161C", m @ T((0, 15.9, .06)))
    a.add(text("KEVIN", 1.5, .1), "Plain", "#B9C0CE", m @ T((0, .85, .2)), sharp=30)
    a.add(tube([(1.4 * math.cos(t), 20 + 1.4 * math.sin(t), 0) for t in [math.pi * (1.1 + .9 * k / 10) for k in range(11)]], [.1, .75, .75, .1], 8), "Plain", "#FFD43F", m @ T((0, -2, -1.75)))   # banana on the lid
    for s in (-1, 1):
        a.cyl((s * 15 - 2, 2.1, -14.9), (s * 15 + 2, 2.1, -14.9), .9, "Plain", DK, seg=14)
    rng = random.Random(2)                                                          # stickers, crumbs: somebody lives here
    a.add(star5_(2.2), "Plain", "#FF7A70", T((-18.5, 2.02, 10.6), (-90, 20, 0)), sharp=20)
    a.ball((18.6, 2.05, 11), (2.1, .08, 2.1), "Plain", "#5BF2DA", sub=2)
    for _ in range(7):
        a.ball((rng.uniform(-20, 20), 2.2, rng.uniform(5, 14)), rng.uniform(.14, .3), "Plain", "#D9A45C", sub=1)


def star5_(r):
    bm = bmesh.new()
    ring_ = [bm.verts.new((math.sin(math.pi * k / 5) * r * (1 if k % 2 == 0 else .5), math.cos(math.pi * k / 5) * r * (1 if k % 2 == 0 else .5), .06)) for k in range(10)]
    c = bm.verts.new((0, 0, .1))
    for k in range(10):
        bm.faces.new((ring_[k], c, ring_[(k + 1) % 10]))
    bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    return bm


def sign(kind):
    def f(a):
        """Wooden sign on a post. fish = something down there bites; dive = come in, it is lovely."""
        a.cyl((0, -1, 0), (.3, 9, 0), .6, "Plain", "#8A6248", r2=.5, seg=10)
        col = "#E9574A" if kind == "fish" else "#3FB7C9"
        a.add(box((11, 7.4, .9), .5, 1.6), "Plain", lambda co, n: rgb("#C99A63") * (.92 + .08 * math.sin(co.y * 5 + noise.noise(co) * 2)), T((0, 10.5, .7), (0, 0, -3)))
        m = T((0, 10.5, 1.2), (0, 0, -3))
        if kind == "fish":                                                          # a fish skeleton, obviously
            a.add(box((5.4, .4, .2), .1), "Plain", "#FFF6E0", m @ T((.2, 0, 0)))
            for k in range(4):
                a.add(box((.36, 2.8 - k * .4, .2), .1), "Plain", "#FFF6E0", m @ T((-.6 + k * 1.05, 0, 0), (0, 0, 12)))
            a.ball(m @ V((-3, 0, 0)), (1.5, 1.35, .18), "Plain", "#FFF6E0", sub=3)
            a.ball(m @ V((-3.3, .3, .16)), (.4, .4, .1), "Plain", col, sub=2)
            for s in (-1, 1):
                a.add(box((1.7, .4, .2), .1), "Plain", "#FFF6E0", m @ T((3.5, s * .5, 0), (0, 0, s * 38)))
        else:
            for y in (-2, -.7):
                a.add(tube([(-4 + 8 * k / 24, y + .42 * math.sin(k / 24 * math.pi * 5), 0) for k in range(25)], .26, 6), "Plain", "#FFF6E0", m)
            a.add(box((.7, 2.6, .24), .1), "Plain", col, m @ T((0, 1.9, 0)))
            for s in (-1, 1):
                a.add(box((.7, 1.8, .24), .1), "Plain", col, m @ T((s * .55, .95, 0), (0, 0, s * 42)))
    return f


B = {"F5_Clown": clown, "F5_ClownTail": tail(("#FF7A1C", "#FFC07A"), .95, .1), "F5_Tang": tang, "F5_TangTail": tail(("#1E6BFF", "#FFD43F"), 1.05, .5), "F5_Angel": angel, "F5_AngelTail": tail(("#FFE27A", "#FFF6D8"), .9, .35),
     "F5_Puffer": puffer, "F5_PufferTail": tail(("#E0B04A", "#F7DF9C"), .62, .05), "F5_Piranha": piranha, "F5_PiranhaTail": tail(("#2F7D6B", "#163F37"), 1.15, .45), "F5_Banana": bananafish, "F5_BananaTail": tail(("#FFC400", "#F08A1C"), .95, .3), "F5_Jelly": jelly,
     "C5_Branch": branchcoral, "C5_Fan": fancoral, "C5_Tube": tubesponge, "C5_Brain": braincoral, "C5_Kelp": kelp, "C5_Anemone": anemone, "C5_Castle": castle, "C5_Chest": chest, "C5_ChestLid": chestlid,
     "S5_CupRed": cup("#E8453C"), "S5_CupBlue": cup("#3F8CE8"), "S5_BrickRed": brick("#E5483F"), "S5_BrickBlue": brick("#2F7BE0"), "S5_BrickYellow": brick("#FFC933"), "S5_BrickGreen": brick("#3FAE5A", 2), "S5_Pot": pot, "S5_Plank": plank,
     "S5_RockA": boulderbit(2, 9), "S5_RockB": boulderbit(5, 7.4), "S5_RockC": boulderbit(11, 5.8), "P5_Spitter": spitter, "L5_Laptop": laptop, "S5_SignFish": sign("fish"), "S5_SignDive": sign("dive")}

if __name__ == "__main__":
    pack("W5_Life", B, cols=7)

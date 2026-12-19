"""W7_Deep: what lives and lies under the water of Tidepeel Isles, and the rule for every later sea. Three bands: sunny reef (pinks, limes, oranges), the blue
drop-off with the giant's lost things (kelp, violet), the dark trench (navy bodies, small cyan and magenta lights). Every coral runs through three hues:
dark and cool in the folds, saturated in the body, pale at the growing tips. Shared solids and emblems come from core6.py and isles6.py."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from isles6 import *
import kit
from mathutils.kdtree import KDTree

PINK3, ORANGE3, LIME3 = ("#6E1F66", "#FF5673", "#FFD2BE"), ("#8E2A58", "#FF7440", "#FFDDB8"), ("#0C6460", "#6CCB48", "#EEFFBE")
VIOLET3, AQUA3 = ("#2B1A66", "#8C4BE0", "#F4BEFF"), ("#0B4A72", "#1FB4C2", "#D2FFF2")
ORCHID3 = ("#2B1A66", "#C147D8", "#FFC6EC")
CYAN, MAGENTA = "#4DF3FF", "#FF4FD0"
TAU = 2 * pi


# ------------------------------------------------------------------ colour and surface
def ramp(t, *c):
    t = clamp(t) * (len(c) - 1)
    i = min(int(t), len(c) - 2)
    return mixc(c[i], c[i + 1], t - i)


def cells(co, s):
    """Distance to the nearest of a cloud of points about s apart: 0 in the middle of a nub, .7 and more in the crease between two."""
    return noise.voronoi(V(co) / s)[0][0]


def swell(bm, f):
    """Pushes a closed surface out along its normals by f(co)."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    if bm.calc_volume(signed=True) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    bm.normal_update()
    for v, d in [(v, v.normal * f(v.co)) for v in bm.verts]:
        v.co += d
    return bm


def stub(P, R, sides=14, n=14):
    """Fat finger with a round end. P foot first, R radii along it."""
    P, R = spline(P, n), lerpr(R, n)
    d, r, e = (P[-1] - P[-2]).normalized(), R[-1], P[-1]
    Q = (30, 58, 80) if sides > 8 else (40, 74)
    return tube(P + [e + d * r * sin(rad(t)) for t in Q], R + [r * cos(rad(t)) for t in Q], sides)


def coral(c, y0, y1, s=0.0):
    """Three-hue growth colour from y0 to y1; s = size of the nubs whose creases go dark."""
    return lambda co, n: ramp(.1 + .8 * (co.y - y0) / (y1 - y0) + (.42 * (.55 - cells(co, s)) if s else 0) + .1 * n.y, *c)


def seastone(algae=.5):
    """Limestone under water: indigo in the folds, rose in the body, cream where the light lands, sea-green felt on the ledges."""
    def f(co, n):
        b = .5 + .5 * sin(co.y * 1.05 + 1.8 * noise.noise(co * .1))
        c = ramp(.4 + .3 * n.y + .22 * b + .34 * noise.noise(co * .17), "#37307A", "#9A5FA6", "#F09C88", "#FFE6C4")
        g = clamp((n.y - .45) * 3) * clamp(algae + 1.2 * noise.noise(co * .22)) * (algae > 0)
        return c * (1 - g) + ramp(.5 + .6 * noise.noise(co * .8), "#1F8A7C", "#7FD6A0") * g
    return f


def on_skin(bm):
    """Ray caster over a mesh: f(origin, direction) -> (point, outward normal)."""
    tree = BVHTree.FromBMesh(bm)
    def f(o, d):
        d = V(d).normalized()
        p, n, _, _ = tree.ray_cast(V(o), d)
        assert p is not None, f"missed the rock from {tuple(o)}"
        return p, (n if n.dot(d) < 0 else -n)
    return f


def crust(a, p, n, r, c, seed=0, k=6):
    """Sponge growing on a rock: low fat cushions, each with a dark mouth."""
    rng = random.Random(seed)
    n = V(n).normalized()
    x = V((0, 1, .01)).cross(n).normalized()
    y = n.cross(x)
    for i in range(k):
        t, q = i * 2.39996 + seed, r * .62 * math.sqrt(i / k)
        o, s = V(p) + x * (q * 1.5 * cos(t)) + y * (q * 1.1 * sin(t)), r * rng.uniform(.34, .58)
        m = Matrix.Translation(o) @ aim(n) @ scl(s, s * rng.uniform(.7, 1.25), s)
        inv = m.inverted()
        a.add(lathe([(0, -.3), (1.1, -.3), (1.08, .12), (.76, .68), (.36, .86), (0, .42)], 9), "Plain",
              lambda co, nn, inv=inv: rgb(c[0]) * .7 if math.hypot((inv @ co).x, (inv @ co).z) < .34 else ramp(.25 + .75 * (inv @ co).y, *c), m, sharp=75, grad=0)


def antler(a, p, h, c, seed=0, levels=3, r=None, sides=6):
    """Branching coral, h tall."""
    rng = random.Random(seed)
    p, r = V(p), r or h * .085
    def grow(q, d, r, n):
        e = q + d * h * (.42 if n == levels else .3) * (1 if n else .7)
        a.add(stub([q, q.lerp(e, .5) + V((rng.uniform(-.04, .04) * h, 0, rng.uniform(-.04, .04) * h)), e], [r, r * .8], sides, 3), "Plain", coral(c, p.y, p.y + h), sharp=80, grad=0)
        if n:
            t0, m = rng.uniform(0, 6.28), 3 if n == levels else 2
            for k in range(m):
                t = t0 + k * TAU / m + rng.uniform(-.3, .3)
                grow(e - d * r * .5, (d + V((cos(t), .35, sin(t))) * rng.uniform(.5, .75)).normalized(), r * .78, n - 1)
    grow(p - V((0, h * .06, 0)), V((0, 1, 0)), r, levels)


def grass(a, p, h, n, c=("#0F5A4E", "#2FA05C", "#C9F08A"), seed=0, spread=.9):
    """Upright ribbon weed."""
    rng = random.Random(seed)
    p = V(p)
    for i in range(n):
        t, l = i * 2.39996 + seed, h * rng.uniform(.6, 1.05)
        d = V((cos(t), 0, sin(t)))
        P = [p + d * (spread * math.sqrt(i / n)) + V((0, l * k / 6 - .3, 0)) + d * (.16 * l * (k / 6) ** 2) + V((-d.z, 0, d.x)) * (.07 * l * sin(k * 1.35 + i)) for k in range(7)]
        a.add(blade(P, [.05 * h, .085 * h, .08 * h, .06 * h, .008 * h], .03 * h, (-d.z, 0, d.x), 0, 0, 6), "Leaf", lambda co, nn, l=l: ramp((co.y - p.y) / l, *c), sharp=75, grad=0)


def seastar(a, m, r, c=CORAL):
    """Small starfish; m puts it on a surface, +y out."""
    a.add(decal(star2(r, .42, r * .22), r * 1.2, r * .34, r * .2, h=r / 22, tol=r / 60, round_=2), "Plain", lambda co, n: rgb(c), m @ T(r=(-90, 0, 0)), sharp=60, grad=.1)
    for k in range(5):
        for j in (.28, .52):
            a.add(orb(6, 4), "Plain", SHELLC, m @ T(r=(0, 72 * k, 0)) @ T((0, r * .34, -r * j)) @ scl(r * .07, r * .05, r * .07), sharp=80, grad=0)


def mound(a, rx, rz, h, seed=0, mat="Sand", p=(0, 0, 0), y=-.6):
    """Low heap that a thing is sunk in, rippled."""
    f = lambda t: 1 + .09 * sin(3 * t + seed) + .05 * sin(5 * t + 2 * seed)
    rows = [[V((p[0] + rx * k * f(t) * cos(t), p[1] + y + (h - y) * v + .16 * sin(9 * k + 3 * sin(t * 2 + seed)) * (v > 0), p[2] + rz * k * f(t) * sin(t))) for t in [TAU * i / 40 for i in range(40)]]
            for k, v in ((1.0, 0), (.9, .16), (.74, .45), (.55, .74), (.34, .93), (.15, 1.0))]
    stone_ = seastone()
    a.add(loft(rows), mat, lambda co, n: ramp(.35 + .4 * n.y + .4 * noise.noise(co * .3) + .05 * co.y, "#C08F6E", "#F0D2A0", "#FFF0CE") if mat == "Sand" else stone_(co, n), sharp=70, grad=0)


# ------------------------------------------------------------------ the sunny reef
def plate(a, p, R, c, seed, lobes=9, tilt=(0, 0, 0), stalk=2.2, drop=3.0, nubs=34):
    """One storey of a table coral: funnel below, growth rings and a fat scalloped rim above."""
    f = lambda t: 1 + .055 * cos(lobes * t + seed) + .04 * sin(3 * t + seed * 2)
    G = [(stalk / R, -drop, 0), (.3, -drop * .62, 0), (.55, -drop * .36, 1), (.8, -.75, 1), (.96, -.35, 1), (1.0, .05, 1), (.985, .42, 1), (.93, .6, 1), (.86, .42, 1), (.78, .5, 1), (.68, .28, 1), (.58, .34, 1), (.45, .1, 1), (.22, 0, 0)]
    rows = [[V((R * k * (f(t) if w else 1) * cos(t), y + (.25 * cos(lobes * t + seed) * k * k if w else 0), R * k * (f(t) if w else 1) * sin(t))) for t in [TAU * i / 48 for i in range(48)]] for k, y, w in G]
    m = T(p, tilt)
    inv = m.inverted()
    def col(co, n):
        q = inv @ co
        k = math.hypot(q.x, q.z) / R
        if n.y < -.15:
            return ramp(.2 + .35 * k ** 3, *c) * (.86 + .14 * cos(24 * math.atan2(q.z, q.x)))
        return ramp(.16 + .8 * k ** 1.7 + .09 * cos(k * 34), *c)
    a.add(loft(rows), "Plain", col, m, sharp=75, grad=0)
    for i in range(nubs):                                                                         # this year's growth along the rim
        t = TAU * (i + .5 * (i % 2)) / nubs
        r, s = R * f(t) * (.95 if i % 2 else .82), R * (.068 if i % 2 else .05)
        a.add(dome(1.5, 1, 7, 2), "Plain", lambda co, n: ramp(.78 + .2 * n.y, *c), m @ T((r * cos(t), .42 + .22 * cos(lobes * t + seed), r * sin(t))) @ scl(s, s * .9, s), sharp=80, grad=0)


def table(a):
    a.ao = 5
    flute = lambda c: 1 + .1 * cos(8 * math.atan2(c.z, c.x))
    a.add(lathe([(0, -.5), (5.0, -.5), (4.6, .4), (3.3, 1.6), (2.6, 3.2), (2.5, 5.2), (3.0, 6.6), (3.8, 7.4), (0, 7.6)], 40, lambda c: V((c.x * flute(c), c.y, c.z * flute(c)))), "Plain",
          lambda co, n: ramp(.08 + .05 * co.y + 1.2 * (flute(co) - 1), *PINK3), sharp=70, grad=0)
    plate(a, (0, 9.1, 0), 11.4, PINK3, 1, 11, (2, 0, -2), 2.8, 2.6, 36)
    plate(a, (-4.6, 5.6, -2.6), 7.0, ORANGE3, 3, 8, (-5, 0, 6), 1.6, 2.4, 26)
    plate(a, (4.4, 3.7, 2.4), 6.2, PINK3, 5, 8, (4, 0, -7), 1.5, 2.2, 22)
    for i, (x, z, r, c) in enumerate(((3.4, -4.2, 1.5, LIME3), (-5.6, 3.2, 1.3, VIOLET3))):
        crust(a, (x, .1, z), (0, 1, 0), r * 1.5, c, i, 5)
    fit(a, (24, 10, 24), True)


def pillar(a):
    """Fat knobbly fingers, the tallest in the middle."""
    a.ao = 4
    for i, (x, z, h, r, lean) in enumerate(((0, .4, 26, 2.15, .4), (-2.7, -.9, 20.5, 1.9, 1.3), (2.6, -1.0, 17, 1.95, 1.4), (1.2, 2.7, 21.5, 1.8, 1.2), (-2.1, 2.5, 14, 1.8, 1.5), (.2, -3.3, 11, 1.75, 1.2), (4.0, 1.5, 8.2, 1.5, .7), (-4.1, .6, 7.2, 1.45, .5))):
        d = V((x, 0, z)).normalized() if i else V((.5, 0, -.3))
        P = [(x * .7, -.8, z * .7), (x, h * .35, z), (x + d.x * lean * .8 - .5 * sin(i), h * .7, z + d.z * lean * .8), (x + d.x * lean, h - r * 1.05, z + d.z * lean)]
        bm = swell(stub(P, [r * 1.05, r * .86, r, r * 1.08, r * .9], 16, int(h / 1.05) + 4), lambda co: .95 * (.6 - cells(co, 2.2)))
        a.add(bm, "Plain", lambda co, nn, h=h: ramp(.06 + .72 * clamp(co.y / h) ** 1.2 + .85 * (.5 - cells(co, 2.2)), *LIME3), sharp=85, grad=0)
    mound(a, 5.4, 5.2, 1.5, 3, "Rock")
    crust(a, (3.2, 1.0, -3.0), (.2, 1, -.3), 1.6, ORANGE3, 2, 4)
    fit(a, (11, 26, 11), True)


def seafan(a):
    """Veins are round in section and branch in one plane; the web between them is lace with real thickness."""
    a.ao, a.ao_amt = 2.5, .18
    rng = random.Random(14)
    inside = lambda x, y: (x / 12.2) ** 2 + ((y - 11.6) / 10.6) ** 2 < 1 - .07 * cos(9 * math.atan2(y - 9, x))
    segs = []
    def grow(p, t, r, n, L=2.6):
        q = p + V((sin(t), cos(t), 0)) * L
        if not inside(q.x, q.y):
            return
        segs.append((p, q, r, n))
        if n < 6:
            for s in (-1, 1):
                grow(q, t + s * rng.uniform(.2, .44) + t * .05, r * .8, n + 1, L * rng.uniform(.9, 1.04))
    for t in (-.95, -.32, .34, .98):
        grow(V((0, 1.6, 0)), t, .72, 1, 3.6)
    P = np.array([[p.x, p.y] for p, _, _, _ in segs])
    E = np.array([[q.x, q.y] for _, q, _, _ in segs]) - P
    def vein(u, v):
        t = np.clip(((u - P[:, 0]) * E[:, 0] + (v - P[:, 1]) * E[:, 1]) / (E ** 2).sum(1), 0, 1)
        return np.hypot(u - P[:, 0] - t * E[:, 0], v - P[:, 1] - t * E[:, 1]).min()
    holes = []
    for _ in range(4000):
        x, y = rng.uniform(-12, 12), rng.uniform(1.5, 22)
        r = min(vein(x, y) - .34, 1.0)
        if r > .3 and all(math.hypot(x - h[0], y - h[1]) > r + h[2] + .2 for h in holes):
            holes.append((x, y, r))
    def web(u, v):
        uu, vv = np.ravel(u), np.ravel(v)
        d = np.array([vein(x, y) for x, y in zip(uu, vv)]) - .8                                     # the web reaches this far past the last twig
        for x, y, r in holes:
            d = np.maximum(d, r - np.hypot(uu - x, vv - y))
        return d.reshape(np.shape(u))
    hue = lambda co: clamp(math.hypot(co.x, co.y - 1) / 21 + .12 * noise.noise(co * .35))
    wave = lambda x, y: .35 * noise.noise(V((x, y, 0)) * .3)
    a.add(warp(decal(web, (13.4, 23.5), .26, .08, h=.36, tol=.1, cuts=3.6, round_=1), lambda c: (c.x, c.y, c.z - .13 + wave(c.x, c.y))), "Plain", lambda co, n: ramp(.12 + .62 * hue(co), "#3A1466", "#C22E8E", "#FF8C7A") * .94, sharp=45, grad=0)
    cv = lambda co, nn: ramp(.2 + .8 * hue(co), "#6A1C7C", "#FF4578", "#FFA486")
    for p, q, r, n in segs:
        p, q = V((p.x, p.y, wave(p.x, p.y))), V((q.x, q.y, wave(q.x, q.y)))
        r = max(r, .27)
        a.add(tube([p, q], [r, r * .88], 8 if n < 3 else 5), "Plain", cv, sharp=80, grad=0)
        if n != 3 and n != 5:
            a.add(orb(6, 3), "Plain", cv, T(q) @ scl(*[r * (.98 if n < 6 else 1.35)] * 3), sharp=80, grad=0)
    a.add(stub([(0, -.6, 0), (0, 1.0, 0), (0, 2.0, 0)], [1.15, .95, .9], 12, 6), "Plain", "#6A1C7C", sharp=80)
    a.add(rock((6.5, 2.8, 2.5), 9, 3, .2), "Rock", seastone(.7), T((0, .5, 0)), sharp=40)
    fit(a, (24, 22, 2.5), True)


def organ(a, p, top, r, c, seed=0, sides=17, n=10):
    """Pipe sponge: belly, ribbed sides, rolled lip, dark throat."""
    p, top = V(p), V(top)
    H = V((top.x - p.x, 0, top.z - p.z)) * .2
    P = spline([p, p.lerp(top, .35) + H, p.lerp(top, .7) + H * 1.2, top], n)
    R, L = lerpr([.7, .78, .98, .92, .86, 1.0], n), (top - p).length
    def hoop(i, k, up=0.0):
        t = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized()
        q = V((0, 1, 0)).rotation_difference(t)
        w = lambda s: r * k * (1 + .05 * cos(5 * s + seed) * (i / n) + .045 * (i % 2))
        return [P[i] + t * up + q @ V((w(s) * cos(s), 0, w(s) * sin(s))) for s in [TAU * j / sides for j in range(sides)]]
    a.add(loft([hoop(i, R[i]) for i in range(n)] + [hoop(n - 1, k, r * u) for k, u in ((1.2, .22), (1.2, .42), (1.04, .56), (.84, .42), (.76, 0))]), "Plain",
          lambda co, nn: ramp(.1 + .72 * ((co - p).length / L) ** 1.3 + .2 * clamp(((co - p).length - L * .97) / (r * .4)) + .1 * nn.y, *c), sharp=75, grad=0)
    t = (top - P[-2]).normalized()
    a.add(lathe([(0, -.2), (.74, -.2), (.8, .24), (.76, .3), (.62, .06), (0, .0)], sides), "Plain", lambda co, nn: rgb(c[0]) * .42, Matrix.Translation(top + t * r * .12) @ aim(t) @ scl(r, r, r), glow=True, sharp=80)


def tubes(a):
    a.ao = 5
    for i, (x, z, h, r, c) in enumerate(((0, .6, 19, 2.0, VIOLET3), (-3.3, -.4, 14.6, 1.8, VIOLET3), (3.1, .3, 15.8, 1.75, ORCHID3), (.7, -2.9, 10.6, 1.7, ORCHID3), (-1.7, 3.0, 11.6, 1.6, VIOLET3), (-4.4, -2.9, 7.2, 1.45, ORCHID3), (4.2, -2.7, 6.4, 1.4, VIOLET3), (2.9, 3.4, 7.8, 1.45, VIOLET3), (-1.6, -4.6, 4.4, 1.2, VIOLET3))):
        organ(a, (x * .62, -.4, z * .62), (x * 1.22, h, z * 1.22), r, c, i)
    mound(a, 5.6, 5.4, 1.6, 5, "Rock")
    antler(a, (5.2, .4, .6), 3.6, ORANGE3, 4, 2)
    crust(a, (-5.0, .7, 1.6), (-.3, 1, 0), 1.5, LIME3, 4, 4)
    fit(a, (15, 20, 15), True)


def brain(a):
    """The maze is grown, not drawn: every point votes with its near neighbours and against the ones further out."""
    a.ao, a.ao_amt = 2.2, .5
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=5, radius=1)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y < -.2], context="VERTS")
    bm.verts.index_update()
    E, N = np.array([[v.index for v in e.verts] for e in bm.edges]), len(bm.verts)
    deg = np.bincount(E.ravel(), minlength=N)
    def blur(x, k):
        for _ in range(k):
            x = .4 * x + .6 * (np.bincount(E[:, 0], x[E[:, 1]], N) + np.bincount(E[:, 1], x[E[:, 0]], N)) / deg
        return x
    x = np.random.RandomState(7).uniform(-1, 1, N)
    for _ in range(34):
        x = np.tanh(7 * (blur(x, 2) - blur(x, 9)) + .02)
    x = blur(x, 1)
    kd = KDTree(N)
    for i, (v, k) in enumerate(zip(bm.verts, x)):
        d, s = v.co.copy(), 1 + .055 * noise.noise(v.co * 1.6)
        v.co = V((d.x * 8 * s, d.y * 8.6 * s, d.z * 8 * s)) * (1 + .075 * k)
        kd.insert(v.co, i)
    kd.balance()
    bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary])
    def col(co, n):
        k = x[kd.find(co)[1]]
        return ramp(.5 + .3 * k + .16 * clamp(co.y / 9) * (k > 0), "#0A3A5C", "#148F86", "#8FE6A0", "#F0FFCB")
    a.add(thin(bm, 7600), "Plain", col, sharp=80, grad=0)
    mound(a, 8.2, 8.2, 1.1, 2, "Rock")
    crust(a, (-5.6, .5, -5.9), (-.2, 1, -.4), 1.8, ORANGE3, 3, 5)
    fit(a, (16, 9, 16), True)


def garden(a):
    """One scoop of everything, tallest at the back and in the middle."""
    a.ao = 3
    mound(a, 7, 5.6, 1.1, 1, y=-.4)
    antler(a, (-1.4, .8, 1.6), 5.4, PINK3, 5, 3, .46)
    for i, (x, z, h, r) in enumerate(((3.1, 1.7, 4.4, .75), (4.5, .9, 3.0, .65), (2.4, .3, 2.4, .6))):
        organ(a, (3.2 + (x - 3.2) * .6, .4, 1.2 + (z - 1.2) * .6), (x + (x - 3.2) * .35, h, z), r, VIOLET3, i, 14, 9)
    for x, z, h, r in ((-4.7, .4, 3.6, .7), (-5.3, 1.6, 2.5, .62), (-3.9, 1.6, 2.8, .62), (-5.6, -.4, 1.7, .55)):
        a.add(swell(stub([(x, .2, z), (x - .1, h * .6, z), (x - .15, h - r, z)], [r * 1.05, r * .85, r], 10, 6), lambda co: .3 * (.6 - cells(co, .95))), "Plain", coral(LIME3, 0, 4, .95), sharp=85, grad=0)
    plate(a, (.6, 2.3, -1.6), 2.6, ORANGE3, 2, 6, (-8, 0, 4), .6, 1.5, 14)
    crust(a, (-2.9, .9, -2.4), (0, 1, -.3), 1.5, AQUA3, 2, 5)
    crust(a, (4.6, .7, -1.5), (.2, 1, -.2), 1.2, PINK3, 5, 4)
    grass(a, (.9, .7, 2.9), 5.2, 7, seed=2)
    grass(a, (5.6, .5, 2.4), 3.6, 5, seed=5, spread=.6)
    grass(a, (-6.0, .4, -1.6), 2.6, 5, ("#6E1F66", "#E8446E", "#FFC0A8"), 8, .6)
    keyshell(a, T((.7, .75, -3.5), (-62, 160, 0)), 2.7, "#FF8FA6", 7, 4)
    seastar(a, T((-1.0, 1.05, -3.9), (8, 30, 0)), 1.0)
    a.ball((2.9, .95, -3.4), .5, "Plain", "#FFE3EE", sub=2)
    fit(a, (14, 6, 12), True)


def sheet3(fn, nu, nv, thick):
    """grid() with a thickness, both sides cut along the same diagonals, so that a ruffle never pokes through its own back."""
    bm = grid(fn, nu, nv, thick)
    bm.faces.ensure_lookup_table()
    for i, f in enumerate(bm.faces[:2 * nu * nv]):
        w, k = list(f.verts), 0 if i < nu * nv else 1
        bmesh.utils.face_split(f, w[k], w[k + 2])
    return bm


def kelp7(a):
    """One thick stalk to the surface, a ruffled leaf and a gas bulb at every joint."""
    a.ao, a.ao_amt = 3, .4
    H, n, rng = 64, 21, random.Random(4)
    P = spline([(0, -1, 0), (.7, 10, .5), (-.6, 24, .3), (.7, 38, -.6), (-.5, 51, .2), (.2, H - 3.5, 0)], 46)
    green = lambda k, y: ramp(k, "#0E4A45", "#2C8F4B", "#93CF4C", "#EAF7A4") * (.82 + .2 * y / H)
    a.add(tube(P, [1.2, .9, .78, .64, .4], 9), "Plain", lambda co, nn: green(.28 + .2 * co.y / H + .12 * nn.x, co.y), sharp=80, grad=0)
    for i in range(n):
        y, t = 2.5 + (H - 9) * i / (n - 1), i * 2.39996
        o, d, side = min(P, key=lambda p: abs(p.y - y)), V((cos(t), 0, sin(t))), V((-sin(t), 0, cos(t)))
        L, W = rng.uniform(8.6, 10.4) * (1 - .25 * i / n), rng.uniform(1.9, 2.4)
        s0 = o + d * .5
        S = spline([s0, s0 + d * 2.4 + V((0, 1.9, 0)), s0 + d * 3.9 + V((0, L * .58, 0)), s0 + d * 4.6 + V((0, L * .93, 0)) + side * rng.uniform(-.8, .8)], 13)
        def leaf(u, v, S=S, d=d, side=side, W=W, i=i):
            q, w = 2 * v - 1, W * max(.03, sin(pi * min(1, .1 + .9 * u))) ** .7
            return S[round(u * 12)] + side * (q * w) + d * (.62 * abs(q) ** 1.5 * sin(u * 24 + i + (1.6 if q > 0 else 0)) * min(1, 3 * u) - .16 * q * q * w)
        def col(co, nn, L=L, side=side, S=S, o=o):
            rib = abs((co - min(S, key=lambda p: (p - co).length_squared)).dot(side))
            return green(.3 + .62 * clamp((co - o).length / L) + .16 * clamp(1 - rib * 3), co.y)
        a.add(sheet3(leaf, 12, 4, .12), "Plain", col, sharp=80, grad=0)
        b = s0 + d * .5 + V((0, .5, 0))
        a.add(lathe([(0, -.1), (.22, 0), (.72, .7), (.9, 1.4), (.68, 2.1), (.2, 2.5), (0, 2.6)], 8), "Plain", lambda co, nn, b=b: ramp(.25 + .4 * (co.y - b.y) / 2, "#2C8F4B", "#BFE070", "#FBFFD8"), Matrix.Translation(b) @ aim(d * .8 + V((0, 1, 0))), sharp=80, grad=0)
    for k in range(5):                                                                              # crown, trailing at the surface
        q, d = P[-1], V((cos(k * TAU / 5), 0, sin(k * TAU / 5)))
        a.add(blade(spline([q - V((0, .6, 0)), q + d * 1.4 + V((0, 2.4, 0)), q + d * 3.0 + V((0, 3.2 - .5 * (k % 2), 0)), q + d * 4.2 + V((0, 2.2, 0))], 10), [.3, .95, .85, .05], .16, (-d.z, 0, d.x), -.2, 0, 8), "Plain", lambda co, nn: green(.95, 64), sharp=80, grad=0)
    for k in range(7):                                                                              # holdfast
        c, s = cos(k * TAU / 7), sin(k * TAU / 7)
        a.add(tube(spline([(0, 2.4, 0), (1.2 * c, .9, 1.2 * s), (2.9 * c, -.4, 2.9 * s)], 6), [.4, .42, .2], 6), "Plain", lambda co, nn: green(.16, 4), sharp=80, grad=0)
    fit(a, (9, 64, 9), True)


# ------------------------------------------------------------------ plants of the trench: dark bodies, small lights
def night(k=0.0):
    return lambda co, n: ramp(.28 + k + .34 * n.y + .25 * noise.noise(co * .6), "#0E0B2C", "#2A2068", "#6D4FC0")


def glowpod(a):
    a.ao, a.ao_amt = 2.5, .4
    for az, h, out, r in ((10, 10, 1.5, .98), (85, 7.8, 2.2, .86), (160, 8.8, 2.0, .9), (228, 6.2, 2.3, .78), (300, 5.0, 2.1, .7)):
        d = pol(az, 1)
        P = spline([d * .3 + V((0, -.4, 0)), d * (.25 * out) + V((0, h * .45, 0)), d * (out * .55) + V((0, h * .86, 0)), d * out + V((0, h - .1, 0)), d * (out * 1.5) + V((0, h * .93 - .2, 0)), d * (out * 1.45) + V((0, h * .84 - .5, 0))], 18)
        R = lerpr([.52, .4, .32, .26, .2], 18)
        a.add(tube(P, R, 9), "Plain", night(), sharp=80, grad=0)
        c = P[-1] - V((0, r, 0))
        a.add(orb(18, 10), "Glow", CYAN, T(c) @ scl(r * .86, r * .92, r * .86), sharp=80, glow=True)
        a.add(lathe([(0, 1.32), (.3, 1.25), (.62, .98), (1.04, .42), (1.06, .3), (.86, .5), (.4, .86), (0, .9)], 18, lambda q: V((q.x, q.y - (.22 * max(0, cos(5 * math.atan2(q.z, q.x))) if q.y < .6 else 0), q.z))), "Plain", night(.12), T(c) @ scl(r, r, r), sharp=70, grad=0)
        for k in range(5):                                                                          # sepals caged over the bulb, so it reads as a lantern
            e = V((cos(TAU * k / 5), 0, sin(TAU * k / 5)))
            a.add(tube(spline([c + e * r * .95 + V((0, r * .42, 0)), c + e * r * 1.05 - V((0, r * .1, 0)), c + e * r * .72 - V((0, r * .8, 0)), c - V((0, r * 1.12, 0))], 7), [.12 * r, .1 * r, .07 * r], 5), "Plain", night(.2), sharp=80, grad=0)
        for i in (5, 8, 11, 13):                                                                     # pin lights up the stalk
            a.add(orb(7, 4), "Glow", CYAN, T(P[i] + d * R[i] * .9) @ scl(.12, .12, .12), glow=True, sharp=80)
    for k in range(9):                                                                               # leaves at the foot
        d, l = pol(40 * k + 12, 1), 2.6 + .7 * (k % 3)
        a.add(blade(spline([d * .4 + V((0, -.3, 0)), d * l * .55 + V((0, 1.2, 0)), d * l + V((0, .9 + .5 * (k % 2), 0)), d * l * 1.25 + V((0, .1, 0))], 8), [.4, .72, .5, .05], .14, (-d.z, 0, d.x), .15, 0, 8), "Plain", night(.08), sharp=75, grad=0)
    fit(a, (7, 10, 7), True)


def glowfern(a):
    """Only the very tips burn."""
    a.ao, a.ao_amt = 2, .35
    body = lambda co, n: ramp(.2 + .085 * co.y + .34 * n.y, "#0C1030", "#22307A", "#4A6FC8")
    for i in range(7):
        l, h, d = (5.2, 4.2)[i % 2], (5.6, 8.0)[i % 2], pol(360 / 7 * i + 6, 1)
        s = V((-d.z, 0, d.x))
        P = spline([d * .2 + V((0, -.3, 0)), d * l * .14 + V((0, h * .34, 0)), d * l * .4 + V((0, h * .82, 0)), d * l * .76 + V((0, h * .96, 0)), d * l + V((0, h * .74, 0))], 22)
        a.add(tube(P, [.3, .2, .07], 6), "Plain", body, sharp=80, grad=0)
        for k in range(6, 21, 2):
            t = (P[k + 1] - P[k - 1]).normalized()
            L = 2.5 * sin(pi * (.3 + .62 * k / 21)) ** .8
            for q in (-1, 1):
                e = P[k] + s * (q * L) + t * (L * .62) - V((0, .16 * L, 0))
                a.add(blade([P[k], P[k].lerp(e, .45) + V((0, .1 * L, 0)), P[k].lerp(e, .85), e], [.12, .46, .34, .06], .1, t, 0, 0, 4), "Plain", body, sharp=75, grad=0)
                a.add(orb(5, 3), "Glow", MAGENTA, Matrix.Translation(e) @ aim(e - P[k]) @ scl(.13, .3, .13), glow=True, sharp=80)
        a.add(orb(8, 4), "Glow", MAGENTA, Matrix.Translation(P[-1]) @ aim(P[-1] - P[-2]) @ scl(.18, .4, .18), glow=True, sharp=80)
    for k in range(5):                                                                                # young fronds, still rolled up
        d = pol(72 * k + 30, 1)
        o, C = d * .35, d * 1.9 + V((0, 2.2 + .7 * (k % 2), 0))
        coil = [C + (V((0, sin(j * .75), 0)) - d * cos(j * .75)) * (.8 * (1 - j / 11)) for j in range(10)]
        a.add(tube([o + V((0, -.3, 0)), o.lerp(C, .35) + V((0, .2, 0))] + coil, [.26, .2, .14], 6), "Plain", body, sharp=80, grad=0)
        a.add(orb(7, 4), "Glow", MAGENTA, T(C) @ scl(.17, .17, .17), glow=True, sharp=80)
    a.add(swell(orb(16, 7), lambda co: .12 * sin(7 * math.atan2(co.z, co.x))), "Plain", body, T((0, -.2, 0)) @ scl(1.15, .8, 1.15), sharp=80, grad=0)
    fit(a, (10, 8, 10), True)


def crystals(a):
    """Six-sided, one slanted point each; the light sits in the points only."""
    a.ao, a.ao_amt = 3, .5
    for i, (x, z, h, r, lx, lz) in enumerate(((0, .4, 10.2, 1.35, 0, .02), (-1.9, -.4, 7.6, 1.1, -.24, -.06), (2.0, .2, 8.2, 1.15, .24, 0), (.5, -1.9, 5.8, 1.0, .08, -.3), (-.7, 2.1, 6.6, 1.0, -.1, .28), (-3.2, 1.0, 4.4, .85, -.5, .14), (3.3, -1.2, 4.6, .85, .46, -.24), (2.4, 2.1, 4.2, .8, .4, .36), (-2.3, -2.2, 3.6, .8, -.36, -.42), (.2, -3.3, 2.6, .6, 0, -.6))):
        m = T((x, -.8, z)) @ aim((lx, 1, lz)) @ T(r=(0, 37 * i, 0))
        inv, hb = m.inverted(), h * .74
        def hexa(k, y, skew=0.0):                                                                     # chamfered edges
            Q = [V((r * k * cos(TAU * j / 6), y + skew * cos(TAU * j / 6) * r, r * k * sin(TAU * j / 6))) for j in range(6)]
            return [q for j in range(6) for q in (Q[j].lerp(Q[(j + 1) % 6], .09), Q[j].lerp(Q[(j + 1) % 6], .91))]
        c = ("#2A2C9C", "#7A49E0", "#C07BFF") if i % 3 == 1 else ("#123C8C", "#2E8FE0", "#8FF0FF")
        a.add(loft([hexa(.82, 0), hexa(1.0, h * .3), hexa(1.03, hb * .8), hexa(1.0, hb)]), "Plain", lambda co, n, inv=inv, h=h, c=c: ramp(.05 + 1.05 * (inv @ co).y / h + .16 * n.y + .1 * n.x, *c), m, sharp=20, grad=0)
        a.add(loft([hexa(1.0, hb - .02), hexa(.98, h * .78), hexa(.3, h * .97, .2), hexa(.05, h)]), "Glow", "#D98BFF" if i % 3 == 1 else "#6CF6FF", m, sharp=20, glow=True)
    bed = lambda co, n, f=seastone(0): f(co, n) * np.array([.5, .52, .8])
    a.add(rock((8.6, 3.0, 7.8), 6, 3, .25), "Rock", bed, T((0, .1, 0)), sharp=35)
    for i, (x, z, s) in enumerate(((-4.0, -1.6, 1.4), (3.8, 2.0, 1.6), (1.8, -3.4, 1.2))):
        a.add(rock((s * 2, s * 1.4, s * 1.8), 20 + i, 2), "Rock", bed, T((x, .2, z)), sharp=35)
    fit(a, (10, 10, 10), True)


# ------------------------------------------------------------------ rocks
def moved(bm, m):
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts[:])
    return bm


def layers(co):
    """Beds of the limestone: hard ones stick out, soft ones are washed back."""
    return .5 * math.tanh(2.2 * sin(co.y * .92 + 5.5 * noise.noise(V((co.x * .03, co.y * .05, co.z * .03))))) + 1.5 * noise.noise(co * .13 + V((7, 0, 0))) + .4 * noise.noise(co * .42)


def whole(bm):
    """Drops the crumbs a voxel melt leaves behind."""
    left, best = set(bm.verts), set()
    while left:
        todo = [left.pop()]
        isle = set(todo)
        while todo:
            for e in todo.pop().link_edges:
                for w in e.verts:
                    if w not in isle:
                        isle.add(w)
                        todo.append(w)
        left -= isle
        best = max(best, isle, key=len)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v not in best], context="VERTS")
    return bm


def weathered(bms, cutters, vox, tris, bed=layers):
    """Melts lumps into one rock, beds it, cuts worn holes and rounds them off again."""
    bm = swell(blend(bms, vox, 3), bed)
    return whole(thin(blend([carve(bm, *cutters)] if cutters else [bm], vox, 2), tris))


def shelf(p, r, h):
    """Corbelled ledge with a flat top at p."""
    return moved(lathe([(0, -h), (r * .3, -h * .95), (r * .62, -h * .62), (r * .9, -h * .25), (r * 1.02, -.7), (r * .95, 0), (0, 0)], 26), T(p))


def drill(p, d, r, L=40, sy=1.2):
    """Cutter for a hole through p along d."""
    return moved(lathe([(0, -L / 2), (r * 1.25, -L / 2), (r, 0), (r * 1.25, L / 2), (0, L / 2)], 18), Matrix.Translation(p) @ aim(d) @ scl(1, 1, sy))


def spire(a):
    """Ledges: y 14 (toward -z), y 29 (+x), y 43 (-x). Two holes worn right through."""
    a.ao = 8
    S = ((0, 9.6), (5, 8.2), (12, 6.6), (20, 6.2), (27, 4.9), (34, 5.0), (41, 3.9), (48, 4.2), (55, 3.1), (60, 1.9), (62, .6))
    mid = lambda y: V((1.7 * sin(y * .075), y, 1.0 * sin(y * .06 + 1)))
    parts = [ell(mid(y), (r * 1.08, 5.2, r), sub=3) for y, r in S if y < 59] + [ell(mid(58.5), (2.1, 3.5, 2.0), sub=3)]
    parts += [ell((6.3, y, 2.6), (r, 5, r), sub=2) for y, r in ((2, 4.6), (9, 3.9), (16, 3.3), (23, 2.6), (28.5, 1.5))] + [ell((-6.4, y, 1.4), (r, 4, r), sub=2) for y, r in ((1, 4.2), (7, 3.2), (12.6, 1.9))]
    parts += [shelf(p, r, h) for p, r, h in (((-1.5, 14, -5.2), 5.4, 6), ((4.6, 29, .4), 4.8, 6), ((-3.2, 43, .2), 4.4, 5.5))]
    bm = weathered(parts, [drill((1.6, 22.2, .6), (.8, .1, -1), 2.5, sy=1.35), drill((1.2, 50.5, .2), (1, 0, -.35), 1.35, sy=1.5), moved(orb(16, 8), T((-5.6, 33, -4.6)) @ scl(2.4, 2.8, 2.6)), moved(orb(16, 8), T((6.0, 8, -5.8)) @ scl(2.2, 2.6, 2.2))], .62, 5200)
    hit = on_skin(bm)
    a.add(bm, "Rock", seastone(.45), sharp=62, grad=0)
    for i, (az, y, r, c) in enumerate(((20, 6, 2.6, ORANGE3), (-60, 20, 2.1, PINK3), (95, 18, 1.9, VIOLET3), (170, 11, 2.5, PINK3), (-10, 36.5, 2.0, ORANGE3), (210, 30, 1.9, LIME3), (120, 45, 1.6, AQUA3), (-100, 8, 2.1, AQUA3))):
        d = pol(az, 1)
        p, n = hit(d * 30 + V((0, y, 0)), -d)
        crust(a, p, n, r, c, i, 5)
    for x, z, y, f in ((-4.2, -6.6, 14, lambda p: antler(a, p, 4.6, PINK3, 2, 2, .42)), (6.8, 1.2, 29, lambda p: antler(a, p, 4.0, ORANGE3, 6, 2, .38)), (-5.8, .6, 43, lambda p: grass(a, p, 4.6, 5, seed=3, spread=.7)), (2.0, -8.0, 14, lambda p: grass(a, p, 4.4, 5, seed=1, spread=.7))):
        f(hit((x, y + 4, z), (0, -1, 0))[0])
    fit(a, (22, 62, 20), True)


def stalactite(a):
    """Hangs from y 0. A few glow-worm threads, so that a cave roof is a starry sky."""
    a.ao, a.ground = 4, False
    tooth = lambda x, z, r, L: [moved(lathe([(0, 0)] + [q for k in range(7) for w, u in ((1 - k / 7.3, k / 7), (1 - (k + .35) / 7.3, (k + .86) / 7)) for q in ((r * w ** 1.15, -L * u),)] + [(0, -L)], 20), T((x, 0, z)))]
    bed = lambda co: .16 * sin(co.y * 2.1 + 2 * noise.noise(co * .2)) * clamp(-co.y / 3) + .45 * noise.noise(co * .3)
    bm = weathered([lathe([(0, 0), (4.8, 0), (4.6, -1.2), (0, -2.2)], 24)] + tooth(0, 0, 3.9, 22.6) + tooth(2.9, -1.3, 1.9, 13) + tooth(-2.8, 1.5, 1.8, 10) + tooth(-1.5, -3.0, 1.5, 8), None, .3, 2600, bed)
    f = seastone(0)
    a.add(bm, "Rock", lambda co, n: f(co, n) * (1 - .55 * clamp(-co.y / 22)) + ramp(clamp(-co.y / 22), "#000000", "#3A7C93"), sharp=62, grad=0)
    for i, (x, z, L) in enumerate(((1.2, -3.7, 5), (-3.7, -1.4, 7), (3.9, 1.0, 5.5), (.4, 3.8, 6.5), (-2.0, 3.6, 4))):
        a.add(tube([(x, -1, z), (x + .1 * sin(i), -L, z)], [.07, .04], 4), "Plain", "#6C8FD0", sharp=80, grad=0)
        for k in range(1, 5):
            s = .2 if k == 4 else .11
            a.add(orb(7, 4), "Glow", CYAN, T((x + .1 * sin(i) * k / 4, -1 - (L - 1) * k / 4, z)) @ scl(s, s * 1.3, s), glow=True, sharp=80)
    fit(a, (10, 22, 10))
    xform(a, Matrix.Translation((0, -11, 0)))


def archway(a):
    """Frames a cave mouth: opening 22 x 22, a string of small lights round the lip."""
    a.ao = 8
    path = spline([(-14.4, 2, 0), (-14.2, 9, 0), (-13.6, 17, 0), (-9, 23.8, 0), (1, 26.2, 0), (9.6, 23.8, 0), (13.8, 17, 0), (14.1, 9, 0), (14.4, 2, 0)], 19)
    rng = random.Random(12)
    parts = [moved(rock((11.4 + rng.uniform(-.6, 2.0), 9 + rng.uniform(-1, 1.5), 11.6 + rng.uniform(-1.2, .8)), 30 + i, 3, .25), T(p)) for i, p in enumerate(path)]
    parts += [moved(box((10.5, 7, 13.4), 2.6, 2.5), T((s * 14.8, 1.6, 0), (0, 8 * s, 0))) for s in (-1, 1)] + [shelf((3.0, 31, .4), 6.6, 7), shelf((-13.6, 24.4, -1.0), 5.0, 6), shelf((15.4, 14.6, -2.2), 4.2, 5)]
    wob = lambda f: lambda u, v: f(u, v) + .5 * np.sin(v * .9 + 1) * np.cos(u * .5) * .6
    mouth_ = decal(wob(U(arch2(22.9, 22.9), rbox(0, -2, 22.9, 8, .1))), (15, 27), 40, .05, h=.4, tol=.05, round_=1)
    bm = weathered(parts, [moved(mouth_, T((0, 0, 20)) @ FRONT)], .6, 5600)
    hit = on_skin(bm)
    a.add(bm, "Rock", seastone(.4), sharp=62, grad=0)
    tree = BVHTree.FromBMesh(bm)
    def front(x, y):
        """The face of the rock at x, y, or the first rock met going outward from the middle of the opening."""
        while tree.ray_cast(V((x, y, -30)), V((0, 0, 1)))[0] is None:
            x, y = x * 1.015, 11 + (y - 11) * 1.015
        return hit((x, y, -30), (0, 0, 1))
    for i, (x, y, r, c) in enumerate(((-13.2, 5.5, 2.5, ORANGE3), (14.6, 6.5, 2.4, PINK3), (-13.8, 17.6, 2.0, VIOLET3), (8.8, 24.6, 2.3, ORANGE3), (-5.2, 27.4, 2.1, PINK3), (14.8, 19.4, 1.6, AQUA3))):
        crust(a, *front(x, y), r, c, i, 6)
    for i, (x, y, r, c) in enumerate(((-14.4, 8, 2.4, PINK3), (14.2, 15.5, 2.2, ORANGE3), (3.5, 26.6, 2.2, VIOLET3))):           # the side you see on the way out
        crust(a, *hit((x, y, 30), (0, 0, -1)), r, c, 20 + i, 5)
    for x, y, k in ((-15.6, 10, 7), (12.6, 13.0, 6), (1.8, 25.6, 7), (-9.6, 23.4, 5), (15.8, 3, 5)):
        p, n = front(x, y)
        barnacles(a, p, n, k, .7, int(x * 3 + 90))
    P = archpath(24.6, 23.8, 3.0)
    for k, (x, y) in enumerate(P[1:-1]):                                                           # the lights: a bead in a little dark cup
        p, n = front(x * 1.015, y * 1.0 + .1)
        m = Matrix.Translation(p) @ aim(n)
        s = (.5, .34, .42)[k % 3]
        a.add(lathe([(0, -.4), (1.5, -.4), (1.35, .5), (.9, .7), (0, .1)], 8), "Plain", "#2A2068", m @ scl(s, s, s), sharp=60, grad=0)
        a.add(orb(8, 5), "Glow", (CYAN, MAGENTA)[k % 4 == 3], m @ T((0, s * .72, 0)) @ scl(s * .82, s * .82, s * .82), glow=True, sharp=80)
    for x, z, y, f in ((1.5, 1, 34, lambda p: antler(a, p, 4.4, PINK3, 3, 3, .4)), (6.4, -1.4, 34, lambda p: organ(a, p - V((0, .5, 0)), p + V((.5, 3.0, 0)), .75, VIOLET3, 1, 12, 7)), (7.6, .6, 34, lambda p: organ(a, p - V((0, .5, 0)), p + V((.9, 2.0, .3)), .65, VIOLET3, 2, 12, 7)),
                       (-14.6, -2.2, 30, lambda p: antler(a, p, 4.4, ORANGE3, 8, 2, .4)), (16.2, -3.6, 18, lambda p: grass(a, p, 4.6, 5, seed=4, spread=.7))):
        f(hit((x, y + 3, z), (0, -1, 0))[0])
    for i, x in enumerate((-4.8, -1.0, 5.6)):                                                        # weed fringe over the lip
        weed(a, front(x, 24.4)[0] - V((0, 0, .2)), 4.4 - .6 * i, 60 + i, ("#12604F", "#8FD77A"))
    for x, z, c, s in ((-18, -4.2, PINK3, 5), (17.4, -4.6, ORANGE3, 7)):
        antler(a, (x * .97, .2, z), 4.8, c, s, 2, .42)
    grass(a, (12.0, 0, -5.0), 4.2, 5, seed=9, spread=.8)
    seastar(a, Matrix.Translation(front(-14.2, 13.2)[0]) @ aim(front(-14.2, 13.2)[1]), 1.9)


# ------------------------------------------------------------------ the giant's lost things
def ribbon(P, S, W, th):
    """Ribbed rubber strap along P; S = its width direction there."""
    rings = []
    for i, p in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        s = (S[i] - t * S[i].dot(t)).normalized()
        N, k = s.cross(t), th * (1.25 if i % 2 else .8)
        rings.append([p + s * (W * x) + N * (k * y) for x, y in ((1, -.4), (1, .4), (.88, 1), (.3, 1), (-.3, 1), (-.88, 1), (-1, .4), (-1, -.4), (-.88, -1), (-.3, -1), (.3, -1), (.88, -1))])
    return loft(rings)


RUBBER = lambda co, n: ramp(.42 + .34 * n.y - .14 * n.z + .16 * noise.noise(co * .1), "#073B5C", "#0E9C98", "#63E3C9")


def mask(a):
    """Two openings of 20 x 16, clear right through. Left as the owner left it: face up the beach, strap anyhow."""
    a.ao, a.ao_amt = 7, .5
    M = T((1.0, 16.4, -2.2), (14, 8, -10))
    F = M @ FRONT
    lens = [rbox(s * 13, .4, 20.6, 16.6, 5.6) for s in (-1, 1)]
    body = melt2(3.5, rbox(-12.8, 0, 27, 24.5, 8.5), rbox(12.8, 0, 27, 24.5, 8.5), oval(0, -11.2, 6.4, 5.4))
    a.add(decal(cut(body, *lens), (30, 19), 7, 1.7, h=.6, tol=.09, cuts=6, round_=3), "Plain", RUBBER, F @ T((0, 0, -1.5)), sharp=50, grad=0)
    for f in lens:                                                                                  # the hard rings that hold the glass; the glass is long gone
        L = outline(grow(f, 1.35), (30, 19), .5, .06)[0]
        a.add(tube([(x, y, 5.5) for x, y in L], 1.45, 9, closed=True), "Plain", lambda co, n: ramp(.5 + .5 * n.y - .15 * n.z, "#B8323F", "#FF6F52", "#FFB79A"), F, sharp=80, grad=0)
    L = outline(grow(body, -1.1), (30, 19), .6, .1)[0]                                              # the soft skirt that sat on a face
    c = [(1.0, -.6), (.985, -3), (.99, -6), (1.04, -9), (1.09, -11), (1.1, -12), (1.05, -12.1), (1.0, -10.4), (.95, -7.6), (.935, -4), (.94, -.6)]
    a.add(loft([[V((x * k, y * k, z)) for x, y in L] for k, z in c], closed=True), "Plain", lambda co, n: ramp(.45 + .35 * n.y + .1 * n.z, "#0A5A78", "#25B9B4", "#A6F5DC"), F, sharp=70, grad=0)
    a.add(melt([ell((0, -11.4, 4.6), (4.9, 5.3, 5.4)), ell((0, -4.5, 4.0), (2.5, 6.5, 3.6))] + [ell((s * 2.9, -13.2, 5.4), (2.7, 2.7, 4.0)) for s in (-1, 1)], .45, 3, 620), "Plain", RUBBER, F, sharp=80, grad=0)
    for s in (-1, 1):
        a.add(tube(spline([(s * .9, -2, 7.6), (s * 1.3, -6.5, 8.5), (s * 2.0, -10.5, 9.4)], 8), [.1, .34, .1], 6), "Plain", "#0A5A78", F, sharp=80, grad=0)
        a.add(tube(spline([(s * 5, 10.6, 5.5), (s * 12.8, 11.1, 5.6), (s * 20.5, 10.4, 5.4)], 10), [.1, .5, .1], 8), "Plain", "#8FF2DC", F, sharp=80, grad=0)           # moulded highlight
        a.add(box((3.4, 8.4, 5), .9), "Plain", "#1B3E78", F @ T((s * 26.6, .6, 1.2)), sharp=50)                                                                      # buckles
        a.add(lathe([(0, 0), (1.5, 0), (1.5, .5), (1.2, .8), (0, .9)], 16), "Plain", "#FF8B62", F @ T((s * 27.9, .6, 1.2), (0, 0, -90 * s)), sharp=45)
    strap = lambda co, n: ramp(.4 + .4 * n.y + .1 * noise.noise(co * .4), "#132A5E", "#2B62B4", "#79B7EC")
    up = V((0, 1, 0))
    for q, W in ((((M @ V((26, .6, -.6)), up), ((31.0, 15.5, 1.0), up), ((31.2, 6.0, -1.0), V((.2, 1, -.3))), ((29.6, 1.6, -4.0), V((.8, .5, -.5))), ((23.5, .9, -7.4), V((.45, .1, -.9))), ((15.5, 1.2, -8.6), V((0, .25, -1))), ((8.6, 2.4, -8.0), V((-.2, .35, -1))), ((5.4, 4.2, -8.6), V((-.6, .3, -1)))), 2.4),
                 (((M @ V((-26, .6, -.6)), up), ((-30.6, 8.5, 3.0), up), ((-30.2, 3.4, 6.6), V((-.3, 1, .4))), ((-23.5, 1.1, 9.0), V((-.4, .3, 1))), ((-13.0, 1.6, 8.8), V((0, .2, 1))), ((-6.4, 3.4, 9.4), V((.2, .3, 1)))), 2.4)):
        n = 34
        a.add(ribbon(spline([p for p, _ in q], n), spline([s for _, s in q], n), W, .5), "Plain", strap, sharp=50, grad=0)
    mound(a, 30, 10.4, 3.2, 4, p=(-1, 0, 1.4))
    mound(a, 12, 7, 3.6, 1, p=(19, 0, 1.0))
    antler(a, (-26.0, 1.2, -3.6), 8.4, PINK3, 9, 3, .7)
    for i, (x, z, h, r) in enumerate(((-20.4, -6.2, 6.6, 1.15), (-22.9, -6.9, 4.4, 1.0), (-18.2, -7.4, 3.6, .9))):
        organ(a, (x, .4, z), (x + (x + 20.4) * .4, h, z - .5), r, VIOLET3, i, 14, 8)
    grass(a, (26.4, 2.0, 4.6), 9.5, 7, seed=6, spread=1.5)
    grass(a, (-13.6, 1.6, -7.8), 5.0, 6, seed=2, spread=1.0)
    crust(a, F @ V((19.5, 11.0, 5.2)), (F.to_3x3() @ V((0, .5, 1))), 2.6, ORANGE3, 3, 7)
    crust(a, F @ V((1.2, 10.2, 4.8)), (F.to_3x3() @ V((0, .8, 1))), 1.9, LIME3, 5, 5)
    barnacles(a, F @ V((-21.5, -10.2, 5.0)), (F.to_3x3() @ V((0, -.2, 1))).normalized(), 9, .8, 3)
    barnacles(a, F @ V((-8, 12.2, 2.0)), (F.to_3x3() @ V((0, 1, 0))).normalized(), 7, .75, 5)
    seastar(a, F @ T((-25.0, 7.4, 4.9), (90, 0, 0)), 2.6)
    for i, x in enumerate((-24, -14.5, 9)):
        weed(a, F @ V((x, 11.8, 5.4)), 2.8, 30 + i, ("#12604F", "#8FD77A"))


def flipper(a):
    """Blade up, heel in the sand, one size for giants."""
    a.ao = 6
    M = T((0, 0, 0), (5, -8, -5))
    tip = lambda s: 49.5 + 4.6 * abs(cos(1.5 * pi * s)) ** .6
    def fin_(u, v):
        s, f = cos(TAU * u), math.copysign(1, sin(TAU * u))
        w = 5.4 + 7.6 * clamp(v * 1.08) ** .75
        y = 8 + v * (tip(s) - 8)
        g = lambda c, k: math.exp(-((abs(s) - c) / k) ** 2)
        th = (.5 + 1.5 * g(.88, .1) + .75 * g(.36, .06)) * (1 - .62 * v) * clamp((1 - v) * 14) ** .5 * clamp((1 - abs(s)) * 30) ** .5
        return (w * s, y, 4.6 * v ** 2.2 - 1.2 * (1 - s * s) * v + f * -th)
    bm = grid(fin_, 72, 24, closed_u=True)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=2e-3)
    inv = M.inverted()
    def col(co, n):
        co = inv @ co
        v, s = clamp((co.y - 8) / 45), stripe(co.x, co.y)
        c = ramp(.2 + .7 * v + .1 * n.y, "#9C1F4C", "#FF5A55", "#FFB68E")
        return rgb("#FFF0DE") * (.9 + .1 * v) if .29 < s < .43 and v < .86 else c * (.8 if .46 < s < .78 else 1)
    a.add(bm, "Plain", col, M, sharp=50, grad=0)
    def stripe(x, y):
        s = 0
        for _ in range(6):
            s = min(1, abs(x) / (5.4 + 7.6 * clamp((y - 8) / (tip(s) - 8) * 1.08) ** .75))
        return s
    inner = lambda k: ell((0, 8.5, -1.4), (5.3 * k, 9.6 * k, 4.0 * k), sub=4)
    shoe = blend([carve(ell((0, 9.4, -1.4), (6.7, 11.2, 5.2), sub=4), inner(1), ell((0, 2.6, -6.2), (4.5, 7.4, 4.6), sub=4))], .34, 7)
    shoe = whole(thin(shoe, 2600))
    hit = on_skin(shoe)
    a.add(shoe, "Plain", lambda co, n: rgb("#3A1030") if V(((inv @ co).x / 5.3, ((inv @ co).y - 8.5) / 9.6, ((inv @ co).z + 1.4) / 4.0)).length < 1.05 else ramp(.3 + .3 * n.y + .02 * co.y, "#8A1A48", "#F0484E", "#FF9478"), M, sharp=60, grad=0)
    xxl = text("XXL", 4.0, .7, 3)
    bmesh.ops.triangulate(xxl, faces=xxl.faces[:])
    bmesh.ops.subdivide_edges(xxl, edges=[e for e in xxl.edges if e.calc_length() > 1.1], cuts=1)
    a.add(warp(xxl, lambda c: hit((-c.x, 14.0 + c.y, -30), (0, 0, 1))[0] - V((0, 0, .12 + c.z))), "Plain", "#FFF0DE", M, sharp=40, grad=0)
    mound(a, 12.4, 5.9, 3.0, 2)
    antler(a, (8.6, 1.4, -2.6), 6.2, ORANGE3, 4, 3, .5)
    grass(a, (-8.4, 1.4, -1.4), 7.0, 6, seed=3, spread=.9)
    crust(a, (-4.8, 2.2, -4.4), (-.2, 1, -.3), 1.6, AQUA3, 2, 5)
    barnacles(a, M @ V((-9.8, 34, .9)), V((-.2, 0, -1)), 8, .75, 2)
    barnacles(a, M @ V((6.0, 22, -.9)), V((.1, 0, -1)), 6, .7, 6)
    fit(a, (26, 54, 12), True)


def duck(a):
    """Sank years ago. Has made its peace with it."""
    a.ao, a.ao_amt = 8, .45
    MINTY = lambda co, n: ramp(.5 + .34 * n.y + .12 * noise.noise(co * .08), "#1F8F86", "#7FE3BC", "#E2FFEA")
    parts = [ell((0, 0, 1), (14.2, 12.4, 17.2)), ell((0, 1.4, -7.5), (12.2, 11.6, 10)), ell((0, 8, 16), (6, 5.6, 6)), ell((0, 13, 19.6), (3.2, 4.2, 3.2)), ell((0, 11, -7.6), (8.2, 7, 8)), ell((0, 20, -8.6), (10.2, 9.8, 10.2))] + [ell((s * 12.6, 2.0, 4.5), (3.4, 6.6, 10), (0, s * 4, 0)) for s in (-1, 1)]
    bm = blend(parts, .7, 4)
    d = V((.62, -.1, -.78)).normalized()
    p = on_skin(bm)(d * 40 + V((0, 0, -3)), -d)[0]
    J = [(-10.5, .6), (-7, 1.9), (-4.6, .3), (-1.6, 2.6), (1.2, .7), (4.4, 2.2), (6.6, .2), (10.8, 1.0)]
    crack = decal(poly(J + [(x * .94, y - 1.5 - 1.1 * (1 - (x / 11) ** 2)) for x, y in J[1:-1][::-1]]), (12, 6), 14, .02, h=.25, tol=.02, round_=1)
    K = Matrix.Translation(p - d * 2.4) @ aim(d, (0, 0, 1)) @ T(r=(0, 0, 38))
    a.add(whole(thin(carve(bm, moved(crack, K)), 5200)), "Plain", MINTY, sharp=50, grad=0)
    a.add(ell((0, 0, 1), (13.0, 11.2, 16.0)), "Plain", "#0E3B44", glow=True)
    a.add(ell((0, 1.4, -7.5), (11.0, 10.4, 8.8)), "Plain", "#0E3B44", glow=True)
    bill = lambda co, n: ramp(.4 + .5 * n.y, "#C23A3C", "#FF7B4E", "#FFB58C")
    a.add(melt([ell((0, 18.9, -19.0), (6.0, 1.9, 5.6)), ell((0, 20.0, -17.0), (3.8, 2.2, 3.4))], .4, 3, 700), "Plain", bill, sharp=80, grad=0)
    a.add(melt([ell((0, 16.8, -17.6), (4.8, 1.5, 4.4))], .4, 2, 400), "Plain", bill, sharp=80, grad=0)
    a.add(tube(spline([(-5.6, 18.4, -17.8), (-3.6, 17.5, -22.4), (0, 17.3, -23.9), (3.6, 17.5, -22.4), (5.6, 18.9, -17.6)], 16), [.1, .32, .32, .1], 6), "Plain", "#8E2433", sharp=80, grad=0)
    for s in (-1, 1):
        eyeball(a, (s * 6.1, 22.6, -15.0), 2.75, (0, s * -34, 0), (s * .12, -.06), 34, None, "#7FE3BC", .2, s * -7, .7)
        a.add(tube(spline([(s * 14.6, 4.6, -2), (s * 16.1, -1.6, 3.5), (s * 14.6, -2.4, 10.5), (s * 13.2, 2.0, 14)], 12), [.1, .4, .4, .1], 6), "Plain", "#2FA08E", sharp=80, grad=0)
    barnacles(a, V((4.5, 11.6, 5)), V((.35, 1, 0)).normalized(), 9, .95, 2)
    tree = on_skin(a.parts[0][1])
    a.add(tube([tree(V((0, 4, 0)) + V((0, cos(t), sin(t))) * 50, V((0, -cos(t), -sin(t))))[0] for t in [TAU * k / 56 for k in range(56)]], .16, 5, closed=True), "Plain", "#39AE98", sharp=80, grad=0)
    xform(a, T((0, 0, 0), (0, 30, 76), 1.02))
    lo = min(v.co.y for _, b, _, _ in a.parts for v in b.verts)
    xform(a, Matrix.Translation((6.5, -lo - 4.4, 1.5)))
    hit = on_skin(a.parts[0][1])
    for i, (x, z, r, c) in enumerate(((11, -1, 3.0, PINK3), (14, 8, 2.4, ORANGE3), (-5.5, 1, 1.9, LIME3))):
        crust(a, *hit((x, 60, z), (0, -1, 0)), r, c, i, 6)
    q, n = hit((7, 60, 5), (0, -1, 0))
    seastar(a, Matrix.Translation(q) @ aim(n), 2.8)
    mound(a, 20, 17, 3.0, 3, p=(5, 0, 0))
    antler(a, (17.5, 1.4, -10.5), 7.0, ORANGE3, 3, 3, .6)
    grass(a, (-12, .8, 10), 7.5, 7, seed=5, spread=1.3)


def anchor(a):
    a.ao = 4
    iron = lambda co, n: (lambda r: ramp(.42 + .4 * n.y + .3 * noise.noise(co * .3), "#123A4C", "#2E7F8C", "#93D8C8") * (1 - r) + ramp(.5 + .5 * n.y, "#9A3C30", "#E77A45") * r)(clamp(2.4 * noise.noise(co * .24 + V((3, 1, 0))) - .25))
    a.add(box((2.9, 25, 2.5), .55, 2.4), "Bronze", iron, T((0, 16.5, 0)), sharp=45, grad=0)
    P = spline([(-10.2, 12.4, 0), (-8.6, 6.6, 0), (-4.8, 3.0, 0), (0, 1.9, 0), (4.8, 3.0, 0), (8.6, 6.6, 0), (10.2, 12.4, 0)], 26)
    a.add(tube(P, [.9, 1.45, 1.9, 2.1, 1.9, 1.45, .9], 12, flat=.9), "Bronze", iron, sharp=70, grad=0)
    for s in (-1, 1):
        a.add(moved(decal(poly([(-3.0, -1.7), (3.1, -2.1), (.4, 4.6)], .5), (5, 6), 2.0, .6, tol=.03, cuts=1.6), Matrix.Translation((0, 0, -1.0))), "Bronze", iron, T((s * 9.9, 11.6, 0), (0, 0, s * 8)), sharp=50, grad=0)
    a.add(moved(decal(poly([(-3.2, 3.4), (3.2, 3.4), (0, -1.0)], .6), (5, 6), 3.2, .7, tol=.03), Matrix.Translation((0, 0, -1.6))), "Bronze", iron, T((0, .9, 0)), sharp=50, grad=0)
    a.add(tube([(-8.2, 25, 0), (-4, 25.2, 0), (0, 25.2, 0), (4, 25.2, 0), (8.2, 25, 0)], [1.0, 1.35, 1.5, 1.35, 1.0], 12), "Wood", lambda co, n: ramp(.45 + .4 * n.y + .4 * noise.noise(V((co.x * .3, co.y * 2, co.z * 2))), "#5A3440", "#A8704E", "#E2B080"), sharp=60, grad=0)
    for x in (-5.8, 5.8, -2.2, 2.2):
        a.add(tube([(x, 25.1 + 1.5 * cos(t), 1.5 * sin(t)) for t in [TAU * k / 18 for k in range(18)]], .38, 6, closed=True), "Bronze", iron, sharp=80, grad=0)
    loop = lambda R, sy, r, m, n=20: a.add(tube([(R * cos(t), R * sy * sin(t), 0) for t in [TAU * k / n for k in range(n)]], r, 8, closed=True), "Bronze", iron, m, sharp=80, grad=0)
    loop(2.6, 1, .72, T((0, 31, 0)))
    M = T((-1.0, -1.8, 0), (6, 10, -13))
    xform(a, M)
    C = spline([M @ V((0, 28.6, -.4)), (9.4, 21, -3.6), (12.0, 12, -4.4), (12.0, 4.4, -4.6), (10.4, 1.2, -5.2), (5.4, 1.0, -6.4), (.6, 1.0, -6.0), (-3.6, 1.0, -7.0)], 160)
    s, last, k = 0, C[0], 0
    for i in range(1, 160):                                                                            # links, every other one turned
        s += (C[i] - C[i - 1]).length
        if s >= 2.75:
            t = (C[min(i + 1, 159)] - C[i - 1]).normalized()
            loop(1.15, 1.62, .46, Matrix.Translation(C[i]) @ aim(t) @ T(r=(0, 25 + 90 * (k % 2), 0)), 16)
            s, k = 0, k + 1
    mound(a, 10.5, 7.5, 2.0, 5, p=(-1, 0, 0))
    barnacles(a, M @ V((-.6, 12, -1.3)), V((0, 0, -1)), 9, .7, 4)
    barnacles(a, M @ V((-8.4, 8, -1.2)), V((-.1, 0, -1)), 6, .6, 8)
    crust(a, M @ V((7.0, 5.0, -1.3)), (.1, .4, -1), 1.7, ORANGE3, 2, 6)
    crust(a, M @ V((.6, 20, -1.3)), (.2, .2, -1), 1.2, PINK3, 6, 5)
    for x, L in ((-6.8, 7), (-4.2, 4.6), (6.6, 5)):
        weed(a, M @ V((x, 24.6, -.9)), L, int(x + 40), ("#12604F", "#8FD77A"))
    antler(a, (-7.6, 1.0, -4.4), 4.8, PINK3, 6, 2, .42)


def bell(a):
    """Open below: swim up into it. Origin = centre of the opening."""
    a.ao, a.ao_amt, a.ground = 4, .5, False
    def copper(co, n):
        g = clamp(.35 + 1.3 * noise.noise(co * .33) + .05 * (5 - co.y) - .35 * n.y)                      # verdigris runs down from every seam
        return ramp(.5 + .45 * n.y + .2 * n.x, "#74302F", "#CE6A3C", "#FFBE8A") * (1 - g) + ramp(.5 + .5 * n.y, "#1E7F7E", "#7ED9B8") * g
    prof = [(7.2, 0), (8.35, 0), (8.5, .45), (8.25, 1.0), (7.5, 1.35), (7.3, 2.8), (7.15, 6.5), (6.8, 8.8), (5.9, 10.7), (4.3, 11.9), (2.2, 12.5), (0, 12.65), (0, 11.8), (2.0, 11.7), (3.9, 11.1), (5.3, 10.0), (6.1, 8.4), (6.45, 6.4), (6.6, 2.8), (6.75, 1.3), (7.2, 0)]
    wins = ((0, 2.5, 6.6), (125, 1.7, 6.8), (-125, 1.7, 6.8))
    shell = carve(lathe(prof, 48), *[drill(pol(az, 7, y), pol(az, 1), r, 8, 1) for az, r, y in wins])
    a.add(shell, "Bronze", lambda co, n: ramp(.4 + .3 * n.y + .05 * co.y, "#0E3F55", "#2C93A0", "#A5EDDC") if n.dot(V((co.x, .4 * (co.y - 6), co.z))) < 0 else copper(co, n), sharp=40, grad=0)
    for y, r, t in ((2.0, 7.42, .34), (9.3, 6.66, .32)):
        a.add(tube(ring_(r, y, 48), t, 7, closed=True), "Bronze", copper, sharp=80, grad=0)
    for y, r, n in ((2.0, 7.7, 22), (9.3, 6.95, 18)):
        for k in range(n):
            a.add(orb(6, 3), "Bronze", "#FFC79A", T(pol(360 * (k + .5) / n, r, y)) @ scl(.3, .3, .3), sharp=80, grad=0)
    for az, r, y in wins:                                                                                  # portholes: ring, bolts, bars
        m = turn(az, 6.95 - .05 * (az != 0), y) @ FRONT
        a.add(tube([((r + .35) * cos(t), (r + .35) * sin(t), .45) for t in [TAU * k / 32 for k in range(32)]], .52, 8, closed=True), "Bronze", lambda co, n: ramp(.5 + .5 * n.y, "#A5483A", "#F29A62", "#FFE0BC"), m, sharp=80, grad=0)
        for k in range(8):
            a.add(orb(7, 4), "Bronze", "#FFE0BC", m @ T(((r + .35) * cos(TAU * k / 8 + .4), (r + .35) * sin(TAU * k / 8 + .4), .98)) @ scl(.24, .24, .2), sharp=80, grad=0)
        for q in (0, 90):
            a.add(tube([(-r - .2, 0, .25), (r + .2, 0, .25)], .17, 6), "Bronze", "#8A4A3C", m @ T(r=(0, 0, q + 45)), sharp=80, grad=0)
    a.lathe([(4.5, 2.9), (6.7, 2.9), (6.7, 3.45), (4.6, 3.45), (4.4, 3.2), (4.5, 2.9)], "Wood", lambda co, n: ramp(.5 + .3 * n.y + .12 * (int((math.atan2(co.z, co.x) + 9) * 3) % 2), "#6A3E3A", "#C08A5A", "#F0C898"), seg=48, sharp=40, grad=0)
    a.cyl((0, 9.3, 0), (0, 12, 0), .16, "Bronze", "#8A4A3C", seg=8)
    a.lathe([(0, 9.7), (.5, 9.6), (1.15, 8.9), (1.25, 8.6), (.9, 8.75), (0, 8.9)], "Bronze", copper, seg=20, sharp=50)
    a.add(orb(18, 10), "Glow", "#FFE9C4", T((0, 7.95, 0)) @ scl(.9, 1.0, .9), glow=True, sharp=80)
    for k in range(4):
        e = V((cos(TAU * k / 4), 0, sin(TAU * k / 4)))
        a.add(tube(spline([e * 1.1 + V((0, 8.7, 0)), e * 1.16 + V((0, 7.9, 0)), V((0, 6.75, 0)) + e * .1], 7), .1, 5), "Bronze", "#8A4A3C", sharp=80, grad=0)
    a.lathe([(0, 12.3), (1.5, 12.3), (1.4, 12.9), (.7, 13.1), (0, 13.1)], "Bronze", copper, seg=20, sharp=50)
    P = [V((1.15 * cos(t), 13.5 + 1.12 * sin(t), 0)) for t in [TAU * k / 30 for k in range(30)]]                # rope eye, laid in three strands
    a.add(tube(P, .38, 9, closed=True, wob=lambda u, t: 1 + .12 * cos(3 * t + u * TAU * 8)), "Weave", lambda co, n: ramp(.5 + .5 * sin(8 * math.atan2(co.y - 13.5, co.x) + 9 * co.z), "#B48A68", "#F5DDBA"), sharp=80, grad=0)
    crust(a, pol(58, 7.35, 4.2), pol(58, 1, .1), 1.7, ORANGE3, 2, 6)
    crust(a, pol(-64, 7.5, 3.0), pol(-64, 1, 0), 1.3, PINK3, 7, 5)
    barnacles(a, pol(30, 7.3, 4.6), pol(30, 1, .1).normalized(), 7, .5, 2)
    barnacles(a, pol(-150, 7.3, 4.6), pol(-150, 1, .1).normalized(), 7, .5, 5)
    weed(a, pol(-32, 7.6, 3.4), 2.6, 9, ("#12604F", "#8FD77A"))
    weed(a, pol(150, 7.6, 3.4), 2.6, 4, ("#12604F", "#8FD77A"))


def ring_(r, y, n):
    return [V((r * cos(TAU * k / n), y, r * sin(TAU * k / n))) for k in range(n)]


def statue(a):
    """A very old Kevin. The haircut is coral now; nobody can tell the difference."""
    a.ao, a.ao_amt = 4, .65
    head = [ell((0, 17.6, .6), (4.5, 6.6, 4.0)), ell((0, 12.6, .2), (4.0, 4.6, 3.6)), box((8.4, 2.0, 2.4), .7), ell((0, 12.3, -2.9), (4.0, 2.9, 2.2)), ell((0, 10.0, -2.5), (3.0, 1.5, 1.7))]
    moved(head[2], T((0, 20.2, -2.7), (-8, 0, 0)))
    head.append(moved(box((1.9, 6.4, 2.4), .6), T((0, 17.0, -3.4), (9, 0, 0))))                              # the long nose of an island idol
    head += [ell((s * 1.2, 14.5, -4.3), (1.0, .8, .9)) for s in (-1, 1)]
    head += [ell((s * 5.1, 17.0, .5), (1.7, 3.0, 1.0), (0, s * -18, s * -4)) for s in (-1, 1)]
    body = [ell((0, 5.6, .5), (4.7, 5.0, 3.7)), ell((0, 2.4, .2), (4.4, 3.0, 3.8))]
    tail = spline([(-1.0, 2.2, -.8), (1.6, 1.5, -3.6), (4.2, 1.2, -4.6), (6.0, 1.9, -4.4), (6.3, 3.4, -4.2)], 9)
    body += [ell(p, r) for p, r in zip(tail, (2.6, 2.4, 2.1, 1.8, 1.55, 1.3, 1.1, .9, .75))]
    cuts = [moved(orb(18, 10), T((s * 2.2, 18.1, -4.0)) @ scl(1.65, 1.25, 1.5)) for s in (-1, 1)]                # sockets
    cuts += [moved(orb(14, 8), T((s * 5.6, 17.0, -.75), (0, s * -18, 0)) @ scl(1.0, 2.0, .7)) for s in (-1, 1)] + [moved(orb(10, 6), T((s * .75, 14.2, -5.5)) @ scl(.36, .34, .6)) for s in (-1, 1)]
    cuts.append(moved(box((9.5, .5, 7), .1), T((0, 11.9, -4.2))))                                               # one long flat mouth
    chip = lambda co: .16 * noise.noise(co * .55) + .07 * noise.noise(co * 1.7)
    bm = swell(carve(blend(head + body, .2, 3), *cuts), chip)
    bm = whole(thin(blend([bm], .17, 1), 5600))
    hit = on_skin(bm)
    stone_ = seastone(.5)
    fishy = lambda co: clamp((4.4 + .5 * noise.noise(co * .6) - co.y + .9 * (co.x > 4.2 and co.z < -2) * 9) / .7)
    old = lambda co, n: (stone_(co, n) * .5 + ramp(.45 + .4 * n.y + .2 * noise.noise(co * .5), "#5B4F8E", "#D6A394", "#FFE6C4") * .5) * (1 - fishy(co)) + ramp(.42 + .4 * n.y + .3 * noise.noise(co * .7), "#1C4F78", "#2FA09C", "#A9EBC0") * fishy(co)
    a.add(bm, "Rock", old, sharp=50, grad=0)
    for s in (-1, 1):                                                                                           # stone eyes, half shut since the year dot
        m = T((s * 2.2, 18.0, -2.95), (0, s * -8, 0)) @ scl(1.45, 1.15, .95)
        a.add(orb(18, 9), "Rock", "#F6E6CE", m, sharp=80, grad=.05)
        a.add(dome(rad(27), 1.04, 14, 3, .9), "Rock", "#3A3358", m @ aim((-.16, -.12, -1)), sharp=60, grad=0)
        a.add(dome(math.acos(.08), 1.12, 20, 5, 1.0), "Rock", lambda co, n: rgb("#B88E98") * (.95 + .1 * n.y), m, sharp=60, grad=.05)
        P = [hit(pol(s * az, 20, y), -pol(s * az, 1))[0] for az, y in ((84, 8.4), (72, 6.8), (56, 5.4), (40, 4.8), (24, 5.0))]      # arms laid on the belly
        a.add(stub(P, [.95, .85, .75, .7], 10, 12), "Rock", old, sharp=70, grad=0)
        for k in range(3):
            a.add(stub([P[-1] + V((s * .2, .45 - .45 * k, -.35)), P[-1] + V((s * -.85, .4 - .42 * k, -.45))], [.3, .26], 7, 4), "Rock", old, sharp=70, grad=0)
    w = tail[-1]
    for e, L in ((-46, 4.0), (30, 4.0)):                                                                        # tail fluke, held up like a hand
        u = V((sin(rad(e)), cos(rad(e)), -.08))
        a.add(blade(spline([w - u * .6, w + u * L * .35, w + u * L * .7 + V((sin(rad(e)) * .3, 0, -.2)), w + u * L], 9), [.7, 1.4, 1.5, .25], [.6, .5, .4, .15], (u.y, -u.x, 0), 0, .12, 14), "Rock", old, sharp=70, grad=0)
    for i, (y, n) in enumerate(((1.0, 11), (2.3, 11), (3.5, 10))):                                                # three rows of scales round the hips
        for k in range(n):
            az = -84 + 168 * (k + .5 * (i % 2)) / (n - .5)
            p, nn = hit(pol(az, 20, y), -pol(az, 1))
            a.add(dome(1.5, 1, 9, 2), "Rock", old, Matrix.Translation(p - nn * .08) @ aim(nn) @ scl(.85, .34, .85), sharp=80, grad=0)
    a.add(text("0", 2.6, .7, 4), "Rock", "#FFEBCF", T(hit((0, 7.4, -30), (0, 0, 1))[0] + V((0, 0, .05)), (-4, 0, 0)) @ FRONT, sharp=40, grad=0)      # squad number
    rng = random.Random(5)
    for i in range(15):                                                                                          # the haircut
        r, t = 3.9 * math.sqrt((i + .3) / 15), i * 2.39996
        x, z = r * cos(t) * 1.05, .4 + r * .92 * sin(t)
        p = hit((x, 40, z), (0, -1, 0))[0]
        h = 4.1 - .16 * r * r + rng.uniform(-.4, .5)
        c = (PINK3, ORANGE3)[i % 5 == 2]
        d = V((x, 0, z - .4)) * .12
        a.add(swell(stub([p - V((0, .8, 0)), p + d + V((0, h * .5, 0)), p + d * 2.4 + V((0, h, 0))], [1.0, .9, 1.06], 10, 6), lambda co: .34 * (.6 - cells(co, 1.05))), "Plain", lambda co, n, p=p, h=h, c=c: ramp(.1 + .75 * (co.y - p.y) / h + .5 * (.5 - cells(co, 1.05)), *c), sharp=85, grad=0)
    barnacles(a, *hit((-3.6, 14, -30), (0, 0, 1)), 6, .42, 3)
    weed(a, hit((5.2, 40, .5), (0, -1, 0))[0], 4.4, 12, ("#12604F", "#8FD77A"))
    fit(a, (13, 28, 11), True)


SOCKETS = [(5.0 * sin(rad(q)), 5.0 * cos(rad(q))) for q in (0, 120, 240)]


def sealdoor(a):
    """Sockets at (0, 5), (+-4.33, -2.5): cups for R7_Pearl, whose centre sits at z -2.4 in them."""
    a.ao, a.ao_amt, a.ground = 2.2, .6, False
    worn = lambda c: V((c.x, c.y + .07 * noise.noise(V((c.x * .5, 3, c.z * .5))), c.z)) * (1 + .012 * noise.noise(c * .35))
    tarn = lambda co, n: ramp(.4 + .25 * n.y + .45 * noise.noise(co * .3) + .12 * noise.noise(co * 1.4), "#1F5A7C", "#4FA3A4", "#A9DDBE")
    lift = lambda co, n: ramp(.5 + .3 * n.y + .4 * noise.noise(co * .35), "#5E9AA4", "#D8C4A6", "#F7E6CB")
    dish = lathe([(0, .5), (9.9, .5), (9.9, -1.2), (10.2, -1.45), (10.7, -1.2), (11, -.6), (11, .6), (10.7, 1.25), (10.1, 1.5), (6, 1.5), (0, 1.5)], 80, worn)
    for v in dish.verts:                                                                                        # milled edge, half worn away
        r, t = math.hypot(v.co.x, v.co.z), math.atan2(v.co.z, v.co.x)
        if r > 10.4:
            v.co = V((v.co.x, v.co.y, v.co.z)) - V((cos(t), 0, sin(t))) * (.26 * (.5 + .5 * cos(40 * t)) * clamp(.7 + 1.6 * noise.noise(V((cos(t), sin(t), 1)) * 1.4)))
    a.add(dish, "Rock", tarn, T(r=(90, 0, 0)), sharp=38, grad=0)
    F = T((0, 0, -1.0)) @ FRONT
    holes_ = [circ(x, y, 2.62) for x, y in SOCKETS]
    a.add(warp(decal(cut(circ(0, 0, 10.0), *holes_), 11, .45, .06, tol=.03, cuts=2.4, round_=1), lambda c: c + V((0, 0, .1 * noise.noise(V((c.x * .5, c.y * .5, 9)))))), "Rock", tarn, F, sharp=38, grad=0)
    cup = [(2.75 * sin(rad(q)), -2.75 * cos(rad(q))) for q in (0, 14, 28, 42, 56, 69)]
    for x, y in SOCKETS:
        a.add(lathe(cup + [(r * 1.07, h * 1.07) for r, h in cup[::-1]], 26), "Plain", lambda co, n: ramp(clamp((.3 - co.z) / 1.9), "#0B1E46", "#17497A", "#49A0B4"), T((x, y, -2.4), (-90, 0, 0)), glow=True, sharp=80)
        a.add(decal(cut(circ(0, 0, 3.3), circ(0, 0, 2.58)), 4, .85, .24, tol=.015, cuts=3, round_=2), "Rock", lift, F @ T((-x, y, .1)), sharp=45, grad=0)
    n, R0, W = 15, 7.75, TAU * 8.6 / 15
    def breakers():
        """One strip of curling waves, bent into a ring."""
        c = [cut(circ(W * k, 0, 1.15), circ(W * k + .72, .34, .92)) for k in range(-1, n + 1)]
        f = both(U(lambda u, v: v + .6 - .3 * np.cos(TAU * (u / W - .12)), *c), rbox(W * n / 2, 0, W * n - .02, 1.9, .1))
        bm = decal(grow(f, .05), (W * n + 2, 2), .75, .05, h=.12, tol=.03, cuts=1.6, round_=1)
        return warp(bm, lambda c: ((R0 + .75 + c.y) * cos(c.x / 8.6), (R0 + .75 + c.y) * sin(c.x / 8.6), c.z))
    a.add(breakers(), "Rock", lift, F, sharp=45, grad=0)
    a.add(decal(cut(circ(0, 0, 8.8), circ(0, 0, 8.0)), 9, .4, .14, tol=.03, cuts=4, round_=1), "Rock", lift, T((0, 0, 1.4)), sharp=45, grad=0)
    for q in (60, 180, 300):                                                                                      # little fish swim between the sockets
        fish = at(cut(U(oval(0, 0, 1.15, .62), poly([(.85, 0), (1.85, .7), (1.85, -.7)], .08)), circ(-.62, .12, .16)), 5.6 * sin(rad(q)), 5.6 * cos(rad(q)), .95, -q)
        a.add(decal(grow(fish, .05), 8, .8, .06, h=.09, tol=.015, round_=1), "Rock", lift, F, sharp=45, grad=0)
    a.add(decal(star2(1.25, .5, .2), 2, .8, .16, tol=.015), "Rock", lift, F, sharp=45, grad=0)
    a.add(decal(at(banana2(), -.2, .2, 2.4), 6, .4, .16, tol=.03, cuts=2), "Rock", lift, T((0, 0, 1.4)), sharp=45, grad=0)      # tails
    barnacles(a, V((-7.6, -6.6, -1.5)), V((0, 0, -1)), 8, .55, 3)
    barnacles(a, V((8.6, 4.6, -1.5)), V((0, 0, -1)), 5, .5, 8)
    crust(a, (6.6, -7.0, -1.6), (.1, .1, -1), 1.3, ORANGE3, 4, 5)
    crust(a, (-8.8, 3.6, -1.6), (0, .1, -1), 1.0, PINK3, 2, 4)


def pearl7(a):
    air(a, 1, 0)
    def col(co, n):
        d = co.normalized()
        c = ramp(.5 + .5 * (d.y * .85 - d.z * .25) + .05 * sin(5 * d.x + 4 * d.y), "#9068C8", "#E88FC2", "#FFC2D2", "#FFE6E2")
        sheen = clamp(1 - abs(d.y + .55 - .25 * d.x) / .3)
        return c * (1 - .28 * sheen) + rgb("#9BE8F2") * .28 * sheen
    a.add(orb(48, 26), "Plain", col, scl(2.5, 2.5, 2.5), sharp=80, grad=0)
    for x, y, s in ((-.42, .62, .42), (-.12, .80, .16)):                                                              # catch light, both sides
        for q in (-1, 1):
            d = V((x * -q, y, -q * .62)).normalized()
            a.add(orb(12, 4), "Plain", WHITE, Matrix.Translation(d * 2.4) @ aim(d) @ scl(s * 1.3, .2, s), glow=True, sharp=80)


# ------------------------------------------------------------------ the clam that closes
def rimwave(q):
    return 1.0 * cos(9 * q) * clamp(.5 + .75 * cos(q)) ** .7


def giantclam(lid):
    """Both halves share the zigzag of the lips, so they shut tight. Hinge (0, 5, 7)."""
    Z, sg = 5.6, 1 if lid else -1
    H = 6.2 if lid else 5.0
    def P(q, v, inner, lift=0.0):
        A, B_, C = (sin(q) / 10) ** 2 + (cos(q) / 8) ** 2, -2 * Z * cos(q) / 64, (Z / 8) ** 2 - 1
        rho = (-B_ + math.sqrt(B_ * B_ - 4 * A * C)) / (2 * A)                                                      # pole to rim
        w = rimwave(q)
        k = rho * v * (1 + .05 * w * v * sg) * (1 - .75 / rho if inner else 1)
        y = 5.0 + (H - (.75 if inner else 0)) * sg * max(0, 1 - v ** 2.4) ** .62 + w * v ** 1.6 + lift
        return V((k * sin(q), y if lid else max(y, 0.0), Z - k * cos(q)))
    def f(a):
        a.ao, a.ao_amt, a.ground = 4, .45, not lid
        N, VS = 90, (.08, .28, .5, .7, .86, .96, 1.0)
        hoop = lambda v, inner: [P(TAU * i / N, v, inner) for i in range(N)]
        mid = V((0, 5.0, 0))
        def col(co, n):
            d = math.hypot(co.x, Z - co.z)
            w = cos(9 * math.atan2(co.x, Z - co.z))
            if (co - mid).dot(n) > 0:                                                                                  # outside: growth bands, felt of algae near the hinge
                c = ramp(.1 + .043 * d + .27 * w * sg + .13 * sin(d * 2.1) + .1 * n.y, "#5E3A7C", "#DE7F8C", "#FFC9A6", "#FFF0D8")
                g = clamp(1.0 - .1 * d + 1.2 * noise.noise(co * .4)) * .8
                return c * (1 - g) + ramp(.5 + .5 * n.y, "#1F7F78", "#8ADBA4") * g
            return ramp(.1 + .075 * d, "#FFE3EE", "#F7B0DA", "#9B5CE0")
        a.add(loft([hoop(v, False) for v in VS] + [hoop(v, True) for v in VS[::-1]]), "Plain", col, sharp=70, grad=0)
        Q = [-2.0 + 4.0 * i / 100 for i in range(101)]                                                                 # the mantle: fat ruffled lips inside the shell's lips
        for v, r, dy, c in ((.86, .74, .62, ("#3A1480", "#8A3FE8", "#C98BFF")), (.72, .62, .62, ("#2B1066", "#6A2AC8", "#A868F4"))):
            path = [scl(.91, 1, .91) @ P(q, v, True, -sg * dy) + V((0, .22 * sin(27 * q + v * 9), 0)) for q in Q]
            a.add(tube(path, [.15, r * .7] + [r] * 9 + [r * .7, .15], 8, wob=lambda u, t: 1 + .1 * sin(u * 150 + 2 * t)), "Plain", lambda co, n, c=c: ramp(.45 - .4 * n.y * sg + .25 * sin(co.x * 2.3 + co.z * 1.9), *c), sharp=80, grad=0)
        if not lid:
            for i, q in enumerate([-1.7 + 3.4 * k / 16 for k in range(17)]):                                                 # eye spots along the lip
                p = scl(.91, 1, .91) @ P(q, .86, True, .62)
                a.add(orb(8, 5), "Plain", "#7FF6F0", T(p + V((0, .78, 0))) @ scl(.34, .24, .34), sharp=80, grad=0)
        a.add(ell((0, 5.0 + sg * .8, 7.3), (2.2, .8, .85)), "Plain", lambda co, n: ramp(.5 + .4 * n.y, "#5B3A66", "#B98A94"), sharp=80)
        if lid:
            crust(a, P(-.75, .45, False) - V((0, .1, 0)), (-.28, 1, -.12), 1.9, ORANGE3, 4, 5)
            xform(a, Matrix.Translation((0, -5, -7)))
    return f


# ------------------------------------------------------------------ what swims
_fin = fin


def fin(pts, thick=.07, cup=0.0, n=14):
    """The fin from life.py with its two sides joined at the rim: a closed shell never loses a side to culling."""
    bm, k = _fin(pts, thick, cup, n), n * 3
    bm.verts.ensure_lookup_table()
    A, C = bm.verts[1 + k:1 + 2 * k], bm.verts[2 + 3 * k:2 + 4 * k]
    for i in range(k):
        bm.faces.new((A[i], A[(i + 1) % k], C[(i + 1) % k], C[i]))
    return bm


SKIN3 = ("#1C6B74", "#4FB9A6", "#B9F0CF")


def turtle(a):
    """Older than the beach. Front flippers hang at (+-3.4, -.4, -2.4)."""
    a.ao, a.ao_amt, a.ground = 2.5, .45, False
    S = [V((0, 0, z)) for z in (-3.9, -1.35, 1.35, 3.9)] + [V((s * x, 0, z)) for s in (-1, 1) for x, z in ((2.7, -2.7), (3.2, 0), (2.7, 2.7), (1.6, 5.6), (1.8, -5.6))]
    def scute(co):
        d = sorted(math.hypot(co.x - p.x, co.z - p.z) for p in S)
        return clamp((d[1] - d[0]) / .8)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=4, radius=1)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, -.12, 0), plane_no=(0, 1, 0), clear_inner=True)
    bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary])
    moved(bm, scl(4.6, 3.3, 5.2))
    swell(bm, lambda co: .5 * scute(co) ** .55 * clamp(co.y * 2) + .05 * noise.noise(co * .8))
    def shell(co, n):
        co = co - V((0, .2, .6))
        c = ramp(.0 + .72 * scute(co) ** .8 + .05 * co.y + .14 * noise.noise(co * 1.3), "#34204E", "#A4524F", "#F2AE7C")
        g = clamp(2.4 * noise.noise(co * .5 + V((2, 0, 4))) + .5 * co.y - 1.5)
        return c * (1 - g) + ramp(.4 + .5 * n.y + .5 * noise.noise(co * 2), "#2C7A4B", "#8FD05E") * g
    a.add(bm, "Plain", shell, T((0, .2, .6)), sharp=70, grad=0)
    rim = [V((4.75 * cos(t) * (1 + .03 * cos(20 * t)), -.15 + .1 * cos(20 * t), .6 + 5.35 * sin(t) * (1 + .03 * cos(20 * t)))) for t in [TAU * k / 80 for k in range(80)]]
    a.add(tube(rim, .52, 7, closed=True), "Plain", lambda co, n: ramp(.45 + .4 * n.y + .12 * cos(20 * math.atan2((co.z - .6) / 5.35, co.x / 4.75)), "#7A3F58", "#E39A82", "#FFE0C0"), sharp=80, grad=0)
    a.add(ell((0, -.55, .5), (4.3, 1.25, 4.9)), "Plain", lambda co, n: ramp(.75 + .3 * n.y + .1 * cos(co.z * 2.4), "#C98F86", "#FFE7C8"), sharp=80, grad=0)
    skin = lambda co, n: ramp(.45 + .36 * n.y + .28 * (.5 - cells(co, 1.1)), *SKIN3)
    head_ = melt([ell((0, .9, -5.2), (1.95, 1.8, 1.9)), ell((0, .3, -6.3), (1.35, 1.1, 1.25)), ell((0, .1, -3.6), (1.5, 1.3, 1.8))], .16, 4, 1300)
    hit = on_skin(head_)
    a.add(head_, "Plain", skin, sharp=80, grad=0)
    a.add(tube([hit((x, -.15 + .28 * (x / 1.2) ** 2, -20), (0, 0, 1))[0] for x in [-1.2 + 2.4 * k / 12 for k in range(13)]], [.03, .08, .08, .03], 5), "Plain", "#1E4F58", sharp=80, grad=0)
    for s in (-1, 1):
        eyeball(a, (s * 1.28, 1.35, -5.95), .98, (0, s * -40, 0), (s * -.12, .02), 42, ("#8A5A3C", 58), "#7FD6B8", .34, s * 9, .85)
        a.add(tube(spline([hit((s * 20, .5, -6.4), (-s, 0, 0))[0], hit((s * 20, .3, -5.6), (-s, 0, 0))[0], hit((s * 20, .6, -4.8), (-s, 0, 0))[0]], 6), [.03, .1, .03], 5), "Plain", "#2E8A86", sharp=80, grad=0)      # laugh line
        for k in range(4):                                                                              # mossy eyebrow
            a.add(ell((s * (.75 + .42 * k), 2.42 - .13 * k * k * .5, -5.9 + .14 * k), (.4, .24, .32), (0, 0, s * -14 * k), 2), "Leaf", lambda co, n: ramp(.5 + .5 * n.y, "#4E9A58", "#D9F5A8"), sharp=80, grad=0)
        a.add(blade(spline([(s * 2.6, -.5, 3.6), (s * 4.2, -.7, 4.9), (s * 5.0, -1.0, 6.6)], 8), [.9, 1.15, .95, .1], [.4, .3, .12], (s * -.7, 0, .7), 0, 0, 12), "Plain", skin, sharp=80, grad=0)
    a.add(tube([(0, -.4, 5.2), (0, -.6, 6.0), (0, -.7, 6.9)], [.6, .36, .06], 8), "Plain", skin, sharp=80, grad=0)
    P = spline([(.2, 3.2, 1.9), (.75, 4.4, 2.0), (.55, 5.6, 2.0)], 7)                                         # his island
    a.add(ell((.2, 3.3, 1.9), (1.35, .55, 1.25), sub=2), "Leaf", lambda co, n: ramp(.4 + .6 * n.y, "#2C7A4B", "#A8DE68"), sharp=80, grad=0)
    a.add(tube(P, [.27, .24, .19, .22, .17], 7), "Wood", "#B5835A", sharp=60)
    for k in range(6):
        d = pol(60 * k + 10, 1)
        a.add(blade(spline([P[-1], P[-1] + d * .8 + V((0, .42, 0)), P[-1] + d * 1.5 + V((0, .1, 0)), P[-1] + d * 1.85 + V((0, -.45, 0))], 6), [.16, .4, .34, .03], .07, (-d.z, 0, d.x), -.25, 0, 6), "Leaf", lambda co, n: ramp(.4 + .5 * n.y + .3 * math.hypot(co.x - .5, co.z - 2) / 1.8, "#1F7F4A", "#63C154", "#D3F58C"), sharp=70, grad=0)
    for k in range(2):
        a.add(orb(8, 5), "Wood", "#6E4436", T(P[-1] + V((.22 - .42 * k, -.2, -.2))) @ scl(.2, .2, .2), sharp=80)


def turtleflip(sd):
    def f(a):
        """Shoulder at the origin."""
        air(a, 2, .35)
        P = spline([(0, 0, 0), (2.2, .35, -.5), (4.9, .25, .7), (7.0, -.2, 3.2)], 14)
        skin = lambda co, n: ramp(.42 + .36 * n.y + .3 * (.5 - cells(co, 1.2)) + .02 * co.x, *SKIN3)
        bm = blade(P, [1.15, 1.6, 1.75, 1.3, .12], [.62, .5, .3, .1], (.35, 0, 1), 0, 0, 16)
        a.add(bm, "Plain", skin, sharp=80, grad=0)
        a.add(ell((0, 0, 0), (1.15, .85, 1.15), sub=2), "Plain", skin, sharp=80, grad=0)
        hit = on_skin(bm)
        for x, z, r in ((1.6, -.9, .34), (2.4, .1, .4), (3.2, -.8, .34), (3.6, .6, .42), (4.5, -.1, .36), (4.7, 1.2, .34), (5.6, 1.0, .3), (5.9, 2.2, .26)):
            p, n = hit((x, 9, z), (0, -1, 0))
            spot(a, p, n, r, "#2A8088", th=.07)
        if sd < 0:
            xform(a, scl(-1, 1, 1))
    return f


def mantaskin(co, n):
    if n.y < -.12:
        return ramp(.8 + .3 * noise.noise(co * .3), "#9FC7E6", "#FFFDF4")
    return ramp(.3 + .3 * n.y + .22 * noise.noise(co * .35), "#141C58", "#2B4FB0", "#5FA8EE")


def manta(a):
    """Wings hinge along x +-2.8, y 0, z 0 (chord z -4.3 .. 2.6). Smiles underneath."""
    a.ao, a.ao_amt, a.ground = 2, .35, False
    W = curve((-6.3, 1.3), (-5.6, 2.2), (-4.4, 2.8), (-2.5, 3.0), (0, 3.0), (1.6, 2.5), (2.8, 1.4), (3.6, .6))
    HU = curve((-6.3, .3), (-5.6, .75), (-4.4, 1.15), (-2.5, 1.5), (0, 1.35), (1.6, .95), (2.8, .6), (3.6, .4))
    HD = curve((-6.3, .3), (-5.6, .5), (-4.4, .7), (-2.5, .85), (0, .75), (1.6, .55), (2.8, .4), (3.6, .3))
    Z = [-6.3, -6.0, -5.6, -5.0, -4.4, -3.4, -2.2, -1, .2, 1.2, 2.0, 2.8, 3.6]
    ring = lambda z: [V((W(z) * math.copysign(abs(cos(q)) ** .9, cos(q)), (HU(z) if sin(q) > 0 else HD(z)) * math.copysign(abs(sin(q)) ** 1.15, sin(q)), z)) for q in [TAU * k / 30 for k in range(30)]]
    a.add(loft([ring(z) for z in Z]), "Plain", mantaskin, sharp=80, grad=0)
    a.add(tube(spline([(0, 0, 3.2), (0, .12, 4.6), (0, .25, 6.0), (0, .15, 7.4)], 9), [.42, .2, .12, .05], 7), "Plain", lambda co, n: ramp(.2, "#141C58", "#2B4FB0"), sharp=80, grad=0)
    a.add(fin([(1.9, .8), (2.7, 1.75), (3.3, 1.5), (3.1, .4)], .09, n=5), "Plain", "#141C58", sharp=60, grad=0)
    a.add(tube([V((x, -.12 + .22 * (x / 1.5) ** 2, -6.36 + .13 * x * x)) for x in [-1.5 + 3.0 * k / 14 for k in range(15)]], [.06, .2, .24, .2, .06], 7), "Plain", "#0E1238", sharp=80, grad=0)
    for s in (-1, 1):
        P = spline([(s * 1.5, .05, -5.5), (s * 2.15, .0, -6.6), (s * 1.9, -.25, -7.2), (s * 1.35, -.45, -6.9)], 10)                       # the two scoops he is named for
        a.add(blade(P, [.6, .62, .5, .14], [.2, .15, .08], (0, 1, .1), 0, 0, 10), "Plain", lambda co, n: ramp(.3 + .3 * n.y, "#141C58", "#3C6BD0"), sharp=80, grad=0)
        eyeball(a, (s * 2.42, .42, -5.0), .62, (0, s * -62, 0), (s * .15, -.05), 34, None, "#2B4FB0", .28, s * 8, .75)
        for x, z, rx, rz in ((1.35, -3.0, .95, .5), (1.9, -2.3, .55, .35)):                                                             # white shoulder marks
            y = HU(z) * (1 - (x / W(z)) ** 2) ** .55
            a.add(orb(16, 5), "Plain", "#E9F6FF", Matrix.Translation((s * x, y, z)) @ aim((s * .34 * x, 1, -.1)) @ T(r=(0, s * 24, 0)) @ scl(rx, .13, rz), sharp=80, grad=0)
        for k in range(5):                                                                                                              # gills
            z = -3.6 + .55 * k
            a.add(tube([(s * .7, -HD(z) * .97, z), (s * 1.5, -HD(z) * .86, z + .12)], [.07, .07], 5), "Plain", "#7FA6CC", sharp=80, grad=0)


def mantawing(sd):
    def f(a):
        """Hinge = the z axis through the origin."""
        air(a, 2, .3)
        le, te = curve((-.6, -4.4), (2, -3.9), (4.5, -2.2), (7, .6), (9, 4.0)), curve((-.6, 2.7), (2, 2.5), (4.5, 2.3), (7, 3.0), (9, 4.5))
        y, t = curve((-.6, 0), (3, .4), (6, .55), (9, .1)), curve((-.6, .62), (2, .52), (5, .34), (9, .05))
        rows = []
        for x in (-.6, .4, 1.4, 2.4, 3.4, 4.4, 5.4, 6.4, 7.3, 8.1, 8.6, 9.0):
            c, m = (te(x) - le(x)) / 2, (te(x) + le(x)) / 2
            rows.append([V((x, y(x) + t(x) * (1.15 if sin(q) > 0 else .7) * sin(q) * (1 + .25 * cos(q)), m - c * cos(q))) for q in [TAU * k / 22 for k in range(22)]])
        def col(co, n):
            c = mantaskin(co, n)
            e = clamp((co.x - 5.5) / 3.5)
            return c * (1 - .5 * e) + rgb("#7FD6F2" if n.y > -.12 else "#8FA9D8") * .5 * e
        a.add(loft(rows), "Plain", col, sharp=80, grad=0)
        if sd < 0:
            xform(a, scl(-1, 1, 1))
    return f


EEL3, SPOTS = ("#123F5C", "#1F8F8C", "#8FE3B4"), ("#6A2BB8", "#4A1C92")
eel = lambda co, n: ramp(.4 + .4 * n.y + .16 * noise.noise(co * .9), *EEL3)


def eelfin(z0, z1, n):
    """Ridge along the back; the same height at both ends, so the pieces chain."""
    return grid(lambda u, v: ((.16 if u < .5 else -.16) * (1 - v), 1.7 + 1.1 * v, z0 + (z1 - z0) * min(1, (u * 2) if u < .5 else 2 - u * 2)), 2 * n, 2, closed_u=True)


def eelhead(a):
    """Neck end (diameter 4.2) at z +2.5."""
    a.ao, a.ao_amt, a.ground = 1.6, .5, False
    up = melt([ell((0, .1, 1.3), (2.05, 2.05, 1.5)), ell((0, .55, -.1), (1.75, 1.45, 1.9)), ell((0, .75, -1.25), (1.2, .85, 1.15))], .14, 4, 1800)
    hit = on_skin(up)
    a.add(up, "Plain", eel, sharp=80, grad=0)
    a.add(melt([ell((0, -.95, .2), (1.75, .95, 2.0)), ell((0, -.95, -1.35), (1.35, .62, 1.2))], .14, 4, 900), "Plain", lambda co, n: ramp(.55 + .4 * n.y, *EEL3) if n.y < .6 else rgb("#7A1F58"), sharp=80, grad=0)      # the underbite
    a.add(ell((0, -.25, -.4), (1.35, .55, 1.65), sub=2), "Plain", "#3A0E33", glow=True)
    for s in (-1, 1):
        for k, (x, z, h) in enumerate(((.35, -2.28, .6), (.85, -2.0, .95), (1.18, -1.45, .6), (1.4, -.8, .5), (1.52, -.15, .4))):
            a.add(lathe([(.2, -.2), (.17, .1), (.02, h)], 6), "Plain", "#FFF8E6", T((s * x, -.5, z), (8, 0, s * -4)), sharp=60, grad=0)
        for x, z in ((.6, -1.85), (1.02, -1.0)):
            a.add(lathe([(.14, -.2), (.12, .1), (.02, .42)], 6), "Plain", "#FFF8E6", T((s * x, .1, z), (180, 0, 0)), sharp=60, grad=0)
        eyeball(a, (s * 1.08, 1.32, -.75), .56, (0, s * -42, 0), (s * -.1, -.1), 24, ("#FF8A6A", 52), "#1F8F8C", .22, s * -20, .85)
        a.add(tube([hit((s * .42, .95, -20), (0, 0, 1))[0] + V((0, 0, .1)), V((s * .5, 1.25, -2.45)), V((s * .62, 1.55, -2.5))], [.15, .13, .17], 7), "Plain", "#8FE3B4", sharp=80, grad=0)
        for k, (y, z, r) in enumerate(((.2, 1.5, .46), (1.2, 1.3, .36), (-.7, 2.0, .34), (.75, .45, .3), (-.1, .35, .26), (1.6, .7, .24))):
            p, n = hit((s * 20, y, z), (-s, 0, 0))
            spot(a, p, n, r, SPOTS[k % 2], th=.07)
    for x, z, r in ((.5, 1.7, .34), (-.6, .7, .3), (.35, -.2, .22)):
        p, n = hit((x, 20, z), (0, -1, 0))
        spot(a, p, n, r, SPOTS[0], th=.07)


def eelseg(a):
    """Chain them every 2.8 to 3.2 studs, axis z; the ends are domes, so a bend never opens."""
    a.ao, a.ao_amt, a.ground = 1.6, .3, False
    R = [(0, -1.8), (.9, -1.72), (1.5, -1.45), (1.95, -.95), (2.16, -.3), (2.2, 0), (2.16, .3), (1.95, .95), (1.5, 1.45), (.9, 1.72), (0, 1.8)]
    bm = moved(lathe(R, 26), T(r=(90, 0, 0)))
    a.add(bm, "Plain", lambda co, n: eel(co, n) + (rgb("#BDEFC6") - eel(co, n)) * clamp((-n.y - .45) / .4), sharp=80, grad=0)
    hit = on_skin(bm)
    a.add(fin([(-1.35, 1.6), (-1.1, 2.62), (0, 2.9), (1.1, 2.62), (1.35, 1.6)], .16, n=5), "Plain", lambda co, n: ramp((co.y - 1.8) / 1.1, "#4A1C92", "#C05BE8"), sharp=60, grad=0)
    for k, (az, z, r) in enumerate(((35, .5, .42), (70, -.6, .5), (105, .7, .36), (-40, -.5, .46), (-75, .55, .42), (-108, -.6, .4), (12, -.9, .28), (-12, 1.0, .26))):
        d = V((sin(rad(az)), cos(rad(az)), 0))
        p, n = hit(d * 9 + V((0, 0, z)), -d)
        spot(a, p, n, r, SPOTS[k % 2], th=.07)


# ------------------------------------------------------------------ the sea in a bottle
KX, KK = [x for x, _ in BOT[1:]][::-1], [k for _, k in BOT[1:]][::-1]
kof = lambda x: float(np.interp(x, KX, KK))
kin = lambda x: kof(x + 1.7 * clamp((x - 43) / 4))                                       # the same, inside: the thick base comes sooner
BEAMS = ((-41, 3.4, .75), (-27, 1.9, .5), (-16, 4.2, 1.0), (-3, 2.0, .55), (9, 3.4, .85), (21, 1.8, .45), (31, 4.0, .8), (44, 2.4, .5))          # middle, half width, strength


def sea2(u, y):
    """The painted water at screen position u (= -x), y: sun above, navy below, light falling in slanted shafts."""
    if y > 21.2:
        return ramp((y - 21) / 5, "#D8FFF0", "#F6FFFA")
    c = ramp((y + 24) / 45.5, "#0A1C4C", "#0F3B78", "#17699C", "#27A3B4", "#62DAC8", "#B2F7DF")
    s, spread = u + (21 - y) * .42, 1 + (21 - y) / 46
    i = sum(k * math.exp(-((s - m) / (w * spread)) ** 4) for m, w, k in BEAMS)
    i *= .36 * clamp((y + 20) / 36) ** .9
    c = c + (rgb("#C4FFEA") - c) * clamp(i)
    return c + (rgb("#C9FFEC") - c) * .5 * clamp((u - 47) / 22)                                                # daylight in the neck: that is the way in


def within7(z):
    """The bottle's own inside at depth z, u across."""
    def f(u, v):
        k = np.interp(-u + 1.7 * np.clip((-u - 43) / 4, 0, 1), KX, KK)
        return np.abs(v) - (BY * k - 1.95) * np.clip(1 - (np.clip(z + .9 - CUTZ, 0, None) / (BZ * k - 1.9)) ** 2.6, 0, 1) ** (1 / 2.6)
    return both(f, rbox(3, 0, 118, 60, .1))


def twig2(u, v, h, t=0.0, n=4, r=.5, s=1):
    """Branching coral as strokes."""
    out = []
    def go(x, y, t, l, r, n):
        x2, y2 = x + l * sin(t), y + l * cos(t)
        out.append(line([(x, y), (x2, y2)], [r, r * .8]))
        if n:
            go(x2, y2, t - .42, l * .78, r * .8, n - 1)
            go(x2, y2, t + .5 * s, l * .74, r * .8, n - 1)
    go(u, v, t, h * .34, r, n)
    return U(*out)


def table2d(u, v, h, w):
    return melt2(.5, line([(u, v), (u + .2 * w * .1, v + h)], [w * .13, w * .07]), oval(u, v + h, w * .5, w * .085), oval(u - w * .2, v + h * .62, w * .27, w * .06), oval(u + w * .24, v + h * .42, w * .22, w * .055))


def kelp2d(u, v, h, seed, r=.28):
    sway = lambda k: u + 1.0 * sin(k * 5 + seed) * k ** .6
    P = [(sway(k / 14), v + h * k / 14) for k in range(15)]
    l = min(1, h / 12)
    leaf = [oval(x + s * 1.0 * l, y + .7 * l, 1.25 * l, .36 * l, s * 48) for i, (x, y) in enumerate(P[2:-1]) for s in ((-1) ** i,)]
    return U(line(P, [r, r * .5]), *leaf)


def pipes2d(u, v, hs, w):
    n = (len(hs) - 1) / 2
    return U(*[U(line([(u + w * .8 * (i - n), v), (u + w * 1.2 * (i - n), v + h * .6), (u + w * 1.5 * (i - n), v + h)], [w * .36, w * .46, w * .42], 8), oval(u + w * 1.5 * (i - n), v + h, w * .62, w * .24, -8 * (i - n))) for i, h in enumerate(hs)])


def ground2d(y0, amp, f, p):
    return lambda u, v: (v - (y0 + amp * np.sin(u * f + p) + amp * .5 * np.sin(u * f * 2.3 + 2 * p))) * .9


def bottle7(a):
    """Cut away on the front (-z). Free inside: x +-44, y +-25, z -6 .. 6. Water to y 21, sand from y -21 down, neck open at -x."""
    a.ao, a.ao_amt, a.ground = 7, .4, False
    NQ = 22
    O, I = [[[V((x - th * clamp((x - 46) / 4), *section(pi * j / NQ, max(0, BY * k - th * (k > 0)), max(0, BZ * k - th * (k > 0))))) for j in range(NQ + 1)] for x, k in BOT] for th in (0, 1.5)]
    bm = bmesh.new()
    O, I = [[[bm.verts.new(p) for p in row] for row in g] for g in (O, I)]
    n = len(BOT) - 1
    for i in range(n):
        for j in range(NQ):
            bm.faces.new((O[i][j], O[i + 1][j], O[i + 1][j + 1], O[i][j + 1]))
            bm.faces.new((I[i][j], I[i][j + 1], I[i + 1][j + 1], I[i + 1][j]))
        for j in (0, NQ):
            bm.faces.new((O[i][j], O[i + 1][j], I[i + 1][j], I[i][j]))
    for i in (0, n):
        for j in range(NQ):
            bm.faces.new((O[i][j], O[i][j + 1], I[i][j + 1], I[i][j]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-3)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges[:], dist=1e-3)
    a.add(bm, "Plain", lambda co, nn: mixc("#1F8F86", "#7FDCC6", .45 + .35 * nn.y + .012 * co.y), sharp=60, grad=0)
    # the painted water: an even net in x and y, so the picture is as sharp at the edges as in the middle; lit as a flat canvas
    def wall(u, v):
        x = 49.3 - 121.1 * u
        k = kin(x)
        t = sin((v - .5) * pi * .985) * .55 + (v - .5) * 2 * .45
        by, bz = BY * k - 1.75, BZ * k - 1.75
        return (x, by * t, CUTZ + bz * max(0, 1 - abs(t) ** 2.6) ** (1 / 2.6))
    g = grid(wall, 84, 42)
    g.normal_update()
    if sum(f.normal.z for f in g.faces) > 0:
        bmesh.ops.reverse_faces(g, faces=g.faces[:])
    a.add(g, "Plain", lambda co, nn: sea2(-co.x, co.y), normals=lambda co: V((0, 0, -1)), glow=True)
    k0 = [BY * kin(49.2) - 1.75, BZ * kin(49.2) - 1.75]
    def end(u, v):
        t = 2 * u - 1
        return (49.2, k0[0] * t, CUTZ + k0[1] * v * max(0, 1 - abs(t) ** 2.6) ** (1 / 2.6))
    g = grid(end, 28, 5)
    g.normal_update()
    if sum(f.normal.x for f in g.faces) > 0:
        bmesh.ops.reverse_faces(g, faces=g.faces[:])
    a.add(g, "Plain", lambda co, nn: sea2(-co.x, co.y) * .93, normals=lambda co: V((-.6, 0, -1)), glow=True)
    # glass edge: round the cut, and round the open mouth behind it
    edge = [V((x, BY * k, CUTZ)) for x, k in BOT[3:]]
    lip = [V((-72, *section(pi * j / 12, BY * BOT[-1][1], BZ * BOT[-1][1]))) for j in range(1, 12)]
    base = [V((52, BY * BOT[3][1] * (1 - k / 4), CUTZ)) for k in range(1, 8)]
    a.add(tube(edge + lip + [V((p.x, -p.y, p.z)) for p in edge[::-1]] + base[::-1], 1.15, 10, closed=True), "Plain", "#8FE9D2", sharp=80, glow=True)
    a.add(tube([V((q.x, q.y + .35, CUTZ - .95)) for q in edge[4:26]], [.1, .42, .42, .1], 6), "Plain", WHITE, sharp=80, glow=True)          # the shine on the rim
    a.add(tube([V((q.x, -q.y + .2, CUTZ - .95)) for q in edge[3:11]], [.08, .34, .08], 6), "Plain", WHITE, sharp=80, glow=True)
    for x0, x1, q, r in ((36, -8, .62, 1.9), (-15, -27, .62, 1.6), (30, 8, .84, .9)):                                                           # long reflections on the outside
        a.add(tube([V((x0 + (x1 - x0) * k / 10, *section(pi * q * .5, BY - .1, BZ - .1))) for k in range(11)], [.15, r, r, .15], 8, flat=.35), "Plain", "#D6FFF3", sharp=80, glow=True)
    # three sheets of scenery, each further one closer to the colour of the water
    def sheet_(f, z, tint, k, rim):
        g_ = both(f, within7(z))
        col = lambda co, nn: sea2(-co.x, co.y) * (1 - k) + (ramp((co.y + 22) / 26, *tint)) * k
        if rim:
            a.add(decal(both(grow(f, .22), within7(z)), (66, 27), .3, .05, h=.5, tol=.12, round_=1), "Plain", lambda co, nn: col(co, nn) * (1 - rim) + sea2(-co.x, co.y + 13) * rim, T((0, 0, z + .75)) @ FRONT, glow=True, sharp=40)
        a.add(decal(g_, (66, 27), .6, .08, h=.5, tol=.1, cuts=5, round_=1), "Plain", col, T((0, 0, z + .6)) @ FRONT, glow=True, sharp=40)
    col2 = lambda u, w, top: U(rbox(u, (top - 24) / 2, w, top + 24, .1), rbox(u, top - .3, w * 1.6, 1.0, .2), rbox(u, top - 1.3, w * 1.3, .8, .2))
    idol = melt2(.5, rbox(33.5, -5, 9.6, 18, 3.6), rbox(33.5, -14, 12, 8, 2), oval(33.5, -5.0, 5.8, 3.4), oval(27.6, -.8, 1.5, 2.5), oval(39.4, -.8, 1.5, 2.5), *[line([(30 + 1.75 * i, 2), (29.2 + 2.15 * i, 6.2 + (i % 2) * 1.3 - abs(i - 2) * .5)], [.95, .85]) for i in range(5)])
    idol = cut(idol, rbox(31.2, .6, 2.6, .95, .4), rbox(35.8, .6, 2.6, .95, .4), rbox(33.5, -5.6, 7.2, .5, .2))
    far = U(ground2d(-13.5, 1.6, .13, .6), col2(-41, 2.6, 4.2), col2(-34, 2.6, 4.2), col2(-27, 2.6, -2.4), poly([(-44, 4), (-31, 4), (-31, 6.2), (-34.4, 7.4), (-37.5, 9.3), (-44, 6)], .1), rbox(-22.6, -13.6, 3, 1.8, .3, 24), idol,
            cut(U(rbox(3, -11.2, 17, 14, .4)), U(circ(3, -11.5, 5.2), rbox(3, -17, 10.4, 11, .1))))
    sheet_(far, 12.0, ("#0C2A62", "#1D6C9C"), .5, .0)
    mid = U(ground2d(-16.2, 1.5, .17, 2.4), table2d(-18, -18, 8.6, 12), table2d(-44, -17, 13.5, 11), kelp2d(20.5, -18, 19, 1), kelp2d(23.5, -18, 13.5, 3), kelp2d(-30, -18, 12.5, 5), twig2(45, -17, 13, -.1, 4, .62), pipes2d(8.6, -17.4, (4.6, 6.8, 3.4), 1.7), twig2(-4, -17, 6.4, 0, 3, .42))
    sheet_(mid, 9.8, ("#0B1F52", "#1B5A8E"), .72, .22)
    near = U(ground2d(-18.6, 1.1, .21, 4.2), melt2(1.5, oval(-47, -18, 9, 8), oval(-37, -20, 8, 4.4)), twig2(-36.5, -17.4, 9, .12, 4, .5), pipes2d(-51, -12, (5, 8.4, 6.2), 2.0), melt2(1.5, oval(47, -18, 10, 5.4), oval(35, -20, 7, 3.6)), table2d(41, -15, 6.6, 9.5), kelp2d(32.6, -18.5, 11, 2, .3), kelp2d(48.5, -15, 15, 4, .3),
             twig2(-11, -19, 4.6, .1, 3, .36), table2d(15.4, -19.4, 3.8, 6), pipes2d(-24, -19, (2.4, 3.8, 2.0), 1.2), pipes2d(2.4, -19.6, (2.2, 3.4), 1.1))
    sheet_(near, 7.4, ("#10164A", "#3A2C86"), .9, .3)
    # sand, seen in section against the glass
    xs = [x for x in np.linspace(49.4, -55, 64) if BY * kin(x) - 1.7 > 21.45]
    zw = lambda x, y: CUTZ + (BZ * kin(x) - 1.7) * max(0, 1 - (abs(y) / (BY * kin(x) - 1.7)) ** 2.6) ** (1 / 2.6)
    rows = []
    for x in xs:
        z1 = zw(x, 21.0)
        by, bz = BY * kin(x) - 1.7, BZ * kin(x) - 1.7
        row = [V((x, -21 + .16 * sin(x * .55 + z * .5) * clamp((z + 7) / 2) + .2 * noise.noise(V((x * .2, z * .2, 1))) + .9 * clamp((z - 6.2) / 4) ** 1.5 * (.7 + .6 * noise.noise(V((x * .12, 3, 0)))), z)) for z in [CUTZ + .25 + (z1 - CUTZ - .3) * (k / 9) for k in range(10)]]
        q0 = math.acos(clamp((20.9 / by) ** (1 / .77)))
        low = [V((x, *section(pi - q0 * (1 - k / 7), by, bz))) + V((0, 0, .25 if k == 7 else 0)) for k in range(8)]
        rows.append(row + low + [low[-1].lerp(row[0], k / 6) for k in range(1, 6)])
    a.add(loft(rows), "Sand", lambda co, nn: rgb("#2F4E80") if co.z > CUTZ + 1 and nn.y < .2 else ramp(.5 + .4 * max(0, nn.y) + .16 * noise.noise(V((co.x * .12, co.y * .5, co.z * .3))) + .075 * (co.y + 21) + .05 * sin(co.y * 3.6 + 1.6 * noise.noise(V((co.x * .07, 0, 0)))) - .02 * max(0, co.z), "#274678", "#7E98A6", "#D6CCA6", "#F1E8C8"), sharp=55, glow=True)
    for x, z, s, c in ((-29, 8.2, 1.5, PINK3), (12, 7.8, 1.1, ORANGE3), (36.5, 8.0, 1.6, ORANGE3)):                                           # a few real things half out of it, well behind the stage
        crust(a, (x, -20.4, z), (0, 1, -.15), s * 1.4, c, int(x), 5)
    # the surface: a bright skin of water that climbs the glass
    rows = []
    for x in xs:
        z1, e = zw(x, 21.2), max(0, 1 - min(abs(x - xs[0]), abs(x - xs[-1])) / 2.6) ** 2
        Z = [CUTZ + .1, CUTZ + .5, CUTZ + 1.3, (CUTZ + z1) / 2, z1 - 1.4, z1 - .5, z1 - .05]
        Y = [.75, .28, .05, 0, .05, .28, .75]
        top = [V((x, 21 + .14 * sin(x * .42 + z) + max(y, e * 1.3), z)) for y, z in zip(Y, Z)]
        rows.append(top + [p - V((0, .34, 0)) for p in top[::-1]])
    a.add(loft(rows), "Plain", lambda co, nn: ramp(.5 + .9 * noise.noise(V((co.x * .22, 0, co.z * .5))), "#8CEBDC", "#E6FFF6"), sharp=70, glow=True)
    a.add(tube([r[0] + V((0, -.1, -.2)) for r in rows], [.1] + [.3] * 8 + [.1], 7), "Plain", WHITE, sharp=80, glow=True)
    rng = random.Random(6)
    for i in range(16):                                                                                                                          # strings of air, at the back
        x0, k = ((-13, 4), (25, 5), (-39, 4), (41, 3))[i % 4]
        y, s = -14 + 8.2 * (i // 4) + rng.uniform(-1, 1), rng.uniform(.28, .6)
        a.add(orb(8, 6), "Plain", lambda co, nn, x0=x0: sea2(-co.x, min(20.5, co.y + 12 + 4 * nn.y)), T((x0 + rng.uniform(-.9, .9), y, 6.9)) @ scl(s, s, s * .6), sharp=80, glow=True)
    # cradles
    hold = lambda u, v: v - (-np.abs(np.clip(1 - (np.abs(u - CUTZ) / BZ) ** 2.6, 0, 1)) ** (1 / 2.6) * BY)        # inside the bottle -> negative above its floor
    for x in (-30, 30):
        f = cut(U(rbox(7, -27.5, 29, 12, 1.4)), lambda u, v: -hold(u, v) - .2, rbox(7, -33.4, 13, 3.4, 1.4))
        a.add(decal(f, (24, 35), 7, .7, h=.4, tol=.06, cuts=4), "Wood", lambda co, nn: rgb(WOOD) * (.9 + .16 * noise.noise(V((co.x * .3, co.y * .9, co.z * .15)))), T((x - 3.5, 0, 0), (0, 90, 0)) @ scl(-1, 1, 1), sharp=45)
        for z in (-4.6, 18.6):
            a.add(orb(12, 6), "Bronze", BRASS, T((x, -29.5, CUTZ - .2 if z < 0 else 21.7)) @ scl(1, 1, .5), sharp=80)


def cork(a):
    """Lies on its side along x, thin end at -x, the maker's mark burnt into the thick one."""
    a.ao = 4
    R = lambda x: 5.5 - .62 * clamp((6 - x) / 12)
    pit = lambda co: -.34 * clamp(1.6 * (noise.noise(co * 1.1 + V((5, 0, 0))) - .34))
    prof = [(0, -6), (2.4, -6), (4.2, -6), (4.75, -5.75)] + [(R(x), x) for x in [-5.2 + 10.4 * k / 12 for k in range(13)]] + [(5.2, 5.8), (4.6, 6), (2.6, 6), (0, 6)]
    bm = lathe(prof, 40, lambda c: c + V((c.x, 0, c.z)).normalized() * (pit(c) * (math.hypot(c.x, c.z) > 4)))
    m = T((0, 5.5, 0), (0, 0, -90))
    inv = m.inverted()
    def col(co, n):
        q = inv @ co
        c = ramp(.58 + .55 * noise.noise(q * .55) + .25 * noise.noise(q * 1.9) + 1.2 * pit(q), "#7A4A34", "#C68A58", "#F0C794")
        w = clamp((-2.6 + .9 * noise.noise(q * .5) - q.y) / 1.2)                                                                                # where the sea has been at it
        return c * (1 - w * .25) + rgb("#7A5A78") * w * .2
    a.add(bm, "Wood", col, m, sharp=42, grad=.12)
    a.add(decal(cut(circ(0, 0, 3.6), circ(0, 0, 3.2)), 4, .16, .04, tol=.03), "Wood", "#5A3428", T((5.95, 5.5, 0), (0, 90, 0)), sharp=45)
    a.add(decal(banana2(1.35), 4, .16, .04, tol=.03), "Wood", "#5A3428", T((5.95, 5.1, 0), (0, 90, 0)) @ T((0, .1, 0)), sharp=45)
    rng = random.Random(3)
    hit = on_skin(bm)
    for k in range(46):
        t, x = k * 2.39996, rng.uniform(-5, 5)
        d = V((0, cos(t), sin(t)))
        p, nn = hit(d * 20 + V((x, 5.5, 0)), -d)
        a.add(orb(7, 3), "Wood", "#7E4C34", Matrix.Translation(p) @ aim(nn) @ T(r=(0, 90 * (k % 3), 0)) @ scl(rng.uniform(.3, .62), .06, rng.uniform(.14, .26)), sharp=80, grad=0)
    barnacles(a, V((-3.4, 10.0, -1.4)), V((0, 1, -.35)).normalized(), 6, .55, 3)


# ------------------------------------------------------------------ the stage in the bottle: 3 to 4 deep, read from dead ahead
def btwreck(a):
    """Bow at screen left, snapped off at the right. Deck 20 wide, top y 0."""
    a.ao, a.ao_amt, a.ground = 2.5, .5, False
    J = [(10.2, -.1), (11.4, -1.1), (9.8, -1.8), (12.0, -2.9), (9.6, -3.6), (10.8, -4.8), (8.2, -5.3), (8.8, -6.4)]
    hull = poly([(-10.6, -.1), (-13.2, 1.5), (-12.9, -1.0), (-11.4, -3.9), (-9.0, -5.8), (-6.0, -6.4)] + J[::-1], .1)
    hole = poly([(1.2 + 3.1 * (1 if k % 2 else .6) * cos(TAU * k / 14 + .2), -3.2 + 2.2 * (1 if k % 2 else .62) * sin(TAU * k / 14 + .2)) for k in range(14)], .05)
    plank_ = lambda co, n: rgb(("#B07F5E", "#C9996F", "#936455")[int((co.y + 20) / 1.5) % 3]) * (1.04 + .2 * noise.noise(V((co.x * .3, co.y * 2, 0))))
    a.add(decal(cut(hull, hole), (14, 8), 3, .3, tol=.04, cuts=1.5), "Wood", plank_, T((0, 0, 1.5)) @ FRONT, sharp=45)
    for x in (.4, -2.6):                                                                                  # ribs behind the hole
        a.add(box((.55, 5.6, .6), .15), "Wood", OLDD, T((x, -3.2, 1.2), (0, 0, 6)))
    for y, u0, u1 in ((-.5, -10.8, 10.6), (-2.9, -12.0, -1.4), (-4.8, -10.4, 8.4)):                          # wales
        a.add(box((u1 - u0, .5, 3.5), .16), "Wood", OLDD, T((-(u0 + u1) / 2, y, 0)), sharp=45)
    a.add(box((20, .5, 3.4), .12, 2.5), "Wood", lambda co, n: rgb(("#C9A27A", "#B58C69")[int((co.x + 40) / 2.5) % 2]), T((0, -.25, 0)), sharp=45)
    M = spline([(1.6, -.4, 1.1), (.4, 3.0, 1.1), (-1.4, 6.6, 1.0), (-3.2, 9.4, .9)], 8)                       # the mast, leaning to screen right
    a.add(tube(M, [.72, .62, .5], 10), "Wood", grain(OLD), sharp=70)
    for k in range(5):
        q = V((.34 * cos(k * 1.26), 0, .34 * sin(k * 1.26)))
        a.add(tube([M[-1] + q, M[-1] + q * 1.1 + V((-.35, .6 + .28 * (k % 3), 0))], [.17, .02], 5), "Wood", "#D9B48A")
    a.add(tube([(3.2, 5.2, .8), (-.8, 5.8, .6), (-4.9, 7.2, .8)], [.2, .34, .2], 8), "Wood", OLDD, sharp=70)
    low = (1.0, .7, .92, .55, .8, .42)
    a.add(grid(lambda u, v: (2.6 - 6.6 * u, 5.2 + 1.7 * u * u - 4.2 * v * float(np.interp(u * 5, range(6), low)), .5 - .7 * sin(pi * v) * sin(pi * u)), 10, 5, -.18), "Weave", lambda co, n: ramp((co.y - 1) / 5, "#B59A9A", "#FFF1DC"), sharp=70, grad=0)
    a.add(tube(spline([M[-1] + V((.2, -.4, 0)), (4.6, 4.6, 1.0), (9.0, 1.4, 1.0)], 10), .12, 5), "Weave", "#E9D7B4", sharp=80)
    for x, h in ((11.0, 2.2), (8.8, 1.6), (6.4, 1.9)):                                                         # what is left of the rail
        a.add(box((.5, h, .5), .12), "Wood", OLDD, T((x, h / 2 + (.2 if x > 10 else -.1), 1.2), (0, 0, 5)))
    keyshell(a, T((12.0, -.6, -1.3)) @ FRONT, 2.0, CORAL, 5, 3)
    barnacles(a, V((6.6, -2.2, -1.6)), V((0, 0, -1)), 6, .42, 3)
    barnacles(a, V((-5.4, -4.2, -1.6)), V((0, 0, -1)), 5, .4, 5)
    crust(a, (4.6, -5.6, -1.4), (0, 0, -1), 1.1, ORANGE3, 3, 5)
    crust(a, (-7.6, -1.6, -1.5), (0, 0, -1), .8, PINK3, 5, 4)
    for x in (8.4, -3.4, -8.4):
        weed(a, V((x, -.2, -1.7)), 2.4, int(x + 30), ("#12604F", "#8FD77A"))


def btcoral(down):
    """Round ends, flat in z. Up: pink to peach, against the navy. Down: violet to orchid, against the light."""
    def f(a):
        a.ao, a.ao_amt, a.ground = 2, .45, False
        c = ORCHID3 if down else ("#7A1E6A", "#FF4A6C", "#FFB088")
        limbs = (((0, -.5), (.35, 6), (-.3, 12), (.2, 16.4), 1.75, 1.15), ((.2, 2.6), (2.1, 4.2), (2.6, 6.4), (2.5, 8.6), 1.15, .85), ((0, 5.6), (-1.9, 7.2), (-2.5, 9.6), (-2.35, 12.0), 1.1, .85), ((.1, 9.6), (1.7, 11.0), (2.2, 12.8), (2.05, 14.4), .95, .72), ((-.1, 1.4), (-1.9, 2.4), (-2.5, 3.8), (-2.4, 5.0), .95, .75))
        for i, (p0, p1, p2, p3, r0, r1) in enumerate(limbs):
            s = -1 if down else 1
            P = [(s * x, y, .2 * (-1) ** i * (i > 0)) for x, y in (p0, p1, p2, p3)]
            bm = swell(stub(P, [r0 * 1.15, r0, (r0 + r1) / 2, r1], 13, 18 if i == 0 else 9), lambda co: .5 * (.6 - cells(co, 1.5)))
            a.add(bm, "Plain", lambda co, n: ramp(.08 + .05 * co.y + .7 * (.52 - cells(co, 1.5)) + .16 * abs(co.x), *c), sharp=85, grad=0)
        foot = ("#2B1A66", "#4A3A96") if down else ("#37307A", "#9A5FA6")
        a.add(swell(orb(22, 8), lambda co: .06 * noise.noise(co * 3)), "Rock", lambda co, n: ramp(.4 + .5 * n.y, *foot), scl(3.1, 1.1, 2.5), sharp=70, grad=0)
        fit(a, (7, 18, 3.8), True)
        if down:
            xform(a, T(r=(0, 0, 180)))
    return f


def bturchin(a):
    a.ao, a.ao_amt, a.ground = .8, .3, False
    a.add(orb(22, 12), "Plain", lambda co, n: ramp(.5 + .5 * n.y, "#160A2E", "#3B1D6E"), scl(1.35, 1.35, 1.35), sharp=80, grad=0)
    rng = random.Random(2)
    for i in range(86):
        y = 1 - (i + .5) * 2 / 86
        d = V((math.sqrt(1 - y * y) * cos(i * 2.39996), y, math.sqrt(1 - y * y) * sin(i * 2.39996)))
        if d.z < -.72 and abs(d.y) < .62:
            continue                                                                                        # room for the face
        L = 2.5 if i % 2 else 2.15
        a.add(lathe([(.2, 1.15), (.13, 1.7), (.012, L)], 5), "Plain", lambda co, n: ramp((co.length - 1.3) / 1.15, "#241048", "#6A2FC0", "#E58BFF"), aim(d + V((rng.uniform(-.08, .08), rng.uniform(-.08, .08), 0))), sharp=50, grad=0)
    for s in (-1, 1):
        eyeball(a, (s * .5, .2, -1.18), .46, (0, s * -10, 0), (s * -.1, -.05), 22, ("#FF3B3B", 62), "#2A1456", .3, s * 24, .6)
    a.add(tube([(-.42, -.52, -1.27), (-.2, -.42, -1.32), (0, -.5, -1.33), (.2, -.42, -1.32), (.42, -.52, -1.27)], .06, 5), "Plain", "#FF8AA0", sharp=80, grad=0)
    fit(a, (5, 5, 5))


def btjelly(a):
    """Switched on."""
    a.ao, a.ao_amt, a.ground = 1.5, .3, False
    R = lambda y: 2.6 * math.sqrt(max(0, 1 - ((y - .6) / 3.0) ** 2)) if y > .6 else 2.6 + .12 * (.6 - y)
    prof = [(0, 3.6)] + [(R(y), y) for y in (3.45, 3.1, 2.5, 1.8, 1.1, .5, 0, -.2)] + [(2.35, -.35), (2.0, .1), (1.5, .7), (0, 1.0)]
    frill = lambda c: V((c.x * (1 + .05 * cos(9 * math.atan2(c.z, c.x)) * (c.y < .6)), c.y + (.24 * cos(9 * math.atan2(c.z, c.x)) if c.y < .2 and math.hypot(c.x, c.z) > 1.8 else 0), c.z))
    a.add(lathe(prof, 36, frill), "Plain", lambda co, n: ramp(.1 + .28 * co.y + .12 * n.y, "#C22E9A", "#FF6FB5", "#FFD0E6") if n.y > -.3 or co.y < 0 else rgb("#8E1F86"), sharp=80, grad=0)
    for k in range(9):                                                                                      # thin live wires over the dome
        t = TAU * (k + .5) / 9
        a.add(tube([V((cos(t) * (R(y) + .02), y, sin(t) * (R(y) + .02))) for y in (.35, .9, 1.5, 2.1, 2.7, 3.15)], [.03, .085, .085, .03], 5), "Glow", "#8FF6FF", glow=True, sharp=80)
    for s in (-1, 1):
        a.add(orb(10, 6), "Plain", INK, T((s * .78, 1.15, -2.42)) @ scl(.26, .36, .12), glow=True)
        a.add(orb(6, 4), "Plain", WHITE, T((s * .78 + .08, 1.3, -2.53)) @ scl(.09, .11, .05), glow=True)
    a.add(tube([(-.3, .62, -2.57), (0, .52, -2.6), (.3, .62, -2.57)], .05, 5), "Plain", INK, glow=True)
    for k in range(6):                                                                                        # zigzag: they mean it
        t = TAU * (k + .25) / 6
        e, s = V((cos(t), 0, sin(t))) * 1.55, V((-sin(t), 0, cos(t)))
        n = 6 - (k % 2)
        P = [e * (1 - .05 * j) + s * (.38 * (-1) ** j * (j > 0)) + V((0, .1 - .82 * j, 0)) for j in range(n)]
        a.add(tube(P, [.2, .16, .05], 6), "Plain", lambda co, nn: ramp(-co.y / 4, "#FF6FB5", "#9B5CF0"), sharp=40, grad=0)
        a.add(orb(7, 4), "Glow", "#8FF6FF", T(P[-1]) @ scl(.15, .2, .15), glow=True, sharp=80)
    for k in range(3):
        a.add(tube(spline([(.5 - .5 * k, .8, .2), (.8 - .8 * k, -1, 0), (.4 - .4 * k, -2.6, .1)], 9), [.42, .3, .06], 7, wob=lambda u, t: 1 + .18 * cos(u * 40)), "Plain", "#FFB9DA", sharp=80, grad=0)
    fit(a, (5.5, 8, 5.5))
    xform(a, scl(1, 1, .72))


def btangler(a):
    """Swims toward +x. Has not slept since the trench opened."""
    a.ao, a.ao_amt, a.ground = 2, .5, False
    P3 = ("#1B1240", "#5A3790", "#C08AD0")
    warty = lambda co, n: ramp(.42 + .3 * n.y + .4 * (.5 - cells(co, 1.3)) - .03 * co.x, *P3)
    top = melt([ell((-.6, .6, 0), (4.6, 3.5, 1.75)), ell((1.8, 1.5, 0), (3.2, 2.2, 1.7)), ell((-4.6, .2, 0), (1.9, 1.5, .9))], .2, 4, 1900)
    top = carve(top, moved(orb(26, 14), T((4.3, -2.0, 0), (0, 0, 14)) @ scl(4.8, 2.5, 4)))
    hit = on_skin(top)
    a.add(top, "Plain", warty, sharp=55, grad=0)
    a.add(ell((1.2, -1.6, 0), (3.6, 1.5, 1.35)), "Plain", "#2A0A26", glow=True)
    low = melt([ell((2.0, -3.1, 0), (4.6, 1.35, 1.8)), ell((5.6, -2.2, 0), (1.5, 1.45, 1.5)), ell((-1.8, -2.0, 0), (2.2, 1.6, 1.5))], .2, 4, 1300)
    lowhit = on_skin(low)
    a.add(low, "Plain", lambda co, n: warty(co, n) * .92 + rgb("#C08AD0") * .12, sharp=80, grad=0)                                                   # an underbite with a fish behind it
    for s in (-1, 1):
        for x, h, t in ((6.5, 2.3, -10), (5.5, 3.1, 4), (4.4, 1.9, -8), (3.4, 2.7, 10), (2.3, 1.6, -6), (1.2, 2.0, 6)):
            p = lowhit((x, 9, s * (1.15 if x < 6 else .7)), (0, -1, 0))[0]
            a.add(lathe([(.3, -.3), (.26, .2), (.14, h * .7), (.015, h)], 7), "Plain", "#FFF4DC", T(p, (s * 6, 0, t)), sharp=60, grad=0)
        for x, h in ((4.0, 1.1), (3.0, 1.5), (2.0, .9)):
            p, _ = hit((x, -9, s * 1.0), (0, 1, 0))
            a.add(lathe([(.22, -.3), (.18, .1), (.015, h)], 7), "Plain", "#FFF4DC", T(p, (180, 0, 0)), sharp=60, grad=0)
        eyeball(a, (2.3, 2.35, s * 1.42), .98, (0, 0 if s < 0 else 180, 0), (-.22 if s < 0 else .22, -.12), 17, ("#BFE8C8", 60), "#7A52A8", .06, s * -10, .62)
        a.add(tube(spline([(1.2, 1.2, s * 1.78), (2.3, .9, s * 1.82), (3.4, 1.15, s * 1.7)], 8), [.04, .16, .04], 6), "Plain", "#2B1A4E", sharp=80, grad=0)          # bags
        a.add(fin([(0, 0), (.9, .9), (2.3, .7), (2.0, -.2), (2.4, -1.0), (.7, -.8)], .13, n=5), "Plain", lambda co, n: ramp(.3 + .2 * (-co.x), *P3), T((-1.4, -.6, s * 1.62), (0, -90 + s * 14, 0)), sharp=60, grad=0)
    L = spline([(.6, 3.9, 0), (1.2, 5.4, 0), (3.6, 6.4, 0), (6.0, 5.9, 0), (6.7, 4.7, 0)], 16)
    a.add(tube(L, [.36, .24, .17, .13], 7), "Plain", "#5A3790", sharp=80, grad=0)
    a.add(orb(16, 9), "Glow", "#9CFFE8", T((6.75, 4.0, 0)) @ scl(.8, .84, .8), glow=True, sharp=80)
    a.add(lathe([(.5, .45), (.6, .62), (.2, 1.05), (0, 1.1)], 10), "Plain", "#2B1A4E", T((6.75, 4.0, 0)), sharp=60, grad=0)
    sideways = T(r=(0, -90, 0))                                                                                   # fin() lies in z-y: turn it so that its -z end points to +x
    ray = lambda co, n: ramp(.55 - .08 * co.x * -1 * .6 + .15 * cos(6 * co.y), *P3)
    a.add(fin([(5.6, .1), (6.6, 1.9), (7.9, 2.6), (7.3, .9), (8.2, .2), (7.2, -.6), (7.8, -2.1), (6.5, -1.4)], .16, n=5), "Plain", ray, sideways, sharp=60, grad=0)
    a.add(fin([(-.2, 3.6), (.8, 5.0), (1.6, 4.5), (2.5, 5.0), (3.0, 3.9), (4.0, 3.9), (4.2, 1.9), (1.5, 2.8)], .18, n=5), "Plain", ray, sideways, sharp=60, grad=0)
    a.add(fin([(1.4, -3.0), (2.4, -4.3), (3.6, -3.5), (3.8, -1.9)], .16, n=5), "Plain", ray, sideways, sharp=60, grad=0)
    fit(a, (15, 11, 4))


def btshell(a):
    """Opens like a purse and breathes out."""
    a.ao, a.ao_amt = 1.8, .45
    for m, c in ((T((0, .1, .7), (-14, 180, 0)), "#FF6F86"), (T((0, .25, -.3), (-70, 0, 0)) @ FRONT, "#FF8A7A")):
        a.add(scallop(6.3, 9, 7, .2, .05), "Plain", shellcol(c, 6.3, m), m, sharp=60, grad=0)
    a.add(melt([ell((0, .75, 0), (1.9, .75, .95)), ell((0, 1.3, .1), (1.1, .55, .8))], .14, 3, 500), "Plain", lambda co, n: ramp(.4 + .5 * n.y, "#8A2F7E", "#FF9EC4"), sharp=80, grad=0)
    a.add(tube(ring_(.62, 0, 18), .24, 8, closed=True), "Plain", "#FFC7DC", T((0, 1.85, .05)), sharp=80, grad=0)
    a.add(orb(10, 3), "Plain", "#5B1A4E", T((0, 1.84, .05)) @ scl(.5, .06, .5), glow=True)
    for s in (-1, 1):
        a.add(tube([(s * 1.2, 1.1, -.5), (s * 1.45, 1.75, -.85)], .13, 6), "Plain", "#FF9EC4", sharp=80, grad=0)
        eyeball(a, (s * 1.5, 1.98, -.9), .4, (0, 0, 0), (0, .25), 30, None, "#FF9EC4", .35, 0, .9)
    for x, y, s in ((.1, 2.55, .34), (-.4, 3.1, .24), (.35, 3.4, .42), (-.15, 3.8, .2)):
        a.add(orb(12, 8), "Plain", lambda co, n: ramp(.5 + .5 * n.y, "#7FDCF0", "#F4FFFF"), T((x, y, 0)) @ scl(s, s, s), glow=True, sharp=80)
    fit(a, (7, 4, 3.8), True)


def btplug(a):
    """Pull it and the sea goes home. Faces -z."""
    a.ao, a.ao_amt, a.ground = 1.2, .45, False
    cu = lambda co, n: ramp(.45 + .4 * n.y - .2 * n.z + .12 * noise.noise(co * 1.4), "#7A3A34", "#E08A54", "#FFDDB4")
    D = T((0, -1.0, 0), (-90, 0, 0))
    a.add(lathe([(2.2, -1.2), (2.9, -1.2), (3.35, .1), (3.5, .45), (3.4, .8), (3.0, .95), (2.65, .75), (2.5, .3), (2.2, -1.2)], 44), "Bronze", cu, D, sharp=45, grad=0)
    a.add(lathe([(0, -1.1), (2.6, -1.1), (2.6, -.9), (0, -.9)], 36), "Plain", "#141B3C", D, glow=True)
    for k in range(8):
        a.add(orb(8, 4), "Bronze", "#FFDDB4", D @ T((3.02 * cos(TAU * k / 8 + .2), .9, 3.02 * sin(TAU * k / 8 + .2))) @ scl(.24, .16, .24), sharp=80, grad=0)
    a.add(lathe([(0, -.9), (1.8, -.9), (2.05, .7), (2.3, .85), (2.35, 1.2), (2.2, 1.45), (1.7, 1.5), (1.55, 1.36), (.7, 1.36), (.55, 1.5), (0, 1.55)], 40), "Plain", lambda co, n: ramp(.5 + .35 * n.y - .25 * n.z, "#5E1430", "#E0424C", "#FF9A80"), D, sharp=50, grad=0)
    a.add(tube([V((.62 * cos(t), -1.0 + .62 * sin(t) + .5, -1.95)) for t in [TAU * k / 22 for k in range(22)]], .15, 7, closed=True), "Bronze", cu, sharp=80, grad=0)
    C = spline([(0, .1, -1.95), (.5, 1.3, -2.0), (1.5, 1.7, -1.5), (1.9, 2.7, -.9), (1.1, 3.7, -.5), (0, 4.05, -.35)], 120)
    s = 0
    for i in range(1, 120):                                                                                              # ball chain
        s += (C[i] - C[i - 1]).length
        if s > .46:
            a.add(orb(9, 6), "Bronze", "#FFE0BC", T(C[i]) @ scl(.21, .21, .21), sharp=80, grad=.1)
            s = 0
    a.add(tube(C[::6], .07, 5), "Bronze", "#7A3A34", sharp=80)
    a.add(lathe([(0, -.4), (.75, -.4), (.8, 0), (.55, .25), (0, .3)], 20), "Bronze", cu, T((0, 3.75, -.1), (-90, 0, 0)), sharp=45, grad=0)
    fit(a, (7, 9, 3.6))


B = {"R7_Table": table, "R7_Pillar": pillar, "R7_Fan": seafan, "R7_Tubes": tubes, "R7_Brain": brain, "R7_Garden": garden, "R7_Kelp": kelp7, "R7_GlowPod": glowpod, "R7_GlowFern": glowfern, "R7_Crystals": crystals,
     "R7_Spire": spire, "R7_Stalactite": stalactite, "R7_Arch": archway, "R7_Bell": bell, "R7_Mask": mask, "R7_Flipper": flipper, "R7_Duck": duck, "R7_Anchor": anchor, "R7_Statue": statue,
     "R7_Door": sealdoor, "R7_Pearl": pearl7, "R7_ClamBase": giantclam(False), "R7_ClamLid": giantclam(True),
     "F7_Turtle": turtle, "F7_TurtleFlip": turtleflip(1), "F7_TurtleFlipL": turtleflip(-1), "F7_Manta": manta, "F7_MantaWing": mantawing(1), "F7_MantaWingL": mantawing(-1), "F7_EelHead": eelhead, "F7_EelSeg": eelseg,
     "I7_Bottle": bottle7, "I7_Cork": cork, "I7_BtWreck": btwreck, "I7_BtCoralUp": btcoral(False), "I7_BtCoralDown": btcoral(True), "I7_BtUrchin": bturchin, "I7_BtJelly": btjelly, "I7_BtAngler": btangler,
     "I7_BtShell": btshell, "I7_BtPlug": btplug}

if __name__ == "__main__":
    kit.sheet, kit.Asset = sheet, Toy
    pack("W7_Deep", B, cols=4 if ONLY else 8)

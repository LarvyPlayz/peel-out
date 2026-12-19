"""W7_King: King Peel, the Big Peel himself, alive. The castle of map7.py in the shape of somebody: body, face parts, crown, jointed peel arms, his arena.
Helpers come from core6.py, colours and the stone from map7.py, the test camera from hands7.py."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from core6 import *
from core7 import clamp
from map7 import five, castle, PEEL_IN
from hands7 import stage
import kit

BROWN, HONEY, MILK = "#4A2C18", "#EBCB86", "#FFF6DC"
P = lambda q, r, y: V((r * sin(q), y, -r * cos(q)))                                             # q from the front (-z) toward +x
wrap = lambda q: (q + pi) % (2 * pi) - pi
soft5 = lambda q: 1 + .55 * (five(q) - 1)
facet = lambda q: 1 - (.87 / cos((q % rad(72)) - rad(36)) - .87) / .205                         # 0 on the five ridges, 1 between them
bell = lambda x: math.exp(-x * x)
fade = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(clamp((x - a) / (b - a)))
circle = lambda n: [2 * pi * k / n for k in range(n)]
# ---- what the code needs to know
EYE, BROW, HINGE, MOUTH_Y, CROWN_Y = V((4.3, 43.5, -6.9)), V((4.7, 48.7, -8.5)), (12.9, 22.9), 34.0, 54.0
BROW_YAW = 27


def basis_out(q, r, y):
    """+Y points away from the axis."""
    return Matrix.Translation(P(q, r, y)) @ aim(P(q, 1, 0))


# ------------------------------------------------------------------ the body
FRUIT = [(11.4, 21.5), (11.5, 24), (11.2, 31), (10.5, 38), (9.75, 43.5), (9.0, 48), (8.35, 51), (7.65, 53), (6.95, 54.3), (6.35, 54.85), (6.0, 55)]
CURVE = spline([(r, y, 0) for r, y in FRUIT], 200)
RY = lambda y: float(np.interp(y, [p.y for p in CURVE], [p.x for p in CURVE]))
QE = math.atan2(EYE.x, -EYE.z)


def relief(q, y):
    """What the face adds to the round fruit, in studs outward."""
    R, q = RY(y), abs(wrap(q))
    u, a, b = R * q, R * (q - QE), y - EYE.y
    d = math.hypot(a, b)
    h = -1.0 * math.exp(-(d / 3.7) ** 4)                                                          # socket
    h += .55 * bell((d - 4.7) / .9) * fade(.35, .8, b / max(d, .01))                              # the bone the brow lies on
    k = math.hypot((u - 8.7) / 4.1, (y - 35.3) / 4.0)
    h += 1.8 * max(0, 1 - k * k) ** 1.3                                                           # cheek
    h += .7 * bell(u / 2.0) * bell((y - 40.2) / 2.2)                                              # the nose grows out of this
    h += .8 * bell(u / 3.6) * bell((y - 28.3) / 1.5)                                              # chin
    return h


def facing(q, y):
    """1 in the face, 0 round the back: there the ribs of the fruit may be deeper."""
    return (1 - fade(.95, 1.5, abs(wrap(q)))) * fade(25, 29, y) * (1 - fade(50, 53, y))


def skin_r(q, y):
    rib = .04 * max(0, -cos(10 * q)) ** 4 * (1 - .72 * facing(q, y)) * (1 - fade(53, 55, y))
    return RY(y) * (1 - rib) + relief(q, y)


R_MOUTH = RY(MOUTH_Y)


def surf(u, y, w=0.0):
    """Paper laid on his front: u studs along the bend, w studs off the skin."""
    return P(u / R_MOUTH, skin_r(u / R_MOUTH, y) + w, y)


CUP = [(9.2, 0), (9.9, .35), (10.1, 1.4), (9.6, 2.9), (9.7, 4.6), (10.8, 6.6), (12.0, 8.3), (13.0, 10), (13.75, 12.8), (14.25, 16.4), (14.5, 20), (14.55, 21.8), (14.35, 23.1), (13.85, 23.85), (13.2, 24), (12.6, 23.7), (12.15, 23.0), (11.9, 22)]


def kingbody(a):
    a.ao, a.ao_amt = 9, .42
    bark = lambda q, y: 1 + .016 * sin(23 * q + 2 * sin(3 * q)) * (1 - fade(3, 8, y))
    def peel(co, n):
        q, r = math.atan2(co.x, -co.z), math.hypot(co.x, co.z)
        if co.y > 22 and r < 12.9:
            return rgb(PEEL_IN)
        wav = co.y + 1.0 * sin(5 * q + 1) + .55 * sin(13 * q)
        near = min(q % rad(72), rad(72) - q % rad(72)) / rad(36)
        c = mixc(BAN, "#F7B014", .05 + .42 * fade(.4, 1, near) + .5 * clamp((15 - co.y) / 9))
        c = c + (rgb("#9DB53A") - c) * .85 * clamp((12.5 - wav) / 5)                               # green neck, then brown foot
        return c + (mixc("#3E2414", "#8A5A2C", co.y / 7.5) - c) * clamp((7.4 - wav) / 2.2)
    a.add(loft([[P(q, r * (1 + (soft5(q) - 1) * min(1, y / 4)) * bark(q, y), y) for q in circle(70)] for r, y in CUP]), "Plain", peel, sharp=60, grad=0)
    rng = random.Random(4)
    for k in range(7):                                                                             # ripe
        q, y = 2 * pi * (k + rng.uniform(-.3, .3)) / 7, rng.uniform(13, 21)
        r = float(np.interp(y, [c[1] for c in CUP[:13]], [c[0] for c in CUP[:13]]))
        spot(a, P(q, r * soft5(q) - .02, y), P(q, 1, -.05), rng.uniform(.28, .55), "#B4721E", th=.07, stretch=1.6)

    Q = [t - .5 * sin(t) for t in circle(90)]                                                      # twice as fine in the face
    ys = [21.5, 23.2, 24.6] + [25.8 + (51.4 - 25.8) * k / 39 for k in range(40)] + [52.2, 53, 53.7, 54.3, 54.7, 54.92]
    rows = [[P(q, skin_r(q, y), y) for q in Q] for y in ys] + [[P(q, r, 55) for q in Q] for r in (6.0, 3.4)]
    def fruit(co, n):
        q, r = math.atan2(co.x, -co.z), math.hypot(co.x, co.z)
        if co.y > 54.9:
            return mixc("#F4DCA4", MILK, r / 6)
        R, b = RY(co.y), co.y - EYE.y
        face = facing(q, co.y)
        u, d = R * abs(q), math.hypot(R * (abs(q) - QE), b)
        c = mixc("#E6C382", MILK, .76 + .2 * cos(10 * q) * (1 - .75 * face) + (co.y - 46) / 70 + .13 * noise.noise(co * .45))
        c = c + (rgb("#E8C08A") - c) * .6 * math.exp(-(d / 4.2) ** 6)
        c = c + (rgb("#F59C82") - c) * .5 * math.exp(-math.hypot((u - 8.9) / 2.7, (co.y - 35.9) / 2.3) ** 2.6)                # blush
        return c + (rgb("#F3B98A") - c) * .4 * math.exp(-math.hypot(u / 2.4, (co.y - 39.9) / 2.2) ** 4)
    a.add(loft(rows), "Plain", fruit, sharp=70, grad=0)
    onskin = lambda bm: warp(bm, lambda c: surf(c.x, c.y, c.z))
    for s in (-1, 1):                                                                              # nobody slept here: two storeys of bags
        for d, t0, t1, A, B, lo, hi in ((4.05, -172, -14, 1.02, .95, "#CF9E92", "#F5D9B4"), (5.65, -148, -34, .62, .5, "#D3A493", "#F3DDB2")):
            path = [(s * (QE * R_MOUTH + d * 1.1 * cos(rad(t))), EYE.y + d * sin(rad(t)), 0) for t in [t0 + (t1 - t0) * k / 10 for k in range(11)]]
            a.add(onskin(roll(path, [.12, A * .7, A, A, A * .7, .12], [.1, B * .7, B, B, B * .7, .1], .12, 20, 10)), "Plain", lambda co, n, lo=lo, hi=hi: mixc(lo, hi, .6 + .6 * n.y), sharp=80, grad=0)
    a.add(orb(22, 10), "Plain", lambda co, n: mixc("#E39A74", "#FBD9AE", .5 + .55 * n.y), T((0, 39.8, -RY(39.8) - .75)) @ T(r=(-12, 0, 0)) @ scl(1.75, 1.45, 1.75), sharp=80, grad=0)      # a small dignified nose
    for k in range(5):                                                                             # where the peel came apart
        line_ = [(rad(72 * k) + .012 * sin(y * 2 + k), y) for y in (23.9, 23.5, 23.1, 22.4, 21.8, 20.5, 18.8, 17, 15.2)]
        cr = lambda y: float(np.interp(y, [c[1] for c in CUP[:15]], [c[0] for c in CUP[:15]]))
        a.add(tube([P(q, cr(y) * soft5(q) - .05, y) for q, y in line_], [.2, .32, .28, .2, .12, .02], 7), "Plain", "#BE8012", sharp=80, grad=0)
    spot(a, P(-.4, skin_r(-.4, 36.3), 36.3), P(-.4, 1, -.1), .34, "#6B3B1E", th=.08)             # a beauty spot. He drew it on himself


# ------------------------------------------------------------------ the face parts
def kingeye(a):
    air(a, 2, 0)
    R = 3.6
    rings = [0, 4, 9, 14, 20, 25.5, 26, 30, 35, 39.5, 41, 42.5, 50, 62, 78, 95, 115, 140, 162, 180]
    def col(co, n):
        t = math.degrees(math.acos(max(-1, min(1, -co.z / co.length))))
        if t < 25.8:
            return mixc("#150D1E", "#2A1B3C", clamp(-co.y / 1.6))
        if t < 40:
            return mixc("#5C4A86", "#A796CC", .5 - co.y / 3.4) * (1 - .35 * fade(35, 40, t))
        if t < 41.5:
            return rgb("#43355F")
        return mixc("#FFFFFF", "#D9CDE0", clamp((t - 55) / 60) + .25 * clamp(co.y / 3.6))
    a.add(lathe([(R * sin(rad(t)) if 0 < t < 180 else 0, R * cos(rad(t))) for t in rings], 40), "Plain", col, T(r=(-90, 0, 0)), sharp=80, grad=0, glow=True)
    for x, y, t in ((.24, .27, 8.5), (-.2, -.24, 4)):                                              # window light
        a.add(dome(rad(t), R * 1.012, 18, 3, .97), "Plain", WHITE, aim((x, y, -1)), sharp=60, grad=0, glow=True)


def kinglid(a):
    """Upper half of a shell. CFrame.Angles(-t, 0, 0) closes it."""
    air(a, 1.2, .25)
    r_out = lambda e: 3.86 - .16 * bell((e - 47) / 4) + .04 * bell((e - 38) / 5)                   # e = degrees above the rim
    ring = lambda r, e: [V((r * cos(rad(e)) * cos(t), r * sin(rad(e)), r * cos(rad(e)) * sin(t))) for t in circle(44)]
    def col(co, n):
        if co.length < 3.7:
            return rgb("#A8745A")
        e = math.degrees(math.asin(clamp(co.y / co.length)))
        c = mixc("#DDB27C", "#F1D6A2", .25 + e / 60)
        c = c + (rgb("#B98460") - c) * .85 * bell((e - 47) / 3.2)                                  # the crease
        return c + (rgb("#8A5A4C") - c) * .8 * (1 - fade(1, 7, e))
    inner = [ring(3.66, e) for e in (84, 62, 40, 20, 4)] + [ring(3.67, .6), ring(3.72, -.6), ring(3.83, -.5)]
    a.add(loft(inner + [ring(r_out(e), e) for e in (0, 3, 8, 15, 23, 31, 37, 41, 44, 47, 50, 54, 60, 70, 84)]), "Plain", col, sharp=60, grad=0)


def kingbrow(a):
    """One slab, struck with a wide chisel. The same piece does for both sides."""
    air(a, 2, .25)
    rng = random.Random(8)
    j = lambda s=.13: rng.uniform(-s, s)
    rows = []
    for i in range(9):
        x = -4 + i
        k = 1 - (abs(x) / 4) ** 2.6
        h, d = .72 + .55 * k, .72 + .42 * k                                                        # half height, half depth
        y, z = .5 - .075 * x * x, .075 * x * x - .35
        rows.append([V((x + j(.1), y + h * v + j(), z + d * w + j())) for v, w in ((1, -.35), (.45, -1), (-.5, -1.08), (-1, -.4), (-1, .5), (-.4, 1), (.5, 1), (1, .5))])
    bm = loft(rows)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    a.add(bm, "Rock", lambda co, nn: castle(co, nn) * 1.04, sharp=16, grad=.14)
    C = [v.co.copy() for v in bm.verts]
    fit(a, (8, max(c.y for c in C) - min(c.y for c in C), max(c.z for c in C) - min(c.z for c in C)))


def onface(a, bm, col, sharp=70, **kw):
    """(u, v, w) round the mouth -> his skin, seen from the middle of the mouth."""
    o = surf(0, MOUTH_Y)
    a.add(warp(bm, lambda c: surf(c.x, MOUTH_Y + c.y, c.z) - o), "Plain", col, sharp=sharp, grad=0, **kw)


def roll(pts, A, B, C, n=40, sides=12, closed=False):
    """Sausage in (u, v, w): half width A in the picture, half height B off the skin, centre C off the skin."""
    S = [V(p) for p in pts] if closed else spline(pts, n)
    n = len(S)
    A, B = lerpr(A, n), lerpr(B, n)
    rings = []
    for i in range(n):
        t = (S[(i + 1) % n] - S[i - 1] if closed else S[min(i + 1, n - 1)] - S[max(i - 1, 0)]).normalized()
        m = V((t.y, -t.x, 0))
        rings.append([S[i] + m * (A[i] * cos(p)) + V((0, 0, C + B[i] * sin(p))) for p in circle(sides)])
    return loft(rings, closed)


LIP = lambda co, n: mixc("#C98468", "#F3C9A0", .42 + .55 * n.y + .1 * noise.noise(co * .9))


def kingshut(a):
    air(a, 1.4, .4)
    mid = lambda u: .45 - 1.5 * (abs(u) / 6.2) ** 2.4
    US = [-6.2 + 12.4 * k / 12 for k in range(13)]
    onface(a, roll([(u, mid(u) + .42, 0) for u in US], [.12, .46, .55, .5, .55, .46, .12], [.1, .55, .7, .62, .7, .55, .1], .05, 44, 10), LIP)
    onface(a, roll([(u * .74, mid(u * .74) - .74 - .3 * (1 - (u / 6.2) ** 2), 0) for u in US], [.1, .72, 1.08, 1.2, 1.08, .72, .1], [.1, .85, 1.4, 1.6, 1.4, .85, .1], .02, 40, 14), LIP)
    onface(a, roll([(u, mid(u) - .03, 0) for u in US], [.1, .2, .22, .2, .22, .2, .1], [.2, .42, .5, .5, .5, .42, .2], .12, 44, 8), "#5A2420", glow=True)
    for s in (-1, 1):                                                                              # the corners, tucked in
        onface(a, warp(orb(12, 8), lambda c: V((s * 6.1 + c.x * .32, mid(6.1) - .08 + c.y * .5, c.z * .28))), LIP)


def kingopen(a):
    a.ao, a.ao_amt, a.ground = 2.2, .45, False
    f = melt2(1.2, oval(-1.75, .6, 3.0, 2.75, 14), oval(1.75, .6, 3.0, 2.75, -14), oval(0, -2.1, 5.25, 3.2))
    L = outline(f, (7, 7), .1, .012)[0]
    L = L + L[:1]
    D = [0] + list(np.cumsum([math.dist(p, q) for p, q in zip(L, L[1:])]))
    ring = [V((float(np.interp(D[-1] * k / 72, D, [p[0] for p in L])), float(np.interp(D[-1] * k / 72, D, [p[1] for p in L])), 0)) for k in range(72)]
    onface(a, warp(decal(grow(f, .2), (7, 7), .55, .02, h=.15, tol=.03, cuts=1.1, round_=1), lambda c: V((c.x, c.y, c.z - .4))),
           lambda co, nn: mixc("#19060F", "#8E2136", (math.hypot(co.x / 5.4, (co.y + .9) / 4.6) - .35) / .75), sharp=40, glow=True)
    onface(a, roll(ring, .86, 1.2, .74, sides=12, closed=True), LIP)
    tongue = warp(orb(26, 12), lambda c: V((c.x * 3.5, -3.0 + c.y * 1.75 - .28 * c.x * c.x * c.y, .25 + c.z * 1.25 - .4 * bell(c.x * 3.5 / .4) * max(0, c.z))))
    onface(a, tongue, lambda co, nn: mixc("#C23A52", "#FF8F94", .35 + .5 * nn.y - .25 * nn.z))
    for x, r in ((-1.14, rad(1.5)), (1.14, rad(-2.5))):                                            # two, square, very clean
        onface(a, warp(box((2.1, 2.7, .95), .32, .9), lambda c: V((x + c.x * cos(r) - c.y * sin(r), 1.45 + c.y * cos(r) + c.x * sin(r), .72 + c.z))), lambda co, nn: mixc("#E9DCC4", "#FFFFFF", .5 + co.y / 3 + .3 * nn.y), sharp=50)


# ------------------------------------------------------------------ the crown
GEMS = ("#A83A44", "#6A4C9A", "#2E7F86")


def crown(a, ball=12, K=100, seg=48):
    """Five points, the first one over the nose; the one at 72 degrees lost an argument."""
    BAD = 1
    def top(t):
        p = (t / (2 * pi) * 5 + .5) % 1 - .5
        h = 3.5 + 4.1 * max(0, 1 - abs(p) * 2.35) ** .85
        return min(h, 5.35 + 5.5 * p + .3 * sin(p * 60)) if round(t / (2 * pi) * 5) % 5 == BAD else h
    ring = lambda r, y: [P(t, r, y(t) if callable(y) else y) for t in circle(K)]
    def wall(co, n):
        chip = abs(wrap(math.atan2(co.x, -co.z) - rad(72 * BAD))) < .22 and co.y > 4.4 and n.y > .35
        return rgb("#C8BED0") if chip else castle(co * 2.2, n)
    a.add(loft([ring(7.1, 0), ring(8.1, 0), ring(8.3, .3), ring(8.15, 1.5), ring(7.95, 2.9), ring(8.05, lambda t: top(t) - .25), ring(7.8, top),
                ring(7.35, lambda t: top(t) - .05), ring(7.1, lambda t: top(t) - .35), ring(7.1, 2.6), ring(7.1, 1.2)], closed=True), "Rock", wall, sharp=38, grad=.08)
    for y, r, w in ((.62, 8.2, .5), (2.75, 8.05, .4)):
        a.add(tube([P(t, r, y) for t in circle(seg)], w, 7, closed=True), "Rock", lambda co, n: castle(co, n) * .86, sharp=80, grad=0)
    for k in range(5):
        if k != BAD:
            a.add(orb(ball, 8), "Rock", lambda co, n: mixc("#9C91AA", "#E2D9E6", .5 + .5 * n.y), T(P(rad(72 * k), 7.75, 8.0), s=1.02), sharp=80, grad=0)
    for q in (0, 31, 62, 93, 124, 155, 180, 205, 236, 267, 298, 329):
        m = basis_out(rad(q), 8.0, 1.72)
        if q in (0, 62, 298):                                                                     # three gems, not polished for an age
            c, s = GEMS[(0, 62, 298).index(q)], 1.0 if q else 1.3
            a.add(lathe([(0, 0), (1.32 * s, 0), (1.32 * s, .34), (1.05 * s, .62), (0, .62)], 8), "Rock", "#7C7290", m, sharp=30, grad=0)
            a.add(lathe([(0, .3), (1.0 * s, .3), (.98 * s, .72), (.58 * s, 1.08), (0, 1.08)], 8), "Plain", lambda co, n, c=c: rgb(c) * (.8 + .42 * n.y + .2 * noise.noise(n * 3)), m, sharp=20, grad=0)
        else:
            a.add(orb(8, 4), "Rock", "#CFC6D6", m @ scl(.55, .5, .55), sharp=80, grad=0)
    plush = lambda co, n: mixc("#2E1D3D", "#4F3766", .25 + .5 * n.y + .35 * sin(10 * math.atan2(co.x, -co.z)) * clamp(math.hypot(co.x, co.z) / 7))
    felt = lambda r, y, k=0.0: [P(t, r, y + k * sin(10 * t) * r / 7) for t in circle(seg)]
    a.add(loft([felt(7.14, .25), felt(7.14, 4.0), felt(6.95, 4.15), felt(6.8, 3.9), felt(6.8, 2.9), felt(6.0, 2.55, .14), felt(4.4, 2.75, .14), felt(2.2, 2.6, .14), felt(.9, 2.45),
                felt(.9, 2.2), felt(4.4, 2.2), felt(6.8, 2.0), felt(6.9, .25)], closed=True), "Plain", plush, sharp=60, grad=0)
    a.add(orb(12, 6), "Plain", "#7A5A94", T((0, 2.5, 0), s=(1.1, .4, 1.1)), sharp=80, grad=0)      # the button


def kingcrown(a):
    a.ao, a.ao_amt, a.ground = 5, .4, False
    crown(a)
    C = [v.co for _, bm, _, _ in a.parts for v in bm.verts]
    k = 17 / (max(p.x for p in C) - min(p.x for p in C))
    xform(a, scl(k, 9 / max(p.y for p in C), k))


# ------------------------------------------------------------------ the arms
YT = lambda s: 1.2 + .8 * abs(s) ** 2.6                                                         # inside of the peel: a shallow trough
YB = lambda s: -1.2 + .1 * (1 - (abs(s) / .44) ** 2) if abs(s) < .44 else -1.2 + 2.2 * ((abs(s) - .44) / .56) ** 1.3      # outside, ridges at +-.44
SWELL = lambda s, d: .7 * fade(.5, 1, abs(s)) * (1 - fade(0, 3, d))                           # d = distance to the nearest joint
FIB = lambda s, z: max(0, sin(s * 23 + .45 * sin(z * .33 + 9 * s))) ** 3
NT, LIPR = 31, .45


def arm(a, L, W, z0, tip=None):
    """From the hinge along -z. W(d) = half width. Both ends are turned round the joint axis y 0: the neighbour's knuckle has the same radius at every x."""
    air(a, 3, .25)
    joint = lambda d: max(0, d) if tip else max(0, min(d, L - d))
    def ring(d, inset=0.0, k=0.0, th=1.0):
        """k blends the trough into a plain round stalk th thick."""
        w = W(d) - inset
        under = lambda s: YB(s) - SWELL(s, joint(d))
        E = [V((LIPR * cos(rad(t)), (2 + under(1)) / 2 + (2 - under(1)) / 2 * sin(rad(t)), 0)) for t in (60, 28, 2, -2, -28, -60)]
        pts = [(s, s * (w - LIPR), YT(s) + .07 * FIB(s, z0 - d)) for s in [-1 + 2 * i / (NT - 1) for i in range(NT)]]
        pts += [(1, w - LIPR + e.x, e.y) for e in E]
        pts += [(s, s * (w - LIPR), under(s)) for s in [1 - 2 * i / (NT - 1) for i in range(NT)]]
        pts += [(-1, LIPR - w - e.x, e.y) for e in E[::-1]]
        for i, (s, x, y) in enumerate(pts if k else ()):
            o = th * math.sqrt(max(0, 1 - min(1, abs(x) / w) ** 2.4))
            pts[i] = (s, x, y + ((o if i < NT + 3 or i >= len(pts) - 3 else -o) - y) * k)
        return pts
    flat = lambda d, *o: [V((x, y, -d)) for _, x, y in ring(d, *o)]
    def swing(d, t, way):
        """Section at distance d turned t * 28 degrees round the joint: together with the neighbour that covers a bend of 56."""
        out = []
        for s, x, y in ring(d, .05 * min(1, t * 4)):
            q, r = rad(28) * t, abs(y) * (1 - .025 * t * t)              # past the middle of a bend the neighbour lies on top
            out.append(V((x, math.copysign(r * cos(q), y), -d - way * r * sin(q))))
        return out
    turn = (.22, .46, .7, .94, 1)
    def shut(R):
        """The last section pressed flat: every point meets the one above or below it."""
        n = len(R)
        return [(R[i] + R[(2 * NT + 5 - i) % n]) / 2 for i in range(n)]
    first = swing(0, 1, -1)
    rows = [shut(first), first] + [swing(0, t, -1) for t in turn[-2::-1]]
    rows += [flat(d, 0, k, th) for d, k, th in tip] if tip else [flat(L * i / 13) for i in range(14)] + [swing(L, t, 1) for t in turn] + [shut(swing(L, 1, 1))]
    bm = loft(rows)
    bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.verts[-2]] + ([] if tip else [bm.verts[-1]]), context="VERTS")      # loft's own lids
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-3)
    def col(co, n):
        d = -co.z
        y = math.copysign(math.hypot(co.y, max(0, -d, 0 if tip else d - L)), co.y)
        s = max(-1, min(1, co.x / (W(min(max(d, 0), L)) - LIPR * .5)))
        jag = d + .55 * sin(co.x * 2.1 + 1) + .3 * sin(co.x * 4.7)
        mid = (YT(1) + YB(1) - SWELL(1, joint(d)) if abs(s) > .95 else YT(s) + YB(s) - SWELL(s, joint(d))) / 2 * (1 - fade(10.2, 13.0, d) if tip else 1)
        ripe = fade(7.5, 12, jag) if tip else 0
        out = max(-d, 0 if tip else d - L)
        if y > mid and out < math.hypot(co.y, max(0, out)) * sin(rad(27.3)):                        # the very end is yellow: it shows when the arm curls up
            c = mixc(PEEL_IN, HONEY, .5 * FIB(s, z0 - d) + .5 * abs(s) ** 7 + .12 + .12 * noise.noise(V((co.x * .3, 0, (z0 - d) * .12))))
            c = c + (rgb("#D9A868") - c) * .7 * ripe
        else:
            c = mixc(BAN, BANLO, .08 + .6 * fade(.45, 1, abs(s)) + .06 * noise.noise(co * .4)) * (1 + .06 * bell((abs(s) - .44) / .09))
            c = c + (rgb("#E08A1E") - c) * .6 * ripe
        return c + (mixc("#6B4224", BROWN, (d - 12) / 2) - c) * fade(11.9, 12.8, jag) if tip else c
    a.add(bm, "Plain", col, sharp=62, grad=0)
    rng = random.Random(int(-z0) + 5)
    for _ in range(9):                                                                             # freckles, on the yellow side only
        d, s = rng.uniform(1.6, L - (5 if tip else 1.6)), rng.uniform(-.78, .78)
        w = W(d) - LIPR
        spot(a, (s * w, YB(s) + .03, -d), ((YB(s + .02) - YB(s - .02)) / (.04 * w), -1, 0), rng.uniform(.2, .42), "#A8641C", th=.07, stretch=1.7)


def arma(a):
    arm(a, 17, lambda d: 6.5, 0)


def armb(a):
    arm(a, 17, lambda d: 6.5 - .75 * d / 17, -17)


def armc(a):
    W = curve((0, 5.75), (3, 5.5), (6.5, 4.75), (9.5, 3.75), (11.6, 2.95), (12.8, 2.55), (13.9, 2.5), (14.5, 2.1), (14.85, 1.35), (15, .3))
    arm(a, 15, W, -34, [(0, 0, 1), (1.4, 0, 1), (2.8, 0, 1), (4.2, 0, 1), (5.6, .02, 1), (7, .08, 1), (8.2, .2, 1), (9.4, .4, 1.15), (10.5, .65, 1.2), (11.5, .88, 1.2), (12.2, .97, 1.15), (12.9, 1, 1.1), (13.6, 1, 1.15), (14.2, 1, 1.05), (14.6, 1, .85), (14.86, 1, .5), (15, 1, .12)])


# ------------------------------------------------------------------ the arena
def slab_(a, R, H, m, spokes, rings, torn=None):
    """A slice of banana, top at y 0. m = size of the details against the big one, torn = direction where the peel is off."""
    a.ao, a.ao_amt, a.ground = 5 * m, .4, False
    rng = random.Random(12)
    S = [rng.random() ** 1.6 for _ in range(spokes)]
    RF, Q, big = R - 3 * m, circle(spokes), m == 1                                                 # flesh inside, peel outside
    lobe = lambda t, q: 1 + .085 * cos(3 * q) * bell((t - .72) / .26)                              # the rings lean toward three sides
    gap = lambda q: 0 if torn is None else 1 - fade(6.2, 8.2, abs(wrap(q - torn)) * R)
    rows = [[P(q, RF * t * lobe(t, q), 0) for q in Q] for t in sorted([k / rings for k in range(1, rings)] + [.715, .725, .735])]
    def edge(r, y, g=1.0):
        """Ring r inside the rim at height y; peel follows the five ridges and is missing where it was torn off."""
        out = []
        for q in Q:
            d, k = r + (1.3 * facet(q) * (1 - r / 2) if r < 2 else 0), gap(q) * g if r < 2 else 0
            out.append(P(q, max(R * .4, R - m * (d + (2.45 - d) * k)), y + (max(0, y + .75 * m) * -k)))
        return out
    rows += [edge(r, y * m) for r, y in ((2.95, 0), (2.5, -.12), (2.15, -.5), (2.0, -1.1), (1.85, -.95), (1.6, -.4), (1.1, -.2), (.55, -.4), (.14, -1.0), (0, -2.2))]
    rows += [edge(r, -H * v, 1 - fade(.74, .84, v)) for r, v in ((0, .3), (0, .5), (0, .72), (.3, .86), (.9, .95), (2.4, 1), (9, 1), (30, 1))]
    def col(co, n):
        r, q = math.hypot(co.x, co.z), math.atan2(co.x, -co.z) % (2 * pi)
        s = S[round(q / (2 * pi) * spokes) % spokes]
        if co.y > -.6 * m and r < R - 2.05 * m:
            t = r / RF
            for _ in range(3):
                t = r / RF / lobe(t, q)
            c = mixc("#FFF3D2", "#F7E0A8", .2 + .55 * fade(.72, .76, t) + .3 * t ** 3)
            c = c + (rgb("#E3BE7C") - c) * s * .5 * fade(.2, .5, t) * (1 - .55 * bell((t - .66) / .06))      # fibres
            c = c + (rgb("#D9AE68") - c) * .75 * bell((t - .725) / .011)
            return c + (rgb("#E9C680") - c) * .6 * fade(.965, 1, t)
        if co.y < -H + .1 * m:
            return mixc("#F2D9A0", "#D9B878", s * .5 + .3) if r < R - 2.5 * m else mixc("#F0B020", "#C88A1C", .5)
        if r < R - 2.0 * m or (gap(q) > .5 and co.y > -H * .84):
            return mixc("#FFF1C9", "#E9CB8C", .25 + .6 * s)                                        # pith
        return mixc(BAN, BANLO, .12 + .7 * fade(.25, 1, -co.y / H) + .1 * noise.noise(co * .12 / m)) * (1.04 - .04 * facet(q))
    a.add(loft(rows), "Plain", col, sharp=55, grad=0)
    # ---- the star and its seeds, inlaid
    k, b = RF / 61, 1 if big else 1.5
    star = melt2(7 * k, *[at(line([(0, 0), (0, 14), (0, 27), (0, 37)], [9, 8.2, 6.6, 3.4], 14), rot=120 * i, s=k) for i in range(3)])
    for g, h, c in ((grow(star, 1.5 * k), .03, "#EFD08E"), (star, .05, lambda co, n: mixc("#FFFDF2", "#FBEBC0", math.hypot(co.x, co.z) / (44 * k)))):
        a.add(decal(g, (46 * k, 46 * k), .25 * m + h, .02, h=.55 * k, tol=.07 * k, cuts=9 if big else 0, round_=1), "Plain", c, T((0, -.25 * m, 0)) @ UP, sharp=40, grad=0, glow=True)
    def seed(q, r, l, w, y=0):
        a.add(lathe([(0, 0), (1, 0), (.8, .72), (0, 1)], 9), "Plain", lambda co, n: mixc("#3A2113", "#7A4A26", n.y - .55), T(P(q, r * k, y), (0, -math.degrees(q), 0), (w * k * b, .055, l * k * b)), sharp=50, grad=0, glow=True)
    for i in range(3):
        q = rad(120 * i)
        a.add(tube([P(q, r * k, 0) for r in (3, 12, 24, 35)], [t * k * b for t in (.5, .42, .3, .08)], 6), "Plain", "#DDB56C", T((0, .04, 0), s=(1, .08, 1)), sharp=80, grad=0, glow=True)
        for r, o in ((16, 3.9), (21, 4.1), (26, 3.8), (31, 3.0)) if big else ((15, 4.0), (25, 3.6)):
            for s in (-1, 1):
                seed(q + s * math.atan2(o, r), math.hypot(r, o), 1.5 - .015 * r, .72, .05)
        for j in (-2, -1, 0, 1, 2) if big else (-1, 0, 1):                                         # and between the lobes
            seed(q + rad(60 + (11 if big else 20) * j), 27 - 1.1 * j * j, 1.15, .55)
    for i in range(9):                                                                             # ripe
        q, y = 2 * pi * (i + rng.uniform(-.3, .3)) / 9, -H * rng.uniform(.3, .7)
        if gap(q) == 0:
            spot(a, P(q, R - m * 1.3 * facet(q) - .05, y), P(q, 1, 0), rng.uniform(.5, 1.1) * m, "#B4721E", th=.12 * m, stretch=1.7)


def bigslice(a):
    q0 = rad(38)
    slab_(a, 64, 15, 1, 144, 23, q0)
    # ---- the scrap: torn off at the top, it flops over and hangs by its foot, cream side out
    n = 18
    C = spline([(62.9, -12.6, 0), (64.6, -10.2, 0), (67.4, -9.3, 0), (69.6, -12.0, 0), (70.2, -17.5, 0), (69.2, -23.5, 0), (70.4, -28.0, 0), (73.0, -30.2, 0)], n)
    tan = [(C[min(i + 1, n - 1)] - C[max(i - 1, 0)]).normalized() for i in range(n)]
    nor = [V((-t.y, t.x, 0)) for t in tan]                                                         # points at the cream side
    Z = [-1, -.97, -.8, -.6, -.4, -.2, 0, .2, .4, .6, .8, .97, 1]
    jag = (.2, .1, -1.4, .5, 1.2, -.9, .8, 1.6, -1.1, .2, 1.1, -.7, -.5)
    rings = []
    for i in range(n):
        w, tear = 7.4 * (1 - .22 * (i / (n - 1)) ** 2), 1.6 * clamp((i - n + 4) / 3)
        def pt(s, g, side):
            c = C[i] + tan[i] * (g * tear) + nor[i] * (side * (.75 - .3 * i / n) * (1 - .4 * s ** 6))
            return P(q0 + s * w / 66, c.x, c.y)
        rings.append([pt(s, g, 1) for s, g in zip(Z, jag)] + [pt(s, g, -1) for s, g in zip(Z[::-1], jag[::-1])])
    def col(co, nn):
        p = V((math.hypot(co.x, co.z), co.y, 0))
        i = min(range(n), key=lambda i: (C[i] - p).length_squared)
        if (p - C[i]).dot(nor[i]) > 0:
            return mixc(PEEL_IN, "#E3BE7C", .1 + .6 * max(0, sin((math.atan2(co.x, -co.z) - q0) * 125)) ** 2 + .4 * clamp((i - 14) / 3))
        return mixc(BAN, BANLO, .4)
    a.add(loft(rings), "Plain", col, sharp=50, grad=0)


def smallslice(a):
    slab_(a, 9, 4, .36, 60, 9)


# ------------------------------------------------------------------ what he stole
def loose(a, pts, R, hue=0.0, n=8, sides=6, m=None):
    """One banana with few triangles."""
    S = spline(pts, n)
    S.insert(-1, S[-1].lerp(S[-2], .42))
    R = lerpr(R, n)
    R.insert(-1, (R[-1] + R[-2]) / 2)
    def col(co, nn):
        i = min(range(n + 1), key=lambda i: (S[i] - co).length_squared)
        c = rgb(BROWN) if i >= n - 1 else rgb("#C3C93A") if i == 0 else mixc(BAN, BANLO, .12 * i - .25)
        return c * (1 + hue) * (.92 + .08 * nn.y)
    a.add(tube(S, R, sides), "Plain", col, sharp=80, grad=0)
    if m:
        xform(a, m, len(a.parts) - 1)


def lump(a, m, rng):
    """A bunch to be seen in a heap: five fingers and a stem, 600 triangles."""
    a0 = len(a.parts)
    for az, k, dy in ((-112, .97, .06), (-58, 1.03, .0), (-3, 1.07, -.12), (53, 1.0, .05), (108, 1.04, -.02)):
        loose(a, [P(rad(az), r * k, y + dy * (1.5 - y) / 3) for r, y in ((.3, 1.62), (.86, 1.12), (1.22, .1), (1.5, -1.0), (2.15, -1.78), (2.78, -1.82))], [.36, .54, .76, .88, .88, .8, .62, .34], rng.uniform(-.05, .04))
    a.add(tube([(0, 1.0, 0), (0, 1.5, 0), (.05, 2.1, .1), (.15, 2.7, .2)], [.6, .74, .46, .58], 7), "Plain", lambda co, nn: mixc("#8A8A32", "#7A4A22", (co.y - 1.1) / .7), sharp=50, grad=0)
    xform(a, m, a0)


def loot(a):
    a.ao, a.ao_amt = 5, .3
    rng = random.Random(21)
    a.add(cutball((0, 1, 0), (16, 18, 11.5), (0, .05, 0), (0, -1, 0), 2), "Plain", "#C07A14")
    n = 20
    for i in range(n):
        y = .05 + .93 * (i + .5) / n
        t, h = i * 2.39996 + .5, math.sqrt(1 - y * y)
        nn = V((h * cos(t), y * .8, h * sin(t))).normalized()
        up = (V((0, 1, 0)) - nn * nn.y + nn * .45 + V((rng.uniform(-.4, .4), 0, rng.uniform(-.4, .4)))).normalized() if y < .93 else V((.15, 1, .1)).normalized()
        f = (nn - up * nn.dot(up)).normalized() if y < .93 else V((0, 0, -1))
        s = rng.uniform(2.35, 2.8)
        lump(a, Matrix.Translation((16.5 * h * cos(t), 1.5 + 17.5 * y, 11.8 * h * sin(t))) @ Matrix((up.cross(-f).normalized(), up, -f)).transposed().to_4x4() @ scl(s, s, s), rng)
    fit(a, (44, 21, 32), True)
    vs, fs = [], []
    for _, bm, _, _ in a.parts:
        bm.verts.index_update()
        fs += [[len(vs) + v.index for v in f.verts] for f in bm.faces]
        vs += [v.co.copy() for v in bm.verts]
    tree = BVHTree.FromPolygons(vs, fs)
    front = lambda x, y: tree.ray_cast(V((x, y, -60)), V((0, 0, 1)))[0]
    above = lambda x, z: tree.ray_cast(V((x, 60, z)), V((0, -1, 0)))[0]
    for x, z, yaw, s in ((-15, -13, 20, 1), (-4, -15.2, -60, 1), (9, -14.8, 130, 1), (19.5, -8, 40, 1.05), (-20.5, 2, 80, 1), (16, 12, -20, 1), (-9, 14.0, 10, 1), (3, 14.5, 100, .95)):      # strays on the floor
        loose(a, [(-3.1, 0, .9), (-1.9, 0, -.2), (0, 0, -.75), (1.9, 0, -.2), (3.1, 0, .95)], [.3, .75, 1.0, 1.02, .85, .3], 0, 9, 7, T((x, .95, z), (0, yaw, 0), s))

    # ---- STOP
    M = Matrix.Translation(above(11, 0) + V((0, -5, 0))) @ T(r=(0, 14, -16))
    a.add(tube([(0, -2, .5), (0, 14.4, .5)], .42, 8), "Plain", "#A9AEB8", M, sharp=50)
    octagon = lambda r: poly([(r * cos(rad(22.5 + 45 * k)), r * sin(rad(22.5 + 45 * k))) for k in range(8)])
    F = M @ T((0, 12, 0)) @ FRONT
    a.add(decal(octagon(3.9), 4.5, .4, .08, h=.2, tol=.05, round_=1), "Plain", WHITE, F, sharp=40, grad=0)
    a.add(decal(octagon(3.5), 4.5, .12, .02, h=.2, tol=.05, round_=1), "Plain", "#D8262C", F @ T((0, 0, .36)), sharp=40, grad=0)
    w = .21
    G = [line([(.5, .75), (.2, 1), (-.25, .95), (-.42, .5), (0, .05), (.42, -.45), (.25, -.95), (-.2, -1), (-.5, -.75)], w, 18), U(line([(-.55, .95), (.55, .95)], w), line([(0, .95), (0, -1)], w)),
         cut(oval(0, 0, .72, 1.18), oval(0, 0, .31, .75)), U(line([(-.4, -1), (-.4, .97)], w), line([(-.4, .95), (.1, .95), (.5, .6), (.1, .02), (-.4, .02)], w, 12))]
    for k, g in enumerate(G):
        a.add(decal(g, (1.1, 1.5), .1, .02, h=.07, tol=.03, round_=1), "Plain", WHITE, F @ T((-2.2 + 1.5 * k, 0, .47), s=(1.05, 1.15, 1)), sharp=40, grad=0)

    # ---- a garden gnome, up to the belt in fruit
    M = Matrix.Translation(front(-10.5, 8.5) + V((0, -2.2, .2))) @ T(r=(6, -14, 9), s=1.15)
    a.add(lathe([(0, 0), (2.1, 0), (2.35, 1.2), (1.9, 2.9), (1.1, 3.7), (0, 3.8)], 14), "Plain", "#2F6FC4", M, sharp=70)
    a.add(lathe([(2.2, 0), (2.5, .1), (2.5, .6), (2.2, .7), (2.2, 0)], 14), "Plain", "#3A2A20", M @ T((0, .9, 0)), sharp=40)
    a.add(ell((0, 4.6, 0), (1.5, 1.4, 1.4), sub=2), "Plain", "#F6BE9A", M, sharp=80)
    a.add(warp(orb(12, 8), lambda c: V((c.x * 1.65, 3.6 + 1.7 * c.y - .5 * (1 - c.x * c.x), -.7 + c.z))), "Plain", "#F5F3EE", M, sharp=80)
    a.add(tube(spline([(0, 5.1, .1), (0, 6.6, .25), (.15, 8.2, .6), (.5, 9.6, 1.4)], 7), [1.75, 1.35, .75, .12], 12), "Plain", lambda co, n: mixc("#B01E2A", "#F04A40", (co.y - 5) / 4), M, sharp=70)
    a.add(ell((0, 4.75, -1.45), (.48, .42, .45), sub=2), "Plain", "#EE8C74", M, sharp=80)
    for s in (-1, 1):
        a.add(ell((s * .62, 5.05, -1.16), (.2, .27, .14), sub=1), "Plain", INK, M, sharp=80, grad=0, glow=True)

    # ---- the duck, unimpressed
    M = Matrix.Translation(front(12.5, 8) + V((0, -.6, .4))) @ T(r=(0, -32, -8), s=1.2)
    mint = lambda co, n: mixc("#2FA596", "#B9F5D6", .5 + .5 * n.y)
    a.add(melt([ell((0, 1.7, .4), (2.4, 2.0, 3.2)), ell((0, 2.7, 3.2), (1.0, 1.1, 1.1)), ell((0, 4.9, -1.5), (1.85, 1.8, 1.85)), ell((0, 3.3, -1.1), (1.5, 1.2, 1.5))], .22, 4, 620), "Plain", mint, M, sharp=80)
    a.add(ell((0, 4.55, -3.35), (1.0, .42, .9), sub=2), "Plain", "#F0703C", M, sharp=80)
    for s in (-1, 1):
        a.add(ell((s * .85, 5.4, -2.95), (.3, .4, .22), (0, s * -25, 0), 1), "Plain", INK, M, sharp=80, grad=0, glow=True)
        a.add(ell((s * 2.2, 2.1, .9), (.6, 1.0, 1.7), sub=1), "Plain", mint, M, sharp=80)

    # ---- a toy crown, pink, size S
    M = Matrix.Translation(above(-3, -1) + V((0, -.9, 0))) @ T(r=(-8, 10, 13))
    H = lambda t: 2.0 + 2.6 * (1 - abs((t / (2 * pi) * 5) % 1 - .5) * 2)
    ring = lambda r, y: [P(t, r, y(t) if callable(y) else y) for t in circle(40)]
    a.add(loft([ring(3.1, 0), ring(3.3, .2), ring(3.25, 1.6), ring(3.75, H), ring(3.4, H), ring(2.9, 1.6), ring(2.9, 0)], closed=True), "Plain", lambda co, n: mixc("#E0447E", "#FF9CC0", co.y / 4.4), M, sharp=45, grad=0)
    for k in range(5):
        a.add(orb(8, 5), "Plain", "#8FE3FF", M @ T(P(rad(72 * k + 36), 3.6, 4.7), s=.6), sharp=80, grad=0)
        a.add(orb(8, 4), "Plain", ("#7A5AE0", "#37C3BE")[k % 2], M @ T(P(rad(72 * k + 36), 3.3, 1.1), s=.55), sharp=80, grad=0)
    fit(a, (46, 26, 34), True)


# ------------------------------------------------------------------ what is left of him
def kingsmall(a):
    a.ao, a.ao_amt = .9, .4
    S = lambda q, r, y: P(q, r, y) + V((0, 0, -.10 * max(0, y - 1.2) ** 1.5))                      # shoulders gone
    def peel(co, n):
        wav = co.y + .05 * sin(5 * math.atan2(co.x, -co.z) + 1)
        c = mixc(BANLO, BAN, .45 + co.y / 1.6)
        c = c + (rgb("#9DB53A") - c) * .8 * clamp((.66 - wav) / .3)
        return c + (mixc("#3E2414", "#8A5A2C", co.y / .4) - c) * clamp((.4 - wav) / .12)
    a.add(loft([[S(q, r * soft5(q), y) for q in circle(40)] for r, y in ((.30, 0), (.36, .03), (.37, .12), (.34, .25), (.42, .42), (.6, .62), (.74, .85), (.8, 1.1), (.79, 1.3), (.74, 1.38), (.68, 1.36), (.64, 1.25))]), "Plain", peel, sharp=60, grad=0)
    def skin(q, r, y):
        q = wrap(q)
        return r * (1 - .03 * max(0, cos(10 * q)) ** 4 * (1 - bell(q / .9))) + .10 * bell((abs(q) - .75) / .3) * bell((y - 1.83) / .2) + .06 * bell(q) * bell((y - 1.55) / .12)
    def fruit(co, n):
        q = math.atan2(co.x, -co.z)
        c = mixc("#E6C382", MILK, .72 - .18 * cos(10 * q) * (1 - bell(q / .9)) + (co.y - 2) * .25)
        return c + (rgb("#F59C82") - c) * .6 * bell((abs(q) - .85) / .22) * bell((co.y - 1.82) / .15)
    a.add(loft([[S(q, skin(q, p.x, p.y), p.y) for q in circle(40)] for p in spline([(.64, 1.2, 0), (.67, 1.5, 0), (.69, 1.9, 0), (.67, 2.35, 0), (.57, 2.6, 0), (.4, 2.76, 0), (.2, 2.83, 0)], 17)]), "Plain", fruit, sharp=70, grad=0)
    n = 11
    for k in range(5):                                                                             # five stumps. Nothing left to slam
        az = rad(36 + 72 * k)
        side = V((cos(az), 0, sin(az)))
        C = spline([S(az, r, y) for r, y in ((.70, 1.25), (.86, 1.42), (1.06, 1.36), (1.17, 1.08), (1.18, .78), (1.24, .6))], n)
        W = [p.x for p in spline([(w, 0, 0) for w in (.36, .38, .35, .28, .18, .1)], n)]
        nor = [side.cross((C[min(i + 1, n - 1)] - C[max(i - 1, 0)]).normalized()).normalized() for i in range(n)]
        if nor[n - 3].dot(P(az, 1, 0)) < 0:
            nor = [-v for v in nor]                                                                # points at the cream side, which lies outside
        rings = [[C[i] + side * (W[i] * s) + nor[i] * (.06 + .07 * s * s) for s in (-1, -.5, 0, .5, 1)] + [C[i] + side * W[i] + nor[i] * o for o in (.006, -.006)] + [C[i] + side * (W[i] * s * .97) - nor[i] * (.06 - .03 * s * s) for s in (1, .5, 0, -.5, -1)] + [C[i] - side * W[i] + nor[i] * o for o in (-.006, .006)] for i in range(n)]
        def col(co, nn, C=C, nor=nor):
            i = min(range(n), key=lambda i: (C[i] - co).length_squared)
            c = rgb(PEEL_IN) if (co - C[i]).dot(nor[i]) > 0 else mixc(BAN, BANLO, .3)
            return c + (rgb(BROWN) - c) * clamp((i - 8.2) / 1.2)
        a.add(loft(rings), "Plain", col, sharp=55, grad=0)
    for s in (-1, 1):                                                                              # huge, wet, looking up at you
        c = (s * .335, 2.36, -.70)
        eyeball(a, c, .35, (0, s * -12, 0), (-s * .05, .2), 47, ("#7F6FB0", 60), None, flat=.75)
        a.add(dome(rad(62), 1.1, 24, 5, 1.0), "Plain", lambda co, n: mixc("#D9AE78", "#F3D9A6", (co.y - 2.45) / .25), T(c, (0, s * -12, 0)) @ scl(.35, .35, .26) @ T(r=(-4, 0, s * -27)), sharp=60, grad=0)      # outer corners down
        a.add(tube([S(q, skin(q, .685, y) + .02, y) for t in [k / 10 for k in range(11)] for q, y in [(s * (.12 + .74 * t), 2.08 - .13 * sin(pi * t))]], [.015, .05, .065, .05, .015], 7), "Plain", lambda co, n: mixc("#CF9E92", "#F5D9B4", .6 + .6 * n.y), sharp=80, grad=0)
    a.add(tube(spline([(-.17, 1.66, -.80), (-.09, 1.74, -.84), (0, 1.755, -.855), (.09, 1.74, -.84), (.17, 1.66, -.80)], 12), [.012, .028, .028, .012], 6), "Plain", "#5A2420", sharp=80, grad=0, glow=True)
    a.add(ell((0, 1.64, -.80), (.11, .045, .06), sub=2), "Plain", "#E9AE88", sharp=80, grad=0)         # the lip that trembles
    a.add(ell((.0, 2.03, -.82), (.075, .07, .08), sub=2), "Plain", "#F3B98A", sharp=80, grad=0)
    a.add(tube([(-.40, 2.02, -.80), (-.42, 1.93, -.83), (-.43, 1.83, -.80)], [.015, .05, .062], 8), "Plain", "#7FD4F5", sharp=80, grad=0, glow=True)      # one tear
    a0 = len(a.parts)
    crown(a, 9, 60, 30)
    xform(a, T((.0, 2.62, -.02), (2, 0, 32), .15), a0)
    xform(a, scl(*[4.4 / max(v.co.y for _, bm, _, _ in a.parts for v in bm.verts)] * 3))


def goblet(a):
    a.ao, a.ao_amt = 1.2, .4
    prof = [(0, 0), (1.12, 0), (1.2, .1), (1.16, .26), (.8, .42), (.42, .62), (.32, .9), (.46, 1.08), (.5, 1.2), (.42, 1.32), (.6, 1.5), (1.02, 1.78), (1.26, 2.2), (1.34, 2.75), (1.36, 3.3), (1.46, 3.48), (1.44, 3.62), (1.3, 3.66), (1.2, 3.56), (1.18, 3.2), (0, 3.2)]
    def chisel(c):
        k = 1 - .05 * (1 - abs(sin(5 * math.atan2(c.x, c.z)))) ** 2 if 1.4 < c.y < 3.15 else 1
        return V((c.x * k, c.y, c.z * k))
    a.add(lathe(prof, 40, chisel), "Rock", lambda co, n: castle(co * 4, n), sharp=50, grad=.1)
    a.add(lathe([(0, 3.25), (1.21, 3.25), (1.21, 3.42), (.6, 3.45), (0, 3.45)], 28), "Plain", lambda co, n: mixc("#FFFBE6", "#F7E6A8", math.hypot(co.x, co.z) / 1.2), sharp=60, grad=0, glow=True)
    for y, r in ((1.2, .5), (3.02, 1.38)):
        a.add(tube([P(t, r, y) for t in circle(40)], .075, 7, closed=True), "Rock", "#8A7FA0", sharp=80, grad=0)
    for k in range(3):
        a.add(lathe([(0, 0), (.3, 0), (.28, .08), (.15, .17), (0, .17)], 8), "Plain", lambda co, n, k=k: rgb(GEMS[k]) * (.85 + .4 * n.y), basis_out(rad(120 * k), 1.27, 2.45), sharp=20, grad=0)
    for x, z, r in ((-.5, -.5, .13), (-.3, -.72, .09), (.55, -.35, .1)):
        a.add(ell((x, 3.44, z), (r, r * .6, r), sub=2), "Plain", WHITE, sharp=80, grad=0, glow=True)
    foot, end = V((.1, 3.1, .2)), V((.75, 5.0, .55))                                               # the straw, two and a half loops
    X = (end - foot).cross(V((0, 0, 1))).normalized()
    Y = (end - foot).normalized().cross(X)
    S = []
    for t in [i / 83 for i in range(84)]:
        w = 5 * pi * clamp((t - .22) / .5)
        S.append(foot.lerp(end, t) + (X * (cos(w) - 1) + Y * sin(w)) * .3 * clamp((t - .22) / .06) * clamp((.78 - t) / .06))
    S += [S[-1] + V((-.05, .12, -.18)), S[-1] + V((-.12, .18, -.42))]
    a.add(tube(S, .1, 8), "Plain", lambda co, n: rgb("#E5352C" if min(range(len(S)), key=lambda i: (S[i] - co).length_squared) // 4 % 2 else WHITE), sharp=80, grad=0)
    xform(a, scl(*[5 / max(v.co.y for _, bm, _, _ in a.parts for v in bm.verts)] * 3))


B = {"G8_KingBody": kingbody, "G8_KingEye": kingeye, "G8_KingLid": kinglid, "G8_KingBrow": kingbrow, "G8_KingShut": kingshut, "G8_KingOpen": kingopen, "G8_KingCrown": kingcrown,
     "G8_ArmA": arma, "G8_ArmB": armb, "G8_ArmC": armc, "G8_Slice": bigslice, "G8_SliceS": smallslice, "G8_Loot": loot, "G8_KingSmall": kingsmall, "G8_Goblet": goblet}


def king(mouth="Shut", lid=0, brow=-4, look=-9, first=(8, -45, -34)):
    """Placements of the whole man. first = degrees about x at the three joints of the arm at 36 degrees, + lifts; the others droop."""
    out = [("G8_KingBody", T()), ("G8_King" + mouth, Matrix.Translation(surf(0, MOUTH_Y))), ("G8_KingCrown", T((0, CROWN_Y, 0)))]
    for s in (-1, 1):
        e = (s * EYE.x, EYE.y, EYE.z)
        out += [("G8_KingEye", T(e, (look, 0, 0))), ("G8_KingLid", T(e, (-lid, 0, 0))), ("G8_KingBrow", T((s * BROW.x, BROW.y, BROW.z), (0, -s * BROW_YAW, s * brow)))]
    for k in range(5):
        p, q, r = (8, -45, -34) if k else first
        m = T(r=(0, -(36 + 72 * k), 0)) @ T((0, HINGE[1], -HINGE[0]), (p, 0, 0))
        m2 = m @ T((0, 0, -17), (q, 0, 0))
        out += [("G8_ArmA", m), ("G8_ArmB", m2), ("G8_ArmC", m2 @ T((0, 0, -17), (r, 0, 0)))]
    return out


if __name__ == "__main__":
    kit.sheet, kit.Asset = sheet, Toy
    pack("W7_King", B, cols=4 if ONLY else 6)
    if not ONLY:
        print("[asset] mouth", tuple(round(x, 2) for x in surf(0, MOUTH_Y)))
        floor = [("G8_Slice", T())]
        stage(os.path.join(SHOTS, "W7_King_assembled.png"), [
            (king() + floor, (14, 8, -68.5), (0, 31, 0), 58),
            (king("Open", -38, 16, -4, (62, 30, 25)) + floor, (-24, 34, -42), (1, 39, 0), 50)], None, (900, 900))

"""W7_Map: the world map, a toy diorama Kevin walks about on. Emblems and toy helpers come from core6.py, the test camera from hands7.py."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from core6 import *
from core7 import puffy, pol, clamp
from isles6 import carve, arch2
import kit

CORAL, AQUA, SHELLC = "#FF7963", "#37C3BE", "#FFF2DF"
PEEL_IN, PEEL_OUT = "#FFF1C9", BAN


def plank(size, bev=.14):
    """Board with a single chamfer: 44 triangles instead of kit.box's 108."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts[:])
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bev, min(size) * .45), segments=1, affect="EDGES", clamp_overlap=True)
    return bm


# ------------------------------------------------------------------ path pieces
def stonepath(a):
    """One paving stone, top at y 0."""
    a.ao = 1.5
    out = lambda k, y: [V((p.x * k * (1 + .05 * noise.noise(V((p.x * .6, 3, p.z * .6)))), y, p.z * k * (1 + .07 * noise.noise(V((p.x * .6, 7, p.z * .6)))))) for p in rrect(5, 4, 1.45, 0, arc=7, side=4)]
    rows = [out(.93, -.7), out(.99, -.6), out(1.0, -.42), out(1.0, -.24), out(.975, -.1), out(.93, -.025), out(.86, 0), out(.55, 0), out(.25, 0)]
    a.add(loft(rows), "Rock", lambda co, n: mixc("#D3BF9E", "#FFF1D8", .55 + .4 * n.y + .22 * noise.noise(co * .9)), sharp=60, grad=.1)
    k = 1 / max(abs(v.co.x) for v in a.parts[0][1].verts) * 2.5
    xform(a, scl(k, 1, 2 / max(abs(v.co.z) for v in a.parts[0][1].verts)))


def peelstar2(n=5, r=3.5):
    """A peel dropped flat, seen from above: fat petals round a hub, a rib down each."""
    P, ribs = [circ(0, 0, r * .25)], []
    for k in range(n):
        q = 360 * k / n
        c = at(line([(0, 0), (.06 * r, r * .42), (0, r * .74), (-.16 * r, r * .98)], [r * .17, r * .265, r * .2, r * .035], 14), rot=q)
        P.append(c)
        ribs.append(at(line([(.02 * r, r * .24), (.05 * r, r * .45), (-.01 * r, r * .74)], [r * .022, r * .042, r * .016], 8), rot=q))
    return cut(melt2(r * .05, *P), *ribs)


def node(a):
    """Plain = the button (white: code tints it), Bronze = the rim."""
    a.ao, a.ao_amt = 1.0, .18
    a.lathe([(0, .1), (4.55, .1), (4.5, .85), (4.3, 1.06), (3.9, 1.16), (2.6, 1.24), (1.3, 1.27), (0, 1.28)], "Plain", lambda co, n: rgb("#C9CAD2"), seg=56, sharp=60, grad=.05)
    a.lathe([(4.46, 0), (5.2, 0), (5.46, .1), (5.5, .36), (5.5, .72), (5.4, 1.08), (5.14, 1.34), (4.86, 1.4), (4.6, 1.3), (4.46, 1.05), (4.46, 0)], "Bronze", lambda co, n: mixc("#8F5536", "#D8966A", .45 + .55 * n.y), seg=60, sharp=70, grad=0)
    a.add(warp(decal(peelstar2(5, 3.95), 4.3, .42, .15, tol=.02, cuts=1.1), lambda c: V((c.x, c.y, c.z - .2 + .12 * (1 - (c.xy.length / 4.3) ** 2)))), "Plain", WHITE, T((0, 1.2, 0)) @ FLAT, sharp=45, grad=0)
    P = [v.co.y for _, bm, _, _ in a.parts for v in bm.verts]
    xform(a, scl(1, 1.4 / max(P), 1))


def flag(a):
    """Plain = the cloth (white), Bronze = the banana on it (yellow, so a tinted flag keeps its banana)."""
    a.ao, a.ao_amt = 1.2, .35
    a.lathe([(0, 0), (.95, 0), (1.1, .12), (1.08, .4), (.7, .66), (.36, .8), (0, .8)], "Rock", "#FFF1D8", seg=24, sharp=60)
    a.add(tube([(0, .4, 0), (0, 4, 0), (0, 8.5, 0)], [.25, .22, .2], 12), "Wood", lambda co, n: mixc("#8A5A34", "#C98B4C", co.y / 8), sharp=70)
    a.add(orb(18, 10), "Wood", "#E5483A", T((0, 8.62, 0)) @ scl(.4, .38, .4), sharp=80)
    c = V((2.1, 6.55, 0))                                                                         # puffy() wants its shape round the origin
    pen = poly([(-1.75, 1.2), (3.0, -.15), (-1.75, -1.5)], .42)
    cloth = warp(puffy(pen, 1.0, 7, 90, 6), lambda p: p + c + V((0, 0, .16 * sin((p.x + 2) * 1.3))))
    tree = BVHTree.FromBMesh(cloth)
    a.add(cloth, "Plain", lambda co, n: rgb("#F4F4F6") if abs(n.z) > .4 else rgb(WHITE), sharp=85, grad=.08)
    for y in (5.45, 7.65):
        a.add(tube([(.3 * cos(t), y, .3 * sin(t)) for t in [2 * pi * k / 14 for k in range(14)]], .1, 7, closed=True), "Wood", "#FFF1D8", sharp=80, grad=0)
    for s in (-1, 1):
        def lay(p, s=s):
            x, y = c.x - .62 + s * p.x, c.y - .22 + p.y
            h = tree.ray_cast(V((x, y, s * 3)), V((0, 0, -s)))
            return V((x, y, (h[0].z if h[0] else 0) + s * (p.z - .05)))
        a.add(warp(decal(at(banana2(), 0, -.05, .58), 1.2, .16, .06, h=.035, tol=.008, cuts=.3), lay), "Bronze", lambda co, n: mixc(BANLO, BAN, (co.y - 5.6) / 1.2), sharp=50, grad=0)


def star(a):
    air(a, 1, .2)
    a.add(puffy(star2(1.3, .6, .34), .95, 8, 80), "Plain", WHITE, sharp=85, grad=.1)
    fit(a, (2.4, 2.4, .95))


# ------------------------------------------------------------------ the bunch gate
GATE, GATEL, GATED = "#A79DAF", "#D9CFCB", "#6F6580"
MOUTH = rbox(0, 4, 9, 14, 2.0)                                                                    # 9 wide, 11 tall above the ground


def gatestone(hi, lo):
    def f(co, n):
        if abs(co.x) < 4.62 and co.y < 11.1 and abs(co.z) < 3.4:
            return rgb("#57495F")
        return mixc(lo, hi, .68 + .5 * noise.noise(co * .3) + .14 * noise.noise(co * 1.6))
    return f


def gate(a):
    """Kevin's face, bored, carved from one boulder. Plaque: 6 x 4, centre y 18.5, front at z -4."""
    a.ao, a.ao_amt = 4, .5
    tunnel = lambda: warp(decal(MOUTH, (5.5, 12), 14, .01, cuts=0), lambda c: V((c.x, c.y, c.z - 7)))
    head = blend([ell((0, 13.4, .2), (9.0, 8.0, 3.55)), ell((-4.6, 5.8, .2), (4.9, 7.2, 3.5)), ell((4.6, 5.8, .2), (4.9, 7.2, 3.5)), ell((-5, 1.2, .2), (4.7, 3.2, 3.6)), ell((5, 1.2, .2), (4.7, 3.2, 3.6))], .4, 5)
    flat = lambda c: V((c.x, max(c.y, 0), c.z))
    a.add(warp(thin(carve(head, tunnel()), 2800), flat), "Rock", gatestone(GATE, GATED), sharp=50, grad=.12)
    face = blend([ell((-3.7, 14.8, -1.6), (4.3, 3.9, 2.0)), ell((3.7, 14.8, -1.6), (4.3, 3.9, 2.0)), ell((0, 11.6, -1.6), (6.4, 2.5, 2.4))] + [ell((x * 1.0, y, -1.7), (rx, ry, 2.35)) for s in (-1, 1) for x, y, rx, ry in ((s * 4.9, 9.4, 3.2, 3.6), (s * 5.6, 6.0, 2.75, 4.0), (s * 5.5, 2.4, 2.5, 3.6))], .34, 6)
    a.add(warp(thin(carve(face, tunnel()), 2600), flat), "Rock", gatestone(GATEL, "#B3A6AC"), sharp=50, grad=.08)
    L = [(-5.05, 1.3 * k) for k in range(8)] + [(-2.85 - 2.2 * cos(rad(q)), 9.3 + 2.2 * sin(rad(q))) for q in range(0, 91, 15)]
    L += [(x, 11.5) for x in (-1.4, 0)]
    L += [(-x, y) for x, y in L[-2::-1]]                                                          # square as a letterbox: he is not smiling
    a.add(tube([(x, y, -3.55 - .25 * min(1, y / 6)) for x, y in L], .62, 10), "Rock", lambda co, n: mixc("#8C7B88", "#C9B6B8", .5 + .5 * n.y), sharp=80, grad=0)      # lips
    for s in (-1, 1):
        eyeball(a, (s * 4.35, 14.35, -2.75), 2.05, (0, s * -10, 0), (.2, -.12), 29, None, "#C4B7B8", .04, s * 2, .6, "Rock")
        a.add(ell((s * .95, 12.75, -3.8), (.42, .26, .3), (0, 0, s * 14), 2), "Rock", "#4A3F52", sharp=80, grad=0)
        a.add(tube(spline([(s * 2.7, 12.5, -3.5), (s * 4.3, 11.95, -3.45), (s * 6.0, 12.5, -3.0)], 9), [.06, .17, .06], 7), "Rock", "#9A8A96", sharp=80, grad=0)        # bags under the eyes
        a.add(orb(22, 8), "Rock", gatestone(GATE, GATED), T((s * 9.35, 13.2, .4), (0, s * -18, 0)) @ scl(2.7, 3.1, 1.35), sharp=80, grad=.1)
        a.add(orb(20, 6), "Rock", gatestone(GATEL, "#A89BA4"), T((s * 9.55, 13.2, -.55), (0, s * -18, 0)) @ scl(1.75, 2.15, .75), sharp=80, grad=.1)
    rng = random.Random(11)                                                                       # broccoli, in stone
    Q = []
    for i in range(34):
        u = (i + .5) / 34
        t, r = i * 2.39996, math.sqrt(u)
        x, z = 7.2 * r * cos(t), .4 + 2.5 * r * sin(t)
        Q.append(ell((x, 20.9 + .75 * (1 - (x / 7.6) ** 2) - .012 * x * x + rng.uniform(-.15, .2), z), rng.uniform(1.05, 1.4), sub=2))
    Q += [ell((s * x, y, -1.9), rng.uniform(.95, 1.2), sub=2) for s in (-1, 1) for x, y in ((4.4, 19.7), (5.8, 18.9), (7.0, 17.9))]
    a.add(melt(Q, .3, 2, 2400), "Rock", lambda co, n: mixc("#4F475D", "#8F86A0", (co.y - 17.5) / 4.5 + .2 * n.y), sharp=75, grad=0)
    a.add(box((7.1, 5.1, 1.3), .45, 1.7), "Rock", gatestone("#8C8298", GATED), T((0, 18.5, -3.15)), sharp=40, grad=.1)
    a.add(box((6.3, 4.3, .6), .14), "Rock", "#F6EEDF", T((0, 18.5, -3.7)), sharp=40, grad=.03)        # the blank plaque
    M = []
    for x, z, r in ((-8.2, -2.6, 1.3), (-6.6, -3.5, 1.0), (8.4, -2.4, 1.2), (6.9, -3.4, .8), (-7.4, 3.0, 1.2), (7.6, 2.8, 1.3), (9.6, .2, 1.0), (-9.5, .4, 1.1)):
        M += [ell((x, .25, z), (r, r * .62, r * .9), sub=2), ell((x * .97, .9, z * .9), (r * .5, r * .8, r * .4), sub=2)]
    a.add(warp(melt(M, .2, 2, 700), flat), "Leaf", lambda co, n: mixc("#3E7F3A", "#A2D452", .4 + .55 * n.y), sharp=75, grad=0)
    P = [v.co for _, bm, _, _ in a.parts for v in bm.verts]
    hi = max(p.y for p in P)
    for _, bm, _, _ in a.parts:                                                                   # exactly 23 tall without moving the plaque or the mouth
        for v in bm.verts:
            v.co.y = max(0, v.co.y if v.co.y < 20.6 else 20.6 + (v.co.y - 20.6) * 2.4 / (hi - 20.6))


def gateteeth(a):
    a.ao, a.ao_amt = 1.4, .5
    rng = random.Random(3)
    for row in (0, 1):
        x = -4.5
        W = ((2.2, 2.35, 2.3, 2.15), (2.35, 2.15, 2.2, 2.3))[row]
        for i, w in enumerate(W):
            bite = 5.5 + (0, -.18, .12, -.1)[i]
            y0, y1 = (bite + .06, 11) if row else (0, bite)
            a.add(box((w - .05, y1 - y0, 1.9 + rng.uniform(-.06, .1)), .36, 1.5), "Rock", lambda co, n, r=row: mixc("#D8C7A6", "#FFFDF4", .35 + (1 - abs(co.y - 5.5) / 5.5) * .75) * (.95 + .08 * noise.noise(co * .7)),
                  T((x + w / 2, (y0 + y1) / 2, rng.uniform(-.05, .05)), (0, rng.uniform(-2, 2), 0)), sharp=45, grad=0)
            x += w
    crack = line([(1.2, 10.6), (1.0, 9.6), (1.45, 8.9), (1.1, 8.1), (1.4, 7.4)], [.09, .07, .06, .03])
    a.add(decal(crack, (3, 11.2), .05, .01, h=.05, tol=.01, round_=1), "Rock", "#7A6A58", T((0, 0, -.97)) @ FRONT, grad=0)
    fit(a, (9, 11, 2), True)


# ------------------------------------------------------------------ the shop, the raft
def shirt2():
    body = melt2(.12, rbox(0, -.35, 2.5, 3.1, .25), poly([(-1.2, 1.25), (1.2, 1.25), (2.35, .25), (1.75, -.5), (1.1, .1), (-1.1, .1), (-1.75, -.5), (-2.35, .25)], .08))
    return cut(body, oval(0, 1.45, .55, .42))


def stall(a):
    """Counter toward -z. 18 x 15 x 12."""
    a.ao, a.ao_amt = 2.0, .24
    for k in range(8):
        a.add(plank((2.06, .5, 11 + .3 * (k % 2))), "Wood", grain((WOOD, WOODL, "#B57B45")[k % 3], k), T((-7.3 + 2.085 * k, .25, 0)))
    for s in (-1, 1):
        for z, h in ((-4.6, 8.8), (4.8, 12.6)):
            a.add(tube([(s * 7.7, .2, z), (s * 7.7 + .08 * s, h, z)], [.52, .44], 10), "Wood", grain(WOODD, z), sharp=60)
        for k in range(3):
            a.add(plank((.4, 1.5, 9.2)), "Wood", grain((WOOD, WOODL)[k % 2], k + 3), T((s * 7.75, 1.4 + 1.62 * k, .1), (s * .6 * (k - 1), 0, 0)))
    for k in range(7):
        a.add(plank((15.4, 1.55, .42)), "Wood", grain((WOODL, "#7FCFC6", WOOD)[k % 3], k), T((0, 1.3 + 1.62 * k, 4.9), (0, 0, (.4, -.3, .2)[k % 3])))
    for k in range(9):                                                                            # counter
        a.add(plank((1.68, 3.7, .55), .18), "Wood", (CORAL, SHELLC)[k % 2], T((-6.88 + 1.72 * k, 2.3, -4.7)))
    a.add(box((17, .8, 3.0), .3, 3), "Wood", grain(WOODL, 3), T((0, 4.5, -4.5)))
    top = lambda x, z: 12.95 - .30 * (4.9 - z) - .012 * (4.9 - z) ** 2 + .12 * sin(x * .9)               # awning, low side to the street
    N = 10
    for k in range(N):
        c = RED if k % 2 == 0 else "#FFF6E6"
        def strip(u, v, k=k):
            x = -9 + 18 * (k + u) / N
            z = 5.4 - 11.1 * v
            return V((x, top(x, z) + .24 * sin(pi * u), z))
        a.add(grid(strip, 5, 8, -.34), "Weave", c, sharp=60, grad=.05)
        m = T((-9 + 18 * (k + .5) / N, top(-9 + 18 * (k + .5) / N, -5.7) + .1, -5.72), (6, 0, 0)) @ FRONT                  # scalloped valance
        a.add(decal(U(rbox(0, -.5, 1.8, 1.1, .05), circ(0, -1.0, .9)), 2.2, .3, .1, h=.1, tol=.045, round_=1), "Weave", c, m, sharp=50, grad=.08)
    a.add(tube([(-9.05, top(-9, -5.7), -5.72), (0, top(0, -5.7), -5.72), (9.05, top(9, -5.7), -5.72)], .26, 9), "Wood", WOODD, sharp=70)
    m = T((0, 12.2, -5.35), (-8, 0, 2.5)) @ FRONT                                                  # sign: one banana, no words
    a.add(decal(rbox(0, 0, 6.6, 4.4, 1.6), 3.6, .5, .2, tol=.03), "Wood", "#148F8A", m, sharp=45)
    a.add(decal(cut(rbox(0, 0, 7.2, 5.0, 1.9), rbox(0, 0, 6.1, 3.9, 1.4)), 3.9, .8, .2, tol=.03), "Wood", WOODL, m, sharp=45)
    a.add(decal(at(banana2(), -.15, -.1, 1.15), 2.6, .72, .16, h=.06, tol=.015), "Plain", lambda co, n: mixc(BANLO, BAN, (co.y - 10.6) / 2.4), m @ T((0, 0, .23)), sharp=45, grad=0)
    def crate(x, y, z, w, h, yaw, fill):
        M = T((x, y, z), (0, yaw, 0))
        for s in (-1, 1):
            for j in range(2):
                a.add(plank((w, h * .44, .3), .09), "Wood", grain(WOODL, j + x), M @ T((0, h * (.25 + .5 * j), s * (w / 2 - .15))))
                a.add(plank((.3, h * .44, w - .5), .09), "Wood", grain(WOOD, j), M @ T((s * (w / 2 - .15), h * (.25 + .5 * j), 0)))
            for t in (-1, 1):
                a.add(plank((.5, h + .12, .5), .1), "Wood", WOODD, M @ T((s * (w / 2 - .2), h / 2, t * (w / 2 - .2))))
        a.add(box((w - .5, h * .7, w - .5), .05), "Wood", "#6A4526", M @ T((0, h * .36, 0)), grad=0)
        for p, r, k in fill:
            bunch(a, 1, M @ T((p[0], h + p[1], p[2]), r, k))
    crate(-5.4, 4.9, -4.5, 2.6, 1.2, 8, [((0, .45, 0), (20, 20, 0), .5)])
    crate(4.9, .5, 2.2, 3.4, 2.2, -12, [((-.5, .5, 0), (30, 40, 10), .62), ((.7, .45, .4), (25, 200, -10), .6)])
    for k, (x, c, h) in enumerate(((-1.9, "#E5483A", 1.5), (-.6, AQUA, 1.15), (.55, "#8C6BD9", 1.7))):      # jars
        a.lathe([(0, 0), (.5, 0), (.56, .1), (.56, h * .72), (.4, h * .86), (.4, h), (0, h)], "Plain", c, p=(x, 4.9, -4.4 - .3 * (k % 2)), seg=18, sharp=50)
        a.lathe([(0, h), (.5, h), (.5, h + .26), (0, h + .28)], "Wood", WOODD, p=(x, 4.9, -4.4 - .3 * (k % 2)), seg=14)
    H = T((5.6, 6.45, -6.35), (0, 0, -11), 1.12)                                                          # the shirt, hung by somebody who was asked to
    for f in (FRONT, T()):
        a.add(decal(shirt2(), 2.7, .26, .12, h=.06, tol=.015, cuts=.7), "Weave", lambda co, n: rgb("#F0352B") * (.94 + .08 * noise.noise(co * 1.1)), H @ f, sharp=55, grad=.08)
        a.add(decal(cut(oval(0, -.45, .62, .85), oval(0, -.45, .28, .48)), 1.6, .34, .04, h=.05, tol=.012), "Weave", WHITE, H @ f, sharp=45, grad=0)
        a.add(decal(rbox(0, -1.8, 2.46, .2, .06), 2.1, .31, .04, h=.05, tol=.015), "Weave", WHITE, H @ f, sharp=45, grad=0)
    a.add(tube(spline([(-1.5, .95, 0), (-.7, 1.3, 0), (0, 1.62, 0), (.7, 1.3, 0), (1.5, .95, 0)], 13), .11, 7), "Bronze", "#8E9AAC", H, sharp=80, grad=0)
    a.add(tube(spline([(0, 1.6, 0), (0, 2.05, 0), (.3, 2.35, 0), (.02, 2.68, 0), (-.26, 2.42, 0)], 13), .09, 7), "Bronze", "#8E9AAC", H, sharp=80, grad=0)
    fit(a, (18, 15, 12), True)


def raft(a):
    """Seven logs lashed together, a beach towel for a sail. y 0 = the water."""
    a.ao, a.ao_amt = 2.5, .42
    rng = random.Random(6)
    for k in range(7):
        x, L, r = -4.5 + 1.5 * k, 10.3 + rng.uniform(-.8, .7), .78 + rng.uniform(-.05, .05)
        z = rng.uniform(-.2, .2)
        end = lambda co, n, k=k: mixc("#C08D55", "#F0CD98", .5 + .5 * sin(9 * math.hypot(co.x - (-4.5 + 1.5 * k), co.y - .25))) if abs(n.z) > .7 else mixc("#7C4E2C", "#BC8450", .5 + .45 * n.y + .3 * noise.noise(V((co.x * 2, co.y * 2, co.z * .35))))
        e = .14
        a.add(lathe([(0, -L / 2), (r * .5, -L / 2), (r - e, -L / 2), (r, -L / 2 + e)] + [(r * (1 + .03 * (-1) ** j), -L / 2 + L * j / 6) for j in range(1, 6)] + [(r, L / 2 - e), (r - e, L / 2), (r * .5, L / 2), (0, L / 2)], 14), "Wood", end, T((x, .25, z)) @ T(r=(90, 0, 0)), sharp=45, grad=0)
    for z in (-3.7, 3.7):
        a.add(tube([(-5.2, 1.2, z), (0, 1.26, z), (5.2, 1.2, z)], .34, 9), "Wood", WOODD, sharp=60)
        for k in range(7):                                                                         # lashings
            x = -4.5 + 1.5 * k
            for d in (-.16, .16):
                a.add(tube([(x + .98 * cos(t) * .86, .34 + 1.1 * sin(t), z + d * (1 + .6 * cos(t))) for t in [pi * (-.1 + 1.2 * j / 7) for j in range(8)]], .12, 5), "Weave", "#F2E0B8", sharp=80, grad=0)
    a.add(tube([(0, .4, .9), (.1, 6, .95), (-.1, 12.4, .9)], [.42, .36, .28], 11), "Wood", grain(WOOD, 2), sharp=60)
    a.add(orb(16, 9), "Plain", CORAL, T((-.1, 12.5, .9)) @ scl(.5, .5, .5), sharp=80)
    a.add(tube([(-4.4, 10.9, .55), (0, 11.15, .5), (4.4, 10.9, .55)], .26, 9), "Wood", WOODD, sharp=60)
    a.add(tube([(-3.9, 3.35, .1), (0, 3.2, .1), (3.9, 3.35, .1)], .22, 9), "Wood", WOODD, sharp=60)
    def towel(u, v):
        x = -4.0 + 8.0 * u
        return V((x * (1 - .06 * sin(pi * v)), 10.95 - 7.6 * v + .2 * sin(pi * u), .4 - 2.2 * sin(pi * u) ** .7 * sin(pi * v) ** .8 * .8))
    for j in range(7):                                                                             # a band per stripe keeps the colours crisp
        c = (CORAL, SHELLC, AQUA, SHELLC, CORAL, SHELLC, AQUA)[j]
        a.add(grid(lambda u, v, j=j: towel(u, (j + v) / 7), 18, 3, .22), "Weave", c, sharp=70, grad=.03)
    for k in range(17):
        x = -3.9 + 7.8 * k / 16
        a.add(tube([(x, 3.45 + .1 * sin(pi * k / 16), .25), (x + .05, 2.75, .15)], [.11, .07], 5), "Weave", SHELLC, sharp=80, grad=0)      # fringe
    for x, c in ((-3.2, RED), (-1.1, "#8C6BD9"), (1.2, AQUA), (3.3, RED)):                           # clothes pegs
        a.add(box((.34, 1.0, .62), .1), "Plain", c, T((x, 11.0, .45), (0, 0, 4 * (1 if x > 0 else -1))), grad=.1)
    a.add(tube([(3.6, 1.5, 3.2), (4.3, .7, 5.4)], [.2, .17], 8), "Wood", WOODL, sharp=70)             # steering oar
    a.add(tube([(3.0, 2.1, 1.3), (3.6, 1.5, 3.2)], [.2, .2], 8), "Wood", WOODL, sharp=70)
    a.add(box((2.3, 2.0, 2.3), .2, 1.2), "Wood", grain(WOODL, 4), T((-3.2, 2.0, 2.2), (0, 14, 0)))            # packed lunch
    for y in (1.35, 2.65):
        a.add(box((2.46, .42, 2.46), .12), "Wood", WOODD, T((-3.2, y, 2.2), (0, 14, 0)))
    P = [v.co for _, bm, _, _ in a.parts for v in bm.verts]
    xform(a, scl(11 / (max(p.x for p in P) - min(p.x for p in P)), 1, 1))


# ------------------------------------------------------------------ the house
ROOF, ROOFL, STUC, TRIM = "#4C63B5", "#7E9AE6", "#FCE7D0", "#FFFDF6"


def house(a):
    """Front door toward -z, ridge along z."""
    a.ao, a.ao_amt = 4, .34
    wall = poly([(-11.2, .3), (11.2, .3), (11.2, 16), (0, 27.6), (-11.2, 16)], .5)
    def bulge(c):                                                                                # fed well
        k = sin(pi * clamp(c.y / 17))
        return V((c.x * (1 + .07 * k), c.y, (c.z - 10) * (1 + .06 * k)))
    a.add(warp(decal(wall, (12.5, 29), 20, .6, h=.4, tol=.08, cuts=4.4), bulge), "Plain", lambda co, n: mixc("#E9C9AC", STUC, clamp(co.y / 9) * .8 + .25 + .2 * noise.noise(co * .25)), sharp=40, grad=.04)
    for x0, z0, x1, z1 in ((-11.7, -10.4, 11.7, -10.4), (-11.7, 10.4, 11.7, 10.4), (-11.7, -10.4, -11.7, 10.4), (11.7, -10.4, 11.7, 10.4)):      # round stones along the foot
        n = int(math.hypot(x1 - x0, z1 - z0) / 3.0)
        for k in range(n):
            u = (k + .5) / n
            x, z = x0 + (x1 - x0) * u, z0 + (z1 - z0) * u
            if abs(x) < 3.4 and z < 0:
                continue
            a.add(orb(6, 4), "Rock", ("#A79EB2", "#BDB4C4", "#968DA4")[k % 3], T((x, .75, z)) @ scl(1.62, .98, 1.5), sharp=80)
    Y = lambda v: 29.4 - 19.4 * v + 4.6 * v * v                                                     # ridge to eave, kicked up at the end
    X = 16.2
    for s in (-1, 1):
        under = grid((lambda u, v, s=s: V((s * X * .985 * (v if s > 0 else 1 - v), Y(v if s > 0 else 1 - v) - .5, -12.3 + 24.6 * u))), 2, 8, 1.1)
        a.add(under, "Wood", "#E9D3BC", sharp=50, grad=0)
        R = 6
        for j in range(R, 0, -1):                                                                   # fat shingles, laid from the eave up
            v0, v1 = (j - 1.25) / R, j / R + .012
            n = 8
            def tiles(u, v, j=j, s=s, v0=v0, v1=v1):
                uu = u if s > 0 else 1 - u
                p = (uu * n + .5 * (j % 2)) % 1
                hang = .035 * (1 - abs(2 * p - 1) ** 2.5) - .02
                w = max(0, v0) + (v1 + hang - max(0, v0)) * v
                return V((s * X * w, Y(w) + .28 + .62 * v ** 1.5 + .1 * sin(uu * 7 + j), -12.7 + 25.4 * uu))
            a.add(grid(tiles, n * 3, 1, .62), "Plain", lambda co, nn, j=j: mixc(ROOF, ROOFL, .35 + .25 * noise.noise(V((j * 3.1, round(co.z / 2.8), 0))) + .35 * nn.y - .2), sharp=55, grad=.06)
    a.add(tube([(0, 30.25, -12.9), (0, 29.8, 0), (0, 30.25, 12.9)], .95, 12), "Plain", ROOFL, sharp=80, grad=.1)
    for z in (-12.75, 12.75):                                                                       # barge boards
        for s in (-1, 1):
            a.add(tube([(s * X * v, Y(v) - .25, z) for v in [k / 7 for k in range(8)]], .66, 6), "Plain", TRIM, sharp=70, grad=.04)
        a.add(orb(16, 9), "Plain", CORAL, T((0, 29.5, z * 1.02)) @ scl(1.2, 1.2, .9), sharp=80)
    def wallz(x, y):                                                                              # front wall at that spot
        return -10 * (1 + .06 * sin(pi * clamp(y / 17)))
    # the attic window: somebody is up
    for F, z in ((FRONT, wallz(0, 21)), (T(), -wallz(0, 21))):
        m = T((0, 21.0, z)) @ F
        a.add(decal(circ(0, 0, 2.5), 2.8, .25, .03, tol=.06, round_=1), "Glow", "#FFE3B8", m, glow=True)
        a.add(decal(U(cut(circ(0, 0, 3.3), circ(0, 0, 2.35)), rbox(0, 0, .42, 5, .05), rbox(0, 0, 5, .42, .05)), 3.6, .85, .22, h=.24, tol=.11, round_=1), "Plain", TRIM, m, sharp=50, grad=.04)
        a.add(box((5.4, .7, 1.6), .25), "Plain", TRIM, m @ T((0, -3.3, .5)), sharp=45)
    # door
    m = T((0, 1.5, wallz(0, 5) + .15)) @ FRONT
    a.add(decal(arch2(5.4, 9.4), (3.4, 10), .55, .2, tol=.06, h=.2), "Wood", lambda co, n: mixc("#B9201F", "#F2453A", (co.y - 1) / 9), m, sharp=45, grad=0)
    a.add(decal(cut(U(arch2(7.2, 10.3)), arch2(5.2, 9.3)), (4.2, 11), 1.1, .3, tol=.06, h=.2), "Plain", TRIM, m, sharp=45, grad=.04)
    for x, y, w, h in ((-1.15, 2.4, 1.5, 2.9), (1.15, 2.4, 1.5, 2.9), (-1.15, 5.8, 1.5, 2.4), (1.15, 5.8, 1.5, 2.4)):
        a.add(decal(rbox(x, y, w, h, .3), (2.6, 8), .8, .2, tol=.06, h=.16, round_=1), "Wood", "#D52E29", m, sharp=45, grad=0)
    a.add(orb(14, 8), "Bronze", "#E8E2EC", m @ T((1.9, 4.2, .95)) @ scl(.34, .34, .34), sharp=80)
    for k, (w, d, h) in enumerate(((8.6, 4.6, .8), (7.2, 3.0, 1.55))):
        a.add(box((w, h, d), .25), "Rock", "#CFC6D2", T((0, h / 2, -10.6 - d / 2 + .4)), sharp=45)
    a.add(box((4.2, .14, 1.9), .05), "Weave", "#4FA86A", T((0, 1.62, -12.3)), grad=0)                  # doormat
    # windows with shutters and flower boxes
    for s in (-1, 1):
        for F, sg in ((FRONT, -1), (T(), 1)):
            x, y = s * 7.0, 9.2
            m = T((x, y, sg * -wallz(x, y))) @ F
            a.add(plank((3.6, 4.6, .6), .05), "Plain", lambda co, n: mixc("#2E5C86", "#9BDDF2", (co.y - 6.8) / 4.6), m, grad=0, glow=True)
            a.add(decal(U(cut(rbox(0, 0, 4.6, 5.6, .7), rbox(0, 0, 3.3, 4.3, .35)), rbox(0, 0, .36, 5, .05), rbox(0, .2, 4, .36, .05)), 3.4, .8, .2, tol=.09, h=.15, round_=1), "Plain", TRIM, m, sharp=45, grad=.04)
            for t in (-1, 1):
                a.add(plank((1.3, 5.2, .5), .2), "Wood", "#2FA39B", m @ T((t * 2.98, 0, .45), (0, 0, (-3 if s > 0 and t > 0 and sg < 0 else 0))), sharp=45)
            a.add(plank((4.8, 1.0, 1.5), .25), "Wood", WOODL, m @ T((0, -3.2, 1.0)), sharp=45)
            for k in range(3):
                a.add(orb(6, 4), "Plain", ("#FF6FA0", WHITE, "#FF8A5C")[k], m @ T((-1.45 + 1.45 * k, -2.0 + .16 * (k % 2), 1.15)) @ scl(.58, .46, .5), sharp=80)
            a.add(plank((4.5, .9, 1.2), .35), "Leaf", "#58B04A", m @ T((0, -2.6, 1.0)), sharp=45)
    for s in (-1, 1):                                                                              # one round window in each side
        m = T((s * 11.95, 9.4, 0), (0, 90 * s, 0))
        a.add(decal(circ(0, 0, 2.1), 2.4, .3, .05, tol=.08, round_=1), "Plain", lambda co, n: mixc("#2E5C86", "#9BDDF2", (co.y - 7.2) / 4.6), m, grad=0, glow=True)
        a.add(decal(U(cut(circ(0, 0, 2.8), circ(0, 0, 2.0)), rbox(0, 0, .36, 4.2, .05), rbox(0, 0, 4.2, .36, .05)), 3, .7, .2, h=.16, tol=.08, round_=1), "Plain", TRIM, m, sharp=45, grad=.04)
    # the chimney, built on a Friday
    bricks = lambda co, n: mixc("#A9452F", "#E07A55", .5 + .6 * noise.noise(co * .9))
    for (x, y, w, h, r) in ((8.2, 22.4, 4.4, 6.4, 3), (8.5, 27.6, 4.0, 4.6, -5), (8.0, 31.6, 4.2, 4.0, 6)):
        a.add(plank((w, h, w * .95), .45), "Rock", bricks, T((x, y, 4.2), (0, r * 1.5, r)), sharp=40)
    a.add(box((5.4, 1.2, 5.2), .4), "Rock", "#CFC6D2", T((7.75, 33.7, 4.2), (0, 8, 5)), sharp=40)
    a.add(lathe([(0, 0), (1.35, 0), (1.5, .3), (1.2, 1.9), (1.35, 2.2), (1.0, 2.3), (.85, 1.8), (0, 1.8)], 18), "Rock", "#D9694A", T((7.65, 34.0, 4.2), (0, 0, 5)), sharp=50)
    # garden
    def fence(p0, p1, n):
        p0, p1 = V(p0), V(p1)
        yaw = math.degrees(math.atan2(-(p1 - p0).z, (p1 - p0).x))
        for k in range(n):
            p = p0.lerp(p1, (k + .5) / n)
            h = 4.1 + .25 * sin(k * 2.3)
            a.add(decal(U(rbox(0, h * .42, 1.25, h * .84, .12), poly([(-.5, h * .8), (.5, h * .8), (0, h * .97)], .07)), (.9, 4.8), .5, .14, h=.12, tol=.03, round_=1), "Wood", TRIM, T(p, (0, yaw, 3.5 * sin(k * 5.1))) @ T((0, 0, -.25)), sharp=45, grad=.12)
        for y in (1.3, 2.9):
            a.add(plank(((p1 - p0).length, .5, .34), .1), "Wood", "#EFE3D6", T((p0 + p1) / 2 + V((0, y, 0)), (0, yaw, 0)) @ T((0, 0, .36)), grad=0)
    fence((-17.9, 0, -14.4), (-6.2, 0, -14.4), 7)
    fence((6.2, 0, -14.4), (17.9, 0, -14.4), 7)
    fence((-17.6, 0, -2.6), (-17.6, 0, -14.0), 6)
    fence((17.6, 0, -14.0), (17.6, 0, -2.6), 6)
    B_ = [ell(p, r, sub=2) for p, r in (((-14.2, 1.5, -5.4), 2.4), ((-14.6, 1.3, -1.6), 2.0), ((-13.8, 2.7, -3.6), 1.9), ((14.2, 1.6, 6.4), 2.6), ((14.5, 1.2, 10.2), 1.9), ((14.0, 2.9, 8.4), 1.8), ((-13.6, 1.4, 11.8), 2.3), ((14.0, 1.3, -6.5), 1.8))]
    a.add(warp(melt(B_, .34, 2, 420), lambda c: V((c.x, max(0, c.y), c.z))), "Leaf", lambda co, n: mixc("#3C8A3E", "#A5DC58", .4 + .5 * n.y + .25 * noise.noise(co * .7)), sharp=75, grad=0)
    P = [v.co for _, bm, _, _ in a.parts for v in bm.verts]
    xform(a, scl(1, 36 / max(p.y for p in P), 1))


# ------------------------------------------------------------------ the last place on the map
SKIN_R = curve((0, 16.6), (3, 15.0), (9, 12.2), (16, 12.9), (26, 15.9), (36, 17.4), (44, 17.2), (52, 16.4))      # the peel that is still on
FRUIT_R = curve((24, 13.4), (42, 14.0), (56, 13.5), (68, 11.9), (76, 10.0), (82, 8.2), (88, 5.6), (91, 2.5))
LEAN = lambda y: 5.2 * max(0, (y - 34) / 50) ** 2 - 1.6 * sin(pi * min(1, y / 50))                 # bananas are not straight


def five(q):
    """Soft five-sided section, ridges at 0, 72, 144 ... degrees from the front."""
    return 1.02 * (.45 + .55 * .87 / cos((q % rad(72)) - rad(36)))


def tower_pt(q, r, y):
    """q = angle from the front (-z) toward +x."""
    return V((LEAN(y) + r * sin(q), y, -r * cos(q)))


STONEA, STONEB = "#A59BB2", "#6C6382"
castle = lambda co, n: mixc(STONEB, STONEA, .62 + .25 * n.y + .5 * noise.noise(co * .3) + .12 * noise.noise(co * 1.5))


def bigpeel(a):
    """Foot = the stem. Skin up to y 50, five strips folded over as roofs, fruit to y 88, crown to y 96. Door floor and bridge deck at y 2.5."""
    a.ao, a.ao_amt = 12, .45
    N = 60
    Q = [2 * pi * k / N for k in range(N)]
    near = lambda q: min(q % rad(72), rad(72) - q % rad(72))                                       # to the nearest split
    rim = lambda q: 31 + 11 * min(1, near(q) / rad(24)) ** .8
    rows = [[tower_pt(q, SKIN_R(y) * five(q), y) for q in Q] for y in (0, 1.2, 3, 5.5, 8.5, 12, 16, 20, 24, 28)]
    rows += [[tower_pt(q, SKIN_R(y) * five(q), y) for q in Q for y in [28 + (rim(q) - 28) * u]] for u in (.35, .7, .93, 1)]
    rows += [[tower_pt(q, (SKIN_R(y) - 1.6) * five(q), y) for q in Q for y in [rim(q) - .1]], [tower_pt(q, 13.2 * five(q), 27) for q in Q]]
    def skin(co, n):
        q = math.atan2(co.x - LEAN(co.y), -co.z)
        r = math.hypot(co.x - LEAN(co.y), co.z)
        if co.y > 26.5 and r < (SKIN_R(co.y) - .8) * five(q):
            return rgb(PEEL_IN)
        wav = co.y + 1.6 * sin(5 * q + 1) + .9 * sin(13 * q)
        c = mixc(BANLO, BAN, .35 + .65 * min(1, near(q) / rad(20)) + .1 * noise.noise(co * .12))
        c = c + (rgb("#A9B93A") - c) * .75 * clamp((21 - wav) / 8)                                  # green neck, then brown foot
        return c + (mixc("#4A2C18", "#8A5A2C", co.y / 11) - c) * clamp((12.5 - wav) / 4)
    a.add(loft(rows), "Plain", skin, sharp=60, grad=.04)
    ys = [26 + 62 * (k / 24) for k in range(25)]
    frows = [[tower_pt(q, FRUIT_R(y) * (.5 + .5 * five(q + rad(36))) * (1 - .035 * max(0, cos(10 * q)) ** 4), y) for q in [2 * pi * k / 50 for k in range(50)]] for y in ys]
    a.add(loft(frows + [[tower_pt(q, 2.6, 90.5) for q in [2 * pi * k / 50 for k in range(50)]]]), "Plain", lambda co, n: mixc("#E9C98A", "#FFF6DC", .62 - .18 * cos(10 * math.atan2(co.x - LEAN(co.y), -co.z)) + (co.y - 50) / 80 + .15 * noise.noise(co * .5)), sharp=75, grad=0)

    # ---- five strips of peel, folded over: cream on top, yellow underneath
    for k in range(5):
        az = rad(36 + 72 * k)
        f = (0, 2.2, -1.4, 1.0, -1.8)[k]
        d, side = V((sin(az), 0, -cos(az))), V((cos(az), 0, sin(az)))
        x0 = V((LEAN(40), 0, 0))
        n = 22
        P = spline([x0 + d * r + V((0, y, 0)) for r, y in ((14.6, 30), (16.3, 39), (19.6, 47.5 + f), (26.2, 50 + f), (31.0, 43 + f), (33.0, 33 + f), (32.2, 23.5 + f), (34.2, 18.5 + f))], n)
        W = [p.x for p in spline([(w, 0, 0) for w in (10.0, 9.9, 9.4, 8.6, 7.6, 6.2, 3.9, .9)], n)]
        bow = [p.x for p in spline([(w, 0, 0) for w in (1, 1, .55, .1, -.35, -.6, -.7, -.5)], n)]
        S = [-1, -.8, -.55, -.28, 0, .28, .55, .8, 1]
        rings, frame = [], []
        for i in range(n):
            t = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized()
            frame.append(side.cross(t).normalized())                                                # the yellow side
        if frame[0].dot(d) < 0:
            frame = [-v for v in frame]
        for i in range(n):
            c = W[i] ** 2 / 34 * bow[i]
            arc = lambda s: P[i] + side * (W[i] * s) - frame[i] * (c * s * s)
            rings.append([arc(s) for s in S] + [arc(s * .985) - frame[i] * (1.35 * (1 - .35 * i / n) * (1 - .25 * s * s)) for s in S[::-1]])
        def col(co, nn, P=P, frame=frame, side=side):
            i = min(range(n), key=lambda i: (P[i] - co).length_squared)
            s = (co - P[i]).dot(side) / max(W[i], .5)
            tip = clamp((i - 17.6) / 2.6)
            if nn.dot(frame[i]) > .1:
                c = mixc(BAN, BANLO, .15 + .7 * abs(s) ** 3)
                return c + (rgb("#4A2C18") - c) * tip
            c = mixc(PEEL_IN, "#EBCB86", .6 * max(0, sin(s * 11 + .4 * sin(i * .7))) ** 3 + .35 * abs(s) ** 6)
            return c + (rgb("#A8703A") - c) * tip * .8
        a.add(loft(rings), "Plain", col, sharp=50, grad=0)

    # ---- things set into the round walls: emblem space, u right, v = height
    def on(R, q0, sec):
        def f(c):
            q = q0 - c.x / R(c.y)
            return tower_pt(q, R(c.y) * sec(q) + c.z, c.y)
        return f
    FS, SS = (lambda q: .5 + .5 * five(q + rad(36))), five
    def window(u, v, w, h, rot, R, q0, sec, glow="#FF6A3C"):
        o = at(arch2(w, h), u, v, 1, rot)
        big = at(arch2(w * 1.5, h + w * .28), u, v - w * .12, 1, rot)
        box_ = lambda g: lambda x, y: g(x, y + v)                                                  # decal searches round the origin
        for g, dep, z, mat, c, gl in ((box_(o), 1.0, -.75, "Glow", glow, True), (box_(cut(big, o)), 2.3, -.9, "Rock", castle, False)):
            bm = warp(decal(g, (abs(u) + w * 2, h * 1.7), dep, .3 if not gl else .02, h=w / 16, tol=w / 50, cuts=2.2, round_=1), lambda c: V((c.x, c.y + v, c.z + z)))
            a.add(warp(bm, on(R, q0, sec)), mat, c, sharp=50, grad=.06, glow=gl)
    for s in (-1, 1):                                                                              # two windows that happen to look angry
        window(s * 5.4, 60.5, 4.2, 6.6, s * 24, FRUIT_R, 0, FS)
        brow = at(rbox(0, 0, 8.6, 1.9, .6), s * 5.2, 0, 1, s * 22)
        a.add(warp(warp(decal(brow, (10, 4), 2.6, .5, h=.2, tol=.05, cuts=2.0), lambda c: V((c.x, c.y + 69.2, c.z - .6))), on(FRUIT_R, 0, FS)), "Rock", castle, sharp=45)
    for q0, v, w, h, R, sec in ((rad(128), 56, 3.4, 6, FRUIT_R, FS), (rad(215), 66, 3.2, 5.6, FRUIT_R, FS), (rad(-100), 63, 3.2, 5.6, FRUIT_R, FS), (rad(180), 19, 3.8, 7, SKIN_R, SS), (rad(-70), 20, 3.4, 6.4, SKIN_R, SS), (rad(74), 17, 3.4, 6.4, SKIN_R, SS)):
        window(0, v, w, h, 0, R, q0, sec, "#FFB27A")
    # the balcony is the jaw: a row of square teeth
    M = T((LEAN(52), 0, 0))
    half = [rad(-62 + 124 * k / 20) for k in range(21)]
    prof = ((12.0, 46.5), (14.5, 48.2), (18.0, 50.4), (18.4, 51.4), (18.4, 52.6), (17.9, 53.0), (12.0, 53.0))
    a.add(loft([[V((r * sin(q), y, -r * cos(q))) for r, y in prof] for q in half]), "Rock", castle, M, sharp=40)
    for k in range(8):
        q = rad(-54 + 108 * k / 7)
        a.add(box((2.7, 3.5 + .5 * (k % 2), 1.5), .4, 1.6), "Rock", "#D8CEDA", M @ T(r=(0, -math.degrees(q), 0)) @ T((0, 54.4 + .2 * (k % 2), -17.5)), sharp=45, grad=.15)
    o = arch2(6.4, 7.6)
    a.add(warp(warp(decal(o, (5, 9), 1.0, .05, h=.3, tol=.06, cuts=2, round_=1), lambda c: V((c.x, c.y + 51.6, c.z - .75))), on(FRUIT_R, 0, FS)), "Rock", "#2A2136", glow=True)

    # ---- the crown, a size too small and worn at an angle
    C = T(tower_pt(0, 0, 82.4) , (0, 0, -7))
    K = 80
    H = lambda t: 4.3 + 6.6 * max(0, 1 - abs((t / (2 * pi) * 8) % 1 - .5) * 2.5) ** .9
    ring = lambda r, y: [V((r * cos(t), y(t), r * sin(t))) for t in [2 * pi * k / K for k in range(K)]]
    a.add(loft([ring(9.2, lambda t: 0), ring(9.7, lambda t: .5), ring(9.5, lambda t: 2.0), ring(10.4, H), ring(8.9, lambda t: H(t) - .1), ring(8.1, lambda t: 2), ring(7.9, lambda t: 0)], closed=True), "Rock", castle, C, sharp=45)
    for y, r in ((.7, 10.0), (2.9, 10.2)):
        a.add(tube([V((r * cos(t), y, r * sin(t))) for t in [2 * pi * k / 48 for k in range(48)]], .55, 8, closed=True), "Rock", "#8A7FA0", C, sharp=80)
    for k in range(8):
        t = 2 * pi * (k + .5) / 8
        a.add(orb(12, 8), "Rock", "#D8CEDA", C @ T((9.8 * cos(t), 11.1, 9.8 * sin(t))) @ scl(1.1, 1.1, 1.1), sharp=80)
        t = 2 * pi * k / 8
        a.add(orb(8, 6), "Plain", ("#E5352C", "#8C4BE0")[k % 2], C @ T((10.1 * cos(t), 1.8, 10.1 * sin(t)), (0, -math.degrees(t), 0)) @ scl(.5, .95, .95), sharp=20, grad=.1)

    # ---- the foot: rocks, door, bridge
    a.add(warp(lathe([(0, 0), (20.5, 0), (20.8, .8), (20.2, 2.0), (19.2, 2.5), (14, 2.5), (0, 2.5)], 44), lambda c: V((c.x * (1 + .06 * noise.noise(c * .16)), c.y, c.z * (1 + .06 * noise.noise(c * .16 + V((5, 0, 0))))))), "Rock", castle, sharp=40)
    for x, z, w, h in ((-17.5, -8, 8, 9), (18.2, -6, 7, 7), (-16, 11, 9, 7), (14.5, 14, 8, 10), (0, 19, 10, 6), (22, 5, 6, 5), (-22, 2, 6, 5)):
        a.add(rock((w, h, w * .9), int(w * h + x), 2, .22, .3), "Rock", castle, T((x, h * .3, z)), sharp=32)
    D = T((LEAN(8), 2.5, -11.2))
    door = arch2(9, 13)
    a.add(decal(door, (6, 14), 1.2, .1, h=.3, tol=.06, round_=1), "Rock", lambda co, n: mixc("#3A2A4A", "#120C18", (co.y - 2) / 9), D @ T((0, 0, -3.4)) @ FRONT, glow=True)
    a.add(decal(cut(U(arch2(13.4, 15.6), rbox(0, 1.1, 15, 2.2, .3)), door), (8.5, 17), 7.4, .6, h=.3, tol=.06, cuts=2.6), "Rock", castle, D @ FRONT, sharp=42)
    for k in range(5):                                                                              # portcullis, drawn up just enough
        x = -3.4 + 1.7 * k
        y1 = 12.6 - (abs(x) / 4.5) ** 3 * 3
        a.add(tube([(x, y1, -5.6), (x, 8.0, -5.6), (x, 7.6, -5.6), (x, 6.2 - .5 * (k % 2), -5.6)], [.42, .42, .6, .05], 8), "Bronze", "#4B4358", D, sharp=45, grad=0)
    a.add(box((8.6, .7, .6), .15), "Bronze", "#4B4358", D @ T((0, 9.6, -5.6)), sharp=45, grad=0)
    for k in range(7):                                                                              # voussoirs, big and uneven
        t = rad(-78 + 26 * k)
        a.add(box((2.5, 2.9 + .5 * (k % 2), 1.4), .4), "Rock", ("#B9AFC6", "#94899F")[k % 2], D @ T((5.7 * sin(t), 8.5 + 5.7 * cos(t), -7.4), (0, 0, -math.degrees(t))), sharp=45, grad=.1)
    for s in (-1, 1):                                                                               # lamps
        a.add(tube(spline([(s * 7.0, 8.2, -7.0), (s * 7.6, 8.6, -8.6), (s * 7.6, 7.6, -9.4)], 8), .28, 7), "Bronze", "#4B4358", D, sharp=70)
        a.add(orb(14, 9), "Glow", "#FF8A4C", D @ T((s * 7.6, 6.6, -9.4)) @ scl(.95, 1.1, .95), sharp=80, glow=True)
    z0, z1 = -17.5, -34.0
    def deck(u, z):                                                                                 # underside is half an arch, the end is broken off
        w = (z0 - z) / (z0 - z1)
        low = max(0, 1.1 * sin(pi * clamp(w * 1.1 - .1)) ** .6)
        return low
    ZS = [z0 + (z1 - z0) * k / 9 for k in range(10)]
    jag = (0, .9, -.7, .5, -.3)
    rows = []
    for i, z in enumerate(ZS):
        zz = lambda j: z + (jag[j % 5] * 1.3 if i == 9 else 0)
        rows.append([V((x, y if y > 1 else deck(0, z), zz(j))) for j, (x, y) in enumerate(((-5, .0), (-5, 1.3), (-5, 2.1), (-4.7, 2.5), (-2, 2.5), (2, 2.5), (4.7, 2.5), (5, 2.1), (5, 1.3), (5, .0), (2, .0), (-2, .0)))])
    a.add(loft(rows), "Rock", castle, M @ T((-LEAN(52) + LEAN(8) * .5, 0, 0)), sharp=40)
    for s in (-1, 1):
        for k in range(5 if s < 0 else 4):
            a.add(box((1.5, 2.6 + .5 * (k % 2), 2.6), .4), "Rock", castle, T((LEAN(8) * .5 + s * 4.5, 3.6, -20.2 - 3.1 * k), (0, 4 * sin(k * 2 + s), 3 * sin(k * 3))), sharp=42, grad=.12)
    P = [v.co for _, bm, _, _ in a.parts for v in bm.verts]
    lo, hi = min(p.x for p in P), max(p.x for p in P)
    xform(a, scl(70 / (hi - lo), 96 / max(p.y for p in P), 70 / (hi - lo)) @ T((-(lo + hi) / 2, 0, 0)))


B = {"P7_Stone": stonepath, "P7_Node": node, "P7_Flag": flag, "P7_Gate": gate, "P7_GateTeeth": gateteeth, "P7_Shop": stall, "P7_Raft": raft, "P7_House": house, "P7_BigPeel": bigpeel, "P7_Star": star}

if __name__ == "__main__":
    kit.sheet, kit.Asset = sheet, Toy
    pack("W7_Map", B, cols=4)

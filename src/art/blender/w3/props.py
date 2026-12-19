"""W4_Props: second pass on the Giant Room and the Canopy, plus the things every world shares (the banana itself, crate, gift).
A_* = the toy theatre (2D stage), the doll's house, the mouse's flat; F_* = fungi and vines; G4_* = shared."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from peel import ell, cap, blend

OAK, OAKL, OAKD = "#D08E4E", "#E8B273", "#8F5A33"
CREAM, WHITE, TEAL, CORAL, NAVY, MUST, PINK, MINT, LILAC, RED = "#FFF0D2", "#FFFBF2", "#2FC4B2", "#FF6F59", "#2E4C8C", "#FFC63D", "#FFA3BC", "#A7F0CF", "#C6A5FF", "#E9364B"
CARD = "#D9A869"


def ring(r, y, n=36, cx=0, cz=0, rz=None):
    return [(cx + r * math.cos(2 * math.pi * k / n), y, cz + (rz or r) * math.sin(2 * math.pi * k / n)) for k in range(n)]


def sheetpoly(pts, d):
    """Cut-out card: polygon in XY, d thick, front at z = 0 facing -z."""
    bm = bmesh.new()
    f = [bm.verts.new((x, y, 0)) for x, y in pts]
    b = [bm.verts.new((x, y, d)) for x, y in pts]
    bm.faces.new(f)
    bm.faces.new(b[::-1])
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new((f[i], f[j], b[j], b[i]))
    bmesh.ops.triangulate(bm, faces=bm.faces[:2])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return bm


def cutout(a, pts, z, col, edge=None, d=.7, lift=.55):
    """Painted card with a pale outline behind it, the way a paper theatre is printed."""
    c = V((sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts), 0))
    if edge:
        out, n = [], len(pts)
        for i in range(n):
            p, q, r = V((*pts[i - 1], 0)), V((*pts[i], 0)), V((*pts[(i + 1) % n], 0))
            t = (r - p).normalized()
            nn = V((t.y, -t.x, 0))
            if nn.dot(q - c) < 0:
                nn = -nn
            q = q + nn * lift
            out.append((q.x, q.y))
        a.add(sheetpoly(out, d), "Plain", edge, T((0, 0, z + .12)), sharp=20, grad=0, glow=True)
    a.add(sheetpoly(pts, d), "Plain", col, T((0, 0, z)), sharp=20, grad=.06, glow=True)


def bumps(x0, x1, y, r, n, seed=0):
    """Hill / cloud outline: the upper edge of n overlapping domes standing on y."""
    rng = random.Random(seed)
    w = (x1 - x0) / n
    D = [(x0 + (i + .5) * w, w * rng.uniform(.62, .85), r * (1 - abs((i + .5) / n - .5) * 1.1) * rng.uniform(.8, 1.1)) for i in range(n)]
    P = []
    m = n * 9
    for k in range(m + 1):
        x = x0 + (x1 - x0) * k / m
        P.append((x, y + max([h * math.sqrt(max(0, 1 - ((x - c) / q) ** 2)) for c, q, h in D] + [0])))
    return P + [(x1, y - r * .5), (x0, y - r * .5)]


# ---- the toy theatre. Stage opening 84 x 50, its centre = origin, audience at -z, play plane z = -3
def theatre(a):
    a.ground = False
    sky = lambda co, n: rgb("#49B9F2") + (rgb("#FFE0B0") - rgb("#49B9F2")) * max(0, min(1, (16 - co.y) / 38))
    a.add(box((92, 58, 1.2), .2, 4), "Plain", sky, T((0, 0, 8.4)), grad=0, glow=True)
    for k in range(14):     # a sun with no enthusiasm
        t = 2 * math.pi * k / 14
        a.add(sheetpoly([(7.6 * math.cos(t - .16), 7.6 * math.sin(t - .16)), (11.6 * math.cos(t), 11.6 * math.sin(t)), (7.6 * math.cos(t + .16), 7.6 * math.sin(t + .16))], .5), "Plain", MUST, T((20, 15, 7.2)), sharp=20, grad=0)
    a.add(lathe([(0, 0), (7.4, 0), (7.6, .4), (7.4, .8), (0, .8)], 40), "Plain", "#FFD84D", T((20, 15, 7), (-90, 0, 0)), sharp=30, grad=0)
    for s in (-1, 1):
        a.ball((20 + s * 2.6, 16.2, 6.1), (1.5, 1.6, .5), "Plain", WHITE, sub=2, grad=0)
        a.ball((20 + s * 2.6 - .5, 16, 5.7), (.75, .8, .3), "Plain", "#1A1512", sub=2, grad=0)
        a.box((20 + s * 2.6, 17.3, 5.7), (3.3, 1.5, .5), "Plain", "#FFC63D", bev=.2, grad=0)
    a.box((20.4, 12.6, 5.9), (3, .45, .3), "Plain", "#7A4A1E", bev=.1, grad=0)
    cutout(a, bumps(-50, 50, -14, 12, 7, 3), 6, "#8FD6E8", "#E4F8FA")
    cutout(a, bumps(-50, 10, -18, 15, 4, 8), 4.4, "#53C08A", CREAM)
    cutout(a, bumps(2, 50, -19, 11, 4, 5), 3.6, "#2E9E76", CREAM)
    for x, y, h, z in ((-30, -8, 13, 4), (-24, -7, 9, 4), (31, -11, 11, 3.2)):      # palms on the hills
        P = spline([(x, y - 3, z), (x + h * .06, y + h * .5, z), (x + h * .22, y + h, z)], 10)
        a.tube(P, [.75, .5], "Plain", "#A86B3C", sides=8)
        for k in range(6):
            t, e = math.radians(-20 + 44 * k), P[-1]
            a.tube(spline([e, e + V((math.cos(t) * 2.6, 1.2 + math.sin(t), 0)), e + V((math.cos(t) * 5.2, -1 + math.sin(t) * 1.6, 0))], 7), [.2, .7, .05], "Plain", "#2FB46E" if k % 2 else "#57D188", sides=6, flat=.4)
    a.cyl((-12, -9, 5), (-12, 6, 5), 2.5, "Plain", lambda co, n: rgb(RED) if (co.y + 9) % 5 < 2.5 else rgb(WHITE), r2=1.8, seg=18)
    a.cyl((-12, 6, 5), (-12, 9, 5), 1.5, "Glow", "#FFF2B0", seg=14, glow=True)
    a.lathe([(2.6, 0), (2.4, .8), (0, 3)], "Plain", NAVY, p=(-12, 9, 5), seg=18)
    # stage floor, apron with footlights
    a.span((-47, -30, -9), (47, -25, 9), "Wood", OAKD, bev=.6, cuts=12)
    a.span((-52, -36, -11), (52, -30, 10), "Plain", RED, bev=1, cuts=12)
    for i in range(27):
        a.ball((-49.4 + i * 3.8, -33, -11.1), .8, "Glow" if i % 2 else "Plain", "#FFF1B5" if i % 2 else MUST, sub=2, glow=i % 2 == 1)
    for i in range(9):
        a.lathe([(0, 0), (1.5, 0), (1.5, .5), (1, 1.9), (0, 1.9)], "Plain", MUST, p=(-40 + i * 10, -25, -8), r=(30, 0, 0), seg=14)
    # proscenium: fat striped columns, beam, flat roof
    for s in (-1, 1):
        stripe = lambda co, n, s=s: rgb(MUST) if co.y < -26.6 or co.y > 24.4 else (rgb(CREAM) if (math.atan2(co.z + 6, co.x - s * 47) * 1.6 + co.y * .22) % 2 < 1 else rgb(RED))
        a.lathe([(0, -30), (4.6, -30), (4.6, -27.4), (3.4, -26.4)] + [(3.3, -26 + i * 2) for i in range(26)] + [(4.2, 25.4), (4.6, 27.4), (0, 27.4)], "Plain", stripe, p=(s * 47, 0, -6), seg=48, sharp=40)
    a.span((-53, 27, -10), (53, 34, 9), "Plain", RED, bev=1.4, cuts=12)
    a.span((-54, 33.4, -11), (54, 36, 10), "Plain", MUST, bev=.9, cuts=12)                # y = 36: people land here
    for i in range(26):
        a.ball((-50 + i * 4, 30.4, -10.4), .85, "Glow" if i % 2 else "Plain", "#FFF1B5" if i % 2 else CREAM, sub=2, glow=i % 2 == 1)
    for i in range(6):      # swags and tied-back curtains
        x0 = -44 + i * 14.67
        def swag(u, v, x0=x0):
            d = math.sin(math.pi * u)
            return (x0 + 14.67 * u, 27 - v * (2 + 3.2 * d), -7.6 - 1.1 * math.sin(v * 13) * d - .6 * d)
        a.add(grid(swag, 16, 14, .3), "Weave", lambda co, n: rgb("#D9203C") * (.84 + .2 * math.sin(co.y * 3)), sharp=80, grad=0)
        a.ball((x0, 26, -8.6), 1.1, "Plain", MUST, sub=2)
    for s in (-1, 1):
        def drape(u, v, s=s):
            pinch = math.exp(-((v - .58) / .2) ** 2)
            w = 5.2 * (1 - .5 * pinch) + .8 * v
            return (s * (44.5 - w * u), 26 - 51 * v, -7 + 1.0 * math.sin(u * 22) * (1 - .4 * pinch))
        a.add(grid(drape, 44, 30, .3), "Weave", lambda co, n: rgb("#D9203C") * (.84 + .16 * math.sin(co.x * 4)), sharp=80, grad=.15)
        a.add(tube([(s * (42.8 + 2.4 * math.cos(t)), -3.4 + .5 * math.cos(t), -7 + 2.3 * math.sin(t)) for t in [2 * math.pi * k / 20 for k in range(20)]], .55, 8, closed=True), "Plain", MUST)


def stagesign(a):
    """PEEL SHOW board for the roof, 34 wide, stands on y = 0."""
    a.add(box((34, 11, 1.6), 1.6, 6), "Plain", NAVY, T((0, 8, 0)))
    a.add(text("PEEL SHOW", 6.4, .9), "Glow", "#FFE27A", T((0, 7.8, -1), (0, 180, 0)), glow=True, sharp=30)
    for i in range(18):
        for y in (12.9, 3.2):
            a.ball((-15.6 + i * 1.835, y, -.9), .5, "Glow", "#FFF6D2", sub=1, glow=True)
    for s in (-1, 1):
        a.cyl((s * 12, 0, .4), (s * 12, 3, .4), .7, "Plain", MUST, seg=10)


def board(w, h, kind, rope=24):
    """Platform, centre = origin, as deep as the play plane needs."""
    def f(a):
        a.ground = False
        if kind == "dock":
            for i in range(int(w / 2.6)):
                a.box((-w / 2 + 1.3 + i * 2.6, h / 2 - .5, 0), (2.4, 1, 6.4), "Wood", [OAKL, OAK][i % 2], bev=.18, jitter=.06)
            for x in (-w / 2 + 1.4, 0, w / 2 - 1.4):
                for z in (-2.3, 2.3):
                    a.cyl((x, -h / 2 - 2, z), (x, h / 2 + (1.6 if z > 0 else -1), z), .62, "Wood", OAKD, seg=12)
            a.tube(spline([(-w / 2 + 1.4, h / 2 + 1.2, 2.3), (-w / 4, h / 2 + .4, 2.5), (0, h / 2 + 1.2, 2.3), (w / 4, h / 2 + .4, 2.5), (w / 2 - 1.4, h / 2 + 1.2, 2.3)], 24), .2, "Weave", CREAM, sides=6)
        elif kind == "rock":
            bm = rock((w * 1.06, h, 7), 4, 3, .2, 1)
            hi = max(v.co.y for v in bm.verts)
            for v in bm.verts:
                v.co.y = v.co.y * (h / 2) / hi if v.co.y > 0 else v.co.y * 1.2
            a.add(bm, "Plain", lambda co, n: rgb("#6BC25A") if n.y > .6 else rgb("#B98B62") * (.85 + .2 * math.sin(co.y * 1.4)), sharp=30)
            for k in range(5):
                a.ball((-w / 2 + 1.4 + k * w / 5, h / 2 - .1, -2.6), (1.1, .5, .8), "Plain", "#7FD56B", sub=2)
        elif kind == "cloud":
            n = max(3, int(w / 2.7))
            # a paper cloud: puffs along the bottom, a flat top you can stand on, pale outline
            P = [(-w / 2 - .3, h / 2)] + [(x, 2 * (h / 2 - .55) - y2) for x, y2 in bumps(-w / 2 - .3, w / 2 + .3, h / 2 - .5, h * .62, n, int(w * 7))[:-2]] + [(w / 2 + .3, h / 2)]
            for z, g, c in ((-2.2, 0, "#FFFFFF"), (-1.5, .35, "#BFE6FA"), (1.4, 0, "#E6F6FF")):
                a.add(sheetpoly([(x * (1 + g * .05), y2 - (g if y2 < h / 2 - .1 else 0)) for x, y2 in P], .6), "Plain", c, T((0, 0, z)), sharp=20, grad=.1, glow=True)
            a.span((-w / 2, h / 2 - .45, -2.2), (w / 2, h / 2 - .02, 2), "Plain", "#FFFFFF", bev=.15, grad=0)
            for s in (-1, 1):
                a.tube([(s * w * .34, h / 2, 1.6), (s * w * .34, h / 2 + rope, 1.6)], .1, "Plain", "#B98A5A", sides=5, grad=0)
        elif kind == "plank":
            a.box((0, 0, 0), (w, h, 5.4), "Wood", OAKL, bev=.3, cuts=4)
            for x in (-w / 2 + 1, w / 2 - 1):
                a.box((x, 0, 0), (.7, h + .3, 5.8), "Plain", TEAL, bev=.12)
                for z in (-2, 2):
                    a.tube([(x, h / 2, z), (x, h / 2 + 16, z)], .12, "Weave", CARD, sides=5, grad=0)
    return f


def boat(a):
    """Little steamer, deck 14 wide at y = 1.2, centre = origin."""
    a.ground = False
    def hull(u, v):
        k, t = (1 - abs(2 * u - 1) ** 3.2) ** .6, math.pi * v
        return ((-7.6 + 15.2 * u) * (1 - .14 * math.sin(t)), 1.2 - 3.6 * math.sin(t) * (.45 + .55 * k), -3.1 * k * math.cos(t))
    a.add(grid(hull, 24, 12, .3), "Plain", lambda co, n: rgb(RED) if co.y > -.4 else rgb(WHITE) if co.y > -1.2 else rgb(NAVY), sharp=60, grad=0)
    a.span((-7, .6, -2.7), (7, 1.2, 2.7), "Wood", OAKL, bev=.2, cuts=3)
    a.box((3.2, 3.2, 1.6), (4.4, 4, 1.8), "Plain", WHITE, bev=.3)
    for x in (2.2, 4.2):
        a.add(lathe([(0, 0), (.62, 0), (.62, .3), (0, .3)], 16), "Glow", "#BDF0FF", T((x, 3.6, .6), (-90, 0, 0)), glow=True)
    a.cyl((3.2, 5.2, 1.6), (3.2, 8.6, 1.6), .9, "Plain", lambda co, n: rgb(NAVY) if co.y > 7.6 else rgb(MUST), seg=16)
    a.cyl((-5.4, 1.2, 1.4), (-5.4, 7.6, 1.4), .18, "Wood", OAKD, seg=8)
    a.add(sheetpoly([(-5.4, 7.4), (-5.4, 4.9), (-1.8, 6.1)], .2), "Plain", MUST, T((0, 0, 1.3)), sharp=20)


def drum(a):
    """Spring: toy drum 7 wide, skin at y = 1.5, centre = origin."""
    a.ground = False
    a.lathe([(0, -2.6), (3.3, -2.6), (3.5, -2.2), (3.5, 1.1), (3.3, 1.5), (0, 1.5)], "Plain", lambda co, n: rgb(WHITE) if co.y > 1.3 else rgb("#1FA7E0"), seg=36, sharp=40)
    for y in (-2.3, 1.15):
        a.add(tube(ring(3.55, y, 36), .34, 8, closed=True), "Plain", MUST)
    for k in range(10):
        t = 2 * math.pi * k / 10
        u, w = t + math.pi / 10, t + math.pi / 5
        a.tube([(3.6 * math.cos(t), 1, 3.6 * math.sin(t)), (3.6 * math.cos(u), -2.1, 3.6 * math.sin(u)), (3.6 * math.cos(w), 1, 3.6 * math.sin(w))], .13, "Plain", WHITE, sides=5, grad=0)
    a.cyl((0, -2.6, 0), (0, -9, 0), 1, "Wood", OAKD, seg=14)


def moonswing(a):
    """Crescent you can stand on, 8 wide, flat top at y = 1.4."""
    a.ground = False
    P = [(5.2 * math.cos(math.radians(d)), 3.2 + 5.2 * math.sin(math.radians(d))) for d in range(188, 353, 6)]
    a.tube([(x, y - .4, 0) for x, y in P], [.15, 1.6, 2.2, 1.6, .15], "Plain", "#FFE680", sides=14, flat=.9)
    a.box((0, .9, 0), (8, 1, 4.6), "Wood", OAKL, bev=.25)
    for s in (-1, 1):
        a.tube([(s * 3.4, 1.4, 0), (s * 3.4, 25, 0)], .12, "Weave", CARD, sides=5, grad=0)


def waves(col, crest):
    """Row of paper waves 94 wide, crests at y = 0."""
    def f(a):
        a.ground = False
        P = []
        for i in range(12):
            for k in range(8):
                u = k / 8
                P.append((-47 + 94 / 12 * (i + u), -2.4 + 2.4 * math.sin(math.pi * u) ** 1.6 + (.5 if k == 5 else 0)))
        a.add(sheetpoly(P + [(47, -2.4), (47, -8), (-47, -8)], .5), "Plain", lambda co, n: rgb(crest) if co.y > -.9 else rgb(col) * (1 - .04 * max(0, -co.y - 1)), sharp=20, grad=0)
    return f


def shark(a):
    a.ground = False
    a.add(sheetpoly([(-3.4, -3), (-2.6, 0), (-1, 2.4), (1.4, 4), (1, 1.4), (2.2, -3)], .6), "Plain", "#5E6E8C", sharp=20)


def cardtube(a):
    """Upright cardboard tube, mouth r 4.8 at y = 12, ribbon round it."""
    a.lathe([(5.4, 0), (5.4, 12), (4.8, 12), (4.8, 1), (0, 1)], "Plain", lambda co, n: rgb(CARD) if math.hypot(co.x, co.z) > 5 else rgb("#6B4A2A"), seg=36, sharp=40)
    for y, c in ((11.3, RED), (9.6, WHITE), (2, TEAL)):
        a.lathe([(5.3, 0), (5.75, .1), (5.75, 1.2), (5.3, 1.3)], "Plain", c, p=(0, y - .6, 0), seg=36, sharp=40)
    for k in range(5):
        t = 2 * math.pi * k / 5
        a.add(sheetpoly([(-.9, 0), (.9, 0), (.9, 2.2), (1.9, 2.2), (0, 4.4), (-1.9, 2.2), (-.9, 2.2)], .2), "Plain", MUST, T((5.5 * math.cos(t), 8.4, 5.5 * math.sin(t)), (0, 270 - math.degrees(t), 180)), sharp=20, grad=0)


def elbow(a):
    """Cardboard elbow on stage: comes in from +x, mouth upward at the origin (r 2.4)."""
    a.ground = False
    a.tube(spline([(13, -3.6, 0), (6, -3.6, 0), (2.6, -3.4, 0), (.8, -2.6, 0), (0, -1.2, 0), (0, 1, 0)], 24), 2.3, "Plain", CARD, sides=20, sharp=60)
    a.add(tube(ring(2.5, 1, 26), .45, 8, closed=True), "Plain", RED)
    a.add(lathe([(0, 1.85), (2.1, 1.85), (2.1, 1.6), (0, 1.6)], 24), "Plain", "#3C2916", grad=0)


def stagechimney(a):
    """Exit: funnel at the origin opening down, pipe straight up 14, into the roof."""
    a.ground = False
    a.lathe([(3.4, 0), (3.6, .3), (2.5, 3), (2.5, 14), (2.2, 14), (2.2, 3), (3.1, .2)], "Plain", lambda co, n: rgb(TEAL) if math.hypot(co.x, co.z) > 2.4 else rgb("#16403C"), seg=28, sharp=50)
    a.add(tube(ring(3.5, .2, 28), .5, 8, closed=True), "Plain", MUST)
    for y in (6, 10):
        a.lathe([(2.4, 0), (3, .1), (3, 1), (2.4, 1.1)], "Plain", MUST, p=(0, y, 0), seg=28)


def roofpipe(a):
    """Fat upright pipe on the theatre roof: mouth r 4.8 at y = 9."""
    a.lathe([(6.4, 0), (5.6, .8), (5.4, 5.6), (6.6, 5.9), (6.8, 6.4), (6.8, 8.6), (6.4, 9), (4.9, 9), (4.8, 8.4), (4.8, .5), (0, .5)], "Plain", lambda co, n: rgb("#12403B") if math.hypot(co.x, co.z) < 4.95 and co.y < 8.9 else rgb(MINT) if co.y > 5.7 else rgb(TEAL), seg=40, sharp=35)
    a.add(tube(ring(5.6, 1.4, 40), .4, 8, closed=True), "Plain", MUST)


# ---- the doll's house (same floors, stairs and solid furniture as before: see GiantRoom W.solid)
def house(a):
    a.ao, a.ao_amt = 5, .22
    SID, SID2, TRIM, ROOF, ROOF2 = "#FF9DBB", "#FFB4CB", WHITE, "#2FB9C9", "#57D3DC"
    a.span((-49, 0, -22), (49, 2.8, 23), "Plain", "#7BCB6B", bev=1, cuts=10)
    a.span((-46, 2.6, -20), (46, 4, 20), "Wood", OAKL, bev=.3, cuts=10)
    for s in (-1, 1):
        for i in range(21):                 # lap siding
            a.add(box((1.2, 4.6, 38), .18), "Plain", SID if i % 2 else SID2, T((s * 45.2, 6 + i * 3.95, 0), (0, 0, s * 5)), grad=.16)
        a.span((s * 44.1, 4, -19), (s * 44.6, 86, 19), "Plain", CREAM, bev=.05, cuts=12)
        for z in (-19.4, 19.4):
            a.span((s * 45.2 - 1.4, 3, z - 1), (s * 45.2 + 1.4, 88, z + 1), "Plain", TRIM, bev=.3, cuts=14)
        for y in (18, 46, 73):              # side windows: shutters, box of geraniums
            a.box((s * 46.4, y, 0), (.8, 13, 10), "Glow", "#FFF0B8", bev=.2, glow=True)
            for dy, dz, h, w in ((6.8, 0, 1.2, 12.4), (-6.8, 0, 1.6, 13), (0, 5.4, 14, 1.2), (0, -5.4, 14, 1.2), (0, 0, 13, .7), (0, 0, .7, 10)):
                a.box((s * 46.8, y + dy, dz), (1.3, h, w), "Plain", TRIM, bev=.25)
            for dz in (-8.6, 8.6):
                a.box((s * 46.7, y, dz), (1, 13.4, 4.6), "Plain", TEAL, bev=.3)
            a.box((s * 48, y - 8.6, 0), (3.2, 2.6, 13), "Plain", TRIM, bev=.4)
            for k in range(6):
                a.ball((s * 48.2, y - 6.6 + (k % 2) * .5, -5 + k * 2), 1.5, "Plain", [RED, PINK, "#57B85A"][k % 3], sub=2)
    a.span((-44, 4, -19.6), (44, 86, -18.6), "Plain", CREAM, bev=.1, cuts=10)
    def paper(x0, x1, y0, y1, base_, stripe, kind):
        a.span((x0, y0, -18.5), (x1, y1, -17.6), "Plain", base_, bev=.05, cuts=10, grad=0)
        if kind == "stripe":
            for i in range(int((x1 - x0) / 4)):
                a.span((x0 + 1 + i * 4, y0, -17.7), (x0 + 2.6 + i * 4, y1, -17.3), "Plain", stripe, bev=.05, grad=0)
        elif kind == "tile":
            for i in range(int((x1 - x0) / 3.4)):
                for j in range(int((y1 - y0) / 3.4 * .55)):
                    a.span((x0 + .3 + i * 3.4, y0 + .2 + j * 3.4, -17.7), (x0 + 3.3 + i * 3.4, y0 + 3.2 + j * 3.4, -17.2), "Plain", stripe if (i + j) % 2 else WHITE, bev=.12, grad=0)
        else:
            for i in range(int((x1 - x0) / 5)):
                for j in range(int((y1 - y0) / 6)):
                    a.ball((x0 + 3 + i * 5 + (j % 2) * 2.5, y0 + 4 + j * 6, -17.5), (.95, .95, .25), "Plain", stripe, sub=2, grad=0)
        a.span((x0, y0, -17.6), (x1, y0 + 1.6, -16.8), "Plain", TRIM, bev=.15, grad=0)
    paper(-44, -2, 4, 30, "#BFEBC8", "#95D9A6", "stripe")
    paper(0, 44, 4, 30, "#FFE9A8", "#FFB84D", "tile")
    paper(-44, 4, 32, 58, "#D9C6FF", "#FFF2C2", "dot")
    paper(4, 44, 32, 58, "#BDEBF7", "#4FC3E8", "tile")
    paper(-44, 44, 60, 86, "#FFD3C2", "#FF8F74", "stripe")
    for y, gap in ((32, (20, 44)), (60, (-44, -20))):
        x0, x1 = (-44, gap[0]) if gap[0] > 0 else (gap[1], 44)
        a.span((x0, y - 2, -17), (x1, y, 19), "Wood", OAK, bev=.3, cuts=10)
        a.span((gap[0], y - 2, -3), (gap[1], y, 19), "Wood", OAK, bev=.3, cuts=10)
        for k in range(23):                 # gingerbread under every floor
            a.add(lathe([(0, 0), (1.9, 0), (1.9, .8), (0, .8)], 14), "Plain", TRIM, T((-44 + k * 4, y - 2.2, 19.6), (-90, 0, 0)), sharp=30, grad=0)
        a.span((-46, y - 2.2, 18.6), (46, y + .05, 20.2), "Plain", TRIM, bev=.3, cuts=12)
    a.span((-44, 86, -19), (44, 88, 19), "Wood", OAK, bev=.3, cuts=12)
    for y0, y1, x in ((4, 30, -2), (32, 58, 4)):
        a.span((x - 1, y0, -17), (x + 1, y1, 2), "Plain", CREAM, bev=.2, cuts=10)
        a.span((x - 1.3, y0, 1), (x + 1.3, y1, 2.6), "Plain", TRIM, bev=.2)
    for i in range(7):
        for x0, y, s in ((19.5 + i * 3.4, 4, 1), (-19.5 - i * 3.4, 32, -1)):
            h = 4 * (i + 1) - .2 if i < 6 else 27.8
            a.span((x0, y, -15), (x0 + s * 3.5, y + h, -4), "Plain", TRIM, bev=.2)
            a.span((x0 - .2 * s, y + h - .6, -12.6), (x0 + s * 3.6, y + h + .06, -6.4), "Weave", RED, bev=.1, grad=0)
    for s in (-1, 1):       # roof: scalloped shingles, bargeboards
        for r in range(9):
            for k in range(12):
                z = -22 + k * 4 + (r % 2) * 2
                if z < 24:
                    a.add(lathe([(0, 0), (2.25, 0), (2.25, .55), (0, .7)], 12), "Plain", ROOF if (r + k) % 3 else ROOF2, T((s * (54 - r * 5.9), 85 + r * 3.2, z), (0, 0, -s * 28.3), (1.75, 1, 1)), sharp=30, grad=.1)
        a.add(box((62, 1.6, 47), .4, 10), "Plain", ROOF, T((s * 28, 97.2, 0), (0, 0, -s * 28.3)))
        for z in (-23.6, 23.6):
            a.add(box((63, 3.4, 1.2), .4, 10), "Plain", TRIM, T((s * 28, 97.4, z), (0, 0, -s * 28.3)))
            for k in range(11):
                t = k / 10.5
                a.ball((s * (54 - 53 * t), 82.4 + 28.6 * t, z), 1.25, "Plain", PINK, sub=2)
    a.add(sheetpoly([(-44, 88), (44, 88), (0, 111)], 1), "Plain", SID2, T((0, 0, 18)), sharp=20)
    a.add(lathe([(0, 0), (6, 0), (6, .6), (0, .6)], 28), "Glow", "#FFF0B8", T((0, 97, 19.2), (90, 0, 0)), glow=True)
    a.add(tube([(6.4 * math.cos(t), 97 + 6.4 * math.sin(t), 19.6) for t in [2 * math.pi * k / 30 for k in range(30)]], .9, 8, closed=True), "Plain", TRIM)
    for sx, sy in ((1, 12), (12, 1)):
        a.box((0, 97, 19.7), (sx, sy, .7), "Plain", TRIM, bev=.2)
    a.cyl((0, 111.6, -24), (0, 111.6, 24), 1.3, "Plain", MUST, seg=12)
    for k in range(9):
        a.lathe([(0, 0), (1, 0), (.4, 1.2), (.9, 2), (0, 3.4)], "Plain", MUST, p=(0, 112.4, -22 + k * 5.5), seg=10)
    a.span((26.5, 89, -3.5), (33.5, 109, 3.5), "Plain", "#E9785E", bev=.5, cuts=6)
    a.span((25.6, 107, -4.4), (34.4, 110, 4.4), "Plain", TRIM, bev=.5)
    # living room: sofa (solid), rug, fireplace
    a.box((-30, 8, 3), (14, 8, 11), "Weave", TEAL, bev=2.4, cuts=5)
    a.box((-30, 12.4, -1), (15, 9, 3.4), "Weave", TEAL, bev=1.6, cuts=5)
    for s in (-1, 1):
        a.ball((-30 + s * 4, 12.6, 3), (2.6, 2.4, 1.3), "Weave", [MUST, PINK][s > 0], sub=2)
        a.box((-30 + s * 7.4, 9, 3), (2.6, 7.6, 11), "Weave", TEAL, bev=1.2)
    for r, c in ((9, CREAM), (6.8, CORAL), (4.6, MUST), (2.4, CREAM)):
        a.lathe([(0, 0), (r, 0), (r, .3 + (9 - r) * .02), (0, .3 + (9 - r) * .02)], "Weave", c, p=(-16, 4, 11), seg=36, grad=0)
    a.box((-12, 10, -15.4), (13, 12, 4), "Plain", "#E9785E", bev=.5, cuts=3)
    a.box((-12, 8, -13.6), (7, 8, 1.4), "Plain", "#2B1A15", bev=.3, grad=0)
    a.lathe([(1.5, 0), (2, 1), (1, 2.8), (.3, 4.4), (0, 4.6)], "Glow", "#FFB23D", p=(-12, 4.6, -13.2), seg=10, glow=True)
    a.box((-12, 16.8, -14.8), (15, 1.6, 5.6), "Plain", TRIM, bev=.4)
    # kitchen: range and fridge on the back wall
    a.box((5, 9.4, -14), (8, 11, 6), "Plain", WHITE, bev=.8)
    a.box((5, 8.6, -10.8), (5.4, 5, .5), "Plain", "#3B4254", bev=.3, grad=0)
    for s in (-1, 1):
        a.lathe([(0, 0), (1.3, 0), (1.3, .25), (0, .25)], "Plain", "#3B4254", p=(5 + s * 2, 14.9, -14), seg=14)
    a.lathe([(0, 0), (1.5, 0), (1.7, 2), (0, 2)], "Plain", RED, p=(7, 15.2, -14), seg=14)
    a.box((13.4, 13, -13.6), (6.6, 18, 7), "Plain", MINT, bev=1.4, cuts=5)
    a.box((13.4, 16, -10), (5.6, .4, .4), "Plain", "#79C8A8", bev=.1)
    # bedroom: canopy bed (solid)
    a.box((-22, 35, 2), (20, 6, 12), "Wood", OAKD, bev=.6, cuts=4)
    a.box((-21, 38, 2), (18, 3, 11), "Weave", PINK, bev=1.2, cuts=3)
    a.ball((-29, 40.2, 2), (2.4, 1.4, 4), "Weave", WHITE, sub=3)
    for x in (-31.4, -12.6):
        for z in (-3.4, 7.4):
            a.cyl((x, 33, z), (x, 52, z), .5, "Plain", TRIM, seg=10)
    a.add(grid(lambda u, v: (-32 + 20 * u, 53.4 - 1.6 * math.sin(math.pi * u) * math.sin(math.pi * v) + .3 * math.sin(u * 24), -4 + 12 * v), 24, 10, .3), "Weave", LILAC, sharp=80)
    # bathroom: tub with a duck
    a.add(blend([ell((33, 35.6, 13), (8, 3.6, 4.4)), ell((33, 37, 13), (8.2, 2, 4.6))], .5, 3), "Plain", WHITE)
    for k in range(16):
        t, q = k * 2.4, (k / 16) ** .5
        a.ball((33 + 5.6 * math.cos(t) * q, 39.2 + (k % 3) * .4, 13 + 2.8 * math.sin(t) * q), 1.2, "Plain", "#E9FBFF", sub=2, grad=0)
    a.ball((35, 41, 12.6), (1.5, 1.2, 1.1), "Plain", "#FFD01F", sub=2)
    a.ball((36, 42.4, 12.6), .85, "Plain", "#FFD01F", sub=2)
    a.ball((36.9, 42.3, 12.6), (.5, .2, .4), "Plain", CORAL, sub=2)
    # music room: grand piano (solid), easel
    a.add(blend([ell((26, 65.8, 2), (7, 2.6, 4.6)), ell((24, 65.8, 5), (5, 2.6, 5.6))], .45, 3), "Plain", "#23222E")
    a.span((19.4, 66.8, 8.2), (32.6, 68.2, 11), "Plain", WHITE, bev=.15)
    for k in range(9):
        if k % 7 not in (2, 6):
            a.box((20.8 + k * 1.4, 68.5, 8.8), (.7, .6, 1.5), "Plain", "#23222E", bev=.1, grad=0)
    for x, z in ((21, 8), (31, 8), (27, -2)):
        a.cyl((x, 60, z), (x, 64, z), .7, "Plain", "#23222E", seg=10)
    a.add(box((9, 11, .6), .3), "Plain", WHITE, T((2, 70, -13), (-8, 0, 0)))
    a.ball((2, 70, -11.8), (2.6, 2.8, .3), "Plain", "#FFD01F", sub=2, grad=0)
    for s in (-1, 1):
        a.cyl((2 + s * 4.4, 60, -10.6), (2 + s * 1.4, 77, -14), .5, "Wood", OAKD, seg=8)


# ---- the mouse's flat, behind the skirting board. Room 44 x 24 x 20, door arch at z = 0 facing +z, floor y = 0
def mousearch(a):
    """Frame round the hole: 12 wide, 14 high, its little door open."""
    arch = [(-6, 0), (-6, 8)] + [(6 * math.cos(t), 8 + 6 * math.sin(t)) for t in [math.pi * (1 - k / 10) for k in range(1, 10)]] + [(6, 8), (6, 0)]
    a.tube([(x * 1.1, y * 1.04, 1.2) for x, y in arch], 1.1, "Wood", OAKL, sides=10)
    m = T((8.4, 0, 1), (0, -62, 0))
    a.add(sheetpoly([(x + 6, y) for x, y in arch], .9), "Plain", TEAL, m, sharp=20)
    a.box((-13, 10, 1.4), (8.6, 4.4, .6), "Wood", OAKL, r=(0, 0, 4), bev=.25)
    a.add(text("NO CATS", 1.9, .3), "Plain", RED, T((-13, 10, 1.85), (0, 0, 4)), sharp=30, grad=0)
    a.box((0, .25, 5.2), (7, .4, 4.6), "Weave", "#8DBF5A", bev=.15)


def mousehome(a):
    a.ground = False
    WALLC, WALLD = "#FFCF8A", "#FFBE73"
    a.span((-22, -1, -24), (22, 0, 0), "Wood", OAKL, bev=.1, cuts=6)
    a.span((-22, 0, -25), (22, 20, -24), "Plain", WALLC, bev=.1, cuts=6)
    for s in (-1, 1):
        a.span((s * 22, 0, -25), (s * 23, 20, 0), "Plain", WALLD, bev=.1, cuts=6)
        a.span((s * 7, 0, -1), (s * 22, 20, 0), "Plain", WALLC, bev=.1, cuts=6)
    a.span((-23, 20, -25), (23, 21, 0), "Wood", OAKD, bev=.1, cuts=6)
    a.span((-7, 14.4, -1), (7, 20, 0), "Plain", WALLC, bev=.1)
    a.span((-20, 0, -22), (-6, 4, -14), "Plain", "#3E63C4", bev=.3)               # matchbox bed
    a.span((-19.4, 3, -21.4), (-6.6, 5, -14.6), "Weave", CREAM, bev=.8)
    a.ball((-18, 5.4, -18), (1.6, 1, 2.6), "Weave", WHITE, sub=2)
    a.add(text("MATCHES", 2, .2), "Plain", MUST, T((-13, 2, -13.9)), sharp=30, grad=0)
    a.lathe([(0, 0), (3.6, 0), (3.6, .9), (2.2, 1.6), (2.2, 4.6), (3.6, 5.3), (3.6, 6.2), (0, 6.2)], "Wood", OAK, p=(8, 0, -13), seg=24, sharp=40)      # cotton reel table
    for k in range(6):
        a.add(tube(ring(2.3, 1.9 + k * .48, 24, 8, -13), .3, 6, closed=True), "Weave", CORAL)
    a.add(sheetpoly([(0, 0), (4.4, 0), (4.4, 2.6)], 2.4), "Plain", "#FFD24D", T((5.8, 6.2, -14)), sharp=20)
    for x, z in ((2.6, -10), (13.6, -11)):      # bottle-cap stools
        a.lathe([(0, 0), (2, 0), (2.2, 1.8), (1.9, 2.2), (0, 2.2)], "Plain", lambda co, n: rgb(RED) * (.9 + .12 * math.sin(math.atan2(co.z, co.x) * 20)), p=(x, 0, z), seg=40, sharp=30)
    for x, y, c, d in ((-12, 13, "#57C2E8", WHITE), (-4, 14, PINK, RED), (10, 13.6, MUST, NAVY)):      # stamp gallery
        a.box((x, y, -23.7), (5.2, 6.4, .5), "Plain", WHITE, bev=.15)
        a.box((x, y, -23.3), (4.2, 5.4, .4), "Plain", c, bev=.1, grad=0)
        a.ball((x, y - .3, -23), (1.2, 1.6, .3), "Plain", d, sub=2, grad=0)
    a.tube(spline([(-21, 18.6, -22), (-10, 16.6, -22.4), (0, 18.4, -22), (10, 16.8, -22.4), (21, 18.6, -22)], 40), .12, "Plain", "#2E5A3C", sides=5, grad=0)
    for k in range(9):
        x = -19 + k * 4.75
        a.ball((x, 16.9 + .8 * math.cos((x + 21) / 21 * math.pi * 2), -21.8), .6, "Glow", ["#FFE27A", "#FF9DBB", "#8BF4FF"][k % 3], sub=2, glow=True)


# ---- fungi and vines
def shelf(a):
    """Bracket fungus, same outline as T_Shelf (19 x 13, flat top y = 0): turkey-tail rings, a pale rim you can aim for."""
    rings = ["#7A3B2A", "#C2562F", "#F08A3C", "#FFC46B", "#3FA79B", "#8FE0C9", "#FFF6DC"]
    def edge(u):
        return 1 + .06 * math.sin(math.pi * u * 6) + .025 * math.sin(math.pi * u * 17)
    def top(u, v):
        t, w = math.pi * u, edge(u)
        return (math.cos(t) * 9.6 * v * w, .18 * abs(math.sin(v * 9.4)) - 5.4 * max(0, v - .92), math.sin(t) * 13 * v * w - 2.5)
    def low(u, v):
        t, w = math.pi * u, edge(u)
        return (math.cos(t) * 9.6 * v * w, -5.4 * max(0, v - .92) - 5.4 * (1 - v ** 2) - .5 * (1 - v) + .16 * math.cos(u * 190) * v * (1 - v) * 4, math.sin(t) * 13 * v * w - 2.5)
    def col(co, n):
        d = math.hypot(co.x / 9.6, (co.z + 2.5) / 13)
        if n.y < -.1:
            return rgb("#F0A765") * (.78 + .22 * (math.cos(math.atan2(co.x, co.z + 2.5) * 95) > 0))
        return rgb(rings[min(6, int(d * 7.2))]) * (.94 + .06 * math.sin(d * 46))
    a.ground = False
    bm = grid(top, 54, 22)
    me = bpy.data.meshes.new("s")
    grid(low, 54, 22).to_mesh(me)
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=.03)
    a.add(bm, "Plain", col, sharp=70, grad=0)


def glowshrooms(a):
    """Moonlit cluster: bell caps fading teal to violet; only the gills and freckles glow."""
    rng = random.Random(4)
    for i in range(9):
        t, r = i * 2.4, .5 + i * .72
        h, w = rng.uniform(2.6, 7.4) * (1.25 - i * .08), rng.uniform(1.2, 2.3) * (1.15 - i * .04)
        b = V((math.cos(t) * r, 0, math.sin(t) * r))
        e = b + V((math.cos(t) * h * .22, h, math.sin(t) * h * .22))
        a.tube(spline([b, b + V((math.cos(t) * -.3, h * .5, math.sin(t) * -.3)), e], 12), [w * .3, w * .2, w * .17], "Plain", lambda co, n: rgb("#CDBBF5") + (rgb("#8FF0E0") - rgb("#CDBBF5")) * min(1, co.y / 6), sides=10)
        prof = spline([(0.001, w * .95, 0), (w * .45, w * .84, 0), (w * .86, w * .4, 0), (w * 1.06, -w * .28, 0), (w * .98, -w * .42, 0)], 14)
        m = Matrix.Translation(e) @ T((0, 0, 0), (math.sin(t) * 14, 0, -math.cos(t) * 14))
        def cc(co, n, e=e, w=w):
            k = max(0, min(1, (co.y - e.y + w * .4) / (w * 1.3)))
            return rgb("#2BD6C6") + (rgb("#7B4BE0") - rgb("#2BD6C6")) * k
        a.add(lathe([(max(p.x, 0) if j else 0, p.y) for j, p in enumerate(prof)] + [(w * .8, -w * .3), (w * .5, -w * .05)], 26), "Plain", cc, m, sharp=70)
        a.add(lathe([(w * .86, -w * .34), (w * .2, -w * .06)], 26), "Glow", "#A6FFF0", m, sharp=70, glow=True)
        for k in range(6):
            q, rr = k * 2.4 + i, w * (.3 + .1 * k)
            y = float(np.interp(rr, [p.x for p in prof], [p.y for p in prof]))
            a.ball(m @ V((rr * math.cos(q), y, rr * math.sin(q))), (w * .1, w * .07, w * .1), "Glow", "#E4FFFA", sub=1, glow=True)


def toadcap(a):
    """Bouncy cap, same outline as T_ToadCap (18 wide, top y = 0): violet to hot pink, raised cream spots, real gills."""
    a.ground = False
    P = spline([(0.001, 0, 0), (3.6, -.5, 0), (7, -2.6, 0), (9.2, -6, 0), (9.1, -7.5, 0), (8, -7.4, 0)], 26)
    c1, c2 = rgb("#FF6FB5"), rgb("#9B5CFF")
    a.lathe([(max(p.x, 0) if i else 0, p.y) for i, p in enumerate(P)], "Plain", lambda co, n: c2 + (c1 - c2) * min(1, max(0, -co.y / 7)), seg=52, sharp=70, grad=0)
    for k in range(44):
        t = 2 * math.pi * k / 44
        d = V((math.cos(t), 0, math.sin(t)))
        a.add(tube([d * 8.4 + V((0, -7.2, 0)), d * 5 + V((0, -6.2, 0)), d * 2 + V((0, -5.6, 0))], [.1, .24, .1], 5), "Plain", "#FFE6F2", sharp=60, grad=0)
    a.lathe([(8.4, -6.9), (5, -5.6), (1.6, -5.1), (0, -5.1)], "Plain", "#E39ACB", seg=40, sharp=70, grad=0)
    rng = random.Random(5)
    xs, ys = [p.x for p in P[:20]], [p.y for p in P[:20]]
    for i in range(17):
        t, r = i * 2.4, 8.4 * math.sqrt((i + .3) / 17)
        at = lambda q: float(np.interp(q, xs, ys))
        s = rng.uniform(.8, 1.65)
        sl = math.degrees(math.atan2(at(r + .3) - at(max(0, r - .3)), .6))
        a.add(ell((0, 0, 0), (s, s * .42, s)), "Plain", "#FFF8E2", T((math.cos(t) * r, at(r) + .02, math.sin(t) * r), (0, -math.degrees(t), sl)), sharp=80, grad=0)


def toadstem(a):
    """Same as T_ToadStem: 10 tall, top y = 0."""
    a.lathe([(0, -10), (4.2, -10), (3.9, -8.4), (2.7, -6), (2.2, -2), (2.5, 0), (0, 0)], "Plain", lambda co, n: rgb("#FFF3DC") * (.88 + .12 * math.sin(math.atan2(co.x, co.z) * 13)), seg=40, sharp=60)
    def skirt(u, v):
        t = 2 * math.pi * u
        r = 2.2 + 2.4 * v + .25 * math.sin(t * 9) * v
        return (r * math.cos(t), -2.6 - 1.5 * v + .25 * math.cos(t * 9) * v, r * math.sin(t))
    a.add(grid(skirt, 54, 5, .2, closed_u=True), "Plain", "#FFD9EA", sharp=70)


def vinerope(a):
    """20 studs of climbing vine along x through the origin: two strands twisted together, with leaves."""
    a.ground = False
    n = 60
    for q in (0, math.pi):
        a.tube([(-10 + 20 * i / n, .42 * math.cos(i * .42 + q), .42 * math.sin(i * .42 + q)) for i in range(n + 1)], .4, "Bark" if q else "Plain", "#7A5A38" if q else "#5E9E48", sides=8)
    rng = random.Random(8)
    for i in range(26):
        t, L = i * 2.4, rng.uniform(1.3, 2.3)
        d = V((rng.uniform(-.4, .4), math.cos(t) - .5, math.sin(t))).normalized()
        sd = d.cross(V((1, 0, 0))).normalized()
        bm = bmesh.new()
        o = V((-9.6 + i * .76, 0, 0)) + d * .6
        v = [bm.verts.new(p) for p in (o, o + d * L * .45 + sd * L * .34, o + d * L, o + d * L * .45 - sd * L * .34, o + d * L * .5 + V((.22, 0, 0)))]
        for f in ((0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)):
            bm.faces.new([v[k] for k in f])
        a.add(bm, "Leaf", ["#7CCB4E", "#4FA33E", "#A5E062"][i % 3], sharp=80, grad=0, normals=lambda co, d=d: d + V((0, .6, 0)))


def vinepost(a):
    """End of the vine line: a forked branch lashed with rope, the fork at y = 0, foot at y = -14."""
    a.tube(spline([(0, -14, 0), (.4, -8, .2), (0, -2, 0)], 10), [1.6, 1.1, 1], "Bark", "#8A6040", sides=10)
    for s in (-1, 1):
        a.tube(spline([(0, -2.6, 0), (0, -1, s * 1.1), (0, 1.8, s * 1.9)], 8), [.9, .45], "Bark", "#8A6040", sides=9)
    for k in range(5):
        a.add(tube(ring(1.15, -3 - k * .42, 18), .24, 6, closed=True), "Weave", "#E9D3A0")
    for k in range(9):
        t = k * 2.4
        a.ball((1.6 * math.cos(t), -13.4, 1.6 * math.sin(t)), (1, .7, 1), "Plain", "#69B74E", sub=2)


# ---- shared
def nana(a):
    """The banana itself, 4.4 tall, and it is watching you."""
    a.ground = False
    P = [V((1.1 - 1.55 * math.cos(math.radians(d)), 1.9 * math.sin(math.radians(d)), 0)) for d in [-74 + 148 * k / 22 for k in range(23)]]
    col = lambda co, n: (rgb("#FFD21F") if abs(co.y) < 1.62 else rgb("#E2DB3A") if co.y > 0 else rgb("#E9B81E")) * (.93 + .07 * n.y)
    a.tube(P, [.1, .34, .55, .62, .64, .62, .55, .36, .16], "Plain", col, sides=14, wob=lambda u, q: 1 + .05 * math.cos(5 * q), sharp=60, grad=.1)
    e, d = P[-1], (P[-1] - P[-2]).normalized()
    a.tube([e - d * .1, e + d * .28, e + d * .55], [.16, .12, .17], "Plain", "#6B4A26", sides=8)
    a.ball(P[0], .13, "Plain", "#3E2A18", sub=2)
    c = P[12]
    for s in (-1, 1):
        x, y = c.x + s * .2, c.y + .34
        a.add(ell((x, y, -.53), (.19, .21, .12)), "Plain", "#FFFFFF", sharp=80, grad=0, glow=True)
        a.add(ell((x + .045, y - .02, -.635), (.085, .1, .035)), "Plain", "#17120F", sharp=80, grad=0, glow=True)
        a.box((x, y + .15, -.56), (.42, .17, .24), "Plain", "#F0B70F", bev=.05, grad=0)
    a.tube([(c.x - .13, c.y - .06, -.645), (c.x + .15, c.y - .04, -.645)], .028, "Plain", "#5A3622", sides=6, grad=0)


def peelskin(a):
    """The peel Kevin meets in the intro: 4 strips flopped open on the floor, stem up."""
    for i in range(4):
        q = math.radians(i * 90 + 38 + (i % 2) * 14)
        arm = [(.25, .78), (.8, .92), (1.5, .62), (2.2, .22), (2.75 + .2 * (i % 2), .12), (3.1, .3)]
        P = spline([(r * math.cos(q), y, r * math.sin(q)) for r, y in arm], 18)
        a.tube(P, [.42, .6, .68, .6, .42, .12], "Plain", "#FFD21F", sides=12, flat=.22, sharp=60, grad=.1)
        a.tube([(x, y + .09, z) for x, y, z in P], [.3, .46, .54, .46, .3, .06], "Plain", "#FFF3C4", sides=12, flat=.2, sharp=60, grad=0)
    a.tube([(0, .6, 0), (.05, 1.1, 0), (.2, 1.6, .05)], [.4, .24, .2], "Plain", "#E9B81E", sides=10)
    a.ball((.22, 1.65, .05), .2, "Plain", "#6B4A26", sub=2)


def crate(a):
    """Daily crate, body only: 9 x 6.4 x 7, rim at y = 6.4."""
    a.span((-4.5, 0, -3.5), (4.5, 6.2, 3.5), "Plain", "#7A2BFF", bev=.5, cuts=3)
    for x in (-4.1, 4.1):
        a.span((x - .7, -.1, -3.9), (x + .7, 6.5, 3.9), "Plain", MUST, bev=.35, cuts=3)
    for y in (.5, 5.9):
        a.span((-4.8, y - .55, -3.85), (4.8, y + .55, 3.85), "Plain", MUST, bev=.35, cuts=3)
    a.span((-4.2, 5.7, -3.2), (4.2, 6.5, 3.2), "Glow", "#FFF3A8", bev=.1, glow=True)
    a.add(lathe([(0, 0), (1.9, 0), (1.9, .5), (1.6, .8), (0, .8)], 28), "Plain", WHITE, T((0, 3.2, -3.6), (-90, 0, 0)), sharp=40)
    a.tube([(1.05 * math.cos(math.radians(q)), 3.55 + .95 * math.sin(math.radians(q)), -4.5) for q in range(200, 345, 12)], [.08, .34, .42, .34, .08], "Plain", "#FFC928", sides=9)


def cratelid(a):
    """Lid, hinge line at the origin (back edge), 7 deep toward -z."""
    a.ground = False
    a.add(grid(lambda u, v: (-4.6 + 9.2 * u, .1 + 2.6 * math.sin(math.pi * v), -3.5 + 3.6 * math.cos(math.pi * v)), 6, 16, .6), "Plain", "#8F47FF", sharp=50)
    for x in (-4.1, 0, 4.1):
        a.tube([(x, .1 + 2.75 * math.sin(math.pi * k / 14), -3.5 + 3.75 * math.cos(math.pi * k / 14)) for k in range(15)], .62, "Plain", MUST, sides=8, flat=.6)
    a.box((0, .2, -7.4), (2, 1.9, .9), "Plain", MUST, bev=.3)
    a.ball((0, .2, -7.9), (.42, .42, .2), "Plain", "#3B2160", sub=2)


def gift(a):
    """Present, 6 across."""
    a.span((-3, 0, -3), (3, 4.6, 3), "Plain", "#FF4F8B", bev=.5, cuts=2)
    a.span((-3.4, 4.2, -3.4), (3.4, 5.8, 3.4), "Plain", "#FF6FA3", bev=.45, cuts=2)
    a.span((-.75, -.02, -3.5), (.75, 5.95, 3.5), "Plain", "#8BF4FF", bev=.2)
    a.span((-3.5, -.02, -.75), (3.5, 5.95, .75), "Plain", "#8BF4FF", bev=.2)
    for s in (-1, 1):
        a.tube(spline([(0, 5.9, 0), (s * 2, 8.2, .3), (s * 3.2, 7, 0), (s * 1.6, 5.9, -.2), (0, 6.1, 0)], 20), .5, "Plain", "#B8F9FF", sides=9, flat=.6)
    a.ball((0, 6.3, 0), .85, "Plain", "#5FE3F2", sub=2)


B = {"A_Theatre": theatre, "A_Sign": stagesign, "A_Dock": board(17, 6, "dock"), "A_Rock": board(10, 10, "rock"), "A_CloudA": board(11, 3.8, "cloud", 30), "A_CloudB": board(8, 3.4, "cloud", 25), "A_CloudC": board(11, 3.8, "cloud", 17), "A_CloudD": board(8, 3.4, "cloud", 21), "A_Plank": board(16, 1.5, "plank"),
     "A_Boat": boat, "A_Drum": drum, "A_Moon": moonswing, "A_WaveA": waves("#1E8FD8", "#DDF6FF"), "A_WaveB": waves("#1673BE", "#A9DEFA"), "A_Shark": shark, "A_Tube": cardtube, "A_Elbow": elbow, "A_Chimney": stagechimney,
     "A_RoofPipe": roofpipe, "A_House": house, "A_MouseArch": mousearch, "A_MouseHome": mousehome,
     "F_Shelf": shelf, "F_Glow": glowshrooms, "F_ToadCap": toadcap, "F_ToadStem": toadstem, "F_Vine": vinerope, "F_VinePost": vinepost,
     "G4_Banana": nana, "G4_Peel": peelskin, "G4_Crate": crate, "G4_CrateLid": cratelid, "G4_Gift": gift}
if __name__ == "__main__":
    pack("W4_Props", B, cols=6)

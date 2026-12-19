"""W8_Foes: the gate that replaces the banana bud (owner, 2026-12-19: "the banana portal is so ugly"), what Kevin fights with, what he fights, and the
padlock on a bunch you still have to earn. Helpers come from core6.py, the test camera from hands7.py.
Enemies are toys out of this bedroom: paint, tin, cloth. They look cross, never cute."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from core6 import *
from hands7 import stage
import kit

AQUA, AQUAL, AQUAD = "#39E0CF", "#C9FFF4", "#128C93"
GOLD, GOLDL, GOLDD = "#F2AE2E", "#FFE08A", "#9A5A1C"
SLATE, SLATEL, SLATED = "#8F8AA6", "#C7C2D6", "#5B5674"
MOSS, MOSSL = "#4C8A38", "#A9D654"
TIN, TINL, TIND, RUST = "#2E9C97", "#7FE0D0", "#1B5F66", "#E8743B"
clamp = lambda x: max(0.0, min(1.0, x))
pol = lambda az, r, y=0.0: V((r * sin(rad(az)), y, -r * cos(rad(az))))          # az from the front (-z) toward +x


# ------------------------------------------------------------------ the gate
# Two carved bananas as tall as a tree lean together over a worn stone round; what is between them is not here. You walk into it from -z.
MOUTH_Y, MOUTH_R = 7.3, 4.7


def tusk(a, s):
    """One carved banana, foot at x = 5.2 * s, tip crossing over the middle."""
    P = spline([(s * x, y, z) for x, y, z in ((5.0, .6, 0), (6.25, 3.2, 0), (6.75, 6.6, 0), (6.1, 10.0, 0), (4.3, 12.9, .05 * s), (1.9, 14.7, .25 * s), (-.2, 15.35, .45 * s))], 46)
    R = [.85, 1.12, 1.34, 1.42, 1.32, 1.05, .72, .42]
    n = len(P)
    def col(co, nn):
        t = min(range(n), key=lambda i: (P[i] - co).length_squared) / (n - 1)
        out = clamp(.5 + .5 * s * nn.x)                                            # the outer side has seen more sun
        c = mixc(GOLDD, GOLD, .35 + .75 * out) if t < .9 else mixc(GOLD, "#4A2C18", (t - .9) / .06)
        c = c + (rgb(GOLDL) - c) * .55 * clamp(nn.y) + .05 * noise.noise(co * 1.7)
        return c + (rgb("#7A5230") - c) * clamp((.09 - t) / .06)
    a.add(tube(P, R, 20, wob=PENT), "Plain", col, sharp=55, grad=.05)
    for t0, w in ((.16, .34), (.2, .2), (.62, .26)):                              # bands of old rope and bronze
        i = int(t0 * (n - 1))
        d = (P[i + 1] - P[i]).normalized()
        r = float(np.interp(t0, np.linspace(0, 1, len(R)), R)) * 1.06
        a.add(lathe([(r - .22, -w), (r + .06, -w), (r + .16, -w * .5), (r + .16, w * .5), (r + .06, w), (r - .22, w)], 28), "Bronze", lambda co, nn: mixc("#7E4A30", "#E0A06C", .4 + .6 * nn.y), Matrix.Translation(P[i]) @ aim(d), sharp=50, grad=0)
    for k in range(7):                                                             # carved notches up the face you walk toward
        i = int((.28 + k * .045) * (n - 1))
        p = P[i]
        r = float(np.interp(i / (n - 1), np.linspace(0, 1, len(R)), R))
        a.add(orb(12, 4), "Glow", AQUA, Matrix.Translation(p + V((0, 0, -r * .93))) @ T(r=(0, 0, s * (18 - k * 7))) @ scl(.34 - .02 * k, .12, .16), sharp=80, grad=0, glow=True)


def gate(a):
    a.ao, a.ao_amt = 3.2, .5
    # the round: three worn steps, the top one inlaid
    def stone(co, nn):
        g = noise.noise(co * .55)
        c = mixc(SLATED, SLATEL, .42 + .5 * nn.y + .28 * g)
        return c + (rgb(mixh(MOSS, MOSSL, .5 + g)) - c) * clamp((g - .12) * 2.6) * clamp(nn.y * 1.4 - .2) * .85
    for r, y0, y1, n, off in ((7.6, 0, .5, 18, 0), (6.7, .5, .95, 16, 9)):
        for k in range(n):                                                         # set stone by stone, no two level
            rng = random.Random(k * 7 + n)
            q0, q1 = 2 * pi * k / n + rad(off), 2 * pi * (k + 1) / n + rad(off)
            g, h = .05 / r, y1 + rng.uniform(-.05, .06)
            rr = r + rng.uniform(-.14, .12)
            ring = lambda y, e: [V(((rr - e) * cos(q), y, (rr - e) * sin(q))) for q in [q0 + g + (q1 - q0 - 2 * g) * i / 5 for i in range(6)]] + [V(((r - 2.4 + e) * cos(q), y, (r - 2.4 + e) * sin(q))) for q in [q1 - g - (q1 - q0 - 2 * g) * i / 5 for i in range(6)]]
            a.add(loft([ring(y0, 0), ring(h - .12, 0), ring(h - .03, .05), ring(h, .16)]), "Rock", stone, sharp=40, grad=.08, jitter=.06, seed=k)
    a.lathe([(0, .3), (4.7, .3), (4.7, .98), (4.55, 1.06), (0, 1.1)], "Rock", lambda co, nn: mixc(SLATED, "#A9A4BE", .5 + .35 * nn.y + .3 * noise.noise(co * .8)), seg=48, grad=0)
    a.add(tube([V((3.95 * cos(t), 1.08, 3.95 * sin(t))) for t in [2 * pi * k / 64 for k in range(64)]], .13, 8, closed=True), "Glow", AQUA, sharp=80, grad=0, glow=True)
    a.add(decal(banana2(1.05), 3.2, .12, .04), "Glow", AQUA, T((0, 1.05, 0), (-90, 180, 0)), sharp=50, grad=0, glow=True)
    for s in (-1, 1):
        tusk(a, s)
        for k in range(5):                                                         # roots of moss round the feet
            t = rad(k * 72 + 20 * s)
            a.add(ell((s * 5.0 + 1.15 * cos(t), 1.0, 1.15 * sin(t)), (.72, .42, .62), sub=2), "Leaf", lambda co, nn: mixc("#3E7F33", "#A6D64F", .45 + .5 * nn.y + .25 * noise.noise(co * 1.3)), sharp=75, grad=0)
    # where they cross: a bronze boss with the aqua eye
    c = T((0, 14.4, -.75), (90, 0, 0))
    a.add(lathe([(0, 0), (1.7, 0), (1.8, .2), (1.66, .5), (1.2, .62), (1.15, .5), (0, .5)], 36), "Bronze", lambda co, nn: mixc("#7E4A30", "#F0B782", .45 + .5 * nn.y - .2 * nn.z), c @ T(r=(180, 0, 0)), sharp=50, grad=0)
    a.add(orb(22, 9), "Glow", lambda co, nn: mixc(AQUA, AQUAL, clamp((co.y - 13.9) / 1.2)), T((0, 14.4, -1.28)) @ scl(.98, .98, .5), sharp=80, grad=0, glow=True)
    for k in range(6):
        q = 2 * pi * k / 6
        a.add(orb(8, 4), "Bronze", "#E0A06C", T((1.46 * cos(q), 14.4 + 1.46 * sin(q), -1.28)) @ scl(.17, .17, .13), sharp=80, grad=0)


def mixh(c0, c1, t):
    v = np.clip(mixc(c0, c1, clamp(t)), 0, 1)
    return "#%02X%02X%02X" % tuple(int(x * 255) for x in v)


def swirl(a):
    """What stands in the gate. Origin = its middle, it turns round z; six arms so a slow turn reads as pulling inward."""
    air(a, .1, 0)
    R = MOUTH_R
    a.add(lathe([(0, -.05), (R, -.05), (R + .05, 0), (R, .05), (0, .05)], 56), "Glow", lambda co, nn: mixc("#0A5E78", "#0F8E98", clamp(math.hypot(co.x, co.y) / R)), T(r=(90, 0, 0)), sharp=60, grad=0, glow=True)
    for layer, (c0, c1, z, off, w) in enumerate(((AQUAD, AQUA, .12, 0, .62), (AQUA, AQUAL, .2, 30, .34))):
        for k in range(6):
            P = []
            for i in range(26):
                u = i / 25
                q = rad(k * 60 + off + 235 * u ** .8)
                r = R * .97 * (1 - u) ** .9 + .12
                P.append(V((r * cos(q), r * sin(q), 0)))
            for s in (-1, 1):                                                       # both faces
                a.add(ribbon(P, [.03, w * .6, w, w * .6, .05], s * z), "Glow", lambda co, nn, c0=c0, c1=c1: mixc(c0, c1, clamp(1.25 - math.hypot(co.x, co.y) / R)), sharp=60, grad=0, glow=True)
    a.add(orb(20, 8), "Glow", "#FFFFFF", scl(.7, .7, .34), sharp=80, grad=0, glow=True)


def ribbon(P, W, z, th=.05):
    """Flat stroke in the XY plane, W wide either side."""
    n = len(P)
    W = lerpr(W, n)
    rings = []
    for i in range(n):
        t = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized()
        N = V((-t.y, t.x, 0))
        rings.append([P[i] + N * W[i] + V((0, 0, z - th)), P[i] - N * W[i] + V((0, 0, z - th)), P[i] - N * W[i] + V((0, 0, z + th)), P[i] + N * W[i] + V((0, 0, z + th))])
    return loft(rings)


# ------------------------------------------------------------------ what he fights with
def rang(a):
    """The Bananarang: one banana, bent on purpose. Lies flat (xz), spins round y. About 3.4 wide."""
    air(a, .8, .3)
    P = spline([(-1.75, 0, 1.0), (-1.35, 0, .1), (-.62, 0, -.62), (.0, 0, -.82), (.62, 0, -.62), (1.35, 0, .1), (1.75, 0, 1.0)], 40)
    R = [.16, .3, .4, .45, .45, .45, .4, .3, .16]
    n = len(P)
    def col(co, nn):
        t = min(range(n), key=lambda i: (P[i] - co).length_squared) / (n - 1)
        c = mixc(BANLO, BAN, .55 + .5 * nn.y)
        return c + (rgb(BANDK) - c) * clamp((abs(t - .5) - .44) / .03)
    a.add(warp(tube(P, R, 16, wob=PENT), lambda c: V((c.x, c.y * .62, c.z))), "Plain", col, sharp=60, grad=0)
    for t0 in (.36, .42, .48, .54, .6):                                             # cloth grip
        i = int(t0 * (n - 1))
        d = (P[i + 1] - P[i]).normalized()
        a.add(lathe([(.4, -.13), (.5, -.13), (.54, 0), (.5, .13), (.4, .13)], 18), "Plain", lambda co, nn: mixc("#0E6F73", TEAL, .5 + .5 * nn.y), Matrix.Translation(P[i]) @ scl(1, .64, 1) @ aim(d), sharp=60, grad=0)
    for i in (int(.2 * (n - 1)), int(.8 * (n - 1))):                                  # a bronze ring on each arm
        d = (P[i + 1] - P[i]).normalized()
        a.add(lathe([(.3, -.09), (.45, -.09), (.45, .09), (.3, .09)], 18), "Bronze", "#E0A06C", Matrix.Translation(P[i]) @ scl(1, .64, 1) @ aim(d), sharp=50, grad=0)


def heart(a):
    """2.6 tall, stands on its point, reads from any side. It has a stem: everything here grew somewhere."""
    air(a, .6, .2)
    f = melt2(.28, oval(-.62, .42, .74, .72, 18), oval(.62, .42, .74, .72, -18), poly([(-1.12, .12), (1.12, .12), (0, -1.28)], .12))
    for s in (1, -1):
        a.add(decal(f, 1.7, .5, .42, round_=5), "Plain", lambda co, nn: mixc("#B3122E", "#FF4A5E", .45 + .5 * nn.y + .2 * co.y), T((0, 1.4, 0), (0, 0 if s > 0 else 180, 0)), sharp=70, grad=0)
    for s in (1, -1):
        a.add(orb(12, 5), "Plain", "#FFD9DD", T((-.62 * s, 2.02, .46 * s), (0, 0, 28 * s)) @ scl(.26, .15, .08), sharp=80, grad=0, glow=True)
    a.tube([(0, 2.0, 0), (.04, 2.45, 0), (.2, 2.72, 0)], [.15, .11, .15], "Plain", "#7A4A22", sides=9, grad=0)
    a.add(blade(spline([(.1, 2.5, 0), (.5, 2.78, 0), (.95, 2.7, 0)], 8), [.04, .22, .04], .05, (0, 0, 1), -.1), "Plain", "#63B53C", sharp=70, grad=0)


def switchbase(a):
    """Three bronze claws holding nothing: the crystal is its own piece. Crystal's middle at y 3.5."""
    a.ao, a.ao_amt = 1.6, .45
    a.lathe([(0, 0), (1.9, 0), (2.0, .16), (1.9, .46), (1.5, .62), (1.34, .95), (1.12, 1.1), (0, 1.12)], "Rock", lambda co, nn: mixc(SLATED, SLATEL, .45 + .45 * nn.y + .25 * noise.noise(co)), seg=28, sharp=45)
    for k in range(3):
        m = T(r=(0, 120 * k + 60, 0))
        a.add(tube(spline([(0, .9, -.9), (0, 1.5, -1.5), (0, 2.4, -1.72), (0, 3.2, -1.4), (0, 3.5, -1.12)], 16), [.3, .32, .26, .18, .06], 10), "Bronze", lambda co, nn: mixc("#7E4A30", "#F0B782", .45 + .5 * nn.y), m, sharp=60, grad=0)


def switchgem(a):
    """Origin = its middle. White, so the map tints it: coral = asleep, aqua = struck."""
    air(a, .5, 0)
    prof = [(0, -1.75), (.95, -.7), (1.12, .1), (.8, .95), (0, 1.75)]
    a.add(lathe(prof, 6), "Glow", lambda co, nn: mixc("#9A9AB0", "#FFFFFF", .5 + .35 * nn.y - .3 * nn.z + .12 * sin(6 * math.atan2(nn.z, nn.x))), sharp=10, grad=0, glow=True)


def padlock(a):
    """On a bunch that has to be earned. Origin = its middle, reads along -z, 2.6 tall."""
    air(a, .7, .3)
    a.add(tube(spline([(-.62, .1, 0), (-.64, .95, 0), (-.36, 1.45, 0), (0, 1.58, 0), (.36, 1.45, 0), (.64, .95, 0), (.62, .1, 0)], 26), .2, 12), "Bronze", lambda co, nn: mixc("#8E95A8", "#F4F7FF", .5 + .5 * nn.y), sharp=70, grad=0)
    body = melt2(.15, rbox(0, -.42, 2.1, 1.5, .42))
    for s in (1, -1):
        a.add(decal(body, 1.5, .42, .2, round_=4), "Plain", lambda co, nn: mixc("#B3256E", "#FF5FA8", .5 + .5 * nn.y + .15 * co.y), T(r=(0, 0 if s > 0 else 180, 0)), sharp=60, grad=0)
        a.add(decal(U(circ(0, -.26, .25), poly([(-.12, -.3), (.12, -.3), (.2, -.86), (-.2, -.86)], .02)), 1.0, .06, .02), "Plain", INK, T((0, 0, .42 * s), (0, 0 if s > 0 else 180, 0)), sharp=50, grad=0)


# ------------------------------------------------------------------ jack-in-the-box
BX = 3.6                                                                            # half width
DIA = lambda x, y, w, h: poly([(x - w, y), (x, y - h), (x + w, y), (x, y + h)], .06)


def jackbox(a):
    """7.2 wide, 6.6 tall, open at the top. Painted long ago, chewed at one corner."""
    a.ao, a.ao_amt = 2.4, .45
    wall = lambda co, nn: mixc("#A8232F", "#E5443B", .35 + .1 * co.y + .12 * noise.noise(co * .9))
    for k in range(4):
        m = T(r=(0, 90 * k, 0))
        a.box((0, 3.3, -BX + .25), (2 * BX - .9, 6.0, .5), "Plain", wall, bev=.06) if k == 0 else a.add(box((2 * BX - .9, 6.0, .5), .06), "Plain", wall, m @ T((0, 3.3, -BX + .25)))
        a.add(box((.95, 6.6, .95), .22), "Plain", lambda co, nn: mixc("#C98A1E", "#FFD257", .4 + .4 * nn.y + .06 * co.y), m @ T((BX - .42, 3.3, -BX + .42)))
        for y in (.42, 6.2):
            a.add(box((2 * BX - 1.2, .8, .8), .18), "Plain", lambda co, nn: mixc("#C98A1E", "#FFD257", .55 + .4 * nn.y), m @ T((0, y, -BX + .36)))
        pic = star2(1.45) if k % 2 else U(DIA(0, 0, .95, 1.6), DIA(-1.75, 0, .5, .85), DIA(1.75, 0, .5, .85))
        a.add(decal(pic, 2.6, .14, .05), "Plain", "#FFE9B0", m @ T((0, 3.3, -BX + .04), (0, 180, 0)), sharp=50, grad=0)
    a.box((0, .5, 0), (2 * BX - .8, .4, 2 * BX - .8), "Plain", "#4A1722", bev=.05)


def jacklid(a):
    """Origin = hinge on the back edge, the lid lies toward -z."""
    a.ao, a.ao_amt, a.ground = 1.6, .35, False
    a.box((0, .3, -BX), (2 * BX + .3, .6, 2 * BX + .3), "Plain", lambda co, nn: mixc("#C98A1E", "#FFD257", .5 + .4 * nn.y), bev=.2)
    a.box((0, .66, -BX), (2 * BX - 1.1, .2, 2 * BX - 1.1), "Plain", "#D93A38", bev=.08)
    a.add(decal(skull2(), 2.2, .16, .05), "Plain", "#FFE9B0", T((0, .74, -BX), (-90, 180, 0)), sharp=50, grad=0)


def jackcrank(a):
    """Sticks out along +x, turns round x."""
    air(a, 1.0)
    a.cyl((-.2, 0, 0), (.9, 0, 0), .24, "Bronze", BRASSD, seg=14)
    a.cyl((.7, -.1, 0), (.7, 1.5, 0), .2, "Bronze", BRASS, seg=14)
    a.ball((1.15, 1.5, 0), (.62, .42, .42), "Plain", RED, sub=3)


def jackspring(a):
    """Origin at the foot, 5 tall at rest: code stretches it. A cloth concertina over the coil."""
    air(a, .8, .4)
    prof = [(0, 0)]
    for k in range(6):
        prof += [(1.35, k * .84 + .04), (1.95, k * .84 + .42)]
    prof += [(1.3, 5.0), (0, 5.0)]
    a.lathe(prof, "Plain", lambda co, nn: mixc("#1D4FA0", "#4FA3FF", .5 + .5 * nn.y) if int(co.y / .84) % 2 else mixc("#C98A1E", "#FFD257", .5 + .5 * nn.y), seg=26, sharp=45, grad=0)


def jackhead(a):
    """Origin = neck. A jester who has been in a box for thirty years."""
    air(a, 2.0, .18)
    skin = lambda co, nn: mixc("#E9B98C", "#FFE7C9", .5 + .4 * nn.y)
    a.add(melt([ell((0, 2.35, 0), (2.15, 2.0, 1.95)), ell((0, 1.15, -.35), (1.5, 1.0, 1.35))], .16, 4, 3200), "Plain", skin, sharp=75)
    for s in (-1, 1):
        eyeball(a, (s * .82, 2.75, -1.6), .72, (0, s * -14, 0), (-s * .18, -.1), 20, ("#39B54A", 36), "#E9B98C", .22, s * 20, .7)
        a.add(box((1.25, .36, .4), .14), "Plain", "#4A2712", T((s * .86, 3.6, -1.72), (0, s * -16, s * 22)), grad=0)
        a.add(orb(12, 5), "Plain", "#F2706B", T((s * 1.45, 1.75, -1.42), (90, s * -40, 0)) @ scl(.42, .08, .42), sharp=80, grad=0)
    a.ball((0, 2.15, -2.05), (.5, .48, .5), "Plain", RED, sub=3)
    grin = both(circ(0, .95, 1.25), lambda u, v: v - .55 + .18 * u * u)
    a.add(decal(grin, 1.8, .16, .05), "Plain", "#3A0F1C", T((0, .95, -1.62), (8, 180, 0)), sharp=50, grad=0)
    a.add(decal(U(*[rbox(x, .32 - .05 * abs(x), .4, .42, .1) for x in (-.84, -.42, 0, .42, .84)]), 1.4, .12, .04), "Plain", "#FFF6E2", T((0, .98, -1.74), (8, 180, 0)), sharp=50, grad=0)
    for k, (az, c0, c1) in enumerate(((-62, "#1D4FA0", "#4FA3FF"), (62, "#A8232F", "#FF6A5C"), (180, "#C98A1E", "#FFD257"))):          # the hat's three arms, bells on
        o = pol(az, 1)
        P = spline([V((0, 3.5, 0)) + o * .5, V((0, 4.9, 0)) + o * 1.5, V((0, 5.2, 0)) + o * 2.9, V((0, 4.0, 0)) + o * 3.9], 18)
        a.add(tube(P, [1.35, 1.1, .72, .28], 14), "Plain", lambda co, nn, c0=c0, c1=c1: mixc(c0, c1, .5 + .5 * nn.y), sharp=70, grad=0)
        a.add(orb(14, 7), "Bronze", GOLDL, Matrix.Translation(P[-1] - V((0, .3, 0))) @ scl(.42, .42, .42), sharp=80, grad=0)
    a.add(tube([V((2.02 * cos(t), 3.45 + .12 * sin(3 * t), 1.86 * sin(t))) for t in [2 * pi * k / 40 for k in range(40)]], .3, 10, closed=True), "Plain", "#FFE9B0", sharp=75, grad=0)
    a.add(lathe([(1.2, -.25), (2.5, -.15), (2.6, .05), (2.4, .2), (1.1, .5), (1.1, -.25)], 40, lambda c: V((c.x * (1 + .09 * sin(8 * math.atan2(c.z, c.x))), c.y + .1 * sin(8 * math.atan2(c.z, c.x)), c.z * (1 + .09 * sin(8 * math.atan2(c.z, c.x)))))), "Plain", "#FFF6E2", sharp=60, grad=0)          # ruff


# ------------------------------------------------------------------ the tin guard
def robotbody(a):
    """Stands on y 1.4 (its legs are their own pieces), about 7 tall, front -z, key on its back at (0, 3.7, 1.75)."""
    a.ao, a.ao_amt, a.ground = 2.0, .45, False
    tin = lambda c0, c1: (lambda co, nn: mixc(c0, c1, .42 + .5 * nn.y + .1 * noise.noise(co * 1.2)))
    a.add(loft([rrect(2.9, 2.4, .4, 1.4), rrect(3.6, 2.9, .5, 1.7), rrect(3.9, 3.1, .5, 3.4), rrect(3.5, 2.8, .6, 4.5), rrect(2.6, 2.1, .6, 4.8)]), "Plain", tin(TIND, TIN), sharp=45, grad=.1)
    a.add(loft([rrect(3.3, 2.7, .6, 5.0), rrect(3.6, 2.9, .6, 5.3), rrect(3.6, 2.9, .6, 6.9), rrect(3.0, 2.4, .6, 7.3)]), "Plain", tin(TIN, TINL), sharp=45, grad=.05)
    a.cyl((0, 4.7, 0), (0, 5.1, 0), .95, "Bronze", BRASSD, seg=18)
    a.add(decal(rbox(0, 0, 2.9, .95, .4), 1.7, .16, .06), "Plain", INK, T((0, 6.12, -1.4), (0, 180, 0)), sharp=50, grad=0)          # visor
    for s in (-1, 1):
        a.add(decal(both(circ(s * .68, 0, .34), lambda u, v, s=s: v - .12 + s * -.35 * (u - s * .68)), 1.2, .1, .03), "Glow", "#FF7A3C", T((0, 6.12, -1.54), (0, 180, 0)), sharp=50, grad=0, glow=True)
        a.cyl((s * 1.7, 6.1, 0), (s * 2.15, 6.1, 0), .52, "Plain", RUST, seg=18)
        a.cyl((s * 1.85, 4.0, 0), (s * 2.3, 4.0, 0), .6, "Bronze", BRASS, seg=18)
    a.cyl((0, 7.2, 0), (0, 8.0, 0), .12, "Bronze", BRASS, seg=10)
    a.ball((0, 8.2, 0), .34, "Plain", RED)
    a.add(decal(U(*[rbox(x, 0, .22, .7, .08) for x in (-.7, -.35, 0, .35, .7)]), 1.2, .08, .03), "Plain", "#FFE9B0", T((0, 5.5, -1.44), (0, 180, 0)), sharp=50, grad=0)          # teeth, in a row
    a.add(lathe([(0, 0), (.95, 0), (.95, .12), (.84, .18), (.78, .1), (0, .1)], 26), "Plain", lambda co, nn: rgb("#FFF6E2"), T((0, 3.5, -1.55), (-90, 0, 0)), sharp=50, grad=0)          # dial
    a.add(box((.12, .72, .08), .03), "Plain", RED, T((.16, 3.68, -1.72), (0, 0, -32)), grad=0)


def robotleg(a):
    """Origin = hip. A tin boot."""
    air(a, 1.0)
    a.cyl((0, -.7, 0), (0, .2, 0), .42, "Bronze", BRASSD, seg=14)
    a.add(loft([rrect(1.5, 2.2, .4, -1.55, 0, -.25), rrect(1.55, 2.25, .4, -1.15, 0, -.25), rrect(1.2, 1.5, .4, -.7, 0, 0)]), "Plain", lambda co, nn: mixc("#A8482A", RUST, .5 + .5 * nn.y), sharp=45)


def robotshield(a):
    """A jam jar's lid on a tin arm. Origin = the shoulder line's middle; the lid stands 2.4 in front, 5.4 across."""
    air(a, 1.4, .35)
    for s in (-1, 1):
        a.tube([(s * 2.1, 0, 0), (s * 2.3, -.2, -1.0), (s * 1.2, -.2, -2.1)], [.3, .28, .26], "Bronze", BRASSD, sides=10)
    m = T((0, -.2, -2.3), (-90, 0, 0))
    a.add(lathe([(0, 0), (2.5, 0), (2.5, -.55), (2.72, -.6), (2.78, -.3), (2.72, .12), (2.5, .26), (0, .34)], 48, lambda c: V((c.x * (1 + (.012 if math.hypot(c.x, c.z) > 2.6 else 0) * sin(30 * math.atan2(c.z, c.x))), c.y, c.z))), "Plain",
          lambda co, nn: mixc("#B98A2E", "#FFE08A", .5 + .5 * nn.y), m, sharp=40, grad=0)
    a.add(tube([V((2.05 * cos(t), -.2 + 2.05 * sin(t), -2.6)) for t in [2 * pi * k / 48 for k in range(48)]], .16, 8, closed=True), "Plain", RED, sharp=70, grad=0)
    a.add(decal(skull2(), 2.2, .12, .04), "Plain", INK, T((0, -.15, -2.62), (0, 180, 0), .72), sharp=50, grad=0)


# ------------------------------------------------------------------ Big Chatter
def chattereyes(a):
    """Googly eyes for teeth three times life size, and a gold tooth. Origin = E_TeethTop's hinge, like that piece."""
    air(a, 1.2, .3)
    H = V((0, 2.1, 2))
    for s in (-1, 1):
        a.add(tube(spline([V((s * .8, 4.2, -.3)) - H, V((s * 1.0, 5.0, -.2)) - H, V((s * 1.12, 6.0, -.6)) - H], 10), .2, 10), "Bronze", BRASSD, sharp=60, grad=0)
        eyeball(a, V((s * 1.12, 6.1, -.7)) - H, 1.0, (0, s * -10, 0), (-s * .2, -.2), 26, (RED, 42), "#A61E3E", .18, s * 26, .95)
        a.add(box((1.9, .42, .55), .16), "Plain", "#3A1420", T(V((s * 1.1, 7.0, -1.2)) - H, (0, s * -8, s * 26)), grad=0)
    a.add(box((.8, 1.1, .7), .2), "Bronze", GOLDL, T(V((.42, 2.62, -2.3)) - H), sharp=50, grad=0)


def chattertop(a):
    """E_TeethTop without its own small eyes: the big ones on springs do the looking."""
    air(a, 2.0)
    jaw(a, False)
    for s in (-1, 1):
        a.add(ell((s * .85, 3.6, -.3), (.8, .42, .9), sub=2), "Plain", PINK, sharp=80)
    xform(a, Matrix.Translation(-HINGE))


# ------------------------------------------------------------------ the bedroom
def sock(a):
    """22 long, dropped where it came off. Bands are separate rings, so the stripes are as sharp as knitting gets."""
    a.ao, a.ao_amt = 2.2, .45
    P = spline([(0, 2.7, 10.4), (.1, 2.9, 6), (0, 2.8, 1), (.2, 2.8, -3.6), (2.6, 2.5, -7.4), (7.2, 2.2, -9.4), (11.0, 2.0, -9.9)], 81)
    W = [3.3, 3.2, 3.1, 3.15, 3.5, 3.4, 3.1, 2.9, 2.2]
    n = len(P)
    W = lerpr(W, n)
    rng = random.Random(8)
    fold = [.22 * noise.noise(V((i * .35, 2.2, 0))) + .16 * sin(i * .9) * (1 if i > 34 else .4) for i in range(n)]
    def ring(i, k=1.0):
        t = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized()
        side = V((0, 1, 0)).cross(t).normalized()
        up = t.cross(side)
        out = []
        for j in range(26):
            q = 2 * pi * j / 26
            w = W[i] * k * (1 + .05 * noise.noise(V((i * .2, j * .5, 1))))
            p = P[i] + side * (w * cos(q)) + up * ((w * .78 + fold[i]) * sin(q))
            out.append(V((p.x, max(.04, p.y), p.z)))
        return out
    edges = [0, 5, 11, 17, 23, 29, 35, 41, 47, 53, 59, 65, 70, 80]
    for b, (i0, i1) in enumerate(zip(edges, edges[1:])):
        heel, toe = 41 <= i0 < 53, i0 >= 70
        c = "#2E9C97" if heel or toe or b == 0 else ("#F26B5B" if b % 2 else "#FFF4E2")
        rows = [ring(i, 1.0 + (.012 if 0 < i - i0 < i1 - i0 else 0)) for i in range(i0, i1 + 1)]
        if toe:
            rows += [[r.lerp(sum(rows[-1], V((0, 0, 0))) / 26 + V((.9, 0, -.05)), k) for r in rows[-1]] for k in (.45, .8)]
        a.add(loft(rows), "Weave", lambda co, nn, c=c: rgb(c) * (.94 + .06 * sin(co.y * 9) + .03 * noise.noise(co * 2)), sharp=80, grad=.04)
    cuff = [V((p.x * 1.07, max(.58, 2.7 + (p.y - 2.7) * 1.1), p.z)) for p in ring(0)]
    a.add(tube(cuff, .52, 10, closed=True, wob=lambda u, q: 1 + .12 * sin(u * 2 * pi * 34)), "Weave", "#2E9C97", sharp=80, grad=.05)
    a.add(loft([[V((p.x * .9, 2.7 + (p.y - 2.7) * .9, p.z - .04)) for p in ring(0)], [V((p.x * .9, 2.7 + (p.y - 2.7) * .9, p.z + .03)) for p in ring(0)]]), "Weave", "#16464A", sharp=60, grad=0)


def wallpanel(a):
    """A raised panel for the white boards round the room: 19 wide, 38 tall, stands 1.1 off the wall. Origin = its middle on the wall, front -z."""
    air(a, 1.2, .3)
    for w, h, z0, z1, e in ((19, 38, 0, .55, .3), (15.4, 34.4, .3, 1.1, .7)):
        ring = lambda k, z: [V((p.x, p.z, -z)) for p in rrect(w - 2 * k, h - 2 * k, .5, 0, arc=3, side=2)]
        a.add(loft([ring(0, z0), ring(0, z1 - e * .6), ring(e * .35, z1 - e * .15), ring(e, z1)]), "Plain", lambda co, nn: mixc("#E9E0D0", "#FFFBF2", .62 + .25 * nn.y - .25 * nn.z), sharp=35, grad=.03)


B = {"N8_Gate": gate, "N8_Swirl": swirl, "N8_Padlock": padlock, "N8_Rang": rang, "N8_Heart": heart, "N8_SwitchBase": switchbase, "N8_SwitchGem": switchgem,
     "E8_JackBox": jackbox, "E8_JackLid": jacklid, "E8_JackCrank": jackcrank, "E8_JackSpring": jackspring, "E8_JackHead": jackhead,
     "E8_RobotBody": robotbody, "E8_RobotLeg": robotleg, "E8_RobotShield": robotshield, "E8_ChatterEyes": chattereyes, "E8_ChatterTop": chattertop,
     "R_Sock": sock, "N8_Panel": wallpanel}

if __name__ == "__main__":
    kit.sheet, kit.Asset = sheet, Toy
    pack("W8_Foes", B, cols=4)
    if not ONLY:
        I = Matrix.Identity(4)
        g = [("N8_Gate", I), ("N8_Swirl", T((0, MOUTH_Y, .1)))]
        jack = [("E8_JackBox", I), ("E8_JackLid", T((0, 6.6, 3.6), (118, 0, 0))), ("E8_JackCrank", T((3.6, 3.4, 0))), ("E8_JackSpring", T((0, 5.2, 0))), ("E8_JackHead", T((0, 10.2, 0)))]
        robo = [("E8_RobotBody", I), ("E8_RobotLeg", T((-.95, 1.55, 0))), ("E8_RobotLeg", T((.95, 1.55, 0))), ("E8_RobotShield", T((0, 4.0, 0)))]
        stage(os.path.join(SHOTS, "W8_Stage.png"), [(g, (12, 11, -30), (0, 7, 0), 40), (g, (0, 22, -26), (0, 6, 0), 42), (jack, (10, 12, -20), (0, 6.5, 0), 48), (robo, (9, 8, -14), (0, 4, 0), 44)], None, (640, 640), True)

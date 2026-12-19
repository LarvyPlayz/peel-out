"""W4_Nana: the hero, a half-peeled banana with a dead stare, tube socks and very clean sneakers. Same skeleton as peel.py (the monkey who
stole the bunch), so either one is just art hung on the same body. Pieces that change with the skin are modelled in white and tinted in
Studio by their material name: Peel, Flesh, Limb, Shoe, Sole, Trim, Sock. "Plain" keeps its own colours.
Extras (X_*) are the unlockable looks: shades, chain, puffer, cap, spots."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from peel import ell, cap, blend, portrait, base, add, tints, sneaker, stare, starelids, CAMS

W = "#FFFFFF"
DARK, EYE = "#17120F", "#FFFFFF"


def shade(co, n):  # soft darkening toward the belly, like a real skin
    return np.array([1, 1, 1]) * (.9 + .1 * max(-.2, n.y) + .05 * math.sin(math.atan2(co.x, co.z) * 5))


def ridged(prof, seg=40, amt=.035, ridges=5, bendz=0.0):
    """Banana body: a lathe with soft lengthwise edges, bowed backwards."""
    y0, y1 = prof[0][1], prof[-1][1]
    def warp(c):
        r = math.hypot(c.x, c.z)
        t = math.atan2(c.z, c.x)
        k = 1 + amt * math.cos(ridges * t + .6)
        u = (c.y - 1.5) / 3.8
        return V((c.x * k, c.y, c.z * k + bend(c.y)))
    return lathe(prof, seg, warp)


def bend(y):
    u = (y - 3.0) / 2.2
    return .34 * u * u if u > 0 else .1 * u * u


def lowertorso(a):
    base(a)
    add(a, ridged([(0, 1.5), (.2, 1.5), (.36, 1.58), (.49, 1.78), (.565, 2.05), (.6, 2.3), (.6, 2.42), (.5, 2.5), (0, 2.5)]), "Peel", shade)
    add(a, lathe([(0, 1.42), (.13, 1.42), (.16, 1.5), (.15, 1.56), (0, 1.58)], 14), "Plain", "#4A3220")


def uppertorso(a):
    base(a)
    add(a, ridged([(0, 2.24), (.5, 2.24), (.6, 2.36), (.615, 2.7), (.6, 3.05), (.565, 3.3), (.53, 3.46), (.47, 3.5), (.45, 3.3), (0, 3.3)]), "Peel", shade)
    add(a, ridged([(0, 3.2), (.47, 3.2), (.475, 3.56), (.3, 3.6), (0, 3.6)]), "Flesh", shade)


EYES = (.195, 4.34, (.175, .18))


def zf(x, y):
    return -math.sqrt(max(.02, .5 ** 2 - x * x)) + bend(y)


def face(a, skin, bag):
    stare(a, zf, EYES[0], EYES[1], EYES[2], skin, bag, .04)
    P = [(-.13, 3.96), (-.04, 3.95), (.05, 3.953), (.14, 3.972)]
    a.tube([(x, y, zf(x, y) - .006) for x, y in P], [.012, .022, .022, .012], "Plain", "#4A2E22", sides=7, grad=0)


def head(a):
    """Peeled: five-sided pale fruit, bowed back, with the little dark nub at the tip."""
    base(a)
    ribs = lambda co, n: np.array([1, 1, 1]) * (.86 + .14 * (.5 + .5 * math.cos(5 * math.atan2(co.z - bend(co.y), co.x) + .6))) * np.array([1, 1 - .05 * max(0, co.y - 4.6), 1 - .16 * max(0, co.y - 4.4)])
    add(a, ridged([(0, 3.3), (.43, 3.3), (.47, 3.55), (.5, 3.9), (.505, 4.25), (.475, 4.6), (.4, 4.9), (.29, 5.14), (.17, 5.32), (.09, 5.42), (0, 5.44)], 50, .065), "Flesh", ribs, sharp=80)
    add(a, lathe([(0, 5.36), (.085, 5.37), (.1, 5.43), (.055, 5.52), (0, 5.53)], 12, lambda c: V((c.x, c.y, c.z + bend(c.y)))), "Plain", "#5A3A1E")
    for k in range(5):      # the stringy bits nobody likes
        t = 2 * math.pi * k / 5 + .75
        P = [(.505 * r * math.cos(t), y, .505 * r * math.sin(t) + bend(y)) for y, r in ((3.45, .95), (3.7, .985), (3.95, 1.0), (4.15 + .12 * (k % 3), .985))]
        if math.sin(t) > -.6:
            a.tube(P, [.02, .016, .012, .004], "Flesh", W, sides=5, grad=0)
    face(a, "Flesh", "#D6AE72")


def lids(a):
    base(a)
    starelids(a, zf, EYES[0], EYES[1], EYES[2], "Flesh")


def headwhole(a):
    """Never been peeled: yellow to the stem. For the fits that come with a jacket."""
    base(a)
    add(a, ridged([(0, 3.3), (.45, 3.3), (.49, 3.5), (.505, 3.85), (.505, 4.2), (.49, 4.52), (.42, 4.8), (.31, 5.02), (.2, 5.17), (.145, 5.28), (0, 5.3)], 44, .04), "Peel",
        lambda co, n: shade(co, n) * (np.array([1, 1, 1]) + (np.array([.78, 1.0, .9]) - 1) * min(1, max(0, (co.y - 4.75) / .5))), sharp=80)
    add(a, ridged([(0, 5.2), (.14, 5.2), (.12, 5.36), (.105, 5.52), (.12, 5.66), (.155, 5.74), (.13, 5.78), (0, 5.77)], 18, .1), "Plain", lambda co, n: rgb("#8A7A2E") + (rgb("#4A3018") - rgb("#8A7A2E")) * min(1, max(0, (co.y - 5.3) / .4)), sharp=50)
    face(a, "Peel", "#B98A12")


def lidswhole(a):
    base(a)
    starelids(a, zf, EYES[0], EYES[1], EYES[2], "Peel")


def flap(i, seg):
    """Peel strip i (0 front right, 1 back right, 2 back left, 3 front left), folded over the rim: segment a then b."""
    t = math.radians([-48, 48, 132, 228][i])
    d = V((math.cos(t), 0, math.sin(t)))
    side = V((-math.sin(t), 0, math.cos(t)))
    R = [(.47, 3.2), (.5, 3.46), (.6, 3.66), (.78, 3.7), (.95, 3.58), (1.06, 3.34), (1.1, 3.06), (1.07, 2.8), (1.07, 2.58), (1.17, 2.42)]
    L = spline([(r, y, 0) for r, y in R], 37)
    lo, hi = (0, 21) if seg == 0 else (18, 37)
    L = L[lo:hi]
    def wide(k):
        u = (k + lo) / 36
        return .31 * (1 - .1 * u) * (1 - max(0, u - .72) ** 1.6 * 4.6)
    def f(out):
        def g(u, v):
            k = v * (len(L) - 1)
            p = L[int(k)].lerp(L[min(int(k) + 1, len(L) - 1)], k % 1)
            q = L[min(int(k) + 1, len(L) - 1)] - L[max(int(k) - 1, 0)]
            n = V((-q.y, q.x, 0)).normalized()                 # points up and out: the pale inside of the peel
            w = wide(k) * (u * 2 - 1)
            cup = .16 * (u * 2 - 1) ** 2
            p = p + n * (out - cup)
            return d * p.x + V((0, p.y + 0, 0)) + side * w + V((0, 0, bend(p.y)))
        return g
    base(a := FL[(i, seg)])
    pale, skin = grid(f(.05), 8, 22, .05), grid(f(0), 8, 22, .055)
    add(a, pale, "Flesh", lambda co, n: np.array([1, .985, .95]), grad=.05, sharp=60)
    add(a, skin, "Peel", shade, grad=.05, sharp=60)


FL = {}


def flapper(i, seg):
    def f(a):
        FL[(i, seg)] = a
        flap(i, seg)
    return f


def limb(s):
    X, HX = .78 * s, .33 * s
    def upperarm(a):
        base(a)
        add(a, cap((X, 3.06, 0), (X, 2.42, 0), .135, .115), "Limb", shade)
        add(a, cap((X - .3 * s, 3.1, 0), (X, 3.06, 0), .15, .135, 4), "Limb", shade)
    def lowerarm(a):
        base(a)
        add(a, cap((X, 2.42, 0), (X, 1.74, 0), .118, .1), "Limb", shade)
    def hand(a, fist=False):
        base(a)
        parts = [ell((X, 1.52, 0), (.13, .2, .19)), ell((X, 1.7, 0), (.1, .12, .1))]
        if fist:
            parts += [ell((X - s * .05, 1.34, z), (.17, .13, .085)) for z in (-.14, -.02, .1)]
            parts.append(cap((X - s * .08, 1.5, -.18), (X - s * .17, 1.36, -.08), .075, .065, 3, 10))
        else:
            for z, l in ((-.14, .3), (0, .37), (.14, .31)):
                parts.append(cap((X, 1.42, z), (X - s * .02, 1.42 - l * .55, z * 1.25), .075, .07, 3, 10))
                parts.append(cap((X - s * .02, 1.42 - l * .55, z * 1.25), (X - s * .1, 1.42 - l, z * 1.25), .07, .062, 3, 10))
            parts.append(cap((X - s * .01, 1.58, -.14), (X - s * .07, 1.36, -.29), .08, .066, 4, 10))
        add(a, blend(parts, .032, 3), "Limb", shade)
    def upperleg(a):
        base(a)
        add(a, cap((HX - .05 * s, 2.0, 0), (HX, 1.13, 0), .15, .125), "Limb", shade)
    def lowerleg(a):
        base(a)
        add(a, cap((HX, 1.13, 0), (HX, .6, 0), .128, .11), "Limb", shade)
        wob = [(.12, 1.0), (.185, 1.02), (.205, .98), (.2, .92), (.185, .88), (.19, .7), (.2, .6), (.185, .5), (.17, .42), (.12, .4)]
        add(a, lathe(wob, 24), "Sock", m=T((HX, 0, 0)), sharp=60)
        for y in (.84, .755):
            add(a, tube([(HX + .193 * math.cos(t), y, .193 * math.sin(t)) for t in [2 * math.pi * k / 22 for k in range(22)]], .021, 6, closed=True, flat=1.5), "Trim", grad=0)
    foot = lambda a: sneaker(a, HX)
    return upperarm, lowerarm, hand, lambda a: hand(a, True), upperleg, lowerleg, foot


# ------------------------------------------------------------------ unlockable looks
def shades(a):
    """Flat black slabs, gold arms."""
    base(a)
    for s in (-1, 1):
        add(a, box((.47, .37, .07), .055), "Plain", "#07070A", m=T((.225 * s, 4.345, -.5), (0, s * -15, s * -4)), grad=0, glow=True, sharp=30)
        a.add(box((.2, .035, .012), .005), "Plain", "#9AA6FF", m=T((.2 * s - .05, 4.43, -.552), (0, s * -15, s * 24)), glow=True, grad=0)
        a.tube([(.45 * s, 4.43, -.42), (.56 * s, 4.45, -.02), (.5 * s, 4.4, .36)], .04, "Gold", W, sides=6, grad=0)
    a.box((0, 4.42, -.545), (.13, .06, .06), "Gold", W, bev=.015, grad=0)


def chain(a):
    """Cuban links and an iced-out banana."""
    base(a)
    n = 26
    P = []
    for k in range(n + 1):
        t = math.pi * (-.1 + 1.2 * k / n)
        sn = math.sin(t)
        P.append(V((.66 * math.cos(t), 3.36 - .62 * max(0, sn) ** 1.2, -.4 - .42 * max(0, sn) ** .7)))
    for k in range(n):
        c_ = (P[k] + P[k + 1]) / 2
        q = V((1, 0, 0)).rotation_difference((P[k + 1] - P[k]).normalized()).to_matrix().to_4x4()
        a.add(tube([(.088 * math.cos(u), .06 * math.sin(u), 0) for u in [2 * math.pi * j / 12 for j in range(12)]], .032, 6, closed=True), "Gold", W, Matrix.Translation(c_) @ q @ T((0, 0, 0), (35 if k % 2 else -35, 0, 0)), grad=.15, sharp=80)
    B_ = [(.26 * math.cos(math.radians(d)), 2.68 + .2 * math.sin(math.radians(d)), -.9) for d in [195 + 150 * k / 12 for k in range(13)]]
    a.tube(B_, [.04, .1, .125, .1, .04], "Gold", W, sides=10, grad=.15)
    rng = random.Random(3)
    for k in range(1, 12):
        for q in (-.05, .04):
            x, y, z = B_[k]
            a.add(lathe([(0, -.02), (.032, 0), (.018, .022), (0, .024)], 6), "Ice", W, T((x, y + q, z - .105), (-90, 0, 0)), grad=0, glow=True, sharp=5)


def grill(a):
    base(a)
    for k in range(5):
        x = -.085 + k * .0425
        a.box((x, 3.952, zf(x, 3.95) - .014), (.037, .05, .025), "Gold", W, bev=.008, grad=0)


def puffer(a):
    """Black bubble jacket, open, collar up."""
    base(a)
    def band(y, r, R, t0, t1):
        n = 44
        pts = [((R - .12) * math.cos(t), y, (R - .16) * math.sin(t) + bend(y)) for t in [math.radians(t0 + (t1 - t0) * k / n) for k in range(n + 1)]]
        add(a, tube(pts, [r * .6] + [r] * 9 + [r * .6], 14), "Jacket", lambda co, n: np.array([1, 1, 1]) * (1 + 1.1 * max(0, n.y) ** 3), grad=.2)
    for y, r, R in ((2.36, .155, .76), (2.63, .165, .81), (2.9, .165, .81), (3.16, .155, .76)):
        band(y, r, R, -60, 240)
    band(3.4, .15, .7, -44, 224)
    band(3.62, .13, .68, -24, 204)
    for s in (-1, 1):      # zip
        a.tube([(s * .36, 2.26, -.52), (s * .37, 2.7, -.6), (s * .38, 3.1, -.56), (s * .42, 3.42, -.42)], .028, "Gold", W, sides=6, grad=0)


def pufferarm(s):
    X = .78 * s
    def f(a):
        base(a)
        for y, r in ((3.08, .15), (2.87, .16), (2.66, .155), (2.47, .135)):
            add(a, tube([(X + .125 * math.cos(t), y, .125 * math.sin(t)) for t in [2 * math.pi * k / 22 for k in range(22)]], r, 10, closed=True), "Jacket", lambda co, n: np.array([1, 1, 1]) * (1 + 1.1 * max(0, n.y) ** 3), grad=.2)
    return f


def capback(a):
    """Fitted cap, backwards, stem through the top."""
    base(a)
    w = lambda c: V((c.x, c.y, c.z + bend(c.y)))
    add(a, lathe([(.53, 4.6), (.55, 4.66), (.545, 4.84), (.48, 5.04), (.35, 5.2), (.17, 5.31), (.1, 5.31)], 36, w), "Hat", grad=.1)
    for k in range(6):
        t = math.pi * k / 3 + .5
        a.tube([w(V((r * math.cos(t), y, r * math.sin(t)))) for r, y in ((.557, 4.66), (.552, 4.84), (.487, 5.04), (.357, 5.2), (.18, 5.31))], .012, "Gold", W, sides=5, grad=0)
    add(a, grid(lambda u, v: ((.52 + .46 * v * math.sin(math.pi * u) ** .6) * math.cos(math.radians(25 + 130 * u)) * .98, 4.66 - .07 * v, (.52 + .46 * v * math.sin(math.pi * u) ** .6) * math.sin(math.radians(25 + 130 * u)) + bend(4.66)), 22, 6, .05), "Gold", grad=.05)


def spots(a, part):
    base(a)
    rng = random.Random(5 if part == "u" else 9)
    for _ in range(15 if part == "u" else 8):
        y = rng.uniform(2.42, 3.3) if part == "u" else rng.uniform(1.75, 2.35)
        r = float(np.interp(y, [1.58, 1.78, 2.05, 2.3, 2.7, 3.05, 3.3], [.36, .49, .565, .6, .615, .6, .565]))
        t = rng.uniform(0, 6.28)
        k = 1 + .035 * math.cos(5 * t + .6)
        w = rng.uniform(.03, .12)
        add(a, ell((r * k * math.cos(t), y, r * k * math.sin(t) + bend(y)), (w, w * rng.uniform(.8, 1.7), .02), (0, 90 - math.degrees(t), 0), 2), "Plain", "#3A2416", grad=0)


B = {"N_Head": head, "N_Lids": lids, "N_UpperTorso": uppertorso, "N_LowerTorso": lowertorso}
for s, n in ((-1, "Left"), (1, "Right")):
    for k, f in zip(("UpperArm", "LowerArm", "Hand", "Fist", "UpperLeg", "LowerLeg", "Foot"), limb(s)):
        B["N_" + n + k] = f
    B["X_Sleeve" + n] = pufferarm(s)
for i in range(4):
    B["N_Flap%dA" % (i + 1)] = flapper(i, 0)
    B["N_Flap%dB" % (i + 1)] = flapper(i, 1)
B.update({"X_HeadWhole": headwhole, "X_LidsWhole": lidswhole, "X_Shades": shades, "X_Chain": chain, "X_Grill": grill, "X_Puffer": puffer, "X_Cap": capback, "X_SpotsU": lambda a: spots(a, "u"), "X_SpotsL": lambda a: spots(a, "l")})

TINT = {"Peel": "#FFD01F", "Flesh": "#FFF0C4", "Limb": "#FFC400", "Shoe": "#FFFFFF", "Sole": "#FFFFFF", "Trim": "#FF2D3A", "Sock": "#FFFFFF", "Jacket": "#17171F", "Gold": "#FFC93C"}


if __name__ == "__main__":
    pack("W4_Nana", B, cols=8)
    tints(TINT)
    def show(extras, hide=()):
        for o in bpy.context.scene.objects:
            if o.type == "MESH" and "__" in o.name:
                k = o.name.split("__")[0]
                o.location.z = -900 if (k.startswith("X_") and k not in extras) or any(h in k for h in hide) else 0
    show(())
    portrait(os.path.join(SHOTS, "W4_Nana_portrait.png"), CAMS)
    tints(dict(TINT, Shoe="#15151B", Trim="#FFC93C", Sole="#FFFFFF", Sock="#15151B", Jacket="#1B1B24", Hat="#15151B", Ice="#E8FBFF"))
    show([k for k in B if k.startswith("X_") and "Spots" not in k], ("Flap", "N_Head", "N_Lids"))
    portrait(os.path.join(SHOTS, "W4_Nana_drip.png"), CAMS)

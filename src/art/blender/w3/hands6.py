"""W6_Hands: Kevin's first-person hands. Modelled as the right hand (thumb toward -x, palm down, fingers along -z), mirrored for the left.
Materials: Skin = the part code tints, Pad = the paler palm and fingertip pads, Plain = the furry forearm (white, tinted per skin)."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from core6 import *
import kit

KNUCKLE = ((-.325, .105), (-.112, .112), (.108, .108), (.315, .096))        # x and radius: index, middle, ring, little finger


def digit(P, r, joints, n=26):
    """Plump finger along P, waisted a little at each joint, with a round full tip. Returns (mesh, joint marks, last point, last direction)."""
    P = spline(P, n)
    L = [0]
    for a, b in zip(P, P[1:]):
        L.append(L[-1] + (b - a).length)
    R = []
    for i in range(n):
        u = L[i] / L[-1]
        k = 1 - sum(.1 * math.exp(-((u - j) / .055) ** 2) for j in joints) + .07 * math.exp(-((u - .86) / .12) ** 2)
        R.append(r * k * math.sqrt(max(.02, 1 - max(0, (L[i] - (L[-1] - r)) / r) ** 2)))
    marks = []
    for j in joints:
        i = min(range(1, n - 1), key=lambda i: abs(L[i] / L[-1] - j))
        marks.append((P[i], (P[i + 1] - P[i - 1]).normalized(), r))
    k = next(i for i in range(n) if L[i] > L[-1] - r * 1.05)                  # where the tip is fullest
    return tube(P, R, 16), marks, P[k], (P[k + 1] - P[k - 1]).normalized()


def hand(kind, left):
    """Origin = the wrist. Fist: grips a bar along x whose centre is at (0, -.17, -.6), room for radius .13."""
    def f(a):
        air(a, .35, .34)
        body = [ell((0, .0, .04), (.205, .165, .2)), ell((0, .0, -.06), (.25, .175, .2)), ell((0, .0, -.2), (.33, .188, .28)), ell((-.02, .02, -.4), (.41, .175, .26)), ell((-.2, -.06, -.2), (.2, .17, .24), (0, 22, 0))]
        marks, pads = [], []
        for i, (x, r) in enumerate(KNUCKLE):
            z0 = -.5 - (.02, .05, .03, -.03)[i]
            ln = (.5, .56, .52, .43)[i]
            fan = (x + .0) * {"open": .22, "flat": .62, "fist": -.06}[kind]
            body.append(ell((x, .045, z0), (r * 1.12, r * 1.08, r * 1.25)))           # knuckle
            if kind == "flat":
                P = [(x, .02, z0 + .12), (x + fan * .3, .03, z0 - ln * .3), (x + fan * .68, .015, z0 - ln * .7), (x + fan, .03, z0 - ln)]
            elif kind == "open":
                d = (.0, .02, .05, .09)[i]
                P = [(x, .02, z0 + .12), (x + fan * .35, .035, z0 - ln * .3), (x + fan * .75, -.035 - d, z0 - ln * .7), (x + fan, -.175 - d, z0 - ln * .95)]
            else:
                P = [(x, .03, z0 + .14), (x + fan * .2, .07, z0 - .1), (x + fan * .5, -.05, z0 - .27), (x + fan * .8, -.28, z0 - .25), (x + fan, -.41, z0 - .07), (x + fan, -.36, z0 + .09)]
            bm, m, tip, d = digit(P, r, (.42, .7) if kind != "fist" else (.36, .62))
            body.append(bm)
            marks += m
            pads.append((tip, d, r))
        T_ = {"flat": [(-.2, -.03, -.1), (-.42, -.02, -.27), (-.6, -.02, -.45), (-.7, -.0, -.6)], "open": [(-.2, -.04, -.1), (-.4, -.06, -.28), (-.5, -.12, -.48), (-.47, -.18, -.66)],
              "fist": [(-.2, -.06, -.1), (-.42, -.17, -.3), (-.42, -.36, -.52), (-.22, -.5, -.66), (-.06, -.51, -.7)]}[kind]
        bm, m, tip, d = digit(T_, .122, (.62,))
        body.append(bm)
        marks += m
        pads.append((tip, d, .118))
        def skin(co, n):
            k = 0
            for p, t, r in marks:
                q = co - p
                if q.length < r * 1.5:
                    k = max(k, math.exp(-(q.dot(t) / .034) ** 2) * clamp_(.35 + n.y))      # soft creases on the back of the joints
            return np.array([1, 1 - .05 * k, 1 - .08 * k]) * (1 - .13 * k)
        a.add(melt(body, .0215, 8, 2300), "Skin", skin, sharp=85, grad=.05)
        tone = lambda co, n: np.array([1, .985, .97])
        for tip, d, r in pads:                                                       # fingertip pads sit on the palm side of each tip
            if kind == "fist":
                continue
            s = V((1, 0, 0)) - d * d.x
            dn = d.cross(s.normalized())
            dn = dn if dn.y < 0 else -dn
            M = Matrix((s.normalized(), dn, s.normalized().cross(dn))).transposed().to_4x4()
            a.add(orb(8, 5), "Pad", tone, Matrix.Translation(tip + dn * r * .86) @ M @ scl(r * .7, r * .26, r * .85), sharp=85, grad=0)
        for x, y, z, rx, rz, yaw in ((-.17, -.17, -.2, .15, .17, 20), (.13, -.145, -.17, .15, .15, 0), (0, -.135, -.43, .31, .085, 4))[:2 if kind == "fist" else 3]:      # thumb mound, heel, knuckle pad
            a.add(orb(14, 5), "Pad", tone, T((x, y, z), (0, yaw, 0)) @ scl(rx, .062, rz), sharp=85, grad=0)
        if left:
            xform(a, scl(-1, 1, 1))
    return f


clamp_ = lambda x: max(0.0, min(1.0, x))


def arm(left):
    """Elbow at the origin, wrist at z -2.6. Fur tufts lap over the wrist."""
    def f(a):
        air(a, .5, .3)
        R = curve((0, .34), (.35, .4), (.9, .385), (1.6, .31), (2.15, .25), (2.45, .235))
        N = 26
        ring = lambda z, k=1.0: [V((R(z) * 1.08 * k * cos(q) + .03 * sin(z * 1.3), R(z) * .94 * k * sin(q) - .02 * sin(z * 1.2), -z)) for q in [2 * pi * i / N for i in range(N)]]
        rows = [ring(0, .35), ring(0, .72), ring(.04, .93)] + [ring(.12 + 2.3 * k / 11) for k in range(12)] + [ring(2.46, .8)]
        for p in rows[0]:
            p.z = .13
        for p in rows[1]:
            p.z = .09
        a.add(loft(rows), "Plain", lambda co, n: np.ones(3) * (.93 + .05 * n.y), sharp=85, grad=0)
        def cuff(z0, L, flare, n, phase):
            """Sleeve of fur ending in pointed locks."""
            N = n * 6
            rows = []
            for j in range(6):
                row = []
                for i in range(N):
                    q = 2 * pi * i / N
                    u = (i / 6 + phase) % n
                    l = L * (.5 + .5 * (1 - abs(2 * (u % 1) - 1)) * (1, .72, .9)[int(u) % 3])
                    z, o = ((z0, -.05), (z0 + .02, .004), (z0 + l * .55, .035 + flare * .55), (z0 + l, flare), (z0 + l, flare - .03), (z0 + l * .5, -.03))[j]
                    k = R(min(z, 2.45)) + o
                    row.append(V((k * 1.08 * cos(q) + .03 * sin(z * 1.3), k * .94 * sin(q) - .02 * sin(z * 1.2), -z)))
                rows.append(row)
            a.add(loft(rows, closed=True), "Plain", lambda co, n: np.ones(3) * (.82 + .18 * clamp_((-co.z - z0) / L * 1.3)), sharp=70, grad=0)
        cuff(2.05, .55, .05, 8, .5)
        cuff(1.78, .5, .075, 8, 0)
        for q, z, l in ((.75, 1.18, .5), (1.7, 1.0, .52), (2.6, 1.2, .48), (1.2, .5, .5), (2.2, .42, .5)):            # locks on the upper side, where the camera sees them
            d = V((cos(q), sin(q), 0))
            b = V((R(z) * 1.08 * cos(q), R(z) * .94 * sin(q), -z))
            P = spline([b - d * .14 + V((0, 0, .1)), b - d * .02 - V((0, 0, l * .3)), b + d * .045 - V((0, 0, l * .7)), b + d * .06 - V((0, 0, l))], 8)
            a.add(blade([p * 10 for p in P], [.9, 1.25, .75, .04], [.5, .6, .4, .05], V((-sin(q), cos(q), 0)), 0, 0, 10), "Plain", lambda co, n: np.ones(3) * (.84 + .16 * clamp_((-co.z - z) / l * 1.2)), scl(.1, .1, .1), sharp=85, grad=0)      # blade() works in studs, hence the x10
        if left:
            xform(a, scl(-1, 1, 1))
        lo = min(v.co.z for _, bm, _, _ in a.parts for v in bm.verts)
        xform(a, scl(1, 1, 2.6 / -lo))
    return f


B = {}
for s, l in (("R", False), ("L", True)):
    B["H_Arm" + s] = arm(l)
    for k in ("Open", "Fist", "Flat"):
        B["H_" + k + s] = hand(k.lower(), l)

if __name__ == "__main__":
    kit.sheet, kit.Asset = sheet, Toy
    pack("W6_Hands", B, cols=8)

"""W6_Core: the things every world shares (bunch, lids, trial clock, slide sign, laptop, spitter, totem, clam), the new enemies and the cart.
Emblems are drawn once as 2D distance fields and raised with decal(), so a banana on a button and a banana on a totem are the same banana."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import kit, peel
from mathutils.geometry import delaunay_2d_cdt
from peel import ell, blend
from life import mixc, fin

WHITE, INK, CREAM = "#FFFFFF", "#1B1714", "#FFF1D6"
BAN, BANLO, BANDK = "#FFD21F", "#F29A12", "#4A2C18"
BRASS, BRASSD, RED, TEAL = "#EDB548", "#B87A2C", "#E5352C", "#14988F"
WOOD, WOODL, WOODD = "#C98B4C", "#E0A968", "#8A5730"
STONE, STONED = "#B4ABBC", "#7F7690"
rad, cos, sin, pi = math.radians, math.cos, math.sin, math.pi


# ------------------------------------------------------------------ placement
def air(a, ao=2.0, amt=.4):
    a.ao, a.ao_amt, a.ground = ao, amt, False


def scl(*s):
    return Matrix.Diagonal((*s, 1))


def aim(d, up=(0, 1, 0)):
    """Turns `up` toward d."""
    return V(up).rotation_difference(V(d).normalized()).to_matrix().to_4x4()


def xform(a, M, first=0):
    """Moves everything added so far (from part `first`); colour functions keep seeing the old coordinates."""
    inv = M.inverted()
    for i in range(first, len(a.parts)):
        mat, bm, col, o = a.parts[i]
        bmesh.ops.transform(bm, matrix=M, verts=bm.verts[:])
        if callable(col):
            a.parts[i] = (mat, bm, lambda co, n, f=col: f(inv @ co, n), o)


class Toy(Asset):
    def finish(self):
        """Every loose island becomes its own part: kit decides inside/outside per part."""
        parts, self.parts = self.parts, []
        for mat, bm, col, o in parts:
            left, isles = set(bm.verts), []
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
                isles.append(isle)
            for isle in isles[1:]:
                new = bmesh.new()
                m = {v: new.verts.new(v.co) for v in isle}
                for f in {f for v in isle for f in v.link_faces}:
                    new.faces.new([m[v] for v in f.verts])
                self.parts.append((mat, new, col, o))
            if len(isles) > 1:
                bmesh.ops.delete(bm, geom=[v for isle in isles[1:] for v in isle], context="VERTS")
            self.parts.append((mat, bm, col, o))
        return super().finish()


def fit(a, size, bottom=False):
    """Scales to exactly `size` and centres on the origin (or stands on it)."""
    P = [v.co for _, bm, _, _ in a.parts for v in bm.verts]
    lo, hi = [min(p[i] for p in P) for i in range(3)], [max(p[i] for p in P) for i in range(3)]
    k = [size[i] / (hi[i] - lo[i]) for i in range(3)]
    off = [-(lo[i] + hi[i]) / 2 * k[i] for i in range(3)]
    if bottom:
        off[1] = -lo[1] * k[1]
    xform(a, Matrix.Translation(off) @ scl(*k))


# ------------------------------------------------------------------ solids
def loft(rings, closed=False):
    """Skins rings of equal length; both ends are capped, or joined to each other."""
    bm = bmesh.new()
    R = [[bm.verts.new(p) for p in r] for r in rings]
    n = len(R[0])
    for i in range(len(R) if closed else len(R) - 1):
        A, B = R[i], R[(i + 1) % len(R)]
        for k in range(n):
            bm.faces.new((A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]))
    if not closed:
        for r in (R[0], R[-1]):
            c = bm.verts.new(sum((v.co for v in r), V((0, 0, 0))) / n)
            for k in range(n):
                bm.faces.new((r[k], r[(k + 1) % n], c))
    return bm


def rrect(w, d, r, y, cx=0, cz=0, arc=4, side=3):
    """Rounded rectangle in XZ at height y."""
    P = []
    for q, (sx, sz) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        c = V((cx + sx * (w / 2 - r), y, cz + sz * (d / 2 - r)))
        P += [c + V((r * cos(t), 0, r * sin(t))) for t in [pi / 2 * (q + k / arc) for k in range(arc + 1)]]
        sx, sz = ((-1, 1), (-1, -1), (1, -1), (1, 1))[q]
        e = V((cx + sx * (w / 2 - r), y, cz + sz * (d / 2 - r))) + V((r * cos(pi / 2 * (q + 1)), 0, r * sin(pi / 2 * (q + 1))))
        P += [P[-1].lerp(e, k / side) for k in range(1, side)]
    return P


def orb(seg=24, k=12):
    return dome(pi, seg=seg, k=k)


def dome(ang, R=1.0, seg=22, k=5, inner=.9):
    """Cap of a unit ball round +Y, `ang` from the pole; closed underneath."""
    P = [(R * sin(ang * i / k), R * cos(ang * i / k)) for i in range(k + 1)]
    P[0] = (0, R)
    if ang < 3.1:
        P += [(inner * sin(ang), inner * cos(ang)), (0, inner * cos(ang))]
    else:
        P[-1] = (0, -R)
    return lathe(P, seg)


def blade(P, W, th, side, cup=0.0, rib=0.0, sides=14):
    """Fat leaf along P: oval section W wide, th thick, `side` = its width direction."""
    P, side = [V(p) for p in P], V(side).normalized()
    n = len(P)
    W = [max(.04, p.x) for p in spline([(w, 0, 0) for w in W], n)] if hasattr(W, "__len__") else [W] * n
    th = lerpr(th, n)
    rings = []
    for i in range(n):
        t = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized()
        N = side.cross(t).normalized()
        rings.append([P[i] + side * (W[i] * cos(q)) + N * (th[i] * sin(q) + cup * W[i] * cos(q) ** 2 + (rib if abs(cos(q)) < .12 and sin(q) > 0 else 0) * min(1, W[i]))
                      for q in [2 * pi * k / sides for k in range(sides)]])
    return loft(rings)


def thin(bm, tris):
    """Decimates to about `tris` triangles."""
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    n = len(bm.faces)
    if n <= tris:
        return bm
    me = bpy.data.meshes.new("d")
    bm.to_mesh(me)
    ob = bpy.data.objects.new("d", me)
    bpy.context.scene.collection.objects.link(ob)
    m = ob.modifiers.new("d", "DECIMATE")
    m.ratio = tris / n
    out = bmesh.new()
    out.from_mesh(bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())))
    bpy.data.objects.remove(ob)
    return out


def melt(bms, vox, smooth=4, tris=2000):
    return thin(blend(bms, vox, smooth), tris)


def cutball(c, r, co, no, sub=3):
    """Ellipsoid, the part on the +no side of co cut away flat."""
    bm = ell(c, r, sub=sub)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no, clear_outer=True)
    bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary])
    return bm


def spot(a, p, n, r, col, mat="Plain", th=.1, stretch=1.0):
    a.add(orb(14, 4), mat, col, Matrix.Translation(p) @ aim(n) @ scl(r, th, r * stretch), sharp=80, grad=0)


def eyeball(a, c, r, rot=(0, 0, 0), look=(0, 0), pupil=30, iris=None, lid=None, cut=.15, tilt=0, flat=.8, mat="Plain"):
    """Looks along -z. look = where the pupil sits; lid = colour, its edge at height `cut`, tilt > 0 tips it toward -x."""
    m = T(c, rot) @ scl(r, r, r * flat)
    a.add(orb(20, 9), mat, WHITE, m, sharp=80, grad=0, glow=True)
    d = V((look[0], look[1], -1)).normalized()
    if iris:
        a.add(dome(rad(iris[1]), 1.025, 18, 3, .95), mat, iris[0], m @ aim(d), sharp=60, grad=0, glow=True)
    a.add(dome(rad(pupil), 1.045, 18, 3, .95), mat, INK, m @ aim(d), sharp=60, grad=0, glow=True)
    h = d + V((.011 * pupil, .013 * pupil, 0))
    a.add(dome(rad(pupil * .34), 1.065, 12, 2, .95), mat, WHITE, m @ aim(h), sharp=60, grad=0, glow=True)
    if lid:
        a.add(dome(math.acos(cut), 1.085, 24, 6, 1.0), mat, lid, m @ T(r=(-6, 0, tilt)), sharp=60, grad=.05)


def curve(*pts):
    """Smooth 1D function through (x, y) pairs."""
    S = spline([(x, y, 0) for x, y in pts], 120)
    X, Y = [p.x for p in S], [p.y for p in S]
    return lambda x: float(np.interp(x, X, Y))


# ------------------------------------------------------------------ emblems: 2D distance fields, u right, v up
def circ(x, y, r):
    return lambda u, v: np.hypot(u - x, v - y) - r


def oval(x, y, rx, ry, rot=0):
    c, s = cos(rad(rot)), sin(rad(rot))
    return lambda u, v: (np.hypot(((u - x) * c + (v - y) * s) / rx, (-(u - x) * s + (v - y) * c) / ry) - 1) * min(rx, ry)


def rbox(x, y, w, h, r=.1, rot=0):
    c, s = cos(rad(rot)), sin(rad(rot))
    def f(u, v):
        p, q = np.abs((u - x) * c + (v - y) * s) - w / 2 + r, np.abs(-(u - x) * s + (v - y) * c) - h / 2 + r
        return np.hypot(np.maximum(p, 0), np.maximum(q, 0)) + np.minimum(np.maximum(p, q), 0) - r
    return f


def line(pts, r, n=None):
    """Stroke through pts (smoothed when n is given), radii interpolated."""
    P = [(p.x, p.y) for p in spline([(x, y, 0) for x, y in pts], n)] if n else pts
    R = lerpr(r, len(P))
    def f(u, v):
        d = 1e9
        for (ax, ay), (bx, by), ra, rb in zip(P, P[1:], R, R[1:]):
            L = max((bx - ax) ** 2 + (by - ay) ** 2, 1e-9)
            t = np.clip(((u - ax) * (bx - ax) + (v - ay) * (by - ay)) / L, 0, 1)
            d = np.minimum(d, np.hypot(u - ax - t * (bx - ax), v - ay - t * (by - ay)) - ra - t * (rb - ra))
        return d
    return f


def poly(pts, r=0.0):
    def f(u, v):
        d, sgn = np.full(np.shape(u), 1e9), np.ones(np.shape(u))
        for i in range(len(pts)):
            (ax, ay), (bx, by) = pts[i], pts[i - 1]
            ex, ey, wx, wy = bx - ax, by - ay, u - ax, v - ay
            t = np.clip((wx * ex + wy * ey) / (ex * ex + ey * ey), 0, 1)
            d = np.minimum(d, np.hypot(wx - ex * t, wy - ey * t))
            a, b, c = v >= ay, v < by, ex * wy > ey * wx
            sgn = np.where((a & b & c) | (~a & ~b & ~c), -sgn, sgn)
        return sgn * d - r
    return f


def U(*F):
    return lambda u, v: np.minimum.reduce([f(u, v) for f in F])


def melt2(k, *F):
    def f(u, v):
        d = F[0](u, v)
        for g in F[1:]:
            e = g(u, v)
            h = np.clip(.5 + .5 * (e - d) / k, 0, 1)
            d = e + (d - e) * h - k * h * (1 - h)
        return d
    return f


def cut(f, *G):
    return lambda u, v: np.maximum(f(u, v), -U(*G)(u, v))


def both(f, g):
    return lambda u, v: np.maximum(f(u, v), g(u, v))


def grow(f, d):
    return lambda u, v: f(u, v) - d


def at(f, x=0, y=0, s=1.0, rot=0):
    c, q = cos(rad(rot)), sin(rad(rot))
    return lambda u, v: f(((u - x) * c + (v - y) * q) / s, (-(u - x) * q + (v - y) * c) / s) * s


def outline(f, half, h, tol):
    """Contours of f = 0 inside +-half, filled side on the left."""
    hx, hy = half if hasattr(half, "__len__") else (half, half)
    X, Y = np.meshgrid(np.arange(-hx, hx + h, h), np.arange(-hy, hy + h, h), indexing="ij")
    D = f(X, Y)
    D = np.where(np.abs(D) < 1e-9, 1e-9, D)
    S = D < 0
    nxt, pt = {}, {}
    mixed = S[:-1, :-1].astype(int) + S[1:, :-1] + S[1:, 1:] + S[:-1, 1:]
    for i, j in np.argwhere((mixed > 0) & (mixed < 4)):
        c = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
        ex, en = [], []
        for k in range(4):
            p, q = c[k], c[(k + 1) % 4]
            if S[p] != S[q]:
                key = (min(p, q), max(p, q))
                t = D[p] / (D[p] - D[q])
                pt[key] = (X[p] + t * (X[q] - X[p]), Y[p] + t * (Y[q] - Y[p]))
                (ex if S[p] else en).append((k, key))
        for k, key in ex:
            nxt[key] = min(en, key=lambda e: (k - e[0]) % 4)[1]
    def rdp(P):
        if len(P) < 3:
            return P
        a, b = np.array(P[0]), np.array(P[-1])
        Q, d = np.array(P[1:-1]), b - a
        e = np.abs((Q[:, 0] - a[0]) * d[1] - (Q[:, 1] - a[1]) * d[0]) / max(np.hypot(*d), 1e-9)
        k = int(e.argmax())
        return rdp(P[:k + 2])[:-1] + rdp(P[k + 1:]) if e[k] > tol else [P[0], P[-1]]
    loops = []
    while nxt:
        k0 = k = next(iter(nxt))
        L = []
        while k in nxt:
            L.append(pt[k])
            k = nxt.pop(k)
        m = max(range(len(L)), key=lambda i: math.dist(L[0], L[i]))
        L = rdp(L[:m + 1])[:-1] + rdp(L[m:] + L[:1])[:-1]
        if len(L) > 2:
            loops.append(L)
    return loops


def decal(f, half, depth, bev=.06, h=None, tol=None, cuts=0, round_=2):
    """Raises the emblem f: z = 0 (back) .. depth (front, toward +z), with a rounded front edge. half = search box."""
    big = max(half) if hasattr(half, "__len__") else half
    h, tol = h or big / 70, tol or big / 450
    loops = outline(f, half, h, tol)
    e = h * .5
    prof = [(0, 0), (0, depth - bev)] + [(bev * (1 - cos(pi / 2 * k / round_)), depth - bev + bev * sin(pi / 2 * k / round_)) for k in range(1, round_ + 1)]
    bm = bmesh.new()
    caps = [[], []]
    for L in loops:
        u, v = np.array([p[0] for p in L]), np.array([p[1] for p in L])
        gx, gy = f(u + e, v) - f(u - e, v), f(u, v + e) - f(u, v - e)
        g = np.maximum(np.hypot(gx, gy), 1e-9)
        R = [[bm.verts.new((x - d * a, y - d * b, z)) for x, y, a, b in zip(u, v, gx / g, gy / g)] for d, z in prof]
        for A, B in zip(R, R[1:]):
            for k in range(len(L)):
                bm.faces.new((A[k], A[(k + 1) % len(L)], B[(k + 1) % len(L)], B[k]))
        caps[0].append(R[0])
        caps[1].append(R[-1])
    for lst in caps:
        flat = [w for r in lst for w in r]
        P, E, b = [w.co.xy for w in flat], [], 0
        for r in lst:
            E += [(b + k, b + (k + 1) % len(r)) for k in range(len(r))]
            b += len(r)
        Q, _, F, orig, _, _ = delaunay_2d_cdt(P, E, [], 0, 1e-7)
        W = [flat[o[0]] if o else None for o in orig]                      # None: a point the filler added where edges cross
        for t in F:
            x, y = sum((Q[i] for i in t), V((0, 0))) / 3
            odd = sum((P[i].y > y) != (P[j].y > y) and x < (P[j].x - P[i].x) * (y - P[i].y) / (P[j].y - P[i].y) + P[i].x for i, j in E) % 2
            if odd:                                                        # inside an outline and not inside a hole
                for i in t:
                    W[i] = W[i] or bm.verts.new((*Q[i], flat[0].co.z))
                bm.faces.new([W[i] for i in t])
    if cuts:
        for ax in (0, 1):
            lo, hi = min(v.co[ax] for v in bm.verts), max(v.co[ax] for v in bm.verts)
            n = int((hi - lo) / cuts) + 1
            for k in range(1, n):
                co, no = [0, 0, 0], [0, 0, 0]
                co[ax], no[ax] = lo + (hi - lo) * k / n, 1
                bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no)
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
    return bm


FRONT = T(r=(0, 180, 0))          # emblem space -> facing -z, not mirrored
FLAT = T(r=(-90, 180, 0))         # emblem space -> lying face up, its top toward +z, read from the -z side
UP = T(r=(-90, 0, 0))             # lying face up, its top toward -z, read from the +z side


def warp(bm, f):
    for v in bm.verts:
        v.co = V(f(v.co))
    return bm


def banana2(s=1.0):
    """Fat crescent, stem at the upper right, about 3 x 2.6."""
    arc = lambda R, q0, q1: [(.05 + R * cos(rad(q)), .78 + R * sin(rad(q))) for q in range(q0, q1, 10)]
    body = melt2(.1, line(arc(1.4, 194, 345), [.12, .42, .6, .66, .66, .58, .42, .24]), line([(1.4, .5), (1.62, 1.12)], [.18, .22]))
    return at(cut(body, line(arc(1.3, 208, 330), [.02, .05, .05, .02])), s=s)


def star2(r=1.5, k=.52, soft=.18):
    r -= soft
    return poly([(r * (1 if i % 2 == 0 else k) * sin(pi * i / 5), r * (1 if i % 2 == 0 else k) * cos(pi * i / 5)) for i in range(10)], soft)


def skull2():
    """Round, buck-toothed, about 3 x 3.2."""
    head = melt2(.25, oval(0, .35, 1.5, 1.28), rbox(0, -.95, 1.55, 1.1, .3))
    return cut(head, oval(-.62, .15, .42, .48, 12), oval(.62, .15, .42, .48, -12), poly([(-.13, -.5), (.13, -.5), (0, -.28)], .06),
               rbox(-.27, -1.3, .1, .62, .05), rbox(.27, -1.3, .1, .62, .05))


def leaf2():
    """Broad leaf with the veins cut out, about 2.6 x 3.6."""
    b = both(circ(-.95, .25, 2.2), circ(.95, .25, 2.2))
    veins = [line([(0, -1.5), (0, 1.35)], [.11, .05])] + [line([(0, y), (s * .8, y + .5)], [.08, .04]) for y in (-.75, -.05, .6) for s in (-1, 1)]
    return U(cut(b, *veins), line([(0, -1.62), (.12, -2.1)], [.14, .2]))


def slider2(crate=True):
    """The slide pictogram: Kevin, feet first, no expression. Inside +-4.5 x +-3."""
    head = melt2(.1, circ(-1.75, .95, .95), circ(-2.72, .85, .42), circ(-.8, .85, .42), oval(-1.72, .52, 1.0, .62))
    hair = melt2(.07, *[circ(x, y, r) for x, y, r in ((-2.4, 1.78, .38), (-1.95, 2.1, .42), (-1.45, 2.1, .42), (-1.02, 1.78, .38), (-1.7, 1.82, .5))])
    face = [both(circ(-2.02, .86, .27), lambda u, v: v - .9 - .15 * (u + 2.02)), both(circ(-1.34, .86, .27), lambda u, v: v - .9 + .15 * (u + 1.34)), line([(-2.15, .3), (-1.2, .3)], .065)]
    body = melt2(.2, line([(-1.55, -.35), (-.75, -1.45)], [.55, .6]), line([(-.7, -1.5), (.45, -1.62), (1.35, -1.62)], [.42, .32, .28]),
                 line([(-.6, -1.2), (.4, -.75), (1.3, -.62)], [.4, .31, .27]))
    shoes = U(rbox(1.62, -1.5, .5, 1.05, .22, 8), rbox(1.62, -.42, .5, 1.05, .22, 8))
    arm = line([(-1.25, -.35), (-.35, -.05), (.1, .85)], [.26, .22, .25], 12)
    tail = line([(-1, -1.75), (-2, -2.05), (-2.95, -1.8), (-3.2, -1.05), (-2.65, -.72), (-2.35, -1.1)], [.2, .17], 22)
    kevin = U(cut(U(cut(head, grow(hair, .09)), hair), *face), cut(U(body, arm), grow(head, .1)), cut(shoes, rbox(1.45, -.96, 2, .09, .02)), cut(tail, grow(body, .09)))
    if not crate:
        return U(kevin, line([(-3.75, 1.5), (-3.2, 1.5)], .11), line([(-3.95, .6), (-3.45, .6)], .11), line([(-3.9, -.3), (-3.1, -.3)], .11),
                 rbox(2.55, -.1, .34, .85, .07, 62), rbox(2.45, -2.0, .34, .8, .07, -58), rbox(2.75, -1.05, .34, .9, .07, 86))
    box_ = at(cut(rbox(0, 0, 2.15, 2.15, .14), poly([(-.74, .74), (.36, .74), (-.74, -.36)], .03), poly([(.74, -.74), (-.36, -.74), (.74, .36)], .03)), 3.2, -1.28, rot=-9)
    bits = U(rbox(2.1, .45, .3, 1.0, .06, -38), rbox(3.1, 1.0, .34, 1.15, .06, 20), rbox(4.05, .75, .28, .85, .06, -55), rbox(2.5, 1.75, .26, .5, .06, 50), rbox(3.75, 1.95, .26, .45, .06, 10))
    speed = U(line([(-4.2, 1.75), (-3.25, 1.75)], .12), line([(-4.4, .95), (-3.5, .95)], .12), line([(-4.2, .15), (-2.9, .15)], .12))
    return U(kevin, box_, bits, speed, line([(-4.3, -2.6), (4.25, -2.6)], .09))


# ------------------------------------------------------------------ bananas
PENT = lambda u, q: .5 + .5 * (.87 / cos((q % (2 * pi / 5)) - pi / 5))


def finger(a, P, R, m=None, n=22, sides=15, hue=0.0, tip=True):
    """One fat banana down the path P (neck first): five soft edges, green at the neck, gold toward the dark tip."""
    P = spline(P, n)
    a0 = len(a.parts)
    def col(co, nn):
        t = min(range(n), key=lambda i: (P[i] - co).length_squared) / (n - 1)
        c = mixc("#D3CF35", BAN, t / .13) if t < .13 else mixc(BAN, BANLO, max(0, t - .4) / .75)
        return c * (1 + hue) * (.9 + .1 * max(-.6, nn.y))
    a.add(tube(P, R, sides, wob=PENT), "Plain", col, sharp=75, grad=.04)
    if tip:
        d = (P[-1] - P[-2]).normalized()
        a.add(tube([P[-1] - d * .1, P[-1] + d * .12, P[-1] + d * .2], [R[-1] * 1.0, R[-1] * .98, R[-1] * .62], max(6, sides // 2)), "Plain", BANDK, sharp=50, grad=0)
    if m is not None:
        xform(a, m, a0)


def bunch(a, lod=0, m=None):
    a0 = len(a.parts)
    n, sides = ((24, 15), (9, 5))[lod]
    for i, (az, k, dy) in enumerate(((-112, .97, .06), (-58, 1.03, .0), (-3, 1.07, -.12), (53, 1.0, .05), (108, 1.04, -.02))):
        o = V((sin(rad(az)), 0, -cos(rad(az))))
        P = [o * (r * k) + V((0, y + dy * (1.5 - y) / 3, 0)) for r, y in ((.3, 1.62), (.86, 1.12), (1.22, .1), (1.5, -1.0), (2.15, -1.78), (2.78, -1.82))]
        finger(a, P, [.34, .52, .74, .84, .86, .8, .64, .42, .2], n=n, sides=sides, hue=(.02, -.03, 0, -.02, .02)[i], tip=True)
    bark = lambda co, nn: rgb("#D9B27A") if nn.y > .8 and co.y > 2.5 else mixc("#8A8A32", "#7A4A22", (co.y - 1.1) / .7)
    sg = 12 if lod == 0 else 6
    a.add(loft([[V((dx + r * cos(q) * (1 + .06 * cos(3 * q)), y, dz + r * .9 * sin(q))) for q in [2 * pi * k / sg for k in range(sg)]] for r, y, dx, dz in
                ((.5, 1.0, 0, 0), (.74, 1.4, 0, 0), (.66, 1.8, .02, .03), (.46, 2.15, .06, .1), (.47, 2.5, .13, .18), (.58, 2.72, .17, .22), (.5, 2.8, .18, .23))]), "Plain", bark, sharp=50, grad=.05)
    if lod == 0:
        a.add(blade(spline([(.3, 1.95, .1), (.95, 2.5, .0), (1.65, 2.45, -.1), (2.1, 1.95, -.15)], 12), [.07, .34, .46, .4, .06], [.05, .09, .09, .05], (.1, .1, 1), -.22, .05), "Plain",
              lambda co, nn: mixc("#2F8F3A", "#8FD14A", (co.x - .3) / 1.7), sharp=70)
    if m is not None:
        xform(a, m, a0)


def k_bunch(a):
    air(a, 1.6, .42)
    bunch(a)
    for _, bm, _, _ in a.parts:
        bm.normal_update()
    skin = min((BVHTree.FromBMesh(bm).ray_cast(V((.0, -.15, -5)), V((0, 0, 1))) for _, bm, _, _ in a.parts), key=lambda h: h[3] if h[0] else 99)
    for r, c, th in ((.34, RED, .1), (.17, CREAM, .13)):                     # the sticker, flat on the front banana
        n = skin[1] if skin[1].z < 0 else -skin[1]
        spot(a, skin[0] - n * .045, n, r, c, th=th)
    fit(a, (5.4, 5, 5.4 * .83))


def k_banana(a):
    air(a, 1.2, .35)
    P = [V((1.02 - 1.35 * cos(rad(q)), 1.3 * sin(rad(q)), 0)) for q in range(62, -70, -11)]
    finger(a, P, [.2, .34, .5, .58, .6, .58, .5, .34, .15], n=22)
    d = (P[0] - P[1]).normalized()
    a.add(tube([P[0] - d * .12, P[0] + d * .2, P[0] + d * .42], [.2, .15, .2], 10), "Plain", lambda co, n: rgb("#D9B27A") if n.dot(d) > .85 else rgb("#8B6A2A"), sharp=50, grad=0)
    fit(a, (1.55, 2.6, 1.2))


def pile(a):
    """Bunches lying on a mound, stems up the slope. 8 x 8 x 10."""
    a.ao, a.ao_amt = 2.0, .3
    a.add(cutball((0, 1.6, 0), (3.0, 5.0, 3.9), (0, .05, 0), (0, -1, 0), 2), "Plain", "#A8660E")
    rng = random.Random(6)
    n = 24
    for i in range(n):
        y = .06 + .94 * (i + .5) / n
        t = i * 2.39996
        h = math.sqrt(1 - y * y)
        nn = V((h * cos(t), y * .8, h * sin(t))).normalized()
        p = V((3.0 * h * cos(t), .7 + 5.1 * y, 3.9 * h * sin(t)))
        up = (V((0, 1, 0)) - nn * nn.y + nn * .45 + V((rng.uniform(-.35, .35), 0, rng.uniform(-.35, .35)))).normalized() if y < .93 else V((.1, 1, .1)).normalized()
        f = (nn - up * nn.dot(up)).normalized() if y < .93 else V((0, 0, -1))
        x = up.cross(-f).normalized()
        R = Matrix((x, up, -f)).transposed().to_4x4()
        bunch(a, 1, Matrix.Translation(p) @ R @ scl(*[rng.uniform(.62, .72)] * 3))
    fit(a, (8, 8, 10), True)


# ------------------------------------------------------------------ lids and buttons
def k_lid(a):
    """Hinge at the origin, disc over z -10.4 .. 0."""
    a.ao = 2.5
    Z = -5.2
    a.lathe([(0, .12), (3.9, .12), (4.1, 0), (4.95, 0), (5.2, .18), (5.2, .5), (5.05, .66), (4.3, .7), (4.2, .62), (0, .62)], "Bronze", BRASS, p=(0, 0, Z), seg=44)
    hy = lambda r: .52 + .44 * math.sqrt(max(0, 1 - (r / 4.35) ** 2))
    a.lathe([(0, hy(0))] + [(r, hy(r)) for r in (1.2, 2.2, 3.1, 3.7, 4.05)] + [(4.12, .5), (0, .5)], "Plain", lambda co, n: mixc("#C4211F", "#F2453A", (co.y - .5) / .45), p=(0, 0, Z), seg=44, sharp=50, grad=0)
    for k in range(10):
        t = 2 * pi * (k + .5) / 10
        a.lathe([(0, 0), (.36, 0), (.36, .12), (.22, .25), (0, .27)], "Bronze", BRASSD, p=(4.65 * cos(t), .62, Z + 4.65 * sin(t)), seg=10)
    bar = rbox(0, -.75, 5.2, .95, .3)
    arrow = U(poly([(-1.7, .75), (1.7, .75), (0, 2.55)], .28), rbox(0, -.6, 1.15, 3.9, .25))
    bend = lambda c: (-c.x, hy(math.hypot(c.x, c.y)) - .05 + c.z, Z + c.y)
    a.add(warp(decal(U(bar, cut(arrow, grow(bar, .26))), 3.3, .22, .07, cuts=1.0), bend), "Plain", "#FFF4DC", sharp=40, glow=True)
    P = spline([(-1.15, .5, Z - 4.0), (-1.1, 1.15, Z - 4.1), (0, 1.35, Z - 4.15), (1.1, 1.15, Z - 4.1), (1.15, .5, Z - 4.0)], 16)
    a.tube(P, .24, "Bronze", BRASS, sides=9)
    for s in (-1, 1):
        a.lathe([(0, 0), (.42, 0), (.4, .16), (0, .2)], "Bronze", BRASSD, p=(s * 1.15, .62, Z - 4.0), seg=12)
        a.box((s * 1.25, .42, -.35), (.9, .5, 1.1), "Bronze", BRASSD, bev=.15)          # straps back to the hinge


def k_lidhinge(a):
    air(a, 1.2)
    a.box((0, -.25, .42), (4, 1.1, .76), "Bronze", BRASS, bev=.2)
    for x, w, c in ((-1.5, .96, BRASS), (-.5, .96, BRASSD), (.5, .96, BRASSD), (1.5, .96, BRASS)):
        a.cyl((x - w / 2, 0, 0), (x + w / 2, 0, 0), .8 if c == BRASS else .7, "Bronze", c, seg=20, bev=.12)
    for s in (-1, 1):
        a.ball((s * 1.9, 0, 0), (.1, .36, .36), "Bronze", BRASSD, sub=2)


def ticks(a, m, r0, r1, n=12, w=.2, h=.1):
    """Dial marks round +Y, every third one fat."""
    for k in range(n):
        L = r1 - r0
        b = k % 3 == 0
        a.add(box((w * (1.7 if b else 1), h, L if b else L * .6), 0), "Plain", "#3A2B22", m @ T(r=(0, 360 * k / n, 0)) @ T((0, 0, r1 - (L if b else L * .6) / 2)), grad=0)


def clockbase(a):
    """Brass stopwatch on its back. The button drops into the well: r 3.75, floor y 0.5."""
    a.ao = 2.0
    a.lathe([(0, 0), (4.5, 0), (4.85, .12), (5, .5), (5, 1.25), (4.86, 1.62), (4.95, 1.75), (4.9, 1.95), (4.72, 2), (4.55, 1.95), (4.5, 1.75), (4.4, 1.7), (3.95, 1.7), (3.92, 1.85), (3.82, 1.9), (3.72, 1.82), (3.7, .5), (0, .5)], "Bronze",
            lambda co, n: rgb("#5A3A1E") if math.hypot(co.x, co.z) < 3.73 else rgb(BRASS), seg=48)
    a.lathe([(4.5, 1.6), (4.5, 1.76), (3.94, 1.76), (3.94, 1.6), (4.5, 1.6)], "Plain", CREAM, seg=48, glow=True)
    ticks(a, T((0, 1.78, 0)), 3.99, 4.46, 24, .12)
    for az, w, L in ((0, .98, 1.6), (-40, .55, .85), (40, .55, .85)):                      # crown and pushers, away from the player
        m = T(r=(0, az, 0)) @ T((0, 1, 4.8)) @ T(r=(90, 0, 0))
        a.add(lathe([(0, 0), (w * .55, 0), (w * .55, L * .45), (w, L * .5), (w * 1.02, L * .92), (w * .85, L), (0, L)], 18), "Bronze", BRASS if az == 0 else RED, m)
        if az == 0:
            for k in range(12):
                a.add(box((.16, L * .36, .16), .05), "Bronze", BRASSD, m @ T(r=(0, k * 30, 0)) @ T((w * 1.0, L * .71, 0)))


def clocktop(a):
    a.ao = 1.5
    hy = lambda r: .95 + .85 * math.sqrt(max(0, 1 - (min(r, 3.4) / 3.55) ** 2))
    a.lathe([(0, 0), (3.5, 0), (3.6, .1), (3.6, .85), (3.5, 1.1), (3.32, 1.26)] + [(r, hy(r)) for r in (3.1, 2.6, 2.0, 1.3, .6)] + [(0, hy(0))], "Plain", lambda co, n: mixc("#B51B1B", "#F23A30", co.y / 1.5), seg=44, sharp=50, grad=0)
    a.lathe([(3.5, .18), (3.66, .2), (3.66, .42), (3.5, .44), (3.5, .18)], "Bronze", BRASS, seg=44)
    b = at(banana2(), -.1, -.1, 1.28)
    a.add(warp(decal(b, 2.9, .24, .1, cuts=.7), lambda c: (-c.x, hy(math.hypot(c.x, c.y)) - .08 + c.z, c.y)), "Plain", CREAM, sharp=45, grad=0)


# ------------------------------------------------------------------ signs
def signslide(a):
    a.cyl((0, -.8, .35), (0, 9.1, .35), .68, "Wood", lambda co, n: rgb(WOODD) * (.9 + .12 * sin(co.x * 9 + co.y * .4)), r2=.6, seg=12, bev=.2)
    rng = random.Random(4)
    paint = cut(rbox(0, 6.5, 9.1, 6.1, .75), rbox(0, 5.33, 12, .1, .02), rbox(0, 7.67, 12, .1, .02))
    for k, (dx, rot, c) in enumerate(((.08, -.5, WOOD), (-.06, .35, WOODL), (.05, -.25, WOOD))):
        y = 4.16 + 2.34 * k
        a.add(box((9.84, 2.28, .8), .26, 1.4), "Wood", lambda co, n, c=c, k=k: rgb(c) * (.93 + .09 * noise.noise(V((co.x * .35, co.y * 3 + k * 7, 0)))), T((dx, y, -.65), (0, 0, rot)))
        a.box((0, y, -.02), (1.9, .7, .5), "Wood", WOODD, bev=.12)                      # cleats on the back
        for s in (-1, 1):
            a.ball((s * .72, y, .26), (.14, .14, .1), "Bronze", "#5E5850", sub=1)
    a.add(decal(paint, (5.2, 10.2), .12, .05, h=.08, cuts=1.3), "Plain", lambda co, n: mixc("#0F857E", "#1FB3A6", (co.y - 3.5) / 6) * (1 + .05 * noise.noise(V((co.x * .5, co.y * 2.5, 2)))), T((0, 0, -1.0)) @ FRONT, grad=0)
    a.add(decal(slider2(), (4.7, 3.1), .34, .09, h=.045, tol=.011), "Plain", CREAM, T((0, 6.55, -1.1)) @ FRONT, sharp=40, grad=.04)
    for x, z, w in ((-.75, -.2, 1.1), (.7, .3, 1.3), (.1, 1.0, .9)):                        # stones round the foot
        a.add(rock((w, w * .75, w), int(w * 10), 2), "Rock", STONE, T((x, .2, z)), sharp=30)


def stencil(a):
    air(a, .6, .3)
    a.add(decal(circ(0, 0, 2.02), 2.2, .07, .02), "Plain", TEAL, T((0, 0, .06)) @ FRONT, sharp=40, grad=.05)
    a.add(decal(cut(circ(0, 0, 2.1), circ(0, 0, 1.8)), 2.2, .11, .03), "Plain", CREAM, T((0, 0, .05)) @ FRONT, sharp=40, grad=0)
    a.add(decal(at(slider2(False), .3, -.02, .485), 1.95, .08, .025, h=.022, tol=.006), "Plain", CREAM, T((0, 0, .02)) @ FRONT, sharp=40, grad=0)


# ------------------------------------------------------------------ the laptop
ALU, ALUD, SLOT = "#C3C8D3", "#989FAE", "#23262F"


def sticker(a, f, half, col, m, inner=()):
    """Die-cut: white border, then the picture."""
    a.add(decal(grow(f, half * .085), half * 1.2, .07, .03, tol=.02, round_=1), "Plain", WHITE, m, grad=0)
    a.add(decal(f, half * 1.1, .1, .02, tol=.015, round_=1), "Plain", col, m, grad=0)
    for g, c in inner:
        a.add(decal(g, half * 1.1, .13, .02), "Plain", c, m, grad=0)


def laptop(a):
    """Deck 46 x 2 x 31, user at +z. Key well 41 x 14.5 round z -3.2, floor y 1.5."""
    a.ao, a.ao_amt = 1.2, .4
    R = lambda w, d, r, y, cz=0: rrect(w, d, r, y, 0, cz, 4, 4)
    a.add(loft([R(43.6, 28.6, 2.2, 0), R(45.2, 30.2, 2.6, .25), R(46, 31, 2.8, .95), R(46, 31, 2.8, 1.6), R(45.7, 30.7, 2.7, 1.88), R(45.2, 30.2, 2.5, 2),
                R(41.5, 15, .9, 2, -3.2), R(41.1, 14.6, .8, 1.96, -3.2), R(41, 14.5, .75, 1.9, -3.2), R(41, 14.5, .75, 1.5, -3.2), R(38, 11.5, .7, 1.5, -3.2), R(20, 4, .7, 1.5, -3.2)]), "Plain",
          lambda co, n: rgb("#1B1D25") if co.y > 1.4 and co.y < 1.97 and abs(co.x) < 20.6 and abs(co.z + 3.2) < 7.4 else rgb(ALU), sharp=30, grad=0)
    for w, d, r, h_, c in ((14.9, 8.5, 1.0, .03, ALUD), (14.5, 8.1, .85, .08, "#D3D7E0")):
        a.add(loft([rrect(w, d, r, 1.95, 0, 9.3), rrect(w, d, r, 2 + h_ - .02, 0, 9.3), rrect(w - .1, d - .1, r, 2 + h_, 0, 9.3)]), "Plain", c, sharp=30, grad=0)
    for s in (-1, 1):
        for k in range(9):
            a.add(loft([rrect(1.2, .46, .22, y, s * 21.85, -9.2 + k * 1.5, 2, 1) for y in (1.9, 2.03)]), "Plain", SLOT, grad=0)
        for k, w in enumerate((1.5, 2.6, 1.5)):                                              # ports
            a.add(loft([rrect(.5, w, .12, .72, s * 22.8, -9 + k * 3.6, 2, 1), rrect(.5, w, .12, 1.3, s * 22.8, -9 + k * 3.6, 2, 1)]), "Plain", SLOT, grad=0)
    a.box((0, .3, -14.9), (30, .5, .7), "Plain", SLOT, bev=.15)                             # vent
    # lid: same hinge line and lean as L5_Laptop. Bezel front z .45, glass floor z .15 in the lid's own frame
    m = T((0, 2.2, -14.6), (-13, 0, 0))
    stand = m @ T((0, 15.6, 0)) @ T(r=(90, 0, 0))                                          # local y -> toward the user, local -z -> up
    F = lambda w, d, r, y, up=0.0: rrect(w, d, r, y, 0, -up, 4, 4)
    inv = stand.inverted()
    dark = lambda co, n: rgb("#15171D") if (q := inv @ co).y > .12 and abs(q.x) < 22.45 and abs(q.z) < 14.95 else rgb(ALU)
    a.add(loft([F(12, 7, 2, -1.3), F(30, 18, 2, -1.3), F(44.4, 29.4, 2.2, -1.3), F(45.6, 30.6, 2.6, -1.12), F(46, 31, 2.8, -.75), F(46, 31, 2.8, .1), F(45.7, 30.7, 2.7, .38), F(45.3, 30.3, 2.6, .45),
                F(44.95, 29.95, 2.4, .45), F(44.8, 29.8, 2.4, .45), F(42.8, 27.6, .45, .45, .3), F(42.8, 27.6, .45, .15, .3), F(30, 18, .45, .15, .3), F(12, 7, .45, .15, .3)]), "Plain", dark, stand, sharp=30, glow=True)
    a.add(orb(12, 6), "Plain", "#3C4254", m @ T((0, 30.3, .5)) @ scl(.22, .22, .07), grad=0)
    a.add(decal(at(banana2(), -.5, -.4, 2.6), 6, .25, .1), "Plain", BAN, m @ T((0, 16.5, -1.2)) @ FRONT, sharp=40, grad=.05)
    for s in (-1, 1):
        a.cyl((s * 14 - 4, 2.15, -14.75), (s * 14 + 4, 2.15, -14.75), .75, "Plain", "#4A4F5C", seg=16, bev=.15)
    P = T((0, 1.99, 0))
    sticker(a, at(banana2(), -.15, -.2, 1.3), 2.6, BAN, P @ T((-16.8, 0, 9.4), (0, 14, 0)) @ UP, ((at(line([(1.5, .78), (1.7, 1.08)], .13), -.15, -.2, 1.3), "#6B4A26"),))
    sticker(a, at(skull2(), s=1.0), 1.9, "#B79CFF", P @ T((13.2, 0, 10.6), (0, -10, 0)) @ UP)
    sticker(a, star2(1.9, .55, .25), 2.0, "#FF5A4F", P @ T((18.4, 0, 7.9), (0, 12, 0)) @ UP)


def key(w):
    def f(a):
        a.ao, a.ao_amt = 1.5, .3
        s = max(2, int(w / 1.2))
        R = lambda i, r, y: rrect(w - i, 3.3 - i, r, y, 0, -.04 * y, 4, s)
        a.add(loft([R(.2, .4, 0), R(0, .48, .1), R(.04, .5, .5), R(.42, .56, 1.02), R(.56, .56, 1.2), R(.78, .52, 1.29), R(.95, .48, 1.3), R(1.25, .45, 1.2), R(1.8, .4, 1.12), R(2.5, .25, 1.08)]), "Plain", lambda co, n: rgb("#F4F0E6") * (1 if n.y > .95 else .97 if co.y > 1.15 else .82 + .1 * co.y), sharp=50, grad=0)
    return f


# ------------------------------------------------------------------ the spitter
POT = curve((.35, 2.3), (1.2, 3.5), (2.6, 4.2), (4.0, 4.3), (5.4, 3.9), (6.6, 3.15), (7.5, 2.75), (8.3, 2.85))


def spitter(a):
    """Mouth y 8.5, four step leaves with their tops at y 3.6. Looks (and spits) toward -z. Solid pot: wall, throat and floor are one skin."""
    a.ao_amt = .45
    out = [(0, .3), (1.6, .3)] + [(POT(y), y) for y in (.4, .8, 1.3, 1.9, 2.6, 3.4, 4.2, 5, 5.7, 6.3, 6.9, 7.5, 8.0, 8.4)]
    ribs = [(2.25 + .28 * sin(pi * min(1, (8.2 - y) / 3)) - .95 * max(0, (4.6 - y) / 1.7) ** 2 + (.11 if k % 2 else -.11), y) for k, y in enumerate([8.3 - .36 * i for i in range(15)])]
    bm = lathe(out + ribs + [(.7, 3.02), (0, 2.95)], 36, lambda c: V((c.x * (1 + .022 * cos(5 * math.atan2(c.z, c.x) - .3)), c.y, c.z * (1 + .022 * cos(5 * math.atan2(c.z, c.x) - .3)))))
    def skin(co, n):
        r = math.hypot(co.x, co.z)
        if (r < POT(co.y) - .25 and co.y > 2.9):
            rib = .5 + .5 * sin((8.3 - co.y) / .36 * pi)
            return mixc("#3A0A1E", "#9C2550", (co.y - 3) / 6) * (.8 + .3 * rib)
        return mixc("#5FA832", "#B9D93C", (co.y - .6) / 3) if co.y < 3.6 else mixc("#B9D93C", "#FFD64A", (co.y - 3.6) / 3)
    a.add(bm, "Plain", skin, sharp=70, grad=.05)
    lip = [V((2.95 * cos(t), 8.5 + .16 * sin(t) + .1 * cos(3 * t + .8), 2.95 * sin(t))) for t in [2 * pi * k / 32 for k in range(32)]]
    a.add(tube(lip, [.82] * 32, 10, closed=True), "Plain", lambda co, n: mixc("#C22E63", "#FF7FA6", .35 + .6 * n.y), sharp=80, grad=0)
    for az, y, r in ((62, 3.0, .7), (98, 5.3, .62), (128, 3.4, .52), (150, 6.3, .42), (172, 4.6, .78), (206, 6.0, .48), (222, 3.2, .62), (252, 5.0, .7), (290, 3.2, .6), (66, 6.5, .36), (285, 6.4, .42), (40, 4.35, .34), (324, 4.35, .4), (100, 7.1, .27), (236, 7.0, .3)):
        d = V((sin(rad(az)), 0, -cos(rad(az))))
        sl = (POT(y + .2) - POT(y - .2)) / .4
        spot(a, d * (POT(y) - .02) + V((0, y, 0)), d - V((0, sl, 0)), r, "#8E2A63", th=.13, stretch=1.12)
    for s in (-1, 1):
        eyeball(a, (s * 1.42, 5.75, -3.2), 1.15, (6, s * -20, 0), (-s * .12, -.22), 25, ("#E87B1E", 41), "#E9C93A", .1, s * -9, .72)
    # leaf tongue, hanging out over the lower lip
    a.add(blade(spline([(.35, 8.2, -1.5), (.4, 9.15, -2.5), (.5, 9.05, -3.6), (.62, 8.0, -4.25), (.7, 7.05, -4.35)], 14), [.5, .62, .78, .72, .06], [.12, .16, .16, .06], (1, 0, 0), .1, -.1), "Plain",
          lambda co, n: mixc("#6BBF3B", "#B6E65A", (9 - co.y) / 2) if abs(co.x - .5) > .09 else rgb("#3F8A2E"), sharp=70, grad=0)
    for k in range(4):                                                                         # leaves you climb
        m = T(r=(0, 90 * k, 0))
        P = spline([(0, 1.0, 1.6), (0, 2.6, 3.0), (0, 3.4, 4.6), (0, 3.45, 6.4), (0, 2.75, 7.9), (0, 1.75, 8.75)], 14)
        a.add(blade(P, [.8, 1.7, 2.75, 3.0, 2.1, .1], [.3, .3, .26, .12], (-1, 0, 0), .06, .14, 14), "Plain",
              lambda co, n: mixc("#2E8B3C", "#9BDB4C", (math.hypot(co.x, co.z) - 2.5) / 6) * (.72 if min(abs(co.x), abs(co.z)) < .12 and n.y > .3 else 1) * (1 if n.y > -.1 else .72), m, sharp=70)
        f = T(r=(0, 45 + 90 * k, 0))                                                         # root feet in the gaps
        a.add(melt([ell((0, 1.0, 2.9), (.95, 1.0, 1.2)), ell((0, .5, 4.0), (.85, .52, .95))] + [ell((x, .34, 4.75 - abs(x) * .3), (.36, .34, .46)) for x in (-.55, 0, .55)], .16, 3, 260), "Plain",
              lambda co, n: mixc("#7A5A2C", "#8FA83A", co.y / 1.6), f, sharp=70)


# ------------------------------------------------------------------ totem
def stone(c=STONE, d=STONED, s=.55):
    return lambda co, n: mixc(d, c, .72 + .5 * noise.noise(co * s) + .12 * noise.noise(co * 3))


def drum(a):
    a.ao = 2.5
    chip = lambda c: c + V((c.x, 0, c.z)).normalized() * (.1 * noise.noise(c * 1.1 + V((3, 0, 0)))) if abs(c.x) + abs(c.z) > 1 else c
    a.add(lathe([(0, 0), (4.0, 0), (4.36, .22), (4.38, .95), (4.2, 1.15), (4.0, 1.25)] + [(4.0, 1.25 + 4.5 * k / 6) for k in range(1, 6)] + [(4.0, 5.75), (4.2, 5.85), (4.38, 6.05), (4.36, 6.78), (4.0, 7), (2.8, 7), (1.4, 7), (0, 7)], 44, chip), "Rock", stone(), sharp=32)
    R = 3.97
    for f, c, az in ((at(banana2(), -.1, 0, 1.4), "#FFC22E", 0), (star2(2.2, .54, .34), "#BFE8FF", -90), (at(leaf2(), 0, .22, 1.06), "#63B94A", 180), (at(skull2(), 0, .1, 1.2), "#F3E7CC", 90)):
        bm = warp(decal(f, 2.6, .45, .15, tol=.016, cuts=1.15, round_=1), lambda p: (-(R + p.z) * sin(p.x / R), 3.5 + p.y, -(R + p.z) * cos(p.x / R)))
        a.add(bm, "Rock", lambda co, n, c=c: rgb(c) * (.9 + .14 * noise.noise(co * 1.3)), T(r=(0, az, 0)), sharp=40, grad=.14)
    for k in range(4):                                                                           # corner posts keep the faces apart
        a.add(box((.95, 4.7, .8), .22), "Rock", stone("#A097AC"), T(r=(0, 45 + 90 * k, 0)) @ T((0, 3.5, 3.95)), sharp=32)


def totemcap(a):
    a.ao = 2.0
    a.add(lathe([(0, 0), (4.35, 0), (4.72, .2), (4.8, .5), (4.8, .98), (4.66, 1.26), (4.4, 1.38), (3.55, 1.38), (3.5, 1.2), (2.55, 1.2), (2.5, 1.38), (0, 1.4)], 48), "Rock", stone(), sharp=32)
    a.lathe([(3.42, 1.1), (3.42, 1.5), (3.3, 1.6), (2.78, 1.6), (2.66, 1.5), (2.66, 1.1), (3.42, 1.1)], "Plain", "#FFC22E", seg=48, sharp=40, grad=0)
    for k in range(4):                                                                           # "stomp here": four arrows pointing in
        a.add(decal(poly([(-.5, .4), (.5, .4), (0, -.35)], .14), 1, .14, .05), "Plain", CREAM, T(r=(0, 90 * k, 0)) @ T((0, 1.38, -1.6)) @ FLAT @ T(r=(0, 0, 180)), grad=0)


def totemdoor(a):
    Y, S = 7.5, [(0, 2.75), (-2.65, -1.75), (2.65, -1.75)]
    W = T((0, Y, 0))
    rough = lambda bm: warp(bm, lambda c: c + V((0, 0, .1 * noise.noise(V((c.x * .5, c.y * .5, 4))))))
    a.add(lathe([(0, -.42), (6.6, -.42), (6.6, -.2), (7.42, -.2), (7.5, 0), (7.5, .9), (7.2, 1.2), (6.0, 1.2), (5.8, 1.0), (4, 1.0), (2, 1.0), (0, 1.0)], 48), "Rock", stone(s=.4), W @ T(r=(90, 0, 0)), sharp=32)
    a.add(rough(decal(cut(circ(0, 0, 7.5), circ(0, 0, 6.15)), 7.8, 1.1, .22, tol=.03, cuts=3.8, round_=1)), "Rock", stone(s=.4), W @ T((0, 0, -.1)) @ FRONT, sharp=32)
    a.add(rough(decal(cut(circ(0, 0, 5.9), *[circ(x, y, 1.85) for x, y in S]), 6.2, .62, .14, tol=.03, cuts=2.5, round_=1)), "Rock", stone("#A59BB0", s=.4), W @ T((0, 0, -.3)) @ FRONT, sharp=32)
    for x, y in S:
        m = W @ FRONT @ T((x, y, .3))
        a.add(decal(cut(circ(0, 0, 2.2), circ(0, 0, 1.72)), 2.4, .86, .16, tol=.015, round_=1), "Rock", stone("#C4BBCB"), m, sharp=40)
        a.add(decal(circ(0, 0, 1.8), 2, .16, .03, tol=.03, round_=1), "Rock", "#3D3650", m, grad=0)
    for q in (90, 210, 330):                                                                     # notches between the sockets
        a.add(decal(rbox(0, 0, .8, 2.0, .2), 1.3, .2, .08), "Rock", "#857B95", W @ FRONT @ T((4.35 * cos(rad(q + 180)), 4.35 * sin(rad(q + 180)), .86), (0, 0, q + 90)), grad=0)
    rng = random.Random(9)
    def moss(q0, q1, n, big, tris):
        P = []
        for k in range(n):
            q = rad(q0 + (q1 - q0) * (k + rng.uniform(.2, .8)) / n)
            r = big * rng.uniform(.6, 1.1) * (.5 + .5 * sin(pi * (k + .5) / n))
            P.append(ell((7.45 * cos(q), Y + 7.45 * sin(q), rng.uniform(-.8, .7)), (r * 1.15, r * .75, r * 1.0), sub=2))
            if k % 2 == 0:
                P.append(ell((7.0 * cos(q), Y + 6.9 * sin(q) - .3, -1.05), (r * .55, r * 1.15, .42), sub=2))       # drips down the face
        a.add(melt(P, .14, 2, tris), "Leaf", lambda co, n: mixc("#3E7A33", "#9CCB4B", .35 + .55 * n.y + .2 * noise.noise(co)), sharp=70, grad=0)
    moss(44, 122, 12, 1.15, 1100)
    moss(192, 240, 7, 1.0, 500)
    moss(308, 334, 5, .8, 300)


# ------------------------------------------------------------------ clam
def clam(lid):
    """Both halves share the rim wave, so they close without a gap. 15 even flutes fan out from a pole near the hinge, along the mesh lines."""
    H, Z = (2.9 if lid else 2.4), 1.9
    def P(q, v, inner):
        A, B_, C = (sin(q) / 4.5) ** 2 + (cos(q) / 3.8) ** 2, -2 * (Z + .2) * cos(q) / 3.8 ** 2, ((Z + .2) / 3.8) ** 2 - 1
        rho = (-B_ + math.sqrt(B_ * B_ - 4 * A * C)) / (2 * A)                      # pole to rim
        rib = cos(15 * q) * min(1, rho * v / 4.2) * .34
        k = rho * v * (1 + .09 * rib * v) * (1 - .4 / rho if inner else 1)
        y = 2.4 + H * max(0, 1 - v ** 2.6) ** .6 * (1 if lid else -1) + rib
        if inner:
            y += (-.4 if lid else .4) * (1 - .8 * v ** 6)
        return V((k * sin(q), y if lid else max(y, 0), Z - k * cos(q)))
    def f(a):
        a.ao, a.ao_amt, a.ground = 2.5, .3, not lid
        N, VS = 90, (.1, .26, .44, .61, .77, .89, .96, 1.0)
        ring = lambda v, inner: [P(2 * pi * i / N, v, inner) for i in range(N)]
        c0 = V((0, 2.4, -.2))
        def col(co, n):
            if (co - c0).dot(n) > 0:
                d = math.hypot(co.x, Z - co.z)
                rib = cos(15 * math.atan2(co.x, Z - co.z)) * (1 if lid else -1) * min(1, d / 2)
                return rgb(WHITE) * (.84 + .13 * rib + .03 * sin(d * 3.2))
            return mixc("#FFDCEC", "#DDF0FF", .5 + .5 * sin(co.x * .9 + co.z * .7))
        a.add(loft([ring(v, False) for v in VS] + [ring(v, True) for v in VS[::-1]]), "Plain", col, sharp=70, grad=0)
        a.add(ell((0, 3.0 if lid else 1.8, 3.2), (1.3, .62, .78)), "Plain", "#E9E5EA", sharp=80)
        if lid:
            xform(a, Matrix.Translation((0, -2.4, -3.6)))
    return f


def pearl(a):
    air(a, 1, 0)
    marks = [(-.3, .34, .13, .24), (.26, .37, .11, .2)]
    def col(co, n):
        d = co.normalized()
        c = mixc("#B9A6D6", "#F6E6EC", .5 + .5 * (d.y * .8 - d.z * .4)) * (1 - .1 * np.array([.3, 1, 0]) * (.5 + .5 * sin(d.x * 4 + d.y * 3)))
        if d.z > 0:
            return c
        k = max(1 - math.hypot((d.x - x) / w, (d.y - y) / h) for x, y, w, h in marks)                          # two soft catchlights over a faint smile
        smile = min(1 - abs(d.y + .3 - .5 * d.x * d.x) / .09, 2 - abs(d.x) / .2)
        return c + (1 - c) * max(0, min(1, 3 * k), .75 * min(1, 2 * smile))
    a.add(orb(64, 36), "Plain", col, scl(1.5, 1.5, 1.5) @ T(r=(90, 0, 0)), sharp=80, grad=0)


# ------------------------------------------------------------------ enemies
PINK, PINKD = "#FF7F93", "#D94A66"
JAW = lambda t, k=1.0: V((2.3 * k * math.copysign(abs(cos(t)) ** .8, cos(t)), 0, .1 + 2.15 * k * math.copysign(abs(sin(t)) ** .85, sin(t))))
HINGE = V((0, 2.1, 2.0))


def arch(n):
    """n even steps round the front of the jaw: (point, outward yaw)."""
    S = [JAW(rad(180 + 12 + 156 * k / 200 * 1.0), .92) for k in range(201)]
    L = [0]
    for p, q in zip(S, S[1:]):
        L.append(L[-1] + (q - p).length)
    out = []
    for i in (j / 2 for j in range(2 * n + 1)):                            # whole steps = gaps, half steps = teeth
        k = min(200, int(np.searchsorted(L, L[-1] * i / n)))
        d = (S[min(k + 2, 200)] - S[max(k - 2, 0)]).normalized()
        out.append((S[k], math.degrees(math.atan2(d.z, d.x)) * -1))
    return out, L[-1] / n


def jaw(a, low):
    s = 1 if low else -1
    Y = lambda y: y if low else 4.2 - y                                   # mirrored over the bite line, y 2.1
    R = lambda k, y: [JAW(2 * pi * i / 36, k) + V((0, Y(y), 0)) for i in range(36)]
    P, w = arch(8)
    P, gaps = P[1::2], P[::2]
    t = 0 if low else .28                                                  # the top gum is the fatter one
    body = loft([R(.62, .62 - t), R(.88, .72 - t), R(1.0, 1.0 - t * .6), R(1.02, 1.2), R(.95, 1.36), R(.8, 1.46)])
    roots = [ell((p.x * 1.03, Y(1.3), p.z * 1.03), (.2, .44, .42), (0, yaw, 0), 2) for p, yaw in gaps]
    a.add(melt([body] + roots, .1, 3, 1900), "Plain", lambda co, n: mixc(PINKD, PINK, .45 + .5 * n.y * s + .25), sharp=70, grad=.05)
    a.add(loft([R(.74, 1.3), R(.74, 1.5), R(.5, 1.52)]), "Plain", "#8E1F3A", grad=0)
    for i, (p, yaw) in enumerate(P):
        a.add(box((w * .93, 1.02, .62), .2), "Plain", lambda co, n: mixc("#F2E6CF", WHITE, (co.y - 1.2) * 2 if low else (3 - co.y) * 2), T((p.x * 1.03, Y(1.59), p.z * 1.03 - .02), (0, yaw, 0)), sharp=50, grad=0)
    for x in ((-.75, .75) if low else (0,)):                                  # hinge
        a.cyl((x - .36, 2.1, 2.0), (x + .36, 2.1, 2.0), .3, "Bronze", BRASS, seg=14, bev=.08)
        a.box((x, Y(1.65), 2.0), (.6, .9, .34), "Bronze", BRASS, bev=.1)


def teethlow(a):
    a.ao = 2.0
    jaw(a, True)
    a.add(blade(spline([(0, 1.5, 1.2), (0, 1.72, .2), (0, 1.62, -.9)], 8), [.5, .75, .7, .1], .2, (-1, 0, 0), .12), "Plain", "#FF5C7A", sharp=70)
    for s in (-1, 1):
        a.add(cyl_((s * 1.05, .35, 0), (s * 1.05, 1.0, 0), .42), "Plain", "#F5A81C")
        a.add(melt([ell((s * 1.12, .34, -.5), (.72, .34, 1.05), (0, 0, 0)), ell((s * 1.12, .42, -1.0), (.7, .44, .7))], .1, 2, 420), "Plain", lambda co, n: mixc("#F09A12", "#FFD23F", co.y / .7), T((0, 0, -1.0)), sharp=70)
    a.cyl((2.1, 1.1, .9), (2.5, 1.1, .9), .42, "Bronze", BRASSD, seg=16, bev=.08)


def cyl_(p, q, r, seg=14):
    L = (V(q) - V(p)).length
    bm = lathe([(0, 0), (r, 0), (r, L), (0, L)], seg)
    bmesh.ops.transform(bm, matrix=Matrix.Translation(p) @ aim(V(q) - V(p)), verts=bm.verts[:])
    return bm


def teethtop(a):
    air(a, 2.0)
    jaw(a, False)
    for s in (-1, 1):
        a.add(ell((s * .8, 3.55, -.35), (.82, .5, .8), sub=2), "Plain", PINK, sharp=80)
        eyeball(a, (s * .8, 4.0, -.55), .78, (0, 0, 0), (-s * .3, -.2), 25, None, PINKD, .42, s * 24, .95)
    xform(a, Matrix.Translation(-HINGE))


def teethkey(a):
    """Shaft along +x from the origin; turn it round x."""
    air(a, 1.0)
    a.cyl((-.35, 0, 0), (1.15, 0, 0), .2, "Bronze", BRASSD, seg=12, bev=.05)
    bow = cut(melt2(.35, oval(1.75, .72, .78, .72), oval(1.75, -.72, .78, .72), rbox(1.2, 0, .7, .8, .2)), oval(1.85, .74, .36, .33), oval(1.85, -.74, .36, .33))
    for f in (T(), T(r=(180, 0, 0))):                                         # the bow mirrors onto itself
        a.add(decal(bow, 2.7, .22, .12), "Bronze", BRASS, f, sharp=45, grad=.08)


NUT = curve((0, .12), (.25, .8), (.8, 1.45), (1.6, 1.88), (2.5, 2.0), (3.4, 1.9), (4.0, 1.5))


def acorn(a):
    """Stands on its tip; the cap is a helmet two sizes too big."""
    a.ao, a.ao_amt = 2.0, .5
    a.lathe([(0, -.02), (.12, 0)] + [(NUT(y), y) for y in (.12, .3, .55, .85, 1.2, 1.6, 2.0, 2.5, 3.0, 3.5, 4.0)] + [(0, 4.1)], "Plain", lambda co, n: mixc("#8A4A1C", "#D98A3D", co.y / 2.6) * (1 + .03 * cos(16 * math.atan2(co.z, co.x))), seg=36, sharp=70)
    m = T((0, 3.02, 0), (7, 0, 2))
    cy = lambda r: 1.5 * math.sqrt(max(0, 1 - (r / 2.12) ** 2))
    a.add(lathe([(0, -.3), (1.85, -.3), (2.05, -.28), (2.2, -.1), (2.18, .1), (2.05, .24)] + [(r, cy(r)) for r in (1.9, 1.6, 1.2, .7)] + [(0, 1.5)], 32), "Plain", "#6B3D1E", m, sharp=60)
    for j, (th, n) in enumerate(((78, 15), (60, 13), (43, 10), (26, 7), (10, 3))):
        for i in range(n):
            q = 2 * pi * (i + .5 * (j % 2)) / n
            d = V((sin(rad(th)) * cos(q), cos(rad(th)), sin(rad(th)) * sin(q)))
            p = V((d.x * 2.08, d.y * 1.48, d.z * 2.08))
            side = V((-sin(q), 0, cos(q)))
            dn = side.cross(V((d.x, d.y * 1.4, d.z)).normalized()).normalized()
            dn = dn if dn.y < 0 else -dn
            nn = (V((d.x, d.y * 1.4, d.z)).normalized() + dn * .22).normalized()             # tilted like shingles
            R = Matrix((side, dn - nn * dn.dot(nn), nn)).transposed().to_4x4()
            a.add(orb(8, 4), "Plain", lambda co, n_, j=j: mixc("#7A4724", "#B5773E", .3 + .5 * n_.y + .08 * j), m @ Matrix.Translation(p) @ R @ scl(.47 - .015 * j, .42, .17), sharp=60, grad=.25)
    a.add(tube(spline([(0, 1.35, 0), (.02, 1.7, .05), (.2, 2.0, .16)], 6), [.3, .2, .25], 9), "Plain", "#5A3218", m, sharp=50)
    F = lambda x, y: -math.sqrt(max(.01, NUT(y) ** 2 - x * x))
    for s in (-1, 1):
        eyeball(a, (s * .68, 2.08, F(.68, 2.08) + .16), .56, (0, s * -18, 0), (-s * .22, -.08), 24, None, None, flat=.7)
        a.add(box((1.15, .36, .42), .14), "Plain", "#4A2712", T((s * .72, 2.52, F(.7, 2.5) - .14), (0, s * -18, s * 24)), grad=0)
        a.box((s * .24, 1.0, F(.2, 1.0) - .1), (.44, .62, .24), "Plain", "#FFF6E2", r=(8, s * -4, 0), bev=.1, grad=.05)
    a.tube([(x, 1.32 - .16 * (x / .75) ** 2, F(x, 1.3) - .05) for x in [-.75 + 1.5 * k / 12 for k in range(13)]], [.03, .085, .085, .03], "Plain", "#4A2212", sides=7, grad=0)


def acornfoot(a):
    air(a, 1, .35)
    sole = lambda k, y: [V((.8 * k * cos(t) * (1 - .12 * sin(t)), y, -.36 + 1.1 * k * sin(t))) for t in [2 * pi * i / 28 for i in range(28)]]
    a.add(loft([sole(.92, -.85), sole(.98, -.8), sole(.98, -.66), sole(.92, -.6)]), "Plain", "#57321A", sharp=50, grad=0)
    a.add(melt([ell((0, -.42, -.58), (.8, .48, .86)), ell((0, -.36, -.05), (.64, .5, .7)), ell((0, -.14, .12), (.46, .4, .46))], .07, 16, 700), "Plain", lambda co, n: mixc("#7A431C", "#B5713A", (co.y + .7) / .7), sharp=80, grad=0)


def crabz(x, y):
    h = 1.8 if y > 2.4 else 1.2
    return -2.3 * math.sqrt(max(.02, 1 - (x / SX) ** 2 - ((y - 2.4) / h) ** 2))


SX = 2.86                                                                      # half width of the shell
TIP = .42                                                                      # how far the rim climbs over the face


def crab(a):
    a.ao = 2.0
    def body(k, lo=None):
        bm = ell((0, 0, 0), 1, sub=4 if lo is None else 3)
        if lo is not None:
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, lo, 0), plane_no=(0, 1, TIP), clear_outer=True)
            bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary])
        return warp(bm, lambda c: V((c.x * SX * k, 2.4 + c.y * (1.8 if c.y > 0 else 1.2) * k, c.z * 2.3 * k)))
    a.add(thin(body(1), 2200), "Plain", lambda co, n: mixc("#D8322A", "#FF6A4D", (co.y - 2) / 2), sharp=80, grad=0)
    a.add(body(1.025, -.02), "Plain", lambda co, n: mixc("#F2A878", "#FFE0B8", (co.y - 1.2) / 1.1), sharp=60, grad=0)
    def rim(t, k=1.0):
        f = math.hypot(1, TIP)
        y, z = -TIP * sin(t) / f, sin(t) / f
        return V((SX * cos(t) * k, 2.4 + y * (1.8 if y > 0 else 1.2) * k, 2.3 * z * k))
    a.add(tube([rim(2 * pi * k / 40, 1.02) for k in range(40)], .21, 8, closed=True), "Plain", "#F04A38", sharp=80, grad=0)
    for s in (-1, 1):
        for q, r in ((8, .3), (30, .27), (-14, .27)):                                        # bumps along the side
            p = rim(-rad(q), 1.06)
            a.ball((s * p.x, p.y + .1, p.z), (r * 1.15, r, r), "Plain", "#FF8A66", sub=2)
        for x, z, r in ((1.0, .5, .42), (1.75, -.3, .3), (.55, 1.3, .26)):
            y = 2.4 + 1.8 * math.sqrt(max(0, 1 - (x / SX) ** 2 - (z / 2.3) ** 2))
            spot(a, V((s * x, y - .02, z)), V((s * x / SX ** 2, (y - 2.4) / 3.24, z / 5.3)), r, "#FF9C78", th=.08)
        a.add(tube(spline([(s * .85, 3.6, -1.0), (s * .95, 4.2, -1.3), (s * 1.0, 4.7, -1.4)], 7), [.36, .27, .3], 10), "Plain", "#E8402F", sharp=70)
        eyeball(a, (s * 1.02, 5.0, -1.5), .74, (0, s * -6, 0), (.28, -.05), 27, None, "#FF6A4D", (.12, .3)[s > 0], s * 7, .9)
        a.ball((s * 1.9, 2.35, crabz(1.9, 2.35) - .03), (.36, .22, .1), "Plain", "#FF8F7A", sub=2, rot=(0, s * -38, 0), grad=0)      # cheeks
    M = spline([(-1.3, 2.2, 0), (-.5, 1.96, 0), (.5, 1.98, 0), (1.25, 2.34, 0), (1.5, 2.62, 0)], 18)
    a.tube([(p.x, p.y, crabz(p.x, p.y) * 1.025 - .03) for p in M], [.04, .11, .12, .12, .05], "Plain", "#5E1713", sides=7, grad=0)


def crabclaw(a):
    """Shoulder at the origin, reaches 3.4 toward -z."""
    air(a, 1.5)
    arm = [ell((0, .02, -.15), .42, sub=2), ell((0, .1, -.6), (.4, .42, .5), sub=2)]
    a.add(melt(arm, .08, 2, 400), "Plain", "#D8322A", sharp=70)
    up = [ell(p, (r * .8, r, r), sub=2) for p, r in zip(spline([(0, .75, -1.6), (0, 1.2, -2.3), (0, 1.1, -2.95), (0, .55, -3.3)], 9), lerpr([.78, .62, .42, .16], 9))]
    lo = [ell(p, (r * .85, r, r), sub=2) for p, r in zip(spline([(0, -.2, -1.7), (0, -.62, -2.3), (0, -.58, -2.85), (0, -.15, -3.15)], 8), lerpr([.6, .42, .3, .12], 8))]
    def col(co, n):
        return mixc("#D8322A", "#FF6A4D", .5 + .5 * n.y) * (1 - (k := max(0, min(1, (-2.35 - co.z) / .6)))) + rgb("#FFE3BE") * k
    a.add(melt([ell((0, .3, -1.45), (.82, .98, .82))] + up + lo, .085, 2, 2200), "Plain", col, sharp=70, grad=0)
    for y, z in ((.62, -2.5), (.5, -2.82), (-.2, -2.65)):
        a.ball((0, y, z), (.2, .15, .15), "Plain", "#FFE3BE", sub=2)
    for s in (-1, 1):
        spot(a, V((s * .78, .55, -1.45)), V((s, .25, 0)), .24, "#FF9C78", th=.07)
    fit_ = min(v.co.z for _, bm, _, _ in a.parts for v in bm.verts)
    xform(a, scl(1, 1, 3.4 / -fit_))


def crableg(a):
    air(a, 1)
    P = spline([(0, 0, 0), (.95, .42, 0), (1.75, .3, 0), (2.3, -.6, 0), (2.6, -1.6, 0)], 16)
    a.tube(P, [.34, .38, .34, .25, .04], "Plain", lambda co, n: rgb("#5E1713") if co.y < -1.12 else mixc("#C92C26", "#FF6A4D", (co.y + 1.4) / 2), sides=10, sharp=70, grad=0)
    a.ball((1.78, .26, 0), (.46, .46, .44), "Plain", "#FF7A5A", sub=2)


DROP = curve((0, 1.95), (.3, 2.16), (.9, 2.1), (1.7, 1.92), (2.5, 1.74), (3.1, 1.4), (3.55, .84), (3.78, .14))


def blob(a):
    a.ao = 2.5
    def lump(c):
        t = math.atan2(c.z, c.x)
        k = max(0, 1 - c.y / 1.1)
        return V((c.x * (1 + .05 * k * cos(7 * t + 1)), c.y, c.z * (1 + .05 * k * cos(7 * t + 1))))
    a.add(lathe([(0, 0), (1.8, 0)] + [(DROP(y), y) for y in (.06, .2, .45, .8, 1.2, 1.7, 2.2, 2.6, 2.95, 3.25, 3.5, 3.68)] + [(0, 3.8)], 42, lump), "Plain", lambda co, n: mixc("#0B7F86", "#4FE0CF", co.y / 3.6), sharp=80, grad=.05)
    eyeball(a, (0, 2.25, -1.26), 1.12, (4, 0, 0), (.0, -.16), 23, ("#FF7A3C", 40), "#2FBFB3", .34, 0, .85)
    S = lambda p: ((DROP(p.y + .85) + .0 + p.z) * -sin(p.x / 2.05), .85 + p.y, -(DROP(p.y + .85) + p.z) * cos(p.x / 2.05))
    grin = line([(-1.35, -.02), (-1.12, .28), (-.6, .02), (.1, -.14), (.75, .02), (1.2, .26), (1.5, -.1), (1.56, -.42)], [.07, .13, .2, .25, .22, .15, .13, .09], 26)      # both corners slide off
    a.add(warp(decal(grin, 1.8, .07, .03, cuts=.4), S), "Plain", "#4A1030", sharp=50, grad=0)
    a.add(warp(decal(rbox(.3, -.02, .34, .34, .08, 4), 1.0, .13, .05, h=.03, cuts=.4), S), "Plain", "#FFF6E2", sharp=50, grad=0)
    for az, y, r in ((95, 1.5, .4), (128, 2.5, .28), (165, 1.2, .48), (200, 2.4, .36), (235, 1.3, .34), (262, 2.2, .26), (290, 1.1, .3), (62, 2.5, .2)):       # moon craters
        d = V((sin(rad(az)), 0, -cos(rad(az))))
        n = d - V((0, (DROP(y + .2) - DROP(y - .2)) / .4, 0))
        spot(a, d * (DROP(y) - .01) + V((0, y, 0)), n, r, "#7CEBDB", th=.06)
        spot(a, d * (DROP(y) + .0) + V((0, y, 0)), n, r * .7, "#1C9C9C", th=.075)
    a.tube(spline([(0, 3.65, 0), (-.05, 4.0, .05), (.12, 4.3, .12)], 7), [.12, .07], "Plain", "#0B7F86", sides=8)
    st = star2(.42, .52, .09)
    for f in (FRONT, T()):
        a.add(decal(st, .6, .12, .07), "Glow", "#FFE066", T((.15, 4.42, .13), (0, 0, -10)) @ f, glow=True, sharp=50, grad=0)


# ------------------------------------------------------------------ Kevin, as a fish
FH = curve((0, .5), (.08, .95), (.2, 1.33), (.36, 1.5), (.5, 1.44), (.64, 1.18), (.78, .84), (.9, .55), (1, .4))        # half height, nose .. tail joint
FL = 4.75
FUR, SKIN = "#8A5230", "#FFCF9E"


def fishpt(q, s, o=0.0):
    h, w = FH(s) + o, FH(s) * (.97 - .3 * s) + o
    return V((w * cos(q), .1 * (1 - s) + h * sin(q), -FL * (1 - s)))


def fishkevin(a):
    air(a, 1.6, .4)
    ringf = lambda s, o=0.0, n=28: [fishpt(2 * pi * k / n, s, o) for k in range(n)]
    a.add(loft([[V((0, .1, -FL)) + (p - V((0, .1, -FL))) * .5 for p in ringf(0)]] + [ringf(k / 18) for k in range(19)] + [[p * .55 + V((0, 0, .1)) for p in ringf(1)]]), "Plain", lambda co, n: rgb(FUR) * (.92 + .1 * n.y), sharp=80, grad=.08)
    def belly(u, v):
        s = .2 + .72 * v
        return fishpt(-pi / 2 + (u - .5) * 2 * rad(62) * max(.05, sin(pi * min(1, .12 + .86 * v))) ** .6, s, .05)
    a.add(grid(belly, 10, 13, .12), "Plain", SKIN, sharp=80, grad=.06)
    s0, s1 = .43, .69                                                              # the shirt
    S = [s0 + (s1 - s0) * k / 5 for k in range(6)]
    a.add(loft([ringf(s0, -.05)] + [ringf(s, .1) for s in S] + [ringf(s1, -.05)], closed=True), "Plain", lambda co, n: rgb("#F0352B") * (.94 + .08 * n.y), sharp=60, grad=.08)
    for s in (s0, s1):
        a.add(tube(ringf(s, .09, 30), .07, 6, closed=True), "Plain", CREAM, sharp=80, grad=0)
    zc = -FL * (1 - .56)
    for s in (-1, 1):                                                              # number 0, both sides
        bm = text("0", 1.35, .09, 4)
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if e.calc_length() > .3], cuts=1)
        def put(c):
            z, y = zc - s * c.x, .12 + c.y
            k = 1 + z / FL
            h, w = FH(k) + .1, FH(k) * (.97 - .3 * k) + .1
            return (s * (w * math.sqrt(max(.05, 1 - ((y - .1 * (1 - k)) / h) ** 2)) + .03 + c.z), y, z)
        a.add(warp(bm, put), "Plain", CREAM, sharp=40, grad=0)
    # his real face, from peel.py
    k = 1.42
    M = T((0, .12 - k * 4.22, -5.2 + k * 1.165), s=k)
    inv = M.inverted()
    tmp = Asset("tmp")
    peel.head(tmp)
    for i, (mat, bm, col, o) in enumerate(tmp.parts):
        if i == 0 or 15 <= i <= 22 or i == 24:                                      # his skull, ears and fade stay home
            bm.free()
            continue
        tint = rgb(peel.TINT.get(mat, WHITE))
        n = {1: 1000, 23: 1200, 2: 50, 3: 50, 6: 50, 11: 50, 4: 180, 9: 180, 7: 180, 12: 180}.get(i, 110)
        a.add(thin(bm, n), "Plain", lambda co, nn, c=col, t=tint: (np.array(c(inv @ co, nn)) if callable(c) else rgb(c)) * t, M, sharp=80, grad=o["grad"], glow=o["glow"])
    for s in (-1, 1):                                                              # ears for fins
        m = T((s * 1.75, .22, -3.0), (0, s * -34, s * -8))
        a.add(orb(18, 8), "Plain", FUR, m @ scl(.82, .92, .2), sharp=80, grad=.1)
        a.add(orb(22, 6), "Plain", lambda co, n: rgb(SKIN) * np.array([.96, .88, .84]), m @ T((s * .02, 0, -.11)) @ scl(.58, .68, .15), sharp=80, grad=.05)
        a.add(fin([(-.2, .25), (.55, .3), (1.15, -.1), (.8, -.45), (.1, -.35)], .12, n=5), "Plain", SKIN, T((s * .55, -1.2, -2.0), (0, s * 22, s * 38)), sharp=60)
    a.add(fin([(-1.45, .7), (-1.0, 1.75), (-.35, 1.75), (-.5, 1.0), (-.25, .4)], .16, n=6), "Plain", lambda co, n: mixc(FUR, "#5E3218", (co.y - .7)), sharp=60)


def fishtail(a):
    air(a, 1.2, .35)
    lobe = lambda k, e: line([(-.12, 0), (.5, e * .3), (1.15 * k, e * .9 * k), (1.95 * k, e * 1.42 * k)], [.36, .42, .46, .14], 14)
    f = melt2(.3, lobe(1, 1), lobe(.9, -1))                                        # u runs back along z, v is up
    for s in (-1, 1):
        a.add(warp(decal(f, 2.4, .2, .16, tol=.012, cuts=.3, round_=3), lambda c: (s * c.z * (1.25 - .3 * c.x), c.y, c.x)), "Plain", lambda co, n: mixc(FUR, SKIN, (co.z - 1.0 - .12 * cos(co.y * 7)) / .45), sharp=80, grad=.05)


# ------------------------------------------------------------------ the cart
def grain(c, k=0):
    return lambda co, n: rgb(c) * (.92 + .12 * noise.noise(V((co.x * 2.2 + k, co.y * 2.2, co.z * .4))))


def cart(a):
    """Axle at (0, 1.9, 0), hubs at x +-4.75. Floor top y 2.8."""
    for k in range(5):
        a.add(box((1.56, .5, 9.9 + .25 * (k % 2)), .14, 1.6), "Wood", grain((WOOD, WOODL)[k % 2], k * 5), T((-3.2 + 1.6 * k, 2.55, 0)))
    for s in (-1, 1):
        a.box((s * 2.4, 2.1, .2), (.6, .6, 9.2), "Wood", WOODD, bev=.14, cuts=2)
        for z in (-4.6, 0, 4.6):
            a.box((s * 3.62, 3.75, z * .985), (.42, 2.4, .62), "Wood", WOODD, bev=.12, cuts=1.2)
        a.add(box((.42, 1.0, 10), .14, 1.5), "Wood", grain(WOODL if s > 0 else WOOD, 3), T((s * 3.95, 3.35, 0)))
        if s < 0:
            a.add(box((.42, 1.0, 10), .14, 1.5), "Wood", grain(WOODL, 8), T((s * 3.95, 4.5, 0)))
        else:
            a.add(box((.42, 1.0, 10.3), .14, 1.5), "Wood", grain("#B4793E", 12), T((s * 4.02, 4.3, -.3), (4.5, 0, -5)))         # the wonky one
        for z in (-4.5, 0, 4.5):
            a.ball((s * 4.18, 3.35, z), (.07, .15, .15), "Bronze", "#5E5850", sub=1)
        a.add(box((7.5, 1.0, .42), .14, 1.5), "Wood", grain(WOODL, 4), T((0, 3.35, s * 4.82)))
        a.add(box((7.5, 1.0, .42), .14, 1.5), "Wood", grain(WOOD, 9), T((0, 4.5, s * 4.82)))
        a.add(tube(spline([(s * 2.2, 2.15, -3.6), (s * 2.2, 2.2, -5.4), (s * 2.1, 2.7, -7.2), (s * 2.0, 3.3, -8.7)], 10), .3, 10), "Wood", WOODD, sharp=60)
        a.cyl((s * 2.4, 0, -4.1), (s * 2.4, 2.2, -4.1), .28, "Wood", WOODD, seg=10)                                          # props, so it stands level
        a.lathe([(0, 0), (.42, 0), (.42, .22), (0, .22)], "Bronze", "#5E5850", p=(s * 2.4, 0, -4.1), seg=12)
    a.cyl((-5.2, 1.9, 0), (5.2, 1.9, 0), .3, "Bronze", "#6B635A", seg=12)
    for s in (-1, 1):
        a.box((s * 2.4, 1.85, 0), (.85, .9, 1.0), "Bronze", "#6B635A", bev=.15)
    a.cyl((-2.9, 3.35, -8.75), (2.9, 3.35, -8.75), .34, "Wood", WOOD, seg=14, bev=.14)
    a.lathe([(.34, -1.1)] + [(.43 if k % 2 else .38, -1.1 + 2.2 * k / 14) for k in range(1, 14)] + [(.34, 1.1), (.2, 1.1), (.2, -1.1), (.34, -1.1)], "Weave", CREAM, p=(0, 3.35, -8.75), r=(0, 0, 90), seg=14)       # rope grip


def cartwheel(a):
    air(a, .7, .35)
    m = T(r=(0, 0, 90))
    a.add(lathe([(1.9, -.3), (1.9, .3), (1.82, .37), (1.74, .37), (1.74, -.37), (1.82, -.37), (1.9, -.3)], 36), "Bronze", "#7A7168", m)
    a.add(lathe([(1.76, -.42), (1.76, .42), (1.7, .46), (1.46, .46), (1.4, .4), (1.4, -.4), (1.46, -.46), (1.7, -.46), (1.76, -.42)], 36), "Wood", grain(WOODL), m)
    for k in range(8):
        a.add(box((.34, 1.2, .3), .1), "Wood", grain(WOOD, k), T(r=(45 * k, 0, 0)) @ T((0, .95, 0)))
    a.add(lathe([(0, -.62), (.2, -.62), (.28, -.54), (.3, -.46), (.46, -.4), (.5, -.3), (.5, .3), (.46, .4), (.3, .46), (.28, .54), (.2, .62), (0, .62)], 20), "Bronze", BRASS, m)


# ------------------------------------------------------------------ arrows and arches
def fliparrow(a):
    a.ao = 1.0
    c = lambda g: line([(-1.35, -.95), (0, .72), (1.35, -.95)], .62 - g)
    fl = T(r=(-90, 0, 0))                                                         # emblem up = -z
    a.add(decal(c(0), 2.2, .34, .12), "Plain", CREAM, fl, sharp=40, grad=.08)
    a.add(decal(c(.17), 2.2, .5, .12), "Plain", lambda co, n: mixc("#B9A0FF", "#DCCBFF", .5 - co.z * .3), fl, sharp=40, grad=0)
    fit(a, (4, .5, 4), True)


def racearch(a):
    a.ao = 3.0
    H = 11.6
    for s in (-1, 1):
        x = s * 8.0
        a.lathe([(0, 0), (.9, 0), (1, .12), (1, .7), (.86, .9), (.8, 1.2), (0, 1.2)], "Plain", "#2A2430", p=(x, 0, 0), seg=24)
        a.lathe([(0, .8)] + [(.68, .8 + (H - .8) * k / 8) for k in range(9)] + [(0, H)], "Plain", CREAM, p=(x, 0, 0), seg=20)
        def rib(u, v, x=x, s=s):
            y = min(H - .05, max(1.15, .2 + 12.6 * u + (v - .5) * 1.5))
            t = s * 2 * pi * 4.2 * u
            return (x + .76 * cos(t), y, .76 * sin(t))
        bm = grid(rib, 72, 2, .12 * s)
        bmesh.ops.dissolve_degenerate(bm, edges=bm.edges[:], dist=1e-3)
        a.add(bm, "Plain", RED, sharp=60, grad=0)
        a.lathe([(0, 0), (.86, 0), (.95, .15), (.86, .4), (.4, .5), (.35, .7), (.62, .95), (.72, 1.3), (.55, 1.65), (.2, 1.82), (0, 1.85)], "Bronze", BRASS, p=(x, H, 0), seg=22)
    top = lambda x: 11.1 + 1.0 * (1 - (x / 8) ** 2)
    a.tube([(x, top(x) + .15, 0) for x in [-8 + 16 * k / 24 for k in range(25)]], .34, "Wood", WOODD, sides=10)
    def cloth(u, v, o=0.0):
        x = -7.2 + 14.4 * u
        low = 8.75 - .75 * abs(sin(3 * pi * u)) + .35 * (2 * u - 1) ** 2 * 1.0
        y = top(x) + .1 + (low - top(x)) * v
        return V((x, y, -.06 + .22 * v * sin(6 * pi * u + .6) + o))
    a.add(grid(lambda u, v: cloth(u, v, -.09), 48, 6, -.18), "Plain", WHITE, sharp=70, grad=.04)
    N, M = 16, 3
    for i in range(N):
        for j in range(M):
            if (i + j) % 2 == 0:
                a.add(grid(lambda u, v: cloth((i + u) / N, (j + v) / M, -.13), 3, 2, -.26), "Plain", "#2A2430", sharp=70, grad=0)
    a.tube([cloth(k / 60, 1) for k in range(61)], .13, "Bronze", BRASS, sides=7)
    W = T((0, 12.55, 0))                                                         # the stopwatch
    m = W @ T(r=(90, 0, 0))
    a.add(lathe([(0, -.7), (1.65, -.7), (1.72, -.85), (1.9, -.85), (2.1, -.6), (2.14, 0), (2.1, .6), (1.9, .85), (1.72, .85), (1.65, .7), (0, .7)], 40), "Bronze", BRASS, m)
    for f in (-90, 90):
        d = W @ T(r=(f, 0, 0)) if f < 0 else W @ T(r=(0, 180, 0)) @ T(r=(-90, 0, 0))
        a.add(lathe([(0, .6), (1.66, .6), (1.66, .74), (0, .74)], 40), "Plain", "#FFFAEC", d, glow=True)
        ticks(a, d @ T((0, .76, 0)), 1.2, 1.56, 12, .13)
        a.add(box((.17, .08, 1.15), .04), "Plain", RED, d @ T(r=(0, -42, 0)) @ T((0, .84, -.5)), grad=0)
        a.add(lathe([(0, .7), (.2, .7), (.16, .94), (0, .95)], 14), "Plain", RED, d, grad=0)
    for q, w, L, c in ((0, .42, .62, BRASS), (36, .22, .4, RED), (-36, .22, .4, RED)):
        a.add(lathe([(0, 0), (w * .5, 0), (w * .5, L * .4), (w, L * .45), (w, L * .9), (w * .8, L), (0, L)], 14), "Bronze", c, W @ T(r=(0, 0, q)) @ T((0, 1.85, 0)))


B = {"K_Bunch": k_bunch, "K_Banana": k_banana, "K_Lid": k_lid, "K_LidHinge": k_lidhinge, "K_ClockBase": clockbase, "K_ClockTop": clocktop, "K_SignSlide": signslide, "K_Stencil": stencil,
     "K_Laptop": laptop, "K_Key": key(3.3), "K_KeyWide": key(17.4), "K_Spitter": spitter, "K_TotemDrum": drum, "K_TotemCap": totemcap, "K_TotemDoor": totemdoor,
     "K_ClamBase": clam(False), "K_ClamLid": clam(True), "K_Pearl": pearl, "E_TeethLow": teethlow, "E_TeethTop": teethtop, "E_TeethKey": teethkey, "E_AcornBody": acorn, "E_AcornFoot": acornfoot,
     "E_CrabBody": crab, "E_CrabClaw": crabclaw, "E_CrabLeg": crableg, "E_Blob": blob, "E_FishKevin": fishkevin, "E_FishKevinTail": fishtail,
     "I_Cart": cart, "I_CartWheel": cartwheel, "I_BunchPile": pile, "K_FlipArrow": fliparrow, "K_RaceArch": racearch}


_sheet = kit.sheet


def sheet(name, items, cols):
    """Two tiles per asset, the -z side first (kit's camera stands behind everything), framed a little looser. Runs after the export."""
    bpy.app.handlers.render_pre.append(lambda *_: setattr(bpy.data.objects["d"], "scale", (0, 0, 0)))      # the 5-stud dummy hides small things
    out = []
    for an, obs, lo, hi in items:
        print("[asset]", an, "x %.2f..%.2f  y %.2f..%.2f  z %.2f..%.2f" % (lo[0], hi[0], lo[2], hi[2], -hi[1], -lo[1]))
        c, h = [(p + q) / 2 for p, q in zip(lo, hi)], [(q - p) * .62 for p, q in zip(lo, hi)]
        turned = []
        for o in obs:
            t = o.copy()
            t.matrix_world = Matrix.Rotation(pi, 4, "Z")
            bpy.context.scene.collection.objects.link(t)
            turned.append(t)
        pair = [(an + "_f", turned, [-c[0] - h[0], -c[1] - h[1], c[2] - h[2]], [-c[0] + h[0], -c[1] + h[1], c[2] + h[2]]), (an, obs, [c[i] - h[i] for i in range(3)], [c[i] + h[i] for i in range(3)])]
        out += pair
    _sheet(name, out, cols)


if __name__ == "__main__":
    kit.sheet, kit.Asset = sheet, Toy
    pack("W6_Core", B, cols=4 if ONLY else 8)

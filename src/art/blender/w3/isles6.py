"""W6_Isles: Tidepeel Isles. A warm shallow sea and what a giant left on the beach: a sandcastle the size of a hill, a ship in a bottle, a wreck,
a whale. Emblem and toy helpers come from core6.py; sand, flutes, merlons, cones and flags are drawn once here and shared by every castle piece."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from core6 import *
import kit

SANDL, SANDD, WET = "#FFE5AE", "#E2B067", "#BC8A4C"
CORAL, AQUA, SHELLC, NAVY, MINT = "#FF7963", "#37C3BE", "#FFF2DF", "#23366B", "#CFF7E6"
LIME, LIMED = "#E8C9AE", "#B98D86"          # coral limestone
GR, GRD, GRL = "#62B648", "#2F8640", "#B5E25C"
clamp = lambda x: max(0.0, min(1.0, x))
pol = lambda az, r, y=0.0: V((r * sin(rad(az)), y, -r * cos(rad(az))))          # az from the front (-z) toward +x
turn = lambda az, r=0.0, y=0.0: T(r=(0, -az, 0)) @ T((0, y, -r))                # stands something on that spot, facing outward


# ------------------------------------------------------------------ sand
def sand(wet=4.0, groove=None, dry=None):
    """Lit on top, darker in folds, a wet wavy band at the foot. dry(co) = True where the tide never comes."""
    def f(co, n):
        k = .66 + .3 * n.y + .24 * noise.noise(co * .13) + .16 * noise.noise(co * .75)
        if groove and abs(n.y) < .8:
            k -= .5 * groove(co)
        c = mixc(SANDD, SANDL, k)
        w = 0 if dry and dry(co) else clamp((wet + .8 * noise.noise(V((co.x * .2, 0, co.z * .2))) - co.y) / .7)
        return c * (1 - w) + rgb(WET) * (.86 + .22 * k) * w
    return f


def moulded(prof, seg, n, amp, y0, y1, lump=.35, sx=1.0, sz=1.0):
    """Bucket-moulded drum: n flutes between y0 and y1, hand-patted wobble, decks stay flat. Returns (mesh, groove function)."""
    def w(c):
        r = math.hypot(c.x, c.z)
        if r < .05:
            return (0, c.y, 0)
        t = math.atan2(c.z, c.x)
        r += amp * math.tanh(2.2 * cos(n * t)) * clamp((c.y - y0) / 1.2) * clamp((y1 - c.y) / 1.2) + lump * noise.noise(c * .17)
        return (r * cos(t) * sx, c.y, r * sin(t) * sz)
    return lathe(prof, seg, lambda c: V(w(c))), lambda co: max(0, -cos(n * math.atan2(co.z / sz, co.x / sx))) * (y0 < co.y < y1)


def merlon(L, h, th, R=None):
    """Rounded crenel block, sunk a little into the deck; bent to radius R."""
    d = min(.5, h * .12)
    bm = box((L, h + d, th), min(th * .42, h * .42, 1.3), max(3.2, L / 3) if R else 0)
    def w(c):
        k = 1 - .07 * (c.y / (h + d) + .5)
        x, z = c.x * k, c.z * k
        return (x, c.y + (h - d) / 2, z) if R is None else ((R + z) * sin(x / R), c.y + (h - d) / 2, -(R + z) * cos(x / R))
    return warp(bm, w)


def merlons(a, R, y, h, th, n, gap=14.0, skip=(), m=None, wet=-99, crenel=.55):
    """Four runs of n merlons round a deck of radius R, with a clear gap at the front, back and both sides."""
    g = (gap / 2 + .3) / (R - th)
    L = (pi / 2 - 2 * g) / (n + crenel * (n - 1))
    for q in range(4):
        for i in range(n):
            if i in skip:
                continue
            az = 90 * q + math.degrees(g + L / 2 + i * (1 + crenel) * L)
            M = T(r=(0, -az, 0)) @ T((0, y, 0))
            a.add(merlon(L * (R - th / 2), h, th, R - th / 2), "Sand", sand(wet), M if m is None else m @ M, sharp=50, seed=i)


def arch2(w, h):
    """Round-topped opening standing on v = 0."""
    return U(rbox(0, (h - w / 2) / 2, w, h - w / 2, .02), circ(0, h - w / 2, w / 2))


def archpath(w, h, step):
    """Points round that opening, foot to foot."""
    s, r = h - w / 2, w / 2
    n, m = max(1, round(s / step)), max(4, round(pi * r / step))
    return [(-r, s * k / n) for k in range(n)] + [(-r * cos(pi * k / m), s + r * sin(pi * k / m)) for k in range(m + 1)] + [(r, s * (n - 1 - k) / n) for k in range(n)]


def scallop(w, ribs=9, lod=6, rise=.26, th=.07):
    """Fan shell, hinge at the bottom, w wide, standing in XY and bulging toward +z."""
    R = w * .52
    nu = ribs * (4 if lod > 4 else 2)
    def f(u, v):
        q = (u - .5) * rad(168)
        rib = cos(ribs * 2 * pi * (u - .5))
        r = R * (.06 + .94 * v) * (1 + .05 * rib * v) * (1 + .16 * cos(q))
        return (r * sin(q), r * cos(q) + R * .12, w * (rise * sin(pi * min(1, .1 + .87 * v)) ** .8 * (1 - .35 * (2 * u - 1) ** 2) + .03 * rib * v))
    bm = grid(lambda u, v: f(1 - u, v), nu, lod, w * th)
    return bm


def shellcol(c, w, m):
    """Growth bands across the fan, pale at the hinge."""
    inv = m.inverted()
    return lambda co, n: mixc(SHELLC, c, .25 + .75 * ((inv @ co).xy.length / (w * .6))) * (.93 + .07 * sin((inv @ co).xy.length / w * 30))


def keyshell(a, m, w, col=CORAL, ribs=7, lod=3):
    a.add(scallop(w, ribs, lod), "Plain", shellcol(col, w, m), m, sharp=60, grad=.05)
    a.add(orb(12, 6), "Plain", SHELLC, m @ T((0, w * .06, w * .07)) @ scl(w * .13, w * .09, w * .09), sharp=80)


def window(a, m, w, h, col=CORAL, key=True):
    """Blind window: dark niche, a frame of cockles, a fan shell on top. m = emblem space on the wall, v = 0 at the sill."""
    o = arch2(w, h)
    a.add(decal(o, (w, h * 1.1), 1.1, .1, h=w / 18, tol=w / 45, round_=1), "Sand", lambda co, n: rgb("#8F6538"), m @ T((0, 0, -.75)), glow=True)
    P = archpath(w + w * .24, h + w * .12, w * .27)
    f = cut(U(*[circ(x, y, w * .165) for x, y in P], line(P, w * .1)), o)
    a.add(decal(f, (w, h * 1.35), 1.9, w * .09, h=w / 24, tol=w / 42, round_=1), "Plain", lambda co, n: mixc("#F3D3B2", SHELLC, .5 + .5 * noise.noise(co * .9)), m @ T((0, 0, -.8)), sharp=50, grad=.06)
    a.add(box((w * 1.75, w * .26, 2.4), w * .08), "Sand", sand(-99), m @ T((0, -w * .1, .2)))
    if key:
        keyshell(a, m @ T((0, h + w * .06, .85)), w * .78, col)


def waffle(a, p, R, H, n=10, flag=None, lip=True):
    """Upside-down ice-cream cone: wafer, raised waffle lattice, rolled rim."""
    m = T(p)
    cone = lambda u: R * (1 - u) ** .94
    a.add(lathe([(0, -.02 * H), (R * .94, -.02 * H)] + [(max(.02 * R, cone(k / 8)), H * k / 8) for k in range(9)] + [(0, H * 1.005)], max(16, n * 2)), "Plain", lambda co, n_: mixc("#C27C34", "#E3A455", (co.y - p[1]) / H + .25), m, sharp=70)
    sides, pts = (5, 12) if n > 8 else (4, 8)
    for d in (-1, 1):
        for j in range(n):
            P = [V((cone(u) * cos(t), H * u, cone(u) * sin(t))) for u in [.95 * k / (pts - 1) for k in range(pts)] for t in [2 * pi * j / n + d * 2.1 * u]]
            a.add(tube(P, [R * .052, R * .04, R * .02], sides), "Plain", "#F6C47A", m, sharp=70, grad=0)
    if lip:
        a.add(tube([V((R * .97 * cos(t), 0, R * .97 * sin(t))) for t in [2 * pi * k / (n * 3) for k in range(n * 3)]], R * .1, 8, closed=True), "Plain", "#EDB566", m, sharp=80, grad=.05)
    if flag:
        pennant(a, V(p) + V((0, H * .97, 0)), *flag)


def pennant(a, p, h, L, H, col=CORAL, band=SHELLC, yaw=0):
    """Paper swallowtail on a straw. Stands at p, flies toward +x (turned by yaw)."""
    m = T(p, (0, yaw, 0))
    r = max(.12, h * .022)
    a.add(tube([(0, -.6, 0), (0, h, 0)], r, 8), "Wood", "#E9D7B4", m)
    a.add(orb(10, 6), "Plain", SHELLC, m @ T((0, h, 0)) @ scl(r * 2, r * 2, r * 2), sharp=80)
    def cloth(u, v, o=0.0):
        x = L * u * (1 - .26 * (1 - abs(2 * v - 1)))
        return (r + x, h - H * (.08 + v * (1 - .12 * u)) - .06 * L * u, .07 * L * sin(u * 5.2) * u ** .5 + o)
    t = max(.1, H * .05)
    a.add(grid(lambda u, v: cloth(u, v, -t / 2), 12, 6, -t), "Plain", lambda co, n: rgb(col), m, sharp=60, grad=.04)
    a.add(grid(lambda u, v: cloth(.12 + .16 * u, v, -t * .75), 3, 6, -t * 1.5), "Plain", band, m, sharp=60, grad=.04)


def carve(bm, *cutters):
    """bm minus the cutters."""
    obs = []
    for b in (bm,) + cutters:
        bmesh.ops.recalc_face_normals(b, faces=b.faces[:])
        if b.calc_volume(signed=True) < 0:
            bmesh.ops.reverse_faces(b, faces=b.faces[:])
        me = bpy.data.meshes.new("c")
        b.to_mesh(me)
        b.free()
        obs.append(bpy.data.objects.new("c", me))
        bpy.context.scene.collection.objects.link(obs[-1])
    for c in obs[1:]:
        m = obs[0].modifiers.new("b", "BOOLEAN")
        m.object, m.operation, m.solver = c, "DIFFERENCE", "EXACT"
    out = bmesh.new()
    out.from_mesh(bpy.data.meshes.new_from_object(obs[0].evaluated_get(bpy.context.evaluated_depsgraph_get())))
    for o in obs:
        bpy.data.objects.remove(o)
    bmesh.ops.dissolve_degenerate(out, edges=out.edges[:], dist=1e-3)
    return out


# ------------------------------------------------------------------ the castle
def tier(R, y0, y1, seg, n, amp, foot):
    """One bucketful of sand: crumbly foot, fluted wall, rolled lip at radius R, flat deck at y1."""
    H = y1 - y0
    W = R - 1.1 - amp
    prof = [(0, y0), (R + foot, y0), (R + foot * .9, y0 + .9), (R + foot * .35, y0 + 2.0), (R - .7, y0 + 3.0), (W + .5, y0 + 4.2), (W + .3, y0 + 5.6)]
    prof += [(W + .3 * (1 - k / 5), y0 + 5.6 + (H - 12.2) * k / 5) for k in range(1, 6)]
    prof += [(W, y1 - 5.4), (R - 1, y1 - 4.4), (R - .15, y1 - 3.4), (R, y1 - 2.2), (R - .1, y1 - .9), (R - .7, y1 - .15), (R - 1.4, y1)] + [(R * k, y1) for k in (.86, .72, .5, .25)] + [(0, y1)]
    return moulded(prof, seg, n, amp, y0 + 4.6, y1 - 5.2, .5)


def keep(a):
    """Decks y 28, 54, 78. Hall: radius 35, floor y .6, ceiling y 24, door 14 x 17 through the front."""
    a.ao, a.ao_amt = 11, .5
    bm, g = tier(46, 0, 28, 192, 32, .8, 1.6)
    hall = lathe([(0, .6)] + [(r, .6) for r in (9, 18, 27, 35)] + [(35, y) for y in (4, 8, 12, 16, 19.5)] + [(34.4, 21.8), (32.6, 23.4), (30, 24)] + [(r, 24) for r in (24, 17, 9)] + [(0, 24)], 72)
    door = decal(arch2(14, 16.4), (9, 18), 20, .05, h=.25, tol=.04, round_=1)
    bmesh.ops.transform(door, matrix=T((0, .6, -32)) @ FRONT, verts=door.verts[:])
    inside = lambda co: math.hypot(co.x, co.z) < 43.6 and co.y < 25
    a.add(carve(bm, hall, door), "Sand", sand(4, g, inside), sharp=48)
    a.add(tier(32, 27.6, 54, 144, 24, .7, .7)[0], "Sand", sand(-99, lambda co: max(0, -cos(24 * math.atan2(co.z, co.x))) * (32 < co.y < 48.6)), sharp=48)
    a.add(tier(19, 53.6, 78, 96, 16, .6, .6)[0], "Sand", sand(-99, lambda co: max(0, -cos(16 * math.atan2(co.z, co.x))) * (58 < co.y < 72.6)), sharp=48)
    merlons(a, 45.4, 28, 4.6, 3.2, 5, skip=(2,))
    merlons(a, 31.4, 54, 4.4, 3.0, 3)
    merlons(a, 18.5, 78, 4.0, 2.6, 2, crenel=.5)
    for q in range(4):                                                                        # cone turrets in the corners of the first deck
        p = pol(45 + 90 * q, 43.6, 0)
        b, gg = moulded([(0, 18), (.7, 18.3), (1.9, 20.4), (3.2, 23.2), (3.6, 24.6), (3.5, 26), (3.1, 28), (3.0, 31), (2.95, 34), (3.5, 35), (3.6, 36.2), (3.2, 37), (0, 37)], 32, 8, .22, 27, 34.6, .12)
        a.add(b, "Sand", sand(-99, gg), T(p), sharp=48)
        waffle(a, (p.x, 37.2, p.z), 4.1, 11.5, 8, (4.6, 4.2, 2.6, (CORAL, AQUA)[q % 2], SHELLC, 20 * q))
        for s in (-1, 1):                                                                      # paper flags on the top crown
            if s == (1 if q % 2 else -1):
                pennant(a, pol(45 + 90 * q + s * 16, 17.2, 81.6), 9.5, 6.5, 3.8, (AQUA, CORAL)[q % 2], SHELLC, 15 * q - 20)
    for az in (36, 72, 108, 144, 180, 216, 252, 288, 324):
        window(a, turn(az, 45.2, 9.6) @ FRONT, 5.6, 9.2, (CORAL, "#F6A6B4")[az % 72 == 0])
    for az in (0, 60, 120, 180, 240, 300):
        window(a, turn(az, 31.2, 36.6) @ FRONT, (5, 6.4)[az == 0], (8.6, 10)[az == 0], (AQUA, CORAL)[az == 0])
    for az in (0, 90, 180, 270):
        window(a, turn(az, 18.2, 61.6) @ FRONT, 4.2, 7.6, CORAL)
    # the great door
    m = T((0, 0, -45.6)) @ FRONT
    P = archpath(17.4, 18.7, 2.2)
    rim = cut(U(*[circ(x, y, 1.55) for x, y in P], line(P, 1.5)), arch2(14, 17))
    a.add(decal(cut(U(line(P, 2.6), rbox(-9, 4, 5.4, 8, .4), rbox(9, 4, 5.4, 8, .4)), U(arch2(14, 17), rbox(0, -5, 40, 10, .1))), (14, 24), 3.4, .7, h=.3, tol=.05, cuts=4), "Sand", sand(4), m @ T((0, 0, -1.2)), sharp=48)
    a.add(decal(rim, (12, 23), 1.7, .75, h=.22, tol=.04), "Plain", lambda co, n: mixc("#F3C9A8", SHELLC, .6 + .6 * noise.noise(co * .5)), m @ T((0, 0, 1.6)), sharp=55, grad=.05)
    keyshell(a, m @ T((0, 18.6, 2.6)), 9.5, CORAL, 9, 5)
    for s in (-1, 1):
        a.add(orb(18, 10), "Plain", AQUA, m @ T((s * 9, 9.3, 2.4)) @ scl(1.5, 1.5, 1.2), sharp=80)
    a.add(lathe([(0, 0), (9.5, 0), (9.1, .35), (8, .58), (0, .6)], 48), "Sand", sand(4), T((0, 0, -45.5)), sharp=40)      # patted doorstep
    # the hall
    def rosette(v, t):
        k = .5 + .5 * cos(16 * t)
        r = 15.5 * v * (1 + .05 * k * v)
        return V((r * cos(t), 24.3 - (1.5 * sin(pi * min(1, .12 + .86 * v)) ** .7 * (.55 + .45 * k)) - .1, r * sin(t)))
    rings = [[rosette(v, 2 * pi * k / 96) for k in range(96)] for v in (.08, .25, .45, .65, .82, .93, 1.0)]
    a.add(loft(rings + [[V((p.x * .98, 24.4, p.z * .98)) for p in rings[-1]]]), "Plain", lambda co, n: mixc("#FFB9A6", SHELLC, math.hypot(co.x, co.z) / 12) * (.88 + .12 * cos(16 * math.atan2(co.z, co.x))), sharp=70, grad=0)
    a.add(orb(24, 12), "Plain", AQUA, T((0, 23.2, 0)) @ scl(2.3, 1.7, 2.3), sharp=80, grad=0)
    for k in range(12):                                                                        # ribs up the wall, each with a shell on its head
        az = 15 + 30 * k
        a.add(cap_((0, .4, 0), (0, 19.4, 0), 1.35, 1.15), "Sand", sand(-99), turn(az, 35.3), sharp=60)
        keyshell(a, turn(az, 33.9, 18.8) @ T((0, 0, 0)), 4.2, (CORAL, AQUA)[k % 2], 5, 3)


def cap_(p, q, r0, r1, n=6):
    """Round-ended post along y."""
    return lathe([(0, p[1])] + [(r0 + (r1 - r0) * k / n, p[1] + (q[1] - p[1]) * k / n) for k in range(n + 1)] + [(r1 * .7, q[1] + r1 * .55), (0, q[1] + r1 * .75)], 14)


def tower(a):
    a.ao = 8
    b, g = moulded([(0, 0), (12.5, 0), (12.5, 2.2), (12.2, 3.2), (11.4, 3.8), (11.25, 5)] + [(11.25 - 1.45 * k / 5, 5 + 22 * k / 5) for k in range(1, 6)] + [(9.8, 27.8), (10.5, 28.8), (10.7, 30), (10.5, 31.2), (9.95, 32), (9.95, 33), (10.5, 33.4), (10.5, 33.8), (10.1, 34), (7, 34), (3.5, 34), (0, 34)], 96, 16, .5, 4, 27.6, .25)
    a.add(b, "Sand", sand(4, g), sharp=48)
    for k in range(8):
        a.add(merlon(4.6, 3, 2.2, 9.2), "Sand", sand(-99), T((0, 34, 0), (0, 45 * k + 22.5, 0)), sharp=50)
    for az in (0, 90, 180, 270):
        window(a, turn(az, 10.9, 13) @ FRONT, 3.8, 7, CORAL)
    for k in range(16):                                                                        # a string of cockles under the rim
        a.add(orb(8, 5), "Plain", (SHELLC, "#FFC2AE")[k % 2], turn(22.5 * k, 10.75, 30) @ scl(.95, .8, .5), sharp=70)


def towercone(a):
    a.ao = 7
    b, g = moulded([(0, 0), (8, 0), (8, 1.8), (7.7, 2.6), (7.2, 3.2), (7.1, 5)] + [(7.1 - .5 * k / 6, 5 + 33 * k / 6) for k in range(1, 7)] + [(6.6, 39), (7.6, 40.2), (8, 41.6), (8, 43.4), (7.4, 45), (6, 46), (0, 46)], 72, 12, .4, 4, 38.6, .22)
    a.add(b, "Sand", sand(4, g), sharp=48)
    for k, az in enumerate((0, 120, 240)):
        window(a, turn(az, 7.0, 10) @ FRONT, 3, 6.4, AQUA)
        window(a, turn(az + 60, 6.8, 24) @ FRONT, 3, 6.4, CORAL)
    # the ice cream that was in it
    def drip(t):
        return 3.2 * max(0, cos(5 * t + .6)) ** 2 + 2.2 * max(0, cos(7 * t + 2)) ** 3
    N = 70
    R = [[V((r * cos(t), y - (drip(t) if j in (2, 3) else 0), r * sin(t))) for t in [2 * pi * k / N for k in range(N)]] for j, (r, y) in enumerate(((7, 47.4), (9.3, 46.6), (9.25, 44.6), (8.35, 44.2), (7.2, 45.6)))]
    a.add(loft(R), "Plain", lambda co, n: mixc("#FF9FA6", "#FFD3CC", (co.y - 41) / 6), sharp=75, grad=0)
    waffle(a, (0, 46.6, 0), 10, 27.4, 14, (9, 7.5, 4.6, CORAL, SHELLC, 25))


def panel(w, h, d, flute, amp=.45, taper=.07, k=1.0):
    """Slab of patted sand, w along x, flat top; both faces fluted every `flute` studs. k scales the mouldings."""
    n = int(w / flute * 5)
    Y = [0, 1.4, 2.6, 3.6, 5.4, h / k * .42, h / k * .6, h / k - 4.6, h / k - 3.2, h / k - 2.2, h / k - .7]
    O = [.5, .5, .2, -.15, -.2, -.2, -.2, -.2, .0, .25, .25]                                      # foot and lip stand proud of the fluted part
    half = [(y * k, o * k, 3 <= i <= 7) for i, (y, o) in enumerate(zip(Y, O))]
    rings = []
    for i in range(n + 1):
        x = -w / 2 + w * i / n
        e = k * .35 if i in (0, n) else 0
        f = amp * math.tanh(2 * cos(2 * pi * x / flute))
        side = [(y, d / 2 - e + o + taper * d * .5 * (1 - y / h) + (f if fl else 0) + .25 * k * noise.noise(V((x * .2 / k, y * .2 / k, 3)))) for y, o, fl in half] + [(h, d / 2 - .7 * k - e), (h, d * .2)]
        rings.append([V((x, y, -z)) for y, z in side] + [V((x, y, z)) for y, z in side[::-1]])
    for e in (0, -1):                                                                               # end faces shade evenly
        c = sum(rings[e], V((0, 0, 0))) / len(rings[e])
        rings.insert(0 if e == 0 else len(rings), [c.lerp(p, .55) for p in rings[e]])
    return loft(rings), lambda co: max(0, -cos(2 * pi * co.x / flute)) * (3.4 * k < co.y < h - 4 * k)


def archblock(w, h, W, H, d, step=2.0, nv=4):
    """Wall W x H x d with a round-topped opening w x h through it, all quads."""
    P = archpath(w, h, step)
    P = [(-w / 2, -.5)] + P + [(w / 2, -.5)]
    cy = h - w / 2
    rings = []
    for x, y in P:
        if y <= cy + 1e-6:
            q = (math.copysign(W / 2, x), y)
        else:
            t = min(W / 2 / max(abs(x), 1e-6), (H - cy) / (y - cy))
            q = (x * t, cy + (y - cy) * t)
        F = [(x + (q[0] - x) * k / nv, y + (q[1] - y) * k / nv) for k in range(nv + 1)]
        rings.append([V((u, v, -d / 2)) for u, v in F] + [V((F[-1][0], F[-1][1], d / 2 * (k / 2 - 1))) for k in (1, 2, 3)] + [V((u, v, d / 2)) for u, v in F[::-1]] + [V((x, y, d / 2 * (1 - k / 2))) for k in (1, 2, 3)])
    return loft(rings)


def wall(a):
    a.ao = 6
    b, g = panel(40, 18, 7.6, 4)
    a.add(b, "Sand", sand(4, g), sharp=48)
    for s in (-1, 1):
        for k in range(-2, 3):
            a.add(merlon(5, 2.5, 1.7), "Sand", sand(-99), T((8 * k, 18, s * 3.1)), sharp=50)
        m = (FRONT if s < 0 else T()) @ T((0, 0, 3.9))
        for x in (-12, 12):
            window(a, m @ T((x, 6.2, 0)), 3.2, 6, CORAL)
        keyshell(a, m @ T((0, 5.6, .3)), 7.5, "#F6A6B4", 9, 4)


def fort(a, half, rx, rz, top, w, h, merl, wet=4.0, seg=72, n=12):
    """Two bucket towers and an arch between them; opening w x h, deck at `top`."""
    for s in (-1, 1):
        R = rx
        b, g = moulded([(0, 0), (R, 0), (R, 2), (R - .25, 2.8), (R - .75, 3.4)] + [(R - .8 - .25 * k / 5, 5 + (top - 11) * k / 5) for k in range(6)] + [(R - .5, top - 4.6), (R, top - 3.4), (R, top - 1.4), (R - .4, top - .3), (R - 1, top), (R * .5, top), (0, top)], seg, n, .32, 4, top - 5.4, .18, 1, rz / rx)
        m = T((s * (half - rx), 0, 0))
        inv = m.inverted()
        a.add(b, "Sand", lambda co, nn, g=g, inv=inv, f=sand(wet, g): f(inv @ co, nn), m, sharp=48)
    d = rz * 1.66
    a.add(archblock(w, h, (half - rx) * 2, top, d), "Sand", sand(wet), sharp=40)
    for s in (-1, 1):
        m = (FRONT if s < 0 else T()) @ T((0, 0, d / 2 - .1))
        P = archpath(w + 2.6, h + 1.3, 1.9)
        a.add(decal(cut(U(*[circ(x, y, 1.25) for x, y in P], line(P, 1.15)), U(arch2(w, h), rbox(0, -3, 2 * w, 6, .1))), (w, h + 4), 1.3, .6, h=.22, tol=.04), "Plain", lambda co, n: mixc("#F3C9A8", SHELLC, .6 + .6 * noise.noise(co * .5)), m, sharp=55, grad=.05)
    return d


def gatehouse(a):
    """Opening 16 x 20, walkway y 26; the deck is open at both ends."""
    a.ao = 6
    d = fort(a, 20, 6, 5, 26, 16, 20, None)
    for s in (-1, 1):
        m = (FRONT if s < 0 else T())
        for x in (-5, 0, 5):
            a.add(merlon(3.4, 2.8, 1.6), "Sand", sand(-99), m @ T((x, 26, d / 2 - .85)), sharp=50)
        for x in (-14, 14):
            for q in (-48, 0, 48):
                a.add(merlon(3.3, 2.8, 1.7), "Sand", sand(-99), m @ T((x + 4.9 * sin(rad(q)), 26, 4.1 * cos(rad(q))), (0, q * .9, 0)), sharp=50)
            window(a, m @ T((x, 10, 4.6)), 3, 6, AQUA)
        keyshell(a, m @ T((0, 20.3, d / 2 - .3)), 6.5, CORAL, 9, 4)


def minitower(a):
    a.ao = 2
    b, g = moulded([(0, 0), (1.7, 0), (1.7, .4), (1.55, .6), (1.5, 1), (1.45, 2), (1.4, 3), (1.45, 3.3), (1.6, 3.5), (1.6, 3.9), (1.5, 4.05), (0, 4.05)], 48, 12, .07, .6, 3.3, .04)
    a.add(b, "Sand", sand(.7, g), sharp=48)
    for k in range(6):
        a.add(merlon(.95, .95, .5, 1.28), "Sand", sand(-99), T((0, 4.05, 0), (0, 60 * k, 0)), sharp=50)
    keyshell(a, turn(0, 1.5, 1.7) @ FRONT, 1.1, CORAL, 5, 3)


def miniblock(a):
    a.ao = 2
    b, g = panel(4.4, 3, 3.1, .88, .07, .05, .16)
    a.add(b, "Sand", sand(.6, g), sharp=48)
    for s in (-1, 1):
        a.add(decal(star2(1.0, .54, .16), 1.2, .45, .09, tol=.02), "Sand", lambda co, n: rgb(SANDL), (FRONT if s < 0 else T()) @ T((0, 1.5, 1.32)), sharp=45, grad=.05)


# ------------------------------------------------------------------ palms, beach things
def frond(P, W, fold, th, notch=6):
    """Folded palm leaf with saw-cut edges and real thickness."""
    n = len(P)
    P = [V(p) for p in P]
    d = P[-1] - P[0]
    side = V((-d.z, 0, d.x)).normalized()
    rings = []
    for i in range(n):
        u = i / (n - 1)
        t = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized()
        N = side.cross(t).normalized()
        N = N if N.y >= -.2 else -N
        w = W * max(.05, sin(pi * min(1, .1 + .9 * u))) ** .6 * (1 - .3 * ((u * notch) % 1)) if i < n - 1 else .05
        k = th * (1 - .6 * u)
        S = [(-1, -fold), (-.5, -fold * .4), (0, 0), (.5, -fold * .4), (1, -fold), (.5, -fold * .4 - k / w), (0, -1.5 * k / w), (-.5, -fold * .4 - k / w)]
        rings.append([P[i] + side * (x * w) + N * (y * w) for x, y in S])
    return loft(rings)


def palm(H, lean, r0, n, L, flat):
    def f(a):
        a.ao = 5
        top = V((lean, H - (2.2 if flat else 4.2), lean * .12))
        K = 13
        P = spline([(0, -1, 0), (lean * .12, H * .22, 0), (lean * .62, H * .6, lean * .1), top], 3 * K + 1)
        bm = bmesh.new()
        rings = []
        for i, p in enumerate(P):
            t = (P[min(i + 1, 3 * K)] - P[max(i - 1, 0)]).normalized()
            q = V((0, 1, 0)).rotation_difference(t)
            u = i / (3 * K)
            r = r0 * (1 - .42 * u + .5 * max(0, .12 - u) * 4) * (1.0, 1.1, 1.24)[i % 3]
            rings.append([p + q @ V((r * cos(s), 0, r * sin(s))) for s in [2 * pi * k / 13 for k in range(13)]])
        bm.free()
        a.add(loft(rings), "Wood", lambda co, nn: mixc("#A87848", "#E2B884", .55 + .4 * nn.y + .3 * noise.noise(co * .6)), sharp=50)
        green = lambda co, nn: mixc(GRD, GRL, .25 + .75 * clamp((co - top).length / L)) * (1 if nn.y > 0 else .78)
        for k in range(n):
            az = 360 * k / n + (9 if k % 2 else -6)
            o = pol(az, 1)
            l = L * (1 + .1 * sin(k * 2.4))
            if flat:
                S = [(0, 1.2), (.3, 1.9), (.62, 1.9), (.88, 1.1), (1, .1)]
            else:
                up = .8 if k % 2 else 0
                S = [(0, .8), (.28, 3.4 + up), (.6, 2.8 + up), (.86, -.6 + up), (1, -4 + up)]
            a.add(frond(spline([top + o * (l * x) + V((0, y, 0)) for x, y in S], 25), L * (.23 if flat else .2), .34 if not flat else .16, .42), "Leaf", green, sharp=42, grad=0)
        if flat:
            a.add(orb(20, 8), "Leaf", lambda co, nn: mixc(GRD, GRL, .5 + .5 * nn.y), T(top + V((0, 1.1, 0))) @ scl(2.8, 1.0, 2.8), sharp=80)
        else:
            a.add(blade(spline([top, top + V((.6, 3, .4)), top + V((1.8, 5, .8))], 7), [.5, 1.2, .05], .25, (0, 0, 1), 0, 0, 10), "Leaf", GRL, sharp=70)
        for k in range(3):
            c = top + pol(120 * k + 40, 1.7, -1.1)
            a.add(orb(16, 9), "Plain", lambda co, nn: mixc("#5A3620", "#9A6638", .5 + .5 * nn.y), T(c) @ scl(1.35, 1.45, 1.35), sharp=80)
    return f


def parasoltop(a):
    """Canopy radius 8, lower rim at y 0, knob at 3.6."""
    a.ao = 3
    N = 8
    dome_ = lambda r: 3.05 * (1 - (r / 8) ** 2.1) ** .9 if r < 8 else 0
    def P(t, v, dn=0.0):
        e = abs(((t * N / (2 * pi)) % 1) - .5) * 2                                          # 0 mid panel .. 1 at a rib
        r = 8 * min(v, 1) * (1 - .035 * (1 - e ** 2) * v)
        y = .62 + dome_(8 * min(v, 1)) * (1 - .05 * (1 - e * e)) - max(0, v - 1) * 3.1 * (.42 + .58 * math.sqrt(max(0, 1 - e * e)))
        return V(((r - dn * .4) * cos(t), y - dn * (v <= 1), (r - dn * .4) * sin(t)))
    for k in range(N):
        t0, t1 = 2 * pi * k / N, 2 * pi * (k + 1) / N
        V_ = [.05, .25, .5, .72, .9, 1.0, 1.1, 1.2]
        bm = bmesh.new()
        up = [[bm.verts.new(P(t0 + (t1 - t0) * i / 8, v)) for v in V_] for i in range(9)]
        lo = [[bm.verts.new(P(t0 + (t1 - t0) * i / 8, v, .28)) for v in V_] for i in range(9)]
        for g_, s in ((up, 1), (lo, -1)):
            for i in range(8):
                for j in range(len(V_) - 1):
                    q = (g_[i][j], g_[i][j + 1], g_[i + 1][j + 1], g_[i + 1][j])
                    bm.faces.new(q[::s])
        ring = [(i, 0) for i in range(8)] + [(8, j) for j in range(len(V_) - 1)] + [(i, len(V_) - 1) for i in range(8, 0, -1)] + [(0, j) for j in range(len(V_) - 1, 0, -1)]
        for (i, j), (p, q) in zip(ring, ring[1:] + ring[:1]):
            bm.faces.new((up[i][j], up[p][q], lo[p][q], lo[i][j]))
        a.add(bm, "Weave", (CORAL, SHELLC)[k % 2], sharp=55, grad=.06)
        c, s = cos(t0), sin(t0)
        a.add(tube([V((r * c, .5 + dome_(r) - .25, r * s)) for r in (.6, 2, 4, 6, 7.9)], [.16, .12], 6), "Plain", SHELLC, sharp=80)
        a.add(orb(10, 6), "Plain", AQUA, T((7.95 * c, .6, 7.95 * s)) @ scl(.3, .3, .3), sharp=80)
    a.lathe([(0, 2.6), (.9, 2.7), (1.0, 3.35), (.6, 3.65), (.42, 3.7), (.5, 4.0), (.36, 4.25), (0, 4.3)], "Plain", AQUA, seg=20)
    xform(a, scl(1, 3.6 / 4.3, 1))


def parasolpole(a):
    a.ao = 2
    a.lathe([(0, 0), (.16, .25), (.55, 1.8), (.55, 2.2)] + [(.55, 2.2 + 13.4 * k / 5) for k in range(1, 6)] + [(.45, 15.95), (0, 16)], "Plain", SHELLC, seg=18)
    def rib(u, v):
        y = min(15.4, max(2.3, 2.1 + 14.6 * u + (v - .5) * 1.1))
        return (.585 * cos(14 * u), y, .585 * sin(14 * u))
    a.add(grid(rib, 60, 2, .1), "Plain", CORAL, sharp=60, grad=0)


def beachball(a):
    a.ao = 3
    cols = (CORAL, SHELLC, AQUA, "#FFD65E", "#4C8DE8", "#FF9FB4")
    for k in range(6):
        def S(u, v, r=6.0, k=k):
            t, p = 2 * pi * (k + .012 + .976 * u) / 6, rad(9 + 162 * v)
            rr = r * (1 - .035 * max(abs(2 * u - 1), abs(2 * v - 1)) ** 10)
            return (rr * sin(p) * cos(t), rr * cos(p), rr * sin(p) * sin(t))
        a.add(grid(S, 7, 16, .6), "Plain", cols[k], sharp=75, grad=.05)
    a.add(orb(28, 14), "Plain", "#D8CBB8", scl(5.75, 5.75, 5.75), sharp=80)
    for s in (-1, 1):
        a.add(dome(rad(11), 6.06, 24, 3, .95), "Plain", WHITE, T(r=(0 if s > 0 else 180, 0, 0)), sharp=60)
    a.lathe([(0, 5.9), (.55, 5.95), (.5, 6.25), (.28, 6.3), (.28, 6.5), (0, 6.52)], "Plain", "#E9DFD0", r=(38, 30, 0), seg=14)


def bucket(a):
    """Open side up: 12 tall, rim radius 6.5, star mould in the bottom."""
    a.ao = 5
    R = lambda y: 4.7 + 1.5 * y / 12
    a.lathe([(0, 0), (4.3, 0), (4.7, .35)] + [(R(y), y) for y in (2, 4, 6, 8, 10)] + [(6.15, 11.1), (6.45, 11.3), (6.5, 11.75), (6.3, 12), (5.95, 12), (5.75, 11.6)] + [(R(y) - .45, y) for y in (10, 7, 4, 1.4)] + [(3.9, .9), (0, .9)], "Plain",
            lambda co, n: mixc("#1E9FA6", "#4FD6CF", co.y / 12), seg=40, sharp=45)
    a.lathe([(R(8.3), 8.2), (R(8.3) + .22, 8.3), (R(9.4) + .22, 9.5), (R(9.4), 9.6), (R(8.3) - .1, 8.9), (R(8.3), 8.2)], "Plain", SHELLC, seg=40, sharp=60)
    a.add(decal(star2(3.1, .55, .45), 3.6, 1.1, .3, tol=.04), "Plain", "#2FB3B4", T((0, .8, 0)) @ UP, sharp=50)
    a.add(decal(star2(2.1, .55, .3), 2.6, .5, .18, tol=.03), "Plain", CORAL, T((0, 4.6, -5.1), (7, 0, 0)) @ FRONT, sharp=50)
    for s in (-1, 1):
        a.add(cyl_((s * 5.9, 10.6, 0), (s * 7.0, 10.6, 0), .75, 16), "Plain", CORAL, sharp=45)
    P = [V((6.75 * cos(t), 10.6 - 5.4 * sin(t), 0 + 6.95 * sin(t))) for t in [pi * k / 24 for k in range(25)]]
    a.add(tube(P, .42, 10), "Plain", CORAL, sharp=80)
    a.add(tube(P[9:16], .72, 12), "Plain", SHELLC, sharp=60)


def spade(a):
    """Blade tip at the origin, runs to z -66. Everything flat on top at y 0."""
    a.ao = 4
    lay = T((0, -1.7, 0)) @ T(r=(-90, 0, 0))                                                    # emblem v = -z
    blade_ = melt2(2.2, both(rbox(0, 9.5, 16, 19, 3.2), circ(0, 15.5, 15.6)), rbox(0, 20, 7, 10, 1.5))
    a.add(decal(blade_, (9, 27), 1.7, .5, tol=.04, cuts=3), "Plain", lambda co, n: mixc("#E8553F", "#FF8B72", .5 + .5 * n.y), lay, sharp=45, grad=0)
    a.add(decal(rbox(0, 37, 6, 40, 1.2), (4, 58), 1.7, .5, h=.3, tol=.03, cuts=3), "Plain", lambda co, n: mixc("#E8553F", "#FF8B72", .5 + .5 * n.y), lay, sharp=45, grad=0)
    grip = cut(U(rbox(0, 60.4, 13, 11.2, 3.2), rbox(0, 54.5, 7.4, 4, 1)), rbox(0, 60.8, 7.6, 5.2, 1.8))
    a.add(decal(grip, (8, 67), 2.0, .6, h=.3, tol=.04, cuts=3), "Plain", SHELLC, T((0, -.15, 0)) @ lay, sharp=45)
    a.add(decal(star2(3.4, .55, .5), 4, .2, .08, tol=.04), "Plain", SHELLC, T((0, -.12, -9.5)) @ UP, grad=0)
    a.add(tube([(0, -1.6, -15), (0, -2.3, -24), (0, -2.3, -50), (0, -1.6, -56)], [.8, 2.0, 2.0, .9], 12, flat=.7), "Plain", "#D94A36", sharp=80)         # spine underneath


def duckring(a):
    air(a, 3.0)
    Y, YEL = .5, "#FFD84D"
    wob = lambda t: 1 + .012 * cos(22 * t)
    a.add(tube([V((5.4 * cos(t), Y, 5.4 * sin(t))) for t in [2 * pi * k / 48 for k in range(48)]], 2.6, 16, closed=True), "Plain", lambda co, n: mixc("#F2B52C", "#FFE272", .55 + .5 * n.y), sharp=80, grad=0)
    for r, y in ((5.4, 2.6), (5.4, -2.6), (7.98, 0), (2.82, 0)):                                  # welded seams
        a.add(tube([V((r * cos(t), Y + y, r * sin(t))) for t in [2 * pi * k / 48 for k in range(48)]], .09, 4, closed=True), "Plain", "#E5A21F", sharp=80, grad=0)
    a.add(melt([ell((0, 2.6, -6.0), (1.9, 2.4, 1.9)), ell((0, 5.0, -6.3), (2.3, 2.15, 2.3))], .28, 5, 1100), "Plain", lambda co, n: mixc("#F2B52C", "#FFE272", .55 + .5 * n.y), sharp=80, grad=0)
    a.add(melt([ell((0, 4.75, -8.6), (1.35, .42, 1.25)), ell((0, 4.3, -8.3), (1.1, .34, .95))], .14, 2, 500), "Plain", lambda co, n: mixc("#E8692A", "#FF9A4A", .5 + .5 * n.y), sharp=80, grad=0)
    for s in (-1, 1):
        eyeball(a, (s * 1.45, 5.65, -7.75), .62, (0, s * -34, 0), (s * .1, -.05), 34, None, YEL, .25, s * -6, .7)
        a.add(tube(spline([(s * 2.6, 3.0, -4.2), (s * 4.6, 3.35, -2.4), (s * 5.4, 3.2, .4)], 9), [.15, .9, .2], 8, flat=.45), "Plain", "#FFE88A", sharp=80)        # wings
    a.add(melt([ell((0, 2.4, 6.4), (1.9, 1.3, 1.6)), ell((0, 3.5, 7.4), (1.1, .9, 1.1))], .22, 4, 500), "Plain", lambda co, n: mixc("#F2B52C", "#FFE272", .55 + .5 * n.y), sharp=80, grad=0)
    a.add(cyl_((1.6, 3.0, 4.9), (1.75, 3.55, 5.1), .34, 12), "Plain", SHELLC)


def lounger(a):
    """Back rest at +z."""
    a.ao = 2.5
    for s in (-1, 1):
        P = spline([(s * 3.5, 1.9, -7.8), (s * 3.5, 2.0, -3), (s * 3.5, 1.95, 2.0)], 8)
        a.add(tube(P, .36, 8, flat=1.3), "Wood", WOODD, sharp=60)
        a.add(tube([(s * 3.5, 1.9, 1.6), (s * 3.5, 4.0, 7.7)], .34, 8, flat=1.2), "Wood", WOODD, sharp=60)
        for z in (-6.4, 1.6, 6.2):
            a.box((s * 3.5, .95, z), (.6, 1.9, .9), "Wood", WOODD, bev=.14)
        a.add(tube([(s * 3.5, 1.0, 1.7), (s * 3.5, 1.0, 6.3), (s * 3.5, 3.3, 6.0)], .2, 6), "Wood", WOODD, sharp=60)
    for k in range(8):
        a.add(box((7.9, .34, .98), .12), "Wood", grain((WOOD, WOODL)[k % 2], k), T((0, 2.3, -7.4 + 1.18 * k), (0, (k * 37 % 5 - 2) * .4, 0)))
    for k in range(5):
        u = .12 + k * .2
        a.add(box((7.9, .34, 1.05), .12), "Wood", grain((WOOD, WOODL)[k % 2], k), T((0, 2.2 + 2.05 * u, 1.9 + 5.9 * u), (-19, 0, 0)))
    a.add(box((5.6, .95, 2.1), .42, .9), "Weave", CORAL, T((0, 4.15, 6.5), (-19, 0, 0)), sharp=70)


def towel(a):
    a.ao, a.ao_amt = 1.5, .3
    Y = lambda x, z: .1 + .09 * sin(z * .9 + x * .25) + .06 * sin(x * 1.3 + 1)
    cols = (CORAL, SHELLC, AQUA, SHELLC)
    n = 12
    for k in range(n):
        z0, z1 = -7.6 + 15.2 * k / n, -7.6 + 15.2 * (k + 1) / n
        a.add(grid(lambda u, v: (-4 + 8 * u, Y(-4 + 8 * u, z0 + (z1 - z0) * v) + .06, z0 + (z1 - z0) * v), 10, 2, -.16), "Weave", cols[k % 4], sharp=60, grad=0)
    for s in (-1, 1):
        for k in range(20):
            x = -3.8 + .4 * k
            a.add(tube([(x, Y(x, s * 7.6) + .02, s * 7.5), (x + .05, .06, s * 8)], [.11, .06], 5), "Weave", SHELLC, sharp=80)


def conch(a):
    """Lies along x, spire at -x, pink mouth toward -z."""
    a.ao = 2.5
    turns, n = 5.2, 108
    def at_(u):
        s = math.exp(2.9 * (u - 1))
        t = 2 * pi * turns * u + 1.2
        return V((-5.0 + 7.6 * s, 1.12 * s * 1.35 * cos(t), 1.12 * s * 1.35 * sin(t))), s, t
    P, R = [], []
    for i in range(n):
        p, s, t = at_(i / (n - 1))
        P.append(p)
        R.append(.04 + 1.72 * s)
    col = lambda co, nn: mixc("#F6B48E", SHELLC, .5 + .5 * sin(co.x * 3.1 + 1.5 * math.atan2(co.z, co.y)))
    a.add(tube(P, R, 12), "Plain", col, sharp=70, grad=.1)
    for i in range(54, n - 4, 6):                                                               # knobs on the shoulder
        p, s, t = at_(i / (n - 1))
        d = V((-.45, cos(t), sin(t))).normalized()
        a.add(orb(8, 5), "Plain", SHELLC, T(p + d * (1.72 * s * .92)) @ aim(d) @ scl(.42 * s, .85 * s, .42 * s), sharp=70)
    lip = [V((2.5 + 2.5 * cos(q), -.2 + 1.45 * sin(q) * (1.15 if sin(q) > 0 else 1), -2.05 - .3 * cos(q))) for q in [2 * pi * k / 30 for k in range(30)]]
    a.add(loft([lip, [p * .985 + V((.04, 0, -.35)) for p in lip], [p.lerp(V((2.6, 0, -1.7)), .3) for p in lip], [p.lerp(V((2.6, 0, -.9)), .72) for p in lip]]), "Plain", lambda co, nn: mixc("#E8607A", "#FFC9BC", ((co - V((2.6, 0, -1.2))).length - .6) / 2), sharp=70, grad=0)
    a.add(tube([V((p.x, p.y, p.z - .15)) for p in lip], .3, 8, closed=True), "Plain", SHELLC, sharp=80)
    a.add(melt([ell((1.5, .1, -.3), (3.1, 2.3, 2.0)), ell((3.6, -.2, -.9), (1.8, 1.45, 1.25))], .25, 5, 800), "Plain", col, sharp=80)
    lo = min(v.co.y for _, bm, _, _ in a.parts for v in bm.verts)
    xx = [v.co.x for _, bm, _, _ in a.parts for v in bm.verts]
    xform(a, T((0, 0, 0), s=10 / (max(xx) - min(xx))) @ T((-(max(xx) + min(xx)) / 2, -lo, .5)))


def scallopshell(a):
    a.ao = 2
    m = T((0, .32, 4.2), (-76, 0, 0))
    a.add(scallop(8.6, 11, 9, .24, .08), "Plain", shellcol(CORAL, 8.6, m), m, sharp=60, grad=.05)
    for s in (-1, 1):
        a.add(decal(poly([(0, .1), (1.6, 0), (1.5, .9), (.3, 1.3)], .15), 2.6, .34, .12, tol=.03), "Plain", "#FFD9C4", m @ T((0, .1, .1)) @ scl(s, 1, 1), sharp=50)
    fit_floor(a)


def fit_floor(a):
    xform(a, T((0, -min(v.co.y for _, bm, _, _ in a.parts for v in bm.verts), 0)))


def starfish(a):
    a.ao = 1.5
    N = 80
    R = lambda t: 2.0 + 2.1 * abs(cos(2.5 * t)) ** 1.5
    rings = []
    for v, y in ((.9, 0), (1.0, .22), (.97, .52), (.86, .88), (.68, 1.16), (.46, 1.38), (.22, 1.54), (.06, 1.6)):
        rings.append([V((R(t) * v * sin(t), y * (1 - .22 * (R(t) - 2.0) / 2.1 * (y > .3)), -R(t) * v * cos(t))) for t in [2 * pi * k / N for k in range(N)]])
    a.add(loft(rings), "Plain", lambda co, n: mixc("#F2553F", "#FF9A6B", co.y / 1.4), sharp=75, grad=0)
    for k in range(5):
        for j in range(5):
            r, s = .75 + .68 * j, .3 - .035 * j
            y = 1.62 - .02 * j - .085 * j * j * .9
            a.add(orb(8, 4), "Plain", SHELLC, T(pol(72 * k, r, y - .12)) @ scl(s, .16, s), sharp=80, grad=0)
            if 0 < j < 4:
                for q in (-1, 1):
                    a.add(orb(7, 4), "Plain", "#FFC9A0", T(pol(72 * k + q * 34 / r / 1.5, r, y - .36 - .05 * j)) @ scl(.15, .1, .15), sharp=80, grad=0)


# ------------------------------------------------------------------ the ship in a bottle
BY, BZ, CUTZ = 28.5, 27.0, -7.0
BOT = [(51.2, 0), (51.2, .3), (52, .5), (51.9, .72), (50.8, .87), (48.6, .96), (45.5, 1), (24, 1), (0, 1), (-24, 1), (-45, 1), (-48, .975), (-51, .91), (-54, .79), (-56.5, .65), (-59, .51), (-61.5, .415), (-64, .375), (-68, .36), (-68.6, .42), (-71.4, .42), (-72, .37)]


BOT = [(51.2, 0)] + [(p.x, min(1.0, p.y)) for p in spline([(x, k, 0) for x, k in BOT[1:]], 43)]


def section(q, by, bz):
    """Back half of the bottle's cross-section, q = 0 top edge .. pi bottom edge."""
    c, s = cos(q), sin(q)
    return by * math.copysign(abs(c) ** .77, c), CUTZ + bz * abs(s) ** .77


def bottle(a):
    """Cut away on the front (-z). Free inside: x +-44, y +-25, z -6 .. 6."""
    a.ao, a.ao_amt, a.ground = 7, .4, False
    NQ = 24
    def skin(st, t0, t1):
        bm = bmesh.new()
        g = []
        for th, end in ((t0, 0), (t1, 1)):
            rows = []
            for i, (x, k) in enumerate(st):
                xx = x - th * clamp((x - 46) / 4)
                rows.append([bm.verts.new((xx, y, z)) for y, z in [section(pi * j / NQ, max(0, BY * k - th * (k > 0)), max(0, BZ * k - th * (k > 0))) for j in range(NQ + 1)]])
            g.append(rows)
        O, I = g
        n = len(st) - 1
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
        return bm
    a.add(skin(BOT, 0, 1.5), "Plain", lambda co, n: mixc("#1F8F86", "#7FDCC6", .45 + .35 * n.y + .012 * co.y), sharp=60, grad=0)
    def sky(co, n):                                                                             # the painted storm
        h = co.y + 2.5 * noise.noise(V((co.x * .05, co.y * .05, 3)))
        if h > 2:
            return mixc("#5B5FA8", "#232A5C", (h - 2) / 20)
        return mixc("#F0A99A", "#5B5FA8", (h + 7) / 9) if h > -7 else mixc("#2793A6", "#1D568C", (h + 25) / 12)
    a.add(skin(BOT[:33], 1.5, 1.9), "Plain", sky, sharp=75, glow=True)
    edge = [V((x, BY * k, CUTZ)) for x, k in BOT[3:]]
    edge = edge + [V((p.x, -p.y, p.z)) for p in edge[::-1]]
    base = [V((52, BY * BOT[3][1] * (1 - k / 4), CUTZ)) for k in range(1, 8)]
    loop = edge + base[::-1]
    for p, r, c, dz in ((loop, 1.15, "#8FE9D2", 0),):
        a.add(tube([q + V((0, 0, dz)) for q in p], r, 10, closed=True), "Plain", c, sharp=80, glow=True)
    a.add(tube([V((q.x, q.y + .35, CUTZ - .95)) for q in edge[4:26]], [.1, .42, .42, .1], 6), "Plain", WHITE, sharp=80, glow=True)          # the shine on the rim
    a.add(tube([V((q.x, -q.y + .2, CUTZ - .95)) for q in edge[3:11]], [.08, .34, .08], 6), "Plain", WHITE, sharp=80, glow=True)
    for x0, x1, q, r in ((36, -8, .62, 1.9), (-15, -27, .62, 1.6), (30, 8, .84, .9)):                                                           # long reflections on the outside
        a.add(tube([V((x0 + (x1 - x0) * k / 10, *section(pi * q * .5, BY - .1, BZ - .1))) for k in range(11)], [.15, r, r, .15], 8, flat=.35), "Plain", "#D6FFF3", sharp=80, glow=True)
    # cut-paper weather, all of it behind z 6.6
    def paper(f, half, z, col, edgec=SHELLC, lift=.42, d=.7, clip=None):
        if edgec:
            a.add(decal(both(grow(f, lift), clip) if clip else grow(f, lift), half, d, .12, h=.5, tol=.06, round_=1), "Plain", edgec, T((0, 0, z + d + .25)) @ FRONT, glow=True, sharp=40)
        a.add(decal(f, half, d, .12, h=.5, tol=.06, round_=1), "Plain", col, T((0, 0, z + d)) @ FRONT, glow=True, sharp=40)
    paper(circ(-19, 10.5, 7.6), (40, 24), 11.9, lambda co, n: rgb("#FFF3C9"), "#8E8BC8", 1.5)
    for x, y, r in ((-21.6, 12.6, 1.7), (-16.6, 8.0, 1.2), (-16.2, 13.4, .8)):
        paper(circ(x, y, r), (40, 24), 11.6, "#F1DDA6", None, d=.5)
    puff = lambda x, y, s: at(U(circ(-4.6, -.4, 2.2), circ(-1.8, 1.0, 3.0), circ(2.0, .7, 2.6), circ(4.9, -.5, 1.9), rbox(0, -1.5, 12, 2.2, 1.1)), x, y, s)
    for x, y, s, z, c in ((27, 12.6, 1.5, 11.4, "#4A4F92"), (3, 15.4, 1.15, 11.2, "#5F64A8"), (-31, 5.4, 1.15, 10.4, "#7A7FBE"), (13, 6.4, .95, 10.6, "#7A7FBE"), (-9.5, 5.0, .85, 10.2, "#6C71B4"), (-38, 14.6, .8, 11.2, "#4A4F92")):
        paper(puff(x, y, s), (46, 24), z, lambda co, n, c=c, y=y: mixc(c, "#B9BBE6", (co.y - y) / 9), "#DADCF6", .38)
    bolt = poly([(0, 7.5), (3.0, 7.5), (1.2, 2.6), (3.6, 2.6), (-1.8, -6.5), (-.3, -.4), (-2.3, -.4)], .15)
    paper(at(bolt, 28, .8, 1.15), (46, 24), 12.4, "#FFF3C9", "#A7B4FF", .4)
    kx, kk = [x for x, _ in BOT[3:]][::-1], [k for _, k in BOT[3:]][::-1]
    def within(z):
        """The bottle's own inside at depth z, so the paper runs right up to the glass."""
        def f(u, v):
            k = np.interp(-u, kx, kk)
            return np.abs(v) - (BY * k - 1.9) * np.clip(1 - (np.clip(z + .9 - CUTZ, 0, None) / (BZ * k - 1.9)) ** 2.6, 0, 1) ** (1 / 2.6)
        return both(f, rbox(3, 0, 106, 60, .1))
    def sea(y0, n, r, off, z):
        """Row of curling crests, all leaning the same way."""
        w = 112 / n
        c = [cut(circ(-54 + w * (k + off), y0 - r * .55, r), circ(-54 + w * (k + off) + r * .62, y0 + r * .2, r * .8)) for k in range(-1, n + 1)]
        return both(U(lambda u, v: v - (y0 - r * .85 + .25 * r * np.cos(2 * pi * (u + 54 - w * (off + .1)) / w)), *c), within(z))
    for y0, n, r, off, z, c0, c1 in ((-5.0, 7, 7.4, .25, 12.4, "#1B4F86", "#3A86B4"), (-11.0, 8, 6.8, .7, 9.8, "#1F6E9E", "#46AFC0"), (-16.6, 9, 6.0, .35, 7.0, "#2793A6", "#86DDD0")):
        paper(sea(y0, n, r, off, z), (58, 27), z, lambda co, nn, c0=c0, c1=c1, y0=y0: mixc(c0, c1, (co.y - y0 + 9) / 11), SHELLC, .4, clip=within(z))
    # cork
    ck = [(-60.5, .33), (-64, .345), (-72.4, .35), (-73, .4), (-75.4, .42), (-76, .4)]
    a.add(loft([[V((x, BY * k * cos(q), CUTZ + .4 + (BY * k * sin(q) if q < pi else 0))) for q in [pi * j / 14 for j in range(15)]] for x, k in ck]), "Wood", lambda co, n: mixc("#B98350", "#E3B67F", .5 + .9 * noise.noise(co * .55)), sharp=45, glow=True)
    # cradles
    hold = lambda u, v: v - (-np.abs(np.clip(1 - (np.abs(u - CUTZ) / BZ) ** 2.6, 0, 1)) ** (1 / 2.6) * BY)        # inside the bottle -> negative above its floor
    for x in (-30, 30):
        f = cut(U(rbox(7, -27.5, 29, 12, 1.4)), lambda u, v: -hold(u, v) - .2, rbox(7, -33.4, 13, 3.4, 1.4))
        bm = decal(f, (24, 35), 7, .7, h=.4, tol=.06, cuts=4)
        a.add(bm, "Wood", lambda co, n: rgb(WOOD) * (.9 + .16 * noise.noise(V((co.x * .3, co.y * .9, co.z * .15)))), T((x - 3.5, 0, 0), (0, 90, 0)) @ scl(-1, 1, 1), sharp=45)
        for z in (-4.6, 18.6):
            a.add(orb(12, 6), "Bronze", BRASS, T((x, -29.5, CUTZ - .2 if z < 0 else 21.7)) @ scl(1, 1, .5), sharp=80)


def btship(a):
    """Bow at -x, castle over x 5 .. 13. Deck top y 0."""
    a.ao = 2.5
    a.ground = False
    hull = poly([(-13.1, -.1), (13.1, -.1), (16, 1.2), (14.6, -2.6), (11.2, -5.8), (7.6, -7.4), (-9.6, -7.4), (-12.4, -5.2)], .1)
    a.add(decal(hull, (18, 9), 3, .35, tol=.05, cuts=1.8), "Wood", lambda co, n: rgb((WOOD, "#B5743C", WOODL)[int((co.y + 20) / 1.8) % 3]), T((0, 0, 1.5)) @ FRONT, sharp=45)
    for y in (-.45, -3.3):
        a.add(box((26.6 - (y < -1) * 1.0, .62, 3.5), .2), "Wood", WOODD, T((.1, y, 0)), sharp=45)
    a.box((0, -.22, 0), (26.2, .44, 3.3), "Wood", WOODL, bev=.12, cuts=3)
    for x in (-7, -2.4, 2.2, 6.8):                                                              # gun ports
        a.add(decal(rbox(0, 0, 2, 1.8, .3), 1.4, .4, .12), "Plain", CORAL, T((x, -2.0, -1.35)) @ FRONT)
        a.add(decal(circ(0, 0, .62), 1.2, .5, .1), "Plain", "#2A2430", T((x, -2.0, -1.4)) @ FRONT, grad=0)
    a.add(box((8, 7.4, 2.8), .3, 2), "Wood", WOOD, T((9, 3.8, 0)), sharp=45)                        # stern castle
    a.box((9, 7.6, 0), (8.6, .8, 3.3), "Wood", WOODD, bev=.25)
    for x in (7, 11):
        a.add(decal(arch2(1.9, 3), 4, .4, .1), "Plain", "#FFE9A8", T((x, 2.6, -1.25)) @ FRONT, glow=True)
        a.add(decal(cut(grow(arch2(1.9, 3), .35), arch2(1.9, 3)), 4, .6, .15, tol=.02), "Plain", SHELLC, T((x, 2.6, -1.25)) @ FRONT)
    for x, h, w in ((-7.4, 15.5, 8.6), (1.2, 19.5, 10.4)):                                         # masts stand behind the walking line
        a.cyl((x, -.5, 1.0), (x, h, 1.0), .42, "Wood", WOODD, r2=.3, seg=10)
        a.cyl((x - w * .54, h - 2.2, .9), (x + w * .54, h - 2.2, .9), .24, "Wood", WOODD, seg=8)
        sail = lambda u, v, x=x, w=w, h=h: (x + w * (u - .5) * (1 + .1 * v), h - 2.4 - (h - 6.6) * v + .5 * sin(pi * u) * (v > .9) * 1.6, .75 - .85 * sin(pi * v) * sin(pi * u))
        a.add(grid(sail, 10, 8, -.22), "Weave", lambda co, n: rgb("#FFF4E2"), sharp=70, grad=.08)
        a.add(grid(lambda u, v, s=sail: V(s(u, .36 + .26 * v)) - V((0, 0, .08)), 10, 3, -.36), "Weave", CORAL, sharp=70, grad=0)
    pennant(a, (1.2, 19.2, 1.0), 2.6, 3.2, 1.7, AQUA)
    keyshell(a, T((-14.4, .3, -1.0)) @ FRONT, 2.4, CORAL, 5, 3)


def btcrow(a):
    a.ao, a.ground = 2.5, False
    s = scl(1, 1, .62)
    a.add(lathe([(0, -3.2), (3.1, -3.2), (3.4, -2.9), (4.2, -.8), (4.5, -.55), (4.5, -.1), (4.35, 0), (0, 0)], 30), "Wood", grain(WOOD), s, sharp=40)
    for y, r in ((-.5, 4.52), (-2.6, 3.62)):
        a.add(tube([V((r * cos(t), y, r * sin(t))) for t in [2 * pi * k / 30 for k in range(30)]], .26, 7, closed=True), "Wood", WOODD, s, sharp=80)
    for k in range(14):
        t = 2 * pi * k / 14
        a.add(box((.5, 2.2, .22), .08), "Wood", WOODL, s @ T((4.0 * cos(t), -1.6, 4.0 * sin(t)), (0, 90 - math.degrees(t), 0)) @ T(r=(20, 0, 0)), grad=.05)
    a.cyl((0, -9, 0), (0, -3, 0), .75, "Wood", WOODD, seg=12)
    for y in (-4.2, -8.2):
        a.lathe([(.7, -.5), (.95, -.35), (.95, .35), (.7, .5), (.7, -.5)], "Weave", CREAM, p=(0, y, 0), seg=14)


def btbarrel(a):
    """Axis along x; the top staves are worn flat at y 0."""
    a.ao, a.ground = 2, False
    R = lambda x: 2.75 - .5 * (x / 3.6) ** 2
    def w(c):
        x, y, z = c.y, c.x, c.z
        return (x, min(y, 2.3) - 2.3, z)
    prof = [(0, -3.3), (1.95, -3.3), (2.0, -3.65), (2.25, -3.65)] + [(R(x), x) for x in (-3.2, -2, -1, 0, 1, 2, 3.2)] + [(2.25, 3.65), (2.0, 3.65), (1.95, 3.3), (0, 3.3)]
    a.add(warp(lathe(prof, 28, lambda c: c * 1.0), w), "Wood", lambda co, n: rgb((WOOD, WOODL)[int((math.atan2(co.z, co.y + 2.3) + 9) * 14 / (2 * pi)) % 2]) if abs(co.x) < 3.4 else rgb(WOODD), sharp=40)
    for x in (-2.6, -1.1, 1.1, 2.6):
        a.add(warp(lathe([(R(x) - .1, x - .3), (R(x) + .13, x - .28), (R(x) + .13, x + .28), (R(x) - .1, x + .3), (R(x) - .1, x - .3)], 28), lambda c: (c.y, min(c.x, 2.28) - 2.3, c.z)), "Bronze", "#6E7C8A", sharp=40)
    a.ball((0, -2.2, -2.8), (.42, .42, .22), "Wood", WOODD, sub=2)


def btcloud(a):
    a.ao, a.ground = 2, False
    f = both(U(circ(-3.6, -1.9, 1.95), circ(-1.0, -2.2, 2.4), circ(1.8, -2.1, 2.3), circ(4.0, -1.8, 1.6), rbox(0, -1.0, 11, 2.0, .95)), lambda u, v: v)
    a.add(decal(both(grow(f, .0), lambda u, v: v), (6.4, 5.2), 3, .35, tol=.03, cuts=1.6), "Plain", lambda co, n: mixc("#B9C4EE", "#FFFFFF", (co.y + 4.6) / 3.6), T((0, 0, 1.5)) @ FRONT, sharp=50, grad=0)
    for x, y, s in ((-2.2, -2.2, 1), (2.2, -2.1, .85)):                                         # paper curls
        P = [(x + s * r * cos(q), y + s * r * sin(q)) for q, r in [(k * .42, .2 + .085 * k) for k in range(15)]]
        a.add(decal(line(P, [.07, .16, .16, .07]), (6, 5), .3, .1, h=.05, tol=.015), "Plain", "#8E9DDC", T((0, 0, -1.3)) @ FRONT, grad=0)


def bttentacle(a):
    """Foot at the origin, curls over toward -x (screen right)."""
    a.ao = 2.5
    P = spline([(1.2, -1, 0), (1.35, 2.5, 0), (.5, 6, 0), (.6, 9.6, 0), (.1, 12.9, 0), (-1.5, 14.0, 0), (-2.5, 12.4, 0), (-1.75, 11.0, 0), (-.9, 11.8, 0)], 46)
    R = [1.75, 1.6, 1.4, 1.2, 1.0, .8, .58, .38, .16]
    rr = lerpr(R, 46)
    a.add(tube(P, R, 14), "Plain", lambda co, n: mixc("#5A2A8C", "#B277E8", .5 + .35 * n.x + .3 * n.y), sharp=80, grad=.05)
    for i in range(3, 43, 3):                                                                    # two rows of suckers down the inner side
        t = (P[i + 1] - P[i - 1]).normalized()
        inn = V((-t.y, t.x, 0))
        for s in (-1, 1):
            d = (inn * .82 + V((0, 0, s * .58))).normalized()
            c, r = P[i] + d * rr[i] * .95, rr[i] * .34
            a.add(lathe([(0, -.1), (1, -.1), (1.08, .18), (.82, .34), (.5, .1), (0, .06)], 10), "Plain", lambda co, n: rgb("#FFC1DC"), Matrix.Translation(c) @ aim(d) @ scl(r, r, r), sharp=70, grad=0)
    for az, y, r in ((200, 4.2, .42), (150, 7.6, .34), (20, 5.8, .3), (170, 1.9, .5)):
        i = min(range(46), key=lambda k: abs(P[k].y - y) + (k > 30) * 99)
        d = V((cos(rad(az)) * -.4 + .6, 0, sin(rad(az)))).normalized()
        spot(a, P[i] + d * rr[i] * .97, d, r, "#8D4FCB", th=.08)
    a.add(tube([V((1.25 + 2.2 * cos(t), .25 + .1 * sin(5 * t), 1.9 * sin(t))) for t in [2 * pi * k / 24 for k in range(24)]], .34, 8, closed=True), "Plain", MINT, sharp=80)      # foam collar


def btwaves(a):
    a.ao, a.ground = 2, False
    def row(y0, n, r, off):
        w = 92 / n
        c = [cut(circ(-46 + w * (k + off), y0 - r, r), circ(-46 + w * (k + off) + r * .62, y0 - r * .25, r * .8)) for k in range(n + 1)]
        return both(U(lambda u, v: v - (y0 - r * 1.35 + .3 * r * np.cos(2 * pi * (u + 46 - w * (off + .1)) / w)), *c), rbox(0, -3.5, 92, 7.0, .3))
    for y0, n, r, off, z, c0, c1 in ((0, 11, 2.7, .3, .4, "#1F6E9C", "#4FB4C6"), (-1.6, 12, 2.4, .75, -1.4, "#2C9AA8", "#9BE8DA")):
        f = row(y0, n, r, off)
        a.add(decal(both(grow(f, .3), rbox(0, -3.5, 92, 7, .3)), (47, 8), .7, .12, h=.2, tol=.04, round_=1), "Plain", SHELLC, T((0, 0, z + 1.1)) @ FRONT, glow=True, sharp=40)
        a.add(decal(f, (47, 8), .9, .15, h=.2, tol=.04, round_=1), "Plain", lambda co, nn, c0=c0, c1=c1, y0=y0: mixc(c0, c1, (co.y - y0 + 6) / 6), T((0, 0, z + .75)) @ FRONT, glow=True, sharp=40)


def btdrum(a):
    """Cannon standing on its tail with a cushion in its mouth. Top y 0."""
    a.ao, a.ground = 2.5, False
    iron = lambda co, n: mixc("#2E3350", "#5E6A92", .45 + .45 * n.y + .2 * n.x)
    a.lathe([(0, -5.2), (1.6, -5.2), (2.4, -4.9), (2.7, -4.2), (2.55, -3.6), (2.85, -3.4), (2.85, -2.8), (2.6, -2.6), (2.7, -1.6), (3.2, -1.35), (3.5, -1.1), (3.5, -.5), (3.25, -.3), (2.8, -.35), (2.7, -1.2), (0, -1.2)], "Bronze", iron, seg=32, sharp=45)
    a.lathe([(0, -1.3), (2.7, -1.3), (2.95, -.95), (2.9, -.55), (2.4, -.18), (1.4, -.02), (0, 0)], "Weave", lambda co, n: mixc("#B51F28", "#F2453F", .4 + .6 * n.y), seg=32, sharp=70)
    a.add(tube([V((2.95 * cos(t), -.75, 2.95 * sin(t))) for t in [2 * pi * k / 32 for k in range(32)]], .17, 6, closed=True), "Plain", SHELLC, sharp=80)
    a.ball((0, -.03, 0), (.45, .09, .45), "Plain", SHELLC, sub=2)
    for s in (-1, 1):
        a.add(decal(cut(rbox(0, -4.4, 5.6, 3.2, .5), circ(0, -2.2, 1.0)), (4, 7), .8, .2, tol=.03), "Wood", WOOD, T((0, 0, s * 2.1 + .4)) @ FRONT, sharp=45)
        for x in (-2.0, 2.0):
            a.add(cyl_((x, -5.3, s * 2.4), (x, -5.3, s * 3.1), .7, 14), "Wood", WOODD, sharp=45)
            a.ball((x, -5.3, s * 3.12), (.25, .25, .12), "Bronze", BRASS, sub=2)


# ------------------------------------------------------------------ the wreck
OLD, OLDL, OLDD = "#8C6E55", "#A98D6C", "#5E4A40"
HW = curve((0, .5), (.05, 4.2), (.13, 9.2), (.26, 13.2), (.45, 14.7), (.7, 14.3), (.88, 12.4), (1, 10.6))
HT = curve((0, 31.5), (.15, 28.6), (.35, 26.4), (.6, 26.2), (.8, 29.5), (1, 34))
HK = curve((0, 17), (.05, 9), (.12, 3.5), (.22, .8), (.4, 0), (.8, 0), (1, 4))


def hullx(s, y):
    t = clamp((HT(s) - y) / (HT(s) - HK(s)))
    p = 2.2 + 4.2 * clamp(s / .3) - 1.2 * clamp((s - .75) / .25)
    return HW(s) * max(0, 1 - t ** p) ** .46


def hullring(s, off=0.0, strakes=11, steps=True):
    """Right rail, down to the keel, up to the left rail. steps = clinker laps."""
    P = []
    for j in range(strakes):
        for t, o in (((j + .001) / strakes, 0), ((j + .999) / strakes, .42)) if steps else ((j / strakes, 0),):
            y = HT(s) + (HK(s) - HT(s)) * t
            P.append(V((max(.05, hullx(s, y) + off + o * (t < .95)), y, 0)))
    P.append(V((.05, HK(s) - max(0, off), 0)))
    return P + [V((-p.x, p.y, 0)) for p in P[::-1]]


def barnacles(a, p, n, k, r, seed):
    rng = random.Random(seed)
    x = V((0, 1, 0)).cross(n).normalized()
    y = n.cross(x)
    for i in range(k):
        q = p + x * rng.uniform(-1, 1) * r * 2.4 + y * rng.uniform(-1, 1) * r * 2.4
        s = r * rng.uniform(.5, 1.1)
        a.add(lathe([(0, -.2), (1, -.2), (.62, .8), (.42, .84), (.34, .4), (0, .35)], 9), "Plain", lambda co, nn: mixc("#CDB9A6", SHELLC, .5 + .5 * nn.y), Matrix.Translation(q) @ aim(n) @ scl(s, s, s), sharp=60)


def weed(a, p, L, seed, col=("#2E6B3C", "#8FBF4A")):
    rng = random.Random(seed)
    for i in range(3):
        o = V((rng.uniform(-.8, .8), 0, rng.uniform(-.8, .8)))
        l = L * rng.uniform(.6, 1.1)
        P = [p + o + V((.5 * sin(k * 1.1 + i), -l * k / 6, .4 * cos(k * .9 + i))) for k in range(7)]
        a.add(blade(P, [.3, .5, .42, .06], .12, (.7, 0, .7), 0, 0, 8), "Leaf", lambda co, n: mixc(col[0], col[1], .3 + .5 * (p.y - co.y) / l), sharp=70)


def galleon(a):
    """Bow at -z. Built upright, then leaned 8 degrees toward -x, where the hole is. Hole: 18 along z, centred on z 0."""
    a.ao, a.ao_amt = 7, .5
    Z = lambda s: -42 + 84 * s
    st = [0, .02, .05, .09, .13, .18, .24, .31, .38, .45, .52, .59, .66, .73, .8, .87, .94, 1]
    inner = lambda s: [V((max(.02, abs(p.x) - 0) * (1 if p.x > 0 else -1), p.y + .9 * (abs(p.x) < 3), 0)) for p in hullring(s, -1.3, 8, False)][::-1]
    skin = loft([[p + V((0, 0, Z(s))) for p in hullring(s) + inner(s)] for s in st])
    rng = random.Random(5)
    J = []
    for k in range(18):                                                                          # torn edge: splinters along the planks
        q = 2 * pi * k / 18
        r = (1.0 if k % 2 else .78) * rng.uniform(.94, 1.06)
        J.append((9.3 * r * cos(q), 6.4 + 8.2 * r * sin(q)))
    hole = decal(poly(J), (12, 17), 24, .05, h=.3, tol=.05, round_=1)
    bmesh.ops.transform(hole, matrix=T((-4, 0, 0), (0, -90, 0)), verts=hole.verts[:])
    def plank(co, n):
        j = int(clamp((30 - co.y) / 30) * 11)
        c = rgb((OLD, OLDL, "#7A6150")[j % 3]) * (.9 + .16 * noise.noise(V((co.x * .2, co.y * 1.2, co.z * .12))))
        g = clamp((9 - co.y) / 12) * (.6 + .6 * noise.noise(co * .18))
        c = c * (1 - g) + rgb("#5E8A58") * g
        return c
    a.add(carve(skin, hole), "Wood", plank, sharp=38, grad=.05)
    a.add(loft([[p + V((0, 0, z)) for p in hullring(1, o)] for z, o in ((41.2, -.2), (41.6, .3), (42.6, .3), (43, 0))]), "Wood", lambda co, n: rgb(OLD) * (.85 + .02 * (co.y - 10) / 3), sharp=38, grad=0)      # transom
    w24 = lambda z: hullx(clamp((z + 42) / 84), 24) - 1.0
    for k in range(-5, 6):                                                                       # deck, with a hole where the hatch was
        x = 2.4 * k
        zz = [z for z in [-38 + .5 * i for i in range(158)] if w24(z) > abs(x) + 1.0]
        z0, z1 = zz[0], min(zz[-1], 41)
        runs = [(z0, z1)] if abs(k) > 1 else [(z0, 3.5 + rng.uniform(-1, 1)), (12.5 + rng.uniform(-1, 1), z1)]
        for p, q in runs:
            a.add(box((2.3, .8, q - p), .16, 5), "Wood", grain((OLD, OLDL)[k % 2], k * 3), T((x, 23.6 + rng.uniform(-.1, .1), (p + q) / 2), (0, 0, rng.uniform(-1.2, 1.2))))
    for k in range(-4, 5):                                                                        # floor of the hold, top y 2.9
        zz = [z for z in range(-30, 31) if hullx((z + 42) / 84, 2.3) - 1.5 > abs(2.0 * k) + .95]
        a.add(box((1.92, .6, zz[-1] - zz[0]), .14, 6), "Wood", grain((OLDD, OLD)[k % 2], k), T((2.0 * k, 2.6, (zz[0] + zz[-1]) / 2)))
    for s in (.19, .28, .37, .63, .72, .81):                                                      # ribs
        P = [V(((abs(p.x) - 1.1) * (1 if p.x > 0 else -1), max(p.y, 1.8), Z(s))) for p in hullring(s, -.3, 9, False) if p.y < 23]
        a.add(tube(P, .62, 7), "Wood", OLDD, sharp=70)
    for s in (-1, 1):                                                                              # rails, gun ports
        for dy, r, c in ((.15, .75, OLDD), (-4.6, .5, "#C75B4C")):
            a.add(tube([V((s * (hullx(u, HT(u) + dy - .05) + .25), HT(u) + dy, Z(u))) for u in [.02 + .98 * k / 22 for k in range(23)]], r, 7), "Wood", c, sharp=70)
        for u in (.24, .37, .62, .75):
            y = 16.6
            x = hullx(u, y) + .25
            m = T((s * x, y, Z(u)), (0, -90 * s, 0)) @ FRONT
            a.add(decal(rbox(0, 0, 3.4, 3.2, .3), 2.4, .5, .1), "Plain", "#1D1A22", m, glow=True)
            a.add(decal(cut(rbox(0, 0, 4.4, 4.2, .4), rbox(0, 0, 3.2, 3.0, .3)), 3, .9, .2, tol=.03), "Wood", OLDD, m, sharp=45)
            a.add(box((3.6, .4, 3.2), .14), "Wood", "#C75B4C", m @ T((0, 2.4, 1.9), (24, 0, 0)), sharp=45)
            a.add(cyl_(m @ V((0, -.3, .2)), m @ V((0, -.3, 2.3)), .8, 12), "Bronze", "#4F6B66", sharp=45)
    a.add(box((19, 8.5, 1), .2, 4), "Wood", grain(OLD, 2), T((0, 27.6, 25)))                         # stern cabin front
    a.add(decal(arch2(4, 6.4), 8, .5, .1), "Plain", "#1D1A22", T((0, 24, 24.6)) @ FRONT, glow=True)
    a.add(decal(cut(grow(arch2(4, 6.4), .6), arch2(4, 6.4)), 8, .9, .2, tol=.03), "Wood", OLDD, T((0, 24, 24.6)) @ FRONT, sharp=45)
    for k in range(-4, 5):
        a.add(box((2.3, .8, 17.6), .16, 5), "Wood", grain((OLDL, OLD)[k % 2], k), T((2.3 * k, 31.9, 33.4)))
    for x in (-5.4, 0, 5.4):                                                                        # stern windows
        m = T((x, 22, 42.7))
        a.add(decal(arch2(3.4, 5.4), 7, .6, .1), "Plain", lambda co, n: mixc("#1E5C66", "#7FE0CF", (co.y - 21) / 7), m, glow=True)
        a.add(decal(cut(grow(arch2(3.4, 5.4), .55), cut(arch2(3.4, 5.4), rbox(0, 2.7, .35, 7, .05), rbox(0, 2.6, 5, .35, .05))), 7, 1.0, .18, tol=.03), "Wood", "#D8B98A", m, sharp=45)
    a.add(tube([(0, 28, -36), (0, 31.5, -42), (0, 34.2, -46.5)], [1.1, .9, .75], 10), "Wood", OLDD, sharp=60)      # snapped bowsprit
    for k in range(5):
        a.add(cyl_((.55 * cos(k * 1.3), 33.9, -46.2), (.6 * cos(k * 1.3), 35 + .3 * (k % 3), -47.6 - .4 * (k % 2)), .2, 5), "Wood", OLDL)
    # the mermonkey
    M = T((0, 20.5, -44.2), (-14, 0, 0))
    scale = lambda co, n: mixc("#1F8C88", "#7FE0C4", .5 + .5 * sin(co.y * 3.2) * cos(co.x * 3))
    a.add(blade(spline([(0, 1.2, -1.2), (0, -1.8, -1.6), (0, -5, -.6), (0, -8.2, .6), (0, -10.6, -.8), (0, -11.8, -2.2)], 16), [1.7, 1.9, 1.5, .95, .7, .6], [1.5, 1.6, 1.2, .8, .5, .3], (1, 0, 0), 0, 0, 14), "Plain", scale, M, sharp=75)
    for s in (-1, 1):
        a.add(blade(spline([(0, -11.4, -1.8), (s * 1.5, -12.4, -3), (s * 3.2, -12.2, -4.2)], 8), [.5, 1.1, .06], [.3, .25, .06], (0, .6, -.8), 0, 0, 10), "Plain", "#FF9FB4", M, sharp=70)
        a.add(ell((s * 2.45, 6.3, -1.4), (.95, 1.1, .4), (0, s * -20, 0)), "Plain", "#8A5230", M, sharp=80)
        a.add(ell((s * 2.45, 6.3, -1.75), (.6, .74, .25), (0, s * -20, 0)), "Plain", "#F2C194", M, sharp=80)
        a.add(tube(spline([(s * 1.6, 2.8, -1.4), (s * 2.5, 1.2, -2.4), (s * 1.0, 1.4, -3.4)], 8), [.6, .5, .5], 8), "Plain", "#8A5230", M, sharp=80)
        eyeball(a, M @ V((s * .82, 6.7, -3.0)), .62, (-14, 0, 0), (0, -.1), 26, None, "#F2C194", .12, 0, .6)
        a.add(keypart(), "Plain", shellcol(CORAL, 1.5, M @ T((s * .85, 1.75, -2.6)) @ FRONT), M @ T((s * .85, 1.75, -2.6)) @ FRONT, sharp=60)
    a.add(melt([ell((0, 2.4, -1.4), (1.7, 2.0, 1.4)), ell((0, 6.2, -1.2), (2.2, 2.1, 1.9))], .25, 4, 700), "Plain", "#8A5230", M, sharp=80)
    a.add(melt([ell((-.75, 6.75, -2.5), (.95, .95, .6)), ell((.75, 6.75, -2.5), (.95, .95, .6)), ell((0, 5.3, -2.7), (1.6, .95, 1.1))], .16, 4, 600), "Plain", "#F2C194", M, sharp=80)
    a.add(tube([(-.95, 5.15, -3.62), (0, 5.05, -3.85), (.95, 5.2, -3.62)], [.05, .1, .05], 6), "Plain", "#6B3F2A", M, sharp=80, grad=0)
    a.add(melt([ell((x, 8.2 + y, z), r) for x, y, z, r in ((0, .4, -1.4, 1.0), (-1, 0, -1.4, .9), (1, 0, -1.4, .9), (0, .1, -2.2, .85), (-.6, .3, -.4, .9), (.6, .3, -.4, .9))], .2, 2, 400), "Plain", "#E8705A", M, sharp=70)
    for i, (u, y, s) in enumerate(((.1, 12, 1), (.2, 6, -1), (.55, 8, 1), (.8, 9, -1), (.9, 14, 1), (.3, 12, 1), (.68, 5, -1))):
        barnacles(a, V((s * (hullx(u, y) + .2), y, Z(u))), V((s, -.15, 0)).normalized(), 7, .75, i)
    for i, (u, s) in enumerate(((.12, -1), (.3, 1), (.46, -1), (.55, 1), (.7, -1), (.84, 1), (.93, -1))):
        weed(a, V((s * (hullx(u, HT(u)) + .9), HT(u) + .5, Z(u))), 8 + 3 * (i % 3), i)
    xform(a, T(r=(0, 0, 8)))
    a.add(warp(orb(40, 20), lambda c: (-14.5 + 11 * c.x * (1 + .12 * noise.noise(c * 1.7)), -.4 + 2.5 * c.y, 12.5 * c.z * (1 + .12 * noise.noise(c * 1.7)))), "Sand", sand(-99), sharp=80)      # sand washed in through the hole


def keypart():
    return scallop(1.5, 5, 3)


def mast(a):
    """Foot at the origin, nest floor radius 5 at y 56."""
    a.ao = 5
    a.add(tube([(0, -1 + 65 * k / 12, 0) for k in range(13)], [1.6, 1.35, .95], 14), "Wood", grain(OLD), sharp=70)
    for y in (6, 7, 30, 31, 47):
        r = 1.66 - .62 * y / 64
        a.lathe([(r - .1, -.4), (r + .15, -.3), (r + .15, .3), (r - .1, .4), (r - .1, -.4)], "Bronze", "#5E6E6A", p=(0, y, 0), seg=16)
    a.add(tube([(-15, 43.2, -.9), (0, 44, -1.3), (15, 43.4, -.9)], [.4, .85, .4], 10), "Wood", OLDD, sharp=70)
    a.add(tube([V((1.9 * cos(t), 44, -.2 + 1.9 * sin(t))) for t in [2 * pi * k / 20 for k in range(20)]], .4, 7, closed=True), "Weave", CREAM, sharp=80)
    rng = random.Random(3)
    low = [.95, .7, .9, .55, .8, 1.0, .62, .92, .5, .85, .66, .98, .75]
    def sail(u, v):
        e = low[min(12, int(u * 12.99))] if v > .99 else 1
        vv = v * (np.interp(u * 12, range(13), low))
        return (-13 + 26 * u + .6 * sin(v * 3), 43.2 - 19 * vv, -1.6 - 3.0 * sin(pi * min(1, vv)) * sin(pi * clamp(u)) ** .7)
    bm = carve(grid(sail, 36, 10, -.35), *[cutter(x, y, r) for x, y, r in ((-5.5, 33, 1.9), (6.4, 36.5, 1.4), (1.6, 30.4, 1.1))])
    a.add(bm, "Weave", lambda co, n: mixc("#CDB89A", "#FFF3DE", (co.y - 22) / 18) * (.82 if int((co.x + 40) / 4.4) % 2 else 1), sharp=60, grad=.05)
    a.lathe([(0, 55), (3.4, 55), (4.4, 55.3), (5.1, 55.5), (5.1, 56), (0, 56)], "Wood", grain(OLDL), seg=32)
    for k in range(16):                                                                             # nest rail, two staves missing
        if k in (3, 4):
            continue
        t = 2 * pi * k / 16
        a.add(box((1.5, 3.2, .34), .12), "Wood", grain((OLD, OLDL)[k % 2], k), T((5.1 * cos(t), 57.3, 5.1 * sin(t)), (0, 90 - math.degrees(t), 0)) @ T(r=(7, 0, 0)))
    for y, r in ((56.4, 5.35), (58.3, 5.55)):
        a.add(tube([V((r * cos(t), y, r * sin(t))) for t in [2 * pi * (4.7 + 15.0 * k / 34) / 16 for k in range(35)]], .24, 7), "Bronze", "#5E6E6A", sharp=80)
    pennant(a, (0, 62, 0), 8, 7, 3.6, CORAL, SHELLC, 10)
    for p in ((-9, 43.0, -1), (11, 43.0, -1), (3, 55, -4)):
        weed(a, V(p), 6, int(p[0]) + 20)


def cutter(x, y, r):
    J = [(x + r * (1 if k % 2 else .62) * cos(2 * pi * k / 9), y + r * (1.3 if k % 2 else .8) * sin(2 * pi * k / 9)) for k in range(10)][:9]
    bm = decal(poly(J), (14, 48), 12, .02, h=.2, tol=.02, round_=1)
    bmesh.ops.transform(bm, matrix=T((0, 0, 2)) @ FRONT @ scl(-1, 1, 1), verts=bm.verts[:])
    return bm


# ------------------------------------------------------------------ the whale
WW = curve((0, 0), (.012, 5.6), (.04, 10.2), (.1, 14.0), (.2, 16.4), (.32, 17), (.46, 16.2), (.6, 13.4), (.74, 9.8), (.88, 6.2), (1, 4.2))
WT = curve((0, 0), (.012, 4.4), (.04, 6.9), (.1, 9.2), (.2, 10.7), (.32, 11), (.48, 10.5), (.64, 9), (.8, 6.9), (.92, 5.4), (1, 4.7))
WB = curve((0, 0), (.012, -3.2), (.04, -5.6), (.1, -8), (.2, -9.6), (.32, -10), (.48, -9.3), (.64, -6.9), (.8, -3.6), (.92, -1.6), (1, -.9))
MOUTH = curve((0, -.06), (.06, -.1), (.13, -.04), (.2, .14), (.265, .42), (.3, .34), (.36, -.1), (.46, -.5), (.6, -.85), (.72, -1.2), (.8, -1.45))


def whalept(s, q, o=0.0):
    c, d = cos(q), sin(q)
    w, h = WW(s) + o, (WT(s) if d > 0 else -WB(s)) + o
    return V((w * math.copysign(abs(c) ** .86, c), h * math.copysign(abs(d) ** .86, d), -37 + 74 * s - (o if s < .03 else 0)))


def whale(a):
    """Nose at z -37, tail joint at (0, 1.9, 37). Back broad and flat enough to run on."""
    a.ao, a.ao_amt, a.ground = 8, .38, False
    S = [.0015, .006, .014, .028, .05, .08, .12, .17, .22, .28, .34, .41, .48, .55, .62, .69, .76, .83, .9, .95, 1]
    N = 44
    BLUE, BLUEL, BLUED = "#2E7FC2", "#6FC0EC", "#1F5C99"
    def skin(co, n):
        k = clamp((co.y + 5) / 15)
        return mixc(BLUED, BLUEL, k * .9 + .12 * noise.noise(co * .09))
    a.add(loft([[whalept(s, 2 * pi * k / N) for k in range(N)] for s in S] + [[whalept(1, 2 * pi * k / N) * .5 + V((0, .95, 19.6)) for k in range(N)]]), "Plain", skin, sharp=80, grad=0)
    def belly(u, v):                                                                                 # pale chin and belly, pleated lengthwise
        s = .0008 + .78 * v ** 1.25
        m = MOUTH(s)
        pleat = .5 + .5 * cos(2 * pi * 13 * u) * clamp((s - .012) / .06)
        e = clamp(min(u, 1 - u) * 16) * clamp((1 - v) * 10)
        p = whalept(s, m + u * (-pi - 2 * m), (.22 + .62 * e ** .5 * (.45 + .55 * pleat)) * clamp(s / .02))
        return p - V((0, 0, .75 * (1 - clamp(s / .05))))                                              # closes smoothly over the chin
    a.add(grid(lambda u, v: belly(1 - u, v), 65, 22, 1.4), "Plain", lambda co, n: mixc("#E8CDB8", "#FFF8EA", .62 + .5 * noise.noise(co * .1) + .1 * n.y), sharp=75, grad=0)
    a.add(orb(20, 12), "Plain", "#FFF8EA", T((0, -1.2, -37.2)) @ scl(3.2, 1.4, 1.35), sharp=80, grad=0)
    L = [.004 + .265 * k / 20 for k in range(21)]
    smile = [whalept(s, MOUTH(s) + .015, .55) for s in L[::-1]] + [V((0, -.3, -37.0))] + [whalept(s, pi - MOUTH(s) - .015, .55) for s in L]
    a.add(tube(smile, [.12] + [.46] * 12 + [.12], 8), "Plain", "#17375E", sharp=80, grad=0)
    for s in (-1, 1):
        p = whalept(.225, .78 if s > 0 else pi - .78)
        eyeball(a, p + V((s * .1, 0, 0)), 2.8, (10, s * -44, 0), (s * .05, -.16), 32, ("#E9A13B", 48), BLUED, .16, s * -13, .8)
        a.add(orb(16, 5), "Plain", "#F59AA8", Matrix.Translation(whalept(.31, .5 if s > 0 else pi - .5, .12)) @ aim((s, .25, -.15)) @ scl(1.9, .22, 1.3), sharp=80, grad=0)     # blush
        a.add(blade(spline([(s * 14.5, -4.2, -11), (s * 19, -5.4, -7.5), (s * 21.5, -5.6, -1.5), (s * 21, -4.8, 4.5)], 14), [2.4, 3.5, 3.0, .3], [1.1, .85, .6, .15], (-.35 * s, .1, -.95), 0, 0, 14), "Plain", lambda co, n: mixc(BLUED, BLUEL, .3 + .5 * n.y + .02 * abs(co.x)) if n.y > -.2 else rgb("#E8D3C2"), sharp=75, grad=0)
    top = lambda s, q=pi / 2: whalept(s, q)
    m = T(top(.235), (-1.5, 0, 0))                                                                     # blowhole
    a.add(lathe([(1.9, -.7), (2.3, -.1), (2.0, .55), (1.45, .5), (1.2, -.3), (1.9, -.7)], 28), "Plain", BLUEL, m @ scl(1, 1, .8), sharp=80, grad=0)
    a.add(lathe([(0, -.9), (1.5, -.9), (1.5, .02), (0, .02)], 28), "Plain", "#12304F", m @ scl(1, 1, .8), glow=True)
    rng = random.Random(8)
    for i in range(26):                                                                                # freckles down the back
        s, q = .1 + .72 * (i + .5) / 26, pi / 2 + rng.choice((-1, 1)) * rng.uniform(.3, 1.0)
        p = whalept(s, q)
        n = (whalept(s, q + .05) - whalept(s, q - .05)).cross(whalept(min(1, s + .02), q) - whalept(s - .02, q)).normalized()
        n = n if n.dot(p - V((0, 0, p.z))) > 0 else -n
        spot(a, p, n, rng.uniform(.45, 1.05), "#A6DDF6", th=.12)
    for s, q, k in ((.06, 1.05, 4), (.1, 2.3, 5), (.45, .5, 4), (.6, 2.5, 4)):
        p = whalept(s, q)
        barnacles(a, p, (p - V((0, 0, p.z + 4))).normalized(), k, .62, int(s * 100))


def whaletail(a):
    """Joint at the origin; fits the whale at (0, 1.9, 37)."""
    air(a, 5, .35)
    BLUEL, BLUED = "#6FC0EC", "#1F5C99"
    col = lambda co, n: mixc(BLUED, BLUEL, .35 + .45 * n.y + .02 * co.y)
    P = spline([(0, -.2, -2.2), (0, 0, 0), (0, 1.0, 5), (0, 3.0, 9.6), (0, 4.9, 14.6)], 14)
    a.add(blade(P, [3.6, 4.15, 3.5, 3.0, 2.6], [2.4, 2.8, 2.2, 1.6, .7], (-1, 0, 0), 0, 0, 22), "Plain", col, sharp=80, grad=0)
    for s in (-1, 1):
        Q = spline([(s * -1.6, 4.0, 11.6), (s * 3.6, 5.6, 12.6), (s * 8.8, 7.2, 14.8), (s * 13.6, 7.0, 19.6)], 15)
        a.add(blade(Q, [3.3, 4.3, 3.9, .2], [1.35, 1.15, .75, .14], (s * .25, -.35, -.9), 0, 0, 16), "Plain", lambda co, n: col(co, n) if n.y > -.15 else mixc("#E8CDB8", "#FFF8EA", .7), sharp=75, grad=0)


# ------------------------------------------------------------------ islets and rocks
def skirt(a, R, y=0.0, N=110, k=17, drop=2.2, seed=0, m=None):
    """Grass fringe rolling over an edge of radius R(t), scalloped tongues hanging down. Closed band."""
    low = lambda t: -drop * (.45 + .55 * abs(sin(k * t / 2 + .6 * sin(3 * t + seed)))) * (1 + .35 * sin(5 * t + seed * 2))
    rows = []
    for j in range(8):
        row = []
        for i in range(N):
            t = 2 * pi * i / N
            r, l = R(t), low(t)
            p = ((r - 3.6 - .7 * sin(7 * t + seed), -.5), (r - 3.4 - .7 * sin(7 * t + seed), .1), (r - 1.4, .42), (r + .35, .3), (r + .95, -.5), (r + .85, l * .7), (r + .45, l), (r - .6, l * .55))[j]
            row.append(V((p[0] * cos(t), y + p[1], p[0] * sin(t))))
        rows.append(row)
    a.add(loft(rows, closed=True), "Leaf", lambda co, n: mixc(GRD, GRL, .42 + .5 * n.y + .2 * noise.noise(co * .5)), m, sharp=70, grad=0)


def strata(prof, seg, seed, amp, freq=.2, sx=1.0, sz=1.0):
    """Layered, sea-worn rock: a stepped profile pushed about by noise, flat ledges left flat."""
    def w(c):
        r = math.hypot(c.x, c.z)
        if r < .05:
            return c
        d = V((c.x / r, 0, c.z / r))
        k = amp * noise.noise(V((c.x * freq, c.y * .12 + seed, c.z * freq))) + amp * .4 * noise.noise(V((c.x * .7, c.y * .5 + seed, c.z * .7)))
        return V(((r + k) * d.x * sx, c.y, (r + k) * d.z * sz))
    return lathe(prof, seg, w)


def limestone(wet=-99):
    def f(co, n):
        b = .5 + .5 * sin(co.y * 1.15 + 1.2 * noise.noise(co * .12))
        c = mixc(LIMED, LIME, .35 + .35 * b + .35 * n.y + .2 * noise.noise(co * .5))
        w = clamp((wet + .6 * noise.noise(co * .3) - co.y) / 1.2)
        return c * (1 - w) + rgb("#7C6468") * (.85 + .3 * b) * w
    return f


def skyisle(R, D, seed):
    def f(a):
        a.ao, a.ground = 5, False
        edge = lambda t: R * (.955 + .035 * sin(3 * t + seed) + .02 * sin(5 * t + 2 * seed))
        rr = lambda k: (lambda t: edge(t) * k)
        steps = [(.93, -.2), (.95, -.11), (.9, -.135), (.93, -.2), (.8, -.27), (.83, -.36), (.66, -.44), (.69, -.53), (.5, -.62), (.52, -.7), (.32, -.79), (.33, -.86), (.14, -.96)]
        prof = [(0, -.3), (R * .9, -.3), (R * .97, -1.2)] + [(R * k, y * D) for k, y in steps[1:]] + [(0, -D)]
        bm = strata(prof, 56, seed * 3.1, R * .055, 3 / R)
        a.add(bm, "Rock", limestone(), sharp=40)
        N = 64
        a.add(loft([[V((edge(t) * k * cos(t), y, edge(t) * k * sin(t))) for t in [2 * pi * i / N for i in range(N)]] for k, y in ((.9, -1.4), (.97, -1), (.95, -.05), (.9, 0), (.6, 0), (.3, 0))]), "Sand", sand(-99), sharp=50)
        skirt(a, lambda t: edge(t) * .97, 0, 120, 19 if R > 15 else 15, 2.4, seed)
        rng = random.Random(seed)
        for k in range(7 if R > 15 else 5):                                                         # roots
            t, r = rng.uniform(0, 6.28), R * rng.uniform(.2, .68)
            y = -D * (.95 - .75 * r / R)
            L = D * rng.uniform(.22, .42)
            P = spline([(r * cos(t), y + 2, r * sin(t)), (r * cos(t) * 1.05, y - L * .3, r * sin(t) * 1.05), (r * cos(t) * .9 + .8, y - L * .7, r * sin(t) * .92), (r * cos(t) * .95, y - L, r * sin(t) * .9 + .6)], 10)
            a.add(tube(P, [.5, .34, .1], 7), "Wood", lambda co, n: mixc("#6B4A34", "#A67C54", .5 + .4 * n.y), sharp=70)
        for t, L in (((2.2, D * .62), (4.9, D * .42)) if R > 15 else ((2.6, D * .5),)):              # water running off
            e = edge(t)
            d = V((cos(t), 0, sin(t)))
            P = [d * (e - 2.6) + V((0, .3, 0)), d * (e + .4) + V((0, .42, 0)), d * (e + 1.5) + V((0, -1.2, 0)), d * (e + 1.7) + V((0, -L * .5, 0)), d * (e + 1.7) + V((0, -L, 0))]
            a.add(blade(spline(P, 14), [1.1, 1.35, 1.2, .8, .12], [.12, .22, .3, .26, .1], (-d.z, 0, d.x), 0, 0, 10), "Plain", lambda co, n: mixc("#4FC6DC", "#D6FBFF", .5 + .5 * sin(co.y * 1.7 + co.x)), sharp=80, grad=0)
            for k in range(3):
                s = .42 - .1 * k
                a.add(orb(10, 6), "Plain", "#A8F0F8", T(d * (e + 1.7) + V((.3 * (k - 1), -L - .9 - 1.3 * k, 0))) @ scl(s, s * 1.4, s), sharp=80, grad=0)
        for k, (t, r, w, c) in enumerate(((.5, .72, 2.2, CORAL), (3.4, .76, 1.7, "#F6A6B4"), (5.6, .7, 1.4, SHELLC))):     # shells, out at the edge
            keyshell(a, T((edge(t) * r * cos(t), .02, edge(t) * r * sin(t)), (-72, 60 * k, 0)), w, c, 7, 3)
    return f


def coralbits(a, spots, seed=0):
    """Little branching and tube corals round a foot."""
    rng = random.Random(seed)
    for i, (x, z, s) in enumerate(spots):
        c = ("#FF7A8A", "#FFB05A", "#9B7BE8", "#FF9F8F")[i % 4]
        for k in range(5):
            t = k * 1.26 + rng.uniform(-.3, .3)
            e = V((x + .9 * s * cos(t), s * rng.uniform(1.6, 2.6), z + .9 * s * sin(t)))
            a.add(tube(spline([(x, -.6, z), (x + .3 * s * cos(t), s * .8, z + .3 * s * sin(t)), e], 6), [.36 * s, .3 * s, .26 * s], 7), "Plain", lambda co, n, c=c: mixc(c, SHELLC, clamp(co.y / (2.4 * s)) * .55), sharp=80)


def rockarch(a):
    a.ao = 7
    n, sides = 60, 26
    path = spline([(-17.4, -1.5, 0), (-17.2, 8, .3), (-15.2, 18.5, .2), (-9, 25.4, 0), (.5, 27.2, 0), (9.5, 25.2, 0), (15.4, 18, -.2), (17.2, 8, -.3), (17.2, -1.5, 0)], n)
    rings = []
    for i, p in enumerate(path):
        t = (path[min(i + 1, n - 1)] - path[max(i - 1, 0)]).normalized()
        N = V((-t.y, t.x, 0))
        u = abs(i / (n - 1) - .5) * 2
        ring = []
        for k in range(sides):
            q = 2 * pi * k / sides
            c, s = math.copysign(abs(cos(q)) ** .8, cos(q)), math.copysign(abs(sin(q)) ** .8, sin(q))
            foot = 1 + .28 * clamp((7 - p.y) / 8)
            b = p + N * (c * 4.5 * foot) + V((0, 0, s * (5.4 + .9 * u) * foot))
            lay = .42 * math.tanh(2 * sin(b.y * .95 + .05 * b.x)) + 1.9 * noise.noise(b * .13 + V((7, 0, 0))) + .35 * noise.noise(b * .4)
            o = (N * c / 4.5 + V((0, 0, s / 6))).normalized()
            q2 = b + o * lay
            rings_flat = min(q2.y, 32 - .08 * abs(q2.x)) if c > 0 else q2.y
            ring.append(V((q2.x, rings_flat, q2.z)))
        rings.append(ring)
    a.add(loft(rings), "Rock", limestone(3.2), sharp=62)
    for x, z, w, h in ((-19, -3.5, 7, 6), (19.4, 3.8, 6.5, 5), (-15, 5, 5, 3.6), (16.8, -5, 5, 4.4)):
        a.add(rock((w, h, w * .9), int(w * h), 3, .2, .5), "Rock", limestone(3.2), T((x, h * .22, z)), sharp=35)
    skirt(a, lambda t: 7.2 * (.88 + .12 * sin(2 * t + 1)), 31.6, 60, 13, 2.2, 5, scl(1, 1, .62))             # turf on the crown
    coralbits(a, ((-12.2, -4, 1.1), (12.4, 4.4, 1.0), (21, -1.5, .9), (-21, 2.5, 1.0)), 4)
    for p, d in (((-12.4, 6, -3.4), (.6, 0, -.8)), ((13.0, 9, 3.8), (-.5, 0, .85)), ((-20.8, 10, -2), (-.9, 0, -.4))):
        barnacles(a, V(p), V(d).normalized(), 6, .6, int(p[1]))
    fit(a, (44, 32.5, 14), True)


def seastack(a):
    """Ledges: y 14 toward -z and +x, y 27 toward +z and -x; flat top at y 42."""
    a.ao = 7
    prof = [(0, -.5), (7.6, -.5), (7.4, 1.5), (6.2, 3), (6.6, 4.6), (5.6, 6), (6.0, 8), (5.2, 9.6), (5.6, 11.4), (5.0, 13), (5.4, 15), (4.6, 16.8), (5.0, 18.6), (4.4, 20.4), (4.9, 22.6), (4.5, 24.6), (4.9, 26.4), (4.3, 28), (4.6, 30), (4.1, 32), (4.7, 34), (4.4, 36), (5.2, 38), (5.4, 40), (5.0, 41.5), (4, 42), (0, 42)]
    a.add(strata(prof, 40, 5.5, .9, .22), "Rock", limestone(3.4), sharp=42)
    for y, az, r in ((14, 40, 5.0), (27, 218, 4.6)):
        led = strata([(0, y - 6.5), (r * .3, y - 6.2), (r * .55, y - 4.4), (r * .66, y - 3.6), (r * .92, y - 2.4), (r * 1.04, y - 1.2), (r * .96, y), (0, y)], 30, y, .5, .3)
        a.add(led, "Rock", limestone(), T(pol(az, 4.4)), sharp=42)
        skirt(a, lambda t, r=r: r * .98, y - .1, 44, 9, 1.0, y, T(pol(az, 4.4)))
    skirt(a, lambda t: 5.0 + .25 * sin(3 * t), 41.9, 60, 11, 1.9, 2)
    coralbits(a, ((6.6, -3.2, 1.0), (-6.8, 2.6, .9), (-3, -7, .85)), 9)
    barnacles(a, V((-4.2, 8, -4.2)), V((-.7, 0, -.7)), 7, .6, 3)


def finbush(a):
    a.ao = 2.5
    green = lambda co, n: mixc("#227A50", "#8EDB63", .2 + .16 * co.y + .35 * n.y)
    rng = random.Random(7)
    for ring_, (n, r0, h0, W0, y0) in enumerate(((9, 4.0, 1.5, .95, .3), (8, 3.3, 2.8, .9, .6), (6, 2.5, 3.7, .85, .9))):
        for k in range(n):
            o = pol(360 * (k + .5 * (ring_ % 2)) / n + rng.uniform(-11, 11), 1)
            s = V((-o.z, 0, o.x))
            r, h, W = r0 * rng.uniform(.86, 1.0), h0 * rng.uniform(.85, 1.12), W0 * rng.uniform(.85, 1.1)
            P = spline([o * .3 + V((0, y0, 0)), o * r * .45 + V((0, h * .85, 0)), o * r * .78 + V((0, h, 0)), o * r + V((0, h - .9, 0))], 10)
            a.add(blade(P, [.35, W * .95, W, .06], [.2, .17, .12, .06], s, .06, .07, 12), "Leaf", green, sharp=70, grad=0)
    for k in range(7):                                                                                     # the empty nest
        o = pol(360 * k / 7, 1)
        a.add(blade(spline([o * .25 + V((0, 3.3, 0)), o * 1.1 + V((0, 3.75, 0)), o * 1.5 + V((0, 4.5, 0)), o * 1.45 + V((0, 5.1, 0))], 8), [.3, .62, .5, .05], [.16, .13, .06], V((-o.z, 0, o.x)), .12, .05, 10), "Leaf", lambda co, n: mixc("#E8748E", "#FFC3B4", (co.y - 3.4) / 1.6), sharp=70, grad=0)
    a.add(ell((0, 3.2, 0), (1.3, 1.1, 1.3)), "Leaf", "#2F8F55", sharp=80)


def finfruit(a):
    """Half banana, half tropical fish. Nose at -z."""
    air(a, 1, .3)
    P = [V((0, .8 - 1.55 * sin(pi * (.1 + .84 * s)), -1.55 + 2.55 * s)) for s in [k / 24 for k in range(25)]]
    def col(co, n):
        u = (co.z + 1.55) / 2.55
        c = mixc("#2FC6C8", "#8AF0DC", .5 + .5 * n.y) if u < .55 else mixc("#FF6FA0", "#FFB0C4", .5 + .5 * n.y)
        return c
    a.add(tube(P, [.16, .44, .57, .61, .6, .54, .43, .28, .18], 20, wob=PENT), "Plain", col, sharp=75, grad=0)
    R = lerpr([.16, .44, .57, .61, .6, .54, .43, .28, .18], 25)
    for i, w in ((8, 1), (13, 2), (17, 1)):                                                               # stripes
        a.add(tube(P[i:i + w + 1], [R[i] * 1.035, R[i + w] * 1.035], 20, wob=PENT), "Plain", SHELLC, sharp=60, grad=0)
    for s in (-1, 1):
        eyeball(a, (s * .34, .2, -1.14), .26, (0, s * -52, 0), (s * -.1, 0), 36, None, None, flat=.65)
        a.add(blade(spline([(s * .5, -.3, -.5), (s * .95, -.38, -.1), (s * 1.15, -.5, .35)], 8), [.16, .34, .05], [.1, .07, .03], (0, 1, .1), 0, 0, 10), "Plain", "#FF86AE", sharp=70)
    a.add(tube([(-.16, -.04, -1.62), (0, -.09, -1.69), (.16, -.04, -1.62)], [.02, .045, .02], 6), "Plain", "#B8325E", sharp=80, grad=0)
    a.add(fin([(-.75, .18), (-.35, .85), (.2, .8), (.55, .1), (0, .1)], .09, n=5), "Plain", lambda co, n: mixc("#FF6FA0", "#FFD0DA", co.y), sharp=60, grad=0)
    e = P[-1]
    for k, (y, x) in enumerate(((1.05, 0), (.45, .5), (.45, -.5), (-.35, 0))):                                  # leafy tail
        a.add(blade(spline([e + V((0, 0, -.1)), e + V((x * .6, y * .45, .45)), e + V((x, y, 1.05))], 9), [.1, .3, .03], [.07, .07, .03], (1, 0, 0) if x == 0 else (0, 1, 0), 0, .03, 10), "Leaf", lambda co, n: mixc("#3FA84E", "#B5E86A", (co.z - 1) / 1.0), sharp=70, grad=0)
    z = [v.co.z for _, bm, _, _ in a.parts for v in bm.verts]
    y = [v.co.y for _, bm, _, _ in a.parts for v in bm.verts]
    xform(a, T(s=3.6 / (max(z) - min(z))) @ T((0, -(max(y) + min(y)) / 2, -(max(z) + min(z)) / 2)))


def bubblering(a):
    air(a, 1, 0)
    rng = random.Random(4)
    n = 18
    for k in range(n):
        t = 2 * pi * k / n
        r = (.98, .6, .78)[k % 3]
        c = V((5.5 * cos(t) + rng.uniform(-.12, .12), 5.5 * sin(t) + rng.uniform(-.12, .12), rng.uniform(-.25, .25)))
        def col(co, nn, c=c, r=r):
            d = (co - c) / r
            e = math.hypot(d.x, d.y)                                                                        # pearly rim, clearer heart
            return mixc("#8FE3F2", "#F2FDFF", e ** 3) * (1 - .08 * np.array([.2, 1, 0]) * (.5 + .5 * sin(d.x * 3 + d.y * 4)))
        a.add(orb(16, 9), "Plain", col, T(c) @ scl(r, r, r), sharp=80, grad=0)
        for s in (-1, 1):
            d = V((.42, .5, s * .76)).normalized()
            a.add(orb(8, 4), "Plain", WHITE, Matrix.Translation(c + d * r * .97) @ aim(d) @ scl(r * .22, r * .07, r * .16), sharp=80, glow=True)


def jetty(a):
    """Runs to z -34, rope rail on the +x side."""
    a.ao = 4
    rng = random.Random(12)
    n = 17
    for k in range(n):
        z = -1 - 2 * k
        a.add(box((10 + rng.uniform(-.7, .5), .6, 1.82), .16, 2.4), "Wood", grain((WOOD, WOODL, "#B57B45")[k % 3], k), T((rng.uniform(-.25, .25), -.3, z), (rng.uniform(-.4, .4), rng.uniform(-2.2, 2.2), 0)))
        for s in (-1, 1):
            a.add(orb(6, 4), "Bronze", "#6B635A", T((s * 3.6, .0, z)) @ scl(.16, .07, .16), sharp=80)
    for s in (-1, 1):
        a.add(tube([(s * 3.6, -1.1, 0), (s * 3.6, -1.2, -17), (s * 3.6, -1.1, -34)], .55, 8), "Wood", WOODD, sharp=60)
    tops = []
    for k in range(4):
        z = -1.6 - 10.2 * k
        for s in (-1, 1):
            h = 3.6 + .3 * (k % 2) if s > 0 else .9
            tilt = rng.uniform(-.35, .35)
            x = s * 5.0
            a.add(tube([(x + tilt, -10, z), (x, 0, z), (x - tilt * .3, h, z)], [.72, .62, .56], 10), "Wood", lambda co, nn: mixc(WOODD, WOOD, .5 + .5 * nn.y) if co.y > -6 else mixc("#3F5A44", WOODD, (co.y + 10) / 4), sharp=55)
            a.lathe([(.6, -.55), (.8, -.4), (.8, .4), (.6, .55), (.6, -.55)], "Weave", CREAM, p=(x, -.9, z), seg=12)
            if s > 0:
                a.add(orb(12, 6), "Plain", (CORAL, SHELLC)[k % 2], T((x - tilt * .3, h + .1, z)) @ scl(.75, .5, .75), sharp=80)
                tops.append(V((x - tilt * .3, h - .6, z)))
    for p, q in zip(tops, tops[1:]):
        a.add(tube([p.lerp(q, u) - V((0, 1.5 * 4 * u * (1 - u), 0)) for u in [k / 10 for k in range(11)]], .2, 7), "Weave", CREAM, sharp=80)


def shack(a):
    """Counter on the -z side, boards leaning at +x."""
    a.ao = 5
    for s in (-1, 1):
        for z in (-4.6, 4.6):
            a.add(tube([(s * 7.6, -.4, z), (s * 7.6, 8.8, z)], .5, 10), "Wood", lambda co, n: rgb("#E2BC78") * (.8 if int(co.y / 2.4) != int((co.y + .3) / 2.4) else 1), sharp=70)
            for y in (2.4, 4.8, 7.2):
                a.lathe([(.48, -.16), (.6, 0), (.48, .16), (.3, 0), (.48, -.16)], "Wood", "#B98A4C", p=(s * 7.6, y, z), seg=10)
        for k in range(4):
            a.add(box((.5, 1.1, 8.8), .14), "Wood", grain((WOOD, WOODL)[k % 2], k), T((s * 7.6, .75 + 1.2 * k, 0)))
    for k in range(7):
        a.add(box((14.8, 1.14, .5), .14), "Wood", grain((WOOD, WOODL, "#8FCFC4")[k % 3], k), T((0, .7 + 1.22 * k, 4.8)))
    for k in range(9):                                                                                       # counter front: painted slats
        a.add(box((1.56, 3.4, .5), .14), "Wood", (CORAL, SHELLC)[k % 2], T((-6.6 + 1.65 * k, 1.75, -4.9)))
    a.add(box((17, .7, 2.9), .25, 3), "Wood", grain(WOODL, 3), T((0, 3.9, -5.0)))
    a.add(box((14.4, .4, 9), .1), "Wood", WOODD, T((0, .15, 0)))
    for k, (x, c) in enumerate(((-4.6, "#7A4F2E"), (-2.9, "#7A4F2E"), (3.6, "#4FB86A"))):                      # coconut drinks
        a.add(dome(rad(118), .78, 16, 5, .85), "Plain", c, T((x, 4.75, -5.0), (180, 0, 0)), sharp=60)
        a.add(tube([(x, 5.0, -5), (x + .5, 6.5, -5.1)], .09, 6), "Plain", (CORAL, AQUA, WHITE)[k], sharp=80)
    def thatch(s, u, v, lay):
        e = 1 - .1 * ((u * 23 + lay * .37) % 1) - .05 * ((u * 41) % 1)
        z0, z1 = (.0, 2.9, 5.2)[lay] - .3, (3.6, 5.9, 8.0)[lay]
        z = z0 + (z1 - z0) * (v * e)
        x = (-1 + 2 * u) * (7.2 + .36 * z)
        return V((x, 14.0 - .72 * z - .02 * z * z + .5 * (1 - lay * .5) - .25 * v, s * z * .87))
    for s in (-1, 1):
        for lay in (2, 1, 0):
            a.add(grid((lambda u, v, s=s, lay=lay: thatch(s, u if s > 0 else 1 - u, v, lay)), 46, 3, .55), "Weave", lambda co, n, lay=lay: mixc("#B98A45", "#F2D08A", .45 + .5 * noise.noise(V((co.x * 2.2, co.y * .3, lay))) + .25 * n.y), sharp=50, grad=.12)
    a.add(tube([(-7.7, 14.15, 0), (0, 14.35, 0), (7.7, 14.15, 0)], .75, 10), "Weave", "#D9AE62", sharp=70)
    for x in (-5, 0, 5):
        a.lathe([(.74, -.35), (.9, -.2), (.9, .2), (.74, .35), (.74, -.35)], "Weave", CREAM, p=(x, 14.3, 0), r=(0, 0, 90), seg=12)
    for s in (-1, 1):                                                                                       # gable boards
        a.add(decal(poly([(-4.3, 0), (4.3, 0), (0, 3.5)], .1), 5.4, .4, .1, tol=.03), "Wood", WOOD, T((s * 7.5, 9.3, 0), (0, 90 * s, 0)), sharp=45)
    m = T((0, 8.9, -5.9), (-6, 0, 0)) @ FRONT                                                                 # sign: a banana on a wave, no words
    a.add(decal(rbox(0, 0, 8, 2.9, .9), 4.6, .5, .18, tol=.03), "Wood", "#1C9C9C", m, sharp=45)
    a.add(decal(cut(rbox(0, 0, 8.4, 3.3, 1.05), rbox(0, 0, 7.6, 2.5, .75)), 4.8, .75, .2, tol=.03), "Wood", WOODL, m, sharp=45)
    a.add(decal(at(banana2(), -.1, .15, .8), 4, .85, .12, h=.05, tol=.015), "Plain", BAN, m, sharp=45)
    for s in (-1, 1):
        a.add(decal(line([(s * 1.9 + .5 * k * s, -.3 + .28 * sin(k * 1.5)) for k in range(4)], .16, 14), 4.4, .75, .1, h=.06, tol=.015), "Plain", SHELLC, m, sharp=45)
    for k, (x, c, c2, L) in enumerate(((4.9, CORAL, SHELLC, 8.0), (7.1, AQUA, "#FFD65E", 8.1), (9.2, SHELLC, "#4C8DE8", 7.5))):       # the boards
        M = T((x, 0, -7.5), (15, 0, (-4, 1, 5)[k])) @ T((0, L / 2, 0))
        P = [(0, L * (u - .5), -.35 * (2 * u - 1) ** 2) for u in [i / 16 for i in range(17)]]
        W = [.12 if i in (0, 16) else 1.12 * sin(pi * (.06 + .86 * i / 16)) ** .55 for i in range(17)]
        a.add(loft([[V((w * cos(q), p[1], p[2] + .2 * sin(q))) for q in [2 * pi * j / 14 for j in range(14)]] for w, p in zip(W, P)]), "Plain", c, M, sharp=80)
        for y in ((0,), (-1.2, 1.2), (0,))[k]:
            f = both(line([(-3, y + 1.2), (3, y - .4)], .42), lambda u, v, L=L: np.abs(u) - 1.12 * np.sin(np.clip(pi * (.06 + .86 * (v / L + .5)), .05, 3.1)) ** .55 + .06)
            on = lambda q, L=L: (-q.x, q.y, -.35 * (2 * q.y / L) ** 2 - .2 * math.sqrt(max(0, 1 - (q.x / 1.13) ** 2)) + .05 - q.z)      # wrapped onto the deck
            a.add(warp(decal(f, 3, .09, .03, h=.06, tol=.012, cuts=.3), on), "Plain", c2, M, grad=0)
        a.add(tube([M @ V((0, -L * .46, -.48)), M @ V((0, 0, -.22)), M @ V((0, L * .44, -.42))], .06, 5), "Plain", c2, sharp=80)


def gateisles(a):
    """Lobby gate: opening 22 x 30 through x +-11."""
    a.ao = 8
    top = 38
    d = fort(a, 27, 8, 6, top, 22, 30, None, 3.0, 84, 14)
    for s in (-1, 1):
        x = 19 * s
        n0 = len(a.parts)
        waffle(a, (0, 0, 0), 7.4, 14.2, 12)
        xform(a, T((x, top + .5, 0)) @ scl(1, 1, .78), n0)
        pennant(a, (x, top + 14.2, 0), 5.2, 4.6, 2.8, CORAL, SHELLC, 180 if s < 0 else 0)
        m = FRONT if s < 0 else T()
        for xx in (-19, 19):
            window(a, m @ T((xx, 13, 5.0)), 4.2, 8.4, AQUA)
            keyshell(a, m @ T((xx, 27.2, 5.0)), 4.6, "#F6A6B4", 7, 4)
        for xx in (-9.2, -3.1, 3.1, 9.2):
            a.add(merlon(4, 3.6, 2.0), "Sand", sand(-99), m @ T((xx, top, d / 2 - 1.1)), sharp=50)
        keyshell(a, m @ T((0, 30.6, d / 2 - 1.0)), 10.5, CORAL, 11, 6)
        for k in (-2, -1, 1, 2):
            a.add(orb(12, 6), "Plain", (SHELLC, AQUA)[abs(k) % 2], m @ T((k * 3.6 + math.copysign(2.6, k), 34.6, d / 2 - .1)) @ scl(1.0, 1.0, .5), sharp=80)


B = {"I6_Keep": keep, "I6_Tower": tower, "I6_TowerCone": towercone, "I6_Wall": wall, "I6_Gatehouse": gatehouse, "I6_MiniTower": minitower, "I6_MiniBlock": miniblock,
     "I6_Palm_A": palm(30, 6.5, 1.75, 9, 13, False), "I6_Palm_B": palm(40, 5, 1.9, 9, 12.5, True), "I6_ParasolTop": parasoltop, "I6_ParasolPole": parasolpole, "I6_BeachBall": beachball,
     "I6_Bucket": bucket, "I6_Spade": spade, "I6_DuckRing": duckring, "I6_Lounger": lounger, "I6_Towel": towel, "I6_Conch": conch, "I6_Scallop": scallopshell, "I6_Starfish": starfish,
     "I6_Bottle": bottle, "I6_BtShip": btship, "I6_BtCrow": btcrow, "I6_BtBarrel": btbarrel, "I6_BtCloud": btcloud, "I6_BtTentacle": bttentacle, "I6_BtWaves": btwaves, "I6_BtDrum": btdrum,
     "I6_Galleon": galleon, "I6_Mast": mast, "I6_Whale": whale, "I6_WhaleTail": whaletail, "I6_SkyIsle_A": skyisle(18, 22, 1), "I6_SkyIsle_B": skyisle(12, 15, 4),
     "I6_RockArch": rockarch, "I6_SeaStack": seastack, "I6_FinBush": finbush, "I6_FinFruit": finfruit, "I6_BubbleRing": bubblering, "I6_Jetty": jetty, "I6_Shack": shack, "I6_GateIsles": gateisles}

if __name__ == "__main__":
    kit.sheet, kit.Asset = sheet, Toy
    pack("W6_Isles", B, cols=4 if ONLY else 8)

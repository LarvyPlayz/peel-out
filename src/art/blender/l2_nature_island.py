"""Main-island rim and underside + walkable islet body (S07 rows 4-5, K2/K7).
L2_IslandSkirt_A/B: 30 deg rim module for the main disc (r 70). Pivot = disc centre, top lip at Z 0, module centred
  on -Y (front). Grass lip with rounded tongues, three staggered strata bands of ashlar-like blocks tapering inward to
  ~22 deep, a hanging root curl and vine strings. Both ends use the same fixed profile so A/B tile in any order 12x.
L2_IslandKeel: underside ~150 x 100 x 150 (keel 140 x 90 + curls), pivot top centre (sits at Y -6, r 70 at the top):
  deep tapering mauve strata keel (the skirt ring hides z > -16), six giant flat peel ribbons (Peel outside, PeelInner
  inside) spiralling down and twisting to show the pink inside, ending in big curls; four woody Bark roots; lantern-pods
  on Bronze chains (L2_IslandKeel_Glow); vine curtains where the keel leaves the skirt ring.
L2_IsletBody: whole small islet, flat grass top r 15 at Z 0 (pivot top centre), lip tongues, strata, short keel,
  two curled roots.
Run: blender -b --factory-startup --python-exit-code 1 -P l2_nature_island.py [-- L2_IslandKeel]"""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector, Matrix
import common as C
import l2_mat as M
import l2_nature_util as U

SHEET = ((35, 18), (215, 18))
B0, B1, B2, B3 = U.ROCK_BANDS
R = 70.0


def sector(bm, a0, a1, cols, prof, mat, seed=0, jr=0.0, jz=0.0, fix0=False, fix1=False):
    """Closed block swept around Z from angle a0 to a1 (deg). prof(f, a) -> closed loop [(r, z)] (studs) for column
    fraction f; outer points (index flagged by r > min r + 1) get radial/vertical jitter faded to 0 at fixed ends."""
    rng = random.Random(seed)
    cols_v = []
    lay = U.ulayer(bm)
    for c in range(cols + 1):
        f = c / cols
        a = math.radians(a0 + (a1 - a0) * f)
        loop = prof(f, a)
        rmin = min(p[0] for p in loop)
        env = 1.0
        if fix0 and c == 0 or fix1 and c == cols:
            env = 0.0
        ring = []
        for r, z in loop:
            if r > rmin + 1:
                r += rng.uniform(-jr, jr) * env
                z += rng.uniform(-jz, jz) * env
            v = bm.verts.new(U.V(r * math.cos(a), r * math.sin(a), z))
            ring.append(v)
        cols_v.append(ring)
    n = len(cols_v[0])
    fs = []
    for c in range(cols):
        A, B = cols_v[c], cols_v[c + 1]
        for i in range(n):
            j = (i + 1) % n
            fs.append(bm.faces.new((A[i], A[j], B[j], B[i])))
    caps = [bm.faces.new(cols_v[0][::-1]), bm.faces.new(cols_v[-1])]
    fs += caps
    for f in fs:
        f.material_index = mat
    bmesh.ops.triangulate(bm, faces=caps)
    return fs


# strata bands: (z_top, z_bot, outer r at top, bulge r, outer r at bottom, inner r), block splits (deg from -15)
BANDS = [
    ((-0.6, -7.2, 69.9, 70.5, 68.9, 57.0), B0),
    ((-6.6, -14.4, 67.9, 68.4, 65.6, 55.0), B1),
    ((-13.8, -22.0, 64.8, 62.6, 55.5, 52.0), B2),
]


def band_prof(spec, f, a, wob=None, off=(0, 0, 0), env=lambda f: 1.0):
    zt, zb, ro, rb, rl, ri = spec
    k = 0.0 if wob is None else wob(f)
    e = env(f)
    zt, zb, ro = zt + off[0] * e, zb + off[1] * e, ro + off[2] * e
    zm = (zt + zb) / 2
    return [(ri, zt), (ro + k * 0.4, zt), (ro + 0.7 + k, zt - 0.7), (rb + 0.4 + k, zm + (zt - zb) * 0.18),
            (rb + k, zm - (zt - zb) * 0.15), (rl + k * 0.6, zb + 0.7), (rl - 1.0, zb), (ri, zb)]


def skirt(name, seed, splits, tongue_spec, root_at, vines):
    rng = random.Random(seed)

    def build():
        bm = bmesh.new()
        a0, a1 = -105.0, -75.0
        # rock bands of blocks (gaps between blocks are joints); module ends are unjittered
        for bi, ((spec), mat) in enumerate(BANDS):
            cuts = [a0] + [a0 + s for s in splits[bi]] + [a1]
            for k in range(len(cuts) - 1):
                b0, b1 = cuts[k] + (0.25 if k > 0 else 0), cuts[k + 1] - (0.25 if k < len(cuts) - 2 else 0)
                cols = max(2, round((b1 - b0) / 2.6))
                bulge = rng.uniform(-0.8, 1.6)
                wob = (lambda bg: (lambda f: bg * math.sin(math.pi * f)))(bulge)
                off = (rng.uniform(-0.9, 0.6 if bi else 0.0), rng.uniform(-1.2, 0.8), rng.uniform(-1.0, 0.8))
                f0, f1 = k == 0, k == len(cuts) - 2
                env = (lambda a, b: (lambda f: (math.sin(math.pi * f) if a and b else math.sin(math.pi * f / 2) if a
                                                else math.cos(math.pi * f / 2) if b else 1.0)))(f0, f1)
                sector(bm, b0, b1, cols, (lambda sp, w, o, e: lambda f, a: band_prof(sp, f, a, w, o, e))(spec, wob, off, env),
                       mat, seed=seed * 10 + bi * 3 + k, jr=0.9, jz=0.45, fix0=f0, fix1=f1)
        # grass lip with tongues (identical base drop at the module ends)
        drop = U.tongues([(c, w * 1.4, d * 1.7) for c, w, d in tongue_spec], 1.3)

        def lip(f, a):
            d = drop(a)
            return [(61.0, -1.8), (61.0, 0.0), (70.0, 0.0), (70.8, -0.55), (71.05, -0.5 - 0.5 * d), (70.6, -d),
                    (69.0, -d - 0.35), (66.0, -1.8)]
        sector(bm, a0, a1, 44, lip, U.GRASS, fix0=True, fix1=True)
        # hanging root curl from under band 2
        ra = math.radians(root_at)
        d = Vector((math.cos(ra), math.sin(ra), 0))
        p0 = d * 63.0 + Vector((0, 0, -13.0))
        U.root(bm, [p0, p0 + d * 1.8 + Vector((0, 0, -4.5)), p0 + d * 2.2 + Vector((0, 0, -9.0)),
                    p0 + d * 1.6 + Vector((0, 0, -12.0))], 1.7, 0.45, 2.4, curl_turns=0.9, curl_n=9, up=d, sides=6)
        # vine strings off the lip
        for va, L in vines:
            a = math.radians(va)
            d = Vector((math.cos(a), math.sin(a), 0))
            top = d * 70.9 + Vector((0, 0, -1.0))
            bot = top + d * 0.6 + Vector((0, 0, -L))
            U.tube(bm, [top, (top + bot) / 2 + d * 0.5, bot], [0.32, 0.3, 0.28], sides=4, mat=U.LEAF)
            side = Vector((-d.y, d.x, 0))
            for j in range(4):
                p = top.lerp(bot, (j + 0.6) / 4.2) + d * 0.3
                U.leaflet(bm, p, side * (1 if j % 2 else -1) + d * 0.6 - Vector((0, 0, 0.5)), 1.5, 1.0, 0.36)
        ob = C.obj_from_bm(name, bm, [], sharp=30)
        lo, hi = C.bounds()
        print("size (studs)", [(hi[i] - lo[i]) / U.ST for i in range(3)], "top", hi.z / U.ST)
        paint_skirt(ob)
    return build


def paint_skirt(ob, z0=-24, z1=0):
    """Strata blocks each lit at the top edge, dark in the undercut (S07); grass, Bark roots, leaves, blossoms."""
    U.paint_strata(ob)
    U.paint_rest(ob)
    U.seal(ob)


# ---------------------------------------------------------------- keel (rebuild: K8_r1, S07_r1 row 3)
# keel outer radius by local z (top at 0 = world Y -6 under the disc; the skirt ring hides z > -16)
KEEL = [(0, 70.0), (-8, 64.0), (-16, 55.0), (-30, 46.0), (-45, 35.0), (-60, 24.0), (-74, 14.0), (-86, 7.5), (-100, 3.0),
        (-114, 0.0)]


def keel_r(z):
    for (z1, r1), (z0, r0) in zip(KEEL, KEEL[1:]):
        if z0 <= z <= z1:
            return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
    return 0.0


# rolled-rim lens section (b across the width, n through the thickness, outer face n > 0): domed outer face, both
# edges rolled into a thick bead, shallow concave inner face (K8 root-ribbons)
RIB_PROF = [(1.0, 0.1), (0.95, 0.62), (0.8, 0.86), (0.55, 0.96), (0.3, 1.0), (0.0, 1.0), (-0.3, 1.0), (-0.55, 0.96),
            (-0.8, 0.86), (-0.95, 0.62), (-1.0, 0.1), (-0.94, -0.42), (-0.78, -0.55), (-0.45, -0.35), (0.0, -0.28),
            (0.45, -0.35), (0.78, -0.55), (0.94, -0.42)]
RIB_FIB = {2: 1.0, 4: 1.0, 6: 1.0, 8: 1.0}   # outer-face verts painted a shade darker: long fibres down the ribbon


def ribbon(bm, pts, half_w, half_t, twist, axis_out):
    """Thick peel root-ribbon along pts (studs): RIB_PROF section, wide axis lying on the keel (normal = axis_out(i)).
    Outer face PEEL, inner face PEEL_IN; twist[i] rolls the section so the pink inner face turns out. Closed.
    Writes vertex layer 'fib' (fibre lines, applied after painting by fibres())."""
    P = [Vector(p) for p in pts]
    m = len(P)
    lay = U.ulayer(bm)
    fl = bm.verts.layers.float.get("fib") or bm.verts.layers.float.new("fib")
    rings = []
    for i in range(m):
        T = (P[min(i + 1, m - 1)] - P[max(i - 1, 0)]).normalized()
        o = axis_out(i)
        N = (o - T * o.dot(T)).normalized()
        R = Matrix.Rotation(twist[i], 3, T)
        N = R @ N
        B = T.cross(N)
        ring = []
        for j, (b, n) in enumerate(RIB_PROF):
            v = bm.verts.new(U.V(P[i] + B * b * half_w[i] + N * n * half_t[i]))
            v[lay] = i / (m - 1)
            v[fl] = RIB_FIB.get(j, 0.0)
            ring.append(v)
        rings.append(ring)
    k = len(RIB_PROF)
    outer = lambda j: RIB_PROF[j][1] > 0.0 and RIB_PROF[(j + 1) % k][1] > 0.0
    for A, Bv in zip(rings, rings[1:]):
        for j in range(k):
            f = bm.faces.new((A[j], A[(j + 1) % k], Bv[(j + 1) % k], Bv[j]))
            f.material_index = U.PEEL if outer(j) else U.PEEL_IN
    for ring, sgn in ((rings[0], -1), (rings[-1], 1)):
        c = bm.verts.new(sum((v.co for v in ring), Vector()) / k)
        c[lay] = 0.0 if sgn < 0 else 1.0
        for j in range(k):
            f = bm.faces.new((ring[j], ring[(j + 1) % k], c) if sgn > 0 else (ring[(j + 1) % k], ring[j], c))
            f.material_index = U.PEEL


def fibres(ob, amount=0.07):
    """Darken the 'fib' verts of the peel by `amount` (faint long fibres), then drop the layer."""
    me = ob.data
    fa = me.attributes.get("fib")
    if fa is None:
        return
    col = me.color_attributes[C.VC_ATTR]
    for p in me.polygons:
        if p.material_index not in (U.PEEL, U.PEEL_IN):
            continue
        for li in p.loop_indices:
            if fa.data[me.loops[li].vertex_index].value:
                c = col.data[li].color
                col.data[li].color = (c[0] * (1 - amount), c[1] * (1 - amount * 1.2), c[2] * (1 - amount * 1.1), 1.0)
    me.attributes.remove(fa)


def chain(bm, top, bot, link=1.9):
    """Bronze chain of alternating oval links from top to bot (studs)."""
    top, bot = Vector(top), Vector(bot)
    L = (top - bot).length
    n = max(2, int(L / link))
    for i in range(n):
        c = top.lerp(bot, (i + 0.5) / n)
        rot = (0, 0, 0) if i % 2 else (0, 0, math.pi / 2)
        mat = C.trs(U.V(c), rot, (1.0, 1.0, 1.6))
        bm2 = bmesh.new()
        C.torus(bm2, 0.6 * U.ST, 0.24 * U.ST, seg=6, sides=4, mat=U.BRONZE)
        bm2.transform(mat)
        U.merge(bm, bm2, U.BRONZE)


# squared rim band directly under the plaza rim (the only coursed rock): (top z, bottom z, outer radius)
RIM_BANDS = [(-1.5, -14, 68.5), (-13, -24, 57.0)]
# ribbons: (start angle deg, wrap direction, end z, flares out at mid-height); two counter-wrapping sweeps cross on
# the K8 camera side (azimuth -60 deg) at mid-height
RIBBONS = [(-150, 1, -88, False), (-90, -1, -52, True), (-30, 1, -50, True), (30, -1, -86, False), (90, 1, -82, False),
           (150, -1, -55, True)]
# bark masses ride between the same-direction ribbons (start angle deg, end z)
BARKS = [(-90, -100), (150, -96)]


def keel_n(a, z):
    """Outward surface normal of the keel cone at angle a (rad), height z: ribbons lie flat on the slope."""
    slope = (keel_r(z + 1.0) - keel_r(z - 1.0)) / 2.0
    return Vector((math.cos(a), math.sin(a), -slope)).normalized()


def smooth(x):
    x = min(max(x, 0.0), 1.0)
    return x * x * (3 - 2 * x)


def slab(bm, c, axis, h, r0, r1, seg, seed, mat, spin):
    """Faceted rock slab (rock_band) built upright at the origin, tilted onto `axis` and moved to c (studs)."""
    b2 = bmesh.new()
    U.rock_band(b2, 0, 0, -h / 2, h / 2, r0, r1, seg=seg, seed=seed, mat=mat, jr=0.16, jz=h * 0.08, top_in=0.78,
                bulge=1.08, phase=spin, sx=random.Random(seed).uniform(0.8, 1.35))
    q = Vector((0, 0, 1)).rotation_difference(Vector(axis).normalized())
    b2.transform(Matrix.Translation(U.V(c)) @ q.to_matrix().to_4x4())
    U.merge(bm, b2, mat)


def bark_mass(bm, pts, R, swirl_at, out_of):
    """Broad bark root: three strands twisting round the centreline (strand grooves between them), a large
    outward-facing swirl knot at index swirl_at. R: per-point mass radius (studs)."""
    m = len(pts)
    T = [(pts[min(i + 1, m - 1)] - pts[max(i - 1, 0)]).normalized() for i in range(m)]
    for s in range(3):
        sp, rr = [], []
        for i in range(m):
            o = out_of(i)
            n = (o - T[i] * o.dot(T[i])).normalized()
            b = T[i].cross(n)
            a = 2 * math.pi * s / 3 + 2.2 * i / m * 2 * math.pi
            sp.append(pts[i] + (n * math.cos(a) + b * math.sin(a)) * R[i] * 0.5)
            rr.append(R[i] * 0.58)
        U.tube(bm, sp, rr, sides=8, mat=U.BARK, u=(0.0, 1.0))
    i = swirl_at
    o = out_of(i)
    n = (o - T[i] * o.dot(T[i])).normalized()
    c0 = pts[i] + n * R[i] * 1.35
    sw = U.spiral_pts(c0, T[i], T[i].cross(n), 7.5, 1.6, 22, 0.8)
    U.tube(bm, [c0] + sw, [2.0] + [2.0 - 1.0 * (j + 1) / len(sw) for j in range(len(sw))], sides=7, mat=U.BARK)
    C.lathe(bm, [(0, 0.0), (R[i] * 0.9 * U.ST, 0.0), (R[i] * 0.75 * U.ST, R[i] * 0.45 * U.ST), (0, R[i] * 0.55 * U.ST)], 9,
            mat=U.BARK, warp=lambda p, k, ii, c=pts[i] + n * R[i] * 0.5, q=Vector((0, 0, 1)).rotation_difference(n):
            q @ (p * 1.6) + U.V(c))   # knot boss under the swirl


def keel(name):
    rng = random.Random(77)

    def build():
        bm = bmesh.new()
        glow = bmesh.new()
        # faceted core cone (hidden under the slabs) tapering to a real point below the lowest curl
        prof = [(0, -1.5)] + [(keel_r(z) - (0 if z > -15 else 3.0), z) for z in (-1.5, -15, -30, -45, -60, -74, -86, -100)] \
            + [(0, -114.0)]
        C.lathe(bm, [(r * U.ST, z * U.ST) for r, z in prof], 14, mat=B1, phase=0.2,
                warp=lambda p, k, i: p * (1 + 0.05 * math.sin(k * 2.3 + i)) if 0 < i < len(prof) - 1 else p)
        # squared rim band(s) under the plaza rim
        for bi, (zt, zb, ro) in enumerate(RIM_BANDS):
            n = max(4, round(2 * math.pi * ro / 15.0))
            off = rng.uniform(0, 360 / n)
            ri = ro - 14.0
            for k in range(n):
                a0, a1 = off + 360 * k / n + 0.9, off + 360 * (k + 1) / n - 0.9
                push, top = rng.uniform(-2.6, 1.6), zt + (0 if bi == 0 else rng.uniform(-2.0, 0.6))

                def prof_b(f, a, ro=ro + push, zt=top, zb=zb, ri=ri, ch=1.6):
                    return [(ri, zt), (ro - ch, zt), (ro, zt - ch), (ro, zb + ch), (ro - ch, zb), (ri, zb)]
                sector(bm, a0, a1, 2, prof_b, U.ROCK_BANDS[(bi + k) % 4], seed=1000 + bi * 50 + k, jr=1.1, jz=0.7)
        # irregular faceted slabs and boulders, 8-20 studs, random size and tilt, no courses (K8)
        placed = []
        tries = 0
        while len(placed) < 85 and tries < 6000:
            tries += 1
            z = -24.0 - 84.0 * rng.random() ** 1.25
            a = rng.uniform(0, 2 * math.pi)
            rk = keel_r(z)
            size = max(5.0, min(20.0, rk * 0.55)) * rng.uniform(0.55, 1.0)
            p = Vector((rk * math.cos(a), rk * math.sin(a), z))
            if any((p - q).length < (size + s2) * 0.42 for q, s2 in placed):
                continue
            placed.append((p, size))
            out = Vector((math.cos(a), math.sin(a), 0))
            axis = Vector((0, 0, 1)) * rng.uniform(0.4, 1.0) + out * rng.uniform(0.2, 0.8) + \
                Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), 0))
            h = size * rng.uniform(0.45, 0.8)
            sink = size * 0.22
            slab(bm, p - out * sink, axis, h, size * rng.uniform(0.35, 0.5), size * rng.uniform(0.45, 0.6),
                 rng.choice((5, 6, 6, 7)), 2000 + len(placed), U.ROCK_BANDS[len(placed) % 4], rng.uniform(0, 6.28))
        # thick peel root-ribbons in long diagonal S-sweeps, two layers, big end curls
        pods = []
        for k, (ph0, dr, zend, flare) in enumerate(RIBBONS):
            ph = math.radians(ph0 + rng.uniform(-8, 8))
            turn = rng.uniform(1.9, 2.3) * dr
            m = 44
            pts, hw, ht, tw, outs = [], [], [], [], []
            layer = 0.0 if dr > 0 else 1.0      # the counter-wrapping ribbons ride over the others
            for i in range(m):
                t = i / (m - 1)
                z = -10.0 + (zend + 10.0) * t ** 1.05
                a = ph + turn * (t + 0.12 * math.sin(2 * math.pi * t))   # long diagonal S-sweep
                hw_i = (15.0 - 7.5 * t ** 1.4) * (0.55 + 0.45 * smooth(t / 0.1))   # rolled, buried start
                ht_i = 3.8 - 0.9 * t
                bury = -5.0 * (1 - smooth(t / 0.16))   # starts inside the rim blocks
                r = keel_r(z) + ht_i * 0.8 + 0.6 + bury + smooth(t / 0.2) + layer * 7.0 * smooth((t - 0.1) / 0.3)
                if flare:   # leaves the keel at mid-height and flares out
                    r += 13.0 * smooth((t - 0.65) / 0.35) ** 1.5
                pts.append(Vector((r * math.cos(a), r * math.sin(a), z)))
                hw.append(hw_i)
                ht.append(ht_i)
                # quick half-twist folds: lies flat pink-side-out mid-way, folds back to cream before the curl
                tw.append(dr * math.pi * (smooth((t - 0.26) / 0.22) - smooth((t - 0.6) / 0.22)))
                outs.append(keel_n(a, z))
            out = outs[-1]
            d = (pts[-1] - pts[-2]).normalized()
            up = (out + Vector((0, 0, 0.9))) if not flare else (Vector((0, 0, 1)) + out * 0.3)
            curl = U.spiral_pts(pts[-1], d, up, rng.uniform(11.0, 13.5), 1.15, 24, 0.62)
            for j, p in enumerate(curl):
                q = (j + 1) / len(curl)
                pts.append(p)
                hw.append(7.5 - 4.5 * q)
                ht.append(2.9 - 1.4 * q)
                tw.append(tw[m - 1])
                outs.append(out)
            ribbon(bm, pts, hw, ht, tw, lambda i, o=outs: o[i])
            for t in ((0.3, 0.62) if k % 2 == 0 else (0.45,)):   # pods hung from the ribbon's lower rim
                i = int(t * (m - 1))
                T = (pts[i + 1] - pts[i - 1]).normalized()
                B = T.cross(outs[i])
                e = B if B.z < 0 else -B
                hook = pts[i] + e * hw[i] * 0.8 + outs[i] * (ht[i] * 0.5)
                pods.append((hook, rng.uniform(6.0, 9.0), rng.uniform(1.5, 1.8)))
        # two broad stranded bark masses from rim to tip between the ribbons, each with a swirl knot
        for k, (ph0, zend) in enumerate(BARKS):
            ph = math.radians(ph0)
            pts, R, outs = [], [], []
            for i in range(32):
                t = i / 31
                z = -11.0 + (zend + 11.0) * t
                a = ph + 2.1 * (t + 0.12 * math.sin(2 * math.pi * t))
                Ri = (5.8 - 2.6 * t ** 1.5) * (0.6 + 0.4 * smooth(t / 0.1))
                r = keel_r(z) + Ri * 0.75 - 4.5 * (1 - smooth(t / 0.16))
                pts.append(Vector((r * math.cos(a), r * math.sin(a), z)))
                R.append(Ri)
                outs.append(keel_n(a, z))
            bark_mass(bm, pts, R, 11 if k == 0 else 15, lambda i, o=outs: o[i])
        for hook, L, s in pods:
            low = hook + Vector((0, 0, -L))
            chain(bm, hook, low)
            cap = low + Vector((0, 0, -0.4))
            C.lathe(bm, [(0, (cap.z + 0.6) * U.ST), (0.9 * s * U.ST, (cap.z + 0.1) * U.ST), (1.7 * s * U.ST, (cap.z - 0.7) * U.ST),
                         (1.1 * s * U.ST, (cap.z - 0.95) * U.ST), (0, (cap.z - 0.95) * U.ST)], 8, mat=U.BRONZE,
                    warp=lambda p, kk, ii, c=cap: p + U.V(c.x, c.y, 0))
            U.pod(glow, cap + Vector((0, 0, -3.4 * s)), r=2.3 * s, h=5.0 * s, seg=10)
            C.lathe(bm, [(0, (cap.z - 6.2 * s) * U.ST), (0.5 * s * U.ST, (cap.z - 5.7 * s) * U.ST), (0, (cap.z - 5.3 * s) * U.ST)],
                    6, mat=U.BRONZE, warp=lambda p, kk, ii, c=cap: p + U.V(c.x, c.y, 0))
        # vine curtains where the keel leaves the skirt ring (z -16, r 55)
        for k in range(12):
            a = k * 2 * math.pi / 12 + rng.uniform(-0.15, 0.15)
            d = Vector((math.cos(a), math.sin(a), 0))
            top = d * (keel_r(-15) + 2.0) + Vector((0, 0, -15.0))
            L = rng.uniform(9, 16)
            bot = top + d * 2.0 + Vector((0, 0, -L))
            U.tube(bm, [top, (top + bot) / 2 + d * 1.4, bot], [0.45, 0.4, 0.35], sides=4, mat=U.LEAF)
            side = Vector((-d.y, d.x, 0))
            nl = int(L / 3.2)
            for j in range(nl):
                p = top.lerp(bot, (j + 0.7) / (nl + 0.3)) + d * 1.2
                U.leaflet(bm, p, side * (1 if j % 2 else -1) + d * 0.7 - Vector((0, 0, 0.5)), 3.4, 2.4, 0.7)
        ob = C.obj_from_bm(name, bm, [], sharp=40)
        gob = C.obj_from_bm(name + "_Glow", glow, [], sharp=60)
        lo, hi = C.bounds()
        print("size (studs)", [round((hi[i] - lo[i]) / U.ST, 1) for i in range(3)], "z", lo.z / U.ST, hi.z / U.ST)
        U.paint_strata(ob, ao_dist=8, lift=1.1, cool=0.0, ao=0.2)   # each slab: lit top facet, dark undercut
        # outer face mid -> lit only (#F6CFA4 .. #FFEFCF), no lavender: t = 0.5 at the tip, 1 at the rim
        peel = dict(z0=-120, z1=0, uw=0.0, ao=0.15, ao_dist=6, cool=0.0, warm=0.05,
                    hexes=("#FFEFCF", "#F6CFA4", "#E9AE86"))   # cream rim -> peach tip (K8), never lavender
        U.paint_rest(ob, over={U.PEEL: peel, U.PEEL_IN: dict(z0=-180, z1=0, uw=0.0, ao=0.15, ao_dist=6, cool=0.0),
                               U.BARK: dict(z0=-100, z1=0, uw=0.0, ao=0.3), U.BRONZE: dict(ao=0.1, ao_dist=2)})
        fibres(ob)
        C.paint(gob, *M.POD_GLASS, ao=0.0, warm=0, cool=0, ground=None)
        U.finish(gob)
        U.seal(ob)
    return build


# ---------------------------------------------------------------- islet body
def islet(name):
    rng = random.Random(31)

    def build():
        bm = bmesh.new()
        Rt = 15.0
        U.grass_cap(bm, lambda th: Rt, 0.0, seg=64, drop=U.tongues([(-100, 20, 4.6), (-40, 16, 2.8), (20, 22, 5.0),
                                                                    (85, 18, 3.4), (140, 24, 5.4), (200, 17, 3.0),
                                                                    (250, 20, 4.2)], 1.3),
                    out=0.9, lip=0.6, thick=2.0, dome=0.0, inner=0.6)
        bands = [(-6.5, -0.5, 13.0, 14.7, B0), (-12.5, -6.0, 10.2, 13.1, B1), (-18.5, -12.0, 6.5, 10.4, B2),
                 (-24.5, -18.0, 1.2, 6.8, B3)]
        for i, (z0, z1, r0, r1, mat) in enumerate(bands):
            U.rock_band(bm, rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), z0, z1, r0, r1, seg=17, seed=300 + i,
                        mat=mat, phase=0.3 * i, jr=0.1, jz=(0.25 if i == 0 else 0.9), top_in=0.92, bulge=1.09)
        # side chunks so the strata read as stacked blocks, not a cone
        for yaw, zr, drop, R0, curlR, depth in ((-80, -15, 9.0, 1.8, 2.8, 0), (110, -11, 11.0, 1.6, 2.4, 0)):
            a = math.radians(yaw)
            d = Vector((math.cos(a), math.sin(a), 0))
            p0 = d * 7.5 + Vector((0, 0, zr))
            pts = [p0, p0 + d * 2.0 + Vector((0, 0, -drop * 0.4)), p0 + d * 2.6 + Vector((0, 0, -drop * 0.8)),
                   p0 + d * 2.0 + Vector((0, 0, -drop))]
            U.root(bm, pts, R0, 0.5, curlR, curl_turns=0.95, curl_n=12, up=d, sides=8, tighten=0.5)
        for va, L in ((-120, 6.0), (-20, 4.5), (60, 5.5), (170, 6.5)):
            a = math.radians(va)
            d = Vector((math.cos(a), math.sin(a), 0))
            top = d * 15.6 + Vector((0, 0, -1.2))
            bot = top + d * 0.4 + Vector((0, 0, -L))
            U.tube(bm, [top, (top + bot) / 2 + d * 0.5, bot], [0.32, 0.3, 0.28], sides=4, mat=U.LEAF)
            side = Vector((-d.y, d.x, 0))
            for j in range(3):
                p = top.lerp(bot, (j + 0.6) / 3.2) + d * 0.3
                U.leaflet(bm, p, side * (1 if j % 2 else -1) + d * 0.6 - Vector((0, 0, 0.5)), 1.5, 1.0, 0.36)
        ob = C.obj_from_bm(name, bm, [], sharp=30)
        lo, hi = C.bounds()
        print("size (studs)", [(hi[i] - lo[i]) / U.ST for i in range(3)], "top", hi.z / U.ST)
        paint_skirt(ob, -30, 0)
    return build


SKIRTS = [
    ("L2_IslandSkirt_A", 3, ([11.0], [6.5, 19.0], [13.5]), [(-100.5, 1.8, 2.0), (-96, 1.6, 3.2), (-91.5, 1.9, 4.4),
                                                            (-87, 1.5, 2.4), (-83, 1.8, 3.6), (-79, 1.4, 1.8)],
     -93.5, [(-87.5, 6.0), (-79.5, 4.0)]),
    ("L2_IslandSkirt_B", 8, ([17.5], [9.0, 22.5], [8.0, 20.0]), [(-101, 1.6, 2.4), (-97, 1.8, 3.8), (-92.5, 1.5, 2.2),
                                                                  (-88.5, 2.0, 4.6), (-84, 1.6, 2.8), (-79.5, 1.5, 3.4)],
     -86.0, [(-97.5, 5.0)]),
]
for name, seed, splits, tongue_spec, root_at, vines in SKIRTS:
    if U.want(name):
        M.run(name, skirt(name, seed, splits, tongue_spec, root_at, vines), budget=3000,
              feature="module spans -105..-75 deg (centred on -Y); grass lip top at Z 0, r 61..70",
              pivot="main-disc centre (module sits at r 53..71 on -Y), top lip at Z 0", sheet=SHEET)
if U.want("L2_IslandKeel"):
    M.run("L2_IslandKeel", keel("L2_IslandKeel"), budget=30000,
          feature="six peel ribbons spiral counter-clockwise seen from above; the skirt ring hides z > -16",
          pivot="top centre (sits at Y -6 under the main disc)", sheet=((35, 12), (215, 12)), char=False)
    U.render_free("L2_IslandKeel", 30, -22, os.path.join(C.PREVIEW_DIR, "lobby2", "keel_from_below.png"))
if U.want("L2_IsletBody"):
    M.run("L2_IsletBody", islet("L2_IsletBody"), budget=4000, feature="flat grass top r15 at Z0; longest root on +Y side",
          pivot="top centre (grass top)", sheet=SHEET)

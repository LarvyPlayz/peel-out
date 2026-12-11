"""Helpers for the L2 nature family (foliage, rock, islands). All inputs in studs unless noted.
Material-index convention inside one mesh (paint() filters on these):"""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, Matrix
import common as C

ST = C.STUD
LEAF, DEEP, BARK, ROCK, GRASS, PINK, CREAM, BANANA, TIMBER, ROPE, STUCCO, ROOT, CLAY, PEEL, PEEL_IN, BRONZE, POST = range(17)
ROCK_BANDS = (20, 21, 22, 23)  # rock strata, each painted with a slightly different tint

PAL = {
    LEAF: ("#C2DE5C", "#6DB85C", "#2F7F66"),
    DEEP: ("#4E9C5E", "#2F7A62", "#27566A"),
    BARK: ("#D08E6A", "#A9685E", "#74486A"),
    ROCK: ("#C99AA0", "#A47AA6", "#74588E"),
    GRASS: ("#B9D65A", "#7DB85A", "#3F8A66"),
    PINK: ("#FFB3CF", "#FF8FB8", "#D86A9A"),
    CREAM: ("#FFF4E0", "#FFE2B8", "#E8BFA0"),
    BANANA: ("#B5D45A", "#86B04E", "#4F7F4E"),
    TIMBER: ("#A8683F", "#864F36", "#5B3640"),
    ROPE: ("#FFF4E0", "#F1DCC0", "#BDA9BE"),
    STUCCO: ("#F9E4CC", "#EBC4B0", "#B893B4"),
    ROOT: ("#F3D2B0", "#D9A58E", "#A8789A"),
    CLAY: ("#E8A47C", "#C47E62", "#8A5A68"),  # terracotta tint of the stone family (pots, S06 row 2 right)
    PEEL: ("#FFEFCF", "#F6CFA4", "#C9A2C0"),
    PEEL_IN: ("#F7A9B8", "#E98BA0", "#B9608A"),  # peel inner face: saturated K8 pink
    BRONZE: ("#C08A55", "#8A5E3C", "#5E3E44"),
    POST: ("#A8683F", "#864F36", "#5B3640"),
}

# family index -> MaterialVariant (material-pass-guide.md "Which material")
MAT = {LEAF: "Leaf", DEEP: "Leaf", BANANA: "Leaf", BARK: "Bark", ROOT: "Bark", POST: "Bark", ROCK: "Rock",
       GRASS: "Grass", PINK: "Petal", CREAM: "Peel", PEEL: "Peel", ROPE: "Peel", PEEL_IN: "PeelInner",   # pass 8: petals on Petal
       TIMBER: "Planks", STUCCO: "StoneFace", CLAY: "StoneFace", BRONZE: "Bronze"}


def tint(hexstr, k):
    h = hexstr.lstrip("#")
    c = [min(255, max(0, round(int(h[i:i + 2], 16) * k))) for i in (0, 2, 4)]
    return "#%02X%02X%02X" % tuple(c)


for i, k in zip(ROCK_BANDS, (1.04, 0.97, 1.02, 0.95)):
    PAL[i] = tuple(tint(x, k) for x in PAL[ROCK])
    MAT[i] = "Rock"


def V(x, y=0.0, z=0.0):
    if not isinstance(x, (int, float)):
        x, y, z = x
    return Vector((x * ST, y * ST, z * ST))


def ulayer(bm):
    return bm.verts.layers.float.get("u") or bm.verts.layers.float.new("u")


def rlayer(bm):
    """'rim' per-vertex: 1 = leaf rim (painted toward lit), 0.6 = carved vein, 0 = blade."""
    return bm.verts.layers.float.get("rim") or bm.verts.layers.float.new("rim")


def set_u(bm, verts, u):
    lay = ulayer(bm)
    for v in verts:
        v[lay] = u


def mark(bm, before, mat):
    """Give every face created since `before` (a set) material `mat`; returns them."""
    new = [f for f in bm.faces if f not in before]
    for f in new:
        f.material_index = mat
    return new


# ---------------------------------------------------------------- paint with an optional along-shape parameter
def paint(ob, family, faces=None, uw=0.0, hexes=None, z0=None, z1=None, ao=0.35, sun=(-0.4, -0.5, 0.75),
          ao_dist=4.0, ground="auto", warm=0.15, cool=0.4, rim=0.5, tree=None):
    """common.paint() logic for a family index, plus uw>0: blend the vertical ramp with the per-vertex 'u'
    attribute (0 = base, 1 = tip of a leaf/root) so curls and tips come out lit wherever they hang."""
    from mathutils.bvhtree import BVHTree
    lit, mid, shade = hexes or PAL[family]
    flt = faces or (lambda p: p.material_index == family)
    me = ob.data
    polys = [p for p in me.polygons if flt(p)]
    if not polys:
        return
    attr = me.color_attributes.get(C.VC_ATTR)
    if attr is None:
        attr = me.color_attributes.new(C.VC_ATTR, "FLOAT_COLOR", "CORNER")
        for d in attr.data:
            d.color = (1, 1, 1, 1)
    me.color_attributes.active_color = attr
    me.color_attributes.render_color_index = me.color_attributes.find(C.VC_ATTR)
    ua = me.attributes["u"].data if (uw > 0 and "u" in me.attributes) else None
    ra = me.attributes["rim"].data if (rim and "rim" in me.attributes) else None
    zs = [me.vertices[v].co.z for p in polys for v in p.vertices]
    lo = z0 * ST if z0 is not None else min(zs)
    hi = z1 * ST if z1 is not None else max(zs)
    span = max(hi - lo, 1e-6)
    cl, cm, cs = C._srgb(lit), C._srgb(mid), C._srgb(shade)
    dark = cs * 0.72
    sd = Vector(sun).normalized()
    tree = tree or build_tree()
    gz = C.bounds()[0].z if ground == "auto" else (ground * ST if ground is not None else None)
    dist = ao_dist * ST
    dirs = C._fib_dirs()
    cache = {}

    def occlusion(p, n):
        key = (round(p.x, 4), round(p.y, 4), round(p.z, 4), round(n.x, 2), round(n.y, 2), round(n.z, 2))
        if key not in cache:
            o = p + n * 0.01
            hit = tot = 0.0
            for d in dirs:
                w = d.dot(n)
                if w < 0.05:
                    continue
                tot += w
                if tree.ray_cast(o, d, dist)[0] is not None or (gz is not None and d.z < 0 and (o.z - gz) / -d.z < dist):
                    hit += w
            cache[key] = hit / tot if tot else 0.0
        return cache[key]

    cn = me.corner_normals
    for p in polys:
        for li in p.loop_indices:
            vi = me.loops[li].vertex_index
            co = me.vertices[vi].co
            n = cn[li].vector.normalized()
            t = (co.z - lo) / span
            if ua is not None:
                t = (1 - uw) * t + uw * ua[vi].value
            t += warm * max(0.0, n.dot(sd)) - cool * max(0.0, -n.z)
            t = min(max(t, 0.0), 1.0)
            c = cs.lerp(cm, t * 2) if t < 0.5 else cm.lerp(cl, (t - 0.5) * 2)
            if ao:
                c = c.lerp(dark, ao * occlusion(co, n))
            if ra is not None and ra[vi].value:
                c = c.lerp(cl * 1.06, rim * ra[vi].value)
            attr.data[li].color = (*c, 1.0)
    me.update()
    return attr


def build_tree():
    from mathutils.bvhtree import BVHTree
    vs, tri = [], []
    for o in C.BUILT:
        base = len(vs)
        vs += [o.matrix_world @ v.co for v in o.data.vertices]
        tri += [[base + i for i in p.vertices] for p in o.data.polygons]
    return BVHTree.FromPolygons(vs, tri)


def islands(ob, flt):
    """Connected face groups (by shared vertex) among faces passing flt -> list of sets of polygon indices."""
    me = ob.data
    sel = [p.index for p in me.polygons if flt(p)]
    parent = {}

    def find(a):
        while parent.setdefault(a, a) != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a
    owner = {}
    for pi in sel:
        for v in me.polygons[pi].vertices:
            if v in owner:
                parent[find(pi)] = find(owner[v])
            else:
                owner[v] = pi
    groups = {}
    for pi in sel:
        groups.setdefault(find(pi), set()).add(pi)
    return list(groups.values())


def paint_strata(ob, fams=None, lift=0.6, ground=None, ao=0.22, **kw):
    """Rock strata: every connected rock block gets its own vertical ramp (lit top edge, shade undercut), pinned so
    the block sits mid -> lit (z0 = bottom - lift * height)."""
    fams = set(fams or ROCK_BANDS)
    tree = build_tree()
    me = ob.data
    for g in islands(ob, lambda p: p.material_index in fams):
        zs = [me.vertices[v].co.z for pi in g for v in me.polygons[pi].vertices]
        lo, hi = min(zs) / ST, max(zs) / ST
        fam = me.polygons[next(iter(g))].material_index
        paint(ob, fam, faces=lambda p, g=g: p.index in g, z0=lo - lift * (hi - lo), z1=hi, ground=ground, tree=tree,
              ao=ao, **kw)


def edge_soft(ob, faces, deg):
    """Edges whose faces all pass `faces`: smooth below `deg` dihedral angle, sharp above (soft facets)."""
    me = ob.data
    sel = [faces(p) for p in me.polygons]
    ef = {}
    for p in me.polygons:
        if sel[p.index]:
            p.use_smooth = True
        for k in p.edge_keys:
            ef.setdefault(k, []).append(p.index)
    sharp = me.attributes.get("sharp_edge") or me.attributes.new("sharp_edge", "BOOLEAN", "EDGE")
    lim = math.radians(deg)
    for e in me.edges:
        fl = ef.get(e.key, [])
        if len(fl) == 2 and sel[fl[0]] and sel[fl[1]]:
            sharp.data[e.index].value = me.polygons[fl[0]].normal.angle(me.polygons[fl[1]].normal, 0) > lim
    me.update()


def tag(ob, extra=None):
    """Material tags from the family index (MAT, overridable per asset). Blossoms get the one warm-pink paint first."""
    import l2_mat as M
    import l2_blossom as B
    B.paint(ob, PINK, CREAM)
    mp = dict(MAT, **(extra or {}))
    present = {p.material_index for p in ob.data.polygons}
    M.assign_map(ob, {k: mp[k] for k in present})


def paint_glow(ob, hexstr, lit=None, shade=None):
    C.paint(ob, lit or hexstr, hexstr, shade or hexstr, ao=0.0, warm=0.0, cool=0.0, ground=None)


def finish(ob):
    """Drop helper attributes before export."""
    for a in ("u", "rim"):
        if a in ob.data.attributes:
            ob.data.attributes.remove(ob.data.attributes[a])


# ---------------------------------------------------------------- leaves
def wprof_banana(u, tip=0.2, a=0.22, p=1.5):
    if u < a:
        return 0.14 + 0.86 * math.sin(math.pi / 2 * u / a)
    return 1 - (1 - tip) * ((u - a) / (1 - a)) ** p


def wprof_round(u):  # tree lobe / bush leaf: round body, pointed tip
    return max(0.12, math.sin(math.pi * min(u, 1.0) ** 0.8) ** 0.7) * (1 - 0.3 * u ** 3)


def wprof_blade(u):  # grass blade
    return max(0.15, 1 - u ** 1.3)


def leaf(bm, base, yaw, length, width, thick, pitch=0.6, bend=0.8, curl=0.0, curl_frac=0.32, n=12,
         fold=-0.18, roll=0.0, side_bend=0.0, wprof=wprof_banana, sec=8, mat=LEAF, tipthick=0.45, u0=0.0, u1=1.0,
         round_tip=0.22, vein=0.45, dense=0.0):
    """Thick faceted leaf. Spine starts at `base` heading `yaw` (deg, 0 = +X) at `pitch` (rad above horizontal),
    drooping by `bend` rad over the blade, then (curl>0) rolling DOWN by `curl` rad over the last `curl_frac`
    as a tightening spiral (curl<0 rolls up/back). sec=8 (default, S06 leaf close-up): thick blade with a flat
    rounded rim band, a carved centre vein (groove `vein` x half-thickness deep) and a domed underside; sec=5: small
    channelled blade (grass); sec=4: diamond; sec=6: flat-edged hexagon. round_tip: the last fraction of the blade
    narrows on a circle (rounded tip, no spike). fold<0 droops the halves from the rib (tent), >0 cups them.
    dense>0 packs the n rings toward the tip (u = 1 - (1 - x)^(1 + dense)) so a curl gets most of them.
    Writes 'u' (u0..u1 along the leaf) and 'rim' (1 rim, 0.6 vein) for paint()."""
    a = math.radians(yaw)
    h = Vector((math.cos(a), math.sin(a), 0))
    up = Vector((0, 0, 1))
    side0 = up.cross(h).normalized()
    L = length
    sc = (1 - curl_frac) * L
    # integrate the spine finely, then place the rings on it
    MF = 120
    ds = L / MF
    F = [Vector(base)]
    for i in range(MF):
        smid = (i + 0.5) * ds
        th_mid = pitch - bend * min(smid, sc) / sc
        if curl and smid > sc:
            q = (smid - sc) / (L - sc)
            th_mid -= curl * q ** 1.45
        T = h * math.cos(th_mid) + up * math.sin(th_mid)
        F.append(F[-1] + T * ds + side0 * side_bend * (2 * smid / L) * ds)

    def at(u):
        f = min(max(u, 0.0), 1.0) * MF
        k = min(int(f), MF - 1)
        return F[k].lerp(F[k + 1], f - k), (F[k + 1] - F[k]).normalized()
    us = [(i / (n + 1)) if not dense else 1 - (1 - i / (n + 1)) ** (1 + dense) for i in range(n + 2)]
    P = [at(u)[0] for u in us]
    lay = ulayer(bm)
    rl = rlayer(bm)
    rings = []
    for i in range(1, n + 1):
        u = us[i]
        T = at(u)[1]
        side = side0
        nrm = T.cross(side).normalized()
        if roll:
            R = Matrix.Rotation(roll * (0.4 + 0.6 * u), 3, T)
            side, nrm = R @ side, R @ nrm
        w = width * wprof(u) / 2
        if round_tip and u > 1 - round_tip:
            w *= max(0.3, math.sqrt(max(0.0, 1 - ((u - 1 + round_tip) / round_tip) ** 2)))
        t = thick * (1 - (1 - tipthick) * u) / 2
        c = P[i]
        dz = fold * w
        rims = {}
        if sec == 8:
            e = t * 0.42
            g = t * (1 - vein)
            pts = [c - side * w + nrm * (dz + e), c - side * w * 0.16 + nrm * (t + dz * 0.2), c + nrm * g,
                   c + side * w * 0.16 + nrm * (t + dz * 0.2), c + side * w + nrm * (dz + e),
                   c + side * w * 0.96 + nrm * (dz - e), c - nrm * t * 0.85, c - side * w * 0.96 + nrm * (dz - e)]
            rims = {0: 1.0, 4: 1.0, 5: 0.8, 7: 0.8, 2: 0.6}
        elif sec == 5:
            pts = [c - side * w + nrm * (dz + t * 0.5), c + nrm * t * 0.1, c + side * w + nrm * (dz + t * 0.5),
                   c + side * w * 0.45 - nrm * t * 0.8, c - side * w * 0.45 - nrm * t * 0.8]
            rims = {0: 1.0, 2: 1.0}
        elif sec == 3:
            pts = [c - side * w + nrm * dz, c + nrm * t, c + side * w + nrm * dz]
        elif sec == 4:
            pts = [c - side * w + nrm * dz, c + nrm * t, c + side * w + nrm * dz, c - nrm * t * 0.8]
        else:
            e = t * 0.45
            pts = [c - side * w + nrm * (dz + e), c + nrm * t, c + side * w + nrm * (dz + e),
                   c + side * w + nrm * (dz - e), c - nrm * t * 0.8, c - side * w + nrm * (dz - e)]
        ring = [bm.verts.new(V(p)) for p in pts]
        for j, v in enumerate(ring):
            v[lay] = u0 + (u1 - u0) * u
            v[rl] = rims.get(j, 0.0)
        rings.append(ring)
    k = len(rings[0])
    faces = []
    for r0, r1 in zip(rings, rings[1:]):
        for j in range(k):
            faces.append(bm.faces.new((r0[j], r0[(j + 1) % k], r1[(j + 1) % k], r1[j])))
    for ring, p, uu in ((rings[0], P[0], u0), (rings[-1], P[-1], u1)):
        cv = bm.verts.new(V(p))
        cv[lay] = uu
        for j in range(k):
            faces.append(bm.faces.new((ring[j], ring[(j + 1) % k], cv)))
    for f in faces:
        f.material_index = mat
    return faces, P


def spiral_pts(start, d, up, R, turns, n, tighten=0.55, phase=0.0):
    """Points (studs) of a tightening spiral leaving `start` along `d`, bending toward `up`."""
    d = Vector(d).normalized()
    u = Vector(up)
    u = (u - d * u.dot(d)).normalized()
    total = turns * 2 * math.pi
    p = Vector(start)
    out = []
    for i in range(n):
        th = phase + (i + 0.5) / n * total
        r = R * (1 - tighten * (i + 0.5) / n)
        p = p + (d * math.cos(th) + u * math.sin(th)) * r * total / n
        out.append(p.copy())
    return out


def tube(bm, pts, radii, sides=6, mat=0, u=None, sx=1.0, sy=1.0, caps=True):
    """C.sweep in studs, writing 'u' along the tube (u0..u1 tuple)."""
    before = set(bm.verts)
    faces = C.sweep(bm, [V(p) for p in pts], [r * ST for r in radii], sides=sides, mat=mat, sx=sx, sy=sy, caps=caps)
    if u is not None:
        lay = ulayer(bm)
        new = [v for v in bm.verts if v not in before]
        P = [V(p) for p in pts]
        cum = [0.0]
        for a, b in zip(P, P[1:]):
            cum.append(cum[-1] + (b - a).length)
        Ltot = cum[-1] or 1
        for v in new:
            j = min(range(len(P)), key=lambda q: (P[q] - v.co).length)
            v[lay] = u[0] + (u[1] - u[0]) * cum[j] / Ltot
    return faces


def root(bm, pts, r0, r1, curl_R, curl_turns=0.8, curl_n=10, up=(0, 0, 1), sides=6, mat=ROOT, tighten=0.6, power=1.0):
    """Tapering root along pts (studs) that ends in a >=270 deg spiral curl."""
    pts = [Vector(p) for p in pts]
    d = (pts[-1] - pts[-2]).normalized()
    sp = spiral_pts(pts[-1], d, up, curl_R, curl_turns, curl_n, tighten)
    allp = pts + sp
    m = len(allp)
    radii = [r0 + (r1 - r0) * (i / (m - 1)) ** power for i in range(m)]
    return tube(bm, allp, radii, sides=sides, mat=mat, u=(0.0, 1.0))


# ---------------------------------------------------------------- flowers, bananas, grass
def lens(bm, outline, top, bot, mat):
    """Closed lens: outline points (studs) fanned to a top apex and a bottom apex."""
    vs = [bm.verts.new(V(p)) for p in outline]
    t, b = bm.verts.new(V(top)), bm.verts.new(V(bot))
    n = len(vs)
    fs = [bm.faces.new((vs[i], vs[(i + 1) % n], t)) for i in range(n)]
    fs += [bm.faces.new((vs[(i + 1) % n], vs[i], b)) for i in range(n)]
    for f in fs:
        f.material_index = mat
    return fs


def blossom(bm, c, size=None, normal=(0, 0, 1), spin=0.0, **kw):
    """Pass 9: the shared blossom (l2_blossom), PINK petals on a CREAM bulb. size studs across (default small)."""
    import l2_blossom as B
    return B.blossom(bm, c, size or B.SMALL, normal, spin, PINK, CREAM, **kw)


def banana(bm, base, d, length=1.8, r=0.32, up=(0, 0, 1), sides=4, n=3, mat=BANANA):
    """Short curved finger (upturned)."""
    d = Vector(d).normalized()
    u = Vector(up)
    pts = [Vector(base)]
    for i in range(1, n + 1):
        t = i / n
        pts.append(Vector(base) + d * length * t + u * length * 0.45 * t * t)
    radii = [r * 0.6] + [r * (1 - 0.35 * (i / n) ** 2) for i in range(1, n + 1)]
    return tube(bm, pts, radii, sides=sides, mat=mat)


def tuft(bm, c, n=5, h=2.0, w=0.8, seed=1, mat=GRASS, rings=3, spread=1.0, sec=5):
    rng = random.Random(seed)
    for i in range(n):
        yaw = i * 360 / n + rng.uniform(-20, 20)
        off = Vector((math.cos(math.radians(yaw)), math.sin(math.radians(yaw)), 0)) * 0.25 * spread
        leaf(bm, Vector(c) + off, yaw, h * rng.uniform(0.8, 1.15), w, 0.32, pitch=math.radians(rng.uniform(62, 78)),
             bend=rng.uniform(0.5, 0.9), curl=0.0, n=rings, wprof=wprof_blade, mat=mat, tipthick=0.6, sec=sec)


# ---------------------------------------------------------------- rock
def jit(seed):
    rng = random.Random(seed)
    return lambda a: rng.uniform(-a, a)


def rock_band(bm, cx, cy, z0, z1, r0, r1, seg=7, seed=0, jr=0.12, jz=0.25, mat=ROCK_BANDS[0], sx=1.0, sy=1.0,
              phase=0.0, bulge=1.06, top_in=0.86):
    """One faceted stratum: closed lathe (bottom pole, bulge, inset top rim, top pole) with jittered columns."""
    J = jit(seed)
    rad = [1 + J(jr) for _ in range(seg)]
    dz = [J(jz) for _ in range(seg)]
    prof = [(0, z0 + 0.1), (r0, z0), ((r0 + r1) / 2 * bulge, (z0 + z1) / 2), (r1, z1 - 0.35), (r1 * top_in, z1), (0, z1 + 0.05)]

    def warp(p, k, i):
        if i in (0, len(prof) - 1):
            return Vector((p.x + V(cx).x, p.y + V(0, cy).y, p.z))
        f = rad[k]
        return Vector((p.x * f * sx + V(cx).x, p.y * f * sy + V(0, cy).y, p.z + dz[k] * ST * (0.5 if i == 1 else 1)))
    return C.lathe(bm, [(r * ST, z * ST) for r, z in prof], seg, mat=mat, phase=phase, warp=warp)


def grass_cap(bm, rfun, z_top, seg=20, drop=None, lip=0.5, out=0.45, thick=0.9, mat=GRASS, flat=True, dome=0.0,
              inner=0.55, cx=0.0, cy=0.0):
    """Grass/moss cap over a rock whose top rim radius is rfun(theta) (studs). Flat top at z_top (or domed),
    rounded lip, and drop(theta) (studs below z_top) giving rounded tongues draping over the edge. Closed shell."""
    drop = drop or (lambda th: 1.0)
    rings = []
    lay = ulayer(bm)
    ctr = Vector((cx, cy, 0))

    def ring(fr, fz, u):
        rr = []
        for k in range(seg):
            th = 2 * math.pi * k / seg
            r = fr(th)
            p = ctr + Vector((r * math.cos(th), r * math.sin(th), fz(th)))
            v = bm.verts.new(V(p))
            v[lay] = u
            rr.append(v)
        return rr
    top = bm.verts.new(V(ctr + Vector((0, 0, z_top + dome))))
    top[lay] = 1.0
    rings.append(ring(lambda th: rfun(th) * inner, lambda th: z_top + dome * 0.6, 1.0))
    rings.append(ring(lambda th: rfun(th), lambda th: z_top, 0.95))
    rings.append(ring(lambda th: rfun(th) + out, lambda th: z_top - lip, 0.8))
    rings.append(ring(lambda th: rfun(th) + out * 0.9, lambda th: z_top - drop(th) * 0.75, 0.55))
    rings.append(ring(lambda th: rfun(th) + out * 0.45, lambda th: z_top - drop(th), 0.4))
    rings.append(ring(lambda th: rfun(th) - out * 0.8, lambda th: z_top - drop(th) - 0.2, 0.3))
    bot = bm.verts.new(V(ctr + Vector((0, 0, z_top - thick))))
    bot[lay] = 0.3
    fs = []
    for k in range(seg):
        fs.append(bm.faces.new((rings[0][k], rings[0][(k + 1) % seg], top)))
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(seg):
            fs.append(bm.faces.new((r0[(k + 1) % seg], r0[k], r1[k], r1[(k + 1) % seg])))
    for k in range(seg):
        fs.append(bm.faces.new((rings[-1][(k + 1) % seg], rings[-1][k], bot)))
    for f in fs:
        f.material_index = mat
    return fs


def tongues(spec, base=0.8):
    """drop(theta) with round-ended U tongues: spec = [(theta_deg, half_width_deg, depth), ...]."""
    def f(th):
        d = base
        deg = math.degrees(th)
        for c, hw, dep in spec:
            x = (deg - c + 180) % 360 - 180
            if abs(x) < hw:  # U-shaped tongue: steep sides, broad round end (S07: thick, rounded)
                d += dep * (1 - (abs(x) / hw) ** 2.5) ** 0.6
        return d
    return f


# ---------------------------------------------------------------- pods
def pod(bm, c, r=0.9, h=1.9, seg=7, mat=0):
    """Lantern-pod: plump teardrop (glow object)."""
    c = Vector(c)
    prof = [(0, h * 0.5), (r * 0.45, h * 0.42), (r * 0.95, h * 0.12), (r, -h * 0.08), (r * 0.7, -h * 0.34), (0, -h * 0.5)]
    before = set(bm.faces)
    C.lathe(bm, [(a * ST, z * ST) for a, z in prof], seg, mat=mat,
            warp=lambda p, k, i: p + V(c))
    return [f for f in bm.faces if f not in before]


# ---------------------------------------------------------------- placement / review
def shift(dz=0.0, dx=0.0, dy=0.0):
    for ob in C.BUILT:
        for v in ob.data.vertices:
            v.co += V(dx, dy, dz)
        ob.data.update()


def top_pivot(h):
    """After C.fit(..., anchor min z): move so the top sits at Z 0."""
    shift(-h)


def render_free(name, az, el, path=None, fill="#B9A8E8", fill_e=1.2, sky="#B9B6E0", key="#FFE2C2", persp=None):
    """Sheet-style render without the ground plane (for views from below). fill lights the undersides from below
    (default lavender; the keel views use the pink cloud-sea bounce of style.md §4)."""
    scene = bpy.context.scene
    lo, hi = C.bounds()
    center, radius = (lo + hi) / 2, (hi - lo).length
    temp = []
    sun_d = bpy.data.lights.new("FreeSun", "SUN")
    sun_d.color = C.hex_to_linear(key)
    sun_d.energy = 3.0
    sun = bpy.data.objects.new("FreeSun", sun_d)
    scene.collection.objects.link(sun)
    a0 = math.radians(az - 55)
    sun_v = Vector((math.sin(a0) * 0.87, -math.cos(a0) * 0.87, 0.5))
    sun.rotation_euler = (-sun_v).to_track_quat("-Z", "Y").to_euler()
    fill_d = bpy.data.lights.new("FreeFill", "SUN")
    fill_d.color = C.hex_to_linear(fill)
    fill_d.energy = fill_e
    fill = bpy.data.objects.new("FreeFill", fill_d)
    scene.collection.objects.link(fill)
    fill.rotation_euler = Vector((0, 0, 1)).to_track_quat("-Z", "Y").to_euler()
    temp += [sun, fill]
    world = bpy.data.worlds.new("FreeWorld")
    if world.node_tree is None:
        world.use_nodes = True
    bgn = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bgn.inputs["Color"].default_value = (*C.hex_to_linear(sky), 1.0)
    scene.world = world
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = 64
    scene.render.resolution_x = scene.render.resolution_y = 1024
    scene.view_settings.view_transform = "Standard"
    cam_d = bpy.data.cameras.new("FreeCam")
    cam_d.type = "ORTHO"
    cam = bpy.data.objects.new("FreeCam", cam_d)
    scene.collection.objects.link(cam)
    temp.append(cam)
    scene.camera = cam
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    cam.location = center + d * radius * 2
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    rm = cam.rotation_euler.to_matrix()
    right, upv = rm @ Vector((1, 0, 0)), rm @ Vector((0, 1, 0))
    corners = [Vector((x, y, z)) for x in (lo.x, hi.x) for y in (lo.y, hi.y) for z in (lo.z, hi.z)]
    w = max(c.dot(right) for c in corners) - min(c.dot(right) for c in corners)
    h = max(c.dot(upv) for c in corners) - min(c.dot(upv) for c in corners)
    cam_d.ortho_scale = max(w, h) * 1.02
    cam_d.clip_end = radius * 20
    if persp:   # (location, target, lens mm) in studs: perspective camera instead of the fitted ortho one
        cam_d.type, cam_d.lens = "PERSP", persp[2]
        cam.location = V(persp[0])
        cam.rotation_euler = (V(persp[1]) - V(persp[0])).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = path or os.path.join(C.PREVIEW_DIR, name + ".png")
    bpy.ops.render.render(write_still=True)
    for ob in temp:
        bpy.data.objects.remove(ob)


def only():
    """Asset names passed after '--' on the command line (empty = all)."""
    return sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


def want(name):
    o = only()
    return not o or any(name == x or name.startswith(x) for x in o)


def merge(bm, other, mat):
    """Append bmesh `other` (consumed) into bm with material `mat`."""
    me = bpy.data.meshes.new("_merge")
    other.to_mesh(me)
    other.free()
    n0 = len(bm.faces)
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)
    bm.faces.ensure_lookup_table()
    for f in bm.faces[n0:]:
        f.material_index = mat
        f.smooth = False


def lobes_bm(specs, seed, target, jitter=0.1):
    """C.lobes with stud inputs: [(loc, radius, scale)]."""
    return C.lobes([(tuple(c * ST for c in loc), r * ST, sc) for loc, r, sc in specs], subdiv=1, jitter=jitter,
                   seed=seed, target=target)


def leaflet(bm, c, d, L, W, T=0.35, up=(0, 0, 1), mat=None, n=2):
    """Small closed leaf (32 tris at n=2): the thick vein-section leaf() pointed along d, rounded tip."""
    mat = LEAF if mat is None else mat
    d = Vector(d).normalized()
    yaw = math.degrees(math.atan2(d.y, d.x))
    pitch = math.asin(max(-0.97, min(0.97, d.z)))
    return leaf(bm, c, yaw, L, W, max(T, 0.42), pitch=pitch, bend=0.35, n=n, fold=-0.12, wprof=wprof_round,
                tipthick=0.6, mat=mat)


def slab(bm, outline, nrm, thick, mat):
    """Flat-topped petal/leaf: outline (studs, convex, ordered) extruded along nrm by thick. 4n-4 tris."""
    nrm = Vector(nrm).normalized()
    top = [bm.verts.new(V(Vector(p) + nrm * thick / 2)) for p in outline]
    bot = [bm.verts.new(V(Vector(p) - nrm * thick / 2)) for p in outline]
    n = len(outline)
    fs = [bm.faces.new(top), bm.faces.new(bot[::-1])]
    for i in range(n):
        j = (i + 1) % n
        fs.append(bm.faces.new((bot[i], bot[j], top[j], top[i])))
    for f in fs:
        f.material_index = mat
    bmesh.ops.triangulate(bm, faces=fs[:2])
    return fs


# ---------------------------------------------------------------- material-pass finishing (rock / island assets)
REST = {GRASS: dict(uw=0.4, rim=0.6), ROOT: dict(uw=0.45, ao=0.25), LEAF: dict(uw=0.4, rim=0.65), DEEP: dict(ao=0.2),
        BARK: dict(uw=0.3), PINK: dict(ao=0.1, cool=0.2), CREAM: dict(ao=0.0), TIMBER: {}, POST: {}, ROPE: {},
        STUCCO: {}, CLAY: {}, PEEL: dict(uw=0.35, ao=0.25), PEEL_IN: dict(uw=0.35, ao=0.3), BRONZE: dict(ao=0.15),
        BANANA: {}}
ORGANIC = (GRASS, ROOT, LEAF, DEEP, BARK, PINK, CREAM, PEEL, PEEL_IN, BANANA, ROPE)


def paint_rest(ob, ground=None, skip=(), over=None, **kw):
    """Paint every non-rock family present with its REST defaults (+ over[family] overrides)."""
    tree = build_tree()
    present = {p.material_index for p in ob.data.polygons}
    for fam, d in REST.items():
        if fam in present and fam not in skip:
            paint(ob, fam, ground=ground, tree=tree, **dict(d, **kw, **(over or {}).get(fam, {})))


def seal(ob, foot=0.0, cavity=True, extra=None):
    """After painting: drop helper attributes, worn rock/stone edges, mauve joints, foot stain, soft facets, tags."""
    import l2_mat as M
    finish(ob)
    rock = lambda p: p.material_index in ROCK_BANDS
    M.wear(ob, PAL[ROCK][0], amount=0.12, faces=rock)
    M.wear(ob, PAL[STUCCO][0], faces=lambda p: p.material_index == STUCCO)
    M.wear(ob, PAL[TIMBER][0], faces=lambda p: p.material_index in (TIMBER, POST))
    if cavity:
        M.cavity(ob, amount=0.3, faces=rock)
    if foot:
        M.foot_stain(ob, height=foot, amount=0.3, faces=lambda p: p.material_index in ROCK_BANDS + (BARK,))
    edge_soft(ob, lambda p: p.material_index in ORGANIC, 55)
    edge_soft(ob, rock, 48)
    tag(ob, extra)

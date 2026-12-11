"""Heartroot family A tooling: swept, tapering, faceted root tubes along data centre-lines, plus vines/leaves/blossoms.

Coordinates in this file are LOBBY LOCAL STUDS (Roblox axes): x = east, y = up, z = south; origin = tree centre on the
plaza surface. `bl()` converts to Blender metres (Blender X = x, Blender Y = -z, Blender Z = y), so lobby south (+z,
the spawn side) is Blender -Y = the asset front.
"""
import math, random
import bmesh
from mathutils import Vector
import common as C

BARK = ("#D08E6A", "#A9685E", "#74486A")
LEAF = ("#C2DE5C", "#6DB85C", "#2F7F66")
BLOSSOM = ("#FFC2D8", "#FF8FB8", "#B86A9A")   # accent #FF8FB8 as mid; lit/shade drift toward cream / lavender
PEEL = ("#FFEFCF", "#F6CFA4", "#C9A2C0")
STONE = ("#F9E4CC", "#EBC4B0", "#B893B4")
ROCK = ("#C99AA0", "#A47AA6", "#74588E")
M_BARK, M_LEAF, M_BLOSSOM, M_STONE, M_ROCK = 0, 1, 2, 3, 4

# One bark gradient for RootHall and Trunk so the colours match across the Y 24 seam.
BARK_Z = (-2.0, 46.0)


def bl(p):
    """lobby studs (x, y, z) -> Blender metres."""
    return Vector((C.s(p[0]), C.s(-p[2]), C.s(p[1])))


def lv(v):
    """Blender metres -> lobby studs."""
    return Vector((v.x / C.STUD, v.z / C.STUD, -v.y / C.STUD))


# ---------------------------------------------------------------- centre-lines
def catmull(ctrl, step=1.5, marks=False):
    """Centripetal-ish uniform Catmull-Rom through ctrl [(x, y, z, r), ...] (lobby studs) sampled about every `step`
    studs. Returns [(Vector pos, r), ...] passing through every control point."""
    P = [Vector(c[:3]) for c in ctrl]
    R = [c[3] for c in ctrl]
    out, idx = [], []
    n = len(P)
    for i in range(n - 1):
        idx.append(len(out))
        p0, p1, p2, p3 = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, n - 1)]
        if i == 0:
            p0 = p1 - (p2 - p1)
        if i + 2 >= n:
            p3 = p2 + (p2 - p1)
        st = step(p1 * 0.5 + p2 * 0.5) if callable(step) else step
        k = max(1, int(math.ceil((p2 - p1).length / st)))
        for j in range(k):
            t = j / k
            t2, t3 = t * t, t * t * t
            pos = 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
            out.append((pos, R[i] + (R[i + 1] - R[i]) * (3 * t2 - 2 * t3)))
    idx.append(len(out))
    out.append((P[-1], R[-1]))
    return (out, idx) if marks else out


def curl_tail(p, d, R, turns=0.85, tighten=0.6, n=None, up=(0, 1, 0)):
    """Centre-line points that continue from p along direction d and roll up (toward `up`) into a tightening spiral of
    initial bend radius R (lobby studs). Returns positions only (the first is p itself excluded)."""
    d = Vector(d).normalized()
    u = Vector(up)
    u = (u - d * u.dot(d)).normalized()
    n = n or max(8, int(24 * turns))
    total = turns * 2 * math.pi
    pts, q = [], Vector(p)
    for i in range(n):
        th = (i + 0.5) / n * total
        r = R * (1 - tighten * (i + 0.5) / n)
        q = q + (d * math.cos(th) + u * math.sin(th)) * r * total / n
        pts.append(q.copy())
    return pts


# ---------------------------------------------------------------- the root tube
def root_tube(bm, samples, sides=9, noise=0.07, bulge=0.06, twist=0.12, seed=0, sx=1.0, sy=1.0, top=None,
              floor=None, mat=0, caps=(True, True), anchor=0, warp=None):
    """Faceted tube along samples [(Vector lobby pos, radius), ...].
    twist: ring rotation (rad) per stud of length, so the facets spiral like a wrung rope.
    noise: per-vertex radial jitter; bulge: slow radius swell along the length.
    anchor: sample index where frames, twist and noise are rooted, so geometry on one side of it does not change when
    the centre-line on the other side is edited (RootHall / Trunk share strands and are cut at the anchor).
    top(p) -> walkable top Y (lobby studs) or None: ring vertices above it are pulled down onto it, so a collision
    top becomes a flat walking surface exactly at that height. floor: clamp vertices up to this Y (e.g. 0 for feet).
    Returns (faces, rings) with rings as lists of BMVerts."""
    pts = [p for p, _ in samples]
    n = len(pts)
    T = []
    for i in range(n):
        a = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
        T.append(a.normalized())
    N = [None] * n
    ref = Vector((1, 0, 0)) if abs(T[anchor].x) < 0.9 else Vector((0, 0, 1))
    N[anchor] = (ref - T[anchor] * ref.dot(T[anchor])).normalized()
    for i in range(anchor + 1, n):
        N[i] = (T[i - 1].rotation_difference(T[i]) @ N[i - 1]).normalized()
    for i in range(anchor - 1, -1, -1):
        N[i] = (T[i + 1].rotation_difference(T[i]) @ N[i + 1]).normalized()
    arcs = [0.0] * n
    for i in range(anchor + 1, n):
        arcs[i] = arcs[i - 1] + (pts[i] - pts[i - 1]).length
    for i in range(anchor - 1, -1, -1):
        arcs[i] = arcs[i + 1] - (pts[i + 1] - pts[i]).length
    ph = random.Random(seed).uniform(0, 6.28)
    rings = []
    for i in range(n):
        rng = random.Random(seed * 100003 + (i - anchor) * 131)
        B = T[i].cross(N[i])
        r = samples[i][1] * (1 + bulge * math.sin(arcs[i] * 0.35 + ph))
        tw = twist * arcs[i]
        ring = []
        for k in range(sides):
            a = 2 * math.pi * k / sides + tw
            jr = 1 + rng.uniform(-noise, noise)
            q = pts[i] + (N[i] * math.cos(a) * sx + B * math.sin(a) * sy) * r * jr
            if warp is not None:
                q = warp(q, pts[i])
            if top is not None:
                ty = top(q)
                if ty is not None and ty < q.y < ty + 6.0:  # window: limbs high above a walk level are not its geometry
                    q.y = ty
            if floor is not None and q.y < floor:
                q.y = floor
            ring.append(bm.verts.new(bl(q)))
        rings.append(ring)
    faces = []
    for i in range(n - 1):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(sides):
            faces.append(bm.faces.new((r0[k], r0[(k + 1) % sides], r1[(k + 1) % sides], r1[k])))
    for end, ring, p, t in ((0, rings[0], pts[0], -T[0]), (1, rings[-1], pts[-1], T[-1])):
        if caps[end]:
            c = bm.verts.new(bl(p + t * samples[-1 if end else 0][1] * 0.45))
            faces += [bm.faces.new((ring[k], ring[(k + 1) % sides], c)) for k in range(sides)]
    for f in faces:
        f.material_index = mat
    return faces, rings


def seg_top(segs, margin=0.6):
    """Walkable-top lookup from collision slabs [(a(x,y,z), b(x,y,z), width), ...] given as their TOP-centre lines
    (lobby studs). Returns top(p) for root_tube: the slab top height under p, or None when p is outside every slab."""
    segs = [(Vector(a), Vector(b), w) for a, b, w in segs]

    def top(p):
        best = None
        for a, b, w in segs:
            ab = Vector((b.x - a.x, 0, b.z - a.z))
            L2 = ab.length_squared
            ap = Vector((p.x - a.x, 0, p.z - a.z))
            t = ap.dot(ab) / L2 if L2 else 0
            if t < -0.02 or t > 1.02:
                continue
            t = min(max(t, 0), 1)
            lat = (ap - ab * t).length
            if lat > w / 2 + margin:
                continue
            y = a.y + (b.y - a.y) * t
            best = y if best is None else max(best, y)
        return best
    return top


# ---------------------------------------------------------------- dressing
def leaf(bm, base, d, length=3.0, width=1.5, thick=0.6, up=(0, 1, 0), mat=M_LEAF, droop=0.35):
    """Broad faceted peel-shaped leaf (closed, chunky): diamond outline, raised midrib, tip drooping. Lobby studs."""
    d = Vector(d).normalized()
    u = Vector(up)
    u = (u - d * u.dot(d)).normalized()
    sdir = d.cross(u).normalized()
    b = Vector(base)
    tip = b + d * length - u * droop * length * 0.5
    m1 = b + d * length * 0.45 + u * thick * 0.6
    l, r = b + d * length * 0.4 + sdir * width / 2, b + d * length * 0.4 - sdir * width / 2
    under = b + d * length * 0.45 - u * thick * 0.4
    V = [bm.verts.new(bl(q)) for q in (b, l, tip, r, m1, under)]
    bb, ll, tt, rr, mm, uu = V
    fs = [(bb, ll, mm), (ll, tt, mm), (tt, rr, mm), (rr, bb, mm), (ll, bb, uu), (tt, ll, uu), (rr, tt, uu), (bb, rr, uu)]
    out = [bm.faces.new(f) for f in fs]
    for f in out:
        f.material_index = mat
    return out


def blossom(bm, c, n=(0, 1, 0), r=1.0, mat=M_BLOSSOM, seed=0):
    """Five-petal blossom (closed star prism, raised centre). Lobby studs."""
    rng = random.Random(seed)
    n = Vector(n).normalized()
    a = Vector((1, 0, 0)) if abs(n.x) < 0.9 else Vector((0, 0, 1))
    e1 = (a - n * a.dot(n)).normalized()
    e2 = n.cross(e1)
    c = Vector(c)
    ph = rng.uniform(0, 1.2)
    rim_t, rim_b = [], []
    for k in range(10):
        ang = ph + k * math.pi / 5
        rad = r if k % 2 == 0 else r * 0.45
        q = c + (e1 * math.cos(ang) + e2 * math.sin(ang)) * rad
        rim_t.append(bm.verts.new(bl(q + n * (0.25 if k % 2 == 0 else 0.15))))
        rim_b.append(bm.verts.new(bl(q - n * 0.3)))
    ct = bm.verts.new(bl(c + n * 0.5))
    cb = bm.verts.new(bl(c - n * 0.35))
    out = []
    for k in range(10):
        k2 = (k + 1) % 10
        out.append(bm.faces.new((rim_t[k], rim_t[k2], ct)))
        out.append(bm.faces.new((rim_b[k2], rim_b[k], cb)))
        out.append(bm.faces.new((rim_t[k], rim_b[k], rim_b[k2], rim_t[k2])))
    for f in out:
        f.material_index = mat
    return out


def vine_on(bm, samples, offset, turns=1.2, r=0.38, start=0.1, end=0.9, phase=0.0, mat=M_LEAF, sides=5,
            leaves=4, flowers=2, seed=0, avoid=None, step=2.2, ref=None, top=None):
    """Vine spiralling round a root (samples from catmull) on its surface (+offset), with leaves and blossoms.
    avoid(p) -> True to skip a leaf/blossom there (e.g. on walkable tops)."""
    rng = random.Random(seed)
    n = len(samples)
    i0, i1 = int(start * (n - 1)), int(end * (n - 1))
    pts, nrms = [], []
    for i in range(i0, i1 + 1):
        p, rr = samples[i]
        t = (i - i0) / max(1, i1 - i0)
        tg = (samples[min(i + 1, n - 1)][0] - samples[max(i - 1, 0)][0]).normalized()
        a = Vector((0, 1, 0)) if abs(tg.y) < 0.9 else Vector((1, 0, 0))
        if ref is not None:  # angle measured from ref(p) (e.g. outward), so the vine keeps to a chosen face
            a = Vector(ref(p)).normalized()
        e1 = (a - tg * a.dot(tg)).normalized()
        e2 = tg.cross(e1)
        ang = phase + t * turns * 2 * math.pi
        nv = e1 * math.cos(ang) + e2 * math.sin(ang)
        pts.append(p + nv * (rr + offset))
        nrms.append(nv)
    if len(pts) < 3:
        return []
    samp = catmull([(*q, r) for q in pts[::2] + ([pts[-1]] if len(pts) % 2 == 0 else [])], step=step)
    faces, _ = root_tube(bm, samp, sides=sides, noise=0.0, bulge=0.0, twist=0.0, mat=mat, top=top)
    m = len(samp)
    for j in range(leaves):
        k = int((j + 0.5) / leaves * (m - 2)) + 1
        p = samp[k][0]
        if avoid and avoid(p):
            continue
        tg = (samp[k + 1][0] - samp[k - 1][0]).normalized()
        side = tg.cross(Vector((0, 1, 0)))
        side = side.normalized() if side.length > 1e-3 else Vector((1, 0, 0))
        nv = nrms[min(len(nrms) - 1, int(k / max(1, m - 1) * (len(nrms) - 1)))]
        side = tg.cross(nv).normalized()
        dirv = (side * (1 if j % 2 else -1) + nv * 0.45 + Vector((0, 0.2, 0))).normalized()
        faces += leaf(bm, p, dirv, length=rng.uniform(4.0, 5.2), width=rng.uniform(2.5, 3.1), up=nv)
    for j in range(flowers):
        k = int((j + 0.3 + rng.uniform(0, 0.4)) / max(1, flowers) * (m - 2)) + 1
        p = samp[k][0]
        if avoid and avoid(p):
            continue
        nv = nrms[min(len(nrms) - 1, int(k / max(1, m - 1) * (len(nrms) - 1)))]
        faces += blossom(bm, p + nv * 0.4, n=nv + Vector((0, 0.5, 0)),
                         r=rng.uniform(0.85, 1.15), seed=seed * 7 + j)
    if top is not None:  # leaves / blossoms never rise through a walking surface
        for v in {v for f in faces for v in f.verts}:
            q = lv(v.co)
            t = top(q)
            if t is not None and t - 0.05 < q.y < t + 6.0:
                v.co.z = C.s(t - 0.05)
    return faces


def clip_keep(bm, y, keep_above):
    """Cut bm at lobby height y and delete one side; the cut hole is filled flat (closed shell)."""
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, C.s(y)), plane_no=(0, 0, 1),
                           clear_inner=keep_above, clear_outer=not keep_above)
    edges = [e for e in bm.edges if e.is_boundary]
    if edges:
        res = bmesh.ops.holes_fill(bm, edges=edges, sides=0)
        bmesh.ops.triangulate(bm, faces=res["faces"])
    return bm


def paint_family(ob, mats_hex, faces, **kw):
    lit, mid, shade = mats_hex
    try:
        C.paint(ob, lit, mid, shade, faces=faces, **kw)
    except AssertionError:
        pass  # family not present in this mesh


def braid_strand(bm, S, i, sides=10, step=1.5, floor=0.0, mat=M_BARK):
    """Build strand i of strands-module S (toe -> limb tip) as one faceted tube anchored at the seam.
    Returns (samples, seam_sample_index)."""
    ctrl, seam = S.strand_ctrl(i, curl_tail)
    samples, idx = catmull(ctrl, step, marks=True)
    root_tube(bm, samples, sides=sides, noise=0.045, bulge=0.05, twist=0.045, seed=11 + 7 * i, top=S.walk_top, floor=floor,
              mat=mat, anchor=idx[seam], sy=0.92, warp=S.leg_warp)
    return samples, idx[seam]


def knot(bm, samples, at, around=0.0, size=1.4, mat=M_BARK, seed=0, top=None):
    """Knot: a short stubby, flared burl on a root's surface at sample index `at`, angle `around` (rad)."""
    p, r = samples[at]
    tg = (samples[min(at + 1, len(samples) - 1)][0] - samples[max(at - 1, 0)][0]).normalized()
    a = Vector((0, 1, 0)) if abs(tg.y) < 0.9 else Vector((1, 0, 0))
    e1 = (a - tg * a.dot(tg)).normalized()
    e2 = tg.cross(e1)
    nrm = e1 * math.cos(around) + e2 * math.sin(around)
    base = p + nrm * r * 0.55
    ctrl = [(*(base), size * 1.25), (*(base + nrm * (r * 0.45 + size * 0.5)), size * 1.05),
            (*(base + nrm * (r * 0.45 + size * 1.1) + tg * size * 0.3), size * 0.7)]
    root_tube(bm, catmull(ctrl, step=10), sides=7, noise=0.12, bulge=0.0, twist=0.2, seed=seed, mat=mat, top=top)


def tri_report(bm, label):
    print(f"[tris] {label}: {sum(len(f.verts) - 2 for f in bm.faces)}")


def oriented_box(bm, c, size, fwd, bevel=0.3, wonk=0.03, seed=0, mat=0, cuts=0, segments=1):
    """Chamfered chunky box (lobby studs): centre c, size (width, height, depth) with depth along horizontal `fwd`."""
    import bpy
    w, h, d = size
    tmp = bmesh.new()
    C.chunky_box(tmp, (w, d, h), bevel, center=(0, 0, 0), wonk=wonk, seed=seed, segments=segments, cuts=cuts, mat=mat)
    f = Vector((fwd[0], 0, fwd[2])).normalized()
    fb = Vector((f.x, -f.z, 0))                    # forward in Blender XY
    ang = math.atan2(fb.y, fb.x) - math.pi / 2     # rotate local +Y onto fb
    ca, sa = math.cos(ang), math.sin(ang)
    off = bl(c)
    for v in tmp.verts:
        x, y, z = v.co
        v.co = Vector((x * ca - y * sa, x * sa + y * ca, z)) + off
    me = bpy.data.meshes.new("_ob")
    tmp.to_mesh(me)
    tmp.free()
    n0 = len(bm.faces)
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)
    bm.faces.ensure_lookup_table()
    return bm.faces[n0:]


def slab_poly(bm, pts, y0, y1, chamfer=0.35, mat=0, rings=()):
    """Closed prism from a convex outline [(x, z), ...] (lobby studs, any winding): bottom y0, top y1, top edge chamfered
    (top face inset by `chamfer`, dropped by `chamfer`). rings: extra horizontal cut heights for the paint gradient."""
    cx = sum(p[0] for p in pts) / len(pts)
    cz = sum(p[1] for p in pts) / len(pts)
    if sum((pts[i][0] - cx) * (pts[i - 1][1] - cz) - (pts[i][1] - cz) * (pts[i - 1][0] - cx) for i in range(len(pts))) < 0:
        pts = pts[::-1]

    def inset(d):
        out = []
        for x, z in pts:
            dx, dz = x - cx, z - cz
            L = math.hypot(dx, dz) or 1
            out.append((x - dx / L * d, z - dz / L * d))
        return out
    levels = [(pts, y0)] + [(pts, y) for y in sorted(rings) if y0 < y < y1 - chamfer] + [(pts, y1 - chamfer), (inset(chamfer), y1)]
    loops = [[bm.verts.new(bl((x, y, z))) for x, z in outl] for outl, y in levels]
    n = len(pts)
    fs = [bm.faces.new(loops[0]), bm.faces.new(loops[-1][::-1])]
    for a, b in zip(loops, loops[1:]):
        fs += [bm.faces.new((a[k], b[k], b[(k + 1) % n], a[(k + 1) % n])) for k in range(n)]
    for f in fs:
        f.material_index = mat
    bmesh.ops.triangulate(bm, faces=[fs[0], fs[1]])
    return fs


def rough_rect(x0, x1, z0, z1, cut=1.0, jit=0.25, seed=0):
    """Octagon inscribed in a rectangle (corners cut by `cut`, vertices jittered inward by up to `jit`)."""
    rng = random.Random(seed)
    j = lambda: rng.uniform(0, jit)
    return [(x0 + cut, z0 + j()), (x1 - cut, z0 + j()), (x1 - j(), z0 + cut), (x1 - j(), z1 - cut),
            (x1 - cut, z1 - j()), (x0 + cut, z1 - j()), (x0 + j(), z1 - cut), (x0 + j(), z0 + cut)]


def lathe_y(bm, prof, seg=16, seed=0, noise=0.04, mat=M_BARK, centre=(0.0, 0.0)):
    """Faceted solid of revolution about the lobby Y axis: prof [(radius, y), ...] top -> bottom (r 0 = pole)."""
    rng = random.Random(seed)
    rings = []
    for i, (r, y) in enumerate(prof):
        if r < 1e-6:
            rings.append([bm.verts.new(bl((centre[0], y, centre[1])))] * seg)
            continue
        ph = (i % 2) * math.pi / seg
        rings.append([bm.verts.new(bl((centre[0] + r * (1 + rng.uniform(-noise, noise)) * math.cos(2 * math.pi * k / seg + ph), y,
                                        centre[1] + r * (1 + rng.uniform(-noise, noise)) * math.sin(2 * math.pi * k / seg + ph))))
                      for k in range(seg)])
    faces = []
    for A, B in zip(rings, rings[1:]):
        for k in range(seg):
            vs = list(dict.fromkeys((A[k], A[(k + 1) % seg], B[(k + 1) % seg], B[k])))
            if len(vs) >= 3:
                faces.append(bm.faces.new(vs))
    if len(set(rings[0])) > 1:
        faces.append(bm.faces.new(rings[0][::-1]))
    for f in faces:
        f.material_index = mat
    return faces


# ---------------------------------------------------------------- revamp-3 helpers: UV layers, band tint, box UVs
def layers(bm):
    """UV layer, 'band' float vertex layer and 'uvok' int face layer (faces whose UVs are already set)."""
    uv = bm.loops.layers.uv.verify()
    band = bm.verts.layers.float.get("band") or bm.verts.layers.float.new("band")
    bm.verts.layers.float.get("groove") or bm.verts.layers.float.new("groove")   # rope-groove depth 0..1 (braid)
    ok = bm.faces.layers.int.get("uvok") or bm.faces.layers.int.new("uvok")
    return uv, band, ok


def mark_uv(faces, ok):
    for f in faces:
        f[ok] = 1


def box_uv_rest(bm, studs=8.0):
    """Box-project (1 UV unit per `studs`) every face whose 'uvok' flag is unset."""
    uv, _, ok = layers(bm)
    for f in bm.faces:
        if f[ok]:
            continue
        n = f.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        for lp in f.loops:
            q = lp.vert.co / C.STUD
            u, v = ((q.y, q.z), (q.x, q.z), (q.x, q.y))[ax]
            lp[uv].uv = (u / studs, v / studs)


def tint_corners(ob, fn):
    """Post-paint colour tweak: fn(world_pos_studs(lobby), vertex_index, rgb Vector) -> rgb Vector or None."""
    me = ob.data
    attr = me.color_attributes.get(C.VC_ATTR)
    mw = ob.matrix_world
    pos = [lv(mw @ v.co) for v in me.vertices]
    for li, lp in enumerate(me.loops):
        c = Vector(attr.data[li].color[:3])
        r = fn(pos[lp.vertex_index], lp.vertex_index, c)
        if r is not None:
            attr.data[li].color = (*r, 1.0)
    me.update()


GROOVE = "#5A3A5E"   # deep mauve-brown in the rope grooves between root strands


def groove_paint(ob, amount=0.7, lift=0.12):
    """Rope strands read at 30+ studs: darken each vertex toward GROOVE by its 'groove' depth (0..1, l2_hra_braid) and
    lift the rib tops a little. Drops the attribute."""
    g = ob.data.attributes.get("groove")
    if g is None:
        return
    gv = [d.value for d in g.data]
    dark = Vector(C._srgb(GROOVE))

    def fn(q, vi, c):
        k = gv[vi]
        if k <= 0.0:
            return None
        return c.lerp(dark, amount * k ** 1.5) * (1 + lift * (1 - k) * (k > 0.02))
    tint_corners(ob, fn)
    ob.data.attributes.remove(ob.data.attributes["groove"])


def hexv(h):
    return C._srgb(h)


def leaf2(bm, base, d, n, length=4.5, width=2.4, thick=0.5, mat=M_LEAF, curl=0.35):
    """Broad pointed-oval leaf (L2_Tree_A style): folded along a raised midrib, tip curling down. d = direction,
    n = leaf normal (up side). Closed shell, ~22 tris. Lobby studs."""
    d = Vector(d).normalized()
    n = Vector(n)
    n = (n - d * n.dot(d)).normalized()
    sd = d.cross(n).normalized()
    b = Vector(base)
    prof = [(0.18, 0.55), (0.45, 1.0), (0.72, 0.8)]          # (fraction along, half-width fraction)
    tip = b + d * length - n * curl * length * 0.45
    mid = [b + d * length * f + n * (0.35 * thick + 0.25 * length * f * (1 - f)) - n * curl * length * f * f * 0.45
           for f, _ in prof]
    L = [b + d * length * f + sd * width / 2 * w - n * (0.15 * length * f * (1 - f) + curl * length * f * f * 0.45)
         for f, w in prof]
    R = [b + d * length * f - sd * width / 2 * w - n * (0.15 * length * f * (1 - f) + curl * length * f * f * 0.45)
         for f, w in prof]
    under = [m - n * thick for m in mid]
    V = lambda q: bm.verts.new(bl(q))
    vb, vt = V(b), V(tip)
    vm, vl, vr, vu = [V(q) for q in mid], [V(q) for q in L], [V(q) for q in R], [V(q) for q in under]
    fs = []
    chain_m = [vb] + vm + [vt]
    chain_l = [vb] + vl + [vt]
    chain_r = [vb] + vr + [vt]
    chain_u = [vb] + vu + [vt]
    for i in range(len(chain_m) - 1):
        for A, B in ((chain_m, chain_l), (chain_r, chain_m), (chain_l, chain_u), (chain_u, chain_r)):
            vs = list(dict.fromkeys((A[i], B[i], B[i + 1], A[i + 1])))
            if len(vs) >= 3:
                fs.append(bm.faces.new(vs))
    for f in fs:
        f.material_index = mat
    return fs


def rosette(bm, c, n, size=1.0, seed=0, flowers=2):
    """Leaf rosette with blossoms sitting on a surface at c with outward normal n (lobby studs)."""
    rng = random.Random(seed)
    n = Vector(n).normalized()
    a = Vector((0, 1, 0)) if abs(n.y) < 0.9 else Vector((1, 0, 0))
    e1 = (a - n * a.dot(n)).normalized()
    e2 = n.cross(e1)
    fs = []
    k = 5
    for i in range(k):
        ang = 2 * math.pi * i / k + rng.uniform(-0.25, 0.25)
        d = (e1 * math.cos(ang) + e2 * math.sin(ang)) * 0.85 + n * 0.45
        fs += leaf2(bm, Vector(c) - n * 0.3, d, n, length=rng.uniform(3.8, 4.8) * size, width=2.5 * size,
                    curl=0.3)
    for j in range(flowers):
        off = (e1 * rng.uniform(-1, 1) + e2 * rng.uniform(-1, 1)) * 1.1 * size
        fs += blossom(bm, Vector(c) + n * 0.7 + off, n=n, r=rng.uniform(1.3, 1.7) * size, seed=seed * 5 + j)
    return fs

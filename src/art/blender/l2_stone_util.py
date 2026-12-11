"""Stone-family helpers (agent B2) on top of common.py: bevelled lofted blocks with per-block tint tags, crescent horns,
lantern pods, symmetric Voronoi flagstones. Everything is in studs (Blender X right, -Y front, Z up)."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector
import common as C

S = C.s
TAG = "blk"

# style.md §4 (lit, mid, shade)
HONEY = ("#E0BC8C", "#C99A72", "#9A7474")
STUCCO = ("#F9E4CC", "#EBC4B0", "#B893B4")
PEEL = ("#FFEFCF", "#F6CFA4", "#C9A2C0")
TIMBER = ("#A8683F", "#864F36", "#5B3640")
ROCK = ("#C99AA0", "#A47AA6", "#74588E")
MOSS = ("#B9D65A", "#7DB85A", "#3F8A66")
POD = ("#FFE2B8", "#FFE2B8", "#FFC79A")
SKYWATER = ("#F2FFFA", "#7FF0E0", "#2FB7C4")
CANVAS = ("#FFF4E0", "#F1DCC0", "#BDA9BE")

_tag = [0]


def _tag_layer(bm):
    return bm.faces.layers.int.get(TAG) or bm.faces.layers.int.new(TAG)


def new_tag():
    _tag[0] += 1
    return _tag[0]


def stamp(bm, faces, mat, tag=True):
    """Material index + a fresh tint tag (tag=True), a given tag (int) or none (False) on faces."""
    lay = _tag_layer(bm)
    t = new_tag() if tag is True else (tag or 0)
    for f in faces:
        f.material_index = mat
        f[lay] = t
    return faces


def merge(bm, sub, mat=0, tag=True):
    """Stamp every face of `sub` (material + tint tag) and append it to bm. Building in a scratch bmesh keeps face
    bookkeeping safe across destructive ops (bevel)."""
    _tag_layer(sub)   # adding a layer reallocates elements: do it before taking face references
    stamp(sub, sub.faces[:], mat, tag)
    _tag_layer(bm)
    me = bpy.data.meshes.new("_merge")
    sub.to_mesh(me)
    sub.free()
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)


def loft(bm, rings, bevel=0.3, mat=0, tag=True, seg=1, sharp=28, caps=True, chips=0, rng=None, chip=(0.35, 0.6)):
    """Closed shell through cross-section rings (lists of k points in studs, same winding), end caps, then a chamfer of
    `bevel` studs on every edge sharper than `sharp` degrees. chips > 0 knocks that many upper corners off (a flat
    facet `chip` studs deep, needs rng). Appended to bm."""
    sub = bmesh.new()
    R = [[sub.verts.new(Vector(p) * C.STUD) for p in ring] for ring in rings]
    k = len(rings[0])
    if caps:
        sub.faces.new(R[0][::-1])
        sub.faces.new(R[-1])
    for i in range(len(R) - 1):
        for j in range(k):
            sub.faces.new((R[i][j], R[i][(j + 1) % k], R[i + 1][(j + 1) % k], R[i + 1][j]))
    bmesh.ops.recalc_face_normals(sub, faces=sub.faces[:])
    if bevel:
        edges = [e for e in sub.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(sharp)]
        if edges:
            bmesh.ops.bevel(sub, geom=edges, offset=S(bevel), offset_type="OFFSET", segments=seg, profile=0.5,
                            affect="EDGES", clamp_overlap=True)
    if chips:
        chip_corners(sub, chips, rng, *chip)
    merge(bm, sub, mat, tag)


def chip_corners(sub, n, rng, d0=0.35, d1=0.6):
    """Cut n of the upper corners of a convex block with a plane `d` studs in from the corner, closing the hole."""
    cen = sum((v.co for v in sub.verts), Vector()) / len(sub.verts)
    dirs = [Vector((x, y, 1)).normalized() for x in (-1, 1) for y in (-1, 1)]
    for d in rng.sample(dirs, min(n, 4)):
        tip = max(sub.verts, key=lambda v: (v.co - cen).dot(d)).co.copy()
        co = tip - d * S(rng.uniform(d0, d1))
        geom = sub.verts[:] + sub.edges[:] + sub.faces[:]
        bmesh.ops.bisect_plane(sub, geom=geom, plane_co=co, plane_no=d, clear_outer=True)
        bnd = [e for e in sub.edges if e.is_boundary]
        if bnd:
            bmesh.ops.holes_fill(sub, edges=bnd, sides=0)
    bmesh.ops.recalc_face_normals(sub, faces=sub.faces[:])


def block(bm, bot, top, **kw):
    """Hexahedron from 4 bottom + 4 top corners (studs, same winding)."""
    return loft(bm, [bot, top], **kw)


def box(bm, x0, x1, y0, y1, z0, z1, wonk=0.0, rng=None, **kw):
    """Axis box (studs) with optional corner wonk (studs) that only moves corners in X/Y on the top ring."""
    j = (lambda: rng.uniform(-wonk, wonk)) if (wonk and rng) else (lambda: 0.0)
    bot = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)]
    top = [(x0 + j(), y0 + j(), z1), (x1 + j(), y0 + j(), z1), (x1 + j(), y1 + j(), z1), (x0 + j(), y1 + j(), z1)]
    return block(bm, bot, top, rng=rng, **kw)


def prism_xz(bm, poly, y0, y1, **kw):
    """Outline [(x, z)] (convex, CCW seen from -Y) extruded along Y from y0 (front) to y1 (back)."""
    return loft(bm, [[(x, y0, z) for x, z in poly], [(x, y1, z) for x, z in poly]], **kw)


def prism_xy(bm, poly, z0, z1, **kw):
    """Outline [(x, y)] (convex) extruded along Z from z0 to z1."""
    return loft(bm, [[(x, y, z0) for x, y in poly], [(x, y, z1) for x, y in poly]], **kw)


def annular(bm, r0, r1, a0, a1, z0, z1, n=2, cx=0.0, cy=0.0, **kw):
    """Ring-sector block in plan (radii r0<r1, angles a0<a1 in degrees, n arc segments), extruded z0..z1."""
    rings = []
    for i in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * i / n)
        c, s_ = math.cos(a), math.sin(a)
        rings.append([(cx + r0 * c, cy + r0 * s_, z0), (cx + r1 * c, cy + r1 * s_, z0),
                      (cx + r1 * c, cy + r1 * s_, z1), (cx + r0 * c, cy + r0 * s_, z1)])
    return loft(bm, rings, **kw)


def revolve_block(bm, prof, a0, a1, n=1, cx=0.0, cy=0.0, **kw):
    """Block swept round Z: cross-section prof [(r, z)] (closed outline, bevels built in), angles a0..a1 deg, n segments."""
    rings = []
    for i in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * i / n)
        c, s_ = math.cos(a), math.sin(a)
        rings.append([(cx + r * c, cy + r * s_, z) for r, z in prof])
    kw.setdefault("bevel", 0.0)
    return loft(bm, rings, **kw)


def curl_path(start, d, u, radius, turns, tighten=0.55, n=14, lead=0.0, sag=0.0, lead_n=1):
    """Peel-curl centreline (studs): optional straight lead along d, then a tightening spiral bending from d toward u."""
    d, u = Vector(d).normalized(), Vector(u)
    u = (u - d * u.dot(d)).normalized()
    p = Vector(start)
    pts = [p.copy()]
    if lead:   # straight lead, optionally bowed by `sag` studs toward -u (a swooping eave)
        for i in range(1, lead_n + 1):
            t = i / lead_n
            pts.append(p + d * lead * t - u * sag * 4 * t * (1 - t))
        p = p + d * lead
    total = turns * 2 * math.pi
    for i in range(n):
        th = (i + 0.5) / n * total
        R = radius * (1 - tighten * (i + 0.5) / n)
        p = p + (d * math.cos(th) + u * math.sin(th)) * R * total / n
        pts.append(p.copy())
    return pts


def horn(bm, start, d, u, radius, turns=0.8, r0=1.0, r1=0.25, sx=1.0, sy=0.75, sides=6, n=14, lead=0.0,
         tighten=0.55, mat=0, tag=True, swell=0.0, pw=0.8, sag=0.0, lead_n=1):
    """Thick tapering crescent horn / peel curl. sx scales the section in the bend plane, sy across it.
    swell > 0 fattens the first third (crescent belly)."""
    pts = curl_path(start, d, u, radius, turns, tighten, n, lead, sag, lead_n)
    m = len(pts) - 1
    radii = []
    for i in range(m + 1):
        t = i / m
        r = r0 + (r1 - r0) * t ** pw
        r *= 1 + swell * math.sin(min(t / 0.6, 1.0) * math.pi)
        radii.append(S(r))
    sub = bmesh.new()
    C.sweep(sub, [p * C.STUD for p in pts], radii, sides=sides, sx=sx, sy=sy)
    merge(bm, sub, mat, tag)
    return pts


def pod_shell(bm, c, r=1.0, h=2.4, seg=8, mat=0, tag=True):
    """Ribbed lantern-pod body (the glowing part), centre c (studs)."""
    prof = [(0, -0.5), (0.45, -0.44), (0.82, -0.22), (0.92, 0.05), (0.78, 0.3), (0.42, 0.47), (0, 0.5)]
    rib = lambda p, k, i: p if k % 2 == 0 or i in (0, len(prof) - 1) else Vector((p.x * 0.86, p.y * 0.86, p.z))
    sub = bmesh.new()
    C.lathe(sub, [(S(a * r), S(b * h)) for a, b in prof], seg, warp=lambda p, k, i: rib(p, k, i) + Vector(c) * C.STUD,
            phase=math.pi / seg)
    merge(bm, sub, mat, tag)


def pod_caps(bm, c, r=1.0, h=2.4, seg=8, mat=0, hang=0.8):
    """Timber/stone cap + bottom finial for a pod at c; hang = stem length above the cap."""
    sub, bm0 = bmesh.new(), bm
    bm = sub
    x, y, z = c
    top, bot = z + 0.5 * h, z - 0.5 * h
    C.lathe(bm, [(S(a), S(b)) for a, b in [(0, top - 0.25), (0.66 * r, top - 0.22), (0.62 * r, top + 0.1),
                                             (0.22, top + 0.3 + hang), (0, top + 0.35 + hang)]],
            seg, warp=lambda p, k, i: p + Vector((S(x), S(y), 0)))
    C.lathe(bm, [(S(a), S(b)) for a, b in [(0, bot + 0.2), (0.48 * r, bot + 0.12), (0.16, bot - 0.45), (0, bot - 0.5)]],
            seg, warp=lambda p, k, i: p + Vector((S(x), S(y), 0)))
    merge(bm0, sub, mat, True)


def bronze_lantern(bm, glow, top, r=1.0, h=2.3, seg=8, mat=0, links=0, ribs=4, link_r=0.42):
    """S14 lantern: `links` bronze chain links hanging from `top` (studs), a flared bronze bell cap, the ribbed pod
    glass (into `glow`), bronze cage ribs over the glass and a bronze drop finial underneath. Returns the pod centre."""
    x, y, z = top
    for k in range(links):     # alternating link planes; each link overlaps the next
        sub = bmesh.new()
        C.torus(sub, S(link_r), S(0.15), seg=8, sides=4)
        bmesh.ops.scale(sub, vec=(1, 1, 1.35), verts=sub.verts[:])
        bmesh.ops.transform(sub, matrix=C.trs((S(x), S(y), S(z - link_r * 1.2 - k * link_r * 1.9)),
                                               rot=(0, 0, math.pi / 2 * k)), verts=sub.verts[:])
        merge(bm, sub, mat, True)
    zc = z - links * link_r * 1.9 - 0.15                       # cap top
    off = lambda p, k, i: p + Vector((S(x), S(y), 0))
    sub = bmesh.new()
    C.lathe(sub, [(S(a), S(b)) for a, b in [(0, zc + 0.35), (0.22, zc + 0.33), (0.3, zc + 0.12), (0.62 * r, zc - 0.1),
                                             (1.02 * r, zc - 0.48), (1.1 * r, zc - 0.66), (0.9 * r, zc - 0.7), (0, zc - 0.62)]],
            seg, warp=off, phase=math.pi / seg)
    merge(bm, sub, mat, True)
    pc = zc - 0.55 - 0.5 * h                                   # pod centre: glass tucked into the cap
    pod_shell(glow, (x, y, pc), r, h, seg=seg, tag=False)
    bot = pc - 0.5 * h
    sub = bmesh.new()
    C.lathe(sub, [(S(a), S(b)) for a, b in [(0, bot + 0.3), (0.55 * r, bot + 0.22), (0.6 * r, bot - 0.02), (0.3, bot - 0.25),
                                             (0.2, bot - 0.55), (0.3, bot - 0.75), (0, bot - 0.85)]], seg, warp=off, phase=math.pi / seg)
    merge(bm, sub, mat, True)
    prof = [(.45, -.44), (.82, -.22), (.92, .05), (.78, .3), (.42, .47)]
    for k in range(ribs):
        a = 2 * math.pi * k / ribs
        pts = [Vector((x + 1.05 * r * u * math.cos(a), y + 1.05 * r * u * math.sin(a), pc + v * h)) * C.STUD for u, v in prof]
        sub = bmesh.new()
        C.sweep(sub, pts, [S(0.13)] * len(pts), sides=4)
        merge(bm, sub, mat, True)
    return pc


HOOKS = []    # [(name, (x, y, z) Blender studs, target pod scale)] filled by lantern_hook, saved by record_hooks
HOOKS_JSON = os.path.join(C.ROOT, "docs", "art-revamp2", "lantern-hooks.json")


def lantern_hook(bm, top, name, scale, mat=0, tags=1, link_r=0.3, links=0):
    """Empty hook where a baked lantern used to hang (living-world.md: the lantern is now its own swinging
    L2_HangingPod): one small bronze ring hanging from `top` (studs), or with links > 0 the lantern's own fixed chain
    links (bronze_lantern's, link_r) so the pod hangs clear of a keystone slot. The last ring lies in the YZ plane (the
    pod's top ring is XZ: they interlock). Records the pod's top pivot (the last ring's bottom) in HOOKS. `tags` = how
    many tint tags the removed lantern used, so later blocks keep their per-block tint draws."""
    x, y, z = top
    n, tube = (links, 0.15) if links else (1, 0.11)
    sub = bmesh.new()
    for k in range(n):
        ring = bmesh.new()
        C.torus(ring, S(link_r), S(tube), seg=8, sides=4)
        bmesh.ops.scale(ring, vec=(1, 1, 1.35), verts=ring.verts[:])
        zc = z - link_r * 1.2 - k * link_r * 1.9
        bmesh.ops.transform(ring, matrix=C.trs((S(x), S(y), S(zc)), rot=(0, 0, math.pi / 2 * (n - k))),
                            verts=ring.verts[:])
        me = bpy.data.meshes.new("_ring")
        ring.to_mesh(me)
        ring.free()
        sub.from_mesh(me)
        bpy.data.meshes.remove(me)
    lay = _tag_layer(sub)
    fs = sub.faces[:]
    ids = [new_tag() for _ in range(tags)]
    for i, f in enumerate(fs):    # contiguous chunks: one tint draw per removed lantern piece, in build order
        f.material_index = mat
        f[lay] = ids[i * tags // len(fs)]
    me = bpy.data.meshes.new("_merge")
    sub.to_mesh(me)
    sub.free()
    _tag_layer(bm)
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)
    HOOKS.append((name, (x, y, zc - link_r * 1.35), scale))


def record_hooks(asset, hooks, shift=(0.0, 0.0)):
    """Write an asset's hooks to lantern-hooks.json in Roblox local studs relative to the pivot (Blender X, Z, -Y).
    `scale` is the size-matched target; l2_lantern_hooks.py fits it for swing clearance and adds clear_below."""
    import json
    data = {}
    if os.path.exists(HOOKS_JSON):
        with open(HOOKS_JSON) as f:
            data = json.load(f)
    data[asset] = [{"name": n, "pos": [round(p[0] + shift[0], 3), round(p[2], 3), round(-(p[1] + shift[1]), 3)],
                    "scale": s} for n, p, s in hooks]
    with open(HOOKS_JSON, "w") as f:
        json.dump(data, f, indent=2)


def record_fixed(asset):
    """AD ruling: this asset keeps its baked lantern (no swing room): drop its hooks, list it under fixed_glow
    (GlowBreathe, not Sway)."""
    import json
    data = json.load(open(HOOKS_JSON)) if os.path.exists(HOOKS_JSON) else {}
    data.pop(asset, None)
    data["fixed_glow"] = sorted(set(data.get("fixed_glow", [])) | {asset})
    with open(HOOKS_JSON, "w") as f:
        json.dump(data, f, indent=2)


def lathe(bm, prof, seg, mat=0, tag=True, **kw):
    """common.lathe on (r, z) studs into a scratch bmesh, merged with a tag."""
    sub = bmesh.new()
    C.lathe(sub, [(S(r), S(z)) for r, z in prof], seg, **kw)
    merge(bm, sub, mat, tag)


def paint_families(ob, fams, **kw):
    """fams: {mat_index: (lit, mid, shade) or (lit, mid, shade, {paint kwargs})}."""
    for k, spec in fams.items():
        extra = dict(kw)
        if len(spec) == 4:
            extra.update(spec[3])
        if any(p.material_index == k for p in ob.data.polygons):
            C.paint(ob, *spec[:3], faces=lambda p, k=k: p.material_index == k, **extra)


def tint(ob, amt=0.045, seed=1):
    """Per-block value jitter (±amt) on faces sharing a tag; drops the tag attribute afterwards."""
    me = ob.data
    a = me.attributes.get(TAG)
    if a is None:
        return
    col = me.color_attributes[C.VC_ATTR]
    rng = random.Random(seed)
    fac = {}
    for p in me.polygons:
        t = a.data[p.index].value
        if t <= 0:
            continue
        f = fac.setdefault(t, 1 + rng.uniform(-amt, amt))
        for li in p.loop_indices:
            c = col.data[li].color
            col.data[li].color = (min(c[0] * f, 1), min(c[1] * f, 1), min(c[2] * f, 1), 1)
    me.attributes.remove(me.attributes[TAG])


def drop_tags(ob):
    a = ob.data.attributes.get(TAG)
    if a is not None:
        ob.data.attributes.remove(a)


def tris_of(bm):
    return sum(len(f.verts) - 2 for f in bm.faces)


# ---------------------------------------------------------------- symmetric Voronoi flagstones
def clip(poly, n, c):
    """Keep the part of convex poly [(x, y)] where n·p <= c (Sutherland-Hodgman)."""
    out = []
    m = len(poly)
    for i in range(m):
        p, q = poly[i], poly[(i + 1) % m]
        dp, dq = n[0] * p[0] + n[1] * p[1] - c, n[0] * q[0] + n[1] * q[1] - c
        if dp <= 0:
            out.append(p)
        if (dp < 0) != (dq < 0) and dp != dq:
            t = dp / (dp - dq)
            out.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
    return out


def rot(p, deg):
    a = math.radians(deg)
    return (p[0] * math.cos(a) - p[1] * math.sin(a), p[0] * math.sin(a) + p[1] * math.cos(a))


def poisson(rng, inside, dmin, others, tries=4000, jit=None):
    """Dart-throwing Poisson disc samples in a region (inside(p) -> bool), keeping dmin from `others` too."""
    pts = []
    xs = [p for p in others]
    for _ in range(tries):
        p = jit()
        if not inside(p):
            continue
        dm = dmin(p)
        if all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 >= dm * dm for q in xs + pts):
            pts.append(p)
    return pts


def voronoi(seeds, all_seeds, R, rim_step=3.0, reach=30.0):
    """Cells (convex polys) of `seeds` against `all_seeds`, clipped to the disc of radius R (polygonal, rim_step°)."""
    cells = []
    for s_ in seeds:
        poly = [(s_[0] - 60, s_[1] - 60), (s_[0] + 60, s_[1] - 60), (s_[0] + 60, s_[1] + 60), (s_[0] - 60, s_[1] + 60)]
        for o in all_seeds:
            dx, dy = o[0] - s_[0], o[1] - s_[1]
            if (dx == 0 and dy == 0) or dx * dx + dy * dy > reach * reach:
                continue
            mx, my = (o[0] + s_[0]) / 2, (o[1] + s_[1]) / 2
            poly = clip(poly, (dx, dy), dx * mx + dy * my)
            if not poly:
                break
        k = int(360 / rim_step)
        for i in range(k):
            a = math.radians((i + 0.5) * rim_step)
            n = (math.cos(a), math.sin(a))
            poly = clip(poly, n, R * math.cos(math.radians(rim_step / 2)))
            if not poly:
                break
        # merge near-duplicate vertices
        clean = []
        for p in poly:
            if not clean or (p[0] - clean[-1][0]) ** 2 + (p[1] - clean[-1][1]) ** 2 > 0.04:
                clean.append(p)
        while len(clean) > 2 and (clean[0][0] - clean[-1][0]) ** 2 + (clean[0][1] - clean[-1][1]) ** 2 <= 0.04:
            clean.pop()
        if len(clean) >= 3:
            cells.append((s_, clean))
    return cells


def flagstones(bm, cells, groove=0.12, rings=((0.18, -0.06), (0.4, -0.018), (0.65, 0.0)), depth=0.6, mat=0,
               moss_mat=1, moss=0.18, facet=0.035, seed=1, joint_mat=None, round_c=0.0):
    """One continuous paving shell from Voronoi cells: each slab's top (fan, centre +-facet) at Z 0, rounded by chamfer
    `rings` [(inset, z)] down to shared joint vertices at Z -groove; the outer boundary is skirted down to Z -depth and
    closed underneath. A fraction `moss` of the outermost joint strips gets moss_mat. Faces get per-slab tint tags."""
    rng = random.Random(seed)
    lay = _tag_layer(bm)
    grid = {}

    def jv(p):   # joint vertices shared between neighbouring cells (snap within 0.05 stud)
        gx, gy = int(math.floor(p[0] / 0.1)), int(math.floor(p[1] / 0.1))
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for q, v in grid.get((gx + dx, gy + dy), ()):
                    if (q[0] - p[0]) ** 2 + (q[1] - p[1]) ** 2 < 0.0025:
                        return v
        v = bm.verts.new((S(p[0]), S(p[1]), S(-groove)))
        grid.setdefault((gx, gy), []).append((p, v))
        return v

    for s_, poly in cells:
        t = new_tag()
        n = len(poly)
        cx = sum(p[0] for p in poly) / n
        cy = sum(p[1] for p in poly) / n

        def shrink(p, d):
            dx, dy = p[0] - cx, p[1] - cy
            L = math.hypot(dx, dy) or 1.0
            k = max(L - d, L * 0.3) / L
            return (cx + dx * k, cy + dy * k)

        loops = [[jv(p) for p in poly]]
        if not round_c:
            for inset, z in rings:
                loops.append([bm.verts.new((S(q[0]), S(q[1]), S(z))) for q in (shrink(p, inset) for p in poly)])
        cen = bm.verts.new((S(cx), S(cy), S(rng.uniform(-facet, facet))))
        mossy = [rng.random() < moss for _ in range(n)]
        jm = lambda i: moss_mat if mossy[i] else (mat if joint_mat is None else joint_mat)
        if round_c:   # pillowed slabs: every inset ring cuts each corner into two points (S04 / K1 rounded slabs)
            def cut(ring):
                out = []
                for i in range(n):
                    p, a_, b_ = ring[i], ring[i - 1], ring[(i + 1) % n]
                    for q in (a_, b_):
                        L = math.hypot(q[0] - p[0], q[1] - p[1]) or 1.0
                        k = min(round_c / L, 0.4)
                        out.append((p[0] + (q[0] - p[0]) * k, p[1] + (q[1] - p[1]) * k))
                return out        # [a0, b0, a1, b1, ...]: a = toward the previous corner, b = toward the next
            for inset, z in rings:
                loops.append([bm.verts.new((S(q[0]), S(q[1]), S(z))) for q in cut([shrink(p, inset) for p in poly])])
            A, B = loops[0], loops[1]
            for i in range(n):
                j = (i + 1) % n
                for vs in ((A[i], A[j], B[2 * j], B[2 * i + 1]), (A[i], B[2 * i + 1], B[2 * i])):
                    f = bm.faces.new(vs)
                    f.material_index = jm(i)
                    f[lay] = t
            for r in range(1, len(loops) - 1):
                A, B = loops[r], loops[r + 1]
                for k in range(2 * n):
                    f = bm.faces.new((A[k], A[(k + 1) % (2 * n)], B[(k + 1) % (2 * n)], B[k]))
                    f.material_index = mat
                    f[lay] = t
            last = loops[-1]
            for k in range(2 * n):
                f = bm.faces.new((last[k], last[(k + 1) % (2 * n)], cen))
                f.material_index = mat
                f[lay] = t
            continue
        for i in range(n):
            j = (i + 1) % n
            for r in range(len(loops) - 1):
                A, B = loops[r], loops[r + 1]
                f = bm.faces.new((A[i], A[j], B[j], B[i]))
                f.material_index = jm(i) if r == 0 else mat
                f[lay] = t
            f = bm.faces.new((loops[-1][i], loops[-1][j], cen))
            f.material_index = mat
            f[lay] = t
    # orient (all faces should point up)
    for f in bm.faces:
        f.normal_update()
        if f.normal.z < 0:
            f.normal_flip()
    # skirt: boundary edges of the paving surface
    bnd = [e for e in bm.edges if e.is_boundary]
    t = new_tag()
    ext = bmesh.ops.extrude_edge_only(bm, edges=bnd)
    nv = [v for v in ext["geom"] if isinstance(v, bmesh.types.BMVert)]
    for v in nv:
        v.co.z = S(-depth)
    side = [f for f in ext["geom"] if isinstance(f, bmesh.types.BMFace)]
    for f in side:
        f.material_index = mat
        f[lay] = t
    bedges = [e for e in bm.edges if e.is_boundary]
    fill = bmesh.ops.triangle_fill(bm, use_beauty=True, use_dissolve=False, edges=bedges, normal=(0, 0, -1))
    for f in fill["geom"]:
        if isinstance(f, bmesh.types.BMFace):
            f.material_index = mat
            f[lay] = t
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])


def recenter(x=True, y=True):
    """Shift every BUILT mesh so the asset's bounding box is centred on X/Y = 0 (Z untouched). Call before paint()."""
    vs = [v.co for ob in C.BUILT for v in ob.data.vertices]
    dx = -(min(c.x for c in vs) + max(c.x for c in vs)) / 2 if x else 0.0
    dy = -(min(c.y for c in vs) + max(c.y for c in vs)) / 2 if y else 0.0
    for ob in C.BUILT:
        for v in ob.data.vertices:
            v.co.x += dx
            v.co.y += dy
        ob.data.update()
    return dx / C.STUD, dy / C.STUD

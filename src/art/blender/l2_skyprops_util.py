"""Helpers for the L2 sky + props family (agent D). Builds on common.py (never edits it)."""
import math, random
import bpy, bmesh
from mathutils import Vector
import common as C

STUD = C.STUD


# ---------------------------------------------------------------- sculpted soft forms
def meta_bm(elems, res=1.0, thresh=0.25):
    """Smooth-merged metaball surface -> bmesh (metres). elems: [(loc, visible radius, (sx, sy, sz) stretch)] in studs."""
    mb = bpy.data.metaballs.new("_skyprops_mb")
    mb.resolution = mb.render_resolution = C.s(res)
    mb.threshold = thresh
    for loc, r, sc in elems:
        e = mb.elements.new(type="ELLIPSOID")
        e.co = [C.s(v) for v in loc]
        e.radius = C.s(r) / math.sqrt(1 - (thresh / 2) ** (1 / 3))  # field 2(1-d^2/R^2)^3 = thresh at d = r (0.57R at 0.6, measured)
        e.size_x, e.size_y, e.size_z = sc
    ob = bpy.data.objects.new("_skyprops_mb", mb)
    bpy.context.scene.collection.objects.link(ob)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), depsgraph=dg)
    bpy.data.objects.remove(ob)
    bpy.data.metaballs.remove(mb)
    bm = bmesh.new()
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)
    assert len(bm.faces) > 0, "metaball produced no surface"
    return bm


def ntris(bm):
    return sum(len(f.verts) - 2 for f in bm.faces)


def decimate(bm, target):
    bmesh.ops.triangulate(bm, faces=bm.faces[:])  # the collapse ratio counts faces: make faces == tris
    n = ntris(bm)
    if n > target:
        def dec(ob):
            m = ob.modifiers.new("D", "DECIMATE")
            m.ratio = target / n
            m.use_collapse_triangulate = True
        bm = C._bm_eval(bm, dec)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    return bm


def clip_below(bm, z=0.0):
    """C.clip_below that also works when the cut leaves several separate loops (one cap per loop)."""
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, z), plane_no=(0, 0, 1), clear_inner=True)
    res = bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
    bmesh.ops.triangulate(bm, faces=res["faces"], quad_method="BEAUTY", ngon_method="BEAUTY")
    assert not any(e.is_boundary for e in bm.edges), "clip_below left a hole"
    return bm


def planar_floor(bm, z=0.0, tol=1e-4):
    """Re-fill the flat floor (faces lying on z, facing down) with a clean fan-free triangulation."""
    floor = [f for f in bm.faces if all(abs(v.co.z - z) < tol for v in f.verts)]
    if not floor:
        return bm
    bmesh.ops.dissolve_faces(bm, faces=floor)
    floor = [f for f in bm.faces if all(abs(v.co.z - z) < tol for v in f.verts)]
    bmesh.ops.triangulate(bm, faces=floor, quad_method="BEAUTY", ngon_method="BEAUTY")
    return bm


def append(bm, sub):
    """Copy the faces of bmesh `sub` into bm (separate shell)."""
    me = bpy.data.meshes.new("_app")
    sub.to_mesh(me)
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)


def _box(bm):
    vs = [v.co for v in bm.verts]
    return [min(c[i] for c in vs) for i in range(3)], [max(c[i] for c in vs) for i in range(3)]


def union(bm_a, bm_b, tries=6):
    """Exact boolean union of two closed bmeshes (metres) -> one shell. Consumes both.
    The exact solver occasionally drops a shell on near-coincident input; then the result is smaller than the inputs'
    joint box and we retry with bm_b nudged by a hair."""
    (la, ha), (lb, hb) = _box(bm_a), _box(bm_b)
    want = [max(ha[i], hb[i]) - min(la[i], lb[i]) for i in range(3)]
    for k in range(tries):
        a, b = bm_a.copy(), bm_b.copy()
        for x in (a, b):
            bmesh.ops.recalc_face_normals(x, faces=x.faces[:])
        for v in b.verts:
            v.co += Vector((0.0, 0.0013 * k, 0.0009 * k))
        me = bpy.data.meshes.new("_u")
        b.to_mesh(me)
        b.free()
        t = bpy.data.objects.new("_u", me)
        bpy.context.scene.collection.objects.link(t)

        def mod(ob):
            m = ob.modifiers.new("U", "BOOLEAN")
            m.operation, m.object, m.solver = "UNION", t, "EXACT"
            m.use_hole_tolerant = k % 2 == 1  # odd retries: tolerate a non-manifold input shell
            return [t]
        out = C._bm_eval(a, mod)
        if not out.verts:   # the exact solver can also return nothing: retry like a dropped shell
            out.free()
            continue
        lo, hi = _box(out)
        if all(hi[i] - lo[i] > 0.97 * want[i] for i in range(3)):
            bm_a.free()
            bm_b.free()
            return out
        print(f"union retry {k}: got {[round(hi[i] - lo[i], 2) for i in range(3)]} want {[round(w, 2) for w in want]}")
        out.free()
    raise AssertionError("boolean union failed")


def spiral(start, d, up, R, turns, tighten=0.55, n=18, lead=()):
    """Peel-curl centreline in studs: optional straight lead points, then heads along d and rolls up over itself."""
    d = Vector(d).normalized()
    u = Vector(up)
    u = (u - d * u.dot(d)).normalized()
    pts = [Vector(p) for p in lead] + [Vector(start)]
    p = Vector(start)
    total = turns * 2 * math.pi
    for i in range(n):
        th = (i + 0.5) / n * total
        r = R * (1 - tighten * (i + 0.5) / n)
        p = p + (d * math.cos(th) + u * math.sin(th)) * r * total / n
        pts.append(p.copy())
    return pts


def tube(bm, pts, radii, sides=6, sx=1.0, sy=1.0, mat=0, caps=True, twist=0.0):
    """C.sweep with stud inputs."""
    return C.sweep(bm, [Vector(p) * STUD for p in pts], [C.s(r) for r in radii], sides=sides, sx=sx, sy=sy,
                   mat=mat, caps=caps, twist=twist)


def taper(n, r0, r1, ease=1.0):
    return [r0 + (r1 - r0) * (i / (n - 1)) ** ease for i in range(n)]


def jitter(bm, amount, seed=0, verts=None):
    rng = random.Random(seed)
    for v in (verts if verts is not None else bm.verts):
        v.co += Vector([C.s(rng.uniform(-amount, amount)) for _ in range(3)])


def set_mat(faces, k):
    for f in faces:
        f.material_index = k


# ---------------------------------------------------------------- paint
def _attr(me):
    attr = me.color_attributes.get(C.VC_ATTR)
    if attr is None:
        attr = me.color_attributes.new(C.VC_ATTR, "FLOAT_COLOR", "CORNER")
        for d in attr.data:
            d.color = (1, 1, 1, 1)
    me.color_attributes.active_color = attr
    me.color_attributes.render_color_index = me.color_attributes.find(C.VC_ATTR)
    return attr


def _ramp(cs, cm, cl, t):
    t = min(max(t, 0.0), 1.0)
    return cs.lerp(cm, t * 2) if t < 0.5 else cm.lerp(cl, (t - 0.5) * 2)


def paint_sky(ob, lit, mid, shade, flank=(1.0, -0.35, 0.0), sun=(-0.6, -0.5, 0.6), faces=None,
              k_up=0.55, k_h=0.45, k_sun=0.25, k_flank=0.35, facet=0.03, seed=0):
    """Cloud/sky painter (per face, so the low-poly facets read): top -> `lit`, the `flank` side -> `mid` (blush),
    underside -> `shade` (lavender). t = k_up * (0.5 + 0.5 n.z) + k_h * height + k_sun * n.sun - k_flank * n.flank.
    facet: random +-value jitter per face so neighbouring facets differ slightly."""
    rng = random.Random(seed)
    me = ob.data
    attr = _attr(me)
    polys = [p for p in me.polygons if faces is None or faces(p)]
    assert polys, "paint_sky: no faces"
    zs = [me.vertices[v].co.z for p in polys for v in p.vertices]
    lo, hi = min(zs), max(zs)
    span = max(hi - lo, 1e-6)
    cl, cm, cs = C._srgb(lit), C._srgb(mid), C._srgb(shade)
    sd, fd = Vector(sun).normalized(), Vector(flank).normalized()
    for p in polys:
        n = p.normal
        j = 1.0 + rng.uniform(-facet, facet)
        for li in p.loop_indices:
            z = me.vertices[me.loops[li].vertex_index].co.z
            t = k_up * (0.5 + 0.5 * n.z) + k_h * (z - lo) / span + k_sun * max(0.0, n.dot(sd)) - k_flank * max(0.0, n.dot(fd))
            c = _ramp(cs, cm, cl, t) * j
            attr.data[li].color = (min(c.x, 1), min(c.y, 1), min(c.z, 1), 1.0)
    me.update()


def tint(ob, faces, k, seed=None):
    """Multiply already-painted corners of `faces` (filter) by k (value variation between planks/blocks)."""
    me = ob.data
    attr = me.color_attributes[C.VC_ATTR]
    for p in me.polygons:
        if faces(p):
            kk = k(p) if callable(k) else k
            for li in p.loop_indices:
                c = attr.data[li].color
                attr.data[li].color = (min(c[0] * kk, 1), min(c[1] * kk, 1), min(c[2] * kk, 1), 1.0)
    me.update()


# ---------------------------------------------------------------- material pass (v3) helpers
def paint_cloud(ob, lit, blush, under, sun=(-0.75, -0.55, 0.0), k_up=0.5, k_h=0.6, k_blush=0.55, k_away=0.25,
                faces=None):
    """Smooth cloud painter (per corner, split normals, so smooth shading stays smooth): lavender `under` at the foot
    and on faces turned away from the sun, cream `lit` on top, `blush` mixed onto the sun-facing flank (S08_r1)."""
    me = ob.data
    attr = _attr(me)
    polys = [p for p in me.polygons if faces is None or faces(p)]
    zs = [me.vertices[v].co.z for p in polys for v in p.vertices]
    lo, span = min(zs), max(max(zs) - min(zs), 1e-6)
    cl, cb, cu = C._srgb(lit), C._srgb(blush), C._srgb(under)
    cm = cb
    sd = Vector(sun).normalized()
    cn = me.corner_normals
    for p in polys:
        for li in p.loop_indices:
            n = cn[li].vector.normalized()
            h = (me.vertices[me.loops[li].vertex_index].co.z - lo) / span
            sh = max(0.0, n.dot(sd))
            t = k_up * (0.5 + 0.5 * n.z) + k_h * h - k_away * max(0.0, -n.dot(sd)) - 0.1
            c = _ramp(cu, cm, cl, t)
            c = c.lerp(cb, k_blush * sh * (1 - max(0.0, n.z)) * min(1.0, 0.4 + h))
            attr.data[li].color = (min(c.x, 1), min(c.y, 1), min(c.z, 1), 1.0)
    me.update()


def finish(ob, fams, mats, wear=(), cavity=None, soften=None, seed=1, stain=None):
    """Material-pass finish for a prop mesh: paint families {mat_index: (lit, mid, shade[, kwargs])}, worn edges
    (wear: [(lit hex, faces filter)]), cavity on `cavity` faces, soften `soften` faces, optional foot stain
    (height studs), then tag material_index -> l2_mat material names (`mats`)."""
    import l2_mat as M
    for k, spec in fams.items():
        if any(p.material_index == k for p in ob.data.polygons):
            kw = spec[3] if len(spec) == 4 else {}
            C.paint(ob, *spec[:3], faces=lambda p, k=k: p.material_index == k, **kw)
    for lit, f in wear:
        M.wear(ob, lit, faces=f)
    if cavity:
        M.cavity(ob, faces=cavity)
    if stain:   # height studs, or (height, amount)
        h, amt = stain if isinstance(stain, tuple) else (stain, 0.35)
        M.foot_stain(ob, height=h, amount=amt)
    if soften:
        M.soften(ob, soften)
    M.assign_map(ob, {k: v for k, v in mats.items() if any(p.material_index == k for p in ob.data.polygons)})

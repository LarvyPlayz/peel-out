"""Shared helpers for PEEL OUT hero assets. Run asset scripts with:
    blender -b --factory-startup --python-exit-code 1 -P <asset>.py
Blender is Z-up; the GLB is exported +Y up (Blender -Y "front" becomes glTF/Roblox +Z).
"""
import bpy, bmesh, json, math, os
from mathutils import Vector, Matrix, Euler, Quaternion

STUD = 0.28  # metres per Roblox stud
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
EXPORT_DIR = os.path.join(ROOT, "assets", "export")
PREVIEW_DIR = os.path.join(ROOT, "assets", "preview")
MANIFEST = os.path.join(EXPORT_DIR, "manifest.json")

BUILT = []   # objects that belong to the current asset (only these are exported)
MATS = {}    # material name -> sRGB hex


def s(studs):
    return studs * STUD


# ---------------------------------------------------------------- scene / colour
def reset():
    for coll in (bpy.data.objects, bpy.data.meshes, bpy.data.materials, bpy.data.cameras,
                 bpy.data.lights, bpy.data.worlds):
        for item in list(coll):
            coll.remove(item)
    BUILT.clear()
    MATS.clear()


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hex_to_linear(hexstr):
    h = hexstr.lstrip("#")
    return tuple(srgb_to_linear(int(h[i:i + 2], 16) / 255.0) for i in (0, 2, 4))


def material(name, hexstr, rough=0.55, metal=0.0, spec=0.35):
    assert name not in MATS, f"duplicate material {name}"
    m = bpy.data.materials.new(name)
    if m.node_tree is None:
        m.use_nodes = True
    bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    rgb = hex_to_linear(hexstr)
    bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Specular IOR Level"].default_value = spec
    m.diffuse_color = (*rgb, 1.0)
    MATS[name] = hexstr.upper()
    return m


# ---------------------------------------------------------------- mesh building
def obj_from_bm(name, bm, mats, smooth=True, sharp=None):
    """sharp=deg: smooth shading with edges sharper than `deg` kept hard (auto-smooth; glTF exports the split normals)."""
    for f in bm.faces:
        f.smooth = smooth or sharp is not None
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if sharp is not None:
        me.set_sharp_from_angle(angle=math.radians(sharp))
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    for m in mats:
        me.materials.append(m)
    BUILT.append(ob)
    return ob


def add(bm, kind, matrix=None, mat=0, **kw):
    """bmesh primitive (uvsphere/icosphere/cube/cone) into bm, faces get material index `mat`."""
    res = getattr(bmesh.ops, "create_" + kind)(bm, matrix=matrix or Matrix(), **kw)
    for f in {f for v in res["verts"] for f in v.link_faces}:
        f.material_index = mat
    return res["verts"]


def trs(loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    r = rot if isinstance(rot, Quaternion) else Euler(rot)
    return Matrix.LocRotScale(Vector(loc), r, Vector(scale))


def sweep(bm, pts, radii, sides=8, closed=False, caps=True, sx=1.0, sy=1.0, mat=0, twist=0.0):
    """Tube along pts with per-point radius (parallel-transport frames, no twisting)."""
    pts = [Vector(p) for p in pts]
    n = len(pts)
    T = []
    for i in range(n):
        a = (pts[(i + 1) % n] - pts[i - 1]) if closed else (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)])
        T.append(a.normalized())
    ref = Vector((0, 0, 1)) if abs(T[0].z) < 0.9 else Vector((1, 0, 0))
    N = [(ref - T[0] * ref.dot(T[0])).normalized()]
    for i in range(1, n):
        N.append((T[i - 1].rotation_difference(T[i]) @ N[-1]).normalized())
    rings = []
    for i in range(n):
        B = T[i].cross(N[i])
        ring = []
        for k in range(sides):
            a = 2 * math.pi * k / sides + twist
            ring.append(bm.verts.new(pts[i] + (N[i] * math.cos(a) * sx + B * math.sin(a) * sy) * radii[i]))
        rings.append(ring)
    faces = []
    for i in range(n if closed else n - 1):
        r0, r1 = rings[i], rings[(i + 1) % n]
        for k in range(sides):
            faces.append(bm.faces.new((r0[k], r0[(k + 1) % sides], r1[(k + 1) % sides], r1[k])))
    if caps and not closed:
        for ring, p, t in ((rings[0], pts[0] - T[0] * radii[0] * 0.5, T[0]), (rings[-1], pts[-1] + T[-1] * radii[-1] * 0.5, T[-1])):
            c = bm.verts.new(p)
            for k in range(sides):
                faces.append(bm.faces.new((ring[k], ring[(k + 1) % sides], c)))
    for f in faces:
        f.material_index = mat
    return faces


def torus(bm, R, r, seg=32, sides=10, center=(0, 0, 0), sx=1.0, sy=1.0, mat=0):
    """Ring in the XZ plane (hole along Y). sx scales radial thickness, sy depth along Y."""
    c = Vector(center)
    pts = [c + Vector((R * math.cos(2 * math.pi * i / seg), 0, R * math.sin(2 * math.pi * i / seg))) for i in range(seg)]
    return sweep(bm, pts, [r] * seg, sides, closed=True, sx=sx, sy=sy, mat=mat)


def lathe(bm, prof, seg, mat=0, closed=False, phase=0.0, warp=None):
    """Revolve a (r, z) profile about Z. r=0 points become poles. seg=6 gives a hexagonal prism/cone.
    mat: index, or a list with one index per profile span. warp(p, k, i) -> Vector post-transforms each vertex."""
    rings = []
    for i, (r, z) in enumerate(prof):
        if r < 1e-6:
            p = Vector((0, 0, z))
            rings.append([bm.verts.new(warp(p, 0, i) if warp else p)] * seg)
            continue
        ring = []
        for k in range(seg):
            a = phase + 2 * math.pi * k / seg
            p = Vector((r * math.cos(a), r * math.sin(a), z))
            ring.append(bm.verts.new(warp(p, k, i) if warp else p))
        rings.append(ring)
    faces = []
    for i in range(len(prof) if closed else len(prof) - 1):
        A, B = rings[i], rings[(i + 1) % len(prof)]
        for k in range(seg):
            vs = list(dict.fromkeys((A[k], A[(k + 1) % seg], B[(k + 1) % seg], B[k])))  # poles collapse to tris
            if len(vs) >= 3:
                f = bm.faces.new(vs)
                f.material_index = mat[i] if isinstance(mat, (list, tuple)) else mat
                faces.append(f)
    return faces


def subsurf(ob, levels=1):
    m = ob.modifiers.new("Subsurf", "SUBSURF")
    m.levels = m.render_levels = levels
    return m


def bevel(ob, width, segments=2, angle=30):
    m = ob.modifiers.new("Bevel", "BEVEL")
    m.width = width
    m.segments = segments
    m.limit_method = "ANGLE"
    m.angle_limit = math.radians(angle)
    m.harden_normals = True
    return m


def tris(ob):
    ob.data.calc_loop_triangles()
    return len(ob.data.loop_triangles)


def apply_modifiers():
    dg = bpy.context.evaluated_depsgraph_get()
    for ob in BUILT:
        if not ob.modifiers:
            continue
        me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
        old = ob.data
        ob.modifiers.clear()
        ob.data = me
        bpy.data.meshes.remove(old)
        me.name = ob.name


def bounds():
    pts = [ob.matrix_world @ Vector(c) for ob in BUILT for c in ob.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


# ---------------------------------------------------------------- export / preview
def export_glb(name):
    path = os.path.join(EXPORT_DIR, name + ".glb")
    for ob in bpy.context.scene.objects:
        ob.select_set(ob in BUILT)
    bpy.context.view_layer.objects.active = BUILT[0]
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", use_selection=True, export_yup=True, export_apply=True,
        export_cameras=False, export_lights=False, export_animations=False, export_skins=False,
        export_morph=False, export_extras=False, export_materials="EXPORT",
        export_vertex_color="ACTIVE")  # COLOR_0 from paint(); no-op for meshes without a colour attribute
    assert os.path.getsize(path) > 0
    return path


def render_preview(name, az=35.0, el=22.0, bg="#E9ECF2"):
    scene = bpy.context.scene
    lo, hi = bounds()
    center = (lo + hi) / 2
    radius = (hi - lo).length
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))  # 3/4 from front-right
    cam_d = bpy.data.cameras.new("PreviewCam")
    cam_d.type = "ORTHO"
    cam = bpy.data.objects.new("PreviewCam", cam_d)
    scene.collection.objects.link(cam)
    cam.location = center + d * radius * 2
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    right = (cam.rotation_euler.to_matrix() @ Vector((1, 0, 0)))
    up = (cam.rotation_euler.to_matrix() @ Vector((0, 1, 0)))
    corners = [Vector((x, y, z)) for x in (lo.x, hi.x) for y in (lo.y, hi.y) for z in (lo.z, hi.z)]
    w = max(c.dot(right) for c in corners) - min(c.dot(right) for c in corners)
    h = max(c.dot(up) for c in corners) - min(c.dot(up) for c in corners)
    cam_d.ortho_scale = max(w, h) * 1.12
    cam_d.clip_end = radius * 10
    scene.camera = cam

    sun_d = bpy.data.lights.new("PreviewSun", "SUN")
    sun_d.energy = 1.7
    sun_d.angle = math.radians(8)
    sun = bpy.data.objects.new("PreviewSun", sun_d)
    scene.collection.objects.link(sun)
    sun.rotation_euler = Vector((-0.5, -0.8, 1.0)).normalized().__neg__().to_track_quat("-Z", "Y").to_euler()

    world = bpy.data.worlds.new("PreviewWorld")
    if world.node_tree is None:
        world.use_nodes = True
    bgn = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bgn.inputs["Color"].default_value = (*hex_to_linear(bg), 1.0)
    bgn.inputs["Strength"].default_value = 0.85
    scene.world = world

    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = 32
    scene.render.resolution_x = scene.render.resolution_y = 512
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "Standard"  # keep hex colours honest (AgX/Filmic desaturate)
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = os.path.join(PREVIEW_DIR, name + ".png")
    bpy.ops.render.render(write_still=True)
    for ob in (cam, sun):
        bpy.data.objects.remove(ob)


def write_manifest(name, budget, feature, pivot, extra_previews=()):
    data = {}
    if os.path.exists(MANIFEST):
        with open(MANIFEST) as f:
            data = json.load(f)
    lo, hi = bounds()
    size = hi - lo
    objs = [{"name": ob.name, "triangles": tris(ob), "materials": [m.name for m in ob.data.materials]} for ob in BUILT]
    data[name] = {
        "file": f"assets/export/{name}.glb",
        "preview": f"assets/preview/{name}.png",
        **({"previews_extra": [f"assets/preview/{v}.png" for v in extra_previews]} if extra_previews else {}),
        "objects": objs,
        "materials": [{"name": k, "hex": v} for k, v in MATS.items()],
        "triangles_total": sum(o["triangles"] for o in objs),
        "triangle_budget": budget,
        # Roblox axes (Y up). Blender X->X, Blender Z->Y, Blender Y->Z
        "size_studs": {"x": round(size.x / STUD, 2), "y": round(size.z / STUD, 2), "z": round(size.y / STUD, 2)},
        "pivot": pivot,
        "orientation_feature": feature,
    }
    with open(MANIFEST, "w") as f:
        json.dump(data, f, indent=2, sort_keys=True)
    return data[name]


def run(name, build, budget, feature, pivot, az=35.0, el=22.0, views=(), sheet=None, char=True):
    """Build -> apply modifiers -> budget check -> GLB -> preview PNG(s) -> manifest entry.
    views: extra (suffix, az, el) renders saved as <name><suffix>.png.
    sheet: ((az, el), ...) -> render_sheet() (lantern-hour light + scale dummy) instead of render_preview()."""
    assert abs(srgb_to_linear(0.5) - 0.21404) < 1e-4  # sRGB->linear self-check
    reset()
    build()
    apply_modifiers()
    names = [ob.name for ob in BUILT]
    assert len(set(names)) == len(names) and all(n.startswith(name) or n == "PortalFill" for n in names), names
    total = sum(tris(ob) for ob in BUILT)
    assert total <= budget, f"{name}: {total} tris > budget {budget}"
    vc_materials()
    export_glb(name)
    if sheet:
        extra = render_sheet(name, sheet, char)[1:]
    else:
        render_preview(name, az, el)
        for suffix, vaz, vel in views:
            render_preview(name + suffix, vaz, vel)
        extra = [name + v[0] for v in views]
    entry = write_manifest(name, budget, feature, pivot, extra)
    print(f"[ok] {name}: {total}/{budget} tris, size {entry['size_studs']}, objects {names}")


# ---------------------------------------------------------------- art-revamp helpers (faceted lobes, splits, exact fit)
def _bm_eval(bm, mods):
    """bmesh -> temp object with modifiers `mods(ob)` applied -> new bmesh."""
    me = bpy.data.meshes.new("_tmp")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("_tmp", me)
    bpy.context.scene.collection.objects.link(ob)
    temps = mods(ob) or []
    dg = bpy.context.evaluated_depsgraph_get()
    out = bmesh.new()
    out.from_object(ob, dg)
    for o in [ob, *temps]:
        d = o.data
        bpy.data.objects.remove(o)
        bpy.data.meshes.remove(d)
    return out


def lobes(specs, subdiv=2, jitter=0.08, seed=1, target=None):
    """Boolean union of jittered icosphere lobes [(loc, radius, scale)] -> one closed bmesh shell,
    decimated (collapse) to about `target` triangles for an irregular faceted low-poly read."""
    import random
    rng = random.Random(seed)

    def lobe(loc, r, sc):
        bm = bmesh.new()
        add(bm, "icosphere", trs(loc, scale=sc), subdivisions=subdiv, radius=r)
        for v in bm.verts:
            v.co += Vector([rng.uniform(-1, 1) for _ in range(3)]) * jitter * r
        return bm

    def union(ob):
        temps = []
        for spec in specs[1:]:
            bm = lobe(*spec)
            me = bpy.data.meshes.new("_tmp")
            bm.to_mesh(me)
            bm.free()
            t = bpy.data.objects.new("_tmp", me)
            bpy.context.scene.collection.objects.link(t)
            t.hide_render = True
            m = ob.modifiers.new("U", "BOOLEAN")
            m.operation, m.object, m.solver = "UNION", t, "EXACT"
            temps.append(t)
        return temps

    bm = _bm_eval(lobe(*specs[0]), union)
    if target:
        n = sum(len(f.verts) - 2 for f in bm.faces)
        if n > target:
            def dec(ob):
                ob.modifiers.new("D", "DECIMATE").ratio = target / n
            bm = _bm_eval(bm, dec)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    return bm


def clip_below(bm, z=0.0):
    """Cut everything under z away and close the hole with a flat floor."""
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, z), plane_no=(0, 0, 1), clear_inner=True)
    edges = [e for e in bm.edges if e.is_boundary]
    bmesh.ops.triangle_fill(bm, use_beauty=True, use_dissolve=False, edges=edges, normal=(0, 0, -1))
    return bm


def split_faces(bm, keep):
    """-> (bm of faces where keep(face) is True, bm of the rest). Consumes bm."""
    a, b = bm.copy(), bm
    bmesh.ops.delete(a, geom=[f for f in a.faces if not keep(f)], context="FACES")
    bmesh.ops.delete(b, geom=[f for f in b.faces if keep(f)], context="FACES")
    return a, b


def cut_z(bm, z):
    """Slice the shell at height z (no removal) so a split_faces by centroid height is clean."""
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, z), plane_no=(0, 0, 1))
    return bm


def fit(w, h, d, anchor=("c", "c", "min")):
    """Scale + move every BUILT mesh so the asset spans exactly w x h x d studs (Roblox W, H(=Blender Z), D(=Blender Y)).
    anchor per Blender axis (x, y, z): 'c' centres on 0, 'min' puts the low side at 0."""
    vs = [v.co for ob in BUILT for v in ob.data.vertices]
    lo = Vector([min(c[i] for c in vs) for i in range(3)])
    hi = Vector([max(c[i] for c in vs) for i in range(3)])
    target = (s(w), s(d), s(h))
    for ob in BUILT:
        assert ob.matrix_world == Matrix(), "fit() expects identity object transforms"
        for v in ob.data.vertices:
            co = v.co.copy()
            for i in range(3):
                t = (co[i] - lo[i]) / (hi[i] - lo[i])  # 0..1 across the current box
                v.co[i] = t * target[i] - (target[i] / 2 if anchor[i] == "c" else 0.0)
        ob.data.update()
    bpy.context.view_layer.update()


def prism(bm, poly, y0, y1, mat=0, inset=0.0):
    """Extrude a 2D outline [(x, z), ...] (studs, may be concave) along Blender Y from y0 (back) to y1 (front).
    inset > 0 shrinks the front face toward the centroid (chamfered stone joints; convex outlines only)."""
    cx = sum(p[0] for p in poly) / len(poly)
    cz = sum(p[1] for p in poly) / len(poly)

    def shrink(x, z):
        dx, dz = x - cx, z - cz
        d = math.hypot(dx, dz) or 1.0
        k = max(d - inset, 0.0) / d
        return cx + dx * k, cz + dz * k

    back = [bm.verts.new((s(x), s(y0), s(z))) for x, z in poly]
    front = [bm.verts.new((s(fx), s(y1), s(fz))) for fx, fz in (shrink(x, z) for x, z in poly)]
    n = len(poly)
    faces = [bm.faces.new(back[::-1]), bm.faces.new(front)]
    faces += [bm.faces.new((back[i], back[(i + 1) % n], front[(i + 1) % n], front[i])) for i in range(n)]
    for f in faces:
        f.material_index = mat
    return faces


def rect(x0, x1, z0, z1):
    return [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]


# ---------------------------------------------------------------- art-revamp 2: vertex-colour paint, lantern sheet, curl, chunky box
# Colour lives in a per-corner COLOR_0 attribute (no textures); the GLB carries it and Roblox shows it with MeshPart.Color = white.
VC_ATTR = "Col"


def _srgb(hexstr):
    h = hexstr.lstrip("#")
    return Vector([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


def _fib_dirs(n=48):
    out, g = [], math.pi * (3 - math.sqrt(5))
    for i in range(n):
        z = 1 - 2 * (i + 0.5) / n
        r = math.sqrt(1 - z * z)
        out.append(Vector((r * math.cos(g * i), r * math.sin(g * i), z)))
    return out


def paint(ob, lit, mid, shade, z0=None, z1=None, ao=0.35, sun=(-0.4, -0.5, 0.75), faces=None,
          ao_dist=4.0, ground="auto", warm=0.15, cool=0.4):
    """Bake colour into ob's COLOR_0 (face corners): vertical 3-stop gradient shade -> mid -> lit over z0..z1 (studs,
    world Z; default = Z range of the painted faces), nudged up toward lit on faces facing `sun` and down toward shade on
    down-facing faces, then mixed toward a dark shade by ray-cast ambient occlusion (strength `ao`, rays up to `ao_dist`
    studs against every BUILT mesh plus a ground plane at the asset's lowest Z; ground=None disables it).
    faces: optional filter polygon -> bool, e.g. lambda p: p.material_index == 1, so one mesh holds several families;
    call paint() once per family. Unpainted corners stay white. Call after fit(): AO uses final metre positions.
    The gradient is per-vertex, so big flat faces need horizontal cuts (cut_z / chunky_box cuts) to show three tones."""
    from mathutils.bvhtree import BVHTree
    me = ob.data
    attr = me.color_attributes.get(VC_ATTR)
    if attr is None:
        attr = me.color_attributes.new(VC_ATTR, "FLOAT_COLOR", "CORNER")  # float: values export untouched
        for d in attr.data:
            d.color = (1, 1, 1, 1)
    me.color_attributes.active_color = attr
    me.color_attributes.render_color_index = me.color_attributes.find(VC_ATTR)
    polys = [p for p in me.polygons if faces is None or faces(p)]
    assert polys, f"paint({ob.name}): face filter matched nothing"
    mw = ob.matrix_world
    nmw = mw.to_3x3().inverted().transposed()
    zs = [(mw @ me.vertices[v].co).z for p in polys for v in p.vertices]
    lo = s(z0) if z0 is not None else min(zs)
    hi = s(z1) if z1 is not None else max(zs)
    span = max(hi - lo, 1e-6)
    cl, cm, cs = _srgb(lit), _srgb(mid), _srgb(shade)
    dark = cs * 0.72
    sd = Vector(sun).normalized()

    vs, tri = [], []
    for o in BUILT:
        base = len(vs)
        vs += [o.matrix_world @ v.co for v in o.data.vertices]
        tri += [[base + i for i in p.vertices] for p in o.data.polygons]
    tree = BVHTree.FromPolygons(vs, tri)
    gz = bounds()[0].z if ground == "auto" else (s(ground) if ground is not None else None)
    dist = s(ao_dist)
    dirs = _fib_dirs()
    cache = {}

    def occlusion(p, n):
        key = (round(p.x, 4), round(p.y, 4), round(p.z, 4), round(n.x, 2), round(n.y, 2), round(n.z, 2))
        if key in cache:
            return cache[key]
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
            co = mw @ me.vertices[me.loops[li].vertex_index].co
            n = (nmw @ cn[li].vector).normalized()
            t = (co.z - lo) / span + warm * max(0.0, n.dot(sd)) - cool * max(0.0, -n.z)
            t = min(max(t, 0.0), 1.0)
            c = cs.lerp(cm, t * 2) if t < 0.5 else cm.lerp(cl, (t - 0.5) * 2)
            c = c.lerp(dark, ao * occlusion(co, n))
            attr.data[li].color = (*c, 1.0)  # sRGB on purpose: Roblox shows COLOR_0 as sRGB (no linear decode, measured)
    me.update()
    return attr


def vc_materials():
    """Objects painted with paint() get one shared white material that shows COLOR_0 (preview) and exports as
    baseColorFactor 1 * COLOR_0. Collapses their material slots, so do it after all paint() calls (run() does)."""
    painted = [ob for ob in BUILT if VC_ATTR in ob.data.color_attributes]
    if not painted:
        return None
    m = bpy.data.materials.get("VertexColour") or material("VertexColour", "#FFFFFF", rough=0.8, spec=0.2)
    nt = m.node_tree
    if not any(n.type == "VERTEX_COLOR" for n in nt.nodes):
        vc = nt.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = VC_ATTR
        gm = nt.nodes.new("ShaderNodeGamma")  # COLOR_0 holds sRGB numbers; decode for an honest Blender preview
        gm.inputs["Gamma"].default_value = 2.2
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        nt.links.new(vc.outputs["Color"], gm.inputs["Color"])
        nt.links.new(gm.outputs["Color"], bsdf.inputs["Base Color"])
    for ob in painted:
        ob.data.materials.clear()
        ob.data.materials.append(m)
        for p in ob.data.polygons:
            p.material_index = 0
    return m


def _box_obj(name, lo, hi, hexstr):
    bm = bmesh.new()
    add(bm, "cube", trs(((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2),
                        scale=(hi[0] - lo[0], hi[1] - lo[1], hi[2] - lo[2])), size=1.0)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    m = bpy.data.materials.new(name)
    if m.node_tree is None:
        m.use_nodes = True
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (*hex_to_linear(hexstr), 1)
    me.materials.append(m)
    return ob


def render_sheet(name, views=((35, 18), (215, 18)), char=True):
    """1024px lantern-hour preview(s): low warm key #FFC78F from behind-left of the first view (fixed in the world, so
    the second default view sees the sunlit side), lavender #6C6FB5 world fill, soft shadow on a ground plane,
    Standard view transform. char=True stands a grey 2x5-stud blocky dummy beside the asset (never exported).
    Writes assets/preview/<name>.png, then <name>_2.png, ...; returns those names (no extension)."""
    scene = bpy.context.scene
    lo, hi = bounds()
    temp = []
    if char:  # legs, torso, head: 2 wide, 1 deep, 5 tall
        x0, yc = hi.x + s(1.5), (lo.y + hi.y) / 2
        for nm, a, b in (("_DummyLegL", (0, -0.5, 0), (0.95, 0.5, 2)), ("_DummyLegR", (1.05, -0.5, 0), (2, 0.5, 2)),
                         ("_DummyTorso", (0, -0.5, 2), (2, 0.5, 4)), ("_DummyHead", (0.5, -0.5, 4), (1.5, 0.5, 5))):
            temp.append(_box_obj(nm, (x0 + s(a[0]), yc + s(a[1]), lo.z + s(a[2])), (x0 + s(b[0]), yc + s(b[1]), lo.z + s(b[2])), "#9A9AA2"))
    pts = [ob.matrix_world @ Vector(c) for ob in BUILT + temp for c in ob.bound_box]
    flo = Vector([min(p[i] for p in pts) for i in range(3)])
    fhi = Vector([max(p[i] for p in pts) for i in range(3)])
    center, radius = (flo + fhi) / 2, (fhi - flo).length
    temp.append(_box_obj("_Ground", (center.x - radius * 6, center.y - radius * 6, lo.z - s(0.2)),
                         (center.x + radius * 6, center.y + radius * 6, lo.z), "#EADFD6"))

    a0 = math.radians(views[0][0] - 55)  # front-left of the first camera (Oracle: review renders must show the lit side)
    e0 = math.radians(30)
    sun_v = Vector((math.sin(a0) * math.cos(e0), -math.cos(a0) * math.cos(e0), math.sin(e0)))
    sun_d = bpy.data.lights.new("SheetSun", "SUN")
    sun_d.color = hex_to_linear("#FFE2C2")
    sun_d.energy = 3.4
    sun_d.angle = math.radians(5)
    sun = bpy.data.objects.new("SheetSun", sun_d)
    scene.collection.objects.link(sun)
    sun.rotation_euler = (-sun_v).to_track_quat("-Z", "Y").to_euler()
    temp.append(sun)

    world = bpy.data.worlds.new("SheetWorld")
    if world.node_tree is None:
        world.use_nodes = True
    bgn = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bgn.inputs["Color"].default_value = (*hex_to_linear("#B9B6E0"), 1.0)
    bgn.inputs["Strength"].default_value = 1.0
    scene.world = world

    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = 64
    if hasattr(scene.eevee, "use_shadows"):
        scene.eevee.use_shadows = True
    scene.render.resolution_x = scene.render.resolution_y = 1024
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.render.image_settings.file_format = "PNG"

    cam_d = bpy.data.cameras.new("SheetCam")
    cam_d.type = "ORTHO"
    cam = bpy.data.objects.new("SheetCam", cam_d)
    scene.collection.objects.link(cam)
    temp.append(cam)
    scene.camera = cam
    corners = [Vector((x, y, z)) for x in (flo.x, fhi.x) for y in (flo.y, fhi.y) for z in (flo.z, fhi.z)]
    names = []
    for i, (az, el) in enumerate(views):
        a, e = math.radians(az), math.radians(el)
        d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
        cam.location = center + d * radius * 2
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        rm = cam.rotation_euler.to_matrix()
        right, up = rm @ Vector((1, 0, 0)), rm @ Vector((0, 1, 0))
        w = max(c.dot(right) for c in corners) - min(c.dot(right) for c in corners)
        h = max(c.dot(up) for c in corners) - min(c.dot(up) for c in corners)
        cam_d.ortho_scale = max(w, h) * 1.15
        cam_d.clip_end = radius * 20
        nm = name if i == 0 else f"{name}_{i + 1}"
        scene.render.filepath = os.path.join(PREVIEW_DIR, nm + ".png")
        bpy.ops.render.render(write_still=True)
        names.append(nm)
    for ob in temp:
        data = ob.data
        bpy.data.objects.remove(ob)
        if isinstance(data, bpy.types.Mesh):
            for m in list(data.materials):
                bpy.data.materials.remove(m)
            bpy.data.meshes.remove(data)
    return names


def curl(bm, start, dir, radius_studs, turns=0.6, r0=0.7, r1=0.25, sides=8, mat=0, up=(0, 0, 1), tighten=0.55):
    """The Peel Curl: a tube leaving `start` (studs) along `dir`, bending up and back over itself as a tightening
    spiral of initial bend radius `radius_studs`; `turns` 0.5 = upturned crescent, 0.75+ = rolled spiral.
    Tube radius tapers r0 -> r1 (studs). Returns the faces (material index `mat`)."""
    d = Vector(dir).normalized()
    u = Vector(up)
    u = (u - d * u.dot(d)).normalized()
    n = max(8, int(28 * turns))
    total = turns * 2 * math.pi
    p = Vector(start)
    pts = [p.copy()]
    for i in range(n):
        th = (i + 0.5) / n * total
        R = radius_studs * (1 - tighten * (i + 0.5) / n)
        p = p + (d * math.cos(th) + u * math.sin(th)) * R * total / n
        pts.append(p.copy())
    radii = [s(r0 + (r1 - r0) * i / n) for i in range(n + 1)]
    return sweep(bm, [q * STUD for q in pts], radii, sides=sides, mat=mat)


def chunky_box(bm, size, bevel, center=(0, 0, 0), wonk=0.05, seed=0, segments=2, cuts=None, mat=0):
    """Bevelled box (studs) whose 8 corners are each nudged by up to wonk*min(size) so nothing is perfectly square.
    cuts: horizontal slices for the paint() gradient (default one per ~1.5 studs of height). Returns its faces."""
    import random
    rng = random.Random(seed)
    before = set(bm.faces)
    vs = add(bm, "cube", trs(tuple(s(c) for c in center), scale=tuple(s(x) for x in size)), mat=mat, size=1.0)
    j = wonk * min(size)
    for v in vs:
        v.co += Vector([s(rng.uniform(-j, j)) for _ in range(3)])
    edges = list({e for v in vs for e in v.link_edges})
    bmesh.ops.bevel(bm, geom=vs + edges, offset=s(bevel), segments=segments, affect="EDGES", profile=0.5)
    new = [f for f in bm.faces if f not in before]
    zc, h = center[2], size[2]
    n = cuts if cuts is not None else max(1, int(h / 1.5))
    for k in range(1, n + 1):
        geom = list({x for f in new for x in (*f.verts, *f.edges)}) + new
        bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, s(zc - h / 2 + h * k / (n + 1))), plane_no=(0, 0, 1))
        new = [f for f in bm.faces if f not in before]
    for f in new:
        f.material_index = mat
    return new

"""Material system v3 tooling (style.md §5, materials-tech.md, docs/art-revamp2/material-pass-guide.md).

Roblox projects a MaterialVariant on a MeshPart in OBJECT space by studs (no UVs), multiplies the baked vertex colours
on top, and allows ONE material per MeshPart (≤ 20k tris). So an asset is built and painted as before (common.paint /
the family utils), every face is then tagged with a material name, and `run()` splits the asset into one mesh per
material, `<Asset>__<Material>` (+ `__Glow`, `__Water` from the old `<Asset>_Glow` / `_Water` objects), exports ONE GLB
and writes the manifest entry with parts -> material. Preview materials show what Roblox will show: the shipped map
(materials.json: _Detail or _Color) box-projected in studs at the material's studs-per-repeat, multiplied by the vertex
colour, with normal + roughness (+ metal) maps; Glow/Water parts emit.

    import l2_mat as M
    M.assign_map(ob, {STONE: "StoneFace", WOOD: "Planks"})      # by material_index, after painting
    M.assign(ob, lambda p: p.center.z > 3, "Bronze")            # or by face filter
    M.run(NAME, build, budget, feature, pivot, sheet=((35, 18), (215, 18)))

common.py is untouched; this module only calls it."""
import os, sys, json, math, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
from mathutils import Vector
import common as C

TEX = os.path.join(C.ROOT, "assets", "export", "tex")
PREV2 = os.path.join(C.PREVIEW_DIR, "lobby2")
BLEND = os.path.join(PREV2, "blend")
with open(os.path.join(TEX, "materials.json")) as _f:
    _J = json.load(_f)
SPEC = {m["name"]: m for m in _J["materials"]}
FLOW = next(o for o in _J["decals_and_overlays"] if o["name"] == "Skywater_Flow")   # Texture on __Water parts
NAMES = list(SPEC) + ["Glow", "Water"]
ATTR = "l2mat"
MAX_PART_TRIS = 20000

# vertex-colour ramps (lit, mid, shade) that are not in the family utils
NEUTRAL = ("#FFFFFF", "#F3E9EC", "#CDBBD8")     # for materials that ship _Color (canvases, TealWood): texture = hue
BRONZE = ("#C08A55", "#8A5E3C", "#5E3E44")     # S13 bronze: body #8A5E3C, worn #C08A55, never gold
HONEY = ("#E0BC8C", "#C99A72", "#9A7474")
CREAM_STONE = ("#FFEFCF", "#F6CFA4", "#C9A2C0")  # peel-cream stone (horns, finials)
POD_GLASS = ("#FFE2B8", "#FFC48E", "#F09466")     # lantern-pod glass: cream top warming to peach at the foot


# ---------------------------------------------------------------- tagging
def _layer(ob):
    me = ob.data
    a = me.attributes.get(ATTR)
    if a is None:
        a = me.attributes.new(ATTR, "INT", "FACE")
    return a


def assign(ob, faces, name):
    """Tag faces of ob with material `name`. faces: None (all), a callable(polygon) -> bool, or polygon indices."""
    assert name in NAMES, f"unknown material {name}; one of {NAMES}"
    a = _layer(ob)
    k = NAMES.index(name) + 1
    if faces is None:
        idx = range(len(ob.data.polygons))
    elif callable(faces):
        idx = [p.index for p in ob.data.polygons if faces(p)]
    else:
        idx = list(faces)
    for i in idx:
        a.data[i].value = k
    return len(idx)


def assign_map(ob, mapping):
    """{material_index: material name} -> tags. Every material_index present must be mapped."""
    present = {p.material_index for p in ob.data.polygons}
    missing = present - set(mapping)
    assert not missing, f"{ob.name}: material_index {sorted(missing)} not mapped to a material"
    for mi, name in mapping.items():
        assign(ob, lambda p, mi=mi: p.material_index == mi, name)


# ---------------------------------------------------------------- vertex-colour finishing (after paint)
def _col(ob):
    return ob.data.color_attributes[C.VC_ATTR]


def wear(ob, lit, amount=0.18, faces=None, width=0.75):
    """Worn convex edges (S04 / S14: every exposed block edge carries a lighter line). Narrow faces (chamfer strips,
    2*area/perimeter < `width` studs) move halfway to the family's `lit` hue and gain `amount` value (+18%), full on top
    and side strips, a third underneath."""
    me = ob.data
    col = _col(ob)
    t = Vector(C._srgb(lit))
    n = 0
    for p in me.polygons:
        if faces is not None and not faces(p):
            continue
        per = sum((me.vertices[p.vertices[i]].co - me.vertices[p.vertices[i - 1]].co).length for i in range(len(p.vertices)))
        if 2 * p.area / max(per, 1e-9) / C.STUD >= width:
            continue
        k = 0.33 + 0.67 * min(1.0, max(0.0, p.normal.z + 0.7))
        for li in p.loop_indices:
            c = Vector(col.data[li].color[:3])
            m = c.lerp(t, 0.5 * k)
            m = m * (max(c) * (1 + amount * k) / max(max(m), 1e-6))
            col.data[li].color = (min(m.x, 1), min(m.y, 1), min(m.z, 1), 1.0)
        n += 1
    me.update()
    return n


def cavity(ob, amount=0.35, faces=None, toward="#7E6488", dist=0.9):
    """Concave joints darker and mauver: corners whose surface faces another surface within `dist` studs (the sides of
    a joint between modelled blocks, inside corners) are multiplied toward `toward` by up to `amount`."""
    from mathutils.bvhtree import BVHTree
    vs, tri = [], []
    for o in C.BUILT:
        base = len(vs)
        vs += [o.matrix_world @ v.co for v in o.data.vertices]
        tri += [[base + i for i in p.vertices] for p in o.data.polygons]
    tree = BVHTree.FromPolygons(vs, tri)
    me = ob.data
    col = _col(ob)
    tint = Vector(C._srgb(toward))
    cn = me.corner_normals
    d = C.s(dist)
    for p in me.polygons:
        if faces is not None and not faces(p):
            continue
        for li in p.loop_indices:
            co = ob.matrix_world @ me.vertices[me.loops[li].vertex_index].co
            n = cn[li].vector.normalized()
            o = co + n * 0.004
            a = n.orthogonal().normalized()
            b = n.cross(a)
            dirs = [n] + [(n + a * x + b * y).normalized() for x, y in ((1, 0), (-1, 0), (0, 1), (0, -1))]
            hit = sum(1 for r in dirs if tree.ray_cast(o, r, d)[0] is not None) / len(dirs)
            if hit:
                c = Vector(col.data[li].color[:3])
                m = Vector((c.x * tint.x, c.y * tint.y, c.z * tint.z)) / max(max(tint), 1e-6)
                col.data[li].color = (*c.lerp(m, amount * hit), 1.0)
    me.update()


def calibrate(parts):
    """C1: multiply each part's vertex colours by its material's `vc_gain` (materials.json, per channel), so the
    painted style.md hex comes out at that hex on average under the material's map (pilot_calibration.png)."""
    for o in parts:
        g = SPEC.get(o["l2_material"], {}).get("vc_gain")
        if not g or C.VC_ATTR not in o.data.color_attributes:
            continue
        for d in _col(o).data:
            c = d.color
            d.color = (min(c[0] * g[0], 1), min(c[1] * g[1], 1), min(c[2] * g[2], 1), 1.0)


def foot_stain(ob, height=1.0, hexcol="#A07EAE", amount=0.35, faces=None, z0=None):
    """Mauve stain rising from the foot (S15 Decal_FootStain as vertex colour): multiply toward `hexcol` below
    z0 + height studs (z0 = the object's lowest point), soft top edge."""
    me = ob.data
    col = _col(ob)
    tint = Vector(C._srgb(hexcol))
    lo = min(v.co.z for v in me.vertices) if z0 is None else C.s(z0)
    hi = lo + C.s(height)
    for p in me.polygons:
        if faces is not None and not faces(p):
            continue
        for li in p.loop_indices:
            z = me.vertices[me.loops[li].vertex_index].co.z
            k = amount * max(0.0, min(1.0, (hi - z) / (hi - lo)))
            c = Vector(col.data[li].color[:3])
            m = Vector((c.x * tint.x, c.y * tint.y, c.z * tint.z)) / max(max(tint), 1e-6)
            col.data[li].color = (*c.lerp(m, k), 1.0)
    me.update()


def soften(ob, faces):
    """Smooth shading across every edge whose faces all pass `faces` (e.g. one family: horns, finials, curls), so a
    one-segment chamfer reads round without spending bevel segments. Other edges keep their sharp flag."""
    me = ob.data
    sel = [faces(p) for p in me.polygons]
    for p in me.polygons:
        if sel[p.index]:
            p.use_smooth = True
    edge_faces = {}
    for p in me.polygons:
        for k in p.edge_keys:
            edge_faces.setdefault(k, []).append(sel[p.index])
    sharp = me.attributes.get("sharp_edge")
    if sharp is None:
        return
    for e in me.edges:
        fl = edge_faces.get(e.key, [])
        if fl and all(fl):
            sharp.data[e.index].value = False
    me.update()


# ---------------------------------------------------------------- split / export
def _select_only(obs):
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]


def split(asset):
    """C.BUILT -> one object per material (`<asset>__<Material>`), attributes / sharp edges / colours kept."""
    groups = {}
    for ob in list(C.BUILT):
        for suf in ("Glow", "Water"):
            if ob.name.endswith("_" + suf):
                groups.setdefault(suf, []).append(ob)
                break
        else:
            a = ob.data.attributes.get(ATTR)
            assert a is not None, f"{ob.name}: no material tags (l2_mat.assign / assign_map)"
            vals = [d.value for d in a.data]
            bad = sum(1 for v in vals if v <= 0)
            assert not bad, f"{ob.name}: {bad} faces without a material tag"
            used = sorted(set(vals))
            me = ob.data
            me.materials.clear()
            for u in used:
                me.materials.append(bpy.data.materials.get("_tag_" + NAMES[u - 1]) or bpy.data.materials.new("_tag_" + NAMES[u - 1]))
            me.polygons.foreach_set("material_index", [used.index(v) for v in vals])
            _select_only([ob])
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.mesh.select_all(action="SELECT")
            if len(used) > 1:
                bpy.ops.mesh.separate(type="MATERIAL")
            bpy.ops.object.mode_set(mode="OBJECT")
            for o in list(bpy.context.selected_objects):
                nm = o.material_slots[o.data.polygons[0].material_index].material.name[5:]
                groups.setdefault(nm, []).append(o)
    parts = []
    for nm in sorted(groups, key=NAMES.index):
        obs = groups[nm]
        if len(obs) > 1:
            _select_only(obs)
            bpy.ops.object.join()
        o = bpy.context.view_layer.objects.active if len(obs) > 1 else obs[0]
        o.name = o.data.name = f"{asset}__{nm}"
        o["l2_material"] = nm
        if ATTR in o.data.attributes:
            o.data.attributes.remove(o.data.attributes[ATTR])
        vc = o.data.color_attributes.get(C.VC_ATTR)
        if vc is not None:
            o.data.color_attributes.active_color = vc
        parts.append(o)
    C.BUILT[:] = parts
    for o in parts:
        t = C.tris(o)
        assert t <= MAX_PART_TRIS, f"{o.name}: {t} tris > {MAX_PART_TRIS} (Roblox truncates; split the asset)"
    for m in [m for m in bpy.data.materials if m.name.startswith("_tag_")]:
        bpy.data.materials.remove(m)
    return parts


def _vc_node(nt):
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = C.VC_ATTR
    gm = nt.nodes.new("ShaderNodeGamma")  # COLOR_0 holds sRGB numbers (common.paint): decode for the preview
    gm.inputs["Gamma"].default_value = 2.2
    nt.links.new(vc.outputs["Color"], gm.inputs["Color"])
    return gm.outputs["Color"]


def export_materials(parts):
    """Plain white materials named after the MaterialVariant (no textures in the GLB: Studio maps the name)."""
    for o in parts:
        nm = o["l2_material"]
        m = bpy.data.materials.get(nm) or C.material(nm, "#FFFFFF", rough=0.8, spec=0.2)
        nt = m.node_tree
        if not any(n.type == "VERTEX_COLOR" for n in nt.nodes):
            bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
            nt.links.new(_vc_node(nt), bsdf.inputs["Base Color"])
        o.data.materials.clear()
        o.data.materials.append(m)
        o.data.polygons.foreach_set("material_index", [0] * len(o.data.polygons))


# ---------------------------------------------------------------- preview (what Roblox shows)
def box_uv(ob, studs):
    """UV layer 'BoxUV': per face, project object coords on the plane of the dominant normal axis, 1 UV = `studs`.
    Anchored the way Roblox anchors a MaterialVariant (materials-roblox-check.md (b)): each PART's texture starts at
    its own bounding box, not at the asset origin. Image top-left (UV (0, 1) == (0, 0) mod 1) sits at:
    side faces: the face's top-left seen from outside (U right, V down); top faces (imported MeshParts carry the
    180-degree importer yaw): object (min x, max y). Scale and orientation are unchanged."""
    me = ob.data
    uv = me.uv_layers.get("BoxUV") or me.uv_layers.new(name="BoxUV")
    k = 1.0 / (studs * C.STUD)
    co = [v.co for v in me.vertices]
    x0, x1 = min(c.x for c in co), max(c.x for c in co)
    y0, y1 = min(c.y for c in co), max(c.y for c in co)
    z1 = max(c.z for c in co)
    for p in me.polygons:
        n = p.normal
        a = max(range(3), key=lambda i: abs(n[i]))
        s = 1 if n[a] > 0 else -1
        for li in p.loop_indices:
            x, y, z = co[me.loops[li].vertex_index]
            # shortcut: the bottom-face (a = 2, s < 0) anchor is untested in Roblox (rarely seen), same rule assumed
            u, v = {0: (s * y - (y0 if s > 0 else -y1), z - z1),
                    1: (-s * x - (-x1 if s > 0 else x0), z - z1),
                    2: (x - x0, s * y - (y1 if s > 0 else -y0))}[a]
            uv.data[li].uv = (u * k, v * k)
    me.uv_layers.active = uv
    return uv


def _box_uv_selftest():
    """A 2-stud cube away from the origin, 4 studs per repeat: the image top-left (UV == 0 mod 1) lands where the
    Roblox check measured it, and one stud moves UV by 0.25 (scale unchanged)."""
    me = bpy.data.meshes.new("_uvtest")
    bm = __import__("bmesh").new()
    __import__("bmesh").ops.create_cube(bm, size=C.s(2))
    for v in bm.verts:
        v.co += Vector((C.s(5.3), C.s(-7.1), C.s(3.7)))
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("_uvtest", me)
    uv = box_uv(ob, 4)
    x0, x1, y0, y1, z1 = C.s(4.3), C.s(6.3), C.s(-8.1), C.s(-6.1), C.s(4.7)
    want = {(1, 0, 0): (x1, y0, z1), (-1, 0, 0): (x0, y1, z1), (0, -1, 0): (x0, y0, z1), (0, 1, 0): (x1, y1, z1),
            (0, 0, 1): (x0, y1, z1)}   # face normal -> its top-left corner (seen from outside; top: min x, max y)
    for p in me.polygons:
        tl = want.get(tuple(round(c) for c in p.normal))
        for li in p.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            u, v = uv.data[li].uv
            if tl and (co - Vector(tl)).length < 1e-5:
                assert abs(u) < 1e-6 and abs(v) < 1e-6, (tuple(p.normal), u, v)
        if tl:   # the opposite corner of a side/top face is 2 studs away on both axes: UV (+0.5, -0.5)
            us = sorted(uv.data[li].uv[0] for li in p.loop_indices)
            vs = sorted(uv.data[li].uv[1] for li in p.loop_indices)
            assert abs(us[0]) < 1e-6 and abs(us[-1] - 0.5) < 1e-6 and abs(vs[-1]) < 1e-6 and abs(vs[0] + 0.5) < 1e-6, \
                (tuple(p.normal), us, vs)
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)


_box_uv_selftest()


def _img(nm, kind, color):
    path = os.path.join(TEX, f"{nm}_{kind}.png")
    im = bpy.data.images.load(path, check_existing=True)
    im.colorspace_settings.name = "sRGB" if color else "Non-Color"
    return im


def preview_material(nm, emit=0.0):
    """Shader for material `nm` (or Glow / Water): box-UV texture x vertex colour, normal, rough, metal."""
    key = f"{nm}_preview"
    m = bpy.data.materials.get(key)
    if m is not None:
        return m
    m = bpy.data.materials.new(key)
    if m.node_tree is None:
        m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    vc = _vc_node(nt)
    if nm in ("Glow", "Water"):
        bsdf.inputs["Base Color"].default_value = (0.05, 0.04, 0.04, 1)   # emission alone carries the hue (Neon)
        if nm == "Water":   # Roblox: Neon aqua + child Texture Skywater_Flow (aqua-white on alpha) drawn over it
            uvn = nt.nodes.new("ShaderNodeUVMap")
            uvn.uv_map = "BoxUV"
            t = nt.nodes.new("ShaderNodeTexImage")
            t.image = bpy.data.images.load(os.path.join(TEX, FLOW["file"]), check_existing=True)
            nt.links.new(uvn.outputs["UV"], t.inputs["Vector"])
            mx = nt.nodes.new("ShaderNodeMix")
            mx.data_type = "RGBA"
            nt.links.new(t.outputs["Alpha"], mx.inputs["Factor"])
            nt.links.new(vc, mx.inputs[6])
            nt.links.new(t.outputs["Color"], mx.inputs[7])
            vc = mx.outputs[2]
        nt.links.new(vc, bsdf.inputs["Emission Color"])
        # Water 0.6: at 1.0 the bloom turned every skywater sheet white; Roblox Neon #7FF0E0 stays aqua with a halo
        bsdf.inputs["Emission Strength"].default_value = emit or (1.0 if nm == "Glow" else 0.6)
        bsdf.inputs["Roughness"].default_value = 0.3
        return m
    sp = SPEC[nm]
    uvn = nt.nodes.new("ShaderNodeUVMap")
    uvn.uv_map = "BoxUV"

    def tex(kind, color):
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = _img(nm, kind, color)
        nt.links.new(uvn.outputs["UV"], t.inputs["Vector"])
        return t
    tc = tex(sp["ships"], True)
    mul = nt.nodes.new("ShaderNodeMix")
    mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
    mul.inputs["Factor"].default_value = 1.0
    nt.links.new(tc.outputs["Color"], mul.inputs[6])
    nt.links.new(vc, mul.inputs[7])
    nt.links.new(mul.outputs[2], bsdf.inputs["Base Color"])
    tn = tex("Normal", False)
    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nmap.uv_map = "BoxUV"
    nt.links.new(tn.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    nt.links.new(tex("Rough", False).outputs["Color"], bsdf.inputs["Roughness"])
    if "Metal" in sp["maps"]:
        nt.links.new(tex("Metal", False).outputs["Color"], bsdf.inputs["Metallic"])
    bsdf.inputs["Specular IOR Level"].default_value = 0.35
    return m


def preview(parts=None):
    for o in parts or C.BUILT:
        nm = o["l2_material"]
        if nm in SPEC:
            box_uv(o, SPEC[nm]["studs_per_repeat"])
        elif nm == "Water":
            box_uv(o, FLOW["studs_per_tile"][0])
        o.data.materials.clear()
        o.data.materials.append(preview_material(nm))


# ---------------------------------------------------------------- beauty render (lantern hour + bloom)
def _gblur(a, s):
    H, W = a.shape[:2]
    p = int(3 * s) + 1
    a = np.pad(a, ((p, p), (p, p), (0, 0)), mode="edge")
    H2, W2 = a.shape[:2]
    fy, fx = np.fft.fftfreq(H2)[:, None], np.fft.rfftfreq(W2)[None, :]
    k = np.exp(-2 * np.pi ** 2 * s * s * (fx ** 2 + fy ** 2))[..., None]
    return np.fft.irfft2(np.fft.rfft2(a, axes=(0, 1)) * k, s=(H2, W2), axes=(0, 1))[p:-p, p:-p]


def _pixels(path):
    im = bpy.data.images.load(path)
    a = np.empty(im.size[0] * im.size[1] * 4, np.float32)
    im.pixels.foreach_get(a)
    a = a.reshape(im.size[1], im.size[0], 4)
    bpy.data.images.remove(im)
    return a


def _save(a, path):
    h, w = a.shape[:2]
    im = bpy.data.images.new("_out", w, h, alpha=False)
    im.pixels.foreach_set(np.clip(a, 0, 1).astype(np.float32).ravel())
    im.filepath_raw = path
    im.file_format = "PNG"
    im.save()
    bpy.data.images.remove(im)


def render_beauty(path, objs=None, view=(30, 12), char=True, ortho=True, size=(1024, 1024), margin=1.12, frame=None):
    """Lantern-hour beauty render of `objs` (default C.BUILT) to `path`: low warm key #FFC78F (14 deg), lavender fill,
    indigo-lavender world, soft shadows, Glow/Water emissive, then a bloom (glow-only pass, blurred, added)."""
    sc = bpy.context.scene
    objs = list(objs or C.BUILT)
    temp = []
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    if char:
        x0, yc = hi.x + C.s(1.5), (lo.y + hi.y) / 2
        for nm, a, b in (("_DummyLegL", (0, -0.5, 0), (0.95, 0.5, 2)), ("_DummyLegR", (1.05, -0.5, 0), (2, 0.5, 2)),
                         ("_DummyTorso", (0, -0.5, 2), (2, 0.5, 4)), ("_DummyHead", (0.5, -0.5, 4), (1.5, 0.5, 5))):
            temp.append(C._box_obj(nm, (x0 + C.s(a[0]), yc + C.s(a[1]), lo.z + C.s(a[2])),
                                   (x0 + C.s(b[0]), yc + C.s(b[1]), lo.z + C.s(b[2])), "#9A9AA2"))
        hi.x += C.s(4)
    ground_lo, ground_hi = lo.copy(), hi.copy()
    if frame is not None:   # frame the camera on this box instead of the whole asset
        fp = [frame.matrix_world @ Vector(c) for c in frame.bound_box]
        lo = Vector([min(p[i] for p in fp) for i in range(3)])
        hi = Vector([max(p[i] for p in fp) for i in range(3)])
    center, radius = (lo + hi) / 2, (ground_hi - ground_lo).length
    temp.append(C._box_obj("_Ground", (center.x - radius * 6, center.y - radius * 6, ground_lo.z - C.s(0.2)),
                           (center.x + radius * 6, center.y + radius * 6, ground_lo.z), "#E8D2CC"))

    def sun(nm, az, el, hexc, energy, shadow, angle):
        d = bpy.data.lights.new(nm, "SUN")
        d.color, d.energy, d.angle, d.use_shadow = C.hex_to_linear(hexc), energy, math.radians(angle), shadow
        o = bpy.data.objects.new(nm, d)
        sc.collection.objects.link(o)
        a, e = math.radians(az), math.radians(el)
        v = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
        o.rotation_euler = (-v).to_track_quat("-Z", "Y").to_euler()
        temp.append(o)
    sun("_Key", view[0] - 60, 14, "#FFC78F", 4.2, True, 6)
    sun("_Fill", view[0] + 150, 35, "#A99BE6", 1.1, False, 20)
    world = bpy.data.worlds.new("_BeautyWorld")
    if world.node_tree is None:
        world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (*C.hex_to_linear("#8C84D0"), 1)
    bg.inputs["Strength"].default_value = 0.75
    old_world = sc.world
    sc.world = world
    sc.render.engine = "BLENDER_EEVEE"
    sc.eevee.taa_render_samples = 64
    sc.render.resolution_x, sc.render.resolution_y = size
    sc.render.resolution_percentage = 100
    sc.view_settings.view_transform, sc.view_settings.look = "Standard", "None"
    sc.render.image_settings.file_format = "PNG"
    cd = bpy.data.cameras.new("_BeautyCam")
    cam = bpy.data.objects.new("_BeautyCam", cd)
    sc.collection.objects.link(cam)
    temp.append(cam)
    sc.camera = cam
    a, e = math.radians(view[0]), math.radians(view[1])
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    rm = cam.rotation_euler.to_matrix()
    right, up = rm @ Vector((1, 0, 0)), rm @ Vector((0, 1, 0))
    corners = [Vector((x, y, z)) for x in (lo.x, hi.x) for y in (lo.y, hi.y) for z in (lo.z, hi.z)]
    w = max(c.dot(right) for c in corners) - min(c.dot(right) for c in corners)
    h = max(c.dot(up) for c in corners) - min(c.dot(up) for c in corners)
    aspect = size[0] / size[1]
    if ortho:
        cd.type = "ORTHO"
        cd.ortho_scale = max(w, h * aspect) * margin
        cam.location = center + d * radius * 2
    else:
        cd.lens = 50
        fov = 2 * math.atan(36 / 2 / cd.lens)
        cam.location = center + d * (max(w / aspect, h) * margin / 2 / math.tan(fov / 2) * aspect + radius * 0.5)
    cd.clip_end = radius * 30
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    # glow-only pass: everything else held out, no world, so only emitters remain
    glow = [o for o in objs if o.get("l2_material") in ("Glow", "Water")]
    if glow:
        hold = [o for o in sc.objects if o.type == "MESH" and o not in glow]
        for o in hold:
            o.is_holdout = True
        bg.inputs["Strength"].default_value = 0.0
        sc.render.film_transparent = True
        gpath = path[:-4] + "_glowpass.png"
        sc.render.filepath = gpath
        bpy.ops.render.render(write_still=True)
        for o in hold:
            o.is_holdout = False
        sc.render.film_transparent = False
        base, g = _pixels(path), _pixels(gpath)
        os.remove(gpath)
        s = size[0] / 1024
        bloom = 0.55 * _gblur(g[..., :3], 6 * s) + 0.45 * _gblur(g[..., :3], 22 * s)
        out = base[..., :3] + 0.7 * bloom * np.array([1.0, 0.9, 0.75])
        _save(np.dstack([out, np.ones(out.shape[:2])]), path)
    for o in temp:
        data = o.data
        bpy.data.objects.remove(o)
        if isinstance(data, bpy.types.Mesh):
            for m in list(data.materials):
                bpy.data.materials.remove(m)
            bpy.data.meshes.remove(data)
    sc.world = old_world
    bpy.data.worlds.remove(world)
    return path


def _close_frame(path, parts, view, frame):
    """Beauty render framed on `frame`'s box (perspective-free ortho close-up); the frame object is removed after."""
    render_beauty(path, parts, view=view, char=False, frame=frame)
    me = frame.data
    bpy.data.objects.remove(frame)
    for m in list(me.materials):
        bpy.data.materials.remove(m)
    bpy.data.meshes.remove(me)


def hook_pods(name, loc=(0.0, 0.0, 0.0), yaw=0.0):
    """Lineup helper: since pass 6 the houses, gates and lantern post carry lantern HOOKS and the game hangs
    L2_HangingPod on them (docs/art-revamp2/lantern-hooks.json, pos = Roblox studs (x, up, z), fitted scale). Loads
    one pod per hook of `name`, placed with the asset (loc studs, yaw deg), pivot = the pod's top centre."""
    hooks = json.load(open(os.path.join(C.ROOT, "docs", "art-revamp2", "lantern-hooks.json"))).get(name, [])
    if not hooks:
        return []
    with bpy.data.libraries.load(os.path.join(BLEND, "L2_HangingPod.blend")) as (src, dst):
        dst.objects = [n for n in src.objects if n.startswith("L2_HangingPod__")]
    proto = list(dst.objects)
    pts = [o.matrix_world @ Vector(c) for o in proto for c in o.bound_box]
    piv = Vector(((min(p.x for p in pts) + max(p.x for p in pts)) / 2, (min(p.y for p in pts) + max(p.y for p in pts)) / 2,
                  max(p.z for p in pts)))
    rot = math.radians(yaw)
    out = []
    for e in hooks:
        x, y, z = e["pos"][0], -e["pos"][2], e["pos"][1]
        h = Vector((x * math.cos(rot) - y * math.sin(rot), x * math.sin(rot) + y * math.cos(rot), z)) + Vector(loc)
        for o in proto:
            c = o.copy()
            bpy.context.scene.collection.objects.link(c)
            c.scale = (e["scale"],) * 3
            c.location = h * C.STUD - piv * e["scale"]
            out.append(c)
    return out


# ---------------------------------------------------------------- the pipeline
def run(name, build, budget, feature, pivot, sheet=((35, 18), (215, 18)), char=True, beauty=True, close=None):
    """common.run with the material split: build -> modifiers -> budget -> split per material (≤ 20k each) ->
    ONE GLB -> manifest (+ parts) -> preview shaders -> 1024 sheet renders -> lantern-hour beauty -> .blend for the
    lineup (assets/preview/lobby2/blend/<name>.blend)."""
    C.reset()
    build()
    C.apply_modifiers()
    names = [ob.name for ob in C.BUILT]
    assert len(set(names)) == len(names) and all(n.startswith(name) for n in names), names
    total = sum(C.tris(ob) for ob in C.BUILT)
    if os.environ.get("L2DEV"):   # dev: report instead of failing the budget
        print(f"[dev] {name}: {total}/{budget} tris")
    else:
        assert total <= budget, f"{name}: {total} tris > budget {budget}"
    parts = split(name)
    assert sum(C.tris(o) for o in parts) == total, "split lost or duplicated faces"
    # no untagged exports: every part is a MaterialVariant part or a Neon __Glow / __Water part, named for it
    for o in parts:
        nm = o.get("l2_material")
        assert nm in NAMES and o.name == f"{name}__{nm}", f"{o.name}: exported part without a material tag ({nm})"
    calibrate(parts)
    export_materials(parts)
    C.export_glb(name)
    extra = [f"{name}_{i + 1}" for i in range(1, len(sheet))]
    entry = C.write_manifest(name, budget, feature, pivot, extra)
    with open(C.MANIFEST) as f:
        data = json.load(f)
    data[name]["parts"] = {o.name: o["l2_material"] for o in parts}
    data[name]["material_system"] = "v3: one MaterialVariant per part (assets/export/tex/materials.json)"
    with open(C.MANIFEST, "w") as f:
        json.dump(data, f, indent=2, sort_keys=True)
    preview(parts)
    C.render_sheet(name, sheet, char)
    os.makedirs(PREV2, exist_ok=True)
    if beauty:
        render_beauty(os.path.join(PREV2, f"{name}_beauty.png"), parts, view=(sheet[0][0], max(sheet[0][1], 10)), char=char)
    if close:   # (view, (x0, x1, y0, y1, z0, z1) studs): beauty close-up of part of a long asset
        view, box = close
        tmp = C._box_obj("_Frame", (C.s(box[0]), C.s(box[2]), C.s(box[4])), (C.s(box[1]), C.s(box[3]), C.s(box[5])), "#000000")
        tmp.hide_render = True
        _close_frame(os.path.join(PREV2, f"{name}_close.png"), parts, view, tmp)
    os.makedirs(BLEND, exist_ok=True)
    for o in bpy.context.scene.objects:
        o.select_set(False)
    bpy.context.preferences.filepaths.save_version = 0     # no .blend1 backups next to the lineup files
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND, name + ".blend"), copy=True, compress=True)
    print(f"[ok] {name}: {total}/{budget} tris, size {entry['size_studs']}, parts "
          + ", ".join(f"{o.name.split('__')[1]} {C.tris(o)}" for o in parts))
    return parts

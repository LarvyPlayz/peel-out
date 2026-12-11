"""Review renders of the shared texture set, laid out in the order of S13_material_sheet.png.
Run: "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" -b --factory-startup --python-exit-code 1 -P src/art/tex/render_blocks.py
Writes assets/preview/lobby2/tex_material_blocks.png (Color+Normal+Rough) and tex_detail_tinted.png
(the shipped map, Detail or Color per materials.json, x the style.md lit/mid/shade gradient; neutral for Color).
1 stud = 1 BU; each material repeats at its studs_per_repeat from assets/export/tex/materials.json."""
import bpy, bmesh, json, math, os, shutil
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
TEX = os.path.join(ROOT, "assets", "export", "tex")
PREV = os.path.join(ROOT, "assets", "preview", "lobby2")
PASS3 = os.path.join(ROOT, "docs", "art-revamp2", "shots", "blender", "pass8")
with open(os.path.join(TEX, "materials.json")) as _f:
    _J = json.load(_f)
SPEC = {m["name"]: m for m in _J["materials"]}
FLOW = next(o for o in _J["decals_and_overlays"] if o["name"] == "Skywater_Flow")

# S13 order. PeelInner sits in S13's log-end slot, Moss in its rope slot, Petal in the terracotta slot, Skywater
# (Neon + Skywater_Flow Texture, not a MaterialVariant) in the water slot, Cloud in the lantern slot.
GRID = [["Stucco", "Ashlar", "Flagstone", "RoofTile", "Planks"],
        ["PeelInner", "Bark", "Peel", "Leaf", "Grass"],
        ["Rock", "CanvasCoral", "CanvasTeal", "TealWood", "Petal"],
        ["Moss", "Bronze", "Skywater", "Cloud", "StoneFace"]]       # StoneFace in S13's plain-cream slot
PANELS = ["RoofTile", "Planks", "Ashlar", "StoneFace"]

# style.md section 4 lit / mid / shade per material family
TINT = {"Stucco": ("#F9E4CC", "#EBC4B0", "#B893B4"), "Flagstone": ("#F9E4CC", "#EBC4B0", "#B893B4"),
        "Ashlar": ("#E0BC8C", "#C99A72", "#9A7474"), "RoofTile": ("#F58A6E", "#E0605A", "#9A4468"),
        "Planks": ("#A8683F", "#864F36", "#5B3640"), "Bronze": ("#C08A55", "#8A5E3C", "#5E3E44"),
        "StoneFace": ("#F9E4CC", "#EBC4B0", "#B893B4"),
        "Bark": ("#D08E6A", "#A9685E", "#74486A"), "Leaf": ("#C2DE5C", "#6DB85C", "#2F7F66"),
        "Rock": ("#C99AA0", "#A47AA6", "#74588E"), "Peel": ("#FFEFCF", "#F6CFA4", "#C9A2C0"), "PeelInner": ("#F3B9B0", "#E98BA0", "#B9608A"),
        "Petal": ("#FFB3CF", "#FF8FB8", "#D86A9A"), "Cloud": ("#FFF1EA", "#F7BFC8", "#B49CE0"),
        "Grass": ("#B9D65A", "#7DB85A", "#3F8A66"), "Moss": ("#B9D65A", "#7DB85A", "#3F8A66"),
        "CanvasCoral": ("#FFF4E0", "#F1DCC0", "#BDA9BE"), "CanvasTeal": ("#FFF4E0", "#F1DCC0", "#BDA9BE"),
        "TealWood": ("#3FA59C", "#2E8F8A", "#25636E")}
NEUTRAL = ("#FFFFFF", "#F3E9EC", "#CDBBD8")   # l2_mat.NEUTRAL: vertex ramp under materials that ship _Color


def lin(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c) + (1.0,)


def box_mesh(name, sx, sy, sz, bev, studs=8.0):
    """Bevelled box, origin at its bottom centre, UVs projected per face (1 UV unit = `studs`, sides upright)."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * sx, v.co.y * sy, v.co.z * sz + sz / 2))
    bmesh.ops.bevel(bm, geom=list(bm.edges) + list(bm.verts), offset=bev, segments=3, profile=0.5, affect="EDGES")
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        n = f.normal
        a = max(range(3), key=lambda i: abs(n[i]))
        s = 1 if n[a] > 0 else -1
        f.smooth = max(abs(n[0]), abs(n[1]), abs(n[2])) < 0.99
        for lp in f.loops:
            x, y, z = lp.vert.co
            u, w = {0: (s * y, z), 1: (-s * x, z), 2: (x, s * y)}[a]
            lp[uv].uv = (u / studs, w / studs)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def img(nm, kind, color):
    im = bpy.data.images.load(os.path.join(TEX, f"{nm}_{kind}.png"), check_existing=True)
    im.colorspace_settings.name = "sRGB" if color else "Non-Color"
    return im


def water():
    """Skywater as Roblox shows it: Neon #7FF0E0 with the Skywater_Flow Texture (aqua-white on alpha) over it."""
    m = bpy.data.materials.new("Skywater")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(os.path.join(TEX, FLOW["file"]), check_existing=True)
    mp = nt.nodes.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (8 / 12,) * 3   # UVs are 8 studs
    uvn = nt.nodes.new("ShaderNodeUVMap"); uvn.uv_map = "UVMap"
    nt.links.new(uvn.outputs["UV"], mp.inputs["Vector"]); nt.links.new(mp.outputs["Vector"], t.inputs["Vector"])
    mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"
    mx.inputs[6].default_value = lin("#7FF0E0")
    nt.links.new(t.outputs["Alpha"], mx.inputs["Factor"]); nt.links.new(t.outputs["Color"], mx.inputs[7])
    bsdf.inputs["Base Color"].default_value = (0.05, 0.05, 0.05, 1)
    nt.links.new(mx.outputs[2], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = 1.0
    return m


def material(nm, mode):
    if nm == "Skywater":
        return water()
    m = bpy.data.materials.new(f"{nm}_{mode}")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = lambda kind, color: nt.nodes.new("ShaderNodeTexImage")
    t_n = nt.nodes.new("ShaderNodeTexImage"); t_n.image = img(nm, "Normal", False)
    nmap = nt.nodes.new("ShaderNodeNormalMap"); nmap.uv_map = "UVMap"
    nt.links.new(t_n.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    t_r = nt.nodes.new("ShaderNodeTexImage"); t_r.image = img(nm, "Rough", False)
    nt.links.new(t_r.outputs["Color"], bsdf.inputs["Roughness"])
    t_c = nt.nodes.new("ShaderNodeTexImage")
    if mode == "pbr":
        t_c.image = img(nm, "Color", True)
        nt.links.new(t_c.outputs["Color"], bsdf.inputs["Base Color"])
    else:  # shipped map x vertical lit/mid/shade gradient (stands in for the in-game vertex colours)
        t_c.image = img(nm, SPEC[nm]["ships"], True)
        tc = nt.nodes.new("ShaderNodeTexCoord")
        sep = nt.nodes.new("ShaderNodeSeparateXYZ")
        ramp = nt.nodes.new("ShaderNodeValToRGB")
        lit, mid, shade = TINT[nm] if SPEC[nm]["ships"] == "Detail" else NEUTRAL
        el = ramp.color_ramp.elements
        el[0].position, el[0].color = 0.0, lin(shade)
        el[1].position, el[1].color = 1.0, lin(lit)
        e = el.new(0.5); e.color = lin(mid)
        mul = nt.nodes.new("ShaderNodeMix"); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"
        mul.inputs["Factor"].default_value = 1.0
        nt.links.new(tc.outputs["Generated"], sep.inputs[0])
        nt.links.new(sep.outputs["Z"], ramp.inputs["Fac"])
        nt.links.new(t_c.outputs["Color"], mul.inputs[6])
        nt.links.new(ramp.outputs["Color"], mul.inputs[7])
        nt.links.new(mul.outputs[2], bsdf.inputs["Base Color"])
    if "Metal" in SPEC[nm]["maps"]:
        t_m = nt.nodes.new("ShaderNodeTexImage"); t_m.image = img(nm, "Metal", False)
        nt.links.new(t_m.outputs["Color"], bsdf.inputs["Metallic"])
    return m


def flat(name, hexcol, emit=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = lin(hexcol)
    b.inputs["Roughness"].default_value = 0.9
    if emit:
        b.inputs["Emission Color"].default_value = lin(hexcol)
        b.inputs["Emission Strength"].default_value = 1.0
    return m


def label(text, loc, size=1.0):
    cu = bpy.data.curves.new(text, "FONT")
    cu.body, cu.size, cu.align_x = text, size, "CENTER"
    ob = bpy.data.objects.new("lbl_" + text, cu)
    ob.location, ob.rotation_euler = loc, (math.radians(60), 0, 0)
    ob.data.materials.append(LBL)
    bpy.context.scene.collection.objects.link(ob)


def figure(x, y):
    """Grey 5-stud block figure for scale."""
    parts = [(-.5, 0, 0, 1, 1, 2), (.5, 0, 0, 1, 1, 2), (0, 0, 2, 2, 1, 2), (-1.5, 0, 2, 1, 1, 2), (1.5, 0, 2, 1, 1, 2),
             (0, 0, 4, 1.2, 1.2, 1)]
    for i, (px, py, pz, sx, sy, sz) in enumerate(parts):
        ob = box_mesh(f"fig{x}_{i}", sx, sy, sz, 0.08)
        ob.location = (x + px, y + py, pz)
        ob.data.materials.append(GREY)


def main():
    global LBL, GREY
    sc = bpy.context.scene
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob)
    LBL, GREY = flat("label", "#5A3C5E", True), flat("grey", "#9C9A9E")
    blocks = []
    rows_y = [0, -15, -30, -45]
    for r, row in enumerate(GRID):
        figure(-7, rows_y[r])
        for c, nm in enumerate(row):
            x = c * 9.0
            if nm is None:
                label("(not in set)", (x, rows_y[r] - 4.4, 0.05), 0.7)
                continue
            spr = FLOW["studs_per_tile"][0] if nm == "Skywater" else SPEC[nm]["studs_per_repeat"]
            ob = box_mesh(f"blk_{nm}", 4, 4, 4, 0.35, 8.0 if nm == "Skywater" else spr)
            ob.location, ob.rotation_euler = (x, rows_y[r], 0), (0, 0, math.radians(35))
            blocks.append((ob, nm))
            label(f"{nm} {spr}", (x, rows_y[r] - 4.6, 0.05), 0.9)
    py = -66
    figure(-7, py + 1)
    for i, nm in enumerate(PANELS):
        ob = box_mesh(f"pan_{nm}", 12, 1.5, 8, 0.3, SPEC[nm]["studs_per_repeat"])
        ob.location = (i * 14.0 + 4, py, 0)
        blocks.append((ob, nm))
        label(nm + " 12x8", (i * 14.0 + 4, py - 2.4, 0.05), 0.9)
    floor = bpy.data.objects.new("floor", bpy.data.meshes.new("floor"))
    bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=200); bm.to_mesh(floor.data); bm.free()
    floor.location = (20, -20, 0); floor.data.materials.append(flat("floorm", "#EEE6EA"))
    sc.collection.objects.link(floor)

    key = bpy.data.lights.new("key", "SUN"); key.color = lin("#FFC78F")[:3]; key.energy = 2.6; key.angle = math.radians(14)
    k = bpy.data.objects.new("key", key); sc.collection.objects.link(k)
    k.rotation_euler = (math.radians(90 - 34), 0, math.radians(-50))      # low warm key from front-left
    fill = bpy.data.lights.new("fill", "SUN"); fill.color = lin("#B9A8E8")[:3]; fill.energy = 0.6
    fill.use_shadow = False
    f = bpy.data.objects.new("fill", fill); sc.collection.objects.link(f)
    f.rotation_euler = (math.radians(55), 0, math.radians(140))          # lavender fill from back-right
    w = bpy.data.worlds.new("w"); w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = lin("#D2CAEC"); bg.inputs["Strength"].default_value = 0.85
    sc.world = w

    sc.render.engine = "BLENDER_EEVEE"
    sc.eevee.taa_render_samples = 64
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    cam.rotation_euler = (math.radians(58), 0, 0)
    sc.camera = cam
    bpy.context.view_layer.update()
    rm = cam.rotation_euler.to_matrix()
    right, up, fwd = rm @ Vector((1, 0, 0)), rm @ Vector((0, 1, 0)), rm @ Vector((0, 0, -1))
    pts = [o.matrix_world @ Vector(c) for o in sc.objects if o.type in ("MESH", "FONT") and o is not floor for c in o.bound_box]
    xs, ys = [p.dot(right) for p in pts], [p.dot(up) for p in pts]
    wdt, hgt = max(xs) - min(xs), max(ys) - min(ys)
    ctr = right * (max(xs) + min(xs)) / 2 + up * (max(ys) + min(ys)) / 2
    cam.location = ctr - fwd * 150
    cam.data.ortho_scale = max(wdt, hgt) * 1.05
    cam.data.clip_end = 400
    sc.render.resolution_x = 2000
    sc.render.resolution_y = int(2000 * hgt / wdt)
    if hgt > wdt:
        sc.render.resolution_x, sc.render.resolution_y = int(2000 * wdt / hgt), 2000
    os.makedirs(PREV, exist_ok=True)
    for mode, out in (("pbr", "tex_material_blocks.png"), ("tint", "tex_detail_tinted.png")):
        for ob, nm in blocks:
            ob.data.materials.clear()
            ob.data.materials.append(material(nm, mode))
        sc.render.filepath = os.path.join(PREV, out)
        bpy.ops.render.render(write_still=True)
        os.makedirs(PASS3, exist_ok=True)
        shutil.copy(sc.render.filepath, os.path.join(PASS3, out))
        print("wrote", sc.render.filepath)


main()

"""Pass 8: what the box_uv anchor change (materials-roblox-check.md (b), CHANGE THESE 1) does to where texture joints
land. Renders, before (projection anchored at the asset origin, the old l2_mat.box_uv) and after (anchored at each
part's own bounding box, as Roblox does):
  - a wall made of two Ashlar parts (18 and 13 studs wide, offset from the origin as split parts are), seen head-on;
    the Ashlar course joints are marked (orange) and each part's anchor corner (cyan);
  - L2_PlazaSector_A (StoneFace + Moss parts) from above; StoneFace tile edges (orange, every 12 studs) and the
    part's anchor corner (cyan).
    blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_mat_anchor_check.py   # render + marks
    python src/art/blender/l2_mat_anchor_check.py                                                   # compose
    -> assets/preview/lobby2/anchor_check.png (+ docs/art-revamp2/shots/blender/pass8/)"""
import os, sys, math, shutil, json

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
PASS8 = os.path.join(ROOT, "docs", "art-revamp2", "shots", "blender", "pass8")
TMP = os.path.join(ROOT, "assets", "preview", "lobby2", "_ac")
OUT = os.path.join(ROOT, "assets", "preview", "lobby2", "anchor_check.png")
try:
    import bpy, bmesh
except ImportError:
    bpy = None
if bpy:
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import numpy as np
    from mathutils import Vector
    import common as C
    import l2_mat as M


def box_uv_origin(ob, studs):
    """The pre-pass-8 projection: UV (0, 0) at the asset origin, image bottom at z = 0."""
    me = ob.data
    uv = me.uv_layers.get("BoxUV") or me.uv_layers.new(name="BoxUV")
    k = 1.0 / (studs * C.STUD)
    for p in me.polygons:
        n = p.normal
        a = max(range(3), key=lambda i: abs(n[i]))
        s = 1 if n[a] > 0 else -1
        for li in p.loop_indices:
            x, y, z = me.vertices[me.loops[li].vertex_index].co
            u, v = {0: (s * y, z), 1: (-s * x, z), 2: (x, s * y)}[a]
            uv.data[li].uv = (u * k, v * k)


def wall_part(name, x0, x1, z0, z1, y0=0.0, y1=1.5):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((C.s(x0 + (v.co.x + .5) * (x1 - x0)), C.s(y0 + (v.co.y + .5) * (y1 - y0)), C.s(z0 + (v.co.z + .5) * (z1 - z0))))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    a = me.color_attributes.new(C.VC_ATTR, "FLOAT_COLOR", "CORNER")
    for d in a.data:
        d.color = (*C._srgb("#C99A72"), 1.0)
    ob["l2_material"] = "Ashlar"
    M.calibrate([ob])
    return ob


def load_plaza():
    path = os.path.join(M.BLEND, "L2_PlazaSector_A.blend")
    with bpy.data.libraries.load(path) as (src, dst):
        dst.objects = [n for n in src.objects if n.startswith("L2_PlazaSector_A__")]
    for o in dst.objects:
        bpy.context.scene.collection.objects.link(o)
    return list(dst.objects)


def project(objs, anchored):
    for o in objs:
        nm = o["l2_material"]
        if nm not in M.SPEC:
            continue
        if anchored:
            M.box_uv(o, M.SPEC[nm]["studs_per_repeat"])
        else:
            box_uv_origin(o, M.SPEC[nm]["studs_per_repeat"])
        o.data.materials.clear()
        o.data.materials.append(M.preview_material(nm))


def setup(view, centre, width, res):
    """Flat studio light (so the texture phase reads) + an ortho camera; returns world->pixel for the view plane."""
    sc = bpy.context.scene
    w = bpy.data.worlds.get("_ac") or bpy.data.worlds.new("_ac")
    if w.node_tree is None:
        w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (1, 0.97, 0.97, 1)
    bg.inputs["Strength"].default_value = 0.9
    sc.world = w
    if "_acsun" not in bpy.data.objects:
        d = bpy.data.lights.new("_acsun", "SUN")
        d.energy, d.angle = 1.6, math.radians(10)
        sun = bpy.data.objects.new("_acsun", d)
        sc.collection.objects.link(sun)
        sun.rotation_euler = (math.radians(35), 0, math.radians(-30))
    sc.render.engine = "BLENDER_EEVEE"
    sc.eevee.taa_render_samples = 32
    sc.view_settings.view_transform, sc.view_settings.look = "Standard", "None"
    sc.render.resolution_x, sc.render.resolution_y = res
    cam = bpy.data.objects.get("_accam") or bpy.data.objects.new("_accam", bpy.data.cameras.new("_accam"))
    if cam.name not in sc.collection.objects:
        sc.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = C.s(width)
    cam.data.clip_end = 1000
    sc.camera = cam
    cx, cy = centre
    if view == "front":   # looking +Y at the -Y face: screen x = world x, screen up = world z
        cam.location = (C.s(cx), C.s(-60), C.s(cy))
        cam.rotation_euler = (math.radians(90), 0, 0)
    else:                 # top: screen x = world x, screen up = world y
        cam.location = (C.s(cx), C.s(cy), C.s(80))
        cam.rotation_euler = (0, 0, 0)
    px = res[0] / width
    return lambda a, b: (res[0] / 2 + (a - cx) * px, res[1] / 2 - (b - cy) * px)


def render(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def ashlar_joint_rows():
    """Image rows (0 = top) of the Ashlar course joints: the 4 darkest row bands of its Detail map."""
    im = bpy.data.images.load(os.path.join(M.TEX, "Ashlar_Detail.png"), check_existing=True)
    a = np.empty(im.size[0] * im.size[1] * 4, np.float32)
    im.pixels.foreach_get(a)
    L = a.reshape(im.size[1], im.size[0], 4)[::-1, :, :3].mean(axis=(1, 2))   # flip: Blender pixels start at the bottom
    n = len(L)
    rows = []
    for _ in range(4):
        r = int(np.argmin(L))
        rows.append(r / n)
        L[max(0, r - n // 10):r + n // 10] = 9
    return sorted(rows)


def main():
    C.reset()
    for o in list(bpy.context.scene.objects):
        bpy.data.objects.remove(o)
    os.makedirs(TMP, exist_ok=True)
    panels = []   # {img, label, lines [[x0, y0, x1, y1]], circle [x, y]}
    spr = M.SPEC["Ashlar"]["studs_per_repeat"]
    rows = ashlar_joint_rows()
    # --- wall: two Ashlar parts, edges off the origin grid as split parts are
    walls = [(3.5, 21.5, 1.3, 11.3), (21.5, 34.5, 1.3, 11.3)]
    obs = [wall_part(f"_wall{i}", *b) for i, b in enumerate(walls)]
    to_px = setup("front", (19.0, 6.3), 36.0, (1600, 600))
    for anchored in (False, True):
        project(obs, anchored)
        p = os.path.join(TMP, f"wall_{int(anchored)}.png")
        render(p)
        lines, circles = [], []
        for x0, x1, z0, z1 in walls:
            for k in range(-2, 6):
                for r in rows:   # course joints: before z = (1 - r) spr + k spr from z 0; after z = z1 - r spr - k spr
                    z = (1 - r) * spr + k * spr if not anchored else z1 - r * spr - k * spr
                    if z0 <= z <= z1:
                        lines.append([*to_px(x0, z), *to_px(x1, z)])
            circles.append(list(to_px(x0, z1) if anchored else to_px(0, 0)))
        panels.append(dict(img=p, lines=lines, circles=circles, wide=True,
                           label=("AFTER" if anchored else "BEFORE") + " - Ashlar wall, two parts (18 and 13 studs): course joints "
                           "(orange), texture origin (cyan) = " + ("each part's top-left" if anchored else "the asset origin")))
    for o in obs:
        bpy.data.objects.remove(o)
    # --- plaza sector from above
    pl = load_plaza()
    pts = [o.matrix_world @ Vector(c) for o in pl for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)]) / C.STUD
    hi = Vector([max(p[i] for p in pts) for i in range(3)]) / C.STUD
    to_px = setup("top", ((lo.x + hi.x) / 2, (lo.y + hi.y) / 2), (hi.x - lo.x) * 1.05, (1200, 1200))
    sf = next(o for o in pl if o["l2_material"] == "StoneFace")
    sx0 = min(v.co.x for v in sf.data.vertices) / C.STUD
    sy1 = max(v.co.y for v in sf.data.vertices) / C.STUD
    sp = M.SPEC["StoneFace"]["studs_per_repeat"]
    for anchored in (False, True):
        project(pl, anchored)
        p = os.path.join(TMP, f"plaza_{int(anchored)}.png")
        render(p)
        ox, oy = (sx0, sy1) if anchored else (0.0, 0.0)
        lines = []
        for k in range(-12, 13):
            x, y = ox + k * sp, oy + k * sp
            if lo.x <= x <= hi.x:
                lines.append([*to_px(x, lo.y), *to_px(x, hi.y)])
            if lo.y <= y <= hi.y:
                lines.append([*to_px(lo.x, y), *to_px(hi.x, y)])
        panels.append(dict(img=p, lines=lines, circles=[list(to_px(ox, oy))], wide=False,
                           label=("AFTER" if anchored else "BEFORE") + " - PlazaSector_A from above: StoneFace tile edges "
                           "(orange, 12 studs) from " + ("the part's (min x, max y) corner" if anchored else "the asset origin") + " (cyan)"))
    with open(os.path.join(TMP, "marks.json"), "w") as f:
        json.dump(panels, f)
    print("rendered", TMP)


def compose():
    from PIL import Image, ImageDraw, ImageFont
    panels = json.load(open(os.path.join(TMP, "marks.json")))
    font = ImageFont.load_default(size=22)
    W, wall_h, pw = 1600, 600, 800
    sheet = Image.new("RGB", (W, 2 * (wall_h + 40) + pw + 70), (238, 230, 234))
    dr = ImageDraw.Draw(sheet)
    y, x = 0, 0
    for p in panels:
        im = Image.open(p["img"]).convert("RGB")
        d = ImageDraw.Draw(im)
        for l in p["lines"]:
            d.line(l, fill=(255, 140, 0), width=3)
        for cx, cy in p["circles"]:
            d.ellipse([cx - 10, cy - 10, cx + 10, cy + 10], outline=(0, 200, 230), width=5)
        if p["wide"]:
            dr.text((10, y + 8), p["label"], fill=(60, 40, 64), font=font)
            sheet.paste(im, (0, y + 40))
            y += wall_h + 40
        else:
            words = p["label"].split(" - ")
            dr.text((x + 10, y + 6), words[0], fill=(60, 40, 64), font=font)
            dr.text((x + 10, y + 34), words[1], fill=(60, 40, 64), font=ImageFont.load_default(size=15))
            sheet.paste(im.resize((pw, pw)), (x, y + 70))
            x += pw
    sheet.save(OUT)
    os.makedirs(PASS8, exist_ok=True)
    shutil.copy(OUT, os.path.join(PASS8, "anchor_check.png"))
    shutil.rmtree(TMP)
    print("wrote", OUT)


if bpy:
    main()
else:
    compose()

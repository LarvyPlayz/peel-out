"""Meld kit in use: a test corner from pilot assets (House_B front wall on PlazaSector_A paving, a Balustrade end
running up to the wall, a skywater channel across the front), rendered twice from the same camera under the lantern-hour
beauty light: bare, and dressed with the meld kit (foot skirts, corner skirt, moss pads, root-over, channel kerbs + end,
vine drape, trim course, rubble). Every meld piece is placed by ray-casting the real wall / rail faces, so the flush
backs and bottoms are tested, not assumed. Reads the .blend copies l2_mat.run() saves; run the asset scripts first.
    blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_meld_inuse.py
    python src/art/blender/l2_meld_inuse.py --sheet          (side-by-side sheet, system Python + Pillow)
Writes assets/preview/lobby2/meld_in_use_{bare,dressed}.png -> meld_in_use.png (+ docs/.../pass5/)."""
import os, sys, math
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
OUT = os.path.join(ROOT, "assets", "preview", "lobby2")
PASS5 = os.path.join(ROOT, "docs", "art-revamp2", "shots", "blender", "pass8")


def sheet():
    import shutil
    from PIL import Image, ImageDraw, ImageFont
    a, b = (Image.open(os.path.join(OUT, f"meld_in_use_{k}.png")).convert("RGB") for k in ("bare", "dressed"))
    out = Image.new("RGB", (a.width + b.width + 30, a.height + 20), (236, 226, 230))
    out.paste(a, (10, 10))
    out.paste(b, (a.width + 20, 10))
    d = ImageDraw.Draw(out)
    f = ImageFont.load_default(size=28)
    for x, t in ((10, "bare: pilot assets only"), (a.width + 20, "dressed: meld kit (S15)")):
        d.rectangle((x, 10, x + d.textlength(t, font=f) + 16, 48), fill=(60, 40, 64))
        d.text((x + 8, 13), t, fill=(255, 240, 230), font=f)
    p = os.path.join(OUT, "meld_in_use.png")
    out.save(p)
    os.makedirs(PASS5, exist_ok=True)
    shutil.copy(p, os.path.join(PASS5, "meld_in_use.png"))
    print("wrote", p)


if "--sheet" in sys.argv:
    sheet()
    sys.exit(0)

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector
import common as C
import l2_mat as M

S = C.s
PILOT = [("L2_PlazaSector_A", (0, 2, 120)), ("L2_PlazaSector_A", (0, 2, 180)), ("L2_PlazaSector_A", (0, 2, 240)),
         ("L2_House_B", (10, 40, 0))]
objs, meld = [], []


def load(name, at=(0, 0, 0), yaw=0.0, is_meld=False):
    """Link the parts of `name` from its lineup .blend at `at` (studs), yaw deg. Meld pieces are copied per use."""
    lib = getattr(load, "cache", {})
    load.cache = lib
    if name not in lib:
        with bpy.data.libraries.load(os.path.join(M.BLEND, name + ".blend")) as (src, dst):
            dst.objects = [n for n in src.objects if n.startswith(name + "__")]
        lib[name] = dst.objects
    out = []
    for o in lib[name]:
        c = o.copy() if o.users_collection else o
        bpy.context.scene.collection.objects.link(c)
        c.location = Vector(at) * C.STUD
        c.rotation_euler = (0, 0, math.radians(yaw))
        out.append(c)
        (meld if is_meld else objs).append(c)
    bpy.context.view_layer.update()
    return out


def hit(origin, direction):
    """First surface hit (studs) along a ray from origin (studs), ignoring meld pieces."""
    dg = bpy.context.evaluated_depsgraph_get()
    for o in meld:
        o.hide_viewport = True
    bpy.context.view_layer.update()
    ok, loc, n, _, ob, _ = bpy.context.scene.ray_cast(dg, Vector(origin) * C.STUD, Vector(direction).normalized())
    for o in meld:
        o.hide_viewport = False
    assert ok, f"no hit from {origin} along {direction}"
    return loc / C.STUD, ob.name


def water(x0, x1, y0, y1, z1=0.4):
    """Skywater strip (emissive Water part) lying in the channel."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((S(x0 if v.co.x < 0 else x1), S(y0 if v.co.y < 0 else y1), S(0.02 if v.co.z < 0 else z1)))
    me = bpy.data.meshes.new("Skywater__Water")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("Skywater__Water", me)
    bpy.context.scene.collection.objects.link(ob)
    col = me.color_attributes.new(C.VC_ATTR, "FLOAT_COLOR", "CORNER")
    for li, d in enumerate(col.data):
        z = me.vertices[me.loops[li].vertex_index].co.z
        d.color = (*(C._srgb("#7FF0E0") if z > S(0.1) else C._srgb("#2FB7C4")), 1)
    ob["l2_material"] = "Water"
    me.materials.append(M.preview_material("Water", emit=0.9))
    objs.append(ob)
    return ob


def main():
    C.reset()
    for nm, (x, y, yaw) in PILOT:
        load(nm, (x, y, 0), yaw)
    # the house: front wall (door, -Y) and its door-free +X side wall, measured
    wall_y = hit((4, 0, 1.2), (0, 1, 0))[0].y
    side_x = hit((70, 45, 1.2), (-1, 0, 0))[0].x
    back_y = hit((side_x - 3, 100, 1.2), (0, -1, 0))[0].y
    print("front y", round(wall_y, 2), "side x", round(side_x, 2), "back y", round(back_y, 2))
    # balustrade runs +X away from the side wall near the back corner (concave face toward the camera, -Y)
    bal = load("L2_Balustrade", (0, 0, 0), 0)
    bx = min((o.matrix_world @ Vector(c)).x for o in bal for c in o.bound_box) / C.STUD
    for o in bal:
        o.location = Vector((S(side_x - bx + 0.05), S(back_y - 2.0), 0))
    bpy.context.view_layer.update()
    rail_y = hit((side_x + 1.0, back_y - 20, 0.5), (0, 1, 0))[0].y      # the end pier's -Y face at the wall
    for o in bal:   # move it back so corner arm (6) + one straight skirt (12) end exactly at the front corner
        o.location.y += S(wall_y + 18.0 - rail_y)
    bpy.context.view_layer.update()
    rail_y = hit((side_x + 1.0, back_y - 20, 0.5), (0, 1, 0))[0].y
    # window box on the side wall: lowest height where something stands proud of the wall at mid-depth
    ym = (wall_y + back_y) / 2
    box_z = min(z / 5 for z in range(30, 75) if hit((side_x + 6, ym, z / 5), (-1, 0, 0))[0].x > side_x + 0.4)
    print("rail face y", round(rail_y, 2))
    # skywater channel 2.4 wide along Y, 9 studs off the side wall, closed near the rail, running off toward -Y
    xc = side_x + 9.0
    y_end = rail_y - 2.6
    y_open = wall_y - 10.0
    water(xc - 1.2, xc + 1.2, y_open, y_end + 1.2)

    # ---- meld kit ----
    load("L2_FootSkirt_B", (side_x, rail_y, 0), 0, True)                  # inside corner: rail face + side wall
    load("L2_FootSkirt_A", (side_x, rail_y - 12.0, 0), 90, True)          # on along the side wall (back -> -X)
    load("L2_TrimCourse", (side_x, rail_y - 12.0, 2.0), 90, True)         # band course capping the skirt
    load("L2_RubbleCluster", (side_x + 1.9, wall_y - 1.4, 0), 160, True)  # the outer corner
    print("window box bottom", box_z)
    load("L2_VineDrape_B", (side_x, ym, box_z + 0.3 - 8.0), 90, True)   # trails down from under the window box
    y = y_end - 1.0
    while y - 8.0 >= y_open - 0.01:
        load("L2_ChannelKerb", (xc + 1.2, y - 4.0, 0), 90, True)           # channel on its -X side
        load("L2_ChannelKerb", (xc - 1.2, y - 4.0, 0), -90, True)          # channel on its +X side
        y -= 8.0
    load("L2_ChannelKerb_End", (xc, y_end, 0), 180, True)
    load("L2_RootOver_A", (xc - 1.6, rail_y - 15.0, 0), -8, True)          # crawls over the near kerb
    load("L2_MossPatch_B", (side_x + 4.2, rail_y - 18.5, 0), 25, True)
    load("L2_MossPatch_A", (xc + 4.5, y_end - 3.0, 0), -30, True)
    load("L2_MossPatch_C", (xc + 6.0, wall_y - 4.0, 0), 70, True)

    frame = C._box_obj("_Frame", (S(side_x - 5), S(wall_y - 8), 0), (S(xc + 8), S(rail_y + 3), S(11)), "#000000")
    frame.hide_render = True
    every = objs + meld
    view = (42, 26)
    for o in meld:
        o.hide_render = True
    M.render_beauty(os.path.join(OUT, "meld_in_use_bare.png"), every, view=view, char=False, frame=frame)
    for o in meld:
        o.hide_render = False
    M.render_beauty(os.path.join(OUT, "meld_in_use_dressed.png"), every, view=view, char=False, frame=frame)
    print("rendered bare + dressed")


main()

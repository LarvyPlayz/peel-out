"""Pass 14 lineup: the ride props assembled as used + existing kit pieces for comparison, same rig as
l2_new_b_lineup.py (render_beauty view (20, 16), 3200 x 1200, block figure). Reads the .blend copies l2_mat.run saves
(run l2_rides_zip / _rail / _ribbon first). Also renders rides_4sides_top.png: ZipMast, RibbonPost + Arm and the rail
assembly from front / back / left / right / top (tiles composed + labelled by system python with PIL).
    blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_rides_lineup.py"""
import os, sys, math, json, subprocess, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Matrix, Vector
import common as C
import l2_mat as M
import l2_rides_util as R

RAD = math.radians
ZIP_PITCH = math.degrees(math.atan2(8.0, 22.5))          # mast anchor (0,-3,14) -> end stop anchor (0,-25.5,6)
ZIP_LEN = math.hypot(8.0, 22.5)


def T(x=0, y=0, z=0, pitch=0, yaw=0):
    """Blender-stud placement: pitch (deg, +ve lowers the -Y end) about X, then yaw about Z."""
    return Matrix.Translation(Vector((x, y, z))) @ Matrix.Rotation(RAD(yaw), 4, "Z") @ Matrix.Rotation(RAD(pitch), 4, "X")


def zip_group():
    d = Vector((0, -math.cos(RAD(ZIP_PITCH)), -math.sin(RAD(ZIP_PITCH))))
    a = Vector((0, -3, 14))
    g = [("L2_ZipMast", T()), ("L2_ZipEndStop", T(0, -27, 0))]
    g += [("L2_ZipRope_8", T(*(a + d * 8 * i), pitch=ZIP_PITCH)) for i in range(3)]
    p = a + d * ZIP_LEN * 0.38
    g.append(("L2_ZipTrolley", T(*p, pitch=ZIP_PITCH)))
    return g


def rail_group():
    zr = 6.9                                   # riding line on RailPost_6 (top 6.0)
    g = [("L2_RailEnd", T(0, 0, zr, yaw=180)), ("L2_Rail_12", T(0, 0, zr)), ("L2_Rail_12", T(0, -12, zr))]
    g += [("L2_RailPost_6", T(0, -y, zr - 0.9)) for y in (2.0, 12.0, 23.0)]
    y3, z3 = -24.0, zr
    g.append(("L2_Rail_12", T(0, y3, z3, pitch=10)))
    ye, ze = y3 - 12 * math.cos(RAD(10)), z3 - 12 * math.sin(RAD(10))
    g.append(("L2_RailEnd", T(0, ye, ze, pitch=10)))
    g.append(("L2_RailPost_6", T(0, ye + 1.2, ze - 0.9 + 1.2 * math.tan(RAD(10)))))   # planted 1.9 deeper (kerb in game)
    g.append(("L2_RailPost", T(-2.6, -18.0, 3.0)))                                        # the short post on its own
    return g


def ribbon_group(yaw=0):
    return [("L2_RibbonPost", T(yaw=yaw)), ("L2_RibbonArm", T(0, 0, 10.5, yaw=yaw))]


def load(name, mat):
    path = os.path.join(M.BLEND, name + ".blend")
    if not os.path.exists(path):
        print("[skip] no blend for", name)
        return []
    with bpy.data.libraries.load(path) as (src, dst):
        dst.objects = [n for n in src.objects if n.startswith(name + "__")]
    out = []
    for o in dst.objects:
        bpy.context.scene.collection.objects.link(o)
        o.matrix_world = Matrix.Diagonal((C.STUD, C.STUD, C.STUD, 1)) @ mat @ Matrix.Diagonal((1 / C.STUD,) * 3 + (1,)) @ o.matrix_world
        out.append(o)
    return out


def place(group, G):
    objs = []
    for name, m in group:
        objs += load(name, G @ m)
    return objs


def lineup():
    C.reset()
    objs = []
    objs += place(zip_group(), T(0, 6, 0, yaw=90))       # rope runs along +X
    objs += place(rail_group(), T(40, 2, 0, yaw=90))
    objs += place(ribbon_group(150), T(92, 4, 0))
    skipped = []
    for name, (x, z) in {"L2_KiteMast": (110, 0), "L2_LanternMast": (124, 0), "L2_DeckRail": (134, 0),
                         "L2_BarRung": (142, 8), "L2_GrappleRing": (152, 8), "L2_LaunchHoop": (166, 7)}.items():
        o = load(name, T(x, 4, z))
        (objs.extend(o) if o else skipped.append(name))
    bpy.context.view_layer.update()
    out = os.path.join(R.PASS, "lineup_rides.png")
    M.render_beauty(out, objs, view=(20, 16), char=True, size=(3200, 1200), margin=1.02)
    print("wrote", out, "skipped:", skipped)


def four_sides():
    tiles = os.path.join(tempfile.gettempdir(), "rides4")
    os.makedirs(tiles, exist_ok=True)
    groups = [("ZipMast", [("L2_ZipMast", T())]), ("RibbonPost + RibbonArm", ribbon_group()),
              ("Rail assembly", rail_group())]
    views = [("front (-Y)", (0, 10)), ("back (+Y)", (180, 10)), ("left (-X)", (270, 10)), ("right (+X)", (90, 10)),
             ("top", (0, 89.5))]
    rows = []
    for gname, g in groups:
        C.reset()
        objs = place(g, T())
        bpy.context.view_layer.update()
        row = []
        for vname, v in views:
            p = os.path.join(tiles, f"{gname[:4]}_{v[0]}_{int(v[1])}.png")
            M.render_beauty(p, objs, view=v, char=v[1] < 80, size=(560, 560), margin=1.1)
            row.append([p, vname])
        rows.append([gname, row])
    spec = os.path.join(tiles, "spec.json")
    json.dump({"rows": rows, "out": os.path.join(R.PASS, "rides_4sides_top.png")}, open(spec, "w"))
    code = ("import json,sys\nfrom PIL import Image, ImageDraw, ImageFont\ns=json.load(open(sys.argv[1]))\n"
            "W,L=560,40\nim=Image.new('RGB',(W*5,(W+L)*len(s['rows'])),(40,36,52))\nd=ImageDraw.Draw(im)\n"
            "try:\n f=ImageFont.truetype('arial.ttf',22)\nexcept Exception:\n f=ImageFont.load_default()\n"
            "for r,(g,row) in enumerate(s['rows']):\n for c,(p,v) in enumerate(row):\n"
            "  im.paste(Image.open(p).convert('RGB'),(c*W,r*(W+L)+L))\n  d.text((c*W+10,r*(W+L)+8),g+' - '+v,fill=(240,232,220),font=f)\n"
            "im.save(s['out'])\nprint('wrote',s['out'])\n")
    subprocess.run(["python", "-c", code, spec], check=True)


os.makedirs(R.PASS, exist_ok=True)
if os.environ.get("RIDES_PART", "") in ("", "lineup"):
    lineup()
if os.environ.get("RIDES_PART", "") in ("", "4sides"):
    four_sides()

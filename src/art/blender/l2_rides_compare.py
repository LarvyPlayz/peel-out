"""Pass 15: fixed-camera BEFORE | AFTER shots for the three ride fixes (rail band, ribbons, candy rope) + the rail run-up
view. Lantern-hour lighting from l2_mat.render_beauty, but the camera is placed by hand (perspective) so before and
after match exactly. BEFORE blends come from $RIDES_BEFORE (copies of the pass-14 .blend files); everything else from
the current lineup blends. Composes <fix>_before_after.png into shots/blender/pass15 with system python + PIL.
    RIDES_BEFORE=<dir> blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_rides_compare.py"""
import os, sys, math, json, subprocess, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import common as C
import l2_mat as M
import l2_rides_util as R
from l2_rides_lineup import T, place

BEFORE = os.environ["RIDES_BEFORE"]
CHANGED = {"L2_Rail_12", "L2_RailEnd", "L2_RibbonArm", "L2_ZipRope_8"}
_cam = {}


class _Render:
    def render(self, **kw):                     # put the camera where we want it, then render
        cam = bpy.context.scene.camera
        cam.data.type, cam.data.lens, cam.data.clip_end = "PERSP", _cam["lens"], 2000
        cam.location = Vector(_cam["eye"]) * C.STUD
        cam.rotation_euler = (Vector(_cam["at"]) - Vector(_cam["eye"])).to_track_quat("-Z", "Y").to_euler()
        return bpy.ops.render.render(**kw)


class _Ops:
    def __getattr__(self, k):
        return _Render() if k == "render" else getattr(bpy.ops, k)


class _Bpy:
    def __getattr__(self, k):
        return _Ops() if k == "ops" else getattr(bpy, k)


M.bpy = _Bpy()                                   # only l2_mat sees the proxy; scene / data are the real ones


def shot(path, group, eye, at, lens=50, before=False, char=False, size=(1400, 900)):
    C.reset()
    blend = M.BLEND
    objs = []
    for name, m in group:
        M.BLEND = BEFORE if before and name in CHANGED else blend
        objs += place([(name, m)], T())
    M.BLEND = blend
    bpy.context.view_layer.update()
    _cam.update(eye=eye, at=at, lens=lens)
    M.render_beauty(path, objs, view=(20, 16), char=char, size=size)


def rail_run():
    zr = 3.9                                     # riding line on the 3-stud posts
    g = [("L2_RailEnd", T(0, 0, zr, yaw=180)), ("L2_Rail_12", T(0, 0, zr)), ("L2_Rail_12", T(0, -12, zr)),
         ("L2_RailEnd", T(0, -24, zr))]
    g += [("L2_RailPost", T(0, -y, zr - 0.9)) for y in (2.0, 12.0, 22.0)]
    return g


a = math.radians(20)                             # run-up: 30 studs back from the rail start, 20 deg off the rail axis
RUN = dict(eye=(30 * math.sin(a), 30 * math.cos(a), 5.0), at=(0, -6, 3.4), lens=50)
SHOTS = {
    "rail": (rail_run(), RUN, False),
    "ribbon": ([("L2_RibbonPost", T()), ("L2_RibbonArm", T(0, 0, 10.5, yaw=-60))], dict(eye=(-4, 22, 9.5), at=(-2.5, 0, 8.6),
                                                                                    lens=40), False),
    "rope": ([("L2_ZipRope_8", T(0, -8 * i, 6)) for i in range(3)] + [("L2_ZipTrolley", T(0, -13, 6))],
             dict(eye=(9, 4, 4.5), at=(0, -11, 5.2), lens=40), False),
}
tmp = os.path.join(tempfile.gettempdir(), "rides15")
os.makedirs(tmp, exist_ok=True)
pairs = []
for key, (g, cam, char) in SHOTS.items():
    b, f = os.path.join(tmp, key + "_before.png"), os.path.join(tmp, key + "_after.png")
    shot(b, g, before=True, char=char, **cam)
    shot(f, g, before=False, char=char, **cam)
    pairs.append([b, f, os.path.join(R.PASS, f"{key}_before_after.png")])
    if key == "rail":
        shot(os.path.join(R.PASS, "rail_runup_view.png"), g, size=(1600, 900), **cam)
spec = os.path.join(tmp, "spec.json")
json.dump(pairs, open(spec, "w"))
code = ("import json,sys\nfrom PIL import Image, ImageDraw, ImageFont\n"
        "try:\n f=ImageFont.truetype('arial.ttf',34)\nexcept Exception:\n f=ImageFont.load_default()\n"
        "for b,a,out in json.load(open(sys.argv[1])):\n A,B=Image.open(b).convert('RGB'),Image.open(a).convert('RGB')\n"
        " im=Image.new('RGB',(A.width*2+12,A.height),(30,26,40))\n im.paste(A,(0,0)); im.paste(B,(A.width+12,0))\n"
        " d=ImageDraw.Draw(im)\n for x,t in ((16,'BEFORE (pass 14)'),(A.width+28,'AFTER (pass 15)')):\n"
        "  d.text((x+2,14),t,fill=(0,0,0),font=f); d.text((x,12),t,fill=(250,244,230),font=f)\n"
        " im.save(out); print('wrote',out)\n")
subprocess.run(["python", "-c", code, spec], check=True)

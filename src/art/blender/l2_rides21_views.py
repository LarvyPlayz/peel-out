"""Pass 21 renders (pinwheel: compact swirl inside the grab circle, arms + forks unchanged) into shots/blender/pass21:
pinwheel_three_way.png (front: pass 18 | pass 20 | pass 21, wheel_9 on the post; blends from assets/preview/lobby2/
blend_pass18, blend_pass20, blend), pinwheel_6views.png, pinwheel_rider.png, pinwheel_edge_on_40.png, pinwheel12_front.png
(R 12 wheel on the post + rider on the bottom bar), lineup_rides2.png (pass-18 rig). Run the builder first.
    RIDES21_PART=three|rider|edge|six|front12|lineup (default all)  blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_rides21_views.py"""
import os, sys, json, subprocess
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.environ["RIDES2_PART"] = os.environ["RIDES18_PART"] = os.environ["RIDES20_PART"] = "none"   # import helpers, no renders
import bpy
import common as C
import l2_mat as M
import l2_rides2_util as R2
import l2_rides2_views as V
import l2_rides18_views as V18
import l2_rides20_views as V20
from l2_rides_lineup import T, place

R2.PASS = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "pass21")
PART = os.environ.get("RIDES21_PART", "")
HUB, PIN, TMP = V.HUB, V.PINWHEEL, V18.TMP
FRONT = dict(eye=(HUB[0] + 42, 0, 14.0), at=(0, 0, 13.0), lens=35)


def load(folder, pin=PIN):
    C.reset()
    blend = M.BLEND
    objs = []
    for name, m in pin:
        M.BLEND = os.path.join(M.PREV2, folder) if name.startswith("L2_PinwheelWheel") else blend
        objs += place([(name, m)], T())
    M.BLEND = blend
    bpy.context.view_layer.update()
    return objs


def three_way():
    paths = []
    for folder in ("blend_pass18", "blend_pass20", "blend"):
        p = os.path.join(TMP, f"three_{folder}.png")
        R2.shot(p, load(folder), **FRONT)
        paths.append(p)
    spec = os.path.join(TMP, "spec21.json")
    json.dump([paths, ["pass 18", "pass 20", "pass 21"], os.path.join(R2.PASS, "pinwheel_three_way.png")], open(spec, "w"))
    code = ("import json,sys\nfrom PIL import Image, ImageDraw, ImageFont\n"
            "try:\n f=ImageFont.truetype('arial.ttf',34)\nexcept Exception:\n f=ImageFont.load_default()\n"
            "ps,ls,out=json.load(open(sys.argv[1]))\nI=[Image.open(p).convert('RGB') for p in ps]\nw,h=I[0].size\n"
            "im=Image.new('RGB',(w*3+24,h),(30,26,40))\nd=ImageDraw.Draw(im)\n"
            "for k,(a,t) in enumerate(zip(I,ls)):\n x=k*(w+12); im.paste(a,(x,0))\n"
            " d.text((x+18,14),t,fill=(0,0,0),font=f); d.text((x+16,12),t,fill=(250,244,230),font=f)\n"
            "im.save(out); print('wrote',out)\n")
    subprocess.run(["python", "-c", code, spec], check=True)


def front12():
    pin = [("L2_PinwheelPost", T()), ("L2_PinwheelWheel_12", T(*HUB))]
    objs = load("blend", pin) + V20.rider((HUB[0], 0, HUB[2] - 12), 180)
    R2.shot(os.path.join(R2.PASS, "pinwheel12_front.png"), objs, eye=(HUB[0] + 48, 0, 13.0), at=(0, 0, 12.0), lens=35)


os.makedirs(R2.PASS, exist_ok=True)
for p, fn in (("three", three_way), ("rider", V20.rider_views), ("edge", V20.edge_on), ("six", V18.six),
              ("front12", front12), ("lineup", V.lineup)):
    if PART in ("", p):
        fn()

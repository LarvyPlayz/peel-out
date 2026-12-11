"""Pass 22 renders (pinwheel FINAL: riding plane = hub / arms / forks / bars, full swirl on its own plane 2.6 out, away
from the post) into shots/blender/pass22: pinwheel_four_way.png (front from the swirl's face side: pass 18 | 20 | 21 | 22,
wheel_9 on the post; blends from assets/preview/lobby2/blend_pass18, _pass20, _pass21, blend), pinwheel_6views.png,
pinwheel_rider.png (rider at the bottom bar and at the top bar, front | side), pinwheel_edge_on_40.png, pinwheel12_front.png.
Run the builder first.
    RIDES22_PART=four|rider|edge|six|front12 (default all)  blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_rides22_views.py"""
import os, sys, json, subprocess
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.environ["RIDES2_PART"] = os.environ["RIDES18_PART"] = os.environ["RIDES20_PART"] = os.environ["RIDES21_PART"] = "none"
import common as C
import l2_rides2_util as R2
import l2_rides2_views as V
import l2_rides18_views as V18
import l2_rides20_views as V20
import l2_rides21_views as V21

R2.PASS = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "pass22")
PART = os.environ.get("RIDES22_PART", "")
HUB, TMP = V.HUB, V18.TMP


def strip(paths, labels, out):
    spec = os.path.join(TMP, "spec22.json")
    json.dump([paths, labels, out], open(spec, "w"))
    code = ("import json,sys\nfrom PIL import Image, ImageDraw, ImageFont\n"
            "try:\n f=ImageFont.truetype('arial.ttf',34)\nexcept Exception:\n f=ImageFont.load_default()\n"
            "ps,ls,out=json.load(open(sys.argv[1]))\nI=[Image.open(p).convert('RGB') for p in ps]\nw,h=I[0].size\n"
            "im=Image.new('RGB',(w*len(I)+12*(len(I)-1),h),(30,26,40))\nd=ImageDraw.Draw(im)\n"
            "for k,(a,t) in enumerate(zip(I,ls)):\n x=k*(w+12); im.paste(a,(x,0))\n"
            " d.text((x+18,14),t,fill=(0,0,0),font=f); d.text((x+16,12),t,fill=(250,244,230),font=f)\n"
            "im.save(out); print('wrote',out)\n")
    subprocess.run(["python", "-c", code, spec], check=True)


def four_way():
    paths = []
    for folder in ("blend_pass18", "blend_pass20", "blend_pass21", "blend"):
        p = os.path.join(TMP, f"four_{folder}.png")
        R2.shot(p, V21.load(folder), **V21.FRONT)          # eye at +X: the swirl's face side (away from the post)
        paths.append(p)
    strip(paths, ["pass 18", "pass 20", "pass 21", "pass 22"], os.path.join(R2.PASS, "pinwheel_four_way.png"))


def rider_views():
    """Dummy at the bottom bar and at the top bar (upright body hangs from the bar; at the top it points down to the hub)."""
    paths = []
    for tag, z in (("bottom", HUB[2] - 9), ("top", HUB[2] + 9)):
        objs = V21.load("blend") + V20.rider((HUB[0], 0, z), 180)
        a, b = os.path.join(TMP, f"r22_{tag}_front.png"), os.path.join(TMP, f"r22_{tag}_side.png")
        R2.shot(a, objs, eye=(HUB[0] + 1.5, -14, z + 1.5), at=(HUB[0], 0, z), lens=40, size=(1000, 1000))
        R2.shot(b, objs, eye=(HUB[0] + 15, -2.0, z + 1.0), at=(HUB[0], 0, z), lens=40, size=(1000, 1000))
        paths += [a, b]
    strip(paths, ["bottom bar: front", "bottom: side (+X)", "top bar: front", "top: side (+X)"],
          os.path.join(R2.PASS, "pinwheel_rider.png"))


def front12():
    pin = [("L2_PinwheelPost", V21.T()), ("L2_PinwheelWheel_12", V21.T(*HUB))]
    objs = V21.load("blend", pin) + V20.rider((HUB[0], 0, HUB[2] - 12), 180)
    R2.shot(os.path.join(R2.PASS, "pinwheel12_front.png"), objs, eye=(HUB[0] + 48, 0, 13.0), at=(0, 0, 12.0), lens=35)


os.makedirs(R2.PASS, exist_ok=True)
for p, fn in (("four", four_way), ("rider", rider_views), ("edge", V20.edge_on), ("six", V18.six), ("front12", front12)):
    if PART in ("", p):
        fn()

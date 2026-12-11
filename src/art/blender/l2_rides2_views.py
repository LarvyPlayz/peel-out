"""Pass 16/17 renders (shots/blender/pass17 since pass 17; R2.PASS): six-view sheets with the grey 5-stud dummy (pinwheel, glide kite, gantry),
lineup_rides2.png (new assets beside the existing ride kit, same rig as pass 15's lineup: render_beauty view (20, 16),
3200 x 1200), pinwheel_runup_view.png (60 studs from the hub, eye 5, 25 deg off the wheel axis, player FOV) and the
pass-17 BEFORE | AFTER pairs (fixed cameras; BEFORE blends from assets/preview/lobby2/blend_pass16). Reads the .blend
copies l2_mat.run saves, so run the l2_rides2_*.py builders (and l2_rides2_fixes.py) first.
    RIDES2_PART=six|lineup|runup|ba (default all)  blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_rides2_views.py"""
import os, sys, math, json, subprocess, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.environ["RIDES_PART"] = "none"                 # import the pass-14 lineup helpers without rendering
import bpy
import common as C
import l2_mat as M
import l2_rides2_util as R2
from l2_rides_lineup import T, place

PART = os.environ.get("RIDES2_PART", "")
HUB = (6.0, 0.0, 17.3)                            # Roblox (6, 17.3, 0)
PINWHEEL = [("L2_PinwheelPost", T()), ("L2_PinwheelWheel_9", T(*HUB))]
GANTRY_ROPE = [("L2_ZipRope_8", T(0, 12 - 8 * i, 14.0)) for i in range(3)]


def want(p):
    return PART in ("", p)


def six():
    sides = lambda f, b, l, r, q: [(f"front (az {f})", (f, 8)), (f"back (az {b})", (b, 8)), (f"left (az {l})", (l, 8)),
                                   (f"right (az {r})", (r, 8)), ("top", (0, 89.5)), ("three-quarter", (q, 18))]
    C.reset()
    R2.six_views("pinwheel", place(PINWHEEL, T()), sides(90, 270, 0, 180, 55), stand=(-3.5, -4.0, 0))
    C.reset()
    R2.six_views("glidekite", place([("L2_GlideKite", T())], T()), sides(180, 0, 270, 90, 150), hang=(0, 0, -6.0))
    C.reset()
    R2.six_views("gantry", place([("L2_ZipGantry_16", T())], T()), sides(0, 180, 270, 90, 35), stand=(0, -1.5, 0))


def lineup():
    C.reset()
    objs = []
    objs += place([("L2_ZipGantry_16", T())] + GANTRY_ROPE + [("L2_ZipTrolley", T(0, -5, 14.0))], T(0, 0, 0))
    objs += place([("L2_Rail_12", T(0, 0, 6.9)), ("L2_RailPost_6", T(0, -2, 6.0)), ("L2_RailPost_6", T(0, -10, 6.0))],
                  T(14, 0, 0, yaw=90))
    objs += place([("L2_RibbonPost", T(yaw=150)), ("L2_RibbonArm", T(0, 0, 10.5, yaw=150))], T(36, 2, 0))
    objs += place(PINWHEEL, T(52, 2, 0, yaw=-90))
    objs += place([("L2_PinwheelWheel_12", T(0, 0, 13.4))], T(76, 0, 0, yaw=-90))
    objs += place([("L2_GlideKite", T(0, 0, 8.0))], T(96, 0, 0, yaw=180))
    objs += place([("L2_KitePerch", T())], T(108, 0, 0))
    objs += place([("L2_ZipGantryStop_13", T())], T(120, 0, 0))
    objs += place([("L2_SailWall_26", T())], T(146, 4, 0))
    objs += place([("L2_DuckBeam_6", T())], T(172, 0, 0))
    bpy.context.view_layer.update()
    out = os.path.join(R2.PASS, "lineup_rides2.png")
    M.render_beauty(out, objs, view=(20, 16), char=True, size=(3200, 1200), margin=1.02)
    print("wrote", out)


def runup():
    C.reset()
    objs = place(PINWHEEL, T())
    a = math.radians(25)
    eye = (HUB[0] + 60 * math.cos(a), 60 * math.sin(a), 5.0)
    lens = 18 / math.tan(math.atan(math.tan(math.radians(35)) * 16 / 9))    # Roblox 70 deg vertical FOV at 16:9
    R2.shot(os.path.join(R2.PASS, "pinwheel_runup_view.png"), objs, eye=eye, at=HUB, lens=lens, size=(1600, 900),
            view=(70, 16))
    R2.shot(os.path.join(R2.PASS, "pinwheel_runup_view_zoom.png"), objs, eye=eye, at=HUB, lens=50, size=(1600, 900),
            view=(70, 16))


def before_after():
    """Pass 17 BEFORE | AFTER (BEFORE = the pass-16 blends kept in assets/preview/lobby2/blend_pass16)."""
    before = os.path.join(M.PREV2, "blend_pass16")
    a = math.radians(25)
    runup_eye = (HUB[0] + 60 * math.cos(a), 60 * math.sin(a), 5.0)
    player_lens = 18 / math.tan(math.atan(math.tan(math.radians(35)) * 16 / 9))
    kite = [("L2_GlideKite", T())]
    shots = {
        "C2_pinwheel_front": (PINWHEEL, {"L2_PinwheelWheel_9"}, dict(eye=(HUB[0] + 42, 0, 14.0), at=(0, 0, 13.0), lens=35)),
        "C2_pinwheel_runup": (PINWHEEL, {"L2_PinwheelWheel_9"}, dict(eye=runup_eye, at=HUB, lens=player_lens, size=(1600, 900),
                                                                     view=(70, 16))),
        "C4_kite_front": (kite, {"L2_GlideKite"}, dict(eye=(0, 34, 5.0), at=(0, 0, 4.5), lens=35)),
        "C4_kite_threequarter": (kite, {"L2_GlideKite"}, dict(eye=(-20, 24, 3.0), at=(0, -1, 4.5), lens=35)),
        "C3_kite_bar_40": (kite, {"L2_GlideKite"}, dict(eye=(14, -37, 2.0), at=(0, 0, 4.0), lens=player_lens,   # backlit, 40 studs
                                                         size=(1600, 900))),
        "C5_duckbeam": ([("L2_DuckBeam_6", T())], {"L2_DuckBeam_6"}, dict(eye=(4, 15, 5.5), at=(0, 0, 3.6), lens=35)),
    }
    tmp = os.path.join(tempfile.gettempdir(), "rides17_ba")
    os.makedirs(tmp, exist_ok=True)
    pairs = []
    for key, (g, changed, cam) in shots.items():
        paths = []
        for tag in ("before", "after"):
            C.reset()
            blend = M.BLEND
            objs = []
            for name, m in g:
                M.BLEND = before if tag == "before" and name in changed else blend
                objs += place([(name, m)], T())
            M.BLEND = blend
            dum = R2.dummy((0, 0, -6.0), hanging=True) if g is kite else []
            bpy.context.view_layer.update()
            p = os.path.join(tmp, f"{key}_{tag}.png")
            R2.shot(p, objs + dum, **cam)
            R2.drop(dum)
            paths.append(p)
        pairs.append(paths + [os.path.join(R2.PASS, f"{key}_before_after.png")])
    spec = os.path.join(tmp, "spec.json")
    json.dump(pairs, open(spec, "w"))
    code = ("import json,sys\nfrom PIL import Image, ImageDraw, ImageFont\n"
            "try:\n f=ImageFont.truetype('arial.ttf',34)\nexcept Exception:\n f=ImageFont.load_default()\n"
            "for b,a,out in json.load(open(sys.argv[1])):\n A,B=Image.open(b).convert('RGB'),Image.open(a).convert('RGB')\n"
            " im=Image.new('RGB',(A.width*2+12,A.height),(30,26,40))\n im.paste(A,(0,0)); im.paste(B,(A.width+12,0))\n"
            " d=ImageDraw.Draw(im)\n for x,t in ((16,'BEFORE (pass 16)'),(A.width+28,'AFTER (pass 17)')):\n"
            "  d.text((x+2,14),t,fill=(0,0,0),font=f); d.text((x,12),t,fill=(250,244,230),font=f)\n"
            " im.save(out); print('wrote',out)\n")
    subprocess.run(["python", "-c", code, spec], check=True)


os.makedirs(R2.PASS, exist_ok=True)
for p, fn in (("six", six), ("lineup", lineup), ("runup", runup), ("ba", before_after)):
    if want(p):
        fn()

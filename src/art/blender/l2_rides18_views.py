"""Pass 18 renders (one grab language: every ride is grabbed by the kite's solid-teal bar) into shots/blender/pass18:
BEFORE | AFTER for the pinwheel wheel, the zip trolley and the ribbon arm (BEFORE = pass-17 blends kept in
assets/preview/lobby2/blend_pass17), one AFTER rider view each (grey 5-stud dummy, root centre 0.28 below the bar centre,
upright, hands on the bar, chest against it; the head is drawn 3 wide = the widest avatar head), lineup_rides2.png
(same rig as pass 17) and pinwheel_6views.png. Run the builders first.
    RIDES18_PART=ba|rider|six|lineup (default all)  blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_rides18_views.py"""
import os, sys, math, json, subprocess, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.environ["RIDES2_PART"] = "none"                # import the pass-16/17 view helpers without rendering
import bpy
from mathutils import Matrix, Vector
import common as C
import l2_mat as M
import l2_rides2_util as R2
import l2_rides2_views as V
from l2_rides_lineup import T, place

PART = os.environ.get("RIDES18_PART", "")
HUB = V.HUB
PIN = V.PINWHEEL
ZIP = [("L2_ZipRope_8", T(0, 12 - 8 * i, 14.0)) for i in range(3)] + [("L2_ZipTrolley", T(0, 0, 14.0))]
RIB = [("L2_RibbonPost", T()), ("L2_RibbonArm", T(0, 0, 10.5, yaw=-60))]
TMP = os.path.join(tempfile.gettempdir(), "rides18")
os.makedirs(TMP, exist_ok=True)


def want(p):
    return PART in ("", p)


def rider(bar, yaw):
    """Grey dummy (studs): root centre 0.28 below `bar`, chest touching the bar (torso 1 deep, bar dia 0.6), arms
    forward to the bar at x +-1.5 (hands 3 apart), head 3 wide. yaw (deg about Z) turns its front from +Y."""
    parts = [((-1, -0.5, -3), (-0.05, 0.5, -1)), ((0.05, -0.5, -3), (1, 0.5, -1)), ((-1, -0.5, -1), (1, 0.5, 1)),
             ((-1.5, -0.6, 1), (1.5, 0.6, 2.2)),                                  # head, 3 wide (worst case)
             ((-2, -0.5, -0.22), (-1, 1.1, 0.78)), ((1, -0.5, -0.22), (2, 1.1, 0.78))]   # arms forward to the bar
    Mw = Matrix.Translation(Vector(bar)) @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Translation((0, -0.8, -0.28))
    S = Matrix.Diagonal((C.STUD,) * 3 + (1,))
    objs = []
    for i, (a, b) in enumerate(parts):
        o = C._box_obj(f"_Rider{i}", tuple(C.s(v) for v in a), tuple(C.s(v) for v in b), "#9A9AA2")
        o.matrix_world = S @ Mw @ S.inverted() @ o.matrix_world
        objs.append(o)
    return objs


def load(group, before=()):
    C.reset()
    blend = M.BLEND
    objs = []
    for name, m in group:
        M.BLEND = os.path.join(M.PREV2, "blend_pass17") if name in before else blend
        objs += place([(name, m)], T())
    M.BLEND = blend
    bpy.context.view_layer.update()
    return objs


def compose_pairs(pairs):
    spec = os.path.join(TMP, "spec.json")
    json.dump(pairs, open(spec, "w"))
    code = ("import json,sys\nfrom PIL import Image, ImageDraw, ImageFont\n"
            "try:\n f=ImageFont.truetype('arial.ttf',34)\nexcept Exception:\n f=ImageFont.load_default()\n"
            "for b,a,out in json.load(open(sys.argv[1])):\n A,B=Image.open(b).convert('RGB'),Image.open(a).convert('RGB')\n"
            " im=Image.new('RGB',(A.width*2+12,A.height),(30,26,40))\n im.paste(A,(0,0)); im.paste(B,(A.width+12,0))\n"
            " d=ImageDraw.Draw(im)\n for x,t in ((16,'BEFORE (pass 17)'),(A.width+28,'AFTER (pass 18)')):\n"
            "  d.text((x+2,14),t,fill=(0,0,0),font=f); d.text((x,12),t,fill=(250,244,230),font=f)\n"
            " im.save(out); print('wrote',out)\n")
    subprocess.run(["python", "-c", code, spec], check=True)


SHOTS = {   # key: (group, changed asset, camera)
    "G1_pinwheel_front": (PIN, "L2_PinwheelWheel_9", dict(eye=(HUB[0] + 42, 0, 14.0), at=(0, 0, 13.0), lens=35)),
    "G1_pinwheel_bar": (PIN, "L2_PinwheelWheel_9", dict(eye=(HUB[0] + 9, -11, 21.0), at=(HUB[0], 0, HUB[2] + 6.5), lens=40)),
    "G2_trolley": (ZIP, "L2_ZipTrolley", dict(eye=(8, 7, 11.5), at=(0, 0, 11.4), lens=40)),
    "G3_ribbon": (RIB, "L2_RibbonArm", dict(eye=(-6, 24, 8.0), at=(-3.0, 0, 7.5), lens=40)),
}


def before_after():
    pairs = []
    for key, (g, changed, cam) in SHOTS.items():
        paths = []
        for tag in ("before", "after"):
            objs = load(g, {changed} if tag == "before" else ())
            p = os.path.join(TMP, f"{key}_{tag}.png")
            R2.shot(p, objs, **cam)
            paths.append(p)
        pairs.append(paths + [os.path.join(R2.PASS, f"{key}_before_after.png")])
    compose_pairs(pairs)


def rider_views():
    # wheel: the rider on the bottom bar (bar along X; rider faces along the tangent, -Y), seen three-quarter from the front
    bot = (HUB[0], 0, HUB[2] - 9)
    objs = load(PIN) + rider(bot, 180)
    R2.shot(os.path.join(R2.PASS, "G1_pinwheel_rider.png"), objs, eye=(HUB[0] + 5, -13, 10.5), at=(HUB[0], 0, 9.0), lens=35)
    # trolley: rider faces down the rope (-Y), looking back at the face: ropes beside the 3-wide head
    bar = (0, 0, 14.0 - 4.22)
    objs = load(ZIP) + rider(bar, 180)
    R2.shot(os.path.join(R2.PASS, "G2_trolley_rider.png"), objs, eye=(2.5, -14, 10.5), at=(0, 0, 10.6), lens=40)
    # ribbon arm: arm yaw -60, bar along the arm; rider faces along the tangent, chest on the bar
    a = math.radians(-60)
    tip = Matrix.Rotation(a, 3, "Z") @ Vector((0, -7, 0))
    bar = (tip.x, tip.y, 10.5 - 5.22)
    objs = load(RIB) + rider(bar, -60 + 90)
    R2.shot(os.path.join(R2.PASS, "G3_ribbon_rider.png"), objs, eye=(tip.x - 9, tip.y + 13, 8.5), at=(tip.x, tip.y, 7.0),
            lens=35)


def six():
    sides = lambda f, b, l, r, q: [(f"front (az {f})", (f, 8)), (f"back (az {b})", (b, 8)), (f"left (az {l})", (l, 8)),
                                   (f"right (az {r})", (r, 8)), ("top", (0, 89.5)), ("three-quarter", (q, 18))]
    C.reset()
    R2.six_views("pinwheel", place(PIN, T()), sides(90, 270, 0, 180, 55), stand=(-3.5, -4.0, 0))


os.makedirs(R2.PASS, exist_ok=True)
for p, fn in (("ba", before_after), ("rider", rider_views), ("six", six), ("lineup", V.lineup)):
    if want(p):
        fn()

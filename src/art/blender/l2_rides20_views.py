"""Pass 20 renders (pinwheel wheel rider envelope: fork, cloth clear of the face, edge-on curl) into shots/blender/pass20:
BEFORE | AFTER front and three-quarter (BEFORE = pass-18 blends kept in assets/preview/lobby2/blend_pass18),
pinwheel_rider.png (grey dummy on the bottom bar, root centre 0.28 below the bar centre, body straight under it, head 3 wide;
front of the rider | side), pinwheel_edge_on_40.png (camera in the wheel plane, 40 studs, eye height 5, Roblox 70 deg FOV),
pinwheel_6views.png and lineup_rides2.png (pass-18 rigs). Run the builder first.
    RIDES20_PART=ba|rider|edge|six|lineup (default all)  blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_rides20_views.py"""
import os, sys, math, json, subprocess
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.environ["RIDES18_PART"] = os.environ["RIDES2_PART"] = "none"   # import the pass-16/18 helpers without rendering
import bpy
from mathutils import Matrix, Vector
import common as C
import l2_mat as M
import l2_rides2_util as R2
import l2_rides2_views as V
import l2_rides18_views as V18
from l2_rides_lineup import T, place

R2.PASS = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "pass20")
PART = os.environ.get("RIDES20_PART", "")
HUB, PIN, TMP = V.HUB, V.PINWHEEL, V18.TMP
PLAYER_LENS = 18 / math.tan(math.atan(math.tan(math.radians(35)) * 16 / 9))   # Roblox 70 deg vertical FOV at 16:9


def load(before=False):
    C.reset()
    blend = M.BLEND
    objs = []
    for name, m in PIN:
        M.BLEND = os.path.join(M.PREV2, "blend_pass18") if before and name.startswith("L2_PinwheelWheel") else blend
        objs += place([(name, m)], T())
    M.BLEND = blend
    bpy.context.view_layer.update()
    return objs


def rider(bar, yaw):
    """Grey dummy (studs): root centre 0.28 below `bar`, body straight under it, hands at the bar 3 apart, head 3 wide."""
    parts = [((-1, -0.5, -3), (-0.05, 0.5, -1)), ((0.05, -0.5, -3), (1, 0.5, -1)), ((-1, -0.5, -1), (1, 0.5, 1)),
             ((-1.5, -0.6, 1), (1.5, 0.6, 2.2)),                                  # head, 3 wide (worst case)
             ((-1.5, -0.4, -0.2), (-1.0, 0.4, 0.75)), ((1.0, -0.4, -0.2), (1.5, 0.4, 0.75))]   # forearms up to the bar
    Mw = Matrix.Translation(Vector(bar)) @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Translation((0, 0, -0.28))
    S = Matrix.Diagonal((C.STUD,) * 3 + (1,))
    objs = []
    for i, (a, b) in enumerate(parts):
        o = C._box_obj(f"_Rider{i}", tuple(C.s(v) for v in a), tuple(C.s(v) for v in b), "#9A9AA2")
        o.matrix_world = S @ Mw @ S.inverted() @ o.matrix_world
        objs.append(o)
    return objs


def side_by_side(pairs, labels):
    spec = os.path.join(TMP, "spec20.json")
    json.dump([pairs, labels], open(spec, "w"))
    code = ("import json,sys\nfrom PIL import Image, ImageDraw, ImageFont\n"
            "try:\n f=ImageFont.truetype('arial.ttf',34)\nexcept Exception:\n f=ImageFont.load_default()\n"
            "pairs,(la,lb)=json.load(open(sys.argv[1]))\n"
            "for b,a,out in pairs:\n A,B=Image.open(b).convert('RGB'),Image.open(a).convert('RGB')\n"
            " im=Image.new('RGB',(A.width*2+12,A.height),(30,26,40))\n im.paste(A,(0,0)); im.paste(B,(A.width+12,0))\n"
            " d=ImageDraw.Draw(im)\n for x,t in ((16,la),(A.width+28,lb)):\n"
            "  d.text((x+2,14),t,fill=(0,0,0),font=f); d.text((x,12),t,fill=(250,244,230),font=f)\n"
            " im.save(out); print('wrote',out)\n")
    subprocess.run(["python", "-c", code, spec], check=True)


SHOTS = {
    "W_pinwheel_front": dict(eye=(HUB[0] + 42, 0, 14.0), at=(0, 0, 13.0), lens=35),
    "W_pinwheel_threequarter": dict(eye=(HUB[0] + 24, -26, 16.0), at=(HUB[0], 0, HUB[2]), lens=35),
}


def before_after():
    pairs = []
    for key, cam in SHOTS.items():
        paths = []
        for tag in ("before", "after"):
            p = os.path.join(TMP, f"{key}_{tag}.png")
            R2.shot(p, load(tag == "before"), **cam)
            paths.append(p)
        pairs.append(paths + [os.path.join(R2.PASS, f"{key}_before_after.png")])
    side_by_side(pairs, ["BEFORE (pass 18)", "AFTER (pass 20)"])


def rider_views():
    bot = (HUB[0], 0, HUB[2] - 9)                       # bottom bar; rider faces along the tangent (-Y)
    objs = load() + rider(bot, 180)
    a, b = os.path.join(TMP, "rider_front.png"), os.path.join(TMP, "rider_side.png")
    R2.shot(a, objs, eye=(HUB[0] + 1.5, -14, 11.0), at=(HUB[0], 0, 9.5), lens=40, size=(1000, 1000))
    R2.shot(b, objs, eye=(HUB[0] + 15, -2.0, 10.5), at=(HUB[0], 0, 9.5), lens=40, size=(1000, 1000))
    side_by_side([[a, b, os.path.join(R2.PASS, "pinwheel_rider.png")]], ["front of the rider", "side (along the axle)"])


def edge_on():
    C.reset()
    objs = place(PIN, T())
    R2.shot(os.path.join(R2.PASS, "pinwheel_edge_on_40.png"), objs, eye=(HUB[0], -40, 5.0), at=HUB, lens=PLAYER_LENS,
            size=(1600, 900), view=(70, 16))
    R2.shot(os.path.join(R2.PASS, "pinwheel_edge_on_40_zoom.png"), objs, eye=(HUB[0], -40, 5.0), at=HUB, lens=60,
            size=(1600, 900), view=(70, 16))


os.makedirs(R2.PASS, exist_ok=True)
for p, fn in (("ba", before_after), ("rider", rider_views), ("edge", edge_on), ("six", V18.six), ("lineup", V.lineup)):
    if PART in ("", p):
        fn()

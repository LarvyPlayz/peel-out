"""F3 stone kit review renders (reads the .blend copies l2_mat.run() saves; run the asset scripts first):
    blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_stone_lineup.py
- stone_lineup.png: every F3 asset at one scale with the block figure and the pilot GrandGate / Balustrade / LanternPost,
  lantern-hour beauty light.
- plaza_disc.png (+ plaza_disc_seam.png): six sectors, A at yaw 0/120/240 and B at 60/180/300, from above, and a
  close-up across an A|B joint line.
Written to assets/preview/lobby2/ and copied to docs/art-revamp2/shots/blender/pass5/."""
import os, sys, math, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import common as C
import l2_mat as M

PASS5 = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "pass8")
LINEUP = {   # asset -> (x, y, yaw) studs; PlazaSector_B is shown in plaza_disc.png
    "L2_GrandGate": (-62, 64, 0), "L2_SmallGate": (-36, 64, 0), "L2_ChuteHead": (-16, 64, 0), "L2_CraneArm": (2, 66, 0),
    "L2_MonkeyBarFrame": (24, 64, 0), "L2_ChuteTrestle": (46, 64, 0), "L2_TerraceSector": (86, 62, 0),
    "L2_GateSteps": (-56, 34, 0), "L2_StairArc": (-18, 34, 0), "L2_BridgeSpan": (4, 34, 90), "L2_ChuteTrough": (24, 34, 90),
    "L2_ChuteEnd": (42, 34, 0), "L2_MonkeyBarRail": (56, 30, 0),
    "L2_Balustrade": (-50, 8, 0), "L2_LanternPost": (-30, 10, 0), "L2_GateLantern": (-20, 10, 0), "L2_SpawnPad": (-10, 10, 0),
    "L2_BridgePost": (0, 10, 0), "L2_Bollard": (8, 10, 0),
}


def load(name, x, y, yaw, copy=False):
    path = os.path.join(M.BLEND, name + ".blend")
    with bpy.data.libraries.load(path) as (src, dst):
        dst.objects = [n for n in src.objects if n.startswith(name + "__")]
    out = []
    for o in dst.objects:
        o = o.copy() if copy else o
        bpy.context.scene.collection.objects.link(o)
        o.location = (C.s(x), C.s(y), 0)
        o.rotation_euler = (0, 0, math.radians(yaw))
        out.append(o)
    return out


def save(path):
    os.makedirs(PASS5, exist_ok=True)
    shutil.copy(path, os.path.join(PASS5, os.path.basename(path)))
    print("wrote", path)


def lineup():
    C.reset()
    objs = []
    for name, (x, y, yaw) in LINEUP.items():
        objs += load(name, x, y, yaw)
        objs += M.hook_pods(name, (x, y, 0), yaw)   # the game hangs a pod on every lantern hook (pass 6)
    bpy.context.view_layer.update()
    out = os.path.join(M.PREV2, "stone_lineup.png")
    M.render_beauty(out, objs, view=(22, 26), char=True, size=(2560, 1440), margin=1.03)
    save(out)


def disc():
    C.reset()
    objs = []
    for name, yaws in (("L2_PlazaSector_A", (0, 120, 240)), ("L2_PlazaSector_B", (60, 180, 300))):
        for yaw in yaws:
            objs += load(name, 0, 0, yaw, copy=True)
    bpy.context.view_layer.update()
    out = os.path.join(M.PREV2, "plaza_disc.png")
    M.render_beauty(out, objs, view=(0, 89), char=False, size=(1600, 1600), margin=1.02)
    save(out)
    a = math.radians(-60)                                   # A(yaw 0) | B(yaw 60) joint line, r 30..50
    cx, cy = 40 * math.cos(a), 40 * math.sin(a)
    fr = C._box_obj("_Frame", (C.s(cx - 10), C.s(cy - 10), C.s(-0.6)), (C.s(cx + 10), C.s(cy + 10), C.s(0.3)), "#000000")
    fr.hide_render = True
    out = os.path.join(M.PREV2, "plaza_disc_seam.png")
    M.render_beauty(out, objs, view=(30, 40), char=False, size=(1200, 1200), frame=fr, margin=1.0)
    save(out)


if os.environ.get('L2_ONLY', '') != 'disc':
    lineup()
if os.environ.get('L2_ONLY', '') != 'lineup':
    disc()

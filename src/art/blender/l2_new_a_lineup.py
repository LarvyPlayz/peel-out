"""Pass 11a montage: every agent-A asset at one common scale (their saved preview .blends), a 5-stud dummy per row,
labels added with Pillow -> docs/art-revamp2/shots/blender/pass11a/lineup_new_a.png."""
import os, sys, math, subprocess
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import common as C
import l2_mat as M
import l2_new_a_util as A

ROWS = [["L2_GardenTerrace", "L2_GardenBowl", "L2_GardenPorch", "L2_Sprout", "L2_Planter", "L2_Trampoline"],
        ["L2_Hedge", "L2_Hedge_Short", "L2_Hedge_Leaf", "L2_KickBlockTrim_10x2", "L2_KickBlockTrim_3x12",
         "L2_KickBlockTrim_5x6", "L2_KickBlockTrim_5x12"],
        ["L2_LaunchHoop", "L2_LaunchHoop_Ribbon", "L2_GrappleRing", "L2_BarRung", "L2_PortalSwirl", "L2_GateDoors",
         "L2_PortalSwirl_Grand", "L2_GateDoors_Grand"]]


def load(name):
    with bpy.data.libraries.load(os.path.join(M.BLEND, name + ".blend")) as (src, dst):
        dst.objects = [n for n in src.objects if n.startswith(name + "__")]
    obs = [o for o in dst.objects if o is not None]
    for o in obs:
        bpy.context.scene.collection.objects.link(o)
    return obs


def main():
    C.reset()
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    labels = []
    y = 0.0
    for row in ROWS:
        x, depth = 0.0, 0.0
        for nm in row:
            obs = load(nm)
            pts = [o.matrix_world @ Vector(c) for o in obs for c in o.bound_box]
            lo = Vector([min(p[i] for p in pts) for i in range(3)])
            hi = Vector([max(p[i] for p in pts) for i in range(3)])
            off = Vector((x - lo.x, y - (lo.y + hi.y) / 2, -lo.z))
            for o in obs:
                o.location += off
                C.BUILT.append(o)
            bpy.context.view_layer.update()
            labels.append((nm, x + (hi.x - lo.x) / 2, y))
            x += (hi.x - lo.x) + C.s(6)
            depth = max(depth, hi.y - lo.y)
        y += depth + C.s(14)
    src = os.path.join(C.PREVIEW_DIR, "lineup_new_a.png")
    M.render_beauty(src, C.BUILT, view=(20, 30), char=True, size=(2400, 1500), margin=1.04)
    os.makedirs(A.PASS, exist_ok=True)
    import shutil
    for d in (A.PASS, A.OUT):
        shutil.copy2(src, os.path.join(d, "lineup_new_a.png"))
    with open(os.path.join(A.OUT, "lineup_order.txt"), "w") as f:
        f.write("\n".join(" | ".join(r) for r in ROWS))


main()

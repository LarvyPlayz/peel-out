"""Pass 11b lineup: every new_b asset at one common scale in a row, the existing L2_House_A beside them, the block
figure, lantern-hour light. Reads the .blend copies l2_mat.run() saves (run the l2_new_b_* scripts first).
Sway parts stand at their mast's pivot; three DeckStraight bays + edge beam + rail show a short run.
    blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_new_b_lineup.py
Writes assets/preview/lobby2/new_b/lineup_new_b.png and docs/art-revamp2/shots/blender/pass11b/lineup_new_b.png."""
import os, sys, math, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import common as C
import l2_mat as M
import l2_new_b_util as NB

# asset -> list of (scene X, scene Y, scene Z, yaw) studs
LAYOUT = {
    "L2_House_A": [(-150, 0, 0, 0)],
    "L2_Workshop_A": [(-105, 0, 0, 0)],
    "L2_Workshop_B": [(-62, 10, 0, 0)],
    "L2_ShopHouse": [(-32, 0, 0, 180)],
    "L2_KiteMast": [(-12, 4, 0, 0)], "L2_KiteMast_Sway": [(-12, 4, 0, 0)],
    "L2_LanternMast": [(10, 4, 0, 0)],
    "L2_SkyMast": [(28, 4, 0, 0)], "L2_SkyMast_Sway": [(28, 4, 0, 0)],
    "L2_RestPlatform": [(52, 0, 4, 0)],
    "L2_DeckStraight": [(76, -9, 4, 0), (76, 0, 4, 0), (76, 9, 4, 0)],
    "L2_DeckEdgeBeam": [(82, -9, 4, 0), (82, 0, 4, 0), (82, 9, 4, 0)],
    "L2_DeckRail": [(82.75, -9, 6, 0), (82.75, 0, 6, 0), (82.75, 9, 6, 0)],
    "L2_DeckRailEnd": [(82.75, 13.5, 6, 0)],
    "L2_DeckStraight_W16": [(100, 0, 4, 0)],
    "L2_DeckStraight_W10": [(118, 0, 4, 0)],
    "L2_KiteMast_28": [(134, 4, 0, 0)], "L2_KiteMast_28_Sway": [(134, 4, 0, 0)],
}
PASS = NB.PASS


def main():
    C.reset()
    objs = []
    for name, places in LAYOUT.items():
        with bpy.data.libraries.load(os.path.join(M.BLEND, name + ".blend")) as (src, dst):
            dst.objects = [n for n in src.objects if n.startswith(name + "__")]
        assert dst.objects, name
        for k, (x, y, z, yaw) in enumerate(places):
            for o in dst.objects:
                c = o if k == 0 else o.copy()
                if k:
                    c.data = o.data
                bpy.context.scene.collection.objects.link(c)
                c.location = (C.s(x), C.s(y), C.s(z))
                c.rotation_euler = (0, 0, math.radians(yaw))
                objs.append(c)
        if name == "L2_House_A":
            objs += M.hook_pods(name, (-150, 0, 0), 0)
    bpy.context.view_layer.update()
    os.makedirs(NB.PREV, exist_ok=True)
    out = os.path.join(NB.PREV, "lineup_new_b.png")
    M.render_beauty(out, objs, view=(20, 16), char=True, size=(3200, 1200), margin=1.02)
    os.makedirs(PASS, exist_ok=True)
    shutil.copy(out, os.path.join(PASS, "lineup_new_b.png"))
    print("wrote", out)


main()

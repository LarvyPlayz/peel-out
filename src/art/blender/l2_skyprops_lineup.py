"""F5 lineups (sky, props, meld kit) at one scale beside the 5-stud block figure and pilot assets, under the
lantern-hour beauty light. Reads the .blend copies saved by l2_mat.run().
    blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_skyprops_lineup.py
Writes assets/preview/lobby2/F5_lineup.png (props + meld kit + kites, with House_B, Balustrade, LanternPost) and
F5_sky_lineup.png (clouds, far isles, kites, with GrandGate and House_B), copied to docs/.../pass5/."""
import os, sys, math, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import common as C
import l2_mat as M

PASS5 = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "pass8")
# asset -> (x, y, z, yaw) studs
PROPS = {
    "L2_House_B": (-30, 34, 0, 0), "L2_Balustrade": (16, 40, 0, 0), "L2_LanternPost": (-10, 18, 0, 0),
    "L2_Cart": (-2, 16, 0, 0), "L2_Windsock": (17, 18, 0, 0), "L2_Barrel": (22, 14, 0, 0),   # Bench cut (purpose.md)
    "L2_Crate": (26.5, 14, 0, 0), "L2_CrateStack": (31, 14, 0, 0), "L2_Pot_A": (35.5, 14, 0, 0),
    "L2_Basket": (48, 14, 0, 0),   # Pot_B, Sack cut (purpose.md)
    "L2_Kite_A": (53, 16, 0, 0), "L2_Kite_B": (58, 16, 0, 0), "L2_Bunting": (66, 16, 4, 0),
    "L2_FootSkirt_A": (-26, 2, 0, 0), "L2_FootSkirt_B": (-17, 1, 0, 0), "L2_TrimCourse": (-6, 3, 0, 0),
    "L2_MossPatch_A": (3, 2, 0, 0), "L2_MossPatch_B": (9, 2, 0, 0), "L2_MossPatch_C": (17, 2, 0, 0),
    "L2_RootOver_A": (28, 2, 0, 0), "L2_RootOver_B": (40, 2, 0, 0), "L2_RubbleCluster": (49, 2, 0, 0),
    "L2_VineDrape_A": (56, 3, 0, 0), "L2_VineDrape_B": (64, 3, 0, 0),
    "L2_ChannelKerb": (-24, -10, 0, 0), "L2_ChannelKerb_Curve": (-15, -13, 0, 0), "L2_ChannelKerb_End": (-3, -10, 0, 0),
    "L2_PavingEdge": (8, -9, 0, 0), "L2_GrassSkirt": (22, -9, 0, 0),
}
SKY = {
    "L2_GrandGate": (0, 0, 0, 0), "L2_House_B": (38, 0, 0, 0), "L2_Kite_A": (-14, -6, 0, 0), "L2_Kite_B": (-20, -6, 0, 0),
    "L2_FarIsle_A": (-290, 60, 0, 0), "L2_FarIsle_B": (290, 60, 0, 0),
    "L2_Cloud_A": (-160, 160, 0, 0), "L2_Cloud_B": (-40, 160, 0, 0), "L2_Cloud_C": (110, 160, 0, 0),
    "L2_CloudWisp": (40, 40, 0, 0), "L2_CloudFloor": (0, 380, 0, 0),
}


def load(layout):
    C.reset()
    objs = []
    for name, (x, y, z, yaw) in layout.items():
        with bpy.data.libraries.load(os.path.join(M.BLEND, name + ".blend")) as (src, dst):
            dst.objects = [n for n in src.objects if n == name or n.startswith(name + "__") or n == name + "_Glow"]
        for o in dst.objects:
            if o.type != "MESH":
                continue
            bpy.context.scene.collection.objects.link(o)
            o.location = (C.s(x), C.s(y), C.s(z))
            o.rotation_euler = (0, 0, math.radians(yaw))
            objs.append(o)
        objs += M.hook_pods(name, (x, y, z), yaw)   # the game hangs a pod on every lantern hook (pass 6)
    bpy.context.view_layer.update()
    return objs


def main():
    os.makedirs(PASS5, exist_ok=True)
    for fname, layout, view, size in (("F5_lineup.png", PROPS, (20, 26), (2560, 1440)),
                                      ("F5_sky_lineup.png", SKY, (12, 14), (2560, 1200))):
        objs = load(layout)
        out = os.path.join(M.PREV2, fname)
        M.render_beauty(out, objs, view=view, char=True, size=size, margin=1.03)
        shutil.copy(out, os.path.join(PASS5, fname))
        print("wrote", out)


main()

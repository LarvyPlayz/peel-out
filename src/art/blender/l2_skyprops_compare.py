"""F5 compare sheets (system Python + Pillow): l2_mat_compare.compare() with this family's target crops, written as
assets/preview/lobby2/<Asset>_compare.png and copied to docs/art-revamp2/shots/blender/pass5/.
    python src/art/blender/l2_skyprops_compare.py [L2_Cloud_A ...]
Crop boxes are pixel boxes on the 1536x1024 kit sheets."""
import os, sys, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import l2_mat_compare as MC

PASS5 = os.path.join(MC.ROOT, "docs", "art-revamp2", "shots", "blender", "pass5")
S08, S09, S14, S15 = ("kit/S08_sky_kit_r1.png", "kit/S09_props_kit_r1.png", "kit/S14_trim_edge_sheet.png",
                      "kit/S15_meld_kit.png")
CROPS = {
    "L2_Cloud_A": [(S08, (100, 70, 390, 275), "S08_r1 row 1 #1")],
    "L2_Cloud_B": [(S08, (380, 70, 610, 275), "S08_r1 row 1 #2")],
    "L2_Cloud_C": [(S08, (605, 120, 830, 265), "S08_r1 row 1 #3")],
    "L2_CloudWisp": [(S08, (1210, 140, 1400, 265), "S08_r1 row 1 wisps")],
    "L2_CloudFloor": [(S08, (100, 340, 625, 545), "S08_r1 row 2 banks")],
    "L2_FarIsle_A": [(S08, (640, 330, 1075, 610), "S08_r1 row 2 isles")],
    "L2_FarIsle_B": [(S08, (1070, 330, 1520, 610), "S08_r1 row 2 isles")],
    "L2_Kite_A": [(S08, (110, 615, 340, 860), "S08_r1 row 3 coral")],
    "L2_Kite_B": [(S08, (330, 615, 560, 860), "S08_r1 row 3 teal")],
    "L2_Crate": [(S09, (130, 145, 420, 310), "S09_r1 crates")],
    "L2_CrateStack": [(S09, (425, 65, 712, 310), "S09_r1 stacks")],
    "L2_Barrel": [(S09, (718, 135, 985, 310), "S09_r1 barrels")],
    "L2_Pot_A": [(S09, (985, 115, 1225, 310), "S09_r1 tall pots")],
    "L2_Pot_B": [(S09, (1240, 155, 1525, 310), "S09_r1 round pots")],
    "L2_Sack": [(S09, (140, 415, 412, 605), "S09_r1 sacks")],
    "L2_Basket": [(S09, (408, 425, 700, 605), "S09_r1 baskets")],
    "L2_Bench": [(S09, (700, 435, 1112, 605), "S09_r1 benches")],
    "L2_Cart": [(S09, (1115, 435, 1530, 605), "S09_r1 carts")],
    "L2_Windsock": [(S09, (125, 700, 450, 925), "S09_r1 windsocks")],
    "L2_Bunting": [(S09, (448, 755, 822, 860), "S09_r1 bunting")],
    "L2_FootSkirt_A": [(S15, (92, 70, 240, 170), "S15 skirt"), (S15, (378, 15, 578, 185), "S15 in use")],
    "L2_FootSkirt_B": [(S15, (598, 55, 832, 170), "S15 corner"), (S15, (838, 15, 1032, 185), "S15 in use")],
    "L2_MossPatch_A": [(S15, (1035, 55, 1205, 140), "S15 moss"), (S15, (1330, 15, 1525, 185), "S15 in use")],
    "L2_MossPatch_B": [(S15, (1110, 55, 1205, 140), "S15 moss"), (S15, (1330, 15, 1525, 185), "S15 in use")],
    "L2_MossPatch_C": [(S15, (1200, 50, 1315, 145), "S15 moss"), (S15, (1330, 15, 1525, 185), "S15 in use")],
    "L2_RootOver_A": [(S15, (95, 200, 245, 385), "S15 root A"), (S15, (410, 205, 605, 385), "S15 in use")],
    "L2_RootOver_B": [(S15, (245, 200, 390, 385), "S15 root B"), (S15, (410, 205, 605, 385), "S15 in use")],
    "L2_ChannelKerb": [(S15, (630, 255, 785, 350), "S15 straight"), (S15, (1045, 210, 1210, 385), "S15 in use")],
    "L2_ChannelKerb_Curve": [(S15, (775, 255, 915, 350), "S15 curve"), (S15, (1210, 210, 1370, 385), "S15 in use")],
    "L2_ChannelKerb_End": [(S15, (915, 255, 1015, 350), "S15 end"), (S15, (1370, 210, 1525, 385), "S15 in use")],
    "L2_PavingEdge": [(S15, (95, 415, 415, 560), "S15 paving edge"), (S15, (418, 410, 622, 605), "S15 in use")],
    "L2_GrassSkirt": [(S15, (635, 425, 915, 560), "S15 grass skirt"), (S15, (915, 410, 1095, 605), "S15 in use")],
    "L2_RubbleCluster": [(S15, (1110, 445, 1305, 555), "S15 rubble"), (S15, (1320, 405, 1525, 605), "S15 in use")],
    "L2_VineDrape_A": [(S15, (110, 595, 285, 765), "S15 vine A"), (S15, (450, 595, 705, 790), "S15 in use")],
    "L2_VineDrape_B": [(S15, (285, 595, 445, 765), "S15 vine B"), (S15, (450, 595, 705, 790), "S15 in use")],
    "L2_TrimCourse": [(S15, (730, 610, 1185, 735), "S15 trim"), (S15, (1190, 575, 1485, 785), "S15 in use"),
                      (S14, (195, 15, 525, 320), "S14 wall course")],
}


def run(names):
    MC.CROPS.update(CROPS)
    MC.PASS3 = PASS5
    os.makedirs(PASS5, exist_ok=True)
    for nm in names:
        MC.compare(nm)
        src = os.path.join(MC.OUT, f"pilot_{nm}_compare.png")
        dst = os.path.join(MC.OUT, f"{nm}_compare.png")
        os.replace(src, dst)
        os.remove(os.path.join(PASS5, f"pilot_{nm}_compare.png"))
        shutil.copy(dst, os.path.join(PASS5, f"{nm}_compare.png"))


if __name__ == "__main__":
    run(sys.argv[1:] or list(CROPS))

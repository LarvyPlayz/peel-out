"""F3 stone-kit compare sheets (system Python + Pillow): l2_mat_compare's layout with this family's target crops, written
as assets/preview/lobby2/<Asset>_compare.png and copied to docs/art-revamp2/shots/blender/pass5/.
    python src/art/blender/l2_stone_compare.py [L2_SmallGate ...]
Kept in its own file so parallel families do not fight over l2_mat_compare.CROPS."""
import os, sys, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import l2_mat_compare as MC

PASS5 = os.path.join(MC.ROOT, "docs", "art-revamp2", "shots", "blender", "pass5")
S04, S05 = "kit/S04_stone_kit_r1.png", "kit/S05_bridge_slide_kit_r1.png"
K3, K5, K7 = "key/K3_grand_gate_r1.png", "key/K5_training_yard_r1.png", "key/K7_edge_waterfall_r1.png"
CROPS = {
    "L2_SmallGate": [(S04, (205, 455, 590, 730), "S04_r1 middle row"), (K3, (570, 420, 960, 720), "K3_r1 gate"),
                     (K7, (1180, 90, 1460, 320), "K7_r1 islet gate")],
    "L2_GateLantern": [(S04, (1110, 465, 1290, 730), "S04_r1 lantern"), (K3, (575, 535, 700, 700), "K3_r1")],
    "L2_PlazaSector_B": [(S04, (155, 775, 395, 995), "S04_r1 bottom-left"), (K3, (380, 760, 1150, 1024), "K3_r1 floor")],
    "L2_TerraceSector": [(S04, (155, 775, 395, 995), "S04_r1 bottom-left"), (K5, (500, 740, 1200, 1000), "K5_r1 floor")],
    "L2_StairArc": [(S04, (395, 775, 690, 1000), "S04_r1 stair"), (K3, (0, 300, 480, 900), "K3_r1 stair")],
    "L2_GateSteps": [(S04, (395, 775, 690, 1000), "S04_r1 stair"), (K3, (520, 640, 1010, 760), "K3_r1 gate steps")],
    "L2_SpawnPad": [(S04, (1060, 790, 1300, 990), "S04_r1 pad")],
    "L2_BridgeSpan": [(S05, (100, 350, 460, 520), "S05_r1 row 2"), (K7, (690, 240, 1240, 430), "K7_r1 bridge")],
    "L2_BridgePost": [(S05, (850, 350, 990, 520), "S05_r1 row 2 posts"), (K7, (690, 240, 960, 430), "K7_r1")],
    "L2_ChuteTrough": [(S05, (770, 160, 990, 320), "S05_r1 row 1"), (K5, (1050, 320, 1536, 600), "K5_r1 chute")],
    "L2_ChuteTrestle": [(S05, (1170, 130, 1370, 320), "S05_r1 row 1 trestle")],
    "L2_ChuteEnd": [(S05, (1370, 150, 1536, 320), "S05_r1 row 1 end")],
    "L2_ChuteHead": [(S05, (90, 10, 400, 340), "S05_r1 top-left"), (K5, (560, 50, 900, 330), "K5_r1 tower top")],
    "L2_CraneArm": [(S05, (140, 540, 400, 740), "S05_r1 row 3"), (K5, (860, 0, 1180, 420), "K5_r1 crane")],
    "L2_MonkeyBarFrame": [(S05, (110, 760, 520, 960), "S05_r1 row 4"), (S05, (1000, 760, 1200, 960), "S05_r1 row 4 frame")],
    "L2_MonkeyBarRail": [(S05, (170, 780, 470, 860), "S05_r1 row 4 rails")],
}


def compare(name):
    MC.CROPS[name] = CROPS[name]
    MC.PASS3 = PASS5
    MC.compare(name)
    src = os.path.join(MC.OUT, f"pilot_{name}_compare.png")
    dst = os.path.join(MC.OUT, f"{name}_compare.png")
    os.replace(src, dst)
    os.remove(os.path.join(PASS5, os.path.basename(src)))
    shutil.copy(dst, os.path.join(PASS5, os.path.basename(dst)))
    print("->", dst)


if __name__ == "__main__":
    for nm in sys.argv[1:] or list(CROPS):
        compare(nm)

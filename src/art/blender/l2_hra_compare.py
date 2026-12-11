"""Pass-5 compare sheets for the Heartroot family (system Python + Pillow): l2_mat_compare's layout with this family's
target crops. Writes assets/preview/lobby2/<Asset>_compare.png and copies it to docs/art-revamp2/shots/blender/pass5/.
    python src/art/blender/l2_hra_compare.py [L2_HR_Stair ...]"""
import os, sys, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
import l2_mat_compare as MC

PASS5 = os.path.join(MC.ROOT, "docs", "art-revamp2", "shots", "blender", "pass5")
S01, S02, K1, K3, S09 = ("kit/S01_heartroot_kit_r1.png", "kit/S02_heartroot_turnaround_r1b.png", "key/K1_hero_spawn_r2.png",
                         "key/K3_grand_gate_r1.png", "kit/S09_props_kit_r1.png")
CROPS = {
    "L2_HR_RootHall_A": [(S01, (430, 650, 1110, 830), "S01_r1 row 3 root hall"), (K3, (180, 200, 1360, 860), "K3_r1 arch"),
                         (S02, (430, 180, 1100, 350), "S02_r1b front")],
    "L2_HR_RootHall_B": [(S01, (430, 650, 1110, 830), "S01_r1 row 3 root hall"), (K3, (180, 200, 1360, 860), "K3_r1 arch"),
                         (S02, (430, 530, 980, 680), "S02_r1b side")],
    "L2_HR_Trunk": [(S01, (1180, 650, 1530, 830), "S01_r1 row 3 braid"), (K1, (430, 90, 1100, 460), "K1_r2 trunk + limbs")],
    "L2_HR_Stair": [(S01, (60, 650, 250, 830), "S01_r1 row 3 stair"), (S01, (760, 840, 1050, 1000), "S01_r1 row 4 stair"),
                    (K3, (0, 300, 520, 860), "K3_r1 stair")],
    "L2_HR_Cascade": [(K3, (150, 700, 1536, 1024), "K3_r1 foreground"), (S01, (1090, 850, 1520, 1000), "S01_r1 row 4 cascade")],
    "L2_HR_Peel": [(S01, (40, 840, 500, 990), "S01_r1 row 4 peel"), (S01, (900, 0, 1500, 200), "S01_r1 row 1 crown"),
                   (K1, (350, 0, 1060, 290), "K1_r2 crown")],
    "L2_HR_Deck": [(S01, (80, 525, 480, 645), "S01_r1 row 2 deck"), (K3, (390, 180, 1150, 430), "K3_r1 deck")],
    "L2_HR_Hut": [(S01, (500, 510, 800, 650), "S01_r1 row 2 hut"), (K1, (700, 270, 900, 340), "K1_r2 hut")],
    "L2_HR_PodCluster": [(S01, (520, 850, 740, 965), "S01_r1 row 4 pod vine"), (S09, (830, 690, 1090, 905), "S09_r1 lanterns")],
    "L2_HangingPod": [(S09, (830, 690, 1090, 905), "S09_r1 lanterns"), (S01, (820, 520, 990, 650), "S01_r1 row 2 pods")],
    "L2_HR_BananaBunch": [(S01, (1000, 525, 1200, 645), "S01_r1 row 2 bunch"), (K3, (460, 60, 1100, 200), "K3_r1 bunches")],
    "L2_HR_RootCurl": [(S01, (1230, 525, 1530, 645), "S01_r1 row 2 curls")],
}


def compare(name):
    MC.CROPS[name] = CROPS[name]
    MC.compare(name)                                   # writes lobby2/pilot_<name>_compare.png (+ a pass4 copy)
    src = os.path.join(MC.OUT, f"pilot_{name}_compare.png")
    out = os.path.join(MC.OUT, f"{name}_compare.png")
    shutil.move(src, out)
    stray = os.path.join(MC.PASS3, os.path.basename(src))   # keep pass4 for the pilots only
    if os.path.exists(stray):
        os.remove(stray)
    os.makedirs(PASS5, exist_ok=True)
    shutil.copy(out, os.path.join(PASS5, os.path.basename(out)))
    print("wrote", out)


if __name__ == "__main__":
    for nm in sys.argv[1:] or list(CROPS):
        compare(nm)

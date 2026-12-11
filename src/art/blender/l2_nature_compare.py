"""F4 Nature compare sheets (system Python + Pillow): l2_mat_compare's layout with this family's target crops, written
as assets/preview/lobby2/<Asset>_compare.png and copied to docs/art-revamp2/shots/blender/pass5/.
    python src/art/blender/l2_nature_compare.py [L2_Bush_A ...]"""
import os, sys, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import l2_mat_compare as K

PASS5 = os.path.join(K.ROOT, "docs", "art-revamp2", "shots", "blender", "pass5")
S06, S07 = "kit/S06_foliage_kit_r1.png", "kit/S07_rock_island_kit_r1.png"
LEAF = (S06, (150, 745, 570, 950), "S06_r1 leaf close-up")
CROPS = {
    "L2_LeafPlant_A": [(S06, (140, 250, 345, 450), "S06_r1 row 2 left"), ("key/K1_hero_spawn_r2.png", (0, 520, 240, 1024), "K1_r2 foreground"), LEAF],
    "L2_LeafPlant_B": [(S06, (340, 270, 505, 450), "S06_r1 row 2"), LEAF],
    "L2_Bush_A": [(S06, (595, 770, 1030, 945), "S06_r1 row 4"), LEAF],
    "L2_Bush_B": [(S06, (1050, 770, 1510, 945), "S06_r1 row 4 right"), LEAF],
    "L2_FlowerBed": [(S06, (835, 60, 1205, 210), "S06_r1 row 1"), LEAF],
    "L2_PottedPlant": [(S06, (1235, 250, 1515, 460), "S06_r1 row 2 right"), LEAF],
    "L2_GrassTuft": [(S06, (1215, 75, 1510, 205), "S06_r1 row 1 right"), LEAF],
    "L2_Vine": [(S06, (975, 525, 1515, 710), "S06_r1 row 3 right")],
    "L2_Blossom": [(S06, (150, 70, 460, 205), "S06_r1 row 1 left")],
    "L2_Palm_A": [(S06, (845, 225, 1055, 465), "S06_r1 palms"), LEAF],
    "L2_Palm_B": [(S06, (1050, 225, 1225, 465), "S06_r1 palms"), LEAF],
    "L2_Tree_A": [(S06, (140, 490, 545, 705), "S06_r1 row 3 left"), LEAF],
    "L2_Tree_B": [(S06, (560, 490, 950, 705), "S06_r1 row 3"), LEAF],
    "L2_Boulder_A": [(S07, (140, 75, 440, 205), "S07_r1 row 1")],
    "L2_Boulder_B": [(S07, (445, 25, 785, 210), "S07_r1 row 1")],
    "L2_Boulder_C": [(S07, (785, 75, 1115, 205), "S07_r1 row 1")],
    "L2_FloatRock": [(S07, (1125, 85, 1510, 210), "S07_r1 row 1 right"), ("key/K7_edge_waterfall_r1.png", (1120, 220, 1536, 560), "K7_r1 islet")],
    "L2_IslandSkirt_A": [(S07, (140, 270, 790, 455), "S07_r1 row 2"), ("key/K7_edge_waterfall_r1.png", (0, 480, 900, 1024), "K7_r1 rim")],
    "L2_IslandSkirt_B": [(S07, (140, 270, 790, 455), "S07_r1 row 2"), ("key/K7_edge_waterfall_r1.png", (0, 480, 900, 1024), "K7_r1 rim")],
    "L2_IslandKeel": [(S07, (140, 465, 1025, 665), "S07_r1 row 3"), ("key/K8_underside_r1.png", (0, 0, 1536, 1024), "K8_r1")],
    "L2_IsletBody": [(S07, (1035, 465, 1510, 665), "S07_r1 row 3 right"), ("key/K7_edge_waterfall_r1.png", (1120, 220, 1536, 560), "K7_r1 islet")],
    "L2_HighIslet": [(S07, (145, 670, 575, 950), "S07_r1 row 4")],
    "L2_RopeBridgeFar": [(S07, (145, 760, 960, 870), "S07_r1 row 4 bridges"), ("key/K1_hero_spawn_r2.png", (90, 170, 420, 320), "K1_r2 sky bridge")],
    "L2_FallSheet": [(S07, (975, 680, 1510, 950), "S07_r1 row 4 right"), ("key/K7_edge_waterfall_r1.png", (740, 380, 1120, 1024), "K7_r1 fall")],
}
K.CROPS.update(CROPS)


def compare(name):
    K.PASS3 = PASS5
    K.compare(name)
    src = os.path.join(K.OUT, f"pilot_{name}_compare.png")
    dst = os.path.join(K.OUT, f"{name}_compare.png")
    os.replace(src, dst)
    os.makedirs(PASS5, exist_ok=True)
    os.remove(os.path.join(PASS5, os.path.basename(src)))
    shutil.copy(dst, os.path.join(PASS5, os.path.basename(dst)))
    print("->", dst)


def keel_compare():
    """keel_below.png (l2_nature_views.py) beside K8_r1 -> keel_compare.png."""
    from PIL import Image
    a = K.label(K.fit_h(Image.open(os.path.join(K.OUT, "keel_below.png")).convert("RGB"), 900), "built: keel from below-side")
    b = K.label(K.fit_h(Image.open(os.path.join(K.REF, "key", "K8_underside_r1.png")).convert("RGB"), 900), "target: K8_r1")
    out = Image.new("RGB", (a.width + b.width + 30, 920), (236, 226, 230))
    out.paste(a, (10, 10))
    out.paste(b, (a.width + 20, 10))
    dst = os.path.join(K.OUT, "keel_compare.png")
    out.save(dst)
    os.makedirs(PASS5, exist_ok=True)
    PASS6 = os.path.join(K.ROOT, "docs", "art-revamp2", "shots", "blender", "pass8")
    os.makedirs(PASS6, exist_ok=True)
    shutil.copy(dst, os.path.join(PASS6, "keel_compare.png"))
    print("->", dst)


if __name__ == "__main__":
    for nm in sys.argv[1:] or list(CROPS) + ["keel"]:
        keel_compare() if nm == "keel" else compare(nm)

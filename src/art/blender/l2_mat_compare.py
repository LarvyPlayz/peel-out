"""Compare sheets for the material pass (system Python + Pillow, NOT Blender):
    python src/art/blender/l2_mat_compare.py [L2_GrandGate ...]
For each asset: top row = sheet front 3/4, sheet back 3/4, lantern-hour beauty (assets/preview[/lobby2]); bottom row =
the matching crops of its target sheets / key art. Writes assets/preview/lobby2/pilot_<Asset>_compare.png and copies it
to docs/art-revamp2/shots/blender/pass4/. Crop boxes are pixel boxes on the 1536x1024 reference images."""
import os, sys, shutil
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
PREV = os.path.join(ROOT, "assets", "preview")
OUT = os.path.join(PREV, "lobby2")
PASS3 = os.path.join(ROOT, "docs", "art-revamp2", "shots", "blender", "pass4")
REF = os.path.join(ROOT, "docs", "art-revamp2", "refs")
CROPS = {
    "L2_GrandGate": [("kit/S04_stone_kit_r1.png", (225, 5, 760, 450), "S04_r1 top row"),
                     ("key/K3_grand_gate_r1.png", (540, 420, 1000, 730), "K3_r1")],
    "L2_Balustrade": [("kit/S04_stone_kit_r1.png", (690, 755, 1045, 965), "S04_r1 bottom row"),
                      ("kit/S14_trim_edge_sheet.png", (170, 355, 495, 625), "S14 row 2"),
                      ("key/K1_hero_spawn_r2.png", (1110, 710, 1536, 1024), "K1_r2")],
    "L2_Bollard": [("kit/S14_trim_edge_sheet.png", (170, 355, 330, 625), "S14 row 2 pier"),
                   ("key/K1_hero_spawn_r2.png", (1380, 770, 1536, 1000), "K1_r2")],
    "L2_LanternPost": [("kit/S04_stone_kit_r1.png", (1320, 715, 1500, 995), "S04_r1 bottom right"),
                       ("kit/S14_trim_edge_sheet.png", (175, 665, 575, 995), "S14 bottom-left")],
    "L2_PlazaSector_A": [("kit/S04_stone_kit_r1.png", (155, 775, 395, 995), "S04_r1 bottom-left"),
                         ("key/K1_hero_spawn_r2.png", (380, 730, 1150, 1024), "K1_r2 floor")],
    "L2_House_B": [("kit/S03_houses_kit_r1b.png", (590, 10, 820, 305), "S03_r1b front"),
                   ("kit/S03_houses_kit_r1b.png", (818, 10, 1045, 305), "S03_r1b back"),
                   ("key/K4_market_row_r1.png", (870, 180, 1320, 640), "K4_r1")],
    # F2 buildings (material pass 5)
    "L2_House_A": [("kit/S03_houses_kit_r1b.png", (140, 15, 360, 300), "S03_r1b house 1 front"),
                   ("kit/S03_houses_kit_r1b.png", (365, 20, 575, 300), "S03_r1b house 1 back"),
                   ("key/K4_market_row_r1.png", (880, 170, 1536, 800), "K4_r1")],
    "L2_House_C": [("kit/S03_houses_kit_r1b.png", (1040, 10, 1295, 300), "S03_r1b shop house"),
                   ("kit/S03_houses_kit_r1b.png", (1285, 340, 1530, 610), "S03_r1b shop house 2"),
                   ("key/K4_market_row_r1.png", (540, 300, 900, 780), "K4_r1 shopfront")],
    "L2_YardTower": [("kit/S03_houses_kit_r1b.png", (130, 630, 335, 1000), "S03_r1b tower front"),
                     ("kit/S03_houses_kit_r1b.png", (335, 630, 535, 1000), "S03_r1b tower back"),
                     ("key/K5_training_yard_r1.png", (560, 50, 1080, 700), "K5_r1")],
    "L2_Awning_A": [("kit/S03_houses_kit_r1b.png", (528, 740, 735, 935), "S03_r1b awning A")],
    "L2_Awning_B": [("kit/S03_houses_kit_r1b.png", (733, 740, 935, 935), "S03_r1b awning B")],
    "L2_MarketStall": [("kit/S03_houses_kit_r1b.png", (938, 695, 1165, 945), "S03_r1b stall"),
                       ("key/K4_market_row_r1.png", (590, 520, 880, 760), "K4_r1 stall")],
    "L2_NoticeBoard": [("kit/S03_houses_kit_r1b.png", (1160, 690, 1378, 960), "S03_r1b notice board")],
    "L2_SignPost": [("kit/S03_houses_kit_r1b.png", (1378, 690, 1515, 960), "S03_r1b sign post")],
}
H = 560


def fit_h(im, h):
    return im.resize((max(1, round(im.width * h / im.height)), h), Image.LANCZOS)


def label(im, text):
    d = ImageDraw.Draw(im)
    f = ImageFont.load_default(size=20)
    d.rectangle((0, 0, d.textlength(text, font=f) + 12, 28), fill=(60, 40, 64))
    d.text((6, 3), text, fill=(255, 240, 230), font=f)
    return im


def row(ims):
    w = sum(i.width for i in ims) + 8 * (len(ims) - 1)
    r = Image.new("RGB", (w, H), (236, 226, 230))
    x = 0
    for i in ims:
        r.paste(i, (x, 0))
        x += i.width + 8
    return r


def compare(name):
    mine = []
    for path, lab in ((os.path.join(PREV, name + ".png"), "textured: front 3/4"),
                      (os.path.join(PREV, name + "_2.png"), "textured: back 3/4"),
                      (os.path.join(OUT, name + "_beauty.png"), "lantern-hour beauty"),
                      (os.path.join(OUT, name + "_close.png"), "beauty close-up")):
        if os.path.exists(path):
            mine.append(label(fit_h(Image.open(path).convert("RGB"), H), lab))
    refs = [label(fit_h(Image.open(os.path.join(REF, p)).convert("RGB").crop(box), H), "target: " + lab)
            for p, box, lab in CROPS[name]]
    a, b = row(mine), row(refs)
    sheet = Image.new("RGB", (max(a.width, b.width) + 20, 2 * H + 30), (236, 226, 230))
    sheet.paste(a, (10, 10))
    sheet.paste(b, (10, H + 20))
    os.makedirs(PASS3, exist_ok=True)
    out = os.path.join(OUT, f"pilot_{name}_compare.png")
    sheet.save(out)
    shutil.copy(out, os.path.join(PASS3, os.path.basename(out)))
    print("wrote", out)


if __name__ == "__main__":
    for nm in sys.argv[1:] or list(CROPS):
        compare(nm)

"""Pass 8 review sheets (plain Python + Pillow): per family the EARLIER textured lineup | the new pass-8 lineup | the
family's target sheet(s), each scaled to the same height.
    python src/art/blender/l2_mat_beforeafter.py
-> docs/art-revamp2/shots/blender/pass8/<family>_before_after.png (+ assets/preview/lobby2/)"""
import os, shutil
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
SHOTS = os.path.join(ROOT, "docs", "art-revamp2", "shots", "blender")
KIT = os.path.join(ROOT, "docs", "art-revamp2", "refs", "kit")
PREV2 = os.path.join(ROOT, "assets", "preview", "lobby2")
H = 900
# family -> (earlier lineup, new lineup, [target sheets])
FAMILIES = {
    "buildings": ("pass5/buildings_lineup.png", "pass8/buildings_lineup.png", ["S03_houses_kit_r1b.png"]),
    "stone": ("pass5/stone_lineup.png", "pass8/stone_lineup.png", ["S04_stone_kit_r1.png", "S05_bridge_slide_kit_r1.png"]),
    "nature": ("pass5/nature_lineup.png", "pass8/nature_lineup.png", ["S06_foliage_kit_r1.png", "S07_rock_island_kit_r1.png"]),
    "sky": ("pass5/F5_sky_lineup.png", "pass8/F5_sky_lineup.png", ["S08_sky_kit_r1.png"]),
    "F5": ("pass5/F5_lineup.png", "pass8/F5_lineup.png", ["S09_props_kit_r1.png", "S15_meld_kit.png"]),
    "meld": ("pass5/meld_in_use.png", "pass8/meld_in_use.png", ["S15_meld_kit.png"]),
    "keel": ("pass7/keel_compare.png", "pass8/keel_compare.png", []),
}


def fit_h(im, h):
    return im.resize((max(1, round(im.width * h / im.height)), h), Image.LANCZOS)


def stack(paths, h):
    """Several target sheets stacked into one column of total height h."""
    ims = [Image.open(p).convert("RGB") for p in paths]
    w = max(i.width for i in ims)
    col = Image.new("RGB", (w, sum(round(i.height * w / i.width) for i in ims)), (238, 230, 234))
    y = 0
    for i in ims:
        i = i.resize((w, round(i.height * w / i.width)), Image.LANCZOS)
        col.paste(i, (0, y))
        y += i.height
    return fit_h(col, h)


def main():
    """argv OLD NEW (pass folder names, e.g. pass8 pass9): compare those passes for every family whose NEW lineup
    exists, written to NEW; no argv: the pass 8 sheets as listed."""
    import sys
    font = ImageFont.load_default(size=30)
    fams = FAMILIES
    if len(sys.argv) == 3:
        o, n = sys.argv[1:]
        fams = {f: (o + "/" + a.split("/")[1], n + "/" + b.split("/")[1], t) for f, (a, b, t) in FAMILIES.items()
                if os.path.exists(os.path.join(SHOTS, n, b.split("/")[1]))}
    for fam, (old, new, tgts) in fams.items():
        cols = [(fit_h(Image.open(os.path.join(SHOTS, old)).convert("RGB"), H), f"EARLIER textured ({old.split('/')[0]})"),
                (fit_h(Image.open(os.path.join(SHOTS, new)).convert("RGB"), H), f"NEW ({new.split('/')[0]})")]
        if tgts:
            cols.append((stack([os.path.join(KIT, t) for t in tgts], H), "TARGET " + " + ".join(t.split("_")[0] for t in tgts)))
        W = sum(c.width for c, _ in cols) + 20 * (len(cols) - 1)
        sheet = Image.new("RGB", (W, H + 50), (238, 230, 234))
        dr = ImageDraw.Draw(sheet)
        x = 0
        for im, label in cols:
            sheet.paste(im, (x, 50))
            dr.text((x + 10, 8), label, fill=(60, 40, 64), font=font)
            x += im.width + 20
        out = os.path.join(SHOTS, new.split("/")[0], f"{fam}_before_after.png")
        sheet.save(out)
        shutil.copy(out, os.path.join(PREV2, os.path.basename(out)))
        print("wrote", out, sheet.size)


main()

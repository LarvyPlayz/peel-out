"""Contact sheets for the L2 sky + props family (plain Python + Pillow, not Blender):
python src/art/blender/l2_skyprops_contact.py"""
import json, os
from PIL import Image, ImageChops, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
PREV = os.path.join(ROOT, "assets", "preview")
SETS = {
    "sky_contact": ["L2_Cloud_A", "L2_Cloud_B", "L2_Cloud_C", "L2_CloudWisp", "L2_CloudFloor", "L2_FarIsle_A",
                    "L2_FarIsle_B", "L2_Kite_A", "L2_Kite_B"],
    "props_contact": ["L2_Crate", "L2_CrateStack", "L2_Barrel", "L2_Pot_A", "L2_Basket",   # Pot_B, Sack, Bench cut
                      "L2_Cart", "L2_Windsock", "L2_Bunting"],
}
CELL, COLS = 400, 4
man = json.load(open(os.path.join(ROOT, "assets", "export", "manifest.json")))
try:
    font = ImageFont.truetype("arial.ttf", 20)
except OSError:
    font = ImageFont.load_default()
os.makedirs(os.path.join(PREV, "lobby2"), exist_ok=True)
for sheet, names in SETS.items():
    rows = (len(names) + COLS - 1) // COLS
    out = Image.new("RGB", (CELL * COLS, (CELL + 30) * rows), (233, 223, 228))
    d = ImageDraw.Draw(out)
    for i, n in enumerate(names):
        im = Image.open(os.path.join(PREV, n + ".png")).convert("RGB")
        bg = Image.new("RGB", im.size, im.getpixel((4, 4)))
        bb = ImageChops.difference(im, bg).point(lambda v: 255 if v > 12 else 0).getbbox()
        side = max(bb[2] - bb[0], bb[3] - bb[1]) + 40
        cx, cy = (bb[0] + bb[2]) // 2, (bb[1] + bb[3]) // 2
        pad = Image.new("RGB", (im.width + 2 * side, im.height + 2 * side), im.getpixel((4, 4)))
        pad.paste(im, (side, side))
        im, cx, cy = pad, cx + side, cy + side
        im = im.crop((cx - side // 2, cy - side // 2, cx + side // 2, cy + side // 2)).resize((CELL, CELL))
        x, y = (i % COLS) * CELL, (i // COLS) * (CELL + 30)
        out.paste(im, (x, y))
        e = man[n]
        sz = e["size_studs"]
        d.text((x + 8, y + CELL + 4), f"{n}  {e['triangles_total']}/{e['triangle_budget']}  "
               f"{sz['x']:g}x{sz['y']:g}x{sz['z']:g}", fill=(60, 50, 70), font=font)
    path = os.path.join(PREV, "lobby2", sheet + ".png")
    out.save(path)
    print("wrote", path)

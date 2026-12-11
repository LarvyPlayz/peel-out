"""Contact sheet for the houses family (B1): first view of every asset, labelled, -> assets/preview/lobby2/houses_contact.png.
Run with plain Python (Pillow): python src/art/blender/l2_house_contact.py [--all-views]"""
import os, sys
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
PREV = os.path.join(ROOT, "assets", "preview")
NAMES = ["L2_House_A", "L2_House_B", "L2_House_C", "L2_YardTower", "L2_Awning_A", "L2_Awning_B", "L2_MarketStall",
         "L2_NoticeBoard", "L2_SignPost"]
views = ["", "_2"] if "--all-views" in sys.argv else [""]
cell, cols = 512, 3 if len(views) == 1 else 4
tiles = [(n, v) for n in NAMES for v in views]
rows = (len(tiles) + cols - 1) // cols
sheet = Image.new("RGB", (cols * cell, rows * (cell + 40)), (233, 223, 230))
d = ImageDraw.Draw(sheet)
try:
    font = ImageFont.truetype("arial.ttf", 26)
except OSError:
    font = ImageFont.load_default()
for i, (n, v) in enumerate(tiles):
    im = Image.open(os.path.join(PREV, n + v + ".png")).convert("RGB").resize((cell, cell), Image.LANCZOS)
    x, y = (i % cols) * cell, (i // cols) * (cell + 40)
    sheet.paste(im, (x, y + 40))
    d.text((x + 12, y + 6), n + (" (back)" if v else ""), fill=(60, 40, 70), font=font)
out = os.path.join(PREV, "lobby2", "houses_contact%s.png" % ("_all" if len(views) > 1 else ""))
sheet.save(out)
print(out)

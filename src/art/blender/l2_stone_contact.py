"""Contact sheet for the stone family: first view of every asset, labelled with name + tris/budget.
Run with plain Python (Pillow): python src/art/blender/l2_stone_contact.py"""
import json, os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
NAMES = ["L2_GrandGate", "L2_SmallGate", "L2_GateLantern", "L2_PlazaSector_A", "L2_PlazaSector_B", "L2_TerraceSector",
         "L2_StairArc", "L2_SpawnPad", "L2_Balustrade", "L2_Bollard", "L2_LanternPost", "L2_BridgeSpan",
         "L2_BridgePost", "L2_ChuteTrough", "L2_ChuteTrestle", "L2_ChuteEnd", "L2_CraneArm"]
CELL, COLS, BAR = 400, 6, 30

man = json.load(open(os.path.join(ROOT, "assets", "export", "manifest.json")))
rows = (len(NAMES) + COLS - 1) // COLS
sheet = Image.new("RGB", (COLS * CELL, rows * (CELL + BAR)), (40, 36, 52))
d = ImageDraw.Draw(sheet)
try:
    font = ImageFont.truetype("arial.ttf", 17)
except OSError:
    font = ImageFont.load_default()
for i, n in enumerate(NAMES):
    x, y = (i % COLS) * CELL, (i // COLS) * (CELL + BAR)
    sheet.paste(Image.open(os.path.join(ROOT, "assets", "preview", n + ".png")).convert("RGB").resize((CELL, CELL)), (x, y))
    m = man[n]
    sz = m["size_studs"]
    d.text((x + 6, y + CELL + 5), f"{n}  {m['triangles_total']}/{m['triangle_budget']}  "
                                  f"{sz['x']:.0f}x{sz['y']:.0f}x{sz['z']:.0f}", fill=(255, 239, 207), font=font)
out = os.path.join(ROOT, "assets", "preview", "lobby2", "stone_contact.png")
os.makedirs(os.path.dirname(out), exist_ok=True)
sheet.save(out)
print(out)

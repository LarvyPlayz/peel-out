"""Contact sheet for the heartroot_b family (plain Python + Pillow): python src/art/blender/l2_hrb_contact.py
-> assets/preview/lobby2/heartroot_b_contact.png"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
PREV = os.path.join(ROOT, "assets", "preview")
CELLS = [("L2_HR_Peel", "L2_HR_Peel"), ("L2_HR_Peel_2", "L2_HR_Peel (back 3/4)"), ("L2_HR_Peel_4", "L2_HR_Peel (front elevation)"),
         ("L2_HR_Peel_3", "L2_HR_Peel (top)"), ("lobby2/peel_from_below", "L2_HR_Peel (from plaza, below)"),
         ("L2_HR_Deck", "L2_HR_Deck"), ("L2_HR_Hut", "L2_HR_Hut"), ("L2_HR_PodCluster", "L2_HR_PodCluster"),
         ("L2_HR_PodCluster_2", "L2_HR_PodCluster (back 3/4)"), ("L2_HangingPod", "L2_HangingPod"),
         ("L2_HR_BananaBunch", "L2_HR_BananaBunch")]

cell, bar, cols = 480, 36, 3
rows = (len(CELLS) + cols - 1) // cols
img = Image.new("RGB", (cols * cell, rows * (cell + bar)), (240, 236, 242))
d = ImageDraw.Draw(img)
try:
    font = ImageFont.truetype("arial.ttf", 22)
except OSError:
    font = ImageFont.load_default()
for i, (f, label) in enumerate(CELLS):
    x, y = (i % cols) * cell, (i // cols) * (cell + bar)
    p = os.path.join(PREV, f + ".png")
    assert os.path.exists(p), p
    img.paste(Image.open(p).convert("RGB").resize((cell, cell), Image.LANCZOS), (x, y + bar))
    d.text((x + 10, y + 6), label, fill=(60, 50, 80), font=font)
out = os.path.join(PREV, "lobby2", "heartroot_b_contact.png")
img.save(out)
print(out)

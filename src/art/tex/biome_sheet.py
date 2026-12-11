"""Contact sheet for the biome-kit variants beside Stucco / Peel: each map tiled 2x2 at its studs-per-repeat scale
(one cell = 24 studs), plain and multiplied by its biome tint. python src/art/tex/biome_sheet.py
-> assets/preview/lobby2/tex_biome_variants.png"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
T = os.path.join(ROOT, "assets", "export", "tex")
ROWS = [("Stucco", "Detail", 16, "D29C7C"), ("Peel", "Detail", 16, "E2B79A"), ("Sand", "Detail", 12, "E2B79A"),
        ("PeelInner", "Detail", 12, "A9C2F2"), ("Ice", "Detail", 16, "A9C2F2"), ("Weave", "Color", 4, "3A3888")]
CELL, STUDS = 360, 24
im = Image.new("RGB", (2 * CELL + 30, len(ROWS) * (CELL + 30) + 10), (236, 226, 228))
dr = ImageDraw.Draw(im)
font = ImageFont.load_default(size=20)
for r, (nm, ships, spr, tint) in enumerate(ROWS):
    tile = Image.open(os.path.join(T, f"{nm}_{ships}.png")).convert("RGB")
    px = max(1, round(CELL * spr / STUDS))
    t = tile.resize((px, px), Image.LANCZOS)
    plain = Image.new("RGB", (CELL, CELL))
    for x in range(0, CELL, px):
        for y in range(0, CELL, px):
            plain.paste(t, (x, y))
    k = np.array([int(tint[i:i + 2], 16) for i in (0, 2, 4)]) / 255
    tinted = Image.fromarray(np.clip(np.asarray(plain) * k, 0, 255).astype(np.uint8))
    y0 = 10 + r * (CELL + 30)
    im.paste(plain, (10, y0)); im.paste(tinted, (20 + CELL, y0))
    dr.text((10, y0 + CELL + 4), f"{nm} ({ships}, {spr} studs) x #{tint}", fill=(60, 40, 60), font=font)
im.save(os.path.join(ROOT, "assets", "preview", "lobby2", "tex_biome_variants.png"))
print("ok")

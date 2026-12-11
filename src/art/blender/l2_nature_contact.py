"""Contact sheets for the L2 nature family (plain Python + Pillow, not Blender):
    python src/art/blender/l2_nature_contact.py            -> assets/preview/lobby2/nature_*_contact.png
    python src/art/blender/l2_nature_contact.py OUT.png N1 N2 ...   -> ad-hoc review montage"""
import os, sys
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
PREV = os.path.join(ROOT, "assets", "preview")
FOLIAGE = ["L2_Palm_A", "L2_Palm_B", "L2_Tree_A", "L2_Tree_B", "L2_LeafPlant_A", "L2_LeafPlant_B", "L2_Bush_A",
           "L2_Bush_B", "L2_FlowerBed", "L2_PottedPlant", "L2_GrassTuft", "L2_Vine", "L2_Blossom"]
ROCK = ["L2_Boulder_A", "L2_Boulder_B", "L2_Boulder_C", "L2_FloatRock", "L2_IslandSkirt_A", "L2_IslandSkirt_B",
        "L2_IslandKeel", "L2_IsletBody", "L2_HighIslet", "L2_RopeBridgeFar", "L2_FallSheet"]


def sheet(names, out, cell=384, cols=4):
    rows = (len(names) + cols - 1) // cols
    img = Image.new("RGB", (cols * cell, rows * (cell + 28)), (233, 226, 232))
    d = ImageDraw.Draw(img)
    try:
        font = ImageFont.truetype("arial.ttf", 20)
    except OSError:
        font = ImageFont.load_default()
    for i, n in enumerate(names):
        p = os.path.join(PREV, n + ".png")
        x, y = (i % cols) * cell, (i // cols) * (cell + 28)
        if os.path.exists(p):
            img.paste(Image.open(p).convert("RGB").resize((cell, cell), Image.LANCZOS), (x, y + 28))
        d.text((x + 8, y + 4), n, fill=(60, 50, 80), font=font)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    img.save(out)
    print(out)


if __name__ == "__main__":
    if len(sys.argv) > 2:
        sheet(sys.argv[2:], sys.argv[1])
    else:
        sheet(FOLIAGE, os.path.join(PREV, "lobby2", "nature_foliage_contact.png"))
        sheet(ROCK, os.path.join(PREV, "lobby2", "nature_rock_contact.png"))

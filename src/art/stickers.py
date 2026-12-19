"""Gives every render in export/icons a fat ink outline and a white sticker edge, then a contact sheet to look at.
Run after src/art/blender/w3/icons.py:  python src/art/stickers.py"""
import os
from PIL import Image, ImageFilter

D = os.path.join(os.path.expanduser("~"), "Desktop", "Robloxian Games", "Peel Out", "export", "icons")
INK = (26, 18, 48)


def grow(a, px):
    for _ in range(px // 2):
        a = a.filter(ImageFilter.MaxFilter(5))
    return a.filter(ImageFilter.GaussianBlur(1.1)).point(lambda v: min(255, int(v * 1.5)))


names = sorted(n for n in os.listdir(D) if n.endswith(".png") and not n.startswith("_"))
for n in names:
    im = Image.open(os.path.join(D, n)).convert("RGBA")
    if im.info.get("sticker"):
        continue
    s = im.size[0]
    k = max(1, s // 256)
    a = im.getchannel("A")
    out = Image.new("RGBA", im.size)
    if s > 256:
        out.paste((255, 255, 255, 255), mask=grow(a, 14 * k // 2))
    out.paste(INK + (255,), mask=grow(a, 8 * k // (2 if s > 256 else 1)))
    out.alpha_composite(im)
    out.save(os.path.join(D, "_" + n))
W = 300
sheet = Image.new("RGBA", (W * 7, W * ((len(names) + 6) // 7)), (120, 200, 255, 255))
for i, n in enumerate(names):
    im = Image.open(os.path.join(D, "_" + n))
    im.thumbnail((W - 20, W - 20))
    sheet.alpha_composite(im, (i % 7 * W + 10, i // 7 * W + 10))
sheet.convert("RGB").save(os.path.join(D, "..", "icons_sheet.png"))
print(len(names), "icons")

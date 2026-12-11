"""Heartroot pass 12 comparison sheets (system python + PIL), after l2_hrc_render.py:
  pass12/cmp_<cam>.png             HT7 panel (left) | pass-12 render from the same camera (right)
  pass12/lowertree_vs_pass6_spawn.png   pass-6 | pass 12 | HT7 spawn panel
  pass12/turnaround.png            four-side orthographic turnaround (lower tree + accepted parts, no crown)
Copies -> assets/preview/lobby2/hr2/."""
import os, shutil
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
P12 = os.path.join(ROOT, "docs", "art-revamp2", "shots", "blender", "pass12")
REN = os.path.join(P12, "renders")
PREV = os.path.join(ROOT, "assets", "preview", "lobby2", "hr2")
HT7 = os.path.join(ROOT, "docs", "art-revamp2", "refs", "turnaround", "HT7_heartroot_cameras_paintover.png")
PANEL = {"spawn": (0, 0), "gate": (1, 0), "aerial": (0, 1), "deck": (1, 1)}
try:
    FONT = ImageFont.truetype("arial.ttf", 26)
except OSError:
    FONT = ImageFont.load_default()


def label(im, t):
    d = ImageDraw.Draw(im)
    w = d.textlength(t, font=FONT)
    d.rectangle((0, 0, w + 20, 40), fill=(30, 24, 40))
    d.text((10, 6), t, fill=(255, 255, 255), font=FONT)
    return im


def hstack(ims, gap=8):
    h = max(i.size[1] for i in ims)
    out = Image.new("RGB", (sum(i.size[0] for i in ims) + gap * (len(ims) - 1), h), (228, 222, 215))
    x = 0
    for i in ims:
        out.paste(i, (x, 0))
        x += i.size[0] + gap
    return out


def save(im, name):
    os.makedirs(PREV, exist_ok=True)
    p = os.path.join(P12, name)
    im.save(p)
    shutil.copy(p, os.path.join(PREV, name))
    print("[sheet]", p)


def ht7(cam, size):
    im = Image.open(HT7).convert("RGB")
    W, H = im.size
    cx, cy = PANEL[cam]
    return im.crop((cx * W // 2, cy * H // 2, (cx + 1) * W // 2, (cy + 1) * H // 2)).resize(size, Image.LANCZOS)


def main():
    for cam in PANEL:
        p = os.path.join(REN, f"r_{cam}.png")
        if not os.path.exists(p):
            continue
        r = Image.open(p).convert("RGB")
        save(hstack([label(ht7(cam, r.size), f"HT7 paint-over: {cam}"),
                     label(r, f"pass 12 lower tree (crown = blockout clay): {cam}")]), f"cmp_{cam}.png")
    p = os.path.join(REN, "r_spawn.png")
    p6 = os.path.join(ROOT, "docs", "art-revamp2", "shots", "blender", "pass6", "heartroot_assembled.png")
    if os.path.exists(p) and os.path.exists(p6):
        r = Image.open(p).convert("RGB")
        a = Image.open(p6).convert("RGB")
        a = a.crop((0, 0, a.size[1] * 3 // 2, a.size[1])).resize(r.size, Image.LANCZOS)
        save(hstack([label(a, "pass 6"), label(r, "pass 12 (crown = blockout clay)"), label(ht7("spawn", r.size), "HT7 spawn")]),
             "lowertree_vs_pass6_spawn.png")
    ts = [os.path.join(REN, f"turn_{t}.png") for t in "SENW"]
    if all(os.path.exists(t) for t in ts):
        ims = [label(Image.open(t).convert("RGB"), f"from {n}") for t, n in zip(ts, ("south", "east", "north", "west"))]
        top, bot = hstack(ims[:2]), hstack(ims[2:])
        out = Image.new("RGB", (top.size[0], top.size[1] + bot.size[1] + 8), (228, 222, 215))
        out.paste(top, (0, 0))
        out.paste(bot, (0, top.size[1] + 8))
        save(out, "turnaround.png")


main()

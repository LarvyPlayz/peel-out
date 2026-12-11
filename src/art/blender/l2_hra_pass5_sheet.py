"""Pass-5 montages (system Python + Pillow) after l2_hra_pass5.py:
  heartroot_assembled.png  K1-camera render beside the K1_hero_spawn_r2 crop of the tree
  heartroot_turnaround.png S / E / N / W ortho renders, each beside the matching S02_heartroot_turnaround_r1b row
Written to assets/preview/lobby2/ and docs/art-revamp2/shots/blender/pass5/."""
import os, shutil
from PIL import Image
import l2_mat_compare as MC

PASS5 = os.path.join(MC.ROOT, "docs", "art-revamp2", "shots", "blender", "pass6")
S02 = os.path.join(MC.REF, "kit", "S02_heartroot_turnaround_r1b.png")
K1 = os.path.join(MC.REF, "key", "K1_hero_spawn_r2.png")
ROWS = {"S": (330, 30, 1180, 350, "S02_r1b front (S)"), "E": (420, 355, 1090, 680, "S02_r1b side"),
        "N": (300, 680, 1110, 1015, "S02_r1b back (N)"), "W": (420, 355, 1090, 680, "S02_r1b side")}


def pair(a, b, h):
    a, b = MC.fit_h(a, h), MC.fit_h(b, h)
    out = Image.new("RGB", (a.width + b.width + 8, h), (236, 226, 230))
    out.paste(a, (0, 0))
    out.paste(b, (a.width + 8, 0))
    return out


def save(im, name):
    p = os.path.join(MC.OUT, name)
    im.save(p)
    os.makedirs(PASS5, exist_ok=True)
    shutil.copy(p, os.path.join(PASS5, name))
    print("wrote", p, im.size)


def main():
    mine = MC.label(Image.open(os.path.join(MC.OUT, "heartroot_assembled_raw.png")).convert("RGB"),
                    "pass6: K1 camera (0, 9, 106) -> (0, 30, 0), 70 deg, textured, lantern hour")
    ref = MC.label(Image.open(K1).convert("RGB"), "target: K1_hero_spawn_r2")
    save(pair(mine, ref, 1024), "heartroot_assembled.png")
    rows = []
    for t, (x0, y0, x1, y1, lab) in ROWS.items():
        a = MC.label(Image.open(os.path.join(MC.OUT, f"heartroot_turn_{t}.png")).convert("RGB"), f"pass6: from {t}")
        b = MC.label(Image.open(S02).convert("RGB").crop((x0, y0, x1, y1)), "target: " + lab)
        rows.append(pair(a, b, 640))
    W = max(r.width for r in rows)
    sheet = Image.new("RGB", (W, sum(r.height for r in rows) + 8 * (len(rows) - 1)), (236, 226, 230))
    y = 0
    for r in rows:
        sheet.paste(r, (0, y))
        y += r.height + 8
    save(sheet, "heartroot_turnaround.png")


main()

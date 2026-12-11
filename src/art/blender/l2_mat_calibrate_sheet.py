"""Compose pilot_calibration.png from l2_mat_calibrate.py's before.json / after.json (system Python + Pillow):
per material the target hex swatch, the rendered mean before and after calibration, the after panel, and numbers.
    python src/art/blender/l2_mat_calibrate_sheet.py"""
import os, json, shutil
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
CAL = os.path.join(ROOT, "assets", "preview", "lobby2", "calib")
OUT = os.path.join(ROOT, "assets", "preview", "lobby2", "pilot_calibration.png")
PASS4 = os.path.join(ROOT, "docs", "art-revamp2", "shots", "blender", "pass4")
lum = lambda c: 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def main():
    before, after = (json.load(open(os.path.join(CAL, t + ".json"))) for t in ("before", "after"))
    f, fb = ImageFont.load_default(size=17), ImageFont.load_default(size=20)
    rh, S = 84, 70
    im = Image.new("RGB", (1500, 60 + rh * len(after)), (238, 230, 234))
    d = ImageDraw.Draw(im)
    d.text((16, 12), "C1 calibration: flat panel per material, family mid hex, uniform white light. "
                     "Columns: target hex | before (mean) | after (mean) | after panel", fill=(60, 40, 64), font=fb)
    for i, (nm, a) in enumerate(after.items()):
        y = 50 + i * rh
        tgt = tuple(int(a["hex"][k:k + 2], 16) for k in (1, 3, 5))
        b = before.get(nm, a)["rendered"]   # materials newer than the before run: after only
        r = a["rendered"]
        d.text((16, y + 25), f"{nm} ({a['ships']})", fill=(60, 40, 64), font=fb)
        for x, col in ((260, tgt), (520, tuple(int(v) for v in b)), (840, tuple(int(v) for v in r))):
            d.rectangle((x, y, x + S, y + S), fill=col, outline=(90, 70, 90))
        d.text((340, y + 8), a["hex"], fill=(60, 40, 64), font=f)
        for x, rr in ((600, b), (920, r)):
            dl = 100 * (lum(rr) / lum(tgt) - 1)
            d.text((x, y + 8), "#%02X%02X%02X" % tuple(int(round(v)) for v in rr), fill=(60, 40, 64), font=f)
            d.text((x, y + 30), "RGB x " + " ".join(f"{rr[k] / tgt[k]:.2f}" for k in range(3)), fill=(60, 40, 64), font=f)
            d.text((x, y + 52), f"value {dl:+.1f}%", fill=(60, 40, 64), font=f)
        pan = Image.open(os.path.join(CAL, f"after_{nm}.png")).convert("RGB").resize((S, S))
        im.paste(pan, (1160, y))
        if a["ships"] == "Color":
            d.text((1240, y + 20), "ships _Color: hue from map,\nneutral ramp, gain 1", fill=(90, 70, 90), font=f)
        else:
            d.text((1240, y + 30), "vc_gain " + " ".join(f"{g:.3f}" for g in a["vc_gain"]), fill=(90, 70, 90), font=f)
    im.save(OUT)
    os.makedirs(PASS4, exist_ok=True)
    shutil.copy(OUT, os.path.join(PASS4, os.path.basename(OUT)))
    print("wrote", OUT)


main()

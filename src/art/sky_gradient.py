"""Lobby2 'lantern hour' gradient skybox (style.md §4 sky). python src/art/sky_gradient.py -> assets/export/sky/L2Sky_{Ft,Bk,Lf,Rt,Up,Dn}.png
Colour depends only on elevation, so the six faces are seamless whatever their orientation."""
import os
import numpy as np
from PIL import Image

N = 1024
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "export", "sky")
# elevation (deg) -> sRGB hex; below the horizon fades into the cloud-sea lavender
STOPS = [(-90, "8E78D0"), (-25, "A98BDA"), (-6, "E9A6CC"), (0, "FFC9A8"), (5, "FBB3B8"), (14, "F6A9C4"),
         (30, "B98FE0"), (55, "6C68D0"), (90, "3F4FC0")]


def ramp(el):
    xs = [s[0] for s in STOPS]
    cols = np.array([[int(s[1][i:i + 2], 16) for i in (0, 2, 4)] for s in STOPS], float)
    return np.stack([np.interp(el, xs, cols[:, c]) for c in range(3)], -1)


a = (np.arange(N) + 0.5) / N * 2 - 1
u, v = np.meshgrid(a, -a)  # v up
side = np.degrees(np.arctan2(v, np.sqrt(1 + u * u)))
top = np.degrees(np.arctan2(1, np.sqrt(u * u + v * v)))
os.makedirs(OUT, exist_ok=True)
for name, el in (("Ft", side), ("Bk", side), ("Lf", side), ("Rt", side), ("Up", top), ("Dn", -top)):
    Image.fromarray(ramp(el).round().astype(np.uint8)).save(os.path.join(OUT, f"L2Sky_{name}.png"))
assert abs(ramp(np.array([90.0]))[0][2] - 0xC0) < 1  # zenith blue channel self-check
print("ok")

"""Procedural tileable stylised ashlar texture set (ColorMap / NormalMap / RoughnessMap) for the material spike.
The colour map is a light, near-neutral DETAIL map (values ~0.55-1.0): vertex colours / MeshPart.Color supply the hue,
so one stone set serves every stone family. Run: python src/art/tex/paint_ashlar.py [out_dir] [size]"""
import os, sys
import numpy as np
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..", "..", "assets", "export", "_spike")
N = int(sys.argv[2]) if len(sys.argv) > 2 else 1024
rng = np.random.default_rng(7)
os.makedirs(OUT, exist_ok=True)

ROWS = 4                      # 4 courses per tile -> at StudsPerTile 12 a course is 3 studs (style: 5-9 blocks across a wall)
GAP, CHAM = 0.010, 0.030      # joint half-width and chamfer width, in tile units

y = (np.arange(N) + 0.5) / N
X, Y = np.meshgrid(y, y)

def blur(a, r):                # wrap-around box blur x2 (cheap gaussian, keeps tiling)
    for _ in range(2):
        for ax in (0, 1):
            a = sum(np.roll(a, s, ax) for s in range(-r, r + 1)) / (2 * r + 1)
    return a

def warp_noise(r):
    a = blur(rng.normal(0, 1, (N, N)), r)
    return a / (abs(a).max() + 1e-6)
X = (X + 0.012 * warp_noise(24)) % 1.0     # domain warp: hand-cut, slightly wonky blocks
Y = (Y + 0.010 * warp_noise(24)) % 1.0
row_h = np.diff(np.concatenate([[0], np.linspace(0, 1, ROWS + 1)[1:-1] + rng.uniform(-0.03, 0.03, ROWS - 1), [1]]))
row_y0 = np.concatenate([[0], np.cumsum(row_h)[:-1]])
dist = np.zeros((N, N)); tone = np.zeros((N, N)); bid = np.zeros((N, N), int)
k = 0
for r in range(ROWS):
    m = (Y >= row_y0[r]) & (Y < row_y0[r] + row_h[r])
    widths = []
    while sum(widths) < 1 - 0.18:
        widths.append(rng.uniform(0.18, 0.36))
    widths = np.array(widths) / sum(widths)                     # exact tile width -> seamless in X
    x0 = rng.uniform(0, 1)                                      # random offset; wrap with modulo
    edges = (x0 + np.concatenate([[0], np.cumsum(widths)])) % 1.0
    xs = X[m]
    for i in range(len(widths)):
        a, w = edges[i], widths[i]
        lx = (xs - a) % 1.0
        inb = lx < w
        dx = np.minimum(lx, w - lx)
        dy = np.minimum(Y[m] - row_y0[r], row_y0[r] + row_h[r] - Y[m])
        d = np.minimum(dx, dy)
        sub_d, sub_t, sub_b = dist[m], tone[m], bid[m]
        sub_d[inb] = d[inb]; sub_t[inb] = rng.uniform(-1, 1); sub_b[inb] = k
        dist[m], tone[m], bid[m] = sub_d, sub_t, sub_b
        k += 1

# chips: a few bites out of block edges (lower the plateau, wrap-aware)
chip = np.zeros((N, N))
for _ in range(14):
    cx, cy, rad = rng.uniform(0, 1), rng.uniform(0, 1), rng.uniform(0.012, 0.03)
    ddx = np.minimum(abs(X - cx), 1 - abs(X - cx)); ddy = np.minimum(abs(Y - cy), 1 - abs(Y - cy))
    chip = np.maximum(chip, np.clip(1 - np.hypot(ddx, ddy) / rad, 0, 1))
chip *= (dist < 0.06)          # only near edges

# height: 0 in joint, chamfer ramp, plateau 1 with a soft painterly dome
t = np.clip((dist - GAP) / CHAM, 0, 1)
h = np.where(dist < GAP, 0.0, 0.35 + 0.65 * (t * t * (3 - 2 * t)))
h = h - 0.45 * np.clip(chip * 2, 0, 1) * (h > 0)

h = blur(h, 2)

# colour (detail map): plateau ~0.86 +/- per-block tone, lighter worn edge band, darker joints, faint brush sweeps
edge_band = np.clip(1 - abs((dist - GAP - CHAM * 0.9) / (CHAM * 0.7)), 0, 1) * (dist > GAP)
sweep = blur(rng.normal(0, 1, (N, N)), 6); sweep = sweep / (abs(sweep).max() + 1e-6)
v = 0.84 + 0.07 * tone + 0.04 * sweep
v = v + 0.12 * edge_band
v = np.where(dist < GAP, 0.52, v)
v = v - 0.18 * np.clip(chip * 2, 0, 1) * (dist >= GAP)
v = np.clip(blur(v, 1), 0, 1)
warm = np.stack([v * 1.0, v * 0.985, v * 0.965], -1)            # very slight warmth; hue comes from vertex colour
Image.fromarray((warm * 255).astype(np.uint8)).save(os.path.join(OUT, "ashlar_color.png"))

# normal map (OpenGL +Y, which Roblox expects) from height, wrap-aware central differences
strength = 6.0
dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
n = np.stack([-dx, dy, np.ones_like(h)], -1)
n /= np.linalg.norm(n, axis=-1, keepdims=True)
Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(os.path.join(OUT, "ashlar_normal.png"))

rough = np.clip(0.86 + 0.08 * (dist < GAP) - 0.12 * edge_band + 0.02 * sweep, 0, 1)
Image.fromarray((rough * 255).astype(np.uint8)).save(os.path.join(OUT, "ashlar_rough.png"))

# self-check: seamless (left/right and top/bottom columns nearly equal)
c = np.asarray(Image.open(os.path.join(OUT, "ashlar_color.png"))).astype(float)
assert abs(c[:, 0] - c[:, -1]).mean() < 12 and abs(c[0] - c[-1]).mean() < 12, "not tileable"
print("ok", OUT, N, "blocks", k)

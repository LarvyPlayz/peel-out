"""Skywater_Caustic.png (KR kit B): 512^2 RGBA seamless tile of soft white-aqua caustic lines (warped Voronoi cell
edges, lines ~6 % of the tile wide, feathered), transparent elsewhere. For a Roblox `Texture` laid over an aqua
(#56CFC8, not Neon) pool part at 16 studs per tile (Kite Run basin, tag WaterFlow scrolls it slowly).
The field is a truly periodic function of (u, v) in [0, 1): it is sampled on the (N+1) x (N+1) corner grid, the
seam check asserts column 0 == column N and row 0 == row N (within 2/255), then the last row / column are dropped.
Run: python src/art/tex/make_caustic.py"""
import os, sys
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_textures import OUT, hexc, sstep, seam

N = 512
COLOR = "#E6FFF8"        # soft white-aqua
CELLS = 40               # Voronoi seeds per tile (~6 cells across: ~2.5 studs at 16 studs / tile, KR1)
HALF_W = 0.03            # feather reaches 0.03 each side: line ~6 % of the tile, bright core ~2 %


def periodic_noise(rng, u, v, terms=10, fmax=3):
    """Sum of sinusoids with integer frequencies: exactly periodic over [0, 1) in u and v. Range ~[-1, 1]."""
    out = np.zeros_like(u)
    for _ in range(terms):
        fx, fy = rng.integers(-fmax, fmax + 1, 2)
        if fx == 0 and fy == 0:
            fx = 1
        a = rng.uniform(0.5, 1.0) / np.hypot(fx, fy)
        out += a * np.sin(2 * np.pi * (fx * u + fy * v) + rng.uniform(0, 6.283))
    return out / (np.abs(out).max() + 1e-9)


def field(n=N, seed=31):
    rng = np.random.default_rng(seed)
    g = np.arange(n + 1) / n                     # corner grid incl. u = 1 (== u = 0 for a periodic field)
    v, u = np.meshgrid(g, g, indexing="ij")
    # domain warp (periodic): bends the straight Voronoi edges into wobbly caustic strands
    wu = u + 0.045 * periodic_noise(rng, u, v) + 0.012 * periodic_noise(rng, u, v, fmax=6)
    wv = v + 0.045 * periodic_noise(rng, u, v) + 0.012 * periodic_noise(rng, u, v, fmax=6)
    # jittered-grid seeds (even cells), torus distance
    k = int(np.ceil(np.sqrt(CELLS)))
    pts = [((i + rng.uniform(0.15, 0.85)) / k, (j + rng.uniform(0.15, 0.85)) / k) for i in range(k) for j in range(k)]
    pts = np.array(pts)[rng.permutation(k * k)[:CELLS]]
    f1 = np.full(u.shape, 9.0)
    f2 = np.full(u.shape, 9.0)
    for px, py in pts:
        du = (wu - px + 0.5) % 1.0 - 0.5
        dv = (wv - py + 0.5) % 1.0 - 0.5
        d = np.hypot(du, dv)
        f2 = np.where(d < f1, f1, np.minimum(f2, d))
        f1 = np.minimum(f1, d)
    edge = (f2 - f1) / 2                          # ~ distance to the nearest cell edge
    core = (1.0 - sstep(HALF_W * 0.1, HALF_W, edge)) ** 2            # bright core, feathered to 0 at the half-width
    halo = 0.1 * (1.0 - sstep(HALF_W * 0.6, HALF_W * 1.5, edge))    # faint soft halo round each strand
    # brightness varies along the strands (caustics pinch and swell), never fully off
    lit = 0.12 + 0.88 * sstep(-0.5, 0.6, periodic_noise(rng, u, v, fmax=5))   # strands break up
    a = np.clip(np.maximum(core, halo) * lit, 0, 1) * 0.85
    return a


def main():
    a = field()
    # seam check on the corner grid: the field at u = 1 must equal u = 0 (left == right, top == bottom)
    a8 = np.round(a * 255)
    dl = np.abs(a8[:, 0] - a8[:, -1]).max()
    dt = np.abs(a8[0, :] - a8[-1, :]).max()
    print(f"[seam] max |left - right| {dl:.0f}/255, max |top - bottom| {dt:.0f}/255")
    assert dl <= 2 and dt <= 2, "caustic tile is not seamless"
    a = a[:N, :N]
    rgba = np.dstack([np.broadcast_to(hexc(COLOR), (N, N, 3)), a])
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, "Skywater_Caustic.png")
    Image.fromarray(np.round(np.clip(rgba, 0, 1) * 255).astype(np.uint8), "RGBA").save(path, optimize=True)
    cov = (a > 0.05).mean()
    print(f"wrote {path}  coverage {cov:.1%}  mean alpha {a.mean():.3f}  wrap-step ratios {np.round(seam(path), 2)}")


if __name__ == "__main__":
    main()

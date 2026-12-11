"""Lantern-hour sky v2: the v1 elevation gradient (sky_gradient.py) plus painted sunset cloud streaks.
python src/art/sky_clouds.py -> assets/export/sky/L2Sky_{Ft,Bk,Lf,Rt,Up,Dn}.png (v1 kept in assets/export/sky/_gradient_v1).
Seam-proof by construction: every side face is the SAME image, mirror-symmetric left/right, and the clouds fade out below
33 deg elevation (a side face's top edge is at 35.3..45 deg), so faces match in any order / orientation Roblox uses.
shortcut: four identical cloud banks; paint a true 360 panorama once the face orientation is verified in Studio.
Biome skies (biomes.md): python src/art/sky_clouds.py JungleSky DesertSky StormSky AuroraSky WeaveSky
-> assets/export/sky/<Sky>_{Side,Up,Dn}.png + _preview_<Sky>.png (Side is used for Ft / Bk / Lf / Rt). No args = lantern."""
import os
import sys
import numpy as np
from PIL import Image

N = 1024
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "export", "sky")
STOPS = [(-90, "8E78D0"), (-25, "A98BDA"), (-6, "E9A6CC"), (0, "FFC9A8"), (5, "FBB3B8"), (14, "F6A9C4"),
         (30, "B98FE0"), (55, "6C68D0"), (90, "3F4FC0")]


def hexc(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def ramp(el, stops=None):
    stops = stops or STOPS
    xs = [s[0] for s in stops]
    cols = np.array([hexc(s[1]) for s in stops])
    return np.stack([np.interp(el, xs, cols[:, c]) for c in range(3)], -1)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def value_noise(x, y, seed):
    rng = np.random.default_rng(seed)
    g = rng.random((64, 64))
    xi, yi = np.floor(x).astype(int), np.floor(y).astype(int)
    xf, yf = x - xi, y - yi
    xf, yf = xf * xf * (3 - 2 * xf), yf * yf * (3 - 2 * yf)
    a, b = g[yi % 64, xi % 64], g[yi % 64, (xi + 1) % 64]
    c, d = g[(yi + 1) % 64, xi % 64], g[(yi + 1) % 64, (xi + 1) % 64]
    return a + (b - a) * xf + (c - a) * yf + (a - b - c + d) * xf * yf


def fbm(x, y, seed):
    return sum(value_noise(x * 2 ** o, y * 2 ** o, seed + o) / 2 ** o for o in range(5)) / 1.94


# Biome ramps (docs/art-revamp2/biomes.md section 2): elevation stops + cloud style. cloud = None: gradient only.
# cloud: (lo, hi) density threshold, (b0, b1) elevation band start, alpha, lit low, lit high, shade, puffs weight
RAMPS = {
    "LanternSky": dict(stops=STOPS, cloud=((0.50, 0.72), (1.0, 6.0), 0.78, "FFE6CC", "F3B6D6", "9C86D6", 0.2)),
    "JungleSky": dict(stops=[(-90, "A8D4BC"), (-25, "BFE3CC"), (-6, "CFEBD8"), (0, "E9F3C8"), (8, "D4EEC4"),
                             (24, "9ED8C0"), (55, "6CBACA"), (90, "4FA8C8")],
                      cloud=((0.48, 0.70), (2.0, 8.0), 0.72, "FFFCEE", "F2FAE6", "A6CFC2", 0.55)),
    "DesertSky": dict(stops=[(-90, "C6A2B6"), (-25, "DCB8BA"), (-6, "F0D2C6"), (0, "FFE7CF"), (6, "F2D6C6"),
                             (22, "A9C4EC"), (55, "779FDE"), (90, "5E8FD8")],
                      cloud=((0.60, 0.78), (8.0, 14.0), 0.42, "FFF6EE", "F4F2FA", "D2C4DE", 0.05)),
    "StormSky": dict(stops=[(-90, "26285A"), (-25, "34366E"), (-5, "5C4C88"), (-1, "B07AA0"), (0.6, "F2A98C"),
                            (2.5, "B07AA0"), (14, "5A5494"), (45, "3A3C7A"), (90, "2B2F66")],
                     cloud=((0.36, 0.62), (0.5, 3.0), 0.9, "D89AA0", "5C5896", "2E2E62", 0.15), stratus=0.75),
    "AuroraSky": dict(stops=[(-90, "181C4E"), (-25, "282E6C"), (-5, "4A50A0"), (0, "5A60B0"), (10, "3C4690"),
                             (30, "243070"), (60, "141C50"), (90, "0E1440")], cloud=None),
    "WeaveSky": dict(stops=[(-90, "0E0C2A"), (90, "0E0C2A")], cloud=None),
}

a = (np.arange(N) + 0.5) / N * 2 - 1
u, v = np.meshgrid(a, -a)  # v up
side = np.degrees(np.arctan2(v, np.sqrt(1 + u * u)))
top = np.degrees(np.arctan2(1, np.sqrt(u * u + v * v)))
au = np.abs(u)  # mirror symmetry
axes = smooth(0.06, 0.34, au) * (1 - smooth(0.66, 0.94, au))  # nothing on the mirror axes: hides the symmetry
upper = 1 - smooth(20.0, 33.0, side)
cu = np.cos(np.pi * u)  # symmetric AND flat at u = 0 and u = +-1: no crease on the mirror axes or the face edges  # gone below a side face's top edge (35.3..45 deg)


def clouds(sky_side, c):
    (d0, d1), (b0, b1), amax, lo, hi, shade, pw = c
    warp = fbm(au * 2.0, side * 0.08, 7) * 1.6
    streaks = fbm(au * 3.2 + warp, side * 0.42 + warp * 0.6, 21)  # long horizontal bands
    puffs = fbm(au * 7.0, side * 0.9, 40)
    dens = smooth(d0, d1, streaks * (1 - pw) + puffs * pw)
    alpha = (dens * smooth(b0, b1, side) * upper * axes * amax)[..., None]
    lit = hexc(lo) + (hexc(hi) - hexc(lo)) * smooth(4, 26, side)[..., None]
    cloud = lit + (hexc(shade) - lit) * (smooth(0.62, 0.95, streaks)[..., None] * 0.45)
    face = sky_side * (1 - alpha) + cloud * alpha
    return face


def stratus(face, c, amt):
    """Long flat streak layers across the whole face: they barely change along u, so the mirror axes cannot show."""
    s1 = fbm(cu * 0.6 + 2.0, side * 0.55, 61)
    s2 = fbm(cu * 1.2 + 5.0, side * 1.3, 77)
    dens = smooth(0.42, 0.66, 0.65 * s1 + 0.35 * s2)
    a2 = (dens * smooth(0.3, 2.5, side) * upper * amt)[..., None]
    lit = hexc(c[3]) + (hexc(c[4]) - hexc(c[3])) * smooth(1, 16, side)[..., None]
    col = lit + (hexc(c[5]) - lit) * (smooth(0.5, 0.9, s2)[..., None] * 0.5)
    return face * (1 - a2) + col * a2


def aurora(sky_side):
    """Two curtains (mint low, rose high), bright lower hem fading upward, vertical rays; added light."""
    out = sky_side.copy()
    for k, (base, amp, col, seed) in enumerate(((13.0, 1.4, "9CF0D0", 3), (20.0, 1.2, "F0A0D8", 9))):
        hem = base + amp * cu * (1 - 2 * k) + 1.5 * (fbm(cu * 1.5 + 2.0, np.full_like(au, k * 3.0), seed) - 0.5)
        above = side - hem
        curtain = smooth(-1.2, 0.6, above) * np.exp(-np.clip(above, 0, None) / 5.5)
        rays = 0.55 + 0.45 * smooth(0.35, 0.75, fbm(au * 40.0, side * 0.05, seed + 50))
        out += hexc(col) * (curtain * rays * upper * (0.45 + 0.55 * axes) * 0.7)[..., None]
    return np.clip(out, 0, 255)


def weave_grid(img):
    """Cream threads, pitch 32 px (32 cells per face, divides N): lines sit ON the face edges too, so neighbouring
    faces meet line to line in any orientation; every 8th thread brighter (edges and centre included)."""
    t = (np.arange(N) + 0.5) / N * 32
    d = np.abs(t - np.round(t)) * (N / 32)                 # px to the nearest thread
    line = np.exp(-(d / 0.9) ** 2)
    major = (np.round(t).astype(int) % 8 == 0)
    w = line * np.where(major, 0.20, 0.07)
    a2 = np.maximum(w[None, :], w[:, None])[..., None]
    return img * (1 - a2) + hexc("FFF4E0") * a2


def make(name):
    r = RAMPS[name]
    st = r["stops"]
    sky_side = ramp(side, st)
    face = clouds(sky_side, r["cloud"]) if r["cloud"] else sky_side
    if r.get("stratus"):
        face = stratus(face, r["cloud"], r["stratus"])
    up, dn = ramp(top, st), ramp(-top, st)
    if name == "AuroraSky":
        face = aurora(face)
    if name == "WeaveSky":
        face, up, dn = weave_grid(face), weave_grid(up), weave_grid(dn)
    assert np.abs(face[:, 0] - face[:, -1]).max() < 1e-6, name + ": side face must be mirror-symmetric"
    if name != "WeaveSky":
        assert np.abs(face[0] - sky_side[0]).max() < 0.5, name + ": nothing may reach the top edge"
    os.makedirs(OUT, exist_ok=True)
    if name == "LanternSky":  # the shipped v2 file names
        for f in ("Ft", "Bk", "Lf", "Rt"):
            Image.fromarray(face.round().astype(np.uint8)).save(os.path.join(OUT, f"L2Sky_{f}.png"))
        Image.fromarray(up.round().astype(np.uint8)).save(os.path.join(OUT, "L2Sky_Up.png"))
        Image.fromarray(dn.round().astype(np.uint8)).save(os.path.join(OUT, "L2Sky_Dn.png"))
        Image.fromarray(np.concatenate([face, face], 1).round().astype(np.uint8)).resize((1024, 512)).save(os.path.join(OUT, "_preview_two_faces.png"))
        return
    for f, img in (("Side", face), ("Up", up), ("Dn", dn)):
        Image.fromarray(img.round().astype(np.uint8)).save(os.path.join(OUT, f"{name}_{f}.png"))
    # preview: two side faces, with the Up face above the seam (how the cube meets at the top)
    pv = np.zeros((N + N // 2, 2 * N, 3))
    pv[N // 2:] = np.concatenate([face, face], 1)
    pv[:N // 2, N // 2:N + N // 2] = np.asarray(Image.fromarray(up.round().astype(np.uint8)).resize((N, N // 2)))
    Image.fromarray(pv.round().astype(np.uint8)).resize((1024, 768)).save(os.path.join(OUT, f"_preview_{name}.png"))


for nm in sys.argv[1:] or ["LanternSky"]:
    make(nm)
print("ok")

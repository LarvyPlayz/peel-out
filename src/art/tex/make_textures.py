"""The shared hand-painted PBR texture set, made seamless from the approved source tiles docs/art-revamp2/refs/tex/T_*.png.
Run: python src/art/tex/make_textures.py [Name ...]      (no names = everything, ~2 min)
Writes assets/export/tex/<Name>_{Color,Detail,Normal,Rough}.png, Decal_*.png, and
assets/preview/lobby2/tex_tiling_3x3.png. Normal maps are OpenGL (+Y = green up). See README.md."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
OUT = os.path.join(ROOT, "assets", "export", "tex")
PREV = os.path.join(ROOT, "assets", "preview", "lobby2")
SRC = os.path.join(ROOT, "docs", "art-revamp2", "refs", "tex")
N = 1024
LUMW = np.array([0.299, 0.587, 0.114])


def hexc(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)]) / 255.0


def lum(c):
    return c @ LUMW


def mix(a, b, t):
    t = np.asarray(t)[..., None] if np.ndim(t) else t
    return a + (b - a) * t


def sstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def gblur(a, s, wrap=True, sy=None):
    """Gaussian blur via FFT (periodic). sy = separate vertical sigma. wrap=False pads by reflection."""
    sy = s if sy is None else sy
    if not wrap:
        p = int(3 * max(s, sy)) + 1
        pad = ((p, p), (p, p)) + ((0, 0),) * (a.ndim - 2)
        return gblur(np.pad(a, pad, mode="reflect"), s, True, sy)[p:-p, p:-p]
    H, W = a.shape[:2]
    fy, fx = np.fft.fftfreq(H)[:, None], np.fft.rfftfreq(W)[None, :]
    k = np.exp(-2 * np.pi ** 2 * ((s * fx) ** 2 + (sy * fy) ** 2))
    if a.ndim == 3:
        k = k[..., None]
    return np.fft.irfft2(np.fft.rfft2(a, axes=(0, 1)) * k, s=(H, W), axes=(0, 1))


RNG = np.random.default_rng(11)


def noise(s, sy=None, n=N):
    a = gblur(RNG.normal(size=(n, n)), s, True, sy)
    return a / (np.abs(a).max() + 1e-9)


def resize(a, w, h):
    """Float Lanczos resize, any channel count."""
    chans = [a] if a.ndim == 2 else [a[..., i] for i in range(a.shape[2])]
    r = [np.asarray(Image.fromarray(c.astype(np.float32), "F").resize((w, h), Image.LANCZOS)) for c in chans]
    return r[0] if a.ndim == 2 else np.stack(r, -1)


def up_wrap(a, n=N):
    """Resize a periodic image to n x n without a seam (resample a 3x3 tiling, keep the centre)."""
    t = np.tile(a, (3, 3, 1) if a.ndim == 3 else (3, 3))
    return resize(t, 3 * n, 3 * n)[n:2 * n, n:2 * n]


def sharpen(a, s=1.6, amt=0.55):
    return a + amt * (a - gblur(a, s))


def bil(img, x, y):
    """Bilinear sample img (H, W, C) at float pixel coords, clamped."""
    H, W = img.shape[:2]
    x = np.clip(x, 0, W - 1.001)
    y = np.clip(y, 0, H - 1.001)
    x0, y0 = x.astype(int), y.astype(int)
    fx, fy = (x - x0)[..., None], (y - y0)[..., None]
    return (img[y0, x0] * (1 - fx) * (1 - fy) + img[y0, x0 + 1] * fx * (1 - fy)
            + img[y0 + 1, x0] * (1 - fx) * fy + img[y0 + 1, x0 + 1] * fx * fy)


# ---------------------------------------------------------------- source tiles (approved, docs/art-revamp2/refs/tex)
def src(name):
    return np.asarray(Image.open(os.path.join(SRC, f"T_{name}.png")).convert("RGB")).astype(float) / 255


def flatten(c, s=150):
    """Divide out any broad lighting gradient (luminance only)."""
    lo = gblur(lum(c), s, wrap=False)
    return c * (lo.mean() / lo)[..., None]


def prefilt(c):
    """Relays sample the 1254 px source at ~0.8x: a light pre-blur stops bilinear aliasing."""
    return gblur(c, 0.6, wrap=False)


bsrc = bil


# ---------------------------------------------------------------- seamless synthesis (min-cut quilting)
def cyc_cut(E):
    """Min-cost path through cost E (L, b), one column per row, steps of +-1, cyclic (end == start +-1)."""
    L, b = E.shape
    lo, hi = b // 4, b - b // 4
    best = None
    for s in range(lo, hi, 2):
        cum = np.full(b, np.inf); cum[s] = E[0, s]
        back = np.zeros((L, b), int)
        for i in range(1, L):
            c3 = np.stack([np.r_[np.inf, cum[:-1]], cum, np.r_[cum[1:], np.inf]])
            k = c3.argmin(0); back[i] = k - 1
            cum = c3.min(0) + E[i]; cum[:lo] = np.inf; cum[hi:] = np.inf
        e = min(range(s - 1, s + 2), key=lambda j: cum[j])
        if best is None or cum[e] < best[0]:
            best = (cum[e], e, back)
    _, e, back = best
    path = np.zeros(L, int); path[-1] = e
    for i in range(L - 1, 0, -1):
        path[i - 1] = path[i] + back[i, path[i]]
    return path


def quilt_x(I, brange):
    """Make I periodic in x: overlap its right end on its left start and cut along the best seam."""
    H, W = I.shape[:2]
    errs = {b: ((I[:, W - b:] - I[:, :b]) ** 2).mean() for b in range(*brange)}
    b = min(errs, key=errs.get)
    A, B = I[:, W - b:], I[:, :b]
    c = cyc_cut(gblur(((A - B) ** 2).sum(-1), 1.0, wrap=False))
    m = gblur((np.arange(b)[None, :] < c[:, None]).astype(float), 1.2, wrap=False)[..., None]
    O = I[:, :W - b].copy()
    O[:, :b] = m * A + (1 - m) * B
    return O


def quilt(I, frac=(.12, .30), fy=None):
    """Seamless in x then y. frac / fy = overlap search range as a fraction of width / height."""
    br = lambda f, n: (max(6, int(f[0] * n)), max(8, int(f[1] * n)))
    O = quilt_x(I, br(frac, I.shape[1]))
    return quilt_x(O.transpose(1, 0, 2), br(fy or frac, O.shape[0])).transpose(1, 0, 2)


def align_y(O, b=64, R=300, win=48, search=110):
    """Make an x-periodic texture with vertical flow (bark) periodic in y: measure how far each ridge in the bottom
    b rows sits sideways from its partner in the top b rows, bend the rows above them over R rows so they line up,
    then cross-fade the aligned bands. Period becomes H - b."""
    H, W = O.shape[:2]
    pb, pt = lum(O[-b:]).mean(0), lum(O[:b]).mean(0)
    pb, pt = pb - gblur(pb[None], 60)[0], pt - gblur(pt[None], 60)[0]
    xs = np.arange(0, W, 16)
    d = np.zeros(len(xs))
    for i, x0 in enumerate(xs):
        idx = np.arange(x0 - win, x0 + win) % W
        errs = [((pb[idx] - pt[(idx + sft) % W]) ** 2).sum() for sft in range(-search, search + 1)]
        d[i] = np.argmin(errs) - search
    dx = np.interp(np.arange(W), np.r_[xs, W], np.r_[d, d[0]])
    dx = gblur(np.tile(dx, (8, 1)), 40, sy=0.01)[0]                       # smooth, periodic in x
    w = sstep(H - b - R, H - b, np.arange(H))[:, None]
    xx = (np.arange(W)[None, :] - dx[None, :] * w) % W
    yy = np.repeat(np.arange(H)[:, None], W, 1).astype(float)
    Ow = bil(np.concatenate([O, O[:, :1]], 1), xx, yy)                 # one extra column so x wraps in bil
    a = sstep(0, b - 1, np.arange(b))[:, None, None]
    out = Ow[:H - b].copy()
    out[:b] = (1 - a) * Ow[H - b:] + a * O[:b]
    return out


# ---------------------------------------------------------------- relay helpers
def slice_axis(t, tl, s0, s1, m, kk, c0=False, c1=False, f=5.0):
    """9-slice along one axis: target coord t in [0, tl) -> [(source coord, weight)] x3. Margins of m source px
    keep scale kk (target px per source px); the interior stretches. A cut side (c0/c1) mirrors the far margin."""
    mt = m * kk
    a = s1 - t / kk if c0 else s0 + t / kk
    b = s0 + (tl - t) / kk if c1 else s1 - (tl - t) / kk
    i0, i1 = s0 + (0 if c0 else m), s1 - (0 if c1 else m)
    mid = i0 + (t - mt) * (i1 - i0) / max(tl - 2 * mt, 1)
    wa = np.clip((mt - t) / f + .5, 0, 1)
    wb = np.clip((t - (tl - mt)) / f + .5, 0, 1)
    return [(a, wa), (mid, np.clip(1 - wa - wb, 0, 1)), (b, wb)]


def nine(src4, tx, ty, w, h, box, m, kk, flip=False):
    """Colour for target-local coords (tx, ty) of a w x h block mapped onto source box (x0, x1, y0, y1, cuts)."""
    x0, x1, y0, y1, cl, cr, ct, cb = box
    if flip:
        tx = w - 1 - tx
    ax = slice_axis(tx, w, x0, x1, m, kk, cl, cr)
    ay = slice_axis(ty, h, y0, y1, m, kk, ct, cb)
    out = 0
    for sx, wx in ax:
        for sy, wy in ay:
            wgt = wx * wy
            if wgt.max() > 0:
                out = out + bsrc(src4, sx, sy) * wgt[..., None]
    return out


def phase(c, h, r, dy):
    """Courses are laid from y=0, so one course joint sits on the tile edge. The texture is periodic, so shift it
    half a course: the edge then runs through course faces and that joint is an interior one like the others."""
    return tuple(np.roll(a, dy, 0) for a in (c, h, r))


def bevel_h(d, joint, bev):
    """Height from distance-to-edge: 0 in the joint, smooth chamfer, 1 on the face."""
    return np.where(d < joint, 0.0, 0.3 + 0.7 * sstep(joint, joint + bev, d))


def band_h(c, s0=1.5, s1=30):
    L = lum(c)
    h = gblur(L, s0) - gblur(L, s1)
    return h / (h.std() + 1e-9)


YY, XX = np.mgrid[0:N, 0:N].astype(float)


# ---------------------------------------------------------------- materials (each: n -> colour, height, roughness, normal strength)
SIZE = {"Bronze": 512, "Moss": 512, "CanvasCoral": 512, "CanvasTeal": 512}   # materials-tech.md: these may be 512


def m_quilted(c, n, frac=(0, .06), s1=30, fy=None):
    c = np.clip(sharpen(up_wrap(quilt(c, frac, fy), n), 1.2, .25), 0, 1)
    return c, band_h(c, 3.0 * n / N, s1 * n / N)


def m_stucco(n):
    c, h = m_quilted(src("Stucco"), n)
    sat = (c.max(-1) - c.min(-1)) / (c.max(-1) + 1e-3)
    chip = gblur(sstep(.27, .34, sat), 2)               # honey stone showing through the plaster = dents
    # art-director fix C3: keep about a third of the chips (own RNG), heal the rest back to plaster
    rng = np.random.default_rng(23)
    keep = sstep(.25, .45, (lambda a: a / np.abs(a).max())(gblur(rng.normal(size=(n, n)), 70)))
    c = heal(c, (chip > 0.05) & (keep < 0.5), wrap=True)
    chip = chip * keep
    CHIPS["Stucco"] = chip
    return c, gblur(0.3 * h, 1.5) - 1.6 * chip, 0.9 + 0.04 * chip + 0.015 * noise(3), 4.0


def chip_tint(d, m):
    """C3: chips in the near-white map read as warm honey stone, not grey: slightly darker, warmer, light rim."""
    d = d * (1 - 0.06 * m)[..., None] * mix(np.ones(3), np.array([1.0, 0.88, 0.70]), 0.7 * m)
    rim = np.clip((gblur(m, 2.5) - m) * 3, 0, 1)
    return np.clip(mix(d, np.ones(3), 0.6 * rim), 0, 1)


def m_ashlar(n):
    s0 = prefilt(src("Ashlar"))
    s1 = np.roll(s0, -961, 1)                          # course-B bricks wrap the source edge: roll them whole
    # (image, x0, x1, y0, y1): joint centre to joint centre. The top course is cut by the tile edge, so unused.
    bricks = [(s0, 0, 701, 621, 934), (s0, 701, 1254, 621, 934), (s1, 0, 575, 307, 621), (s1, 575, 1254, 307, 621),
              (s1, 0, 575, 934, 1254), (s1, 575, 1254, 934, 1254)]
    rows = [256] * 4
    col = np.zeros((N, N, 3)); d = np.zeros((N, N)); y0 = 0
    for i, rh in enumerate(rows):
        w1 = RNG.uniform(.44, .58) * N
        x = (0.0 if i % 2 == 0 else 0.25 * N) + RNG.uniform(-.04, .04) * N   # running bond like the source
        for w in (w1, N - w1):
            img, bx0, bx1, by0, by1 = bricks[RNG.integers(len(bricks))]
            kk = rh / (by1 - by0)
            tx = (XX[y0:y0 + rh] - x) % N
            m = tx < w
            ty = YY[y0:y0 + rh][m] - y0
            sub = col[y0:y0 + rh]
            sub[m] = nine(img, tx[m], ty, w, rh, (bx0, bx1, by0, by1, 0, 0, 0, 0), 40, kk, RNG.random() < .5) * RNG.uniform(.96, 1.04)
            dd = d[y0:y0 + rh]
            dd[m] = np.minimum(np.minimum(tx[m], w - tx[m]), np.minimum(ty, rh - ty))
            x += w
        y0 += rh
    h = bevel_h(d, 8, 26) + 0.12 * band_h(col, 1.2, 12)
    r = 0.88 + 0.07 * (d < 9) + 0.02 * noise(4)
    return phase(col, gblur(h, 1.2), r, rows[0] // 2) + (9.0,)


def m_flagstone(n):
    c, h = m_quilted(src("Flagstone"), n)
    moss = gblur(sstep(-.02, .06, c[..., 1] - c[..., 0] * .8), 1.5)   # yellow-green joints
    hh = 1.6 * gblur(1 - moss, 5) + 0.25 * gblur(np.clip(h, -2, 2), 4)   # pillowed stones, soft surface
    return c, hh, 0.9 + 0.07 * moss + 0.015 * noise(4), 6.0


def m_rooftile(n):
    """Scallops re-laid on a wrapping lattice: 4 across x 6 rows (an odd row count cannot wrap with half-offset rows)."""
    s = prefilt(src("RoofTile")); L = lum(s)
    sw, rh = 310.0, 228.75
    cells = []
    for cy, xs in ((449, (199, 512, 827)), (684, (358, 668, 981)), (907, (197, 512, 826)), (1143, (361, 670, 981))):
        for cx in xs:  # refine each lip to the darkest row under the scallop centre
            cells.append((cx, cy - 60 + L[cy - 60:cy + 60, cx - 20:cx + 20].mean(1).argmin()))
    cur = np.array([L[389:489, x].argmin() for x in range(60, 1190)])
    dep = np.percentile(cur, 95) - np.percentile(cur, 5)
    nx, ny = 4, 6
    u, v = XX * (nx * sw / N) + sw / 4, YY * (ny * rh / N) + rh / 2
    g = lambda dx: dep * np.clip(np.abs(dx) / (sw / 2), 0, 1) ** 1.8

    def ctr(r, uu):
        off = (r % 2) * sw / 2
        j = np.round((uu - off) / sw)
        return j, uu - (j * sw + off)
    k = np.floor(v / rh)
    _, dxk = ctr(k, u)
    r = k + (v >= (k + 1) * rh - g(dxk))
    j, du = ctr(r, u)
    dv = v - (r + 1) * rh
    rid = ((r % ny) * nx + (j % nx)).astype(int)
    pick = RNG.integers(0, len(cells), nx * ny)[rid]
    flip = (RNG.random(nx * ny) < .5)[rid]
    cx = np.array(cells, float)[pick]
    col = bsrc(s, cx[..., 0] + np.where(flip, -du, du), cx[..., 1] + dv)
    col = col * (1 + 0.035 * RNG.uniform(-1, 1, nx * ny)[rid])[..., None]
    _, dup = ctr(r - 1, u)
    top = r * rh - g(dup); bot = (r + 1) * rh - g(du)
    sfrac = np.clip((v - top) / (bot - top), 0, 1)
    lip = bot - v
    h = (0.2 + 0.8 * sfrac ** 1.3) * (0.55 + 0.45 * sstep(0, 25, lip)) + 0.12 * np.cos(np.pi * du / sw)
    h = h + 0.08 * band_h(col, 1.2, 10)
    rr = 0.6 + 0.02 * noise(4) + 0.05 * sstep(0.2, -1.5, band_h(col, 1.0, 6))
    return col, gblur(h, 1.2), rr, 10.0


def gap_profile(img, yc, half):
    """Colour ratio across a horizontal plank gap (2*half+1 rows), relative to the board colour."""
    p = img[yc - half:yc + half + 1].mean(1)
    return p / img.reshape(-1, 3).mean(0)


def m_planks(n):
    """Boards re-laid in rows, cut into lengths with butt joints painted from the source's own gap profile."""
    img = prefilt(src("Planks"))
    boards = [(312, 626), (626, 939), (939, 1254)]      # gap centre to gap centre; the top board is cut by the edge
    prof = gap_profile(img, 626, 18); hl = len(prof) // 2
    rows = [256] * 4
    col = np.zeros((N, N, 3)); d = np.zeros((N, N)); y0 = 0
    for rh in rows:
        widths = [N]                                    # one long board per row per tile: one butt joint, staggered
        x = RNG.uniform(0, N)
        for w in widths:
            by0, by1 = boards[RNG.integers(len(boards))]
            kk = rh / (by1 - by0)
            tx = (XX[y0:y0 + rh] - x) % N
            m = tx < w
            t, ty = tx[m], YY[y0:y0 + rh][m] - y0
            sx0 = RNG.uniform(0, max(1.0, 1252 - w / kk))   # bil clamps the last px when the board is a hair long
            c = 0
            for sy, wy in slice_axis(ty, rh, by0, by1, 40, kk):
                c = c + bsrc(img, sx0 + t / kk, sy) * wy[..., None]
            e = np.minimum(t, w - t) / kk                 # butt joint at both ends (index hl = joint centre)
            idx = np.where(t < w / 2, hl + t / kk, hl - (w - t) / kk)
            pr = prof[np.clip(np.round(idx).astype(int), 0, len(prof) - 1)]
            c = np.where((e < hl)[..., None], c * pr, c) * RNG.uniform(.96, 1.04)
            col[y0:y0 + rh][m] = c
            dd = d[y0:y0 + rh]
            dd[m] = np.minimum(np.minimum(t, w - t), np.minimum(ty, rh - ty))
            x += w
        y0 += rh
    h = bevel_h(d, 6, 18) + 0.3 * band_h(col, 1.5, 14)
    r = 0.74 + 0.08 * (d < 7) + 0.02 * noise(3)
    return phase(col, gblur(h, 1.0), r, rows[0] // 2) + (8.0,)


def m_tealwood(n):
    c, _ = m_quilted(src("TealWood"), n)
    r = gblur(lum(c).mean(1)[:, None].repeat(4, 1), 0.01, sy=2)[:, 0]
    g1 = int(r.argmin())
    r[np.abs((np.arange(n) - g1 + n // 2) % n - n // 2) < 150] = 9
    g2 = int(r.argmin())
    # the source's top board edge is chipped paint with no gap below the wrap: paint one there from a real gap
    hw = 14
    prof = c[np.arange(g2 - hw, g2 + hw + 1)].mean(1) / c.reshape(-1, 3).mean(0)
    rows = np.arange(-hw, hw + 1) % n
    c[rows] = c[rows] * prof[:, None, :]
    # every board's painted butt joint sits on the source's x edge: slide each board sideways so they stagger
    cuts = sorted([0, g1, g2])
    for a0, a1 in zip(cuts, cuts[1:] + [n]):
        c[a0:a1] = np.roll(c[a0:a1], int(RNG.uniform(.2, .8) * n), 1)
    h = band_h(c, 1.5, 30)
    wood = gblur(sstep(.45, .65, c[..., 0]), 1.5)       # chipped paint shows tan wood: a bit lower, rougher
    return c, gblur(0.5 * h, 1.2) - 0.6 * wood, 0.72 + 0.06 * wood + 0.02 * noise(3), 8.0


def orient(L):
    """Dominant gradient angle (radians, image axes); 0 = vertical ridges."""
    gy, gx = np.gradient(gblur(L, 2, wrap=False))
    return 0.5 * np.arctan2(2 * (gx * gy).sum(), (gx * gx - gy * gy).sum())


def m_bark(n):
    """Oracle fix: the source's ridges run diagonally; rotate so they run vertically, crop, then make seamless."""
    s = src("Bark")
    a = np.degrees(orient(lum(s)))
    best = None
    for ang in (a, -a):
        im = Image.fromarray((s * 255).astype(np.uint8)).rotate(ang, Image.BICUBIC)
        side = int(s.shape[0] / (abs(np.cos(np.radians(a))) + abs(np.sin(np.radians(a))))) - 8
        o = (s.shape[0] - side) // 2
        r = np.asarray(im).astype(float)[o:o + side, o:o + side] / 255
        e = abs(orient(lum(r)))
        if best is None or e < best[0]:
            best = (e, r)
    assert best[0] < np.radians(8), f"bark ridges not vertical after rotation ({np.degrees(best[0]):.1f} deg)"
    O = align_y(quilt_x(best[1], (int(.08 * best[1].shape[1]), int(.3 * best[1].shape[1]))))
    c = np.clip(sharpen(up_wrap(O, n), 1.2, .25), 0, 1)
    h = band_h(c, 3.0, 24)
    return c, gblur(0.5 * h, 1.5), 0.8 + 0.03 * np.clip(-h, 0, 2) / 2 + 0.01 * noise(3), 7.0


def heal(c, mask, wrap=False):
    """Fill masked pixels by normalised convolution, coarse to fine (wrap=True for an already periodic image)."""
    known = (~mask).astype(float)
    out = None
    for s in (64, 32, 16, 8, 4, 2):
        den = gblur(known, s, wrap)
        est = gblur(c * known[..., None], s, wrap) / np.maximum(den, 1e-6)[..., None]
        out = est if out is None else np.where((den > .25)[..., None], est, out)
    return np.where(mask[..., None], out, c)


def m_peel(n):
    """Oracle fix: the source carries chipped, stucco-like patches; heal them and soften to satin with faint fibres."""
    s = src("Peel")
    sat = (s.max(-1) - s.min(-1)) / (s.max(-1) + 1e-3)
    L = lum(s)
    patch = (sat > np.percentile(sat, 50) + 0.06) | (L < gblur(L, 40, wrap=False) - 0.05)
    patch = gblur(patch.astype(float), 6, wrap=False) > 0.08                 # include their light rims
    s = heal(s, patch)
    lo = gblur(s, 10, wrap=False)
    s = lo + 0.55 * (s - lo)                                                 # satin: keep only faint strokes
    c, h = m_quilted(s, n)
    return c, gblur(0.25 * h, 1.5), 0.6 + 0.02 * np.clip(h, -1, 1), 4.0


def m_peelinner(n):
    c, h = m_quilted(src("PeelInner"), n, (0, .1), 20)
    return c, gblur(0.4 * h, 1.2), 0.62 + 0.02 * np.clip(-h, 0, 2), 4.0


def m_leaf(n):
    """Pass 9 (art director F3): the source's vein cell network read as cracked mud on every leaf. The quilt and the
    shared-RNG draws stay as they were (other maps byte-identical); the cells are blurred out, the colour swing is
    held to LEAF_SWING, and only faint, mostly parallel diagonal side-vein streaks (own RNG) remain. The modelled
    centre vein and the vertex-colour rim carry the leaf; normal about a third of before."""
    c, h0 = m_quilted(src("Leaf"), n, (0, .25), 20)
    grain = noise(4)                                         # same draw as before
    nz = _own_noise(61, n)
    yy, xx = np.mgrid[0:n, 0:n].astype(float) / n
    ph = 7 * (xx + yy) + 0.35 * nz(0.15 * n, 0.04 * n)      # 7 side veins per repeat along the diagonal, wavering
    d = np.abs(ph - np.round(ph))
    vein = np.exp(-(d / 0.05) ** 2) * (0.5 + 0.5 * sstep(-.5, .6, nz(0.03 * n, 0.12 * n)))
    soft = gblur(c, 10)
    m = soft.reshape(-1, 3).mean(0)
    soft = m + LEAF_SWING * (soft - m) / max(float(np.abs(lum(soft) - lum(m)).max()), 1e-6)
    c = np.clip(soft * (1 + 0.025 * vein)[..., None], 0, 1)  # side veins a touch lighter
    h = 0.35 * vein + 2.0 * (lum(soft) - lum(m))           # no cells: side veins + the broad soft swells
    return c, gblur(h, 1.5), 0.6 + 0.01 * grain + 0.02 * vein, 14.0


LEAF_SWING = 0.05   # max luminance deviation of the blurred leaf colour from its mean (detail contrast budget 6%)


def m_rock(n):
    c, h = m_quilted(flatten(src("Rock")), n, (.05, .3), 40)
    return c, gblur(0.7 * h, 1.5), 0.9 + 0.03 * np.clip(-h, 0, 2) + 0.01 * noise(3), 6.0


def m_grass(n):
    c, h = m_quilted(src("Grass"), n, (0, .25), 16)
    return c, gblur(0.6 * h, 1.2), 0.82 + 0.03 * np.clip(-h, 0, 2), 6.0


def m_canvas_coral(n):
    c, _ = m_quilted(src("CanvasCoral"), n, (0, .06), 6)
    L = lum(c)
    coral = sstep(.2, .35, c[..., 0] - c[..., 1])        # per-pixel dye mask, no blur
    lc, lk = np.median(L[coral < .5]), np.median(L[coral > .5])
    Ln = L / (lc + (lk - lc) * coral)                    # weave relief only: the stripes are dye, not height
    h = gblur(Ln, 0.8) - gblur(Ln, 5)
    return c, gblur(0.4 * h / h.std(), 0.8), 0.9 + 0.02 * noise(2, n=n), 4.0


def m_canvas_teal(n):
    """No source tile: the coral stripes of CanvasCoral hue-shifted to teal #2E8F8A; cream stripes stay."""
    c, h, r, k = m_canvas_coral(n)
    coral = sstep(.2, .35, c[..., 0] - c[..., 1])
    L = lum(c)
    teal = hexc("#2E8F8A")[None, None] * (L / np.median(L[coral > .5]))[..., None]
    return mix(c, np.clip(teal, 0, 1), coral), h, r, k


def m_bronze(n):
    """Oracle fix (S13 bottom row, S14 hinge and lantern cap): smooth mid-brown bronze, body #8A5E3C, lighter worn
    #C08A55 on the high spots (never gold or yellow), soft broad dents and a faint brushed grain. Painted, not quilted:
    the hammered source tile is retired. Bright edges come from the modelled trim + vertex colour (l2_mat.wear)."""
    noise(3, n=n)                                   # same draw as the old version: Moss and the decals stay byte-stable
    rng = np.random.default_rng(41)
    nz = lambda s, sy=None: (lambda a: a / (np.abs(a).max() + 1e-9))(gblur(rng.normal(size=(n, n)), s, True, sy))
    yy, xx = np.mgrid[0:n, 0:n].astype(float)
    dents = np.zeros((n, n))
    for _ in range(22):                             # broad, shallow, wrapped
        cx, cy, r = rng.uniform(0, n), rng.uniform(0, n), rng.uniform(.04, .09) * n
        dx, dy = (xx - cx + n / 2) % n - n / 2, (yy - cy + n / 2) % n - n / 2
        dents -= np.exp(-(dx * dx + dy * dy) / (2 * r * r)) * rng.uniform(.5, 1.0)
    h = 0.6 * dents + 0.5 * nz(0.07 * n)
    hn = (h - h.min()) / (h.max() - h.min())
    grain = nz(0.05 * n, 0.6)                       # brushed: long in x, a pixel across
    c = mix(hexc("#8A5E3C"), hexc("#C08A55"), 0.22 * sstep(.55, 1.0, hn))
    c = mix(c, hexc("#6E4930"), 0.10 * sstep(.45, .05, hn))
    c = np.clip(c * (1 + 0.035 * grain + 0.02 * nz(0.15 * n))[..., None], 0, 1)
    rough = 0.46 - 0.06 * sstep(.62, .95, hn) + 0.06 * sstep(.4, .08, hn) + 0.015 * grain
    METAL["Bronze"] = 0.6 - 0.1 * sstep(.4, .08, hn)   # satin, not mirror: keeps the mid-brown body under lavender sky
    return c, gblur(h + 0.04 * grain, 1.0), rough, 26.0


def m_stoneface(n):
    """NEW: joint-free stone face for assets whose blocks are MODELLED (voussoirs, balustrade blocks, slabs, steps), so a
    texture joint never doubles a modelled one. The stucco's plaster with its chips healed and its waves calmed, faint
    mottling, sparse soft hairline cracks and a few tiny chips. Own RNG: the shared stream stays byte-stable."""
    rng = np.random.default_rng(57)
    nz = lambda s: (lambda a: a / (np.abs(a).max() + 1e-9))(gblur(rng.normal(size=(n, n)), s))
    s = src("Stucco")
    sat = (s.max(-1) - s.min(-1)) / (s.max(-1) + 1e-3)
    s = heal(s, gblur(sstep(.27, .34, sat), 2, wrap=False) > .05)          # honey chips out
    cq, h = m_quilted(s, n)
    hp = cq - gblur(cq, 6 * n / N)                     # only the plaster's fine strokes: no quilt step, no broad waves
    c = cq.reshape(-1, 3).mean(0) + 0.5 * hp
    c = c * (1 + 0.035 * nz(0.06 * n) + 0.015 * nz(0.012 * n))[..., None]   # mottling
    h = gblur(h, 4) - gblur(h, 40)
    f = nz(0.09 * n) + 0.05 * nz(0.012 * n)                                   # crack = jagged zero contour of f
    gy, gx = (np.roll(f, -1, 0) - np.roll(f, 1, 0)) / 2, (np.roll(f, -1, 1) - np.roll(f, 1, 1)) / 2   # periodic
    d = np.abs(f) / (np.hypot(gx, gy) + 1e-6)                                 # px to the contour
    crack = np.exp(-(d / (1.1 * n / N)) ** 2) * sstep(.25, .6, nz(0.12 * n))   # only parts of it: sparse hairlines
    yy, xx = np.mgrid[0:n, 0:n].astype(float)
    chip = np.zeros((n, n))
    for _ in range(5):
        cx, cy, r = rng.uniform(0, n), rng.uniform(0, n), rng.uniform(6, 13) * n / N
        dx, dy = (xx - cx + n / 2) % n - n / 2, (yy - cy + n / 2) % n - n / 2
        a = np.arctan2(dy, dx)
        rr = np.hypot(dx, dy) / (r * (1 + 0.15 * np.sin(2 * a + rng.uniform(0, 6)) + 0.08 * np.sin(5 * a)))
        chip = np.maximum(chip, sstep(1.0, 0.7, rr))
    lip = gblur(chip, 1.5) - chip
    c = c * (1 - 0.26 * crack - 0.12 * chip + 0.10 * np.clip(lip, 0, 1) * 3)[..., None]
    hh = 0.12 * h - 0.8 * crack - 1.0 * gblur(chip, 1.0)
    return np.clip(c, 0, 1), gblur(hh, 1.0), 0.9 + 0.03 * crack + 0.02 * chip + 0.012 * nz(3), 5.0


def m_moss(n):
    c, h = m_quilted(src("Moss"), n, (0, .2), 14)
    return c, gblur(0.6 * h, 1.0), 0.95 + 0.02 * noise(3, n=n), 7.0


def _own_noise(seed, n):
    """Periodic noise from its own RNG (new materials never touch the shared RNG, so older maps and the decals stay
    byte-identical in a full run). nz(sx, sy) -> (n, n) in -1..1."""
    rng = np.random.default_rng(seed)
    return lambda s, sy=None: (lambda a: a / (np.abs(a).max() + 1e-9))(gblur(rng.normal(size=(n, n)), s, True, sy))


def m_petal(n):
    """NEW (pass 8): blossom / flower petal tissue (S06 blossoms, K1/K8 pink flowers). Painted, not quilted: soft satin
    pink with ~12 fine veins per repeat that run along V and fan slightly (spacing breathes with y), a faint lighter
    sheen, long tissue streaks. At 3 studs per repeat a 1-3 stud petal shows 4-10 veins: structure, not noise."""
    nz = _own_noise(71, n)
    yy, xx = np.mgrid[0:n, 0:n].astype(float) / n
    K = 12                                                       # veins per repeat (integer: wraps in x)
    ph = K * xx + 0.7 * np.sin(2 * np.pi * xx) * np.cos(2 * np.pi * yy) + 0.8 * nz(0.12 * n, 0.3 * n)
    d = np.abs(ph - np.round(ph))                                # 0 on a vein, 0.5 between
    fade = 0.55 + 0.45 * sstep(-.4, .5, nz(0.05 * n, 0.25 * n))   # veins come and go along their length
    vein = np.exp(-(d / 0.07) ** 2) * fade
    tissue = np.cos(2 * np.pi * ph) * -0.5 + 0.5                 # pillowed between veins (1 mid-way, 0 on a vein)
    sheen = sstep(.15, .8, nz(0.10 * n))                         # broad soft lighter patches
    streak = nz(0.004 * n, 0.08 * n)                             # long fine tissue fibres along V
    c = mix(hexc("#F7A6C2"), hexc("#FFD3E2"), 0.35 * sheen + 0.12 * tissue)
    c = mix(c, hexc("#E07FA6"), 0.45 * vein)
    c = np.clip(c * (1 + 0.025 * streak + 0.015 * nz(0.02 * n))[..., None], 0, 1)
    h = 0.5 * tissue - 0.9 * vein + 0.25 * nz(0.08 * n)
    rough = 0.55 + 0.05 * vein - 0.05 * sheen + 0.01 * streak
    return c, gblur(h, 1.2), rough, 5.0


def m_cloud(n):
    """NEW (pass 8): very soft painterly cloud surface (S08 lobes). Broad brush sweeps in two directions (horizontal and
    a periodic 45-degree shear), no hard lines, extremely low contrast (about +-3% luminance) so clouds stay soft and
    the vertex blush / lavender carries the look; height = gentle lumps only."""
    nz = _own_noise(83, n)
    sweep_h = nz(0.12 * n, 0.025 * n)                            # long in x, narrow in y: horizontal strokes
    s2 = nz(0.10 * n, 0.03 * n)
    sweep_d = np.stack([np.roll(s2[y], y) for y in range(n)])    # shear by y: 45-degree strokes, still periodic
    lumps = nz(0.09 * n)
    v = 0.5 * sweep_h + 0.35 * sweep_d + 0.3 * nz(0.04 * n) + 0.25 * lumps
    v = v / (np.abs(v).max() + 1e-9)
    c = mix(hexc("#F2DEE2"), hexc("#FFFFFF"), 0.5 + 0.5 * v)     # near-white, ~+-5% luminance swing (pass 8 r2: +-3%
    c = mix(c, hexc("#EADCF0"), 0.35 * sstep(.2, -.8, v))       # was invisible on a cloud); lavender in the low strokes
    return c, gblur(lumps, 4.0), 0.92 + 0.02 * v, 4.0


def m_sand(n):
    """NEW (biome kit, Dunewake): soft wind ripples. 10 asymmetric ripples per repeat (12 studs: about 1.2 studs apart)
    that wander and fork a little (periodic warp), gentle windward slope, short lee face; shaded from the height (light
    from the windward side) so ripples read as soft forms, not lines; faint grain. Own RNG."""
    nz = _own_noise(101, n)
    yy, xx = np.mgrid[0:n, 0:n].astype(float) / n
    ph = 10 * yy + 0.9 * nz(0.18 * n, 0.08 * n) + 0.25 * nz(0.05 * n) + 0.15 * np.sin(2 * np.pi * xx)
    f = ph - np.floor(ph)
    h = np.where(f < 0.7, f / 0.7, (1 - f) / 0.3)                     # sawtooth: long windward, short lee
    h = gblur(h, 4.0 * n / N) * (0.7 + 0.3 * sstep(-.5, .5, nz(0.1 * n)))   # soft crests, ripples fade in and out
    grain = nz(0.8, 0.8)
    slope = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * n / 60            # + on the lee side
    shade = np.clip(slope, -1, 1)
    c = mix(hexc("#F6E8DC"), hexc("#DCC2B8"), np.clip(0.4 + 0.3 * shade, 0, 1))
    c = np.clip(c * (1 + 0.02 * grain + 0.02 * nz(0.06 * n))[..., None], 0, 1)
    return c, gblur(h + 0.05 * grain, 1.0), 0.92 + 0.02 * grain, 5.0


def m_ice(n):
    """NEW (biome kit, Frostpeel): smooth glassy top, soft cloudy depth, a FEW deep cracks (the zero contour of a broad
    noise, kept only in parts) with a frosted white rim; low roughness except in the cracks. Own RNG."""
    nz = _own_noise(113, n)
    cloud = nz(0.08 * n) * 0.6 + nz(0.025 * n) * 0.4
    f = nz(0.16 * n) + 0.06 * nz(0.015 * n)
    gy, gx = (np.roll(f, -1, 0) - np.roll(f, 1, 0)) / 2, (np.roll(f, -1, 1) - np.roll(f, 1, 1)) / 2
    d = np.abs(f) / (np.hypot(gx, gy) + 1e-6)
    keep = sstep(-.35, .1, nz(0.14 * n))           # cracks along most of the contour, broken in a few places
    crack = np.exp(-(d / (7.0 * n / N)) ** 2) * keep           # ~0.1 stud wide at 16 studs per repeat
    rim = np.exp(-(d / (28.0 * n / N)) ** 2) * keep - crack
    c = mix(hexc("#E6ECFF"), hexc("#FFFFFF"), 0.5 + 0.5 * cloud)
    c = mix(c, hexc("#8E9AD0"), 0.85 * crack)
    c = mix(c, hexc("#FFFFFF"), 0.5 * np.clip(rim, 0, 1))
    h = 0.08 * cloud - 1.2 * crack
    rough = 0.12 + 0.04 * cloud + 0.5 * crack + 0.15 * np.clip(rim, 0, 1)
    return np.clip(c, 0, 1), gblur(h, 1.0), np.clip(rough, 0, 1), 6.0


def m_weave(n):
    """NEW (biome kit, Flickerweave): plain weave, 8 warp x 8 weft threads per repeat (4 studs),
    near-white rounded threads over and under each other on mid-grey gaps, so the Part colour tints it (ships _Color).
    8 threads per 4 studs (half a stud each): 16 read as grey noise beyond 10 studs (contact sheet).
    Own RNG for a faint fibre twist."""
    nz = _own_noise(127, n)
    T = 8
    yy, xx = np.mgrid[0:n, 0:n].astype(float) / n * T
    fx, fy = xx - np.floor(xx), yy - np.floor(yy)
    ix, iy = np.floor(xx).astype(int), np.floor(yy).astype(int)
    warp = np.clip(1 - ((fx - .5) / .40) ** 2, 0, 1) ** 0.5            # vertical thread profile (0 in the gap)
    weft = np.clip(1 - ((fy - .5) / .40) ** 2, 0, 1) ** 0.5
    # height along each thread is a sine that changes sign every cell: over, then under, continuous at cell edges
    hw = warp * (0.62 + 0.33 * np.sin(np.pi * (yy + ix + 1)))
    hf = weft * (0.62 + 0.33 * np.sin(np.pi * (xx + iy)))
    h = np.maximum(hw, hf)
    fibre = nz(0.6, 3.0) * (hw >= hf) + nz(3.0, 0.6) * (hf > hw)
    L = np.where(h > 0, 0.80 + 0.17 * h + 0.03 * fibre, 0.48)
    c = np.repeat(np.clip(L, 0, 1)[..., None], 3, -1)
    return c, gblur(h, 0.8), 0.85 - 0.1 * h, 6.0


MATS = {"Stucco": m_stucco, "Ashlar": m_ashlar, "Flagstone": m_flagstone, "RoofTile": m_rooftile,
        "Planks": m_planks, "Bark": m_bark, "Peel": m_peel, "PeelInner": m_peelinner, "Leaf": m_leaf, "Rock": m_rock,
        "Grass": m_grass, "CanvasCoral": m_canvas_coral, "CanvasTeal": m_canvas_teal, "TealWood": m_tealwood,
        "Bronze": m_bronze, "Moss": m_moss, "StoneFace": m_stoneface, "Petal": m_petal, "Cloud": m_cloud,
        "Sand": m_sand, "Ice": m_ice, "Weave": m_weave}
SIZE.update(Petal=512, Cloud=512, Weave=512)
# Petal (#FF8FB8) and Cloud (#FFF1EA) are painted with R = FF: vc_gain cannot lift a channel past 1.0, so their
# rendered red would sit at the map mean. A brighter map (Petal 0.975, Cloud 0.96) keeps them within ~2.5-4% of the hex.
DETAIL_TARGET = {"Petal": 0.975, "Cloud": 0.96}   # Cloud: room for its soft strokes under the 1.0 cap


def skywater_flow(n=512):
    """NEW (pass 8): NOT a MaterialVariant. RGBA flow overlay for Roblox `Texture` instances on __Water parts (the
    WaterFlow tag scrolls child Textures in V): aqua-white #BFFAF0 on alpha, painted light ripples across the flow
    and a few long brighter streaks running in V. Periodic both ways; returns (flow RGBA, still RGB over #7FF0E0)."""
    nz = _own_noise(97, n)
    yy, xx = np.mgrid[0:n, 0:n].astype(float) / n
    # ripples: wavy light lines across the flow (contours of a noise stretched along x), broken into dashes
    f = 6 * yy + 0.8 * nz(0.15 * n, 0.06 * n) + 0.25 * nz(0.04 * n)
    d = np.abs(f - np.round(f))
    ripple = np.exp(-(d / 0.08) ** 2) * sstep(-.4, .3, nz(0.06 * n, 0.02 * n))
    # streaks: five long thin strokes along V, wiggling a little, fading in and out
    rng = np.random.default_rng(98)
    streak = np.zeros((n, n))
    for _ in range(5):
        x0, w, ph, amp = rng.uniform(0, 1), rng.uniform(.006, .012), rng.uniform(0, 6.3), rng.uniform(.01, .03)
        dx = (xx - x0 - amp * np.sin(2 * np.pi * yy * rng.integers(1, 3) + ph) + .5) % 1 - .5
        life = sstep(.0, .6, np.sin(2 * np.pi * (yy + rng.uniform(0, 1))) * 0.5 + 0.5 + 0.3 * nz(0.05 * n, 0.2 * n))
        streak = np.maximum(streak, np.exp(-(dx / w) ** 2) * life)
    a = np.clip(0.75 * ripple + 0.7 * streak + 0.04 * sstep(.3, 1, nz(0.1 * n)), 0, 1)
    rgb = np.broadcast_to(hexc("#BFFAF0"), (n, n, 3))
    still = mix(np.broadcast_to(hexc("#7FF0E0"), (n, n, 3)), rgb, a)
    return np.dstack([rgb, a]), still


OVERLAYS = {"Skywater": skywater_flow}   # name -> fn; written as <name>_Flow.png (RGBA) + <name>_Still.png
DECALS = [("Decal_FootStain", "Decal", "bottom edge of a wall, tiles in U"), ("Decal_Chips", "Decal", "plaster chips"),
          ("Decal_Damp", "Decal", "damp band, tiles in U"), ("Decal_Soot", "Decal", "soot halo above a lamp")]
METAL = {}   # name -> metalness map, filled by the material function (Bronze only)
CHIPS = {}   # name -> chip mask for chip_tint (Stucco)

# assets/export/tex/materials.json: what the Studio import and l2_mat.py read. ships = the map used as the
# MaterialVariant ColorMap: "Detail" (near-white, hue from vertex colours) or "Color" (two-hue materials whose second
# hue would vanish in Detail: the canvas stripes, TealWood's pale chipped wood). base = BaseMaterial (footsteps).
SPEC = {"Stucco": (16, "Detail", "Plaster"), "Ashlar": (12, "Detail", "Slate"), "Flagstone": (16, "Detail", "Slate"),
        "StoneFace": (12, "Detail", "Slate"), "RoofTile": (8, "Detail", "Slate"), "Planks": (8, "Detail", "WoodPlanks"),
        "Bark": (10, "Detail", "Wood"), "Peel": (16, "Detail", "Plaster"), "PeelInner": (12, "Detail", "Plaster"),
        "Leaf": (6, "Detail", "Grass"), "Rock": (14, "Detail", "Rock"), "Grass": (8, "Detail", "Grass"),
        "CanvasCoral": (8, "Color", "Fabric"), "CanvasTeal": (8, "Color", "Fabric"), "TealWood": (8, "Color", "WoodPlanks"),
        "Bronze": (4, "Detail", "Metal"), "Moss": (6, "Detail", "Grass"),
        "Petal": (3, "Detail", "Fabric"), "Cloud": (40, "Detail", "Fabric"),
        "Sand": (12, "Detail", "Sand"), "Ice": (16, "Detail", "Plaster"), "Weave": (4, "Color", "Fabric")}


def write_spec():
    out = []
    for nm in MATS:
        spr, ships, base = SPEC[nm]
        maps = ["Color", "Detail", "Normal", "Rough"] + (["Metal"] if os.path.exists(os.path.join(OUT, nm + "_Metal.png")) else [])
        mean = np.asarray(Image.open(os.path.join(OUT, f"{nm}_{ships}.png")).convert("RGB")).reshape(-1, 3).mean(0) / 255
        gain = [round(float(1 / m), 3) for m in mean] if ships == "Detail" else [1.0, 1.0, 1.0]
        out.append({"name": nm, "ships": ships, "color_map": f"{nm}_{ships}.png", "maps": maps, "studs_per_repeat": spr,
                    "resolution": SIZE.get(nm, N), "base_material": base,
                    "vc_gain": gain})   # C1: vertex colour x gain -> painted hex on average (l2_mat.calibrate)
    over = [{"name": "Skywater_Flow", "file": "Skywater_Flow.png", "kind": "Texture", "parent": "__Water parts",
             "face": "Top (falls: Front)", "studs_per_tile": [12, 12], "color": "#BFFAF0", "transparency": 0,
             "scroll": "V (tag WaterFlow on the part; the game scrolls OffsetStudsV)",
             "preview_still": "Skywater_Still.png", "resolution": 512}]
    over += [{"name": nm, "file": nm + ".png", "kind": kind, "use": use, "resolution": 512} for nm, kind, use in DECALS]
    import json
    with open(os.path.join(OUT, "materials.json"), "w") as f:
        json.dump({"note": "README.md 'Which map ships'. Neon parts (__Glow, __Water) carry no MaterialVariant; "
                           "decals_and_overlays are Decal / Texture instances, not MaterialVariants.",
                   "materials": out, "decals_and_overlays": over}, f, indent=1)


# ---------------------------------------------------------------- map writers
def normal(h, k):
    """Tangent-space normal, OpenGL convention (+Y up = green brighter on faces lit from above)."""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2
    n = np.stack([-k * dx, k * dy, np.ones_like(h)], -1)
    return n / np.linalg.norm(n, axis=-1, keepdims=True) * .5 + .5


def detail(c, target=0.95, satk=0.35):
    """Near-white version that ships as the MaterialVariant ColorMap (materials-tech.md 6a): multiplied by the
    vertex-colour gradient, so luminance is rescaled to mean ~0.95 with a soft floor at 0.70 (joints) and a soft
    cap at 1.0 (worn edges), relative local contrast kept, saturation cut to 35% of the original and its mean cast
    removed per channel (C1 calibration: the map no longer shifts the painted hue; the last ~5% is vc_gain)."""
    L = lum(c) + 1e-4
    rel = 1 + satk * (c / L[..., None] - 1)
    rel = rel / rel.reshape(-1, 3).mean(0)
    g = target / L.mean()
    for _ in range(6):
        Ld = L * g
        Ld = np.where(Ld < .78, .70 + .08 * np.exp((Ld - .78) / .08), Ld)
        Ld = np.where(Ld > .96, 1.0 - .04 * np.exp(-(Ld - .96) / .04), Ld)
        g *= target / Ld.mean()
    return np.clip(Ld[..., None] * rel, 0, 1)


def save(a, name, mode="RGB"):
    a = np.clip(a, 0, 1)
    Image.fromarray(np.round(a * 255).astype(np.uint8), mode if a.ndim == 3 else "L").save(os.path.join(OUT, name + ".png"), optimize=True)


def seam(path):
    """Wrap-around edge difference (last column vs first, last row vs first) compared with interior neighbour pairs.
    Returns per axis (wrap / mean of all interior pairs, wrap / the busier of the 4-pair runs either side of the edge).
    The second number is the seam test: a seam spikes above both sides; busy structure at the edge does not."""
    a = np.asarray(Image.open(path)).astype(float)
    a = a.reshape(a.shape[0], a.shape[1], -1)
    out = []
    for ax in (1, 0):
        b = np.moveaxis(a, ax, 0)
        d = np.abs(np.diff(b, axis=0)).mean(axis=tuple(range(1, b.ndim)))
        w = np.abs(b[0] - b[-1]).mean()
        out += [w / d.mean(), w / max(d[:4].mean(), d[-4:].mean(), 0.75)]   # floor 0.75 level: a wrap step
    return out                                                  # under one 8-bit level is invisible (smooth StoneFace)


# ---------------------------------------------------------------- decals (512 RGBA)
def decals():
    n = 512
    y, x = np.mgrid[0:n, 0:n] / n
    nz = lambda s, sy=None: noise(s, sy, n)
    # foot stain: mauve rising from the bottom, cloudy top edge (tiles horizontally)
    top = 0.42 + 0.06 * nz(40, 400)[0] + 0.03 * nz(10, 400)[0]
    up = 1 - y
    a = sstep(top + .08, top - .12, up) * (0.85 + 0.15 * nz(12))
    a = np.clip(a * (0.55 + 0.45 * sstep(.5, 0, up)), 0, 1)
    c = mix(hexc("#C3A0C2"), hexc("#9A78A8"), sstep(.4, 0, up))
    yield "Decal_FootStain", np.dstack([c, a])
    # chips: plaster broken off to honey stone, cream lip, shadowed inner edge
    cx, cy, cr = [.3, .66, .5], [.32, .4, .74], [.16, .11, .13]
    d = np.full((n, n), 9.0)
    for i in range(3):
        ang = np.arctan2(y - cy[i], x - cx[i])
        rr = cr[i] * (1 + 0.25 * np.sin(3 * ang + i) + 0.12 * np.sin(7 * ang + 2 * i)) + 0.02 * nz(5)
        d = np.minimum(d, np.hypot(x - cx[i], y - cy[i]) / rr - 1)
    inside = d < 0
    # the honey stone underneath is the set's own Ashlar map, so chips match the walls they sit on
    st = np.asarray(Image.open(os.path.join(OUT, "Ashlar_Color.png")).convert("RGB").resize((n, n), Image.LANCZOS)) / 255
    st = mix(st, hexc("#8C6A5E"), 0.5 * sstep(-.12, -0.01, d) * sstep(.3, .7, y + x * .3))   # shadow under the lip
    lip = sstep(0.0, 0.03, d) * sstep(0.16, 0.05, d)
    c = np.where(inside[..., None], st, hexc("#FFF4E0"))
    a = np.where(inside, 1.0, lip)
    yield "Decal_Chips", np.dstack([c, a])
    # damp line: greenish band with a ragged top edge and faint drips
    edge = 0.55 + 0.04 * nz(30, 400)[0] + 0.02 * nz(6, 400)[0]
    drip = np.clip(nz(1.5, 60) * 3 - 1.5, 0, 1)
    a = sstep(edge - .005, edge + .015, y) * (0.75 - 0.35 * sstep(edge, 1.0, y)) + 0.3 * drip * sstep(edge - .2, edge, y) * (y < edge)
    a = np.clip(a * (0.85 + 0.15 * nz(8)), 0, 1)
    c = mix(hexc("#8FA05A"), hexc("#6F8A4E"), sstep(edge, edge + .2, y))
    yield "Decal_Damp", np.dstack([c, a])
    # soot: soft dark halo, rising more than falling, with streaks
    dx, dy = x - .5, (y - .55) * np.where(y < .55, .7, 1.3)
    r = np.hypot(dx, dy)
    streak = 0.85 + 0.15 * nz(3, 40)
    a = np.clip(sstep(.42, .05, r) * 0.75 * streak, 0, 1)
    c = mix(hexc("#5A4650"), hexc("#3A2E36"), sstep(.3, 0, r))
    yield "Decal_Soot", np.dstack([c, a])


# ---------------------------------------------------------------- previews
def tiling_preview(names):
    cell, cols = 420, 4
    rows = (len(names) + cols - 1) // cols
    im = Image.new("RGB", (cols * cell + 20, rows * (cell + 34) + 10), (236, 226, 228))
    dr = ImageDraw.Draw(im)
    font = ImageFont.load_default(size=22)
    for i, nm in enumerate(names):
        t = Image.open(os.path.join(OUT, nm + "_Color.png")).resize((cell // 3, cell // 3), Image.LANCZOS)
        x0, y0 = 10 + (i % cols) * cell, 10 + (i // cols) * (cell + 34)
        for a in range(3):
            for b in range(3):
                im.paste(t, (x0 + a * (cell // 3), y0 + b * (cell // 3)))
        dr.text((x0, y0 + cell - 6), nm, fill=(60, 40, 60), font=font)
    im.save(os.path.join(PREV, "tex_tiling_3x3.png"))


def main():
    os.makedirs(OUT, exist_ok=True); os.makedirs(PREV, exist_ok=True)
    want = sys.argv[1:] or list(MATS) + list(OVERLAYS)
    for nm in [w for w in want if w in OVERLAYS]:
        flow, still = OVERLAYS[nm]()
        save(flow, nm + "_Flow", "RGBA"); save(still, nm + "_Still")
        sf = seam(os.path.join(OUT, nm + "_Flow.png"))
        print(f"{nm + '_Flow':12s} wrap edge vs interior (global / local)  x {sf[0]:.2f}/{sf[1]:.2f} y {sf[2]:.2f}/{sf[3]:.2f}"
              f"  mean alpha {flow[..., 3].mean():.3f}")
        assert max(sf[1], sf[3]) < 1.4, f"{nm}_Flow: seam"
    for nm in [w for w in want if w in MATS]:
        n = SIZE.get(nm, N)
        c, h, r, k = MATS[nm](n)
        assert c.shape == (n, n, 3) and h.shape == r.shape == (n, n), nm
        d = detail(c, DETAIL_TARGET.get(nm, 0.95))
        save(c, nm + "_Color"); save(chip_tint(d, CHIPS[nm]) if nm in CHIPS else d, nm + "_Detail")
        save(normal(h, k * n / N), nm + "_Normal"); save(r, nm + "_Rough")
        if nm in METAL:
            save(METAL[nm], nm + "_Metal")
        sc = seam(os.path.join(OUT, nm + "_Color.png")); sn = seam(os.path.join(OUT, nm + "_Normal.png"))
        dl = lum(np.asarray(Image.open(os.path.join(OUT, nm + "_Detail.png"))) / 255).mean()
        print(f"{nm:12s} wrap edge vs interior (global / local)  colour x {sc[0]:.2f}/{sc[1]:.2f} y {sc[2]:.2f}/{sc[3]:.2f}"
              f"  normal x {sn[0]:.2f}/{sn[1]:.2f} y {sn[2]:.2f}/{sn[3]:.2f}  detail mean L {dl:.3f}")
        assert max(sc[1], sc[3], sn[1], sn[3]) < 1.4, f"{nm}: seam (wrap edge spikes over its neighbour pairs)"
    write_spec()
    if not sys.argv[1:]:
        for nm, a in decals():
            save(a, nm, "RGBA")
        tiling_preview(list(MATS))
        tot = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT))
        print(f"total {tot / 1e6:.1f} MB in {OUT}")


if __name__ == "__main__":
    main()

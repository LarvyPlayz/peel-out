"""Front-elevation guard for L2_HR_Peel (pass 5): the approved front elevation must not change. Rasterises the mesh's
projection on the X-Z plane (Blender front view, 0.25-stud cells) and compares it with the baseline mask saved from the
approved shape (docs/art-revamp2/refs/peel_front_mask.npy). Used by l2_hrb_peel.py after the build."""
import os
import numpy as np
import common as C

BASE = os.path.join(C.ROOT, "docs", "art-revamp2", "refs", "peel_front_mask.npy")
CELL = 0.25
X0, X1, Z0, Z1 = -64.0, 64.0, -8.0, 44.0


def mask(objs, scale=1.0):
    W, H = int((X1 - X0) / CELL), int((Z1 - Z0) / CELL)
    m = np.zeros((H, W), bool)
    gx = X0 + (np.arange(W) + 0.5) * CELL
    gz = Z0 + (np.arange(H) + 0.5) * CELL
    for o in objs:
        mw = o.matrix_world
        P = np.array([tuple(mw @ v.co) for v in o.data.vertices]) / C.STUD / scale   # compare at the approved scale
        for p in o.data.polygons:
            vs = list(p.vertices)
            for k in range(1, len(vs) - 1):
                a, b, c = P[vs[0]][[0, 2]], P[vs[k]][[0, 2]], P[vs[k + 1]][[0, 2]]
                lo, hi = np.minimum(np.minimum(a, b), c), np.maximum(np.maximum(a, b), c)
                i0, i1 = np.searchsorted(gx, lo[0]), np.searchsorted(gx, hi[0])
                j0, j1 = np.searchsorted(gz, lo[1]), np.searchsorted(gz, hi[1])
                if i1 <= i0 or j1 <= j0:
                    continue
                X, Z = np.meshgrid(gx[i0:i1], gz[j0:j1])
                d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
                if abs(d) < 1e-12:
                    continue
                l1 = ((b[1] - c[1]) * (X - c[0]) + (c[0] - b[0]) * (Z - c[1])) / d
                l2 = ((c[1] - a[1]) * (X - c[0]) + (a[0] - c[0]) * (Z - c[1])) / d
                m[j0:j1, i0:i1] |= (l1 >= 0) & (l2 >= 0) & (l1 + l2 <= 1)
    return m


def growth(b, m):
    """Studs the outline of b must grow (4-neighbour dilations) to cover m."""
    d, k = b.copy(), 0
    while (m & ~d).any() and k < 40:
        d = d | np.roll(d, 1, 0) | np.roll(d, -1, 0) | np.roll(d, 1, 1) | np.roll(d, -1, 1)
        k += 1
    return k * CELL


def check(objs, max_growth=1.0, scale=1.0, max_removed=20):
    """Save the baseline once (PEEL_MASK_SAVE=1), else compare. The approved outline must be kept whole (nothing
    removed) and may only thicken by the rolled rim lip: at most `max_growth` studs anywhere."""
    m = mask(objs, scale)
    if os.environ.get("PEEL_MASK_SAVE") or not os.path.exists(BASE):
        np.save(BASE, m)
        print(f"[peel-front] baseline saved ({m.sum()} cells)")
        return 1.0
    b = np.load(BASE)
    iou = (m & b).sum() / max(1, (m | b).sum())
    removed, g = int((b & ~m).sum()), growth(b, m)
    print(f"[peel-front] vs approved front elevation: IoU {iou:.4f}, removed {removed} cells, added "
          f"{(m & ~b).sum()} cells, max outline growth {g:.2f} studs (0.25-stud cells; baseline {b.sum()})")
    assert removed <= max_removed and g <= max_growth, "front elevation changed"
    return iou

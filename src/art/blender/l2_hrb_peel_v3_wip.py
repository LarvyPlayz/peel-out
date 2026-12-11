"""L2_HR_Peel v3 (pass 10, D31/D32 + crown geometry v3 "Tiers"): the Great Peel crown. The old two-horn crown is kept
as l2_hrb_peel_pass6.py and assets/export/_baseline_pass6/ (revert = copy back).

Three stacked rings of identical petals on ONE vertical axis through the trunk top (1, 43, 0), alternating pitch:
  tier 1 DOWN  six long pages at 30/90/../330: leave the centre nearly level, hump, drape down and out, tips rolled up
               and in to fat scrolls (pink lining inside the roll)
  tier 2 UP    six shorter petals at 0/60/../300 (fill tier 1's gaps): rise at ~45 deg and curl OUTWARD into the
               biggest scrolls (cream outside, pink inside)
  tier 3 DOWN  six short broad petals at 30/90/../330 folding outward round the glow bud (a collar)
  glow         round Neon bud exactly on the axis.
Petal form (assets/Heartroot.md "Crown form"): loft along the spine, domed 14 % of width, 2.8-3.4 thick at the centre
line thinning to the rim, rim rolled under into a 1.2 bead, 0.6 crease on top, one raised rib underneath, two or three
slow lobes per edge (both edges in phase, so every petal is mirror-symmetric), tip scroll of 1.25-1.35 turns with the
radius shrinking and the width tapering to 60 %. Top = Peel, underside + scroll linings = PeelInner, glow = Neon.
Placement is checked with the blockout's crown_clearance() (+ the cascade-ring limb) and the v3 checks a-c
(tilt, 360 deg coverage and elevation balance, spawn/gate views) -> docs/art-revamp2/shots/blender/pass10/crown_numbers.json.
Lobby studs (x east, y up, z south); pivot = trunk top centre; front = Blender -Y.
    blender -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_hrb_peel.py"""
import os, sys, math, json, types
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
import common as C
import l2_hrb_util as U
import l2_hra_util as HU
import l2_hra_strands as S
import l2_mat as M


def _lib(fname, modname):
    """Import a review script that calls main() at module level, without running main()."""
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), fname)
    lines = open(path, encoding="utf-8").read().rstrip().splitlines()
    assert lines[-1].strip() == "main()", f"{fname}: expected a trailing main() call"
    mod = types.ModuleType(modname)
    mod.__file__ = path
    sys.modules[modname] = mod
    exec(compile("\n".join(lines[:-1]) + "\n", path, "exec"), mod.__dict__)
    return mod


_only = os.environ.get("L2_ONLY")
BO = _lib("l2_heartroot_blockout.py", "_hr_blockout")      # crown_clearance(), obstacles, cameras, BVH helpers
if _only is None:
    os.environ.pop("L2_ONLY", None)
else:
    os.environ["L2_ONLY"] = _only

NAME = "L2_HR_Peel"
OUT = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "pass10")
PIVOT = Vector(S.trunk_top_centre())          # (1.0, 43, 0): the crown's vertical axis passes through it
UP = Vector((0, 1, 0))
PART_MAX, BUDGET = 18000, 40000
LIMB_TIP = [Vector(p[:3]) for p in BO.LIMB[-5:]]  # the cascade ring's bark limb, outer part (curled tip up to Y 51.2)

# One profile per tier: spine (rho, y above the pivot), width by rho, scroll (R start, R end, turns, roll: +1 up/in
# toward the top face, -1 out/down toward the underside), centre thickness, stem gap (V kept open on the bisectors).
TIERS = {
    1: dict(bearings=(30, 90, 150, 210, 270, 330), dir="down",
            spine=[(6.0, -0.6), (12.0, 0.3), (18.0, 7.6), (24.0, 11.9), (30.0, 13.4), (36.0, 13.0), (41.0, 10.4),
                   (45.5, 6.9), (48.5, 4.7)],
            width=[(6, 6), (14, 13), (22, 24), (30, 30), (38, 30), (44, 25), (49, 18)],
            scroll=(6.0, 2.3, 1.3, +1), thick=3.4, lobes=2.5, stem_gap=4.2),
    2: dict(bearings=(0, 60, 120, 180, 240, 300), dir="up",
            spine=[(5.5, 19.5), (9.0, 23.0), (13.5, 27.0), (18.5, 31.0), (23.0, 34.3), (26.0, 36.2)],
            width=[(5.5, 6), (9, 10), (14, 17), (20, 20), (26, 13)],
            scroll=(7.0, 2.5, 1.3, -1), thick=3.2, lobes=2.0, stem_gap=0.0),
    3: dict(bearings=(30, 90, 150, 210, 270, 330), dir="down",
            spine=[(1.5, 22.5), (4.5, 23.8), (7.5, 23.0), (10.0, 20.8)],
            width=[(1.5, 5), (5, 9), (8, 10), (10, 8)],
            scroll=(2.6, 1.2, 1.25, +1), thick=2.6, lobes=1.5, stem_gap=0.0),
}
GLOW_Y, GLOW_R = 13.0, 5.5                    # bud centre above the pivot, radius: cradled in tier 1, under tier 2
if os.environ.get("PEEL_TUNE"):              # measuring-loop hook: JSON overrides
    _o = json.loads(os.environ["PEEL_TUNE"])
    for _t, _d in _o.get("TIERS", {}).items():
        TIERS[int(_t)].update(_d)
    GLOW_Y, GLOW_R = _o.get("GLOW_Y", GLOW_Y), _o.get("GLOW_R", GLOW_R)
DOME, CREASE, RIB, BEAD, LOBE = 0.14, 0.6, 1.0, 1.2, 0.12
SWITCH = math.radians(80)                     # roll toward the top: past this the inside (geometric top) is pink
TOPF = (-0.92, -0.66, -0.38, -0.15, 0.0, 0.15, 0.38, 0.66, 0.92)
BOTF = (0.8, 0.5, 0.22, 0.07, 0.0, -0.07, -0.22, -0.5, -0.8)
BEAD_R = (70, 20, -30, -80, -130)
BEAD_L = (310, 260, 210, 160, 110)
SEG = ['t'] * (len(TOPF) - 1) + ['bt'] * 3 + ['bb'] * 2 + ['b'] * (len(BOTF) + 1) + ['bb'] * 2 + ['bt'] * 3
NV = len(TOPF) + len(BEAD_R) + len(BOTF) + len(BEAD_L)
assert len(SEG) == NV
CREAM = tuple(C._srgb(h) for h in ("#E8B3A8", "#F6CFA4", "#FFEFCF"))     # shade, mid, lit: cream-peach, never yellow
PINK = tuple(C._srgb(h) for h in ("#B9608A", "#E98BA0", "#F3B9B0"))      # PeelInner ramp (material-pass-guide)
LAV = C._srgb("#B48CBA")
GLOW = ("#FFF0CE", "#FFE2B8", "#FFC79A")
# crown hangers (existing L2_HR_BananaBunch / L2_HR_PodCluster), symmetric: (asset, plan bearing, plan radius)
BUNCH, CLUSTER = "L2_HR_BananaBunch", "L2_HR_PodCluster"
HANG = ([(BUNCH, b, 21.0) for b in (30, 90, 150, 210, 270, 330)]         # nothing on 0 / 180: the glow's sight lines
        + [(CLUSTER, b, 30.0) for b in (60, 120, 240, 300)])


def glow_centre():
    return PIVOT + UP * GLOW_Y


def _arc(pts):
    a = [0.0]
    for p, q in zip(pts, pts[1:]):
        a.append(a[-1] + (q - p).length)
    return a


def _resample(pts, n):
    a = _arc(pts)
    out = []
    for i in range(n + 1):
        t = a[-1] * i / n
        j = max(1, next((k for k in range(1, len(a)) if a[k] >= t - 1e-9), len(a) - 1))
        u = (t - a[j - 1]) / max(1e-9, a[j] - a[j - 1])
        out.append(pts[j - 1].lerp(pts[j], u))
    return out


def section(lo, hi, D, crease, Tc, rb, rib):
    """Closed 28-point cross-section (x along L, y along N); y = 0 is the spine (centre-line top before the crease)."""
    hw = lambda f: hi if f > 0 else -lo
    yt = lambda f: -D * f * f - crease * math.exp(-(f / 0.13) ** 2)
    yb = lambda f: yt(f) - Tc * (1 - 0.62 * f * f) - rib * math.exp(-(f / 0.07) ** 2)
    pts = [(f * hw(f), yt(f)) for f in TOPF]
    cr = (0.92 * hi + 0.25 * rb, yt(0.92) - rb)
    pts += [(cr[0] + rb * math.cos(math.radians(a)), cr[1] + rb * math.sin(math.radians(a))) for a in BEAD_R]
    pts += [(f * hw(f), yb(f)) for f in BOTF]
    cl = (0.92 * lo - 0.25 * rb, yt(-0.92) - rb)
    pts += [(cl[0] + rb * math.cos(math.radians(a)), cl[1] + rb * math.sin(math.radians(a))) for a in BEAD_L]
    return pts


def petal_geo(tier, bearing):
    """Lobby-space geometry of one petal of `tier` at `bearing`: verts, faces, per-face (surface, lining) tags,
    per-vertex paint data and info (hump, tip, curl)."""
    T_ = TIERS[tier]
    R0, R1, turns, roll_dir = T_["scroll"]
    body = BO.catmull2(T_["spine"], 10)
    L_sp = _arc(body)[-1]
    body = _resample(body, max(4, round(L_sp / 4.0)))
    arc_body = _arc(body)
    nbody = len(body)
    tb = (body[-1] - body[-2]).normalized()
    th = math.atan2(tb.y, tb.x)
    K = round(turns * (9 + R0))
    dth = roll_dir * 2 * math.pi * turns / K
    scroll, p = [], body[-1].copy()
    for k in range(K):
        R = R0 + (R1 - R0) * (k + 0.5) / K
        p = p + Vector((math.cos(th + dth / 2), math.sin(th + dth / 2))) * R * abs(dth)
        th += dth
        scroll.append(p.copy())
    pts2 = body + scroll
    D3 = S.polar(bearing, 1.0)
    P3 = [PIVOT + D3 * q.x + UP * q.y for q in pts2]
    L0 = UP.cross(D3).normalized()
    half = math.pi / len(T_["bearings"])
    verts, vdat, rings, centre_idx = [], [], [], []
    last = None
    for i, (p, q2) in enumerate(zip(P3, pts2)):
        T = (P3[min(i + 1, len(P3) - 1)] - P3[max(i - 1, 0)]).normalized()
        N = T.cross(L0).normalized()
        if i < nbody:
            sb, u = arc_body[i] / arc_body[-1], 0.0
            w = BO.interp(T_["width"], q2.x)
            if T_["stem_gap"]:                        # narrow stem: the V on each bisector stays open near the axis
                w = min(w, max(5.0, 2 * (math.sin(half) * q2.x - T_["stem_gap"]) / math.cos(half)))
            env = S.smooth(sb / 0.15) * (1 - S.smooth((sb - 0.8) / 0.15))
            w *= 1 + LOBE * env * math.sin(2 * math.pi * T_["lobes"] * sb)
            lo, hi = -w / 2, w / 2
            last = w
            D = DOME * w * S.smooth(sb / 0.12)
            cre, rib, Tc = CREASE, RIB * S.smooth(sb / 0.1), T_["thick"] * (1 - 0.2 * S.smooth((sb - 0.6) / 0.4))
        else:
            k = i - nbody + 1
            sb, u = 1.0, k / K
            w = last * (1 - 0.4 * u)
            lo, hi = -w / 2, w / 2
            fade = 1 - S.smooth(u / 0.25)
            D = min(DOME * last * fade, 0.04 * w)
            cre, rib = CREASE * fade, RIB * fade * 0.5
            Tc = T_["thick"] * 0.8 * (1 - 0.5 * u)
        rb = min(BEAD * (1 - 0.4 * u), 0.2 * hi)
        base = len(verts)
        for (x, y), f in zip(section(lo, hi, D, cre, Tc, rb, rib), list(TOPF) + [1.0] * 5 + list(BOTF) + [-1.0] * 5):
            verts.append(p + L0 * x + N * y)
            vdat.append((i / (len(P3) - 1), f, u, tier))
        centre_idx.append(base + TOPF.index(0.0))
        rings.append(list(range(base, base + NV)))
    faces, ftag = [], []
    for i in range(len(rings) - 1):
        lining = roll_dir > 0 and i >= nbody - 1 and (i - nbody + 1.5) * abs(dth) > SWITCH
        for k in range(NV):
            k1 = (k + 1) % NV
            faces.append((rings[i][k], rings[i][k1], rings[i + 1][k1], rings[i + 1][k]))
            ftag.append((SEG[k], lining))
    faces.append(tuple(rings[0][::-1]))
    ftag.append(("cap", False))
    faces.append(tuple(rings[-1]))
    ftag.append(("cap", True))
    sheet = [verts[j] for j in centre_idx[:nbody]]
    rel = [((q - PIVOT).dot(D3), q.y) for r in rings[nbody:] for q in (verts[v] for v in r)]
    return dict(verts=verts, vdat=vdat, faces=faces, ftag=ftag, tier=tier,
                info=dict(bearing=bearing, tier=tier, hump=max(sheet, key=lambda q: q.y), tip=P3[-1],
                          curl_top=max(P3[nbody:], key=lambda q: q.y),
                          scroll_diameter=round(max(max(a for a, _ in rel) - min(a for a, _ in rel),
                                                    max(b for _, b in rel) - min(b for _, b in rel)), 1)))


def all_petals():
    return [petal_geo(t, b) for t in sorted(TIERS) for b in TIERS[t]["bearings"]]


def to_bm(geos, origin, with_boss=False):
    """Geometry (lobby studs) -> bmesh in Blender metres relative to `origin` (lobby). Returns bm and per-vert data."""
    bm = bmesh.new()
    vdat = []
    for g in geos:
        vs = [bm.verts.new(HU.bl(q - origin)) for q in g["verts"]]
        vdat += g["vdat"]
        for f, (tag, lining) in zip(g["faces"], g["ftag"]):
            face = bm.faces.new([vs[i] for i in f])
            if tag == "cap":
                face.material_index = 0
                bmesh.ops.triangulate(bm, faces=[face])
                continue
            pink = (tag == "t") if lining else tag in ("b", "bb")
            face.material_index = 0 if pink else 1
    if with_boss:   # calyx cup on the trunk top holding the bud (core of the blockout trunk closes at Y 45)
        n0 = len(bm.verts)
        g0 = GLOW_Y - GLOW_R
        prof = [(0, -1.0), (6.5, -0.5), (4.2, 2.5), (3.6, g0 - 1.0), (5.8, g0 + 1.2), (5.2, g0 + 2.2), (0, g0 + 1.5)]
        o = HU.bl(PIVOT - origin)
        C.lathe(bm, [(C.s(r), C.s(y)) for r, y in prof], 18, mat=0,
                warp=lambda v, k, i: (v * (1 + 0.06 * math.cos(6 * 2 * math.pi * k / 18)) if 0 < i < 6 else v) + o)
        bm.verts.ensure_lookup_table()
        vdat += [(0.0, 0.0, 0.0, 0)] * (len(bm.verts) - n0)
    return bm, vdat


def glow_bm(origin):
    g = bmesh.new()
    bmesh.ops.create_icosphere(g, subdivisions=3, radius=C.s(GLOW_R), matrix=Matrix.Translation(HU.bl(glow_centre() - origin)))
    return g


# ---------------------------------------------------------------- measuring (lobby objects)
def _bvh_mat(obs):
    """BVH over lobby coords with (owner name, material_index) per polygon."""
    verts, polys, tag = [], [], []
    for ob in obs:
        mw = ob.matrix_world
        base = len(verts)
        verts += [HU.lv(mw @ v.co) for v in ob.data.vertices]
        for p in ob.data.polygons:
            polys.append([base + i for i in p.vertices])
            tag.append((ob.name, p.material_index))
    return BVHTree.FromPolygons(verts, polys, all_triangles=False), tag


def _cam(eye, tgt):
    eye, tgt = Vector(eye), Vector(tgt)
    f = (tgt - eye).normalized()
    r = f.cross(UP).normalized()
    return eye, f, r, r.cross(f), math.tan(math.radians(35)), math.tan(math.radians(35)) * 1.5


CAMS = {"spawn": ((0, 9, 106), (0, 30, 0)), "gate": ((-10, 7, -60), (0, 30, 0))}


def glow_visible(cam, blockers):
    """Share of the glow's disc (seen from `cam`) whose first ray hit is the glow."""
    eye = Vector(CAMS[cam][0])
    gc = glow_centre()
    bvh, tag = _bvh_mat(blockers)
    f = (gc - eye).normalized()
    r = f.cross(UP).normalized()
    u = r.cross(f)
    n = hit = 0
    BY = {}
    for i in range(-12, 13):
        for j in range(-12, 13):
            a, b = i / 12, j / 12
            if a * a + b * b > 0.95:
                continue
            q = gc + (r * a + u * b) * GLOW_R * 0.98
            h = bvh.ray_cast(eye, (q - eye).normalized(), 600.0)
            n += 1
            own = tag[h[2]][0] if h[0] is not None else "sky"
            hit += own == "Crown_Glow"
            BY[own] = BY.get(own, 0) + 1
    print(f"[glow {cam}] first hits", BY)
    return round(hit / max(1, n), 3)


def view_share(cam, crown, others=()):
    """Ray grid over the frame: crown pixels, cream share of the crown's visible petal pixels, frame fill."""
    eye, f, r, u, tv, th = _cam(*CAMS[cam])
    bvh, tag = _bvh_mat(list(crown) + list(others))
    names = {o.name for o in crown}
    cream = pink = glow = 0
    top = side = 0.0
    for i in range(240):
        for j in range(160):
            a, b = (-1 + 2 * (i + 0.5) / 240) * th, (-1 + 2 * (j + 0.5) / 160) * tv
            h = bvh.ray_cast(eye, (f + r * a + u * b).normalized(), 800.0)
            if h[0] is None or tag[h[2]][0] not in names:
                continue
            top, side = max(top, b / tv), max(side, abs(a) / th)
            if tag[h[2]][0] == "Crown_Glow":
                glow += 1
            elif tag[h[2]][1] == 1:
                cream += 1
            else:
                pink += 1
    tot = cream + pink
    return dict(cream_share=round(cream / max(1, tot), 3), crown_pixels_share=round((tot + glow) / (240 * 160), 3),
                frame_top=round(top, 3), frame_side=round(side, 3))


def tilt(geos):
    """Per tier: best-fit plane normal (deg from vertical) through the hump points and the tip points; per-tier
    plan centroid offset from the axis."""
    out = {}
    for t in TIERS:
        gs = [g for g in geos if g["tier"] == t]
        res = {}
        for key in ("hump", "tip"):
            P = np.array([[g["info"][key].x, g["info"][key].z, g["info"][key].y] for g in gs])
            A = np.c_[P[:, 0], P[:, 1], np.ones(len(P))]
            (a, b, c), *_ = np.linalg.lstsq(A, P[:, 2], rcond=None)
            res[key + "_plane_deg"] = round(math.degrees(math.atan(math.hypot(a, b))), 3)
            res[key + "_y"] = round(float(P[:, 2].mean()), 2)
        V = np.array([[q.x, q.z] for g in gs for q in g["verts"]])
        res["plan_centroid_off"] = round(float(math.hypot(V[:, 0].mean() - PIVOT.x, V[:, 1].mean() - PIVOT.z)), 3)
        res["reach"] = round(max(math.hypot(q.x - PIVOT.x, q.z - PIVOT.z) for g in gs for q in g["verts"]), 1)
        out[f"tier{t}"] = res
    V = np.array([[q.x, q.z] for g in geos for q in g["verts"]])
    out["all_plan_centroid_off"] = round(float(math.hypot(V[:, 0].mean() - PIVOT.x, V[:, 1].mean() - PIVOT.z)), 3)
    return out


def coverage(petal_obs, radius):
    """Plan coverage of the union of tiers on the circle r = radius (720 vertical rays) and the largest gap (deg)."""
    bvh, _ = _bvh_mat(petal_obs)
    cov = []
    for k in range(720):
        q = PIVOT + S.polar(k / 2, radius) + UP * 200
        cov.append(bvh.ray_cast(Vector((q.x, 200, q.z)), -UP, 400.0)[0] is not None)
    gaps, run = [], 0
    for c in cov + cov:
        run = 0 if c else run + 1
        gaps.append(run)
    return dict(radius=round(radius, 1), covered=round(sum(cov) / 720, 3), largest_gap_deg=min(360, max(gaps) / 2))


def elevations(obs, cell=0.5):
    """Silhouette width and area of the crown in the S, N, E, W orthographic elevations."""
    tris = []
    for o in obs:
        mw = o.matrix_world
        P = [HU.lv(mw @ v.co) for v in o.data.vertices]
        for p in o.data.polygons:
            vs = list(p.vertices)
            for k in range(1, len(vs) - 1):
                tris.append((P[vs[0]], P[vs[k]], P[vs[k + 1]]))
    out = {}
    for nm, lat in (("S", lambda q: q.x), ("N", lambda q: -q.x), ("E", lambda q: -q.z), ("W", lambda q: q.z)):
        X0, Y0, W, H = -90.0, 20.0, int(180 / cell), int(70 / cell)
        m = np.zeros((H, W), bool)
        gx = X0 + (np.arange(W) + 0.5) * cell
        gy = Y0 + (np.arange(H) + 0.5) * cell
        for a3, b3, c3 in tris:
            a, b, c = np.array([lat(a3), a3.y]), np.array([lat(b3), b3.y]), np.array([lat(c3), c3.y])
            lo, hi = np.minimum(np.minimum(a, b), c), np.maximum(np.maximum(a, b), c)
            i0, i1 = np.searchsorted(gx, lo[0]), np.searchsorted(gx, hi[0])
            j0, j1 = np.searchsorted(gy, lo[1]), np.searchsorted(gy, hi[1])
            if i1 <= i0 or j1 <= j0:
                continue
            d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
            if abs(d) < 1e-12:
                continue
            X, Y = np.meshgrid(gx[i0:i1], gy[j0:j1])
            l1 = ((b[1] - c[1]) * (X - c[0]) + (c[0] - b[0]) * (Y - c[1])) / d
            l2 = ((c[1] - a[1]) * (X - c[0]) + (a[0] - c[0]) * (Y - c[1])) / d
            m[j0:j1, i0:i1] |= (l1 >= -1e-9) & (l2 >= -1e-9) & (l1 + l2 <= 1 + 1e-9)
        cols = np.where(m.any(0))[0]
        out[nm] = dict(width=round(float((cols[-1] - cols[0] + 1) * cell), 1), area=round(float(m.sum() * cell * cell), 0))
    ws, ar = [v["width"] for v in out.values()], [v["area"] for v in out.values()]
    out["width_spread"] = round((max(ws) - min(ws)) / max(ws), 3)
    out["area_spread"] = round((max(ar) - min(ar)) / max(ar), 3)
    return out


def blockout_lower(trunk_only=False):
    """The blockout's lower tree (as the review renders it): great roots, hoops, foot ring, accepted parts, brackets,
    buttresses, trunk, ring limb. Returns the objects (registered in BO.PARTS)."""
    if trunk_only:
        return [BO.trunk()] + BO.ring_limb()
    kd, pts = BO.RH.walk_tree()
    smps = BO.great_roots()
    objs = []
    for nm, (bm, band) in BO.PARTS_BM.items():
        BO.clamp_all(bm, band, kd, pts)
        objs.append(BO.make_obj("GreatRoot_" + nm, bm, ["bark"], "root"))
    for R in S.ROOTS:
        if not R.get("stair"):
            objs.append(BO.worn_strip(R))
    hoop_obs = BO.hoops_and_secondaries(smps, kd, pts)
    objs += hoop_obs
    objs += BO.foot_ring(objs, hoop_obs, kd, pts)
    for g in BO.accepted().values():
        objs += g
    objs.append(BO.deck_brackets(smps))
    objs += BO.buttresses(smps)
    objs.append(BO.trunk())
    objs += BO.ring_limb()
    return objs


def measure(geos):
    made = []

    def mk(nm, bm):
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        me = bpy.data.meshes.new(nm)
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new(nm, me)
        bpy.context.scene.collection.objects.link(ob)
        made.append(ob)
        return ob
    petals = []
    for g in geos:
        nm = f"Crown_T{g['tier']}_{int(g['info']['bearing']):03d}"
        petals.append(mk(nm, to_bm([g], Vector((0, 0, 0)))[0]))
        BO.PARTS[nm] = "crown_lower"
    glow = mk("Crown_Glow", glow_bm(Vector((0, 0, 0))))
    BO.PARTS["Crown_Glow"] = "glow"
    crown = petals + [glow]
    lower = blockout_lower(trunk_only=True)
    bpy.context.view_layer.update()
    os.environ["BO_LOOSE"] = "1"
    BO.OBSTACLES.append(("cascade ring limb tip (blockout ring_limb, to Y 51.2) [not a route]", LIMB_TIP))
    clear = BO.crown_clearance(crown)
    BO.OBSTACLES.pop()
    tl = tilt(geos)
    t1 = tl["tier1"]["reach"]
    res = dict(pivot=list(PIVOT), glow_centre=list(glow_centre()), glow_r=GLOW_R, tiers=TIERS,
               clearance={k: dict(vertical_gap=v[0], by=v[1], nearest=v[2]) for k, v in clear.items()},
               span=BO.DATA["crown_span"],
               a_tilt=tl,
               b_coverage=coverage(petals, 0.5 * t1), b_coverage_0p6=coverage(petals, 0.6 * t1),
               b_elevations=elevations(crown),
               c_spawn=dict(glow_visible=glow_visible("spawn", crown + lower), **view_share("spawn", crown, lower)),
               c_gate=dict(glow_visible=glow_visible("gate", crown + lower), **view_share("gate", crown, lower)),
               scroll_diameter={f"T{g['tier']}": g["info"]["scroll_diameter"] for g in geos},
               heights={f"T{g['tier']}": dict(hump=[round(math.hypot(g['info']['hump'].x - PIVOT.x, g['info']['hump'].z), 1),
                                                    round(g['info']['hump'].y, 1)],
                                              curl_top_y=round(g['info']['curl_top'].y, 1)) for g in geos})
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, "crown_numbers.json"), "w") as fh:
        json.dump(res, fh, indent=1, default=lambda v: [round(x, 2) for x in v] if hasattr(v, "__len__") else str(v))
    print("[crown v3] clearance", json.dumps(res["clearance"]))
    print("[crown v3] nearest points", json.dumps(BO.DATA.get("crown_near", {}), default=str))
    for k in ("span", "a_tilt", "b_coverage", "b_coverage_0p6", "b_elevations", "c_spawn", "c_gate", "scroll_diameter", "heights"):
        print(f"[crown v3] {k}", json.dumps(res[k], default=str))
    for o in made + lower:
        me = o.data
        bpy.data.objects.remove(o)
        if me.users == 0:
            bpy.data.meshes.remove(me)
    bad = {k: v for k, v in clear.items() if not k.startswith("cascade ring limb") and
           ((v[0] is not None and v[0] < 6.0) or v[2] < 6.0)}
    assert os.environ.get("L2DEV") or not bad, f"crown closer than 6 studs to the layout: {bad}"
    return res


# ---------------------------------------------------------------- build
def build():
    geos = all_petals()
    if not os.environ.get("PEEL_NOMEASURE"):
        measure(geos)
    bm, vdat = to_bm(geos, PIVOT, with_boss=True)
    ob = C.obj_from_bm(NAME, bm, [], smooth=True)
    glow = C.obj_from_bm(NAME + "_Glow", glow_bm(PIVOT), [], smooth=True)
    paint(ob, vdat)
    C.paint(glow, *GLOW, ao=0.0, ground=None, warm=0.0, cool=0.0)
    M.assign_map(ob, {0: "PeelInner", 1: "Peel"})
    lo, hi = U.extents()
    print("peel v3 extents (studs, Blender axes)", lo, hi)


def paint(ob, vdat):
    """Vertex colours: cream-peach top lit by the key, pink underside deepening toward each petal's root and inside
    the scrolls, lavender only where the ray-cast AO is deep. Never yellow, never white, no gold."""
    occ_attr = C.paint(ob, "#FFFFFF", "#FFFFFF", "#FFFFFF", ao=1.0, ao_dist=7.0, ground=None, warm=0, cool=0)
    me = ob.data
    occ = [(1.0 - occ_attr.data[li].color[0]) / 0.28 for li in range(len(me.loops))]
    cn = me.corner_normals
    sun = Vector((-0.45, -0.55, 0.7)).normalized()
    col = me.color_attributes[C.VC_ATTR]
    for pg in me.polygons:
        pink = pg.material_index == 0
        for li in pg.loop_indices:
            s, f, u, tier = vdat[me.loops[li].vertex_index]
            lit = max(0.0, cn[li].vector.normalized().dot(sun))
            o = min(1.0, occ[li])
            if tier == 0:
                c = U.ramp(0.35 + 0.2 * lit, *PINK)
            elif pink:
                if u > 0:      # scroll lining: deeper toward the centre of the roll
                    t = 0.62 - 0.3 * u + 0.15 * lit
                else:          # underside: deep pink at the root, lighter toward the rim; pale centre rib
                    t = 0.3 + 0.45 * min(1.0, s * 1.8) + 0.12 * lit + 0.12 * abs(f) ** 2
                    t += 0.14 if abs(f) < 0.03 else 0.0
                c = U.ramp(t, *PINK).lerp(LAV, 0.55 * o * o)
            else:
                t = 0.5 + 0.32 * lit - 0.16 * f * f + 0.1 * min(1.0, s * 3) + (0.12 if abs(f) >= 1.0 else 0.0)
                c = U.ramp(t, *CREAM)
                c = c.lerp(c * 0.86, 0.6 * o)
            col.data[li].color = (*c, 1.0)
    me.update()


def check_parts():
    by = {o.name: C.tris(o) for o in bpy.data.objects if o.name.startswith(NAME + "__")}
    print("[crown v3] parts", by, "total", sum(by.values()))
    assert all(t <= PART_MAX for t in by.values()), f"part over {PART_MAX}: {by}"
    with open(os.path.join(OUT, "crown_tris.json"), "w") as fh:
        json.dump(dict(parts=by, total=sum(by.values())), fh, indent=1)


if __name__ == "__main__":
    if os.environ.get("PEEL_MEASURE_ONLY"):
        C.reset()
        measure(all_petals())
    else:
        M.run(NAME, build, budget=BUDGET, sheet=((35, 18), (215, 18), (0, 88), (0, 5)),
              feature="Upright, radially symmetric Great Peel: tier 1 six long draped pages (30/90/../330) with fat "
                      "rolled tips, tier 2 six rising petals (0/60/../300) curling outward into the biggest cream "
                      "scrolls, tier 3 a six-petal collar folding out round the glow bud on the axis.",
              pivot="trunk top centre (lobby (1, 43, 0) = S.trunk_top_centre()); vertical axis through it")
        check_parts()

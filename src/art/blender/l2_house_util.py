"""Houses-family kit for Lobby2 (agent B1): chamfered bars, ashlar stones, scallop shell roofs with peel-curl crests,
shuttered windows, doors, lantern-pods, flower boxes, vines, and the flat-terrace house builder shared by L2_House_A/B/C.
All inputs are studs; helpers write metres (C.s). Front = Blender -Y. Do not import from other families' utils."""
import os, math, random
import bpy, bmesh
from mathutils import Vector, Matrix
import common as C
import l2_mat as M

S = C.STUD

# ---- colour families (material index -> paint spec). Index = family; z-ramps chosen per asset in PAINT overrides.
ST, ASH, BASE, ROOF, ROOF2, CREAM, CREAM2, TIM, TEAL, LEAF, PINK, ROCK, AMBER, CANVAS, CORAL_C, PAVE, BAN, COPE, LIP = range(19)
BRZ, BARK, CANV_T, STITCH, BOARD, MOON = range(19, 25)   # v3: bronze, vertical posts, teal canvas, darker hem stitches, plain cream board
PETAL = 25   # pass 8: blossom petals on the Petal material (PINK stays for fruit, on Peel)
BCREAM = 26  # pass 9: blossom centre bulb (Peel), painted by l2_blossom
HEX = {
    ST: ("#F9E4CC", "#EBC4B0", "#B893B4"),
    ASH: ("#E0BC8C", "#C99A72", "#9A7474"),
    BASE: ("#F9E4CC", "#EBC4B0", "#B893B4"),
    ROOF: ("#F58A6E", "#E0605A", "#9A4468"),
    ROOF2: ("#F58A6E", "#E0605A", "#9A4468"),
    CREAM: ("#FFEFCF", "#F6CFA4", "#C9A2C0"),
    CREAM2: ("#FFEFCF", "#F6CFA4", "#C9A2C0"),
    TIM: ("#A8683F", "#864F36", "#5B3640"),
    TEAL: ("#3FA59C", "#2E8F8A", "#25636E"),
    LEAF: ("#C2DE5C", "#6DB85C", "#2F7F66"),
    PINK: ("#FF8FB8", "#FF8FB8", "#C9A2C0"),
    ROCK: ("#C99AA0", "#A47AA6", "#74588E"),
    AMBER: ("#FFB870", "#FFB870", "#E0605A"),
    CANVAS: ("#FFF4E0", "#F1DCC0", "#BDA9BE"),
    CORAL_C: ("#F58A6E", "#E0605A", "#9A4468"),  # coral canvas stripes
    PAVE: ("#F9E4CC", "#EBC4B0", "#B893B4"),
    BAN: ("#C2DE5C", "#6DB85C", "#2F7F66"),  # green bananas
    COPE: ("#F9E4CC", "#EBC4B0", "#B893B4"),  # coping / balustrade: stucco family, ramp pinned so it reads cream
    LIP: ("#FFB09A", "#F58A6E", "#B85A70"),   # lighter lower lip of modelled scallop tiles
    BRZ: M.BRONZE,
    BARK: ("#A8683F", "#864F36", "#5B3640"),
    CANV_T: M.NEUTRAL,
    CORAL_C: M.NEUTRAL,   # v3: CanvasCoral ships its _Color (stripes); the pilot House_B has no CORAL_C faces
    STITCH: ("#B9A7B4", "#A08C9C", "#7E6A84"),   # hem stitches: the canvas map darkened
    BOARD: ("#FFF4E0", "#FFF1DA", "#F1DCC0"),    # plain cream SurfaceGui face
    MOON: ("#FFEFCF", "#F6CFA4", "#C9A2C0"),     # rail crescents (own ramp, pinned in build_house)
    PETAL: ("#FFB3C9", "#FF8FB8", "#E86A9E"),    # blossom petals (l2_blossom repaints them after paint_all)
    BCREAM: ("#FFE9C8", "#FFE9C8", "#F6CFA4"),   # blossom bulb
}
HEX[BASE] = HEX[ASH]                          # v3: honey base course (style.md family: honey ashlar)

# v3 material per family index (material-pass-guide.md); the pilot House_B mapping, + the new indices
FAM = {ST: "Stucco", ASH: "StoneFace", BASE: "StoneFace", COPE: "StoneFace", PAVE: "StoneFace",
       ROOF: "StoneFace", ROOF2: "StoneFace", LIP: "StoneFace",   # C4: modelled tiles on a joint-free surface
       CREAM: "Peel", CREAM2: "Peel", PINK: "Peel",
       TIM: "Planks", TEAL: "TealWood", LEAF: "Leaf", ROCK: "Rock", AMBER: "Stucco",
       CANVAS: "CanvasCoral", CORAL_C: "CanvasCoral", BRZ: "Bronze", BARK: "Bark", CANV_T: "CanvasTeal", BAN: "Peel",
       STITCH: "CanvasCoral", BOARD: "StoneFace", MOON: "Peel", PETAL: "Petal", BCREAM: "Peel"}


def finish_v3(ob, fam=None, soft=(CREAM, CREAM2, MOON), foot=3.2):
    """House_B's v3 finish (wear, cavity, foot stain, soften, material tags) for any house-family object."""
    fam = {**FAM, **(fam or {})}
    M.wear(ob, HEX[ASH][0], faces=lambda p: p.material_index in (ASH, BASE))
    M.wear(ob, HEX[COPE][0], faces=lambda p: p.material_index in (COPE, PAVE, BOARD))
    M.wear(ob, HEX[TIM][0], faces=lambda p: p.material_index in (TIM, BARK))
    M.cavity(ob, faces=lambda p: p.material_index in (ASH, BASE, COPE))
    M.foot_stain(ob, height=foot, amount=0.3, faces=lambda p: p.material_index in (ST, BASE, ASH))
    M.soften(ob, lambda p: p.material_index in soft)
    import l2_blossom as B
    B.paint(ob, PETAL, BCREAM)
    M.assign_map(ob, {k: v for k, v in fam.items() if any(p.material_index == k for p in ob.data.polygons)})


GLOW = "#FFE2B8"

_tint_seed = [1]


def V(*a):
    return Vector(a[0] if len(a) == 1 else a)


def newbm():
    """bmesh with the face layers pre-created (adding a layer later invalidates live face references)."""
    bm = bmesh.new()
    layers(bm)
    return bm


def layers(bm):
    sm = bm.faces.layers.int.get("sm") or bm.faces.layers.int.new("sm")
    ti = bm.faces.layers.int.get("ti") or bm.faces.layers.int.new("ti")
    return sm, ti


def tag(bm, faces, smooth=False, tint=True):
    """Mark faces smooth-shaded and/or give them one shared tint id (neighbouring blocks get +-4% value)."""
    sm, ti = layers(bm)
    _tint_seed[0] += 1
    for f in faces:
        f[sm] = 1 if smooth else 0
        f[ti] = _tint_seed[0] if tint else 0
    return faces


def new_faces(bm, fn):
    before = set(bm.faces)
    fn()
    return [f for f in bm.faces if f not in before]


# ---------------------------------------------------------------- primitives (studs in, metres out)
def octbar(bm, a, b, w, h, c=None, mat=0, up=None, k=1.0, smooth=False, tint=True):
    """Bar from a to b with a w x h chamfered-rectangle section (chamfer c), flat ends; k scales the b end (taper). 28 tris."""
    a, b = V(a), V(b)
    T = (b - a).normalized()
    U = V(up) if up else (V(0, 0, 1) if abs(T.z) < 0.9 else V(0, 1, 0))
    U = (U - T * U.dot(T)).normalized()
    R = T.cross(U)
    c = min(w, h) * 0.22 if c is None else c
    hw, hh = w / 2, h / 2
    ol = [(hw, hh - c), (hw - c, hh), (-hw + c, hh), (-hw, hh - c), (-hw, -hh + c), (-hw + c, -hh), (hw - c, -hh), (hw, -hh + c)]
    A = [bm.verts.new((a + R * x + U * y) * S) for x, y in ol]
    B = [bm.verts.new((b + (R * x + U * y) * k) * S) for x, y in ol]
    fs = [bm.faces.new(A[::-1]), bm.faces.new(B)]
    fs += [bm.faces.new((A[i], A[(i + 1) % 8], B[(i + 1) % 8], B[i])) for i in range(8)]
    for f in fs:
        f.material_index = mat
    return tag(bm, fs, smooth, tint)


def pbar(bm, a, b, section, mat=0, up=None, tint=True):
    """Straight extrusion a->b of a 2D section [(out, up)] (studs; `out` along T x U). Flat closed ends."""
    a, b = V(a), V(b)
    T = (b - a).normalized()
    U = V(up) if up else V(0, 0, 1)
    U = (U - T * U.dot(T)).normalized()
    R = T.cross(U)
    n = len(section)
    A = [bm.verts.new((a + R * x + U * y) * S) for x, y in section]
    B = [bm.verts.new((b + R * x + U * y) * S) for x, y in section]
    fs = [bm.faces.new(A[::-1]), bm.faces.new(B)] + [bm.faces.new((A[i], A[(i + 1) % n], B[(i + 1) % n], B[i])) for i in range(n)]
    for f in fs:
        f.material_index = mat
    return tag(bm, fs, False, tint)


# coping section in a face frame (out = -Y local, z relative to the terrace R): moulded cornice + chunky parapet
COPING = [(0.0, -1.35), (1.05, -1.35), (1.45, -0.95), (1.45, -0.15), (1.2, 0.0), (1.2, 1.25), (0.98, 1.5), (0.37, 1.5),
          (0.15, 1.25), (0.15, 0.0), (0.0, 0.0)]
PARAPET = [(0.15, -0.3), (1.2, -0.3), (1.2, 1.25), (0.98, 1.5), (0.37, 1.5), (0.15, 1.25)]
CORNICE = [(0.0, -1.35), (1.05, -1.35), (1.45, -0.95), (1.45, -0.15), (1.2, 0.0), (0.0, 0.0)]


def bar4(bm, a, b, w, h, mat=0, up=None, k=1.0, tint=True):
    """Plain 12-tri box bar a->b (w x h section) for small parts (muntins, straps, beam ends, arms)."""
    a, b = V(a), V(b)
    T = (b - a).normalized()
    U = V(up) if up else (V(0, 0, 1) if abs(T.z) < 0.9 else V(0, 1, 0))
    U = (U - T * U.dot(T)).normalized()
    R = T.cross(U)
    ol = [(w / 2, h / 2), (-w / 2, h / 2), (-w / 2, -h / 2), (w / 2, -h / 2)]
    A = [bm.verts.new((a + R * x + U * y) * S) for x, y in ol]
    B = [bm.verts.new((b + (R * x + U * y) * k) * S) for x, y in ol]
    fs = [bm.faces.new(A[::-1]), bm.faces.new(B)] + [bm.faces.new((A[i], A[(i + 1) % 4], B[(i + 1) % 4], B[i])) for i in range(4)]
    for f in fs:
        f.material_index = mat
    return tag(bm, fs, False, tint)


def vbar(bm, x, y, z0, z1, w, d, c=None, mat=0, k=1.0, tint=True):
    """Vertical chamfered post/pillar: footprint w (X) x d (Y)."""
    return octbar(bm, (x, y, z0), (x, y, z1), w, d, c, mat, up=(0, -1, 0), k=k, tint=tint)


def prism_y(bm, poly, y0, y1, mat=0, inset=0.0, tint=True):
    """C.prism (XZ outline extruded along Y, front face at y1 shrunk by inset) + tagging."""
    return tag(bm, C.prism(bm, poly, y0, y1, mat=mat, inset=inset), False, tint)


def plate(bm, poly, z0, z1, mat=0, inset=0.0, tint=True):
    """XY outline extruded along Z (top shrunk by inset): flagstones, counters, sills."""
    cx = sum(p[0] for p in poly) / len(poly)
    cy = sum(p[1] for p in poly) / len(poly)

    def sh(x, y):
        dx, dy = x - cx, y - cy
        d = math.hypot(dx, dy) or 1.0
        k = max(d - inset, 0.0) / d
        return cx + dx * k, cy + dy * k
    lo = [bm.verts.new((x * S, y * S, z0 * S)) for x, y in poly]
    hi = [bm.verts.new((x * S, y * S, z1 * S)) for x, y in (sh(*p) for p in poly)]
    n = len(poly)
    fs = [bm.faces.new(lo[::-1]), bm.faces.new(hi)] + [bm.faces.new((lo[i], lo[(i + 1) % n], hi[(i + 1) % n], hi[i])) for i in range(n)]
    for f in fs:
        f.material_index = mat
    return tag(bm, fs, False, tint)


def lathe(bm, prof, seg, center, mat=0, phase=0.0, scale=(1, 1, 1), smooth=True, tint=False):
    """C.lathe of a (r, z) studs profile, moved to `center` (studs) and scaled."""
    def warp(p, k, i):
        return V(p.x * scale[0], p.y * scale[1], p.z * scale[2]) * S + V(center) * S
    fs = C.lathe(bm, [(r, z) for r, z in prof], seg, mat=mat, phase=phase, warp=warp)
    return tag(bm, fs, smooth, tint)


def tube(bm, pts, radii, sides=6, mat=0, sx=1.0, sy=1.0, smooth=True, twist=0.0):
    fs = C.sweep(bm, [V(p) * S for p in pts], [r * S for r in radii], sides=sides, sx=sx, sy=sy, mat=mat, twist=twist)
    return tag(bm, fs, smooth, False)


def spiral(start, d, up, R, turns=0.75, n=10, tighten=0.6):
    """Peel-curl centre line (studs): leaves `start` along d, bends up (toward `up`) and back over itself."""
    d = V(d).normalized()
    u = V(up)
    u = (u - d * u.dot(d)).normalized()
    total = turns * 2 * math.pi
    p = V(start)
    pts = [p.copy()]
    for i in range(n):
        th = (i + 0.5) / n * total
        r = R * (1 - tighten * (i + 0.5) / n)
        p = p + (d * math.cos(th) + u * math.sin(th)) * r * total / n
        pts.append(p.copy())
    return pts


def curl(bm, start, d, R, turns=0.75, r0=0.7, r1=0.22, n=10, sides=6, mat=CREAM, up=(0, 0, 1), lead=None, flat=1.0):
    """Thick tapering spiral (>= 270 deg with turns 0.75). lead: optional points before start (the stem)."""
    pts = spiral(start, d, up, R, turns, n)
    pts = (lead or []) + pts
    m = len(pts)
    radii = [r0 + (r1 - r0) * max(0, i - (len(lead or []))) / (m - 1 - len(lead or [])) for i in range(m)]
    return tube(bm, pts, radii, sides, mat, sx=flat)


def blossom(bm, c, n=(0, -1, 0.6), R=None, mat=PETAL):
    """Pass 9: the shared small blossom (l2_blossom), front only (boxes, balconies and vines hold it against a wall).
    30 tris. R is ignored (kept for the old call sites)."""
    import l2_blossom as B
    fs = B.blossom(bm, V(c), B.SMALL, V(n), random.random() * 6.28, mat, BCREAM, back=False)
    return tag(bm, fs, True, False)


def leaf(bm, base, d, L=2.2, W=1.0, mat=LEAF, droop=0.35):
    """Broad peel-shaped leaf: flattened diamond blade with a droop. 16 tris."""
    base, d = V(base), V(d).normalized()
    side = d.cross(V(0, 0, 1))
    if side.length < 0.1:
        side = V(1, 0, 0)
    side.normalize()
    nrm = side.cross(d).normalized()
    pts = [base, base + d * L * 0.4 + side * W * 0.5 + nrm * 0.1, base + d * L * 0.85 - nrm * droop * 0.5,
           base + d * L - nrm * droop, base + d * L * 0.4 - side * W * 0.5 + nrm * 0.1]
    th = nrm * 0.18
    top = [bm.verts.new((p + th) * S) for p in pts]
    bot = [bm.verts.new((p - th) * S) for p in pts]
    fs = [bm.faces.new((top[0], top[1], top[2])), bm.faces.new((top[0], top[2], top[4])), bm.faces.new((top[2], top[3], top[4])),
          bm.faces.new((bot[2], bot[1], bot[0])), bm.faces.new((bot[4], bot[2], bot[0])), bm.faces.new((bot[4], bot[3], bot[2]))]
    for i in range(5):
        j = (i + 1) % 5
        fs.append(bm.faces.new((top[i], bot[i], bot[j], top[j])))
    for f in fs:
        f.material_index = mat
    return tag(bm, fs, False, False)


def pod(bm, gbm, top, r=0.9, h=2.0, chain=0.0, mat=TIM):
    """Hanging lantern-pod: timber cap (+ optional stem) in bm, glowing seed body in gbm; `top` = hang point (studs)."""
    x, y, z = top
    if chain > 0:
        bar4(bm, (x, y, z), (x, y, z - chain), 0.35, 0.35, mat=mat, tint=False)
    zc = z - chain
    lathe(bm, [(0, 0.0), (r * 0.8, -0.1), (r * 0.55, -0.6)], 5, (x, y, zc), mat, smooth=False)
    lathe(gbm, [(0, -0.45), (r * 0.55, -0.5), (r, -0.5 - h * 0.4), (r * 0.6, -0.5 - h * 0.85), (0, -0.5 - h)], 5,
          (x, y, zc), 0, smooth=True)


def arch_poly(x0, x1, z0, zs, seg=6):
    """Round-headed opening outline (x, z), springing at zs."""
    r, cx = (x1 - x0) / 2, (x0 + x1) / 2
    pts = [(x0, z0), (x1, z0)]
    for i in range(seg + 1):
        a = math.pi * i / seg
        pts.append((cx + r * math.cos(a), zs + r * math.sin(a)))
    return pts


def clip_x(poly, xa, xb):
    def clip(pts, x, keep_greater):
        out = []
        for i in range(len(pts)):
            p, q = pts[i], pts[(i + 1) % len(pts)]
            pin, qin = (p[0] >= x) == keep_greater, (q[0] >= x) == keep_greater
            if pin:
                out.append(p)
            if pin != qin:
                t = (x - p[0]) / (q[0] - p[0])
                out.append((x, p[1] + t * (q[1] - p[1])))
        return out
    return clip(clip(poly, xa, True), xb, False)


# ---------------------------------------------------------------- face frames
def face_matrix(face, W, D, out=0.0):
    """Local 'front frame' (wall plane y=0, outward -Y, u = +X) -> house face F/B/R/L of a W x D box (studs)."""
    ang = {"F": 0, "B": 180, "R": 90, "L": -90}[face]
    off = {"F": (0, -D / 2 - out, 0), "B": (0, D / 2 + out, 0), "R": (W / 2 + out, 0, 0), "L": (-W / 2 - out, 0, 0)}[face]
    return Matrix.Translation(V(off) * S) @ Matrix.Rotation(math.radians(ang), 4, "Z")


def face_len(face, W, D):
    return W if face in "FB" else D


class place:
    """with place((bm, gbm), M): build in the front frame; new verts are moved by M on exit."""

    def __init__(self, bms, M):
        self.bms, self.M = bms, M

    def __enter__(self):
        self.before = [set(b.verts) for b in self.bms]
        self.hooks = len(HOOKS)
        return self

    def __exit__(self, *a):
        for b, before in zip(self.bms, self.before):
            nv = [v for v in b.verts if v not in before]
            if nv:
                bmesh.ops.transform(b, matrix=self.M, verts=nv)
        for i in range(self.hooks, len(HOOKS)):
            n, p, sc = HOOKS[i]
            HOOKS[i] = (n, self.M @ p, sc)


# ---------------------------------------------------------------- roof shell
def scallop_rows(bm, x0, x1, yr, spans, zr, ze, rows, tiles, sag, lift, sc, p, mat, th=0.6, step=0.32):
    """C4 (S03_r1b / S11 / K4_r1): the roof as `rows` rows of BIG modelled scallop tiles per side, `tiles` per row (odd
    rows offset half a tile), each a thick barrel-bulged tongue overlapping the row below, its lower rim in LIP
    (lighter). Same surface law as shell(); upper rows sit `step` higher. Returns shell()'s key points."""
    xm, hx = (x0 + x1) / 2, (x1 - x0) / 2
    per = 4
    N = tiles * per

    def surf(u, v, s):
        zr_u = zr + sag * u * u
        return V(xm + u * hx, yr + s * spans[s] * v, ze + (zr_u - ze) * (1 - min(v, 1)) ** p + lift * abs(u) ** 3 * v * v)
    for s in sorted(spans):
        for r in range(rows):
            v0, v1 = r / rows - (0.0 if r == 0 else 0.04), (r + 1) / rows
            dz = V(0, 0, (rows - 1 - r) * step)
            ext = sc / spans[s] * (1.0 if r == rows - 1 else 0.8)
            T, Bt = [], []
            for k in range(N + 1):
                u = k / N * 2 - 1
                q = (k / per + 0.5 * (r % 2)) % 1.0
                tg = math.sin(math.pi * q) ** 0.6
                bump = V(0, 0, 0.28 * math.sin(math.pi * q) - (0.18 if q == 0 else 0.0))
                a = surf(u, v0, s) + dz + bump
                b = surf(u, v1 + ext * tg, s) + dz + bump - V(0, 0, 0.25 * tg)
                T.append((bm.verts.new(a * S), bm.verts.new(b * S)))
                Bt.append((bm.verts.new((a - V(0, 0, th)) * S), bm.verts.new((b - V(0, 0, th)) * S)))
            fs, lip = [], []
            for k in range(N):
                (a0, b0), (a1, b1) = T[k], T[k + 1]
                (c0, d0), (c1, d1) = Bt[k], Bt[k + 1]
                fs += [bm.faces.new((a0, a1, b1, b0)), bm.faces.new((c0, d0, d1, c1)), bm.faces.new((a1, a0, c0, c1))]
                lip.append(bm.faces.new((b0, b1, d1, d0)))
            for k, (a_, b_), (c_, d_) in ((0, T[0], Bt[0]), (N, T[N], Bt[N])):
                fs.append(bm.faces.new((a_, b_, d_, c_) if k == 0 else (a_, c_, d_, b_)))
            for f in fs:
                f.material_index = mat
            for f in lip:
                f.material_index = LIP
            tag(bm, fs + lip, False, False)
    top_dz = V(0, 0, (rows - 1) * step + 0.28)
    pts = {"ridge": [surf(i / N * 2 - 1, 0, sorted(spans)[0]) + top_dz for i in range(N + 1)]}
    for s in spans:
        pts[s] = (surf(-1, 1 + sc / spans[s], s), surf(1, 1 + sc / spans[s], s))
    return pts


def shell(bm, x0, x1, yr, spans, zr, ze, tiles=4, sag=0.6, lift=0.8, sc=1.1, th=1.3, groove=0.4, p=1.5, M=2,
          mat=ROOF, back_rim=True, rows=None):
    """Thick coral scallop shell. Ridge along X (x0..x1) at y=yr, height zr (+ hammock sag*u^2 toward the ends);
    spans {side(+-1): horizontal run} to an eave at height ze, eave corners lifted by `lift`, eave edge scalloped
    into `tiles` rounded tongues per side (sc deep) with fluted joints. One side only = lean-to (ridge rim closed).
    Returns key points (studs): ridge ends, eave corners per side. rows=n: modelled scallop rows instead (scallop_rows)."""
    if rows:
        return scallop_rows(bm, x0, x1, yr, spans, zr, ze, rows, tiles, sag, lift, sc, p, mat)
    per = 4
    N = tiles * per
    xm, hx = (x0 + x1) / 2, (x1 - x0) / 2

    def top(i, s, j):
        u = (i / N) * 2 - 1
        v = j / M
        zr_u = zr + sag * u * u
        tongue = math.sin(math.pi * (i % per) / per) ** 0.5 if j == M else 0.0
        y = yr + s * (spans[s] * v + sc * tongue)
        z = ze + (zr_u - ze) * (1 - v) ** p + lift * abs(u) ** 3 * v * v
        if j >= 1 and i % per == 0 and 0 < i < N:
            z -= groove
        if j == M:
            z -= 0.25 * tongue * sc
        return V(xm + u * hx, y, z)

    sides = sorted(spans)
    T, B = {}, {}
    for i in range(N + 1):
        r = top(i, sides[0], 0)
        T[(i, 0)] = bm.verts.new(r * S)
        B[(i, 0)] = bm.verts.new((r - V(0, 0, th)) * S)
        for s in sides:
            for j in range(1, M + 1):
                q = top(i, s, j)
                T[(i, s, j)] = bm.verts.new(q * S)
                if j == M:
                    B[(i, s, j)] = bm.verts.new((q - V(0, 0, th)) * S)

    def key(i, s, j):
        return (i, 0) if j == 0 else (i, s, j)
    fs = []
    for s in sides:
        for i in range(N):
            for j in range(M):
                a, b, c, d = key(i, s, j), key(i + 1, s, j), key(i + 1, s, j + 1), key(i, s, j + 1)
                fs.append(bm.faces.new((T[a], T[b], T[c], T[d])))
            a, b, c, d = key(i, s, 0), key(i + 1, s, 0), key(i + 1, s, M), key(i, s, M)
            fs.append(bm.faces.new((B[d], B[c], B[b], B[a])))
        for i in range(N):  # eave rim
            a, b = key(i, s, M), key(i + 1, s, M)
            fs.append(bm.faces.new((T[b], T[a], B[a], B[b])))
        for i in (0, N):  # gable/end caps (top profile + bottom chord)
            fs.append(bm.faces.new([T[key(i, s, j)] for j in range(M + 1)] + [B[key(i, s, M)], B[key(i, s, 0)]]))
    if len(sides) == 1 and back_rim:
        for i in range(N):
            a, b = (i, 0), (i + 1, 0)
            fs.append(bm.faces.new((T[a], T[b], B[b], B[a])))
    for f in fs:
        f.material_index = mat
    tag(bm, fs, False, False)
    pts = {"ridge": [top(i, sides[0], 0) for i in range(N + 1)]}
    for s in sides:
        pts[s] = (top(0, s, M), top(N, s, M))
    return pts


def crest(bm, ridge, R=1.6, r_mid=0.55, r_tip=0.22, turns=0.78, n=9, mat=CREAM, rise=0.35, sides=6):
    """Cream ridge cap along the ridge points ending in two big peel curls (horns) at both ends."""
    step = max(1, (len(ridge) - 1) // 4)
    ridge = [p + V(0, 0, rise) for p in ridge[::step]]
    a, b = ridge[0], ridge[-1]
    dl = (a - ridge[1]).normalized()
    dr = (b - ridge[-2]).normalized()
    cl = spiral(a, dl + V(0, 0, 0.5), (0, 0, 1), R, turns, n)[1:]
    cr = spiral(b, dr + V(0, 0, 0.5), (0, 0, 1), R, turns, n)[1:]
    pts = cl[::-1] + ridge + cr
    m = len(pts)
    radii = []
    for i in range(m):
        if i < len(cl):
            t = i / len(cl)
            radii.append(r_tip + (r_mid * 1.25 - r_tip) * t)
        elif i >= m - len(cr):
            t = (m - 1 - i) / len(cr)
            radii.append(r_tip + (r_mid * 1.25 - r_tip) * t)
        else:
            radii.append(r_mid)
    return tube(bm, pts, radii, sides, mat, sx=1.0)


# ---------------------------------------------------------------- wall features (front frame: wall at y=0, out = -Y)
def stone(bm, x0, x1, z0, z1, proud=0.35, inset=0.22, mat=BASE):
    return prism_y(bm, [(x0, z0), (x1, z0), (x1, z1), (x0, z1)], 0.25, -proud, mat, inset)


def voussoirs(bm, cx, zs, r, R, n, proud=0.45, mat=ASH, key=True):
    for k in range(n):
        a0, a1 = math.pi * k / n + 0.03, math.pi * (k + 1) / n - 0.03
        am = (a0 + a1) / 2
        kk = 1.25 if (key and k == n // 2 and n % 2) else 1.0
        poly = [(cx + r * math.cos(a0), zs + r * math.sin(a0)), (cx + R * kk * math.cos(a0), zs + R * kk * math.sin(a0)),
                (cx + R * kk * math.cos(a1), zs + R * kk * math.sin(a1)), (cx + r * math.cos(a1), zs + r * math.sin(a1))]
        prism_y(bm, poly[::-1], 0.25, -proud * (1.15 if kk > 1 else 1), mat, 0.16)


def arch_band(bm, cx, z0, zs, r, R, proud=0.4, mat=ASH, seg=4):
    """One U-shaped arched surround (jambs + arch) as a single prism."""
    outer = [(cx + R, z0), (cx + R, zs)] + [(cx + R * math.cos(math.pi * i / seg), zs + R * math.sin(math.pi * i / seg)) for i in range(1, seg)] + \
            [(cx - R, zs), (cx - R, z0)]
    inner = [(cx - r, z0), (cx - r, zs)] + [(cx + r * math.cos(math.pi * i / seg), zs + r * math.sin(math.pi * i / seg)) for i in range(seg - 1, 0, -1)] + \
            [(cx + r, zs), (cx + r, z0)]
    return prism_y(bm, outer + inner, 0.25, -proud, mat, 0.0)


def window(bm, gbm, cx, z0, w=4.0, h=5.6, shutters="open", box=True, seed=0, frame_n=3, flowers=3, sill=False):
    """Arched window: glow pane, timber muntins, honey voussoirs + jambs, sill, teal shutters (open/closed),
    optional flower box with blossoms. Returns nothing."""
    rnd = random.Random(seed)
    zs = z0 + h - w / 2
    r = w / 2
    if shutters != "closed":
        prism_y(gbm, arch_poly(cx - r, cx + r, z0, zs, 3), 0.2, -0.12, 0, 0.0, tint=False)
        bar4(bm, (cx, -0.3, z0), (cx, -0.3, zs + r - 0.2), 0.6, 0.45, mat=TIM, tint=False)
        bar4(bm, (cx - r, -0.3, zs - 0.3), (cx + r, -0.3, zs - 0.3), 0.6, 0.45, mat=TIM, tint=False)
    arch_band(bm, cx, z0, zs, r - 0.05, r + 0.9, 0.42, seg=2 if shutters == "closed" else 3)
    if shutters != "closed" or sill:
        stone(bm, cx - r - 1.2, cx + r + 1.2, z0 - 0.8, z0 - 0.05, 0.75, 0.2, ASH)  # sill
    sw = r + 0.15
    if shutters == "open":
        for sx in (-1, 1):
            xi = cx + sx * (r + 1.05)
            xo = xi + sx * sw
            pts = [(xi, z0 + 0.1), (xo, z0 + 0.1)]
            for k in range(3):
                a = math.pi / 2 * k / 2
                pts.append((xi + sx * sw * math.cos(a), zs - 0.2 + sw * 0.9 * math.sin(a)))
            pts.append((xi, zs - 0.2 + sw * 0.9))
            if sx < 0:
                pts = pts[::-1]
            prism_y(bm, pts, 0.15, -0.55, TEAL, 0.14)
    elif shutters == "closed":
        poly = arch_poly(cx - r, cx + r, z0, zs, 2)
        for sx in (-1, 1):
            half = clip_x(poly, cx + 0.08, cx + r) if sx > 0 else clip_x(poly, cx - r, cx - 0.08)
            prism_y(bm, half, 0.15, -0.4, TEAL, 0.12)
    if box:
        y = -1.2
        bar4(bm, (cx - r - 0.9, y, z0 - 1.45), (cx + r + 0.9, y, z0 - 1.45), 1.45, 1.5, mat=TIM)
        for k in range(flowers):
            fx = cx - r + w * (k + 0.5) / flowers + rnd.uniform(-0.3, 0.3)
            blossom(bm, (fx, y - 0.25, z0 + rnd.uniform(0, 0.4)), (rnd.uniform(-0.3, 0.3), -1, 1.2), 0.85)
        for sx in (-1, 1):
            if sx > 0 or flowers < 3:
                leaf(bm, (cx + sx * (r * 0.5), y, z0 - 0.7), (sx * 0.9, -0.6, 0.15), 2.0, 1.0)


def door(bm, gbm, cx, w=6.0, h=9.0, mat=TIM, lantern=1, n=5, planks=3, reach=0.0, pod_scale=0.6):
    zs = h - w / 2
    r = w / 2
    poly = arch_poly(cx - r, cx + r, 0.0, zs, 4)
    gap = 0.12
    for k in range(planks):
        xa, xb = cx - r + w * k / planks + gap, cx - r + w * (k + 1) / planks - gap
        prism_y(bm, clip_x(poly, xa, xb), 0.2, -0.2, mat, 0.08)
    for z in ((zs - 0.4,) if planks > 1 else ()):
        bar4(bm, (cx - r + 0.4, -0.3, z), (cx + r - 0.4, -0.3, z), 0.6, 0.3, mat=TIM, tint=False)
    lathe(bm, [(0, 0), (0.35, 0.05), (0.3, 0.3), (0, 0.4)], 5, (cx + r * 0.55, 0.0, 4.4), TEAL, scale=(1, 1, 1))
    if n < 0:
        pass
    elif n:
        voussoirs(bm, cx, zs, r, r + 1.2, n)
        for sx in (-1, 1):
            x_in, x_out = cx + sx * r, cx + sx * (r + 1.2)
            stone(bm, min(x_in, x_out), max(x_in, x_out), 0.05, zs - 0.06, 0.5, 0.18, ASH)
    else:
        arch_band(bm, cx, 0.0, zs, r - 0.05, r + 0.9, 0.45, seg=3)
    if lantern:
        lx = cx + lantern * (r + 2.2)
        octbar(bm, (lx, 0.2, h - 1.0), (lx, -2.3 - reach, h - 1.0), 0.6, 0.7, mat=TIM)   # reach: arm out for swing room
        bar4(bm, (lx, 0.2, h - 2.6), (lx, -1.6, h - 1.2), 0.5, 0.5, mat=TIM, up=(0, 0, 1))
        lantern_hook(bm, (lx, -1.9 - reach, h - 1.3), "door", pod_scale, tags=3)   # was pod(r 0.8, h 1.7, chain 0.4)


def flowerpot_rocks(bm, pts, seed=0):
    rnd = random.Random(seed)
    for (x, y, rr) in pts:
        lathe(bm, [(0, 0), (rr, 0.05), (rr * 0.9, rr * 0.55), (rr * 0.45, rr * 0.85), (0, rr * 0.9)], 5, (x, y, -0.05), ROCK,
              phase=rnd.uniform(0, 1), scale=(1, rnd.uniform(0.7, 1.0), 1), smooth=False, tint=True)


def leaflet(bm, base, d, L=1.0, W=0.6, mat=LEAF, t=0.14):
    """Small pillowed leaf (nature-family leaflet): 4-point outline, apex over the middle on both sides. 8 tris."""
    base, d = V(base), V(d).normalized()
    side = d.cross(V(0, 0, 1))
    side = (side if side.length > 0.1 else V(1, 0, 0)).normalized()
    nrm = side.cross(d).normalized()
    pts = [base, base + d * L * 0.45 + side * W * 0.5, base + d * L, base + d * L * 0.45 - side * W * 0.5]
    vs = [bm.verts.new(p * S) for p in pts]
    mid = base + d * L * 0.45
    top, bot = bm.verts.new((mid + nrm * t) * S), bm.verts.new((mid - nrm * t) * S)
    fs = [bm.faces.new((vs[i], vs[(i + 1) % 4], top)) for i in range(4)]
    fs += [bm.faces.new((vs[(i + 1) % 4], vs[i], bot)) for i in range(4)]
    for f in fs:
        f.material_index = mat
    return tag(bm, fs, False, False)


def vine(bm, x, z1, seed=0, leaves=3, flowers=1, wob=1.2):
    """Climbing vine in the front frame, in the nature family's vine language (pass 8; was a straight green rod with
    star blossoms): a woody Bark stem from the ground up the wall to z1 that rolls into a small curl at the top,
    `leaves` strings of two Leaf leaflets hanging off it, `flowers` Petal blossoms. Same triangles as before."""
    rnd = random.Random(seed)
    sgn = 1 if seed % 2 else -1
    pts = [V(x + math.sin(i * 1.4 + seed) * wob * 0.6, -0.35, z1 * i / 4) for i in range(5)]
    cu = spiral(pts[-1], (sgn, 0, 0.5), (0, 0, 1), 0.9, turns=0.8, n=2, tighten=0.5)
    stem = pts + cu[1:]
    m = len(stem)
    tube(bm, stem, [0.42 - 0.24 * i / (m - 1) for i in range(m)], 4, BARK, smooth=True)
    for k in range(leaves):   # strings hang from alternate sides of the stem, two leaflets end to end
        p = stem[1 + k * (len(pts) - 2) // max(leaves, 1)]
        sx = 1 if (k + seed) % 2 else -1
        d1 = V(sx * 0.55, -0.35, -0.75 + rnd.uniform(-0.1, 0.1))
        leaflet(bm, p + V(0, -0.1, 0), d1, 2.1, 1.35)
        leaflet(bm, p + V(0, -0.1, 0) + d1.normalized() * 1.8, V(sx * 0.25, -0.3, -0.9), 1.8, 1.15)
    for k in range(flowers):
        p = stem[2 + k * 2]
        blossom(bm, p + V(-0.6 if k % 2 else 0.6, -0.45, 0.3), (0, -1, 0.4), 0.85)


# ---------------------------------------------------------------- object finish + paint
def finish(name, bm, sharp=55):
    sm, ti = layers(bm)
    for f in bm.faces:
        f.smooth = bool(f[sm])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    tints = [f[ti] for f in bm.faces]
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for a in ("sm", "ti"):
        if a in me.attributes:
            me.attributes.remove(me.attributes[a])
    me.set_sharp_from_angle(angle=math.radians(sharp))
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    C.BUILT.append(ob)
    ob["_tints"] = tints
    return ob


def paint_all(ob, ramps=None, ao=0.35, var=0.045, hexes=None):
    """Paint every family present; ramps {mat: (z0, z1)} pins a family's gradient; then +-var value jitter per tint id.
    hexes {mat: (lit, mid, shade)} overrides HEX (e.g. a neutral ramp under a material that ships its _Color map)."""
    ramps = ramps or {}
    present = sorted({p.material_index for p in ob.data.polygons})
    for m in present:
        lit, mid, shade = (hexes or {}).get(m, HEX[m])
        z0, z1 = ramps.get(m, (None, None))
        C.paint(ob, lit, mid, shade, z0=z0, z1=z1, ao=ao, faces=lambda p, m=m: p.material_index == m)
    tints = list(ob["_tints"])
    del ob["_tints"]
    me = ob.data
    attr = me.color_attributes[C.VC_ATTR]
    for p in me.polygons:
        t = tints[p.index]
        if not t:
            continue
        k = 1.0 + random.Random(t * 7919).uniform(-var, var)
        for li in p.loop_indices:
            c = attr.data[li].color
            attr.data[li].color = (min(c[0] * k, 1), min(c[1] * k, 1), min(c[2] * k, 1), 1)
    me.update()


def finish_glow(name, gbm):
    ob = finish(name, gbm, sharp=60)
    del ob["_tints"]
    C.paint(ob, GLOW, GLOW, GLOW, ao=0.0, warm=0, cool=0)
    return ob


# ---------------------------------------------------------------- canvas awning, produce
def canvas(bm, x0, x1, yb, yf, zb, zf, stripes=5, accent=CORAL_C, bulge=0.7, drop=1.5, tongue=0.7, th=0.35, mat=None, hem=False):
    """Striped canvas awning, back edge (yb, zb) -> front edge (yf, zf), bulging up, valance hanging `drop` at the
    front with one round scallop (+ `tongue`) per stripe. Stripes alternate accent / CANVAS, or all `mat` (v3: the
    Canvas* maps carry the stripes). hem: a raised hem band along the scallop edge with darker STITCH dashes."""
    def prof(t):  # 0 back .. 1 front edge
        y = yb + (yf - yb) * t
        z = zb + (zf - zb) * t + bulge * math.sin(math.pi * t) * (1 - 0.3 * t)
        return y, z
    rows = [prof(t) for t in (0, 0.35, 0.7, 1.0)]
    d = 1 if yf < yb else -1  # -Y front
    fs = []
    sc = (0.0, 0.62, 1.0, 0.62, 0.0)   # round scallop profile across one stripe
    for k in range(stripes):
        xa, xb = x0 + (x1 - x0) * k / stripes, x0 + (x1 - x0) * (k + 1) / stripes
        xs = [xa + (xb - xa) * q for q in (0, 0.2, 0.5, 0.8, 1)]
        grid = [[V(x, y, z) for x in xs] for (y, z) in rows]
        yfe, zfe = rows[-1]
        bot = [V(x, yfe - d * 0.1, zfe - drop - tongue * f) for x, f in zip(xs, sc)]
        grid.append(bot)
        n, m = len(grid), len(xs)
        T, B = [], []
        for j in range(n):
            # offset direction: up for the roof rows, inward (+Y side) for the valance row
            off = V(0, 0, th) if j < n - 1 else V(0, -d * th, th * 0.3)
            T.append([bm.verts.new((p + off * 0.5) * S) for p in grid[j]])
            B.append([bm.verts.new((p - off * 0.5) * S) for p in grid[j]])
        sf = []
        for j in range(n - 1):
            for i in range(m - 1):
                sf.append(bm.faces.new((T[j][i], T[j][i + 1], T[j + 1][i + 1], T[j + 1][i])))
                sf.append(bm.faces.new((B[j + 1][i], B[j + 1][i + 1], B[j][i + 1], B[j][i])))
        for i in range(m - 1):
            sf.append(bm.faces.new((T[0][i + 1], T[0][i], B[0][i], B[0][i + 1])))
            sf.append(bm.faces.new((T[-1][i], T[-1][i + 1], B[-1][i + 1], B[-1][i])))
        for j in range(n - 1):
            sf.append(bm.faces.new((T[j][0], T[j + 1][0], B[j + 1][0], B[j][0])))
            sf.append(bm.faces.new((T[j + 1][m - 1], T[j][m - 1], B[j][m - 1], B[j + 1][m - 1])))
        for f in sf:
            f.material_index = mat if mat is not None else (accent if k % 2 == 0 else CANVAS)
        tag(bm, sf, False, False)
        fs += sf
        if hem:   # hem band hugging the scallop just above its edge, stitches along it
            fwd = V(0, -d * (th * 0.5 + 0.07), 0)
            for i in range(m - 1):
                p0, p1 = bot[i] + V(0, 0, 0.32) + fwd, bot[i + 1] + V(0, 0, 0.32) + fwd
                fs += bar4(bm, p0, p1, 0.16, 0.5, mat=mat if mat is not None else CANVAS, up=(0, 0, 1), tint=False)
                c = (p0 + p1) / 2 + fwd * 0.6
                t = (p1 - p0).normalized() * 0.28
                fs += bar4(bm, c - t, c + t, 0.11, 0.1, mat=STITCH, up=(0, 0, 1), tint=False)
    return fs


def bananas(bm, c, n=3, L=2.4, r=0.42, ang=0.0, sides=4):
    """Green banana hand: n curved fingers fanned around c (studs) on a stalk. ~40 tris per finger (4 sides)."""
    c = V(c)
    for i in range(n):
        a = ang + (i - (n - 1) / 2) * 0.45
        d = V(math.cos(a), math.sin(a), 0)
        pts = [c + d * 0.2 + V(0, 0, 0.2), c + d * L * 0.4 + V(0, 0, 0.0), c + d * L * 0.8 + V(0, 0, 0.25), c + d * L + V(0, 0, 0.75)]
        tube(bm, pts, [r * 0.8, r, r * 0.9, r * 0.45], sides, BAN, smooth=True, twist=0.785 if sides == 4 else 0.0)


def banana_hand(bm, c, n=3, L=3.0, r=0.55):
    """Hand of n fat green bananas lying side by side (front -Y), each a crescent along X with both tips up, the back
    ones raised so all read from the front (S03 / K4)."""
    c = V(c)
    Rr = L * 0.5
    for i in range(n):   # each finger a tilted 'smile' arc; fingers step along X and back, each a little higher
        o = c + V((i - (n - 1) / 2) * r * 2.1 + Rr * 0.55, 0.3 * (i % 2) - 0.15, Rr * 0.85 + r * 0.6)
        pts = [o + V(Rr * math.cos(math.radians(a)), 0, Rr * math.sin(math.radians(a))) for a in (125, 150, 175, 200, 225, 250)]
        tube(bm, pts, [r * 0.32, r * 0.85, r, r, r * 0.8, r * 0.3], 5, BAN, smooth=True)


def fruit(bm, c, r=0.62):
    """Round pink fruit (peach-like), 8 x 4 lathe."""
    lathe(bm, [(0, -r * 0.9), (r * 0.7, -r * 0.7), (r, 0.0), (r * 0.75, r * 0.65), (0, r * 0.8)], 7, c, PINK, smooth=True)


def crate(bm, x, y, z, w=2.6, d=2.2, h=0.85, mat=TIM):
    """Open produce crate: chamfered box with a raised rim board front and back; returns the fill height."""
    octbar(bm, (x - w / 2, y, z + h / 2), (x + w / 2, y, z + h / 2), d, h, c=0.2, mat=mat)
    for sy in (-1, 1):
        bar4(bm, (x - w / 2, y + sy * (d / 2 - 0.15), z + h + 0.1), (x + w / 2, y + sy * (d / 2 - 0.15), z + h + 0.1), 0.3, 0.25, mat=mat)
    return z + h


def produce(bm, x, y, z, kind, w=2.6, d=2.2):
    """Crate of green bananas ('ban') or pink fruit ('pink') standing on z (studs), centred at x, y; front -Y."""
    top = crate(bm, x, y, z, w, d)
    if kind == "ban":
        banana_hand(bm, (x, y, top), 3, 2.5, 0.55)
    else:
        for (dx, dy, dz) in ((-0.8, -0.45, 0.55), (0.05, -0.6, 0.55), (0.85, -0.4, 0.55), (-0.35, 0.35, 0.6), (0.45, 0.1, 1.2)):
            fruit(bm, (x + dx, y + dy, top + dz), 0.72)
        leaf(bm, (x + 0.2, y - 0.2, top + 1.6), (0.7, -0.6, 0.2), 1.4, 0.7)


def chain(bm, top, bottom, link=0.62, mat=BRZ):
    """Bronze chain from top to bottom (studs): alternating flat oval links."""
    top, bottom = V(top), V(bottom)
    n = max(2, round((top - bottom).length / (link * 0.78)))
    ax = (bottom - top).normalized()
    for i in range(n):
        c = top + (bottom - top) * ((i + 0.5) / n)
        e = V(1, 0, 0) if i % 2 == 0 else V(0, 1, 0)
        e = (e - ax * e.dot(ax)).normalized()
        pts = [c + e * math.sin(a) * link * 0.3 + ax * math.cos(a) * link * 0.5 for a in [2 * math.pi * k / 6 for k in range(7)]]
        tube(bm, pts, [0.09] * 7, 4, mat, smooth=False)


def bell(bm, gbm, top, r=1.1, h=1.9, chain_len=0.9):
    """Bronze bell-shaped lantern hung at `top` (studs): chain, flared bronze bell, warm glow seed under its lip."""
    x, y, z = top
    chain(bm, (x, y, z), (x, y, z - chain_len))
    z -= chain_len
    lathe(bm, [(0, 0.15), (0.32, 0.15), (r * 0.45, 0.0), (r * 0.55, -h * 0.35), (r * 0.72, -h * 0.75), (r, -h * 0.95),
               (r * 0.9, -h), (r * 0.62, -h * 0.9), (0, -h * 0.8)], 8, (x, y, z), BRZ, smooth=True)
    lathe(gbm, [(0, -h * 0.55), (r * 0.5, -h * 0.65), (r * 0.6, -h * 0.95), (r * 0.4, -h * 1.2), (0, -h * 1.3)], 6,
          (x, y, z), 0, smooth=True)


# ---------------------------------------------------------------- lantern hooks (pass 6, living-world.md Sway)
HOOKS = []   # [(name, Vector metres, target pod scale)]; place() moves the ones recorded inside it
HOOKS_JSON = os.path.join(C.ROOT, "docs", "art-revamp2", "lantern-hooks.json")


def lantern_hook(bm, top, name, scale, tags, link=0.6):
    """Empty hook where a baked lantern used to hang (it is now a separate swinging L2_HangingPod): one small bronze
    ring hanging from `top` (studs). Records the pod's top pivot (ring bottom). `tags` = the tag() calls the removed
    lantern made, so every later tint id (and its +-4% value) stays as it was."""
    s0 = _tint_seed[0]
    c = V(top) - V(0, 0, link * 0.5)
    pts = [c + V(0, 1, 0) * math.sin(a) * link * 0.3 + V(0, 0, -1) * math.cos(a) * link * 0.5
           for a in [2 * math.pi * k / 6 for k in range(7)]]
    tube(bm, pts, [0.09] * 7, 4, BRZ, smooth=False)
    _tint_seed[0] = s0 + tags
    HOOKS.append((name, (c - V(0, 0, link * 0.5)) * S, scale))


def record_hooks(asset):
    """Write HOOKS to lantern-hooks.json in Roblox local studs relative to the pivot (Blender X, Z, -Y)."""
    import json
    data = {}
    if os.path.exists(HOOKS_JSON):
        with open(HOOKS_JSON) as f:
            data = json.load(f)
    data[asset] = [{"name": n, "pos": [round(p.x / S, 3), round(p.z / S, 3), round(-p.y / S, 3)], "scale": sc}
                   for n, p, sc in HOOKS]
    with open(HOOKS_JSON, "w") as f:
        json.dump(data, f, indent=2)


def record_fixed(asset):
    """AD ruling: this asset keeps its baked lantern (no swing room): drop its hooks, list it under fixed_glow
    (GlowBreathe, not Sway)."""
    import json
    data = json.load(open(HOOKS_JSON)) if os.path.exists(HOOKS_JSON) else {}
    data.pop(asset, None)
    data["fixed_glow"] = sorted(set(data.get("fixed_glow", [])) | {asset})
    with open(HOOKS_JSON, "w") as f:
        json.dump(data, f, indent=2)


# ---------------------------------------------------------------- the flat-terrace house (L2_House_A/B/C)
def cut_faces(bm, faces, zs):
    """Horizontal slices (studs) through `faces` only, so paint() gets gradient rows on tall flat walls."""
    others = set(bm.faces) - set(faces)
    for z in zs:
        geom = list({x for f in faces for x in (*f.verts, *f.edges)}) + list(faces)
        bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, z * S), plane_no=(0, 0, 1))
        faces = [f for f in bm.faces if f not in others]
    return faces


def to_u(face, W, D, x, y):
    return {"F": x, "B": -x, "R": y, "L": -y}[face]


def subtract(a, b, blocks):
    segs = [(a, b)]
    for (c, d) in blocks:
        out = []
        for (p, q) in segs:
            if d <= p or c >= q:
                out.append((p, q))
                continue
            if c > p:
                out.append((p, c))
            if d < q:
                out.append((d, q))
        segs = out
    return [s for s in segs if s[1] - s[0] > 0.8]


def hut_rect(cfg):
    W, D = cfg["W"], cfg["D"]
    h = cfg["hut"]
    x1 = W / 2 + 0.05 if h["sx"] > 0 else -W / 2 - 0.05 + h["w"]
    y1 = D / 2 + 0.05 if h["sy"] > 0 else -D / 2 - 0.05 + h["d"]
    return x1 - h["w"], x1, y1 - h["d"], y1


def build_house(name, cfg):
    random.seed(cfg.get("seed", 1))
    W, D, R = cfg["W"], cfg["D"], cfg["R"]
    bm, gbm = newbm(), newbm()
    G = (bm, gbm)
    HOOKS.clear()

    # body: chamfered stucco block, walls 0.05 outside the collision box; top face = the walkable terrace at exactly R
    body = vbar(bm, 0, 0, 0, R, W + 0.1, D + 0.1, c=0.7, mat=ST, tint=False)
    n = max(3, int(R / 4.5))
    cut_faces(bm, body, [2.4 + (R - 3.6) * k / n for k in range(n)])

    hx0, hx1, hy0, hy1 = hut_rect(cfg) if cfg.get("hut") else (0, 0, 0, 0)

    # terrace flagstones (top R+0.1), skipping the hut
    nx, ny = cfg.get("flags", (3, 3))
    for i in range(nx):
        for j in range(ny):
            xa = -W / 2 + 0.35 + (W - 0.7) * i / nx
            xb = -W / 2 + 0.35 + (W - 0.7) * (i + 1) / nx
            ya = -D / 2 + 0.35 + (D - 0.7) * j / ny
            yb = -D / 2 + 0.35 + (D - 0.7) * (j + 1) / ny
            if cfg.get("hut") and xb > hx0 - 0.2 and xa < hx1 + 0.2 and yb > hy0 - 0.2 and ya < hy1 + 0.2:
                xa2, xb2, ya2, yb2 = xa, xb, ya, yb
                # trim the slab out of the hut along the longer free side
                if cfg["hut"]["sx"] < 0:
                    xa2 = max(xa, hx1 + 0.3)
                else:
                    xb2 = min(xb, hx0 - 0.3)
                if xb2 - xa2 < 1.5:
                    if cfg["hut"]["sy"] < 0:
                        ya2, xa2, xb2 = max(ya, hy1 + 0.3), xa, xb
                    else:
                        yb2, xa2, xb2 = min(yb, hy0 - 0.3), xa, xb
                    if yb2 - ya2 < 1.5:
                        continue
                xa, xb, ya, yb = xa2, xb2, ya2, yb2
            g = 0.12
            plate(bm, [(xa + g, ya + g), (xb - g, ya + g), (xb - g, yb - g), (xa + g, yb - g)], R - 0.05, R + 0.1, PAVE, 0.12)

    hut_corner = (cfg["hut"]["sx"], cfg["hut"]["sy"]) if cfg.get("hut") else None
    for sx in (-1, 1):
        for sy in (-1, 1):
            if (sx, sy) == hut_corner or (sx, sy) in cfg.get("no_corner", ()):
                continue
            x, y = sx * (W / 2 + 1.1), sy * (D / 2 + 1.1)
            cp = cfg.get("corner", dict(w=1.75, h=2.3, cap=2.1, ch=0.55))   # one raised block per corner
            vbar(bm, x, y, R - 1.5, R + cp["h"], cp["w"], cp["w"], c=0.25, mat=COPE)
            bar4(bm, (x, y, R + cp["h"]), (x, y, R + cp["h"] + cp["ch"]), cp["cap"], cp["cap"], mat=COPE)

    for face in "FBRL":
        if face in cfg.get("plain", ""):
            continue  # kick face: dead flat, no dress at all
        Lf = W if face in "FB" else D
        M = face_matrix(face, W, D, 0.05)
        blocks = list(cfg.get("bare", {}).get(face, []))
        adj = {"F": ("L", "R"), "B": ("R", "L"), "R": ("F", "B"), "L": ("B", "F")}[face]
        pl = cfg.get("plain", "")

        def lim(wrap):  # u-range of a course that wraps `wrap` past each corner, but never onto a plain face
            return (-Lf / 2 if adj[0] in pl else -Lf / 2 - wrap), (Lf / 2 if adj[1] in pl else Lf / 2 + wrap)
        if cfg.get("hut"):
            touches = {"F": hy0 <= -D / 2, "B": hy1 >= D / 2, "R": hx1 >= W / 2, "L": hx0 <= -W / 2}[face]
            if touches:
                us = [to_u(face, W, D, x, y) for x in (hx0, hx1) for y in (hy0, hy1)]
                blocks.append((min(us) - 0.0, max(us) + 2.0))
                blocks[-1] = (min(us), max(us)) if min(us) > -Lf / 2 else (-Lf / 2 - 3, max(us))
                if max(us) >= Lf / 2:
                    blocks[-1] = (min(us), Lf / 2 + 3)
        with place(G, M):
            # moulded coping: cornice everywhere, parapet where there is no hut (corner posts are global)
            ext = 1.45 if face in "FB" else 0.0  # F/B run through the corners, R/L stop at them
            lo_e, hi_e = lim(ext)
            for (a, b) in subtract(lo_e, hi_e, cfg.get("bare", {}).get(face, [])):
                pbar(bm, (a, 0.05, R), (b, 0.05, R), [(x, z) for x, z in CORNICE], COPE)
            rail_blk = [(p0 - 1.3, p1 + 1.3) for (p0, p1) in cfg.get("rails", {}).get(face, [])]
            rail_blk += [(-Lf / 2 - 2, Lf / 2 + 2)] if face == cfg.get("arcade") else []
            for (a, b) in subtract(lo_e if ext else -Lf / 2 - 0.7, hi_e if ext else Lf / 2 + 0.7, blocks + rail_blk):
                a2, b2 = max(a, -Lf / 2 - 0.9), min(b, Lf / 2 + 0.9)
                cb = cfg.get("cope_blocks")       # opt-in: parapet cut into separate chunky blocks (S03 / S14)
                nb = max(1, round((b2 - a2) / cb)) if cb else 1
                for i in range(nb):
                    u0_, u1_ = a2 + (b2 - a2) * i / nb, a2 + (b2 - a2) * (i + 1) / nb
                    gp = 0.08 if cb else 0.0
                    pbar(bm, (u0_ + (gp if i else 0), 0.05, R), (u1_ - (gp if i < nb - 1 else 0), 0.05, R), PARAPET, COPE)
                k = max(1, round((b - a) / cfg.get("post_gap", 11.0)))
                for i in range(1, k):
                    u = a + (b - a) * i / k
                    vbar(bm, u, -0.85, R - 0.2, R + 2.0, 1.5, 1.5, c=0.22, mat=COPE)
                if cfg.get("hut_posts") and (a, b) != (-Lf / 2 - 0.7, Lf / 2 + 0.7):  # post where the rail meets the hut
                    u = b if b < Lf / 2 else a
                    vbar(bm, u, -0.65, R - 0.2, R + 2.1, 1.35, 1.35, c=0.2, mat=ASH)
                if face in cfg.get("balusters", ""):
                    m = int((b - a) / 1.7)
                    for i in range(m):
                        u = a + (b - a) * (i + 0.5) / m
                        if any(abs(u - (a + (b - a) * q / k)) < 1.1 for q in range(1, k)):
                            continue
                        vbar(bm, u, -0.65, R + 0.75, R + 1.55, 0.6, 0.6, c=0.12, mat=ASH)
            for (p0, p1) in cfg.get("rails", {}).get(face, []):
                rim_rail(bm, p0, p1, R, side=face in "RL")
            if face == cfg.get("arcade"):
                arcade(bm, Lf, R)
            # timber beam ends under the cornice
            for u in cfg.get("beams", {}).get(face, []):
                bar4(bm, (u, 0.3, R - 1.75), (u, -1.6, R - 1.75), 1.0, 1.0, mat=TIM)
            for (z0b, z1b) in cfg.get("bands", []):  # amber band course
                for (a, b) in subtract(*lim(0.25), cfg.get("bare", {}).get(face, [])):
                    pbar(bm, (a, 0.05, z0b), (b, 0.05, z0b), [(0, 0), (0.35, 0), (0.45, 0.12), (0.45, z1b - z0b - 0.12), (0.35, z1b - z0b), (0, z1b - z0b)], AMBER)
            # string course
            for z in ([] if face in cfg.get("string_skip", "") else cfg.get("string", [])):
                a_, b_ = lim(0.3)
                bar4(bm, (a_, -0.25, z), (b_, -0.25, z), 0.7, 0.8, mat=ASH)
            # base course of big chamfered ashlar
            skip = list(cfg.get("base_skip", {}).get(face, [])) + list(cfg.get("bare", {}).get(face, []))
            u, u_end = lim(0.35)
            rnd = random.Random(ord(face) * 31 + cfg.get("seed", 1))
            while u < u_end - 0.5:
                L = rnd.uniform(4.6, 6.4)
                e = min(u + L, u_end)
                if u_end - e < 1.6:
                    e = u_end
                segs = subtract(u, e, skip)
                for (p, q) in segs:
                    stone(bm, p + 0.08, q - 0.08, 0.0, cfg.get("base_h", 2.4) + rnd.uniform(-0.15, 0.15), 0.42, 0.22, BASE)
                u = e
            # quoins
            if cfg.get("quoins"):
                z = cfg.get("base_h", 2.4) + 0.15
                k = 0
                qh = cfg.get("quoin_h", 2.7)
                while z + qh < R - 1.3:
                    lo_q, hi_q = lim(0.32)
                    for sgn in (-1, 1):
                        L = 2.9 if (k + (sgn > 0)) % 2 == 0 else 1.8
                        a_, b_ = (Lf / 2 - L, hi_q) if sgn > 0 else (lo_q, -Lf / 2 + L)
                        if subtract(a_, b_, blocks) != [(a_, b_)]:
                            continue
                        stone(bm, a_, b_, z, z + qh - 0.14, cfg.get("quoin_proud", 0.32), 0.2, ASH)
                    z += qh
                    k += 1
            for w in cfg.get("win", {}).get(face, []):
                window(bm, gbm, w["u"], w["z0"], w.get("w", 4.0), w.get("h", 5.6), w.get("sh", "open"), w.get("box", True),
                       seed=int(w["u"] * 10 + w["z0"]), frame_n=w.get("n", 3), flowers=w.get("fl", 3))
            for v in cfg.get("vines", {}).get(face, []):
                vine(bm, v[0], v[1], seed=v[2] if len(v) > 2 else 0, leaves=v[3] if len(v) > 3 else 3)
            for (cu, cz, cr) in cfg.get("chips", {}).get(face, []):   # plaster knocked off: honey stone shows (S03)
                rc = random.Random(int(cu * 13 + cz * 7))
                ol = [(cu + cr * (1 + rc.uniform(-0.3, 0.25)) * math.cos(a) * 1.3, cz + cr * (1 + rc.uniform(-0.3, 0.25)) * math.sin(a))
                      for a in [2 * math.pi * k / 7 for k in range(7)]]
                prism_y(bm, ol, 0.1, -0.14, ASH, 0.08)
            d = cfg.get("door")
            if d and d["face"] == face:
                door(bm, gbm, d["u"], d.get("w", 6.0), d.get("h", 9.0), d.get("mat", TIM), d.get("lantern", 1), d.get("n", 5),
                     reach=d.get("reach", 0.0), pod_scale=d.get("pod_scale", 0.6))
            for sh in cfg.get("shops", []):
                if sh["face"] == face:
                    shopfront(bm, gbm, sh)
            for c in cfg.get("counters", []):
                if c["face"] == face:
                    octbar(bm, (c["u0"], -c.get("dep", 2.0) / 2 + 0.2, c.get("h", 3.2) / 2),
                           (c["u1"], -c.get("dep", 2.0) / 2 + 0.2, c.get("h", 3.2) / 2), c.get("dep", 2.0), c.get("h", 3.2), c=0.25, mat=TIM)
                    bar4(bm, (c["u0"] - 0.3, -c.get("dep", 2.0) / 2 + 0.05, c.get("h", 3.2) + 0.25),
                         (c["u1"] + 0.3, -c.get("dep", 2.0) / 2 + 0.05, c.get("h", 3.2) + 0.25), c.get("dep", 2.0) + 0.5, 0.5, mat=TIM)
                    for (pu, kind) in c.get("produce", []):
                        produce(bm, pu, -c.get("dep", 2.0) / 2 + 0.1, c.get("h", 3.2) + 0.5, kind, 2.8, 1.9)
                    for bu in c.get("bananas", []):
                        bananas(bm, (bu, -c.get("dep", 2.0) / 2, c.get("h", 3.2) + 0.55), 3, 2.0, 0.42, ang=-math.pi / 2)
            for p in cfg.get("porches", []):
                if p["face"] == face:
                    porch(bm, gbm, p)
            for a in cfg.get("awnings", []):
                if a["face"] == face:
                    canvas(bm, a["u0"], a["u1"], 0.1, -a["proj"], a["zb"], a["zb"] - a.get("fall", 2.0), a.get("stripes", 5),
                           a.get("accent", TEAL), bulge=0.6, drop=a.get("drop", 1.3), mat=a.get("mat"), hem=a.get("hem", False))
                    for sx in (-1, 1):  # timber hanger arms
                        u = a["u0"] + 0.4 if sx < 0 else a["u1"] - 0.4
                        bar4(bm, (u, 0.2, a["zb"] + 0.9), (u, -a["proj"] + 0.3, a["zb"] - a.get("fall", 2.0) + 0.9), 0.6, 0.6, mat=TIM)
            for (fc, u, z, *ext) in cfg.get("lamps", []):   # ext = (reach, pod scale) where the AD moved a hook
                reach, sc = ext if ext else (0.0, 0.6)
                if fc == face:  # wall bracket + hook ring (the lantern-pod hangs there as its own swinging asset)
                    octbar(bm, (u, 0.2, z), (u, -2.3 - reach, z), 0.6, 0.7, mat=TIM)
                    bar4(bm, (u, 0.2, z - 1.6), (u, -1.6, z - 0.2), 0.5, 0.5, mat=TIM, up=(0, 0, 1))
                    lantern_hook(bm, (u, -1.9 - reach, z - 0.3), f"lamp_{fc}_{u:g}", sc, tags=3)   # was pod(r 0.85, h 1.8)
            b = cfg.get("balcony")
            if b and b["face"] == face:
                balcony(bm, gbm, b)

    if cfg.get("hut"):
        hut(bm, gbm, cfg, hx0, hx1, hy0, hy1)
    if cfg.get("kiosk"):
        kiosk(bm, gbm, cfg)
    ch = cfg.get("chimney")
    if ch:
        x, y, z0, z1 = ch["x"], ch["y"], ch["z0"], ch["z1"]
        vbar(bm, x, y, z0, z1, 2.0, 2.0, mat=ASH)
        vbar(bm, x, y, z1, z1 + 0.6, 2.7, 2.7, mat=ASH)
        curl(bm, (x - 0.3, y, z1 + 0.5), (1, -0.3, 1.2), ch.get("curl", 1.4), turns=0.8, r0=0.85, r1=0.24, n=9, sides=6, mat=CREAM2)
    for (x, y, r) in cfg.get("rocks", []):
        flowerpot_rocks(bm, [(x, y, r)], seed=int(x * 3 + y))

    ob = finish(name, bm)
    finish_glow(name + "_Glow", gbm)
    record_hooks(name)
    check_terrace(cfg, hx0, hx1, hy0, hy1)
    ramps = {AMBER: (0, 30), ST: (0, R + 9), BASE: (0, R), ASH: (0, R + 3), TIM: (0, R + 6), TEAL: (0, R + 2), PAVE: (R - 10, R + 4),
             COPE: (R - 26, R + 2.5), MOON: (R - 2, R + 6)}
    ramps.update(cfg.get("ramps", {}))
    paint_all(ob, ramps, var=cfg.get("var", 0.045), hexes=cfg.get("hex"))
    report(ob)
    return ob


def report(ob):
    names = "ST ASH BASE ROOF ROOF2 CREAM CREAM2 TIM TEAL LEAF PINK ROCK AMBER CANVAS CORAL_C PAVE BAN COPE LIP BRZ BARK CANV_T STITCH BOARD MOON PETAL BCREAM".split()
    ob.data.calc_loop_triangles()
    cnt = {}
    for t in ob.data.loop_triangles:
        k = names[ob.data.polygons[t.polygon_index].material_index]
        cnt[k] = cnt.get(k, 0) + 1
    print("[tris]", ob.name, len(ob.data.loop_triangles), sorted(cnt.items(), key=lambda kv: -kv[1]))


def shopfront(bm, gbm, sh):
    """Big arched shop opening: glow pane, timber frame + mullions, honey voussoirs, stall sill."""
    cx, w, z0, h = sh["u"], sh["w"], sh.get("z0", 0.0), sh["h"]
    r = w / 2
    zs = z0 + h - r
    prism_y(gbm, arch_poly(cx - r, cx + r, z0, zs, 6), 0.2, -0.1, 0, 0.0, tint=False)
    for k in range(1, sh.get("mull", 3)):
        u = cx - r + w * k / sh.get("mull", 3)
        top = zs + math.sqrt(max(r * r - (u - cx) ** 2, 0)) - 0.2
        bar4(bm, (u, -0.3, z0), (u, -0.3, top), 0.7, 0.5, mat=TIM, tint=False)
    bar4(bm, (cx - r, -0.3, zs - 0.2), (cx + r, -0.3, zs - 0.2), 0.7, 0.5, mat=TIM, tint=False)
    if sh.get("deep"):   # deep arch: proud voussoirs + alternating jamb blocks (their inner faces are the reveal)
        dp = sh["deep"]
        voussoirs(bm, cx, zs, r, r + 1.6, sh["n"], proud=dp)
        zj, k = z0 + 0.05, 0
        while zj < zs - 0.3:
            zt = min(zj + 1.9, zs - 0.06)
            ww = 1.9 if k % 2 == 0 else 1.35
            for sx in (-1, 1):
                x_in, x_out = cx + sx * r, cx + sx * (r + ww)
                stone(bm, min(x_in, x_out), max(x_in, x_out), zj, zt - 0.1, dp * 0.95, 0.18, ASH)
            zj, k = zt, k + 1
    elif sh.get("n", 0):
        voussoirs(bm, cx, zs, r, r + 1.3, sh["n"])
        for sx in (-1, 1):
            x_in, x_out = cx + sx * r, cx + sx * (r + 1.3)
            stone(bm, min(x_in, x_out), max(x_in, x_out), z0 + 0.05, zs - 0.06, 0.5, 0.18, ASH)
    else:
        arch_band(bm, cx, z0, zs, r - 0.05, r + 1.2, 0.5, seg=4)


def porch(bm, gbm, p):
    """Coral scallop lean-to on the wall (front frame): shell, cream rolled ridge with horn curls, eave-corner curls,
    timber knee brackets + eave beam, optional hanging pods."""
    u0, u1, proj, zw, ze = p["u0"], p["u1"], p["proj"], p["zw"], p["ze"]
    pts = shell(bm, u0, u1, -0.1, {-1: proj}, zw, ze, tiles=p.get("tiles", 4), sag=p.get("sag", 0.35), lift=p.get("lift", 0.9),
                sc=1.0, th=p.get("th", 1.2), mat=p.get("mat", ROOF), p=1.3, rows=p.get("rows"))
    if p.get("crest", False):
        crest(bm, [q + V(0, -0.35, 0) for q in pts["ridge"]], R=p.get("horn", 1.3), r_mid=0.5, r_tip=0.2, turns=0.8, n=8,
              mat=p.get("cmat", CREAM), rise=0.25)
    for q, sx in zip(pts[-1], (-1, 1)):
        curl(bm, q + V(-sx * 0.4, 0.4, 0.1), (sx * 0.8, -0.45, 0.55), p.get("tip", 1.1), turns=0.82, r0=p.get("tip_r0", 0.85),
             r1=p.get("tip_r1", 0.25), n=p.get("tip_n", 8), sides=p.get("tip_sides", 6), mat=p.get("cmat", CREAM))
    yb = -proj + 0.9
    zb = ze - 0.55
    bar4(bm, (u0 + 0.6, yb, zb), (u1 - 0.6, yb, zb), 0.8, 0.8, mat=TIM)
    for u in p.get("brackets", (u0 + 0.9, u1 - 0.9)):
        bar4(bm, (u, 0.2, zb - 3.0), (u, yb, zb - 0.1), 0.75, 0.75, mat=TIM, up=(0, 0, 1))
        bar4(bm, (u, 0.2, zb), (u, yb - 0.4, zb), 0.85, 0.9, mat=TIM)
    for u in p.get("pods", []):
        pod(bm, gbm, (u, yb, zb - 0.4), r=0.85, h=1.8, chain=0.5)


def balcony(bm, gbm, b):
    u0, u1, z, proj = b["u0"], b["u1"], b["z"], b["proj"]
    octbar(bm, (u0, -proj / 2 + 0.1, z - 0.4), (u1, -proj / 2 + 0.1, z - 0.4), proj + 0.2, 0.8, mat=TIM)
    for u in (u0 + 0.5, u1 - 0.5):
        vbar(bm, u, -proj + 0.45, z, z + 2.6, 0.9, 0.9, mat=TIM)
    octbar(bm, (u0, -proj + 0.45, z + 2.35), (u1, -proj + 0.45, z + 2.35), 0.8, 0.55, mat=TIM)
    bar4(bm, (u0 + 0.5, -proj + 0.45, z + 2.35), (u0 + 0.5, -0.1, z + 2.35), 0.7, 0.55, mat=TIM)
    bar4(bm, (u1 - 0.5, -proj + 0.45, z + 2.35), (u1 - 0.5, -0.1, z + 2.35), 0.7, 0.55, mat=TIM)
    m = int((u1 - u0) / b.get("bal_gap", 1.6))
    for i in range(m):
        u = u0 + (u1 - u0) * (i + 0.5) / m
        if abs(u - (u0 + u1) / 2) < 0.7:
            continue
        bar4(bm, (u, -proj + 0.45, z), (u, -proj + 0.45, z + 2.1), 0.6, 0.45, mat=TIM, tint=False)
    for u in (u0 + 1.0, u1 - 1.0):
        bar4(bm, (u, 0.2, z - 3.0), (u, -proj + 0.8, z - 0.6), 0.7, 0.7, mat=TIM, up=(0, 0, 1))
        if b.get("curls"):
            curl(bm, (u, -proj + 0.6, z - 0.8), (0, -1, -0.6), 0.6, turns=0.75, r0=0.36, r1=0.14, n=7, sides=5, mat=TIM, up=(0, 0, -1))
    for k, u in enumerate(b.get("flowers", [])):
        blossom(bm, (u, -proj + 0.2, z + 2.0), (0, -1, 0.6), 0.85)
        leaf(bm, (u + 0.5, -proj + 0.4, z + 2.5), (0.6, -0.5, -0.5), 1.8, 0.9)


def hut(bm, gbm, cfg, x0, x1, y0, y1):
    """Rooftop stair-hut on the terrace's back corner: stucco walls, glow window, timber door, scallop gable roof with
    a cream crest ending in two big horn curls."""
    R = cfg["R"]
    h = cfg["hut"]
    hh = h["h"]
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    walls = vbar(bm, cx, cy, R - 0.3, R + hh, x1 - x0, y1 - y0, c=0.45, mat=ST, tint=False)
    # hut stands on the terrace inside the coping: its outer walls sit flush with the house walls
    cut_faces(bm, walls, [R + hh * k / 4 for k in range(1, 4)])
    ov = h.get("ov", 1.4)
    pts = shell(bm, x0 - ov, x1 + ov, cy, {-1: (y1 - y0) / 2 + ov, 1: (y1 - y0) / 2 + ov}, R + hh + h.get("rise", 3.4),
                R + hh - 0.4, tiles=h.get("tiles", 3), sag=h.get("sag", 0.6), lift=h.get("lift", 1.1), sc=h.get("sc", 1.0),
                th=1.3, mat=ROOF2, p=1.4, rows=h.get("rows"))
    crest(bm, pts["ridge"], R=h.get("horn", 1.9), r_mid=h.get("crest_r", (0.75, 0.28))[0], r_tip=h.get("crest_r", (0.75, 0.28))[1],
          turns=0.82, n=8, mat=CREAM2, rise=0.35,
          sides=h.get("crest_sides", 6))
    if h.get("curls"):   # cream curled tips at the four eave corners, as on the porch roofs
        for sy_ in (-1, 1):
            for q, sx_ in zip(pts[sy_], (-1, 1)):
                curl(bm, q + V(-sx_ * 0.4, -sy_ * 0.4, 0.1), (sx_ * 0.8, sy_ * 0.45, 0.55), h["curls"], turns=0.82, r0=0.8,
                     r1=0.24, n=8, sides=6, mat=CREAM2)
    # front (-Y) glow window
    with place((bm, gbm), Matrix.Translation(V(cx, y0 - 0.05, 0) * S)):
        ww, wh = h.get("ww", 3.0), h.get("wh", 3.4)
        prism_y(gbm, arch_poly(-ww / 2, ww / 2, R + 1.6, R + 1.6 + wh - ww / 2, 4), 0.2, -0.12, 0, 0.0, tint=False)
        bar4(bm, (0, -0.3, R + 1.6), (0, -0.3, R + 1.4 + wh), 0.6, 0.45, mat=TIM, tint=False)
        bar4(bm, (-ww / 2 - 0.5, -0.3, R + 1.6 + wh - ww / 2), (ww / 2 + 0.5, -0.3, R + 1.6 + wh - ww / 2), 0.6, 0.45, mat=TIM, tint=False)
        if h.get("sill", False):
            stone(bm, -ww / 2 - 0.9, ww / 2 + 0.9, R + 0.9, R + 1.6, 0.7, 0.2, ASH)
    # door on the side facing the terrace (inner side)
    sx = h["sx"]
    if sx < 0:
        M = Matrix.Translation(V(x1 + 0.05, cy, R) * S) @ Matrix.Rotation(math.radians(90), 4, "Z")
    else:
        M = Matrix.Translation(V(x0 - 0.05, cy, R) * S) @ Matrix.Rotation(math.radians(-90), 4, "Z")
    with place((bm, gbm), M):
        door(bm, gbm, 0.0, *h.get("door", (3.4, 5.2)), TIM, 0, -1, planks=h.get("door_planks", 1))


def kiosk(bm, gbm, cfg):
    """Open belfry on a roof corner: four chunky posts, a curled scallop gable roof with cream horns, a hook ring under the beam for
    a separate swinging L2_HangingPod (pass 6)."""
    W, D, R = cfg["W"], cfg["D"], cfg["R"]
    k = cfg["kiosk"]
    w, h = k["w"], k["h"] + k.get("open_top", 0.0)   # open_top: open posts above the collision box top so the bell shows
    x1 = W / 2 + 0.05 if k["sx"] > 0 else -W / 2 - 0.05 + w
    y1 = D / 2 + 0.05 if k["sy"] > 0 else -D / 2 - 0.05 + w
    x0, y0 = x1 - w, y1 - w
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    q = 0.85
    for px in (x0 + q, x1 - q):
        for py in (y0 + q, y1 - q):
            vbar(bm, px, py, R - 0.2, R + h, 1.4, 1.4, c=0.28, mat=COPE, k=0.88)
            vbar(bm, px, py, R + h - 0.6, R + h + 0.1, 1.9, 1.9, c=0.25, mat=COPE)
            vbar(bm, px, py, R - 0.2, R + 0.9, 1.65, 1.65, c=0.28, mat=ASH)     # honey post base (inside the box)
    for (a, b) in (((x0 + q, y0 + q), (x1 - q, y0 + q)), ((x0 + q, y1 - q), (x1 - q, y1 - q)),
                   ((x0 + q, y0 + q), (x0 + q, y1 - q)), ((x1 - q, y0 + q), (x1 - q, y1 - q))):
        bar4(bm, (a[0], a[1], R + h - 0.25), (b[0], b[1], R + h - 0.25), 0.9, 0.8, mat=TIM)
    ov = k.get("ov", 1.4)
    pts = shell(bm, x0 - ov, x1 + ov, cy, {-1: w / 2 + ov, 1: w / 2 + ov}, R + h + k.get("rise", 3.0), R + h - 0.2,
                tiles=k.get("tiles", 2), sag=0.5, lift=k.get("lift", 1.0), sc=k.get("sc", 0.9), th=1.2, mat=ROOF2, p=1.4,
                rows=k.get("rows"))
    cr = k.get("crest_r", (0.65, 0.24))
    crest(bm, pts["ridge"], R=k.get("horn", 1.6), r_mid=cr[0], r_tip=cr[1], turns=0.82, n=8, mat=CREAM2, rise=0.3,
          sides=k.get("crest_sides", 6))
    if k.get("bell"):
        bar4(bm, (cx, y0 + q, R + h - 0.25), (cx, y1 - q, R + h - 0.25), 0.8, 0.8, mat=TIM)   # bell beam
        lantern_hook(bm, (cx, cy, R + h - 0.5), "belfry", 0.75, tags=5)   # was bell(): 3 chain links + bell + glow
        for px in (x0 + q, x1 - q):          # timber knee braces: arched openings between the posts
            for py in (y0 + q, y1 - q):
                for dx, dy in ((cx - px, 0), (0, cy - py)):
                    e = V(dx, dy, 0).normalized()
                    bar4(bm, V(px, py, R + h - 2.2) + e * 0.6, V(px, py, R + h - 0.6) + e * 1.9, 0.5, 0.5, mat=TIM, up=(0, 0, 1))
    else:
        pod(bm, gbm, (cx, cy, R + h - 0.2), r=1.0, h=2.0, chain=0.8)


# ---------------------------------------------------------------- small props (awnings, stall, boards)
PROP_RAMPS = {TIM: (-9, 7), BARK: (-8, 9), ASH: (-1.5, 2.5), COPE: (-2, 8), ROOF: (4, 9), LIP: (4, 9), BAN: (0, 8),
              PINK: (0, 8), BOARD: (0, 9)}


def build_prop(name, fn, ramps=None, fam=None):
    """fn(bm, gbm) builds in studs; makes <name> (+ <name>_Glow if any glow faces), paints (warm pinned ramps),
    v3-finishes and tags them; pod glass is painted M.POD_GLASS."""
    random.seed(7)
    bm, gbm = newbm(), newbm()
    HOOKS.clear()
    fn(bm, gbm)
    if HOOKS:
        record_hooks(name)
    ob = finish(name, bm)
    if len(gbm.faces):
        C.paint(finish_glow(name + "_Glow", gbm), *M.POD_GLASS, ao=0.0, warm=0, cool=0)
    else:
        gbm.free()
    paint_all(ob, {**PROP_RAMPS, **(ramps or {})})
    finish_v3(ob, fam, soft=(CREAM, CREAM2, BAN, PINK), foot=0.5)
    report(ob)
    return ob


def awning(bm, gbm, accent, stripes=4):
    """9 x 7 x 5 canvas awning on two timber posts on stone feet; pivot = ground centre of the back (wall) edge, front -Y.
    v3: the whole canvas is one Canvas* material (its map carries the stripes), scalloped valance with a stitched hem."""
    canvas(bm, -4.4, 4.4, -0.15, -4.7, 6.55, 5.25, stripes, accent, bulge=0.75, drop=1.15, tongue=0.75, th=0.4, mat=accent, hem=True)
    for sx in (-1, 1):
        x = sx * 3.8
        octbar(bm, (x, -4.3, 0.85), (x, -4.3, 5.6), 1.0, 1.0, c=0.24, mat=BARK, k=0.86, up=(0, 1, 0))
        vbar(bm, x, -4.3, 0.0, 0.7, 1.55, 1.55, c=0.28, mat=ASH)                     # stone foot
        bar4(bm, (x, -4.3, 0.7), (x, -4.3, 0.95), 1.35, 1.35, mat=ASH, up=(0, 1, 0))
        bar4(bm, (x, -4.3, 3.7), (x - sx * 1.5, -4.3, 4.55), 0.5, 0.5, mat=TIM, up=(0, 0, 1))   # knee brace
    bar4(bm, (-4.2, -0.45, 6.35), (4.2, -0.45, 6.35), 0.7, 0.7, mat=TIM)
    bar4(bm, (-4.3, -4.15, 4.55), (4.3, -4.15, 4.55), 0.7, 0.7, mat=TIM)


def market_stall(bm, gbm):
    """10 x 9 x 6 warm timber stall: slatted counter, posts on stone feet, top beam with big curled ends,
    bronze-capped pods (fixed: fixed_glow in lantern-hooks.json), a crate of green bananas and a crate of pink fruit."""
    octbar(bm, (-4.1, -1.45, 1.6), (4.1, -1.45, 1.6), 3.2, 2.6, c=0.3, mat=TIM)          # counter body
    bar4(bm, (-4.45, -1.5, 3.12), (4.45, -1.5, 3.12), 3.5, 0.45, mat=TIM)                 # top board, overhanging
    bar4(bm, (-4.0, -1.45, 0.15), (4.0, -1.45, 0.15), 3.0, 0.3, mat=TIM)                  # kick plinth
    for i in range(6):                                                                    # front slats
        x = -3.5 + 7.0 * i / 5
        bar4(bm, (x, -3.1, 0.35), (x, -3.1, 2.75), 1.05, 0.22, mat=BARK)
    for sx in (-1, 1):
        x = sx * 4.1
        vbar(bm, x, 2.0, 0.0, 0.6, 1.35, 1.35, c=0.28, mat=ASH)
        octbar(bm, (x, 2.0, 0.6), (x, 2.0, 7.45), 1.05, 1.05, c=0.25, mat=BARK, up=(0, 1, 0), k=0.9)
        bar4(bm, (x, 2.0, 5.6), (x - sx * 1.8, 2.0, 7.3), 0.6, 0.6, mat=TIM)
        bar4(bm, (x, 0.3, 2.9), (x, 2.0, 2.9), 0.7, 0.7, mat=TIM)  # tie the counter to the posts
    octbar(bm, (-4.1, 2.0, 7.6), (4.1, 2.0, 7.6), 1.05, 1.05, c=0.24, mat=TIM)
    for sx in (-1, 1):
        curl(bm, (sx * 4.1, 2.0, 7.6), (sx, 0, 0.35), 0.62, turns=0.82, r0=0.6, r1=0.24, n=9, sides=8, mat=TIM)
    for sx in (-1, 1):  # forward hanger arms + pods
        bar4(bm, (sx * 3.4, 2.3, 7.45), (sx * 3.4, -2.2, 7.45), 0.6, 0.6, mat=TIM)
        pod(bm, gbm, (sx * 3.4, -1.9, 7.25), r=0.9, h=1.8, chain=0.4, mat=BRZ)
    record_fixed("L2_MarketStall")   # AD pass 6: produce sits under both pods, no swing room: baked + fixed_glow
    produce(bm, -2.05, -1.4, 3.35, "ban", 3.4, 2.4)
    produce(bm, 2.05, -1.4, 3.35, "pink", 3.4, 2.4)


def notice_board(bm, gbm):
    """10 x 9 x 2 notice board on two posts on stone feet under a small coral roof of modelled scallops with cream
    curled horns; plain cream board face (SurfaceGui) both sides."""
    for sx in (-1, 1):
        x = sx * 4.1
        octbar(bm, (x, 0, 0.6), (x, 0, 6.8), 1.0, 1.0, c=0.24, mat=BARK, up=(0, 1, 0), k=0.9)
        vbar(bm, x, 0, 0.0, 0.65, 1.6, 1.6, c=0.3, mat=ASH)
    bar4(bm, (-3.6, 0.0, 4.37), (3.6, 0.0, 4.37), 0.45, 3.85, mat=BOARD)  # blank board face
    for z in (2.35, 6.4):
        octbar(bm, (-3.9, 0, z), (3.9, 0, z), 0.75, 0.65, c=0.18, mat=TIM)
    for x in (-3.75, 3.75):
        bar4(bm, (x, 0, 2.4), (x, 0, 6.35), 0.7, 0.7, mat=TIM)
    pts = shell(bm, -4.25, 4.25, 0.0, {-1: 0.62, 1: 0.62}, 7.15, 6.45, tiles=3, sag=0.3, lift=0.45, sc=0.38, mat=ROOF, p=1.3, rows=2)
    crest(bm, pts["ridge"], R=0.64, r_mid=0.42, r_tip=0.2, turns=0.82, n=7, mat=CREAM, rise=0.05, sides=6)


def sign_post(bm, gbm):
    """5 x 9 x 1.5 post on a stone foot with a curled bracket arm and a blank board hanging on two bronze chains."""
    x0 = -1.6
    octbar(bm, (x0, 0, 0.5), (x0, 0, 8.3), 1.0, 1.0, c=0.24, mat=BARK, up=(0, 1, 0), k=0.88)
    octbar(bm, (x0, 0, 0.0), (x0, 0, 0.55), 1.5, 1.5, c=0.3, mat=ASH, up=(0, 1, 0))
    lathe(bm, [(0, 8.3), (0.6, 8.3), (0.55, 8.75), (0, 9.0)], 6, (x0, 0, 0), TIM, smooth=False)
    octbar(bm, (x0, 0, 7.3), (1.5, 0, 7.3), 0.75, 0.8, c=0.18, mat=TIM)
    bar4(bm, (x0 + 0.3, 0, 5.5), (x0 + 1.9, 0, 7.15), 0.55, 0.55, mat=TIM)
    curl(bm, (1.45, 0, 7.3), (1, 0, 0.25), 0.95, turns=0.85, r0=0.52, r1=0.24, n=10, sides=8, mat=TIM)
    for x in (-0.6, 1.0):
        chain(bm, (x, 0, 6.95), (x, 0, 5.85), link=0.6)
    octbar(bm, (-1.1, 0, 4.65), (1.7, 0, 4.65), 0.55, 2.3, c=0.2, mat=TIM)
    bar4(bm, (-0.8, 0, 4.65), (1.4, 0, 4.65), 0.7, 1.7, mat=BOARD)


def crescent(bm, c, R=1.45, r=0.72, mat=MOON, axis=(1, 0, 0)):
    """Upturned cream crescent moon finial, belly on c (studs): a fat tapering arc in the plane of `axis` and Z."""
    c, ax = V(c), V(axis)
    n = 6
    pts, rad = [], []
    for i in range(n + 1):
        a = math.radians(-215 + 250 * i / n)    # from upper-left tip, under the belly, to the upper-right tip
        pts.append(c + ax * (R * math.cos(a)) + V(0, 0, R + R * math.sin(a)))
        rad.append(0.12 + (r - 0.12) * math.sin(math.pi * i / n) ** 0.8)
    return tube(bm, pts, rad, 6, mat, sx=0.75)


def rim_rail(bm, p0, p1, R, h=3.5, side=False):
    """Rim balustrade (S14 language) in the front frame over a parapet collision box (u p0..p1, wall plane y=0 to 1
    stud inside, R..R+h): plinth blocks, chunky chamfered balusters, a coping rail, end piers with a bronze cup and a
    cream crescent. p0 / p1 are the end-pier centres. The rail top sits at R + h."""
    yc, dep = -0.05, 2.3
    span = p1 - p0
    bar4(bm, (p0, yc, R + 0.45), (p1, yc, R + 0.45), dep, 0.9, mat=COPE)      # plinth
    nb = max(1, round(span / 5.5))
    for i in range(nb):     # coping blocks
        a, b = p0 + span * i / nb + 0.05, p0 + span * (i + 1) / nb - 0.05
        octbar(bm, (a, yc, h + R - 0.45), (b, yc, h + R - 0.45), dep + 0.2, 0.9, c=0.25, mat=COPE)
    m = max(1, int((span - 2.6) / 1.75))
    for i in range(m):      # chunky balusters, tapered
        u = p0 + 1.3 + (span - 2.6) * (i + 0.5) / m
        bar4(bm, (u, yc, R + 0.85), (u, yc, R + h - 0.85), 1.0, 1.0, mat=COPE, k=0.8, up=(0, 1, 0))
    for u in (p0, p1):
        vbar(bm, u, yc, R - 0.3, R + h + 0.4, 2.4, 2.35, c=0.3, mat=ASH)
        bar4(bm, (u, yc, R + h + 0.4), (u, yc, R + h + 0.85), 2.7, 2.65, mat=ASH)
        lathe(bm, [(0, 0), (0.75, 0.0), (0.95, 0.35), (0.6, 0.45), (0, 0.45)], 6, (u, yc, R + h + 0.85), BRZ, smooth=False)
        crescent(bm, (u, yc, R + h + 1.25), axis=(0, 1, 0) if side else (1, 0, 0))   # moons face the street (-Y)


def arcade(bm, Lf, R, h=8.0, n=3):
    """Tower belfry arcade over a rim screen (the whole face, wall plane y=0 to 1 inside, R..R+h): n chunky round
    arches on honey piers, cream spandrels, a stucco blind back (no see-through: the screen collides), coping on top."""
    yc, dep = -0.05, 2.4
    pw = 2.0
    piers = [-Lf / 2 + pw / 2 + (Lf - pw) * i / n for i in range(n + 1)]
    zs = R + 3.6
    octbar(bm, (-Lf / 2, yc, R + 0.3), (Lf / 2, yc, R + 0.3), dep + 0.2, 1.1, c=0.25, mat=COPE)        # plinth course
    for u in piers:
        vbar(bm, u, yc, R + 0.8, zs + 0.5, pw, dep, c=0.3, mat=ASH)
        vbar(bm, u, yc, zs + 0.5, R + h - 1.0, pw, dep - 0.3, c=0.25, mat=COPE)
    for i in range(n):
        a, b = piers[i] + pw / 2, piers[i + 1] - pw / 2
        r, cx = (b - a) / 2, (a + b) / 2
        prism_y(bm, arch_poly(a, b, R + 0.8, zs, 6), 0.35, -0.15, ST, 0.0)          # blind back, recessed both sides
        nv = 7
        for k in range(nv):   # voussoirs through the full depth
            a0, a1 = math.pi * k / nv + 0.03, math.pi * (k + 1) / nv - 0.03
            kk = 1.2 if k == nv // 2 else 1.0
            Ro = r + 1.0 * kk
            poly = [(cx + r * math.cos(a0), zs + r * math.sin(a0)), (cx + Ro * math.cos(a0), zs + Ro * math.sin(a0)),
                    (cx + Ro * math.cos(a1), zs + Ro * math.sin(a1)), (cx + r * math.cos(a1), zs + r * math.sin(a1))]
            prism_y(bm, poly[::-1], dep / 2 + yc + 0.1, yc - dep / 2 - 0.1, ASH, 0.12)
        top = R + h - 1.0
        sp = [(a - 0.02, zs)] + [(cx - r * math.cos(math.pi * j / 6), zs + r * math.sin(math.pi * j / 6)) for j in range(1, 6)] +              [(b + 0.02, zs), (b + 0.02, top), (a - 0.02, top)]
        prism_y(bm, sp[::-1], dep / 2 + yc - 0.15, yc - dep / 2 + 0.15, COPE, 0.0)    # spandrel
    nb = 4
    for i in range(nb):   # coping blocks
        a, b = -Lf / 2 + Lf * i / nb + 0.05, -Lf / 2 + Lf * (i + 1) / nb - 0.05
        octbar(bm, (a, yc, R + h - 0.5), (b, yc, R + h - 0.5), dep + 0.2, 1.0, c=0.3, mat=COPE)


def rim_rects(cfg):
    """Blender XY rects (studs) of the rim balustrades / arcade strips, allowed to rise above the terrace."""
    W, D = cfg["W"], cfg["D"]

    def to_xy(face, u, t):   # face u, t studs inward from the wall plane
        return {"F": (u, -D / 2 + t), "B": (-u, D / 2 - t), "R": (W / 2 - t, u), "L": (-W / 2 + t, -u)}[face]
    spans = [(f, p0 - 1.4, p1 + 1.4) for f, lst in cfg.get("rails", {}).items() for (p0, p1) in lst]
    if cfg.get("arcade"):
        Lf = face_len(cfg["arcade"], W, D)
        spans.append((cfg["arcade"], -Lf / 2 - 0.1, Lf / 2 + 0.1))
    out = []
    for f, a, b in spans:
        pts = [to_xy(f, u, t) for u in (a, b) for t in (-2.0, 1.3)]
        out.append((min(p[0] for p in pts), max(p[0] for p in pts), min(p[1] for p in pts), max(p[1] for p in pts)))
    return out


def check_terrace(cfg, hx0, hx1, hy0, hy1):
    """Gameplay guard: inside the collision footprint nothing may rise more than 0.15 above the walkable terrace,
    except on the rooftop hut / kiosk footprint (reported for a matching collision box) and overhead roof eaves."""
    W, D, R = cfg["W"], cfg["D"], cfg["R"]
    rects = []
    if cfg.get("hut"):  # + 0.7: panes, frames and the door (its brace bar stands 0.65 proud) on the hut walls
        rects.append((hx0 - 0.7, hx1 + 0.7, hy0 - 0.7, hy1 + 0.7))
    if cfg.get("kiosk"):
        k = cfg["kiosk"]
        x1 = W / 2 + 0.05 if k["sx"] > 0 else -W / 2 - 0.05 + k["w"]
        y1 = D / 2 + 0.05 if k["sy"] > 0 else -D / 2 - 0.05 + k["w"]
        rects.append((x1 - k["w"], x1, y1 - k["w"], y1))
    rects += rim_rects(cfg)
    bad = 0
    for ob in C.BUILT:
        for v in ob.data.vertices:
            x, y, z = v.co.x / S, v.co.y / S, v.co.z / S
            if abs(x) < W / 2 - 1e-3 and abs(y) < D / 2 - 1e-3 and R + 0.15 < z < R + 3.0:
                if not any(a - 0.05 <= x <= b + 0.05 and c - 0.05 <= y <= d + 0.05 for a, b, c, d in rects):
                    bad += 1
                    if bad <= 14:
                        print("   ", ob.name, round(x, 2), round(y, 2), round(z - R, 2))
    print("[terrace]", cfg.get("seed"), "verts rising 0.15..3 above the walkable top outside hut/kiosk:", bad)
    assert bad == 0

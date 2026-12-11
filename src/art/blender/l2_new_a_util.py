"""Agent A (pass 11a) helpers on top of common / l2_stone_util / l2_mat / l2_stone_timber / l2_blossom.
Read-only use of the shared modules: nothing here writes lantern-hooks.json. Studs in, metres out (C.STUD).
Material-index families (one mesh per asset, l2_mat splits it per MaterialVariant):"""
import os, sys, math, random, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, Matrix
import common as C
import l2_stone_util as U
import l2_mat as M
import l2_blossom as B
import l2_nature_util as N
from l2_stone_rails import crescent_outline, moon

S = C.s
(STONE, WOOD, ROPE, BRZ, POST, CREAM, HSTONE, LAV, LEAF, GRASS, PETAL, BUD, TEAL, CTEAL, CCORAL, MOSS, ASH,
 DEEP, STEM) = range(19)
ROPE_C = ("#F6DDB8", "#DDB78C", "#A88C9C")        # l2_stone_timber rope ramp (S05)
LAV_C = ("#E6C6D2", "#C3A2C0", "#8E78A8")          # lavender ashlar foot course (S17 planter / kick block feet)
FAM = {   # index -> (MaterialVariant, ramp)
    STONE: ("StoneFace", U.STUCCO), HSTONE: ("StoneFace", U.HONEY), CREAM: ("StoneFace", M.CREAM_STONE),
    LAV: ("StoneFace", LAV_C), WOOD: ("Planks", U.TIMBER), POST: ("Bark", U.TIMBER), ROPE: ("Peel", ROPE_C),
    BRZ: ("Bronze", M.BRONZE), LEAF: ("Leaf", N.PAL[N.LEAF]), DEEP: ("Leaf", N.PAL[N.DEEP]),
    STEM: ("Leaf", ("#C8E064", "#86C05C", "#3F8A66")), GRASS: ("Grass", N.PAL[N.GRASS]),
    PETAL: ("Petal", B.PETAL_RAMP), BUD: ("Peel", M.CREAM_STONE), TEAL: ("TealWood", M.NEUTRAL),
    CTEAL: ("CanvasTeal", M.NEUTRAL), CCORAL: ("CanvasCoral", M.NEUTRAL), MOSS: ("Moss", U.MOSS),
    ASH: ("Ashlar", U.HONEY),
}
HARD = (STONE, HSTONE, LAV, WOOD, POST, BRZ, ASH, TEAL)
SOFT = (ROPE, BUD, LEAF, DEEP, STEM, GRASS, CREAM)
OUT = os.path.join(C.PREVIEW_DIR, "lobby2", "new_a")
PASS = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "pass11a")


# ---------------------------------------------------------------- building
def merge_keep(bm, sub):
    """Append sub to bm keeping its material indices and layers."""
    U._tag_layer(bm)
    me = bpy.data.meshes.new("_mk")
    sub.to_mesh(me)
    sub.free()
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)


def xform(sub, loc=(0, 0, 0), yaw=0.0, pitch=0.0, roll=0.0):
    """Rotate (deg: roll about X, pitch about Y, yaw about Z) then translate (studs) every vertex of sub."""
    m = C.trs(Vector(loc) * C.STUD, (math.radians(roll), math.radians(pitch), math.radians(yaw)))
    bmesh.ops.transform(sub, matrix=m, verts=sub.verts[:])


def oct_sec(w, d, ch):
    return [(w, d - ch), (w - ch, d), (ch - w, d), (-w, d - ch), (-w, ch - d), (ch - w, -d), (w - ch, -d), (w, ch - d)]


def oct_post(bm, x, y, z0, z1, w0, w1=None, ch=0.28, mat=POST):
    w1 = w0 if w1 is None else w1
    U.loft(bm, [[(x + u, y + v, z0) for u, v in oct_sec(w0, w0, ch)], [(x + u, y + v, z1) for u, v in oct_sec(w1, w1, ch)]],
           bevel=0.1, sharp=50, mat=mat)


def rope(bm, pts, r, sides=6, mat=ROPE):
    sub = bmesh.new()
    C.sweep(sub, [Vector(p) * C.STUD for p in pts], [S(r)] * len(pts), sides=sides)
    U.merge(bm, sub, mat, True)


def coil(bm, c, R, r=0.28, turns=2, axis="z", mat=ROPE, seg=8):
    """Rope coiled `turns` times round an axis through c (a lashing / knot band): a helix tube."""
    pts = []
    n = seg * turns
    for i in range(n + 1):
        a = 2 * math.pi * i / seg
        h = (i / n - 0.5) * r * 2.4 * turns
        p = {"z": (R * math.cos(a), R * math.sin(a), h), "x": (h, R * math.cos(a), R * math.sin(a)),
             "y": (R * math.cos(a), h, R * math.sin(a))}[axis]
        pts.append(Vector(c) + Vector(p))
    rope(bm, pts, r, sides=5, mat=mat)


def rivet(bm, p, n, r=0.16, mat=BRZ):
    """Dome rivet at p (studs) facing unit vector n."""
    n = Vector(n).normalized()
    q = n.to_track_quat("Z", "Y")
    sub = bmesh.new()
    C.lathe(sub, [(0, 0), (S(r), 0), (S(r * 0.75), S(r * 0.7)), (0, S(r))], 5)
    bmesh.ops.transform(sub, matrix=C.trs(Vector(p) * C.STUD, q), verts=sub.verts[:])
    U.merge(bm, sub, mat, True)


def crescent(bm, base, scale, depth, yaw, mat=CREAM, n_out=9, n_in=4):
    """The balustrade / bridge-post cream crescent (l2_stone_rails.crescent_outline), tips up."""
    poly = crescent_outline(n_out=n_out, n_in=n_in)
    lo = min(z for _, z in poly)
    c, s_ = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    bx, by, bz = base
    rings = [[(bx + x * scale * c - y * s_, by + x * scale * s_ + y * c, bz + (z - lo) * scale) for x, z in poly]
             for y in (-depth / 2, depth / 2)]
    U.loft(bm, rings, bevel=0.0, mat=mat)


def pier(bm, cx, cy, yaw, top_h=4.5, w=1.75, rng=None, finial=True):
    """l2_stone_rails.pier without the lantern: chamfered foot, shaft, cap slab, bronze cup, smooth cream crescent
    (rails.moon) -- the same post the curved L2_Balustrade ends in."""
    rng = rng or random.Random(1)
    c, s_ = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    T = lambda x, y, z: (cx + x * c - y * s_, cy + x * s_ + y * c, z)

    def rbox(x0, x1, y0, y1, z0, z1, **kw):
        U.block(bm, [T(x0, y0, z0), T(x1, y0, z0), T(x1, y1, z0), T(x0, y1, z0)],
                [T(x0, y0, z1), T(x1, y0, z1), T(x1, y1, z1), T(x0, y1, z1)], **kw)
    k = w / 1.75
    rbox(-1.75 * k, 1.75 * k, -1.75 * k, 1.75 * k, 0, 0.9, bevel=0.35, mat=STONE, chips=1, rng=rng)
    rbox(-1.45 * k, 1.45 * k, -1.45 * k, 1.45 * k, 0.9, top_h - 0.6, bevel=0.32, mat=STONE, chips=1, rng=rng)
    rbox(-1.78 * k, 1.78 * k, -1.78 * k, 1.78 * k, top_h - 0.6, top_h, bevel=0.25, mat=STONE)
    if finial:
        U.lathe(bm, [(0, top_h - 0.05), (0.95 * k, top_h - 0.05), (1.08 * k, top_h + 0.12), (0.98 * k, top_h + 0.4),
                     (0.7 * k, top_h + 0.48), (0, top_h + 0.48)], 8, mat=BRZ, phase=math.pi / 8,
                warp=lambda p, kk, i: p + Vector((S(cx), S(cy), 0)))
        moon(bm, (cx, cy, top_h + 0.3), scale=1.32 * k, mat=CREAM, depth=1.35 * k, yaw=yaw)


def poly_cells(rng, poly, step, jit=0.42, margin=0.0):
    """Voronoi slabs filling convex poly [(x, y)] (CCW): jittered grid seeds `step` apart, cells clipped to poly."""
    xs, ys = [p[0] for p in poly], [p[1] for p in poly]
    planes = []
    for i in range(len(poly)):
        a, b = poly[i], poly[(i + 1) % len(poly)]
        n = (b[1] - a[1], -(b[0] - a[0]))
        L = math.hypot(*n)
        n = (n[0] / L, n[1] / L)
        planes.append((n, n[0] * a[0] + n[1] * a[1] - margin))
    inside = lambda p, m=0.0: all(n[0] * p[0] + n[1] * p[1] <= c - m for n, c in planes)
    seeds = []
    y = min(ys) - step
    row = 0
    while y < max(ys) + step:
        x = min(xs) - step + (step / 2 if row % 2 else 0)
        while x < max(xs) + step:
            p = (x + rng.uniform(-jit, jit) * step, y + rng.uniform(-jit, jit) * step)
            seeds.append(p)
            x += step
        y += step * 0.87
        row += 1
    keep = [p for p in seeds if inside(p, -step * 0.6)]
    cells = []
    for s_ in keep:
        cell = [(s_[0] - 99, s_[1] - 99), (s_[0] + 99, s_[1] - 99), (s_[0] + 99, s_[1] + 99), (s_[0] - 99, s_[1] + 99)]
        for o in seeds:
            dx, dy = o[0] - s_[0], o[1] - s_[1]
            if (dx == 0 and dy == 0) or dx * dx + dy * dy > (3 * step) ** 2:
                continue
            cell = U.clip(cell, (dx, dy), dx * (o[0] + s_[0]) / 2 + dy * (o[1] + s_[1]) / 2)
        for n, c in planes:
            if len(cell) >= 3:
                cell = U.clip(cell, n, c)
        clean = []
        for p in cell:
            if not clean or (p[0] - clean[-1][0]) ** 2 + (p[1] - clean[-1][1]) ** 2 > 0.04:
                clean.append(p)
        while len(clean) > 2 and (clean[0][0] - clean[-1][0]) ** 2 + (clean[0][1] - clean[-1][1]) ** 2 <= 0.04:
            clean.pop()
        if len(clean) >= 3 and abs(_area(clean)) > 2.0:
            cells.append((s_, clean))
    return cells


def _area(p):
    return 0.5 * sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p)))


def paving(bm, cells, z_top, depth=0.8, mat=STONE, moss=0.15, seed=1, rings=((0.16, -0.05), (0.38, -0.012)),
           groove=0.12):
    """U.flagstones (modelled pillowed slabs, moss in some joints, skirt + closed underside) with its top at z_top."""
    sub = bmesh.new()
    U.flagstones(sub, cells, groove=groove, rings=rings, depth=depth, mat=mat, moss_mat=MOSS, moss=moss, seed=seed,
                 facet=0.03)
    bmesh.ops.translate(sub, vec=(0, 0, S(z_top)), verts=sub.verts[:])
    merge_keep(bm, sub)


# ---------------------------------------------------------------- finishing / export
def finish(ob, z=None, seed=1, glow=None, glow_ramp=None, joints=(STONE, HSTONE, LAV, WOOD, POST), foot=None,
           soft=SOFT):
    """Paint every family present (ramp + per-family paint kwargs from z), per-block tint, worn edges, joint cavity,
    soft organic facets, the one blossom colour, foot stain, then MaterialVariant tags."""
    z = z or {}
    present = {p.material_index for p in ob.data.polygons}
    for k in sorted(present):
        mat, ramp = FAM[k]
        C.paint(ob, *ramp, faces=lambda p, k=k: p.material_index == k, **z.get(k, {}))
    U.tint(ob, 0.05, seed=seed)
    for k in present & set(HARD):
        M.wear(ob, FAM[k][1][0], faces=lambda p, k=k: p.material_index == k)
    if present & set(joints):
        M.cavity(ob, faces=lambda p: p.material_index in joints)
    if PETAL in present:
        B.paint(ob, PETAL, BUD)
    if foot:
        M.foot_stain(ob, height=foot, faces=lambda p: p.material_index in (STONE, HSTONE, LAV, ASH, POST))
    M.soften(ob, lambda p: p.material_index in soft and (p.material_index != CREAM or len(p.vertices) == 4))
    for a in ("u", "rim"):
        if a in ob.data.attributes:
            ob.data.attributes.remove(ob.data.attributes[a])
    M.assign_map(ob, {k: FAM[k][0] for k in present})
    if glow is not None:
        C.paint(glow, *(glow_ramp or M.POD_GLASS), ao=0.0, warm=0, cool=0, ground=None)
        U.drop_tags(glow)
        for a in ("u", "rim"):
            if a in glow.data.attributes:
                glow.data.attributes.remove(glow.data.attributes[a])


def run(name, build, budget, feature, pivot, sheet=((35, 20), (215, 20)), close=None, char=True):
    """M.run, then copy the sheet + beauty renders into the pass-11a folders."""
    parts = M.run(name, build, budget, feature, pivot, sheet=sheet, char=char, close=close)
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(PASS, exist_ok=True)
    srcs = [os.path.join(C.PREVIEW_DIR, name + ".png")] + \
           [os.path.join(C.PREVIEW_DIR, f"{name}_{i + 1}.png") for i in range(1, len(sheet))] + \
           [os.path.join(M.PREV2, f"{name}_beauty.png"), os.path.join(M.PREV2, f"{name}_close.png")]
    for s_ in srcs:
        if os.path.exists(s_):
            for d in (OUT, PASS):
                shutil.copy2(s_, os.path.join(d, os.path.basename(s_)))
    return parts


def only():
    return os.environ.get("L2_ONLY", "")


def want(nm):
    o = only()
    return not o or any(x and x == nm for x in o.split(","))


def check_top(ob, x0, x1, y0, y1, ztop, tol=0.15, what="walkable top"):
    """Nothing in the footprint (studs, Blender XY) may stand above ztop + tol."""
    for v in ob.data.vertices:
        x, y, zz = v.co / C.STUD
        if x0 < x < x1 and y0 < y < y1:
            assert zz <= ztop + tol, f"{ob.name}: vertex {x:.2f},{y:.2f} at {zz:.2f} above {what} {ztop}"


def fix_up(ob, levels, tol=0.15):
    """Paving fan triangles the shell-wide normal recalc turned upside down (seen from above as dark pink
    triangles): flip every triangle facing down whose centre lies within tol of a paving top level (studs)."""
    me = ob.data
    bm = bmesh.new()
    bm.from_mesh(me)
    n = 0
    for f in bm.faces:
        z = f.calc_center_median().z / C.STUD
        if len(f.verts) == 3 and f.normal.z < -0.9 and any(abs(z - L) < tol for L in levels):
            f.normal_flip()
            n += 1
    bm.to_mesh(me)
    bm.free()
    me.update()
    return n

"""Pass 11b (agent B): shared helpers for the new Kite Pier / Lantern Wharf / Promenade assets (l2_new_b_*.py).
Reuses the house kit (l2_house_util) and the stone/timber kit (l2_stone_util, l2_stone_timber) by import; edits nothing
shared. Lantern hooks of these assets go to docs/art-revamp2/lantern-hooks-new.json (never lantern-hooks.json).
Previews are copied to assets/preview/lobby2/new_b and docs/art-revamp2/shots/blender/pass11b."""
import os, sys, json, math, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, Matrix
import common as C
import l2_mat as M
import l2_house_util as U
import l2_stone_util as SU

HOOKS_NEW = os.path.join(C.ROOT, "docs", "art-revamp2", "lantern-hooks-new.json")
U.HOOKS_JSON = HOOKS_NEW        # build_house / build_prop record their hooks here, not in the shared file
SU.HOOKS_JSON = HOOKS_NEW
PREV = os.path.join(M.PREV2, "new_b")
PASS = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "pass11b")
COL = json.load(open(os.path.join(C.ROOT, "docs", "art-revamp2", "lobby2-collision.json")))["parts"]
DEV = bool(os.environ.get("L2DEV"))
S = C.STUD


def budget(b):
    return 99999 if DEV else b


def run(name, build, budget, feature, pivot, sheet=((35, 18), (215, 18)), **kw):
    """l2_mat.run + copy the sheet / beauty / close renders into new_b and pass11b."""
    M.run(name, build, budget, feature, pivot, sheet=sheet, **kw)
    os.makedirs(PREV, exist_ok=True)
    os.makedirs(PASS, exist_ok=True)
    for src in [os.path.join(C.PREVIEW_DIR, f"{name}.png"), os.path.join(C.PREVIEW_DIR, f"{name}_2.png"),
                os.path.join(M.PREV2, f"{name}_beauty.png"), os.path.join(M.PREV2, f"{name}_close.png")]:
        if os.path.exists(src):
            for d in (PREV, PASS):
                shutil.copy(src, os.path.join(d, os.path.basename(src)))


def check_clear(boxes, label, objs=None):
    """Gameplay guard: no vertex of the asset inside any box (x0, x1, y0, y1, z0, z1) in Blender studs."""
    bad = 0
    for ob in objs or C.BUILT:
        for v in ob.data.vertices:
            x, y, z = v.co.x / S, v.co.y / S, v.co.z / S
            for (x0, x1, y0, y1, z0, z1) in boxes:
                if x0 < x < x1 and y0 < y < y1 and z0 < z < z1:
                    bad += 1
                    if bad <= 8:
                        print("   clear-box hit", ob.name, round(x, 2), round(y, 2), round(z, 2))
    print(f"[clear] {label}: {bad} verts inside keep-clear boxes")
    assert bad == 0, label


def islands(bm):
    """Connected face islands of a bmesh -> list of face lists."""
    seen, out = set(), []
    for f in bm.faces:
        if f.index in seen:
            continue
        stack, isl = [f], []
        seen.add(f.index)
        while stack:
            g = stack.pop()
            isl.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h.index not in seen:
                        seen.add(h.index)
                        stack.append(h)
        out.append(isl)
    return out


def drop_islands(ob, pred):
    """Delete whole closed pieces of ob for which pred(list of vertex coords in studs) is True (keeps attributes)."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.faces.ensure_lookup_table()
    gone = []
    for isl in islands(bm):
        co = [v.co / S for f in isl for v in f.verts]
        if pred(co):
            gone += isl
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    bm.to_mesh(ob.data)
    bm.free()
    ob.data.update()
    return len(gone)


# ---------------------------------------------------------------- house-family dress (front frame: wall y=0, out -Y)
def eave_beam(bm, u0, u1, zb, proud=1.25, w=1.3, h=1.45, straps=6.5, curls=True, cr=(1.6, 1.6)):
    """Timber eave beam under the cornice from u0 to u1 (front frame), bronze straps every `straps` studs, each end
    rolled into a downward peel scroll (S18)."""
    y = -proud + w / 2
    U.octbar(bm, (u0, y, zb), (u1, y, zb), w, h, c=0.32, mat=U.TIM)
    n = max(1, round((u1 - u0) / straps))
    for i in range(n + 1):
        u = u0 + 1.0 + (u1 - u0 - 2.0) * i / n
        U.bar4(bm, (u - 0.22, y, zb), (u + 0.22, y, zb), w + 0.22, h + 0.22, mat=U.BRZ)
    if curls:
        for sx, u, R in ((-1, u0, cr[0]), (1, u1, cr[1])):
            if not R:   # no room for a scroll (a climb route below): bronze end cap instead
                U.bar4(bm, (u - sx * 0.05, y, zb), (u + sx * 0.25, y, zb), w + 0.3, h + 0.3, mat=U.BRZ)
                continue
            U.curl(bm, (u - sx * 0.1, y, zb), (sx, 0, -0.15), R, turns=0.85, r0=h * 0.5, r1=0.24, n=10, sides=8,
                   mat=U.TIM, up=(0, 0, -1))


def kite(bm, u, h=4.6, w=3.2, out=1.5, top=0.35, roll=6.0, mat=None, tail=True):
    """Diamond kite leaning on the wall (front frame): bottom tip on the ground `out` from the wall, top tip `top`
    from it. Canvas in two halves (CanvasCoral / CanvasTeal), timber spars, a cream bowed tail lying on the ground."""
    G = (bm,)
    k = (out - top) / h
    Mt = (Matrix.Translation(Vector((u, -out, 0.15)) * S) @ Matrix(((1, 0, 0, 0), (0, 1, k, 0), (0, 0, 1, 0), (0, 0, 0, 1)))
          @ Matrix.Rotation(math.radians(roll), 4, "Y"))
    a, b = (U.CORAL_C, U.CANV_T) if mat is None else mat
    with U.place(G, Mt):
        zc = h * 0.6
        U.prism_y(bm, [(0, 0), (0, h), (-w / 2, zc)], 0.16, -0.16, a, 0.06)
        U.prism_y(bm, [(0, 0), (w / 2, zc), (0, h)], 0.16, -0.16, b, 0.06)
        U.bar4(bm, (0, -0.3, 0.1), (0, -0.3, h - 0.1), 0.42, 0.3, mat=U.TIM, tint=False)
        U.bar4(bm, (-w / 2 + 0.15, -0.3, zc), (w / 2 - 0.15, -0.3, zc), 0.42, 0.3, mat=U.TIM, tint=False)
        U.bar4(bm, (-0.3, -0.45, zc), (0.3, -0.45, zc), 0.55, 0.55, mat=U.BRZ, tint=False)   # bronze spar clamp
    if tail:
        pts = [Vector((u, -out, 0.3)), Vector((u + 0.8, -out - 0.9, 0.25)), Vector((u + 0.4, -out - 2.0, 0.22)),
               Vector((u + 1.3, -out - 2.8, 0.2))]
        U.tube(bm, pts, [0.16] * 4, 4, U.CREAM, smooth=True)
        for p in pts[1:]:
            for sx in (-1, 1):
                U.prism_y(bm, [(p.x, p.z), (p.x + sx * 0.75, p.z + 0.4), (p.x + sx * 0.75, p.z - 0.4)],
                          p.y + 0.12, p.y - 0.12, U.CORAL_C if sx < 0 else U.CANV_T, 0.0)


def cloth_rack(bm, u0, u1, y=-1.6, legs=True):
    """Low timber rack (front frame) with three cloth rolls (coral, teal, coral) banded in bronze (S18)."""
    L = u1 - u0
    if legs:
        for u in (u0 + 0.45, u1 - 0.45):
            for dy in (-0.95, 0.95):
                U.bar4(bm, (u, y + dy, 0.0), (u, y + dy, 1.9), 0.6, 0.6, mat=U.TIM)
            U.bar4(bm, (u, y - 1.2, 1.2), (u, y + 1.2, 1.2), 0.55, 0.55, mat=U.TIM)
        U.bar4(bm, (u0 + 0.2, y + 0.95, 0.55), (u1 - 0.2, y + 0.95, 0.55), 0.5, 0.5, mat=U.TIM)
    rolls = [((y - 0.7, 1.85), U.CORAL_C), ((y + 0.7, 1.85), U.CANV_T), ((y, 3.05), U.CORAL_C)]
    for (yy, zz), m in rolls:
        U.octbar(bm, (u0 - 0.2, yy, zz), (u1 + 0.2, yy, zz), 1.35, 1.35, c=0.4, mat=m)
        for uu in (u0 + 0.5, u1 - 0.5):
            U.bar4(bm, (uu - 0.15, yy, zz), (uu + 0.15, yy, zz), 1.5, 1.5, mat=U.BRZ, tint=False)


def runway_parapet(bm, x, y0, y1, R, side, blocks=4.2, cornice_end=None):
    """House coping (cornice + parapet blocks) along a free edge x = const from y0 to y1 (y0 < y1), outside `side`."""
    ce = y1 if cornice_end is None else cornice_end
    a, b = ((x, y0, R), (x, ce, R)) if side > 0 else ((x, ce, R), (x, y0, R))
    U.pbar(bm, a, b, U.CORNICE, U.COPE)
    n = max(1, round((y1 - y0) / blocks))
    for i in range(n):
        p, q = y0 + (y1 - y0) * i / n + 0.08, y0 + (y1 - y0) * (i + 1) / n - 0.08
        aa, bb = ((x, p, R), (x, q, R)) if side > 0 else ((x, q, R), (x, p, R))
        U.pbar(bm, aa, bb, U.PARAPET, U.COPE)

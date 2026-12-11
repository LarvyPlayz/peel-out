"""Pass 19 (Kite Run kit B, docs/art-revamp2/kiterun-art-plan.md): shared helpers for the l2_kr_*.py trims.
Two hands, both reused unchanged by import (edits nothing shared):
  - house kit (l2_house_util: pillowed honey stones, arched windows, teal doors) for the wall stick-ons;
  - stone / timber kit (l2_stone_util + l2_new_b_timber: bevelled lofts, bronze plates, rivets) for the pier pieces.
Wall frame for every stick-on (Blender studs): wall plane y = 0, OUT = -Y, along = +X, up = +Z.
After the importer's 180-degree yaw that is Roblox local: OUT = +Z, along = +X, up = +Y."""
import os, sys, json, math, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, Matrix
import common as C
import l2_mat as M
import l2_house_util as U
import l2_stone_util as SU
import l2_new_b_timber as TB

PASS = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "pass19")
PREV = os.path.join(M.PREV2, "kr")
DEV = bool(os.environ.get("L2DEV"))
ONLY = os.environ.get("L2_ONLY", "")

# stone / timber kit indices (l2_new_b_timber) + one lavender course (StoneFace)
STONE, WOOD, ROPE, BRZ, POST, CREAM, HSTONE = TB.STONE, TB.WOOD, TB.ROPE, TB.BRZ, TB.POST, TB.CREAM, TB.HSTONE
LAV, PINK = 9, 10        # lavender foot course; pink stone (KR1 coping / pier foot: pinker than the stucco family)
MATS = {**TB.MATS, LAV: "StoneFace", PINK: "StoneFace"}
RAMP = {**TB.RAMP, LAV: ("#C8A6C6", "#A98CB8", "#7E6A9A"), PINK: ("#F4CDBF", "#E3AEA4", "#A88AAE")}


def budget(b):
    return 99999 if DEV else b


def want(name):
    return not ONLY or ONLY == name.replace("L2_", "")


def run(name, build, budget, feature, pivot, notes, sheet=((35, 16), (215, 16)), **kw):
    """l2_mat.run, then `notes` (pivot / anchors / placement, Roblox local studs) into the manifest; renders copied to
    assets/preview/lobby2/kr and shots/blender/pass19."""
    M.run(name, build, budget, feature, pivot, sheet=sheet, **kw)
    with open(C.MANIFEST) as f:
        data = json.load(f)
    data[name]["notes"] = notes
    with open(C.MANIFEST, "w") as f:
        json.dump(data, f, indent=2, sort_keys=True)
    for d in (PREV, PASS):
        os.makedirs(d, exist_ok=True)
    for src in [os.path.join(C.PREVIEW_DIR, f"{name}.png"), os.path.join(C.PREVIEW_DIR, f"{name}_2.png"),
                os.path.join(M.PREV2, f"{name}_beauty.png")]:
        if os.path.exists(src):
            for d in (PREV, PASS):
                shutil.copy(src, os.path.join(d, os.path.basename(src)))


# ---------------------------------------------------------------- house-kit finish (finish_v3 minus the foot stain)
def house_obj(name, bm, ramps, gbm=None, foot=None):
    """U.finish + U.paint_all + the v3 finish of the house kit. foot=None: no foot stain (a stacked / wall-mounted
    trim must not darken at its own bottom edge)."""
    ob = U.finish(name, bm)
    U.paint_all(ob, ramps, var=0.06, hexes={U.TEAL: M.NEUTRAL})
    M.wear(ob, U.HEX[U.ASH][0], faces=lambda p: p.material_index in (U.ASH, U.BASE))
    M.wear(ob, U.HEX[U.COPE][0], faces=lambda p: p.material_index in (U.COPE, U.PAVE))
    M.wear(ob, U.HEX[U.TIM][0], faces=lambda p: p.material_index in (U.TIM, U.BARK))
    M.cavity(ob, faces=lambda p: p.material_index in (U.ASH, U.BASE, U.COPE))
    if foot:
        M.foot_stain(ob, height=foot, amount=0.3, faces=lambda p: p.material_index in (U.ST, U.BASE, U.ASH))
    M.assign_map(ob, {k: v for k, v in U.FAM.items() if any(p.material_index == k for p in ob.data.polygons)})
    U.report(ob)
    if gbm is not None:
        U.finish_glow(name + "_Glow", gbm)
    return ob


def clamp_out(ob, proud):
    """Hard cap on how far a stick-on stands off the wall: no vertex beyond y = -proud (studs)."""
    lim = -proud * C.STUD
    n = 0
    for v in ob.data.vertices:
        if v.co.y < lim:
            v.co.y = lim
            n += 1
    ob.data.update()
    return n


# ---------------------------------------------------------------- stone / timber kit finish
def timber_obj(name, bm, z, seed=1, foot=1.6, glow=None):
    """l2_new_b_timber.finish with pinned ramps `z` {index: (z0, z1)} for every family present (+ LAV)."""
    ob = C.obj_from_bm(name, bm, [], sharp=40)
    present = {p.material_index for p in ob.data.polygons}
    assert present <= set(z), f"{name}: no ramp for {present - set(z)}"
    SU.paint_families(ob, {k: (*RAMP[k][:3], dict(z0=z[k][0], z1=z[k][1], ao=0.2)) for k in present})
    SU.tint(ob, 0.05, seed=seed)
    for k in (STONE, HSTONE, LAV, PINK, WOOD, POST, BRZ):
        M.wear(ob, RAMP[k][0], faces=lambda p, k=k: p.material_index == k)
    M.cavity(ob, faces=lambda p: p.material_index in (STONE, HSTONE, LAV, PINK))
    if foot:
        M.foot_stain(ob, height=foot, amount=0.3, faces=lambda p: p.material_index in (STONE, HSTONE, LAV, PINK))
    M.soften(ob, lambda p: p.material_index in (CREAM, ROPE))
    M.assign_map(ob, {k: MATS[k] for k in present})
    return ob


def ring(bm, c, R, r, mat, axis="x", seg=10, sides=4):
    """Torus centred at c (studs), hole along `axis`."""
    sub = bmesh.new()
    C.torus(sub, C.s(R), C.s(r), seg=seg, sides=sides)
    rot = {"y": (0, 0, 0), "x": (0, 0, math.pi / 2), "z": (math.pi / 2, 0, 0)}[axis]
    bmesh.ops.transform(sub, matrix=C.trs(Vector(c) * C.STUD, rot), verts=sub.verts[:])
    SU.merge(bm, sub, mat, True)


def lathe_y(bm, prof, seg, mat, centre, sign=-1, phase=0.0):
    """Lathe of an (r, h) profile whose axis points along sign * Y (studs), base at `centre`."""
    cx, cy, cz = centre
    warp = lambda p, k, i: Vector((p.x + C.s(cx), C.s(cy) + sign * p.z, -sign * p.y + C.s(cz)))   # a rotation (det +1)
    SU.lathe(bm, prof, seg, mat=mat, phase=phase, warp=warp)

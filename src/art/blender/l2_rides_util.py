"""Pass 14 (rides): shared helpers for the Kite Line / Peel Rail / Ribbon Post props (l2_rides_*.py).
Same timber family as set B (l2_new_b_timber indices, bar / tube / ribbon / plinth / bands, finish recipe) plus one
index, TEAL (TealWood, the set-A door / ride paint). Edits nothing shared. Renders go to shots/blender/pass14.
Axes: Blender studs (x, y, z) = Roblox (x, -z, y): Roblox +Z is Blender -Y; Roblox local = (x, z, -y)."""
import os, sys, math, json, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, Matrix
import common as C
import l2_mat as M
import l2_stone_util as SU
import l2_stone_timber as T
from l2_stone_rails import crescent_outline
from l2_new_b_timber import (STONE, WOOD, ROPE, BRZ, POST, CREAM, HSTONE, CCOR, CTEAL, MATS as B_MATS, RAMP as B_RAMP,
                             bar, tube, ribbon, plinth, bands, frame)

TEAL = 9
CORAL, TEALC = 10, 11          # pass 17: solid cloth = the cream Peel material, colour in the vertex ramp (no stripes)
MATS = {**B_MATS, TEAL: "TealWood", CORAL: "Peel", TEALC: "Peel"}
RAMP = {**B_RAMP, TEAL: M.NEUTRAL, CORAL: ("#F58A6E", "#E0605A", "#9A4468"), TEALC: ("#3FA59C", "#2E8F8A", "#25636E")}
S = C.s
PASS = os.path.join(C.ROOT, "docs", "art-revamp2", "shots", "blender", "pass15")   # pass 15: rail band / ribbons / candy rope fixes
PREV = os.path.join(M.PREV2, "rides")
DEV = bool(os.environ.get("L2DEV"))
ONLY = os.environ.get("L2_ONLY", "")


def budget(b):
    return 99999 if DEV else b


def want(name):
    return not ONLY or ONLY == name.replace("L2_", "")


def finish(ob, z, seed=1, wear=(STONE, HSTONE, WOOD, POST, BRZ, TEAL)):
    """Set B's timber finish (l2_new_b_timber.finish) with pinned ramps per family `z` {index: (z0, z1)} + TEAL."""
    fams = {k: (*RAMP[k][:3], dict(z0=z[k][0], z1=z[k][1], ao=0.2)) for k in RAMP if k in z}
    SU.paint_families(ob, fams)
    SU.tint(ob, 0.05, seed=seed)
    for k in wear:
        M.wear(ob, RAMP[k][0], faces=lambda p, k=k: p.material_index == k)
    M.cavity(ob, faces=lambda p: p.material_index in (STONE, HSTONE))
    M.foot_stain(ob, height=1.6, amount=0.3, faces=lambda p: p.material_index in (STONE, HSTONE))
    M.soften(ob, lambda p: p.material_index in (CREAM, ROPE, CCOR, CTEAL, CORAL, TEALC))
    present = {p.material_index for p in ob.data.polygons}
    assert present <= set(z), f"{ob.name}: unpainted families {present - set(z)}"
    M.assign_map(ob, {k: MATS[k] for k in present})


def run(name, build, budget, feature, pivot, sheet=((35, 14), (215, 14)), notes=None, **kw):
    """l2_mat.run, then anchors into the manifest (`notes`) and the renders copied to rides/ and pass14/."""
    M.run(name, build, budget, feature, pivot, sheet=sheet, **kw)
    if notes:
        with open(C.MANIFEST) as f:
            data = json.load(f)
        data[name]["notes"] = notes
        with open(C.MANIFEST, "w") as f:
            json.dump(data, f, indent=2, sort_keys=True)
        print(f"[anchor] {name}: {notes}")
    for d in (PREV, PASS):
        os.makedirs(d, exist_ok=True)
    for src in [os.path.join(C.PREVIEW_DIR, f"{name}.png"), os.path.join(C.PREVIEW_DIR, f"{name}_2.png"),
                os.path.join(M.PREV2, f"{name}_beauty.png"), os.path.join(M.PREV2, f"{name}_close.png")]:
        if os.path.exists(src):
            for d in (PREV, PASS):
                shutil.copy(src, os.path.join(d, os.path.basename(src)))


def obj(name, bm, z, seed, **kw):
    ob = C.obj_from_bm(name, bm, [], sharp=40)
    finish(ob, z, seed=seed, **kw)
    return ob


def check_mirror_x(ob, tol=0.03):
    """Left/right symmetry self-check: every vertex has a mirror partner across x = 0 (studs)."""
    pts = {(round(v.co.x / C.STUD / tol), round(v.co.y / C.STUD / tol), round(v.co.z / C.STUD / tol)) for v in ob.data.vertices}
    miss = [p for p in pts if not any((-p[0] + dx, p[1] + dy, p[2] + dz) in pts
                                      for dx in (-1, 0, 1) for dy in (-1, 0, 1) for dz in (-1, 0, 1))]
    print(f"[mirror-x] {ob.name}: {len(miss)} / {len(pts)} verts without a mirror partner")
    return len(miss)


# ---------------------------------------------------------------- shapes
def axis_warp(centre, axis):
    """warp for C.lathe: revolve about Z, then point Z along `axis` ('x' | 'y' | 'z') and move to centre (studs)."""
    R = {"x": Matrix.Rotation(math.pi / 2, 3, "Y"), "y": Matrix.Rotation(-math.pi / 2, 3, "X"), "z": Matrix.Identity(3)}[axis]
    off = Vector(centre) * C.STUD
    return lambda p, k, i: R @ p + off


def lathe_at(bm, prof, seg, mat, centre=(0, 0, 0), axis="z", closed=False, phase=0.0):
    SU.lathe(bm, prof, seg, mat=mat, closed=closed, phase=phase, warp=axis_warp(centre, axis))


def ring(bm, c, R, r, mat, axis="y", seg=12, sides=6):
    """Torus centred at c (studs) with its hole along `axis`."""
    sub = bmesh.new()
    C.torus(sub, S(R), S(r), seg=seg, sides=sides)
    rot = {"y": (0, 0, 0), "x": (0, 0, math.pi / 2), "z": (math.pi / 2, 0, 0)}[axis]
    bmesh.ops.transform(sub, matrix=C.trs(Vector(c) * C.STUD, rot), verts=sub.verts[:])
    SU.merge(bm, sub, mat, True)


def rope(bm, a, b, r=0.2, step=0.5, twist=30.0, lobe=0.14, mat=ROPE, sides=6, mat2=None):
    """Straight three-strand rope a -> b (studs): `sides`-gon section with three lobes, turned `twist` deg per ring, so
    the lobes spiral (reads twisted). Lobes repeat every 120 deg: lengths of 8 tile when 8 / step * twist % 120 == 0.
    mat2: paint ONE strand (the lobe at phase 0) in mat2 -- a candy twist; then it tiles only when that sum % 360 == 0."""
    a, b = Vector(a), Vector(b)
    t, u, w = frame(a, b)
    n = max(1, round((b - a).length / step))
    rings = []
    for i in range(n + 1):
        p = a.lerp(b, i / n)
        ph = math.radians(twist * i)
        rings.append([tuple(p + (u * math.cos(ph + q) + w * math.sin(ph + q)) * r * (1 + lobe * math.cos(3 * q)))
                      for q in [2 * math.pi * k / sides for k in range(sides)]])
    if mat2 is None:
        SU.loft(bm, rings, bevel=0.0, mat=mat)
        return
    sub = bmesh.new()
    SU.loft(sub, rings, bevel=0.0, mat=mat)
    L = (b - a).length
    for f in sub.faces:
        d = f.calc_center_median() / C.STUD - a
        rad = d - t * d.dot(t)
        if rad.length < r * 0.5:              # end caps stay mat
            continue
        rel = math.atan2(rad.dot(w), rad.dot(u)) - math.radians(twist) * d.dot(t) * n / L
        if math.cos(rel) > 0.5:               # within +-60 deg of the phase-0 lobe = one strand of three
            f.material_index = mat2
    SU._tag_layer(bm)                          # SU.merge without its re-stamp (keeps the per-strand materials + tag)
    me = bpy.data.meshes.new("_rope")
    sub.to_mesh(me)
    sub.free()
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)


def crescent(bm, base, scale, depth, plane="xz", mat=CREAM):
    """The kit's cream crescent, tips straight up (left/right symmetric), standing on `base`; face in `plane`."""
    poly = crescent_outline(Ri=1.2, off=(0.0, 0.95), n_out=12, n_in=6)    # wide shallow smile: a moon on its back, not a claw
    lo = min(z for _, z in poly)
    bx, by, bz = base
    if plane == "xz":
        rings = [[(bx + x * scale, by + y, bz + (z - lo) * scale) for x, z in poly] for y in (-depth / 2, depth / 2)]
    else:
        rings = [[(bx + y, by + x * scale, bz + (z - lo) * scale) for x, z in poly] for y in (depth / 2, -depth / 2)]
    SU.loft(bm, rings, bevel=0.0, mat=mat)


def rounded_sec(w, h, r, n=3):
    """Rounded-rectangle section [(x, z)] centred on 0, corner radius r, n points per corner (CCW from +x)."""
    out = []
    for cx, cz, a0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180),
                       (w / 2 - r, -h / 2 + r, 270)):
        for i in range(n):
            a = math.radians(a0 + 90 * i / (n - 1))
            out.append((cx + r * math.cos(a), cz + r * math.sin(a)))
    return out


def beam_y(bm, y0, y1, sec, zc, mat, x=0.0):
    """Straight loft along Y of an (x, z) section centred at (x, zc)."""
    SU.loft(bm, [[(x + u, y, zc + v) for u, v in sec] for y in (y0, y1)], bevel=0.0, mat=mat)

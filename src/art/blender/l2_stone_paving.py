"""Stone paving (agent B2): L2_PlazaSector_A/_B, L2_TerraceSector, L2_StairArc, L2_GateSteps, L2_SpawnPad.
Flagstones: big irregular Voronoi slabs, chamfered joints sunk 0.12, slab tint variation, moss in some joints; top flat at
Z 0 (+-0.035 facet), skirt to -0.6. Plaza: the cells are a Voronoi of a 3-fold symmetric seed set (A at 0/120/240 deg,
B at 60/180/300), so six sectors tile the r 70 disc with a jagged, seam-free joint line. Terrace: 2-fold (two copies)."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C
import l2_stone_util as U
import l2_mat as M

STONE, MOSS, GLYPH, JOINT = 0, 1, 2, 3
# v3 decision (material-pass-guide.md): the plaza keeps MODELLED slabs (unique layout, real recessed joints that light and
# shadow, pillowed lit edges) under StoneFace, joints in Moss or a darker mauve StoneFace. The flat alternative (one
# Flagstone-textured sector, L2_PAVE=flat for the comparison render) repeats its 16-stud tile 4x across a 70-stud sector
# and its joints are paint only, so at the K1 camera it reads as wallpaper.
PLAZA_R = 70.0          # lobby2-build-notes: Plaza disc r 70, top Y 0
TERRACE_R = 26.0        # lobby2-collision.json GateLobe r 26 (spawn bulge r 14: scale X/Z by 14/26)


def sector_seeds(R, span, copies, variants, dmin, seed):
    """Poisson seeds for `variants` sectors of `span` deg (sector 0 centred on -Y), replicated `copies` times by
    rotation of variants*span. Returns (per-variant seed lists in world pose, all seeds)."""
    rng = random.Random(seed)
    per, allp = [], []
    period = span * variants

    def ang(p):
        return math.degrees(math.atan2(p[1], p[0]))

    for v in range(variants):
        a0 = -90 - span / 2 + v * span

        def inside(p, a0=a0):
            r = math.hypot(*p)
            if r < 2.5 or r > R + 2.0:
                return False
            d = (ang(p) - a0) % 360
            return d < span

        def dm(p):
            r = math.hypot(*p)
            return dmin(r)

        reps = [U.rot(q, period * k) for q in allp for k in range(copies)]
        pts = []
        for _ in range(6000):
            r = R * 1.03 * math.sqrt(rng.random())
            a = math.radians(a0 + rng.random() * span)
            p = (r * math.cos(a), r * math.sin(a))
            if not inside(p):
                continue
            d = dm(p)
            cand = reps + [U.rot(q, period * k) for q in pts for k in range(copies)]
            if all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 >= d * d for q in cand):
                pts.append(p)
        per.append(pts)
        allp += pts
    allp = [U.rot(q, period * k) for q in allp for k in range(copies)]
    return per, allp


def flat_sector(name, R, span):
    """Comparison only (L2_PAVE=flat): a flat sector with the Flagstone texture, no modelled slabs."""
    def build():
        import bmesh as B
        bm = B.new()
        n = 24
        pts = [(0.0, 0.0)] + [(R * math.cos(math.radians(-90 - span / 2 + span * i / n)),
                               R * math.sin(math.radians(-90 - span / 2 + span * i / n))) for i in range(n + 1)]
        U.prism_xy(bm, pts, -0.6, 0.0, bevel=0.0, mat=STONE)
        ob = C.obj_from_bm(name, bm, [], smooth=False)
        U.paint_families(ob, {STONE: (*U.STUCCO, dict(z0=-0.36, z1=0.4, ao=0.25, ao_dist=1.0, cool=0.6))})
        U.drop_tags(ob)
        M.assign(ob, None, "Flagstone")
    return build


def paving(name, R, span, copies, variants, v, dmin, seed, budget, moss=0.28, v3=False):
    if v3 and os.environ.get("L2_PAVE") == "flat":
        return flat_sector(name, R, span)

    def build():
        per, allp = sector_seeds(R, span, copies, variants, dmin, seed)
        cells = U.voronoi(per[v], allp, R, rim_step=4.0)
        back = -v * span                                    # author every variant in the sector-0 pose
        cells = [(U.rot(s_, back), [U.rot(p, back) for p in poly]) for s_, poly in cells]
        bm = bmesh.new()
        if v3:   # deeper, wider joints; half of them mossy, the rest a darker mauve stone
            U.flagstones(bm, cells, groove=0.3, rings=((0.17, -0.13), (0.5, -0.03), (0.85, 0.0)), mat=STONE,
                         moss_mat=MOSS, moss=0.33, seed=seed + v, joint_mat=JOINT, round_c=1.1)   # C5: joints ~0.34
        else:
            U.flagstones(bm, cells, mat=STONE, moss_mat=MOSS, moss=moss, seed=seed + v)
        ob = C.obj_from_bm(name, bm, [], smooth=False)
        if v3:
            U.paint_families(ob, {STONE: ("#FBE3D2", "#EDC2B4", "#B893B4", dict(z0=-0.55, z1=0.45, ao=0.25, ao_dist=1.0, cool=0.6)),
                                  JOINT: ("#C9A2B4", "#A9849E", "#7E6488", dict(z0=-0.35, z1=0.0, ao=0.3, ao_dist=1.0)),
                                  MOSS: ("#9DB86A", "#8AA462", "#66805A", dict(z0=-0.4, z1=0.0, ao=0.2, ao_dist=1.0))})
            U.tint(ob, 0.09, seed=seed + 11 * v)
            M.wear(ob, U.STUCCO[0], width=0.9, faces=lambda p: p.material_index == STONE and p.normal.z < 0.995)
            M.assign_map(ob, {STONE: "StoneFace", JOINT: "StoneFace", MOSS: "Moss"})
        else:
            U.paint_families(ob, {STONE: (*U.STUCCO, dict(z0=-0.36, z1=0.08, ao=0.25, ao_dist=1.0, cool=0.6)),
                                  MOSS: (*U.MOSS, dict(z0=-0.5, z1=0.3, ao=0.2, ao_dist=1.0))})
            U.tint(ob, 0.05, seed=seed + 11 * v)
        zs = [vv.co.z for vv in ob.data.vertices if vv.co.z > -C.s(0.05)]
        assert max(zs) <= C.s(0.05) and min(zs) >= -C.s(0.05), "top not flat"
    return build


CREAM, RING = 4, 5


def ramp_steps(name, W, run, rise, cheek, lip, seed, budget, feature, pivot, sheet, foot_dir=-1, seg=2):
    """Art treads on a collision ramp (layout sign-off: stairs are ramps under 1-stud treads). The ramp runs from Z 0 at
    Y = foot_dir * run/2 to Z rise at -foot_dir * run/2, |X| <= W; tread k (top k) has its nose ON the ramp at Z = k
    (chamfer below it, never above), the last riser is the top terrace edge, plus a flush lip tread on the terrace.
    cheek = (x_in, x_out, (front y, front top), (back y, back top)): one cheek wall each side (two blocks, sloped top)
    under a sloped coping, ending at the foot in a curled bollard (S04_r1 stair: block newel + cream scroll)."""
    def build():
        rng = random.Random(seed)
        bm = bmesh.new()
        f = foot_dir
        y_at = lambda z: f * run / 2 - f * run * z / rise          # ramp point at height z
        B = dict(bevel=0.3, seg=seg, mat=STONE)
        g = 0.07
        for k in range(1, int(round(rise)) + 1):
            ya, yb = sorted((y_at(k), y_at(k + 1) if k < rise else y_at(k) - f * lip))
            ya, yb = (ya + (g if f > 0 else 0), yb - (g if f < 0 else 0))
            n = math.ceil(2 * W / 6.5)                         # S04 / K3: blocks ~5-6 studs long
            xs = [-W] + sorted(rng.uniform(-0.6, 0.6) * W / n + (-W + 2 * W * (i + 1) / n) for i in range(n - 1)) + [W]
            z0 = k - 0.6 if k == rise else 0.0
            for j in range(n):
                U.box(bm, xs[j] + g, xs[j + 1] - g, ya, yb, z0, k, chips=1 if rng.random() < 0.3 else 0, rng=rng, **B)
        x_in, x_out, (yf, zf), (yb_, zb) = cheek
        cx = (x_in + x_out) / 2
        ym = yf + (yb_ - yf) * rng.uniform(0.42, 0.55)
        top = lambda y: zf + (zb - zf) * (y - yf) / (yb_ - yf)
        for sg in (-1, 1):
            xa, xb = sorted((sg * x_in, sg * x_out))
            for y0, y1 in ((yf, ym), (ym, yb_)):                  # two wall blocks, sloped tops under the coping
                lo, hi = sorted((y0, y1))
                lo, hi = lo + 0.04, hi - 0.04
                U.block(bm, [(xa, lo, 0), (xb, lo, 0), (xb, hi, 0), (xa, hi, 0)],
                        [(xa, lo, top(lo) - 0.45), (xb, lo, top(lo) - 0.45), (xb, hi, top(hi) - 0.45), (xa, hi, top(hi) - 0.45)],
                        **B)
            # coping: rides the slope, overhangs the outer face only (nothing over the ramp lane)
            oa, ob_ = (0.0, 0.3) if sg > 0 else (0.3, 0.0)
            lo, hi = sorted((yf - f * 0.2, yb_ + f * 0.25))
            U.block(bm, [(xa - oa, lo, top(lo) - 0.55), (xb + ob_, lo, top(lo) - 0.55), (xb + ob_, hi, top(hi) - 0.55),
                         (xa - oa, hi, top(hi) - 0.55)],
                    [(xa - oa, lo, top(lo) + 0.15), (xb + ob_, lo, top(lo) + 0.15), (xb + ob_, hi, top(hi) + 0.15),
                     (xa - oa, hi, top(hi) + 0.15)], bevel=0.25, seg=2, mat=STONE)
            # curled end bollard at the foot: block newel + cap, cream scroll rolling out over the foot
            ny0, ny1 = sorted((yf, yf + f * 2.3))
            nh = zf + 0.9
            ia, ib = (0.0, 0.2) if sg > 0 else (0.2, 0.0)
            U.box(bm, xa - ia, xb + ib, ny0, ny1, 0, nh - 0.5, bevel=0.35, seg=2, mat=STONE, chips=1, rng=rng)
            ia, ib = (0.0, 0.38) if sg > 0 else (0.38, 0.0)
            U.box(bm, xa - ia, xb + ib, ny0 - 0.18, ny1 + 0.18, nh - 0.5, nh, bevel=0.25, seg=2, mat=STONE)
            yc = (ny0 + ny1) / 2
            U.horn(bm, (sg * (cx + 0.1), yc - f * 0.55, nh - 0.1), (0, -f * 0.3, 1), (0, f, 0), 1.2, turns=0.8,
                   r0=0.92, r1=0.22, sx=1.0, sy=1.05, sides=10, n=11, tighten=0.45, mat=CREAM, swell=0.2, lead=0.4)
        ob = C.obj_from_bm(name, bm, [], sharp=35)
        U.paint_families(ob, {STONE: (*U.STUCCO, dict(z0=-4, z1=max(zb, rise) + 6)),
                              CREAM: (*M.CREAM_STONE, dict(z0=zf - 2, z1=zf + 4, ao=0.2))})
        U.tint(ob, 0.05, seed=seed)
        M.wear(ob, U.STUCCO[0], faces=lambda p: p.material_index == STONE)
        M.cavity(ob, faces=lambda p: p.material_index == STONE)
        M.soften(ob, lambda p: p.material_index in (STONE, CREAM))        # pillowed blocks, smooth scroll
        M.assign_map(ob, {STONE: "StoneFace", CREAM: "StoneFace"})
        # tread noses never above the ramp (+0.15 allowed): sample every vertex over the ramp footprint
        tol = C.s(0.15)
        for v in ob.data.vertices:
            x, y, z = v.co / C.STUD
            if abs(x) < W - 0.01 and min(f * run / 2, -f * run / 2) <= y <= max(f * run / 2, -f * run / 2):
                assert z <= rise * (f * run / 2 - y) / (f * run) + 0.15, f"{name}: tread above the ramp at {x:.2f},{y:.2f},{z:.2f}"
    M.run(name, build, budget=budget, feature=feature, pivot=pivot, sheet=sheet)


def stair():
    """L2_StairArc on the spawn ramp (lobby2-collision.json SpawnStair: 14-wide wedge z 52..60, Y 0 -> 3 rising south;
    StairCheek x +-7..9.2, top 2.3 at z 53.6 -> 3.0 at z 60). Authored with Blender Y = -(z - 56): foot at Y +4, top
    (apron edge, Z 3) at Y -4; cheeks wrap the collision cheeks (front 53.4, top >= collision top + 0.2)."""
    ramp_steps("L2_StairArc", 7.0, 8.0, 3.0, (7.0, 9.2, (2.6, 2.55), (-4.6, 3.35)), 1.6, 4, 3000,
               feature="Rises toward -Y (Roblox +Z, the spawn apron): treads' noses on the 20.6 deg ramp, cheeks x +-7..9.2.",
               pivot="origin at the ramp footprint centre on the ground: place at lobby (0, 0, 56), yaw 0",
               sheet=((215, 20), (35, 20)), foot_dir=1)


def gate_steps():
    """L2_GateSteps on the gate ramp (GateStep: 38-wide wedge z -52..-61, Y 0 -> 4 rising north; GateApron top 4 to
    z -66). Authored with Blender Y = -(z + 56.5): foot at Y -4.5, apron edge (Z 4) at Y +4.5."""
    ramp_steps("L2_GateSteps", 19.0, 9.0, 4.0, (19.0, 21.2, (-4.9, 1.9), (5.4, 4.7)), 1.6, 41, 3000,
               feature="Rises toward +Y (Roblox -Z, the gate apron): broad treads' noses on the 24 deg ramp; cheeks "
                       "x +-19..21.2 outside the ramp.",
               pivot="origin at the ramp footprint centre on the ground: place at lobby (0, 0, -56.5), yaw 0",
               sheet=((35, 20), (215, 20)), foot_dir=-1, seg=1)


def spawn_pad():
    """Round pad 7 wide x 0.7: ring of 9 pillowed wedge blocks round an inner disc with a carved peel-curl glyph; the
    aqua ring (_Glow) sits recessed in a channel between them. Top exactly at Z 0.7."""
    NAME = "L2_SpawnPad"

    def build():
        bm = bmesh.new()
        H = 0.7
        n = 9
        prof = [(2.78, 0), (3.6, 0), (3.6, H - 0.26), (3.55, H - 0.1), (3.44, H - 0.02), (3.3, H), (3.0, H),
                (2.88, H - 0.04), (2.8, H - 0.14), (2.78, H - 0.24)]                     # pillowed wedge section
        for i in range(n):
            U.revolve_block(bm, prof, 360 * i / n + 1.6, 360 * (i + 1) / n - 1.6, n=3, mat=RING)
        U.lathe(bm, [(0, 0), (2.27, 0), (2.27, H - 0.26), (2.2, H - 0.12), (2.04, H - 0.06), (0, H - 0.04)], 18, mat=STONE)
        U.horn(bm, (-1.3, -0.9, H - 0.1), (1, -0.15, 0), (0, 1, 0), 1.25, turns=1.0, r0=0.42, r1=0.12, sx=0.22,
               sy=1.0, sides=4, n=7, mat=GLYPH)   # sx = vertical here: glyph top 0.69 < pad top 0.7
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        gb = bmesh.new()   # recessed ring: top 0.26 under the wedge top, in the channel r 2.27..2.78
        U.lathe(gb, [(2.27, 0.1), (2.78, 0.1), (2.78, H - 0.3), (2.27, H - 0.3)], 18, tag=False, closed=True)
        glow = C.obj_from_bm(NAME + "_Glow", gb, [], smooth=False)
        U.paint_families(ob, {STONE: (*U.STUCCO, dict(z0=-0.9, z1=H + 0.1, ao=0.2, ao_dist=1.0)),
                              RING: (*U.HONEY, dict(z0=-0.9, z1=H + 0.2, ao=0.2, ao_dist=1.0)),   # S04 pad: warm ring
                              GLYPH: (*M.CREAM_STONE, dict(ao=0.0))})
        U.tint(ob, 0.06, seed=9)
        M.wear(ob, U.STUCCO[0], width=0.5, faces=lambda p: p.material_index == STONE)
        M.wear(ob, U.HONEY[0], width=0.5, faces=lambda p: p.material_index == RING)
        M.cavity(ob, faces=lambda p: p.material_index in (STONE, RING))
        M.soften(ob, lambda p: p.material_index in (STONE, RING, GLYPH))
        M.assign_map(ob, {STONE: "StoneFace", RING: "StoneFace", GLYPH: "StoneFace"})
        C.paint(glow, "#9FF6EA", "#7FF0E0", "#2FB7C4", z0=0.1, z1=H - 0.3, ao=0.0, warm=0, cool=0)
        U.drop_tags(glow)
    M.run(NAME, build, budget=1100, feature="Peel-curl glyph opens toward +X.",
          pivot="origin at bottom centre; top at +0.7 (= collision top 3.4 -> pivot Y 2.7)",
          sheet=((35, 40), (215, 40)))


if __name__ == "__main__":
    only = os.environ.get("L2_ONLY", "")
    plaza_d = lambda r: 8.6 if r > 12 else 6.0
    for v, nm in enumerate(("L2_PlazaSector_A", "L2_PlazaSector_B")):
        if not only or only in nm:     # A = material pilot; B follows the same recipe (same seeds: the joint line is shared)
            M.run(nm, paving(nm, PLAZA_R, 60.0, 3, 2, v, plaza_d, 21, 3000, v3=True), budget=3000,
                  feature="Sector bisector points -Y; A goes at yaw 0/120/240, B at 60/180/300.",
                  pivot="origin at the disc centre, top surface at Z 0, skirt to -0.6",
                  sheet=((35, 45), (215, 30)), close=((35, 32), (-13, 13, -70, -46, -0.6, 0.3)))
    if not only or "Terrace" in only:
        nm = "L2_TerraceSector"
        M.run(nm, paving(nm, TERRACE_R, 180.0, 2, 1, 0, lambda r: 7.4 if r > 8 else 5.5, 33, 3000, v3=True), budget=3000,
              feature="Half-disc on the -Y side; place two copies at yaw 0 and 180.",
              pivot="origin at the lobe centre, top surface at Z 0, skirt to -0.6", sheet=((35, 45), (215, 30)),
              close=((35, 32), (-10, 10, -26, -12, -0.6, 0.3)))
    if not only or "StairArc" in only:
        stair()
    if not only or "GateSteps" in only:
        gate_steps()
    if not only or "Pad" in only:
        spawn_pad()

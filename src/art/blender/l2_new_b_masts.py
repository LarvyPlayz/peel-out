"""Landmark masts (slots Landmark_KiteMast x2, Landmark_LanternMast, Landmark_SkyMast; collide=false, "never touched";
layout.md: art keeps them visibly thin / out of reach). Three different silhouettes for 200-stud reading:
  L2_KiteMast / L2_KiteMast_28   tapering Bark mast with bronze bands, a curled yard arm and a cream peel finial;
      + L2_KiteMast_Sway / _28_Sway: big striped windsock on a swivel at the top and two kites on rope lines (S18).
  L2_LanternMast                 square timber mast with three tiers of curled arms (turned 90 deg per tier), each arm
      carrying a bronze-capped lantern pod (glass = __Glow); hook positions -> docs/art-revamp2/lantern-hooks-new.json.
  L2_SkyMast (+ L2_SkyMast_Sway) short mast on the sky islet crowned by a big open cream peel scroll (four petals rolled
      outward), with three long coral / teal pennants streaming from it as the Sway part.
Heights from lobby2-collision.json: KiteMast cylinders 34 (y 2..36, top block 35.5..38.1) and 28 (y 2..30); LanternMast
30 (wharf y 6..36); SkyMast 16 (islet top y 46..62). Pivot: mast axis at the collision bottom (ground). A _Sway asset
shares its mast's pivot (place both at the same CFrame); hinge points are listed in each manifest feature line.
L2_ONLY=Kite|Kite28|Lantern|Sky builds one."""
import os, sys, math, json, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, Matrix
import common as C
import l2_mat as M
import l2_stone_util as SU
import l2_stone_timber as T
import l2_new_b_util as NB

from l2_new_b_timber import *


# ---------------------------------------------------------------- kite mast
def kite_mast(H, name):
    rng = random.Random(int(H))
    wb, wt = 0.86, 0.55                       # mast half-width: base -> top (collision 1.6 across)
    arm_z = H - 6.0

    def build_main():
        bm = bmesh.new()
        plinth(bm, rng)
        T.oct_post(bm, 0, 0, 1.1, H, wb, wt, ch=0.24, mat=POST)
        bands(bm, H, [1.3, H * 0.33, H * 0.62, arm_z - 0.9, H - 1.2], wb, wt)
        # yard arm across +-X with curled ends, knee braces, bronze strap; the kite lines tie to its +X end cleat
        bar(bm, (-4.2, 0, arm_z), (4.2, 0, arm_z), 0.75, 0.85, mat=WOOD)
        for sx in (-1, 1):
            SU.horn(bm, (sx * 4.1, 0, arm_z), (sx, 0, 0.05), (0, 0, 1), 0.75, turns=0.85, r0=0.48, r1=0.2, sides=8, n=10,
                    mat=WOOD)
            bar(bm, (sx * 0.5, 0, arm_z - 2.6), (sx * 2.6, 0, arm_z - 0.35), 0.45, mat=WOOD, bevel=0.06)
        SU.box(bm, -0.75, 0.75, -0.72, 0.72, arm_z - 0.55, arm_z + 0.55, bevel=0.08, mat=BRZ)
        for x in (2.9, 3.4):                                       # cleat pegs
            bar(bm, (x, 0, arm_z - 0.4), (x, 0, arm_z - 1.1), 0.28, mat=BRZ, bevel=0.0)
        # top: bronze swivel collar (the windsock turns on it), cap and a cream peel finial rolling over
        SU.lathe(bm, [(0, H - 0.1), (0.75, H - 0.1), (0.8, H + 0.35), (0.5, H + 0.6), (0, H + 0.62)], 8, mat=BRZ,
                 phase=math.pi / 8)
        SU.horn(bm, (0, 0, H + 0.45), (0, 0, 1), (-1, 0, 0), 1.45, turns=0.88, r0=0.66, r1=0.2, sides=8, n=12, mat=CREAM,
                swell=0.2)
        ob = C.obj_from_bm(name, bm, [], sharp=40)
        finish(ob, H, seed=int(H))

    def build_sway():
        bm = bmesh.new()
        # windsock on a swivel bracket below the cap: arm out along +X then the sock flying toward +X, drooping
        zs = H - 1.6
        bar(bm, (0.5, 0, zs), (2.2, 0, zs), 0.42, mat=BRZ, bevel=0.0)
        SU.lathe(bm, [(1.35, -0.25), (1.45, 0.0), (1.35, 0.25), (1.1, 0.25), (1.0, 0.0), (1.1, -0.25)], 10, mat=BRZ,
                 closed=True, warp=lambda p, k, i: Matrix.Rotation(math.pi / 2, 3, "Y") @ p + Vector((S(2.5), 0, S(zs))))
        L = 8.0
        pts = [(2.5 + L * i / 8, 0, zs - 0.06 * (L * i / 8) ** 1.45) for i in range(9)]
        tube(bm, pts, [1.28, 1.22, 1.12, 1.0, 0.88, 0.76, 0.64, 0.52, 0.4], CCOR, sides=10)
        # two kites on rope lines from the yard-arm cleats, flying out toward +X / -Y and up
        for (cx, cy, cz, seed, mats), cleat in (((9.5, -5.5, H + 2.5, 1, (CCOR, CTEAL)), 2.9),
                                              ((12.5, 3.5, H - 3.0, 2, (CTEAL, CCOR)), 3.4)):
            brid = kite(bm, (cx, cy, cz), Vector((cx, cy, 0)).normalized(), h=4.4, w=3.4, tail_len=4.5, seed=seed, mats=mats)
            a = Vector((cleat, 0, arm_z - 1.1))
            mid = (a + brid) / 2 - Vector((0, 0, 0.7))
            tube(bm, [a, a.lerp(mid, 0.5), mid, mid.lerp(brid, 0.5), brid], [0.16] * 5, ROPE, sides=4)
        ob = C.obj_from_bm(name + "_Sway", bm, [], sharp=40)
        finish(ob, H, seed=int(H) + 1)
    return build_main, build_sway


# ---------------------------------------------------------------- lantern mast
def lantern_mast():
    H = 30.0
    name = "L2_LanternMast"
    rng = random.Random(30)
    tiers = [(H - 3.2, 4.6, 0.0, 1.15), (H - 10.0, 3.9, 90.0, 1.0), (H - 16.4, 3.3, 0.0, 0.9)]   # z, reach, yaw, pod r
    hooks = []

    def build():
        bm, gb = bmesh.new(), bmesh.new()
        plinth(bm, rng, w=4.2, h=1.6)
        w0, w1 = 0.92, 0.7
        T.oct_post(bm, 0, 0, 1.4, H, w0, w1, ch=0.3, mat=POST)
        bands(bm, H, [1.6, 8.0], w0, w1)
        for z, reach, yaw, pr in tiers:
            c, s_ = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
            d = Vector((c, s_, 0))
            for sx in (-1, 1):
                e = d * sx
                bar(bm, e * 0.4 + Vector((0, 0, z)), e * reach + Vector((0, 0, z)), 0.8, 0.9, mat=WOOD, bevel=0.0)
                SU.horn(bm, tuple(e * (reach - 0.1) + Vector((0, 0, z))), tuple(e + Vector((0, 0, 0.2))), (0, 0, 1), 0.85,
                        turns=0.85, r0=0.52, r1=0.2, sides=6, n=8, mat=WOOD)
                bar(bm, e * 0.6 + Vector((0, 0, z - 2.4)), e * (reach * 0.55) + Vector((0, 0, z - 0.4)), 0.5, mat=WOOD,
                    bevel=0.0)
                top = e * (reach - 1.15) + Vector((0, 0, z - 0.45))
                bar(bm, top + Vector((0, 0, 0.5)), top - Vector((0, 0, 0.25)), 0.3, mat=BRZ, bevel=0.0)       # hanger
                lantern(bm, gb, tuple(top), r=pr, h=pr * 2.0)
                hooks.append((f"tier{len(hooks) // 2 + 1}_{'+' if sx > 0 else '-'}{'x' if yaw == 0 else 'y'}", tuple(top), 0.8))
            SU.box(bm, -w1 - 0.3, w1 + 0.3, -w1 - 0.3, w1 + 0.3, z - 0.6, z + 0.6, bevel=0.08, mat=BRZ)
        # cap: bronze collar, timber cap block and a cream peel finial
        SU.box(bm, -1.1, 1.1, -1.1, 1.1, H - 0.1, H + 0.6, bevel=0.2, mat=WOOD)
        SU.lathe(bm, [(0, H + 0.55), (0.8, H + 0.55), (0.85, H + 0.9), (0.5, H + 1.1), (0, H + 1.12)], 8, mat=BRZ,
                 phase=math.pi / 8)
        SU.horn(bm, (0, 0, H + 0.95), (0, 0, 1), (0, -1, 0), 1.3, turns=0.88, r0=0.62, r1=0.2, sides=6, n=10, mat=CREAM,
                swell=0.2)
        ob = C.obj_from_bm(name, bm, [], sharp=40)
        glow = C.obj_from_bm(name + "_Glow", gb, [], sharp=50)
        finish(ob, H, seed=31, glow=glow)
        # hook = the lantern's hang point (Roblox local studs x, up, z): the pods are baked (glass __Glow); these are
        # for the lights / a swap to swinging L2_HangingPod
        data = json.load(open(NB.HOOKS_NEW)) if os.path.exists(NB.HOOKS_NEW) else {}
        data[name] = [{"name": n, "pos": [round(p[0], 3), round(p[2], 3), round(-p[1], 3)], "scale": sc, "baked": True}
                      for n, p, sc in hooks]
        json.dump(data, open(NB.HOOKS_NEW, "w"), indent=2)
    return build


# ---------------------------------------------------------------- sky mast
def sky_mast():
    H = 16.0
    name = "L2_SkyMast"
    rng = random.Random(16)

    def build_main():
        bm = bmesh.new()
        plinth(bm, rng, w=3.4, h=1.2)
        T.oct_post(bm, 0, 0, 1.0, H, 0.84, 0.66, ch=0.24, mat=POST)
        bands(bm, H, [1.2, 6.5, H - 1.4], 0.84, 0.66)
        SU.lathe(bm, [(0, H - 0.2), (0.95, H - 0.2), (1.25, H + 0.3), (1.0, H + 0.7), (0, H + 0.75)], 8, mat=BRZ,
                 phase=math.pi / 8)
        # the open peel scroll: four thick cream petals rising from the cup and rolling outward + down (a small
        # Great Peel), each a crescent belly ending in a tight curl; a fat cream bulb in the middle
        for k in range(4):
            a = math.radians(45 + 90 * k)
            d = Vector((math.cos(a), math.sin(a), 0))
            SU.horn(bm, (0.35 * d.x, 0.35 * d.y, H + 0.55), tuple(Vector((0, 0, 1)) + d * 0.35), tuple(d), 2.3,
                    turns=0.95, r0=0.62, r1=0.2, sx=1.0, sy=1.55, sides=8, n=13, mat=CREAM, swell=0.35, tighten=0.6, lead=0.9)
        SU.lathe(bm, [(0, H + 0.6), (0.7, H + 0.9), (0.8, H + 1.6), (0.45, H + 2.3), (0, H + 2.5)], 8, mat=CREAM)
        ob = C.obj_from_bm(name, bm, [], sharp=40)
        finish(ob, H, seed=17)

    def build_sway():
        bm = bmesh.new()
        # three long pennants tied under the scroll, streaming toward +X and fanning, each a tapering wavy ribbon
        for k, (ang, L, m) in enumerate(((-28, 11.0, CCOR), (0, 13.0, CTEAL), (28, 10.0, CCOR))):
            a = math.radians(ang)
            d = Vector((math.cos(a), math.sin(a), 0))
            base = Vector((0, 0, H + 0.1)) + d * 0.9
            pts = [base + d * (L * i / 10) + Vector((0, 0, -0.9 * (L * i / 10) / L * 2.2 + 0.6 * math.sin(i * 0.9 + k)))
                   for i in range(11)]
            ribbon(bm, pts, [1.5 - 1.15 * i / 10 for i in range(11)], 0.16, m,
                   up=(0, 0, 1))
            SU.box(bm, base.x - 0.3, base.x + 0.3, base.y - 0.3, base.y + 0.3, base.z - 0.45, base.z + 0.45, bevel=0.05, mat=BRZ)
        ob = C.obj_from_bm(name + "_Sway", bm, [], sharp=40)
        finish(ob, H, seed=18)
    return build_main, build_sway


ONLY = os.environ.get("L2_ONLY", "")
PIV = "mast axis at the collision bottom (ground: Kite Pier y 2 / wharf y 6 / sky islet y 46)"
if ONLY in ("", "Kite", "Kite28"):
    for H, nm, key in ((34.0, "L2_KiteMast", "Kite"), (28.0, "L2_KiteMast_28", "Kite28")):
        if ONLY and ONLY != key:
            continue
        bm_, bs_ = kite_mast(H, nm)
        NB.run(nm, bm_, budget=NB.budget(1300), feature=f"{H:g}-stud tapering mast, yard arm along X, peel finial on top. "
               f"Swing parts in {nm}_Sway.", pivot=PIV, sheet=((35, 12), (215, 12)))
        NB.run(nm + "_Sway", bs_, budget=NB.budget(1200),
               feature=f"Windsock hinge: (2.5, {H - 1.6:g}, 0) Roblox local studs (swivels about the mast axis, Y); kites "
                       f"sway about the yard-arm cleats ((2.9 / 3.4, {H - 7.1:g}, 0)). Same pivot as {nm}.",
               pivot=PIV + f"; place at the {nm} CFrame", sheet=((35, 12), (215, 12)))
if ONLY in ("", "Lantern"):
    NB.run("L2_LanternMast", lantern_mast(), budget=NB.budget(2500),
           feature="Three tiers of curled arms (X, Y, X) with six baked lanterns (glass __Glow); hooks in "
                   "lantern-hooks-new.json.", pivot=PIV, sheet=((35, 12), (215, 12)))
if ONLY in ("", "Sky"):
    sm, ss = sky_mast()
    NB.run("L2_SkyMast", sm, budget=NB.budget(1500), feature="16-stud mast crowned by an open four-petal cream peel scroll.",
           pivot=PIV, sheet=((35, 12), (215, 12)))
    NB.run("L2_SkyMast_Sway", ss, budget=NB.budget(1000),
           feature="Three pennants streaming toward +X from (0, 16.1, 0) Roblox local: sway about that point. Same pivot "
                   "as L2_SkyMast.", pivot=PIV + "; place at the L2_SkyMast CFrame", sheet=((35, 12), (215, 12)))

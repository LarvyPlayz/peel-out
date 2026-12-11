"""Meld kit, stone pieces (S15 rows 1-3, assets.md §E): FootSkirt_A (straight) / _B (inside corner), ChannelKerb
(straight strip) / _Curve / _End, PavingEdge, RubbleCluster, TrimCourse. Material system v3 (l2_mat): modelled stone
__StoneFace, grass tufts __Grass. Flush rules in l2_meld_util (bottom Z 0.02, back Y -0.02; wall on +Y, front -Y).
Run one: L2_ONLY=FootSkirt_A blender ... -P l2_meld_stone.py"""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector, Matrix
import common as C
import l2_stone_util as SU
import l2_skyprops_util as U
import l2_meld_util as MU
import l2_mat as M

STONE, GRASS, STAIN = 0, 1, 2
MATS = {STONE: "StoneFace", GRASS: "Grass", STAIN: "StoneFace"}
SHEET = ((35, 22), (215, 22))


def finish(ob, stone=MU.STUCCO, z=(-2.0, 5.0), stain=None, seed=1):
    U.finish(ob, {STONE: (*stone, dict(z0=z[0], z1=z[1], ao=0.35)), GRASS: (*MU.MOSS, dict(ao=0.25)),
                  STAIN: (*MU.STAIN, dict(ao=0.3))}, MATS,
             wear=[(stone[0], lambda p: p.material_index == STONE)], stain=stain,
             soften=lambda p: p.material_index == GRASS)
    SU.tint(ob, 0.05, seed=seed)


# ---------------------------------------------------------------- foot skirts
def skirt_run(bm, L, rng, x_start=0.0, tufts=2, first_gap=0.0):
    """One wall-foot run from x_start to x_start+L: mauve stain fillet along the joint, half-buried stones, tufts."""
    x0, x1 = x_start, x_start + L
    sec = [(MU.Y0, MU.Z0), (MU.Y0, 1.15), (-0.32, 0.8), (-1.0, 0.3), (-1.75, MU.Z0)]   # (y, z) fillet section
    SU.loft(bm, [[(x0, y, z) for y, z in sec], [(x1, y, z) for y, z in sec]], bevel=0, mat=STAIN, tag=False)
    x = x0 + first_gap
    while x < x1 - 1.2:
        w = min(rng.uniform(2.0, 2.9), x1 - x)
        MU.stone(bm, x + 0.05, x + w - 0.05, -rng.uniform(1.2, 1.5), rng.uniform(1.5, 1.98), c=0.32, mat=STONE,
                 lean=rng.uniform(-0.06, 0.06))
        x += w + rng.uniform(0.04, 0.16)
    for k in range(tufts):
        MU.tuft(bm, x0 + L * (k + 0.5) / tufts + rng.uniform(-0.6, 0.6), -rng.uniform(1.3, 1.45), GRASS, n=3, h=0.9,
                seed=rng.randint(0, 99))


def foot_skirt_a():
    NAME = "L2_FootSkirt_A"

    def build():
        rng = random.Random(11)
        bm = bmesh.new()
        skirt_run(bm, 12.0, rng, x_start=-6.0, tufts=2)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        MU.check_flush(ob, bottom=True, back=True)
        finish(ob, z=(-4.0, 9.0), stain=(1.3, 0.55), seed=11)
    M.run(NAME, build, 250, feature="Flat back against the wall (+Y), flat bottom on the paving; stones face -Y.",
          pivot="bottom of the back plane, centred on X (wall face at Y 0, floor at Z 0; mesh 0.02 off both)",
          sheet=SHEET)


def foot_skirt_b():
    NAME = "L2_FootSkirt_B"

    def build():
        rng = random.Random(12)
        arm = bmesh.new()
        skirt_run(arm, 6.0, rng, x_start=0.0, tufts=0, first_gap=1.6)   # the corner stone covers x 0..1.6
        mirror = arm.copy()
        bmesh.ops.transform(mirror, verts=mirror.verts[:], matrix=Matrix(((0, -1, 0, 0), (-1, 0, 0, 0), (0, 0, 1, 0),
                                                                           (0, 0, 0, 1))))   # (x, y) -> (-y, -x)
        bmesh.ops.reverse_faces(mirror, faces=mirror.faces[:])
        U.append(arm, mirror)
        mirror.free()
        # corner stone bridging both arms (square back corner, chamfered front)
        MU.block8(arm, 0.75, -0.75, 1.9, 1.9, 1.95, c=0.34, mat=STONE)
        MU.tuft(arm, 2.0, -2.0, GRASS, n=2, seed=7)
        ob = C.obj_from_bm(NAME, arm, [], sharp=35)
        # the corner stone pokes 0.97 behind the planes: clip it to the two walls
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        for v in bm.verts:
            v.co.y = min(v.co.y, C.s(MU.Y0))
            v.co.x = max(v.co.x, -C.s(MU.Y0))
        bm.to_mesh(ob.data)
        bm.free()
        MU.check_flush(ob, bottom=True, back=True)
        finish(ob, z=(-4.0, 9.0), stain=(1.3, 0.55), seed=12)
    M.run(NAME, build, 250, feature="Inside corner: walls on +Y (plane Y 0) and -X (plane X 0); arms run +X and -Y.",
          pivot="the inside corner at floor level (walls at Y 0 and X 0, floor at Z 0; mesh 0.02 off all three)",
          sheet=SHEET)


# ---------------------------------------------------------------- channel kerbs (skywater channel 2.4 wide)
KERB = [(-1.2, MU.Z0), (0.0, MU.Z0), (0.0, 0.72), (-0.22, 1.0), (-0.98, 1.0), (-1.2, 0.78)]   # (y, z): channel side +Y


def channel_kerb():
    NAME = "L2_ChannelKerb"

    def build():
        bm = bmesh.new()
        for x0, x1 in ((-4.0, -0.06), (0.06, 4.0)):
            SU.loft(bm, [[(x0, y, z) for y, z in KERB], [(x1, y, z) for y, z in KERB]], bevel=0.1, sharp=40, mat=STONE)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        MU.check_flush(ob, bottom=True)
        finish(ob, z=(-2.5, 4.0), stain=0.6, seed=21)
    M.run(NAME, build, 150, feature="Channel side = +Y face (rounded top edge leans to -Y); use one each side, the "
          "other turned 180 deg, inner faces 2.4 apart.",
          pivot="bottom of the channel-side face, centred on X (channel edge at Y 0, floor Z 0)", sheet=SHEET)


RC = 4.0   # channel centreline radius of the bend


def channel_kerb_curve():
    NAME = "L2_ChannelKerb_Curve"

    def build():
        bm = bmesh.new()
        inner = [(RC - 1.2 + y, z) for y, z in KERB]          # channel side faces +r (outward)
        outer = [(RC + 1.2 - y, z) for y, z in KERB]          # channel side faces -r
        for prof in (inner, outer):
            for a0, a1 in ((0, 44.6), (45.4, 90)):
                SU.revolve_block(bm, prof, a0, a1, n=2, mat=STONE)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        MU.check_flush(ob, bottom=True)
        finish(ob, z=(-2.5, 4.0), stain=0.6, seed=22)
    M.run(NAME, build, 150, feature="90 deg bend of a 2.4-wide channel: both kerbs; channel centreline radius 4, "
          "enters along +X axis end, leaves along +Y axis end.",
          pivot="centre of curvature at floor level (kerb arcs span 0..90 deg)", sheet=SHEET)


def channel_kerb_end():
    NAME = "L2_ChannelKerb_End"

    def build():
        bm = bmesh.new()
        prof = [(1.2 - y, z) for y, z in KERB]     # U round the channel end, channel side faces the centre
        for a0, a1 in ((180, 239.6), (240.4, 299.6), (300.4, 360)):
            SU.revolve_block(bm, prof, a0, a1, n=2, mat=STONE)
        for sx in (-1, 1):   # short straight stubs so the U meets straight kerbs flush
            sec = [(sx * (1.2 - y), z) for y, z in KERB]
            SU.loft(bm, [[(x, 0.06, z) for x, z in sec], [(x, 1.0, z) for x, z in sec]], bevel=0, mat=STONE)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        MU.check_flush(ob, bottom=True)
        finish(ob, z=(-2.5, 4.0), stain=0.6, seed=23)
    M.run(NAME, build, 150, feature="Closes a 2.4-wide channel at -Y; the channel continues toward +Y; stubs end at "
          "Y +1 to meet straight kerbs.", pivot="centre of the channel end (round centre) at floor level", sheet=SHEET)


# ---------------------------------------------------------------- paving edge, rubble, trim course
def paving_edge():
    NAME = "L2_PavingEdge"
    # broken slabs: big ones at the back (paving side, Y 0), small chips scattering toward the grass (-Y)
    SLABS = [[(-5.0, -0.05), (-2.3, -0.05), (-2.0, -1.2), (-3.0, -1.9), (-4.7, -1.4)],
             [(-2.0, -0.05), (0.6, -0.05), (0.9, -0.9), (-0.2, -1.6), (-1.6, -1.3)],
             [(0.9, -0.05), (3.4, -0.05), (3.0, -1.5), (1.5, -1.7), (1.1, -1.0)],
             [(3.7, -0.05), (5.0, -0.05), (5.0, -1.0), (4.0, -1.3)],
             [(-1.3, -1.8), (0.0, -1.9), (0.1, -2.7), (-1.0, -2.9)],
             [(2.0, -2.1), (2.9, -2.0), (3.0, -2.8), (2.2, -2.95)]]

    def build():
        rng = random.Random(31)
        bm = bmesh.new()
        for i, poly in enumerate(SLABS):
            h = (0.55 if i < 4 else 0.4) + rng.uniform(-0.05, 0.05)
            cx = sum(p[0] for p in poly) / len(poly)
            cy = sum(p[1] for p in poly) / len(poly)
            ins = lambda k: [(cx + (x - cx) * k, cy + (y - cy) * k) for x, y in poly]
            tilt = rng.uniform(-0.05, 0.05)
            SU.loft(bm, [[(x, y, MU.Z0) for x, y in poly], [(x, y, h - 0.15 + tilt * (x - cx)) for x, y in poly],
                         [(x, y, h + tilt * (x - cx)) for x, y in ins(0.86)]], bevel=0, mat=STONE)
        MU.tuft(bm, -1.6, -2.2, GRASS, h=0.55, seed=3)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        MU.check_flush(ob, bottom=True)
        finish(ob, z=(-1.0, 1.2), seed=31)
    M.run(NAME, build, 200, feature="Back edge (Y 0) butts the paving; slabs break up toward the grass at -Y.",
          pivot="bottom of the back edge, centred on X (floor Z 0)", sheet=SHEET)


def rubble_cluster():
    NAME = "L2_RubbleCluster"

    def build():
        bm = bmesh.new()
        MU.block8(bm, -0.6, 0.3, 2.1, 1.9, 1.95, c=0.36, mat=STONE, yaw=12, top_k=0.74)
        MU.block8(bm, 1.05, -0.45, 1.4, 1.3, 1.2, c=0.3, mat=STONE, yaw=-20)
        MU.block8(bm, 0.25, -1.2, 0.9, 0.85, 0.7, c=0.22, mat=STONE, yaw=35)
        MU.tuft(bm, -1.55, -0.6, GRASS, n=4, h=1.0, seed=5)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        MU.check_flush(ob, bottom=True)
        finish(ob, z=(-2.0, 5.0), stain=0.8, seed=41)
    M.run(NAME, build, 200, feature="Biggest stone at the back-left; small one leads toward -Y.",
          pivot="bottom centre (floor Z 0)", sheet=SHEET)


def trim_course():
    NAME = "L2_TrimCourse"
    sec = [(MU.Y0, MU.Z0), (MU.Y0, 1.0), (-0.42, 1.0), (-0.6, 0.8), (-0.6, MU.Z0)]   # (y, z) flat back + bottom

    def build():
        bm = bmesh.new()
        for x0, x1 in ((-6.0, -2.06), (-1.94, 1.94), (2.06, 6.0)):
            end = lambda x, k: [(x, y if y == MU.Y0 else MU.Y0 + (y - MU.Y0) * k, z) for y, z in sec]
            SU.loft(bm, [end(x0, 0.7), end(x0 + 0.14, 1.0), end(x1 - 0.14, 1.0), end(x1, 0.7)], bevel=0, mat=STONE)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        MU.check_flush(ob, bottom=True, back=True)
        finish(ob, stone=MU.HONEY, z=(-0.6, 1.4), seed=51)
    M.run(NAME, build, 120, feature="Flat back on the wall (+Y); chamfered top front edge; three blocks.",
          pivot="bottom of the back plane, centred on X (wall Y 0, floor or ledge Z 0)", sheet=SHEET)


ALL = (("FootSkirt_A", foot_skirt_a), ("FootSkirt_B", foot_skirt_b), ("ChannelKerb", channel_kerb),
       ("ChannelKerb_Curve", channel_kerb_curve), ("ChannelKerb_End", channel_kerb_end), ("PavingEdge", paving_edge),
       ("RubbleCluster", rubble_cluster), ("TrimCourse", trim_course))
if __name__ == "__main__":
    only = os.environ.get("L2_ONLY", "")
    for nm, fn in ALL:
        if not only or only == nm:
            fn()

"""Sky scenery (K1 sky, S07 row 5 middle/right):
L2_HighIslet: scenery-only floating islet with a crescent-horned stone arch and a hanging lantern-pod
  (L2_HighIslet_Glow), blossoms and vines. ~16 x 22 x 16, pivot at the grass-top centre (Z 0), arch opening faces -Y.
L2_RopeBridgeFar: sagging plank rope bridge 40 long (anchors at X +-20, deck ends at Z 0 = islet grass top),
  pivot = midpoint between the anchors at deck height.
L2_FallSheet: waterfall ribbon 3 wide x 44 tall, curved section with 3 lighter raised vertical ribs (foam #F2FFFA),
  lip curling over at the top, bell-flared foot; one L2_FallSheet__Water part painted #BFFAF0 -> #7FF0E0 -> #2FB7C4. Pivot top centre, falls toward -Z, faces -Y.
Run: blender -b --factory-startup --python-exit-code 1 -P l2_nature_sky.py [-- L2_HighIslet]"""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C
import l2_mat as M
import l2_nature_util as U

SHEET = ((35, 18), (215, 18))
B0, B1, B2, B3 = U.ROCK_BANDS


def high_islet(name):
    rng = random.Random(5)

    def build():
        bm = bmesh.new()
        glow = bmesh.new()
        Rt = 6.5
        U.grass_cap(bm, lambda th: Rt, 0.0, seg=36, drop=U.tongues([(-100, 30, 2.4), (-20, 22, 1.4), (50, 28, 2.8),
                                                                    (140, 26, 2.0), (210, 24, 2.6)], 0.9),
                    out=0.8, lip=0.5, thick=1.4, dome=0.0, inner=0.55)
        for i, (z0, z1, r0, r1, mat) in enumerate(((-4.6, -0.4, 5.3, 6.2, B0), (-8.6, -4.1, 3.4, 5.0, B1),
                                                   (-11.2, -8.1, 0.6, 3.1, B2))):
            U.rock_band(bm, rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), z0, z1, r0, r1, seg=10, seed=60 + i,
                        mat=mat, phase=0.5 * i, jr=0.14, jz=0.45, top_in=0.9, bulge=1.08)
        for yaw, zr, drop, R0, cR in ((-60, -6.0, 4.0, 0.8, 1.3), (130, -4.5, 4.8, 0.75, 1.2)):
            a = math.radians(yaw)
            d = Vector((math.cos(a), math.sin(a), 0))
            p0 = d * 3.6 + Vector((0, 0, zr))
            U.root(bm, [p0, p0 + d * 1.0 + Vector((0, 0, -drop * 0.5)), p0 + d * 0.9 + Vector((0, 0, -drop))],
                   R0, 0.3, cR, curl_turns=0.9, curl_n=8, up=d, sides=5)
        # crescent-horned stone arch (opening in the XZ plane, faces -Y)
        for sx in (-1, 1):
            C.chunky_box(bm, (1.7, 1.7, 5.6), 0.3, center=(sx * 2.7, 0.4, 2.8), wonk=0.04, seed=3 + sx, segments=1,
                         cuts=1, mat=U.STUCCO)
            C.chunky_box(bm, (2.3, 2.2, 0.7), 0.2, center=(sx * 2.7, 0.4, 0.35), wonk=0.03, seed=7 + sx, segments=1,
                         cuts=0, mat=U.STUCCO)
        arc = [Vector((-2.7 * math.cos(math.pi * i / 10), 0.4, 5.4 + 2.7 * math.sin(math.pi * i / 10))) for i in range(11)]
        C.sweep(bm, [U.V(p) for p in arc], [0.95 * U.ST] * 11, sides=4, mat=U.STUCCO, sx=1.0, sy=1.0, twist=math.pi / 4)
        for sx in (-1, 1):
            start = Vector((sx * 3.4, 0.4, 6.4))
            pts = [Vector((sx * 2.6, 0.4, 5.9)), start] + U.spiral_pts(start, (sx * 1.0, 0, 0.55), (-sx * 0.2, 0, 1.0), 2.3, 0.78, 9, 0.72)
            U.tube(bm, pts, [0.85, 0.85] + [0.82 - 0.6 * (i / 8) ** 1.2 for i in range(9)], sides=5, mat=U.STUCCO, u=(0.3, 1.0))
        # keystone cap + lantern-pod under the apex
        C.chunky_box(bm, (1.3, 1.9, 1.1), 0.25, center=(0, 0.4, 8.35), wonk=0.04, seed=11, segments=1, cuts=0, mat=U.STUCCO)
        U.tube(bm, [Vector((0, 0.4, 7.4)), Vector((0, 0.4, 6.2))], [0.3, 0.3], sides=4, mat=U.BRONZE)
        C.lathe(bm, [(0, 6.55 * U.ST), (0.45 * U.ST, 6.3 * U.ST), (0.75 * U.ST, 6.0 * U.ST), (0, 5.95 * U.ST)], 6,
                mat=U.BRONZE, warp=lambda p, k, i: p + U.V(0, 0.4, 0))   # bronze cap over the pod
        U.pod(glow, (0, 0.4, 5.3), r=0.8, h=1.9, seg=7)
        # flowers and leaves at the pillar feet, vines off the rim
        U.blossom(bm, (-4.2, -2.4, 0.45), normal=(-0.2, -0.3, 1))
        U.blossom(bm, (3.9, -3.0, 0.45), normal=(0.2, -0.3, 1), spin=1)
        for x, yaw in ((-3.6, 200), (3.4, -20)):
            U.leaf(bm, (x, -1.2, 0.1), yaw, 3.2, 1.4, 0.5, pitch=math.radians(55), bend=0.9,
                   curl=math.radians(240), curl_frac=0.35, n=5, wprof=lambda u: U.wprof_banana(u, tip=0.4))
        for va, L in ((-80, 4.5), (160, 3.5)):
            a = math.radians(va)
            d = Vector((math.cos(a), math.sin(a), 0))
            top = d * 7.0 + Vector((0, 0, -0.8))
            bot = top + d * 0.3 + Vector((0, 0, -L))
            U.tube(bm, [top, (top + bot) / 2 + d * 0.4, bot], [0.3, 0.3, 0.28], sides=4, mat=U.LEAF)
            side = Vector((-d.y, d.x, 0))
            for j in range(3):
                p = top.lerp(bot, (j + 0.6) / 3.2) + d * 0.25
                U.leaflet(bm, p, side * (1 if j % 2 else -1) + d * 0.6 - Vector((0, 0, 0.5)), 1.4, 0.95, 0.36)
        ob = C.obj_from_bm(name, bm, [], sharp=32)
        gob = C.obj_from_bm(name + "_Glow", glow, [], sharp=50)
        lo, hi = C.bounds()
        print("size (studs)", [(hi[i] - lo[i]) / U.ST for i in range(3)], "z", lo.z / U.ST, hi.z / U.ST)
        U.paint_strata(ob)
        U.paint_rest(ob, over={U.STUCCO: dict(z0=-2, z1=10.5, hexes=M.CREAM_STONE)})
        C.paint(gob, *M.POD_GLASS, ao=0.0, warm=0, cool=0, ground=None)
        U.finish(gob)
        U.seal(ob)
    return build


def rope_bridge(name):
    def build():
        bm = bmesh.new()
        L, sag = 40.0, 4.0
        zc = lambda x: -sag * (1 - (2 * x / L) ** 2)
        n = 13
        for i in range(n):
            x = -L / 2 + 1.4 + (L - 2.8) * i / (n - 1)
            slope = 8 * sag * x / L ** 2
            ang = math.atan(slope)
            c = Vector((x, 0, zc(x) - 0.3))
            C.add(bm, "cube", C.trs(U.V(c), (0, -ang, math.radians((i * 37 % 7) - 3)), (2.3 * U.ST, (3.6 + (i % 3) * 0.25) * U.ST, 0.6 * U.ST)),
                       mat=U.TIMBER, size=1.0)
        for y in (-2.1, 2.1):
            pts = [Vector((x, y, zc(x) * 0.85 + 2.2)) for x in [-L / 2 + L * i / 10 for i in range(11)]]
            U.tube(bm, pts, [0.4] * 11, sides=4, mat=U.ROPE)
            for x in (-L / 2, L / 2):
                C.sweep(bm, [U.V(x, y, -1.2), U.V(x, y, 2.9)], [0.45 * U.ST] * 2, sides=4, mat=U.POST, twist=math.pi / 4)
        ob = C.obj_from_bm(name, bm, [], smooth=False)
        lo, hi = C.bounds()
        print("size (studs)", [(hi[i] - lo[i]) / U.ST for i in range(3)])
        U.paint_rest(ob)
        U.seal(ob, cavity=False)
    return build


def fall_sheet(name):
    def build():
        bm = bmesh.new()
        # rings from the lip (top, curling over from behind) down to the flared foot: (z, y offset, width, depth)
        rows = [(0.0, 0.45, 2.1, 0.6), (-0.6, 0.15, 2.1, 0.7), (-2.2, 0.0, 2.1, 0.75), (-8, -0.1, 2.05, 0.8),
                (-17, -0.2, 2.0, 0.8), (-27, -0.25, 2.0, 0.8), (-35, -0.3, 2.05, 0.8), (-39.5, -0.35, 2.3, 0.85),
                (-42.2, -0.38, 2.7, 0.85), (-44, -0.4, 3.0, 0.8)]   # bell-flared foot over the last 5 studs
        rings = []
        for z, yo, w, dep in rows:
            ring = []
            # front: 9 points across with a curved section and three raised ribs; back: 3 points
            for k in range(9):
                t = k / 8
                x = (t - 0.5) * w
                bow = 0.22 * (1 - (2 * t - 1) ** 2)
                rib = 0.3 if k in (2, 4, 6) else 0.0
                ring.append(bm.verts.new(U.V(x, yo - dep / 2 - bow - rib, z)))
            for x in (w / 2 * 0.7, 0.0, -w / 2 * 0.7):
                ring.append(bm.verts.new(U.V(x, yo + dep / 2 - 0.15 * (1 - abs(x) / w), z)))
            rings.append(ring)
        m = len(rings[0])
        fs = []
        for A, B in zip(rings, rings[1:]):
            for k in range(m):
                fs.append(bm.faces.new((A[k], A[(k + 1) % m], B[(k + 1) % m], B[k])))
        caps = [bm.faces.new(rings[0][::-1]), bm.faces.new(rings[-1])]
        bmesh.ops.triangulate(bm, faces=caps)
        ribs = {ri * m + k for ri in range(len(rings)) for k in (2, 4, 6)}   # verts are created ring by ring
        ob = C.obj_from_bm(name + "_Water", bm, [], sharp=40)
        lo, hi = C.bounds()
        print("size (studs)", [(hi[i] - lo[i]) / U.ST for i in range(3)], "top", hi.z / U.ST)
        C.paint(ob, "#BFFAF0", "#7FF0E0", "#2FB7C4", ao=0.0, warm=0.0, cool=0.0, ground=None)
        foam = Vector(C._srgb("#F2FFFA"))   # three lighter vertical ribs (K7: foam streaks down the sheet)
        col = ob.data.color_attributes[C.VC_ATTR]
        for li, lp in enumerate(ob.data.loops):
            if lp.vertex_index in ribs:
                c = Vector(col.data[li].color[:3])
                col.data[li].color = (*c.lerp(foam, 0.6), 1.0)
    return build


if U.want("L2_HighIslet"):
    M.run("L2_HighIslet", high_islet("L2_HighIslet"), budget=3000, feature="arch opening faces -Y; lantern-pod under the apex",
          pivot="grass-top centre (Z 0)", sheet=SHEET)
if U.want("L2_RopeBridgeFar"):
    M.run("L2_RopeBridgeFar", rope_bridge("L2_RopeBridgeFar"), budget=1000, feature="spans X -20..+20, sags 4 at the middle",
          pivot="midpoint between the end anchors at deck height", sheet=SHEET)
if U.want("L2_FallSheet"):
    M.run("L2_FallSheet", fall_sheet("L2_FallSheet"), budget=400, feature="ribs and bow face -Y; lip curls back toward +Y at the top",
          pivot="top centre", sheet=SHEET)

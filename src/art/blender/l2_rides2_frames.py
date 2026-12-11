"""Pass 16: timber frames for Kite Run 2.0 -- asset card docs/art-revamp2/assets/KiteRunRides2.md, look refs
refs/key/KR1_kiterun_start_paintover_r1.png (gantry) and refs/kit/S22b_kite_kit_r1.png (sail wall, duck beam).
Every frame is built as ONE side + its mirror across x = 0 (asserted with check_mirror_x where the frame is symmetric).
  L2_ZipGantry_16 / L2_ZipGantryStop_13   two posts 1.6 square, clear inner width 7.0 (centres 8.6 apart), crossbar
        1.4 deep x 1.2 high, top = H; bronze corner plates; crescent over each post; bronze rope eye at the centre 2.0
        under the crossbar top (rope along Roblox Z = Blender Y). STOP adds the coral / cream bumper on the rope side
        (Roblox -Z, as L2_ZipEndStop). Pivot ground centre between the posts.
  L2_SailWall_26   masts dia 1.8, 56 tall, 26 apart; cream sail (closed slab 0.5, belly) laced from 23 to 55, coral top
        band 3; rails at y 8 and 20. Pivot ground centre, sail in the local XY plane.
  L2_DuckBeam_6    posts dia 1.4 with 6.0 clear between; beam 1.2 x 1.2, underside 3.8; bronze saddles; three cloths
        (coral, cream, coral; teal is only for what you grab) over the top, hems no lower than the underside (asserted). Pivot ground centre.
L2_ONLY=ZipGantry_16|ZipGantryStop_13|SailWall_26|DuckBeam_6 builds one."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector
import common as C
import l2_stone_util as SU
import l2_stone_timber as T
import l2_rides_util as R
import l2_rides2_util as R2
from l2_rides_util import STONE, WOOD, ROPE, BRZ, POST, CREAM, HSTONE, CCOR, CORAL, bar

GX, GW, BAR_D, BAR_H, EYE_DROP = 4.3, 0.8, 1.4, 1.2, 2.0      # gantry post centre x, post half width, crossbar, eye


def gantry(H, stop):
    def build():
        rng = random.Random(int(H))
        bm = bmesh.new()
        side = bmesh.new()
        R2.foot(side, rng, 2.9, 2.3, 0.55, 1.3, x=GX, round_=False)
        T.oct_post(side, GX, 0, 1.25, H - BAR_H + 0.05, GW, GW - 0.06, ch=0.22, mat=POST)
        for z in (1.6, H * 0.5):                                   # bronze strap bands with rivets
            T.band(side, GX, 0, z, z + 0.5, GW + 0.06)
            for n, p in (("+y", (GX, GW + 0.06, z + 0.25)), ("-y", (GX, -GW - 0.06, z + 0.25))):
                T.rivet(side, p, n, r=0.15)
        for sy in (-1, 1):                                         # bronze corner plates, front + back
            y0, y1 = sorted((sy * BAR_D / 2, sy * (BAR_D / 2 + 0.1)))
            SU.box(side, GX - 0.95, GX + 0.95, y0, y1, H - BAR_H - 0.75, H - 0.15, bevel=0.0, mat=BRZ)
            for x, z in ((GX - 0.6, H - 0.5), (GX + 0.6, H - BAR_H - 0.4)):
                T.rivet(side, (x, sy * (BAR_D / 2 + 0.1), z), "+y" if sy > 0 else "-y", r=0.14)
        SU.box(side, GX - 0.55, GX + 0.55, -0.55, 0.55, H - 0.05, H + 0.32, bevel=0.08, mat=BRZ)   # finial socket
        R.crescent(side, (GX, 0, H + 0.27), 0.66, 0.8, plane="xz")
        R2.mirror_x(bm, side)
        SU.box(bm, -GX - GW - 0.6, GX + GW + 0.6, -BAR_D / 2, BAR_D / 2, H - BAR_H, H, bevel=0.14, mat=WOOD)   # crossbar
        # rope eye: plate under the crossbar, short stem, bronze eye ring (hole along the rope)
        ze = H - EYE_DROP
        SU.box(bm, -0.5, 0.5, -0.5, 0.5, H - BAR_H - 0.15, H - BAR_H + 0.02, bevel=0.04, mat=BRZ)
        SU.lathe(bm, [(0.16, ze + 0.68), (0.16, H - BAR_H - 0.1)], 6, mat=BRZ)
        R.ring(bm, (0, 0, ze), 0.6, 0.14, BRZ, axis="y", seg=12, sides=6)
        zr = {STONE: (-0.5, 3), HSTONE: (-0.5, 3), POST: (-H * 0.35, H + 2), WOOD: (-H * 0.3, H + 2), BRZ: (-H * 0.3, H + 3),
              CREAM: (H - 4, H + 6)}
        if stop:                                                   # striped bumper threaded on a rope stub, -Z side
            R.lathe_at(bm, [(0, 0), (0.32, 0), (0.33, 2.2), (0.32, 4.4), (0, 4.4)], 8, ROPE, centre=(0, 0, ze), axis="y")   # plain stub: keeps the mirror
            y0, L, rr = 0.85, 3.0, 0.9
            cuts = [0.0, 0.45, 1.0, 1.5, 2.0, 2.55, 3.0]
            for i in range(len(cuts) - 1):
                a, b = cuts[i], cuts[i + 1]
                m = CCOR if i % 2 == 0 else CREAM
                if i == 0:
                    prof = [(0.32, a), (0.62, a + 0.06), (0.84, a + 0.2), (rr, b)]
                elif i == len(cuts) - 2:
                    prof = [(rr, a), (0.84, b - 0.2), (0.62, b - 0.06), (0.32, b)]
                else:
                    prof = [(rr, a), (rr + 0.04, (a + b) / 2), (rr, b)]
                R.lathe_at(bm, prof, 12, m, centre=(0, y0, ze), axis="y")
            for z in (0.0, L):
                R.ring(bm, (0, y0 + z, ze), 0.36, 0.09, BRZ, axis="y", seg=8, sides=4)
            zr.update({ROPE: (ze - 4, ze + 3), CCOR: (ze - 4, ze + 3)})
            zr[CREAM] = (ze - 4, H + 6)
        name = f"L2_ZipGantry{'Stop' if stop else ''}_{H:g}"
        ob = R.obj(name, bm, zr, seed=int(H))
        assert R.check_mirror_x(ob) == 0
        top = max(ob.data.vertices[i].co.z for p in ob.data.polygons if p.material_index == WOOD for i in p.vertices) / C.STUD
        print(f"[gantry] crossbar top (centre) = {top:.3f} (H {H})")
        assert abs(top - H) < 1e-3, top
    return build


def sail_wall():
    rng = random.Random(26)
    H, MX = 56.0, 13.0
    bm = bmesh.new()
    side = bmesh.new()
    R2.foot(side, rng, 4.2, 3.3, 0.6, 1.5, x=MX, seg=10)
    r0, r1 = 0.9, 0.78
    rad = lambda z: r0 + (r1 - r0) * (z - 1.4) / (H - 1.4)
    off = lambda p, k, i: p + Vector((C.s(MX), 0, 0))
    SU.lathe(side, [(r0, 1.4), (rad(28), 28), (r1, H - 0.5)], 10, mat=POST, phase=math.pi / 10, warp=off)
    for z in (1.8,):
        r = rad(z) + 0.1
        SU.lathe(side, [(r - 0.1, z), (r, z + 0.05), (r, z + 0.55), (r - 0.1, z + 0.6)], 10, mat=BRZ, phase=math.pi / 10,
                 warp=off)
    SU.lathe(side, [(0, H - 0.6), (r1 + 0.12, H - 0.6), (r1 + 0.18, H - 0.2), (r1 - 0.1, H), (0, H)], 10, mat=BRZ,
             phase=math.pi / 10, warp=off)
    R.crescent(side, (MX, 0, H - 0.05), 0.75, 0.9, plane="xz")
    for z in (8.0, 20.0):                                         # bronze straps where the rails meet the mast
        SU.box(side, MX - 1.45, MX - 0.75, -0.55, 0.55, z - 0.6, z + 0.6, bevel=0.04, mat=BRZ)
    sub = bmesh.new()                                             # rope lacing loops round mast + sail edge
    for i in range(7):
        z = 25.0 + i * 4.8
        pts = [Vector((MX - 0.6 + 1.75 * math.cos(a), 1.05 * math.sin(a), z)) * C.STUD
               for a in [2 * math.pi * k / 6 for k in range(6)]]
        C.sweep(sub, pts, [C.s(0.15)] * 6, sides=4, closed=True)
    SU.merge(side, sub, ROPE, True)
    R2.mirror_x(bm, side)
    for z in (8.0, 20.0):
        bar(bm, (-MX + 0.7, 0, z), (MX - 0.7, 0, z), 0.8, 0.9, mat=WOOD, bevel=0.1)
    # sail: cream body 23 .. 52 + coral band 52 .. 55, one bellied surface (belly toward Roblox +Z = Blender -Y)
    X0, Z0, Z1, ZB = MX - 1.6, 23.0, 55.0, 52.0
    def pt(u, z):
        v = (z - Z0) / (Z1 - Z0)
        return (-X0 + 2 * X0 * u, -1.1 * math.sin(math.pi * u) * (0.55 + 0.45 * math.sin(math.pi * v)), z)
    nu = 8
    R2.slab(bm, [[pt(i / nu, z) for z in [Z0 + (ZB - Z0) * j / 6 for j in range(7)]] for i in range(nu + 1)], 0.5, CREAM)
    R2.slab(bm, [[pt(i / nu, z) for z in (ZB, Z1)] for i in range(nu + 1)], 0.5, CCOR)
    ob = R.obj("L2_SailWall_26", bm, {STONE: (-0.5, 3), HSTONE: (-0.5, 3), POST: (-H * 0.35, H + 2), WOOD: (-H * 0.3, H + 2),
                                      BRZ: (-H * 0.3, H + 3), CREAM: (0, H + 6), ROPE: (0, H + 4), CCOR: (0, H + 6)}, seed=26)
    assert R.check_mirror_x(ob) == 0


def drape(bm, xc, w, mat, ph, yb=0.6, zt=5.0, zb=3.8, nu=5):
    """A cloth hung over the beam top: path down the front face, over the rounded top, down the back; folds are an
    outward offset that waves along X; hems wave but stay >= zb + 0.05 (the beam underside)."""
    rc = 0.25
    path = []                                                     # (y, z, ny, nz) along the beam outline
    hf, hb = 4.05, 4.25
    for z in (hf, (hf + zt - rc) / 2, zt - rc):
        path.append((-yb, z, -1, 0))
    for a in (150, 120):
        t = math.radians(a)
        path.append((-yb + rc + rc * math.cos(t), zt - rc + rc * math.sin(t), math.cos(t), math.sin(t)))
    for y in (-yb + rc, yb - rc):
        path.append((y, zt, 0, 1))
    for a in (60, 30):
        t = math.radians(a)
        path.append((yb - rc + rc * math.cos(t), zt - rc + rc * math.sin(t), math.cos(t), math.sin(t)))
    for z in (zt - rc, (hb + zt - rc) / 2, hb):
        path.append((yb, z, 1, 0))
    G = []
    for i in range(nu + 1):
        u = i / nu
        x = xc - w / 2 + w * u
        fold = 0.5 + 0.5 * math.sin(2 * math.pi * 1.5 * u + ph)
        row = []
        for j, (y, z, ny, nz) in enumerate(path):
            hang = abs(nz) < 0.5
            d = 0.1 + (0.12 * fold if hang else 0.03)
            if j == 0:
                z += 0.12 * math.sin(2 * math.pi * u + ph)
            if j == len(path) - 1:
                z += 0.1 * math.sin(2 * math.pi * u + ph + 1.0)
            row.append((x, y + ny * d, z + nz * d))
        G.append(row)
    R2.slab(bm, G, 0.08, mat)


def duck_beam():
    rng = random.Random(6)
    PX, PR, ZU, ZT = 3.7, 0.7, 3.8, 5.0
    bm = bmesh.new()
    side = bmesh.new()
    R2.foot(side, rng, 2.4, 1.9, 0.45, 1.0, x=PX, round_=False)
    off = lambda p, k, i: p + Vector((C.s(PX), 0, 0))
    SU.lathe(side, [(PR, 0.95), (PR - 0.05, 5.6)], 10, mat=POST, phase=math.pi / 10, warp=off)
    SU.lathe(side, [(0, 5.5), (PR + 0.12, 5.5), (PR + 0.16, 5.85), (0.5, 6.15), (0, 6.2)], 10, mat=BRZ, phase=math.pi / 10,
             warp=off)
    T.band(side, PX, 0, 1.25, 1.65, PR + 0.06)
    SU.box(side, PX - 0.85, PX + 0.85, -0.78, 0.78, ZU - 0.18, ZT + 0.18, bevel=0.06, mat=BRZ)   # saddle
    for x in (PX - 0.5, PX + 0.5):
        for sy in (-1, 1):
            T.rivet(side, (x, sy * 0.78, (ZU + ZT) / 2), "+y" if sy > 0 else "-y", r=0.14)
    R2.mirror_x(bm, side)
    SU.box(bm, -PX - 0.95, PX + 0.95, -0.6, 0.6, ZU, ZT, bevel=0.15, mat=WOOD)
    for xc, m, ph in ((-1.95, CORAL, 0.0), (0.0, CREAM, 1.7), (1.95, CORAL, 3.1)):
        drape(bm, xc, 1.7, m, ph)
    ob = R.obj("L2_DuckBeam_6", bm, {STONE: (-0.5, 3), HSTONE: (-0.5, 3), POST: (-2, 8), WOOD: (-2, 8), BRZ: (-2, 9),
                                     CREAM: (-2, 8), CORAL: (-4, 5.5)}, seed=6)
    cloth = [v.co.z / C.STUD for p in ob.data.polygons if p.material_index in (CREAM, CORAL)
             for v in (ob.data.vertices[i] for i in p.vertices)]
    under = min(ob.data.vertices[i].co.z for p in ob.data.polygons if p.material_index == WOOD for i in p.vertices) / C.STUD
    print(f"[duck] beam underside {under:.3f}, lowest cloth vertex {min(cloth):.3f}")
    assert abs(under - ZU) < 1e-3 and min(cloth) >= ZU, (under, min(cloth))


for H, stop in ((16.0, False), (13.0, True)):
    nm = f"L2_ZipGantry{'Stop' if stop else ''}_{H:g}"
    if R.want(nm):
        R.run(nm, gantry(H, stop), R.budget(2000),
              f"Kite Line gantry {H:g} tall: two posts, clear inner width 7.0, crossbar on top, crescents; the rider "
              "passes BETWEEN the posts" + ("; coral / cream end bumper on the -Z side" if stop else ""),
              "ground centre between the posts; rope runs along local Z", sheet=((35, 12), (215, 12)),
              notes=f"rope anchor = eye centre (0, {H - EYE_DROP:g}, 0) Roblox local studs; post centres x +-{GX:g}; "
                    f"crossbar top y {H:g}" + ("; bumper z -0.85 .. -3.85 round the rope (rope side = -Z)" if stop else ""))
if R.want("L2_SailWall_26"):
    R.run("L2_SailWall_26", sail_wall, R.budget(2000),
          "Windbreak: two 56-stud masts 26 apart, cream sail laced 23 .. 55 with a coral top band; rails at 8 and 20.",
          "ground centre between the masts; sail in the local XY plane", sheet=((30, 10), (210, 10)),
          notes="sail x -11.4 .. 11.4, y 23 .. 55, belly up to 1.1 toward +Z, slab 0.5; collision = a Part behind it")
if R.want("L2_DuckBeam_6"):
    R.run("L2_DuckBeam_6", duck_beam, R.budget(2000),
          "Kite-drying rack / duck beam: 6.0 clear, beam underside 3.8; coral, cream, coral cloths over the top.",
          "ground centre", sheet=((35, 14), (215, 14)),
          notes="clear gap x -3.0 .. 3.0, beam underside y 3.8 (cloth hems >= 3.8, asserted), beam top 5.0")

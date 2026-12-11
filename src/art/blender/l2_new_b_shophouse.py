"""L2_ShopHouse (slots ShopHouse: LanternWharf.ShopHouse body 16 x 12 x 12 + ShopRoof 18 x 2 x 14). Lantern Wharf shop
(S19_wharf_promenade_kit_r1 top left): stucco body with honey base course + quoins (house kit build_house, its terrace
coping dropped), a pitched coral roof of modelled scallop rows with the big cream curl ridge, a striped coral awning
over a warm-lit arched shop window with a flower box, a teal door with a wall lantern hook, a blank sign board hanging
on two bronze chains from a curled timber bracket on the side wall, vines.
Collision: the body box (Roblox y 6..18 on the wharf top y 6) is wrapped 0.05 outside; ShopRoof (y 18..20) is
"not a surface" (layout.md: nothing reaches it, art keeps it pitched): the pitched roof covers its middle, its outer
1-stud rim stays inside the eaves' reach except at the four eave corners.
Front: the shop front faces Roblox local -Z (toward the wharf centre and the bridge) = Blender +Y; it is built at -Y
like every house and the finished mesh turned 180 deg about Z before painting (so the baked sun stays on the front).
Pivot: centre of the body footprint at the wharf top (Roblox y 6 = collision bottom)."""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Vector, Matrix
import common as C
import l2_mat as M
import l2_house_util as U
import l2_new_b_util as NB

NAME = "L2_ShopHouse"
W, D, R = 16, 12, 12
ROT = Matrix.Rotation(math.pi, 4, "Z")
CFG = dict(
    W=W, D=D, R=R, seed=41, flags=(0, 0), no_corner=((-1, -1), (-1, 1), (1, -1), (1, 1)),
    quoins=True, quoin_h=3.3, base_h=2.2, quoin_proud=0.5,
    base_skip={"F": [(-6.6, -0.2), (2.0, 7.2)]},
    shops=[dict(face="F", u=-3.4, w=5.6, z0=1.4, h=6.0, mull=3, n=7)],
    awnings=[dict(face="F", u0=-7.0, u1=0.2, zb=9.9, proj=3.4, fall=2.0, accent=U.CORAL_C, stripes=4, mat=U.CORAL_C,
                  hem=True, drop=1.2)],
    door=dict(face="F", u=4.6, w=4.0, h=7.4, mat=U.TEAL, lantern=1, n=5, reach=0.2, pod_scale=0.5),
    win={"L": [dict(u=-2.2, z0=4.2, w=3.0, h=4.2, sh="closed", box=False)],
         "R": [dict(u=0.0, z0=4.0, w=3.2, h=4.4, sh="open", box=True, fl=2)],
         "B": [dict(u=-3.8, z0=4.4, w=3.0, h=4.2, sh="closed", box=False), dict(u=3.8, z0=4.4, w=3.0, h=4.2, sh="open", box=True, fl=2)]},
    vines={"F": [(-7.5, 9.4, 2, 2)], "R": [(-4.4, 10.0, 5, 3)], "B": [(0.2, 9.0, 4, 2)]},
    chips={"F": [(1.4, 10.6, 0.8)], "L": [(2.6, 9.6, 0.9)], "B": [(-0.4, 10.4, 1.0)]},
    ramps={U.ST: (-6, R + 4), U.ASH: (-6, R + 3), U.BASE: (-4, R)},
    hex={U.TEAL: M.NEUTRAL, U.CORAL_C: M.NEUTRAL}, var=0.06,
)
RAMPS = {U.ROOF: (8, 19), U.LIP: (8, 19), U.CREAM2: (12, 22), U.CREAM: (6, 16), U.TIM: (-2, 16), U.BRZ: (2, 14),
         U.ST: (-6, R + 4), U.ASH: (-6, R + 3), U.BOARD: (4, 12), U.BARK: (-4, 14)}


def turn(ob):
    ob.data.transform(ROT)
    ob.data.update()


def build():
    orig = U.paint_all

    def paint_turned(ob, *a, **k):     # turn house + glow to face Roblox local -Z before the paint bakes its sun
        turn(ob)
        g = next((o for o in C.BUILT if o.name == ob.name + "_Glow"), None)
        if g is not None:
            turn(g)
        return orig(ob, *a, **k)
    U.paint_all = paint_turned
    try:
        ob = U.build_house(NAME, CFG)
    finally:
        U.paint_all = orig
    n = NB.drop_islands(ob, lambda co: min(c.z for c in co) > R - 0.35)     # terrace parapet / posts (roof goes on)
    print("[shop] coping pieces dropped:", n)
    U.finish_v3(ob, soft=(U.CREAM, U.CREAM2, U.MOON))

    bm = U.newbm()
    # pitched roof: 3 rows of big scallops per side, ridge along X, eaves 1 past the walls, cream curl crest
    pts = U.shell(bm, -W / 2 - 1.1, W / 2 + 1.1, 0.0, {-1: D / 2 + 0.6, 1: D / 2 + 0.6}, R + 6.2, R + 0.9, tiles=4,
                  sag=0.7, lift=1.0, sc=1.1, th=1.3, mat=U.ROOF, p=1.35, rows=3)
    U.crest(bm, pts["ridge"], R=2.5, r_mid=0.95, r_tip=0.36, turns=0.84, n=10, mat=U.CREAM2, rise=0.45, sides=8)
    for sy in (-1, 1):                 # cream curled tips at the four eave corners
        for q, sx in zip(pts[sy], (-1, 1)):
            U.curl(bm, q + Vector((-sx * 0.7, -sy * 0.7, -0.45)), (sx * 0.8, sy * 0.45, 0.55), 1.0, turns=0.82, r0=0.7,
                   r1=0.22, n=8, sides=6, mat=U.CREAM2)
    # stucco gable infill under the roof at both ends + a small round gable vent window
    gb = U.newbm()
    for sx in (-1, 1):
        prof = []
        for i in range(9):
            y = -D / 2 - 0.05 + (D + 0.1) * i / 8
            v = min(abs(y) / (D / 2 + 0.6), 1)
            prof.append((y, max(R, R + 0.9 + 5.3 * (1 - v) ** 1.35 - 1.5)))
        poly = [(-D / 2 - 0.05, R - 0.2), (D / 2 + 0.05, R - 0.2)] + prof[::-1]
        Mg = Matrix.Translation(Vector((sx * W / 2, 0, 0)) * C.STUD) @ Matrix.Rotation(math.radians(90 * sx), 4, "Z")
        with U.place((bm, gb), Mg):
            U.prism_y(bm, poly, 0.6, -0.05, U.ST, 0.0, tint=False)
            U.window(bm, gb, 0.0, R + 0.7, w=2.2, h=2.6, shutters="open", box=False)
    # sign: curled timber bracket out of the -X wall near the front corner, board on two bronze chains (faces +-Y)
    with U.place((bm,), U.face_matrix("L", W, D, 0.05)):
        u, z = 4.4, 10.2
        U.octbar(bm, (u, 0.3, z), (u, -4.1, z), 0.8, 0.85, c=0.2, mat=U.TIM)
        U.bar4(bm, (u, 0.2, z - 2.1), (u, -1.9, z - 0.3), 0.55, 0.55, mat=U.TIM, up=(0, 0, 1))
        U.vbar(bm, u, -0.15, z - 2.5, z + 0.5, 1.3, 0.4, c=0.12, mat=U.BRZ)                       # wall plate
        U.curl(bm, (u, -4.05, z), (0, -1, 0.25), 0.95, turns=0.85, r0=0.48, r1=0.2, n=10, sides=8, mat=U.TIM)
        for yy in (-1.1, -3.3):
            U.chain(bm, (u, yy, z - 0.35), (u, yy, z - 1.45), link=0.6)
        U.octbar(bm, (u, -0.7, z - 2.65), (u, -3.7, z - 2.65), 0.55, 2.3, c=0.2, mat=U.TIM)
        U.bar4(bm, (u, -0.95, z - 2.65), (u, -3.45, z - 2.65), 0.7, 1.75, mat=U.BOARD)
    # flower box under the shop window, a crate of produce at the door
    with U.place((bm,), U.face_matrix("F", W, D, 0.05)):
        U.bar4(bm, (-6.4, -0.85, 0.65), (-0.4, -0.85, 0.65), 1.5, 1.3, mat=U.TIM)
        for k, x in enumerate((-5.6, -4.3, -3.0, -1.7, -0.9)):
            U.blossom(bm, (x, -1.0, 1.45 + 0.15 * (k % 2)), (0.2 * (k - 2), -1, 1.0), 0.85)
        for x, sx in ((-6.0, -1), (-2.4, 1), (-1.0, 1)):
            U.leaf(bm, (x, -1.1, 1.2), (sx * 0.8, -0.6, 0.2), 1.9, 0.95)
    ob2 = U.finish(NAME + "_Dress", bm)
    gl = U.finish_glow(NAME + "_Dress_Glow", gb)
    C.paint(gl, *M.POD_GLASS, ao=0.0, warm=0, cool=0)
    for o in (ob2, gl):
        turn(o)
    U.paint_all(ob2, RAMPS, var=0.06)
    U.finish_v3(ob2, soft=(U.CREAM, U.CREAM2, U.MOON))
    U.report(ob2)
    for i, (n_, p, sc) in enumerate(U.HOOKS):          # hooks were recorded before the turn
        U.HOOKS[i] = (n_, ROT @ p, sc)
    U.record_hooks(NAME)


NB.run(NAME, build, budget=NB.budget(6000),
       feature="Shop front (awning, lit window, teal door) faces Blender +Y = Roblox local -Z (toward the wharf centre); "
               "ridge along X with two big cream curl horns; sign hangs off the +X wall near the front corner.",
       pivot="centre of the ShopHouse body footprint at the wharf top (Roblox y 6, collision bottom)",
       sheet=((215, 18), (35, 18)))

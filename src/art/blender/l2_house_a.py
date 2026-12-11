"""L2_House_A (slot House_E1: x 46..64, z -36..-16, roof 18). Flat walkable stone terrace at Z 18 over an 18 (Y) x 20 (X)
collision box. Front = -Y (faces the plaza, world west). The awning slide was removed from the layout (2026-12-10), so the
front is a full S03_r1b front: arched shopfront with a produce counter + lamp on the left, timber door under a curled
coral porch of modelled scallops on the right, shuttered windows with flower boxes above. Teal canvas awning + produce
counter on the -X side (world north), two shuttered windows on +X and on the back. Honey quoins + base course all round.
Rooftop hut (E1_Hut box: back -X corner, 7 x 6, top R+5.2). Rim balustrade (S14) on the -X / north edge over
E1_Parapet_N (x_b -10..-9, y_b -9..3, R..R+3.5); low coping elsewhere.
Material system v3 (as the pilot House_B): Stucco walls, StoneFace modelled stone + roof tiles, Peel curls, Planks timber,
TealWood shutters, CanvasTeal awning, Leaf vines, Bronze rail cups, Glow panes and pods."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import l2_house_util as U
import l2_mat as M

NAME = "L2_House_A"
OPEN = dict(sh="open", box=True, fl=2)
SHUT = dict(sh="closed", box=True, fl=2)
CFG = dict(
    W=20, D=18, R=18, seed=11,
    # E1_Hut collision box (lobby2-collision.json): x_b -10..-3, y_b 3..9, top R+5.2. House_B-style hut, scaled to the box
    hut=dict(sx=-1, sy=1, w=7, d=6, h=5.2, rise=2.6, horn=2.1, tiles=3, rows=3, ov=1.5, sag=0.45, lift=0.85, sc=1.0,
             crest_sides=6, crest_r=(0.95, 0.4), door=(3.4, 4.6), door_planks=2, ww=3.0, wh=3.4),
    quoins=True, quoin_h=4.9, base_h=2.6, quoin_proud=0.5,
    ramps={U.ASH: (-10, 21), U.BASE: (-6, 18), U.ST: (-14, 24), U.CREAM2: (8, 28)},
    door=dict(face="F", u=5.6, w=4.6, h=8.0, mat=U.TIM, lantern=-1, n=5, reach=0.3, pod_scale=0.45),   # AD pass 6: small pod
    porches=[dict(face="F", u0=2.5, u1=8.7, proj=3.4, zw=11.3, ze=9.4, tiles=3, rows=2, tip=1.5, tip_r0=1.15, tip_r1=0.42,
                  tip_n=8, tip_sides=6, brackets=(3.3, 7.9))],
    shops=[dict(face="F", u=-4.4, w=6.2, z0=0.0, h=7.6, mull=3, n=7),
           dict(face="L", u=3.2, w=5.0, z0=3.2, h=5.0, mull=2, n=0)],
    counters=[dict(face="F", u0=-7.3, u1=-1.5, h=2.8, dep=2.2, produce=((-5.9, "ban"), (-2.9, "pink")))],
    awnings=[dict(face="L", u0=-0.6, u1=7.0, zb=10.8, proj=3.4, fall=1.8, accent=U.CANV_T, stripes=3, mat=U.CANV_T)],
    lamps=[("F", -8.7, 8.6, 0.6, 0.45)],   # AD pass 6: small pod, arm 0.6 longer so it swings clear
    win={
        "F": [dict(u=-4.4, z0=11.4, w=3.6, h=4.8, **OPEN), dict(u=5.6, z0=12.2, w=3.2, h=4.2, sh="closed", box=False)],
        "R": [dict(u=-4.0, z0=11.4, w=3.4, h=4.6, **OPEN), dict(u=4.0, z0=11.4, w=3.4, h=4.6, **SHUT)],
        "L": [dict(u=3.2, z0=13.0, w=3.0, h=3.6, sh="closed", box=False), dict(u=-5.0, z0=11.6, w=3.2, h=4.4, **SHUT)],
        "B": [dict(u=-4.0, z0=11.6, w=3.4, h=4.6, **SHUT), dict(u=4.0, z0=3.8, w=3.4, h=4.6, **OPEN)],
    },
    base_skip={"F": [(-7.8, -1.0), (3.1, 8.1)], "L": [(-0.2, 6.6)]},
    vines={"F": [(0.6, 12.5, 5, 3)], "B": [(-8.0, 15.5, 3, 2)]},
    string=[10.2], string_skip="FLR",
    rails={"L": [(-1.75, 9.0)]}, no_corner=((-1, -1),),
    flags=(0, 0), post_gap=99.0, cope_blocks=4.2,
    corner=dict(w=2.1, h=1.75, cap=2.15, ch=0.6),
    hex={U.TEAL: M.NEUTRAL}, var=0.06,
)
BUDGET = 99999 if os.environ.get("L2DEV") else 6000


def build():
    U.finish_v3(U.build_house(NAME, CFG), soft=(U.CREAM, U.CREAM2, U.MOON, U.BAN, U.PINK))


M.run(NAME, build, budget=BUDGET,
      feature="Front -Y: shopfront left, door + coral porch right; teal awning on -X; hut on the back -X corner; rim balustrade on -X.",
      pivot="ground-level centre of the 20 (X) x 18 (Y) collision footprint; walkable terrace top at Z 18 studs",
      sheet=((35, 18), (215, 18)))

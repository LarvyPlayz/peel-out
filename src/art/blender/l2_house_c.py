"""L2_House_C (slot House_E3: x 44..62, z 18..36, roof 13.5). The low shop house: 18 x 18 collision box, terrace at Z 13.5.
Front = -Y (faces the plaza, world west): one big DEEP arched shopfront (nine honey voussoirs 1.6 proud + alternating jamb
blocks, so the arch reads as a modelled reveal, not an inset) with a produce counter of green bananas and pink fruit, and
two lantern-pods. Coral lean-to of modelled scallops over a side window on +X; two shuttered windows, a vine and a lamp on
the back. Rooftop hut (E3_Hut box: back +X corner, 7 x 6, top R+5.5). Rim balustrades (S14) over E3_Parapet_E (back +Y
edge, x_b -9..2) and E3_Parapet_S (+X edge, y_b -2..3), both R..R+3.5; low coping elsewhere.
Material system v3 (as the pilot House_B)."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import l2_house_util as U
import l2_mat as M

NAME = "L2_House_C"
OPEN = dict(sh="open", box=True, fl=2)
SHUT = dict(sh="closed", box=True, fl=2)
CFG = dict(
    W=18, D=18, R=13.5, seed=37,
    # E3_Hut collision box (lobby2-collision.json): x_b 2..9, y_b 3..9, top R+5.5. House_B-style hut, scaled to the box
    hut=dict(sx=1, sy=1, w=7, d=6, h=5.5, rise=2.6, horn=2.1, tiles=3, rows=3, ov=1.5, sag=0.45, lift=0.85, sc=1.0,
             crest_sides=6, crest_r=(0.95, 0.4), door=(3.4, 4.8), door_planks=2, ww=3.0, wh=3.4),
    quoins=True, quoin_h=4.9, base_h=2.6, quoin_proud=0.5,
    ramps={U.ASH: (-10, 17), U.BASE: (-6, 14), U.ST: (-14, 20), U.CREAM2: (4, 24)},
    shops=[dict(face="F", u=0.0, w=8.0, z0=0.0, h=8.0, mull=3, n=9, deep=1.6)],
    counters=[dict(face="F", u0=-3.6, u1=3.6, h=2.6, dep=2.6, produce=((-1.75, "ban"), (1.75, "pink")))],
    lamps=[("F", -7.2, 8.6), ("F", 7.2, 8.6)],
    porches=[dict(face="R", u0=-1.2, u1=8.0, proj=3.4, zw=11.0, ze=9.0, tiles=3, rows=2, tip=1.4, tip_r0=1.05, tip_r1=0.4,
                  tip_n=8, tip_sides=6, brackets=(-0.3, 7.1))],
    win={
        "R": [dict(u=3.4, z0=3.0, w=3.6, h=4.8, fl=2)],
        "L": [dict(u=-1.0, z0=4.0, w=3.6, h=5.0, **OPEN)],
        "B": [dict(u=-4.0, z0=4.0, w=3.4, h=4.8, **SHUT), dict(u=3.5, z0=4.0, w=3.4, h=4.8, **OPEN)],
    },
    base_skip={"F": [(-6.3, 6.3)]},
    vines={"B": [(0.0, 11.0, 7, 2)], "L": [(5.5, 11.0, 4, 2)]},
    rails={"B": [(-0.8, 9.0)], "R": [(-1.9, 1.8)]}, no_corner=((-1, 1),),
    flags=(0, 0), post_gap=99.0, cope_blocks=4.2,
    corner=dict(w=2.1, h=1.75, cap=2.15, ch=0.6),
    hex={U.TEAL: M.NEUTRAL}, var=0.06,
)
CFG["lamps"] = CFG["lamps"] + [("B", -8.0, 8.4)]
BUDGET = 99999 if os.environ.get("L2DEV") else 6000


def build():
    U.finish_v3(U.build_house(NAME, CFG), soft=(U.CREAM, U.CREAM2, U.MOON, U.BAN, U.PINK))


M.run(NAME, build, budget=BUDGET,
      feature="Deep arched shopfront + produce counter centred on -Y; coral lean-to on +X; hut on the back +X corner; rim balustrades on +Y and +X.",
      pivot="ground-level centre of the 18 (X) x 18 (Y) collision footprint; walkable terrace top at Z 13.5 studs",
      sheet=((35, 18), (215, 18)))

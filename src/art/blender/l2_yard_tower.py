"""L2_YardTower (slot YardTower: tower x -66..-48, z -34..-16, roof 22). Square training tower, 18 x 18 collision box, terrace at
Z 22. Front -Y = world EAST (rotate yaw +90 so -Y faces +X). The kick-alley face is Blender -X (= world south after that yaw):
dead flat, no dress at all. The back half of +X (y 1..9, world north-west) is left bare where the ChuteHead annex abuts flush.
Reads as a stone tower, not a house (S03_r1b row 3, K5_r1): tall battered honey base course, honey quoins, one amber band
course, slim tower windows, arched door with voussoirs; on the roof an open belfry kiosk (TowerKiosk box: +X/-Y corner,
5.6 x 5.5, top R+5.6) of stone posts, timber knee-brace arches and a bronze bell-shaped lantern under a curled roof of
modelled scallops, and a belfry arcade wall (three chunky blind arches, coping at R+8) along the whole back +Y edge over
Tower_Parapet_W (y_b 8..9, R-1..R+8). Material system v3 (as the pilot House_B) + Bronze bell."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import l2_house_util as U
import l2_mat as M

NAME = "L2_YardTower"
SHUT = dict(sh="closed", box=False)
CFG = dict(
    W=18, D=18, R=22, seed=51,
    plain="L", no_corner=((-1, -1), (-1, 1), (1, 1)),
    bare={"R": [(1.0, 10.5)]},
    kiosk=dict(sx=1, sy=-1, w=5.6, h=5.6, open_top=1.6, rise=3.4, horn=2.3, ov=1.1, rows=2, tiles=3, sc=1.0, lift=0.9,
               crest_r=(0.85, 0.35), crest_sides=6, bell=1.45),
    arcade="B",
    quoins=True, quoin_h=4.9, base_h=3.6, quoin_proud=0.5,
    ramps={U.ASH: (-10, 25), U.BASE: (-6, 22), U.ST: (-14, 28), U.CREAM2: (14, 34), U.AMBER: (-20, 20), U.BRZ: (21, 27)},
    door=dict(face="F", u=-2.5, w=5.4, h=8.6, lantern=1, n=7),
    bands=[(10.4, 11.6)],
    win={
        "F": [dict(u=-2.5, z0=14.0, w=2.8, h=5.4, sh="open", box=True, fl=2)],
        "B": [dict(u=2.5, z0=13.5, w=2.8, h=5.4, **SHUT), dict(u=-3.0, z0=4.4, w=2.6, h=4.8, **SHUT)],
        "R": [dict(u=-4.4, z0=13.5, w=2.8, h=5.2, **SHUT)],
    },
    base_skip={"F": [(-6.0, 1.0)]},
    vines={"F": [(6.6, 17.0, 8, 3)], "B": [(6.5, 15.0, 9, 2)], "R": [(-8.0, 16.0, 10, 2)]},
    flags=(0, 0), post_gap=99.0, cope_blocks=4.5,
    hex={U.TEAL: M.NEUTRAL}, var=0.06,
)
BUDGET = 99999 if os.environ.get("L2DEV") else 6000


def build():
    U.finish_v3(U.build_house(NAME, CFG))


M.run(NAME, build, budget=BUDGET,
      feature="Belfry kiosk with a bronze bell on the +X/-Y roof corner; belfry arcade along the back +Y edge; the -X face is completely plain (kick alley side).",
      pivot="ground-level centre of the 18 x 18 collision footprint; walkable terrace top at Z 22 studs",
      sheet=((35, 18), (215, 18)))

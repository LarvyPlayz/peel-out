"""L2_House_B (slot House_E2: x 50..68, z -10..12, roof 24). The tall one: 22 (X) x 18 (Y) collision box, terrace at Z 24,
corner ashlar quoins, timber balcony on the second floor under its own curled coral canopy, timber door with a lantern,
rooftop hut on the back +X corner carrying a chimney with a curl cap. Front = -Y (faces the plaza, world west).
Material system v3 (l2_mat; S03_r1b second house + K4_r1): __Stucco walls; __StoneFace for the MODELLED honey base course,
quoins, voussoirs, sills, chimney, terrace slabs and the low chunky coping (S14 shows modelled blocks, so the Ashlar
texture would double the joints); __RoofTile porch canopy + hut roof (bowed ridge, curled cream tips in __Peel);
__Planks brackets, door, balcony; __TealWood shutters (neutral vertex ramp: that map ships its _Color);
__Leaf vines and flower-box leaves; __Glow panes and pods. Back and sides carry windows, boxes, chips and a lamp too."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C
import l2_house_util as U
import l2_mat as M

NAME = "L2_House_B"
OPEN = dict(sh="open", box=True, fl=2)   # pass 9: 2 blossoms + 2 leaves per box (the shared blossom costs 30 tris; 6k cap)
CFG = dict(
    W=22, D=18, R=24, seed=23,
    # H2: the hut is a little house: 10 x 9.5 (95 studs^2 = 24% of the 22 x 18 roof), back +X corner, bigger door
    hut=dict(sx=1, sy=1, w=10.0, d=9.5, h=6.8, rise=2.8, horn=2.6, tiles=3, rows=3, ov=1.6, sag=0.5, lift=0.9, sc=1.1,
             crest_sides=9, crest_r=(1.05, 0.45), door=(4.2, 6.2), door_planks=2, ww=3.6, wh=4.2),
    chimney=dict(x=9.4, y=7.6, z0=30.0, z1=36.0),
    quoins=True, quoin_h=4.9, base_h=2.6, quoin_proud=0.5,
    ramps={U.ASH: (-10, 27), U.BASE: (-6, 24), U.ST: (-14, 30)},   # walls peach-cream, mauve only at the foot (S03)
    door=dict(face="F", u=0.0, w=5.6, h=8.8, mat=U.TIM, lantern=1, n=0),
    balcony=dict(face="F", u0=-5.6, u1=5.6, z=13.2, proj=2.8, bal_gap=2.2, flowers=(-3.4, 3.0), curls=True),
    porches=[dict(face="F", u0=-5.9, u1=5.9, proj=3.6, zw=21.4, ze=19.3, tiles=3, rows=2, tip=1.7, tip_r0=1.25, tip_r1=0.45,
                  tip_n=10, tip_sides=8, brackets=())],   # C4 modelled scallop rows; H4 thick cream scrolls (8 sides: pass 9 budget)
    win={
        "F": [dict(u=0.0, z0=13.4, w=3.8, h=5.0, sh="none", box=False)],
        "R": [dict(u=0.5, z0=14.0, w=3.6, h=4.6, **OPEN), dict(u=-3.0, z0=4.2, w=3.4, h=4.4, sh="closed", box=False)],
        "L": [dict(u=0.0, z0=14.0, w=3.6, h=4.6, **OPEN), dict(u=2.5, z0=4.2, w=3.4, h=4.4, **OPEN)],
        "B": [dict(u=2.0, z0=4.0, w=3.6, h=5.0, **OPEN), dict(u=-4.5, z0=14.0, w=3.6, h=4.6, **OPEN)],
    },
    base_skip={"F": [(-3.9, 3.9)]},
    vines={"F": [(-7.0, 12.5, 5, 3)], "R": [(6.2, 11.0, 7, 3)], "B": [(7.5, 9.5, 9, 2)]},
    lamps=[("B", -8.0, 9.5), ("L", -6.0, 9.5)],
    flags=(0, 0), post_gap=99.0, cope_blocks=4.2,                       # no mid-run posts: one raised block per corner only
    corner=dict(w=2.1, h=1.75, cap=2.15, ch=0.6),      # low, chunky; the cap must stay outside the footprint
    # layout 2026-12-10: rim balustrade over E2_Parapet_E (back +Y edge = world east, x_b -11..3.6, R..R+3.5); the mesh
    # hut wall stands at x_b 1.05, so the end pier abuts it there; the -X/+Y corner block becomes the other end pier
    rails={"B": [(0.2, 11.0)]}, no_corner=((-1, 1),),
    hex={U.TEAL: M.NEUTRAL}, var=0.06,
)
BUDGET = 99999 if os.environ.get("L2DEV") else 6000


def build():
    U.finish_v3(U.build_house(NAME, CFG))


M.run(NAME, build, budget=BUDGET,
      feature="Rooftop hut + chimney on the back +X corner; balcony with coral canopy centred on the -Y front above the door.",
      pivot="ground-level centre of the 22 (X) x 18 (Y) collision footprint; walkable terrace top at Z 24 studs",
      sheet=((35, 18), (215, 18)))

"""L2_HR_RootCurl: one curled root tip poking from the paving (8 x 6 x 4 studs, <= 500 tris). Fat flared foot, rises,
arcs over and rolls into a tightening spiral (> 270 deg). Pivot bottom centre, the spiral faces front (Blender -Y)."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C
import l2_hra_util as U
import l2_mat as M

NAME = "L2_HR_RootCurl"

# Centre-line (local studs, x right, y up, z toward the back): foot below grade, rise, then the rolled tail.
FOOT = [(-3.6, -1.4, 0.0, 2.75), (-2.9, 0.7, 0.0, 2.0), (-1.7, 2.6, 0.0, 1.55), (0.0, 3.8, 0.0, 1.2), (1.6, 3.9, 0.0, 1.0)]
TAIL = dict(d=(1.0, -0.25, 0.0), R=1.35, turns=1.12, tighten=0.66, up=(0, -1, 0), n=16)
TIP_R = 0.32


def build():
    bm = bmesh.new()
    tail = U.curl_tail(Vector(FOOT[-1][:3]), **TAIL)
    r0 = FOOT[-1][3]
    ctrl = FOOT + [(*p, r0 + (TIP_R - r0) * ((i + 1) / len(tail)) ** 0.8) for i, p in enumerate(tail)]
    U.root_tube(bm, U.catmull(ctrl, step=0.75), sides=8, noise=0.06, bulge=0.04, twist=0.18, seed=4, sy=0.95)
    U.clip_keep(bm, 0.0, keep_above=True)
    ob = C.obj_from_bm(NAME, bm, [], sharp=24)
    C.fit(8, 6, 4)
    C.paint(ob, *U.BARK, ao=0.3)
    M.foot_stain(ob, height=1.5, amount=0.3)
    M.assign(ob, None, "Bark")


M.run(NAME, build, budget=500, feature="The spiral rolls clockwise seen from the front; the flared foot is on -X.",
      pivot="origin at bottom centre", sheet=((25, 12), (205, 12)))

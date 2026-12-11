"""CloudBank_A/B/C: flat-bottomed backdrop cloud banks (ref 02/05). Faceted union of 5-7 lobes clipped flat at z=0,
then split at 30% height: Top (cloud lit) and Under (lavender shade). Pivot bottom centre."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C

S = C.s
# lobes in studs: (x, y, z, radius, squash z); Blender -Y = Roblox +Z (front)
VARIANTS = [
    ("CloudBank_A", (120, 34, 80), 3, [(0, 0, 6, 24, 0.85), (-30, 8, 2, 19, 0.8), (31, -6, 2, 18, 0.8), (-50, -10, -2, 13, 0.8),
                                        (52, 10, -2, 12, 0.8), (8, 24, 0, 15, 0.8), (-12, -24, 0, 14, 0.8)],
     "Biggest lobe pair: tall dome at centre, smallest end puff at +X (x=52) sits toward -Z."),
    ("CloudBank_B", (80, 40, 60), 5, [(0, 0, 8, 21, 1.0), (-22, 6, 2, 15, 0.9), (23, -4, 0, 14, 0.9), (4, 18, -1, 13, 0.9),
                                       (-6, -18, -2, 12, 0.9)],
     "Tall single-dome bank; left (-X) shoulder lobe is higher than the right."),
    ("CloudBank_C", (160, 30, 90), 7, [(-8, 0, 4, 24, 0.75), (-40, 8, 1, 20, 0.7), (28, -6, 2, 21, 0.72), (-66, -6, -3, 14, 0.7),
                                        (64, 6, -3, 15, 0.7), (6, 28, -2, 15, 0.7), (-20, -28, -2, 14, 0.7)],
     "Long flat bank; main dome sits slightly toward -X of centre."),
]


def build_variant(name, size, seed, specs):
    top_m = C.material(name + "_Top", "#FEF2EC", rough=0.9, spec=0.2)
    under_m = C.material(name + "_Under", "#B5B3DA", rough=0.9, spec=0.2)
    bm = C.lobes([((S(x), S(y), S(z)), S(r), (1, 1, q)) for x, y, z, r, q in specs], subdiv=2, jitter=0.06, seed=seed, target=680)
    C.clip_below(bm, 0.0)
    zc = 0.3 * max(v.co.z for v in bm.verts)
    C.cut_z(bm, zc)
    under, top = C.split_faces(bm, lambda f: f.calc_center_median().z < zc)
    C.obj_from_bm(name + "_Top", top, [top_m], smooth=False)
    C.obj_from_bm(name + "_Under", under, [under_m], smooth=False)
    C.fit(*size)


for name, size, seed, specs, feature in VARIANTS:
    C.run(name, lambda: build_variant(name, size, seed, specs), budget=900, feature=feature,
          pivot="origin at bottom centre (flat underside at y=0)", el=12)

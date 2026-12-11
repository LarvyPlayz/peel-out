"""RoundTree_A/B: faceted lobed crown trees (ref 05, top-left). Crown = union of jittered lobes, split by facing:
up-facing facets -> CrownTop (leaf lit), the rest -> Crown (grass shade). Hex trunk with a flared foot. Pivot bottom centre."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
import common as C

S = C.s
VARIANTS = [
    ("RoundTree_A", (12, 16, 12), 21, 6.5, [(-2.5, 0.3, 8.6, 3.6), (2.6, -0.4, 8.9, 3.5), (-1.9, -0.6, 12.0, 3.4),
                                           (2.1, 0.4, 12.4, 3.4), (0.2, 1.4, 10.5, 3.2)],
     "Five-lobe crown; the back lobe bulges toward -Z (Blender +Y)."),
    ("RoundTree_B", (9, 15, 9), 34, 5.0, [(0, 0, 7.4, 4.2), (0.4, 0.3, 10.4, 4.0), (-0.2, -0.2, 12.9, 3.0)],
     "Narrow three-lobe stack; middle lobe sits slightly toward +X."),
]


def build_variant(name, size, seed, trunk_h, specs):
    trunk_m = C.material(name + "_Trunk", "#AB663B", rough=0.9)
    crown_m = C.material(name + "_Crown", "#6E9C44", rough=0.85)
    top_m = C.material(name + "_CrownTop", "#A8C843", rough=0.85)

    bm = bmesh.new()
    C.lathe(bm, [(0, 0), (S(1.7), 0), (S(1.15), S(1.1)), (S(0.95), S(trunk_h * 0.6)), (S(0.85), S(trunk_h))], seg=6)
    C.obj_from_bm(name + "_Trunk", bm, [trunk_m], smooth=False)

    bm = C.lobes([((S(x), S(y), S(z)), S(r), (1, 1, 1)) for x, y, z, r in specs], subdiv=2, jitter=0.09, seed=seed, target=600)
    top, crown = C.split_faces(bm, lambda f: f.normal.z > 0.35)
    C.obj_from_bm(name + "_Crown", crown, [crown_m], smooth=False)
    C.obj_from_bm(name + "_CrownTop", top, [top_m], smooth=False)
    C.fit(*size)


for name, size, seed, th, specs, feature in VARIANTS:
    C.run(name, lambda: build_variant(name, size, seed, th, specs), budget=700, feature=feature,
          pivot="origin at bottom centre (trunk foot)")

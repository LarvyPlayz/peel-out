"""WindowShuttered: arched stone-framed window, open teal plank shutters, terracotta flower box with leaves and pink
blooms (ref 06, top-left). Flat back plane at Blender y=0, faces Blender +Y. Pivot back-plane centre."""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
import common as C

S = C.s
NAME = "WindowShuttered"
P = C.prism
R = C.rect


def build():
    stone_m = C.material(NAME + "_Stone", "#F3E4C6", rough=0.85)
    shut_m = C.material(NAME + "_Shutters", "#3C918D", rough=0.7)
    pane_m = C.material(NAME + "_Pane", "#3B4656", rough=0.2, spec=0.6)
    box_m = C.material(NAME + "_Box", "#DB7542", rough=0.8)
    leaf_m = C.material(NAME + "_Leaves", "#6E9C44", rough=0.8)
    bloom_m = C.material(NAME + "_Blooms", "#FF9EC4", rough=0.6)

    # pane: rectangle + round head (centre z=1.1, r=1.45)
    bm = bmesh.new()
    arc = [(1.45 * math.cos(math.pi * k / 8), 1.1 + 1.45 * math.sin(math.pi * k / 8)) for k in range(9)]
    P(bm, [(-1.45, -2.2), (1.45, -2.2)] + arc, 0.0, 0.08)
    C.obj_from_bm(NAME + "_Pane", bm, [pane_m], smooth=False)

    # stone surround: jamb blocks, 5 voussoirs, sill, mullion cross
    bm = bmesh.new()
    for sx in (-1, 1):
        for z0, z1, w in ((-2.2, -0.6, 0.7), (-0.6, 1.1, 0.62)):
            P(bm, R(*sorted((sx * 1.45, sx * (1.45 + w))), z0, z1), 0.0, 0.34, inset=0.06)
    for k in range(5):
        a0, a1 = math.pi * k / 5, math.pi * (k + 1) / 5
        ro = 2.25 if k == 2 else 2.1
        P(bm, [(1.45 * math.cos(a0), 1.1 + 1.45 * math.sin(a0)), (ro * math.cos(a0), 1.1 + ro * math.sin(a0)),
               (ro * math.cos(a1), 1.1 + ro * math.sin(a1)), (1.45 * math.cos(a1), 1.1 + 1.45 * math.sin(a1))], 0.0, 0.36, inset=0.06)
    P(bm, R(-2.35, 2.35, -2.6, -2.2), 0.0, 0.42)
    P(bm, R(-0.09, 0.09, -2.2, 2.5), 0.0, 0.16)
    P(bm, R(-1.45, 1.45, 0.25, 0.43), 0.0, 0.16)
    C.obj_from_bm(NAME + "_Stone", bm, [stone_m], smooth=False)

    # shutters: three planks each (ragged tops) + two battens
    bm = bmesh.new()
    for sx in (-1, 1):
        for j, top in enumerate((2.05, 2.2, 2.1)):
            x0 = 2.25 + j * 0.5
            P(bm, R(*sorted((sx * x0, sx * (x0 + 0.48))), -2.15, top), 0.0, 0.2)
        for zb in (-1.3, 1.2):
            P(bm, R(*sorted((sx * 2.3, sx * 3.7)), zb - 0.18, zb + 0.18), 0.2, 0.28)
    C.obj_from_bm(NAME + "_Shutters", bm, [shut_m], smooth=False)

    # flower box (wider at the lip)
    bm = bmesh.new()
    P(bm, [(-2.25, -3.5), (2.25, -3.5), (2.5, -2.6), (-2.5, -2.6)], 0.0, 0.6)
    C.obj_from_bm(NAME + "_Box", bm, [box_m], smooth=False)

    bm = C.lobes([((S(x), S(0.32), S(-2.45)), S(0.55), (1, 0.5, 0.7)) for x in (-1.6, -0.55, 0.55, 1.6)],
                 subdiv=1, jitter=0.1, seed=3, target=90)
    C.obj_from_bm(NAME + "_Leaves", bm, [leaf_m], smooth=False)

    bm = bmesh.new()
    for x, z in ((-1.75, -2.05), (-0.95, -1.95), (0.05, -2.1), (0.95, -1.95), (1.8, -2.05)):
        C.add(bm, "cone", C.trs((S(x), S(0.45), S(z)), rot=(-math.pi / 2, 0, 0)), cap_ends=True, cap_tris=True,
              segments=5, radius1=S(0.3), radius2=0, depth=S(0.22))
    C.obj_from_bm(NAME + "_Blooms", bm, [bloom_m], smooth=False)
    C.fit(7.5, 7, 0.6, anchor=("c", "min", "c"))


C.run(NAME, build, budget=500, feature="Flower box hangs at the bottom (-Y in Roblox); everything stands proud toward Blender +Y.",
      pivot="origin at back-plane centre: flat back at Blender y=0 (Roblox z=0), window faces Blender +Y (Roblox -Z)", az=200)

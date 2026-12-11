"""HangingLantern (4B canon): six-sided timber lantern under a thick iron ring.
Origin = centre of the iron ring (Sway pivot). Hangs from y=0 down to y=-3.4 (tassel tip), 1.8 studs corner to corner."""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C

NAME = "HangingLantern"
S = C.s
HEX = 6


def hexp(bm, prof, mat=0):
    C.lathe(bm, [(S(r), S(z)) for r, z in prof], HEX, mat=mat)


def build():
    timber = C.material("Mat_LanternTimber", "#4A3525", rough=0.8)
    iron = C.material("Mat_LanternIron", "#3C3D42", rough=0.45, metal=0.7)
    tassel = C.material("Mat_LanternTassel", "#C8A878", rough=0.9)
    glass = C.material("Mat_LanternGlass", "#FFC966", rough=0.35)

    bm = bmesh.new()
    C.torus(bm, S(0.27), S(0.1), seg=16, sides=6, mat=1)          # hanging ring, hole along Y, centred on origin
    hexp(bm, [(0, -0.3), (0.2, -0.3), (0.2, -0.46), (0, -0.46)], mat=1)  # iron cap the ring passes through
    # roof: one faceted six-sided cone with a thick eave
    hexp(bm, [(0, -0.42), (0.3, -0.5), (0.87, -0.9), (0.9, -1.04), (0.78, -1.08), (0, -1.08)])
    # top and bottom timber bands
    hexp(bm, [(0, -1.06), (0.78, -1.06), (0.78, -1.24), (0, -1.24)])
    hexp(bm, [(0, -2.26), (0.8, -2.26), (0.8, -2.44), (0.5, -2.6), (0.28, -2.68), (0, -2.68)])
    # 6 sturdy corner ribs
    for k in range(HEX):
        a = 2 * math.pi * k / HEX
        C.add(bm, "cube", C.trs((S(0.62) * math.cos(a), S(0.62) * math.sin(a), S(-1.75)), (0, 0, a),
                                (S(0.17), S(0.17), S(1.1))), size=1)  # r 0.62: corners stay inside the bands' hex faces
    # tassel (~2x the old one): round bead cap, thin cord, knot band, then a flared skirt; tip at -3.4
    fringe = lambda p, k, i: p if i < 10 or k % 2 == 0 else p * Vector((0.8, 0.8, 1)) + Vector((0, 0, S(0.04)))
    C.lathe(bm, [(S(r), S(z)) for r, z in [(0, -2.64), (0.12, -2.66), (0.17, -2.72), (0.16, -2.8), (0.09, -2.86),
                                           (0.06, -2.92), (0.1, -2.95), (0.1, -3.0), (0.12, -3.06), (0.18, -3.2),
                                           (0.26, -3.36), (0.23, -3.4), (0, -3.37)]], 12, mat=2, warp=fringe)
    C.obj_from_bm(NAME + "_Frame", bm, [timber, iron, tassel], smooth=False)

    # Glass: hex core inset inside the ribs, panels flat, one colour (takes Neon in Roblox)
    bm = bmesh.new()
    hexp(bm, [(0, -1.22), (0.62, -1.22), (0.62, -2.28), (0, -2.28)])
    C.obj_from_bm(NAME + "_Glass", bm, [glass], smooth=False)


C.run(NAME, build, budget=1000,
      feature="Ring hole faces +/-Z (Roblox); hex corners point along +/-X.",
      pivot="origin at the centre of the top iron ring (Sway pivot); body hangs to y=-3.4 (tassel tip)")

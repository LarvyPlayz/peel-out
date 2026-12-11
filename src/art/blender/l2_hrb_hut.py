"""L2_HR_Hut (pass 5 rebuild, S01_r1 row 4 / S02_r1b): the little timber-framed treehouse hut on the lookout deck.
Fits the TreehouseHut slot of lobby2-collision.json exactly (7 X x 8 high x 6.5 deep, no scaling in Studio): a small
plank platform, cream stucco walls held in a Bark-post / Planks-beam frame with side braces, an arched plank door
and a shuttered glow window on the front (-Y), under a wide coral roof of modelled scallop rows (house-kit shell) with a
cream peel crest ending in horn curls, cream curls on the four eave corners and a bronze-capped lantern-pod hanging at
every corner. Pivot bottom centre (= deck top), front -Y. Materials via the house kit's v3 finish (House_B mapping)."""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Matrix
import common as C
import l2_mat as M
import l2_house_util as H

NAME = "L2_HR_Hut"
SLOT = (7.0, 6.5, 8.0)               # X, Y (depth), Z (height) studs: lobby2-collision.json TreehouseHut 7 x 8 x 6.5
BX, BY = 2.3, 1.85                   # body half sizes
Z0, ZE = 0.6, 4.4                    # platform top, wall top
V = H.V


def arch(x0, x1, z0, z1, n=5):
    r = (x1 - x0) / 2
    cx, zs = (x0 + x1) / 2, z1 - r
    return [(x0, z0), (x1, z0)] + [(cx + r * math.cos(math.pi * i / n), zs + r * math.sin(math.pi * i / n)) for i in range(n + 1)]


def build():
    bm, gb = H.newbm(), H.newbm()
    # plank platform: five chunky boards along X, the middle one a hair proud
    for k in range(5):
        y0 = -SLOT[1] / 2 + 0.05 + k * 1.28
        H.plate(bm, [(-3.45, y0), (3.45, y0), (3.45, y0 + 1.18), (-3.45, y0 + 1.18)], 0.0, Z0 + (0.06 if k == 2 else 0.0),
                mat=H.TIM, inset=0.14)
    # walls + frame: Bark corner posts (vertical), Planks sill / top plates, side braces
    H.vbar(bm, 0, 0, Z0, ZE, 2 * BX, 2 * BY, c=0.25, mat=H.ST)
    for sx in (-1, 1):
        for sy in (-1, 1):
            H.vbar(bm, sx * BX, sy * BY, Z0, ZE + 0.15, 0.6, 0.6, c=0.14, mat=H.BARK)
    for z in (Z0 + 0.25, ZE - 0.05):
        for sy in (-1, 1):
            H.octbar(bm, (-BX - 0.3, sy * (BY + 0.05), z), (BX + 0.3, sy * (BY + 0.05), z), 0.42, 0.5, mat=H.TIM)
        for sx in (-1, 1):
            H.octbar(bm, (sx * (BX + 0.05), -BY, z), (sx * (BX + 0.05), BY, z), 0.42, 0.5, mat=H.TIM)
    for sx in (-1, 1):
        H.octbar(bm, (sx * (BX + 0.08), -BY + 0.35, Z0 + 0.5), (sx * (BX + 0.08), BY - 0.35, ZE - 0.35), 0.3, 0.36, mat=H.TIM)
    # front (-Y): arched plank door left, shuttered glow window right
    with H.place((bm, gb), Matrix.Translation(V(0, -BY, 0) * H.S)):
        H.prism_y(bm, arch(-1.85, -0.15, Z0, Z0 + 3.0, 5), 0.02, -0.18, mat=H.TIM, inset=0.08)
        for x in (-1.45, -0.55):
            H.bar4(bm, (x, -0.22, Z0 + 0.1), (x, -0.22, Z0 + 2.3), 0.12, 0.1, mat=H.TIM, tint=False)
        H.bar4(bm, (-0.45, -0.3, Z0 + 1.4), (-0.45, -0.5, Z0 + 1.4), 0.22, 0.22, mat=H.BRZ, tint=False)   # handle
        H.prism_y(gb, arch(0.55, 1.75, Z0 + 1.3, Z0 + 2.9, 4), -0.02, -0.1, mat=0, tint=False)   # pane proud of the frame
        H.prism_y(bm, arch(0.4, 1.9, Z0 + 1.15, Z0 + 3.05, 4), 0.05, -0.04, mat=H.TIM, inset=0.0)
        H.bar4(bm, (1.15, -0.16, Z0 + 1.3), (1.15, -0.16, Z0 + 2.75), 0.12, 0.08, mat=H.TIM, tint=False)
        H.bar4(bm, (0.55, -0.16, Z0 + 2.1), (1.75, -0.16, Z0 + 2.1), 0.12, 0.08, mat=H.TIM, tint=False)
        for x0, x1 in ((-0.2, 0.35), (1.95, 2.5)):
            H.prism_y(bm, [(x0, Z0 + 1.2), (x1, Z0 + 1.2), (x1, Z0 + 2.75), (x0, Z0 + 2.75)], -0.05, -0.25, mat=H.TEAL)
        H.plate(bm, [(0.25, -0.45), (2.05, -0.45), (2.05, 0.0), (0.25, 0.0)], Z0 + 0.95, Z0 + 1.2, mat=H.TIM, inset=0.06)
    # roof: wide scallop shell (2 rows x 3 tiles a side), cream crest with horn curls, curls on the eave corners
    pts = H.shell(bm, -3.3, 3.3, 0.0, {-1: 2.75, 1: 2.75}, 6.5, ZE - 0.1, tiles=3, sag=0.5, lift=0.7, sc=0.5, th=0.7,
                  mat=H.ROOF2, p=1.4, rows=2)
    H.crest(bm, pts["ridge"], R=0.6, r_mid=0.38, r_tip=0.16, turns=0.85, n=8, mat=H.CREAM2, rise=0.12, sides=6)
    for sy in (-1, 1):
        for q, sx in zip(pts[sy], (-1, 1)):
            H.curl(bm, q + V(-sx * 0.3, -sy * 0.3, 0.05), (sx * 0.8, sy * 0.45, 0.55), 0.75, turns=0.82, r0=0.42, r1=0.16,
                   n=8, sides=6, mat=H.CREAM2)
            H.pod(bm, gb, (sx * 2.85, sy * 2.35, ZE - 0.15), r=0.42, h=0.95, chain=0.35, mat=H.BRZ)
    ob = H.finish(NAME, bm)
    glow = H.finish_glow(NAME + "_Glow", gb)
    lo, hi = C.bounds()
    print("hut natural size", [round((hi[i] - lo[i]) / C.STUD, 2) for i in range(3)])
    C.fit(SLOT[0], SLOT[2], SLOT[1], anchor=("c", "c", "min"))
    H.paint_all(ob, ramps={H.ST: (0.0, 6.0), H.ROOF2: (3.5, 8.0), H.LIP: (3.5, 8.0), H.TIM: (-1.0, 6.0), H.BARK: (-1.0, 6.0)},
                hexes={H.TEAL: M.NEUTRAL})
    H.finish_v3(ob, foot=1.2)
    lo, hi = C.bounds()
    size = [round((hi[i] - lo[i]) / C.STUD, 3) for i in range(3)]
    print("hut size", size, "slot", SLOT)
    assert all(abs(a - b) < 0.02 for a, b in zip(size, SLOT)), "hut does not fill the TreehouseHut slot"


if __name__ == "__main__":
    M.run(NAME, build, budget=3000, sheet=((35, 18), (215, 18)),
          feature="Door (left) and shuttered window (right) on the front, Blender -Y / Roblox +Z; fills the TreehouseHut "
                  "slot 7 x 8 x 6.5 exactly (place at the slot CFrame, bottom on the deck top).",
          pivot="bottom centre (slot centre - 4 in Y)")

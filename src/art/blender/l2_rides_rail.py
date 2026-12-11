"""Pass 14: Peel Rail (grind rail, tag GrindRail) props -- parkour-features.md §2, look ref refs/kit/S21_rides_kit.png
(Oracle fix: rail ends are scrolls curling DOWN and outward, nothing above the riding line).
  L2_Rail_12     12-stud straight module along Roblox +Z: rounded timber beam 0.9 x 0.9, polished bronze cap strip 0.5
                 wide on top (its top = the riding line, y 0), teal band ~1/3 of the side height on both sides (pass 15), half straps at both ends.
  L2_RailPost    timber post 3.0 tall on a stone foot, bronze saddle; pivot TOP centre (= rail underside, 0.9 below
                 the riding line). L2_RailPost_6: same, 6.0 tall.
  L2_RailEnd     end cap: 0.9 of beam then a timber scroll curling down / outward along +Z; pivot as the rail (joint,
                 top centre line). Turn 180 deg about Y for the start of a run.
L2_ONLY=Rail_12|RailPost|RailPost_6|RailEnd builds one."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
import common as C
import l2_stone_util as SU
import l2_stone_timber as T
import l2_rides_util as R
from l2_rides_util import STONE, WOOD, BRZ, POST, TEAL

BW, BH, CAPW, CAPH = 0.9, 0.78, 0.5, 0.2      # beam (under the cap) and cap; beam z -0.9 .. -0.12, cap -0.2 .. 0
BAND = (-0.72, -0.44)                          # teal "ride me" band (0.28 = ~1/3 of the 0.78 side), both beam sides
NO_TEAL_WEAR = (WOOD, BRZ)                     # pass 15: clean teal band (wear showed tan blotches at range)
BEAM_SEC = R.rounded_sec(BW, BH, 0.24, n=3)
CAP_SEC = [(0.25, -0.2), (0.25, -0.07), (0.16, -0.005), (0.06, 0.0), (-0.06, 0.0), (-0.16, -0.005), (-0.25, -0.07),
           (-0.25, -0.2)]
ZR = {WOOD: (-3.0, 1.5), BRZ: (-3.0, 1.5), TEAL: (-3.0, 1.5), POST: (-7.0, 1.0), STONE: (-7.0, -4.0)}


def beam(bm, y0, y1, straps=()):
    """Rail beam from y0 to y1 (y0 > y1, Blender -Y = Roblox +Z): timber, bronze cap, teal side bands, straps."""
    R.beam_y(bm, y0, y1, BEAM_SEC, -0.9 + BH / 2, WOOD)
    SU.loft(bm, [[(u, y, v) for u, v in CAP_SEC] for y in (y0, y1)], bevel=0.0, mat=BRZ)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.4, sx * 0.49))  # pass 15: wider band; the post saddle cheeks overlap its lower 0.14
        SU.box(bm, x0, x1, y1, y0, BAND[0], BAND[1], bevel=0.0, mat=TEAL)
    # shortcut: hidden TealWood sliver inside the bronze cap lifts the TealWood part's bbox top to y -0.01, so Roblox's
    # per-part texture anchor puts the band on clean plank, not the chipped seam row at the image top; drop it if the
    # TealWood texture loses its seam chips.
    ym = (y0 + y1) / 2
    SU.box(bm, -0.03, 0.03, ym - 0.05, ym + 0.05, -0.05, -0.01, bevel=0.0, mat=TEAL)
    for a, b, riv in straps:                   # bronze straps wrap sides and underside (never over the cap)
        SU.box(bm, -0.5, 0.5, min(a, b), max(a, b), -0.96, -0.17, bevel=0.0, mat=BRZ)
        if riv:
            for sx in (-1, 1):
                T.rivet(bm, (sx * 0.5, (a + b) / 2, -0.66), "+x" if sx > 0 else "-x", r=0.13)


def rail_12():
    bm = bmesh.new()
    beam(bm, 0.0, -12.0, straps=[(0.0, -0.25, False), (-5.75, -6.25, True), (-11.75, -12.0, False)])
    ob = R.obj("L2_Rail_12", bm, ZR, seed=12, wear=NO_TEAL_WEAR)
    top = max(v.co.z for v in ob.data.vertices) / C.STUD
    assert abs(top) < 1e-4, top
    R.check_mirror_x(ob)


def rail_post(h):
    def build():
        rng = random.Random(int(h * 10))
        bm = bmesh.new()
        SU.box(bm, -0.8, 0.8, -0.8, 0.8, -h, -h + 0.75, bevel=0.24, mat=STONE, chips=1, rng=rng)
        T.oct_post(bm, 0, 0, -h + 0.7, -0.22, 0.42, 0.4, ch=0.14, mat=POST)
        for z in ([-h + 0.95] + ([-h / 2] if h > 4 else [])):
            T.band(bm, 0, 0, z, z + 0.32, 0.5)
        # bronze saddle: base plate under the rail + two cheeks up the rail sides (below the teal band)
        SU.box(bm, -0.62, 0.62, -0.55, 0.55, -0.26, 0.0, bevel=0.05, mat=BRZ)
        for sx in (-1, 1):
            x0, x1 = sorted((sx * 0.46, sx * 0.6))
            SU.box(bm, x0, x1, -0.45, 0.45, -0.1, 0.32, bevel=0.03, mat=BRZ)
            T.rivet(bm, (sx * 0.6, 0, 0.12), "+x" if sx > 0 else "-x", r=0.12)
        name = "L2_RailPost" if h == 3.0 else f"L2_RailPost_{h:g}"
        ob = R.obj(name, bm, {STONE: (-h - 0.5, -h + 3), POST: (-h - 2, 1.5), BRZ: (-h - 1, 1.5)}, seed=int(h))
        R.check_mirror_x(ob)
    return build


def rail_end():
    bm = bmesh.new()
    beam(bm, 0.0, -0.9, straps=[(0.0, -0.25, False), (-0.62, -0.9, True)])
    # scroll: from the beam end it rolls outward (+Z Roblox) and down, then under, staying below the riding line
    SU.horn(bm, (0, -0.75, -0.53), (0, -1, -0.08), (0, 0, -1), 0.62, turns=0.88, r0=0.37, r1=0.15, sx=1.0, sy=1.15,
            sides=8, n=11, mat=WOOD, tighten=0.5)
    ob = R.obj("L2_RailEnd", bm, ZR, seed=13, wear=NO_TEAL_WEAR)
    top = max(v.co.z for v in ob.data.vertices) / C.STUD
    print(f"[rail-end] highest vertex z = {top:.3f} studs (riding line 0)")
    assert top < 1e-3, top
    R.check_mirror_x(ob)


PIV = "start end of the module, TOP centre line (the riding line): the top of the bronze cap is y 0"
if R.want("L2_Rail_12"):
    R.run("L2_Rail_12", rail_12, R.budget(2500),
          "12-stud rail module along +Z; ends flat so modules butt (a 0.5 strap shows at each joint).", PIV,
          sheet=((35, 16), (90, 6)), notes="riding line = local y 0 from z 0 to z 12; beam underside y -0.9")
for h in (3.0, 6.0):
    nm = "L2_RailPost" if h == 3.0 else "L2_RailPost_6"
    if R.want(nm):
        R.run(nm, rail_post(h), R.budget(1200), f"{h:g}-stud rail post on a stone foot; bronze saddle cradles the rail.",
              "TOP centre: where the rail underside sits (riding line = pivot + 0.9)", sheet=((35, 14), (125, 14)),
              notes=f"ground = local y -{h:g}; place at rail riding line - 0.9")
if R.want("L2_RailEnd"):
    R.run("L2_RailEnd", rail_end, R.budget(2500),
          "End cap: 0.9 of rail then a scroll curling down / outward along +Z; nothing above the riding line.", PIV,
          sheet=((35, 14), (90, 6)), notes="pivot = the joint; place at a module end facing out (rotate 180 for a start)")

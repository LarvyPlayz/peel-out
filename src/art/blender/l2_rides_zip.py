"""Pass 14: Kite Line (zipline, tag ZipLine) props -- parkour-features.md §1, look ref refs/kit/S21_rides_kit.png
(Oracle fix: the trolley's wheel block rides ON TOP of the rope, T-handle hanging below).
  L2_ZipMast      16-stud Bark post on the KiteMast plinth, two strap bands, crescent finial; 3-stud arm with a brace
                  along Roblox +Z at height 14, rope knot at its end. Pivot ground centre. Rope anchor (0, 14, 3).
  L2_ZipTrolley   MOVING part: wheel block (2 bronze wheels on the rope), spreader, two vertical ropes, solid-teal
                  grab bar (pass 18). Pivot on the rope axis at the block centre, rope along local Z. Bar centre (0, -4.22, 0).
  L2_ZipEndStop   timber A-frame 7 tall on two stone feet, bronze cap, rope tied at height 6 on the -Z side through a
                  coral / cream striped bumper. Pivot ground centre. Rope anchor (0, 6, -1.5).
  L2_ZipRope_8    8-stud twisted rope (dia 0.7, pass 15: one coral strand = candy twist) along +Z from the pivot (one end, section centre); tiles end to end.
L2_ONLY=ZipMast|ZipTrolley|ZipEndStop|ZipRope_8 builds one."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector
import common as C
import l2_stone_util as SU
import l2_stone_timber as T
import l2_rides_util as R
import l2_rides2_util as R2
from l2_rides_util import STONE, WOOD, ROPE, BRZ, POST, CREAM, HSTONE, CCOR, CTEAL, TEAL, TEALC, bar

HANDLE_DROP = 4.22      # pass 18: rope axis -> bar centre = Config.Rides.Zip.HangDrop 4.5 - 0.28 (hands above root)
SPREAD_Z = -1.2         # pass 18: the two ropes hang vertical from here down, 3.2 apart (clear a 3-wide head)
H, AZ, REACH = 16.0, 14.0, 3.0          # mast height, arm height, rope anchor out along Roblox +Z (Blender -Y)
ROPE_R = 0.2
SPAN_R = 0.35 / 1.08      # pass 15: span rope ZipRope_8 dia 0.7 across the lobes
SPAN_ROPE_R = 0.35        # pass 16: the span rope's outer radius (what the trolley must fit)


def zip_mast():
    rng = random.Random(16)
    bm = bmesh.new()
    R.plinth(bm, rng)
    w0, w1 = 0.8, 0.7
    T.oct_post(bm, 0, 0, 1.1, H, w0, w1, ch=0.24, mat=POST)
    R.bands(bm, H, [1.3, 7.0], w0, w1)
    for z in (1.55, 7.25):
        w = w0 + (w1 - w0) * z / H + 0.12
        for n, p in (("+x", (w, 0, z)), ("-x", (-w, 0, z)), ("+y", (0, w, z)), ("-y", (0, -w, z))):
            T.rivet(bm, p, n, r=0.17)
    # arm along -Y (Roblox +Z): collar, beam, brace, strap, up-curl stop at the end, rope knot at the anchor
    SU.box(bm, -0.85, 0.85, -0.85, 0.85, AZ - 0.6, AZ + 0.6, bevel=0.08, mat=BRZ)
    for x in (-0.45, 0.45):
        T.rivet(bm, (x, -0.85, AZ), "-y", r=0.16)
    bar(bm, (0, -0.6, AZ), (0, -REACH - 0.45, AZ), 0.75, 0.85, mat=WOOD)
    SU.horn(bm, (0, -REACH - 0.4, AZ), (0, -1, 0.05), (0, 0, 1), 0.7, turns=0.85, r0=0.44, r1=0.18, sides=8, n=10, mat=WOOD)
    bar(bm, (0, -0.55, AZ - 2.7), (0, -2.1, AZ - 0.35), 0.45, mat=WOOD, bevel=0.06)
    SU.box(bm, -0.5, 0.5, -2.35, -1.95, AZ - 0.55, AZ + 0.55, bevel=0.0, mat=BRZ)
    for y in (-REACH + 0.17, -REACH - 0.17):                 # two turns of the rope round the arm = the anchor
        R.ring(bm, (0, y, AZ), 0.56, 0.19, ROPE, axis="y", seg=10, sides=6)
    R.rope(bm, (0, -REACH, AZ - 0.55), (0, -REACH, AZ - 1.9), r=0.17)     # loose tail hanging straight down
    R.ring(bm, (0, -REACH, AZ - 1.95), 0.2, 0.13, ROPE, axis="z", seg=6, sides=4)
    # top: KiteMast bronze cap + the kit crescent (tips up, face along Roblox Z so the mast stays mirror-symmetric)
    SU.lathe(bm, [(0, H - 0.1), (0.75, H - 0.1), (0.8, H + 0.35), (0.5, H + 0.6), (0, H + 0.62)], 8, mat=BRZ,
             phase=math.pi / 8)
    R.crescent(bm, (0, 0, H + 0.5), 0.66, 0.8, plane="xz")
    ob = R.obj("L2_ZipMast", bm, {STONE: (-0.5, 3), HSTONE: (-0.5, 3), POST: (-H * 0.35, H + 2), WOOD: (-H * 0.3, H + 2),
                                  BRZ: (-H * 0.3, H + 3), CREAM: (H - 4, H + 6), ROPE: (AZ - 6, AZ + 4)}, seed=16)
    R.check_mirror_x(ob)


def zip_trolley():
    bm = bmesh.new()
    # pass 16 (R4): fitted to the 0.7 span rope (ZipRope_8, radius SPAN_ROPE_R): grooved wheels sit ON it, cheeks and
    # keel clear it (asserted below), axles run through the cheeks; pivot unchanged (rope axis at the block centre)
    rr = SPAN_ROPE_R
    zb, zt = -rr - 0.5, 1.0                  # block round the rope (rope axis z 0)
    wr, wz, wy = 0.58, rr + 0.4, 0.6        # wheel radius, axle height (groove bottom 0.01 over the rope top), spacing
    xi, xo = rr + 0.1, rr + 0.45             # cheek inner / outer face
    for sx in (-1, 1):                          # timber cheeks either side of the wheels
        x0, x1 = sorted((sx * xi, sx * xo))
        SU.box(bm, x0, x1, -1.2, 1.2, zb, zt, bevel=0.1, mat=WOOD)
        for y in (-wy, wy):                     # bronze strap plates carry the axles above the cheeks
            xa, xb = sorted((sx * xo, sx * (xo + 0.12)))
            SU.box(bm, xa, xb, y - 0.28, y + 0.28, zb - 0.05, wz + 0.14, bevel=0.03, mat=BRZ)
            T.rivet(bm, (sx * (xo + 0.12), y, wz), "+x" if sx > 0 else "-x", r=0.2)
            T.rivet(bm, (sx * (xo + 0.12), y, zb + 0.3), "+x" if sx > 0 else "-x", r=0.13)
    SU.box(bm, -0.2, 0.2, -1.2, 1.2, zb, -rr - 0.06, bevel=0.05, mat=WOOD)    # keel under the rope
    for y in (-wy, wy):                         # grooved bronze wheels (cradle the rope), axle along X
        groove = [(wz - math.sqrt((rr + 0.01) ** 2 - h * h), h) for h in (-0.3, -0.2, -0.1, 0.0, 0.1, 0.2, 0.3)]
        R.lathe_at(bm, [(0.14, -0.38), (wr, -0.38), (wr, -0.31)] + groove + [(wr, 0.31), (wr, 0.38), (0.14, 0.38)], 12, BRZ,
                   centre=(0, y, wz), axis="x", closed=True)
        R.lathe_at(bm, [(0, -xo - 0.1), (0.14, -xo - 0.1), (0.14, xo + 0.1), (0, xo + 0.1)], 6, BRZ, centre=(0, y, wz), axis="x")
    # pass 18: bronze straps under the cheeks carry a timber spreader at SPREAD_Z; two cream ropes hang vertical from
    # its ends, 3.2 apart, to the bronze caps of the teal grab bar (the kite's bar) along X
    zh = -HANDLE_DROP
    xe = (xi + xo) / 2
    for sx in (-1, 1):
        x0, x1 = sorted((sx * (xe - 0.12), sx * (xe + 0.12)))
        SU.box(bm, x0, x1, -0.3, 0.3, SPREAD_Z - 0.1, zb + 0.15, bevel=0.03, mat=BRZ)
        T.rivet(bm, (sx * (xe + 0.12), 0, zb - 0.1), "+x" if sx > 0 else "-x", r=0.11)
    bar(bm, (-1.95, 0, SPREAD_Z), (1.95, 0, SPREAD_Z), 0.34, 0.34, mat=WOOD, bevel=0.05)
    for sx in (-1, 1):
        R.ring(bm, (sx * 1.6, 0, SPREAD_Z), 0.25, 0.08, ROPE, axis="x", seg=8, sides=4)        # tie round the spreader
        R.rope(bm, (sx * 1.6, 0, SPREAD_Z - 0.22), (sx * 1.6, 0, zh + 0.2), r=0.11, step=0.6, sides=5)
    R2.grab_bar(bm, (0, 0, zh), "x", ties=None)
    ob = R.obj("L2_ZipTrolley", bm, {WOOD: (-4, 1.5), BRZ: (-5, 2), ROPE: (-5, 1), TEALC: (zh - 3, zh + 0.3)},
               seed=21)
    R.check_mirror_x(ob)
    near = [v.co / C.STUD for v in ob.data.vertices if abs(v.co.y / C.STUD) <= 1.3]
    gap = min((p.x ** 2 + p.z ** 2) ** 0.5 for p in near) - SPAN_ROPE_R
    print(f"[trolley] closest vertex to the rope surface: {gap:+.3f} studs (>= 0: nothing sinks into the 0.7 rope)")
    assert gap >= -1e-3, gap
    me = ob.data                                                     # head clearance: the ropes are vertical below SPREAD_Z
    rp = [me.vertices[i].co / C.STUD for p in me.polygons if p.material_index == ROPE for i in p.vertices]
    inner = min(abs(v.x) for v in rp if zh + 0.8 < v.z < SPREAD_Z - 0.4)
    tc = [me.vertices[i].co / C.STUD for p in me.polygons if p.material_index == TEALC for i in p.vertices]
    cz = (min(v.z for v in tc) + max(v.z for v in tc)) / 2
    print(f"[trolley] bar centre z {cz:+.4f} (HANDLE_DROP {HANDLE_DROP}); rope inner edge |x| >= {inner:.3f} below {SPREAD_Z}")
    assert abs(cz + HANDLE_DROP) < 1e-3 and inner >= 1.45, (cz, inner)


def zip_end_stop():
    rng = random.Random(7)
    bm = bmesh.new()
    xf, za = 2.4, 6.0
    for sx in (-1, 1):                          # two stone feet, legs, straps
        SU.box(bm, sx * xf - 0.85, sx * xf + 0.85, -1.05, 1.05, 0, 0.9, bevel=0.28, seg=2, mat=STONE, chips=1, rng=rng)
        bar(bm, (sx * xf, 0, 0.7), (sx * 0.5, 0, za + 0.3), 0.8, 0.8, mat=POST, bevel=0.1)
        t = 0.28
        p = Vector((sx * xf, 0, 0.7)).lerp(Vector((sx * 0.5, 0, za + 0.3)), t)
        bar(bm, p - Vector((sx * 0.08, 0, 0.22)), p + Vector((sx * 0.08, 0, 0.22)), 0.98, 0.98, mat=BRZ, bevel=0.0)
    bar(bm, (-1.85, 0, 2.6), (1.85, 0, 2.6), 0.6, 0.7, mat=WOOD)       # cross bar
    SU.box(bm, -0.95, 0.95, -0.8, 0.8, za - 0.55, za + 0.6, bevel=0.15, mat=WOOD)    # apex block
    SU.box(bm, -1.1, 1.1, -0.92, 0.92, za + 0.55, 7.0, bevel=0.12, mat=BRZ)          # bronze cap, top at 7
    for sx in (-1, 1):
        T.rivet(bm, (sx * 0.6, -0.92, za + 0.78), "-y", r=0.14)
        T.rivet(bm, (sx * 0.6, 0.92, za + 0.78), "+y", r=0.14)
    # tie beam out along Roblox -Z (Blender +Y), rope knot at the anchor, rope through the striped bumper
    bar(bm, (0, 0.6, za), (0, 2.0, za), 0.7, 0.8, mat=WOOD)
    SU.box(bm, -0.46, 0.46, 0.85, 1.1, za - 0.5, za + 0.5, bevel=0.0, mat=BRZ)
    for y in (1.36, 1.64):
        R.ring(bm, (0, y, za), 0.52, 0.19, ROPE, axis="y", seg=10, sides=6)
    R.rope(bm, (0, 2.0, za), (0, 6.0, za), r=0.2)
    y0, L, rr = 2.3, 3.0, 0.9
    cuts = [0.0, 0.45, 1.0, 1.5, 2.0, 2.55, 3.0]
    for i in range(len(cuts) - 1):
        a, b = cuts[i], cuts[i + 1]
        m = CCOR if i % 2 == 0 else CREAM
        if i == 0:
            prof = [(0.22, a), (0.62, a + 0.06), (0.84, a + 0.2), (rr, b)]
        elif i == len(cuts) - 2:
            prof = [(rr, a), (0.84, b - 0.2), (0.62, b - 0.06), (0.22, b)]
        else:
            prof = [(rr, a), (rr + 0.04, (a + b) / 2), (rr, b)]
        R.lathe_at(bm, prof, 12, m, centre=(0, y0, za), axis="y")
    for z in (0.0, L):                         # bronze end rings
        R.ring(bm, (0, y0 + z, za), 0.3, 0.09, BRZ, axis="y", seg=8, sides=4)
    ob = R.obj("L2_ZipEndStop", bm, {STONE: (-0.5, 3), POST: (-3, 9), WOOD: (-3, 9), BRZ: (-2, 9), ROPE: (2, 9),
                                     CCOR: (2, 9), CREAM: (2, 9)}, seed=7)
    R.check_mirror_x(ob)


def zip_rope():
    bm = bmesh.new()
    # pass 15: dia 0.7 (lobes ~0.75), cream + coral candy twist; 3 turns per 8 studs (64 x 16.875 = 1080) so it tiles
    R.rope(bm, (0, 0, 0), (0, -8.0, 0), r=SPAN_R, step=0.125, twist=16.875, lobe=0.08, sides=12, mat2=CCOR)
    ob = R.obj("L2_ZipRope_8", bm, {ROPE: (-4, 3), CCOR: (-4, 3)}, seed=3)
    d = max(v.co.x for v in ob.data.vertices) * 2 / C.STUD
    print(f"[rope] section width x {d:.3f} studs")
    assert abs(d - 0.7) < 0.03, d


R_ANCH = "rope anchor (0, 14, 3) Roblox local studs (the knot on the arm end); rope leaves along +Z"
if R.want("L2_ZipMast"):
    R.run("L2_ZipMast", zip_mast, R.budget(2500),
          "16-stud mast; 3-stud arm + brace along +Z at height 14; rope tied at the arm end. No step (decks in Studio).",
          "ground centre of the plinth (mast axis, y 0)", sheet=((35, 12), (215, 12)), notes=R_ANCH)
if R.want("L2_ZipTrolley"):
    R.run("L2_ZipTrolley", zip_trolley, R.budget(2000),
          "MOVING part. Wheel block rides ON the rope (wheels on top); a solid-teal grab bar (3.2, the kite's bar) hangs "
          "on two vertical cream ropes 3.2 apart below.",
          "rope axis at the wheel block centre; the rope runs along local Z through the pivot",
          sheet=((35, 14), (125, 14)),
          notes=f"bar centre (0, -{HANDLE_DROP:g}, 0) (= HangDrop 4.5 - 0.28); bar along local X, 3.2, dia 0.6; ropes "
                f"x +-1.6, vertical below y {SPREAD_Z}; grooved wheels sit on the rope top (rope dia 0.7, L2_ZipRope_8)")
if R.want("L2_ZipEndStop"):
    R.run("L2_ZipEndStop", zip_end_stop, R.budget(2500),
          "A-frame 7 tall, legs across X; rope tied at height 6 on the -Z side through a coral / cream bumper (dia 1.8 x 3).",
          "ground centre between the feet", sheet=((35, 14), (125, 14)),
          notes="rope anchor (0, 6, -1.5) Roblox local studs; bumper spans z -2.3 .. -5.3 round the rope")
if R.want("L2_ZipRope_8"):
    R.run("L2_ZipRope_8", zip_rope, R.budget(2000),
          "8-stud cream + coral candy-twist rope (dia 0.7) along +Z; tiles end to end (twist repeats every 8).",
          "one end, centre of the rope section; the rope runs to (0, 0, 8)", sheet=((90, 10), (35, 30)),
          notes="pitch / yaw the segment to follow the span; scale Z only for the last short piece")

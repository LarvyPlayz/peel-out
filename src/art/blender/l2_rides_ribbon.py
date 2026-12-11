"""Pass 14: Ribbon Post (corner swing, tag SwingPole) props -- parkour-features.md §3, look ref refs/kit/S21_rides_kit.png.
  L2_RibbonPost  festival post 12 tall (dia ~1.6, tapered Bark), round stone foot + plinth, bronze bands, crescent
                 finial; bronze bearing rings just below / above the swivel zone at height 10.5. Pivot ground centre.
  L2_RibbonArm   MOVING part: bronze swivel sleeve (inner dia 1.7) + timber arm ARM_LEN along Roblox +Z, bronze ball;
                 pass 18: two ropes from a bronze yoke down to a
                 solid-teal trapeze bar (3.2, along the arm) centred (0, -5.22, 7); coral and
                 cream ribbons (6 long) trailing toward -X: two waves, twist, taper, swallowtail end (pass 15). Pivot = post axis at arm height.
L2_ONLY=RibbonPost|RibbonArm builds one."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector
import common as C
import l2_stone_util as SU
import l2_stone_timber as T
import l2_rides_util as R
import l2_rides2_util as R2
from l2_rides_util import STONE, WOOD, ROPE, BRZ, POST, CREAM, HSTONE, CCOR, TEALC, bar

H, ARM_Z = 12.0, 10.5
ARM_LEN = 7.0           # = Config.Rides Radius (parkour-features.md §3: 7, unchanged on 2026-12-11)
BAR_DROP = 5.22         # pass 18: trapeze bar centre below the arm pivot (hands 0.28 above the root)
YOKE_Z = -0.62          # bronze yoke under the arm tip; the ropes hang from its ends, 3.2 apart


def swallowtail(bm, k, z0, ph, mat, L=6.0, w0=0.74, w1=0.5, notch=0.9, th=0.1, tip=0.0):
    """One festival ribbon from the arm end toward -X: centre line with two full side-to-side waves (growing toward the
    tip), a droop, a +-30 deg twist; width w0 -> w1 at the notch, then two pointed tails whose outer edges run on
    straight (the V-cut). Width is across the local `up` (vertical, twisted). tip > 0: blunt tips that wide (pass 16)."""
    def at(t):
        p = Vector((-0.25 - L * t, -ARM_LEN + 0.42 + 0.25 * k + 0.38 * math.sin(4 * math.pi * t + ph) * (0.15 + t),
                    z0 - 1.1 * t * t + 0.18 * math.sin(4 * math.pi * t + ph + 1.3) * t))
        b = 0.55 * math.sin(4 * math.pi * t + ph + 0.8) * t
        return p, Vector((0, math.sin(b), math.cos(b)))

    def sec(t, c, w):                           # 4-point section at t, centred c (offset along up), width w
        p, up = at(t)
        q, _ = at(min(t + 0.01, 1.0))
        o, _ = at(max(t - 0.01, 0.0))
        tt, u, r = R.frame(o, q, up)
        p = p + u * c
        w = max(w, 0.03) / 2
        return [tuple(p + u * w + r * th / 2), tuple(p - u * w + r * th / 2), tuple(p - u * w - r * th / 2),
                tuple(p + u * w - r * th / 2)]

    body = [notch * i / 20 for i in range(21)]
    SU.loft(bm, [sec(t, 0, w0 + (w1 - w0) * t / notch) for t in body], bevel=0.0, mat=mat)
    for sgn in (1, -1):                         # tails: outer edge stays at +-w1/2, inner edge runs out to it
        rings = []
        for i in range(6):
            f = i / 5
            t = notch + (1 - notch) * f
            w = w1 / 2 + (tip - w1 / 2) * f     # tail width: half the ribbon at the notch -> `tip` at the end
            rings.append(sec(t, sgn * (w1 / 2 - w / 2), w))
        SU.loft(bm, rings, bevel=0.0, mat=mat)


def ribbon_post():
    bm = bmesh.new()
    seg = 12
    SU.lathe(bm, [(0, 0), (1.9, 0), (1.95, 0.45), (1.75, 0.72), (0, 0.72)], seg, mat=STONE, phase=math.pi / seg)
    SU.lathe(bm, [(0, 0.68), (1.42, 0.68), (1.45, 1.2), (1.28, 1.38), (0, 1.38)], seg, mat=HSTONE, phase=math.pi / seg)
    r0, r1 = 0.82, 0.7
    rad = lambda z: r0 + (r1 - r0) * (z - 1.3) / (H - 1.3)
    SU.lathe(bm, [(r0, 1.3), (rad(6.0), 6.0), (r1, H)], 10, mat=POST)
    for z in (1.5, 6.0):                                  # bronze collar bands with four rivets
        r = rad(z) + 0.1
        SU.lathe(bm, [(r - 0.1, z), (r, z + 0.04), (r, z + 0.4), (r - 0.1, z + 0.44)], 12, mat=BRZ)
        for n, p in (("+x", (r, 0, z + 0.22)), ("-x", (-r, 0, z + 0.22)), ("+y", (0, r, z + 0.22)), ("-y", (0, -r, z + 0.22))):
            T.rivet(bm, p, n, r=0.14)
    for z0, z1 in ((ARM_Z - 0.85, ARM_Z - 0.55), (ARM_Z + 0.55, ARM_Z + 0.85)):   # bearing rings round the swivel zone
        SU.lathe(bm, [(rad(z0), z0), (1.02, z0 + 0.04), (1.02, z1 - 0.04), (rad(z1), z1)], 16, mat=BRZ)
    SU.lathe(bm, [(0, H - 0.1), (0.8, H - 0.1), (0.86, H + 0.35), (0.55, H + 0.6), (0, H + 0.62)], 10, mat=BRZ)
    R.crescent(bm, (0, 0, H + 0.5), 0.66, 0.8, plane="xz")
    ob = R.obj("L2_RibbonPost", bm, {STONE: (-0.5, 3), HSTONE: (-0.5, 3), POST: (-H * 0.35, H + 2), BRZ: (-H * 0.3, H + 3),
                                     CREAM: (H - 4, H + 6)}, seed=12)
    R.check_mirror_x(ob)


def ribbon_arm():
    bm = bmesh.new()
    # swivel sleeve round the post (inner r 0.85), four rivets, a socket block on the arm side
    SU.lathe(bm, [(0.85, -0.5), (1.08, -0.5), (1.15, -0.38), (1.15, 0.38), (1.08, 0.5), (0.85, 0.5)], 16, mat=BRZ,
             closed=True)
    for n, p in (("+x", (1.15, 0, 0)), ("-x", (-1.15, 0, 0)), ("+y", (0, 1.15, 0))):
        T.rivet(bm, p, n, r=0.15)
    SU.box(bm, -0.48, 0.48, -1.7, -1.0, -0.5, 0.5, bevel=0.08, mat=BRZ)
    for x in (-0.48, 0.48):
        T.rivet(bm, (x, -1.35, 0), "+x" if x > 0 else "-x", r=0.13)
    bar(bm, (0, -1.6, 0), (0, -ARM_LEN, 0), 0.62, 0.74, mat=WOOD, k=0.85)
    SU.box(bm, -0.38, 0.38, -4.45, -4.05, -0.42, 0.42, bevel=0.0, mat=BRZ)
    SU.box(bm, -0.36, 0.36, -ARM_LEN + 0.3, -ARM_LEN + 0.55, -0.4, 0.4, bevel=0.0, mat=BRZ)      # ribbon tie band
    R.lathe_at(bm, [(0, -0.5), (0.3, -0.42), (0.5, -0.1), (0.48, 0.2), (0.3, 0.42), (0, 0.5)], 10, BRZ,
               centre=(0, -ARM_LEN - 0.3, 0), axis="y")                                            # end ball
    # pass 18: trapeze. A bronze yoke along the arm under its tip (two hangers), two cream ropes hanging vertical
    # from its ends (3.2 apart) to the bronze caps of the teal grab bar (the kite's bar), bar along the arm
    zb, yc = -BAR_DROP, -ARM_LEN
    SU.box(bm, -0.14, 0.14, yc - 1.8, yc + 1.8, YOKE_Z - 0.14, YOKE_Z + 0.14, bevel=0.03, mat=BRZ)
    SU.box(bm, -0.4, 0.4, yc + 1.25, yc + 1.55, YOKE_Z - 0.16, 0.42, bevel=0.0, mat=BRZ)          # clamp round the arm
    SU.box(bm, -0.14, 0.14, yc + 0.3, yc + 0.55, YOKE_Z, -0.38, bevel=0.0, mat=BRZ)                # hanger under the tie band
    for sy in (-1, 1):
        y = yc + sy * 1.6
        R.ring(bm, (0, y, YOKE_Z), 0.24, 0.08, ROPE, axis="y", seg=8, sides=4)                  # tie round the yoke
        R.rope(bm, (0, y, YOKE_Z - 0.2), (0, y, zb + 0.2), r=0.11, step=0.6, sides=5)
    R2.grab_bar(bm, (0, yc, zb), "y", ties=None)
    # two ribbons tied at the arm end, trailing toward -X: two full waves + a twist along the length, tapered, with a
    # swallowtail (V-cut) end (pass 15)
    for k, (m, z0, ph) in enumerate(((CCOR, 0.0, 0.0), (CREAM, -0.8, 1.9))):
        swallowtail(bm, k, z0, ph, m, w1=0.56, notch=0.95, tip=0.16)   # pass 16 (R2b): shallow V, wide tips
    ob = R.obj("L2_RibbonArm", bm, {WOOD: (-4, 1.5), BRZ: (-6, 2), ROPE: (-6, 1), TEALC: (zb - 3, zb + 0.3), CCOR: (-4, 1),
                                    CREAM: (-4, 1)}, seed=33)
    me = ob.data
    tc = [me.vertices[i].co / C.STUD for p in me.polygons if p.material_index == TEALC for i in p.vertices]
    lo = [min(v[a] for v in tc) for a in range(3)]
    hi = [max(v[a] for v in tc) for a in range(3)]
    c = [(l + h) / 2 for l, h in zip(lo, hi)]
    print(f"[bar] teal bar centre ({c[0]:+.4f}, {c[1]:+.4f}, {c[2]:+.4f}) Blender studs, extent along the arm {hi[1] - lo[1]:.3f}")
    assert abs(c[0]) < 1e-3 and abs(c[1] + ARM_LEN) < 1e-3 and abs(c[2] + BAR_DROP) < 1e-3, c
    assert hi[1] - lo[1] > 2.8 and hi[0] - lo[0] < 0.7, (lo, hi)

if R.want("L2_RibbonPost"):
    R.run("L2_RibbonPost", ribbon_post, R.budget(1200),
          "12-stud festival post; the arm's swivel sleeve sits between the bronze bearing rings at height 10.5.",
          "ground centre of the foot (post axis, y 0)", sheet=((35, 12), (215, 12)),
          notes="arm pivot = (0, 10.5, 0): place L2_RibbonArm there; clear swivel zone y 9.95 .. 11.05")
if R.want("L2_RibbonArm"):
    R.run("L2_RibbonArm", ribbon_arm, R.budget(2000),
          f"MOVING part: swivel sleeve + {ARM_LEN:g}-stud arm along +Z, a solid-teal trapeze bar (3.2, along the arm) on "
          "two cream ropes from a bronze yoke, coral / cream ribbons "
          "trailing toward -X.", "post axis at arm height (0, 0, 0); rotate about local Y",
          sheet=((35, 14), (125, 14)), notes=f"bar centre (0, -{BAR_DROP:g}, {ARM_LEN:g}); bar along local Z (the arm), 3.2, dia 0.6; ropes at "
                f"z {ARM_LEN - 1.6:g} / {ARM_LEN + 1.6:g}; sleeve inner dia 1.7")

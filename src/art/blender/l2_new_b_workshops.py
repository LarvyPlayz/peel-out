"""L2_Workshop_A (slot Workshop W2_Body + WorkshopRoof W2_Roof) and L2_Workshop_B (W1_Body + W1_Roof, with the covered
pier runway W1_Roof continues over the pier deck). Kite Pier long-eaved kite workshops (S18_kite_pier_kit_r1 rows 1-2),
built with the house kit (l2_house_util.build_house: stucco walls, honey base course + quoins, moulded cornice +
parapet blocks, arched shuttered windows, vines) plus pass-11b dress: a timber eave beam under the cornice with bronze
straps and scroll curls, an arched teal double door with bronze rings, kites and cloth rolls leaning on the front.

Collision (lobby2-collision.json, yaw 0, Roblox x east / z south):
  W2: body x 110..154, z -110..-98, y -4..20; roof slab y 20..22 (same footprint). Pier ground top y 2.
      Front (south, Blender -Y) carries the Ledge_1..3 climb (x 119..129 / 131..141 / 143..153, tops 10.2 / 13.9 / 17.6)
      and the HandCart (x 112..117): kept clear (check_clear); the parapet is open above Ledge_3 (the roof entry).
  W1: body x 120..132, z -70.5..-51, y -4..18; roof slab y 18..20 over z -70.5..-32: the last 19 studs are a covered
      runway over PierDeck (x 120..132) on timber trestles whose posts stand just outside the deck (x +-6.1..7.6).
      Runway end is open (launch hoop at z -29.5 kept clear); the back parapet is open where the monkey bars drop in.
Pivot: centre of the BODY footprint at the pier-ground top (Roblox y 2); the collision body runs 6 studs further down
(buried). Walkable roof top = Blender Z R (A: 20, B: 18) = Roblox y 22 / 20. L2_ONLY=A|B builds one."""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Vector, Matrix
import common as C
import l2_mat as M
import l2_house_util as U
import l2_new_b_util as NB

OPEN = dict(sh="open", box=True, fl=2)
SHUT = dict(sh="closed", box=False)


def ramps(R):
    r = {U.AMBER: (0, 30), U.ST: (-14, R + 6), U.BASE: (-6, R), U.ASH: (-10, R + 3), U.TIM: (-4, R + 6),
         U.TEAL: (0, R + 2), U.PAVE: (R - 10, R + 4), U.COPE: (R - 26, R + 2.5), U.MOON: (R - 2, R + 6),
         U.BARK: (-8, R + 2), U.BRZ: (-4, R + 4), U.CREAM: (-2, 8), U.CORAL_C: (-2, 8), U.CANV_T: (-2, 8)}
    return r


def teal_door(bm, cfg, face, u, w=5.6, h=8.8):
    """Arched teal double door with bronze ring pulls and strap hinges (front frame of `face`)."""
    G = (bm, U.newbm())
    with U.place(G, U.face_matrix(face, cfg["W"], cfg["D"], 0.05)):
        U.door(bm, G[1], u, w, h, U.TEAL, 1, 7, planks=2, reach=0.4, pod_scale=0.6)
        for sx in (-1, 1):
            cx = u + sx * 0.75
            pts = [Vector((cx + 0.42 * math.sin(a), -0.38, 4.0 - 0.42 * math.cos(a))) for a in
                   [2 * math.pi * k / 6 for k in range(7)]]
            U.tube(bm, pts, [0.17] * 7, 4, U.BRZ, smooth=False)
            for z in (1.7, 5.4):
                U.bar4(bm, (u + sx * 0.4, -0.32, z), (u + sx * (w / 2 - 0.35), -0.32, z), 0.45, 0.3, mat=U.BRZ, tint=False)
    G[1].free()


def dress_ob(name, R, fn):
    bm = U.newbm()
    fn(bm)
    ob = U.finish(name, bm)
    U.paint_all(ob, ramps(R), var=0.06, hexes={U.TEAL: M.NEUTRAL, U.CORAL_C: M.NEUTRAL, U.CANV_T: M.NEUTRAL})
    U.finish_v3(ob, soft=(U.CREAM, U.CREAM2, U.MOON))
    U.report(ob)
    return ob


def finish_house(name, cfg):
    ob = U.build_house(name, cfg)
    return ob


# ---------------------------------------------------------------- Workshop A (W2: 44 x 12, roof 20 above the ground)
A = dict(
    W=44, D=12, R=20, seed=21,
    quoins=True, quoin_h=4.9, base_h=2.6, quoin_proud=0.5,
    flags=(6, 2), cope_blocks=4.4, post_gap=11.0,
    corner=dict(w=2.1, h=1.75, cap=2.15, ch=0.6),
    base_skip={"F": [(0.3, 7.7)]},
    win={
        "F": [dict(u=-17.4, z0=9.6, w=3.2, h=4.4, **SHUT), dict(u=-8.0, z0=14.0, w=3.2, h=4.2, **SHUT),
              dict(u=4.0, z0=13.2, w=3.0, h=4.0, **SHUT), dict(u=14.2, z0=8.4, w=3.0, h=4.2, **SHUT),
              dict(u=17.4, z0=5.2, w=3.4, h=4.6, **OPEN)],
        "B": [dict(u=-15.5, z0=10.6, w=3.4, h=4.8, **OPEN), dict(u=-5.0, z0=10.6, w=3.4, h=4.8, **SHUT),
              dict(u=5.5, z0=10.6, w=3.4, h=4.8, **OPEN), dict(u=16.0, z0=10.6, w=3.4, h=4.8, **SHUT),
              dict(u=0.0, z0=3.6, w=3.4, h=4.6, **OPEN)],
        "R": [dict(u=0.0, z0=10.4, w=3.4, h=4.8, **OPEN)],
        "L": [dict(u=0.0, z0=10.4, w=3.4, h=4.8, **SHUT)],
    },
    vines={"F": [(21.7, 10.6, 5, 3), (-11.6, 5.4, 2, 2)], "B": [(-10.0, 15.0, 3, 3), (20.5, 13.5, 6, 2)],
           "L": [(3.8, 12.5, 7, 2)]},
    chips={"F": [(-13.5, 4.6, 1.3), (11.0, 15.6, 1.0), (-3.2, 16.4, 1.1)], "B": [(-9.5, 5.8, 1.3), (10.5, 15.8, 1.1)]},
    hex={U.TEAL: M.NEUTRAL}, var=0.06,
)
# keep-clear boxes (Blender studs): standing room over the three ledges and the hand cart (the W2 climb), > 0.65 off the wall
A_CLEAR = [(-13.3, -2.7, -9.4, -6.65, 6.4, 13.2), (-1.3, 9.3, -9.4, -6.65, 10.1, 16.9), (10.7, 21.3, -9.4, -6.65, 13.8, 20.6),
           (-20.3, -14.7, -11.4, -6.65, -0.1, 9.8)]


def build_a():
    name = "L2_Workshop_A"
    cfg = A
    R, W, D = cfg["R"], cfg["W"], cfg["D"]
    ob = finish_house(name, cfg)
    # roof entry over Ledge_3: no parapet blocks / posts on the front edge between x 10.4 and 21.6
    n = NB.drop_islands(ob, lambda co: min(c.y for c in co) < -D / 2 - 0.05 and max(c.y for c in co) < -D / 2 + 0.01
                        and min(c.z for c in co) > R - 0.35 and max(c.x for c in co) > 10.4 and min(c.x for c in co) < 21.6)
    print("[A] parapet faces dropped over Ledge_3:", n)
    U.finish_v3(ob, soft=(U.CREAM, U.CREAM2, U.MOON))

    def dress(bm):
        with U.place((bm,), U.face_matrix("F", W, D, 0.05)):
            NB.eave_beam(bm, -W / 2 - 1.2, 9.4, R - 2.15, cr=(1.25, 0))                   # stops short of the Ledge_3 standing room
            NB.kite(bm, -2.0, h=6.0, w=3.8, out=1.8, roll=5.0)
            NB.kite(bm, -7.0, h=5.2, w=3.3, out=1.6, roll=-8.0, mat=(U.CANV_T, U.CORAL_C), tail=False)
            NB.cloth_rack(bm, 10.4, 14.4, y=-1.55)
        with U.place((bm,), U.face_matrix("B", W, D, 0.05)):
            NB.eave_beam(bm, -W / 2 - 1.2, W / 2 + 1.2, R - 2.15)
        teal_door(bm, cfg, "F", 4.0)
    dress_ob(name + "_Dress", R, dress)
    U.record_hooks(name)
    NB.check_clear(A_CLEAR, name + " ledge / cart climb")


# ---------------------------------------------------------------- Workshop B (W1: 12 x 19.5, roof 18, + 19-stud runway)
B = dict(
    W=12, D=19.5, R=18, seed=23,
    quoins=True, quoin_h=4.9, base_h=2.6, quoin_proud=0.5,
    flags=(2, 3), cope_blocks=4.2, post_gap=11.0, no_corner=((-1, -1), (1, -1)),
    corner=dict(w=2.1, h=1.75, cap=2.15, ch=0.6),
    base_skip={"F": [(-4.1, 4.1)]},
    win={
        "F": [dict(u=0.0, z0=11.0, w=3.0, h=3.6, sh="open", box=False)],
        "L": [dict(u=-4.6, z0=9.6, w=3.4, h=4.8, **OPEN), dict(u=4.6, z0=9.6, w=3.4, h=4.8, **SHUT)],
        "R": [dict(u=-4.6, z0=9.6, w=3.4, h=4.8, **SHUT), dict(u=4.6, z0=9.6, w=3.4, h=4.8, **OPEN)],
        "B": [dict(u=0.0, z0=9.6, w=3.4, h=4.8, **OPEN)],
    },
    vines={"L": [(0.2, 13.0, 3, 3)], "B": [(-4.2, 12.0, 4, 2)], "R": [(-8.4, 11.0, 5, 2)]},
    hex={U.TEAL: M.NEUTRAL}, var=0.06,
)
RUN_Y0, RUN_Y1 = -28.75, -9.75          # runway over the pier deck (Roblox z -32 .. -51)
POST_X, BEAM_X = 6.85, 6.65
BENTS = (-15.6, -22.1, -27.9)
B_CLEAR = [(-6.0, 6.0, RUN_Y0, RUN_Y1 - 2.6, 0.0, 7.5),            # pier deck under the runway (2.6 by the wall for props)
           (-6.0, 6.0, RUN_Y0, RUN_Y1, 18.15, 21.0),                  # walkable runway top
           (-5.6, 5.6, -32.0, -30.5, 15.5, 25.5)]                     # launch hoop ring at Roblox z -29.5


def build_b():
    name = "L2_Workshop_B"
    cfg = B
    R, W, D = cfg["R"], cfg["W"], cfg["D"]
    ob = finish_house(name, cfg)
    # the roof runs on as the runway: no parapet on the front edge; back parapet open where the monkey bars drop in
    n1 = NB.drop_islands(ob, lambda co: max(c.y for c in co) < -D / 2 + 0.01 and min(c.z for c in co) > R - 1.4)
    n2 = NB.drop_islands(ob, lambda co: min(c.y for c in co) > D / 2 - 0.01 and min(c.z for c in co) > R - 0.35
                         and max(c.x for c in co) > -4.2 and min(c.x for c in co) < 4.2)
    print("[B] parapet faces dropped: front", n1, "back", n2)
    U.finish_v3(ob, soft=(U.CREAM, U.CREAM2, U.MOON))

    def dress(bm):
        zb = R - 2.15
        # runway slab + flagstones (top R+0.1, as the house terrace), open end with a cornice under the edge
        U.plate(bm, [(-W / 2 - 0.05, RUN_Y0), (W / 2 + 0.05, RUN_Y0), (W / 2 + 0.05, RUN_Y1 - 0.02), (-W / 2 - 0.05, RUN_Y1 - 0.02)],
                R - 1.35, R - 0.05, U.COPE, 0.0)
        for i in range(2):
            for j in range(4):
                xa, xb = -W / 2 + 0.35 + (W - 0.7) * i / 2, -W / 2 + 0.35 + (W - 0.7) * (i + 1) / 2
                ya, yb = RUN_Y0 + 0.35 + (RUN_Y1 - RUN_Y0 - 0.35) * j / 4, RUN_Y0 + 0.35 + (RUN_Y1 - RUN_Y0 - 0.35) * (j + 1) / 4
                U.plate(bm, [(xa + 0.12, ya + 0.12), (xb - 0.12, ya + 0.12), (xb - 0.12, yb - 0.12), (xa + 0.12, yb - 0.12)],
                        R - 0.05, R + 0.1, U.PAVE, 0.12)
        U.pbar(bm, (W / 2 + 1.4, RUN_Y0, R), (-W / 2 - 1.4, RUN_Y0, R), U.CORNICE, U.COPE)   # out = -Y
        for sx in (-1, 1):
            NB.runway_parapet(bm, sx * (W / 2 + 0.05), RUN_Y0, -D / 2 - 0.8, R, sx, cornice_end=-D / 2)
            # one eave beam from the back corner along the house and the whole runway, scroll at both ends
            x = sx * BEAM_X
            U.octbar(bm, (x, D / 2 + 1.0, zb), (x, RUN_Y0 + 0.5, zb), 1.3, 1.45, c=0.32, mat=U.TIM)
            for y in [D / 2 - 0.3 - 4.3 * k for k in range(9)]:
                U.bar4(bm, (x, y - 0.22, zb), (x, y + 0.22, zb), 1.52, 1.67, mat=U.BRZ)
            U.curl(bm, (x, D / 2 + 0.9, zb), (0, 1, -0.15), 1.25, turns=0.85, r0=0.72, r1=0.24, n=10, sides=8, mat=U.TIM,
                   up=(0, 0, -1))
            U.curl(bm, (x, RUN_Y0 + 0.6, zb), (0, -1, -0.15), 0.95, turns=0.85, r0=0.72, r1=0.24, n=10, sides=8, mat=U.TIM,
                   up=(0, 0, -1))
        # trestle bents: Bark posts outside the deck, stone feet below the deck, collars, cross beam, knee braces
        for k, y in enumerate(BENTS):
            U.bar4(bm, (-POST_X - 0.6, y, zb + 0.1), (POST_X + 0.6, y, zb + 0.1), 1.2, 1.3, mat=U.TIM)
            for sx in (-1, 1):
                x = sx * POST_X
                U.vbar(bm, x, y, 0.0, 1.1, 1.6, 1.6, c=0.3, mat=U.ASH)        # stone foot on the deck edge beam
                U.octbar(bm, (x, y, 1.0), (x, y, zb - 0.6), 1.4, 1.4, c=0.34, mat=U.BARK, up=(0, 1, 0), k=0.9)
                for z0 in (1.6, zb - 1.6):
                    U.vbar(bm, x, y, z0, z0 + 0.55, 1.6, 1.6, c=0.28, mat=U.BRZ)
                for dy in ((-1, 1) if k < 2 else (1,)):
                    U.bar4(bm, (x, y + dy * 0.6, zb - 4.4), (x, y + dy * 3.1, zb - 0.8), 0.7, 0.7, mat=U.TIM, up=(1, 0, 0))
        for y in BENTS[:2]:
            U.lantern_hook(bm, (0, y, zb - 0.55), f"runway_{y:g}", 0.85, tags=3)
        # end wall under the runway: teal double door, kites by the door, cloth rolls on the west side
        teal_door(bm, cfg, "F", 0.0, w=5.8, h=9.0)
        with U.place((bm,), U.face_matrix("F", W, D, 0.05)):
            NB.kite(bm, -4.75, h=5.6, w=2.6, out=1.6, roll=-5.0, tail=False)
        with U.place((bm,), U.face_matrix("R", W, D, 0.05)):
            NB.kite(bm, 1.4, h=5.6, w=3.4, out=1.7, roll=6.0, mat=(U.CANV_T, U.CORAL_C))
        with U.place((bm,), U.face_matrix("L", W, D, 0.05)):
            NB.cloth_rack(bm, 2.4, 6.6, y=-1.55)
            NB.kite(bm, -1.6, h=6.0, w=3.8, out=1.8, roll=4.0)
    dress_ob(name + "_Dress", R, dress)
    U.record_hooks(name)
    NB.check_clear(B_CLEAR, name + " runway / deck / hoop")


SETS = {"A": ("L2_Workshop_A", build_a, A, "44 x 12 kite workshop, front (-Y = Roblox south) carries the Ledge_1..3 "
                                         "climb (kept clear) and the teal door at x +4; parapet open above Ledge_3."),
        "B": ("L2_Workshop_B", build_b, B, "12 x 19.5 kite workshop; its roof runs on 19 studs toward -Y (Roblox south) "
                                         "as a covered runway over the pier deck on timber trestles; teal door on the -Y end wall.")}
for key, (name, fn, cfg, feature) in SETS.items():
    if os.environ.get("L2_ONLY", key) != key:
        continue
    NB.run(name, fn, budget=NB.budget(6000), feature=feature,
           pivot=f"centre of the body collision footprint at the pier-ground top (Roblox y 2); walkable roof top Z {cfg['R']} "
                 f"(= Roblox y {cfg['R'] + 2}); collision body continues 6 studs below (buried)",
           sheet=((35, 18), (215, 18)))

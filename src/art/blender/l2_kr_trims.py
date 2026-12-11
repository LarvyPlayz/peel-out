"""Pass 19: Kite Run kit B trims (docs/art-revamp2/kiterun-art-plan.md; look KR1_kiterun_start_paintover_r1.png).
Small instanced pieces that dress the greybox Parts (sizes independent of the layout). Wall frame: wall plane y = 0,
OUT = -Y (Roblox local +Z after the importer yaw), along = +X, up = +Z. All sizes in studs.
  L2_KR_Quoin_12       honey quoin strip round an OUTSIDE corner (building in x <= 0, y >= 0), 12 tall, 4 courses
                       of 3 alternating long / short, 0.35 proud. Pivot: corner line at the strip bottom.
  L2_KR_Coping_12      flat stone coping, 12 along +X in 3 blocks, 1.6 wide (1.2 over the roof, 0.4 overhang), top z 0,
                       rounded nose + drip. Pivot: roof edge line (wall plane, z 0) at the start end.
  L2_KR_Coping_Corner  mitred outside corner: covers x -1.2..0.4, y -0.4..1.2. Pivot: the corner point (z 0).
  L2_KR_Window         arched window stick-on (Workshop_A window: honey surround + sill, timber muntins, open teal
                       shutters, __Glow pane), 5.0 x 6.3, shutters 8.8 wide, <= 0.6 proud. Pivot: opening centre.
  L2_KR_Door           teal double door in a honey voussoir arch, bronze rings + strap hinges, one stone step.
                       Pivot: ground at the threshold centre on the wall plane (step bottom).
  L2_KR_LampBracket    bronze scroll bracket, 2.2 out of the wall, hook ring under the tip. Pivot: wall plane at the
                       arm root; anchor = hook point (L2_HangingPod top pivot).
  L2_KR_DeckEdge_12    pier deck fascia, 12 along +X, 2.2 tall, 1.0 thick (out -Y), rounded top edge, bronze strap
                       plates at x 3 / 9 (every 6 across butted pieces). Pivot: deck edge line at the deck top, start end.
  L2_KR_DeckScroll     carved volute ending a fascia at a deck corner (+X end), 1.0 thick, symmetric through its
                       thickness (bronze boss both faces) so the left end is the same mesh turned 180 deg.
  L2_KR_PierFoot       stone foot of a round post dia 3.4: lavender lower course 5.2 + pink upper course 4.4, 2.4 tall.
  L2_KR_PierCapital    bracket fan (4 curved timber knees) from the dia 3.4 post to the deck underside, 6 across,
                       3.4 tall, bronze collar over the post joint. Pivot: top centre (deck underside z 0).
Run: <blender> -b --factory-startup --python-exit-code 1 -P src/art/blender/l2_kr_trims.py   (L2_ONLY=KR_Door etc.)"""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, Matrix
import common as C
import l2_mat as M
import l2_house_util as U
import l2_stone_util as SU
import l2_stone_timber as T
import l2_new_b_timber as TB
import l2_kr_util as K
from l2_kr_util import STONE, WOOD, BRZ, POST, CREAM, LAV, PINK

S = C.STUD
ROT90 = Matrix.Rotation(math.radians(90), 4, "Z")


def rb(x, y, z):
    """Blender studs -> Roblox local studs (after the importer's 180-degree yaw)."""
    return f"({x:g}, {z:g}, {-y + 0.0:g})"


# ---------------------------------------------------------------- 1. quoin strip
Q_H, Q_N, Q_LONG, Q_SHORT, Q_PROUD, Q_GAP = 12.0, 4, 2.9, 1.8, 0.35, 0.14


def quoin():
    bm = U.newbm()
    hc = Q_H / Q_N
    for k in range(Q_N):
        z0, z1 = k * hc + Q_GAP / 2, (k + 1) * hc - Q_GAP / 2
        # the long block wraps the corner (its end shows 0.6 on the other face); the short one butts behind it
        long_a = k % 2 == 0
        with U.place((bm,), Matrix.Identity(4)):            # face A: wall y = 0, out -Y, building toward -X
            if long_a:
                U.stone(bm, -Q_LONG, Q_PROUD, z0, z1, Q_PROUD, 0.2, U.ASH)
            else:
                U.stone(bm, -0.33 - Q_SHORT, -0.33, z0, z1, Q_PROUD, 0.2, U.ASH)
        with U.place((bm,), ROT90):                          # face B: wall x = 0, out +X, building toward +Y
            if long_a:
                U.stone(bm, 0.33, 0.33 + Q_SHORT, z0, z1, Q_PROUD, 0.2, U.ASH)
            else:
                U.stone(bm, -Q_PROUD, Q_LONG, z0, z1, Q_PROUD, 0.2, U.ASH)
    K.house_obj("L2_KR_Quoin_12", bm, {U.ASH: (-40, 30)})


# ---------------------------------------------------------------- 2. coping
# section (out, z): 1.2 over the roof, 0.4 overhang, rounded nose, soffit with a drip lip; top flat at z 0
# round 2: 1.4 deep face (round 1's 0.86 read as a hairline next to KR1's chunky coping band)
COPE_SEC = [(-1.2, -1.42), (-0.05, -1.42), (-0.05, -1.24), (0.15, -1.24), (0.21, -1.44), (0.33, -1.42), (0.4, -1.2),
            (0.4, -0.27), (0.33, -0.09), (0.17, 0.0), (-1.2, 0.0)]
COPE_Z = {PINK: (-8, 6)}


def coping_run():
    bm = bmesh.new()
    for i in range(4):                                  # 4 blocks of 3 (KR1 rhythm), V joints from the bevel
        u0, u1 = 3 * i + 0.06, 3 * (i + 1) - 0.06
        SU.loft(bm, [[(u, -o, z) for o, z in COPE_SEC] for u in (u0, u1)], bevel=0.12, mat=PINK)
    K.timber_obj("L2_KR_Coping_12", bm, COPE_Z, seed=12, foot=0)


def coping_corner():
    bm = bmesh.new()
    # face A part: from x -1.2 to the mitre line x = -y; face B part (out +X): from y 1.2 back to the same mitre
    SU.loft(bm, [[(-1.2 + 0.05, -o, z) for o, z in COPE_SEC], [(o, -o, z) for o, z in COPE_SEC]], bevel=0.12, mat=PINK)
    SU.loft(bm, [[(o, -o, z) for o, z in COPE_SEC], [(o, 1.2 - 0.05, z) for o, z in COPE_SEC]], bevel=0.12, mat=PINK)
    K.timber_obj("L2_KR_Coping_Corner", bm, COPE_Z, seed=13, foot=0)


# ---------------------------------------------------------------- 3. window
WIN_W, WIN_H = 3.2, 4.6


def window():
    bm, gbm = U.newbm(), U.newbm()
    U.window(bm, gbm, 0.0, -WIN_H / 2, WIN_W, WIN_H, "open", box=False, seed=7)
    ob = K.house_obj("L2_KR_Window", bm, {U.ASH: (-9, 6), U.TIM: (-6, 6), U.TEAL: (-5, 6)}, gbm=gbm)
    print("[window] verts clamped to 0.6 proud:", K.clamp_out(ob, 0.6))


# ---------------------------------------------------------------- 4. door
DOOR_W, DOOR_H, STEP = 4.6, 7.8, 0.45


def door():
    bm, gbm = U.newbm(), U.newbm()
    r = DOOR_W / 2
    with U.place((bm, gbm), Matrix.Translation(Vector((0, 0, STEP)) * S)):
        U.door(bm, gbm, 0.0, DOOR_W, DOOR_H, U.TEAL, lantern=0, n=7, planks=2)
        for sx in (-1, 1):                    # bronze ring pulls + strap hinges (Workshop teal_door)
            cx, zr = sx * 0.62, DOOR_H * 0.46
            pts = [Vector((cx + 0.4 * math.sin(a), -0.38, zr - 0.4 * math.cos(a))) for a in [2 * math.pi * k / 6 for k in range(7)]]
            U.tube(bm, pts, [0.16] * 7, 4, U.BRZ, smooth=False)
            for z in (1.5, DOOR_H - r - 0.9):
                U.bar4(bm, (sx * 0.35, -0.32, z), (sx * (r - 0.3), -0.32, z), 0.42, 0.3, mat=U.BRZ, tint=False)
    # one stone step: top = threshold (STEP), 0.8 proud, pillowed top
    U.plate(bm, [(-r - 1.5, -0.8), (r + 1.5, -0.8), (r + 1.5, 0.25), (-r - 1.5, 0.25)], 0.0, STEP, U.ASH, 0.14)
    gbm.free()
    K.house_obj("L2_KR_Door", bm, {U.ASH: (-3, 11), U.TIM: (0, 11), U.TEAL: (0, 11), U.BRZ: (0, 11)})


# ---------------------------------------------------------------- 5. lamp bracket
HOOK = (0.0, -1.95, -0.62)     # pod top pivot (studs, Blender)


def lamp_bracket():
    bm = bmesh.new()
    SU.box(bm, -0.42, 0.42, -0.22, 0.2, -2.3, 0.75, bevel=0.1, mat=BRZ)                 # wall plate
    for z in (0.4, -1.95):
        T.rivet(bm, (0, -0.22, z), "-y", r=0.17)
    TB.tube(bm, [(0, 0.0, 0.0), (0, -0.8, 0.02), (0, -1.6, 0.0)], [0.2, 0.18, 0.15], BRZ, sides=6)   # arm
    SU.horn(bm, Vector((0, -1.6, 0.0)), (0, -1, 0), (0, 0, 1), 0.36, turns=0.85, r0=0.15, r1=0.07, sides=6, n=9, mat=BRZ)
    # lower C-brace from under the arm back to the wall, ending in a small peel curl against the plate
    brace = [(0, -1.45, -0.12), (0, -1.25, -0.6), (0, -0.92, -1.0), (0, -0.55, -1.35), (0, -0.28, -1.7)]
    TB.tube(bm, brace, [0.12, 0.13, 0.13, 0.12, 0.11], BRZ, sides=6)
    SU.horn(bm, Vector(brace[-1]), (0, 0.3, -1), (0, -1, 0), 0.3, turns=0.8, r0=0.11, r1=0.05, sides=5, n=7, mat=BRZ)
    # root curl rising over the arm (the peel-curl crest of the kit)
    SU.horn(bm, Vector((0, -0.25, 0.12)), (0, -0.35, 1), (0, -1, 0), 0.32, turns=0.8, r0=0.12, r1=0.05, sides=5, n=7, mat=BRZ)
    # hook: drop from the arm + ring
    TB.tube(bm, [(0, HOOK[1], -0.05), (0, HOOK[1], HOOK[2] + 0.36)], [0.07, 0.07], BRZ, sides=4)
    K.ring(bm, (0, HOOK[1], HOOK[2] + 0.2), 0.2, 0.06, BRZ, axis="x", seg=8, sides=4)
    K.timber_obj("L2_KR_LampBracket", bm, {BRZ: (-3, 1.5)}, seed=5, foot=0)


# ---------------------------------------------------------------- 6. deck edge beam
EDGE_L, EDGE_H, EDGE_T, EDGE_R = 12.0, 2.2, 1.0, 0.45


def edge_section():
    """(y, z) section of the fascia: back on the deck side face (y 0), front y -1.0, rounded top-front edge."""
    c = (-EDGE_T + EDGE_R, -EDGE_R)
    arc = [(c[0] + EDGE_R * math.cos(math.radians(a)), c[1] + EDGE_R * math.sin(math.radians(a))) for a in (180, 150, 120, 90)]
    return [(0.0, -EDGE_H), (-EDGE_T + 0.16, -EDGE_H), (-EDGE_T, -EDGE_H + 0.16)] + arc + [(0.0, 0.0)]


def strap(bm, u):
    """Bronze strap plate on the fascia front + one big rivet (KR1)."""
    SU.box(bm, u - 0.55, u + 0.55, -EDGE_T - 0.14, -EDGE_T + 0.05, -EDGE_H - 0.12, -0.3, bevel=0.05, mat=BRZ)
    SU.box(bm, u - 0.55, u + 0.55, -EDGE_T + 0.3, -EDGE_T - 0.14, -0.3, -0.12, bevel=0.04, mat=BRZ)   # lip onto the round
    T.rivet(bm, (u, -EDGE_T - 0.14, -EDGE_H / 2 - 0.15), "-y", r=0.28)


EDGE_Z = {WOOD: (-9, 1.5), BRZ: (-9, 2.0)}


def deck_edge():
    bm = bmesh.new()
    sec = edge_section()
    SU.loft(bm, [[(u, y, z) for y, z in sec] for u in (0.02, EDGE_L - 0.02)], bevel=0.1, mat=WOOD)
    for u in (3.0, 9.0):
        strap(bm, u)
    K.timber_obj("L2_KR_DeckEdge_12", bm, EDGE_Z, seed=6, foot=0)


# ---------------------------------------------------------------- 7. deck scroll (volute)
SC_C, SC_R = (1.45, -1.55), 1.55


def scroll_outline():
    """Union of the beam neck (x 0..1.45, z -2.2..0) and the volute disc: convex outline in (x, z)."""
    cx, cz = SC_C
    a_end = -180 + math.degrees(math.asin((EDGE_H + cz) / SC_R))      # where the disc meets the neck bottom z -2.2
    pts = [(0.0, 0.0)]
    n = 12
    for i in range(n + 1):
        a = math.radians(90 + (a_end - 90) * i / n)
        pts.append((cx + SC_R * math.cos(a), cz + SC_R * math.sin(a)))
    pts.append((0.0, -EDGE_H))
    return pts


def deck_scroll():
    bm = bmesh.new()
    cx, cz = SC_C
    SU.prism_xz(bm, scroll_outline(), -EDGE_T, 0.0, bevel=0.2, mat=WOOD)
    for y, sgn in ((-EDGE_T, -1), (0.0, 1)):            # same carving both faces: left end = this mesh turned 180 deg
        pts = []
        turns, m = 1.15, 16
        for i in range(m + 1):
            t = i / m
            a = math.radians(100 - 360 * turns * t)
            r = 1.12 - 0.62 * t
            pts.append((cx + r * math.cos(a), y, cz + r * math.sin(a)))
        TB.tube(bm, pts, [0.16 - 0.05 * i / m for i in range(m + 1)], WOOD, sides=6)
        K.lathe_y(bm, [(0, 0), (0.5, 0), (0.48, 0.12), (0.32, 0.26), (0, 0.31)], 10, BRZ, (cx, y, cz), sign=sgn)
    K.timber_obj("L2_KR_DeckScroll", bm, EDGE_Z, seed=7, foot=0)


# ---------------------------------------------------------------- 8. pier foot
def pinwheel(bm, half, hole, z0, z1, mat, rng, bevel=0.25):
    """Four blocks laid as a pinwheel round a central hole: a square course `2 * half` across."""
    g = 0.05
    for (x0, x1, y0, y1) in ((-half, hole, -half, -hole), (hole, half, -half, hole), (-hole, half, hole, half),
                             (-half, -hole, -hole, half)):
        SU.box(bm, x0 + g, x1 - g, y0 + g, y1 - g, z0, z1, bevel=bevel, seg=2, mat=mat, chips=1, rng=rng)


def pier_foot():
    rng = random.Random(19)
    bm = bmesh.new()
    pinwheel(bm, 2.6, 0.6, 0.0, 1.05, LAV, rng, bevel=0.28)
    pinwheel(bm, 2.2, 0.5, 1.0, 2.4, PINK, rng, bevel=0.3)
    K.timber_obj("L2_KR_PierFoot", bm, {PINK: (-2.0, 4.0), LAV: (-1.6, 2.6)}, seed=8, foot=1.2)


# ---------------------------------------------------------------- 9. pier capital
CAP_H, POST_R = 3.4, 1.7


def pier_capital():
    bm = bmesh.new()
    top = -0.05                                        # just under the deck underside (no coplanar faces)
    SU.lathe(bm, [(POST_R, -CAP_H), (POST_R, top - 0.8)], 12, mat=POST, phase=math.pi / 12)
    SU.box(bm, -2.2, 2.2, -2.2, 2.2, top - 1.0, top, bevel=0.22, mat=WOOD)       # cap block
    zb = -CAP_H + 0.55
    # round 2: the knee flares from low down (round 1 hugged the post and vanished at 30 studs)
    cove = [(POST_R + 1.3 * t ** 1.6, zb + (top - zb) * t) for t in (0, 0.2, 0.4, 0.6, 0.8, 1.0)]
    prof = [(1.45, zb)] + cove + [(1.45, top)]
    for k in range(4):                                  # four knees in the X / Y planes
        c, s_ = math.cos(math.pi / 2 * k), math.sin(math.pi / 2 * k)
        ring = lambda w: [(r * c - w * s_, r * s_ + w * c, z) for r, z in prof]
        SU.loft(bm, [ring(-0.6), ring(0.6)], bevel=0.14, mat=WOOD)
    # bronze collar over the post joint (post ends at -3.4) + four rivets
    SU.lathe(bm, [(POST_R - 0.06, -CAP_H - 0.12), (POST_R + 0.2, -CAP_H - 0.08), (POST_R + 0.22, zb + 0.02),
                  (POST_R - 0.06, zb + 0.05)], 12, mat=BRZ, phase=math.pi / 12, closed=True)
    for n, (x, y) in (("+x", (1, 0)), ("-x", (-1, 0)), ("+y", (0, 1)), ("-y", (0, -1))):
        rr = POST_R + 0.22
        T.rivet(bm, (x * rr, y * rr, (-CAP_H + zb) / 2), n, r=0.15)
    K.timber_obj("L2_KR_PierCapital", bm, {WOOD: (-6, 1.5), POST: (-6, 1.5), BRZ: (-6, 2.0)}, seed=9, foot=0)


# ---------------------------------------------------------------- jobs
WALL = "wall plane, OUT = local +Z, along = local +X, up = +Y"
JOBS = [
    ("L2_KR_Quoin_12", quoin, 1200, "Honey quoin strip, 4 courses of 3 (long / short alternating) round an outside corner; "
     "12 tall, stacks every 12.",
     "corner line at the strip bottom",
     f"Pivot = outside corner line, strip bottom. Building occupies local x <= 0 and z <= 0 (Roblox): face A = local +Z face "
     f"(runs toward -X), face B = local +X face (runs toward -Z). Stack instances every 12 (top/bottom joints on the 12 grid; "
     f"course 0 is long on face A, so stacked pieces keep alternating). 0.35 proud."),
    ("L2_KR_Coping_12", coping_run, 1200, "Flat stone coping, 3 blocks of 4 along +X; top flush at y 0; 0.4 overhang.",
     "roof edge line (wall plane, y 0), start end",
     f"{WALL}. Spans local x 0..12, roof side local z -1.2..0, overhang local z 0..0.4; top y 0, bottom -1.44. Butts end to "
     f"end. Fill each wall's run between corners (wall length - 2.4) with round(len / 12) pieces scaled along X (StoneFace is "
     f"joint-free: scaling only stretches block length; keep 0.85..1.2)."),
    ("L2_KR_Coping_Corner", coping_corner, 1200, "Mitred outside-corner coping block.",
     "the corner point (roof edge line meets the next wall), y 0",
     f"Same frame as the Coping_12 run it ENDS: covers local x -1.2..0.4, local z -0.4..1.2 (the next wall turns toward "
     f"local -Z with its outside at local +X). The run before it ends at local x -1.2; the next wall's run starts 1.2 past "
     f"the corner."),
    ("L2_KR_Window", window, 1200, "Arched window: honey surround + sill, cream timber muntins, open teal shutters, glow pane.",
     "centre of the opening on the wall plane",
     f"{WALL}. Surround 5.0 wide x 6.3 (local y -3.1..3.2), shutters 8.8 wide; <= 0.6 proud; back 0.25 into the wall. "
     f"__Glow = Neon #FFC48E."),
    ("L2_KR_Door", door, 1200, "Teal double door in a honey voussoir arch, bronze rings + strap hinges, one stone step.",
     "ground under the threshold centre on the wall plane (step bottom)",
     f"{WALL}. Step 7.6 wide, 0.45 tall, 0.8 proud; doorway from y 0.45; arch 7.0 wide x {DOOR_H + 1.2 + STEP:g} tall. "
     f"__Glow = none (door shut)."),
    ("L2_KR_LampBracket", lamp_bracket, 1200, "Bronze scroll bracket, 2.2 out of the wall, hook ring under the tip.",
     "wall plane at the bracket arm root",
     f"{WALL}. Anchor hook = {rb(*HOOK)} (Roblox local): L2_HangingPod's top pivot goes here (scale 0.55; tags Sway, "
     f"GlowBreathe)."),
    ("L2_KR_DeckEdge_12", deck_edge, 1200, "Pier deck fascia 12 x 2.2 x 1.0, rounded top edge, bronze straps at x 3 / 9.",
     "deck edge line at the deck top (y 0), start end",
     f"Beam along local +X 0..12, hangs on the deck side face: thickness local z 0..1.0 (OUT = +Z), y -2.2..0 (top flush "
     f"with the deck top). Butts end to end; straps every 6 across pieces. Planks grain restarts at each 12 joint (12 is "
     f"not a multiple of the 8-stud Planks repeat): the joint groove hides it. Scale X to fit a side (0.85..1.2)."),
    ("L2_KR_DeckScroll", deck_scroll, 1200, "Carved timber volute (about 3 across, 1.0 thick) with a bronze boss, "
     "ending a fascia at a deck corner.",
     "where it butts the beam: deck edge line, deck top (y 0)",
     "Right end (beam runs toward local +X): same frame as the beam, pivot at the beam's end; the volute spans local x "
     "-0.1..3.0, y -3.1..0, z 0..1.0. Left end: the same mesh yawed 180 deg about the pivot, then moved 1.0 along the "
     "beam's OUT (it is symmetric through its thickness, boss on both faces). The side beam's end butts its back face."),
    ("L2_KR_PierFoot", pier_foot, 1200, "Stone foot of a dia 3.4 post: lavender pinwheel course 5.2 + pink course 4.4, "
     "2.4 tall.", "ground centre",
     "Pivot = ground / waterline centre. Top at y 2.4: the round Bark post (dia 3.4) starts there."),
    ("L2_KR_PierCapital", pier_capital, 1200, "Bracket fan under a deck: four curved timber knees 6 across, cap block 4.0, "
     "bronze collar, 3.4 tall.", "top centre (deck underside, y 0)",
     "Pivot = top centre at the deck underside (mesh top y -0.05). The dia 3.4 post ends at y -3.4 (the collar covers "
     "y -3.52..-2.8). Knees point along local +-X / +-Z: align with the deck edges."),
]

for name, fn, bud, feature, pivot, notes in JOBS:
    if not K.want(name):
        continue
    K.run(name, fn, K.budget(bud), feature, pivot, notes)

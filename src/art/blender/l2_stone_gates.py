"""L2_GrandGate, L2_SmallGate, L2_GateLantern (stone family, sheet S04 top right / K3).
Honey-ashlar arch of chamfered voussoirs on stepped plinths; the keystone ends in a hook ring for a separate swinging
L2_HangingPod (pass 6, lantern-hooks.json); the crown is a
pair of thick peel-cream wings sweeping out over the jambs and curling up and inward at their tips, plus (GrandGate) a
pair of crescents rising from the centre and curling back in. Broad steps in front.
Pivot bottom-centre (terrace top), front = Blender -Y (Roblox +Z after import).
Footprints (lobby2-build-notes.md): GrandGate posts 5x24x5 at x +-10.5 (opening 16 x 18); SmallGate posts 3x14x3 at
x +-6.5 (opening 10 x 12). Jamb masonry wraps the posts 0.2-0.3 outside; opening faces are flush with the post faces."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C
import l2_stone_util as U
import l2_mat as M

STONE, HORN, WOOD, CAP, BRONZE = 0, 1, 2, 3, 4

GRAND = dict(
    name="L2_GrandGate", budget=6000, size=(32, 32, 8.2), v3=True,   # material system v3 (l2_mat)
    half_open=8.0, post_out=13.0, post_d=2.5, post_h=24.0,  # collision posts x 8..13, y +-2.5, h 24
    wrap=0.2, spring=10.0, voussoir=3.6, n_vous=9,
    plinth=(1.7, 2.6), plinth_out=(1.8, 1.0), plinth_d=(1.1, 0.7),
    courses=(2.6, 5.4, 7.7, 9.1), step_rise=0.4, steps=3, tread=0.75,
    wing=dict(z=26.5, lead=9.6, drop=0.06, radius=4.3, turns=0.66, r0=1.8, r1=0.42, sy=1.3, n=13, pw=2.6, sag=0.7,
              swell=0.22),
    crescent=dict(x=1.8, z=27.6, lean=0.75, radius=2.6, turns=0.5, r0=1.45, r1=0.3, sy=1.0, n=11),
    pod=dict(r=1.7, h=3.9),
)
SMALL = dict(
    name="L2_SmallGate", budget=5000, size=(17, 17, 5),
    half_open=5.0, post_out=8.0, post_d=1.5, post_h=14.0,   # collision posts x 5..8, y +-1.5, h 14
    wrap=0.2, spring=7.0, voussoir=2.5, n_vous=7, arc_sub=2, bands=1, split_courses=False, step_split=False,
    plinth=(1.2, 1.9), plinth_out=(0.5, 0.25), plinth_d=(0.45, 0.25),
    courses=(1.9, 4.0, 6.1), step_rise=0.4, steps=2, tread=0.55,
    wing=dict(z=15.0, lead=4.6, drop=0.2, radius=2.1, turns=0.62, r0=1.45, r1=0.15, sy=1.15, n=9, pw=1.5, sag=0.5),
    crescent=None,
    pod=dict(r=0.95, h=2.4),
)


def gate(P):
    v3 = P.get("v3", False)
    SEG = 2 if v3 else 1                       # rounder 0.3-0.5 chamfers on the v3 gate
    HS = 12 if v3 else 6                       # horn sides: 12 = smooth under l2_mat.soften

    def build():
        rng = random.Random(7)
        crng = random.Random(19)
        bm = bmesh.new()
        ch = lambda p_: dict(chips=1, rng=crng) if (v3 and crng.random() < p_) else {}
        hw, xo, D = P["half_open"], P["post_out"] + P["wrap"], P["post_d"] + 0.3
        zs, R0 = P["spring"], P["half_open"]
        R1 = R0 + P["voussoir"]
        top = P["post_h"] + 0.25                                  # spandrel top: covers the post tops
        pz0, pz1 = P["plinth"]
        po0, po1 = P["plinth_out"]
        pd0, pd1 = P["plinth_d"]
        n = P["n_vous"]
        half_slot = 90.0 / n                                      # keystone slot = middle voussoir's angle span
        kx = R1 * math.sin(math.radians(half_slot)) + 0.15
        for sg in (-1, 1):
            X = lambda x: sg * x

            def sbox(x0, x1, *a, **k):
                lo, hi = sorted((X(x0), X(x1)))
                return U.box(bm, lo, hi, *a, **k)

            def sprism(poly, y0, y1, **k):
                poly = [(X(x), z) for x, z in poly]
                return U.prism_xz(bm, poly if sg > 0 else poly[::-1], y0, y1, **k)
            # stepped plinths (outward and front/back only: nothing may stick into the walkway)
            sbox(hw, xo + po0, -D - pd0, D + pd0, 0, pz0, bevel=0.35, mat=STONE, seg=SEG)
            sbox(hw, xo + po1, -D - pd1, D + pd1, pz0, pz1, bevel=0.3, mat=STONE, seg=SEG, **ch(0.6))
            cs = P["courses"]
            for i in range(len(cs) - 1):
                z0, z1 = cs[i], cs[i + 1]
                if i % 2 == 0 or not P.get("split_courses", True):
                    sbox(hw, xo, -D, D, z0, z1, bevel=0.4, mat=STONE, wonk=0.08, rng=rng, seg=SEG)
                else:
                    xm = hw + (xo - hw) * rng.uniform(0.42, 0.58)
                    sbox(hw, xm, -D, D, z0, z1, bevel=0.4, mat=STONE, wonk=0.06, rng=rng, seg=SEG)
                    sbox(xm, xo, -D, D, z0, z1, bevel=0.4, mat=STONE, wonk=0.06, rng=rng, seg=SEG)
            sbox(hw - 0.35, xo + 0.45, -D - 0.35, D + 0.35, cs[-1], zs, bevel=0.3, mat=STONE, seg=SEG)   # impost band
            # spandrel courses outside the voussoir ring (inner edge tucked under the ring)
            Rt = R1 - 0.35
            zc = lambda x: zs + math.sqrt(max(Rt * Rt - x * x, 0))
            xc = lambda z: math.sqrt(max(Rt * Rt - (z - zs) ** 2, 0))
            b1 = zs + (top - zs) * 0.36
            b2 = zs + (top - zs) * 0.7
            for z0, z1 in (((zs, b1), (b1, b2)) if P.get("bands", 2) == 2 else ((zs, b2),)):
                zm = (z0 + z1) / 2
                sprism([(xo, z0), (xo, z1), (xc(z1), z1), (xc(zm), zm), (xc(z0), z0)], -D, D, bevel=0.4, mat=STONE, seg=SEG)
            xm = (kx + xo) * 0.5 + rng.uniform(-0.4, 0.4)
            sprism([(kx, zc(kx) - 0.25), (xm, zc(xm) - 0.25), (xm, top), (kx, top)], -D + 0.05, D - 0.05,
                   bevel=0.4, mat=STONE, seg=SEG)
            sprism([(xm, b2), (xo, b2), (xo, top), (xm, top)], -D, D, bevel=0.4, mat=STONE, seg=SEG, **ch(0.7))
        # voussoir ring; the middle one is the pod slot
        for i in range(n):
            if i == n // 2:
                continue
            a0, a1 = 180.0 * i / n, 180.0 * (i + 1) / n
            rings = []
            m = P.get("arc_sub", 2)
            for k in range(m + 1):
                a = math.radians(a0 + (a1 - a0) * k / m)
                c, s_ = math.cos(a), math.sin(a)
                xi, zi, xe, ze = R0 * c, zs + R0 * s_, R1 * c, zs + R1 * s_
                rings.append([(xi, -D - 0.35, zi), (xe, -D - 0.35, ze), (xe, D + 0.35, ze), (xi, D + 0.35, zi)])
            U.loft(bm, rings, bevel=0.42, mat=STONE, seg=SEG, **ch(0.3))
        # steps (front) and threshold slab under the arch
        st = P["steps"]
        wx = xo + po0
        g = 0.07 if v3 else 0.0                  # v3: a real gap between slabs so each reads as its own stone
        for k in range(st):
            h = P["step_rise"] * (k + 1)
            if k == st - 1:
                xs = [-hw, rng.uniform(-0.2, 0.2) * hw, hw] if v3 else [-hw, hw]
                for j in range(len(xs) - 1):
                    U.box(bm, xs[j] + g, xs[j + 1] - g, -D - pd0 + g, D, 0, h, bevel=0.25, mat=STONE)
                continue
            yf = -D - pd0 - P["tread"] * (st - 1 - k)
            if v3:
                xs = [-wx] + sorted(rng.uniform(-0.55, 0.55) * wx + (i - 1) * 0.0 for i in range(2)) + [wx]
                xs = [-wx, -wx / 3 + rng.uniform(-1.5, 1.5), wx / 3 + rng.uniform(-1.5, 1.5), wx]
            else:
                xs = sorted([-wx, wx, rng.uniform(-0.25, 0.25) * wx]) if P.get("step_split", True) else [-wx, wx]
            for j in range(len(xs) - 1):
                U.box(bm, xs[j] + g, xs[j + 1] - g, yf + g, -D - pd0 + 0.3, 0, h, bevel=0.22, mat=STONE,
                      **ch(0.35))   # runs back under the next
        # crown: two wings sweeping out over the jambs, tips curling up and in; optional central crescents
        w = P["wing"]
        for sg in (-1, 1):
            U.horn(bm, (sg * 0.2, 0, w["z"]), (sg, 0, -w["drop"]), (0, 0, 1), w["radius"], w["turns"], w["r0"], w["r1"],
                   sx=1.0, sy=w["sy"], sides=HS, n=w["n"], lead=w["lead"], tighten=0.5, mat=HORN, swell=w.get("swell", 0.1), pw=w["pw"],
                   sag=w["sag"], lead_n=4 if v3 else 3)
            c = P["crescent"]
            if c:
                U.horn(bm, (sg * c["x"], 0, c["z"]), (sg * c["lean"], 0, 0.45), (-sg, 0, 0.0), c["radius"], c["turns"],
                       c["r0"], c["r1"], sx=1.0, sy=c["sy"], sides=HS, n=c["n"], tighten=0.45, mat=HORN, swell=0.3)
        # crown boss where the wings meet (v3: the crescents and keystone cover the join; tris go to the horns)
        if not v3:
            U.lathe(bm, [(0, w["z"] - 2.0), (w["r0"] * 0.9, w["z"] - 1.6), (w["r0"] * 0.95, w["z"] + 0.4),
                         (w["r0"] * 0.55, w["z"] + 1.5), (0, w["z"] + 1.8)], 7, mat=HORN, phase=0.2,
                    warp=lambda p, k, i: Vector((p.x, p.y * 1.25, p.z)))
        # keystone over the slot (proud), pod hanging from it into the arch: timber cap + short stem, glow body
        za = zs + R1 - 1.0
        ka = (R1 - 1.0) * math.sin(math.radians(half_slot)) + 0.1
        U.prism_xz(bm, [(-ka, za), (ka, za), (kx + 0.5, top + 0.4), (-kx - 0.5, top + 0.4)], -D - 0.7, D + 0.7,
                   bevel=0.45, mat=STONE, seg=SEG)
        pd = P["pod"]
        gb = bmesh.new()
        if v3:   # bronze-capped lantern-pod hanging from the keystone on one chain link
            U.bronze_lantern(bm, gb, (0, 0, za + 0.2), r=pd["r"] * 1.12, h=pd["h"] * 0.95, seg=8, mat=BRONZE, links=2,
                             ribs=4, link_r=0.45)
        else:
            pz = za - 0.55 - pd["h"] / 2
            U.pod_caps(bm, (0, 0, pz), pd["r"], pd["h"], seg=8, mat=WOOD, hang=0.4)
            U.pod_shell(gb, (0, 0, pz), pd["r"], pd["h"], seg=8)
        ob = C.obj_from_bm(P["name"], bm, [], sharp=35)
        glow = C.obj_from_bm(P["name"] + "_Glow", gb, [], sharp=50)
        zt = w["z"] + w["radius"] * 2.2
        U.paint_families(ob, {STONE: (*U.HONEY, dict(z0=-7 if v3 else 0, z1=top + 1)),
                              HORN: (*(M.CREAM_STONE if v3 else U.PEEL), dict(z0=w["z"] - (9 if v3 else 6), z1=zt, ao=0.25)),
                              WOOD: U.TIMBER, BRONZE: (*M.BRONZE, dict(z0=za - 6, z1=za + 1, ao=0.2))})
        U.tint(ob, 0.05, seed=3)
        if v3:
            M.wear(ob, U.HONEY[0], faces=lambda p: p.material_index == STONE)
            M.wear(ob, M.CREAM_STONE[0], faces=lambda p: p.material_index == HORN)
            M.wear(ob, M.BRONZE[0], faces=lambda p: p.material_index == BRONZE)
            M.cavity(ob, faces=lambda p: p.material_index == STONE)
            M.soften(ob, lambda p: p.material_index == HORN)
            M.assign_map(ob, {STONE: "StoneFace", HORN: "StoneFace", BRONZE: "Bronze"})
        C.paint(glow, *(M.POD_GLASS if v3 else U.POD), ao=0.0)
        U.drop_tags(glow)
    return build


def grand_v3():
    """L2_GrandGate, material pass round 2 (S04_r1 top row, K3_r1): chunky pillowed StoneFace blocks with 0.5 chamfers,
    piers on a two-step plinth with necking + impost capital bands and a cap slab, deep voussoirs whose extrados reaches
    the pier tops (spandrels only, no wall above the arch), three full-width front steps, and ONE flowing cream crown
    that rests on the extrados like a cornice, swells over each pier and rises into big crescent horns curling up and
    in, with the small horn pair growing out of its centre round the keystone lantern. Collision posts x 8..13, y +-2.5,
    h 24 stay wrapped."""
    P = GRAND

    def build():
        rng, crng = random.Random(7), random.Random(19)
        bm = bmesh.new()
        U.HOOKS.clear()
        ch = lambda p_: dict(chips=1, rng=crng) if crng.random() < p_ else {}
        hw, xo, D = 8.0, 13.2, 2.8
        zs, R0, top = 11.4, 8.0, 24.25
        R1 = top - zs                                              # extrados crown = pier top
        n = 9
        half_slot = 90.0 / n
        kx = R1 * math.sin(math.radians(half_slot)) + 0.15
        B = dict(bevel=0.5, seg=2, mat=STONE)
        for sg in (-1, 1):
            def sbox(x0, x1, *a, **k):
                lo, hi = sorted((sg * x0, sg * x1))
                return U.box(bm, lo, hi, *a, **k)

            def sprism(poly, y0, y1, **k):
                poly = [(sg * x, z) for x, z in poly]
                return U.prism_xz(bm, poly if sg > 0 else poly[::-1], y0, y1, **k)
            sbox(hw, xo + 1.8, -D - 1.1, D + 1.1, 0, 1.2, **B)                       # stepped plinth
            sbox(hw, xo + 1.0, -D - 0.6, D + 0.6, 1.2, 2.4, **B, **ch(0.6))
            for i, (z0, z1) in enumerate(((2.4, 4.8), (4.8, 7.0), (7.0, 9.2))):          # shaft courses
                if i % 2:
                    xm = hw + (xo - hw) * rng.uniform(0.42, 0.58)
                    sbox(hw, xm, -D, D, z0, z1, wonk=0.06, rng=rng, **B)
                    sbox(xm, xo, -D, D, z0, z1, wonk=0.06, rng=rng, **B, **ch(0.4))
                else:
                    sbox(hw, xo, -D, D, z0, z1, wonk=0.08, rng=rng, **B)
            sbox(hw - 0.2, xo + 0.25, -D - 0.25, D + 0.25, 9.2, 9.9, bevel=0.25, mat=STONE)   # necking band
            sbox(hw - 0.5, xo + 0.55, -D - 0.55, D + 0.55, 9.9, zs, **B)                    # impost capital
            Rt = R1 - 0.35
            xc = lambda z: math.sqrt(max(Rt * Rt - (z - zs) ** 2, 0))
            b1 = zs + (top - 1.0 - zs) * 0.5
            for z0, z1 in ((zs, b1), (b1, top - 1.0)):                                     # spandrels only
                zm = (z0 + z1) / 2
                sprism([(xo, z0), (xo, z1), (xc(z1), z1), (xc(zm), zm), (xc(z0), z0)], -D, D, **B, **ch(0.5))
            sbox(hw - 0.6, xo + 0.4, -D - 0.4, D + 0.4, top - 1.0, top + 0.1, bevel=0.4, mat=STONE)   # pier cap only
        for i in range(n):                                                                  # deep voussoirs
            if i == n // 2:
                continue
            a0, a1 = 180.0 * i / n, 180.0 * (i + 1) / n
            rings = []
            for a in (a0, a1):
                c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a))
                rings.append([(R0 * c, -D - 0.35, zs + R0 * s_), (R1 * c, -D - 0.35, zs + R1 * s_),
                              (R1 * c, D + 0.35, zs + R1 * s_), (R0 * c, D + 0.35, zs + R0 * s_)])
            U.loft(bm, rings, **B, **ch(0.3))
        za = zs + R1 - 1.6                                                                  # keystone (proud)
        ka = (R1 - 1.6) * math.sin(math.radians(half_slot)) + 0.1
        U.prism_xz(bm, [(-ka, za), (ka, za), (kx + 0.4, top + 0.7), (-kx - 0.4, top + 0.7)], -D - 0.7, D + 0.7, **B)
        U.lantern_hook(bm, (0, 0, za + 0.2), "keystone", 1.2, mat=BRONZE, tags=8, links=2, link_r=0.45)   # was bronze_lantern links 2 ribs 4 (pod hangs here)
        wx, g = xo + 1.8, 0.07                                                              # three full-width steps
        U.box(bm, -hw + g, hw - g, -D - 1.1, D, 0, 1.2, bevel=0.3, mat=STONE)            # threshold under the arch
        # layout sign-off: the front steps stand on the collision ramp 4 -> 5.2 (GateFrontSteps, local y -5.85 h 0 ->
        # y -3.6 h 1.2): noses ON the ramp (0.4 at -5.1, 0.8 at -4.35), the threshold riser is the third (1.2 at -3.6).
        for k in range(3):
            yf = -5.85 + 0.75 * (k + 1)
            xs = [-wx, -wx / 3 + rng.uniform(-1.5, 1.5), wx / 3 + rng.uniform(-1.5, 1.5), wx]
            for j in range(3):
                kw = ch(0.35)
                if k < 2:
                    U.box(bm, xs[j] + g, xs[j + 1] - g, yf + g, -D - 1.1 + 0.3, 0, 0.4 * (k + 1), bevel=0.25,
                          mat=STONE, **kw)
        # crown: one cream piece per half from the centre out, resting on the extrados / pier caps, swelling, then
        # rising into a crescent horn whose tip curls up and back in
        rc, rs, rt = 1.15, 2.35, 0.42
        for sg in (-1, 1):
            lead, ln = 10.4, 7
            pts, radii = [], []
            for i in range(ln + 1):
                t = i / ln
                r = rc + (rs - rc) * (t * t * (3 - 2 * t))
                pts.append(Vector((sg * lead * t, 0, top - 0.35 + 0.85 * r)))
                radii.append(r)
            curl = U.curl_path(pts[-1], (sg, 0, 0.35), (0, 0, 1), 3.9, turns=0.56, tighten=0.42, n=14)[1:]
            for i, q in enumerate(curl):
                t = (i + 1) / len(curl)
                pts.append(q)
                radii.append(rs + (rt - rs) * t ** 1.5)
            sub = bmesh.new()
            C.sweep(sub, [q * C.STUD for q in pts], [C.s(r) for r in radii], sides=12, sx=0.85, sy=1.25)
            U.merge(bm, sub, HORN, True)
            U.horn(bm, (sg * 2.3, 0, top + 1.2), (sg * 0.35, 0, 1.0), (-sg, 0, 0.0), 1.9, 0.44, 1.1, 0.3, sx=1.0, sy=1.0,
                   sides=12, n=11, tighten=0.4, mat=HORN, swell=0.3)
        ob = C.obj_from_bm(P["name"], bm, [], sharp=35)
        U.record_hooks(P["name"], U.HOOKS)
        U.paint_families(ob, {STONE: (*U.HONEY, dict(z0=-6, z1=top + 1)),
                              HORN: (*M.CREAM_STONE, dict(z0=top - 6, z1=top + 7, ao=0.2)),
                              BRONZE: (*M.BRONZE, dict(z0=za - 6, z1=za + 1, ao=0.2))})
        U.tint(ob, 0.05, seed=3)
        M.wear(ob, U.HONEY[0], faces=lambda p: p.material_index == STONE)
        M.wear(ob, M.BRONZE[0], faces=lambda p: p.material_index == BRONZE)
        M.cavity(ob, faces=lambda p: p.material_index == STONE)
        M.soften(ob, lambda p: p.material_index in (HORN, STONE))     # pillowed blocks, smooth crown
        M.assign_map(ob, {STONE: "StoneFace", HORN: "StoneFace", BRONZE: "Bronze"})
    return build


def small_v3():
    """L2_SmallGate, material pass (S04_r1 middle row, K3_r1 background gate, K7_r1 islet gate): GrandGate's recipe at
    small-gate scale. Pillowed StoneFace blocks, piers on a two-step plinth with necking + impost bands and a cap slab,
    voussoirs whose extrados reaches the pier tops, two front steps, and ONE flowing cream crown per half resting on the
    extrados, swelling over the pier and rising into a crescent horn, plus the small centre horn pair round the keystone
    lantern. Collision posts x 5..8, y +-1.5, h 14 stay wrapped; opening 10 x 12 (spring 7 + r 5)."""
    P = SMALL

    def build():
        rng, crng = random.Random(7), random.Random(19)
        bm = bmesh.new()
        U.HOOKS.clear()
        ch = lambda p_: dict(chips=1, rng=crng, chip=(0.25, 0.4)) if crng.random() < p_ else {}
        hw, xo, D = 5.0, 8.2, 1.8
        zs, R0, top = 7.0, 5.0, 14.6
        R1 = top - zs                                              # extrados crown = pier top
        n = 7
        half_slot = 90.0 / n
        kx = R1 * math.sin(math.radians(half_slot)) + 0.12
        B = dict(bevel=0.38, seg=2, mat=STONE)
        for sg in (-1, 1):
            def sbox(x0, x1, *a, **k):
                lo, hi = sorted((sg * x0, sg * x1))
                return U.box(bm, lo, hi, *a, **k)

            def sprism(poly, y0, y1, **k):
                poly = [(sg * x, z) for x, z in poly]
                return U.prism_xz(bm, poly if sg > 0 else poly[::-1], y0, y1, **k)
            sbox(hw, xo + 0.5, -D - 0.45, D + 0.45, 0, 0.8, **B)                        # stepped plinth
            sbox(hw, xo + 0.25, -D - 0.25, D + 0.25, 0.8, 1.6, **B, **ch(0.6))
            for i, (z0, z1) in enumerate(((1.6, 3.0), (3.0, 4.4), (4.4, 5.7))):            # shaft courses
                if i % 2:
                    xm = hw + (xo - hw) * rng.uniform(0.42, 0.58)
                    sbox(hw, xm, -D, D, z0, z1, wonk=0.05, rng=rng, **B)
                    sbox(xm, xo, -D, D, z0, z1, wonk=0.05, rng=rng, **B, **ch(0.4))
                else:
                    sbox(hw, xo, -D, D, z0, z1, wonk=0.06, rng=rng, **B)
            sbox(hw - 0.15, xo + 0.18, -D - 0.18, D + 0.18, 5.7, 6.2, bevel=0.18, mat=STONE)   # necking band
            sbox(hw - 0.35, xo + 0.4, -D - 0.4, D + 0.4, 6.2, zs, **B)                       # impost capital
            Rt = R1 - 0.3
            xc = lambda z: math.sqrt(max(Rt * Rt - (z - zs) ** 2, 0))
            b1 = zs + (top - 0.7 - zs) * 0.5
            for z0, z1 in ((zs, b1), (b1, top - 0.7)):                                     # spandrels only
                zm = (z0 + z1) / 2
                sprism([(xo, z0), (xo, z1), (xc(z1), z1), (xc(zm), zm), (xc(z0), z0)], -D, D, **B, **ch(0.5))
            sbox(hw - 0.4, xo + 0.3, -D - 0.3, D + 0.3, top - 0.7, top + 0.08, bevel=0.28, mat=STONE)   # pier cap
        for i in range(n):                                                                  # deep voussoirs
            if i == n // 2:
                continue
            a0, a1 = 180.0 * i / n, 180.0 * (i + 1) / n
            rings = []
            for a in (a0, a1):
                c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a))
                rings.append([(R0 * c, -D - 0.25, zs + R0 * s_), (R1 * c, -D - 0.25, zs + R1 * s_),
                              (R1 * c, D + 0.25, zs + R1 * s_), (R0 * c, D + 0.25, zs + R0 * s_)])
            U.loft(bm, rings, **B, **ch(0.3))
        za = zs + R1 - 1.1                                                                  # keystone (proud)
        ka = (R1 - 1.1) * math.sin(math.radians(half_slot)) + 0.08
        U.prism_xz(bm, [(-ka, za), (ka, za), (kx + 0.3, top + 0.5), (-kx - 0.3, top + 0.5)], -D - 0.5, D + 0.5, **B)
        U.lantern_hook(bm, (0, 0, za + 0.15), "keystone", 0.8, mat=BRONZE, tags=7, links=1, link_r=0.36)   # was bronze_lantern links 1 ribs 4 (pod hangs here)
        wx, g = xo + 0.5, 0.06                                                              # two full-width steps
        U.box(bm, -hw + g, hw - g, -D - 0.45, D, 0, 0.8, bevel=0.22, mat=STONE)          # threshold under the arch
        for k in range(2):
            yf = -D - 0.45 - 0.6 * (2 - k)
            xs = [-wx, rng.uniform(-1.2, 1.2), wx]
            for j in range(2):
                U.box(bm, xs[j] + g, xs[j + 1] - g, yf + g, -D - 0.45 + 0.25, 0, 0.4 * (k + 1), bevel=0.18,
                      mat=STONE, **ch(0.35))
        # crown: one cream piece per half from the centre out over the extrados / pier cap, swelling, then rising
        # into a crescent horn whose tip curls up and back in; small horn pair at the centre round the keystone
        rc, rs, rt = 0.95, 1.6, 0.3
        for sg in (-1, 1):
            lead, ln = 5.9, 6
            pts, radii = [], []
            for i in range(ln + 1):
                t = i / ln
                r = rc + (rs - rc) * (t * t * (3 - 2 * t))
                pts.append(Vector((sg * lead * t, 0, top - 0.2 + 0.85 * r)))
                radii.append(r)
            curl = U.curl_path(pts[-1], (sg, 0, 0.35), (0, 0, 1), 2.4, turns=0.58, tighten=0.42, n=12)[1:]
            for i, q in enumerate(curl):
                t = (i + 1) / len(curl)
                pts.append(q)
                radii.append(rs + (rt - rs) * t ** 1.5)
            sub = bmesh.new()
            C.sweep(sub, [q * C.STUD for q in pts], [C.s(r) for r in radii], sides=10, sx=0.85, sy=1.25)
            U.merge(bm, sub, HORN, True)
            U.horn(bm, (sg * 1.55, 0, top + 0.9), (sg * 0.35, 0, 1.0), (-sg, 0, 0.0), 1.55, 0.46, 0.85, 0.24, sx=1.0,
                   sy=1.0, sides=10, n=9, tighten=0.4, mat=HORN, swell=0.3)
        ob = C.obj_from_bm(P["name"], bm, [], sharp=35)
        U.record_hooks(P["name"], U.HOOKS)
        U.paint_families(ob, {STONE: (*U.HONEY, dict(z0=-4, z1=top + 0.8)),
                              HORN: (*M.CREAM_STONE, dict(z0=top - 4, z1=top + 4.5, ao=0.2)),
                              BRONZE: (*M.BRONZE, dict(z0=za - 4, z1=za + 1, ao=0.2))})
        U.tint(ob, 0.05, seed=3)
        M.wear(ob, U.HONEY[0], faces=lambda p: p.material_index == STONE)
        M.wear(ob, M.BRONZE[0], faces=lambda p: p.material_index == BRONZE)
        M.cavity(ob, faces=lambda p: p.material_index == STONE)
        M.soften(ob, lambda p: p.material_index in (HORN, STONE))     # pillowed blocks, smooth crown
        M.assign_map(ob, {STONE: "StoneFace", HORN: "StoneFace", BRONZE: "Bronze"})
    return build


MAUVE_BRONZE = ("#D2A8C4", "#A07896", "#6A4C74")   # S04 lantern roof: bronze pulled toward mauve (never gold)


def lantern():
    """L2_GateLantern (S04_r1 middle row right, K3_r1 gate lanterns): honey stone plinth (foot, shaft, cap slab), a timber
    lantern box (tray, four corner posts, top frame, mid rails) with four glass panes between the posts, and a curved
    mauve-bronze roof: concave flared eaves with upturned corners, a neck and a bronze finial knob."""
    NAME = "L2_GateLantern"
    POSTS = 5

    def build():
        rng = random.Random(5)
        bm, gb = bmesh.new(), bmesh.new()
        B = dict(seg=2, mat=STONE)
        U.box(bm, -1.5, 1.5, -1.5, 1.5, 0, 0.9, bevel=0.3, chips=1, rng=rng, **B)
        U.box(bm, -1.12, 1.12, -1.12, 1.12, 0.9, 3.5, bevel=0.28, wonk=0.04, rng=rng, **B)
        U.box(bm, -1.42, 1.42, -1.42, 1.42, 3.5, 4.05, bevel=0.2, **B)
        U.box(bm, -1.18, 1.18, -1.18, 1.18, 4.05, 4.45, bevel=0.13, mat=WOOD)                       # tray
        for x in (-1, 1):
            for y in (-1, 1):
                U.box(bm, x * 0.95 - 0.26, x * 0.95 + 0.26, y * 0.95 - 0.26, y * 0.95 + 0.26, 4.45, 6.45,
                      bevel=0.09, mat=POSTS)
        U.box(bm, -1.24, 1.24, -1.24, 1.24, 6.45, 6.8, bevel=0.12, mat=WOOD)                       # top frame
        # curved roof: square plan (8 points per ring: corners + mid-edges), concave flare, corners turned up
        prof = [(1.2, 6.74), (1.95, 6.8), (2.22, 6.95), (2.2, 7.2), (1.78, 7.34), (1.22, 7.58), (0.74, 7.92), (0.46, 8.1)]
        lift = [0.0, 0.2, 0.4, 0.4, 0.22, 0.06, 0.0, 0.0]
        rings = []
        for (h, z), up in zip(prof, lift):
            ring = []
            for k in range(8):
                a = math.pi / 4 * k
                corner = k % 2 == 0
                r = h * (1.0 if corner else 0.86) / (1.0 if not corner else 1.0)
                cx, cy = (math.copysign(r, math.cos(a + 1e-6)), math.copysign(r, math.sin(a + 1e-6))) if corner else \
                    (r * round(math.cos(a)), r * round(math.sin(a)))
                ring.append((cx, cy, z + (up if corner else 0.0)))
            rings.append(ring)
        U.loft(bm, [[(x, y, z) for x, y, z in r] for r in rings], bevel=0.0, mat=CAP)
        U.lathe(bm, [(0.46, 8.05), (0.52, 8.16), (0.44, 8.32), (0.26, 8.4), (0.34, 8.56), (0.4, 8.72), (0.3, 8.88),
                     (0.12, 8.95), (0, 8.96)], 8, mat=BRONZE)                                      # neck + finial knob
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        for x0, x1, y0, y1 in ((-0.72, 0.72, -1.0, -0.92), (-0.72, 0.72, 0.92, 1.0), (-1.0, -0.92, -0.72, 0.72),
                               (0.92, 1.0, -0.72, 0.72)):                                         # four panes
            U.box(gb, x0, x1, y0, y1, 4.45, 6.45, bevel=0.0, tag=False)
        glow = C.obj_from_bm(NAME + "_Glow", gb, [], smooth=False)
        U.paint_families(ob, {STONE: (*U.HONEY, dict(z0=-2.5, z1=4.6)), WOOD: (*U.TIMBER, dict(z0=2, z1=7.2)),
                              POSTS: (*U.TIMBER, dict(z0=2, z1=7.2)),
                              CAP: (*MAUVE_BRONZE, dict(z0=6.6, z1=8.2, ao=0.2)),
                              BRONZE: (*M.BRONZE, dict(z0=7, z1=9.2, ao=0.1))})
        U.tint(ob, 0.05, seed=5)
        M.wear(ob, U.HONEY[0], faces=lambda p: p.material_index == STONE)
        M.wear(ob, U.TIMBER[0], faces=lambda p: p.material_index in (WOOD, POSTS))
        M.wear(ob, MAUVE_BRONZE[0], faces=lambda p: p.material_index in (CAP, BRONZE))
        M.cavity(ob, faces=lambda p: p.material_index == STONE)
        M.soften(ob, lambda p: p.material_index in (CAP, BRONZE))
        M.assign_map(ob, {STONE: "StoneFace", WOOD: "Planks", POSTS: "Bark", CAP: "Bronze", BRONZE: "Bronze"})
        C.paint(glow, *M.POD_GLASS, ao=0.0, warm=0, cool=0)
        U.drop_tags(glow)
    M.run(NAME, build, budget=1200, feature="Glass panes on all four sides; roof corners point diagonally.",
          pivot="origin at bottom centre of the plinth", sheet=((35, 18), (215, 18)))


if __name__ == "__main__":
    only = os.environ.get("L2_ONLY", "")
    for P in (GRAND, SMALL):
        if not only or only in P["name"]:
            M.run(P["name"], grand_v3() if P is GRAND else small_v3(), budget=P["budget"],
                  feature="Arch opening faces -Y (Roblox +Z); steps on the front only.",
                  pivot="origin at bottom centre (terrace top), opening centred on X=0, wall centred on Y=0",
                  sheet=((25, 12), (205, 12)))
    if not only or "Lantern" in only:
        lantern()

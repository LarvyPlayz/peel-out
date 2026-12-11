"""Pass 11a (agent A): gameplay dress -- L2_LaunchHoop (+ L2_LaunchHoop_Ribbon), L2_GrappleRing, L2_BarRung,
L2_KickBlockTrim_<WxD>, L2_PortalSwirl (+ _Grand), L2_GateDoors (+ _Grand).
Sizes (lobby2-collision.json + gate scripts): Hoop_Launch trigger 10 x 10 x 1 (Config: crossing <= 5 from the centre)
-> opening radius exactly 5; GrapplePoint ball 3 at the ring centre, chain / hook top 4.0 above it (both Kit grapples);
MonkeyBar.Bar cylinder 7 x 0.8 between rails at +-3.5; KickBlock 10x17x2 (SproutGarden, foot on the terrace 7 above
its bottom), KickBlock_E 3x25x12, _Low 5x10x6, _W 5x31x12 (Training Yard, ground 1 above the bottom); SmallGate opening
10 wide, spring 7, r 5 (PortalSheet 10 x 12 from the post bottom); GrandGate opening 16 wide, spring 10, r 8 above the
gate pivot, threshold top +1.2 (PortalSheet_Courses 16 x 17.6 from the threshold)."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector, Matrix
import common as C
import l2_stone_util as U
import l2_mat as M
import l2_new_a_util as A
from l2_new_a_util import (STONE, WOOD, ROPE, BRZ, POST, CREAM, LAV, TEAL, CCORAL, CTEAL, BUD)

S = C.s


# ---------------------------------------------------------------- launch hoop
HOOP_R, HOOP_T = 5.0, 0.78          # opening radius (Config crossing <= 5), tube radius


def launch_hoop():
    NAME = "L2_LaunchHoop"
    Rc = HOOP_R + HOOP_T + 0.12     # wraps (tube + 0.1) and clamps keep their inner edge at >= 5.0

    def build():
        rng = random.Random(81)
        bm = bmesh.new()
        sub = bmesh.new()
        C.torus(sub, S(Rc), S(HOOP_T), seg=40, sides=10, sy=0.9)          # ring in XZ, hole along Y
        U.merge(bm, sub, CCORAL, True)
        for k in range(12):                                                # cream wraps: the stripes
            a0 = 2 * math.pi * (k + 0.5) / 12
            pts = [Vector((Rc * math.cos(a0 + da), 0, Rc * math.sin(a0 + da))) for da in (-0.075, 0.0, 0.075)]
            sub = bmesh.new()
            C.sweep(sub, [p * C.STUD for p in pts], [S(HOOP_T + 0.1)] * 3, sides=10, sy=0.92)
            U.merge(bm, sub, BUD, True)
        # timber A-frame yoke above the ring (in its plane, outside the opening), cream crescent on the apex
        apex = Vector((0, 0, Rc + HOOP_T + 4.1))
        for sg in (1, -1):
            a = math.radians(90 - sg * 48)
            foot = Vector((Rc * math.cos(a), 0, Rc * math.sin(a))) * (1 + HOOP_T / Rc * 0.6)
            dvec = (apex - foot).normalized()
            side = Vector((dvec.z, 0, -dvec.x)) * sg
            L = (apex - foot).length + 0.4
            q = [foot - dvec * 0.3 + side * 0.42, foot - dvec * 0.3 - side * 0.42]
            r = [p + dvec * L for p in q]
            U.loft(bm, [[(q[0].x, -0.45, q[0].z), (q[1].x, -0.45, q[1].z), (q[1].x, 0.45, q[1].z), (q[0].x, 0.45, q[0].z)],
                        [(r[0].x, -0.45, r[0].z), (r[1].x, -0.45, r[1].z), (r[1].x, 0.45, r[1].z), (r[0].x, 0.45, r[0].z)]],
                   bevel=0.14, sharp=40, mat=POST)
            # bronze clamp where the leg grips the ring + its rivet
            c = Vector((Rc * math.cos(a), 0, Rc * math.sin(a)))
            pts = [c + Vector((-math.sin(a), 0, math.cos(a))) * t_ for t_ in (-0.35, 0.0, 0.35)]
            sub = bmesh.new()
            C.sweep(sub, [p * C.STUD for p in pts], [S(HOOP_T + 0.11)] * 3, sides=8, sy=1.15)
            U.merge(bm, sub, BRZ, True)
            A.rivet(bm, c + Vector((0, -(HOOP_T * 0.95 + 0.2), 0)), (0, -1, 0), 0.2)
        zb = apex.z - 1.9                                                  # cross beam with peg ends
        U.box(bm, -2.4, 2.4, -0.42, 0.42, zb - 0.38, zb + 0.38, bevel=0.15, mat=WOOD)
        U.box(bm, -0.75, 0.75, -0.6, 0.6, apex.z - 0.6, apex.z + 0.45, bevel=0.2, mat=WOOD)   # apex block
        U.box(bm, -0.8, 0.8, -0.66, 0.66, apex.z - 0.25, apex.z - 0.05, bevel=0.04, mat=BRZ)
        A.crescent(bm, (0, 0, apex.z + 0.35), 0.95, 1.1, 0, mat=CREAM)
        ob = C.obj_from_bm(NAME, bm, [], sharp=40)
        A.finish(ob, z={CCORAL: dict(z0=-12, z1=10, ao=0.15), BUD: dict(z0=-10, z1=8, ao=0.1),
                        POST: dict(z0=0, z1=apex.z + 1), WOOD: dict(z0=0, z1=apex.z + 2), BRZ: dict(z0=-4, z1=apex.z + 1),
                        CREAM: dict(z0=apex.z - 2, z1=apex.z + 4, ao=0.15)}, seed=81)
        for v in ob.data.vertices:          # nothing inside the 5-stud opening
            x, y, z = v.co / C.STUD
            assert math.hypot(x, z) >= HOOP_R - 0.01, (x, y, z)
    A.run(NAME, build, budget=2000, feature="Ring in the XZ plane, opening along Y (= the trigger's thin local Z); yoke on +Z.",
          pivot="the trigger centre (ring centre); place with the LaunchHoop block's CFrame", sheet=((30, 12), (210, 12)))


def hoop_ribbon():
    NAME = "L2_LaunchHoop_Ribbon"

    def build():
        rng = random.Random(82)
        bm = bmesh.new()
        Rc = HOOP_R + HOOP_T + 0.12
        for k, (ang, mat, L) in enumerate(((-104, CCORAL, 7.5), (-76, CTEAL, 6.6))):
            a = math.radians(ang)
            top = Vector((Rc * math.cos(a), 0, Rc * math.sin(a)))
            n = 9
            sub = bmesh.new()
            rows = []
            for i in range(n + 1):
                u = i / n
                c = top + Vector((0.6 * math.sin(u * 5.0 + k), 0.9 * math.sin(u * 3.4 + k * 1.3) * u, -L * u))
                w = 0.6 * (1 - 0.35 * u)
                tw = math.radians(25 * math.sin(u * 4 + k))
                sx = Vector((math.cos(tw), math.sin(tw), 0)) * w
                ny = Vector((-math.sin(tw), math.cos(tw), 0)) * 0.16
                rows.append([sub.verts.new(p * C.STUD) for p in (c - sx - ny, c + sx - ny, c + sx + ny, c - sx + ny)])
            for r0, r1 in zip(rows, rows[1:]):
                for j in range(4):
                    sub.faces.new((r0[j], r0[(j + 1) % 4], r1[(j + 1) % 4], r1[j]))
            sub.faces.new(rows[0][::-1])
            tip = rows[-1]                         # swallow-tail end
            sub.faces.new(tip)
            U.merge(bm, sub, mat, True)
            sub = bmesh.new()                      # bronze tie ring round the hoop tube
            C.torus(sub, S(HOOP_T + 0.16), S(0.16), seg=10, sides=5)
            bmesh.ops.transform(sub, matrix=C.trs(top * C.STUD, (0, -a + math.pi / 2, 0)), verts=sub.verts[:])
            U.merge(bm, sub, BRZ, True)
        ob = C.obj_from_bm(NAME, bm, [], sharp=50)
        A.finish(ob, z={CCORAL: dict(z0=-15, z1=-3, ao=0.05), CTEAL: dict(z0=-15, z1=-3, ao=0.05),
                        BRZ: dict(z0=-8, z1=-4)}, seed=82)
    A.run(NAME, build, budget=600, feature="Two tails hanging from the hoop's bottom (-Z), coral and teal.",
          pivot="same as L2_LaunchHoop (ring centre); sway about the tie rings at (+-1.4, 0, -5.6)",
          sheet=((30, 10), (120, 10)))


# ---------------------------------------------------------------- grapple ring
def grapple_ring():
    NAME = "L2_GrappleRing"
    R, r = 2.0, 0.42

    def build():
        bm, gb = bmesh.new(), bmesh.new()
        sub = bmesh.new()
        C.torus(sub, S(R), S(r), seg=20, sides=8, sx=1.0, sy=1.15)         # XZ plane; turned into YZ below
        bmesh.ops.rotate(sub, verts=sub.verts[:], cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, "Z"))
        U.merge(bm, sub, BRZ, True)
        for sg in (-1, 1):                                                 # thin cyan glow bands on both faces
            sub = bmesh.new()
            C.torus(sub, S(R - 0.02), S(0.13), seg=20, sides=5)
            bmesh.ops.rotate(sub, verts=sub.verts[:], cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, "Z"))
            bmesh.ops.translate(sub, vec=(S(sg * (r * 1.15 - 0.05)), 0, 0), verts=sub.verts[:])
            A.merge_keep(gb, sub)
        # chunky chain: three links (alternating planes) from the ring top to the bracket
        z = R + r - 0.25
        for k in range(3):
            sub = bmesh.new()
            C.torus(sub, S(0.36), S(0.15), seg=10, sides=5)
            bmesh.ops.scale(sub, vec=(1, 1, 1.4), verts=sub.verts[:])
            bmesh.ops.transform(sub, matrix=C.trs((0, 0, S(z + 0.42)), (0, 0, math.pi / 2 * (k % 2))), verts=sub.verts[:])
            U.merge(bm, sub, BRZ, True)
            z += 0.6
        # bronze bracket: a bar with two rivets and an eye lug; top flush with the chain/hook top (4.0)
        U.box(bm, -0.42, 0.42, -1.4, 1.4, 3.45, 4.0, bevel=0.12, mat=BRZ)
        U.box(bm, -0.2, 0.2, -0.32, 0.32, 3.05, 3.5, bevel=0.08, mat=BRZ)
        for yy in (-1.0, 1.0):
            for sx in (-1, 1):
                A.rivet(bm, (sx * 0.42, yy, 3.72), (sx, 0, 0), 0.13)
        for sg in (-1, 1):                                                 # curled bracket ends
            U.horn(bm, (0, sg * 1.35, 3.72), (0, sg, 0.2), (0, 0, 1), 0.34, turns=0.75, r0=0.26, r1=0.1, sides=6, n=6,
                   mat=BRZ)
        ob = C.obj_from_bm(NAME, bm, [], sharp=40)
        glow = C.obj_from_bm(NAME + "_Glow", gb, [], sharp=60)
        A.finish(ob, z={BRZ: dict(z0=-4, z1=5, ao=0.2)}, seed=91, glow=glow,
                 glow_ramp=("#B8F6FF", "#5BE7FF", "#3FC8E8"))
    A.run(NAME, build, budget=2000, feature="Ring in the YZ plane (lobby X = its axis, as the greybox); bracket on top.",
          pivot="ring centre = GrapplePoint ball centre; bracket top at +4.0 (chain / hook top)",
          sheet=((60, 10), (240, 10)))


# ---------------------------------------------------------------- monkey-bar rung
def bar_rung():
    NAME = "L2_BarRung"

    def build():
        bm = bmesh.new()
        prof = [(0, -3.5), (0.3, -3.5), (0.34, -3.12), (0.47, -3.1), (0.5, -2.85), (0.47, -2.6), (0.35, -2.55),
                (0.42, -2.4), (0.36, -2.25), (0.38, 0.0), (0.36, 2.25), (0.42, 2.4), (0.35, 2.55), (0.47, 2.6),
                (0.5, 2.85), (0.47, 3.1), (0.34, 3.12), (0.3, 3.5), (0, 3.5)]
        mats = []
        for i in range(len(prof) - 1):
            zz = (prof[i][1] + prof[i + 1][1]) / 2
            mats.append(BRZ if 2.55 <= abs(zz) <= 3.12 else WOOD)
        sub = bmesh.new()
        C.lathe(sub, [(S(r), S(z)) for r, z in prof], 8, mat=mats, phase=math.pi / 8)
        bmesh.ops.rotate(sub, verts=sub.verts[:], cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, "Y"))
        A.merge_keep(bm, sub)
        ob = C.obj_from_bm(NAME, bm, [], sharp=40)
        A.finish(ob, z={WOOD: dict(z0=-1.2, z1=0.6, ao=0.05), BRZ: dict(z0=-1.2, z1=0.6, ao=0.05)}, seed=92)
    A.run(NAME, build, budget=300, feature="Axis along X, 7 long (rail centre to rail centre); collars just inside the rails.",
          pivot="rung centre (= MonkeyBar.Bar centre)", sheet=((30, 25), (210, 25)))


# ---------------------------------------------------------------- kick block trims
KICKS = {   # name: (size x, height, size z (depth), foot base above the collision bottom, count)
    "10x2": (10.0, 17.0, 2.0, 7.0, 2), "3x12": (3.0, 25.0, 12.0, 1.0, 1), "5x6": (5.0, 10.0, 6.0, 1.0, 1),
    "5x12": (5.0, 31.0, 12.0, 1.0, 1)}


def kick_trim(tag):
    W, H, D, F, _ = KICKS[tag]
    NAME = f"L2_KickBlockTrim_{tag}"

    def build():
        rng = random.Random(hash(tag) % 1000)
        bm = bmesh.new()
        hx, hy = W / 2, D / 2
        out, dep = 0.22, 0.9
        # lavender ashlar foot course: blocks round the base, mitred at the corners, bedded 0.4 below the ground
        for k, (L, h_) in enumerate(((W, hy), (D, hx), (W, hy), (D, hx))):
            cuts = [-L / 2 - out]
            x = -L / 2 - out + rng.uniform(1.6, 2.6)
            while x < L / 2 + out - 1.4:
                cuts.append(x)
                x += rng.uniform(2.2, 3.2)
            cuts.append(L / 2 + out)
            for a, b in zip(cuts, cuts[1:]):
                fa, fb = (a, -h_ - out), (b, -h_ - out)
                ba = (a + (dep if a == cuts[0] else 0), -h_ - out + dep)
                bb = (b - (dep if b == cuts[-1] else 0), -h_ - out + dep)
                quad = [_rot(p, 90 * k) for p in (fa, fb, bb, ba)]
                U.block(bm, [(p[0], p[1], F - 0.4) for p in quad], [(p[0], p[1], F + 1.5) for p in quad], bevel=0.22,
                        mat=LAV, chips=1 if rng.random() < 0.35 else 0, rng=rng, chip=(0.2, 0.35))
        # cream cap slab: top flush with the collision top, 0.3 overhang, chunky chamfer
        U.box(bm, -hx - 0.3, hx + 0.3, -hy - 0.3, hy + 0.3, H - 0.9, H, bevel=0.3, seg=2, mat=CREAM)
        ob = C.obj_from_bm(NAME, bm, [], sharp=35)
        A.finish(ob, z={LAV: dict(z0=F - 1.5, z1=F + 3.5), CREAM: dict(z0=H - 6, z1=H + 1.5, ao=0.15)}, seed=93,
                 foot=1.0)
        A.check_top(ob, -hx, hx, -hy, hy, H, what="kick block top")
        for v in ob.data.vertices:   # nothing over the kick faces between the foot and the cap
            x, y, z = v.co / C.STUD
            assert z <= F + 1.6 or z >= H - 0.95, (x, y, z)
    return NAME, build


def _rot(p, deg):
    a = math.radians(deg)
    return (p[0] * math.cos(a) - p[1] * math.sin(a), p[0] * math.sin(a) + p[1] * math.cos(a))


# ---------------------------------------------------------------- portal swirl / gate doors
ARCH = {"": (5.0, 7.0), "_Grand": (8.0, 8.8)}      # half opening, spring height above the asset origin


def arch_dist(half, spring, ang):
    """Distance from (0, spring) to the arch outline (rectangle below the spring line, semicircle above) along ang."""
    dx, dz = math.cos(ang), math.sin(ang)
    if dz >= 0:
        return half
    t = []
    if abs(dx) > 1e-6:
        t.append(half / abs(dx))
    t.append(spring / -dz)
    return min(t)


def portal(suffix):
    NAME = f"L2_PortalSwirl{suffix}"
    half, spring = ARCH[suffix]

    def build():
        gb = bmesh.new()
        na, nr = 56, 11
        inset, th = 0.06, 0.2
        cen = Vector((0, 0, spring))
        rings = {}
        for side, yy in ((0, -th), (1, th)):
            c = gb.verts.new(cen * C.STUD + Vector((0, S(yy), 0)))
            rings[side, 0] = [c] * na
            for j in range(1, nr + 1):
                ring = []
                for i in range(na):
                    a = 2 * math.pi * i / na - math.pi / 2
                    R = (arch_dist(half, spring, a) - inset) * (j / nr) ** 0.85
                    p = cen + Vector((R * math.cos(a), 0, R * math.sin(a)))
                    ring.append(gb.verts.new((S(p.x), S(yy), S(p.z))))
                rings[side, j] = ring
        for side in (0, 1):
            for j in range(nr):
                A_, B_ = rings[side, j], rings[side, j + 1]
                for i in range(na):
                    i2 = (i + 1) % na
                    vs = (A_[i], B_[i], B_[i2], A_[i2]) if j else (A_[i], B_[i], B_[i2])
                    gb.faces.new(vs if side else vs[::-1])
        O, I_ = rings[0, nr], rings[1, nr]
        for i in range(na):
            i2 = (i + 1) % na
            gb.faces.new((O[i], O[i2], I_[i2], I_[i]))
        glow = C.obj_from_bm(NAME + "_Water", gb, [], sharp=None)
        # swirl in vertex colour: three log-spiral arms of foam over deep, fading to aqua at the rim
        me = glow.data
        col = me.color_attributes.new(C.VC_ATTR, "FLOAT_COLOR", "CORNER")
        foam, aqua, deep = (Vector(C._srgb(h)) for h in ("#F2FFFA", "#7FF0E0", "#2FB7C4"))
        for p in me.polygons:
            for li in p.loop_indices:
                co = me.vertices[me.loops[li].vertex_index].co / C.STUD - cen
                r = math.hypot(co.x, co.z)
                a = math.atan2(co.z, co.x)
                k = 0.5 + 0.5 * math.sin(3 * a + 2.6 * math.log(r + 0.6))
                base = deep.lerp(aqua, min(1.0, 0.35 + r / (half * 1.2)))
                c = base.lerp(foam, max(0.0, k - 0.45) * 1.5 * (1 - min(1.0, r / (half * 1.4))) + 0.15 * (r < 0.8))
                col.data[li].color = (*c, 1.0)
        me.color_attributes.active_color = col
        me.color_attributes.render_color_index = me.color_attributes.find(C.VC_ATTR)
    w = 2 * half
    A.run(NAME, build, budget=3000, feature="Arch sheet in the XZ plane, 0.4 thick (PortalSheet), faces +-Y.",
          pivot=f"bottom centre of the opening (gate {'threshold top' if suffix else 'pivot / post bottom'}); "
                f"opening {w:g} wide, spring {spring:g}, top {spring + half:g}", sheet=((20, 8), (200, 8)))


def doors(suffix):
    NAME = f"L2_GateDoors{suffix}"
    half, spring = ARCH[suffix]
    k = half / 5.0

    def build():
        rng = random.Random(94)
        bm = bmesh.new()
        th = 0.35 * k + 0.05
        nb = 3 if not suffix else 4                     # boards per leaf
        for sg in (-1, 1):
            x0, x1 = 0.06, half - 0.05
            edges = [x0 + (x1 - x0) * i / nb for i in range(nb + 1)]
            for i in range(nb):
                a, b = edges[i] + 0.05, edges[i + 1] - 0.05
                n = 6
                xs = [a + (b - a) * j / n for j in range(n + 1)]
                top = [spring + math.sqrt(max(half * half - x * x, 0.0)) - 0.06 for x in xs]
                poly = [(sg * a, 0.0)] + [(sg * x, z) for x, z in zip(xs, top)] + [(sg * b, 0.0)]
                if sg < 0:
                    poly = poly[::-1]
                if A._area(poly) < 0:
                    poly = poly[::-1]
                pr = rng.uniform(-0.03, 0.04)
                U.prism_xz(bm, poly, -th - pr, th + pr, bevel=0.1, mat=TEAL, sharp=50)
            for zc in (spring * 0.22, spring * 0.78):       # bronze strap hinges, both faces, pointed curl ends
                for yy, s2 in ((-th - 0.1, -1), (th + 0.1, 1)):
                    xa, xb = sg * (half + 0.05), sg * (half * 0.32)
                    U.box(bm, min(xa, xb), max(xa, xb), yy - 0.09, yy + 0.09, zc - 0.28 * k, zc + 0.28 * k, bevel=0.05,
                          mat=BRZ)
                    U.horn(bm, (xb, yy, zc), (-sg, 0, 0.0), (0, 0, 1), 0.32 * k, turns=0.7, r0=0.26 * k, r1=0.1,
                           sides=4, n=5, sx=1.0, sy=0.5, mat=BRZ)
                    for t_ in (0.3, 0.8):
                        A.rivet(bm, (xa + (xb - xa) * t_, yy + s2 * 0.08, zc), (0, s2, 0), 0.12 * k + 0.03)
            # ring handles near the meeting edge, both faces
            for yy, s2 in ((-th - 0.12, -1), (th + 0.12, 1)):
                hz = spring * 0.55
                A.rivet(bm, (sg * 0.9 * k, yy, hz + 0.45 * k), (0, s2, 0), 0.3 * k)
                sub = bmesh.new()
                C.torus(sub, S(0.62 * k), S(0.13 * k + 0.04), seg=10, sides=4)
                bmesh.ops.transform(sub, matrix=C.trs((S(sg * 0.9 * k), S(yy + s2 * 0.12), S(hz - 0.2 * k)),
                                                       (0, 0, 0)), verts=sub.verts[:])
                U.merge(bm, sub, BRZ, True)
        ob = C.obj_from_bm(NAME, bm, [], sharp=40)
        A.finish(ob, z={TEAL: dict(z0=-spring * 0.6, z1=spring + half + 2), BRZ: dict(z0=-2, z1=spring + half)}, seed=95)
    A.run(NAME, build, budget=2000 if not suffix else 2500,
          feature="Closed pair of leaves in the XZ plane, both faces dressed; meeting edge on X = 0.",
          pivot=f"bottom centre of the opening, same as L2_PortalSwirl{suffix}", sheet=((25, 10), (205, 10)))


if __name__ == "__main__":
    for nm, fn in (("LaunchHoop", launch_hoop), ("LaunchHoop_Ribbon", hoop_ribbon), ("GrappleRing", grapple_ring),
                   ("BarRung", bar_rung)):
        if A.want(nm):
            fn()
    for tag in KICKS:
        if A.want("KickBlockTrim") or A.want("KickBlockTrim_" + tag):
            nm, b = kick_trim(tag)
            W, H, D, F, cnt = KICKS[tag]
            A.run(nm, b, budget=1200, feature="Footprint X x Y = the kick block's X x Z; kick faces left bare.",
                  pivot=f"collision footprint centre, Z 0 = kick block bottom; foot from Z {F - 0.4:g}, cap top Z {H:g}",
                  sheet=((35, 15), (215, 15)))
    for suf in ARCH:
        if A.want("PortalSwirl" + suf):
            portal(suf)
        if A.want("GateDoors" + suf):
            doors(suf)

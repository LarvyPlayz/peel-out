"""L2_HR_Peel: the Great Peel crown (K1 / S01 top right / S02). Five broad, thick strips of banana peel (lens section
30-40 studs wide, 3-5 thick, soft crease on top, rib underneath, chamfered thickness band) arch up out of an open cup,
sweep outward and a little down, then turn UP into bold crescent horns whose tips point back inward.
Two "book pages" rise from a low point at the front centre, banked toward the viewer, and sweep out left and
right; two side-back petals and a centre-back petal carry the high horns. The V between the pages shows the sun core
(L2_HR_Peel_Glow). 120 x 40 x 120 studs, pivot = centre of the boss underside (mounts on the trunk
top at Y ~ 50). Front = Blender -Y."""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C
import l2_hrb_util as U
import l2_mat as M

NAME = "L2_HR_Peel"
W, H = 100.0, 100.0 / 3.0   # pass6 H2: span 120 -> 100 (uniform, the approved shape kept) to fit the K1 frame
NB, NH = 17, 12          # rings: body (root -> droop), horn
TOP = tuple(C._srgb(h) for h in ("#E8B3A8", "#F6CFA4", "#FFEFCF"))      # shade, mid, lit (cream-peach top)
BOT = tuple(C._srgb(h) for h in ("#C4688C", "#EE7F98", "#F8AEB2"))      # pass13: saturated K1 pink, rose (no lavender) shade
LIP = 1.2               # pass5 rolled rim lip (natural studs, before the fit)
import l2_hrb_peelmask as PM
GLOW = ("#FFF0CE", "#FFE2B8", "#FFC79A")

# az (deg from +Y toward +X), root (r, z), crest control (r, z), droop end P (r, z), tangent at P (deg), horn radius,
# horn turn (deg), max width, swirl (lateral drift, studs), bank toward the front (deg), edge droop
PETALS = [
    # pass13: mirror-symmetric about X = 0 (each left petal = mirror of its right partner, the mean of the old pair)
    (123, (2, 0), (14, 51.5), (57.5, 4.5), -29, 17.25, 237, 42, 5.0, 22, 9.0),     # front right "book page"
    (-123, (2, 0), (14, 51.5), (57.5, 4.5), -29, 17.25, 237, 42, -5.0, 22, 9.0),   # front left "book page"
    (55, (2, 6), (12, 59.5), (49.5, 20.5), -19, 14.75, 238, 36, 4.0, 8, 8.0),      # back right (high horn)
    (-55, (2, 6), (12, 59.5), (49.5, 20.5), -19, 14.75, 238, 36, -4.0, 8, 8.0),    # back left
    (0, (2, 8), (10, 62), (44, 24), -14, 14.5, 232, 34, 0.0, 0, 8.0),              # centre back (tallest horn)
]


def spine2d(root, hump, P, th0, R0, turn):
    """(r, z) spine: bezier root -> P (arching over `hump`), then a tightening crescent arc turning `turn` degrees."""
    root, hump, P = Vector(root), Vector(hump), Vector(P)
    t0 = Vector((math.cos(math.radians(th0)), math.sin(math.radians(th0))))
    dense = U.bezier(root.to_3d(), hump.to_3d(), (P - t0 * 22).to_3d(), P.to_3d(), 120)
    dense = [Vector((p.x, p.y)) for p in dense]
    acc = [0.0]
    for a, b in zip(dense, dense[1:]):
        acc.append(acc[-1] + (b - a).length)
    body = []
    for i in range(NB + 1):                      # even arc length, a bit denser near the root (steep cup wall)
        target = acc[-1] * (i / NB) ** 1.15
        j = next(k for k in range(len(acc)) if acc[k] >= target - 1e-9)
        body.append(dense[j])
    horn, p, th = [], P.copy(), math.radians(th0)
    steps = 4 * NH
    dth = math.radians(turn) / steps
    for k in range(steps):
        R = R0 * (1 - 0.5 * (k + 0.5) / steps)
        th += dth
        p = p + Vector((math.cos(th - dth / 2), math.sin(th - dth / 2))) * R * dth
        if (k + 1) % 4 == 0:
            horn.append(p.copy())
    return body + horn


def petal(bm, spec, k, lay_s, lay_x):
    az, root, hump, P, th0, R0, turn, wmax, swirl, bank_deg, droop = spec
    a = math.radians(az)
    d = Vector((math.sin(a), math.cos(a), 0))
    lat = Vector((math.cos(a), -math.sin(a), 0))
    pts2 = spine2d(root, hump, P, th0, R0, turn)
    acc = [0.0]
    for p0, p1 in zip(pts2, pts2[1:]):
        acc.append(acc[-1] + (p1 - p0).length)
    sv = [x / acc[-1] for x in acc]
    sh = sv[NB]                                  # where the horn starts
    spine = [d * p.x + Vector((0, 0, p.y)) + lat * swirl * (0.5 * s * s + 1.7 * s ** 6) for p, s in zip(pts2, sv)]
    wid, thk, dro, cre, rib, bnk, lip = [], [], [], [], [], [], []
    bsign = 1.0 if lat.y < 0 else -1.0             # + rolls the top toward -Y (front)
    for i, s in enumerate(sv):
        rise = min(1.0, s / 0.12)
        w = 17 + (wmax - 17) * (3 * rise ** 2 - 2 * rise ** 3)
        if s > 0.62:                             # taper only in the last third: horn ends in a crescent point
            u = (s - 0.62) / 0.38
            w = wmax * (1 - u) ** 1.6 + 0.8 * u
        if i <= NB:
            t = s / sh
            th = 5.2 - 0.9 * t
            dr = droop * math.sin(math.pi * min(1.0, t * 1.1)) * min(1.0, t * 3)
        else:
            u = (s - sh) / (1 - sh)
            th = 3.8 + 9.0 * math.sin(math.pi * u ** 0.8) * (1 - u) ** 0.35   # fat middle of the crescent
            th = max(th * (1 - u ** 3) + 0.9 * u ** 3, 0.9)
            dr = 0.0
        fade = 1 - max(0.0, (s - 0.55) / 0.45)
        wid.append(w)
        thk.append(th)
        dro.append(dr)
        cre.append(0.9 * fade * min(1.0, s * 6))
        rib.append(3.4 * fade * min(1.0, s * 6))
        lip.append(LIP * min(1.0, s * 5) * (1 - max(0.0, (s - 0.7) / 0.3)))
        bnk.append(bsign * math.radians(bank_deg) * min(1.0, s * 4) * max(0.0, 1 - max(0.0, (s - 0.5) / 0.2)))
    U.strip(bm, spine, lat, wid, thk, dro, cre, rib, sv, lay_s, lay_x, bank=bnk, lip=lip)


def symmetry(me, ps):
    """pass13 acceptance: the crown is mirror-symmetric about X = 0 (studs)."""
    P = [v.co / C.STUD for v in me.vertices]
    xr, xl = max(p.x for p in P), -min(p.x for p in P)
    zr, zl = max(p.z for p in P if p.x > 0), max(p.z for p in P if p.x < 0)
    mx = sum(p.x for p in P) / len(P)
    tips = [p for p, a in zip(P, ps) if a.value > 0.999 and p.y < 0]     # last ring of the two front horns
    tr = [p.z for p in tips if p.x > 0]
    tl = [p.z for p in tips if p.x < 0]
    hr, hl = sum(tr) / len(tr), sum(tl) / len(tl)
    print(f"[peel-sym] max|x| +X {xr:.3f} -X {xl:.3f}; top z +X {zr:.3f} -X {zl:.3f}; mean x {mx:.4f}; "
          f"front horn tips z R {hr:.3f} L {hl:.3f} (n {len(tr)}/{len(tl)})")
    assert abs(xr - xl) <= 0.01 * max(xr, xl) and abs(zr - zl) <= 0.01 * max(zr, zl), "crown not mirror-symmetric"
    assert abs(mx) < 0.3 and abs(hr - hl) <= 0.5, "crown leans to one side"


def build():
    bm = bmesh.new()
    lay_s = bm.verts.layers.float.new("ps")
    lay_x = bm.verts.layers.float.new("px")
    for k, spec in enumerate(PETALS):
        petal(bm, spec, k, lay_s, lay_x)
    # boss: fat six-lobed calyx knot under the petal roots (seen from the plaza below)
    nb = len(bm.verts)
    prof = [(0, -1.2), (4.5, -0.8), (9.0, 0.8), (12.5, 3.0), (14.2, 6.5), (13.0, 9.8), (9.0, 12.0), (0, 12.4)]
    C.lathe(bm, [(C.s(r), C.s(z)) for r, z in prof], 12, mat=3, phase=math.radians(5),
            warp=lambda v, k, i: v * (1 + 0.08 * math.cos(6 * k * 2 * math.pi / 12)) if 0 < i < 7 else v)
    bm.verts.ensure_lookup_table()
    for v in bm.verts[nb:]:
        v[lay_s], v[lay_x] = 0.0, 0.0
    ob = C.obj_from_bm(NAME, bm, [], sharp=48)
    g = bmesh.new()
    prof = [(0, 10.0), (7.0, 12.0), (10.5, 19.0), (10.0, 26.0), (6.0, 31.0), (0, 32.5)]
    C.lathe(g, [(C.s(r), C.s(z)) for r, z in prof], 9, mat=0, warp=lambda v, k, i: v + Vector((0, C.s(5), 0)))
    glow = C.obj_from_bm(NAME + "_Glow", g, [], smooth=True)
    lo, hi = U.extents()
    print("peel natural extents", lo, hi)
    # pass5: the approved fit factors are frozen (natural extents of the approved shape: x 143.73, y 121.31, z 51.68),
    # so the thicker rim lip / rib cannot rescale the approved front elevation
    U.place(C.BUILT, sx=W / 143.7323, sy=W / 121.3059, sz=H / 51.6750)
    lo, hi = U.extents()
    print("peel extents", lo, hi)
    # pass13: the one-sided pinwheel shear (SWIRL 0.15) is removed: it pulled the +X horn toward the spawn camera
    me = ob.data
    ps, px = me.attributes["ps"].data, me.attributes["px"].data
    zr = (lo.z, hi.z)
    symmetry(me, ps)
    sun = Vector((-0.4, -0.5, 0.75)).normalized()

    def colour(p, li, co, n):
        vi = me.loops[li].vertex_index
        s, x = ps[vi].value, px[vi].value
        zn = (co.z - zr[0]) / (zr[1] - zr[0])
        lit = max(0.0, n.dot(sun))
        m = p.material_index
        if m == 3:                                   # calyx boss: underside palette, darker at the bottom
            return U.ramp(0.4 + 0.5 * zn, *BOT)
        if m == 1:                                   # cream top: lit on the crown, peach toward the rim
            t = 0.35 + 0.45 * zn + 0.3 * lit - 0.25 * x ** 2
            return U.ramp(t, *TOP)
        if m == 2:                                   # thickness band: cream rim catching the light
            return U.ramp(0.62 + 0.25 * lit + 0.1 * zn, *TOP)
        # underside: rose heart near the stem, pink toward the rim; outer face of the horns warms to peach
        # pass13: base 0.5 -> 0.64, less of the underside falls to the shade stop (it read mauve from the spawn camera)
        t = 0.64 + 0.45 * x ** 1.3 + 0.25 * min(1.0, s * 1.6) + 0.15 * lit - 0.4 * max(0.0, 1 - s * 5)   # deep fold
        t += 0.32 if x < 0.06 else (-0.22 if x < 0.34 else 0.0)       # pale centre rib between two shadow grooves
        c = U.ramp(t, *BOT)
        hw = min(1.0, max(0.0, (s - 0.62) / 0.25))
        return c.lerp(U.ramp(0.3 + 0.4 * zn + 0.2 * lit, *TOP), hw * 0.85)

    U.paint_by(ob, colour, ao=0.35, ao_dist=6.0)
    C.paint(glow, *GLOW, ao=0.0, ground=None, warm=0.0, cool=0.0)
    for nm in ("ps", "px"):
        me.attributes.remove(me.attributes[nm])
    M.assign_map(ob, {0: "PeelInner", 1: "Peel", 2: "Peel", 3: "PeelInner"})
    M.soften(ob, lambda p: p.material_index in (1, 2))      # the rolled lip reads round, no extra tris
    # pass13: the approved outline was itself lopsided (mirror IoU 0.917); mirroring it moves edges <= 5.25 studs (IoU 0.946)
    PM.check([ob], scale=W / 120.0, max_growth=5.5, max_removed=800)


def extra():
    U.render_free("lobby2/peel_from_below", cam_loc=(-26, -140, -62), target=(0, 0, 0), lens=30, fill=1.4)


if __name__ == "__main__":
    M.run(NAME, build, budget=12000, sheet=((35, 18), (215, 18), (0, 88), (0, 5)),
          feature="Two book-page petals open toward the front (-Y) from a low V at the front centre; the tallest horn "
                  "is the centre-back petal (+Y).",
          pivot="centre of the boss underside (mount on the trunk top, Y ~ 50); front petals hang a few studs below it")
    extra()

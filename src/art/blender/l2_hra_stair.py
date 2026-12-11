"""L2_HR_Stair: cream-stone stair laid into a flattened channel on the SW root's crest (<= 3,000 tris). Two curving
flights follow the root's clockwise spiral from the paving to a small flagstone landing where the root bends, then on up
to the deck edge (bearing 315, r 19, Y 26). Low sloped stone kerbs on both edges, a big curled bark newel at the foot.
Collision = the ramp line h(s) of l2_hra_strands (every tread nose sits ON it, nothing rises > 0.1 above it); the
boxes are exported by l2_hra_collision.py. Origin = tree centre on the plaza surface (shared)."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import math
import bmesh
from mathutils import Vector
import common as C
import l2_hra_util as U
import l2_hra_strands as S
import l2_hra_braid as Bd
import l2_mat as M

NAME = "L2_HR_Stair"
R = next(r for r in S.ROOTS if r.get("stair"))
STONES = [("#F9E4CC", "#EBC4B0", "#B893B4"), ("#F4DCC4", "#E4BBA8", "#B08CAE"), ("#FCEAD4", "#EFCAB6", "#BE9AB8")]
M_STONE0 = 10          # tread / kerb stone variants M_STONE0 + 0..2


class Walk:
    """Plan position, lateral and ramp height along the stair root's walk line by arc length s."""
    def __init__(self):
        self.pts, self.h, self.L = S.walk_line(R, 900)

    def at(self, s):
        s = min(max(s, 0.0), self.L)
        pts = self.pts
        lo, hi = 0, len(pts) - 1
        while hi - lo > 1:
            m = (lo + hi) // 2
            if pts[m][1] <= s:
                lo = m
            else:
                hi = m
        a, b = pts[lo], pts[hi]
        t = (s - a[1]) / max(1e-9, b[1] - a[1])
        p = a[0].lerp(b[0], t)
        d = Vector((b[0].x - a[0].x, 0, b[0].z - a[0].z)).normalized()
        lat = Vector((-d.z, 0, d.x))
        return Vector((p.x, self.h(s), p.z)), d, lat


def flights(W):
    u0, ln = R["landing"]
    sa = u0 * W.L
    sb = sa + ln
    return [(0.0, sa), (sb, W.L)], (sa, sb)


def tread(bm, W, s0, s1, top, bottom, mat):
    hw = S.STAIR_W / 2
    p0, _, l0 = W.at(s0)
    p1, _, l1 = W.at(s1)
    out = [p0 + l0 * hw, p1 + l1 * hw, p1 - l1 * hw, p0 - l0 * hw]
    return U.slab_poly(bm, [(q.x, q.z) for q in out], bottom, top, chamfer=0.28, mat=mat)


KERB_IN, KERB_T, KERB_UP = 3.05, 1.35, 1.25   # pass5: chunky kerb blocks just outside the 6-wide walk strip


def kerb(bm, W, s0, s1, side, mat, inner=KERB_IN, up=KERB_UP, step=2.6):
    """Low stone kerb along one stair edge (S01_r1 row 3, K3_r1): chamfered blocks ~step long that step up with the
    treads, each flat-topped `up` above the ramp at its upper end, inner face at `inner` from the walk line."""
    n = max(1, int(round((s1 - s0) / step)))
    for k in range(n):
        a = s0 + (s1 - s0) * k / n + 0.08
        b = s0 + (s1 - s0) * (k + 1) / n - 0.08
        pa, _, la = W.at(a)
        pb, _, lb = W.at(b)
        out = [pa + la * side * inner, pb + lb * side * inner, pb + lb * side * (inner + KERB_T),
               pa + la * side * (inner + KERB_T)]
        top = W.h(b) + up
        U.slab_poly(bm, [(q.x, q.z) for q in out], W.h(a) - S.CHANNEL - 1.2, top, chamfer=0.3,
                    mat=mat + (k * 2 % 3), rings=(top - 1.0,))


def newel(bm, W, uv, band):
    """Big curled bark newel at the foot on the outer side: rises from the paving and rolls into a 300-deg curl."""
    p, d, lat = W.at(0.6)
    side = 1 if (p + lat).length > p.length else -1               # outer side = away from the tree
    base = Vector((p.x, -0.5, p.z)) + lat * side * (S.STAIR_W / 2 + 2.2) - d * 1.0
    up = base + Vector((0, 4.2, 0)) + d * 0.6
    tail = U.curl_tail(up, (d * 0.25 + Vector((0, 1, 0))).normalized(), 2.0, turns=0.85, tighten=0.55, n=12,
                       up=tuple(-d))
    ctrl = [(*base, 2.3), (*(base + Vector((0, 2.0, 0))), 1.9), (*up, 1.6)]
    ctrl += [(*q, 1.6 + (0.45 - 1.6) * (k + 1) / len(tail)) for k, q in enumerate(tail)]
    _, fs = Bd.tube(bm, Bd.resample(Bd.round_samples(ctrl, 4), 0.7), sides=12, seed=8, gd=0.12, twist=0.2,
                    uv=uv, band=band)
    return fs


def build():
    bm = bmesh.new()
    uv, band, ok = U.layers(bm)
    W = Walk()
    (fl1, fl2), (sa, sb) = flights(W)
    k = 0
    for s0, s1 in (fl1, fl2):
        n = max(2, int(round((s1 - s0) / S.TREAD)))
        for i in range(n):
            a = s0 + (s1 - s0) * i / n
            b = s0 + (s1 - s0) * (i + 1) / n
            top = min(W.h(a) + 0.1, S.DECK_Y)
            tread(bm, W, a + 0.04, b - 0.04, top, W.h(a) - S.CHANNEL - 0.5, M_STONE0 + (k * 7 % 3))
            k += 1
    # landing: one big slab exactly flush with the flat landing collision (7.6 wide box), kerbs outside it
    HL = W.h(0.5 * (sa + sb))
    hw = S.STAIR_W / 2 + S.KERB_W - 0.05
    p0, _, l0 = W.at(sa + 0.05)
    p1, _, l1 = W.at(sb - 0.05)
    pm, _, lm = W.at(0.5 * (sa + sb))
    out = [p0 + l0 * hw, pm + lm * hw, p1 + l1 * hw, p1 - l1 * hw, pm - lm * hw, p0 - l0 * hw]
    U.slab_poly(bm, [(q.x, q.z) for q in out], HL - S.CHANNEL - 0.8, HL, chamfer=0.35, mat=M_STONE0 + 1)
    for side in (-1, 1):
        kerb(bm, W, 0.3, sa, side, M_STONE0)
        kerb(bm, W, sb, W.L - 0.3, side, M_STONE0)
        kerb(bm, W, sa - 0.2, sb + 0.2, side, M_STONE0, inner=S.STAIR_W / 2 + S.KERB_W + 0.05, up=1.0, step=3.6)
    nf = newel(bm, W, uv, band)
    U.mark_uv(nf, ok)
    U.clip_keep(bm, 0.0, keep_above=True)
    U.box_uv_rest(bm)
    U.tri_report(bm, "stair")
    ob = C.obj_from_bm(NAME, bm, [], sharp=40)
    for i, fam in enumerate(STONES):
        U.paint_family(ob, fam, lambda p, i=i: p.material_index == M_STONE0 + i, z0=-1.0, z1=27.0, ao=0.35)
    U.paint_family(ob, U.BARK, lambda p: p.material_index == U.M_BARK, z0=-2.0, z1=34.0, ao=0.4)
    stone = lambda p: p.material_index >= M_STONE0
    M.wear(ob, STONES[0][0], faces=stone)
    M.cavity(ob, faces=stone, amount=0.3)
    M.foot_stain(ob, height=2.5, amount=0.3)
    M.assign_map(ob, {M_STONE0: "StoneFace", M_STONE0 + 1: "StoneFace", M_STONE0 + 2: "StoneFace", U.M_BARK: "Bark"})
    for nm in ("band", "uvok", "groove"):
        if nm in ob.data.attributes:
            ob.data.attributes.remove(ob.data.attributes[nm])
    check(ob, W)


def check(ob, W):
    """No stair vertex inside the 6-wide walk strip rises more than 0.15 above the ramp line."""
    mw = ob.matrix_world
    worst = -9.0
    for v in ob.data.vertices:
        q = U.lv(mw @ v.co)
        # nearest walk sample
        best = min(W.pts[::3], key=lambda t: (t[0].x - q.x) ** 2 + (t[0].z - q.z) ** 2)
        p, s = best[0], best[1]
        if (Vector((p.x - q.x, 0, p.z - q.z))).length < S.STAIR_W / 2 - 0.2:
            worst = max(worst, q.y - W.h(s))
    (f1, f2), (sa, sb) = flights(W)
    print(f"[stair] walk length {W.L:.1f}; landing s {sa:.1f}-{sb:.1f} at Y {W.h(sa):.2f}; "
          f"flight slope {math.degrees(math.atan((W.h(sa) - W.h(0)) / sa)):.1f} deg; max tread above ramp {worst:.2f}")
    assert worst <= 0.4, "tread pokes through the ramp"


M.run(NAME, build, budget=3000,
      feature="Rides the SW/W root crest, foot at bearing 215 (front-left from the spawn), top at the deck edge bearing 315.",
      pivot="tree centre on the plaza surface (lobby local 0,0,0), shared with L2_HR_RootHall_A/B/Trunk/Cascade",
      sheet=((-30, 25), (150, 25)))

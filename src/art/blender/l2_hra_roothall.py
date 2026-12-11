"""L2_HR_RootHall_A (east, x >= 0) and L2_HR_RootHall_B (west, x < 0): the root cathedral below Y 24, <= 20,000 tris
each. Four great roots spiral up clockwise (seen from above) from knuckled, toe-curled feet on the paving to the deck
edge (r 19, Y 26) and tuck under the deck into the braid; their crests are flattened 7-9 wide walking bands lying
exactly on the walk lines of l2_hra_strands (collision is derived from the same numbers: l2_hra_collision.py).
Secondary roots loop between them, a vault boss closes the hall ceiling, knots, burls, a lantern hollow, vines with
leaves and blossoms. Built and painted as one mesh, then cut at x = 0 into the two halves (identical seam vertices).
Origin = tree centre on the plaza surface (shared with Trunk / Stair / Cascade / Deck). Front (spawn, +z) = Blender -Y."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import math, random
import bmesh
from mathutils import Vector
from mathutils.kdtree import KDTree
import common as C
import l2_hra_util as U
import l2_hra_strands as S
import l2_hra_braid as Bd
import l2_mat as M

NAME = "L2_HR_RootHall"
BUDGET = 17500            # per half; every material part <= 18,000 (hero tree, style.md §6)
PART_MAX = 18000
WORN = "#F2C29E"          # crest band, worn smooth and clearly lighter than the flanks (K3_r1)
MAUVE = "#86608E"         # feet drift toward the paving (S02_r1b)
VAULT = [(S.CORE[k][1], S.CORE[k][0]) for k in range(len(S.CORE) - 1, -1, -1) if S.CORE[k][0] <= S.SEAM_Y + 0.6]

# Secondary roots (pure dress): (host root, host fraction along its samples, side, end point, end radius, r0, seed)
# Secondary roots (pure dress, 3-4 thick): loop out of a great root's flank, rise, and dive steeply into the paving as
# round arches. (host, fraction along the host's crest samples, side +1 outer / -1 inner, ground point, loop height, r0)
SECONDARY = [
    ("SE", 0.80, -1, S.polar(229, 31.0, -1.0), 6.0, 1.9),    # left leg of the central arch (seen from the spawn)
    ("SE", 0.50, 1, S.polar(127, 46.0, -1.0), 7.0, 1.9),     # east flank -> east paving
    ("SE", 0.30, -1, S.polar(118, 25.0, -1.0), 5.0, 1.6),    # under the SE root -> inside the hall, east of the pools
    ("NW", 0.50, 1, S.polar(318, 51.0, -1.0), 7.0, 1.9),     # behind
    ("NE", 0.50, 1, S.polar(50, 52.0, -1.0), 6.5, 1.8),      # NE flank -> east paving
    ("SW", 0.30, 1, S.polar(244, 53.0, -1.0), 6.0, 1.9),     # stair root's outer flank -> west paving
]
KNOTS = [("SE", 0.30, 1, 1.7), ("SE", 0.62, -1, 1.4), ("SW", 0.30, 1, 1.6), ("SW", 0.70, -1, 1.5), ("NW", 0.34, -1, 1.7),
         ("NW", 0.66, 1, 1.4), ("NE", 0.36, 1, 1.6), ("NE", 0.70, -1, 1.3),
         # material pass: more knots (review: too few)
         ("SE", 0.48, 1, 1.3), ("SE", 0.40, -1, 1.5), ("SE", 0.75, 1, 1.3), ("SW", 0.58, -1, 1.4), ("NW", 0.50, 1, 1.5),
         ("NW", 0.80, -1, 1.3), ("NE", 0.52, -1, 1.4), ("NE", 0.80, 1, 1.5)]
HOLLOW = ("SE", 0.22, 1)
# leaf rosettes with blossoms on the root flanks: (host, fraction, side, size)
ROSETTES = [("SE", 0.70, 1, 1.1), ("SE", 0.55, -1, 1.0), ("SE", 0.86, 1, 0.9), ("SW", 0.25, 1, 1.1), ("SW", 0.62, 1, 1.0),
            ("SW", 0.72, -1, 0.9), ("NW", 0.45, 1, 1.0), ("NW", 0.75, -1, 1.0), ("NE", 0.55, 1, 1.0), ("NE", 0.30, -1, 0.9),
            ("SE", 0.40, 1, 1.0), ("NW", 0.25, 1, 0.9)]  # lantern hollow on the SE root's outer flank, near the foot
VINES = [("SE", 1, 0.25, 0.75, 5, 3), ("SE", -1, 0.55, 0.92, 3, 2), ("SW", -1, 0.18, 0.62, 5, 3),
         ("NW", 1, 0.20, 0.70, 4, 2), ("NE", -1, 0.25, 0.75, 4, 2), ("SW", 1, 0.06, 0.38, 3, 2),
         # material pass: more vines draped over the flanks (review: too few)
         ("SE", -1, 0.10, 0.45, 4, 2), ("NW", -1, 0.45, 0.90, 4, 3), ("NE", 1, 0.50, 0.92, 4, 2), ("SW", 1, 0.55, 0.85, 3, 2)]

_CACHE = {}
# Toe steps (layout sign-off 2026-12-10, lobby2-collision.json RootToe_*): 2.3-high collision steps in front of the SE,
# NE and NW knuckles. (centre x, z, plan yaw: local X axis (R00, R20), width X, length Z, top). Dressed as a thick
# toe-root whose worn top is flat exactly at the step top, curling down into the paving at its outer end.
TOE_STEPS = [
    dict(name="SE", c=(37.3823, -10.0498), ax=(-0.9999, 0.0112), w=7.0, l=6.3, top=2.3),
    dict(name="NE", c=(14.6436, -39.666), ax=(-0.6319, 0.775), w=4.0, l=4.3, top=2.3),
    dict(name="NW", c=(-44.6299, 3.3921), ax=(0.9832, 0.1826), w=7.0, l=6.3, top=2.3),
]


def toe_frame(t):
    """Plan frame of a toe box: centre, unit width axis X, unit length axis Z (pointing away from its root's foot)."""
    c = Vector((t["c"][0], 0, t["c"][1]))
    ex = Vector((t["ax"][0], 0, t["ax"][1])).normalized()
    ez = Vector((-ex.z, 0, ex.x))          # Roblox local Z = (R02, R22) = (-R20, R00) for a yaw-only CFrame
    R = root(t["name"])
    foot = S.walk_line(R, 40)[0][0][0]
    if (c + ez - foot).length < (c - ez - foot).length:
        ez = -ez
    return c, ex, ez


def in_toe_box(q, margin=0.6):
    for t in TOE_STEPS:
        c, ex, ez = toe_frame(t)
        if abs((q - c).dot(ex)) <= t["w"] / 2 + margin and abs((q - c).dot(ez)) <= t["l"] / 2 + margin:
            return True
    return False


def clear_ew_way(bm):
    """E-W way (l2_hra_collision.clearances: within 2.5 of the route, >= 10 headroom): dress (vines, leaves, blossoms)
    hanging into it is removed; the toe-step dressing (the layout's own 2.3 step lies ~1 stud off the line) is exempt."""
    def bad(v):
        q = U.lv(v.co)
        if not 0.05 < q.y < S.EW_CLEAR + 0.3 or in_toe_box(q):
            return False
        p = Vector((q.x, 0, q.z))
        return min((p - (a + (b - a) * max(0.0, min(1.0, (p - a).dot(b - a) / (b - a).length_squared)))).length
                   for a, b in zip(Bd.EW_ROUTE, Bd.EW_ROUTE[1:])) < 2.7
    faces = [f for f in bm.faces if f.material_index != U.M_BARK and any(bad(v) for v in f.verts)]
    isl = set()
    stack = list(faces)
    while stack:   # the whole leaf / blossom / vine piece the offending faces belong to
        f = stack.pop()
        if f in isl:
            continue
        isl.add(f)
        stack += [g for e in f.edges for g in e.link_faces if g not in isl and g.material_index != U.M_BARK]
    bmesh.ops.delete(bm, geom=list(isl), context="FACES")
    for v in [v for v in bm.verts if bad(v)]:   # a root underside a hair low: lift it to the clearance
        q = U.lv(v.co)
        if q.y > 7.0:
            q.y = S.EW_CLEAR + 0.35
            v.co = U.bl(q)
    left = sum(1 for v in bm.verts if bad(v))
    print(f"[ew] removed {len(isl)} dress faces from the E-W way; bark vertices left in it: {left}")
    for v in [v for v in bm.verts if bad(v)][::max(1, left // 8)]:
        q = U.lv(v.co)
        print(f"   ew-way bark ({q.x:.1f}, {q.y:.2f}, {q.z:.1f})")
    assert not left, "root body inside the E-W way"


def clamp_hall(bm):
    """pass6 H3: roots grow full-size over the hall path; anything over |x| < 7.5 (z -52..54) below floor + 13.3 is
    lifted to it, so the arches over the path get a broad flat soffit and the 13 headroom holds."""
    n = 0
    for v in bm.verts:
        q = U.lv(v.co)
        lim = S.floor_y(q.x, q.z) + S.NS_CLEAR + 0.3
        if abs(q.x) < S.NS_X + 0.5 and -52 < q.z < 54 and 0.6 < q.y < lim:
            q.y = lim
            v.co = U.bl(q)
            n += 1
    print(f"[hall] lifted {n} vertices to the 13.3 soffit")


def clamp_crests(bm, kd, pts):
    """Last guard for the fixed collision: a stray vertex (fattened knuckle flank) more than 0.1 above a walk band is
    pressed down to band + 0.1 (same window as check())."""
    n = 0
    for v in bm.verts:
        q = U.lv(v.co)
        t = band_top(kd, pts, q, half=3.2)
        if t is not None and t > 2.5 and t + 0.1 < q.y < t + 6.0 and math.hypot(q.x, q.z) > 19.3:
            q.y = t + 0.1
            v.co = U.bl(q)
            n += 1
    print(f"[crest] pressed {n} vertices onto the walk bands")


def clamp_toes(bm, band):
    """Anything (knuckle, toe curls) over a toe-step box is pressed down onto the step top: the knuckle's sheer front
    face at the box edge is the 2.3 riser the collision has."""
    for t in TOE_STEPS:
        c, ex, ez = toe_frame(t)
        for v in bm.verts:
            q = U.lv(v.co)
            if q.y > t["top"] and abs((q - c).dot(ex)) <= t["w"] / 2 and abs((q - c).dot(ez)) <= t["l"] / 2:
                q.y = t["top"]
                v.co = U.bl(q)
                v[band] = 1.0


def toe_step(bm, t, uv, band):
    """Fat toe-root through the step box: flat worn top at t['top'], rope flanks, nose rolling into the paving."""
    c, ex, ez = toe_frame(t)
    hw, hl, top = t["w"] / 2 - 0.15, t["l"] / 2, t["top"]
    t_w = t["w"] / 2
    yc = top - 1.2
    ctrl = [(*(c - ez * (hl + 2.5) + Vector((0, yc - 0.6, 0))), hw * 1.05),
            (*(c - ez * hl + Vector((0, yc, 0))), hw),
            (*(c + ez * (hl - 1.6) + Vector((0, yc, 0))), hw * 0.95),
            (*(c + ez * (hl - 0.4) + Vector((0, yc - 1.8, 0))), hw * 0.8),
            (*(c + ez * (hl + 0.1) + Vector((0, yc - 4.0, 0))), hw * 0.6)]   # nose dives in at the box edge (E-W way)
    smp = Bd.resample(Bd.round_samples(ctrl, 4), 0.8)
    for d in smp:   # flatter, wider-than-high root section; the top is clamped flat below
        d["ht"], d["hb"] = 2.2, max(1.6, d["a"] * 0.75)
    rings, fs = Bd.tube(bm, smp, sides=16, seed=hash(t["name"]) % 97, gd=0.16, twist=0.05, uv=uv, band=band)
    for v in {v for f in fs for v in f.verts}:   # never past the box's outer end / sides (E-W way runs 1 stud off SE)
        q = U.lv(v.co)
        qu, qt = (q - c).dot(ex), (q - c).dot(ez)
        if qt > hl + 0.2 or abs(qu) > t_w + 0.3:
            q = q + ez * (min(qt, hl + 0.2) - qt) + ex * (max(-t_w - 0.3, min(t_w + 0.3, qu)) - qu)
            v.co = U.bl(q)
    for v in {v for f in fs for v in f.verts}:   # pass6: off the E-W way (its check radius 2.5 + 0.15)
        q = U.lv(v.co)
        p = Vector((q.x, 0, q.z))
        for a, b in zip(Bd.EW_ROUTE, Bd.EW_ROUTE[1:]):
            near = a + (b - a) * max(0.0, min(1.0, (p - a).dot(b - a) / (b - a).length_squared))
            d = p - near
            if 1e-6 < d.length < 2.65:
                p = near + d * (2.65 / d.length)
        v.co = U.bl(Vector((p.x, q.y, p.z)))
    for f in fs:
        for v in f.verts:
            q = U.lv(v.co)
            inside = abs((q - c).dot(ex)) <= t["w"] / 2 + 0.05 and abs((q - c).dot(ez)) <= hl + 0.05
            lim = top if inside else top - 0.35
            if q.y > lim - 0.25:
                q.y = lim
                v.co = U.bl(q)
                v[band] = 1.0 if inside else 0.5


def root(name):
    return next(R for R in S.ROOTS if R["name"] == name)


def walk_tree():
    """KD-tree over every walk band (crest) point in plan: (x, 0, z) -> (h, root name)."""
    pts = []
    for R in S.ROOTS:
        w, h, L = S.walk_line(R, 600)
        pts += [(p, R) for p, _, _ in w]
        if R.get("flat_tail"):
            pts += [(p, R) for p, t in S.tail_line(R, 80) if t < 0.75]
    kd = KDTree(len(pts))
    for i, (p, _) in enumerate(pts):
        kd.insert((p.x, 0, p.z), i)
    kd.balance()
    return kd, pts


def band_top(kd, pts, p, half=3.6):
    """Walkable crest height over p (lobby) or None."""
    hit = kd.find((p.x, 0, p.z))
    if hit[2] > half:
        return None
    q, R = pts[hit[1]]
    return q.y + (S.CHANNEL if R.get("stair") else 0.0)


def bezier(p0, p1, p2, p3, n):
    out = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        out.append(p0 * u ** 3 + p1 * 3 * u * u * t + p2 * 3 * u * t * t + p3 * t ** 3)
    return out


def secondary(bm, smps, uv, band, ok):
    # start points from the un-thickened step_v1 strands: identical legs to the fixed collision boxes
    # (l2_hra_collision.secondaries); the start now lies inside the fatter root, so no seam shows
    smps = {R["name"]: Bd.resample(Bd.root_samples(R), S.step_v1) for R in S.ROOTS}
    for n, (host, frac, side, end, lift, r0) in enumerate(SECONDARY):
        smp = smps[host]
        crest_n = sum(1 for d in smp if d["crest"])
        i = int(frac * crest_n)
        p, lat, t = Bd.side_point(smp, i, side, drop=0.45)
        end = Vector(end)
        out = Vector((end.x - p.x, 0, end.z - p.z))
        span = out.length
        out.normalize()
        # leaves the flank sideways and up, arcs over, and plunges near-vertically into the ground: a round arch
        pts = bezier(p - lat * 1.5, p + lat * 6.0 + out * 2.0 + Vector((0, min(lift, 2.5), 0)),
                     end - out * 1.5 + Vector((0, max(lift + 4.0, p.y - end.y + lift * 0.6), 0)), end, 14)
        m = len(pts) - 1
        ctrl = [(*q, r0 * (1.2 - 0.25 * k / m) + (0.9 if k == m else 0.0)) for k, q in enumerate(pts)]
        s2 = Bd.resample(Bd.round_samples(ctrl, 3), 1.35)
        _, fs = Bd.tube(bm, s2, sides=11, seed=200 + n, gd=0.14, twist=0.12, uv=uv, band=band)
        U.mark_uv(fs, ok)
        foot = Vector((end.x, 0.5, end.z))                          # a curled toe where it lands
        Bd.toe(bm, foot + out * 1.2, out, 0.7, 500 + n, uv, band)
        U.mark_uv(bm.faces, ok)


# pass6 H3: secondary root hoops in the empty plaza between the great roots + two drapes over great-root flanks.
# Dress only: kept out of every route (KEEP_OUT, crest bands, toes); legs below 8 clear get a collision footprint
# (docs/art-revamp2/heartroot-secondary-roots.json). hoop: (name, foot a (x, z), end b ((x, z) ground | (host, frac,
# side) root flank), apex centre-line Y, tube r). drape: (name, host, frac, side, run out (studs), tube r).
HOOPS = [("HoopW_Outer", (-42.0, 20.0), ("SW", 0.32, 1), 11.5, 2.4),
         ("HoopW_Inner", (-12.5, 14.0), (-23.0, -2.0), 11.5, 2.2),
         ("HoopE_Inner", (13.0, 15.0), (25.0, 4.0), 11.5, 2.2),
         ("HoopN_Inner", (14.0, -27.0), ("NE", 0.55, -1), 12.0, 2.3)]
DRAPES = [("DrapeNW", "NW", 0.18, 1, 6.0, 2.2), ("DrapeNE", "NE", 0.42, 1, 2.5, 2.2)]
KEEP_RECT = [(-7.5, 7.5, -52, 54, "hall path"), (6.0, 31.0, 24.0, 53.0, "east pools"), (-22.0, -6.0, 24.0, 53.0, "west pools"),
             (-7.0, 60.0, -50.0, -40.0, "chute lane")]
KEEP_LINE = [([(0, 66), (-22, 50), (-24.6, 35)], 4.0, "E04 west of the pools"),
             ([(-24, 50), (-40, 40), (-52, 22), (-57, 2)], 4.0, "E35 yard lane"),
             ([(33, 38.5), (40, 20), (42, 0), (42, -30), (50, -46)], 4.0, "E37 market street"),
             ([(p.x, p.z) for p in Bd.EW_ROUTE], 2.6, "E36 east-west way")]
KEEP_NODE = [((-24.6, 35), "N7"), ((-32.5, 5), "N8"), ((33, 38.5), "N17"), ((50, -46), "N22"), ((-57, 2), "N29"),
             ((-7, -45), "N33"), ((-40, -56), "N34"), ((-42, -30), "crane post")]
HOOP_FOOT = []   # filled by hoops(): footprint records for the json


def keep_out(q, pad):
    """Name of the route keep-out a point (lobby) falls in (pad = tube radius), else None. Keep-outs are ground routes:
    a point above their headroom (hall 13, E-W 10, others 8) is clear."""
    for x0, x1, z0, z1, nm in KEEP_RECT:
        if q.y < (13.5 if nm == "hall path" else 8.0) and x0 - pad <= q.x <= x1 + pad and z0 - pad <= q.z <= z1 + pad:
            return nm
    if q.y >= 10.5:
        return None
    p = Vector((q.x, 0, q.z))
    for line, r, nm in KEEP_LINE:
        for a, b in zip(line, line[1:]):
            a, b = Vector((a[0], 0, a[1])), Vector((b[0], 0, b[1]))
            t = max(0.0, min(1.0, (p - a).dot(b - a) / (b - a).length_squared))
            if (p - a - (b - a) * t).length < r + pad:
                return nm
    for (x, z), nm in KEEP_NODE:
        if math.hypot(q.x - x, q.z - z) < 6.0 + pad:
            return nm
    if in_toe_box(q, margin=1.0 + pad):
        return "toe step"
    return None


def hoop_tube(bm, ctrl, seed, uv, band):
    smp = Bd.resample(Bd.round_samples(ctrl, 6), 1.6)
    D = Bd.ring_data(smp, 15, seed, gd=0.3, twist=0.12, ribs=Bd.RIBS)
    _, fs = Bd.build_rings(bm, D, uv=uv, band=band)
    return smp, fs


def hoops(bm, smps, uv, band):
    up = Vector((0, 1, 0))
    tag = bm.faces.layers.int.get("hoop") or bm.faces.layers.int.new("hoop")   # before taking face references
    before = set(bm.faces)
    for n, (name, a, b, apex, r0) in enumerate(HOOPS):
        A = Vector((a[0], -1.0, a[1]))
        if isinstance(b[0], str):
            p, lat, t = Bd.side_point(smps[b[0]], int(b[1] * sum(1 for d in smps[b[0]] if d["crest"])), b[2], drop=0.2)
            Bend = p - lat * 1.5
            c2 = p + lat * 3.0 + up * max(2.0, apex - p.y)
        else:
            Bend = Vector((b[0], -1.0, b[1]))
            c2 = Bend + up * apex * 1.33
        pts = bezier(A, A + up * apex * 1.33, c2, Bend, 16)
        m = len(pts) - 1
        ctrl = [(*q, r0 * (1.25 - 0.3 * math.sin(math.pi * k / m))) for k, q in enumerate(pts)]
        smp, fs = hoop_tube(bm, ctrl, 700 + n, uv, band)
        foot_record(name, smp)
        for k, F in enumerate([A] + ([] if isinstance(b[0], str) else [Bend])):   # foot curls point away from the tree
            out = Vector((F.x, 0, F.z)).normalized()
            tip = Vector((F.x, 1.0, F.z)) + out * (r0 + 5.0)
            if keep_out(tip, 1.5):        # no room for a curl before the route: the leg just plunges in
                continue
            Bd.toe(bm, Vector((F.x, 0.5, F.z)) + out * r0, out, 0.8, 720 + 20 * k + n, uv, band)
    for n, (name, host, frac, side, run, r0) in enumerate(DRAPES):
        smp_h = smps[host]
        p, lat, t = Bd.side_point(smp_h, int(frac * sum(1 for d in smp_h if d["crest"])), side, drop=0.15)
        lat = Vector((lat.x, 0, lat.z)).normalized()
        g = Vector((p.x, -1.0, p.z)) + lat * run
        pts = bezier(p - lat * 2.5, p + lat * 3.0 + up * 0.5, g + up * (p.y * 0.8), g, 14)
        m = len(pts) - 1
        ctrl = [(*q, r0 * (1.0 + 0.25 * k / m)) for k, q in enumerate(pts)]
        smp, fs = hoop_tube(bm, ctrl, 760 + n, uv, band)
        foot_record(name, smp)   # plunges straight into the paving (no toe curl: the yard / street are close)
    for f in bm.faces:   # mark hoop geometry for check_hoops
        if f not in before:
            f[tag] = 1


def foot_record(name, smp):
    """Collision footprint of a hoop: every run of samples whose underside is < 8 above the plaza (a player could
    walk into it) becomes a box (plan bbox + top); the clear span (underside >= 8) is reported as headroom."""
    legs, cur = [], []
    for d in smp:
        lowside, top = d["c"].y - d["a"], d["c"].y + d["a"]
        if lowside < 8.0 and top > 0.05:
            cur.append(d)
        elif cur:
            legs.append(cur)
            cur = []
    if cur:
        legs.append(cur)
    boxes = []
    for leg in legs:
        xs = [d["c"].x + s * d["a"] for d in leg for s in (-1, 1)]
        zs = [d["c"].z + s * d["a"] for d in leg for s in (-1, 1)]
        boxes.append(dict(x=[round(min(xs), 2), round(max(xs), 2)], z=[round(min(zs), 2), round(max(zs), 2)],
                          y=[0.0, round(max(d["c"].y + d["a"] for d in leg), 2)]))
    clear = [d["c"].y - d["a"] for d in smp if d["c"].y - d["a"] >= 8.0]
    HOOP_FOOT.append(dict(name=name, tube_radius=round(max(d["a"] for d in smp), 2),
                          centre_line=[[round(v, 2) for v in d["c"]] for d in smp[::3]],
                          collision_boxes=boxes, min_underside_over_clear_span=round(min(clear), 2) if clear else None))


def check_hoops(ob, kd, pts):
    """Every hoop / drape vertex stays out of the route keep-outs and below every crest band."""
    bad = []
    tag = ob.data.attributes["hoop"].data
    vs = {vi for p in ob.data.polygons if tag[p.index].value for vi in p.vertices}
    for vi in vs:
        q = U.lv(ob.matrix_world @ ob.data.vertices[vi].co)
        if q.y < 0.05:
            continue
        k = keep_out(q, 0.0)
        tp = band_top(kd, pts, q, half=4.0)
        if k or (tp is not None and q.y > tp - 0.4 and math.hypot(q.x, q.z) > 19.3):
            bad.append((k or "crest band", round(q.x, 1), round(q.y, 1), round(q.z, 1)))
    print(f"[hoops] {len(HOOP_FOOT)} hoops/drapes; keep-out hits {len(bad)}")
    for nm in sorted({b[0] for b in bad}):
        hs = [b for b in bad if b[0] == nm]
        print(f"   {nm}: {len(hs)} x {min(b[1] for b in hs)}..{max(b[1] for b in hs)} y ..{max(b[2] for b in hs)} "
              f"z {min(b[3] for b in hs)}..{max(b[3] for b in hs)}")
    assert not bad, "secondary root hoop in a route keep-out"
    path = os.path.join(C.ROOT, "docs", "art-revamp2", "heartroot-secondary-roots.json")
    import json
    with open(path, "w") as f:
        json.dump(dict(about=("pass6 H3 secondary root hoops/drapes (dress, L2_HR_RootHall_A/_B, Bark). Lobby-local "
                              "studs (x east, y up, z south). collision_boxes: axis-aligned boxes (x, z ranges, y range) "
                              "the builder should add as invisible collision where a player could otherwise walk "
                              "through a leg (underside < 8 above the plaza); spans with min_underside_over_clear_span "
                              ">= 8 need none. Written by l2_hra_roothall.py."), hoops=HOOP_FOOT), f, indent=1)
    print("[hoops] footprints ->", path)


def knots_and_hollow(bm, smps, uv, band, ok, kd, pts):
    for host, frac, side, size in KNOTS:
        smp = smps[host]
        crest_n = sum(1 for d in smp if d["crest"])
        i = int(frac * crest_n)
        p, lat, t = Bd.side_point(smp, i, side, drop=0.5)
        base = p - lat * 1.2
        ctrl = [(*base, size * 1.5), (*(base + lat * (1.6 + size) + t * 0.4), size * 1.3),
                (*(base + lat * (2.2 + size * 1.3) + t * 1.0 - Vector((0, 0.4, 0))), size * 0.75)]
        s2 = Bd.resample(Bd.round_samples(ctrl, 4), 0.8)
        _, fs = Bd.tube(bm, s2, sides=9, seed=300 + int(frac * 100), gd=0.18, twist=0.3, bulge=0.1, uv=uv, band=band)
        U.mark_uv(fs, ok)
    # lantern hollow: a thick bark lip ring round a deep recessed cup on the SE root's flank (pod hangs inside)
    host, frac, side = HOLLOW
    smp = smps[host]
    crest_n = sum(1 for d in smp if d["crest"])
    i = int(frac * crest_n)
    p, lat, t = Bd.side_point(smp, i, side, drop=0.25)
    up = t.cross(lat).normalized()
    if up.y < 0:
        up = -up
    rim_c = p + lat * 0.6
    ring = []
    n = 16
    for k in range(n + 1):
        a = 2 * math.pi * k / n
        ring.append(rim_c + t * math.cos(a) * 2.2 + up * math.sin(a) * 3.0)
    ctrl = [(*q, 0.75) for q in ring]
    s2 = Bd.resample(Bd.round_samples(ctrl, 3), 0.7)
    _, fs = Bd.tube(bm, s2, sides=8, seed=77, gd=0.0, twist=0.0, bulge=0.05, uv=uv, band=band)
    U.mark_uv(fs, ok)
    # the cup: a closed shell going into the root (inner surface painted dark by AO)
    rings = []
    for depth, sc in ((0.2, 1.0), (-1.4, 0.9), (-2.8, 0.62), (-3.4, 0.0)):
        rr = []
        for k in range(n):
            a = 2 * math.pi * k / n
            q = rim_c + lat * depth + (t * math.cos(a) * 2.0 + up * math.sin(a) * 2.8) * sc
            rr.append(bm.verts.new(U.bl(q)))
        rings.append(rr)
    for A, B in zip(rings, rings[1:]):
        for k in range(n):
            f = bm.faces.new((A[k], B[k], B[(k + 1) % n], A[(k + 1) % n]))
            f.material_index = U.M_BARK
    bm.faces.new(rings[0])  # closed lip disc (hidden under the rim)


def vines(bm, smps, kd, pts):
    def avoid(p):
        t = band_top(kd, pts, p, half=4.6)
        return t is not None and p.y > t - 2.2

    def top(p):
        return band_top(kd, pts, p, half=3.8)
    for n, (host, side, a, b, nl, nf) in enumerate(VINES):
        smp = smps[host]
        crest = [(d["c"], d["a"]) for d in smp if d["crest"]]

        def ref(p, side=side):
            tg = Vector((p.x, 0, p.z)).normalized()
            return Vector((-tg.z, -0.5, tg.x)) * side
        U.vine_on(bm, crest, 0.45, turns=0.22, start=a, end=b, leaves=nl, flowers=nf, seed=400 + n, ref=ref, top=top,
                  avoid=avoid, r=0.42, step=1.6)


def build_full():
    bm = bmesh.new()
    uv, band, ok = U.layers(bm)
    smps = {}
    for R in S.ROOTS:
        smp, D, k = Bd.strand_for(R)
        Bd.build_rings(bm, D, 0, k, uv=uv, band=band)
        smps[R["name"]] = smp
    U.mark_uv(bm.faces, ok)
    U.lathe_y(bm, VAULT, seg=28, seed=5, noise=0.03)
    U.tri_report(bm, "great roots")
    kd, pts = walk_tree()
    for R in S.ROOTS:                                    # curled toe-roots on the paving
        smp = smps[R["name"]]
        foot = next(d for d in smp if d["crest"] and d["c"].y > -2.0)
        fp = Vector((foot["c"].x, 0.6, foot["c"].z))
        out = Vector((fp.x, 0, fp.z)).normalized()
        for j, off in enumerate(R["toes"]):
            b = S.brg(fp) + off
            d = S.polar(b, 1)
            Bd.toe(bm, fp + d * foot["a"] * 1.0, d, 1.05 - 0.12 * j, R["seed"] + j, uv, band)
    U.mark_uv(bm.faces, ok)
    for t in TOE_STEPS:
        toe_step(bm, t, uv, band)
    U.mark_uv(bm.faces, ok)
    secondary(bm, smps, uv, band, ok)
    hoops(bm, smps, uv, band)
    U.mark_uv(bm.faces, ok)
    knots_and_hollow(bm, smps, uv, band, ok, kd, pts)
    U.tri_report(bm, "roots+dress")
    nb = len(bm.faces)
    vines(bm, smps, kd, pts)
    U.tri_report(bm, "vines")
    for n, (host, frac, side, size) in enumerate(ROSETTES):
        smp = smps[host]
        crest_n = sum(1 for d in smp if d["crest"])
        p, lat, t = Bd.side_point(smp, int(frac * crest_n), side, drop=0.5)
        nn = (lat + Vector((0, 0.1, 0))).normalized()
        nf0 = len(bm.faces)
        fs = U.rosette(bm, p + lat * 0.4, nn, size=size, seed=600 + n)
        bad = False
        for v in {v for f in fs for v in f.verts}:
            q = U.lv(v.co)
            tp = band_top(kd, pts, q, half=5.5)
            if (tp is not None and q.y > tp - 0.1) or (q.y > 24.9 and math.hypot(q.x, q.z) < 19.6) or (abs(q.x) < 7.3 and -52 < q.z < 54 and q.y < S.floor_y(q.x, q.z) + 13.2):
                bad = True
        if bad:
            print("[rosette] dropped", host, frac)
            bmesh.ops.delete(bm, geom=list({v for f in fs for v in f.verts}), context="VERTS")
    U.tri_report(bm, "rosettes")
    clamp_toes(bm, band)
    clamp_crests(bm, kd, pts)
    clamp_hall(bm)
    clear_ew_way(bm)
    U.clip_keep(bm, 0.0, keep_above=True)
    U.box_uv_rest(bm)
    U.tri_report(bm, "all")
    return bm, kd, pts


def paint(ob, kd, pts):
    U.paint_family(ob, U.BARK, lambda p: p.material_index == U.M_BARK, z0=-2.0, z1=34.0, ao=0.5, ao_dist=7.0)
    U.paint_family(ob, U.LEAF, lambda p: p.material_index == U.M_LEAF, ao=0.25)
    U.paint_family(ob, U.BLOSSOM, lambda p: p.material_index == U.M_BLOSSOM, ao=0.15)
    bandv = ob.data.attributes["band"].data
    worn, mauve = U.hexv(WORN), U.hexv(MAUVE)
    leafy = {v for p in ob.data.polygons if p.material_index != U.M_BARK for v in p.vertices}

    def fn(q, vi, c):
        if vi in leafy:
            return None
        w = bandv[vi].value
        if w > 0.02:
            c = c.lerp(worn, 0.8 * w)
        if q.y < 8.0:
            c = c.lerp(mauve, 0.55 * (1 - q.y / 8.0) ** 1.3)
        return c
    U.tint_corners(ob, fn)
    U.groove_paint(ob)
    bark = lambda p: p.material_index == U.M_BARK
    M.cavity(ob, amount=0.3, faces=bark, dist=1.1)          # rope grooves and root joints darker and mauver
    M.foot_stain(ob, height=3.5, amount=0.3, faces=bark)
    M.assign_map(ob, {U.M_BARK: "Bark", U.M_LEAF: "Leaf", U.M_BLOSSOM: "Peel"})


def check(ob, kd, pts):
    """Hall path clear (|x| < 7, z -52..54, below floor + 13), nothing pokes above a walking band, top at the seam."""
    mw = ob.matrix_world
    hits, poke, top_y, deck = [], [], -1e9, []
    for v in ob.data.vertices:
        p = U.lv(mw @ v.co)
        top_y = max(top_y, p.y)
        if abs(p.x) < S.NS_X and -52 < p.z < 54 and p.y < S.floor_y(p.x, p.z) + S.NS_CLEAR:
            hits.append(p)
        t = band_top(kd, pts, p, half=3.2)
        if t is not None and t > 2.5 and t + 0.15 < p.y < t + 6.0 and math.hypot(p.x, p.z) > 19.3:
            poke.append((p, t, v.index))
        rr = math.hypot(p.x, p.z)
        if p.y > S.DECK_Y + 0.02 and 8.3 < rr < 18.9 and not (S.DECK_OPEN[0] + 3 < S.brg(p) < S.DECK_OPEN[1] - 3):
            deck.append(p)
    print(f"[check] path hits {len(hits)}; pokes through walk bands {len(poke)}; above the deck planks {len(deck)}; "
          f"max y {top_y:.2f}")
    for p in hits[:6]:
        print(f"   path hit ({p.x:.1f}, {p.y:.2f}, {p.z:.1f})")
    for p in deck[:: max(1, len(deck) // 6)]:
        print(f"   deck-zone ({p.x:.1f}, {p.y:.2f}, {p.z:.1f}) r {math.hypot(p.x, p.z):.1f} brg {S.brg(p):.0f}")
    vmat = {}
    for poly in ob.data.polygons:
        for vi in poly.vertices:
            vmat[vi] = poly.material_index
    for p, t, vi in poke[:6]:
        print(f"   poke ({p.x:.1f}, {p.y:.2f}, {p.z:.1f}) top {t:.2f} mat {vmat.get(vi)}")
    for t in TOE_STEPS:   # the toe-root top must lie ON the step top (flat, within 0.03) over the box
        c, ex, ez = toe_frame(t)
        ys = [p.y for p in (U.lv(mw @ v.co) for v in ob.data.vertices)
              if abs((p - c).dot(ex)) < t["w"] / 2 - 0.3 and abs((p - c).dot(ez)) < t["l"] / 2 - 0.3]
        print(f"[check] toe {t['name']}: max y over the step {max(ys):.3f} (step top {t['top']})")
        assert abs(max(ys) - t["top"]) < 0.03, "toe-root top off the step top"
    assert not hits or os.environ.get("HRA_LOOSE"), "hall path blocked"
    assert len(poke) < 12 or os.environ.get("HRA_LOOSE"), "geometry pokes through the walk bands"
    assert len(deck) < 10 or os.environ.get("HRA_LOOSE"), "root rises through the deck planks"


def make_half(name, east):
    if "bm" not in _CACHE:
        bm, kd, pts = build_full()
        ob = C.obj_from_bm(name, bm, [], sharp=40)
        paint(ob, kd, pts)
        check(ob, kd, pts)
        check_hoops(ob, kd, pts)
        keep = bmesh.new()
        keep.from_mesh(ob.data)
        _CACHE["bm"] = keep
    bm = _CACHE["bm"].copy()
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, 0), plane_no=(1, 0, 0), clear_inner=east, clear_outer=not east)
    edges = [e for e in bm.edges if e.is_boundary]
    if edges:
        res = bmesh.ops.holes_fill(bm, edges=edges, sides=0)
        bmesh.ops.triangulate(bm, faces=res["faces"])
    for ob in list(C.BUILT):
        C.BUILT.remove(ob)
        me = ob.data
        import bpy
        bpy.data.objects.remove(ob)
        bpy.data.meshes.remove(me)
    ob = C.obj_from_bm(name, bm, [], sharp=40)
    ca = ob.data.color_attributes
    col = ca.get(C.VC_ATTR)
    ca.active_color = col
    ca.render_color_index = ca.find(C.VC_ATTR)
    if "band" in ob.data.attributes:
        ob.data.attributes.remove(ob.data.attributes["band"])
    for nm in ("uvok", "hoop"):
        if nm in ob.data.attributes:
            ob.data.attributes.remove(ob.data.attributes[nm])
    tag = ob.data.attributes[M.ATTR].data
    M.assign(ob, [p.index for p in ob.data.polygons if tag[p.index].value <= 0], "Bark")   # the x = 0 cut cap
    return ob


def build_a():
    make_half(NAME + "_A", east=True)


def build_b():
    make_half(NAME + "_B", east=False)


FEAT = ("Root cathedral, lobby-local; east half (x >= 0) = _A, west half = _B, both share the tree-centre pivot. "
        "Stair root on the west/south-west, central arch over the hall path at +z (spawn side, Blender -Y).")
PIV = "tree centre on the plaza surface (lobby local 0,0,0), shared with L2_HR_Trunk/Stair/Cascade/Deck"
def run(name, fn, sheet, close):
    parts = M.run(name, fn, budget=BUDGET, feature=FEAT, pivot=PIV, sheet=sheet, close=close)
    for o in parts:
        assert C.tris(o) <= PART_MAX, f"{o.name}: {C.tris(o)} > {PART_MAX}"


only = os.environ.get("L2_ONLY", "")
if only in ("", NAME + "_A"):
    run(NAME + "_A", build_a, ((20, 12), (200, 12)), ((25, 10), (0, 44, -46, 6, 0, 27)))      # SE arch over the hall path
if only in ("", NAME + "_B"):
    run(NAME + "_B", build_b, ((-20, 12), (160, 12)), ((-30, 10), (-46, 0, -40, 20, 0, 27)))  # stair root + NW knuckle

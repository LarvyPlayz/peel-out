"""Heartroot geometry builders shared by L2_HR_RootHall_A/_B, L2_HR_Trunk and L2_HR_Stair.

Each great root / trunk strand is ONE sculpted tube (lobby studs): a squircle section whose top flattens into the
walking band (crest exactly on the analytic walk line of l2_hra_strands), muscular round belly, three spiralling grooves
along the flanks (suppressed on the band), slow bulges; UVs: V along the strand (1 / 8 studs), U round the girth
(1 / 8 studs). A float vertex layer "band" (0..1) marks the worn crest for painting.
"""
import math, random
import bmesh
from mathutils import Vector
import l2_hra_util as U
import l2_hra_strands as S

UP = Vector((0, 1, 0))
UV_STUDS = 8.0


def _catmull_pts(ctrl, n_per=6):
    P = [Vector(c[:3]) for c in ctrl]
    R = [c[3] for c in ctrl]
    out = []
    for i in range(len(P) - 1):
        p0 = P[i - 1] if i > 0 else P[0] - (P[1] - P[0])
        p3 = P[i + 2] if i + 2 < len(P) else P[-1] + (P[-1] - P[-2])
        p1, p2 = P[i], P[i + 1]
        for j in range(n_per):
            t = j / n_per
            t2, t3 = t * t, t * t * t
            pos = 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
            out.append((pos, R[i] + (R[i + 1] - R[i]) * (3 * t2 - 2 * t3)))
    out.append((P[-1], R[-1]))
    return out


def _proj_up(t):
    b = UP - t * UP.dot(t)
    return b.normalized() if b.length > 1e-4 else None


# Material pass (F1): roots ~30% fatter, sideways and DOWNWARD only (ht, the centre->crest distance, is untouched so every
# crest stays on its walk line). Near the hall path and the E-W way the growth fades out so the headroom checks hold.
THICK = 1.3
EW_ROUTE = [S.polar(67, 50), S.polar(67, 19), Vector((0, 0, 0)), S.polar(340, 19), S.polar(340, 50)]


def corridor_w(c, reach):
    """1 where plan point c is within `reach` of the E-W way, fading to 0 six studs further. (pass6: the hall path is
    no longer faded: roots grow fully over it and l2_hra_roothall clamps the soffit at floor + 13.3 instead.)"""
    d = 1e9
    for a, b in zip(EW_ROUTE, EW_ROUTE[1:]):
        ab = Vector((b.x - a.x, 0, b.z - a.z))
        t = max(0.0, min(1.0, Vector((c.x - a.x, 0, c.z - a.z)).dot(ab) / ab.length_squared))
        d = min(d, (Vector((c.x - a.x, 0, c.z - a.z)) - ab * t).length)
    return 1.0 - S.smooth((d - reach) / 6.0)


def root_samples(R, with_trunk=True, thick=1.0):
    """Dense key samples for great root R: dicts(c centre, a, ht, hb, w, crest(bool), s along walk). Foot knuckle ->
    walk band -> tail under the deck -> (optionally) the trunk strand, its limb and the crescent limb tip.
    thick > 1 fattens the crest part (a, hb) except over the corridors (collision.py keeps the default 1.0)."""
    walk, h, L = S.walk_line(R)
    keys = []                                       # (crest point, a, ht, hb, w)
    a0, ht0, hb0 = R["a"], R["ht"], R["hb"]
    # knuckle: crest continues back past the foot and dives into the paving
    p0, p1 = walk[0][0], walk[3][0]
    back = Vector((p0.x - p1.x, 0, p0.z - p1.z)).normalized()
    bo = R.get("back_out", 0.55)
    back = (back * (1 - bo) + Vector((p0.x, 0, p0.z)).normalized() * bo).normalized()   # knuckle pushes outward
    if R["h0"] < 1.5:                               # stair root: crest slides into the paving
        for k in range(7, 0, -1):
            d = k * 1.0
            c = p0 + back * d
            c.y = R["h0"] - 0.5 * d
            f = 1.0 + 0.42 * min(1.0, d / 5.0)
            keys.append((c, a0 * f * 1.18, ht0, hb0 * 1.15 * f, max(0.0, 0.7 - 0.12 * k), -d))
    else:                                           # knuckle: crest rolls over a quarter circle down into the paving
        Rk = R["h0"] + 1.2
        n = 9
        for k in range(n, 0, -1):
            th = (k / n) * math.radians(100)
            c = p0 + back * (Rk * math.sin(th)) - Vector((0, Rk * (1 - math.cos(th)), 0))
            f = 1.0 + 0.32 * (k / n)
            keys.append((c, a0 * f * 1.12, ht0, hb0 * f, max(0.0, 0.8 - 0.75 * k / n), -Rk * th))
    k_slope = (walk[12][0].y - walk[0][0].y) / max(1e-3, walk[12][1])
    m = max(0.25, min(0.55, k_slope))
    th_m = math.atan(m)
    Rf = R.get("haunch", 24.0)
    hb_nat0 = hb0
    # haunch: circle tangent to the paving at s_leg and to the natural underside line (crest - ht - hb) -> round arch
    def nat_under(s):
        return h(s) - ht0 - hb_nat0
    s_t_off, y_t = Rf * math.sin(th_m), Rf * (1 - math.cos(th_m))
    s_leg = 0.0
    for k in range(400):
        sl = k * 0.1
        if nat_under(sl + s_t_off) <= y_t:
            s_leg = sl
    s_t = s_leg + s_t_off
    for c, s, u in walk:
        flare = 1.0 - S.smooth(s / 9.0)
        cross = S.smooth((u - 0.45) / 0.2)
        a = a0 * (1 + 0.2 * flare + 0.07 * math.sin(u * 7.0 + R["seed"]))
        hb = (hb0 + (R["hb_cross"] - hb0) * cross) * (1 + 0.1 * flare)
        if s <= s_t:
            y_u = -0.8 if s <= s_leg else Rf - math.sqrt(max(0.0, Rf * Rf - (s - s_leg) ** 2))
            hb = max(hb, min(11.0, (c.y - ht0) - y_u))
            a = max(a, a0 * (1 + 0.1 * (hb - hb0) / 4.0))
        if R.get("stair"):
            c = c - Vector((0, S.CHANNEL, 0))
        keys.append((c, a, ht0, hb, 1.0, s))
    tail = S.tail_line(R)
    for c, t in tail:
        if R.get("stair"):
            c = c - Vector((0, S.CHANNEL, 0))
        f = S.smooth(t / 0.9)
        r_end = S.HELIX[0][2] + 0.25
        w = 1.0 if R.get("flat_tail") and t < 0.75 else 1.0 - S.smooth(t / 0.35)
        keys.append((c, a0 + (r_end - a0) * f, ht0 + (r_end - ht0) * f, R["hb_cross"] + (r_end - R["hb_cross"]) * f,
                     w, L + t * 10))
    # centre-line from the crest keys (top of the section sits exactly on the crest)
    out = []
    crest_pts = [k[0] for k in keys]
    for i, (c, a, ht, hb, w, s) in enumerate(keys):
        t = (crest_pts[min(i + 1, len(keys) - 1)] - crest_pts[max(i - 1, 0)]).normalized()
        b = _proj_up(t)
        if thick != 1.0:   # fade out along the tail (s > L) so the strand meets the trunk helix at its own radius
            # no growth on the rolled-over knuckle (s < 0): its frames turn past vertical and a fatter belly rises
            k = 1 + (thick - 1) * (1 - S.smooth((s - L) / 8.0)) * (1 - corridor_w(c, a * thick + 1.0)) * S.smooth((s + 5.0) / 5.0)
            # pass6 H3: undersides a further 20% (hb 1.3 -> 1.56 at full weight), same corridor fade
            a, hb = a * k, hb * (1 + (k - 1) * (THICK * 1.2 - 1) / (THICK - 1))
            if -52 < c.z < 54 and w > 0.5:   # over the hall: belly down to ~12 (roothall clamps the soffit at 13.3)
                hb = max(hb, (c.y - ht - 12.0) * (1 - S.smooth((abs(c.x) - 9.0) / 6.0)))
        out.append(dict(c=c - b * ht, a=a, ht=ht, hb=hb, w=w, crest=True, s=s))
    if with_trunk:
        last = out[-1]["c"]
        b24 = S.strand_b24(R)
        i = S.ROOTS.index(R)
        top = S.strand_tops(b24, i)
        ctrl = [(*last, out[-1]["ht"])] + top
        tip_ctrl = _tip_ctrl(top)
        pts = _catmull_pts(ctrl + tip_ctrl, 6)[1:]
        for p, r in pts:
            out.append(dict(c=p, a=r, ht=r, hb=r, w=0.0, crest=False, s=None))
    return out


def _tip_ctrl(top):
    p, q = Vector(top[-2][:3]), Vector(top[-1][:3])
    tip = U.curl_tail(q, (q - p).normalized(), up=(0, 1, 0), **S.LIMB_TIP)
    r0 = top[-1][3]
    return [(t.x, t.y, t.z, r0 + (S.LIMB_TIP_R - r0) * (k + 1) / len(tip)) for k, t in enumerate(tip)]


def extra_strand_samples(i=4):
    """The fifth trunk strand: born inside the vault boss, rises into the braid."""
    b24 = S.EXTRA_STRAND_B
    base = S.polar(b24 - 30, 3.2, S.SEAM_Y - 6.0)
    top = S.strand_tops(b24, i)
    ctrl = [(*base, 2.0), (*S.polar(b24 - 14, 4.4, S.SEAM_Y - 1.5), 2.8)] + top
    return [dict(c=p, a=r, ht=r, hb=r, w=0.0, crest=False, s=None)
            for p, r in _catmull_pts(ctrl + _tip_ctrl(top), 6)]


def resample(samples, step):
    """Uniform resample by centre arc length (step(p) studs), interpolating the profile."""
    out = [samples[0]]
    acc = 0.0
    for prev, cur in zip(samples, samples[1:]):
        seg = (cur["c"] - prev["c"]).length
        if seg < 1e-6:
            continue
        pos = 0.0
        while True:
            st = step(prev["c"]) if callable(step) else step
            need = st - acc
            if pos + need > seg:
                acc += seg - pos
                break
            pos += need
            acc = 0.0
            t = pos / seg
            d = {k: (prev[k] + (cur[k] - prev[k]) * t if isinstance(prev[k], float) else prev[k])
                 for k in ("a", "ht", "hb", "w")}
            d["c"] = prev["c"].lerp(cur["c"], t)
            d["crest"] = prev["crest"] and cur["crest"]
            out.append(d)
    if (out[-1]["c"] - samples[-1]["c"]).length > 0.2:
        out.append(samples[-1])
    else:
        out[-1] = samples[-1]
    return out


def frames(samples):
    n = len(samples)
    pts = [d["c"] for d in samples]
    T = [(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized() for i in range(n)]
    B = [None] * n
    for i in range(n):
        if samples[i]["crest"] or abs(T[i].y) < 0.6:
            B[i] = _proj_up(T[i])
    first = next(i for i in range(n) if B[i] is not None) if any(B) else None
    if first is None:
        ref = Vector((1, 0, 0)) if abs(T[0].x) < 0.9 else Vector((0, 0, 1))
        B[0] = (ref - T[0] * ref.dot(T[0])).normalized()
        first = 0
    for i in range(first - 1, -1, -1):
        B[i] = (T[i + 1].rotation_difference(T[i]) @ B[i + 1])
        B[i] = (B[i] - T[i] * B[i].dot(T[i])).normalized()
    for i in range(first + 1, n):
        if B[i] is None or not samples[i]["crest"]:
            if B[i] is None or abs(T[i].y) >= 0.6:
                b = T[i - 1].rotation_difference(T[i]) @ B[i - 1]
                B[i] = (b - T[i] * b.dot(T[i])).normalized()
    return T, B


RIBS = 3          # strands per root: rounded ribs with V grooves between (|sin| profile)


def section(a, ht, hb, w, gd, gph, phi, ribs=0):
    co, si = math.cos(phi), math.sin(phi)
    if si >= 0:
        e = 1.0 - 0.5 * w
        x = a * math.copysign(abs(co) ** e, co)
        y = ht * si ** e
    else:
        e = 1.0 - 0.12 * w
        x = a * math.copysign(abs(co) ** e, co)
        y = -hb * (-si) ** 0.9
    if ribs:   # rope: each strand a round rib, deep V groove between (1 - |sin|) ** 2
        g = (1.0 - abs(math.sin(ribs * (phi + gph) / 2))) ** 1.25
    else:
        g = (0.5 + 0.5 * math.cos(3 * (phi + gph))) ** 3          # three soft spiralling grooves (strands)
    # grooves stay off the walking band only (rope ribs run up the flanks; pass5: was the whole upper half)
    sup = w * S.smooth((si - (0.4 if ribs else 0.05)) / (0.3 if ribs else 0.45)) if si > 0 else 0.0
    f = 1.0 - gd * g * (1 - sup)
    return x * f, y * f


def ring_data(samples, sides=22, seed=0, gd=0.13, twist=0.07, bulge=0.05, ribs=0):
    """Ring vertex positions (lobby), girth UV u per ring, arc v, band weight per vertex, for the whole strand.
    Computed once over the full strand so any ring range of it (RootHall part / Trunk part) shares exact vertices."""
    T, B = frames(samples)
    rng = random.Random(seed)
    ph = rng.uniform(0, 6.28)
    arc = [0.0]
    for i in range(1, len(samples)):
        arc.append(arc[-1] + (samples[i]["c"] - samples[i - 1]["c"]).length)
    P, Us, Bw, G = [], [], [], []
    for i, d in enumerate(samples):
        Lat = B[i].cross(T[i]).normalized()
        sw = 1 + bulge * math.sin(arc[i] * 0.31 + ph) + 0.6 * bulge * math.sin(arc[i] * 0.83 + 2 * ph)
        a, hb = d["a"] * sw, d["hb"] * sw
        ht = d["ht"] if d["w"] > 0.5 else d["ht"] * sw
        gph = twist * arc[i] + ph
        pts, bw, gv = [], [], []
        for k in range(sides):
            phi = 2 * math.pi * k / sides
            x, y = section(a, ht, hb, d["w"], gd, gph, phi, ribs)
            pts.append(d["c"] + Lat * x + B[i] * y)
            si = math.sin(phi)
            bw.append(d["w"] * S.smooth((si - 0.55) / 0.3) if si > 0 else 0.0)
            sup = d["w"] * S.smooth((si - (0.4 if ribs else 0.05)) / (0.3 if ribs else 0.45)) if si > 0 else 0.0
            gv.append(((1.0 - abs(math.sin(ribs * (phi + gph) / 2))) ** 1.25 if ribs else 0.0) * (1 - sup))
        per = [0.0]
        for k in range(1, sides + 1):
            per.append(per[-1] + (pts[k % sides] - pts[k - 1]).length)
        P.append(pts)
        Us.append(per)
        Bw.append(bw)
        G.append(gv)
    return dict(P=P, U=Us, V=arc, B=Bw, G=G, T=T, samples=samples, sides=sides)


def build_rings(bm, D, i0=0, i1=None, mat=U.M_BARK, cap_start=True, cap_end=True, uv=None, band=None):
    """Faces for rings i0..i1 (inclusive) of ring_data D, closed with fan caps."""
    P, Us, arc, sides, smp = D["P"], D["U"], D["V"], D["sides"], D["samples"]
    i1 = len(P) - 1 if i1 is None else i1
    rings = []
    for i in range(i0, i1 + 1):
        ring = []
        for k, q in enumerate(P[i]):
            v = bm.verts.new(U.bl(q))
            if band is not None:
                v[band] = D["B"][i][k]
                gl = bm.verts.layers.float.get("groove")
                if gl is not None:
                    v[gl] = D["G"][i][k]
            ring.append(v)
        rings.append(ring)
    faces = []
    for j in range(len(rings) - 1):
        i = i0 + j
        r0, r1 = rings[j], rings[j + 1]
        for k in range(sides):
            f = bm.faces.new((r0[k], r0[(k + 1) % sides], r1[(k + 1) % sides], r1[k]))
            f.material_index = mat
            if uv is not None:
                lp = f.loops
                lp[0][uv].uv = (Us[i][k] / UV_STUDS, arc[i] / UV_STUDS)
                lp[1][uv].uv = (Us[i][k + 1] / UV_STUDS, arc[i] / UV_STUDS)
                lp[2][uv].uv = (Us[i + 1][k + 1] / UV_STUDS, arc[i + 1] / UV_STUDS)
                lp[3][uv].uv = (Us[i + 1][k] / UV_STUDS, arc[i + 1] / UV_STUDS)
            faces.append(f)
    for end, ok in ((0, cap_start), (1, cap_end)):
        if not ok:
            continue
        ring = rings[-1 if end else 0]
        i = i1 if end else i0
        t = D["T"][i] if end else -D["T"][i]
        is_tip = (end and i1 == len(P) - 1) or (not end and i0 == 0)
        r = min(smp[i]["a"], smp[i]["hb"]) * (0.5 if is_tip else 0.0)
        cen = sum(P[i], Vector()) / sides
        c = bm.verts.new(U.bl(cen + t * r))
        for k in range(sides):
            vs = (ring[k], ring[(k + 1) % sides], c) if end else (ring[(k + 1) % sides], ring[k], c)
            f = bm.faces.new(vs)
            f.material_index = mat
            if uv is not None:
                for lp in f.loops:
                    q = U.lv(lp.vert.co)
                    lp[uv].uv = (q.x / UV_STUDS, q.z / UV_STUDS)
            faces.append(f)
    return rings, faces


def tube(bm, samples, sides=22, seed=0, gd=0.13, twist=0.07, bulge=0.05, mat=U.M_BARK, cap_end=True, cap_start=True,
         uv=None, band=None):
    D = ring_data(samples, sides, seed, gd, twist, bulge)
    return build_rings(bm, D, mat=mat, cap_start=cap_start, cap_end=cap_end, uv=uv, band=band)


def round_samples(ctrl, n_per=5):
    """Round tube samples from catmull control [(x, y, z, r), ...]."""
    return [dict(c=p, a=r, ht=r, hb=r, w=0.0, crest=False, s=None) for p, r in _catmull_pts(ctrl, n_per)]


def toe(bm, foot, d, size, seed, uv, band, up=(0, 1, 0)):
    """Curled toe-root on the paving: leaves the foot along d, hugging the ground, rolls up into a >= 290 deg spiral."""
    d = Vector(d).normalized()
    start = Vector(foot)
    run = start + d * 3.0 * size + Vector((0, 0.2, 0))
    tail = U.curl_tail(run, d + Vector((0, 0.15, 0)), 2.0 * size, turns=0.85, tighten=0.58, n=12, up=up)
    r0 = 2.0 * size
    ctrl = [(*(start - d * 1.5 + Vector((0, -0.6, 0))), r0 * 1.15), (*start, r0), (*run, r0 * 0.85)]
    ctrl += [(*q, r0 * 0.85 + (0.42 - r0 * 0.85) * (k + 1) / len(tail)) for k, q in enumerate(tail)]
    smp = resample(round_samples(ctrl, 4), 0.7)
    tube(bm, smp, sides=10, seed=seed, gd=0.1, twist=0.2, bulge=0.04, uv=uv, band=band)


def strand_for(R, sides=24, with_trunk=True):
    """Resampled strand of root R + its ring data + split ring index (last crest ring: RootHall ends there,
    the Trunk starts there). Material pass: THICK x fatter, RIBS rope strands with deep V grooves."""
    smp = resample(root_samples(R, with_trunk, thick=THICK), S.step)
    D = ring_data(smp, sides, R["seed"], gd=0.34, twist=R["twist"], ribs=RIBS)
    k = max(i for i, d in enumerate(smp) if d["crest"])
    return smp, D, k


def side_point(smp, i, side, drop=0.55):
    """Point on the flank of sample i (side +1/-1 lateral), drop = fraction of the belly below centre."""
    T, B = frames(smp[max(i - 2, 0):i + 3])
    j = min(2, i)
    d = smp[i]
    Lat = B[j].cross(T[j]).normalized()
    return d["c"] + Lat * side * d["a"] * 0.85 - B[j] * d["hb"] * drop, Lat * side, T[j]

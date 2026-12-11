"""Heartroot braid DATA (art leads, collision is derived from it): shared by L2_HR_RootHall_A/_B (below the seam),
L2_HR_Trunk (above it), L2_HR_Stair, L2_HR_Cascade and the collision export (l2_hra_collision.py).

Lobby-local studs: x = east, y = up, z = south (spawn side); origin = tree centre on the plaza surface.
Bearings: 0 = north (-z), 90 = east (+x), 180 = south (spawn).

Four great roots spiral ~110-130 deg clockwise seen from above (bearing increases as they rise) from a foot on the
paving (r 38-43) to the deck edge (r 19, Y 26), then tuck under the deck and wind up into the trunk as braid strands.
Why the feet sit at ~20 / 80 / 215 / 270 rather than on the exact diagonals: with one handedness and >= 100 deg of sweep,
a root whose foot is on a diagonal crosses the N or S axis half-way up (crest ~13, underside ~6) and blocks the hall
path; the two roots that vault the N-S path (SE over the south, NW over the north) must start ~90 deg before the axis.
The deck is open over bearings 90..180, so no crest may arrive there: the NE root arrives at the deck's east end (88).
"""
import math
from mathutils import Vector


def polar(b, r, y=0.0):
    a = math.radians(b)
    return Vector((r * math.sin(a), y, -r * math.cos(a)))


def brg(p):
    return math.degrees(math.atan2(p.x, -p.z)) % 360


def smooth(t):
    t = min(max(t, 0.0), 1.0)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- deck / trunk numbers
DECK_R0, DECK_R1, DECK_Y = 8.0, 19.0, 26.0
DECK_OPEN = (90.0, 180.0)            # deck ring open over these bearings
SEAM_Y = 24.0                        # RootHall below, Trunk above
LEAN_DEG, LEAN_DIR = 3.0, (1.0, 0.0)  # trunk lean above the seam, toward +x (east)
TOP_Y = 43.0                         # trunk top: the Great Peel pivot sits on axis(TOP_Y) (pass6 H1: 56 -> 43, squat)
TW = 4.0                             # strand helix turn, deg per stud of height (clockwise from above, like the roots)
MAX_SLOPE = 27.5                     # design slope cap on every walk band (deg); hard limit 28
STEP_MAX = 0.3


def axis(y):
    t = math.tan(math.radians(LEAN_DEG)) * max(0.0, y - SEAM_Y)
    return Vector((LEAN_DIR[0] * t, y, LEAN_DIR[1] * t))


def trunk_top_centre():
    return axis(TOP_Y)


# ---------------------------------------------------------------- the four great roots
# F foot bearing, r0 foot radius, h0 crest height at the foot, A arrival bearing (r 19, Y 26),
# tail (deg past A, end radius) under the deck into the trunk; a half-width, ht centre->crest, hb centre->belly
# (hb_cross: belly where the root vaults a path); landing (stair root): (u0, length) flat crest.
ROOTS = [
    dict(name="SE", F=80.0, r0=38.0, h0=4.6, A=190.0, tail=(30.0, 5.6), a=4.8, ht=3.4, hb=4.5, hb_cross=3.5,
         seed=11, toes=(55, 125), back_out=0.92, twist=0.07),
    dict(name="SW", F=215.0, r0=42.0, h0=0.4, A=315.0, tail=(28.0, 5.6), a=5.4, ht=3.6, hb=4.8, hb_cross=4.2,
         seed=23, toes=(70,), twist=0.06, rho_k=0.3, landing=(0.47, 7.0), stair=True),
    dict(name="NW", F=270.0, r0=44.0, h0=4.6, A=10.0, tail=(30.0, 5.6), a=4.8, ht=3.4, hb=4.5, hb_cross=3.5,
         seed=37, toes=(-60, 64), twist=0.075),
    dict(name="NE", F=24.0, r0=43.0, h0=4.6, A=88.0, tail=(30.0, 5.6), a=4.7, ht=3.4, hb=4.5, hb_cross=3.9,
         seed=53, toes=(50, 112), back_out=0.85, twist=0.065, flat_tail=True),
]
RHO_K = 0.6                          # radial ease: the root runs round first, then turns in to cross the deck edge
CHANNEL = 1.2                        # stair root: crest sits this far under the stair ramp (stone treads fill it)
STAIR_W, KERB_W, KERB_H = 6.0, 0.8, 0.45
TREAD = 2.0


def _plan(R, u):
    """Walk-line plan point (x, z) at u in [0, 1] (foot -> arrival)."""
    th = R["F"] + ((R["A"] - R["F"]) % 360) * u
    rho = 19.0 + (R["r0"] - 19.0) * (1 - u) * (1 + R.get("rho_k", RHO_K) * u)
    return polar(th, rho)


def _crest_profile(R, L):
    """h(s) for s in [0, L]: max-slope linear then a C1 quadratic ease to 26 with zero slope at the deck edge;
    the stair root gets a flat landing and two equal flights."""
    h0, H = R["h0"], DECK_Y
    kmax = math.tan(math.radians(MAX_SLOPE))
    if R.get("landing"):
        u0, ln = R["landing"]
        sa = u0 * L
        sb = sa + ln
        e = 3.0                                   # short ease into the deck edge
        k = (H - h0) / (L - ln - e / 2)
        HL = h0 + k * sa

        def h(s):
            if s <= sa:
                return h0 + k * s
            if s <= sb:
                return HL
            if s <= L - e:
                return HL + k * (s - sb)
            x = L - s
            return H - k * x * x / (2 * e)
        return h, k
    k = 0.50
    s1 = 2 * (H - h0) / k - L
    if s1 > L:                                    # needs a steeper straight line
        k = (H - h0) / L
        return (lambda s: h0 + k * s), k
    if s1 < 0:
        s1, k = 0.0, 2 * (H - h0) / L
    a = k / (2 * (L - s1))

    def h(s):
        return h0 + k * s if s <= s1 else H - a * (L - s) ** 2
    return h, k


def walk_line(R, n=220):
    """Dense walk line [(Vector crest point, s, u), ...] foot -> deck edge, plus h(s) and the band max slope."""
    us = [i / n for i in range(n + 1)]
    pl = [_plan(R, u) for u in us]
    s = [0.0]
    for i in range(1, len(pl)):
        s.append(s[-1] + (pl[i] - pl[i - 1]).length)
    L = s[-1]
    h, k = _crest_profile(R, L)
    pts = [(Vector((p.x, h(si), p.z)), si, u) for p, si, u in zip(pl, s, us)]
    return pts, h, L


def tail_line(R, n=40):
    """Crest/centre data for the part under the deck: [(Vector crest, u_tail), ...] from the deck edge inward."""
    dA, r_end = R["tail"]
    out = []
    for i in range(1, n + 1):
        t = i / n
        th = R["A"] + dA * t
        rho = 19.0 + (r_end - 19.0) * (1 - (1 - t) ** 1.4)
        y = DECK_Y if R.get("flat_tail") else DECK_Y - 1.5 * smooth(t / 0.16)
        out.append((polar(th, rho, y), t))
    return out


# ---------------------------------------------------------------- strands (roots -> trunk braid -> limbs)
# (y, helix radius, strand radius). pass6 H1: <= 8.2 in the deck hole (Y 24-32), then the braid swells to ~12 by Y 36
HELIX = ((24.0, 4.35, 2.8), (28.0, 4.35, 2.8), (32.0, 4.4, 2.9), (34.0, 4.8, 3.1), (36.0, 7.6, 4.0), (38.0, 8.5, 4.1), (39.5, 8.7, 4.0))
CORE = ((SEAM_Y - 8.0, 0.0), (SEAM_Y - 7.6, 4.2), (SEAM_Y - 6.4, 6.6), (SEAM_Y - 4.3, 7.4), (SEAM_Y - 2.0, 7.1),
        (SEAM_Y, 5.6), (32.0, 5.1), (35.0, 6.8), (38.0, 7.2), (TOP_Y - 1.5, 6.0), (TOP_Y + 1.2, 0.0))   # pass6: fat heart
# top so the grooves between strands stay deep to the crown (review: "smooth cone at the top third")
LIMB_TIP = dict(R=1.9, turns=0.8, tighten=0.5, n=9)
LIMB_TIP_R = 0.6
# Pass 5 (review: "limbs end bluntly under the Peel; they must cradle the crown"): each limb climbs out under its
# petal and hugs the underside. PEEL_UNDER[i] = Peel underside Y (lobby) at r 17 / r 21 along strand i's limb bearing,
# measured from L2_HR_Peel placed on trunk_top_centre(). Re-measure if the Peel's cup changes.
PEEL_UNDER = ((62.6, 63.2), (59.7, 58.8), (56.7, 54.7), (56.1, 53.9), (63.8, 61.8))   # re-measured: pivot Y 43, span 100
LIMB_PATH = ((11.5, 40.0, 3.8, 8.0), (14.5, 42.5, 3.3, 8.0))   # (r, y, tube r, d-bearing) before the hug points
EXTRA_STRAND_B = 290.0               # the fifth trunk strand is born in the vault (no root of its own)


def helix_pt(b24, y, i):
    th = b24 + TW * (y - SEAM_Y)
    R = next(r for yy, r, _ in HELIX if yy >= y - 1e-6) if y <= HELIX[-1][0] else HELIX[-1][1]
    for (y0, r0, _), (y1, r1, _) in zip(HELIX, HELIX[1:]):
        if y0 <= y <= y1:
            R = r0 + (r1 - r0) * (y - y0) / (y1 - y0)
    R += 0.3 * math.sin(2 * math.pi * (y - SEAM_Y) / 11.0 + i * 2 * math.pi / 5 * 2)   # over-under weave
    p = axis(y) + polar(th, R)
    return Vector((p.x, y, p.z))


def strand_tops(b24, i, y_from=26.5):
    """Trunk part of a strand (centre-line control points (x, y, z, r)) from y_from to the limb tip."""
    out = []
    for y, _, r in HELIX:
        if y < y_from:
            continue
        out.append((*helix_pt(b24, y, i), r))
    th = b24 + TW * (HELIX[-1][0] - SEAM_Y)
    u17, u21 = PEEL_UNDER[i]
    y3 = u17 - 3.1
    path = LIMB_PATH + ((17.0, y3, 2.6, 6.0), (21.0, min(u21 - 2.1, y3 + 5.0), 2.1, 5.0))
    for Rr, y, r, db in path:
        th += db
        c = axis(y) + polar(th, Rr)
        out.append((c.x, y, c.z, r))
    return out


def strand_b24(R):
    """Bearing where the root's strand enters the helix at the seam (continues the root's clockwise sweep)."""
    return R["A"] + R["tail"][0] + 16.0


# Sampling step (studs) for every strand, shared by RootHall and Trunk so the Y 24 seam has identical vertices.
def step_v1(p):
    """The pre-pass-5 strand step: heartroot-collision.json (fixed) was derived with it, so the secondary-root leg
    boxes and the art's secondary roots keep using it."""
    return 1.05 if p.y < SEAM_Y + 1.0 else 2.6


def step(p):
    return 1.3 if p.y < SEAM_Y + 1.0 else 2.6   # material pass: 1.05 -> 1.3 pays for the fatter, ribbed roots


# ---------------------------------------------------------------- paths that must stay clear
NS_X, NS_Z, NS_CLEAR = 7.0, (-30.0, 30.0), 13.0     # hall path (brief); checked over the floor below
GATE_Z = (-52.0, -30.0)                               # the line through to the Grand Gate is kept clear too
EW_CLEAR = 10.0


def floor_y(x, z):
    """Walking floor under the hall/causeway (plaza 0; the causeway hump south of the tree)."""
    if abs(x) <= 7.5:
        return causeway_y(z)
    return 0.0


# Causeway through the skywater cascade (|x| <= 7): y 0 at z 54 -> 3.2 at z 34, flat to z 26, down to 0 at z 15.
CAUSE = ((15.0, 0.0), (26.0, 3.2), (34.0, 3.2), (54.0, 0.0))


def causeway_y(z):
    if z <= CAUSE[0][0] or z >= CAUSE[-1][0]:
        return 0.0
    for (z0, y0), (z1, y1) in zip(CAUSE, CAUSE[1:]):
        if z0 <= z <= z1:
            return y0 + (y1 - y0) * (z - z0) / (z1 - z0)
    return 0.0

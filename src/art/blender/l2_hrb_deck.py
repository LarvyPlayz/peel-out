"""L2_HR_Deck: timber lookout deck ring round the trunk. Matches docs/art-revamp2/lobby2-collision.json (Deck_1..8):
8 boxes 11.53 x 3 x 11 of 33.75 deg covering bearings 180 -> 450 (open SE, 90..180), apothem R_IN..R_OUT, top Y 26.
Walkable plank top is exactly flat at local Z 0 (= pivot plane, ring centre); beams and curved brackets hang below.
Chunky rail with curled-top posts stands outside the outer edge only, broken where players arrive: StairFlight_2
(radial, bearing 230.6, 8 wide), the root jump-ups RootNW (300) and RootNE (60), and the east launch tip.
Bearing 0 = Roblox north = Blender +Y, 90 = east = +X."""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
from mathutils import Vector
import common as C
import l2_hrb_util as U
import l2_mat as M

NAME = "L2_HR_Deck"
R_IN, R_OUT = 8.0, 19.0           # collision apothems (8 boxes 11.53 x 3 x 11 centred at r 13.5)
B0, SEG_DEG, NSEG = 180.0, 33.75, 8
T_DECK = 0.9                      # plank thickness
RAIL_A = 19.65                    # rail/post centre apothem (post inner face 19.05: never over the walkable band)
RAIL_TOP = 3.2
# pass5 (heartroot-collision.json arrival bearings, layout sign-off): SE crest 190, stair 315, NW crest 10, NE 88
ARRIVALS = ((190.0, 8.0), (315.0, 8.0), (10.0, 8.0), (88.0, 8.0))   # (bearing, width)
M_POST, M_BRONZE = 3, 4          # vertical posts -> Bark, straps + bolts -> Bronze (material guide)
EAST_OPEN = 70.0                  # rail stops here; bearings 70..90 stay open for the monkey-bar launch
TIMBER = [("#A8683F", "#864F36", "#5B3640"), ("#B06E44", "#8A5238", "#5E3843"), ("#9E623C", "#7F4A33", "#58343E")]
SEED = 7


def ang(b):  # bearing (deg) -> Blender plan direction
    a = math.radians(b)
    return Vector((math.sin(a), math.cos(a), 0))


def seg_of(b):
    k = int(((b - B0) % 360) // SEG_DEG + 1e-9)
    return min(max(k, 0), NSEG - 1)


def seg_centre(k):
    return B0 + SEG_DEG * (k + 0.5)


def at(a, b, z, k=None):
    """Point at apothem a on the polygon ring (segment k's face), bearing b, height z (studs)."""
    c = seg_centre(seg_of(b) if k is None else k)
    r = a / math.cos(math.radians(b - c))
    p = ang(b) * r
    return Vector((p.x, p.y, z))


def seg_prism(bm, k, b0, b1, profile, mat):
    """Extrude a closed (apothem, z) profile along segment k's face between bearings b0..b1 (ends on radial lines)."""
    A = [bm.verts.new(at(a, b0, z, k) * C.STUD) for a, z in profile]
    B = [bm.verts.new(at(a, b1, z, k) * C.STUD) for a, z in profile]
    n = len(profile)
    fs = [bm.faces.new((A[i], A[(i + 1) % n], B[(i + 1) % n], B[i])) for i in range(n)]
    fs.append(bm.faces.new(A[::-1]))
    fs.append(bm.faces.new(B))
    for f in fs:
        f.material_index = mat
    return fs


def chamf_rect(a0, a1, z0, z1, c=0.25, top_only=False):
    if top_only:
        return [(a0, z0), (a1, z0), (a1, z1 - c), (a1 - c, z1), (a0 + c, z1), (a0, z1 - c)]
    return [(a0 + c, z0), (a1 - c, z0), (a1, z0 + c), (a1, z1 - c), (a1 - c, z1), (a0 + c, z1), (a0, z1 - c), (a0, z0 + c)]


def post(bm, b, z0, z1, w=1.4, mat=M_POST):
    p = at(RAIL_A, b, 0)
    h = w / 2
    prof = [(0, z1 + 0.25), (h * 0.8, z1 + 0.25), (h * 1.15, z1 - 0.1), (h * 1.15, z1 - 0.45), (h, z1 - 0.6), (h, z0), (0, z0)]
    ph = math.radians(-b) + math.pi / 4
    C.lathe(bm, [(C.s(r * math.sqrt(2)), C.s(z)) for r, z in prof], 4, mat=mat, phase=ph,
            warp=lambda v, kk, i: v + Vector((C.s(p.x), C.s(p.y), 0)))
    strap(bm, b, w, RAIL_TOP - 1.25)
    strap(bm, b, w, -1.6)


def strap(bm, b, w, z):
    """Bronze strap round a post at height z (studs) + a domed bolt head on its outer face (S01_r1 row 3, K3_r1)."""
    p = at(RAIL_A, b, 0)
    h = w / 2 + 0.12
    ph = math.radians(-b) + math.pi / 4
    C.lathe(bm, [(0, C.s(z + 0.3)), (C.s(h * math.sqrt(2)), C.s(z + 0.3)), (C.s(h * math.sqrt(2)), C.s(z - 0.3)),
                 (0, C.s(z - 0.3))], 4, mat=M_BRONZE, phase=ph, warp=lambda v, kk, i: v + Vector((C.s(p.x), C.s(p.y), 0)))
    o = ang(b)
    c = Vector((p.x, p.y, z)) + o * (h + 0.05)
    pts = [c * C.STUD, (c + o * 0.3) * C.STUD]
    C.sweep(bm, pts, [C.s(0.32), C.s(0.2)], sides=6, mat=M_BRONZE)


def baluster(bm, b, z0, z1, w=0.7, mat=0):
    p = at(RAIL_A, b, 0)
    h = w / 2 * math.sqrt(2)
    C.lathe(bm, [(0, C.s(z1)), (C.s(h), C.s(z1)), (C.s(h), C.s(z0)), (0, C.s(z0))], 4, mat=mat,
            phase=math.radians(-b) + math.pi / 4, warp=lambda v, kk, i: v + Vector((C.s(p.x), C.s(p.y), 0)))


def curl_post(bm, b, z0, z1, outward_sign=1.0, mat=M_POST):
    """Taller post whose top rolls into a fat peel curl over the outside (or along the rail end)."""
    post(bm, b, z0, z1, w=1.7, mat=mat)
    p = at(RAIL_A, b, z1 + 0.1)
    out = ang(b) * outward_sign
    pts = [p] + U.spiral(p, (0, 0, 1), out, 2.4, turns=0.92, n=8, tighten=0.72)
    rad = [C.s(0.85 - 0.45 * i / (len(pts) - 1)) for i in range(len(pts))]
    C.sweep(bm, [q * C.STUD for q in pts], rad, sides=6, mat=mat)


def rail_runs():
    """Bearing intervals (unwrapped 180..450) that carry rail: the 270 deg arc minus an opening per arrival."""
    gaps = []
    for bc, w in ARRIVALS:
        bc = bc if bc >= B0 else bc + 360
        half = math.degrees((w / 2 + 1.2) / RAIL_A)
        gaps.append((bc - half, bc + half))
    gaps.append((360 + EAST_OPEN, B0 + 360))
    runs, b = [], B0 + 1.0
    for g0, g1 in sorted(gaps):
        if g0 - b > 4:
            runs.append((b, g0))
        b = max(b, g1)
    return runs


def build():
    import random
    rng = random.Random(SEED)
    bm = bmesh.new()
    # planks (pass5, S01_r1 row 3): boards RADIATE from the trunk, 7 per segment, 0.24-wide grooves between them,
    # ends chamfered; a few boards sit a hair proud / short so the ring is not machine-perfect
    nb = 7
    a_lo, a_hi = R_IN - 0.15, R_OUT + 0.25
    for k in range(NSEG):
        b0, b1 = B0 + SEG_DEG * k, B0 + SEG_DEG * (k + 1)
        for j in range(nb):
            c0, c1 = b0 + SEG_DEG * j / nb, b0 + SEG_DEG * (j + 1) / nb
            gap = math.degrees(0.12 / ((R_IN + R_OUT) / 2))
            inner = a_lo + (0.0 if (k * nb + j) % 3 else 0.35)
            seg_prism(bm, k, c0 + gap, c1 - gap, chamf_rect(inner, a_hi, -T_DECK, 0.0, 0.28, top_only=True),
                      mat=rng.randrange(3))
        # outer fascia (0.3 outside the collision face) and inner beam
        seg_prism(bm, k, b0, b1, [(a, -z) for a, z in chamf_rect(R_OUT - 1.0, R_OUT + 0.3, T_DECK - 0.05, 3.4, 0.3, top_only=True)][::-1], mat=1)
        seg_prism(bm, k, b0, b1, [(R_IN - 0.3, -3.0), (R_IN + 0.9, -3.0), (R_IN + 0.9, -T_DECK + 0.05), (R_IN - 0.3, -T_DECK + 0.05)], mat=2)
    # end caps of the ring: chunky end beams along the two open radial ends
    for b in (B0, B0 + 270):
        d = ang(b)
        t = Vector((d.y, -d.x, 0)) * (1 if b == B0 else -1)
        for z0, z1 in ((-3.4, -T_DECK + 0.05),):
            pts = [d * a + t * 0.6 for a in (R_IN - 0.3, R_OUT + 0.3)]
            C.sweep(bm, [Vector((p.x, p.y, (z0 + z1) / 2)) * C.STUD for p in pts], [C.s(1.0)] * 2, sides=4, mat=0,
                    sx=0.7, sy=1.3, twist=math.pi / 4)
    # curved brackets under every other joint, reaching back to the trunk, curling at the outer end
    for j in range(0, NSEG + 1, 2):
        b = B0 + SEG_DEG * j + (1.2 if j == 0 else -1.2 if j == NSEG else 0)
        d = ang(b)
        P = lambda r, z: Vector((d.x * r, d.y * r, z))
        pts = U.bezier(P(18.6, -3.2), P(17.8, -6.4), P(14.5, -7.8), P(R_IN + 1.2, -7.0), 5)
        t = (pts[-1] - pts[-2]).normalized()
        pts += U.spiral(pts[-1], t, (0, 0, -1), 1.3, turns=0.75, n=5, tighten=0.5)
        rad = [C.s(0.85 - 0.4 * max(0, i - 4) / (len(pts) - 5)) for i in range(len(pts))]
        C.sweep(bm, [q * C.STUD for q in pts], rad, sides=5, mat=0)
    # rail runs (bearings), posts every ~6 studs, curled posts at the run ends and mid-run
    runs = rail_runs()
    print("rail runs", runs)
    for r0, r1 in runs:
        span = r1 - r0
        n = max(1, round(math.radians(span) * RAIL_A / 6.2))
        bs = [r0 + span * i / n for i in range(n + 1)]
        for i, b in enumerate(bs):
            if i in (0, n) or (n > 8 and i == n // 2):
                curl_post(bm, b, -3.0, RAIL_TOP + 0.6)
            else:
                post(bm, b, -3.0, RAIL_TOP)
        for i in range(n):  # balusters, one per bay
            baluster(bm, (bs[i] + bs[i + 1]) / 2, 0.3, 1.9, mat=1)
        b = r0  # handrail + lower rail, split at the polygon corners
        while b < r1 - 1e-6:
            k = min(int((b - B0) // SEG_DEG), NSEG - 1)
            e = min(r1, B0 + SEG_DEG * (k + 1))
            seg_prism(bm, k, b, e, chamf_rect(RAIL_A - 0.5, RAIL_A + 0.5, RAIL_TOP - 0.9, RAIL_TOP, 0.25), mat=2)
            seg_prism(bm, k, b, e, [(RAIL_A - 0.35, 0.55), (RAIL_A + 0.35, 0.55), (RAIL_A + 0.35, 1.25), (RAIL_A - 0.35, 1.25)], mat=1)
            b = e
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    ob = C.obj_from_bm(NAME, bm, [], smooth=False)
    lo, hi = U.extents()
    print("deck extents", lo, hi)
    for m in range(3):  # (posts and bronze painted below)
        C.paint(ob, *TIMBER[m], faces=lambda p, m=m: p.material_index == m, z0=-8.0, z1=0.8, ao=0.35)
    C.paint(ob, *TIMBER[1], faces=lambda p: p.material_index == M_POST, z0=-8.0, z1=4.0, ao=0.35)
    C.paint(ob, *M.BRONZE, faces=lambda p: p.material_index == M_BRONZE, z0=-3.0, z1=4.0, ao=0.2)
    M.wear(ob, TIMBER[0][0], faces=lambda p: p.material_index in (0, 1, 2, M_POST))
    M.wear(ob, M.BRONZE[0], faces=lambda p: p.material_index == M_BRONZE)
    M.assign_map(ob, {0: "Planks", 1: "Planks", 2: "Planks", M_POST: "Bark", M_BRONZE: "Bronze"})


if __name__ == "__main__":
    M.run(NAME, build, budget=5000, sheet=((35, 22), (215, 22), (150, 55)),
          feature="270-degree ring open toward Blender +X/-Y (Roblox south-east); rail openings at bearings 230.6 (stair), "
                  "300 and 60 (root jump-ups); rail stops before the east launch tip.",
          pivot="ring centre on the walkable plank top (local Y 0 = deck top, world Y 26)")

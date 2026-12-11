"""CliffSkirt_A/B/C: modular layered rock skirts that sit flush on a flat deck/island wall.
Flat back plane at Roblox z=0 (rock bulges toward +Z), flat top at y=0, x -10..+10, hangs to y=-18.
Two objects / materials so Studio can recolour per district: Rock (CliffRock) and Grass lip (CliffGrass).
Tiling: every variant blends into the same canonical profile over the last 2.5 studs of each end (zero x-slope at
x=+/-10), so any order (A-B-C-A...) butts without a seam."""
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
import common as C

S = C.s
NX = 24          # columns across the 20-stud width
NB = 5           # strata bands (same count in every variant so the end rows line up)
ZTOP = -0.45     # rock top, hidden under the grass lip
# canonical end profile shared by all variants
D_C, LEDGE_C, BOTTOM_C = 3.6, 0.15, -15.0
CUTS_C = [b / NB for b in range(NB + 1)]


def end_w(x):
    """0 in the interior, smoothstep to 1 over the last 2.5 studs of each end (zero slope at x=+/-10)."""
    t = min(max((abs(x) - 7.5) / 2.5, 0.0), 1.0)
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def build_variant(name, seed, D, ledge, bottom):
    rng = random.Random(seed)
    rock_m = C.material("CliffRock", "#B89572", rough=0.9)
    grass_m = C.material("CliffGrass", "#5EC468", rough=0.85)

    xs = [-10 + 20 * i / NX for i in range(NX + 1)]
    wts = [rng.uniform(0.7, 1.3) for _ in range(NB)]
    cuts = [sum(wts[:b]) / sum(wts) for b in range(NB + 1)]
    lumps = [[(k, rng.uniform(0.04, 0.1), rng.uniform(0, 6.28)) for k in (2, 3, 5)] for _ in range(NB)]
    # each strata boundary wanders a little in height; rows inside a band interpolate, so lip/tuck rows never cross
    waves = [(0.0, 0.0)] + [(rng.uniform(0.15, 0.3), rng.uniform(0, 6.28)) for _ in range(NB - 1)] + [(0.0, 0.0)]

    # rows: (band, position inside band 0..1 incl. lip/belly/tuck, ledge sign) -> stacked overhanging strata
    rows = []
    for b in range(NB):
        rows += [(b, 0.0, 1.0), (b, 0.5, 0.5), (b, 0.98, -1.0)]
    rows.append((NB - 1, 1.0, None))

    def row_t(x, b, u):
        w = end_w(x)
        t0, t1 = lerp(cuts[b], CUTS_C[b], w), lerp(cuts[b + 1], CUTS_C[b + 1], w)
        return t0 + (t1 - t0) * u

    def depth(x, t, b, ls):
        w = end_w(x)
        f = 0.55 if ls is None else 1 + ls * lerp(ledge, LEDGE_C, w)
        lump = 1 + (1 - w) * sum(a * math.sin(k * math.pi * x / 10 + p) for k, a, p in lumps[b])
        edge = 1 - 0.15 * w  # soft groove at every seam, identical on both sides
        return lerp(D, D_C, w) * (1 - 0.68 * t ** 1.2) * edge * f * lump

    def height(x, t, b, u):
        zb = max(-18.0, lerp(bottom(x), BOTTOM_C, end_w(x)))
        cut_wave = lambda c: waves[c][0] * math.sin(0.5 * x + waves[c][1])
        wave = (1 - end_w(x)) * lerp(cut_wave(b), cut_wave(b + 1), u)
        return ZTOP + t * (-18 - ZTOP) + t ** 3 * (zb + 18) + wave  # strata stay level up top, the bottom follows the outline

    bm = bmesh.new()
    F, Bk = {}, {}
    for j, (b, u, ls) in enumerate(rows):
        for i, x in enumerate(xs):
            t = row_t(x, b, u)
            z = height(x, t, b, u)
            F[i, j] = bm.verts.new((S(x), -S(depth(x, t, b, ls)), S(z)))
            if j in (0, len(rows) - 1) or i in (0, NX):
                Bk[i, j] = bm.verts.new((S(x), 0, S(z)))
    NJ = len(rows) - 1
    for j in range(NJ):
        for i in range(NX):
            bm.faces.new((F[i, j], F[i + 1, j], F[i + 1, j + 1], F[i, j + 1]))
    for i in range(NX):  # flat top and bottom strips
        bm.faces.new((F[i, 0], Bk[i, 0], Bk[i + 1, 0], F[i + 1, 0]))
        bm.faces.new((F[i, NJ], F[i + 1, NJ], Bk[i + 1, NJ], Bk[i, NJ]))
    for j in range(NJ):  # flat end walls (identical canonical outline in every variant)
        bm.faces.new((F[0, j], F[0, j + 1], Bk[0, j + 1], Bk[0, j]))
        bm.faces.new((F[NX, j], Bk[NX, j], Bk[NX, j + 1], F[NX, j + 1]))
    back = [Bk[i, 0] for i in range(NX + 1)] + [Bk[NX, j] for j in range(1, NJ + 1)] + \
           [Bk[i, NJ] for i in range(NX - 1, -1, -1)] + [Bk[0, j] for j in range(NJ - 1, 0, -1)]
    bm.faces.new(back)  # one flat back plane at y=0
    C.obj_from_bm(name + "_Rock", bm, [rock_m], sharp=40)  # smooth rock faces, ledge creases stay crisp

    # Grass: flat-topped lip swept along X, overhangs the rock top and droops in soft lumps (canonical at the ends)
    gp = [rng.uniform(0, 6.28) for _ in range(2)]
    bm = bmesh.new()
    rings = []
    for x in xs:
        k = 1 - end_w(x)
        dg = depth(x, 0, 0, 1.0) + 0.45 + 0.2 * k * math.sin(2.3 * x + gp[0])
        dz = 0.75 + 0.3 * k * math.sin(1.7 * x + gp[1])
        prof = [(0, 0), (dg - 0.3, 0), (dg, -0.28), (dg - 0.08, -dz), (dg - 0.6, -dz - 0.05), (0, -0.7)]
        rings.append([bm.verts.new((S(x), -S(y), S(z))) for y, z in prof])
    n = len(rings[0])
    for a, b in zip(rings, rings[1:]):
        for k in range(n):
            bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    bm.faces.new(rings[0])
    bm.faces.new(rings[-1][::-1])
    C.obj_from_bm(name + "_Grass", bm, [grass_m], sharp=40)


VARIANTS = [
    ("CliffSkirt_A", dict(seed=5, D=3.6, ledge=0.12, bottom=lambda x: -18 + 3.0 * (x / 10) ** 2),
     "Symmetric: deepest point hangs at the centre (x=0). Ends match B and C (tileable)."),
    ("CliffSkirt_B", dict(seed=8, D=4.0, ledge=0.16,
                          bottom=lambda x: -12.8 - 0.09 * (x + 10) - 4.0 * math.exp(-((x - 4.5) / 2.6) ** 2)),
     "Asymmetric: shallow at -X, tapering diagonally into one off-centre lobe at x=+4.5. Ends match A and C (tileable)."),
    ("CliffSkirt_C", dict(seed=13, D=3.4, ledge=0.2, bottom=lambda x: -18 + 2.8 * math.cos(math.pi * x / 10) ** 2),
     "Two hanging lobes at x=-5 and x=+5 with deeper ledges. Ends match A and B (tileable)."),
]

for name, kw, feature in VARIANTS:
    C.run(name, lambda: build_variant(name, **kw), budget=1500, feature=feature,
          pivot="origin at top-centre of the back plane: flat back at z=0 (rock toward +Z), flat top at y=0, x -10..+10", el=12)

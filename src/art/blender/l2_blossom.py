"""THE blossom for every L2 family outside the Heartroot (pass 9, art director F1/F2; S06_r1 row 1).

Five THICK spoon petals (narrow heel, broad rounded outer end), cupped upward, overlapping their neighbours at the
base, around a plump cream centre bulb; optional two leaves under a loose blossom. Families pass their own material
indices; `paint()` then gives every blossom the same warm-pink ramp (the one exception to the lavender-foot rule).

    import l2_blossom as B
    B.blossom(bm, c, B.SMALL, normal, spin, petal=PINK, centre=CREAM)          # 60 tris (front-only: 30)
    B.blossom(bm, c, B.LARGE, petal=PINK, centre=CREAM, leaves=LEAF)            # 116 tris + 24 for the two leaves
    ...paint the asset as usual, then B.paint(ob, PINK, CREAM) before tagging.

Inputs in studs; geometry in metres (common.STUD). Every face is smooth-shaded."""
import math
from mathutils import Vector, Matrix
import common as C

SMALL, LARGE = 1.4, 2.4           # studs across: clusters / boxes (1.2 read as dots at 30 studs), loose / tree accents
PETAL_RAMP = ("#FFB3C9", "#FF8FB8", "#E86A9E")    # lit / mid / shade: warm pink, no lavender
CENTRE_RAMP = ("#FFE9C8", "#F6CFA4")             # cream bulb: lit / shade
WARM_B = 0.9   # petal blue x0.9: the always-lavender shadow ambient (#7668B8) turned shaded petals lilac (measured)
# petal outlines (along the petal, across it) in units of the petal radius R: heel first, broad rounded end
OUTLINE_SMALL = [(0.06, 0.0), (0.5, 0.43), (0.94, 0.27), (0.94, -0.27), (0.5, -0.43)]
OUTLINE_LARGE = [(0.05, 0.0), (0.3, 0.34), (0.6, 0.49), (0.84, 0.45), (0.98, 0.25), (1.03, 0.0), (0.98, -0.25),
                 (0.84, -0.45), (0.6, -0.49), (0.3, -0.34)]
LEAF_OUTLINE = [(0.0, 0.0), (0.4, 0.3), (0.85, 0.2), (1.0, 0.0), (0.85, -0.2), (0.4, -0.3)]


def _lens(bm, outline, top, bot, mat, back):
    """Outline fanned to a top apex (and, if back, a bottom apex): a pillowed slab, thickest over the middle."""
    S = C.STUD
    vs = [bm.verts.new(p * S) for p in outline]
    t = bm.verts.new(top * S)
    n = len(vs)
    fs = [bm.faces.new((vs[i], vs[(i + 1) % n], t)) for i in range(n)]
    if back:
        b = bm.verts.new(bot * S)
        fs += [bm.faces.new((vs[(i + 1) % n], vs[i], b)) for i in range(n)]
    for f in fs:
        f.material_index = mat
        f.smooth = True
    return fs


def blossom(bm, c, size=SMALL, normal=(0, 0, 1), spin=0.0, petal=0, centre=1, back=True, leaves=None, large=None):
    """Five-petal blossom `size` studs across at c (studs), facing `normal`. large (default: size >= 1.8) picks the
    10-point petal outline and 8-sided bulb; back=False drops the faces facing away from `normal` (blossoms against a
    wall, box or stem never show them). leaves = material index for two leaves under it. Returns the faces."""
    c, nrm = Vector(c), Vector(normal).normalized()
    large = size >= 1.8 if large is None else large
    R, t = size / 2, 0.2 * size                       # petal radius; thickness over the middle (0.3 at 1.5 studs)
    a = nrm.orthogonal().normalized()
    a = Matrix.Rotation(spin, 3, nrm) @ a
    b = nrm.cross(a)
    cup = lambda r: nrm * 0.65 * R * max(r, 0.0) ** 1.6       # outer ends lift: a cupped bowl
    fs = []
    for k in range(5):
        th = 2 * math.pi * k / 5
        d = a * math.cos(th) + b * math.sin(th)
        s = nrm.cross(d)
        lay = nrm * 0.02 * size * k                      # each petal a hair above the last: they overlap, not fight
        pts = [c + d * R * u + s * R * w + cup(u) + lay for u, w in (OUTLINE_LARGE if large else OUTLINE_SMALL)]
        mid = c + d * R * 0.55 + cup(0.55) + lay
        fs += _lens(bm, pts, mid + nrm * t * 0.6, mid - nrm * t * 0.4, petal, back)
    m, rb = (8 if large else 5), 0.3 * R                  # plump bulb over the petal heels
    base = c + nrm * (t * 0.5 + 0.1 * size)
    ring = [base + (a * math.cos(2 * math.pi * i / m + 0.3) + b * math.sin(2 * math.pi * i / m + 0.3)) * rb for i in range(m)]
    fs += _lens(bm, ring, base + nrm * 0.36 * R, c - nrm * t * 0.1, centre, back)
    if leaves is not None:                               # two leaves under a loose blossom, between petals
        for k in (0.5, 3.0):
            th = 2 * math.pi * k / 5
            d = a * math.cos(th) + b * math.sin(th)
            s = nrm.cross(d)
            L = 0.8 * size
            o = c - nrm * 0.12 * size + d * R * 0.2
            pts = [o + d * L * u + s * L * w - nrm * 0.12 * L * u * u for u, w in LEAF_OUTLINE]
            mid = o + d * L * 0.45 - nrm * 0.03 * L
            fs += _lens(bm, pts, mid + nrm * 0.07 * L, mid - nrm * 0.05 * L, leaves, True)
    return fs


def paint(ob, petal, centre):
    """The one blossom colour: warm-pink ramp by facing (tops lit, sides mid, undersides shade), cream bulb; no AO,
    no lavender. Call after the family paint, before tagging."""
    me = ob.data
    col = me.color_attributes[C.VC_ATTR]
    cn = me.corner_normals
    pl, pm, ps = (Vector(C._srgb(h)) for h in PETAL_RAMP)
    cl, cs = (Vector(C._srgb(h)) for h in CENTRE_RAMP)
    for p in me.polygons:
        if p.material_index not in (petal, centre):
            continue
        for li in p.loop_indices:
            z = (ob.matrix_world.to_3x3() @ cn[li].vector).normalized().z
            if p.material_index == centre:
                c = cs.lerp(cl, min(1.0, max(0.0, 0.5 + 0.6 * z)))
            else:
                tt = min(1.0, max(0.0, 0.7 + 0.5 * z))   # mostly lit/mid: the lavender fill already darkens the shade side
                c = ps.lerp(pm, tt / 0.5) if tt < 0.5 else pm.lerp(pl, (tt - 0.5) / 0.5)
                c = Vector((c.x, c.y, c.z * WARM_B))
            col.data[li].color = (*c, 1.0)
    me.update()


def _selftest():
    """Budgets the art director set: small <= 60 tris, large <= 160 (with its two leaves); front-only halves small."""
    import bmesh
    for size, back, leaves, cap in ((SMALL, True, None, 60), (SMALL, False, None, 30), (LARGE, True, 2, 160)):
        bm = bmesh.new()
        blossom(bm, (0, 0, 0), size, back=back, leaves=leaves)
        n = sum(len(f.verts) - 2 for f in bm.faces)
        bm.free()
        assert n <= cap, (size, back, leaves, n, cap)


_selftest()
